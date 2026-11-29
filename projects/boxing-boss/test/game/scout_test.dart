import 'dart:convert';

import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('見に行くと候補が並び、1週に動ける回数が減る', () {
    final g = Game.newGame(2);
    final left = g.visitsLeft;
    final found = g.visitPlace(Place.school);
    expect(found, isNotEmpty);
    expect(g.scoutState.candidates.length, found.length);
    expect(g.visitsLeft, left - 1);
  });

  test('評判が足りない行き先には行けない', () {
    final g = Game.newGame(2);
    g.gym.reputation = 5;
    expect(g.canVisit(Place.abroad), isFalse);
    expect(g.visitPlace(Place.abroad), isEmpty);
  });

  test('通うと望みが分かり、伸びしろの幅が狭まる', () {
    final g = Game.newGame(4);
    final c = g.visitPlace(Place.school).first;
    final seen = c.f.potSeen;
    expect(c.wishKnown, isFalse);
    expect(g.watch(c), isTrue);
    expect(c.wishKnown, isTrue);
    expect(c.f.potSeen, greaterThan(seen));
  });

  test('望みに刺さる台詞の方が、口説き落としやすい', () {
    var hit = 0, miss = 0;
    for (var seed = 1; seed <= 60; seed++) {
      for (final good in [true, false]) {
        final g = Game.newGame(seed);
        g.fighters.removeRange(0, 2);
        final c = g.visitPlace(Place.school).first..rival = -1;
        final lines = g.linesFor(c);
        expect(lines.where((l) => l.wish == c.wish), hasLength(1));
        final line = lines.firstWhere((l) => good ? l.wish == c.wish : l.wish != c.wish && l.wish != null, orElse: () => lines.firstWhere((l) => l.wish != c.wish));
        for (var k = 0; k < 3; k++) {
          g.scoutState.visits = 2;
          if (g.persuade(c, line, const Terms(bonus: 300000))) {
            good ? hit++ : miss++;
            break;
          }
        }
      }
    }
    expect(hit, greaterThan(miss));
  });

  test('宿敵に取られた子は、育つと日本のランキングに上がってくる', () {
    final g = Game.newGame(6);
    g.gym.reputation = 50;
    final c = g.visitPlace(Place.college).first;
    for (final s in c.f.stats.keys.toList()) {
      c.f.stats[s] = 12;
      c.f.ceil[s] = 15;
    }
    g.scoutState.candidates.remove(c);
    g.scoutState.lost.add(LostKid(c.f, 0, g.week));
    for (var w = 0; w < 4; w++) {
      g.nextWeek();
    }
    final k = g.scoutState.lost.first;
    expect(k.npcId, isNot(0));
    final ranked = g.worldOf(k.f.cls).ranked[Tier.japan]!.where((n) => n.id == k.npcId).toList();
    expect(ranked, hasLength(1));
    expect(ranked.first.fullName, contains(k.f.name.familyJa));
    expect(ranked.first.rival, 0);
  });

  test('移籍の話：引き留めれば残り、送り出すと移籍金が入る', () {
    final g = Game.newGame(8);
    final a = g.fighters[0], b = g.fighters[1];
    g.scoutState.leaves.addAll([Leave(a.id, false, 1000000, g.week + 2), Leave(b.id, true, 8000000, g.week + 2)]);
    g.gym.money = 5000000;
    expect(g.keep(g.scoutState.leaves.first, pay: true), isTrue);
    expect(g.fighters, contains(a));
    expect(g.gym.money, 4000000);
    g.letGo(g.scoutState.leaves.first);
    expect(g.fighters, isNot(contains(b)));
    expect(g.gym.money, 12000000);
  });

  test('スカウトの状態は保存して読み直しても同じ', () {
    final g = Game.newGame(10);
    g.visitPlace(Place.school);
    g.watch(g.scoutState.candidates.first);
    g.scoutState.lost.add(LostKid(g.scoutState.candidates.last.f, 1, 3));
    g.scoutState.wishes[g.fighters.first.id] = Wish.money.index;
    final s = jsonEncode(g.toJson());
    expect(jsonEncode(Game.fromJson(jsonDecode(s) as Map<String, dynamic>).toJson()), s);
  });
}
