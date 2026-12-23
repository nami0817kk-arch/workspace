import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';
import 'package:tennis_life/match_screen.dart';
import 'package:tennis_life/ui.dart';

final _kana = RegExp('[ぁ-んァ-ヶ一-龠（）「」：・、。]');

/// 1年を始めから終わりまで遊び、どの画面でもはみ出しと例外が無いことを見る。
Future<void> playYear(WidgetTester tester, {required bool en, required Size size}) async {
  english = en;
  addTearDown(() => english = false);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  Season? kept;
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
  await tap(t('コーチを選ぶ', 'Choose a coach'));
  await tap(find.byType(NextButton));
  await tap(t('1年を始める', 'Start the year'));
  var matches = 0;
  for (var i = 0; i < 600 && !(kept!.finished && kept!.cards.isEmpty); i++) {
    final s = kept!;
    if (find.byType(MatchScreen).evaluate().isNotEmpty) {
      final back = t('大会へ戻る', 'Back to the event'), go = t('続ける', 'Continue');
      final skip = t('勝負どころまで進める', 'Skip to the next big point');
      final rally = t('結果へ', 'Skip to the result');
      final over = t('勝負どころ', 'Big points').evaluate().isNotEmpty;
      final next = over ? back : [go, rally, skip].where((f) => f.evaluate().isNotEmpty).firstOrNull ?? find.byType(InkWell).first;
      if (next == back) {
        matches++;
        expect(s.run!.played, isNotEmpty);
      }
      await tap(next);
    } else if (s.cards.isNotEmpty) {
      await tap(t('年表に刻む', 'Add it to your story'));
    } else if (s.run != null) {
      await tap(s.run!.over
          ? s.slot + 1 < calendar.length
              ? t('次の月へ', 'Next month')
              : t('1年の終わりへ', 'End of the year')
          : matches < 3
              ? t('試合をする', 'Play the match')
              : t('この試合は結果だけ見る', 'Just show the result'));
    } else if (s.story != null) {
      await tap(find.text('${s.slot.isEven ? s.story!.yes : s.story!.no}'));
    } else if (s.out > 0) {
      await tap(t('休んで治す', 'Rest and recover'));
    } else if (s.needsCare) {
      await tap(find.text('${Care.values[s.slot % 3].label}'));
    } else {
      final p = Practice.values[(s.slot * 2) % Practice.values.length];
      await tap(find.text('${p == Practice.flaw && s.flaw == null ? Practice.running.label : p.label}'));
      if (s.slot == 1) await tap(find.textContaining('${Effort.hard.label}\n'));
      await tap(find.byType(NextButton));
      await tap(s.slot == 4 && p != Practice.prepare
          ? t('大会に出ず、練習相手の仕事', 'Skip events, work as a hitting partner')
          : s.canPay(s.stops.first)
              ? find.text('${s.stops.first.title}')
              : t('大会に出ず、練習相手の仕事', 'Skip events, work as a hitting partner'));
      await tap(find.byType(NextButton));
    }
  }
  expect(kept!.finished, isTrue);
  expect(matches, greaterThan(0));
  await tap(t('もう一度、1年目から', 'Play the year again'));
  expect(kept, isNull);
  expect(t('あなたの型', 'Your style'), findsOneWidget);
  await tester.pumpWidget(const SizedBox());
}

void main() {
  for (final en in [false, true]) {
    for (final size in const [Size(320, 568), Size(402, 874), Size(1032, 1376)]) {
      testWidgets('1年を最後まで遊べる（${en ? '英語' : '日本語'} ${size.width.toInt()}）', (t) => playYear(t, en: en, size: size));
    }
  }

  testWidgets('記録があれば続きから始まる', (tester) async {
    final s = Season(heroes[1])..plan(Practice.serve, null);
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
    expect(find.text('あなたの型'), findsOneWidget);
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

      Season rich() => Season(heroes[2], coach: Coach.mira)
        ..results = [(-1, 2000)]
        ..money = 50000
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

      await press(find.text('${Practice.prepare.label}'));
      await press(find.byType(NextButton));
      await press(find.text('${s.stops.last.title}'));
      await press(find.text(tr('トレーナーを連れて行く', 'Bring the trainer')));
      await press(find.text(tr('${Coach.mira.label}を連れて行く', 'Bring ${Coach.mira.label}')));
      await press(find.byType(NextButton));
      expect((s.run!.coach, s.run!.trainer), (true, true));
      expect(s.newMatch().known, isNotEmpty);
      for (final story in Story.values) {
        await show(rich()..story = story);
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
}
