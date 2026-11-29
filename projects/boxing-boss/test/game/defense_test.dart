import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// 選手を日本王者にしておく
Fighter champ(Game g) {
  final f = g.fighters.first;
  final belt = Belt.of(Tier.japan).first;
  g.worldOf(f.cls).champs[belt] = -f.id;
  f.belts = [belt.key];
  f.lastFight = g.week - 20;
  g.fixtures.removeWhere((o) => o.fighterId == f.id);
  g.offers.removeWhere((o) => o.fighterId == f.id);
  return f;
}

/// 防衛戦の話が来るまで週を進める（ほかの話は消す）
List<Offer> waitDefense(Game g, Fighter f) {
  for (var i = 0; i < 30; i++) {
    g.offers.removeWhere((o) => o.fighterId == f.id && !o.defense);
    final d = g.offers.where((o) => o.fighterId == f.id && o.defense).toList();
    if (d.isNotEmpty) return d;
    f.lastFight = g.week - 20;
    f.injuryWeeks = 0;
    f.restWeeks = 0;
    g.nextWeek();
  }
  return [];
}

void main() {
  test('指名試合のあとは選択防衛：4〜15位から3人が来て、選ぶと残りは消える', () {
    final g = Game.newGame(31);
    final f = champ(g);
    f.lastMandatory = g.week; // 指名試合は済んでいる
    final d = waitDefense(g, f);
    expect(d.length, 3);
    expect(d.every((o) => !o.mandatory && o.rankAt >= 4 && o.rankAt <= 15), isTrue);
    g.acceptOffer(d.last);
    expect(g.offers.where((o) => o.fighterId == f.id), isEmpty);
  });

  test('指名試合は1・2位と。2度断ると王座を剥奪される', () {
    final g = Game.newGame(32);
    final f = champ(g);
    f.lastMandatory = g.week - 60;
    var d = waitDefense(g, f);
    expect(d.single.mandatory, isTrue);
    expect(d.single.rankAt, lessThanOrEqualTo(2));
    g.declineOffer(d.single);
    expect(f.mandMisses, 1);
    expect(g.beltsOf(f), isNotEmpty);
    d = waitDefense(g, f);
    expect(d.single.mandatory, isTrue);
    g.declineOffer(d.single);
    expect(g.beltsOf(f), isEmpty);
  });

  test('ランキング1位は指名挑戦者：8〜16週のうちに必ず王座挑戦の話が来る。断ると挑戦権は次へ', () {
    final g = Game.newGame(33);
    final f = g.fighters.first;
    g.fixtures.removeWhere((o) => o.fighterId == f.id);
    g.offers.removeWhere((o) => o.fighterId == f.id);
    // 日本ランキングの1位にする
    final jp = g.worldOf(f.cls).ranked[Tier.japan]!;
    f.pts = jp.map((n) => n.points).reduce((a, b) => a > b ? a : b) + 0.5;
    expect(g.rankOf(f, Tier.japan), 1);
    Offer? shot;
    for (var i = 0; i < 20 && shot == null; i++) {
      f.lastFight = g.week - 3;
      f.injuryWeeks = 0;
      f.restWeeks = 0;
      g.offers.removeWhere((o) => o.fighterId == f.id && !o.mandChal);
      g.nextWeek();
      shot = g.offers.where((o) => o.fighterId == f.id && o.mandChal).firstOrNull;
    }
    expect(shot, isNotNull);
    expect(shot!.title!.tier, Tier.japan);
    g.declineOffer(shot);
    expect(f.shotDue, -2);
  });

  test('勝てる見込みは、強い方が高い', () {
    final g = Game.newGame(34);
    final f = g.fighters.first;
    final weak = Npc.make(g.rng, 801, f.cls, 'jp', f.overall - 2), strong = Npc.make(g.rng, 802, f.cls, 'jp', f.overall + 2);
    expect(g.winChance(f, weak), greaterThan(0.7));
    expect(g.winChance(f, strong), lessThan(0.3));
  });
}
