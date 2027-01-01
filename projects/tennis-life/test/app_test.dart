import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/gear.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/hissatsu_view.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/lesson_view.dart';
import 'package:tennis_life/main.dart';
import 'package:tennis_life/match_screen.dart';
import 'package:tennis_life/pass_view.dart';
import 'package:tennis_life/talk_view.dart';
import 'package:tennis_life/year_view.dart';
import 'package:tennis_life/ui.dart';

final _kana = RegExp('[ぁ-んァ-ヶ一-龠（）「」：・、。]');

/// 名前を決めてプロになり、プロの1年目の終わりまで遊び、どの画面でもはみ出しと例外が無いことを見る。
Future<void> playYear(WidgetTester tester, {required bool en, required Size size}) async {
  english = en;
  addTearDown(() => english = herTour = kidLook = peerAge = false);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  Season? kept;
  Event? added;
  await tester.pumpWidget(TennisLifeApp(save: (s) => kept = s));

  Future<void> tap(Finder f) async {
    if (f.evaluate().isEmpty) await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    if (!en) return;
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      expect(_kana.hasMatch(t.data ?? ''), isFalse, reason: t.data);
    }
  }

  Finder t(String ja, String e) => find.text(tr(ja, e));
  await tap(t('新しい人生を始める', 'Start a new life'));
  // フランス・自分で書いた名前・左利き
  await tap(find.byKey(const ValueKey('nation')));
  await tap(find.text('${Nation.france.label}'));
  await tester.enterText(find.byType(TextField).first, 'Mio');
  // 引き直すと、名前はそのままで別の選手になる
  List<String> seen() => [for (final a in Ability.values) for (final x in tester.widgetList<Text>(find.descendant(of: find.byKey(ValueKey('roll_${a.name}')), matching: find.byType(Text)))) x.data!];
  final first = seen();
  await tap(find.byKey(const ValueKey('reroll')));
  final second = seen();
  expect(second, isNot(first));
  await tap(find.byKey(const ValueKey('roll_serve')));
  await tester.tapAt(const Offset(160, 5));
  await tester.pumpAndSettle();
  await tap(find.byType(NextButton));
  expect((kept!.age, kept!.me.woman, kept!.me.nation, kept!.me.given.ja), (17, false, Nation.france, 'Mio'));
  // 見えていた数字のまま始まる
  for (final a in Ability.values) {
    expect(second, contains('${kept!.abilities[a.index]}'));
  }
  expect((herTour, kidLook), (false, false));
  var matches = 0, offs = 0, passed = 0, arts = 0, spent = 0;
  for (var i = 0; i < 3000 && !(kept!.aim != null && kept!.cards.isEmpty && kept!.lesson == null); i++) {
    final s = kept!;
    if (find.byType(MatchScreen).evaluate().isNotEmpty) {
      final back = t('大会へ戻る', 'Back to the event'), go = t('続ける', 'Continue');
      final skip = t('決めどころへ', 'Next decision'), dare = t('勝負をかける', 'Go for it'), stay = t('このままいく', 'Stay the course');
      final art = find.byType(Hissatsu), special = find.textContaining(RegExp(tr('^必殺技「', '^Special: ')));
      final next = [art, back, go, skip, if (dare.evaluate().isNotEmpty) special, dare, stay].where((f) => f.evaluate().isNotEmpty).firstOrNull ?? find.byType(NextButton);
      if (next == art) arts++;
      // 作戦を替えてからコートへ
      final plan = find.byKey(ValueKey(Scheme.values[i % 5]));
      if (plan.evaluate().isNotEmpty) await tap(plan);
      if (next == back) {
        matches++;
        expect(s.run!.played, isNotEmpty);
      }
      await tap(next);
    } else if (s.lesson != null) {
      await tap(t('練習を終える', 'Finish practice'));
    } else if (find.byType(PassView).evaluate().isNotEmpty) {
      passed++;
      // 1度は、終わるまで待つ
      passed == 1 ? await tester.pump(const Duration(seconds: 5)) : await tap(find.byType(PassView));
      await tester.pump();
    } else if (s.cards.isNotEmpty) {
      await tap(t('年表に刻む', 'Add it to your story'));
    } else if (s.fame.dub != null) {
      // 1年目で異名が付く選手もいる
      await tap(t('その名で歩き出す', 'Walk on with that name'));
    } else if (s.rules.isNotEmpty) {
      await tap(t('わかった', 'Got it'));
    } else if (s.tv != null) {
      await tap(t('いつか、あそこへ', 'One day, there'));
    } else if (s.finished && s.toShow > 0) {
      await tap(s.toShow == 1 ? t('アルバムを閉じる', 'Close the album') : t('次の写真', 'Next photo'));
    } else if (s.leavingHome && s.talk == null) {
      await tap(find.byType(NextButton));
      await tap(find.text('${Trainer.halvard.label}'));
      await tap(find.byType(NextButton));
      await tap(find.text('${Ritual.sky.label}'));
      await tap(t('これにする', 'This is mine'));
      await tap(t('プロになる', 'Turn pro'));
      expect((kept!.ritual, kept!.trainer), (Ritual.sky, Trainer.halvard));
      expect((kept!.age, kept!.junior, kidLook, herTour), (18, false, false, false));
    } else if (s.resting && s.talk == null) {
      offs++;
      await tap(find.text('${s.offers.last.label}'));
      await tap(t('これで冬を過ごす', 'Spend the winter this way'));
      expect(kept!.offs.length, 1);
    } else if (s.finished && s.talk == null) {
      await tap(find.text('${Aim.title.label}'));
      await tap(t('これで来年へ', 'Set for next year'));
      expect((kept!.aim, kept!.nextCoach), (Aim.title, s.coach));
    } else if (s.run != null) {
      if (s.run!.over) {
        if (find.byKey(const ValueKey('auto')).evaluate().isEmpty) {
          await tap(t('育てる', 'Grow'));
          if (Facet.values.any(s.canRaise)) spent++;
          if (find.byKey(ValueKey('tip_${s.tips.firstOrNull?.name}')) case final up when up.evaluate().isNotEmpty) await tap(up);
          await tap(find.byKey(const ValueKey('auto')));
        }
        await tap(find.byType(NextButton));
      } else {
        // 必殺技を1度は見るまで、自分で戦う
        await tap(matches < 3 || arts == 0 ? t('試合をする', 'Play the match') : t('この試合は結果だけ見る', 'Just show the result'));
      }
    } else if (s.story != null) {
      await tap(find.text('${s.slot.isEven ? s.story!.yes : s.story!.no}'));
    } else if (s.talk case final talk?) {
      final say = find.text('${talk.replies[s.slot % talk.replies.length].say}'), end = t('話を終える', 'End the talk');
      await tap([say, end].where((f) => f.evaluate().isNotEmpty).firstOrNull ?? find.byWidgetPredicate((w) => w is GestureDetector && w.behavior == HitTestBehavior.opaque && w.onTap != null).last);
    } else if (s.out > 0) {
      await tap(t('休んで治す', 'Rest and recover'));
    } else if (s.needsCare) {
      await tap(find.text('${Care.values[s.slot % 3].label}'));
    } else {
      Finder key(String k) => find.byKey(ValueKey(k));
      if (key('event0').evaluate().isEmpty) {
        // ポイントを振る
        await tap(key('tab_raise'));
        final f = Facet.values[(s.slot * 5) % 24];
        // 前の練習で狙った能力は、始めから開いている
        if (key('facet_${f.name}').evaluate().isEmpty) await tap(key('ab_${f.of.name}'));
        await tap(key('facet_${f.name}'));
        await tap(key('auto'));
        expect(s.stock, lessThan(400));
        await tap(key('grow1'));
        for (final k in Skill.values) {
          expect(key('skill_${k.name}').evaluate().isEmpty, s.stepOf(k) == Skill.most);
        }
        await tap(key('auto'));
        await tap(key('grow2'));
        for (final x in Shot.values.where(s.canFeat)) {
          if (key('feat_${x.name}').evaluate().isNotEmpty) await tap(key('feat_${x.name}'));
        }
        await tap(find.byType(NextButton));
        await tap(key('tab_log'));
        await tap(find.byType(NextButton));
        await tap(key('tab_plan'));
        if (s.slot == 2) {
          await tap(key('month5'));
          await tester.tapAt(const Offset(160, 5));
          await tester.pumpAndSettle();
        }
        await tap(find.byType(NextButton));
        // 予定の1画面。週・伸ばすこと・大会
        await tap(key('step0'));
        if (s.slot == 0) {
          // 最初の週に、下部の大会を1つ足す
          final add = s.fairs(0).firstWhere((f) => f.at == 0 && f.event.tier == Tier.futures).event;
          await tap(key('week0'));
          if (find.descendant(of: key('fair${add.title.ja}'), matching: t('入れる', 'Add')).evaluate().isNotEmpty) await tap(key('fair${add.title.ja}'));
          await tester.pumpAndSettle();
          if (key('fair${add.title.ja}').evaluate().isNotEmpty) await tester.tapAt(const Offset(160, 5));
          await tester.pumpAndSettle();
          expect(find.descendant(of: key('week0'), matching: find.text('${add.title}')), findsOneWidget);
          added = add;
        }
        if (s.slot == 3) {
          // 空いている週を、休みに替える
          final at = startOf(3) + s.freeWeeks(s.advised(3), s.draft(3)).last;
          await tap(key('week$at'));
          await tap(key('week_rest'));
          await tester.pumpAndSettle();
          expect(find.descendant(of: key('week$at'), matching: t('休み', 'Rest')), findsOneWidget);
        }
        await tap(key('to_work'));
        final want = Work.values[(s.slot * 5 + 1) % 12];
        await tap(key('work_${want.name}'));
        if (want == Work.study) await tap(key('study_net'));
        await tap(find.byType(NextButton));
      }
      if (s.slot == 4 || !s.canPay(s.stops.first) || !s.canEnter(s.stops.first)) await tap(key('event${s.stops.length}'));
      await tap(find.byType(NextButton));
    }
  }
  expect(kept!.finished, isTrue);
  if (added case final e?) expect(kept!.log.where((l) => l.title.ja == e.title.ja), isNotEmpty);
  expect((matches > 0, offs, passed > 1, arts > 0), (true, 1, true, true));
  expect(spent, greaterThan(2), reason: 'ポイントを振れた回');
  expect(kept!.worked, isNotNull);
  await tap(t('19歳の1年へ', 'On to age 19'));
  expect((kept!.age, kept!.slot, kept!.mission, kept!.history.length), (19, 0, Aim.title, 1));
  await tester.pumpWidget(const SizedBox());
}

