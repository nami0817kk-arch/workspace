import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/coaching.dart';
import 'package:boxing_boss/game/craft.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/form.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/peak.dart';
import 'package:boxing_boss/game/review.dart';
import 'package:boxing_boss/game/routine.dart';
import 'package:boxing_boss/game/training.dart';
import 'package:boxing_boss/game/visits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('慣れ：同じ練習の4回目0.8倍・5回目0.6倍（練習の虫は1回遅い）。並びの相性', () {
    final g = Game.newGame(3);
    final f = g.fighters.first..traits.clear();
    expect(habitMult(f, 3), 1.0);
    expect(habitMult(f, 4), 0.8);
    expect(habitMult(f, 5), 0.6);
    f.traits.add(Trait.gymRat);
    expect(habitMult(f, 4), 1.0);
    expect(comboOf(Train.mitt, Train.spar).$1, 1);
    expect(comboOf(Train.spar, Train.spar).$1, -1);
    // 腕の良いトレーナーは、スパーを2日続けない
    final t = Trainer.random(g.rng, 999, skill: 16);
    final out = arrangeWeek([Train.spar, Train.spar, Train.road, Train.mitt, Train.rest, Train.rest], t);
    for (var d = 1; d < 6; d++) {
      expect(out[d] == Train.spar && out[d - 1] == Train.spar, isFalse);
    }
  });

  test('トレーナー：1人が見るのは3人まで。見る人数と指導で伸びが変わる。雇える数は建物で決まる', () {
    final g = Game.newGame(4);
    final t = g.gym.trainers.first;
    expect(t.fighters.length, lessThanOrEqualTo(3));
    expect(g.coachCap, 2);
    final f = g.fighters.first;
    final m3 = g.coachMult(f);
    t.fighters
      ..clear()
      ..add(f.id);
    expect(g.coachMult(f), greaterThan(m3));
    expect(Trainer.keys.every((k) => t.a(k) >= 1 && t.a(k) <= 20), isTrue);
    final extra = g.fighters[1];
    t.fighters.addAll([extra.id, g.fighters[2].id]);
    final other = Trainer.random(g.rng, 1000);
    g.gym.trainers.add(other);
    final newbie = Fighter.create(g.rng, 5000, age: 20, level: 4, talent: 10);
    g.fighters.add(newbie);
    expect(g.assign(newbie, t), isFalse); // 手いっぱい
    expect(g.assign(newbie, other), isTrue);
  });

  test('調子・仕上がり・技の段階・出稽古・週評・セコンド', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    f.x['fm'] = 2;
    expect(f.formMult, 1.15);
    f.x['fp'] = 1;
    expect(f.formMult, closeTo(1.495, 0.001));
    f.x['pk'] = 90;
    expect(g.peakEffect(f).$1, 0.02);
    f.x['pk'] = 50;
    expect(g.peakEffect(f).$1, -0.02);
    f.techs.add(Tech.values.first);
    f.x['tq'] = {Tech.values.first.name: {'p': 0, 'l': 0}};
    expect(f.techStage(Tech.values.first), 1);
    f.x['tq'] = {Tech.values.first.name: {'p': 0, 'l': 8}};
    expect(f.techStage(Tech.values.first), 3);
    expect(techMult(f, Tech.values.first), 1.25);
    g.gym.money = 1000000;
    g.goVisit(f, Visit.near);
    expect(g.visitOf(f), Visit.near);
    expect(g.visitBlock(f, Visit.elite), isNotNull);
    g.nextWeek();
    expect(f.weekReview, isNotEmpty);
    final t = g.trainerOf(f)!;
    t.ab['corner'] = 18;
    expect(g.cornerPenalty(f), lessThanOrEqualTo(0));
    t.ab['corner'] = 4;
    expect(g.cornerPenalty(f), greaterThan(0.012));
    g.delegateAll(f);
    expect(f.delegated && f.cornerDelegated, isTrue);
  });

  test('試合で伸びる：試合のあと、使った能力が伸びて結果の画面に出る', () {
    final g = Game.newGame(6);
    for (var i = 0; i < 40 && g.fighters.every((f) => fightGains(f).isEmpty); i++) {
      for (final o in [...g.offers]) {
        g.acceptOffer(o);
      }
      g.nextWeek();
    }
    expect(g.fighters.any((f) => fightGains(f).isNotEmpty), isTrue);
  });
}
