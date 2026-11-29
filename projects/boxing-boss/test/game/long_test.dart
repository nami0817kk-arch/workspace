import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'career_test.dart' show autoplay;

/// 王者の強さの釣り合い：日本王者は数年で出るが、世界王者は10年前後で一代に1〜2人
void main() {
  test('15年遊ぶと、日本王者は早めに出て、世界王者は遠い', () {
    var japanBy5 = 0, worldBy15 = 0;
    final firstWorld = <int>[];
    for (var seed = 1; seed <= 8; seed++) {
      final g = Game.newGame(seed, mode: StartMode.inherit, bg: Background.values[seed % 4]);
      int? worldWeek;
      for (var y = 1; y <= 15; y++) {
        autoplay(g, 52);
        if (y == 5 && g.history.any((h) => h.title?.tier == Tier.japan && h.result == 1)) japanBy5++;
        if (worldWeek == null) {
          final w = g.history.where((h) => h.title?.tier == Tier.world && h.result == 1);
          if (w.isNotEmpty) worldWeek = w.first.week;
        }
      }
      if (worldWeek != null) {
        worldBy15++;
        firstWorld.add(worldWeek ~/ 52 + 1);
      }
      final asia = g.history.where((h) => h.title?.tier == Tier.asia && h.result == 1).length;
      final world = g.history.where((h) => h.title?.tier == Tier.world && h.result == 1).length;
      final worldMen = g.history.where((h) => h.title?.tier == Tier.world && h.result == 1).map((h) => h.fighterId).toSet().length;
      // ignore: avoid_print
      print('seed $seed ${g.bg.name}: asia $asia world $world ($worldMen人) first ${worldWeek == null ? '-' : worldWeek ~/ 52 + 1}年目 money ${g.gym.money} '
          'now ${g.fighters.map((f) => '${f.overall.toStringAsFixed(1)}/${f.potential.toStringAsFixed(1)}').join(' ')} hall ${g.hall.length}');
    }
    // ignore: avoid_print
    print('日本王者(5年以内) $japanBy5/8  世界王者(15年以内) $worldBy15/8  初の世界王座 $firstWorld');
    expect(japanBy5, greaterThanOrEqualTo(3));
    // 世界王者は遠いが、うまく育てれば15年のうちに届く（全部の種で取れるほど易しくはしない）
    expect(worldBy15, greaterThanOrEqualTo(2)); // 釣り合いは balance_test（24回の平均）で見る
    expect(firstWorld.where((y) => y <= 3), isEmpty); // 怪物級なら4年目もありうる（0.24.0 でランキングの上がりを速くした）
  });
}
