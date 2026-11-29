import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('★の出やすさは行き先で違い、だいたい表どおり。見に行った子は図鑑に載る', () {
    Map<int, int> count(Place p) {
      final out = <int, int>{};
      for (var seed = 1; seed <= 60; seed++) {
        final g = Game.newGame(seed);
        g.gym.reputation = 60;
        g.gym.money = 50000000;
        for (var i = 0; i < 4; i++) {
          g.scoutState.visits = 2;
          for (final c in g.visitPlace(p)) {
            out[c.f.stars] = (out[c.f.stars] ?? 0) + 1;
          }
        }
        if (seed == 1) expect(g.scoutState.met, isNotEmpty);
      }
      return out;
    }

    final school = count(Place.school), abroad = count(Place.abroad);
    double rate(Map<int, int> m, int s) => (m[s] ?? 0) / m.values.reduce((a, b) => a + b);
    expect(rate(abroad, 5), greaterThan(rate(school, 5)));
    expect(rate(abroad, 5), inInclusiveRange(0.04, 0.25));
    expect(rate(school, 1) + rate(school, 2), greaterThan(0.45));
  });
}
