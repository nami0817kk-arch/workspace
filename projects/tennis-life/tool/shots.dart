// 画面を目で確かめるための絵を build/shots に撮る。
// flutter test tool/shots.dart --update-goldens
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';
import 'package:tennis_life/match_screen.dart';
import 'package:tennis_life/pass_view.dart';
import 'package:tennis_life/ui.dart';

void main() {
  setUpAll(() async {
    Future<void> load(String name, String path) =>
        (FontLoader(name)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())))).load();
    for (final f in ['Medium', 'Black']) {
      await load('TennisText', 'assets/fonts/TennisText-$f.ttf');
    }
    await load('TennisNumber', 'assets/fonts/TennisNumber.ttf');
    await load('MaterialIcons', 'C:/Users/Public/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });
  for (final en in [false, true]) {
    testWidgets(en ? 'en' : 'ja', (tester) async {
      english = en;
      tester.view.devicePixelRatio = 2;
      // 絵の人の息とまばたきを止めて撮る
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      var hall = <Legend>[];
      Future<void> snap(String n) async {
        await tester.runAsync(() async {
          for (final n in artNames) {
            await precacheImage(AssetImage(artPath(n)), tester.element(find.byType(Scaffold).last));
          }
        });
        await tester.pump();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('../build/shots/${en ? 'en' : 'ja'}_$n.png'));
      }

      /// 表紙の先を撮る。
      Future<void> shot(String n, Season? s, {double width = 402, double height = 874, bool cover = false}) async {
        tester.view.physicalSize = Size(width * 2, height * 2);
        // 実機と同じ、上の黒い所と下の線のぶん
        tester.view.padding = tester.view.viewPadding = height < 600 ? const FakeViewPadding(top: 40) : const FakeViewPadding(top: 118, bottom: 68);
        await tester.pumpWidget(TennisLifeApp(key: UniqueKey(), saved: s, save: (_) {}, hall: hall));
        await tester.pump();
        if (!cover) await tester.tap(find.byType(NextButton).first);
        await tester.pump(const Duration(seconds: 1));
        await snap(n);
      }

      Future<void> press(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      // 引退したあとと、次の人生
      final old = Season.child(const Me(family: Say('高瀬', 'Takase'), given: Say('凛', 'Rin'), woman: true, likes: Surface.clay, spurt: 13), heroes.first, random: Random(5))
        ..talk = null
        ..year = 15
        ..slot = calendar.length
        ..bestRank = 8
        ..trophies = [for (var i = 0; i < 9; i++) calendar[i].$2.last.title]
        ..titles = 9
        ..history = [for (var y = 0; y < 16; y++) [18 + y, max(8, 400 - y * 40), 40, 20, y ~/ 5, 90000]]
        ..album = [for (final (i, k) in Snap.values.indexed) if (k != Snap.journey) Photo(k, 18 + i ~/ 2, i % 9, k.index.isEven ? 2 : null, const Say('あの日。', 'That day.'), base: i % 3, who: k == Snap.off ? 'back_any:mother:false:-1' : null)]
        ..farewell = true
        ..ending = End.last
        ..sendoff = 1;
      Feat feat(int at, int age, int rank, Event e, String score, [int n = 0]) => Feat(at, age, rank, e.title, const Say('L・ベルク', 'L. Berg'), score, n);
      final clay = calendar[3].$2.last;
      old
        ..met = {Face.jukka.id: (9, 5), Face.dimi.id: (2, 6), Roster.rivalId: (11, 14)}
        ..fame.feats.addAll({Deed.win: feat(1, 18, 340, calendar[1].$2.first, '6-4 3-6 7-5'), Deed.third: feat(60, 24, 40, clay, '4-6 7-6 6-3'), Deed.clay: feat(75, 26, 9, clay, '6-4 3-6 7-5')})
        ..fame.nicks = [Deed.third, Deed.clay];
      await shot('L0_dub', old..fame.dub = Deed.clay);
      old.fame.dub = null;
      await shot('L0_sendoff', old);
      await shot('L0_small', old, width: 320, height: 568);
      old.sendoff = 2;
      await shot('L1_retire', old);
      for (var i = 0; i < 13; i++) {
        await press(find.byType(NextButton));
      }
      await snap('L2_record');
      await press(find.byType(NextButton));
      await snap('L3_paths');
      await press(find.byType(NextButton));
      await snap('L4_scene');
      await press(find.byType(NextButton));
      await press(find.byType(NextButton));
      await snap('L4b_book');
      for (var i = 1; i <= 5; i++) {
        await press(find.byType(NextButton));
        await snap('L4b_leaf$i');
      }
      await press(find.byType(NextButton));
      await snap('L5_heir');
      await press(find.byType(NextButton));
      await snap('L6_end');
      final first = Legend.of(old, after: After.coach, shot: heirlooms(old).first, kin: Kin.child);
      hall = [first];
      await shot('L7_start', null);
      await press(find.byType(NextButton));
      await snap('L8_child');
      final heir = Season.child(const Me(family: Say('高瀬', 'Takase'), given: Say('湊', 'Minato'), likes: Surface.clay, spurt: 13), childOf(Spark.racket, Hand.right, Surface.clay), elder: first, random: Random(4));
      await shot('L9_heir', heir, height: 874);
      await shot('La_talk', heir..talk = heirs.first);
      await shot('Lb_cover', heir, cover: true, width: 320, height: 568);
      hall = [first, Legend.of(Season.child(heir.me, heir.hero, elder: first, random: Random(1)), after: After.away, shot: first.shot)];
      await shot('Lc_cover', null, cover: true);
      await press(find.text(tr('殿堂', 'Hall of fame')));
      await tester.pump(const Duration(seconds: 1));
      await snap('Ld_hall');
      hall = [];
      final foe = Season(heroes.first, random: Random(3))
        ..talk = null
        ..year = 6
        ..slot = 3
        ..fame.nicks = [Deed.third];
      for (var i = 0; foe.run == null || Face.of(foe.opponent.id) == null; i++) {
        foe.run = Run(calendar[3].$2[2], i, qualifying: false);
      }
      await shot('La_face', foe);
      await shot('La_face_small', foe, width: 320, height: 568);
      foe.met[foe.opponent.id] = (3, 2);
      await shot('La_face5', foe);
      while (!foe.run!.over) {
        foe.play(foe.newMatch()..playOut());
      }
      foe
        ..cards = []
        ..rules = []
        ..fame.dub = null
        ..fame.heard = clayVoice;
      await shot('La_heard', foe);
      if (const bool.fromEnvironment('LEGACY')) return tester.pumpWidget(const SizedBox());

      await shot('0_cover', null, cover: true);
      await shot('0b_cover', Season(heroes.first), cover: true);
      await shot('1_start', null);
      await press(find.byType(NextButton));
      await snap('1b_child');
      await press(find.text('${Spark.racket.label}'));
      await press(find.text('${Hand.right.label}'));
      await snap('1c_child');
      await shot('1d_small', null, width: 320, height: 568);
      await press(find.byType(NextButton));
      await press(find.text('${Spark.racket.label}'));
      await press(find.text('${Hand.right.label}'));
      await snap('1e_small');

      // 12〜14歳
      const me = Me(family: Say('高瀬', 'Takase'), given: Say('凛', 'Rin'), woman: true, likes: Surface.clay, spurt: 13);
      Season kid() => Season.child(me, childOf(Spark.wall, Hand.right, Surface.clay), random: Random(4))..talk = null;
      await shot('k0_cover', kid(), cover: true);
      await shot('k1_home', kid());
      await press(find.text(tr('練習', 'Practice')));
      await press(find.byType(NextButton));
      await press(find.text(tr('大会へ', 'Events')));
      await snap('k2_event');
      await shot('k3_ask', kid()
        ..slot = 2
        ..results = [(-54, 160)]);
      await press(find.text(tr('練習', 'Practice')));
      await snap('k3_practice');
      await press(find.byType(NextButton));
      await press(find.text(tr('大会へ', 'Events')));
      for (var i = 0; i < 3 && find.text(tr('母に頼む', 'Ask Mom')).evaluate().isEmpty; i++) {
        await press(find.byTooltip(tr('次の大会', 'Next')));
      }
      await snap('k4_ask');
      await shot('k5_meet', kid()..cards = [Chapter(First.meet.title, fill(First.meet.text, const Say('全国ジュニア', 'National Juniors'), Roster.rivalName), First.meet.headline)]);
      final grown = kid();
      void growUp() {
        while (!grown.finished) {
          grown.cards.clear();
          if (grown.run != null) {
            grown.run!.over ? grown.leave() : grown.skip();
          } else if (grown.story != null) {
            grown.answer(true);
          } else if (grown.talk case final t?) {
            grown.reply(t.replies.first);
          } else if (grown.needsCare) {
            grown.decideCare(Care.guard);
          } else {
            grown.plan(grown.out > 0 ? Practice.rest : Practice.serve, grown.out > 0 ? null : grown.stops.where(grown.canEnter).lastOrNull);
          }
        }
        grown
          ..cards.clear()
          ..lesson = null
          ..toShow = 0;
        if (grown.talk case final t?) grown.reply(t.replies.first);
      }

      growUp();
      await shot('k6_end', grown);
      grown.nextYear();
      growUp();
      grown.nextYear();
      growUp();
      grown.grade = 60;
      await shot('p0_fork', grown);
      await press(find.textContaining(tr('もう1つの道を見る', 'See the other path')));
      await snap('p1_fork');
      final before = jsonEncode(grown.toJson());
      for (final way in Way.values) {
        final s = Season.fromJson(jsonDecode(before) as Map<String, dynamic>)..take(way);
        final w = way.name;
        await shot('p2_${w}_talk', s);
        await shot('p3_${w}_home', s..talk = null);
        await press(find.text(tr('練習', 'Practice')));
        await press(find.byType(NextButton));
        await press(find.text(tr('大会へ', 'Events')));
        await snap('p4_${w}_event1');
        await press(find.byTooltip(tr('次の大会', 'Next')));
        await press(find.byTooltip(tr('次の大会', 'Next')));
        await snap('p5_${w}_event3');
        s
          ..slot = 1
          ..plan(Practice.serve, way == Way.school ? s.stops.last : s.stops.first)
          ..lesson = null
          ..rules.clear();
        while (!s.run!.over) {
          s.skip();
        }
        await shot('p6_${w}_result', s..cards.clear());
      }
      grown.take(Way.school);
      growUp();
      await shot('p7_end', grown);
      grown.nextYear();
      growUp();
      grown.nextYear();
      growUp();
      await shot('k7_pro', grown);
      await press(find.byType(NextButton));
      await snap('k8_coach');
      await press(find.byType(NextButton));
      await snap('k8b_ritual');
      grown.turnPro(Coach.mira, Goal.title);
      await shot('k9_eighteen', grown..talk = null);

      Finder chip(String label) => find.widgetWithText(InkWell, label);
      Future<void> events() async {
        await press(find.byType(NextButton));
        await press(find.text(tr('大会へ', 'Events')));
      }

      Season fresh() => Season(heroes.first, coach: Coach.mira, goal: Goal.title, random: Random(5))..talk = null;
      await shot('2_plan', fresh());
      await press(find.text(tr('練習', 'Practice')));
      for (final p in Practice.values.where((p) => p != Practice.flaw)) {
        await press(chip('${p.label}'));
        await snap('2a_${p.name}');
      }
      await press(chip('${Practice.running.label}'));
      await press(find.byType(NextButton));
      await snap('2b_picked');
      Future<void> plan(String name, {required int week, int turns = 0}) async {
        await press(find.text(tr('予定', 'Plan')));
        await snap('${name}_month');
        await press(find.byKey(ValueKey('week$week')));
        await snap('${name}_week');
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();
        await press(find.byTooltip(tr('次の月', 'Next month')));
        await snap('${name}_next');
        await press(find.text(tr('1年', 'Year')));
        await snap('${name}_year');
        await press(find.byType(NextButton));
      }

      await plan('2g', week: 1);
      await press(find.text(tr('大会へ', 'Events')));
      for (var i = 0; i < 4; i++) {
        await snap('2c_event$i');
        if (i < 3) await press(find.byTooltip(tr('次の大会', 'Next')));
      }
      final rich = fresh()
        ..results = [(-1, 700)]
        ..money = 30000
        ..flaw = Ability.backhand
        ..flawLeft = 5
        ..exposure = 2
        ..form = 1.2
        ..deal = Deal(90, 3);
      // 3月の終わり。1〜3月の結果が残っている
      final mid = fresh()
        ..results = [(-1, 1500)]
        ..money = 300000;
      for (var i = 0; i < 2; i++) {
        mid.plan(Practice.serve, mid.advised(i));
        while (!mid.run!.over) {
          mid.play(mid.newMatch()..playOut());
        }
        mid
          ..leave()
          ..results.add((-1, 900))
          ..pain = null
          ..out = 0
          ..story = null
          ..talk = null
          ..tv = null
          ..flaw = null
          ..lesson = null;
        mid.cards.clear();
        mid.rules.clear();
        mid.fame.dub = null;
      }
      // 大会の週まで進む場面。途中と、着いたとき
      final going = Season.fromJson(jsonDecode(jsonEncode(mid.toJson())))..plan(Practice.serve, mid.advised(2));
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
      await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme, home: PassView(going, onDone: () {})));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 250));
      await snap('2i_pass');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 250));
      await snap('2i_there');
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      await shot('2h_small_home', mid, width: 320, height: 568);
      await press(find.text(tr('予定', 'Plan')));
      await snap('2h_small');
      await press(find.text(tr('1年', 'Year')));
      await snap('2h_small_year');
      await shot('2h_mid', mid);
      await press(find.text(tr('予定', 'Plan')));
      await snap('2h_month');
      await press(find.byTooltip(tr('前の月', 'Previous month')));
      await snap('2h_march');
      await press(find.byKey(const ValueKey('week4')));
      await snap('2h_past');
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      await press(find.text(tr('1年', 'Year')));
      await snap('2h_year');
      await press(find.byType(NextButton));
      await shot('2d_rich', rich);
      await press(find.text(tr('練習', 'Practice')));
      await snap('2e_flaw');
      await events();
      await press(find.byTooltip(tr('次の大会', 'Next')));
      await snap('2f_rich_event');
      // オフ。ひとりの年・家族のいる年・小さい画面
      Season winter(int seed, {bool family = false}) {
        final s = Season(heroes.first, coach: Coach.mira, goal: Goal.title, random: Random(seed))
          ..slot = 9
          ..talk = null;
        if (family) {
          s
            ..year = 11
            ..love = Who.claire
            ..kid = const Child(5, true, Say('ルイーズ', 'Louise'));
        }
        return s;
      }

      for (final (n, s, w, h) in [
        ('a', winter(1), 402.0, 874.0),
        ('b', winter(3, family: true), 402.0, 874.0),
        ('c', winter(2, family: true), 320.0, 568.0),
        ('d', winter(4), 1032.0, 1376.0),
      ]) {
        await shot('o1_$n', s, width: w, height: h);
        final o = s.offers.first;
        await press(find.text('${o.label}'));
        await snap('o2_$n');
        for (var i = 0; i < 2 && find.text(tr('冬を終える', 'End the winter')).evaluate().isEmpty; i++) {
          await press(find.bySemanticsLabel(tr('次へ', 'Next')));
        }
        await snap('o3_$n');
      }
      final s = fresh();
      s.plan(Practice.forehand, s.stops.first);
      await shot('3_next', s);
      final s0 = fresh()..plan(Practice.forehand, fresh().stops.first);

      // 試合。大きい画面と小さい画面で
      for (final (name, w, h, foe) in [
        ('m', 402.0, 874.0, null),
        ('s', 320.0, 568.0, null),
        ('p', 1032.0, 1376.0, null),
        ('r', 402.0, 874.0, Roster(3, Style.power).rival(0).on(Surface.grass, const Say('決勝', 'Final'), 0)),
      ]) {
        tester.view.physicalSize = Size(w * 2, h * 2);
        tester.view.padding = tester.view.viewPadding = h < 600 ? const FakeViewPadding(top: 40) : const FakeViewPadding(top: 118, bottom: 68);
        s.live = null; // 前の大きさで打った試合の続きにしない
        final m = foe == null ? s.newMatch() : TennisMatch(heroes.first, foe, random: Random(2));
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: appTheme,
          home: MatchScreen(m, onFinished: () {}),
        ));
        await tester.pump(const Duration(milliseconds: 1200));
        await snap('${name}0');
        await press(find.byType(NextButton));
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 420));
        }
        await snap('${name}1');
        final skip = find.text(tr('決めどころへ', 'Next decision')), stay = find.text(tr('このままいく', 'Stay the course'));
        var asked = false, benched = false;
        while (m.winner == null) {
          if (stay.evaluate().isNotEmpty) {
            if (!asked) await snap('${name}2');
            await press(stay);
            if (!asked) await snap('${name}3');
            asked = true;
            await press(find.byType(NextButton));
          } else if (skip.evaluate().isNotEmpty) {
            await press(skip);
          } else {
            if (!benched && m.myGames + m.foeGames > 5) {
              await snap('${name}4');
              benched = true;
            }
            await press(find.byType(NextButton));
          }
        }
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        await snap('${name}9');
        await tester.pumpWidget(const SizedBox());
      }

      var card = false;
      while (!s.finished) {
        if (s.cards.isNotEmpty) {
          if (!card) await shot('4_card', s);
          card = true;
          s.cards.clear();
        } else if (s.run != null) {
          if (s.run!.over && s.slot == 0) await shot('4b_result', s);
          s.run!.over ? s.leave() : s.skip();
        } else if (s.story != null) {
          s.answer(true);
        } else if (s.out > 0) {
          s.plan(Practice.rest, null);
        } else if (s.needsCare) {
          s.decideCare(Care.guard);
        } else {
          s.plan(s.flaw != null ? Practice.flaw : Practice.rest, s.canPay(s.stops.first) ? s.stops.first : null);
        }
      }
      s
        ..cards.clear()
        ..trophies.add(calendar[3].$2.first.title);
      await shot('5_end', s, height: 1900);
      await shot('9_small', fresh(), width: 320, height: 568);
      await shot('9d_se', fresh(), width: 375, height: 667);
      for (final (t, f) in [(Shirt.navy, Frame.blue), (Shirt.clay, Frame.black), (Shirt.grass, Frame.white)]) {
        await shot('9e_${t.name}', fresh()
          ..shirt = t
          ..frame = f);
      }
      await press(find.text(tr('練習', 'Practice')));
      await snap('9a_small_practice');
      await events();
      await snap('9b_small_event');
      await shot('9c_small_next', s0, width: 320, height: 568);
      final near = fresh()
        ..year = 7
        ..slot = 9;
      for (final w in heartFolk) {
        near.bonds[w.index] = 3;
      }
      await shot('h0_choose', near);
      await shot('h0_small', near, width: 320, height: 568);
      await shot('h1_word', fresh()
        ..year = 9
        ..slot = 2
        ..love = Who.claire);
      await shot('h2_talk', fresh()..talk = hearts.first, width: 320, height: 568);
      Future<void> house(String n, Season s, {List<String> tap = const [], double width = 402, double height = 874}) async {
        await shot('${n}_home', s, width: width, height: height);
        await tester.tap(find.byIcon(Icons.home));
        await tester.pump();
        await tester.pump();
        await tester.pump();
        await snap('${n}_live');
        for (final (i, t) in tap.indexed) {
          await tester.ensureVisible(find.text(t).last);
          await tester.pump();
          await tester.tap(find.text(t).last);
          await tester.pump();
          await snap('$n$i');
        }
      }

      // 人の手帳・町・手紙・しぐさ・服
      final folk = fresh()
        ..year = 13
        ..slot = 2
        ..titles = 3
        ..bestRank = 30
        ..ritual = Ritual.bounce
        ..trophies = [for (final (_, es) in calendar) ...es].where((e) => e.surface == Surface.grass && e.tier == Tier.slam).take(1).map((e) => e.title).toList()
        ..met = {Face.bruno.id: (3, 2), Face.jukka.id: (5, 4)};
      folk.told.addAll(['mira_loss', 'mira_past', 'mira_tale1', 'mira_tale2', 'noa_fear', 'mother_meet', 'mother_clip']);
      for (final (w, h) in [(402.0, 874.0), (320.0, 568.0)]) {
        final z = w < 400 ? 's' : '';
        await shot('q0$z', folk, width: w, height: h);
        await press(find.byIcon(Icons.menu_book));
        await snap('q1$z');
        await press(find.text(tr('ミラ', 'Mira')));
        await snap('q2$z');
        await press(find.text(tr('？？？', '???')).last);
        await snap('q3$z');
        await shot('q4_', folk, width: w, height: h);
        await press(find.byIcon(Icons.storefront));
        await snap('q4$z');
        await press(find.byType(SideButton));
        await snap('q5$z');
        await shot('q6$z', folk..letter = 'dante_tale2', width: w, height: h);
        folk.letter = null;
        await house('q7$z', folk..ritual = null, tap: [en ? 'Closet' : '服'], width: w, height: h);
        folk.ritual = Ritual.bounce;
        await shot('q8$z', folk..talk = tales.firstWhere((t) => t.id == 'mira_tale1'), width: w, height: h);
        folk.talk = null;
      }
      await house('u', fresh()..money = 6000, tap: [en ? 'Furniture' : '家具', en ? 'Blue sofa' : '青い布のソファ']);
      await house('v', fresh()..money = 80500, tap: [en ? 'Homes' : '家', en ? 'A room by the sea' : '海の見える部屋'], width: 320, height: 568);
      final vet = fresh()
        ..year = 16
        ..money = 9000000
        ..titles = 6
        ..bestRank = 5
        ..slot = 2
        ..love = Who.aki
        ..keeps.addAll([Keep.clay, Keep.medal, Keep.mother]);
      vet.told.add('aki_home');
      vet.kid = Child(8, true, vet.me.given);
      await house('w', vet, tap: [en ? 'Cars' : '車', en ? 'A convertible' : '屋根の開く車']);
      await house('x', vet, tap: [en ? 'Keepsakes' : '思い出', en ? 'Give a gift' : '贈り物をする', en ? 'A new stone oven for Aki' : 'アキに　新しい石窯']);
      vet.reply(vet.talk!.replies.first);
      await house('y', vet, tap: [en ? 'Training' : '本と旅', en ? 'Net play' : 'ネットプレー', en ? 'Training trip  \$400,000' : '特訓の旅　\$400,000']);
      await house('z', vet, tap: [en ? 'Museum' : '記念館']);
      await house('zs', vet, tap: [en ? 'Training' : '本と旅'], width: 320, height: 568);
      await shot('6_story', fresh()..story = Story.sponsor);
      await shot('7_care', fresh()..pain = Body.shoulder);
      await shot('8_out', fresh()
        ..pain = Body.knee
        ..out = 4
        ..comingBack = true
        ..protectedRank = 231);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
