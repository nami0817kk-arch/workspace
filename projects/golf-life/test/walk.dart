import 'dart:io';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/tour.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/match_screen.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web.dart';

/// 作戦を選び、順位表から、最後の3ホールへ。
Future<void> go(WidgetTester tester, [int plan = 0]) async {
  expect(find.text(planTitle), findsOneWidget);
  await tap(tester, find.text(planShort[plan]));
  await tap(tester, find.text(find.text(goSelf).evaluate().isEmpty ? goCup : goSelf));
  await tap(tester, find.text(Save.read()!.cut == null ? goLast : goCutHoles));
}

/// 大会の外の画面を、1つ進める。物語の無い大会には、出ない。月は [area] を練習し、疲れたら休む。
void pass(Life l, [Area area = Area.far]) {
  switch (l.step) {
    case Step.month:
      l.tired < Life.tiredMax ? l.train(l.suggest(l.pts + l.dose, area)) : l.rest();
    case Step.tale:
      l.leaveTale();
    case Step.home:
      l.skip();
    case Step.draft:
      l.plans = [for (var i = 0; i < legs; i++) i == l.storyLeg ? self : off];
      l.depart();
    default:
      fail('${l.step}');
  }
}

/// 大会のあとから、次の物語の大会の月まで。物語の無い大会には、出ない。
void toNext(Life l, [Area area = Area.far]) {
  l.leaveResult();
  while (l.step != Step.end && !(l.step == Step.home && l.isStory)) {
    pass(l, area);
  }
}

/// 大会を1つ終える。
Life cup(Life l, List<List<int>> card, int place, {Map<String, Object> more = const {}, List<int> day = const [0, 0, 0]}) => l
  ..hole({'card': card, 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'gauge': 0, 'day': day, 'field': const [], ...more})
  ..step = Step.home
  ..finish(place, place == 1 ? 0 : 1);

/// 会話を、1つずつ最後まで読む。
Future<void> read(WidgetTester tester) async {
  while (find.text(skipLabel).evaluate().isNotEmpty) {
    await tap(tester, find.text(continueLabel));
  }
}

Future<void> tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  expect(tester.takeException(), isNull);
}

