import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/fighter_screen.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('献立の1日を押すと練習の一覧が開き、選ぶと変わる', (tester) async {
    Lang.ja = true;
    tester.view.physicalSize = const Size(400 * 3, 860 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ctl = GameController(Game.newGame(1));
    final f = ctl.game.fighters.first;
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: FighterScreen(ctl: ctl, id: f.id)));
    final day = find.text('月');
    await tester.scrollUntilVisible(day, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(day);
    await tester.pumpAndSettle();
    expect(find.text('月曜の練習'), findsOneWidget);
    await tester.ensureVisible(find.text('ビデオ研究'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ビデオ研究'));
    await tester.pumpAndSettle();
    expect(f.menu.first, Train.video);
  });
}
