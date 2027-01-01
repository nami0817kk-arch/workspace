// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
// GIRL=1 で女子、LOSE=1 で負けたとき、SMALL=1 で小さい iPhone（build/shots_small）。立体の試合は映らない（assets/golf/index.html をブラウザで開いて見る）。
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/book.dart';
import 'package:golf_life/deal.dart';
import 'package:golf_life/flair.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/tour.dart';
import 'package:golf_life/life_screen.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/name.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/shelf_screen.dart';
import 'package:golf_life/shop.dart';
import 'package:golf_life/spend.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';
import 'package:golf_life/waza.dart';
import 'golf/range.dart';

void main() {
  final girl = Platform.environment['GIRL'] == '1', lose = Platform.environment['LOSE'] == '1', small = Platform.environment['SMALL'] == '1';

  setUpAll(() async {
    for (final (name, path) in [
      ('Jp', '../boxing-boss/assets/fonts/NotoSansJP-Regular.ttf'),
      ('ShipporiMincho', 'assets/fonts/ShipporiMinchoB1-ExtraBold.ttf'),
      ('MaterialIcons', '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'),
    ]) {
      await (FontLoader(name)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())))).load();
    }
  });

  testWidgets('画面', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = small ? const Size(375, 667) : const Size(402, 874);
    addTearDown(tester.view.reset);
    var n = 0;
    Future<void> shot(String name, Widget home, {double down = 0}) async {
      await tester.pumpWidget(GolfLifeApp(key: UniqueKey(), fontFamily: 'Jp', home: home));
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
        for (final e in find.byType(DecoratedBox).evaluate()) {
          if ((e.widget as DecoratedBox).decoration case BoxDecoration(image: final i?)) await precacheImage(i.image, e);
        }
      });
      if (down > 0) await tester.drag(find.byType(Scrollable).first, Offset(0, -down));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots${small ? '_small' : ''}/${'${n++}'.padLeft(2, '0')}_$name.png'));
    }

    final spent = Life(family: '高橋', given: '樹', female: girl)..year = 13..old = 45..leg = 3..tired = 3..leaveTale();
    spent
      ..step = Step.month
      ..asks = [40];
    spent.waza.addAll({'low': 1, 'slope': 2, 'sand': 1, 'read': 2, 'last': 1});
    spent.carry.addAll(['slope', 'read', 'last']);
    await shot('month_tired', LifeScreen(spent));
    await shot('trust_tired', LifeScreen(spent, pick: Act.trust));
    spent
      ..cash = 940
      ..pts = 260
      ..used.addAll({'d1': 40, 'i1': 200, 'p3': 12})
      ..have.addAll(['d1', 'i1', 'p3', 'p2', 't1'])
      ..use.setAll(0, ['d1', 'w0', 'i1', 'g0', 'p3', 'b0', 's0']);
    for (var s = 0; s <= slotLabels.length; s++) {
      await shot('shop_$s', Scaffold(body: PageFrame(child: ShopView(spent, shelf: s, changed: () {}))));
    }
    await shot('spend', SpendScreen(spent));
    await shot('home_points', LifeScreen(spent));
    await shot('waza', KitScreen(spent));
    // 持ち味・相棒・契約・3球の練習
    final own = Life.fromJson(spent.toJson())
      ..tired = 0
      ..flair = ['escape', 'last']
      ..aim = 'wind'
      ..range = {'hole': 3, 'place': 'near', 'marks': [2], 'sure': {'wedge': 3}, 'pot': <String, num>{}, 'hits': <String, int>{}, 'arts': <String>[], 'over': false}
      ..skills.setAll(0, [for (final p in Part.values) 30 + p.index % 5 * 3])
      ..feats.addAll({'d1': [31, 4, 287], 'i1': [44, 6, .4], 'p3': [9, 1, 11.2]})
      ..nicks['i1'] = 'いかずち'
      ..owners['i1'] = ['高橋 誠'];
    for (final p in [Part.sand, Part.rough, Part.woods, Part.tap, Part.nerve, Part.pace]) {
      own.skills[p.index] = 53;
    }
    await shot('own_kit', KitScreen(own));
    await shot('own_shop', Scaffold(body: PageFrame(child: ShopView(own, shelf: 2, changed: () {}))));
    await shot('own_flair', FlairScreen(own));
    own
      ..gifts = [traits[14], traits[24], traits[34]]
      ..xp.addAll({traits[14].id: 2, traits[34].id: 1});
    await shot('own_ability', LifeScreen(own, tab: 1));
    await shot('own_range', LifeScreen(own));
    own.range = null;
    own.talks = [(maker: 1, gear: 'i1', goal: 'play', need: 2, fee: 60, bonus: 150), (maker: 3, gear: 'p1', goal: 'top', need: 2, fee: 480, bonus: 1120)];
    await shot('own_talks', LifeScreen(own));
    await shot('own_deal', DealScreen(own));
    own.sign(own.talks.last);
    await shot('own_signed', LifeScreen(own));
    // 案内・同い年の3人・攻略帳
    own.book.addAll({for (var h = 0; h < 12; h++) h: [1 + h % 3, 3 + h % 3], own.course * 3: [2, 4], own.course * 3 + 1: [2, 3], own.course * 3 + 2: [2, 5]});
    own.ponds[4] = 2;
    own.results.addAll([for (var i = 0; i < 5; i++) [-9, -5, 1, 0, 13, 0, 44, 1, own.foe, 0]]);
    // 世界ツアーの年：日程・ホーム・メジャーの前
    final far = Life.fromJson(own.toJson())
      ..year = 12
      ..old = 34
      ..tier = 2
      ..wp = 420
      ..called = true
      ..seasons.addAll([(age: 32, cups: 8, wins: 1, best: 1, rank: 4, seat: true, tier: 1, world: 61), (age: 33, cups: 7, wins: 1, best: 1, rank: 38, seat: true, tier: 2, world: 24)])
      ..results.addAll([[-9, -5, 1, 0, 12, 0, 33, 2, 5, 0, Kind.flower.index, 14], [-3, -5, 9, 4, 12, 0, 33, 5, 6, 1, Kind.world.index, 7]])
      ..step = Step.draft
      ..setTier(2);
    await shot('world_draft', LifeScreen(far));
    await shot('world_career', LifeScreen(far, tab: 4));
    far.depart();
    await shot('world_month', LifeScreen(far));
    while (far.step == Step.month) {
      far.entrust(Area.far);
    }
    await shot('world_home', LifeScreen(far));
    await shot('new_career', LifeScreen(own, tab: 4));
    await shot('new_book', BookScreen(own));
    final cupAt = Life.fromJson(own.toJson())..step = Step.home;
    await shot('new_cup', LifeScreen(cupAt));
    final first = Life(family: '高橋', given: '樹', female: girl)
      ..year = 6
      ..step = Step.month
      ..asks = [0]
      ..results.add([12, 11, 2, 1, 0, 0]);
    await shot('new_guide', LifeScreen(first));
    final second = Life.fromJson(first.toJson())
      ..year = 7
      ..results.add([1, 0, 3, 1, 6, 0])
      ..guided.add(Guide.points);
    await shot('new_guide2', LifeScreen(second));
    spent.hurt = true;
    await shot('hurt', LifeScreen(spent));
    await shot('title', const TitleScreen());
    for (var i = 0; i < 4; i++) {
      await shot('name$i', const NameScreen(), down: i * 90); // 特性は引くたびに変わる
    }
    final l = Life(family: '高橋', given: girl ? '凛' : '樹', female: girl, gifts: [traits[girl ? 8 : 3], traits[girl ? 14 : 17], traits[30]], random: Random(5));
    var turn = 0;
    while (l.step != Step.end) {
      // 物語の無い大会は、名前に何番目かを付ける。物語の無い大会は、28歳だけ撮る
      final show = !l.tour || l.isStory || l.age == 28 || (l.step == Step.tale && l.past);
      Future<void> now() async {
        if (!show) return;
        final name = '${l.age}${l.isStory ? '' : '_o${l.leg}'}_${l.step.name}${l.step == Step.month ? l.slot : ''}';
        await shot(name, LifeScreen(l));
        if (l.step == Step.month && l.slot == 0) {
          await shot('${name}_trust', LifeScreen(l, pick: Act.trust));
          if (l.age == 17 || l.age == 28) {
            for (final t in [1, 2, 3, 4]) {
              await shot('${name}_tab$t', LifeScreen(l, tab: t));
            }
            await shot('${name}_tab1_down', LifeScreen(l, tab: 1), down: 500);
          }
        }
        // 会話は、1つずつ全部撮る
        for (var i = 1; l.step == Step.tale && i < beatsOf(taleOf(l)!.$3).length; i++) {
          await shot('${name}_$i', LifeScreen(l, beat: i));
        }
      }
      void play() {
        // 首位で並ぶと延長になって、結果の画面に進まない
        final top = l.start.isEmpty ? 12 : l.start.reduce(min), mine = lose ? top + 4 : top - 1, foe = l.start.isEmpty ? 12 : l.start[1];
        l.hole({'card': [[3, 4], [4, 4], [lose ? 6 : 4, 4]], 'sum': [mine, mine == foe ? foe + 1 : foe], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'water': lose ? 1 : 0, 'sand': 1, 'putt': 5, 'save': l.year % 2, 'miss': .4, 'gauge': 0, 'day': [l.year.isEven ? 2 : 0, 3, l.year % 3], 'field': [for (final _ in l.start.skip(2)) [0, 1, 0]]});
        l.finish(lose ? l.year % 3 + 2 : 1, lose ? (l.year > 0 && l.year.isEven ? 3 : 1) : 0);
      }
      await now();
      switch (l.step) {
        case Step.month:
          turn++;
          if (turn % 4 == 2 && l.asks.isNotEmpty) {
            l.meet();
          } else {
            l.spend(l.suggest(l.pts));
            practiceAs(l, Random(turn), 'usual', Area.values[turn % 6], more: l.tired > 1 ? 0 : 2, art: turn % 4 == 0 ? wazas[turn ~/ 4 % wazas.length] : null);
          }
        case Step.daily:
          l.answer(turn % 3);
          await now();
          l.leaveDaily();
        case Step.tale:
          l.leaveTale();
        case Step.home when l.year == 0:
          play();
        // 物語の無い大会は、1つ目を打ち、2つ目を任せ、あとは出ない
        case Step.home when !l.isStory && (!show || l.places.length > 1):
          l.skip();
        case Step.home when !l.isStory && l.places.length == 1:
          l.auto();
        case Step.home:
          l.go(l.advice);
        case Step.board:
          play();
        case Step.result:
          l.leaveResult();
        case Step.draft:
          if (l.tiersOpen.contains(2)) l.setTier(2);
          if (const [20, 28, 35].contains(l.age)) await shot('${l.age}_draft', LifeScreen(l));
          l.depart();
        case Step.end:
      }
    }
    for (var n = 0;; n++) {
      final c = Life(family: '高橋', given: '樹', female: girl)..year = 12..go(Power.pow);
      if (c.cut == null) continue;
      await shot('cut', LifeScreen(c));
      c.hole({'card': [[3, 4], [4, 4], [6, 4]], 'sum': [c.cut! + 2, c.cut! - 3], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'gauge': 0, 'day': const [0, 0, 0], 'field': const []});
      await shot('cut_out', LifeScreen(c..finish(60, 2)));
      break;
    }
    await shot('end', LifeScreen(l));
    await shot('end_down', LifeScreen(Life.fromJson(l.toJson())..gen = 2..elders.add((name: '高橋 誠', wins: 3, cups: 9, won: 2, lost: 3, title: '名高い寄せの職人'))), down: 900);
    await shot('heir', NameScreen(parent: l));
    final kid = Life.heirOf(l, given: '光', female: !girl, club: l.heirlooms.firstOrNull);
    for (final (y, past) in [(0, false), (6, false), (9, true), (11, true), (13, false), (13, true)]) {
      final k = Life.heirOf(l, given: '光', female: !girl)
        ..year = y
        ..past = past
        ..step = Step.tale;
      for (final i in beatsOf(taleOf(k)!.$3).indexed) {
        await shot('heir_${y}_${past}_${i.$1}', LifeScreen(k, beat: i.$1));
      }
    }
    await shot('heir_home', LifeScreen(kid..leaveTale()));
    for (final i in heirDailies) {
      final k = Life.heirOf(l, given: '光', female: !girl)
        ..year = [6, 9, 11][dailies[i].$1]
        ..step = Step.daily
        ..asks = [i];
      await shot('heir_daily_$i', LifeScreen(k));
      await shot('heir_daily_${i}_told', LifeScreen(k..answer(i % 3)));
    }
    Save.update(kid);
    Save.records
      ..past(l)
      ..drive = 268
      ..titles.addAll(['無冠の飛ばし屋', '名高い寄せの職人'])
      ..silvers[6] = ['高橋 樹']
      ..near = 0.4
      ..drills['near'] = 21.4
      ..courses.addAll({0: 1, 8: -2});
    await shot('records', const RecordScreen());
    await shot('records_down', const RecordScreen(), down: 900);
    await shot('practice', PracticeScreen(l));
  });
}
