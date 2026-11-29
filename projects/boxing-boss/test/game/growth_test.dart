import 'dart:convert';

import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('強化の練習は能力が15個そろっていて、選んだ1つだけが伸びる', () {
    expect(Train.drills.length, 15);
    for (final s in Stat.values) {
      expect(Train.drillFor(s).drillStat, s);
    }
    final g = Game.newGame(5);
    final f = g.fighters.first;
    for (final s in Stat.values) {
      f.stats[s] = 8;
      f.ceil[s] = 16;
    }
    for (var i = 0; i < 6; i++) {
      g.setMenu(f, i, i == 5 ? Train.rest : Train.dJab);
    }
    expect(f.plan, TrainPlan.manual);
    f.fatigue = 0;
    g.nextWeek();
    expect(f.lastGain.keys.toSet(), {Stat.jab});
    // 同じ回数のミット打ちより、ジャブは強化の方が伸びる
    final g2 = Game.newGame(5);
    final f2 = g2.fighters.first;
    for (final s in Stat.values) {
      f2.stats[s] = 8;
      f2.ceil[s] = 16;
    }
    for (var i = 0; i < 6; i++) {
      g2.setMenu(f2, i, i == 5 ? Train.rest : Train.mitt);
    }
    f2.fatigue = 0;
    g2.nextWeek();
    expect(f.lastGain[Stat.jab]!, greaterThan(f2.lastGain[Stat.jab]!));
  });

  test('方針を選ぶとトレーナーが献立を組み、伸びしろの大きい能力を強化する', () {
    final g = Game.newGame(6);
    final f = g.fighters.first;
    for (final s in Stat.values) {
      f.stats[s] = 10;
      f.ceil[s] = 11;
    }
    f.ceil[Stat.hook] = 17;
    f.fatigue = 0;
    g.fixtures.removeWhere((o) => o.fighterId == f.id);
    g.setPlan(f, TrainPlan.attack);
    expect(f.menu, contains(Train.dHook));
    // 守り中心なら攻めの強化は入らない
    g.setPlan(f, TrainPlan.defense);
    expect(f.menu.where((t) => t.isDrill).every((t) => t.drillStat!.group != StatGroup.attack), isTrue);
    // 疲れていれば休みが増える
    f.fatigue = 80;
    expect(g.autoMenu(f).where((t) => t == Train.rest).length, greaterThanOrEqualTo(3));
    // 曜日を手で直すと「自分で組む」に戻る
    g.setMenu(f, 0, Train.road);
    expect(f.plan, TrainPlan.manual);
  });

  test('伸びは4週ぶん残り、月の終わりに今月の伸びを知らせる。保存しても残る', () {
    final g = Game.newGame(7);
    final f = g.fighters.first;
    g.setPlan(f, TrainPlan.balance);
    final notes = <String>[];
    for (var w = 0; w < 8; w++) {
      f.fatigue = 0;
      f.injuryWeeks = 0;
      g.fixtures.removeWhere((o) => o.fighterId == f.id);
      g.offers.removeWhere((o) => o.fighterId == f.id);
      notes.addAll(g.nextWeek().notes.map((n) => n.ja));
    }
    expect(f.gainLog.length, 4);
    expect(f.recentGain.values.fold<double>(0, (a, v) => a + v), greaterThan(0));
    expect(notes.any((n) => n.contains('今月の伸び')), isTrue);
    final back = Fighter.fromJson(jsonDecode(jsonEncode(f.toJson())) as Map<String, dynamic>);
    expect(back.plan, TrainPlan.balance);
    expect(back.gainLog.length, 4);
    expect(back.menu, f.menu);
  });

  test('古い保存（方針なし）は自分で組んだ献立のまま', () {
    final g = Game.newGame(8);
    final j = g.fighters.first.toJson()..remove('pl');
    final back = Fighter.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
    expect(back.plan, TrainPlan.manual);
  });
}
