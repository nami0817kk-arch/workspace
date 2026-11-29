import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('試合のたびにチケットの売り上げが入り、人気が高いほど多い。勝つと人気が上がる', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    final o = Offer(fighterId: f.id, opp: Npc.make(Rng(2), 700, f.cls, 'jp', f.overall - 3), rounds: 4, purse: 60000, week: g.week, expires: g.week, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body);
    f.fans = 10;
    final low = g.ticketSales(f, o);
    f.fans = 60;
    expect(g.ticketSales(f, o), greaterThan(low));
    f.fans = 10;
    g.fixtures.add(o);
    final b = g.makeBout(o, coachAbsent: true)..runToEnd();
    final money = g.gym.money;
    g.applyBout(o, b);
    expect(g.lastTickets, greaterThan(0));
    expect(g.gym.money, greaterThan(money));
    if (b.result!.winner == 0) expect(f.fans, greaterThan(10));
  });

  test('調整試合を頼むと名前のない相手、ランキング戦を頼むとランキングの選手', () {
    final g = Game.newGame(6);
    final f = g.fighters.first;
    f.pts = tierFloor(Tier.japan) - 0.5;
    g.fixtures.removeWhere((o) => o.fighterId == f.id);
    g.offers.removeWhere((o) => o.fighterId == f.id);
    f.lastFight = g.week - 10;
    g.seekFight(f, kind: 1);
    for (var i = 0; i < 4 && !g.offers.any((o) => o.fighterId == f.id); i++) {
      g.nextWeek();
    }
    final ranked = g.offers.where((o) => o.fighterId == f.id).toList();
    expect(ranked, isNotEmpty);
    expect(g.npcById(f.cls, ranked.first.opp.id), isNotNull);
    g.offers.removeWhere((o) => o.fighterId == f.id);
    g.seekFight(f, kind: 2);
    for (var i = 0; i < 4 && !g.offers.any((o) => o.fighterId == f.id); i++) {
      g.nextWeek();
    }
    final tune = g.offers.where((o) => o.fighterId == f.id).toList();
    expect(tune, isNotEmpty);
    expect(g.npcById(f.cls, tune.first.opp.id), isNull);
    expect(g.winsToRanking(f), isNotNull);
  });
}
