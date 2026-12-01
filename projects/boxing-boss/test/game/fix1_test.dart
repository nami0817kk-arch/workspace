import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/training.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('試合の話は2〜3か月前に、相手の名前つきで届く', () {
    final g = Game.newGame(1);
    for (var i = 0; i < 30 && g.offers.isEmpty; i++) {
      g.nextWeek();
    }
    expect(g.offers, isNotEmpty);
    for (final o in g.offers) {
      expect(o.week - g.week, greaterThanOrEqualTo(7));
      expect(o.opp.fullName, isNotEmpty);
    }
  });

  test('「試合を探す」と1〜2週で話が来る', () {
    final g = Game.newGame(2);
    final f = g.fighters.first;
    g.offers.clear();
    g.fixtures.clear();
    f.lastFight = g.week;
    g.seekFight(f);
    for (var i = 0; i < 3 && !g.offers.any((o) => o.fighterId == f.id); i++) {
      g.nextWeek();
    }
    expect(g.offers.any((o) => o.fighterId == f.id), isTrue);
  });

  test('試合の後は休養が入り、その間は練習で伸びない', () {
    final g = Game.newGame(3);
    final f = g.fighters.first..restWeeks = 2;
    final before = f.stats[Stat.jab];
    g.fixtures.clear();
    g.nextWeek();
    expect(f.restWeeks, 1);
    expect(f.stats[Stat.jab], before);
  });

  test('ライセンスのない子は試合の話が来ず、プロテストに受かるとC級', () {
    final g = Game.newGame(4);
    final kid = Fighter.create(g.rng, g.nextId++, age: 18, level: 8, talent: 13);
    expect(kid.license, License.none);
    g.fighters.add(kid);
    expect(g.canFight(kid), isFalse);
    g.enterTest(kid);
    expect(kid.testEntered, isTrue);
    while (!g.isTestWeek(g.week)) {
      g.nextWeek();
    }
    g.nextWeek();
    expect(kid.testEntered, isFalse);
    // 力が十分ならたいてい受かる（落ちたら次の回）
    for (var i = 0; i < 4 && !kid.licensed; i++) {
      g.enterTest(kid);
      for (var w = 0; w < 8; w++) {
        g.nextWeek();
      }
    }
    expect(kid.license, License.c);
  });

  test('飛び込みの高校生は15〜18歳、会社員は22〜30歳', () {
    for (var seed = 1; seed <= 30; seed++) {
      final g = Game.newGame(seed);
      for (var w = 0; w < 40; w++) {
        g.nextWeek();
        for (final p in [...g.prospects]) {
          if (p.fromJa.contains('高校生')) expect(p.fighter.age, inInclusiveRange(15, 18));
          if (p.fromJa.contains('会社員')) expect(p.fighter.age, inInclusiveRange(22, 30));
          g.declineProspect(p);
        }
      }
    }
  });

  test('減量の予定：早めは前から少しずつ、水抜きは直前に多く落とす', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    f.walkKg = weightClasses[f.cls].limit + 4;
    final o = Offer(fighterId: f.id, opp: g.ranking(f.cls, Tier.japan).whereType<Npc>().first, rounds: 6, purse: 1, week: g.week + 10, expires: g.week, fromJa: '', fromEn: '', weak: Weak.body);
    f.cutPlan = CutPlan.early;
    final early = g.cutSchedule(f, o);
    f.cutPlan = CutPlan.water;
    final water = g.cutSchedule(f, o);
    expect(early.last.$2, closeTo(weightClasses[f.cls].limit, 0.01));
    expect(water.last.$2, closeTo(weightClasses[f.cls].limit, 0.01));
    // 試合の前の週は、早めの方がもう軽い
    expect(early[early.length - 2].$2, lessThan(water[water.length - 2].$2));
    expect(g.cutPace(f, o), contains('kg'));
  });

  test('技は50あり、1人が覚えられるのは3〜5つ', () {
    expect(Tech.values.length, 50);
    final g = Game.newGame(6);
    final f = g.fighters.first;
    for (final s in Stat.values) {
      f.stats[s] = 20;
    }
    for (final t in Tech.values) {
      if (g.startLearning(f, t)) f.techs.add(t);
    }
    expect(f.techs.length, inInclusiveRange(3, 5));
  });

  test('カレンダーに試合とプロテストが並び、試合の週は済ませるまで進めない', () {
    final g = Game.newGame(7);
    final f = g.fighters.first;
    final o = Offer(fighterId: f.id, opp: g.ranking(f.cls, Tier.japan).whereType<Npc>().first, rounds: 6, purse: 1, week: g.week + 3, expires: g.week, fromJa: '', fromEn: '', weak: Weak.body);
    g.fixtures.add(o);
    final plans = g.plans();
    expect(plans.any((p) => p.kind == PlanKind.fight && p.week == o.week), isTrue);
    expect(plans.any((p) => p.kind == PlanKind.test), isTrue);
    expect(g.fightsDue, isFalse);
    g.week = o.week;
    expect(g.fightsDue, isTrue);
  });
}
