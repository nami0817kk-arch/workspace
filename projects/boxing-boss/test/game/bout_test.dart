import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('結果だけで進めると、山場で止まり、続けると最後まで決着する', () {
    var stops = 0;
    for (var i = 0; i < 60; i++) {
      final r = Rng(i + 3);
      final a = Fighter.create(r, 1, level: 9, talent: 12), b = Fighter.create(r, 2, level: 9, talent: 12);
      final bout = Bout(me: a, opp: b, rounds: 8, rng: Rng(i + 1), oppWeak: Weak.body, coachAbsent: true);
      while (bout.runUntilDrama()) {
        stops++;
        expect(bout.over, isFalse);
      }
      if (!bout.over) bout.runToEnd();
      expect(bout.result, isNotNull);
    }
    expect(stops, greaterThan(10));
  });

  test('様子と採点の見立ては文で出る（数字を出さない）', () {
    final r = Rng(4);
    final bout = Bout(me: Fighter.create(r, 1), opp: Fighter.create(r, 2), rounds: 6, rng: Rng(9), oppWeak: Weak.chin);
    while (!bout.betweenRounds && !bout.over) {
      bout.step();
    }
    expect(bout.mySigns(), isNotEmpty);
    expect(bout.scoreRead(), contains('見立て'));
  });

  test('負けず嫌いには叱るのが効き、大舞台で固まる選手には逆効果', () {
    double after(Trait t, Word w) {
      var sum = 0.0;
      for (var i = 0; i < 40; i++) {
        final r = Rng(i + 50);
        final a = Fighter.create(r, 1)..trust = 80;
        a.traits
          ..clear()
          ..add(t);
        final bout = Bout(me: a, opp: Fighter.create(r, 2), rounds: 6, rng: Rng(i), oppWeak: Weak.body);
        bout.c[0].st = 50;
        bout.setCorner(Tactic.jab, Target.mix, const [], word: w);
        sum += bout.c[0].st;
      }
      return sum;
    }

    expect(after(Trait.hatesLosing, Word.scold), greaterThan(after(Trait.bigStageNerves, Word.scold)));
  });
}
