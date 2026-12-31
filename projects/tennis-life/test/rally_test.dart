import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/ball.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/rally.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/game/tally.dart';
import 'package:tennis_life/l10n.dart';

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

  test('理由の文と、映す決着が食い違わない', () {
    // 文が言っている終わり方
    for (final (t, won, end) in const [
      ('走って、返して、相手がミスした', true, false), ('詰めてきた相手の横を抜いた', true, true), ('ライン際に決まった', true, true), ('相手の球が、わずかに外れた', true, false), //
      ('前に出た横を、抜かれた', false, true), ('何本打っても終わらず、こちらがミスした', false, false), ('バックを突くと、面がぶれた', true, false), ('短くした球を、強くたたかれた', false, true),
    ]) {
      expect(endingOf(Say(t, ''), won), end, reason: t);
    }
    for (var seed = 0; seed < 60; seed++) {
      final m = TennisMatch(heroes[seed % 4], opponents[seed % opponents.length], random: Random(seed));
      while (m.winner == null) {
        if (m.bench) m.sit(best(m));
        final p = m.drawPoint();
        if (p == null) {
          m.settle(m.drawKey(go: m.moment!.shot != null));
          continue;
        }
        if (endingOf(p.text, p.won) case final clean?) expect(p.strokes.last.end == End.into, clean, reason: '${p.text}');
        m.settle(p);
      }
    }
  });

  test('球の速さと回転は、能力どおりで、人の球の範囲に収まる', () {
    Player at(int v) => Player(const Say('a', 'a'), Style.power, List.filled(8, v));
    for (final k in Kind.values) {
      final low = Arm(at(50)).usual(k), high = Arm(at(95)).usual(k);
      expect(high.kmh, greaterThanOrEqualTo(low.kmh));
      expect(high.rpm, greaterThan(low.rpm));
    }
    expect(Arm(at(61)).usual(Kind.first).kmh, inInclusiveRange(175, 190));
    expect(Arm(at(95), tall: 195).usual(Kind.first, push: 1).kmh, inInclusiveRange(210, 230));
    expect(Arm(at(61)).usual(Kind.second).kmh, lessThan(Arm(at(61)).usual(Kind.first).kmh - 25));
    for (var seed = 0; seed < 40; seed++) {
      final m = TennisMatch(heroes[seed % 4], opponents[seed % opponents.length], random: Random(seed));
      while (m.winner == null) {
        if (m.bench) m.sit(best(m));
        final p = m.drawPoint() ?? m.drawKey(go: false);
        expect(p.strokes.every((s) => s.ball != null), isTrue);
        m.settle(p);
      }
      expect(m.tally.at(Side.me, Stat.topServe), inInclusiveRange(150, 240));
      expect(m.tally.mean(Side.me, Stat.firstKmh, Stat.firsts), lessThanOrEqualTo(m.tally.at(Side.me, Stat.topServe)));
    }
  });

  test('必殺技は、その1球が打ち合いの中に必ずあり、決着と合う', () {
    final rng = Random(9);
    for (final shot in Shot.values.where((s) => s.signature)) {
      for (final (serving, foe) in [for (final a in [true, false]) for (final b in [null, (Shot.runningWinner, 1)]) (a, b)]) {
        if (!shot.fits(serving ? Turn.serving : Turn.receiving)) continue;
        for (final mine in [2, if (foe != null) null]) {
          for (final won in [true, if (mine == null) false]) {
            final s = artRally(shot, won, rng, serving: serving, mine: mine, foe: foe);
            sound(s, won);
            expect(s.where((x) => x.mine && x.art == shot).length, mine == null ? 0 : 1);
            expect(s.where((x) => !x.mine && x.art != null).length, foe == null || mine != null && serving && serveShots.contains(shot) ? 0 : 1);
            expect(s.any((x) => x.art != null && (x.end == End.net || x.end == End.long)), isFalse);
          }
        }
      }
    }
    for (final s in Shot.values.where((s) => s.signature)) {
      for (var i = 0; i < 2; i++) {
        expect(const Ball(Kind.fore, 120, 2800).charged(s, i + 1).rpm, greaterThan(const Ball(Kind.fore, 120, 2800).charged(s, i).rpm));
      }
    }
  });
}
