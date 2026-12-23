// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';

void main() {
  setUpAll(() async {
    Future<void> load(String name, String path) =>
        (FontLoader(name)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())))).load();
    await load('Shot', '../boxing-boss/assets/fonts/NotoSansJP-Regular.ttf');
    await load('MaterialIcons', 'C:/Users/Public/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });
  for (final en in [false, true]) {
    testWidgets(en ? 'en' : 'ja', (tester) async {
      english = en;
      tester.view.devicePixelRatio = 2;
      Future<void> shot(String n, Season? s, {double height = 874}) async {
        tester.view.physicalSize = Size(804, height * 2);
        await tester.pumpWidget(TennisLifeApp(key: UniqueKey(), saved: s, save: (_) {}, fontFamily: 'Shot'));
        await tester.pump(const Duration(seconds: 1));
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${en ? 'en' : 'ja'}_$n.png'));
      }

      await shot('1_start', null);
      final s = Season(heroes.first, random: Random(5));
      await shot('2_plan', s, height: 1250);
      s.plan(Practice.forehand, s.events.first);
      await shot('3_next', s);
      while (!s.run!.over) {
        s.skip();
      }
      await shot('4_result', s);
      while (!s.finished) {
        if (s.run == null) {
          s.plan(Practice.rest, s.injured ? null : s.events.first);
        } else {
          s.run!.over ? s.leave() : s.skip();
        }
      }
      await shot('5_end', s, height: 1250);
      await shot('6_injured', Season(heroes.first)..injured = true);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
