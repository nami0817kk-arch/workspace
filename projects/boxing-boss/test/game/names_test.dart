import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/names.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/naming.dart';
import 'package:flutter_test/flutter_test.dart';

import 'career_test.dart' show autoplay;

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
      expect(dupes(g), 0, reason: 'seed $seed');
      final ts = g.trainerCandidates();
      for (final t in ts) {
        expect(t.name.familyJa, isNot(isIn(fams)));
      }
    }
  });


  test('何年遊んでも、ジムの人・宿敵のジムと、同じ階級の選手の苗字はほとんど重ならない', () {
    var total = 0, people = 0;
    for (var seed = 1; seed <= 4; seed++) {
      final g = Game.newGame(seed);
      autoplay(g, 52 * 8);
      final d = dupes(g);
      final n = g.npcGroups().length + g.fighters.length + g.rivalNames.length;
      final cls = g.npcGroups().values.map((e) => e.first.cls).toSet().length;
      // ignore: avoid_print
      print('seed $seed: 人数 $n 階級 $cls 重なり $d');
      total += d;
      people += n;
    }
    expect(total, lessThanOrEqualTo(people ~/ 100), reason: '重なり $total / $people');
  });
}

/// 苗字の重なりの数：ジムの人・宿敵のジムの選手どうしと、階級ごとに（ジムと宿敵＋その階級の名前のある選手）
int dupes(Game g) {
  final base = [
    for (final f in g.fighters) f.name,
    for (final t in g.gym.trainers) t.name,
    for (final p in g.prospects) p.fighter.name,
    for (final c in g.scoutState.candidates) c.f.name,
    ...g.rivalNames,
  ];
  var d = 0;
  final seen = <String>{};
  for (final n in base) {
    if (!seen.add(Naming.famKeys(n).$1)) d++;
  }
  final byCls = <int, List<PersonName>>{};
  for (final grp in g.npcGroups().values) {
    final n = grp.first;
    if (n.rival >= 0 && n.fixedName != null) continue; // 宿敵のジムの選手は名簿で数えた
    (byCls[n.cls] ??= []).add(n.name);
  }
  for (final l in byCls.values) {
    final s = {...seen};
    for (final n in l) {
      if (!s.add(Naming.famKeys(n).$1)) d++;
    }
  }
  return d;
}
