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

  // 一番狭いもの(小さい iPhone ＋ 文字を大きく)と、ふつうの大きさ
  // 日本語のふつうの大きさも見る(英語のために枠をいじって、日本語を崩していないか)
  for (final (size, big, lang) in const [(Size(667, 375), true, Lang.en), (Size(844, 390), false, Lang.en), (Size(844, 390), false, Lang.ja)]) {
    final label = '${lang.name} ${size.width.toInt()}x${size.height.toInt()}${big ? ' 大きい文字' : ''}';
    testWidgets('溢れない: $label', (t) async {
      setLangForTest(lang);
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = big ? 1.6 : 1.0;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      final problems = <String>[];
      void collect(String where) {
        // 1つの画面で溢れが複数あっても、最初の1つだけが残る(直して回すと次が出る)
        final e = t.takeException();
        if (e != null) problems.add('$where: ${'$e'.split('\n').first}');
      }

      Future<void> open(String name, Widget home, {bool app = false}) async {
        await t.pumpWidget(app
            ? home
            : MaterialApp(
                theme: gmTheme(),
                builder: (context, child) => appMediaClamp(context, TabletScale(child: child!)),
                home: home,
              ));
        for (var i = 0; i < 8; i++) {
          await t.pump(const Duration(milliseconds: 200));
          collect(name);
        }
        await t.pumpWidget(const SizedBox.shrink());
        collect(name);
      }

      final cars = await t.runAsync(() async => {for (final e in states.entries) e.key: e.value()});
      for (final e in cars!.entries) {
        final c = await _with(e.value);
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
    }, timeout: const Timeout(Duration(minutes: 8)));
  }
}
