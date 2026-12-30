import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/records.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/match_screen.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/sound.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web.dart';

/// 作戦を選び、順位表から、最後の3ホールへ。
Future<void> go(WidgetTester tester, [int plan = 0]) async {
  await tap(tester, find.text(find.text(goSelf).evaluate().isEmpty ? goCup : goSelf));
  expect(find.text(planTitle), findsOneWidget);
  await tap(tester, find.text(planTexts[plan].$1));
  await tap(tester, find.text(Save.read()!.cut == null ? goLast : goCutHoles));
}

/// 大会の外の画面を、1つ進める。物語の無い大会には、出ない。
void pass(Life l, [Power pick = Power.pow]) {
  switch (l.step) {
    case Step.gift:
      l.take(l.gifts.first);
    case Step.grow:
      l.leaveGrow();
    case Step.season:
      l.leaveSeason();
    case Step.between:
      l.leaveBetween();
    case Step.daily:
      l
        ..answer(l.daily.choices.indexWhere((c) => c.power == pick))
        ..leaveDaily();
    case Step.care:
      l.takeCare(Care.rest);
    case Step.train:
      l.learn(l.offers.first);
    case Step.home:
      l.skip();
    default:
      fail('${l.step}');
  }
}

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

void main() {
  test('題名の曲の設定が、iPhone で使える組み合わせになっている', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(HomeTune.context.build().iOS.options, isEmpty);
  });

  test('声の言葉と、使った声の表記がそろっている', () {
    final made = File('tool/golf/voice.py').readAsStringSync();
    for (final name in RegExp(r'VOICEVOX:(\S+)').allMatches(voiceCredit)) {
      expect(made, contains(name[1]!));
    }
    const who = ['chichi', 'shota', 'himuro', 'kurose', 'amano'];
    for (final MapEntry(key: y, value: t) in foeTalks.entries) {
      for (final f in [who[years[y].foe], if (y > 0) '${who[years[y].foe]}_f']) {
        final js = File('assets/golf/voice_$f.js').readAsStringSync();
        for (final line in t.values) {
          expect(js, contains('"$line"'), reason: '声が無い。tool/golf/voice.py を回す');
        }
      }
    }
  });

  testWidgets('0.25 で子に継いだ人生は、前の代の戦績が無くても、2代目と出る', (tester) async {
    final heir = Life(family: 'a', given: 'b', female: false)..gen = 2;
    final old = Life.fromJson(heir.toJson()..remove('elders'));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: FamilyLines(old))));
    expect(find.text(genLabel(2)), findsOneWidget);
    expect(find.text(genLabel(1)), findsNothing);
  });

  test('2代目からの最初の相手になる、親の声がある', () {
    for (final (who, lines) in [('boy', foeTalks[0]!), ('girl', motherTalk)]) {
      final js = File('assets/golf/voice_$who.js').readAsStringSync();
      for (final line in lines.values) {
        expect(js, contains('"$line"'), reason: '声が無い。tool/golf/voice.py を回す');
      }
    }
  });

  testWidgets('題名の画面で音を切ると、試合にも伝わる', (tester) async {
    final web = FakeWeb([[3, 4]])..finish = false;
    WebViewPlatform.instance = web;
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.text(soundOn));
    expect(find.text(soundOff), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: MatchScreen(Life(family: '高橋', given: '光', female: false))));
    await tester.pump(const Duration(seconds: 1));
    expect(web.plays.single['quiet'], true);
    Save.setQuiet(false);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Save.load();
  });

  for (final (size, female) in [(const Size(402, 874), false), (const Size(320, 568), true), (const Size(1024, 1366), true)]) {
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
      while (Save.read()!.step != Step.end) {
        final at = Save.read()!, y = at.year;
        switch (at.step) {
          case Step.season:
            // 前の年の成績。1年もとばない
            expect(at.lately.last.age, at.age - 1);
            expect(find.text(ageLabel(at.lately.last.age)), findsWidgets);
            await tap(tester, find.text(continueLabel));
          case Step.between:
            // 前の大会との間の場面。読んで1回押すだけ
            final text = betweenOf(at)!.$3;
            expect(find.text(isTalk(text) ? beatsOf(text).first.$2 : text), findsOneWidget);
            await read(tester);
            await tap(tester, find.text(continueLabel));
          case Step.daily:
            expect(at.told, isNull);
            for (final c in at.daily.choices) {
              expect(tester.getRect(find.text(say(c.say, at))).bottom, lessThan(size.height));
            }
            await tap(tester, find.text(say(at.daily.choices.firstWhere((c) => c.power.index == y % 3).say, at)));
            expect(find.text(easeUp(powerTexts[y % 3].$1)), findsOneWidget);
            await tap(tester, find.text(continueLabel));
          case Step.care:
            // プロの年は、先に年間スケジュールが出る。大会は4つで、次の大会に印
            expect(find.text(scheduleTitle), at.tour ? findsOneWidget : findsNothing);
            if (at.tour) {
              for (var i = 0; i < 4; i++) {
                await tester.scrollUntilVisible(find.text(cupName(cupOn(at, i)!)), 60, scrollable: find.byType(Scrollable).last);
              }
              await tap(tester, find.text(scheduleClose));
            }
            // 体の過ごし方と、みがく技。どちらも1回押すだけ
            for (final c in careTexts) {
              expect(tester.getRect(find.text(c.$1)).bottom, lessThan(size.height));
            }
            await tap(tester, find.text(careTexts[at.tired < Life.tiredMax ? at.age % 3 : 2].$1));
          case Step.train:
            expect(at.offers, isNotEmpty);
            for (final w in at.offers) {
              expect(tester.getRect(find.text(wazaTexts[w]!.$1)).bottom, lessThan(size.height));
            }
            await tap(tester, find.text(wazaTexts[at.offers.first]!.$1));
          case Step.scene:
            expect((at.isStory, at.female), (true, female));
            await read(tester);
            // 選ぶものは、流さなくても見えている
            for (final c in scenes[y]!.choices) {
              expect(tester.getRect(find.text(say(c.say, at))).bottom, lessThan(size.height));
            }
            await tap(tester, find.text(say(scenes[y]!.choices[y % 3].say, at)));
          case Step.home:
            // 今の大会は、1年の予定の中に1つだけ
            expect(calendarFor(at).where((c) => c.$3), hasLength(1));
            expect(find.text(calendarFor(at).firstWhere((c) => c.$3).$2), findsOneWidget);
            expect(find.text(cupName(at)), findsNWidgets(2)); // 上の帯と、見出し
            expect(find.text(cupNote(at)), findsOneWidget);
            // 物語の無い大会は、出なくてもいいし、任せてもいい
            expect(find.text(passLabel), at.tour && !at.isStory ? findsOneWidget : findsNothing);
            expect(find.text(autoLabel), at.tour ? findsOneWidget : findsNothing);
            final way = at.isStory ? 'play' : at.leg == 0 && at.age % 6 == 2 ? 'play' : at.leg == 1 && at.age.isEven ? 'auto' : 'pass';
            ways.add(way);
            if (way == 'pass') {
              await tap(tester, find.text(passLabel));
            } else if (way == 'auto') {
              await tap(tester, find.text(autoLabel));
              expect(find.text(autoDone), findsOneWidget);
              expect(Save.read()!.results.last.sublist(6), [at.age, at.leg + 1, at.foe, 1]);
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
            await tap(tester, find.text(continueLabel));
            if (Save.read()!.step == Step.result && at.results.length == Save.read()!.results.length && find.text(skipLabel).evaluate().isNotEmpty) {
              // 1代目の物語の大会は、成績のあとに会話がある
              await read(tester);
              await tap(tester, find.text(continueLabel));
            }
          case Step.gift:
            await tap(tester, find.byType(Panel).first);
          case Step.grow:
            // その日いちばん良かったことに合う力が伸びる。いっぱいなら、ほかの力
            if (y < 8) expect(at.grew, Power.values[y % 3]);
            expect(find.text(growTitle(powerTexts[at.grew!.index].$1)), findsOneWidget);
            await tap(tester, find.text(continueLabel));
          case Step.plan || Step.board || Step.end:
            fail('${at.step}');
        }
      }
      final done = Save.read()!;
      expect(ways, {'play', 'auto', 'pass'});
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
      expect(heir.grown[old.forte.index], Life.gift + (heir.trait!.lean == old.forte ? Life.born : 0));
      // 2代目からの物語も、会話で進む
      expect(isTalk(sceneText(heir)), isTrue);
      await read(tester);
      await tap(tester, find.text(say(heir.scene.choices[0].say, heir)));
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
    expect(Save.read()!.results, [[13, 12, 2, 1, 0, 0, 16, 0, 0, 0]]);
    expect(find.text(lostHeadline), findsOneWidget);
  });

  testWidgets('続けて2回押しても、次の画面の選択肢は選ばれない', (tester) async {
    Save.update(Life(family: '高橋', given: '樹', female: false)
      ..year = 6
      ..step = Step.between);
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.textContaining(resumeLife));
    await read(tester);
    final at = tester.getCenter(find.text(continueLabel));
    await tester.tapAt(at);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(at);
    }
    await tester.pump(const Duration(seconds: 1));
    expect((Save.read()!.step, Save.read()!.told), (Step.daily, null));
    await tap(tester, find.byType(Panel).first);
    expect(Save.read()!.told, 0);
  });

  testWidgets('ほかの選手が優勝すると、順位とその名前が出る', (tester) async {
    final life = Life(family: '高橋', given: '樹', female: false)..year = 6;
    WebViewPlatform.instance = FakeWeb([[5, 4], [4, 4], [4, 5]])..champion = 3;
    Save.update(life..choose(0));
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.textContaining(resumeLife));
    expect(find.textContaining(skyLabel('rain')), findsOneWidget);
    await go(tester);
    expect(find.text(placeLabel(4)), findsWidgets); // 見出しと、最終の順位表
    expect(find.text(championLabel(rivalsOf(6)[1])), findsOneWidget);
    await tap(tester, find.text(continueLabel));
    expect(find.text(beatsOf(cupOther[6]!).first.$2), findsOneWidget);
    expect(Save.read()!.field, isEmpty);
  });

  testWidgets('人生が無くても練習場で打てて、合計の自己ベストが残る', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final web = FakeWeb(const []);
    WebViewPlatform.instance = web;
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.text(practiceLabel));
    await tap(tester, find.text(drillTexts['out']!.$1));
    expect(web.plays.single['drill'], 'out');
    expect((web.plays.single['me'] as Map).containsKey('ult'), isFalse);
    expect(find.byType(MatchScreen), findsNothing);
    expect(find.text(drillBest(21.5)), findsOneWidget);
    expect(Save.life.value, isNull);
  });

  test('人生で通る年は、続けて同じコースにならない', () {
    // 1代目は14大会で12のコース。同じ所へ戻るのは、物語で要る2つ（南の島と、父と同じ18番）だけ。2代目からは、全部ちがう
    List<int> of(Life l) => [for (final y in l.path) (l..year = y).course]; // 物語の大会のコース
    final first = of(Life(family: 'a', given: 'b', female: false));
    expect(first.toSet(), hasLength(first.length - 2));
    expect([years[17].holes, years[18].holes], [years[7].holes, years[9].holes]);
    for (var i = 1; i < route.length; i++) {
      expect(years[route[i]].holes, isNot(years[route[i - 1]].holes));
    }
    final heir = Life(family: 'a', given: 'b', female: false)..gen = 2;
    final later = of(heir);
    expect(later.toSet(), hasLength(later.length));
    final third = of(Life(family: 'a', given: 'b', female: false)..gen = 3);
    expect(third.toSet(), hasLength(third.length));
    expect({...first, ...later, ...third}, hasLength(placeNames.length));
    expect((heir..year = 6).holes, [45, 46, 47]);
    expect(sceneText(heir..year = 8), contains(placeNames[14]));
    final ages = [for (final y in route) years[y].age];
    expect(ages, [...ages]..sort());
    expect(ages.first, 16);
    for (final y in years) {
      expect(y.holes, [for (var i = 0; i < 3; i++) y.holes.first ~/ 3 * 3 + i]);
    }
    expect(placeNames.length, placeArts.length);
  });

  test('保存して読み直しても同じ。勝てばクラブを選べ、打ち方に合う力が伸び、節目で必殺技を覚える', () {
    final l = Life(family: '高橋', given: '凛', female: true);
    expect((l.score(Power.pow), Life.gradeOf(l.score(Power.pow))), (36, 0));
    for (final y in route) {
      final won = y != 7; // 17歳だけ負ける
      expect(l.year, y);
      l.choose(0);
      l.hole({'card': [[3, 4], [4, 4], [won ? 4 : 6, 4]], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'gauge': 0, 'day': const [2, 0, 0], 'field': const []});
      l.finish(won ? 1 : 2, won ? 0 : 1);
      final before = l.grown[0], ease = [for (final p in Power.values) l.easeOf(p)];
      l.leaveResult();
      expect(l.step, y == route.last ? Step.end : won && l.have.length < gears.length ? Step.gift : Step.grow);
      final copy = Life.fromJson(l.toJson());
      expect(copy.toJson(), l.toJson());
      if (l.step == Step.gift) l.take(l.gifts.first);
      if (l.step == Step.grow) {
        expect(l.ult, l.grown[0] >= Life.ultAt ? Power.pow : null);
        final n = [...l.grown];
        // 高校のあいだは大きく、プロは少しずつ。良かった力は、もう少し伸びる
        final g = gains[l.pace], one = g[ease[0]];
        expect(l.ups, [min(one + (y < 8 ? 2 : l.pace == 2 && one > 0 ? 0 : 1), Life.top - before), g[ease[1]], g[ease[2]]]);
        final again = Life.fromJson(l.toJson());
        expect(again.grown, n); // 開き直しても、2度は伸びない
        l.leaveGrow();
        // 次の物語の大会まで、毎年。どこで閉じても、同じ所から始まる
        while (l.step != Step.scene) {
          expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
          pass(l);
        }
        expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
      }
    }
    expect(l.seen.toSet(), hasLength(l.seen.length)); // 1つの人生で、同じ出来事は出ない
    expect(l.seen.length, greaterThan(31));
    expect(l.step, Step.end);
    expect((l.saidAt(7), l.beat(7), l.beat(8), l.beat(3)), (0, false, true, null));
    // 1つに打ちこんでも、S に届くのはプロになってから。ほかの2つは満タンにならない
    expect(Life.gradeOf(l.score(Power.pow)), 6);
    expect(l.score(Power.tight), inInclusiveRange(48, 68));
    expect(l.have.length, gears.length); // 最後の優勝では、もうもらわない
    expect(l.duel(rivalFoe), (6, 0));
    expect(((l.match()['me'] as Map)['ult'] as Map)['up'], isTrue);
    expect(((l.match()['foe'] as Map)['ult'] as Map)['k'], 1);
  });

  test('前の版で保存した人生も、続きから始まる', () {
    final j = Life(family: 'a', given: 'b', female: false).toJson()
      ..addAll({'step': 'grow', 'grown': [5, 0, 0]})
      ..addAll({'results': [[12, 13], [14, 13]]})
      ..removeWhere((k, _) => const ['field', 'ult', 'grew', 'gauge', 'day', 'trait'].contains(k));
    final l = Life.fromJson(j);
    expect((l.ult, l.step, l.grew), (Power.pow, Step.grow, Power.pow));
    // 画面の数字は、前の物差しと同じ。特性も付く
    expect(l.grown[0], greaterThanOrEqualTo(40));
    expect(l.trait, isNotNull);
    expect(l.results.map((r) => (Life.placeOf(r), Life.wonOf(r))), [(1, true), (2, false)]);
  });

  test('10歳から始まっていたころの途中の人生は、16歳の県予選から続けられる', () {
    final j = Life(family: 'a', given: 'b', female: false).toJson()
      ..addAll({'step': 'grow', 'year': 3, 'grew': 'pow', 'grown': [5, 1, 1], 'results': [[12, 13, 1, 0], [14, 13, 2, 1], [11, 12, 1, 0], [12, 12, 3, 4]]})
      ..remove('ups')
      ..remove('trait');
    final l = Life.fromJson(j);
    expect((l.year, l.age, l.step, l.card.length), (6, 16, Step.between, 0));
    expect(l.grown, [40, 8, 8]);
    expect(l.duel(rivalFoe), (1, 0));
    expect((Records()..past(l)).cups, {0: ['a b'], 2: ['a b']});
    l.leaveBetween();
    expect(l.match()['talk'], foeTalks[6]);
  });

  test('高校卒業で終わっていた人生は、プロへ続く', () {
    final j = Life(family: 'a', given: 'b', female: false).toJson()
      ..addAll({'step': 'end', 'year': 8, 'results': [[12, 13, 1, 0, 0], [12, 13, 2, 3, 8]]})
      ..remove('gen');
    final l = Life.fromJson(j);
    expect((l.step, l.gen), (Step.result, 1));
    l.leaveResult();
    expect(l.step, Step.grow);
    l.leaveGrow();
    expect((l.age, l.step, l.saidAt(8)), (19, Step.between, null));
  });

  test('日々の過ごし方と特性で、伸びやすさが決まる。過ごし方を変えると、型も変わる', () {
    final l = Life(family: 'a', given: 'b', female: false);
    List<int> eases() => [for (final p in Power.values) l.easeOf(p)];
    expect(eases(), [1, 1, 1]);
    expect(l.style, isNull);
    l.days.addAll([2, 2, 0]);
    expect(eases(), [1, 2, 0]);
    expect(l.style, Power.spin);
    l.days.addAll([1, 1, 1, 1, 1, 1]);
    expect(l.style, Power.tight);
    final born = Life(family: 'a', given: 'b', female: false, trait: traits.first);
    expect(born.easeOf(Power.pow), 0);
    expect(born.grown, [Life.born, 0, 0]);
    expect(Life.fromJson(born.toJson()).grown, born.grown);
  });

  test('飛距離は、力・クラブ・特性が全部重なっても頭打ち。伸びれば必ず遠くなり、女子は少し短い', () {
    final l = Life(family: 'a', given: 'b', female: false, trait: traits.first)
      ..year = 11
      ..xp = Life.wakeAt
      ..use[0] = 'd1';
    final far = [for (var n = 0; n <= Life.top; n++) l.driveAt(n)];
    expect(far.last, inInclusiveRange(305, 320)); // 転がる分も入れて
    expect(far[Life.skillAt] - far[Life.skillAt - 1], inInclusiveRange(10, 12)); // 技の「さらに10ヤード」
    final her = Life(family: 'a', given: 'b', female: true)..year = 11;
    final him = Life(family: 'a', given: 'b', female: false)..year = 11;
    expect(her.drive / him.drive, closeTo(.9, .01));
    expect([her.match()['tees'], him.match()['tees']], [Life.herTees, null]);
    expect([(her.match()['foe'] as Map)['far'], (him.match()['foe'] as Map)['far']], [Life.herFar, null]);
    for (var n = Life.unit; n <= Life.top; n += Life.unit) {
      expect(far[n], greaterThan(far[n - Life.unit]));
    }
  });

  test('特性は試合に効き、優勝が続くと相手が強くなる', () {
    Map<String, Object?> play(String id, {List<int> places = const []}) {
      final l = Life(family: 'a', given: 'b', female: false, trait: traits.firstWhere((t) => t.id == id))..year = 7;
      l.results.addAll([for (final p in places) [12, 13, p, p == 1 ? 0 : 1, 0, 0]]);
      l.step = Step.scene;
      l.choose(0);
      return l.match();
    }
    expect((((play('wind')['me'] as Map)['gear'] as List)[0] as Map)['wind'], closeTo(.6, .05));
    expect((((play('calm')['me'] as Map)['gear'] as List)[2] as Map)['tight'], closeTo(1.2, .1));
    expect((play('mud')['me'] as Map)['touch'], closeTo(.2, .1));
    expect((play('stage')['gauge'], play('mud')['gauge']), (1, 0));
    num sd(List<int> places) => (play('mud', places: places)['foe'] as Map)['sd'] as num;
    expect(sd([1, 1]), lessThan(sd([])));
    expect(sd([2]), sd([]));
    expect(sd([1, 2, 2, 2]), greaterThan(sd([])));
  });

  test('技は、覚えて、極めて、3つまで持っていける。整えた年は、1年で極まる', () {
    final l = Life(family: 'a', given: 'b', female: false, random: Random(3))..year = 6;
    l.takeCare(Care.push);
    final first = l.offers.first;
    l.learn(first);
    expect([l.waza, l.carry, l.step], [{first: 1}, [first], Step.scene]);
    for (var n = 0; l.waza.length < 4; n++) {
      l.takeCare(Care.tune);
      expect(l.offers, n == 0 ? contains(first) : hasLength(3)); // 覚えかけは、また出る
      l.learn(l.offers.firstWhere((w) => w != first));
    }
    expect(l.mastered, hasLength(3));
    expect(l.carry, hasLength(Life.carryMax));
    expect(l.carry, isNot(contains(l.fresh)));
    l.toggle(l.fresh!); // いっぱいなら入らない
    expect(l.carry, hasLength(Life.carryMax));
    l
      ..toggle(first)
      ..toggle(l.fresh!);
    expect((l.match()['me'] as Map)['arts'], {for (final w in l.carry) w: 2});
    while (l.step != Step.train || l.offers.isNotEmpty) {
      l.takeCare(Care.tune);
      if (l.offers.isEmpty) break; // 全部極めたら、選ばずに次へ
      l.learn(l.offers.first);
    }
    expect([l.step, l.mastered], [Step.scene, wazas]);
  });

  test('けがは、疲れがいっぱいのまま鍛えたときだけ。鍛えてきた人は、衰えが遅い', () {
    final l = Life(family: 'a', given: 'b', female: false)..year = 9;
    final well = l.drive;
    for (var i = 1; i <= Life.tiredMax; i++) {
      l.takeCare(Care.push);
      expect((l.tired, l.hurt, l.drive), (i, false, well));
    }
    l.takeCare(Care.push);
    expect((l.hurt, l.tired, l.pushUp), (true, 1, 0));
    expect(l.drive, lessThan(well));
    l.takeCare(Care.rest);
    expect((l.hurt, l.tired, l.drive), (false, 0, well));
    expect((l..year = 11).faded, 0);
    l.year = 13;
    final slow = (l..trained = 4).drive, fast = (l..trained = 0).drive;
    expect(slow - fast, greaterThan(6));
    expect((l.match()['me'] as Map)['near'], closeTo(.6, .01));
  });

  test('0.45 までの人生は、通った大会の数だけ、技を覚えている', () {
    final l = Life(family: 'a', given: 'b', female: false)..results.addAll([for (var i = 0; i < 7; i++) [12, 13, 1, 0, route[i], 0]]);
    final old = Life.fromJson(l.toJson()..removeWhere((k, _) => const ['waza', 'carry', 'offers', 'fresh', 'care', 'tired', 'trained', 'hurt'].contains(k)));
    expect([old.waza, old.carry, old.tired], [{'slope': 1, 'read': 1}, ['slope', 'read'], 0]);
  });

  Life cup(Life l, List<List<int>> card, int place, {Map<String, Object> more = const {}, List<int> day = const [0, 0, 0]}) => l
    ..choose(0)
    ..hole({'card': card, 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'gauge': 0, 'day': day, 'field': const [], ...more})
    ..finish(place, place == 1 ? 0 : 1);

  /// 大会のあとから、次の物語の大会の場面まで。物語の無い大会には、出ない。
  void toNext(Life l) {
    l.leaveResult();
    while (l.step != Step.scene && l.step != Step.end) {
      pass(l);
    }
  }

  test('負けた理由から次の課題が決まり、果たすと、順位に関係なく余分に伸びる', () {
    final l = cup(Life(family: 'a', given: 'b', female: false), [[3, 3], [6, 4], [4, 4]], 2, more: {'water': 1, 'putt': 6, 'miss': .4});
    expect((l.turning, l.task, l.met, l.miss), ((1, 2), 'water', null, .4));
    expect(slipText(l.slips), contains('池'));
    toNext(l);
    expect(l.match()['task'], taskTexts['water']);
    cup(l, [[4, 4], [5, 4], [4, 4]], 2);
    expect((l.met, l.task), ('water', 'near'));
    final before = l.grown[1];
    l.leaveResult();
    expect(l.grown[1] - before, greaterThan(gains[0][l.easeOf(Power.tight)]));
    expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
  });

  test('特性は、合った働きを2回すると目覚め、子にも少し伝わる', () {
    final l = Life(family: 'a', given: 'b', female: false, trait: traits.firstWhere((t) => t.id == 'mud'));
    cup(l, [[4, 4], [4, 4], [5, 4]], 2, more: {'save': 1});
    expect((l.stir, l.awake), (1, false));
    toNext(l);
    cup(l, [[4, 4], [4, 4], [5, 4]], 2, more: {'save': 1});
    expect((l.stir, l.awake, traitName(l)), (2, true, traitTexts['mud']!.$4));
    expect((l.match()['me'] as Map)['touch'], greaterThan(.4));
    expect(Life.heirOf(l, given: 'c', female: false, trait: l.trait).xp, 1);
    expect(Life.heirOf(l, given: 'c', female: false, trait: traits.first).xp, 0);
  });

  test('前に会った人の続きは、会った人生にだけ出る。教えた小学生は、プロの大会に名前が出る', () {
    for (var n = 0; n < 40; n++) {
      final l = Life(family: 'a', given: 'b', female: false)..year = 11;
      final met = n.isEven;
      if (met) l.kept[kidDaily] = 1;
      l.leaveBetween();
      expect(l.asks, hasLength(3));
      expect(l.asks.where(sequels.containsKey), met ? [31] : isEmpty);
      expect(l.rivals.contains(kidName), met);
      expect(l.rivals.toSet(), hasLength(6));
    }
  });

  test('2代目からは、毎年1つ、親とのことが出る。教えた子の名前は代で変わり、予選の線の年も話が締まる', () {
    for (final gen in [1, 2, 3]) {
      final l = Life(family: 'a', given: 'b', female: false)
        ..gen = gen
        ..mother = gen == 3
        ..kept[kidDaily] = 1;
      for (final y in l.path.skip(1)) {
        l
          ..year = y
          ..leaveBetween();
        expect(l.asks.where(heirDailies.contains), hasLength(gen > 1 ? 1 : 0));
        expect(l.asks.toSet(), hasLength(l.pace == 2 ? 2 : 3));
        while (l.step == Step.daily) {
          if (l.asks[l.asked] == 31) expect(dailyText(l), contains(kidOf(gen)));
          l
            ..answer(0)
            ..leaveDaily();
        }
      }
      l.year = 11;
      expect(l.rivals, contains(kidOf(gen)));
      l
        ..year = 13
        ..cut = 0
        ..sums = [missedCut, 0];
      expect(afterOf(l, 2), contains('10歳の子が走ってきた'));
      expect(afterOf(l, 2).contains('父'), gen < 3);
    }
  });

  test('氷室は、こちらの型に備えた力を伸ばしてくる', () {
    final l = Life(family: 'a', given: 'b', female: false)..year = 6;
    expect(l.counter, isNull);
    l.days.addAll([0, 0, 0]);
    expect(l.counter, Power.tight);
    expect(l.foeScores[1], greaterThan(l.foeScores[0]));
    l.year = 7; // 天野は変わらない
    expect(l.counter, isNull);
  });

  test('引退すると、戦績と育て方で呼び名が付き、家と記録に残る', () {
    Life end(List<int> places, List<int> grown) {
      final l = Life(family: 'a', given: 'b', female: false)
        ..year = 13
        ..step = Step.result;
      l.grown.setAll(0, grown);
      l.results.addAll([for (final (i, p) in places.indexed) [12, 13, p, p == 1 ? 0 : 1, route[i], 0]]);
      return l;
    }
    expect(titleOf(end([3, 3, 3, 3, 3, 3, 3, 3, 3], [50, 20, 20])), titleHeads[7] + styleTexts[0]);
    expect(titleOf(end([2, 2, 2, 3, 3, 3, 3, 3, 3], [20, 20, 50])), titleHeads[6] + styleTexts[2]);
    final l = end([1, 1, 1, 1, 1, 1, 1, 1, 1], [30, 30, 30]);
    expect(titleOf(l), titleHeads[0] + styleTexts[3]);
    final r = Records()..cup(l, 0)..cup(l, 0);
    expect(Records.fromJson(r.toJson()).titles, [titleOf(l)]);
    final kid = Life.heirOf(l, given: 'c', female: false);
    expect(Life.fromJson(kid.toJson()).elders.single.title, titleOf(l));
  });

  test('大会は、最後の3ホールの前まで進む。プロは2日目に、予選通過の線がある', () {
    var cuts = 0, passed = 0;
    for (final y in route.skip(1)) {
      for (var n = 0; n < 60; n++) {
        final l = Life(family: 'a', given: 'b', female: false, random: Random(n))
          ..year = y
          ..choose(0)
          ..leaveHome()
          ..go(Power.values[n % 3]);
        expect(l.start, hasLength(l.rivals.length + 2));
        for (final p in [0, 1]) {
          expect(l.rounds[p].fold(0, (a, b) => a + b), l.start[p]); // 1日ごとの和が、通算
        }
        expect(l.rounds[0], hasLength(l.cut == null ? l.dayCount : 2));
        expect((l.match()['rivals'] as List).last['start'], l.start.last);
        expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
        if (l.cut case final line?) {
          cuts++;
          expect(y, greaterThan(9));
          expect(l.start[0] - line, inInclusiveRange(0, 2));
          final ok = n.isEven;
          l
            ..hole({'card': [[4, 4], [4, 4], [4, 4]], 'sum': [line + (ok ? 0 : 1), line], 'marks': const <String, dynamic>{}, 'n': 12, 'perf': 0, 'gauge': 0, 'day': const [0, 0, 0], 'field': [for (final _ in l.rivals) [0, 0, 0]]})
            ..finish(1, 0);
          final r = l.results.last;
          expect((r[0] == missedCut, r[1] == missedCut, Life.wonOf(r)), (!ok, false, false));
          expect(Life.placeOf(r), ok ? greaterThan(3) : greaterThan(20));
          expect(Life.championOf(r) - 2, lessThan(l.rivals.length));
          if (ok) passed++;
        } else {
          l
            ..hole({'card': [[3, 4], [3, 4], [3, 4]], 'sum': [-60, l.start[1]], 'marks': const <String, dynamic>{}, 'n': 9, 'perf': 0, 'gauge': 0, 'day': const [0, 0, 0], 'field': [for (final _ in l.rivals) [0, 1, 0]]})
            ..finish(1, 0);
          expect(l.finals.first, (0, -60, 1));
        }
        // 最終の順位表は、全員が並び、自分の順位は結果と同じ。優勝は1人
        expect(l.finals, hasLength(l.rivals.length + 2));
        expect(l.finals.where((e) => e.$3 == 1).single.$1, Life.championOf(l.results.last));
        final me = l.finals.firstWhere((e) => e.$1 == 0);
        expect(me.$3, l.results.last[0] == missedCut ? null : Life.placeOf(l.results.last));
        expect(Life.fromJson(l.toJson()).finals, l.finals);
      }
    }
    expect(cuts, greaterThan(10));
    expect(passed, greaterThan(3));
  });

  test('力の中の4つは、平均がその力の数字。使ったものほど伸び、試合に効く。賞金の順位は、勝つと上がる', () {
    final l = Life(family: 'a', given: 'b', female: false, random: Random(1));
    Iterable<int> four(Power p) => Part.values.skip(p.index * 4).take(4).map((q) => l.grown[p.index] + l.bias[q.index]);
    while (l.next != null) {
      cup(l, [[4, 4], [4, 4], [3, 4]], 1);
      if (l.year > 9) {
        expect(l.money, lessThanOrEqualTo(l.moneyWas));
        expect(l.prizeOf(l.results.last), greaterThan(0));
      }
      toNext(l);
      for (final p in Power.values) {
        expect(four(p).reduce((a, b) => a + b), 4 * l.grown[p.index]);
        expect(four(p).every((n) => n <= Life.top), isTrue);
      }
    }
    // 砂にばかり入った大会のあとは、砂から出す力がいちばん伸びる
    final s = Life(family: 'a', given: 'b', female: false)
      ..choose(0)
      ..hole({'card': [[4, 4], [4, 4], [5, 4]], 'marks': const <String, dynamic>{}, 'n': 13, 'perf': 0, 'sand': 4, 'gauge': 0, 'day': const [0, 0, 0], 'field': const []})
      ..finish(2, 1)
      ..leaveResult();
    expect(s.partUps[Part.sand.index], greaterThan(s.partUps[Part.stop.index]));
    s.bias[Part.sand.index] = 20;
    final me = s.match()['me'] as Map;
    expect(me['sandy'], greaterThan(me['touch'] as num));
    // 0.48 までの人生は、4つとも同じ数字から
    final old = Life.fromJson(s.toJson()..remove('bias'));
    expect(old.partOf(Part.sand), old.grown[2]);
  });

  test('間の年の成績は、1年もとばない。賞金の順位が下なら、次の年は予選会から', () {
    final l = Life(family: 'a', given: 'b', female: false, random: Random(1));
    while (true) {
      cup(l, [[4, 4], [4, 4], [5, 4]], 2);
      if (l.next == null) break;
      toNext(l);
    }
    expect([for (final s in l.seasons) s.age], [for (var a = 20; a < 45; a++) a]);
    expect(l.seasons.first.seat, isFalse);
    for (var i = 1; i < l.seasons.length; i++) {
      expect(l.seasons[i].seat, l.seasons[i - 1].rank <= Life.seatRank);
    }
    expect(l.seasons.firstWhere((s) => s.age == Life.hurtAge + 1).seat, isFalse);
  });

  test('プロは毎年、大会が4つ。出ないことも、任せることもできる。2つ目からは疲れがたまり、いっぱいで出ると、けが', () {
    final l = Life(family: 'a', given: 'b', female: false, random: Random(3))
      ..year = 11
      ..at = 28
      ..seat = true
      ..step = Step.season;
    while (l.step != Step.home) {
      pass(l);
    }
    // 物語の無い年。1つ目は出ない、2つ目は任せる
    expect((l.age, l.leg, l.isStory, cupName(l), l.tiring), (28, 0, false, '春の開幕戦', false));
    expect(calendarFor(l).map((c) => c.$4), [null, null, null, null]);
    final course = l.course;
    l.skip();
    expect((l.leg, l.course == course, l.sky == 'snow'), (1, false, false));
    final grown = [...l.grown];
    l.auto();
    expect((l.step, l.tired, l.tiring), (Step.result, 0, true));
    expect(l.results.single.sublist(4), [11, 0, 28, 2, l.foe, 1]);
    expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
    l.leaveResult();
    if (l.step == Step.gift) l.take(l.gifts.first);
    expect((l.step, l.leg), (Step.home, 2));
    // 終わった大会の成績が、1年の予定に残る
    expect(calendarFor(l).map((c) => c.$4), ['休み', Life.wonOf(l.results.last) ? '優勝' : l.results.last[0] == missedCut ? missedHeadline : placeLabel(Life.placeOf(l.results.last)), null, null]);
    expect(l.grown, grown); // 任せた大会では、伸びない
    // 3つ目は自分で打つ。その年2つ目なので、疲れが1つ
    l
      ..leaveHome()
      ..go(Power.pow);
    expect(l.tired, 1);
    l
      ..hole({'card': [[4, 4], [4, 4], [4, 5]], 'sum': [l.start[0] + 12, l.start[1] + 13], 'marks': const <String, dynamic>{}, 'n': 12, 'perf': 0, 'gauge': 0, 'day': const [0, 3, 0], 'field': const []})
      ..finish(3, 2);
    l.leaveResult();
    if (Life.placeOf(l.results.last) < 6) expect(l.ups, [0, 1, 0]); // 5位までなら、1つ伸びる
    // 疲れがいっぱいのまま出ると、けがをする
    final t = Life(family: 'a', given: 'b', female: false)
      ..year = 11
      ..at = 28
      ..tired = Life.tiredMax
      ..results.add([0, 0, 9, 2, 11, 0, 28, 1, 2, 0])
      ..step = Step.home;
    t.auto();
    expect((t.hurt, t.tired), (true, 1));
    // 年間最終戦は、前の年に30位までか、その年に5位までの人だけ。出られなければ、年が明ける
    for (final rank in [20, 60]) {
      final f = Life(family: 'a', given: 'b', female: false)
        ..year = 11
        ..at = 28
        ..leg = 2
        ..seat = true
        ..seasons.add((age: 27, cups: 20, wins: 0, best: 9, rank: rank, seat: true))
        ..step = Step.home
        ..skip();
      expect((f.age, f.leg, f.step), rank < 30 ? (28, 3, Step.home) : (29, 0, Step.season));
      if (rank > 30) expect((f.seasons.last.age, f.lately.length), (28, 2));
    }
    // 出る権利の無い年でも、優勝すれば年間最終戦に出られる
    for (final place in [1, 3]) {
      final w = Life(family: 'a', given: 'b', female: false)
        ..year = 11
        ..at = 28
        ..leg = 2
        ..seat = false
        ..results.add([0, 0, place, place - 1, 11, 0, 28, 1, 2, 0]);
      expect(w.finalist, place == 1);
    }
    // 物語の大会は、決まった月。出ないことは選べない
    final s = Life(family: 'a', given: 'b', female: false)
      ..year = 11
      ..at = 30
      ..leg = 1
      ..step = Step.home
      ..skip();
    expect((s.leg, s.isStory, s.step, cupName(s)), (2, true, Step.scene, cupNames[11]));
    // 物語の大会が終わって先の年へ進んでも、予定には、その大会の名前と成績が残る
    final after = Life(family: 'a', given: 'b', female: false)
      ..year = 13
      ..at = 38
      ..leg = 2
      ..results.add([0, 0, 7, 2, 12, 0, 38, 0, 2, 0]);
    expect(calendarFor(after)[1], (7, '世界', false, placeLabel(7)));
    expect([for (var i = 0; i < 4; i++) cupOn(after, i)!.isStory], [false, true, false, false]);
    expect([cupName(cupOn(after, 1)!), cupName(cupOn(after, 2)!)], [cupNames[12], cupName(after)]);
    // 0.46 までのプロの途中は、物語の大会の前から続く
    final old = Life.fromJson((Life(family: 'a', given: 'b', female: false)..year = 12).toJson()..remove('at')..remove('leg'));
    expect((old.age, old.leg, old.isStory), (38, 1, true));
  });

  test('0.32 の大会の途中と、プロの途中は、そのまま続けられる', () {
    final l = Life(family: 'a', given: 'b', female: false)
      ..year = 11
      ..choose(0)
      ..card = [[4, 4]];
    final j = l.toJson()..removeWhere((k, _) => const ['start', 'rounds', 'pack', 'cut', 'tactic', 'sums', 'seat', 'seasons'].contains(k));
    final old = Life.fromJson(j);
    expect((old.direct, old.seat, old.match()['start'], (old.match()['rivals'] as List).length), (true, true, null, 6));
  });

  test('同点のままでは終わらない', () {
    final l = Life(family: 'a', given: 'b', female: false)..choose(1);
    l.hole({'card': [[3, 3], [4, 4], [4, 4]], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'gauge': 0, 'day': const [2, 0, 0], 'field': const []});
    l.finish(1, 0);
    expect(l.step, Step.home);
    // ほかの選手が優勝したなら、相手と同じ打数でも終わる。勝ち負けには数えない
    l.finish(3, 4);
    expect((l.step, l.duel(years[0].foe)), (Step.result, (0, 0)));
  });
}
