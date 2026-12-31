import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/hissatsu_view.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/zukan_view.dart';

const _p = Player(Say('a', 'a'), Style.power, [60, 60, 60, 60, 60, 60, 60, 60]);
const _o = Opponent(_p, Surface.hard, Say('', ''), Say('', ''), id: 3);

TennisMatch _new(int seed, {int landed = 0, Shot? foeArt, bool foeRead = false, Shot? readShot}) =>
    TennisMatch(_p, _o, random: Random(seed), signatures: Shot.values.where((s) => s.signature).toList(), stages: {for (final s in Shot.values) if (s.signature) s: Shot.stageAt(landed)}, ready: {for (final s in Shot.values) if (s.signature && Shot.steps.contains(landed + 1)) s}, foeArt: foeArt, foeRead: foeRead, readShot: readShot);

/// 作戦は替えずに最後まで。[special] なら、最初に出せる所で必殺技を出す。
void _play(TennisMatch m, {required bool special}) {
  while (m.winner == null) {
    if (m.bench) m.sit(m.my);
    final p = m.drawPoint();
    if (p != null) {
      m.settle(p);
    } else if (m.moment case final k?) {
      m.settle(m.drawKey(go: k.shot != null, special: special && m.canSpecial));
    }
  }
}

double _rate(int n, TennisMatch Function(int) of, {bool special = true}) {
  var won = 0;
  for (var i = 0; i < n; i++) {
    final m = of(i);
    _play(m, special: special);
    if (m.winner == Side.me) won++;
  }
  return won / n;
}

void main() {
  test('必殺技は1試合に1回。流れは2点で消え、途中から計算し直しても同じ', () {
    var used = 0;
    for (var i = 0; i < 60; i++) {
      final m = _new(i, landed: 5, foeArt: Shot.backFlash);
      var last = 0;
      while (m.winner == null) {
        if (m.bench) m.sit(Tactic(scheme: Scheme.values[i % 5]));
        final p = m.drawPoint() ?? m.drawKey(go: m.moment!.shot != null, special: m.canSpecial);
        final before = m.surge;
        m.settle(p);
        if (p.special) {
          used++;
          expect(m.surge, p.won ? 2 : -2);
          expect(m.specialUsed, isTrue);
        } else if (!p.key) {
          expect(m.surge.abs(), max(0, before.abs() - 1));
        }
        last++;
      }
      expect(last, greaterThan(40));
      final again = _new(i, landed: 5, foeArt: Shot.backFlash)..replay(m.moves);
      // 記録は最後に決めた所まで。残りの点は同じ乱数で続く
      while (again.winner == null) {
        again.settle(again.drawPoint()!);
      }
      expect([again.scoreText, again.landed, again.foeShown], [m.scoreText, m.landed, m.foeShown]);
    }
    expect(used, inInclusiveRange(50, 60));
  });

  test('必殺技は試合を少しだけ動かし、段階と相手の技の順に向きが合う', () {
    const n = 4000;
    final plain = _rate(n, _new, special: false), first = _rate(n, _new), master = _rate(n, (i) => _new(i, landed: 12));
    final hit = _rate(n, (i) => _new(i, foeArt: Shot.backFlash)), braced = _rate(n, (i) => _new(i, foeArt: Shot.backFlash, foeRead: true));
    // ignore: avoid_print
    print('必殺技 使わない ${(plain * 100).toStringAsFixed(1)} 1段 ${(first * 100).toStringAsFixed(1)} 3段 ${(master * 100).toStringAsFixed(1)} 相手も持つ ${(hit * 100).toStringAsFixed(1)} 見た技 ${(braced * 100).toStringAsFixed(1)}');
    expect(first - plain, inInclusiveRange(-.01, .06));
    expect(master, greaterThan(plain));
    expect(master - plain, lessThan(.08));
    expect(first - hit, inInclusiveRange(-.01, .08));
    expect(braced, greaterThan(hit - .015));
  });

  test('技は8つとも3つの違う名前を持ち、決めた回数は保存しても残る', () {
    final all = [for (final s in Shot.values) if (s.signature) ...s.arts.map((a) => a.ja)];
    expect(all.toSet().length, 24);
    final s = Season(heroes[0], random: Random(1))
      ..mastery = {Shot.runningWinner: 5}
      ..stages = {Shot.runningWinner: 1}
      ..seenArts = {100};
    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.stageOf(Shot.runningWinner), 1);
    expect(back.seenArts, {100});
  });

  test('試合の中で決めた回数で、その場で次の技にひらめく', () {
    var sparked = 0;
    for (var i = 0; i < 80; i++) {
      final m = _new(i, landed: Shot.steps[0] - 1);
      while (m.winner == null) {
        if (m.bench) m.sit(m.my);
        final p = m.drawPoint();
        if (p != null) {
          m.settle(p);
          continue;
        }
        final s = m.moment!.shot, was = s == null ? 0 : m.stageOf(s), ready = s != null && m.sparks(s), q = m.drawKey(go: s != null);
        m.settle(q);
        if (s == null) continue;
        expect(m.stageOf(s) > was, ready && q.won);
        if (m.stageOf(s) > was) sparked++;
      }
    }
    expect(sparked, greaterThan(40));
  });

  test('ノアに見切られた技は決まりにくく、保存しても残る', () {
    (double, Shot) chance(Shot? read) {
      final m = _new(3, readShot: read);
      while (!m.canSpecial) {
        if (m.bench) m.sit(m.my);
        if (m.drawPoint() case final p?) {
          m.settle(p);
        } else if (!m.canSpecial) {
          m.settle(m.drawKey(go: false));
        }
      }
      var won = 0;
      for (var i = 0; i < 4000; i++) {
        if (m.drawKey(go: true, special: true).won) won++;
      }
      return (won / 4000, m.moment!.shot!);
    }

    final (free, shot) = chance(null);
    expect(free - chance(shot).$1, inInclusiveRange(.03, .13));
    final s = Season(heroes[0], random: Random(1))
      ..noaRead = Shot.stepIn
      ..noaUp = 1;
    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect((back.noaRead, back.noaUp), (Shot.stepIn, 1));
  });

  testWidgets('図鑑は、見つけたものだけ名前を出し、技は押すと見られる', (t) async {
    t.view.physicalSize = const Size(390 * 3, 6000 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: ZukanView({'art:runningWinner:0', 'knack:clay', 'nick:grass'})));
    expect(find.text('火走り'), findsOneWidget);
    expect(find.text('炎の尾'), findsNothing);
    expect(find.text('土の鬼'), findsOneWidget);
    expect(find.text('芝の上の風'), findsOneWidget);
    expect(find.text('3 / ${ZukanView.total}'), findsOneWidget);
    await t.tap(find.text('火走り'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(Hissatsu), findsOneWidget);
    await t.tap(find.byType(Hissatsu));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(ZukanView), findsOneWidget);
  });

  testWidgets('必殺技の絵は、終わるか押すと1度ずつ先へ進む', (t) async {
    for (final s in Shot.values.where((s) => s.signature)) {
      var done = 0;
      await t.pumpWidget(MaterialApp(home: Hissatsu(s, 2, key: ValueKey(s), done: () => done++)));
      await t.pump(const Duration(milliseconds: 900));
      await t.tap(find.byType(Hissatsu));
      expect(done, 1);
      await t.pump(const Duration(seconds: 3));
      expect(t.takeException(), isNull);
    }
  });
}
