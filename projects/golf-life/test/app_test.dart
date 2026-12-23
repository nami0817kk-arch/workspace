import 'dart:math';

import 'package:flutter/material.dart' hide Hero;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/course.dart';
import 'package:golf_life/game/career.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/play.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:golf_life/year.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// 押せるものを選びながら、人生の終わりまで進む。月を過ごした回数を返す。
Future<int> _live(WidgetTester tester, Random rng, {int stopAt = 9999, int retire = 40}) async {
  final go = find.text(continueLabel);
  var months = 0;
  for (var i = 0; i < 9000; i++) {
    if (_shown(find.byType(YearEnd))) return months;
    if (_shown(find.byType(MonthView))) {
      if (months == stopAt) return months;
      if (!tester.widget<MonthView>(find.byType(MonthView)).career.pro) expect(find.text(goMonth), findsNothing, reason: '選ぶ前に進めてはいけない');
      final issue = find.text(issueTag);
      await _tap(tester, _shown(issue) && rng.nextBool() ? issue.first : find.widgetWithText(Tag, prepTag).first);
      final c = tester.widget<MonthView>(find.byType(MonthView)).career, spend = find.text(c.hero.say(c.spendLabel(c.spends[rng.nextInt(c.spends.length)])));
      await tester.scrollUntilVisible(spend, 120, scrollable: _in(MonthView, Scrollable).first);
      await _tap(tester, spend);
      final skip = find.text(sameUntilEvent);
      await _tap(tester, _shown(skip) ? skip : find.text(goMonth));
      months++;
    } else if (_shown(find.byType(BeatView))) {
      // 3年目からは、別の道を選んで終わらせる
      final teach = find.text(roadOptions.last), age = tester.widget<BeatView>(find.byType(BeatView)).career.age;
      if (_shown(find.text(retireOption))) {
        await _tap(tester, find.text(age >= retire ? retireOption : goOn));
        continue;
      }
      await _tap(tester, _shown(go) ? go : _shown(teach) && months > 50 ? teach : _in(BeatView, Panel).at(rng.nextInt(_in(BeatView, Panel).evaluate().length)));
    } else if (_shown(find.text(decisionsHeading))) {
      await tester.scrollUntilVisible(go, 200, scrollable: _in(PlayView, Scrollable).first);
      await _tap(tester, go);
    } else {
      final button = [go, find.text(nextShot), find.text(skipAhead)].where(_shown).firstOrNull;
      if (button != null) {
        await _tap(tester, button);
      } else {
        if (_shown(find.text(focusUse)) && rng.nextBool()) await _tap(tester, find.text(focusUse));
        await _tap(tester, _in(PlayView, Panel).last);
      }
    }
  }
  fail('人生が終わらない');
}

void main() {
  setUp(() => Save.life.value = Save.legacy.value = null);

  for (final size in const [Size(320, 568), Size(402, 874), Size(1032, 1376)]) {
    testWidgets('題名から終わりまで遊べる（幅 ${size.width.toInt()}）', (tester) async {
      _size(tester, size);
      await tester.pumpWidget(const GolfLifeApp());
      await _tap(tester, find.text(startLife));
      await _tap(tester, find.text(beginYear));
      expect(await _live(tester, Random(1)), greaterThanOrEqualTo(32));
      await tester.scrollUntilVisible(find.text(backToTitle), 200, scrollable: _in(YearEnd, Scrollable).first);
      await _tap(tester, find.text(backToTitle));
      expect(find.textContaining(resumeLife), findsNothing, reason: '終わった人生は残らない');
      // 2代目。女の子で、続きを始める
      await _tap(tester, find.text(nextGenLabel(1)));
      await _tap(tester, find.text(genders[1]));
      await _tap(tester, find.text(beginYear));
      await _live(tester, Random(3), stopAt: 14);
      final c = tester.widget<MonthView>(find.byType(MonthView)).career;
      expect((c.hero.gen, c.hero.female), (1, true));
    });
  }

  testWidgets('閉じても、続きから遊べる', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await Save.load();
    _size(tester, const Size(320, 568));
    await tester.pumpWidget(const GolfLifeApp());
    await _tap(tester, find.text(startLife));
    await _tap(tester, find.text(beginYear));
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
    while (c.beats.isNotEmpty) {
      c.advance(0);
    }
    c.hero.traits.addAll(Trait.values.take(6));
    await tester.pumpWidget(GolfLifeApp(home: YearScreen(c)));
    await _tap(tester, find.text(myself));
    await _tap(tester, find.text(closeLabel));
    await _tap(tester, find.textContaining(moreAbilities));
    await _tap(tester, find.text(Ability.mental.label));
    expect(find.text(Ability.mental.label), findsOneWidget);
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
      }
    }
  });
}
