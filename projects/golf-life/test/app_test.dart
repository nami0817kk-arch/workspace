import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/gear.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/peer.dart';
import 'package:golf_life/game/tour.dart';
import 'package:golf_life/game/records.dart';
import 'package:golf_life/life_screen.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/match_screen.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/sound.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web.dart';
import 'walk.dart';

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

  testWidgets('大会の途中でやめても、終えたホールの次から始まる', (tester) async {
    final web = FakeWeb([[3, 4]])..finish = false;
    WebViewPlatform.instance = web;
    Save.update(Life(family: '高橋', given: '樹', female: false)..leaveTale());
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

  testWidgets('ホールの途中で抜けても、打った所から続く。ホールが終われば消える', (tester) async {
    final web = FakeWeb([])
      ..finish = false
      ..mid = {'i': 0, 'turn': 0, 'P': [{'shots': 2}, {'shots': 1}]};
    WebViewPlatform.instance = web;
    Save.update(Life(family: '高橋', given: '樹', female: false)..leaveTale());
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.textContaining(resumeLife));
    await tap(tester, find.text(goCup));
    expect(web.plays.single['mid'], isNull);
    await tap(tester, find.descendant(of: find.byType(MatchScreen), matching: find.text(backLabel)));
    expect(Save.read()!.mid, web.mid);
    web
      ..mid = null
      ..holes = [[5, 4]];
    await tap(tester, find.text(resumeCup(0)));
    expect((web.plays.last['mid'] as Map)['P'], [{'shots': 2}, {'shots': 1}]);
    expect(Save.read()!.card, [[5, 4]]);
    expect(Save.read()!.mid, isNull);
  });

  testWidgets('コースができなければ、1度だけ自分で開き直し、だめならわけを出す', (tester) async {
    final web = FakeWeb([[3, 4]])
      ..finish = false
      ..builds = false;
    WebViewPlatform.instance = web;
    await tester.pumpWidget(MaterialApp(home: MatchScreen(Life(family: '高橋', given: '光', female: false))));
    await tester.pump(const Duration(seconds: 1));
    expect((web.pages, find.text(courseFailed).evaluate().length), (1, 0));
    await tester.pump(const Duration(seconds: 20));
    await tester.pump(const Duration(seconds: 1));
    expect((web.pages, find.text(courseFailed).evaluate().length), (2, 0));
    await tester.pump(const Duration(seconds: 20));
    expect((web.pages, find.text(courseFailed).evaluate().length), (2, 1));
    web.builds = true;
    await tap(tester, find.text(retryLabel));
    await tester.pump(const Duration(seconds: 30));
    expect((web.pages, find.text(courseFailed).evaluate().length), (3, 0));
  });

  testWidgets('大会の前の画面で試合のページを先に開き、そのまま使う。止められていたら開き直す', (tester) async {
    for (final asleep in [false, true]) {
      final web = FakeWeb([[3, 4]])
        ..finish = false
        ..asleep = asleep;
      WebViewPlatform.instance = web;
      final life = Life(family: '高橋', given: '樹', female: false)..leaveTale();
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: LifeScreen(life)));
      await tester.pump(const Duration(seconds: 1));
      expect((web.pages, web.preps.length, web.plays.length), (1, asleep ? 0 : 1, 0));
      web.asleep = false;
      await tap(tester, find.text(goCup));
      if (asleep) await tester.pump(const Duration(seconds: 9));
      await tester.pump();
      expect((web.pages, web.plays.length), (asleep ? 2 : 1, 1));
      if (!asleep) expect(web.plays.single['holes'], web.preps.single['holes']);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('続けて2回押しても、次の画面の選択肢は選ばれない', (tester) async {
    WebViewPlatform.instance = FakeWeb([]);
    Save.update(Life(family: '高橋', given: '樹', female: false)
      ..year = 7
      ..step = Step.month);
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.textContaining(resumeLife));
    final at = tester.getCenter(find.text(goNext));
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(Save.read()!.step, Step.home);
  });

  testWidgets('ほかの選手が優勝すると、順位とその名前が出る', (tester) async {
    final life = Life(family: '高橋', given: '樹', female: false)..year = 6;
    WebViewPlatform.instance = FakeWeb([[5, 4], [4, 4], [4, 5]])..champion = 3;
    Save.update(life..leaveTale());
    await tester.pumpWidget(const GolfLifeApp());
    await tap(tester, find.textContaining(resumeLife));
    for (final t in skyLabel('rain').split('　')) {
      expect(find.textContaining(t), findsOneWidget);
    }
    await go(tester);
    expect(find.text(placeLabel(4)), findsWidgets); // 見出しと、最終の順位表
    expect(find.text(championLabel(rivalsOf(6)[1])), findsOneWidget);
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
    expect({...first, ...later, ...third}, hasLength(20)); // 番号20からのコースは、日程の大会だけ
    expect((heir..year = 6).holes, [45, 46, 47]);
    final ages = [for (final y in route) years[y].age];
    expect(ages, [...ages]..sort());
    expect(ages.first, 16);
    for (final y in years) {
      expect(y.holes, [for (var i = 0; i < 3; i++) y.holes.first ~/ 3 * 3 + i]);
    }
    expect(placeNames.length, placeArts.length);
  });

  test('保存して読み直しても同じ。勝てばクラブを選べ、練習した分野が伸び、節目で必殺技を覚える', () {
    final l = Life(family: '高橋', given: '凛', female: true);
    expect(l.areaOf(Area.far), inInclusiveRange(36, 46));
    l.leaveTale();
    for (final y in route) {
      final won = y != 7; // 17歳だけ負ける
      expect(l.year, y);
      cup(l, [[3, 4], [4, 4], [won ? 4 : 6, 4]], won ? 1 : 2, day: const [2, 0, 0]);
      expect(l.earnedPts, greaterThan(0));
      final n = [...l.skills];
      final again = Life.fromJson(l.toJson());
      expect([again.skills, again.toJson()], [n, l.toJson()]); // 開き直しても、2度は伸びない
      l.leaveResult();
      if (y == route.last) break;
      // 次の物語の大会まで、毎年。どこで閉じても、同じ所から始まる
      while (!(l.step == Step.home && l.isStory)) {
        expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
        pass(l);
      }
      expect(l.ult, l.grown[0] >= Life.ultAt ? Power.pow : anything);
      for (final p in Part.values) {
        expect(l.at(p), inInclusiveRange(0, Life.top));
      }
    }
    l.leaveTale();
    expect(l.step, Step.end);
    // 1つに打ちこめば A より上。ほかは満タンにならない
    expect(Life.gradeOf(l.areaOf(Area.far)), greaterThan(4));
    expect(l.areaOf(Area.short), lessThan(70));
    expect(l.have.length, kitSlots); // クラブは、買わなければ増えない
    expect(l.cash, greaterThan(1000));
    expect(l.duel(rivalFoe), (6, 0));
    expect(((l.match()['foe'] as Map)['ult'] as Map)['k'], 1);
  });

  test('36の能力は、どれも試合に渡す数字を変える。伸ばすほど、説明の数字も良くなる', () {
    final full = [for (var i = 0; i < 6; i++) [0, 0, 9, 2, 11, 0, 28, i + 1, 2, 0, 1, 1]]; // もう6つ出た年
    for (final p in Part.values) {
      final l = Life(family: 'a', given: 'b', female: false)
        ..year = 7
        ..step = Step.home;
      l.skills.fillRange(0, 36, 10);
      l.hurt = p == Part.tough;
      final sky = p == Part.wet ? 6 : p == Part.cold ? 13 : 7;
      l.year = sky;
      final was = '${l.match()}', say = partEffect(l, p, 10), tiring = (l..old = 28..year = 11..results.addAll(full)).tiring;
      l
        ..old = null
        ..results.clear()
        ..year = sky
        ..skills[p.index] = 50;
      if (p == Part.stamina) {
        l..old = 28..year = 11..results.addAll(full);
        expect((tiring, l.tiring), (true, false));
      } else {
        expect('${l.match()}', isNot(was), reason: p.name);
      }
      expect(partEffect(l, p, 50), isNot(say), reason: p.name);
    }
  });

  test('点は、見せたとおりに振れる。能力の上限も、伸ばせる量もこえない。おまかせは、次のコースで要るものに多く振る', () {
    for (var n = 0; n < 40; n++) {
      final l = Life(family: 'a$n', given: 'b', female: false, random: Random(n))
        ..year = 6
        ..pts = 150;
      final got = l.suggest(l.pts, Area.values[n % 6]), was = [...l.skills], left = l.pts - l.priceOf(got), room = l.room - l.weightOf(got);
      expect(l.spend(got), isTrue);
      expect((l.pts, l.room), (left, room));
      for (final p in Part.values) {
        expect(l.at(p) - was[p.index], got[p.index]);
        expect(l.at(p), lessThanOrEqualTo(Life.top));
      }
      expect(got.reduce((a, b) => a + b), greaterThan(5));
      l.pts = 99999;
      expect(l.weightOf(l.suggest(l.pts)), lessThanOrEqualTo(l.room));
      expect(l.spend([for (final n in l.skills) Life.top - n]), isFalse);
    }
    final l = Life(family: 'a', given: 'b', female: false)..year = 6; // 雨の県予選
    l.talents.fillRange(0, 36, 1);
    l.skills.fillRange(0, 36, 5);
    final got = l.suggest(150, Area.field);
    expect(got[Part.wet.index], greaterThan(got[Part.wind.index]));
    // いっぱいまで伸びたら、それ以上は伸びない
    l.skills.fillRange(0, 36, 60);
    expect(l.suggest(500).every((n) => n == 0), isTrue);
  });

  test('前の版で保存した人生も、続きから始まる', () {
    final j = Life(family: 'a', given: 'b', female: false).toJson()
      ..addAll({'step': 'grow', 'grown': [5, 0, 0]})
      ..addAll({'results': [[12, 13], [14, 13]]})
      ..removeWhere((k, _) => const ['skills', 'talents', 'was', 'field', 'ult', 'grew', 'gauge', 'day', 'traits'].contains(k));
    final l = Life.fromJson(j);
    expect((l.ult, l.step, l.year), (Power.pow, Step.month, 6));
    // 画面の数字は、前の物差しと同じ。特性も付く
    expect(l.grown[0], greaterThanOrEqualTo(40));
    expect(l.gifts, hasLength(1));
    expect(l.results.map((r) => (Life.placeOf(r), Life.wonOf(r))), [(1, true), (2, false)]);
  });

  test('10歳から始まっていたころの途中の人生は、16歳の県予選から続けられる', () {
    final j = Life(family: 'a', given: 'b', female: false).toJson()
      ..addAll({'step': 'grow', 'year': 3, 'grew': 'pow', 'grown': [5, 1, 1], 'results': [[12, 13, 1, 0], [14, 13, 2, 1], [11, 12, 1, 0], [12, 12, 3, 4]]})
      ..removeWhere((k, _) => const ['skills', 'talents', 'was', 'traits'].contains(k));
    final l = Life.fromJson(j);
    expect((l.year, l.age, l.step, l.card.length), (6, 16, Step.month, 0));
    expect([for (final (i, n) in const [40, 8, 8].indexed) l.grown[i] - n >= -3 && l.grown[i] - n <= 8], [true, true, true]);
    expect(l.duel(rivalFoe), (1, 0));
    expect((Records()..past(l)).cups, {0: ['a b'], 2: ['a b']});
    expect(l.match()['talk'], foeTalks[6]);
    expect(l.match()['crowd'], 0);
  });

  test('高校卒業で終わっていた人生は、プロへ続く', () {
    final j = Life(family: 'a', given: 'b', female: false).toJson()
      ..addAll({'step': 'end', 'year': 8, 'grown': [30, 20, 10], 'results': [[12, 13, 1, 0, 0], [12, 13, 2, 3, 8]]})
      ..removeWhere((k, _) => const ['skills', 'talents', 'was', 'gen'].contains(k));
    final l = Life.fromJson(j);
    expect((l.step, l.gen), (Step.result, 1));
    l.leaveResult();
    expect((l.age, l.step), (19, Step.month));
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
    final born = Life(family: 'a', given: 'b', female: false, gifts: [traits.first]);
    expect(born.easeOf(Power.pow), 0);
    expect(born.talents.take(6).toList()..sort(), [1, 1, 1, 2, 2, 2]);
    expect(born.areaOf(Area.far), greaterThanOrEqualTo(Life.scoreAt(Life.born)));
    expect([Life.fromJson(born.toJson()).skills, Life.fromJson(born.toJson()).talents], [born.skills, born.talents]);
  });

  test('飛距離は、力・クラブ・特性が全部重なっても頭打ち。伸びれば必ず遠くなり、女子は少し短い', () {
    final l = Life(family: 'a', given: 'b', female: false, gifts: [traits.first])
      ..year = 11
      ..xp['spring'] = Life.wakeAt
      ..use[0] = 'd1';
    final far = [for (var n = 0; n <= Life.top; n++) (l..skills.fillRange(0, 6, n)).drive];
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
      final l = Life(family: 'a', given: 'b', female: false, gifts: [traits.firstWhere((t) => t.id == id)])..year = 7;
      l.results.addAll([for (final p in places) [12, 13, p, p == 1 ? 0 : 1, 0, 0]]);
      l.setOut(); // 月が終わって、大会へ
      return l.match();
    }
    expect((((play('wind')['me'] as Map)['gear'] as List)[0] as Map)['wind'], closeTo(.5, .05));
    expect((((play('calm')['me'] as Map)['gear'] as List)[4] as Map)['tight'], closeTo(1.35, .1));
    expect((play('mud')['me'] as Map)['touch'], closeTo(.35, .1));
    expect((play('stage')['gauge'], play('mud')['gauge']), (1, 0));
    // 試合に効く特性は、どれも、目覚める前から設定のどこかが変わる
    final plain = jsonEncode(play('late'));
    for (final t in traits.where((t) => t.mods.any((m) => m.isNotEmpty) || t.worn.keys.any(const {'near', 'tap', 'lag', 'read', 'chase', 'hold', 'rally', 'lean'}.contains))) {
      expect(jsonEncode(play(t.id)), isNot(plain), reason: t.id);
    }
    num sd(List<int> places) => (play('mud', places: places)['foe'] as Map)['sd'] as num;
    expect(sd([1, 1]), lessThan(sd([])));
    expect(sd([2]), sd([]));
    expect(sd([1, 2, 2, 2]), greaterThan(sd([])));
  });

  test('技は、点で覚えて、極めて、3つまで持っていける。能力と一緒に振っても、足りなければ何も変わらない', () {
    final l = Life(family: 'a', given: 'b', female: false)
      ..year = 6
      ..pts = 60 + 180 + 60 * 2;
    final none = List.filled(36, 0);
    expect(l.spend(none, {'low': 1}), isTrue);
    expect([l.waza, l.carry], [{'low': 1}, ['low']]);
    expect(l.spend(none, {'sand': 2, 'read': 1, 'lag': 1}), isTrue);
    expect([l.waza, l.carry, l.pts], [{'low': 1, 'sand': 2, 'read': 1, 'lag': 1}, ['low', 'sand', 'read'], 0]);
    l.toggle('lag'); // いっぱいなら入らない
    expect(l.carry, hasLength(Life.carryMax));
    l
      ..toggle('low')
      ..toggle('lag');
    expect((l.match()['me'] as Map)['arts'], {for (final w in l.carry) w: l.waza[w]});
    final add = [...none]..[0] = 1, was = [...l.skills];
    l.pts = l.costOf(Part.driver) + Life.artCost[1] - 1;
    expect([l.spend(add, {'low': 1}), l.waza['low'], l.skills], [false, 1, was]);
    l.pts = 99999;
    expect(l.spend(none, {'sand': 1}), isFalse); // もう極めている
    for (final w in wazas) {
      l.spend(none, {w: 2 - (l.waza[w] ?? 0)});
    }
    expect(l.mastered, wazas);
  });

  test('疲れとけがは、ホームで過ごす月に抜ける。きたえてきた人は、衰えが遅い', () {
    final l = Life(family: 'a', given: 'b', female: false)
      ..year = 9
      ..hurt = true
      ..tired = 3;
    final hurt = l.drive;
    l
      ..step = Step.tale
      ..past = true
      ..leaveTale()
      ..depart();
    expect([l.step, l.hurt, l.tired], [Step.month, false, 3 - 2 * l.months.length]);
    expect(l.drive, greaterThan(hurt));
    final l2 = Life(family: 'a', given: 'b', female: false)..year = 11;
    expect(l2.faded, 0);
    l2.year = 13;
    final slow = (l2..trained = 30).drive, fast = (l2..trained = 0).drive;
    expect(slow - fast, greaterThan(6));
    expect((l2.match()['me'] as Map)['near'], lessThan(.65));
  });

  test('0.45 までの人生は、通った大会の数だけ、技を覚えている', () {
    final l = Life(family: 'a', given: 'b', female: false)..results.addAll([for (var i = 0; i < 7; i++) [12, 13, 1, 0, route[i], 0]]);
    final old = Life.fromJson(l.toJson()..removeWhere((k, _) => const ['waza', 'carry', 'hits', 'fresh', 'care', 'tired', 'trained', 'hurt'].contains(k)));
    expect([old.waza, old.carry, old.tired], [{'slope': 1, 'read': 1}, ['slope', 'read'], 0]);
  });

  test('負けた理由から次の課題が決まり、果たすと、順位に関係なく余分に伸びる', () {
    final l = cup(Life(family: 'a', given: 'b', female: false), [[3, 3], [6, 4], [4, 4]], 2, more: {'water': 1, 'putt': 6, 'miss': .4});
    expect((l.turning, l.task, l.met, l.miss), ((1, 2), 'water', null, .4));
    expect(slipText(l.slips), contains('池'));
    expect(slipText([1, 0, 0, 0, 2]), 'OBが2回、池に1回。1回ごとに、1打足された');
    // OB の無かったころの保存も、読める
    expect(Life.fromJson({...l.toJson(), 'slips': [1, 2, 0, 1]}).slips, [1, 2, 0, 1, 0]);
    toNext(l);
    expect(l.match()['task'], taskTexts['water']);
    cup(l, [[4, 4], [5, 4], [4, 4]], 2);
    expect((l.met, l.task), ('water', 'near'));
    expect(l.earnedPts, 60 + l.metPts);
    expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
  });

  test('伸びやすい特性は、その分野が少ない点で上がる。遅咲きは、高校を出てから練習の点が増える', () {
    Life born(String? id) => Life(family: 'a', given: 'b', female: false, gifts: [...traits.where((t) => t.id == id)])..talents.fillRange(0, 36, 1);
    int cost(Life l, Area a) => a.parts.fold(0, (n, p) => n + l.costOf(p, 30));
    for (final t in traits.where((t) => t.area != null)) {
      for (final a in Area.values) {
        expect(cost(born(t.id), a), a == t.area ? lessThan(cost(born(null), a)) : cost(born(null), a));
      }
    }
    Life roomy(String? id) => born(id)..wide = 999;
    expect(roomy('late').dose, roomy(null).dose);
    expect(roomy('study').dose, greaterThan(roomy(null).dose));
    final g = gearOf('d1');
    expect((born('shop').costFor(g), born(null).costFor(g)), ((g.price * .8).round(), g.price));
    // 分野で決まらない特性は、決まった3つの能力が少ない点で上がる。1つだけの人（一途）は、もっと
    for (final t in traits) {
      expect(t.fit.length, t.area == null ? 3 : 0, reason: t.id);
      final one = born(t.id), two = Life(family: 'a', given: 'b', female: false, gifts: [t, traits.firstWhere((o) => o != t && !o.fit.any(t.fit.contains) && (o.area == null || !t.fit.any(o.area!.parts.contains)))])..talents.fillRange(0, 36, 1);
      for (final p in t.fit) {
        expect(one.costOf(p, 30), lessThan(two.costOf(p, 30)), reason: t.id);
        expect(two.costOf(p, 30), lessThan(born(null).costOf(p, 30)), reason: t.id);
      }
      if (t.area == null) expect(fitHow(t), contains(partTexts[t.fit.last.index]));
    }
    expect((roomy('late')..year = 12..old = 26).dose, greaterThan((roomy(null)..year = 12..old = 26).dose));
  });

  test('特性は、合った働きを2回すると目覚め、子にも少し伝わる', () {
    final l = Life(family: 'a', given: 'b', female: false, gifts: [traits.firstWhere((t) => t.id == 'mud')]);
    cup(l, [[4, 4], [4, 4], [5, 4]], 2, more: {'save': 1});
    expect((l.stirred.length, l.awake(l.gifts.first)), (1, false));
    toNext(l);
    cup(l, [[4, 4], [4, 4], [5, 4]], 2, more: {'save': 1});
    expect((l.stirred.length, l.awake(l.gifts.first), traitName(l, l.gifts.first)), (1, true, traitTexts['mud']!.$4));
    expect((l.match()['me'] as Map)['touch'], greaterThan(.4));
    expect(Life.heirOf(l, given: 'c', female: false, gifts: [traits.first, ...l.gifts]).xp, {'mud': 1});
    expect(Life.heirOf(l, given: 'c', female: false, gifts: [traits.first]).xp, isEmpty);
  });

  test('特性35種に、系統がある。組は両方が目覚めると技がひらめき、伸ばせる量は減らない', () {
    expect({for (final t in traits) kinOf(t)}, {0, 1, 2, 3, 4, 5});
    expect((comboTexts.length, {for (final c in comboTexts) c.$1}.length), (kinPairs.length, 21));
    Trait of(String id) => traits.firstWhere((t) => t.id == id);
    expect([for (final ts in [['hill', 'mud'], ['spring', 'wind'], ['calm', 'stage']]) comboTexts[mixOf([for (final id in ts) of(id)]).single].$1], ['荒れ地の王', '嵐を裂く人', '針の穴を通す人']);
    final l = Life(family: 'a', given: 'b', female: false, gifts: [of('mud'), of('hill'), of('calm')]);
    expect((l.sole, l.combos.length, l.combo), (false, 2, l.combos.first));
    l
      ..alias = l.combos.last
      ..xp['hill'] = 2
      ..xp['mud'] = 1;
    final room = l.room, was = [...l.skills];
    cup(l, [[4, 4], [4, 4], [5, 4]], 2, more: {'save': 1});
    expect([l.stirred.contains(of('mud')), l.awake(of('mud'))], [true, true]);
    expect([for (final c in l.mixed) comboTexts[c].$1], ['荒れ地の王']);
    for (final p in comboParts(l.mixed.single).toSet()) {
      expect(l.at(p), greaterThan(was[p.index]));
    }
    expect(l.room, greaterThanOrEqualTo(room)); // 目覚めた分だけ広がる
    final back = Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>);
    expect([back.combo, back.mixes], [l.alias, l.mixes]);
    final one = Life(family: 'a', given: 'b', female: false, gifts: [of('spring')]);
    expect((one.sole, one.combos.length), (true, 0));
  });

  test('特性は1〜3個付き、全部が重なって効く。0.62 までの1つだけの保存も読める', () {
    final counts = <int>{}, mud = traits.firstWhere((t) => t.id == 'mud'), wind = traits.firstWhere((t) => t.id == 'wind'), swing = traits.firstWhere((t) => t.id == 'swing');
    for (var n = 0; n < 400; n++) {
      final all = drawTraits(Random(n), [mud]), ids = {for (final t in all) t.id};
      counts.add(all.length);
      expect(ids.length, all.length);
      expect(ids.containsAll(['late', 'early']), isFalse);
    }
    expect(counts, {1, 2, 3});
    final l = Life(family: 'a', given: 'b', female: false, gifts: [mud, wind, swing])..xp['wind'] = Life.wakeAt;
    final me = l.match()['me'] as Map, driver = (me['gear'] as List)[0] as Map;
    expect(me['touch'], greaterThan(.3));
    expect(driver['wind'], lessThan(.3)); // 目覚めた分
    expect(driver['d'], closeTo(1.06, .001));
    final back = Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>);
    expect(([for (final t in back.gifts) t.id], back.awake(wind), back.awake(mud)).toString(), (['mud', 'wind', 'swing'], true, false).toString());
    final one = Life.fromJson(l.toJson()..remove('traits')..addAll({'trait': 'mud', 'xp': 2, 'stir': 0}));
    expect((one.gifts.single, one.awake(mud)), (mud, true));
  });

  test('来る人は、歳と話に合う人だけ。いるあいだだけ、その人の分野が少ない点で上がる。教えた子は、あとの大会に出てくる', () {
    final came = <Guest, int>{};
    var none = 0;
    for (var n = 0; n < 30; n++) {
      final l = Life(family: 'a', given: 'b', female: false, random: Random(n))..gen = 1 + n % 2;
      while (l.step != Step.end) {
        if (l.step == Step.month) {
          final g = l.guest;
          g == null ? none++ : came[g] = (came[g] ?? 0) + 1;
          expect(l.help == null, g == null);
          if (l.gen == 1 && l.age > 20 && l.age < 23) expect(g, isNot(anyOf(Guest.himuro, Guest.father)));
          if (g == Guest.senior) expect(l.tour, isTrue);
          if (g?.foe case final foe? when l.tour) expect(l.peersAt(l.age), contains(foe));
        }
        l.step == Step.home && l.isStory ? cup(l, [[4, 4], [4, 4], [5, 4]], 2).leaveResult() : pass(l);
      }
    }
    expect(came.keys.toSet(), Guest.values.toSet());
    expect(none / (none + came.values.fold(0, (a, c) => a + c)), closeTo(.4, .12));
    final l = Life(family: 'a', given: 'b', female: false)
      ..year = 6
      ..step = Step.month;
    int cost(Area a) => a.parts.fold(0, (n, p) => n + l.costOf(p, 30));
    final was = cost(Area.short), far = cost(Area.far), first = guestSays(l, Guest.himuro);
    l
      ..guest = Guest.himuro
      ..help = Area.short;
    expect([cost(Area.short) < was, cost(Area.far)], [true, far]);
    final back = Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>);
    expect([back.guest, back.help], [Guest.himuro, Area.short]);
    l.setOut();
    expect([l.guest, l.help, l.last, cost(Area.short)], [null, null, Guest.himuro, was]);
    expect(guestSays(l, Guest.himuro), isNot(first));
    // 小学生に会った人は、あとの大会で再会する
    l
      ..step = Step.month
      ..guest = Guest.kid
      ..setOut();
    expect(l.kept.keys, [kidDaily]);
  });

  test('練習の点は、次の大会までの月数分が、まとめて入る。高校は体の育ちも。能力1つの上限は、歳で上がる', () {
    final l = Life(family: 'a', given: 'b', female: false);
    cup(l, [[4, 4], [4, 4], [5, 4]], 2);
    final had = l.pts, cash = l.cash;
    toMonth(l);
    expect([l.year, l.pts - had, l.cash - cash], [6, l.drilled + l.bodied, 2 * l.months.length]);
    expect([l.bodied > 500, l.drilled, l.limit, Life.scoreAt(l.limit)], [true, l.dose * l.months.length, 34, 70]);
    l.pts = 99999;
    final all = l.suggest(l.pts, Area.far);
    expect([for (final p in Area.far.parts) l.at(p) + all[p.index]], everyElement(34));
    expect(l.spend(List.filled(36, 0)..[0] = 35 - l.at(Part.driver)), isFalse);
    // 前の版で、もう上限を超えている能力があっても、ほかは振れる。下がりもしない
    l.skills[0] = 50;
    expect([l.spend(List.filled(36, 0)..[1] = 1), l.skills[0]], [true, 50]);
    // 何回に分けて振っても、型と、きたえた回数は、1つの時期で1つ
    final days = l.days.length, trained = l.trained;
    for (var i = 0; i < 4; i++) {
      l.spend(List.filled(36, 0)..[1] = 1);
    }
    expect([l.days.length, l.trained], [days, trained]);
    final back = Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>);
    expect(back.toJson(), l.toJson());
  });

  test('振れない点は、たまらない。点を残していても、入るのは、伸ばせる量に足りる分まで', () {
    final l = Life(family: 'a', given: 'b', female: false)..pts = 99999;
    cup(l, [[4, 4], [4, 4], [5, 4]], 2);
    toMonth(l);
    expect([l.drilled, l.bodied], [0, 0]);
    final one = Life(family: 'a', given: 'b', female: false);
    cup(one, [[4, 4], [4, 4], [5, 4]], 2);
    toMonth(one);
    expect(one.pts, lessThanOrEqualTo(one.room * 6 + Life.artCost.first));
  });

  test('0.66 までの人生は、練習の半端と、打ちかけの球と、残りの月の分が、点になって続く', () {
    final j = (Life(family: 'a', given: 'b', female: false)
          ..year = 7
          ..step = Step.month
          ..pts = 5)
        .toJson()
      ..removeWhere((k, _) => const ['drilled', 'bodied', 'body', 'by', 'toned', 'help', 'last', 'visits'].contains(k))
      ..addAll({'slot': 1, 'did': 'train', 'seeds': List.filled(36, .5), 'range': {'marks': [2, 2], 'sure': {'sand': 7.5}, 'pot': {'wedge': 3.5}}, 'hits': {'low': 4}, 'reps': {'mud': 3}, 'joined': true, 'bonds': {'himuro': [2, 1, 1]}});
    if (Life.fromJson(Map.of(j)) case final l) {
      expect(l.months.length, greaterThan(1));
      expect([l.step, l.pts, l.visits], [Step.month, 5 + 18 + 11 + l.dose * (l.months.length - 1), {'himuro': 2}]);
      expect(Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>).toJson(), l.toJson());
    }
    expect(Life.fromJson(Map.of(j)..['slot'] = 9).step, Step.home); // 月が終わっていれば、大会へ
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
      for (final (i, parts) in powerParts.indexed) {
        for (final p in parts) {
          l.skills[p.index] = grown[i];
        }
      }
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

  test('困ったものほど、おまかせが多く振る。0.49 までの人生の力は、36に分かれる。賞金の順位は、勝つと上がる', () {
    final l = Life(family: 'a', given: 'b', female: false, random: Random(1))..leaveTale();
    while (l.next != null) {
      cup(l, [[4, 4], [4, 4], [3, 4]], 1);
      if (l.year > 9) {
        expect(l.money, lessThanOrEqualTo(l.moneyWas));
        expect(l.prizeOf(l.results.last), greaterThan(0));
      }
      toNext(l);
    }
    // 砂にばかり入った大会のあとは、おまかせが、砂から出す力に多く振る
    final s = Life(family: 'a', given: 'b', female: false)..talents.fillRange(0, 36, 1);
    s
      ..wide = 999
      ..skills.fillRange(0, 36, 5);
    cup(s, [[4, 4], [4, 4], [5, 4]], 2, more: {'sand': 4});
    s.spend(s.suggest(s.pts, Area.short));
    expect([for (final p in [Part.rough, Part.curve]) s.at(Part.sand) > s.at(p)], [true, true]);
    final me = s.match()['me'] as Map;
    expect(me['sandy'], greaterThan(me['touch'] as num));
    final old = Life.fromJson(s.toJson()
      ..removeWhere((k, _) => const ['skills', 'talents', 'was'].contains(k))
      ..addAll({'grown': [40, 20, 30], 'bias': [0, 0, 5, -5, 0, 0, 0, 0, 0, 0, 0, 0]}));
    expect([old.at(Part.driver), old.at(Part.tee), old.at(Part.wind), old.at(Part.sand), old.at(Part.nerve)], [40, 20, 45, 30, 30]);
    expect(old.step, Step.result);
  });

  test('間の年の成績は、1年もとばない。賞金の順位が下なら、次の年は予選会から', () {
    final l = Life(family: 'a', given: 'b', female: false, random: Random(1))..leaveTale();
    while (true) {
      cup(l, [[4, 4], [4, 4], [5, 4]], 2);
      if (l.next == null) break;
      toNext(l);
    }
    expect([for (final s in l.seasons) s.age], [for (var a = 20; a < 45; a++) a]);
    expect(l.seasons.first.seat, isFalse);
    for (var i = 1; i < l.seasons.length; i++) {
      final s = l.seasons[i - 1];
      if (s.age != Life.hurtAge) expect(l.seasons[i].seat, s.tier == 2 || s.rank <= const [20, Life.seatRank][s.tier]);
    }
    expect(l.seasons.firstWhere((s) => s.age == Life.hurtAge + 1).seat, isFalse);
  });

  Life at28({int seed = 3}) => Life(family: 'a', given: 'b', female: false, random: Random(seed))
    ..year = 11
    ..old = 28
    ..seat = true
    ..tier = 1
    ..step = Step.draft;

  test('プロは年の初めに、12大会の日程を組む。任せる・休むは、試合の画面を出さずに進む', () {
    final l = at28();
    l.setTier(1);
    final cups = [for (var i = 0; i < legs; i++) l.cupAt(i)];
    expect(cups.map((c) => c.course).toSet(), hasLength(legs)); // 同じコースは並ばない
    expect(cups.map((c) => cupTitle(l, c)).toSet(), hasLength(legs));
    expect(l.plans.where((p) => p == self), hasLength(3));
    expect(l.loadIn(l.plans), lessThanOrEqualTo(l.restLoad)); // おまかせは、疲れない
    // 押すと、打つ → 任せる → 休み → 打つ
    l.plans = List.filled(legs, self);
    expect([for (var i = 0; i < 3; i++) (l..flip(4)).plans[4]], [leave, off, self]);
    l
      ..plans = [for (var i = 0; i < legs; i++) const {1: leave, 2: leave, 4: self}[i] ?? off]
      ..depart();
    expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
    l.skills.fillRange(0, 36, Life.top);
    final grown = [...l.skills], had = l.pts;
    var told = 0;
    while (l.step != Step.home) {
      pass(l);
      told = max(told, l.digest.length);
    }
    expect((l.leg, told, l.places.length), (4, 2, 2));
    expect([for (final r in l.results) r.sublist(6)], [for (final i in const [1, 2]) [28, i + 1, cups[i].foe, 1, cups[i].kind.index, cups[i].course]]);
    expect(l.skills, grown);
    expect(had, lessThanOrEqualTo(l.pts)); // 任せた大会では、伸びない
    expect(l.rested, isTrue);
    expect([legDone(l, 0), legDone(l, 1) != planTags[off]], [planTags[off], true]);
    // まだ先の大会だけ、替えられる
    expect([for (final i in const [3, 4, 5]) l.canPlan(i)], [false, false, true]);
    l.auto();
    l.leaveResult();
    expect(l.digest, isEmpty);
    while (l.step != Step.draft) {
      pass(l);
    }
    expect((l.age, l.leg, l.seasons.last.cups), (29, 0, 3));
    // 疲れがいっぱいのまま出ると、けがをする
    final t = at28()
      ..setTier(1)
      ..plans = List.filled(legs, self)
      ..tired = Life.tiredMax
      ..leg = 10
      ..results.addAll([for (var i = 0; i < 10; i++) [0, 0, 9, 2, 11, 0, 28, i + 1, 2, 0, 2, 1]])
      ..step = Step.home;
    t.auto();
    expect(t.hurt, isTrue);
    // 最終戦は、同じ舞台で前の年に30位までか、その年に5位までの人だけ
    for (final (tier, rank, ok) in const [(1, 20, true), (1, 60, false), (0, 1, false)]) {
      final f = at28()..seasons.add((age: 27, cups: 5, wins: 0, best: 9, rank: rank, seat: true, tier: tier, world: 90));
      expect(f.finalist, ok);
      f.results.add([0, 0, 1, 0, 11, 0, 28, 1, 2, 0, 2, 1]);
      expect(f.finalist, isTrue);
    }
  });

  test('物語の大会は、日程にはじめから入っていて、休めない', () {
    for (final (year, age) in const [(10, 23), (11, 30), (12, 38), (13, 45)]) {
      final l = at28()
        ..year = year
        ..old = age
        ..setTier(1);
      final at = l.storyLeg!;
      expect((l.plans[at], l.canPlan(at), cupTitle(l, l.cupAt(at))), (self, false, cupNames[year]));
      l
        ..plans = [for (var i = 0; i < legs; i++) i == at ? self : off]
        ..depart();
      while (l.step != Step.home && l.step != Step.tale) {
        pass(l);
      }
      expect((l.leg, l.isStory, cupName(l)), (at, true, cupNames[year]));
    }
  });

  test('強くなると舞台が上がり、世界とメジャーに出られる。下がれば、戻る', () {
    Life next(int tier, int rank, {double wp = 0, int invite = 0, bool seat = true}) {
      final l = at28()
        ..setTier(tier)
        ..seat = seat
        ..wp = wp
        ..invite = invite
        ..seasons.add((age: 28, cups: 5, wins: 0, best: 9, rank: rank, seat: seat, tier: tier, world: 100))
        ..old = 29;
      return l;
    }

    expect([next(1, 40).tiersOpen, next(1, 5).tiersOpen, next(2, 70).tiersOpen, next(2, 71).tiersOpen, next(0, 40, seat: false).tiersOpen], [[1], [1, 2], [1, 2], [1], [0]]);
    expect(next(1, 40, wp: 410).tiersOpen, [1, 2]);
    // 年が明けるときの、舞台と招待
    for (final (wp, invite, called) in const [(0.0, 0, false), (600.0, 0, true), (0.0, 40, true)]) {
      final l = at28()
        ..setTier(1)
        ..wp = wp
        ..invite = invite
        ..plans = List.filled(legs, off)
        ..depart();
      while (l.step != Step.draft) {
        pass(l);
      }
      expect((l.age, l.called), (29, called));
      expect([for (var i = 0; i < legs; i++) if (l.cupAt(i).kind.major) i], called ? [1, 3, 4, 5] : isEmpty);
      if (called) expect([for (final k in [Kind.flower, Kind.rock, Kind.hill, Kind.wind]) l.cupAt(const {Kind.flower: 1, Kind.rock: 3, Kind.hill: 4, Kind.wind: 5}[k]!).course], [14, 18, 4, 5]);
    }
    // 世界は国内より、国内は下部より、相手が強い
    final field = <double>[], levels = <int>[];
    for (final t in const [0, 1, 2]) {
      final l = at28()..setTier(t);
      l.step = Step.home;
      levels.add(l.level);
      field.add([for (final r in l.match()['rivals'] as List) (r as Map)['s'] as num].fold<double>(0, (a, b) => a + b));
    }
    expect(levels[0] < levels[1] && levels[1] < levels[2], isTrue);
    expect(field[0] > field[1] && field[1] > field[2], isTrue);
    // 勝った大会の点と賞金は、舞台が上がるほど大きい
    final w = at28(), rows = [for (final k in const [Kind.low, Kind.home, Kind.world, Kind.wind]) [-9, 0, 1, 0, 11, 0, 28, 6, 2, 0, k.index, 5]];
    for (final f in [w.prizeOf, w.worldPoints]) {
      final v = [for (final r in rows) f(r)];
      expect(v, [...v]..sort());
      expect(v.toSet(), hasLength(4));
    }
    w.results.add(rows.last);
    expect([w.majorWins[Kind.wind], w.majorWins[Kind.rock]], [1, 0]);
    // 初めての世界・初めてのメジャー・4つそろったときの文
    final said = <String?>{};
    w.results.clear();
    for (final k in const [Kind.home, Kind.world, Kind.wind, Kind.rock, Kind.hill, Kind.flower]) {
      w.results.add([-9, 0, 1, 0, 11, 0, 28, 6, 2, 0, k.index, 5]);
      said.add(factOf(w));
    }
    expect(said, hasLength(6));
    expect(factOf(w), contains('全部'));
    // 38歳の大会の文は、世界で戦ってきたかで変わる
    final far = at28()..year = 12..old = 38..leg = 5..tier = 1, note = cupNote(far);
    expect(cupNote(far..tier = 2), isNot(note));
  });

  test('0.53 までのプロの途中は、12大会の日程の、近い所から続く', () {
    Map<String, dynamic> old(int year, int age, int leg, Step step) => (at28()
          ..year = year
          ..old = age
          ..leg = leg
          ..seasons.add((age: age - 1, cups: 20, wins: 1, best: 1, rank: 12, seat: true, tier: 0, world: 0))
          ..step = step)
        .toJson()
      ..removeWhere((k, _) => const ['plans', 'tier', 'wp', 'called', 'invite', 'digest'].contains(k))
      ..update('seasons', (s) => [for (final x in s as List) (x as List).sublist(0, 6)]);
    for (final (year, age, leg, step, at, then) in const [(11, 28, 1, Step.home, 5, Step.home), (12, 38, 1, Step.board, 5, Step.board), (11, 30, 2, Step.home, 8, Step.home), (13, 45, 3, Step.home, 11, Step.home), (11, 28, 2, Step.month, 8, null)]) {
      final l = Life.fromJson(old(year, age, leg, step));
      expect((l.leg, l.tier, l.plans.length), (at, 1, legs));
      if (then != null) expect(l.step, then);
      expect(Life.fromJson(l.toJson()).toJson(), l.toJson());
      while (l.age == age && l.step != Step.end) {
        l.step == Step.board || l.step == Step.home && l.isStory ? toNext(cup(l, [[4, 4], [4, 4], [4, 5]], 4)) : pass(l);
      }
    }
    // 0.46 までは、歳も、何番目かも無い
    final j = old(12, 38, 1, Step.home)..remove('at')..remove('leg');
    final l = Life.fromJson(j);
    expect((l.age, l.leg, l.isStory), (38, 5, true));
    // 前の結果の行も、名前と賞金が読める
    final r = [0, 0, 7, 2, 12, 0, 36, 3, 2, 0];
    expect([cupNameOf(l, 0, r), l.prizeOf(r) > 0, l.kindOf(r)], [openCup(l, 36, 2), true, Kind.home]);
  });

  test('0.32 の大会の途中と、プロの途中は、そのまま続けられる', () {
    final l = Life(family: 'a', given: 'b', female: false)
      ..year = 11
      ..step = Step.home
      ..card = [[4, 4]];
    final j = l.toJson()..removeWhere((k, _) => const ['start', 'rounds', 'pack', 'cut', 'tactic', 'sums', 'seat', 'seasons'].contains(k));
    final old = Life.fromJson(j);
    expect((old.direct, old.seat, old.match()['start'], (old.match()['rivals'] as List).length), (true, true, null, 6));
  });

  test('同点のままでは終わらない', () {
    final l = Life(family: 'a', given: 'b', female: false)..leaveTale();
    l.hole({'card': [[3, 3], [4, 4], [4, 4]], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'gauge': 0, 'day': const [2, 0, 0], 'field': const []});
    l.finish(1, 0);
    expect(l.step, Step.home);
    // ほかの選手が優勝したなら、相手と同じ打数でも終わる。勝ち負けには数えない
    l.finish(3, 4);
    expect((l.step, l.duel(years[0].foe)), (Step.result, (0, 0)));
  });
}
