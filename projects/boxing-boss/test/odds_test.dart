import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/odds.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/ui/odds_ui.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('画面に出す確率は、実際の紹介と合っている', () {
    final g = Game.newGame(7);
    const n = 20000;
    final style = <Object, int>{}, trait = <Object, int>{}, growth = <Object, int>{}, cls = <int, int>{}, age = <int, int>{};
    var south = 0;
    for (var i = 0; i < n; i++) {
      final c = g.mentorReferral()!;
      final f = c.f;
      style[f.natStyle] = (style[f.natStyle] ?? 0) + 1;
      cls[f.cls] = (cls[f.cls] ?? 0) + 1;
      growth[f.growth] = (growth[f.growth] ?? 0) + 1;
      age[f.age] = (age[f.age] ?? 0) + 1;
      for (final t in f.traits) {
        trait[t] = (trait[t] ?? 0) + 1;
      }
      if (f.stance.index != 0) south++;
      g.dropCandidate(c);
      g.sc.met.clear();
    }
    void near(int? count, double p, String what) => expect((count ?? 0) / n, closeTo(p, 0.012), reason: what);
    MentorOdds.styles().forEach((k, v) => near(style[k], v, k.ja));
    MentorOdds.traits().forEach((k, v) => near(trait[k], v, k.ja));
    MentorOdds.growth.forEach((k, v) => near(growth[k], v, k.ja));
    final c = MentorOdds.classes();
    for (var i = 0; i < c.length; i++) {
      near(cls[i], c[i], '階級$i');
    }
    for (var a = MentorOdds.ageFrom; a <= MentorOdds.ageTo; a++) {
      near(age[a], 1 / 6, '$a歳');
    }
    expect(age.keys.every((a) => a >= MentorOdds.ageFrom && a <= MentorOdds.ageTo), isTrue);
    near(south, MentorOdds.southpaw, '左構え');
  });

  test('合計', () {
    double sum(Iterable<double> v) => v.fold(0, (a, b) => a + b);
    expect(sum(MentorOdds.styles().values), closeTo(1, 1e-9));
    expect(sum(MentorOdds.classes()), closeTo(1, 1e-6));
    expect(sum(MentorOdds.traits().values), closeTo(1.35, 1e-9));
    expect(sum(MentorOdds.growth.values), closeTo(1, 1e-9));
  });

  testWidgets('確率のシートが小さい画面でも開ける', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: const Scaffold(body: OddsButton())));
    await tester.tap(find.byKey(const ValueKey('mentor-odds')));
    await tester.pumpAndSettle();
    expect(find.textContaining('★5'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
