// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
// HEIR=1 を付けると、母から継いだ2代目の女の子で撮る。SEED で展開が変わる。
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/course.dart';
import 'package:golf_life/end.dart';
import 'package:golf_life/game/career.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/name.dart';
import 'package:golf_life/play.dart';
import 'package:golf_life/season_view.dart';
import 'package:golf_life/swing.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:golf_life/year.dart';

import '../test/career_test.dart' as auto;

void main() {
  setUpAll(() async {
    PaintingBinding.instance.imageCache.maximumSizeBytes = 1 << 30;
    for (final (name, path) in [
      ('Shot', '../boxing-boss/assets/fonts/NotoSansJP-Regular.ttf'),
      ('ShipporiMincho', 'assets/fonts/ShipporiMinchoB1-ExtraBold.ttf'),
      ('MaterialIcons', '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'),
    ]) {
      await (FontLoader(name)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())))).load();
    }
  });

  var n = 0;
  final arts = [for (final f in Directory('assets/art').listSync()) f.uri.pathSegments.last];

  Future<void> warm(WidgetTester tester) async {
    await tester.runAsync(() async {
      await CourseArt.load();
      final c = tester.element(find.byType(Scaffold).first);
      for (final m in Move.values) {
        for (final g in const ['m', 'f']) {
          await SwingView.load('${m.name}_$g');
        }
      }
      for (final a in ['woods', 'sea', 'links']) {
        await SwingView.load(a);
      }
      for (final a in arts) {
        if (c.mounted) await precacheImage(AssetImage('assets/art/$a'), c);
      }
    });
    await tester.pumpAndSettle();
  }

  Future<void> shot(String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${'${n++}'.padLeft(2, '0')}_$name.png'));

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  }

  Finder within(Type a, Type b) => find.descendant(of: find.byType(a), matching: find.byType(b));
  bool shown(Finder f) => f.evaluate().isNotEmpty;

  for (final (label, size) in const [('m', Size(402, 874)), ('se', Size(320, 568)), ('pad', Size(1032, 1376))]) {
    testWidgets('画面 $label', (tester) async {
      n = 0;
      tester.view.devicePixelRatio = label == 'pad' ? 1 : 2;
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const GolfLifeApp(fontFamily: 'Shot'));
      await warm(tester);
      await shot('${label}_title');
      await tester.pumpWidget(GolfLifeApp(key: UniqueKey(), fontFamily: 'Shot', home: FirstBall(random: Random(3))));
      await tester.pumpAndSettle();
      await shot('${label}_first');
      await tap(tester, find.text(childTexts[0][1]));
      await shot('${label}_firstball');
      await tap(tester, find.byType(SwingView));
      await shot('${label}_firstsay');

      const parent = Legacy(gen: 0, female: true, kind: 1, wins: 2, majors: 0, caddie: 1, money: 900, child: true, traits: [10, 4], line: [[1, 2, 0]], tree: [['水野', '文子', 1, 0, 2, 3, 24]]);
      final heir = Platform.environment['HEIR'] == '1';
      await tester.pumpWidget(GolfLifeApp(key: UniqueKey(), fontFamily: 'Shot', home: HeroScreen(random: Random(3), legacy: parent)));
      await tester.pumpAndSettle();
      await shot('${label}_heir');
      final rng = Random(int.parse(Platform.environment['SEED'] ?? '4')), hero = Hero.roll(rng).first;
      if (heir) hero..female = true..inherit(parent, pupil: false, gift: Trait.fatherLine);
      final career = Career(hero, random: rng);
      await tester.pumpWidget(GolfLifeApp(key: UniqueKey(), fontFamily: 'Shot', home: YearScreen(career)));
      await tester.pump(const Duration(seconds: 1));
      final limits = <String, int>{'beat': 0, 'month': 0, 'plan': 1, 'play': 0, 'moment': 0, 'result': 1, 'summary': 0};
      Future<void> take(String kind) async {
        if ((limits[kind] ?? 0) <= 0) return;
        limits[kind] = limits[kind]! - 1;
        await shot('${label}_$kind');
      }

      // 場面は題ごとに1枚。月は年ごと、勝負どころは大会ごとに1枚
      final seen = <String>{};
      Future<void> once(String kind, String key) async {
        if (seen.add('$kind$key')) await shot('${label}_$kind');
      }

      final go = find.text(continueLabel);
      while (!shown(find.byType(YearEnd))) {
        if (shown(find.byType(NameView))) {
          await shot('${label}_name');
          await tap(tester, find.text(nameDone));
        } else if (shown(find.byType(MonthView))) {
          await once('suggest', '${career.year}');
          await tap(tester, find.text(suggestOther));
          final issue = find.text(issueTag);
          await tap(tester, shown(issue) ? issue.first : find.widgetWithText(Tag, prepTag).first);
          final s = find.text(hero.say(career.spendLabel(career.spends[career.month % career.spends.length])));
          await tester.scrollUntilVisible(s, 120, scrollable: within(MonthView, Scrollable).first);
          await tap(tester, s);
          await once('month', '${career.year}');
          if (career.month == 17) {
            await tester.drag(within(MonthView, Scrollable).first, const Offset(0, 900));
            await tester.pumpAndSettle();
            await tap(tester, find.text(myself));
            await shot('${label}_self');
            await tap(tester, find.descendant(of: find.byType(ListView), matching: find.text(Club.iron.label)).last);
            await shot('${label}_self2');
            for (final t in selfTabs.skip(1)) {
              await tap(tester, find.text(t));
              await shot('${label}_self');
            }
            await tap(tester, find.text(closeLabel));
            await tap(tester, find.textContaining(moreTraits));
            await shot('${label}_traits');
            await tester.tapAt(const Offset(5, 5));
            await tester.pumpAndSettle();
          }
          await tap(tester, find.text(goMonth));
        } else if (shown(find.byType(SeasonView))) {
          final trouble = career.slumping || career.aching;
          await once('season', '${career.road} ${career.quarter} ${career.onMain} $trouble');
          if (career.canRetire && career.age >= 46) {
            await tap(tester, find.text(career.touring ? retireOption : toTeach));
            await tap(tester, find.text(career.touring ? retireYes : toTeach).last);
            continue;
          }
          await tap(tester, find.text(career.stances[career.quarter == Quarter.off && career.age % 6 == 0 ? 2 : 1].label));
          await tap(tester, find.text(goSeason));
        } else if (shown(find.byType(BeatView))) {
          final b = career.beats.first;
          if (!Ability.values.any((a) => b.title == practiceTitle(a.label))) await once('beat', b.title);
          // LAST=1 なら、分かれ道でいちばん下の道を選ぶ
          final tiles = within(BeatView, Panel);
          await tap(tester, shown(go) ? go : b.title == crossTitle && Platform.environment['LAST'] == '1' ? tiles.at(b.options.length - 1) : tiles.first);
        } else if (shown(find.text(decisionsHeading))) {
          await once('summary', career.tournament!.event.name);
          await tester.scrollUntilVisible(go, 300, scrollable: within(PlayView, Scrollable).first);
          await tap(tester, go);
        } else if (shown(find.text(tapToSkip))) {
          final s = tester.widget<SwingView>(find.byType(SwingView)).stroke;
          await once('swing', '${s.move.name} ${shown(find.text(crucialWin)) || shown(find.text(crucialTest))}');
          await tester.pump(const Duration(milliseconds: 1600));
          await once('land', '${s.move.name} ${s.ok}');
          await tap(tester, find.byType(SwingView));
        } else if (shown(find.text(skipAhead))) {
          await once('play', '${career.year}');
          await tap(tester, find.text(skipAhead));
        } else if (shown(go) || shown(find.text(nextShot))) {
          await take('result');
          await tap(tester, shown(go) ? go : find.text(nextShot));
        } else {
          shown(find.text(planHeading)) ? await take('plan') : await once('moment', '${career.tournament!.event.name}${career.tournament!.moment?.memory.isNotEmpty}');
          final tiles = within(PlayView, Panel), n = tiles.evaluate().length;
          final course = shown(find.byType(CourseView));
          await tap(tester, tiles.at(n - (course ? 2 : 1)));
          if (course) {
            await once('aim', career.tournament!.event.name);
            await tap(tester, tiles.at(n - 2));
          }
        }
      }
      for (var i = 0; i < 6; i++) {
        await shot('${label}_book$i');
        if (i < 5) await tap(tester, find.text(bookNext));
      }
      await tap(tester, find.text(bookAll));
      await shot('${label}_end');
      await tester.drag(within(YearEnd, Scrollable).first, Offset(0, -size.height * .75));
      await tester.pumpAndSettle();
      await shot('${label}_end2');
      await tester.drag(within(YearEnd, Scrollable).first, const Offset(0, -9000));
      await tester.pumpAndSettle();
      await shot('${label}_end3');
      await tester.pumpWidget(const SizedBox());
    });
  }

  // 画面から進めるとプロになれない人生が多いので、自動プレイの途中を抜き出して撮る
  testWidgets('プロの画面', (tester) async {
    n = 0;
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(402, 874) * 2;
    addTearDown(tester.view.reset);
    final found = <String, String>{}, crosses = <String, String>{};
    for (var s = 0; s < 40 && found.length < 14; s++) {
      auto.watch = (c) {
        if (!c.touring || c.over || c.tournament != null) return;
        if (c.beats.isEmpty) {
          found.putIfAbsent('${c.onMain}${c.quarter}${c.stances.any((x) => x.rare)}', () => jsonEncode(c.toJson()));
        } else if (c.beats.first.title == crossTitle) {
          crosses.putIfAbsent(c.beats.first.text, () => c.beats.first.options.join('/'));
        }
      };
      auto.live(s, auto.careful);
    }
    auto.watch = null;
    for (final j in found.values) {
      final c = Career.fromJson(jsonDecode(j) as Map<String, dynamic>);
      c.hero
        ..family = '水野'
        ..given = '大翔';
      await tester.pumpWidget(GolfLifeApp(key: UniqueKey(), fontFamily: 'Shot', home: YearScreen(c)));
      await warm(tester);
      await shot('pro_season');
    }
    // ignore: avoid_print
    print(crosses);
  });

  testWidgets('全部の場面の図', (tester) async {
    n = 0;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1500, 2280);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GridView.count(crossAxisCount: 5, childAspectRatio: 300 / 380, children: [
          for (final s in scenes) Padding(padding: const EdgeInsets.all(4), child: CourseView(scene: s)),
        ]),
      ),
    ));
    await warm(tester);
    await shot('scenes');
  });
}
