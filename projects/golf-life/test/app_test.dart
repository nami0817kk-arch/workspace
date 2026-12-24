import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart' hide Hero;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/course.dart';
import 'package:golf_life/end.dart';
import 'package:golf_life/game/career.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/name.dart';
import 'package:golf_life/play.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/season_view.dart';
import 'package:golf_life/self.dart';
import 'package:golf_life/swing.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:golf_life/year.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'career_test.dart' show careful, live, watch;

void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump();
  expect(tester.takeException(), isNull);
}

Finder _in(Type view, Type target) => find.descendant(of: find.byType(view), matching: find.byType(target));
bool _shown(Finder f) => f.evaluate().isNotEmpty;

/// 1人目の人生を、初めての1球から始める。
Future<void> _begin(WidgetTester tester) async {
  await _tap(tester, find.text(startLife));
  await _tap(tester, find.text(childTexts[0][1]));
  await _tap(tester, find.byType(SwingView));
  await _tap(tester, find.text(firstBallSay[2]));
}

/// 押せるものを選びながら、人生の終わりまで進む。月を過ごした回数を返す。
Future<int> _live(WidgetTester tester, Random rng, {int stopAt = 9999, int retire = 40}) async {
  final go = find.text(continueLabel);
  var months = 0;
  for (var i = 0; i < 5000; i++) {
    if (_shown(find.byType(YearEnd))) return months;
    if (_shown(find.byType(NameView))) {
      await _tap(tester, find.text(nameDone));
    } else if (_shown(find.byType(MonthView))) {
      if (months == stopAt) return months;
      if (rng.nextInt(3) > 0) {
        final tiles = _in(MonthView, Panel);
        // 吹き出しがあれば、その下の3つ
        await _tap(tester, tiles.at(tiles.evaluate().length - 3 + rng.nextInt(3)));
        months++;
        continue;
      }
      await _tap(tester, find.text(suggestOther));
      expect(find.text(goMonth), findsNothing, reason: '選ぶ前に進めてはいけない');
      final issue = find.text(issueTag);
      await _tap(tester, _shown(issue) && rng.nextBool() ? issue.first : find.widgetWithText(Tag, prepTag).first);
      final c = tester.widget<MonthView>(find.byType(MonthView)).career, spend = find.text(c.hero.say(c.spendLabel(c.spends[rng.nextInt(c.spends.length)])));
      await tester.scrollUntilVisible(spend, 120, scrollable: _in(MonthView, Scrollable).first);
      await _tap(tester, spend);
      await _tap(tester, find.text(goMonth));
      months++;
    } else if (_shown(find.byType(SeasonView))) {
      final c = tester.widget<SeasonView>(find.byType(SeasonView)).career;
      if (c.canRetire && c.age >= retire) {
        await _tap(tester, find.text(c.touring ? retireOption : toTeach));
        await _tap(tester, find.text(c.touring ? retireYes : toTeach).last);
        continue;
      }
      await _tap(tester, find.text(c.stances[rng.nextInt(3)].label).last); // 吹き出しに、前の季節の同じ名前が出ることがある
    } else if (_shown(find.byType(BeatView))) {
      await _tap(tester, _shown(go) ? go : _in(BeatView, Panel).at(rng.nextInt(_in(BeatView, Panel).evaluate().length)));
      if (_shown(find.text(crossYes))) await _tap(tester, find.text(crossYes));
    } else if (_shown(find.text(decisionsHeading))) {
      await tester.scrollUntilVisible(go, 200, scrollable: _in(PlayView, Scrollable).first);
      await _tap(tester, go);
    } else if (_shown(find.text(tapToSkip))) {
      // 打つ場面は、押すと飛ばせる
      await _tap(tester, find.byType(SwingView));
      expect(find.text(tapToSkip), findsNothing);
    } else {
      final button = [go, find.text(nextShot), find.text(skipAhead)].where(_shown).firstOrNull;
      if (button != null) {
        await _tap(tester, button);
      } else {
        if (_shown(find.text(focusUse)) && rng.nextBool()) await _tap(tester, find.text(focusUse));
        final tiles = _in(PlayView, Panel), n = tiles.evaluate().length;
        if (_shown(find.byType(CourseView))) {
          final view = tester.view.physicalSize / tester.view.devicePixelRatio;
          if (view.height >= 667) expect(tester.getBottomLeft(tiles.at(n - 2)).dy, lessThan(view.height), reason: '3つの札が1画面に収まる');
          // 最後の札は集中力。その上の3つは、1回押すと打つ
          await _tap(tester, tiles.at(n - 2));
          expect(find.text(tapToSkip), findsOneWidget);
        } else {
          await _tap(tester, tiles.at(n - 1));
        }
      }
    }
  }
  fail('人生が終わらない: ${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toList()}');
}

