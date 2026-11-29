import 'dart:convert';

import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/training.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('技の練習を続けると技を覚える', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    for (final s in Stat.values) {
      f.stats[s] = 13;
    }
    expect(g.startLearning(f, Tech.checkHook), isTrue);
    for (var i = 0; i < 6; i++) {
      g.setMenu(f, i, i == 5 ? Train.rest : Train.tech);
    }
    for (var w = 0; w < 30 && !f.techs.contains(Tech.checkHook); w++) {
      f.fatigue = 0;
      f.injuryWeeks = 0;
      g.nextWeek();
    }
    expect(f.techs, contains(Tech.checkHook));
    expect(f.learning, isNull);
  });

  test('能力が足りない技は覚え始められない', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    for (final s in Stat.values) {
      f.stats[s] = 5;
    }
    expect(g.startLearning(f, Tech.liverShot), isFalse);
  });

  test('型を寄せると、そのうち型が変わる（変則型には寄せられない）', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    final aim = Style.values.firstWhere((s) => f.canAim(s) && s != Style.boxerFighter);
    g.setAim(f, aim);
    g.setAim(f, Style.unorthodox);
    expect(f.aimStyle, aim);
    for (var i = 0; i < 6; i++) {
      g.setMenu(f, i, i == 5 ? Train.rest : Train.shadow);
    }
    for (var w = 0; w < 80 && f.style != aim; w++) {
      f.injuryWeeks = 0;
      g.nextWeek();
    }
    expect(f.style, aim);
  });

  test('合宿に出ると数週いなくなり、お金が減って伸びる', () {
    final g = Game.newGame(7);
    final f = g.fighters.first;
    g.fixtures.clear();
    final money = g.gym.money;
    final before = f.stats[Stat.stamina]!;
    expect(g.startCamp(f, Camp.mountain), isTrue);
    expect(g.gym.money, money - Camp.mountain.cost);
    for (var w = 0; w < Camp.mountain.weeks; w++) {
      expect(f.away, isTrue);
      g.nextWeek();
    }
    expect(f.away, isFalse);
    expect(f.stats[Stat.stamina]!, greaterThan(before));
  });

  test('一度きりの練習は受けると結果が出て、保存しても残る', () {
    final g = Game.newGame(9);
    final f = g.fighters.first;
    g.proposals.add(Proposal(f.id, 2, g.week + 2));
    f.aimStyle = Style.values.firstWhere(f.canAim);
    f.learning = Tech.pivot;
    f.cutPlan = CutPlan.water;
    final s = jsonEncode(g.toJson());
    expect(jsonEncode(Game.fromJson(jsonDecode(s) as Map<String, dynamic>).toJson()), s);
    final ceil = f.ceil[Stat.stamina]!;
    g.acceptProposal(g.proposals.first);
    expect(g.proposals, isEmpty);
    expect(f.ceil[Stat.stamina]! >= ceil, isTrue);
  });

  test('早めの減量は当日の重さが軽い', () {
    final g = Game.newGame(11);
    final f = g.fighters.first;
    f.walkKg = weightClasses[f.cls].limit / 0.92 + 3;
    f.cutPlan = CutPlan.normal;
    final normal = g.weightPenalty(f);
    f.cutPlan = CutPlan.early;
    expect(g.weightPenalty(f), lessThan(normal));
    expect(g.cutKg(f), closeTo(3 * 0.92, 0.01));
  });
}
