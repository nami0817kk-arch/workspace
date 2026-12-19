/// 英語の画面が横にも縦にも溢れないか(2026-12-19、1.1.0)。
///
/// 英語は日本語より語が長いので、日本語で収まっていた枠を踏み抜く(選手キャリアで9か所出た)。
/// 主な画面を英語で、横画面の小さい iPhone(667x375)とふつう(844x390)、文字を大きくした設定で開き、
/// 溢れ(RenderFlex overflowed)を1つ残らず集めて落とす。
library;

import 'dart:math';

import 'package:basketball_career/gm/bot.dart';
import 'package:basketball_career/gm/career.dart';
import 'package:basketball_career/l10n/lang.dart';
import 'package:basketball_career/ui/app.dart';
import 'package:basketball_career/ui/gm/hub_screen.dart';
import 'package:basketball_career/ui/gm/inbox_screen.dart';
import 'package:basketball_career/ui/gm/style.dart';
import 'package:basketball_career/ui/gm_controller.dart';
import 'package:basketball_career/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../monetization_test.dart' as mt;

Future<GmController> _with(Career? car) async {
  SharedPreferences.setMockInitialValues({});
  final c = GmController(prefs: await SharedPreferences.getInstance(), seedSource: Random(7));
  if (car != null) {
    c.setCareer(car);
    c.pending.clear();
  }
  return c;
}

Career _until(Career c, bool Function(Career) done) {
  var g = 0;
  while (!done(c) && g++ < 600) {
    if (c.phase == Phase.seasonEnd) c.fired = false;
    botStep(c);
  }
  return c;
}

void main() {
  setUp(() => setLangForTest(Lang.en));
  tearDown(() => setLangForTest(Lang.ja));

  // 局面ごとに、どの画面を開くか
  final states = <String, Career Function()>{
    'preseason': () => careerAt(2, 20),
    'season': () => careerAt(3, 12)
      ..startSeason()
      ..playBlock(),
    'seasonEnd': () => _until(careerAt(4, 5), (c) => c.phase == Phase.seasonEnd),
    'draft': () => _until(careerAt(5, 28), (c) => c.phase == Phase.draft),
    'contracts': () => _until(careerAt(6, 9), (c) => c.phase == Phase.contracts),
    'playoffs': () => _until(careerAt(7, 3), (c) => c.phase == Phase.playoffs),
  };

  for (final size in const [Size(667, 375), Size(844, 390)]) {
    for (final big in [false, true]) {
      final label = '${size.width.toInt()}x${size.height.toInt()}${big ? ' 大きい文字' : ''}';
      testWidgets('英語で溢れない: $label', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = big ? 1.6 : 1.0;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

        final problems = <String>[];
        final old = FlutterError.onError;
        var where = '';
        FlutterError.onError = (d) => problems.add('$where: ${d.exceptionAsString().split('\n').first}');
        addTearDown(() => FlutterError.onError = old);

        Future<void> open(String name, Widget home, {bool app = false}) async {
          where = name;
          await t.pumpWidget(app ? home : MaterialApp(
            theme: gmTheme(),
            builder: (context, child) => appMediaClamp(context, TabletScale(child: child!)),
            home: home,
          ));
          for (var i = 0; i < 8; i++) {
            await t.pump(const Duration(milliseconds: 200));
          }
          // 画面を出し直すたびに前の木を片付ける(タイマーの持ち越しを避ける)
          await t.pumpWidget(const SizedBox.shrink());
        }

        for (final e in states.entries) {
          final car = e.value();
          final c = await _with(car);
          for (var tab = 0; tab < 5; tab++) {
            if (e.key == 'draft' && tab > 0) continue;
            await open('${e.key} tab$tab', HubScreen(c: c, initialTab: tab));
          }
          await open('${e.key} inbox', InboxScreen(c: c));
        }
        final (money, _, _) = await mt.open();
        await open('settings', SettingsScreen(money: money));
        await open('title', BasketballCareerApp(controller: await _with(null)), app: true);

        expect(problems, isEmpty, reason: problems.join('\n'));
      });
    }
  }
}
