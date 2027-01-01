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

TennisMatch _new(int seed, {int landed = 0, Shot? foeArt, bool foeRead = false}) =>
    TennisMatch(_p, _o, random: Random(seed), signatures: Shot.values.where((s) => s.signature).toList(), stages: {for (final s in Shot.values) if (s.signature) s: Shot.stageAt(landed)}, foeArt: foeArt, foeRead: foeRead);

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
          expect(p.won, isTrue, reason: '自分の必殺技は、必ず決まる');
          expect(m.surge, 3, reason: '進化した技は、流れが1点長い');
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

  test('必殺技は、進化させるほど勝率を上げ、段階と相手の技の順に向きが合う', () {
    const n = 10000;
    final plain = _rate(n, _new, special: false), first = _rate(n, _new), master = _rate(n, (i) => _new(i, landed: 12));
    final hit = _rate(n, (i) => _new(i, foeArt: Shot.backFlash)), braced = _rate(n, (i) => _new(i, foeArt: Shot.backFlash, foeRead: true));
    // ignore: avoid_print
    print('必殺技 使わない ${(plain * 100).toStringAsFixed(1)} 1段 ${(first * 100).toStringAsFixed(1)} 3段 ${(master * 100).toStringAsFixed(1)} 相手も持つ ${(hit * 100).toStringAsFixed(1)} 見た技 ${(braced * 100).toStringAsFixed(1)}');
    expect(first - plain, inInclusiveRange(-.01, .06));
    expect(master, greaterThan(plain));
    expect(master - first, greaterThan(.02), reason: '進化させても、勝ちが増えない');
    expect(master - plain, lessThan(.15));
    expect(first - hit, inInclusiveRange(-.01, .08));
    expect(braced, greaterThan(hit - .015));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('どのスキルも、1つの技のもとか相性に1度だけ入り、そろえるほど流れが長く強い', () {
    final arts = [for (final s in Shot.values) if (s.signature) s];
    expect([for (final s in arts) ...[s.root!, ...s.mates]]..sort((a, b) => a.index - b.index), Skill.values);
    for (final s in arts) {
      expect(s.mates.every((k) => k.mate == s && k != s.root), isTrue);
      expect([for (final n in [0, 1, 2, 3]) s.link({for (final k in s.mates) k: n})], [0, 1, 2, Shot.linkMost]);
    }
    TennisMatch of(int i, List<Skill> skills) => TennisMatch(_p, _o, random: Random(i), signatures: const [Shot.untouchable], skills: {for (final k in skills) k: 3});
    expect(of(0, Shot.untouchable.mates).flowOf(Shot.untouchable), 5);
    // 同じ2つの★3でも、持っている技に合うほうが強い
    const n = 3000;
    final fit = _rate(n, (i) => of(i, Shot.untouchable.mates)), other = _rate(n, (i) => of(i, Shot.deepBreath.mates));
    // ignore: avoid_print
    print('相性 合う ${(fit * 100).toStringAsFixed(1)} 合わない ${(other * 100).toStringAsFixed(1)}');
    expect(fit - other, inInclusiveRange(.03, .15));
  }, timeout: const Timeout(Duration(minutes: 3)));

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
