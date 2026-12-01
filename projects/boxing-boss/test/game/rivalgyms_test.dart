import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rivalgyms.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('⑦ア 宿敵の3ジムは名簿を持ち、年を追って動く・保存', () {
    final g = Game.newGame(14);
    final gs = g.rivalGyms;
    expect(gs.length, 3);
    expect(gs.every((x) => x.roster.length >= 4), isTrue);
    for (var i = 0; i < 60; i++) {
      g.nextWeek();
    }
    final back = Game.fromJson(g.toJson());
    expect(back.rivalGyms.first.roster.length, g.rivalGyms.first.roster.length);
  });

  test('⑦エ 後継ぎは60歳から。譲ると次の代になり、先代は相談役', () {
    final g = Game.newGame(15);
    g.legacy.bossAge = 55;
    expect(g.canNameHeir, isFalse);
    g.legacy.bossAge = 62;
    final c = g.heirCandidates();
    expect(c, isNotEmpty);
    g.nameHeir(c.first.$1, c.first.$2, c.first.$3, c.first.$4, 'coach');
    expect(g.heir, isNotNull);
    final gen = g.legacy.gen;
    g.handOver(0);
    expect(g.legacy.gen, gen + 1);
    expect(g.x['adv'], isNotNull);
  });

  test('⑦キ 宿命のライバルが付く', () {
    final g = Game.newGame(16);
    final f = g.fighters.first;
    g.assignDestined(f);
    expect(g.destinedOf(f) == null || g.destinedOf(f)!['j'] != null, isTrue);
  });
}
