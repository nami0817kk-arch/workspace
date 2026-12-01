import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/gymplus.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/rookie.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('⑥ア 方針は始めに選べ、精鋭は枠が1つ少ない', () {
    final g = Game.newGame(11);
    expect(g.policy, isNull);
    g.setPolicy(Policy.elite);
    expect(g.policy, Policy.elite);
    expect(g.policyK(Policy.elite), greaterThan(0));
    expect(g.canSetPolicy, g.yearWeek == MatchMaking.planJanuary);
  });

  test('⑥エ 設備は10種・建物で上限・壊れると効きなし・保存', () {
    final g = Game.newGame(12);
    expect(Facility.values.length, 10);
    expect(facilityCap(Facility.ring2, Premises.zakkyo), 0);
    expect(facilityCap(Facility.ring2, Premises.own), 2);
    g.gym.facilities[Facility.ring] = 2;
    g.gym.broken.add(Facility.ring);
    expect(g.gym.level(Facility.ring), 0);
    expect(g.gym.rawLevel(Facility.ring), 2);
    final back = Gym.fromJson(g.gym.toJson());
    expect(back.broken, contains(Facility.ring));
    g.gym.money = 100000000;
    g.fixFacility(Facility.ring, 1);
    expect(g.gym.level(Facility.ring), 2);
  });

  test('⑥オ スタッフは雑居ビルではマネージャーと栄養士だけ', () {
    final g = Game.newGame(13);
    final c = g.staffCandidates;
    expect(c.map((m) => m['k']).toSet(), {'mgr', 'nut'});
    expect(g.hireStaff(c.first), isTrue);
    expect(g.staffSkill(Staff.values.byName('${c.first['k']}')), greaterThan(0));
  });
}
