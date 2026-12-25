import 'dart:math';

import 'package:baseball_manager/game/game.dart';
import 'package:baseball_manager/game/life.dart';
import 'package:baseball_manager/game/player.dart';
import 'package:baseball_manager/ui/app.dart';
import 'package:baseball_manager/ui/controller.dart';
import 'package:baseball_manager/ui/guide_dialog.dart';
import 'package:baseball_manager/ui/hints.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<GameController> _open(WidgetTester t,
    {Size size = const Size(900, 3000),
    double text = 1,
    Map<String, Object> saved = const {}}) async {
  SharedPreferences.setMockInitialValues(saved);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final c = GameController(rng: Random(1), firstSteps: true);
  await c.loadSaved();
  await t.pumpWidget(BaseballManagerApp(controller: c));
  await t.pumpAndSettle();
  return c;
}

/// 出来事・山場を片づけて、次の行動の前まで。
void _clear(GameController c) {
  for (var i = 0; i < 20 && c.game!.phase == Phase.event; i++) {
    if (c.game!.pendingClutch != null) {
      c.playClutch(0);
      c.closeClutch();
    } else {
      c.chooseEvent(0);
    }
  }
  c.closeSummer();
  while (c.pending.isNotEmpty) {
    c.dismissMilestone();
  }
}

void main() {
  testWidgets('公園の場面から始まり、選ぶと初練習の一言が出る。ガイドは勝手に出ない', (t) async {
    final c = await _open(t);
    c.newGame('テスト', Role.batter);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guide-dialog')), findsNothing);
    expect(c.game!.pendingEvent!.id, 'kid-first-play');
    expect(c.hint, isNull);
    await t.tap(find.byKey(const Key('event-0')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('hint-train')), findsOneWidget);
    // 閉じなくても次の行動で消え、同じ一言は二度と出ない
    c.act(Plan.train);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('hint-train')), findsNothing);
  });

  testWidgets('一言は、はじめての場面で1度ずつ。山場の一言は、山場の画面に出る', (t) async {
    final c = await _open(t);
    c.newGame('テスト', Role.batter);
    final seen = <Hint>[];
    void look() {
      if (c.hint != null && (seen.isEmpty || seen.last != c.hint)) {
        seen.add(c.hint!);
      }
    }

    c.addListener(look);
    for (var i = 0; i < 30; i++) {
      while (c.game!.phase == Phase.event && c.game!.pendingClutch == null) {
        c.chooseEvent(0);
      }
      if (c.game!.pendingClutch != null && c.hint == Hint.clutch) {
        await t.pumpAndSettle();
        expect(find.byKey(const Key('hint-clutch')), findsOneWidget);
      }
      _clear(c);
      c.act(i.isEven ? Plan.special : Plan.study);
    }
    expect(seen.toSet().length, seen.length, reason: '同じ一言が2回出た: $seen');
    expect(seen, containsAll(Hint.values));
    // 次に開いても、次の選手でも出ない
    _clear(c);
    final c2 = GameController(rng: Random(2), firstSteps: true);
    await c2.loadSaved();
    c2.newGame('二人目', Role.pitcher);
    c2.chooseEvent(0);
    expect(c2.hint, isNull);
    await t.pumpAndSettle();
  });

  testWidgets('前の版でガイドを見た人には、新しい山場の一言だけ', (t) async {
    final c = await _open(t, saved: {guideKey: true});
    c.newGame('テスト', Role.batter);
    c.chooseEvent(0);
    expect(c.hint, isNull);
    c.act(Plan.train);
    while (c.game!.pendingClutch == null) {
      c.game!.phase == Phase.event ? c.chooseEvent(0) : c.act(Plan.train);
    }
    expect(c.hint, Hint.clutch);
  });

  testWidgets('高校1年の春から: 札を選ぶと3つの質問が出て、高校から始まる', (t) async {
    final c = await _open(t);
    expect(find.text('中学では?'), findsNothing); // 最初は6歳が選ばれている
    await t.tap(find.byKey(const Key('start-high')));
    await t.pumpAndSettle();
    for (final k in ['swing', 'star', 'newClub']) {
      await t.tap(find.byKey(Key('start-$k')));
      await t.pumpAndSettle();
    }
    await t.tap(find.byKey(const Key('start')));
    await t.pumpAndSettle();
    final g = c.game!;
    expect((g.player.age, g.fromHigh), (16, true));
    expect(c.recent.first, contains('素振りに夢中'));
    expect(c.pending, isEmpty, reason: '遊んでいない年の祝いは出さない');
    expect(find.byKey(const Key('hint-train')), findsOneWidget);
    expect(find.byKey(const Key('school-card')), findsNothing);
    // 行動が、ポジション決めより上にある
    expect(t.getTopLeft(find.byKey(const Key('act-train'))).dy,
        lessThan(t.getTopLeft(find.byKey(const Key('position-card'))).dy));
  });

  testWidgets('狭い画面・大きい文字でも、始まりの画面と一言が溢れない', (t) async {
    final c = await _open(t, size: const Size(320, 700), text: 1.6);
    await t.scrollUntilVisible(find.byKey(const Key('start-high')), 200,
        scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(const Key('start-high')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('start-high')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const Key('start')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final h in Hint.values) {
      c.hint = h;
      c.setFocus(Ability.contact); // 描き直す
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: h.name);
    }
  });

  testWidgets('6ページのガイドは設定から読める。狭い画面でも溢れない', (t) async {
    await _open(t, size: const Size(320, 700), text: 1.6);
    await t.tap(find.byKey(const Key('settings-open')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('guide-open')), 200,
        scrollable: find.byType(Scrollable).last);
    await t.ensureVisible(find.byKey(const Key('guide-open')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('guide-open')));
    await t.pumpAndSettle();
    for (var i = 0; i < guidePages.length; i++) {
      expect(find.text(guidePages[i].title), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'ページ$i');
      await t.tap(find.byKey(const Key('guide-next')));
      await t.pumpAndSettle();
    }
    expect(find.byKey(const Key('guide-dialog')), findsNothing);
  });
}
