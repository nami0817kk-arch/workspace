import 'dart:convert';

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/legacy.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('最初の導きは、選手を見る→入門→次の週→試合の話→試合 で進んで終わる', () {
    final g = Game.newGame(1);
    expect(g.legacy.guide, 0);
    g.guideCheck(opened: 'fighter');
    expect(g.legacy.guide, 1);
    g.acceptProspect(g.prospects.first);
    expect(g.legacy.guide, 2);
    g.nextWeek();
    // 最初の試合の話はすぐ来て、相手は格下
    for (var i = 0; i < 4 && g.offers.isEmpty; i++) {
      g.nextWeek();
    }
    expect(g.offers, isNotEmpty);
    final o = g.offers.first;
    expect(o.opp.rating, lessThan(g.fighter(o.fighterId)!.overall));
    g.acceptOffer(o);
    g.guideCheck();
    expect(g.legacy.guide, 4);
    while (g.history.isEmpty) {
      g.nextWeek();
    }
    expect(g.legacy.guide, -1);
  });

  test('会長は歳をとり、退くと後継ぎが次の代の会長になる。年表に残る', () {
    final g = Game.newGame(2, bg: Background.exChallenger, boss: '岩田');
    expect(g.legacy.bossAge, 38);
    for (var i = 0; i < 53; i++) {
      g.nextWeek();
    }
    expect(g.legacy.bossAge, 39);
    final heir = g.gym.trainers.first.fullName;
    g.retireBoss();
    expect(g.legacy.gen, 2);
    expect(g.boss, heir);
    expect(g.legacy.timeline.map((e) => e.ja).join(), contains('岩田が会長を退いた'));
    final s = jsonEncode(g.toJson());
    expect(jsonEncode(Game.fromJson(jsonDecode(s) as Map<String, dynamic>).toJson()), s);
  });

  test('宿敵の選手に負けると因縁が生まれ、勝つと雪辱で消える', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    final opp = Npc.make(Rng(5), 4242, f.cls, 'jp', f.overall)..rival = 0;
    final o = Offer(fighterId: f.id, opp: opp, rounds: 6, purse: 100000, week: g.week, expires: g.week, fromJa: '', fromEn: '', weak: Weak.body);
    g.legacyAfterFight(f, o, -1, false, false);
    expect(g.legacy.feuds, hasLength(1));
    g.legacyAfterFight(f, o, 1, false, false);
    expect(g.legacy.feuds, isEmpty);
    expect(g.legacy.timeline.last.ja, contains('雪辱'));
  });

  test('因縁の再戦の話が来る', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    final opp = Npc.make(Rng(6), 4343, f.cls, 'jp', f.overall)..rival = 0;
    g.legacy.feuds.add(Feud(opp, f.id, 0, g.week - 20));
    g.fixtures.clear();
    g.offers.clear();
    var found = false;
    for (var i = 0; i < 80 && !found; i++) {
      g.nextWeek();
      found = g.offers.any((o) => o.opp.id == opp.id);
      g.offers.removeWhere((o) => o.opp.id != opp.id);
    }
    expect(found, isTrue);
  });
}
