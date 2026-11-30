import 'dart:convert';

import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('評判とお金があれば駅前に移れ、選手の枠が増える', () {
    final g = Game.newGame(1);
    expect(g.gym.slots, 6);
    expect(g.canMove(), isFalse);
    g.gym.reputation = 45;
    g.gym.money = 7000000;
    expect(g.move(), isTrue);
    expect(g.gym.premises, Premises.ekimae);
    expect(g.gym.slots, 12);
    expect(g.gym.money, 2000000);
  });

  test('練習生は建物の上限を超えない', () {
    final g = Game.newGame(2);
    g.gym.reputation = 100;
    for (var i = 0; i < 150; i++) {
      g.nextWeek();
    }
    expect(g.gym.members, lessThanOrEqualTo(Premises.zakkyo.cap + 1));
  });

  test('お金が足りないと借金になり、上限を超えると山場。選手を売ると借金が減る', () {
    final g = Game.newGame(3);
    g.gym.money = -500000;
    g.nextWeek();
    expect(g.gym.money, greaterThanOrEqualTo(0));
    expect(g.gym.debt, greaterThan(0));
    g.gym.debt = g.gym.debtLimit + 1000000;
    g.nextWeek();
    expect(g.gym.crisis, isTrue);
    final f = g.fighters.first;
    final before = g.gym.debt;
    g.sellFighter(f);
    expect(g.gym.debt, lessThan(before));
    expect(g.fighters, isNot(contains(f)));
  });

  test('借金は返せる', () {
    final g = Game.newGame(4);
    g.gym.debt = 2000000;
    g.gym.money = 1500000;
    expect(g.repay(5000000), 1500000);
    expect(g.gym.debt, 500000);
    expect(g.gym.money, 0);
  });

  test('トレーナーは経験で腕が上がり、得意・人柄・技は保存しても残る', () {
    final t = Trainer.random(Rng(9), 77, skill: 10);
    for (var i = 0; i < 25; i++) {
      t.gainXp(0.4);
    }
    expect(t.skill, 11);
    final g = Game.newGame(5);
    g.gym.trainers.add(t);
    final s = jsonEncode(g.toJson());
    final back = Game.fromJson(jsonDecode(s) as Map<String, dynamic>);
    final t2 = back.gym.trainers.firstWhere((x) => x.id == 77);
    expect(t2.spec, t.spec);
    expect(t2.temper, t.temper);
    expect(t2.teaches, t.teaches);
    expect(jsonEncode(back.toJson()), s);
  });
}
