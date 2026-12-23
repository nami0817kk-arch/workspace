import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';
import 'package:tennis_life/match_screen.dart';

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
    await tester.tap(f);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    if (!en) return;
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      expect(_kana.hasMatch(t.data ?? ''), isFalse, reason: t.data);
    }
  }

  Finder t(String ja, String e) => find.text(tr(ja, e));
  await tap(t('1年を始める', 'Start the year'));
  var matches = 0;
  for (var i = 0; i < 400 && !kept!.finished; i++) {
    final s = kept!;
    if (find.byType(MatchScreen).evaluate().isNotEmpty) {
      final back = t('大会へ戻る', 'Back to the event'), go = t('続ける', 'Continue');
      final skip = t('勝負どころまで進める', 'Skip to the next big point');
      final over = t('勝負どころ', 'Big points').evaluate().isNotEmpty;
      final next = over ? back : [go, skip].where((f) => f.evaluate().isNotEmpty).firstOrNull ?? find.byType(InkWell).first;
      if (next == back) {
        matches++;
        expect(s.run!.played, isNotEmpty);
      }
      await tap(next);
    } else if (s.run != null) {
      await tap(s.run!.over
          ? s.slot + 1 < calendar.length
              ? t('次の月へ', 'Next month')
              : t('1年の終わりへ', 'End of the year')
          : matches < 3
              ? t('試合をする', 'Play the match')
              : t('この試合は結果だけ見る', 'Just show the result'));
    } else if (s.injured) {
      await tap(t('休んで治す', 'Rest and recover'));
    } else {
      await tap(find.text('${Practice.values[s.slot % Practice.values.length].label}'));
      await tap(s.slot == 4
          ? t('大会に出ず、練習相手の仕事', 'Skip events, work as a hitting partner')
          : find.textContaining(tr('近い', 'near')));
      await tap(t('この予定で進む', 'Go with this plan'));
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
    expect(find.textContaining('3月'), findsOneWidget);
  });

  test('壊れた記録は始めからにする', () {
    expect(readSave(null), isNull);
    expect(readSave('{'), isNull);
    expect(readSave('{"style":"power"}'), isNull);
  });
}