void main() {
  for (final en in [false, true]) {
    for (final size in const [Size(320, 568), Size(402, 874), Size(1032, 1376)]) {
      testWidgets('始まりからプロの1年目まで遊べる（${en ? '英語' : '日本語'} ${size.width.toInt()}）', (t) => playYear(t, en: en, size: size));
    }
  }

  testWidgets('記録があれば続きから始まる', (tester) async {
    final s = Season(heroes[1])..plan(Practice.serve, null)..talk = null..tv = null;
    await tester.pumpWidget(TennisLifeApp(saved: readSave(jsonEncode(s.toJson())), save: (_) {}));
    await tester.tap(find.textContaining('続きから'));
    await tester.pump();
    expect(find.textContaining('3月'), findsOneWidget);
  });

  testWidgets('表紙から新しく始めるときは、消える前に確かめる', (tester) async {
    Season? kept = Season(heroes[1]);
    await tester.pumpWidget(TennisLifeApp(saved: kept, save: (s) => kept = s));
    Future<void> press(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await press('新しい人生を始める');
    await press('やめる');
    expect(kept, isNotNull);
    await press('新しい人生を始める');
    await press('新しく始める');
    expect(kept, isNull);
    expect(find.text('引き直す'), findsOneWidget);
  });

  testWidgets('連れて行く人・契約・離脱・初めての場面も崩れない', (tester) async {
    for (final en in [false, true]) {
      english = en;
      addTearDown(() => english = false);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 3000);
      addTearDown(tester.view.reset);
      Future<void> show(Season s) async {
        await tester.pumpWidget(TennisLifeApp(key: UniqueKey(), saved: s, save: (_) {}));
        await tester.tap(find.byType(NextButton));
        await tester.pump();
        expect(tester.takeException(), isNull);
        if (!en) return;
        for (final t in tester.widgetList<Text>(find.byType(Text))) {
          expect(_kana.hasMatch(t.data ?? ''), isFalse, reason: t.data);
        }
      }

      final old = Season(heroes[1]);
      Season rich() => Season(heroes[2], coach: Coach.mira)
        ..trainer = Trainer.otto
        ..elder = Legend.of(old, after: After.coach, shot: heirlooms(old).first, kin: Kin.child)
        ..results = [(-1, 2000)]
        ..money = 50000
        ..talk = null
        ..flaw = Ability.backhand
        ..exposure = 3
        ..deal = Deal(20, 3);
      final s = rich();
      await show(s);
      Future<void> press(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f, warnIfMissed: false);
        await tester.pump();
      }

      expect(find.text(tr('あと3回のうちに20位', 'No. 20 within 3 stops')), findsOneWidget);
      expect(find.text(tr('目標', 'Goal')), findsOneWidget);
      Finder key(String k) => find.byKey(ValueKey(k));
      // 装備・記録・くわしい説明も崩れない
      await press(key('tab_gear'));
      for (final g in Gear.values) {
        await press(key('gear_${g.name}'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(160, 5));
        await tester.pumpAndSettle();
      }
      final before = s.money, cost = s.gearCost(Gear.hardShoes)!;
      await press(key('gear_hardShoes'));
      await tester.pumpAndSettle();
      await press(key('gear_buy'));
      await tester.pumpAndSettle();
      expect((s.money, s.gear[Gear.hardShoes]), (before - cost, 1));
      s.money = before;
      await press(find.byType(NextButton));
      await press(key('tab_log'));
      // 家と町の入り口は無い（2027-01-01 ユーザー「いらない」）
      expect([key('log_house'), key('log_town')], everyElement(findsNothing));
      await press(find.byType(NextButton));
      for (final name in [tr('調子', 'Form'), tr('お金', 'Money')]) {
        await press(find.text(name).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(160, 5));
        await tester.pumpAndSettle();
      }
      await press(key('step0'));
      await tester.pump();
      await press(key('to_work'));
      await press(key('work_mental'));
      await tester.pumpAndSettle();
      await press(find.byType(NextButton));
      // 出る義務のある大会が、始めから見えている
      expect(find.text('${s.stops.last.title}'), findsWidgets);
      for (final k in ['with_coach', 'with_trainer']) {
        await tester.scrollUntilVisible(key(k), 200, scrollable: find.byType(Scrollable).first);
        await press(key(k));
      }
      await press(find.byType(NextButton));
      await tester.pump();
      await press(find.text(tr('練習を終える', 'Finish practice')));
      expect((s.run!.coach, s.run!.trainer), (true, true));
      expect(s.newMatch().known, isNotEmpty);
      for (final r in Rule.values) {
        await show(rich()..rules = [r]);
        expect(find.text('${r.text}'), findsOneWidget);
      }
      final top = rich()
        ..slot = calendar.length - 1
        ..results = [for (var i = 0; i < 8; i++) (i, 700)];
      await show(top);
      await press(find.byType(NextButton));
      expect(find.text('${calendar.last.$2.last.title}'), findsWidgets);
      for (final story in Story.values) {
        await show(rich()..story = story);
      }
      for (final talk in [...hearts, for (final v in visits.values) v.talk]) {
        for (final r in talk.replies) {
          final s = rich()..kid = const Child(3, true, Say('ベアトリーチェ', 'Beatrice'));
          await tester.pumpWidget(MaterialApp(home: TalkView(s..talk = talk, key: UniqueKey(), onDone: (_) {})));
          for (var i = 0; i < talk.lines.length + r.back.length; i++) {
            await tester.tapAt(const Offset(160, 60));
            await tester.pump();
            if (find.text('${r.say}').evaluate().isNotEmpty) await tester.tap(find.text('${r.say}'));
            await tester.pump();
          }
          expect(find.byType(NextButton), findsOneWidget, reason: talk.id);
          expect(tester.takeException(), isNull);
        }
      }
      // 25歳の冬の夜と、勝った瞬間の大切な人
      final near = rich()
        ..year = 7
        ..slot = calendar.length;
      await show(near);
      for (final w in heartFolk) {
        await press(find.text('${rich().nameOf(w)}'));
        expect(find.text('${visits[w]!.memo}'), findsOneWidget);
      }
      for (final w in heartFolk) {
        for (final here in const [true, false]) {
          final s = rich()
            ..love = w
            ..kid = const Child(-6, true, Say('ベアトリーチェ', 'Beatrice'));
          await tester.pumpWidget(MaterialApp(home: CheerView(cheerOf(s, const {'land': 'field', 'size': 1}, Surface.hard, here: here)!, key: UniqueKey(), onNext: () {})));
          expect(tester.takeException(), isNull);
        }
      }
      for (final slot in broadcasts.keys) {
        await show(rich()..tv = slot);
      }
      for (final k in Snap.values) {
        final e = k.index.isEven ? 2 : null;
        await show(rich()
          ..slot = calendar.length
          ..toShow = 1
          ..album = [Photo(k, 18, 3, e, const Say('ポルトソーレ大会で、ノアに負けた。帰り道のことは、よく覚えていない。', 'Lost to Noa at the Porto Sole Trophy. You barely remember the way home.'), who: k == Snap.off ? 'rest_mother1:mother:false:-1' : k == Snap.journey ? 'trainer2' : k == Snap.love || k == Snap.child ? 'aki' : null)]);
      }
      await show(rich()..slot = calendar.length);
      // 特訓で覚えた時（0）と進化した時（1・2）
      for (var stage = 0; stage < 3; stage++) {
        final l = Lesson(Practice.serve, Ability.serve, Day.plain)..art = (Shot.untouchable, stage);
        await tester.pumpWidget(MaterialApp(
            home: LessonView(l, key: UniqueKey(), venue: const {}, drill: 'serve', art: 'smash', gains: const [], valueOf: (_) => 64, filled: (_) => 40, onDone: () {})));
        await tester.pump();
        await tester.pump();
        expect(find.byType(Hissatsu), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 4));
      }
      for (final d in Day.values) {
        final l = Lesson(Practice.serve, Ability.serve, d)..learned.add(Skill.serveBold.label)
          ..raised = const [(Facet.servePace, 3), (Facet.servePlace, 0), (Facet.serveSecond, 1)];
        await tester.pumpWidget(MaterialApp(
            home: LessonView(l, key: UniqueKey(), venue: const {}, drill: 'serve', art: 'smash', gains: [Gain(Ability.serve, 4)], valueOf: (_) => 64, filled: (_) => 40, onDone: () {})));
        await tester.pump();
        await tester.pump();
        expect(find.text(tr('練習を終える', 'Finish practice')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      for (final f in First.values) {
        await show(rich()..cards = [Chapter(f.title, fill(f.text, s.run!.event.title), f.headline)]);
      }
      await show(rich()
        ..pain = Body.back
        ..comingBack = true
        ..protectedRank = 30
        ..out = 4);
      await show(rich()
        ..pain = Body.elbow
        ..painCount = 2);
    }
  });

  test('壊れた記録は始めからにする', () {
    expect(readSave(null), isNull);
    expect(readSave('{'), isNull);
    expect(readSave('{"style":"power"}'), isNull);
  });

  testWidgets('30歳からの年末に決めて、引退の場面とアルバムと記録まで進める', (tester) async {
    for (final en in [false, true]) {
      english = en;
      for (final size in const [Size(320, 568), Size(402, 874)]) {
        for (final end in End.values) {
          tester.view
            ..devicePixelRatio = 1
            ..physicalSize = size;
          Season? kept = Season(heroes.first, random: Random(1))
            ..talk = null
            ..year = 15
            ..wear = end == End.limit ? 9 : 0
            ..slot = calendar.length
            ..bestRank = 3
            ..trophies = [for (var i = 0; i < 9; i++) calendar[i].$2.last.title]
            ..timeline = [(0, const Say('プロ初勝利', 'First win as a pro')), (130, const Say('優勝', 'Title'))]
            ..history = [for (var y = 0; y < 16; y++) [18 + y, max(3, 400 - y * 40), 40, 20, y ~/ 5, 90000]]
            ..album = [for (final (i, k) in Snap.values.indexed) if (k != Snap.journey) Photo(k, 18 + i ~/ 2, i % 9, k.index.isEven ? 2 : null, const Say('あの日。', 'That day.'), base: i % 3, who: k == Snap.off ? 'back_any:mother:false:-1' : null)]
            ..sendoff = end == End.last ? 1 : 0
            ..farewell = end == End.last;
          if (end == End.last || end == End.injury) kept.ending = end;
          List<Legend>? hall;
          await tester.pumpWidget(TennisLifeApp(key: UniqueKey(), saved: kept, save: (s) => kept = s, saveHall: (h) => hall = h));
          Future<void> tap(Finder f) async {
            await tester.ensureVisible(f);
            await tester.pump();
            await tester.tap(f, warnIfMissed: false);
            await tester.pump(const Duration(seconds: 1));
            expect(tester.takeException(), isNull, reason: '$end $size');
          }

          await tap(find.byType(NextButton));
          if (kept!.ending == null) {
            expect(find.text('${Road.go.label}'), end == End.limit ? findsNothing : findsOneWidget);
            await tap(find.text('${Road.stop.label}'));
            // いちばん近い人に伝えてから、引退の場面へ
            while (kept!.talk != null) {
              final talk = kept!.talk!, say = find.text('${talk.replies.first.say}'), over = find.text(tr('話を終える', 'End the talk'));
              await tap([say, over].where((f) => f.evaluate().isNotEmpty).firstOrNull ?? find.byWidgetPredicate((w) => w is GestureDetector && w.behavior == HitTestBehavior.opaque && w.onTap != null).last);
            }
          }
          expect(kept!.ending, end);
          if (end == End.last) await tap(find.byType(SideButton));
          expect(find.text(tr('33歳、引退', 'Retired at 33')), findsOneWidget);
          for (var i = 0; i < 13; i++) {
            await tap(find.byType(NextButton));
          }
          expect(find.text(tr('一生の年表', 'Your whole story')), findsOneWidget);
          // これからのこと。終わり方ごとに、別の道と渡し方を通る
          final after = After.values[end.index], kin = [Kin.child, Kin.pupil, null, Kin.child][end.index];
          await tap(find.byType(NextButton));
          await tap(find.text('${after.label}'));
          for (var i = 0; i < 3; i++) {
            await tap(find.byType(NextButton));
          }
          // 本は、最後まで読んでも、あとに回してもよい
          expect(find.text(tr('テオ・ランベール 著', 'by Theo Lambert')), findsOneWidget);
          if (end == End.limit) {
            await tap(find.byType(SideButton));
          } else {
            await tap(find.byType(NextButton));
            while (find.text(tr('本を閉じる', 'Close the book')).evaluate().isEmpty) {
              await tap(find.byType(NextButton));
            }
            await tap(find.byType(NextButton));
          }
          await tap(find.text(kin == null ? tr('誰にも渡さない', 'Nobody') : '${kin.label}'));
          await tap(find.byType(NextButton));
          await tap(find.byType(NextButton));
          expect(kept, isNull);
          expect((hall!.single.after, hall!.single.kin), (after, kin));
          // 次の人生は、その続きから始まる
          expect(find.text(tr('別の人', 'Someone new')), kin == null ? findsNothing : findsOneWidget);
          await tap(find.byType(NextButton));
          expect(kept!.generation, kin == null ? 1 : 2);
          await tester.pumpWidget(TennisLifeApp(key: UniqueKey(), saved: kept, save: (_) {}, hall: hall!));
          await tap(find.text(tr('殿堂', 'Hall of fame')));
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('${hall!.single.me.full}'), findsOneWidget);
          final read = find.text(english ? 'Read "The Traveler"' : '「旅する人」を読む');
          await tap(read);
          await tester.pump(const Duration(seconds: 1));
          await tap(find.text(tr('棚に戻す', 'Back to the shelf')));
          await tester.pump(const Duration(seconds: 1));
          expect(read, findsOneWidget);
          expect(find.text(tr('殿堂', 'Hall of fame')), findsOneWidget);
        }
      }
    }
    english = false;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
  });
}
