import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/deal.dart';
import 'package:golf_life/flair.dart';
import 'package:golf_life/game/flair.dart';
import 'package:golf_life/game/gear.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/tour.dart';
import 'package:golf_life/life_screen.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:golf_life/waza.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web.dart';
import 'walk.dart';

import '../tool/golf/range.dart';

Life born() => Life(family: 'a', given: 'b', female: false, random: Random(1));
Life pro(int age) => born()
  ..year = 12
  ..old = age
  ..leg = 0
  ..step = Step.home;
Life again(Life l) => Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Save.load();
  });

  test('持ち味は、3つの能力がそろうと身につき、極まると強くなる。どれも試合に渡す数字を変える', () {
    expect(flairTexts.keys, [for (final f in flairs) f.id]);
    expect({for (final f in flairs) flairTexts[f.id]!.$1}, hasLength(flairs.length));
    expect({for (final f in flairs) ({...f.parts.map((p) => p.index)}.toList()..sort()).join(',')}, hasLength(flairs.length));
    for (final f in flairs) {
      expect(f.parts.toSet(), hasLength(3));
      final said = <String>{};
      for (final n in [0, ...flairAt]) {
        // 天気や初めてのコースで効くものは、雨・雪・初めてのコースのどれかで出る
        final all = [for (final y in const [6, 8, 12, 13]) y].map((y) {
          final l = born()
            ..year = y
            ..old = y > 9 ? years[y].age : null
            ..leg = slots[y] ?? 0;
          for (final p in f.parts) {
            l.skills[p.index] = n;
          }
          l.flair = l.flairLv(f.id) > 0 ? [f.id] : [];
          // 能力そのものの効き目と分けるため、付けたときと外したときを比べる
          final on = l.match()['me'] as Map<String, Object?>, cups = l.restCups();
          l.flair = [];
          final off = l.match()['me'] as Map<String, Object?>;
          return '${[for (final k in on.keys) if (jsonEncode(on[k]) != jsonEncode(off[k])) jsonEncode(on[k])]} ${cups - l.restCups()}';
        }).join();
        said.add(all);
      }
      expect(said, hasLength(3), reason: f.id);
    }
  });

  test('持ち味は2つまで。まだのものを押すと「めざす」になり、おまかせが多く振る', () {
    final l = born()..setFlair('escape');
    expect(l.aim, 'escape');
    expect(l.flair, isEmpty);
    int on(List<int> add) => flairOf('escape').parts.fold(0, (a, p) => a + add[p.index]);
    final free = born();
    expect(on(l.suggest(400)), greaterThan(on(free.suggest(400))));
    l
      ..pts = 9999
      ..wide = 999;
    final add = List.filled(36, 0);
    for (final p in flairOf('escape').parts) {
      add[p.index] = flairAt[0] - l.at(p);
    }
    expect(l.spend(add), isTrue);
    expect([l.freshFlair, l.flair, l.aim], [['escape'], ['escape'], null]);
    for (final id in ['chip', 'spin']) {
      for (final p in flairOf(id).parts) {
        l.skills[p.index] = 60;
      }
      l.setFlair(id);
    }
    expect(l.flair, ['chip', 'spin']);
    l.setFlair('chip');
    expect(l.flair, ['spin']);
    expect(again(l).toJson(), l.toJson());
  });

  test('打った球のとおりに能力が伸び、半端は次の月へ残る。伸ばせる量はこえない。能力は下がらない', () {
    final l = born()..leaveTale();
    while (l.step != Step.month) {
      if (l.step == Step.home) {
        cup(l, [[4, 5], [4, 4], [4, 4]], 1);
        l.leaveResult();
      } else {
        l.leaveTale();
      }
    }
    final was = [...l.skills], n = l.at(Part.sand), cost = l.costOf(Part.sand);
    l
      ..range = {'hole': 3, 'place': 'deep', 'marks': [2, 2], 'sure': {'sand': cost + .5}, 'pot': <String, num>{}, 'hits': {'sand': 2}, 'arts': <String>[], 'over': false}
      ..practice(); // 3球に足りなければ、まだ終わらない
    expect((l.range == null, l.did), (false, null));
    expect(again(l).range, l.range);
    l
      ..range = {...l.range!, 'marks': [2, 2, 2, 0], 'over': true}
      ..practice();
    expect((l.at(Part.sand), l.seeds[Part.sand.index], l.range, l.hits['sand']), (n + 1, .5, null, 2));
    expect([for (final p in Part.values) if (p != Part.sand) l.at(p) >= was[p.index]], everyElement(isTrue));
    // いっぱいなら、止まる
    l
      ..skills.fillRange(0, 36, 40)
      ..slot = 0
      ..step = Step.month;
    expect((l.room, l.dose), (0, 0));
    practiceAs(l, Random(1), 'good', Area.far, more: 3, art: 'low');
    expect(l.skills, everyElement(40));
    expect(l.waza['low'], 1);
    // 0.63 までの人生は、能力が下がらず、続きも伸びる
    final old = Life.fromJson((jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>)..remove('seeds')..remove('wide'));
    expect(old.skills, l.skills);
    expect(old.room, greaterThan(40));
    expect(again(old).room, old.room);
  });

  test('プロの大会では、相手が優勝争いにいる。世界ツアーの成績が悪い年は、70位より下にもなる', () {
    var near = 0, all = 0;
    for (var n = 0; n < 200; n++) {
      final l = Life(family: 'a', given: 'b', female: false, random: Random(n))
        ..year = 12
        ..old = 34
        ..leg = 0
        ..step = Step.home
        ..go(Power.pow);
      if (l.cut != null) continue;
      all++;
      if (l.start[1] - l.start.skip(2).reduce(min) < 2) near++;
    }
    expect(near / all, inInclusiveRange(.4, .8));
    final w = pro(36)..tier = 2;
    w.skills.fillRange(0, 36, 40);
    w.fate = 1;
    expect(w.money, greaterThan(w.seatLine));
    w.skills.fillRange(0, 36, 55);
    w.fate = -1;
    expect(w.money, lessThan(w.seatLine));
  });

  testWidgets('練習場で打ち終えると、月が進む。途中で抜けると、続きから', (tester) async {
    final web = FakeWeb([])..rangeEnd = false;
    WebViewPlatform.instance = web;
    final l = pro(28)..step = Step.month;
    await tester.pumpWidget(MaterialApp(home: LifeScreen(l)));
    await tester.pump(const Duration(seconds: 1));
    await tap(tester, find.text(actTexts[0].$1));
    expect(web.plays.last['range'], isNotNull);
    await tap(tester, find.text(backLabel));
    expect([l.range!['marks'], l.did], [[2], null]);
    final was = l.at(Part.stop);
    expect(find.text(rangeGo), findsOneWidget);
    expect(find.text(actTexts[1].$1), findsNothing); // 打ち始めたら、任せられない
    web.rangeEnd = true;
    await tap(tester, find.text(rangeGo));
    expect((web.plays.last['range'] as Map)['at'], isNotNull);
    expect(l.range, null);
    expect(l.at(Part.stop), greaterThan(was));
    expect(find.text(practiceDone), findsOneWidget);
  });

  testWidgets('任せる分野を1つ押すと、月が進む', (tester) async {
    WebViewPlatform.instance = FakeWeb([]);
    final l = pro(28)
      ..step = Step.month
      ..tired = 3;
    await tester.pumpWidget(MaterialApp(home: LifeScreen(l)));
    await tester.pump(const Duration(seconds: 1));
    await tap(tester, find.text(actTexts[1].$1));
    await tap(tester, find.text(areaTexts[3]));
    expect(l.tired, 1);
    expect(find.text(practiceDone), findsOneWidget);
  });

  test('クラブの歩みが残り、熟練度5で名前を付けると、最後のホールに強くなる。子に渡しても残る', () {
    final l = born()
      ..cash = 5000
      ..buy('d1')
      ..buy('p1');
    expect(l.canName('d1'), isFalse);
    l.used['d1'] = 99;
    cup(l, [[4, 4], [4, 4], [3, 4]], 1, more: {'feat': [271, null, 2.4, null, 6.5]});
    cup(l, [[4, 4], [4, 4], [5, 4]], 3, more: {'feat': [240, 190, 1.2, null, 3]});
    expect(l.feats['d1'], [2, 1, 271]);
    expect([l.feats['i0'], l.feats['p1']], [[2, 1, 1.2], [2, 1, 6.5]]);
    expect(l.canName('d1'), isTrue);
    List<Object?> last() => [for (final g in (l.match()['me'] as Map)['gear'] as List) (g as Map)['last']];
    expect(last(), everyElement(isNull));
    l.nicks['d1'] = 'はやて';
    expect(last(), [buddyLast, null, null, null, null]);
    final kid = Life.heirOf(l, given: 'c', female: true, club: 'd1');
    expect([kid.gearName('d1'), kid.feats['d1'], kid.owners['d1']], ['はやて', [2, 1, 271], ['a b']]);
    expect(again(kid).toJson(), kid.toJson());
  });

  test('契約は、その用具で自分で打った大会だけが数に入る。果たすとお金が入り、1年で終わる', () {
    final l = pro(28)
      ..cash = 3000
      ..buy('d4');
    l.sign((maker: 0, gear: 'd4', goal: 'play', need: 2, fee: 30, bonus: 70));
    final had = l.cash;
    void play() => cup(l, [[4, 4], [4, 4], [5, 4]], 8);
    play();
    expect((l.dealt, l.paid), (1, 0));
    l
      ..leaveResult()
      ..equip('d0');
    l.step = Step.home;
    play();
    expect(l.dealt, 1);
    l.equip('d4');
    play();
    expect((l.dealt, l.paid), (2, 70));
    expect(l.cash, had + 70 + l.results.fold<int>(0, (a, r) => a + Life.netOf(l.prizeOf(r))));
    expect(again(l).toJson(), l.toJson());
    final cash = l.cash;
    play(); // もう果たしたので、2度は入らない
    expect(l.cash, cash + Life.netOf(l.prizeOf(l.results.last)));
  });

  test('毎年の初めに、買えるか持っている物で、契約の話が来る。前の年の契約は残らない', () {
    final l = born();
    var years = 0;
    while (l.step != Step.end) {
      if (l.step == Step.home) {
        l.isStory ? cup(l, [[4, 4], [4, 4], [3, 4]], 1) : l.skip();
      } else if (l.step == Step.result) {
        l.leaveResult();
      } else {
        if (l.tour && l.leg == 0 && l.slot == 0 && l.step == Step.month && l.deal == null) {
          years++;
          for (final d in l.talks) {
            expect(l.have.contains(d.gear) || gearOf(d.gear).price <= l.cash, isTrue);
            expect([dealGoal(d), dealPay(d)], everyElement(isNotEmpty));
          }
          if (l.talks.isNotEmpty) l.sign(l.talks.last);
        }
        if (!l.tour) expect(l.talks, isEmpty);
        pass(l);
      }
    }
    expect(years, greaterThan(20));
  });

  testWidgets('契約の話を聞いて、結べる。名前は、クラブに付けられる。持ち味の一覧も開く', (tester) async {
    WebViewPlatform.instance = FakeWeb([]);
    final l = pro(28)
      ..step = Step.month
      ..cash = 900
      ..buy('d4')
      ..used['d4'] = 99
      ..talks = [(maker: 1, gear: 'd4', goal: 'top', need: 2, fee: 40, bonus: 90)];
    await tester.pumpWidget(MaterialApp(home: LifeScreen(l)));
    await tap(tester, find.text(dealCome(1)));
    expect(find.byType(DealScreen), findsOneWidget);
    await tap(tester, find.text(dealYes(l.talks.first)));
    expect((l.deal!.gear, l.cash), ('d4', 900 - 60 + 40));
    expect(find.text(dealNow(l.deal!, 0)), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: KitScreen(l)));
    await tap(tester, find.text(buddyName));
    await tap(tester, find.text(buddyNames[1]));
    await tap(tester, find.text(buddyDone));
    expect(l.nicks, {'d4': buddyNames[1]});
    await tap(tester, find.text(flairTitle));
    expect(find.byType(FlairScreen), findsOneWidget);
    await tap(tester, find.byType(Panel).first);
    expect(l.aim ?? l.flair.firstOrNull, isNotNull);
  });

  test('大会のあとの文は、自分の成績で変わる', () {
    Life after(List<(int, int, int)> past, {List<int> start = const [], List<int> slips = const [0, 0, 0, 0, 0]}) {
      final l = pro(30);
      // 歳・順位・大会の番号
      for (final (age, place, leg) in past) {
        l.results.add([place == 1 ? -9 : 0, -5, place, place == 1 ? 0 : 2, 12, 0, age, leg, 2, 0]);
      }
      return l
        ..start = start
        ..slips = slips;
    }

    final said = [
      factOf(after([(28, 5, 1), (30, 1, 1)])),
      factOf(after([(25, 1, 1), (30, 1, 1)])),
      factOf(after([(29, 1, 1), (30, 1, 1), (30, 1, 2)])),
      factOf(after([(29, 1, 1), (29, 9, 1), (30, 1, 2)], start: [-1, -5, -3])),
      factOf(after([(30, 2, 1), (30, 2, 2)])),
      factOf(after([(30, 9, 1), (30, 3, 2)], start: [-6, -5, -3])),
      factOf(after([(25, 1, 1), (30, 9, 2)])),
    ];
    expect(said, everyElement(isNotNull));
    expect(said.toSet(), hasLength(said.length));
    expect(factOf(after([(30, 9, 1), (30, 12, 2)])), isNull);
    expect(hopeOf(born()..year = 6), isNull);
    final next = after([(29, 9, 1), (30, 9, 1), (30, 12, 2)]);
    for (final r in next.results) {
      r[8] = next.foe; // 3つとも、次の相手に負けている
    }
    expect(hopeOf(next), contains(next.foeName));
  });

  test('立体の試合の側にも、練習の種目と、相棒の効き目がある', () {
    final js = File('assets/golf/phys.js').readAsStringSync() + File('assets/golf/game.js').readAsStringSync(), range = File('assets/golf/range.js').readAsStringSync();
    // 練習で伸びる能力と、ひらめく技の名前は、アプリと同じ
    final aims = range.split('function rAims')[1].split('function rGrade')[0], arts = range.split('const R_ART = {')[1].split('};')[0];
    final parts = {for (final m in RegExp("'([a-z]+)'").allMatches(aims)) m[1]}..removeAll(const ['rough', 'sand', 'wind', 'rain', 'dawn', 'dusk', 'snow']);
    expect(Part.values.map((p) => p.name), containsAll(parts));
    expect({...parts, 'rough', 'sand', 'wind'}, Part.values.map((p) => p.name).toSet());
    expect({for (final m in RegExp(r'(\w+): o =>').allMatches(arts)) m[1]}, wazas.toSet());
    expect(js, contains('.last'));
    // 風の効き目は、打つときと狙いを探すときの両方が通る shot の1か所だけ（0.51 は打つときだけで、すすめどおりに狙うと外れた）
    expect(RegExp(r'\bg\.wind').allMatches(js), hasLength(1));
    expect(js.split('function shot(')[1].split('function fire(')[0], contains('g.wind'));
  });
}
