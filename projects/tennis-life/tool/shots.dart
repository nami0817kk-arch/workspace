// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';

void main() {
  setUpAll(() async {
    final font = File('../boxing-boss/assets/fonts/NotoSansJP-Regular.ttf').readAsBytesSync();
    await (FontLoader('Shot')..addFont(Future.value(ByteData.sublistView(font)))).load();
  });
  for (final en in [false, true]) {
    testWidgets(en ? 'en' : 'ja', (tester) async {
      english = en;
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(804, 1748);
      Future<void> shot(String n) =>
          expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${en ? 'en' : 'ja'}_$n.png'));
      await tester.pumpWidget(const TennisLifeApp(fontFamily: 'Shot'));
      await shot('1_setup');
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      nav.push(MaterialPageRoute<void>(builder: (_) => MatchScreen(heroes.first, opponents.first, random: Random(3))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      await shot('2_play');
      await tester.tap(find.byType(TextButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await shot('3_moment');
      await tester.tap(find.byType(InkWell).first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await shot('4_result');
      while (find.byType(TextButton).evaluate().isEmpty || find.byType(FilledButton).evaluate().isEmpty) {
        final f = find.byType(FilledButton), s = find.byType(TextButton);
        final next = f.evaluate().isNotEmpty ? f : (s.evaluate().isNotEmpty ? s : find.byType(InkWell).at(1));
        await tester.ensureVisible(next);
        await tester.pump();
        await tester.tap(next);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      await shot('5_summary');
      await tester.pumpWidget(const SizedBox());
    });
  }
}
