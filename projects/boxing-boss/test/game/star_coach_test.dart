import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:flutter_test/flutter_test.dart';

// 2026-12-03「★5なのに最初は弱い」「トレーナーに任せるがめちゃくちゃ」
void main() {
  double avgStart(int star) {
    var s = 0.0;
    for (var i = 0; i < 40; i++) {
      final r = Rng(i + 1);
      s += Fighter.create(r, 1, age: 17, level: 4, talent: starTalent(star, r), recruit: true).overall;
    }
    return s / 40;
  }

  test('入門の子は★が高いほど始めから少し強く、伸びも速い', () {
    expect(avgStart(5) - avgStart(1), greaterThan(0.8)); // 画面の総合で+4以上
    final r = Rng(3);
    final lo = Fighter.create(r, 1, talent: starTalent(1, r)), hi = Fighter.create(r, 2, talent: starTalent(5, r));
    expect(hi.talentGrowth, greaterThan(lo.talentGrowth * 1.5));
  });

  int growWeeks(int star, {bool delegated = false}) {
    final g = Game.newGame(7);
    final r = Rng(11);
    final f = Fighter.create(r, g.nextId++, age: 17, level: 4, talent: starTalent(star, r));
    g.fighters.add(f);
    g.gym.trainers.first.fighters.add(f.id);
    if (delegated) g.setDelegated(f, true);
    final start = f.overall;
    for (var w = 1; w <= 52; w++) {
      g.offers.clear();
      g.fixtures.removeWhere((o) => o.fighterId == f.id);
      g.gym.money = 50000000;
      g.nextWeek();
      if (!g.fighters.contains(f)) break;
    }
    return ((f.overall - start) * 5).round();
  }

  test('1年の伸び：★5は★1よりはっきり伸び、任せると自分で組まないより伸びる', () {
    final s1 = growWeeks(1), s5 = growWeeks(5), s5d = growWeeks(5, delegated: true);
    expect(s5, greaterThan(s1 + 5));
    expect(s5d, greaterThanOrEqualTo(s5));
  });

  test('任せた選手の重点は月に1度だけ決まり、毎週入れ替わらない', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    g.setDelegated(f, true);
    final seen = <int, int>{};
    for (var w = 0; w < 24; w++) {
      g.gym.money = 50000000;
      g.nextWeek();
      if (f.x['dfw'] != null) seen[(f.x['dfw'] as num).toInt()] = (f.x['dfo'] as num).toInt();
      expect(f.plan, TrainPlan.balance);
    }
    final ws = seen.keys.toList()..sort();
    for (var i = 1; i < ws.length; i++) {
      expect(ws[i] - ws[i - 1], greaterThanOrEqualTo(4));
    }
  });
}