void main() {
  setUp(() => Save.life.value = Save.legacy.value = null);

  for (final size in const [Size(320, 568), Size(375, 667), Size(402, 874), Size(1032, 1376)]) {
    testWidgets('題名から終わりまで遊べる（幅 ${size.width.toInt()}）', (tester) async {
      _size(tester, size);
      await tester.pumpWidget(const GolfLifeApp());
      await _begin(tester);
      // いちばん短いのは、高3の9月の一次に落ちて、教える道を選んだとき
      expect(await _live(tester, Random(1)), greaterThanOrEqualTo(30));
      final name = tester.widget<YearEnd>(find.byType(YearEnd)).career.hero.fullName;
      expect(find.text(name), findsOneWidget, reason: '表紙に名前');
      for (var i = 0; i < 5; i++) {
        await _tap(tester, find.text(bookNext));
      }
      expect(find.text(bookNext), findsNothing);
      await tester.scrollUntilVisible(find.text(backToTitle), 200, scrollable: _in(YearEnd, Scrollable).last);
      await _tap(tester, find.text(backToTitle));
      expect(find.textContaining(resumeLife), findsNothing, reason: '終わった人生は残らない');
      // 2代目。女の子で、続きを始める
      await _tap(tester, find.text(nextGenLabel(1)));
      await _tap(tester, find.text(genders[1]));
      await _tap(tester, find.text(beginYear));
      await _live(tester, Random(3), stopAt: 14);
      final c = tester.widget<MonthView>(find.byType(MonthView)).career;
      expect((c.hero.gen, c.hero.female), (1, true));
      // 弟子は自分の名字。たまたま同じこともある
      if (c.hero.elder != 2) expect(name, contains(c.hero.family), reason: '子は名字を継ぐ');
    });
  }

  testWidgets('一代記の奥の記録と、打つ場面を最後まで見る', (tester) async {
    _size(tester, const Size(402, 874));
    var ended = 0;
    for (final m in Move.values) {
      for (final (ok, hazard) in [(true, null), for (final g in Ground.values) (false, g)]) {
        await tester.pumpWidget(MaterialApp(home: SwingView(Stroke(m, female: false, art: 'woods', ok: ok, hazard: hazard), key: UniqueKey(), onDone: () => ended++)));
        for (var i = 0; i < 90; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
      }
    }
    expect(ended, Move.values.length * (Ground.values.length + 1));
    final c = Career(Hero.first(Random(1), 0, Nature.calm), random: Random(1));
    await tester.pumpWidget(GolfLifeApp(home: PageFrame(child: YearEnd(c))));
    await _tap(tester, find.text(bookAll));
    await _tap(tester, find.text(showRecords));
    expect(find.text(statsHeading), findsOneWidget);
  });

  testWidgets('閉じても、続きから遊べる', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await Save.load();
    _size(tester, const Size(320, 568));
    await tester.pumpWidget(const GolfLifeApp());
    await _begin(tester);
    await _live(tester, Random(2), stopAt: 5);
    // アプリを閉じて開き直す
    await tester.pumpWidget(const SizedBox());
    Save.life.value = null;
    await Save.load();
    await tester.pumpWidget(const GolfLifeApp());
    await _tap(tester, find.textContaining(resumeLife));
    expect(tester.widget<MonthView>(find.byType(MonthView)).career.month, 5);
    // 新しく始めるときは、確かめてから
    Navigator.of(tester.element(find.byType(MonthView))).pop();
    await tester.pumpAndSettle();
    await _tap(tester, find.text(startOver));
    await _tap(tester, find.text(cancelLabel));
    expect(find.textContaining(resumeLife), findsOneWidget);
    // 壊れた保存は無いものとして扱う
    for (final bad in ['{', '{"v":0}', '{"v":1,"hero":[9,9,9,9,9]}', '{"v":2,"hero":[0,0,0,0,0,0,0]}']) {
      Save.life.value = bad;
      await tester.pumpAndSettle();
      expect(find.text(startLife), findsOneWidget);
    }
  });

  testWidgets('いろいろな人生でも止まらない', (tester) async {
    _size(tester, const Size(320, 568));
    for (var s = 0; s < 4; s++) {
      final rng = Random(s);
      await tester.pumpWidget(GolfLifeApp(key: ValueKey(s), home: YearScreen(Career(Hero.roll(rng)[s % 3]..female = s.isOdd, random: rng))));
      await tester.pump(const Duration(seconds: 1));
      await _live(tester, rng);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('一覧から選んだ練習が月の画面に並び、自分の画面も開ける', (tester) async {
    _size(tester, const Size(320, 568));
    final c = Career(Hero.roll(Random(1)).first, random: Random(1));
    c.tournament = null;
    while (c.beats.isNotEmpty) {
      c.advance(0);
    }
    c.hero.known.addAll(Trait.values.take(12));
    c.hero
      ..traits.add(Trait.windSense)
      ..family = familyNames.first
      ..given = givenNames[0].first;
    await tester.pumpWidget(GolfLifeApp(home: YearScreen(c)));
    await _tap(tester, find.text(selfTabs[0]));
    for (final a in Ability.values) {
      // 12個とも、開かずに並ぶ
      await tester.scrollUntilVisible(find.text(a.label), 60, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    }
    for (final t in selfTabs.skip(1)) {
      await _tap(tester, find.text(t).last);
    }
    await _tap(tester, find.text(closeLabel));
    await _tap(tester, find.text(suggestOther));
    await _tap(tester, find.textContaining(moreAbilities));
    await _tap(tester, find.text(Ability.mental.label));
    expect(find.text(Ability.mental.label), findsOneWidget);
  });

  testWidgets('月も季節も、3つの選択肢がスクロールなしで見える', (tester) async {
    final lives = <String, String>{};
    for (var s = 0; s < 12; s++) {
      watch = (c) {
        if (c.beats.isNotEmpty || c.tournament != null || c.over) return;
        if (!c.seasonal) {
          final two = {for (final (p, w, _) in c.suggestions) '${practiceName(p)} $w'};
          expect(two.length, 3, reason: '3つとも別の過ごし方');
        }
        lives.putIfAbsent(c.seasonal ? '${c.road} ${c.quarter} ${c.canRetire} ${c.trend.isEmpty}' : '${c.month}', () => jsonEncode(c.toJson()));
      };
      live(s, careful);
    }
    watch = null;
    expect(lives.length, greaterThan(30));
    for (final (size, pad) in const [(Size(375, 667), FakeViewPadding(top: 20)), (Size(402, 874), FakeViewPadding(top: 59, bottom: 34))]) {
      _size(tester, size);
      tester.view.padding = tester.view.viewPadding = pad;
      for (final MapEntry(:key, value: j) in lives.entries) {
        final c = Career.fromJson(jsonDecode(j) as Map<String, dynamic>);
        await tester.pumpWidget(GolfLifeApp(key: UniqueKey(), home: PageFrame(child: c.seasonal ? SeasonView(c, onGo: (_) {}, onRetire: () {}) : MonthView(c, onGo: (_, _) {}))));
        await tester.pump();
        expect(tester.takeException(), isNull);
        final tiles = _in(c.seasonal ? SeasonView : MonthView, Panel);
        expect(tester.getBottomLeft(tiles.last).dy, lessThanOrEqualTo(tester.getTopLeft(find.byType(SelfBar)).dy), reason: '$size $key');
      }
    }
  });

  testWidgets('名前は打ち込める。空のままでは進めない', (tester) async {
    _size(tester, const Size(320, 568));
    final c = Career(Hero.roll(Random(1)).first, random: Random(1));
    await tester.pumpWidget(GolfLifeApp(home: YearScreen(c)));
    await tester.enterText(find.byType(TextField).last, ' ');
    await tester.pump();
    await _tap(tester, find.text(nameEmpty));
    expect(c.hero.given, isEmpty);
    await tester.enterText(find.byType(TextField).last, familyNames[3]);
    await tester.pump();
    await _tap(tester, find.text(nameDone));
    expect(c.hero.given, familyNames[3]);
    expect(find.byType(NameView), findsNothing);
  });

  testWidgets('どの場面の図も、選ぶ前・成功・失敗を、どの球筋でも描ける', (tester) async {
    await tester.runAsync(CourseArt.load);
    expect(CourseArt.images.length, 5);
    addTearDown(CourseArt.images.clear);
    for (final s in scenes) {
      for (final shape in Shape.values) {
        for (final picked in [null, for (var i = 0; i < s.options.length; i++) i]) {
          await tester.pumpWidget(MaterialApp(home: CourseView(scene: s, picked: picked, succeeded: shape == Shape.fade, shape: shape)));
          await tester.pump(const Duration(seconds: 2));
          expect(tester.takeException(), isNull, reason: s.id);
        }
        await tester.pumpWidget(MaterialApp(home: CourseView(scene: s, shape: shape)));
        expect(tester.takeException(), isNull, reason: s.id);
      }
    }
  });
}
