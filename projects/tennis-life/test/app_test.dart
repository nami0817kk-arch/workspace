import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';

/// 始めから終わりまで1試合を遊び、どの画面でもはみ出しと例外が無いことを見る。
Future<void> playThrough(WidgetTester tester, {required bool en, required Size size}) async {
  english = en;
  addTearDown(() => english = false);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const TennisLifeApp());
  final start = find.byType(FilledButton);
  await tester.scrollUntilVisible(start, 200);
  await tester.ensureVisible(start);
  await tester.pump();
  await tester.tap(start);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));

  final again = find.text(tr('勝負どころ', 'Big points'));
  final go = find.text(tr('続ける', 'Continue'));
  final skip = find.text(tr('勝負どころまで進める', 'Skip to the next big point'));
  var choices = 0;
  for (var i = 0; i < 40 && again.evaluate().isEmpty; i++) {
    final next = go.evaluate().isNotEmpty
        ? go
        : skip.evaluate().isNotEmpty
            ? skip
            : find.byType(InkWell).first;
    if (next != go && next != skip) choices++;
    await tester.ensureVisible(next);
    await tester.pump();
    await tester.tap(next);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }
  expect(again, findsOneWidget);
  expect(choices, inInclusiveRange(3, 5));
  if (en) {
    final kana = RegExp('[ぁ-んァ-ヶ一-龠（）「」：・]');
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      expect(kana.hasMatch(t.data ?? ''), isFalse, reason: t.data);
    }
  }
  await tester.pumpWidget(const SizedBox());
}

void main() {
  for (final en in [false, true]) {
    for (final size in const [Size(320, 568), Size(402, 874), Size(1032, 1376)]) {
      testWidgets('1試合を最後まで遊べる（${en ? '英語' : '日本語'} ${size.width.toInt()}）', (t) => playThrough(t, en: en, size: size));
    }
  }
}
