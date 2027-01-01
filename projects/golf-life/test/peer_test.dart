import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/book.dart';
import 'package:golf_life/career.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/notes.dart';
import 'package:golf_life/game/peer.dart';
import 'package:golf_life/life_screen.dart';
import 'package:golf_life/save.dart';
import 'package:golf_life/text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web.dart';
import 'walk.dart';

Life named(int n, [int gen = 1]) => Life(family: '名$n', given: 'b', female: false, random: Random(n))..gen = gen;
Life pro(Life l, int age, [int leg = 0]) => l
  ..year = l.path.where((y) => y > 9 && years[y].age >= age).first
  ..old = age
  ..leg = leg
  ..step = Step.home;
Life again(Life l) => Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Save.load();
  });

  test('同い年の3人は、休み・復帰・引退をしながら毎年の順位を持ち、休んだ年と引退のあとは相手に出てこない', () {
    final shapes = <Shape>{}, forms = <double>[];
    for (var n = 0; n < 60; n++) {
      for (final gen in [1, 2]) {
        for (var age = 20; age < 46; age++) {
          if (age == Life.hurtAge) continue;
          for (var leg = 0; leg < 4; leg++) {
            final l = pro(named(n, gen), age, leg * 3)..tier = 1, all = l.peersIn(age);
            expect(all.map((p) => p.foe).toSet(), peers.toSet());
            final ranks = [if (l.tier == 1) l.money, for (final p in all) ?p.rank];
            expect(ranks.toSet(), hasLength(ranks.length)); // 同じ順位は無い
            final me = all.firstWhere((p) => p.foe == l.foe);
            expect(me.rank, isNotNull, reason: '$gen代目 $age歳 ${foeNames[l.foe]}');
            shapes.addAll(all.map((p) => p.shape));
            forms.add(l.foeForm);
            expect(peersLine(all), isNot(contains('null')));
          }
          expect(peers.where((f) => pro(named(n, gen), age).shapeOf(f, age) == Shape.hurt).length, lessThan(2));
        }
      }
    }
    expect(shapes, Shape.values.toSet());
    expect(forms.reduce((a, b) => a + b) / forms.length, closeTo(0, .08)); // 調子の平均は0。難しさをずらさない
    expect(named(1).shapeOf(3, 22), isNot(Shape.gone));
    expect(named(1).shapeOf(3, 23), Shape.gone);
  });

  test('勝ち越すと、相手は苦手を直してくる。調子は、相手の輪の合い方に出る', () {
    final l = pro(named(3), 24)..results.clear();
    expect(l.mended, 0);
    final weak = l.foeWeak, was = l.foePart(weak);
    for (var i = 0; i < 6; i++) {
      l.results.add([-9, -5, 1, 0, 10, 0, 20, 1, l.foe, 0]);
    }
    expect(l.mended, 10);
    expect(l.foePart(weak), greaterThan(was));
    final hot = [for (var n = 0; n < 60; n++) pro(named(n), 28)]..sort((a, b) => a.foeForm.compareTo(b.foeForm));
    num sd(Life l) => (l.match()['foe'] as Map)['sd'] as num;
    expect(sd(hot.last) / hot.last.now.sd, lessThan(sd(hot.first) / hot.first.now.sd));
  });

  test('攻略帳は、回るたびにメモが増え、保存と子に残る', () {
    expect(holeNotes, hasLength(placeNames.length * 3));
    for (var h = 0; h < holeNotes.length; h++) {
      expect([for (var n = 0; n < 5; n++) notesOf(h, n).length], [0, 1, 2, 3, 3]);
    }
    final l = named(1)..step = Step.home, at = l.holes.first;
    expect((l.match()['notes'] as List).first, isNull);
    for (var n = 1; n < 3; n++) {
      l.hole({'card': [[5, 4], [3, 4]].take(n).toList(), 'marks': const <String, dynamic>{}, 'n': 4, 'perf': 0, 'gauge': 0, 'day': const [0, 0, 0], 'field': const []});
    }
    cup(l, [[5, 4], [3, 4], [5, 4]], 2, more: {'flow': -2, 'breath': true});
    expect([l.book[at], l.flow, l.breathed], [[1, 5], -2, true]);
    expect(again(l).toJson(), l.toJson());
    final heir = Life.heirOf(l, given: 'c', female: true);
    expect(heir.book, l.book);
    heir.book[at]![0]++;
    expect(l.bookAt(at), 1); // 親の帳面は変わらない
    // 前の版の人生は、自分で打った大会の数だけ起こす
    final j = jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>
      ..remove('book')
      ..remove('guided');
    final old = Life.fromJson(j);
    expect([old.book[at], old.guided.length, old.guide], [[1, 0], Guide.values.length, null]);
  });

  test('はじめの1年に、1つずつ開く。2代目からは全部', () {
    final l = named(2)..step = Step.month;
    l.results.add([12, 11, 2, 1, 0, 0]);
    l.year = 6;
    expect([for (final g in Guide.values) l.opens(g)], [true, false, false]);
    l.results.add([1, 0, 3, 1, 6, 0]);
    l.year = 7;
    final at = <int>[];
    for (l.slot = 0; l.slot < 3; l.slot++) {
      at.add(Guide.values.where(l.opens).length);
    }
    expect(at, [2, 2, 3]);
    expect([for (final g in Guide.values) named(2, 2).opens(g)], everyElement(isTrue));
    expect(named(2, 2).guide, isNull);
  });

  for (final size in const [Size(375, 667), Size(402, 874)]) {
    testWidgets('案内・順位・攻略帳の画面 $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final l = cup(named(1)..step = Step.home, [[5, 4], [3, 4], [5, 4]], 2)
        ..year = 6
        ..step = Step.month
        ..guest = Guest.coach;
      await tester.pumpWidget(MaterialApp(home: LifeScreen(l)));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(tabTexts[2]), findsNothing);
      for (final t in [guideTexts[0].$1, actTexts[0].$1, actTexts[1].$1]) {
        expect(tester.getRect(find.text(t)).bottom, lessThan(size.height));
      }
      final web = FakeWeb([])..rangeEnd = false;
      WebViewPlatform.instance = web;
      await tap(tester, find.text(guideTexts[0].$1));
      expect(web.plays, hasLength(1));
      await tap(tester, find.text(backLabel));
      l.range = null;
      expect(l.guided, {Guide.points});
      // 案内を押さずに練習場を開いた人にも、済みになる。まだ開いていない持ち味は、済みにしない
      l.guided.clear();
      await tester.pumpWidget(MaterialApp(home: LifeScreen(l, key: UniqueKey())));
      await tester.pump(const Duration(seconds: 1));
      await tap(tester, find.text(tabTexts[1]));
      expect(l.guided, isEmpty);
      await tap(tester, find.text(tabTexts[0]));
      await tap(tester, find.text(actTexts[0].$1));
      expect(l.guided, {Guide.points});
      await tap(tester, find.text(backLabel));
      final p = pro(named(4), 26, 2)..book.addAll({9: [1, 4], 10: [2, 0], 11: [3, 5]});
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: CareerView(p))));
      expect(find.byType(Standing), findsOneWidget);
      await tap(tester, find.byType(BookPanel));
      expect(find.text(bookMore), findsNWidgets(2));
      expect(find.text(notesOf(11, 3).last), findsOneWidget);
    });
  }
}
