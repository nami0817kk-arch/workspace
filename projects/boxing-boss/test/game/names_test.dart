import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/names.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:flutter_test/flutter_test.dart';

// 2026-12-02「苗字の重複がよく起こる」：ジムの中（選手・入門希望・候補・トレーナー）で苗字が重ならない
void main() {
  test('苗字の候補は重なりがなく、200以上ある', () {
    expect(familyNames.length, greaterThanOrEqualTo(200));
    expect(familyNames.map((n) => n[0]).toSet().length, familyNames.length);
  });

  test('避ける苗字を渡すと引き直す', () {
    final avoid = {for (final n in familyNames.take(familyNames.length ~/ 2)) n[0]};
    for (var s = 1; s < 30; s++) {
      expect(PersonName.random(Rng(s), avoid: avoid).familyJa, isNot(isIn(avoid)));
    }
  });

  test('始めの選手と、続けて見つけた候補は苗字が重ならない', () {
    for (var seed = 1; seed <= 20; seed++) {
      final g = Game.newGame(seed);
      g.gym.money = 100000000;
      for (var i = 0; i < 6; i++) {
        g.scoutState.visits = 3;
        g.visitPlace(Place.values[i % 4]);
      }
      final fams = [
        for (final f in g.fighters) f.name.familyJa,
        for (final t in g.gym.trainers) t.name.familyJa,
        for (final p in g.prospects) p.fighter.name.familyJa,
        for (final c in g.scoutState.candidates) c.f.name.familyJa,
      ];
      expect(fams.toSet().length, fams.length, reason: 'seed $seed: $fams');
      final ts = g.trainerCandidates();
      for (final t in ts) {
        expect(t.name.familyJa, isNot(isIn(fams)));
      }
    }
  });

}
