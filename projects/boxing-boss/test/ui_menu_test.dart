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
    await tester.tap(find.text('練習'));
    await tester.pumpAndSettle();
    final day = find.text('月');
    await tester.tap(day);
    await tester.pumpAndSettle();
    expect(find.text('月曜の練習'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('ジャブ強化'), 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ジャブ強化'));
    await tester.pumpAndSettle();
    expect(f.menu.first, Train.dJab);
    expect(f.plan, TrainPlan.manual);
    // 方針を選ぶと献立が組み直される
    // 上に残るタブの見出しに隠れないよう、画面の中ほどへ寄せてから押す
    await Scrollable.ensureVisible(tester.element(find.text('攻め中心')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('攻め中心'));
    await tester.pumpAndSettle();
    expect(f.plan, TrainPlan.attack);
    expect(find.text('攻め中心'), findsOneWidget); // 練習のタブのまま
  });
}
