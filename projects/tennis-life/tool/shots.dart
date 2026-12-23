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
import 'package:tennis_life/ui.dart';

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
      await tester.tap(find.text(tr('コーチを選ぶ', 'Choose a coach')));
      await tester.pump();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${en ? 'en' : 'ja'}_1b_coach.png'));
      await tester.tap(find.text(tr('目標を決める', 'Set a goal')));
      await tester.pump();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${en ? 'en' : 'ja'}_1c_goal.png'));

      Season fresh() => Season(heroes.first, coach: Coach.mira, goal: Goal.title, random: Random(5));
      await shot('2_plan', fresh(), height: 1800);
      final rich = fresh()
        ..results = [(-1, 700)]
        ..money = 30000
        ..flaw = Ability.backhand
        ..flawLeft = 5
        ..exposure = 2
        ..form = 1.2
        ..deal = Deal(90, 3);
      await shot('2b_rich', rich, height: 2000);
      final s = fresh();
      s.plan(Practice.forehand, s.stops.first);
      await shot('3_next', s);

      await tester.tap(find.text(tr('試合をする', 'Play the match')));
      for (var i = 0; i < 40 && find.text(tr('結果へ', 'Skip to the result')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 750));
        if (find.byType(Tile).evaluate().isNotEmpty && find.text(tr('試合をする', 'Play the match')).evaluate().isEmpty) {
          await tester.pump(const Duration(seconds: 1));
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${en ? 'en' : 'ja'}_m1.png'));
          await tester.tap(find.byType(InkWell).first);
          await tester.pump();
        }
      }
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 1010));
        await tester.pump(const Duration(milliseconds: 700));
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${en ? 'en' : 'ja'}_m${i + 2}.png'));
      }

      var card = false;
      while (!s.finished) {
        if (s.cards.isNotEmpty) {
          if (!card) await shot('4_card', s);
          card = true;
          s.cards.clear();
        } else if (s.run != null) {
          if (s.run!.over && s.slot == 0) await shot('4b_result', s);
          s.run!.over ? s.leave() : s.skip();
        } else if (s.story != null) {
          s.answer(true);
        } else if (s.out > 0) {
          s.plan(Practice.rest, null);
        } else if (s.needsCare) {
          s.decideCare(Care.guard);
        } else {
          s.plan(s.flaw != null ? Practice.flaw : Practice.rest, s.canPay(s.stops.first) ? s.stops.first : null);
        }
      }
      s
        ..cards.clear()
        ..trophies.add(calendar[3].$2.first.title);
      await shot('5_end', s, height: 1700);
      await shot('6_story', fresh()..story = Story.sponsor);
      await shot('7_care', fresh()..pain = Body.shoulder);
      await shot('8_out', fresh()
        ..pain = Body.knee
        ..out = 4
        ..comingBack = true
        ..protectedRank = 231);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
