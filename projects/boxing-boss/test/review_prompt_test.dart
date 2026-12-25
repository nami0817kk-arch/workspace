import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gymbook.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:boxing_boss/store/review_prompt.dart';
import 'package:boxing_boss/ui/bout_screen.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('10勝未満では頼まず、10勝以上で1度だけ頼む（起動し直しても）', () async {
    final p = await SharedPreferences.getInstance();
    var asked = 0;
    Future<void> req() async => asked++;
    final r = ReviewPrompt(p, request: req);
    await r.afterWin(9);
    expect(asked, 0);
    await r.afterWin(12);
    expect(asked, 1);
    await r.afterWin(13);
    await ReviewPrompt(p, request: req).afterWin(14);
    expect(asked, 1);
  });

  test('頼めなくても例外を出さない', () async {
    await ReviewPrompt(await SharedPreferences.getInstance(), request: () async => throw StateError('x')).afterWin(10);
  });

  // 結果だけを選んだ試合：勝ったときだけ、結果を閉じたあとに頼む。負け・見方を選ばず閉じたときは頼まない
  for (final (name, diff, win) in [('勝ち', -8.0, true), ('負け', 8.0, false)]) {
    testWidgets('$nameの結果を閉じたあと', (t) async {
      Lang.ja = true;
      t.view.physicalSize = const Size(400 * 3, 860 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      var asked = 0;
      final ctl = GameController(Game.newGame(2));
      ctl.review = ReviewPrompt(await SharedPreferences.getInstance(), request: () async => asked++);
      final g = ctl.game;
      final f = g.fighters.first;
      g.x['tot'] = {'w': 20, 't': 0};
      final o = Offer(fighterId: f.id, opp: Npc.make(Rng(4), 901, f.cls, 'jp', f.overall + diff), rounds: 4, purse: 100000, week: g.week, expires: g.week, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body);
      g.fixtures.add(o);
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => openBout(c, ctl, o), child: const Text('試合へ')))),
      ));

      // 見方を選ばずに閉じる
      await t.tap(find.text('試合へ'));
      await t.pumpAndSettle();
      Navigator.of(t.element(find.text('結果だけ'))).pop();
      await t.pumpAndSettle();
      expect(asked, 0);

      await t.tap(find.text('試合へ'));
      await t.pumpAndSettle();
      await t.tap(find.text('結果だけ'));
      await t.pumpAndSettle();
      while (find.text('結果を待つ').evaluate().isNotEmpty) {
        await t.tap(find.text('結果を待つ'));
        await t.pumpAndSettle();
      }
      expect(g.totalWins, win ? 21 : 20);
      expect(asked, 0, reason: '結果を見ている間は頼まない');
      await t.tap(find.text('閉じる').last);
      await t.pumpAndSettle();
      expect(asked, win ? 1 : 0);
    });
  }
}
