import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/scout_screen.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 375幅（iPhone の小さい画面）でスカウトの画面・口説くシートがはみ出さないか（日本語・英語）
Future<List<String>> run(WidgetTester tester, bool ja, Place p, {bool pitch = false}) async {
  Lang.ja = ja;
  tester.view.physicalSize = const Size(375 * 3, 812 * 3);
  tester.view.devicePixelRatio = 3;
  final errs = <String>[];
  final old = FlutterError.onError;
  FlutterError.onError = (d) => errs.add(d.exceptionAsString().split('\n').first);
  final g = Game.newGame(3);
  g.gym.reputation = 100;
  g.gym.money = 100000000;
  g.sc.visits = 9;
  g.sc.visitWeek = g.week;
  g.visitPlace(p);
  g.mentorReferral();
  final ctl = GameController(g);
  await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: ScoutScreen(ctl: ctl)));
  await tester.pump();
  if (pitch) {
    final b = find.text(ja ? '口説く' : 'Pitch him');
    await tester.ensureVisible(b.first);
    await tester.pumpAndSettle();
    await tester.tap(b.first);
    await tester.pumpAndSettle();
    // 台詞を選ぶと見通しの文が出る（長い英語でもはみ出さない）
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.textContaining('「')).first);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.textContaining(ja ? '入' : 'sign')), findsWidgets);
  }
  FlutterError.onError = old;
  tester.view.reset();
  Lang.ja = true;
  return errs;
}

void main() {
  for (final ja in [true, false]) {
    for (final p in [Place.school, Place.college, Place.stalled, Place.forces, Place.abroad]) {
      testWidgets('375幅 スカウト ${ja ? 'ja' : 'en'} ${p.name}', (tester) async {
        expect(await run(tester, ja, p), isEmpty);
      });
    }
    for (final p in [Place.school, Place.stalled]) {
      testWidgets('375幅 口説く ${ja ? 'ja' : 'en'} ${p.name}', (tester) async {
        expect(await run(tester, ja, p, pitch: true), isEmpty);
      });
    }
  }
}
