import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/national.dart';
import 'package:soccer_career/ui/fixture_banner.dart';

void main() {
  testWidgets('iPad の幅でも、クラブ名が真ん中の生成りに乗らない', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1032, 400);
    addTearDown(tester.view.reset);
    final home = National.homeFor('albion');
    final away = National.homeFor('iberia');
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 680,
            child: FixtureBanner(
              club: home,
              opponent: away,
              home: true,
              centre: const Text('1 - 1'),
            ),
          ),
        ),
      ),
    );
    final box = tester.getRect(find.byType(FixtureBanner));
    // 帯は左右 0.35 ずつ（斜めの端は上下に 12）。白い字はその内側に置く。
    expect(
      tester.getRect(find.text(home.name)).right,
      lessThan(box.left + box.width * 0.35 - 12),
    );
    expect(
      tester.getRect(find.text(away.name)).left,
      greaterThan(box.right - box.width * 0.35 + 12),
    );
  });
}
