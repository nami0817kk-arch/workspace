import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/training.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('任せると、トレーナーが方針・技・減量を決め、月の終わりに報告が来る', () {
    final g = Game.newGame(11);
    final f = g.fighters.first;
    for (final s in f.stats.keys.toList()) {
      f.stats[s] = 12;
      f.ceil[s] = 16;
    }
    g.fixtures.removeWhere((o) => o.fighterId == f.id);
    g.setDelegated(f, true);
    expect(f.plan, isNot(TrainPlan.manual));
    expect(f.learning, isNotNull);
    expect(f.ownBits, 0);
    final notes = <String>[];
    for (var i = 0; i < 4; i++) {
      f.fatigue = 0;
      notes.addAll(g.nextWeek().notes.map((n) => n.ja));
    }
    expect(notes.any((n) => n.contains('の報告：')), isTrue);
  });

  test('任せていても、会長が手で決めた項目はトレーナーが触らない。戻すとまた任せる', () {
    final g = Game.newGame(12);
    final f = g.fighters.first;
    g.setDelegated(f, true);
    g.setCut(f, CutPlan.water);
    expect(f.owns(Fighter.ownCut), isTrue);
    f.walkKg = 80; // 落とす量が多くても
    g.nextWeek();
    expect(f.cutPlan, CutPlan.water);
    g.setDelegated(f, true);
    expect(f.ownBits, 0);
    g.nextWeek();
    if (g.cutKg(f) > 4) expect(f.cutPlan, CutPlan.early);
  });

  test('優しいトレーナーは休みを多く、厳しいトレーナーは少なく組む', () {
    int rests(Temper t) {
      final g = Game.newGame(13);
      final f = g.fighters.first;
      g.fixtures.removeWhere((o) => o.fighterId == f.id);
      final tr = g.trainerOf(f)!;
      final tt = Trainer(id: tr.id, name: tr.name, age: tr.age, focus: tr.focus, skill: tr.skill, salary: tr.salary, fighters: tr.fighters, spec: Spec.mitt, temper: t);
      g.gym.trainers[g.gym.trainers.indexOf(tr)] = tt;
      f.fatigue = 50;
      g.setPlan(f, TrainPlan.balance);
      return f.menu.where((x) => x == Train.rest).length;
    }

    expect(rests(Temper.gentle), greaterThan(rests(Temper.strict)));
  });
}
