import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/ringsense.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('素質は0〜3つで、反対のもの（鉄のあごとガラスのあご）は一緒に持たない', () {
    var total = 0;
    for (var i = 1; i <= 500; i++) {
      final l = rollRingTraits(Rng((i * 2654435761).toUnsigned(31))..next());
      expect(l.length, lessThanOrEqualTo(3));
      expect(l.contains(RingTrait.ironChin) && l.contains(RingTrait.glassChin), isFalse);
      expect(l.contains(RingTrait.fastStart) && l.contains(RingTrait.slowStart), isFalse);
      total += l.length;
    }
    expect(total / 500, inInclusiveRange(0.9, 1.6));
  });

  test('試合の場面が来ると、トレーナーが素質に気づく。逆転勝ちで「逆境で燃える」が付くことがある', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    f.setRing([RingTrait.ironChin]);
    var seen = false;
    for (var i = 0; i < 20 && !seen; i++) {
      g.ringAfterFight(f, RingSeen(tookPower: 8, downs: 0, won: true, ko: false, rounds: 8, cut: 0, lowHp: false, big: false, landedMore: true), (a, b, {bool good = false, bool bad = false}) {});
      seen = f.ringKnown.contains(RingTrait.ironChin);
    }
    expect(seen, isTrue);
    var got = false;
    for (var i = 0; i < 40 && !got; i++) {
      g.ringAfterFight(f, RingSeen(tookPower: 3, downs: 1, won: true, ko: false, rounds: 6, cut: 0, lowHp: true, big: false, landedMore: false), (a, b, {bool good = false, bool bad = false}) {});
      got = f.hasRing(RingTrait.adversity);
    }
    expect(got, isTrue);
    expect(Fighter.fromJson(f.toJson()).hasRing(RingTrait.adversity), isTrue);
  });

  test('名前のある選手の素質は種で決まり、体を作ると試合にも効く', () {
    final g = Game.newGame(4);
    final n = g.worldOf(g.fighters.first.cls).ranked.values.first.first;
    expect(n.toFighter().ring, npcRingTraits(n.seed));
  });
}
