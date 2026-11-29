import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'career_test.dart' show autoplay;

void main() {
  test('24回の平均：15年のお金は1億前後、世界王者は一代に1〜2人ほど、初戴冠は10年前後', () {
    final money = <int>[], men = <int>[], first = <int>[];
    var japan5 = 0;
    for (var seed = 1; seed <= 24; seed++) {
      final g = Game.newGame(seed, bg: Background.values[seed % 4]);
      int? fw;
      for (var y = 1; y <= 15; y++) {
        autoplay(g, 52);
        if (y == 5 && g.history.any((h) => h.title?.tier == Tier.japan && h.result == 1)) japan5++;
        fw ??= g.history.where((h) => h.title?.tier == Tier.world && h.result == 1).map((h) => h.week ~/ 52 + 1).firstOrNull;
      }
      money.add(g.gym.money - g.gym.debt);
      men.add(g.history.where((h) => h.title?.tier == Tier.world && h.result == 1).map((h) => h.fighterId).toSet().length);
      if (fw != null) first.add(fw);
    }
    money.sort();
    first.sort();
    // ignore: avoid_print
    print('money med ${money[12] ~/ 1000000}M  p25 ${money[6] ~/ 1000000}M p75 ${money[18] ~/ 1000000}M max ${money.last ~/ 1000000}M | world men avg ${(men.reduce((a, b) => a + b) / 24).toStringAsFixed(1)} none ${men.where((m) => m == 0).length}/24 | first med ${first.isEmpty ? '-' : first[first.length ~/ 2]} | japan5 $japan5/24');
    expect(money[12], inInclusiveRange(30000000, 200000000)); // 0.24.0：序盤が減らなくなり（チケット・始め400万円）、王座も早まった
    expect(men.reduce((a, b) => a + b) / 24, inInclusiveRange(0.8, 3.0));
    expect(first[first.length ~/ 2], inInclusiveRange(7, 14));
    expect(japan5, greaterThanOrEqualTo(14));
  });
}
