import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fairmatch.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'career_test.dart' show autoplay;

/// 試合の組み方の決まり（2026-12-03「試合の組まれ方がおかしい」）を、自動プレイで確かめる
void main() {
  test('8年×6回：下の段の王座・王者の王座なし試合・王者が相手・2つの段の王座・デビュー戦・同じ相手の取り合いが無い', () {
    final bad = <String, int>{};
    final ex = <String, String>{};
    void hit(String k, String e) {
      bad[k] = (bad[k] ?? 0) + 1;
      ex.putIfAbsent(k, () => e);
    }

    var offersSeen = 0, weak = 0, fights = 0, repeats = 0, kept = 0, firstNpcs = 0, maxAge = 0;
    for (var seed = 1; seed <= 6; seed++) {
      final g = Game.newGame(seed);
      final seen = <String>{};
      final debut = <int>{};
      Set<int>? year1;
      for (var w = 0; w < 52 * 8; w++) {
        if (w == 52) year1 = {for (final cw in g.world.values) for (final t in Tier.values) ...cw.ranked[t]!.map((n) => n.id)};
        for (final o in [...g.offers, ...g.fixtures]) {
          final key = '${o.fighterId}|${o.opp.id}|${o.title?.key}';
          if (!seen.add(key)) continue;
          final f = g.fighter(o.fighterId);
          if (f == null) continue;
          offersSeen++;
          final cw = g.worldOf(f.cls);
          final belts = g.beltsOf(f);
          final d = 'y${g.week ~/ 52} ${f.shortName} ${belts.map((b) => b.key)} stg${g.stageOf(f)} vs ${o.opp.fullName} ${o.title?.key} ${o.fromJa}';
          final special = o.event != 0 || o.ox['ub'] != null || o.fromJa.contains('暫定');
          final grudge = o.fromJa.contains('因縁') || o.fromJa.contains('ライバル') || o.fromJa.contains('再戦');
          if (o.title != null && !o.defense && o.title!.tier.index < g.stageOf(f)) hit('下の段の王座への挑戦', d);
          if (o.title == null && belts.isNotEmpty && !special) hit('王者に王座の懸からない試合', d);
          if (o.title == null && cw.isChamp(o.opp.id) && !special && o.ox['vac'] == null) hit('王者が王座の懸からない試合の相手', d);
          if (g.fixtures.any((x) => x.fighterId != o.fighterId && x.opp.id == o.opp.id) && g.offers.isEmpty) hit('同じ相手が自分の選手2人と', d);
          if (!debut.contains(f.id) && f.wins + f.losses + f.draws == 0 && o.event == 0 && o.rookieRound == 0) {
            debut.add(f.id);
            if (g.trueChance(f, o.opp) < 0.5) hit('デビュー戦の相手が強すぎる', '$d ${g.trueChance(f, o.opp).toStringAsFixed(2)}');
          }
          if (o.title == null && !special && !grudge && o.rookieRound == 0 && g.trueChance(f, o.opp) < 0.1) weak++;
        }
        for (final cw in g.world.values) {
          for (final f in g.fighters.where((f) => f.cls == cw.cls)) {
            final tiers = g.beltsOf(f).map((b) => b.tier).toSet();
            if (tiers.length > 1) hit('2つの段の王座を同時に持つ', '${f.shortName} ${g.beltsOf(f).map((b) => b.key)}');
          }
        }
        autoplay(g, 1);
      }
      // 同じ相手と1年以内に（王座戦・因縁を除く。名前で数える）
      final byF = <int, List<FightRec>>{};
      for (final h in g.history) {
        (byF[h.fighterId] ??= []).add(h);
      }
      for (final l in byF.values) {
        fights += l.length;
        for (var i = 1; i < l.length; i++) {
          if (l[i].title == null && l.sublist(0, i).any((h) => h.oppJa == l[i].oppJa && l[i].week - h.week < 52)) repeats++;
        }
      }
      // 名前のある選手は入れ替わる
      final now = {for (final cw in g.world.values) for (final t in Tier.values) ...cw.ranked[t]!.map((n) => n.id)};
      kept += now.intersection(year1!).length;
      firstNpcs += year1.length;
      for (final cw in g.world.values) {
        for (final t in Tier.values) {
          for (final n in cw.ranked[t]!) {
            if (n.age > maxAge) maxAge = n.age;
          }
        }
      }
    }
    // ignore: avoid_print
    print('話$offersSeen 勝ち目1割未満$weak 試合$fights 1年以内に同じ相手$repeats 7年後も残る名前のある選手 $kept/$firstNpcs 一番上の年齢$maxAge');
    for (final e in bad.entries) {
      // ignore: avoid_print
      print('${e.key}: ${e.value} 例 ${ex[e.key]}');
    }
    expect(bad, isEmpty);
    expect(weak / offersSeen, lessThan(0.01));
    expect(repeats / fights, lessThan(0.03));
    expect(kept / firstNpcs, lessThan(0.6));
    expect(maxAge, lessThanOrEqualTo(38));
  });

  test('上を狙って返上すると、下の段のランキングから外れ、下の段の王座の話は来ない', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    final w = g.worldOf(f.cls);
    final jb = Belt.of(Tier.japan).first;
    w.champs[jb] = -f.id;
    f.belts = [jb.key];
    f.pts = 12.6;
    g.vacateBelt(f, jb, 0);
    expect(g.stageOf(f), Tier.asia.index);
    expect(g.rankOf(f, Tier.japan), isNull);
    expect(g.challengeTargets(f).where((t) => t.$3 && t.$2 == Tier.japan), isEmpty);
  });

  test('報酬は段で上がる', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    f.pts = 5;
    final low = g.pay(f, 10, ranked: true);
    f.x['stg'] = Tier.world.index;
    expect(g.pay(f, 10, ranked: true), greaterThan(low * 2));
  });
}
