import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/match_screen.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web.dart';

Future<void> tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  expect(tester.takeException(), isNull);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Save.load();
  });

  for (final (size, female) in [(const Size(402, 874), false), (const Size(320, 568), true), (const Size(1024, 1366), true)]) {
    testWidgets('題名から高校卒業まで、押して進める $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final web = FakeWeb([[3, 4], [4, 4], [4, 5]]);
      WebViewPlatform.instance = web;
      await tester.pumpWidget(const GolfLifeApp());
      await tap(tester, find.text(startLife));
      await tap(tester, find.text(genders[female ? 1 : 0]));
      await tap(tester, find.text(nameDone));
      for (var y = 0; y < years.length; y++) {
        final life = Save.read()!;
        expect((life.year, life.step, life.female), (y, Step.scene, female));
        // 選ぶものは、流さなくても見えている
        for (final c in scenes[y].choices) {
          expect(tester.getRect(find.text(say(c.say, female))).bottom, lessThan(size.height));
        }
        await tap(tester, find.text(say(scenes[y].choices[y % 3].say, female)));
        await tap(tester, find.text(goCup));
        expect(find.byType(MatchScreen), findsNothing);
        expect(web.plays.last['foe']['name'], foeNames[years[y].foe]);
        expect(find.text(wonHeadline(y)), findsOneWidget);
        await tap(tester, find.text(continueLabel));
        if (find.text(giftTitle).evaluate().isNotEmpty) await tap(tester, find.byType(Panel).first);
        if (find.text(growTitle).evaluate().isNotEmpty) await tap(tester, find.text(powerTexts[y % 3].$1));
      }
      expect(find.text(endTitle), findsOneWidget);
      expect(find.text(endWins(9, 9)), findsOneWidget);
      expect(Save.read()!.step, Step.end);
    });
  }

  testWidgets('大会の途中でやめても、終えたホールの次から始まる', (tester) async {
    final web = FakeWeb([[3, 4]])..finish = false;
    WebViewPlatform.instance = web;
    Save.update(Life(family: '高橋', given: '樹', female: false)..choose(0));
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.textContaining(resumeLife));
    await tap(tester, find.text(goCup));
    await tap(tester, find.descendant(of: find.byType(MatchScreen), matching: find.text(backLabel)));
    expect(Save.read()!.card, [[3, 4]]);
    web
      ..holes = [[5, 4], [5, 4]]
      ..finish = true;
    await tap(tester, find.text(resumeCup(1)));
    expect(web.plays.last['card'], [[3, 4]]);
    expect(Save.read()!.results, [[13, 12]]);
    expect(find.text(lostHeadline), findsOneWidget);
  });

  test('保存して読み直しても同じ。勝てばクラブを選べ、負ければ力だけ伸びる', () {
    final l = Life(family: '高橋', given: '凛', female: true);
    expect((l.score(Power.pow), Life.gradeOf(l.score(Power.pow))), (36, 0));
    for (var y = 0; y < years.length; y++) {
      l.choose(0);
      l.hole({'card': [[3, 4], [4, 4], [y.isEven ? 4 : 6, 4]], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2});
      l.finish();
      l.leaveResult();
      expect(l.step, y == years.length - 1 ? Step.end : y.isEven ? Step.gift : Step.grow);
      final copy = Life.fromJson(l.toJson());
      expect(copy.toJson(), l.toJson());
      if (l.step == Step.gift) l.take(l.gifts.first);
      if (l.step == Step.grow) l.grow(l.grown[0] < Life.top ? Power.pow : Power.tight);
    }
    expect(l.step, Step.end);
    expect(l.grown[0], Life.top);
    expect(Life.gradeOf(l.score(Power.pow)), 6);
    expect(l.have.length, 7);
  });

  test('同点のままでは終わらない', () {
    final l = Life(family: 'a', given: 'b', female: false)..choose(1);
    l.hole({'card': [[3, 3], [4, 4], [4, 4]], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2});
    l.finish();
    expect(l.step, Step.home);
  });
}
