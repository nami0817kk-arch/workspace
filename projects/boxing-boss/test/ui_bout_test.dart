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
    expect(find.text('叱る'), findsOneWidget);
    await tester.tap(find.text('叱る'));
    await tester.pump();
    await tester.tap(find.text('第2ラウンドへ'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(b.calls.any((c) => c.text.contains('会長「')), isTrue);
    expect(b.round, 2);
    await tester.pumpWidget(const SizedBox());
  });
}
