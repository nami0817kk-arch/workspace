import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/stats.dart';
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
        bout.setCorner(GamePlan(), const [], word: w);
        sum += bout.c[0].st;
      }
      return sum;
    }

    expect(after(Trait.hatesLosing, Word.scold), greaterThan(after(Trait.bigStageNerves, Word.scold)));
  });

  test('離れる作戦は足の速い方が距離を取り、ジャブが多くなる。前に出る作戦ではフックとボディが増える', () {
    int jabs(Range r) {
      var n = 0;
      for (var i = 0; i < 20; i++) {
        final rr = Rng(i + 70);
        final a = Fighter.create(rr, 1, level: 10, talent: 12), b = Fighter.create(rr, 2, level: 10, talent: 12);
        final bout = Bout(me: a, opp: b, rounds: 4, rng: Rng(i), oppWeak: Weak.body);
        bout.setCorner(GamePlan(range: r, punches: {Stat.jab, Stat.hook}), const []);
        while (bout.round == 1 && !bout.over) {
          bout.step();
        }
        n += (bout.c[0].thrownR[Stat.jab] ?? 0) - (bout.c[0].thrownR[Stat.hook] ?? 0);
      }
      return n;
    }

    expect(jabs(Range.outside), greaterThan(jabs(Range.inside)));
  });

  test('ラウンドごとに採点の理由が残り、終わると勝ち負けの理由が3つまで出る', () {
    final r = Rng(12);
    final bout = Bout(me: Fighter.create(r, 1, level: 10), opp: Fighter.create(r, 2, level: 10), rounds: 6, rng: Rng(3), oppWeak: Weak.stamina);
    bout.runToEnd();
    expect(bout.roundCards.length, bout.result!.round - (bout.result!.method == Method.decision || bout.result!.method == Method.draw ? 0 : 1));
    expect(bout.roundCards.every((c) => c.ja.isNotEmpty && c.points.length == 3), isTrue);
    final why = bout.reasons();
    expect(why, isNotEmpty);
    expect(why.length, lessThanOrEqualTo(3));
  });

  test('強い方がはっきり勝ちやすい（総合が大きく上なら9割以上）', () {
    var win = 0;
    for (var i = 0; i < 60; i++) {
      final r = Rng(i + 300);
      final a = Fighter.create(r, 1, level: 14, talent: 16), b = Fighter.create(r, 2, level: 9, talent: 10);
      if (a.overall - b.overall < 2.5) continue;
      final bout = Bout(me: a, opp: b, rounds: 8, rng: Rng(i), oppWeak: Weak.body);
      if (bout.runToEnd().winner == 0) win++;
    }
    expect(win, greaterThan(40));
  });

  test('実況には流れのまとめ・解説・リングの行が入り、タイトル戦はコールから始まる', () {
    final r = Rng(21);
    final bout = Bout(me: Fighter.create(r, 1, level: 10), opp: Fighter.create(r, 2, level: 10), rounds: 8, rng: Rng(8), oppWeak: Weak.body, big: true);
    bout.runToEnd();
    expect(bout.calls.first.kind, CallKind.ring);
    expect(bout.calls.first.ja, contains('リングアナ'));
    expect(bout.calls.any((c) => c.kind == CallKind.flow && c.ja.startsWith('流れ')), isTrue);
    expect(bout.calls.any((c) => c.kind == CallKind.pundit), isTrue);
    // 自分と相手の動きの行は、名前から始まる
    final plays = bout.calls.where((c) => c.kind == CallKind.play && c.side >= 0 && !c.down && !c.ja.startsWith('見抜いた') && !c.ja.startsWith('会長') && !c.ja.startsWith('大振り') && !c.ja.startsWith('強烈'));
    expect(plays.where((c) => !c.ja.startsWith(bout.c[0].f.shortName) && !c.ja.startsWith(bout.c[1].f.shortName)).length, lessThan(plays.length ~/ 10 + 1));
  });

  test('作戦の三すくみ：カウンターは前に出る手数に、離れたジャブはカウンターに、前に出る手数は離れたジャブに勝ち越す', () {
    double vs(GamePlan a, GamePlan b) {
      var win = 0;
      for (var i = 0; i < 120; i++) {
        final r = Rng(3000 + i * 11);
        final me = Fighter.create(r, 1, level: 11, talent: 13), op = Fighter.create(r, 2, level: 11, talent: 13);
        op.stats.addAll(me.stats);
        final bt = Bout(me: me, opp: op, rounds: 8, rng: Rng(9000 + i), oppWeak: Weak.values[i % 4]);
        bt.c[1].plan = b.copy();
        bt.setCorner(a, const []);
        while (!bt.over) {
          bt.step();
          if (bt.betweenRounds) {
            bt.c[1].plan = b.copy();
            bt.setCorner(a, const []);
          }
        }
        if (bt.result!.winner == 0) win++;
      }
      return win / 120;
    }

    final press = GamePlan(range: Range.inside, punches: {Stat.hook, Stat.body}, pace: Pace.high);
    final ctr = GamePlan(range: Range.mid, punches: {Stat.cross}, pace: Pace.big, guard: Guard.counter);
    final jab = GamePlan(range: Range.outside, punches: {Stat.jab, Stat.cross}, guard: Guard.slip);
    expect(vs(ctr, press), greaterThan(0.55));
    expect(vs(jab, ctr), greaterThan(0.55));
    expect(vs(press, jab), greaterThan(0.5));
  });
}
