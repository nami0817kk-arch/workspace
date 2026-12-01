import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:boxing_boss/ui/bout_screen.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('途中から入った試合の合間に、様子・採点の見立て・かける言葉が出て、次のラウンドへ進める', (tester) async {
    Lang.ja = true;
    tester.view.physicalSize = const Size(400 * 3, 860 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ctl = GameController(Game.newGame(1));
    final g = ctl.game;
    final f = g.fighters.first;
    final o = Offer(fighterId: f.id, opp: Npc.make(Rng(3), 900, f.cls, 'jp', f.overall), rounds: 6, purse: 100000, week: g.week, expires: g.week, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body);
    g.fixtures.add(o);
    final b = g.makeBout(o, coachAbsent: true);
    while (!b.betweenRounds) {
      b.step();
    }
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: BoutScreen(ctl: ctl, offer: o, existing: b)));
    await tester.pump();
    expect(find.textContaining('見立て'), findsOneWidget);
    expect(find.textContaining('の数字（当たり／手数）'), findsOneWidget); // 前のラウンドの数字
    expect(find.textContaining('離れながらジャブ'), findsOneWidget); // 戦い方10
    await tester.scrollUntilVisible(find.text('前に出る'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('前に出る'), findsOneWidget); // 作戦の4つの軸
    await tester.scrollUntilVisible(find.text('叱る'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('叱る'), findsOneWidget);
    await tester.tap(find.text('叱る'));
    await tester.pump();
    await tester.tap(find.text('第2ラウンドへ'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(b.calls.any((c) => c.text.contains('会長「')), isTrue);
    expect(b.round, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('計量→相手の情報→作戦→ゴングで試合が始まり、最後まで進むと結果が出る', (tester) async {
    Lang.ja = true;
    tester.view.physicalSize = const Size(400 * 3, 860 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ctl = GameController(Game.newGame(2));
    final g = ctl.game;
    final f = g.fighters.first;
    final o = Offer(fighterId: f.id, opp: Npc.make(Rng(4), 901, f.cls, 'jp', f.overall - 3), rounds: 4, purse: 100000, week: g.week, expires: g.week, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body);
    g.fixtures.add(o);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: BoutScreen(ctl: ctl, offer: o)));
    expect(find.text('計量'), findsOneWidget);
    await tester.tap(find.text('次へ'));
    await tester.pump();
    expect(find.text('相手のこと'), findsOneWidget);
    await tester.tap(find.text('作戦を決める'));
    await tester.pump();
    await tester.tap(find.text('ゴング'));
    await tester.pump();
    // 合間は次のラウンドへ、終わるまで進める
    for (var i = 0; i < 400 && find.text('ジムへ戻る').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 600));
      // 山場：一時止まったら最初の選択肢を選ぶ
      final dlg = find.byType(AlertDialog);
      if (dlg.evaluate().isNotEmpty) {
        await tester.tap(find.descendant(of: dlg, matching: find.byType(OutlinedButton)).first);
        await tester.pump();
      }
      final next = find.textContaining('ラウンドへ');
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next.first);
        await tester.pump();
      }
    }
    expect(find.text('ジムへ戻る'), findsOneWidget);
    expect(g.history, isNotEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}

