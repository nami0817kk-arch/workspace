import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fairmatch.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/match.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'career_test.dart' show autoplay;

void main() {
  test('世界王者はランキングから日本ランキングの相手に申し込めない', () {
    final g = Game.newGame(1);
    autoplay(g, 52 * 7);
    final f = g.fighters.firstWhere((x) => g.beltsOf(x).any((b) => b.world));
    final n = g.worldOf(f.cls).ranked[Tier.japan]!.first;
    final o = MatchOption(n, true, Tier.japan);
    expect(g.askBlock(f, o), isNotNull);
    final before = g.matchAsks.length;
    g.askMatch(f, o, WhenWanted.normal);
    expect(g.matchAsks.length, before);
  });

  test('世界の段に上がった選手は、王座を失っても日本ランキングの相手とは組まない', () {
    final g = Game.newGame(2);
    final f = g.fighters.first;
    g.raiseStage(f, Tier.world);
    final n = g.worldOf(f.cls).ranked[Tier.japan]!.first;
    expect(g.askBlock(f, MatchOption(n, true, Tier.japan)), isNotNull);
    expect(g.askBlock(f, MatchOption(n, true, Tier.world)), isNull);
  });
}
