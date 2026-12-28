import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/rally.dart';

import 'opponents.dart';
import 'readers.dart';

/// 決着まで交互に打ち、決めた側と得点が合っているか。
void sound(List<Stroke> s, bool won) {
  for (final (i, a) in s.indexed) {
    final last = i == s.length - 1;
    // 途中で終わってよいのは、もう1本打てる1本目のサーブだけ
    if (!last) expect(a.end == End.on || (a.serve && a.end != End.into && s[i + 1].serve && s[i + 1].mine == a.mine && i == 0), isTrue);
    if (!last && a.end == End.on) expect(s[i + 1].mine, !a.mine);
    if (last) expect(a.end, isNot(End.on));
  }
  expect((s.last.end == End.into) == s.last.mine, won);
}

void main() {
  test('選んだ打ち方は、向きの合った順で決着し、多くはその1打で決まる', () {
    final rng = Random(3);
    for (final turn in Turn.values) {
      for (final shot in Shot.values) {
        if (!shot.fits(turn)) continue;
        // サーブは自分のサーブの場面でだけ選べる
        if (turn != Turn.serving && serveShots.contains(shot) && shot != Shot.deepBreath) continue;
        for (var n = 0; n < 200; n++) {
          for (final won in [true, false]) {
            for (final second in [false, true]) {
              final s = rallyOf(shot, won, rng, turn: turn, second: second);
              sound(s, won);
              expect(s.first.mine, isTrue);
              expect(s.first.serve, turn == Turn.serving);
              expect(s.every((e) => '${e.text}'.isNotEmpty), isTrue);
              if (second) expect(s.where((e) => e.serve).length, lessThan(2), reason: '2本目を外したら終わり');
            }
          }
        }
      }
    }
    double direct(Shot s, Turn t) => [for (var n = 0; n < 1000; n++) rallyOf(s, true, rng, turn: t)].where((r) => r.length == 1).length / 1000;
    expect(direct(Shot.bigServe, Turn.serving), greaterThan(.5));
    expect(direct(Shot.line, Turn.any), greaterThan(.5));
    expect(direct(Shot.attackReturn, Turn.receiving), greaterThan(.5));
    expect(direct(Shot.untouchable, Turn.serving), 1);
  });

  test('ふつうの1点は必ずサーブから始まり、打つ側は得点の合計で左右が替わる', () {
    final rng = Random(5);
    for (var n = 0; n < 3000; n++) {
      final won = rng.nextBool(), server = rng.nextBool(), s = pointOf(won, server, rng, length: n % 7);
      sound(s, won);
      expect((s.first.serve, s.first.mine), (true, server));
      expect(s.length, lessThan(8));
      expect(pointOf(server, server, rng, ace: true).single.end, End.into);
      expect(pointOf(!server, server, rng, fault: true).every((e) => e.serve && e.mine == server), isTrue);
    }
    for (var seed = 0; seed < 200; seed++) {
      final m = TennisMatch(heroes.first, opponents.first, random: Random(seed));
      while (m.winner == null) {
        if (m.bench) m.sit(best(m));
        final before = (m.myPoints, m.foePoints), p = m.drawPoint() ?? m.drawKey(go: m.moment!.shot != null);
        sound(p.strokes, p.won);
        expect((m.myPoints, m.foePoints), before, reason: '決着まで得点は動かない');
        expect((p.server, p.advantage), (m.server, (before.$1 + before.$2).isOdd));
        m.settle(p);
      }
      expect(m.sets.length, inInclusiveRange(2, 3));
    }
  });
}
