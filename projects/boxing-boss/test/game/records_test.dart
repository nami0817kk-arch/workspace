import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('名前のある選手の戦績：王者は0〜2敗、強い選手ほど負けが少ない', () {
    for (var seed = 1; seed <= 10; seed++) {
      final g = Game.newGame(seed);
      for (var cls = 0; cls < 17; cls += 4) {
        final w = g.worldOf(cls);
        for (final b in Belt.all) {
          final n = g.npcById(cls, w.champs[b] ?? 0)!;
          expect(n.losses, lessThanOrEqualTo(2), reason: '${b.key} ${n.record}');
          expect(n.wins, greaterThanOrEqualTo(7));
        }
        for (final t in Tier.values) {
          for (final n in w.ranked[t]!) {
            if (n.rating >= tierTop(t) + 0.3) expect(n.losses, lessThanOrEqualTo(2)); // ランキングに混じる王者級
            expect(n.kos, lessThanOrEqualTo(n.wins));
          }
        }
      }
    }
  });

  test('名前のある選手の戦績は、年に2〜3試合ずつ増えていく', () {
    final g = Game.newGame(4);
    final w = g.worldOf(g.fighters.first.cls);
    int total() => w.ranked.values.expand((l) => l).fold(0, (a, n) => a + n.wins + n.losses);
    final before = total(), people = w.ranked.values.expand((l) => l).length;
    for (var i = 0; i < 52; i++) {
      g.nextWeek();
    }
    final perYear = (total() - before) / people;
    expect(perYear, inInclusiveRange(1.5, 4.0));
  });

  test('月謝と設備の値段は現実に近い', () {
    expect(Layer.diet.fee * 52 / 12, closeTo(13000, 500)); // 一般 月1.3万円
    expect(Layer.kids.fee * 52 / 12, closeTo(8000, 500));
    expect(facilityCost(Facility.ring, 0), 500000);
    expect(facilityCost(Facility.sauna, 2), 6000000);
    final g = Game.newGame(1);
    expect(g.gym.feeIncome, greaterThan(g.gym.upkeep)); // 継いだジムでも月謝で家賃と維持はまかなえる
  });
}
