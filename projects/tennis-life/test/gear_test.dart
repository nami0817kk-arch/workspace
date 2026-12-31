import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/gear.dart';
import 'package:tennis_life/game/season.dart';

void main() {
  test('装備は順に買い、使っているものだけが、試合の間だけ効く。保存しても残る', () {
    final s = Season(heroes[0])..money = 1000000;
    final tilt = [...s.tilt];
    s.buyGear(Gear.rapid);
    expect((s.money, s.gear[Gear.rapid], s.gearCost(Gear.rapid)), (1000000 - Slot.racket.costs[0], 1, Slot.racket.costs[1]));
    s
      ..buyGear(Gear.rapid)
      ..buyGear(Gear.steady)
      ..buyGear(Gear.clayShoes);
    expect(s.gearOn(Surface.clay), [Gear.steady, Gear.clayShoes]);
    expect(s.gearOn(Surface.grass), [Gear.steady], reason: '土のシューズは、芝では履かない');
    s.equip(Gear.rapid);
    expect(s.gearOn(Surface.grass), [Gear.rapid]);
    expect(() => s.buyGear(Gear.rapid), throwsStateError, reason: 'お金が足りない');
    expect(() => s.equip(Gear.touch), throwsStateError);
    expect(s.tilt, tilt, reason: '能力そのものは変わらない');
    final m = s.sendoffMatch();
    expect(m.hero.at(Facet.servePace), s.facet(Facet.servePace) + 2 * Gear.step);
    expect(m.hero.at(Facet.foreSteady), s.facet(Facet.foreSteady));
    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.gear, s.gear);
    expect(back.using, s.using);
  });

  test('装備の名前は保存に使う。前の版の記録は、装備なしで読める', () {
    expect([for (final g in Gear.values) g.name], ['rapid', 'steady', 'touch', 'spring', 'spin', 'soft', 'clayShoes', 'grassShoes', 'hardShoes']);
    final old = Season(heroes[0]).toJson()
      ..remove('gear')
      ..remove('using');
    final s = Season.fromJson(jsonDecode(jsonEncode(old)) as Map<String, dynamic>);
    expect(s.gearOn(Surface.hard), isEmpty);
  });
}