/// 題名から引退、子に継ぐまでを、1つの大きさの画面で通す。時間がかかるので、大きさごとに別のファイルから呼ぶ（同時に回る）。
void walk(Size size, bool female) {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Save.load();
  });

  testWidgets('題名から引退、子に継ぐまで、押して進める $size', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final web = FakeWeb([[3, 4], [4, 4], [4, 5]]);
    WebViewPlatform.instance = web;
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.text(startLife));
    await tap(tester, find.text(genders[female ? 1 : 0]));
    await tap(tester, find.text(nameDone));
    // 取った物語の大会と、物語の無い大会の3通り（自分で打つ・任せる・出ない）
    final wins = <int>[], ways = <String>{};
    var tales = 0, months = 0;
    while (Save.read()!.step != Step.end) {
      final at = Save.read()!, y = at.year;
      switch (at.step) {
        case Step.tale:
          final (head, _, text) = taleOf(at)!;
          expect(find.text(head), findsOneWidget);
          expect(find.text(beatsOf(text).first.$2.split('\n').first), findsOneWidget);
          tales++;
          await read(tester);
          await tap(tester, find.text(continueLabel));
        case Step.month:
          // 次の大会と、下の5つの札は、いつも見えている
          expect(find.text(at.tour ? cupTitle(at, at.cupAt(at.ahead)) : cupName(at)), findsAtLeast(1));
          expect(find.text(tabTexts.last), findsOneWidget);
          months++;
          if (months % 9 == 4) {
            await tap(tester, find.text(tabTexts[1]));
            await tester.scrollUntilVisible(find.text(areaTexts[months ~/ 9 % 2]), 60, scrollable: find.byType(Scrollable).last);
            await tap(tester, find.text(areaTexts[months ~/ 9 % 2]));
            // 店で、買える物があれば1つ買う
            await tap(tester, find.text(tabTexts[2]));
            final shelf = months ~/ 9 % slotLabels.length;
            await tap(tester, find.text(slotLabels[shelf]));
            final had = Save.read()!.cash;
            if (find.widgetWithText(FilledButton, buyLabel).evaluate().isNotEmpty) {
              await tap(tester, find.widgetWithText(FilledButton, buyLabel).first);
              expect(Save.read()!.cash, lessThan(had));
            }
            await tap(tester, find.text(shopCoach));
            await tap(tester, find.text(tabTexts[3]));
            if (at.tour) await tester.scrollUntilVisible(find.text(cupTitle(at, at.cupAt(legs - 1))), 60, scrollable: find.byType(Scrollable).last);
            await tap(tester, find.text(tabTexts[4]));
            expect(find.text(endWins(at.results.where(Life.wonOf).length, at.results.length)), findsOneWidget);
            await tap(tester, find.text(tabTexts[0]));
          }
          if (at.talks.isNotEmpty && at.age % 3 == 0) {
            await tap(tester, find.text(dealCome(at.talks.length)));
            await tap(tester, find.text(dealYes(at.talks.last)));
            expect(Save.read()!.deal, at.talks.last);
          }
          // 選ぶものは、流さなくても見えている
          for (final a in [actTexts[0].$1, if (at.offers.isNotEmpty && at.opens(Guide.waza)) actTexts[1].$1, actTexts[2].$1, if (at.asks.isNotEmpty) actMeet(at)]) {
            expect(tester.getRect(find.text(a)).bottom, lessThan(size.height));
          }
          if (at.tired >= Life.tiredMax) {
            await tap(tester, find.text(actTexts[2].$1));
          } else if (months % 4 == 0 && at.asks.isNotEmpty) {
            await tap(tester, find.text(actMeet(at)));
          } else if (months % 4 == 3 && at.offers.isNotEmpty && at.opens(Guide.waza)) {
            await tap(tester, find.text(actTexts[1].$1));
            for (final w in at.offers) {
              expect(tester.getRect(find.text(wazaTexts[w]!.$1)).bottom, lessThan(size.height));
            }
            await tap(tester, find.text(wazaTexts[at.offers.first]!.$1));
          } else {
            await tap(tester, find.text(actTexts[0].$1));
            if (months % 5 == 1) await tap(tester, find.text(lessonHit(at.lesson)));
            await tap(tester, find.text(areaTexts[months % 6]));
            await tap(tester, find.text(months.isEven ? spendAuto : spendAll));
            await tap(tester, find.byType(FilledButton));
            // 任せる大会がすぐ続くと、もう次の月にいる
            expect(Save.read()!.did, Save.read()!.digest.isEmpty && Save.read()!.age == at.age && Save.read()!.leg == at.leg ? Act.train : anything);
          }
        case Step.daily:
          expect(at.told, isNull);
          for (final c in at.daily.choices) {
            expect(tester.getRect(find.text(say(c.say, at))).bottom, lessThan(size.height));
          }
          await tap(tester, find.text(say(at.daily.choices[y % 3].say, at)));
          for (final t in partsGrew(Save.read()!)) { expect(find.text(t), findsWidgets); }
          await tap(tester, find.text(continueLabel));
        case Step.home:
          // 今の大会は、1年の予定の中に1つだけ
          if (!at.tour) expect(calendarFor(at).where((c) => c.$3), hasLength(1));
          expect(find.text(cupName(at)), findsAtLeast(2)); // 上の帯と、見出し
          expect(find.text(cupNote(at)), findsOneWidget);
          if (!at.isStory) expect(find.text(cupStake(at)), findsOneWidget);
          // 物語の無い大会は、出なくてもいいし、任せてもいい
          expect(find.text(passLabel), at.tour && !at.isStory ? findsOneWidget : findsNothing);
          expect(find.text(autoLabel), at.tour ? findsOneWidget : findsNothing);
          final way = at.isStory ? 'play' : at.places.isEmpty && at.age % 6 == 2 ? 'play' : at.age.isEven && at.leg < 8 ? 'auto' : 'pass';
          ways.add(way);
          if (way == 'pass') {
            await tap(tester, find.text(passLabel));
          } else if (way == 'auto') {
            await tap(tester, find.text(autoLabel));
            expect(find.text(autoDone), findsOneWidget);
            expect(Save.read()!.results.last.sublist(6), [at.age, at.leg + 1, at.foe, 1, at.kind.index, at.course]);
          } else {
            web.day = [for (var i = 0; i < 3; i++) i == y % 3 ? 9 : 0];
            y == 0 ? await tap(tester, find.text(goCup)) : await go(tester, y % 3);
            expect(find.byType(MatchScreen), findsNothing);
            final won = Save.read()!.cut == null; // 予選通過を争った大会は、通っても優勝にはならない
            if (won && at.isStory) wins.add(y);
            expect(web.plays.last['foe']['name'], foeNames[at.foe]);
            if (at.isStory) expect(at.foe, years[y].foe);
            // 体の絵が無いと、試合は黙って主人公の姿で進んでしまう
            for (final p in ['me', 'foe']) {
              expect(File('assets/golf/man_${web.plays.last[p]['body']}.js').existsSync(), isTrue);
            }
            expect(find.text(wonHeadline(y)), won ? findsOneWidget : findsNothing);
          }
        case Step.result:
          await tap(tester, find.text(find.text(goHome).evaluate().isEmpty ? continueLabel : goHome));
        case Step.draft:
          // 日程は、おまかせのまま始める。3年に1度は、終わりの大会を1つ替える
          expect([for (final p in at.plans) if (p == self) p], hasLength(inInclusiveRange(3, 4)));
          expect(tester.getRect(find.text(draftGo)).bottom, lessThan(size.height));
          if (at.age % 3 == 0) {
            await tap(tester, find.text(draftAuto));
            final i = [for (var i = 0; i < legs; i++) if (at.canPlan(i)) i].first, row = find.ancestor(of: find.text(cupTitle(at, at.cupAt(i))), matching: find.byType(Panel)).first;
            await tester.scrollUntilVisible(row, 60, scrollable: find.byType(Scrollable).last);
            await tap(tester, row);
            expect(Save.read()!.plans[i], (at.plans[i] + 2) % 3);
          }
          if (at.tiersOpen.contains(2) && at.tier < 2) {
            await tester.scrollUntilVisible(find.text(tierNames[2]), -60, scrollable: find.byType(Scrollable).last);
            await tap(tester, find.text(tierNames[2]));
            expect(Save.read()!.tier, 2);
          }
          await tap(tester, find.text(draftGo));
        case Step.board || Step.end:
          fail('${at.step}');
      }
    }
    final done = Save.read()!;
    expect(ways, {'play', 'auto', 'pass'});
    expect(tales, 8); // 節目の会話は、1つの人生で8回
    // 19歳から45歳まで、毎年。27歳だけは、けがで出られない
    expect([for (final s in done.seasons) s.age], [for (var a = 20; a < 45; a++) a]);
    expect(done.results.where((r) => r[6] == Life.hurtAge), isEmpty);
    expect(done.results.where((r) => r[7] == 0).map((r) => r[4]), route);
    expect(find.text(endTitle), findsOneWidget);
    expect(find.text(endWins(done.story.wins, done.results.length)), findsOneWidget);
    expect(Save.read()!.step, Step.end);
    // 取ったカップと記録は、棚に残る
    expect(Save.records.cups.keys, unorderedEquals(wins));
    await Save.load();
    expect((Save.records.drive, Save.records.near, Save.records.courses[0]), (184, 1.5, 2));
    // 子に継ぐ。名字とクラブ1本と、いちばん得意な力を少しもらい、最初の相手は親
    final old = Save.read()!;
    await tap(tester, find.text(endHeir));
    await tap(tester, find.text(genders[female ? 0 : 1]));
    final art = old.mastered.first;
    await tap(tester, find.text(wazaTexts[art]!.$1));
    await tap(tester, find.text(gearTexts[old.heirlooms.first]!.$1));
    await tap(tester, find.text(nameDone));
    final heir = Save.read()!;
    expect((heir.gen, heir.family, heir.year, heir.female, heir.mother), (2, old.family, 0, !female, female));
    expect(heir.elders, [old.story]);
    expect([heir.waza, heir.carry], [{art: 2}, [art]]);
    expect(heir.use, contains(old.heirlooms.first));
    expect(heir.areaOf(old.pride), greaterThanOrEqualTo(Life.scoreAt(Life.gift)));
    // 2代目からの物語も、会話で進む
    await read(tester);
    await tap(tester, find.text(continueLabel));
    await tap(tester, find.text(goCup));
    final foe = web.plays.last['foe'] as Map;
    expect((foe['name'], foe['body']), female ? (motherName, 'mama') : (foeNames[0], 'papa'));
    await tap(tester, find.text(backLabel));
    expect(find.textContaining(genLabel(2)), findsOneWidget);
    await tap(tester, find.text(recordsLabel));
    expect(find.text(familyLine(old.story.wins, old.story.cups, old.story.won, old.story.lost)), findsOneWidget);
    expect(find.text(yardsLabel(184)), findsOneWidget);
    expect(find.text(cupNames[route.first]), findsOneWidget);
  });
}
