// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/course.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/text.dart';

void main() {
  setUpAll(() async {
    final font = File('../boxing-boss/assets/fonts/NotoSansJP-Regular.ttf').readAsBytesSync();
    await (FontLoader('Shot')..addFont(Future.value(ByteData.sublistView(font)))).load();
  });

  Future<void> shot(String n) => expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/$n.png'));

  testWidgets('画面', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(804, 1748);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GolfLifeApp(fontFamily: 'Shot'));
    await shot('1_setup');
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => EventScreen(heroes[1], events[0], random: Random(7))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 1000));
    await shot('2_play');
    var n = 0;
    while (find.text(playAgain).evaluate().isEmpty) {
      final go = find.text(continueLabel), skip = find.text(skipAhead);
      final choosing = go.evaluate().isEmpty && skip.evaluate().isEmpty;
      if (choosing) await shot('3_moment$n');
      final next = go.evaluate().isNotEmpty ? go : (skip.evaluate().isNotEmpty ? skip : find.byType(InkWell).first);
      await tester.ensureVisible(next);
      await tester.pump();
      await tester.tap(next);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      if (choosing) await shot('4_result${n++}');
    }
    await shot('5_summary');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('全部の場面の図', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1500, 1140);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: GridView.count(crossAxisCount: 5, childAspectRatio: 300 / 380, children: [
        for (final s in scenes) Padding(padding: const EdgeInsets.all(4), child: CourseView(scene: s)),
      ]),
    ));
    await shot('0_scenes');
  });
}
