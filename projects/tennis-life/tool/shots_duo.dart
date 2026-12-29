// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';
import 'package:tennis_life/match_screen.dart';
import 'package:tennis_life/pass_view.dart';
import 'package:tennis_life/ui.dart';
import 'package:tennis_life/house_view.dart';
import 'package:tennis_life/people_view.dart';
import 'package:tennis_life/year_view.dart';
import 'package:tennis_life/game/junior.dart';

void main() {
  setUpAll(() async {
    Future<void> load(String name, String path) =>
        (FontLoader(name)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())))).load();
    for (final f in ['Medium', 'Black']) {
      await load('TennisText', 'assets/fonts/TennisText-$f.ttf');
    }
    await load('TennisNumber', 'assets/fonts/TennisNumber.ttf');
    await load('MaterialIcons', 'C:/Users/Public/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });
  for (final en in [false]) {
    testWidgets(en ? 'en' : 'ja', (tester) async {
      english = en;
      tester.view.devicePixelRatio = 2;
      // 絵の人の息とまばたきを止めて撮る
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      var hall = <Legend>[];
      Future<void> snap(String n) async {
        await tester.runAsync(() async {
          for (final n in artNames) {
            await precacheImage(AssetImage(artPath(n)), tester.element(find.byType(Scaffold).last));
          }
        });
        await tester.pump();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/duo/${en ? 'en' : 'ja'}_$n.png'));
      }

      /// 表紙の先を撮る。
      Future<void> shot(String n, Season? s, {double width = 402, double height = 874, bool cover = false}) async {
        tester.view.physicalSize = Size(width * 2, height * 2);
        // 実機と同じ、上の黒い所と下の線のぶん
        tester.view.padding = tester.view.viewPadding = height < 600 ? const FakeViewPadding(top: 40) : const FakeViewPadding(top: 118, bottom: 68);
        await tester.pumpWidget(TennisLifeApp(key: UniqueKey(), saved: s, save: (_) {}, hall: hall));
        await tester.pump();
        if (!cover) await tester.tap(find.byType(NextButton).first);
        await tester.pump(const Duration(seconds: 1));
        await snap(n);
      }

      Future<void> press(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }



      Season fresh() => Season(heroes.first, coach: Coach.mira, goal: Goal.title, random: Random(5))..talk = null;
      Future<void> view(String n, Widget w) async {
        tester.view.physicalSize = const Size(804, 1748);
        tester.view.padding = tester.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
        await tester.pumpWidget(MaterialApp(key: UniqueKey(), theme: appTheme, home: w));
        await tester.pump(const Duration(seconds: 1));
        await snap(n);
      }
      Season at(int year) {
        final s = fresh()..year = year;
        dressAs(s.me, s.age.toDouble());
        return s;
      }
      for (final (w, id) in [(Who.mother, null), (Who.coach, null), (Who.noa, null), (Who.aki, 'aki_parcel'), (Who.trainer, null)]) {
        final t = [...talks, ...hearts].firstWhere((t) => id == null ? t.who == w && !t.junior : t.id == id);
        await shot('a_${w.name}', fresh()..talk = t);
      }
      final t0 = Season.child(const Me(family: Say('高瀬', 'Takase'), given: Say('凛', 'Rin'), likes: Surface.clay, spurt: 13), childOf(Spark.wall, Hand.right, Surface.clay), random: Random(4));
      if (t0.talk != null) await shot('a_kid', t0);
      await shot('a_35', at(17)..talk = talks.firstWhere((t) => t.who == Who.trainer && !t.junior));
      var i = 0;
      for (final h in [House.room, House.town, House.sea, House.old, House.hill]) {
        final s = at(i++ * 4)..house = h;
        await view('b_${h.name}', HouseView(s, onBack: () {}, change: (f) => f(), usd: (v) => '\$$v'));
      }
      final hs = at(8)..house = House.sea..love = Who.aki..told.add('aki_home');
      await view('b_hers', HouseView(hs..house = House.hers, onBack: () {}, change: (f) => f(), usd: (v) => '\$$v'));
      for (final m in ['車', '思い出', '服']) {
        await view('c_$m', HouseView(at(8), onBack: () {}, change: (f) => f(), usd: (v) => '\$$v'));
        await press(find.text(m));
        await snap('c_$m');
      }
      final ts = at(8)..told.addAll(['aki_meet'])..ritual = Ritual.bounce;
      await view('d_map', TownView(ts, onBack: () {}));
      for (final p in ['広場', '実家', '町のパン屋', '町のコート', '治療室']) {
        await view('d_$p', TownView(ts, onBack: () {}));
        if (find.text(p).evaluate().isEmpty) continue;
        await press(find.text(p));
        await snap('d_$p');
      }
      final os = at(8);
      await view('e_off', OffView(os, onDone: (_) {}));
      for (final o in os.offers) {
        await view('e_${o.name}', OffView(os, onDone: (_) {}));
        await press(find.text('${o.label}'));
        await snap('e_${o.name}');
      }
      for (final k in [Snap.win, Snap.bitter, Snap.rival, Snap.gift]) {
        await view('f_${k.name}', PhotoView(Photo(k, 24, 2, 0, const Say('写真の文。', 'Photo.')), count: '1/3', last: false, onNext: () {}));
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
