import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/course.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/text.dart';

void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// 大会の終わりまで遊び、選んだ回数を返す。どの画面でもはみ出しと例外が無いことを見る。
Future<int> _finish(WidgetTester tester) async {
  var choices = 0;
  for (var i = 0; i < 60 && find.text(decisionsHeading).evaluate().isEmpty; i++) {
    final go = find.text(continueLabel), skip = find.text(skipAhead);
    final next = go.evaluate().isNotEmpty ? go : (skip.evaluate().isNotEmpty ? skip : find.byType(InkWell).first);
    if (next != go && next != skip) choices++;
    await tester.ensureVisible(next);
    await tester.pump();
    await tester.tap(next);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  }
  // いちばん下のボタンまで届くか（小さい画面では、送らないと出てこない）
  await tester.scrollUntilVisible(find.text(chooseAgain), 200);
  expect(tester.takeException(), isNull);
  return choices;
}

void main() {
  for (final size in const [Size(320, 568), Size(402, 874), Size(1032, 1376)]) {
    testWidgets('1大会を最後まで遊べる（幅 ${size.width.toInt()}）', (tester) async {
      _size(tester, size);
      await tester.pumpWidget(const GolfLifeApp());
      final start = find.text(startEvent);
      await tester.scrollUntilVisible(start, 200);
      await tester.ensureVisible(start);
      await tester.pump();
      await tester.tap(start);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(await _finish(tester), inInclusiveRange(2, 6));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('いろいろな展開でも止まらない', (tester) async {
    _size(tester, const Size(320, 568));
    for (var s = 0; s < 40; s++) {
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(s),
        home: EventScreen(heroes[s % 4], events[s % 3], random: Random(s)),
      ));
      await _finish(tester);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('どの場面の図も、選ぶ前・成功・失敗を描ける', (tester) async {
    for (final s in scenes) {
      for (final picked in [null, for (var i = 0; i < s.options.length; i++) i]) {
        for (final ok in [true, false]) {
          await tester.pumpWidget(MaterialApp(home: CourseView(scene: s, picked: picked, succeeded: ok)));
          await tester.pump(const Duration(seconds: 2));
          expect(tester.takeException(), isNull, reason: s.id);
        }
      }
    }
  });
}
