// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
// GIRL=1 で女子、LOSE=1 で負けたとき、SMALL=1 で小さい iPhone（build/shots_small）。立体の試合は映らない（assets/golf/index.html をブラウザで開いて見る）。
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/ability.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/life_screen.dart';
import 'package:golf_life/main.dart';
import 'package:golf_life/name.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/schedule.dart';
import 'package:golf_life/shelf_screen.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/waza.dart';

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

    final spent = Life(family: '高橋', given: '樹', female: girl)..year = 13..tired = 3..step = Step.care;
    spent.waza.addAll({'low': 1, 'slope': 2, 'sand': 1, 'read': 2, 'last': 1});
    spent.carry.addAll(['slope', 'read', 'last']);
    await shot('care_tired', LifeScreen(spent));
    await shot('waza', KitScreen(spent));
    await shot('plan_hurt', LifeScreen(spent..takeCare(Care.push)..learn('low')..choose(0)..leaveHome()));
    await shot('title', const TitleScreen());
    await shot('name', const NameScreen());
    final l = Life(family: '高橋', given: girl ? '凛' : '樹', female: girl, trait: traits[girl ? 8 : 3], random: Random(5));
    while (l.step != Step.end) {
      // 物語の無い大会は、名前に何番目かを付ける。物語の無い年は、2つの年だけ撮る
      final show = !l.tour || l.age == l.now.age || l.age == 28 || l.age == 44;
      Future<void> now() async {
        if (!show) return;
        final name = '${l.age}${l.isStory ? '' : '_o${l.leg}'}_${l.step.name}';
        await shot(name, LifeScreen(l));
        if (l.step == Step.home || (l.tour && l.step == Step.care)) {
          await shot('${name}_schedule', ScheduleScreen(l));
          if (l.age == 16 || l.age == 28) await shot('${name}_ability', AbilityScreen(l));
        }
        // 会話は、1つずつ全部撮る
        final text = switch (l.step) { Step.between => betweenOf(l)!.$3, Step.scene => sceneText(l), Step.result => afterOf(l, Life.championOf(l.results.last)), _ => '' };
        for (var i = 1; isTalk(text) && i < beatsOf(text).length + (l.step == Step.result ? 1 : 0); i++) {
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
        case Step.season:
          l.leaveSeason();
        case Step.between:
          l.leaveBetween();
        case Step.daily:
          l.answer(0);
          if (l.asked == 2) await now();
          l.leaveDaily();
        case Step.care:
          l.takeCare(l.year.isEven ? Care.push : l.tired > 1 ? Care.rest : Care.tune);
        case Step.train:
          l.learn(l.offers.first);
        case Step.scene:
          l.choose(l.year < 7 ? 0 : 1);
        case Step.home when l.year == 0:
          play();
        // 物語の無い大会は、1つ目を打ち、2つ目を任せ、あとは出ない
        case Step.home when !l.isStory && (!show || l.places.length > 1):
          l.skip();
        case Step.home when !l.isStory && l.places.length == 1:
          l.auto();
        case Step.home:
          l.leaveHome();
        case Step.plan:
          l.go(l.advice);
        case Step.board:
          play();
        case Step.result:
          l.leaveResult();
        case Step.gift:
          l.take(l.gifts.first);
        case Step.grow:
          l.leaveGrow();
        case Step.end:
      }
    }
    for (var n = 0;; n++) {
      final c = Life(family: '高橋', given: '樹', female: girl)..year = 12..choose(0)..leaveHome()..go(Power.pow);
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
    // 会話は、1つずつ全部撮る
    Future<void> talk(String name, Life l, String text) async {
      for (final i in beatsOf(text).indexed) {
        await shot('${name}_${i.$1}', LifeScreen(l, beat: i.$1));
      }
    }

    await talk('heir_scene', kid, sceneText(kid));
    await shot('heir_home', LifeScreen(kid..choose(1)));
    for (final y in kid.path.skip(1)) {
      final k = Life.heirOf(l, given: '光', female: !girl)..year = y;
      await talk('heir_${k.age}_between', k..step = Step.between, betweenOf(k)!.$3);
      await talk('heir_${k.age}_scene', k..step = Step.scene, sceneText(k));
      await shot('heir_${k.age}_home', LifeScreen(k..choose(2)));
      // 大会のあと：勝ち・負け・ほかの優勝と、予選の線の年
      for (final (i, r) in [[-9, -5, 1, 0], [-3, -8, 4, 1], [-3, -5, 6, 2], if (heirTales.containsKey(y)) [missedCut, -5, 70, 2]].indexed) {
        k
          ..step = Step.result
          ..cut = i == 3 ? 0 : null
          ..sums = [r[0], r[1]]
          ..results.add([...r, y, 0]);
        final n = beatsOf(afterOf(k, r[3])).length;
        for (var b = 0; b <= n; b++) {
          await shot('heir_${k.age}_after${i}_$b', LifeScreen(k, beat: b));
        }
      }
    }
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
