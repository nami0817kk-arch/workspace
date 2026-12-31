import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/gear.dart';
import 'package:tennis_life/game/season.dart';

import 'career_test.dart' show live;
import 'season_test.dart' show careful, playYear;
import 'readers.dart';

void main() {
  test('装備は順に買い、使っているものだけが、試合の間だけ効く。保存しても残る', () {
    final s = Season(heroes[0])..purse = 1000000;
    final tilt = [...s.tilt];
    s.buyGear(Gear.rapid);
    expect((s.purse, s.gear[Gear.rapid], s.gearCost(Gear.rapid)), (1000000 - Slot.racket.costs[0], 1, Slot.racket.costs[1]));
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

  test('装備資金は、試合に勝ったときだけ入る', () {
    final s = Season(heroes[0], random: Random(3));
    final runs = <Run>{};
    var before = 0, wins = 0, losses = 0;
    playYear(s, (s) {
      if (s.run case final r?) runs.add(r);
      return careful(s);
    }, (m) {
      final r = s.run!;
      before = s.purse;
      runs.add(r);
      return best(m);
    });
    for (final p in [for (final r in runs) ...r.played]) {
      p.won ? wins++ : losses++;
      expect(p.purse, p.won ? greaterThan(0) : 0);
    }
    expect((wins > 0, losses > 0), (true, true));
    expect(before, greaterThan(0));
    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.purse, s.purse);
    // 1勝で増える賞金と同じ額
    expect([for (var i = 0; i < 5; i++) Tier.t250.purse(i)], [4500, 9000, 15000, 26000, 48000]);
  });

  test('装備の名前は保存に使う。前の版の記録は、装備なしで読める', () {
    expect([for (final g in Gear.values) g.name], ['rapid', 'steady', 'touch', 'spring', 'spin', 'soft', 'clayShoes', 'grassShoes', 'hardShoes']);
    final old = Season(heroes[0]).toJson()
      ..remove('gear')
      ..remove('using');
    final s = Season.fromJson(jsonDecode(jsonEncode(old)) as Map<String, dynamic>);
    expect(s.gearOn(Surface.hard), isEmpty);
  });

  test('装備を買い続けると少し強くなるが、世界1位が当たり前にはならない', () {
    const n = 160;
    final plain = [for (var i = 0; i < n; i++) live(i, careful, shop: false).s];
    final rich = [for (var i = 0; i < n; i++) live(i, careful).s];
    double rate(List<Season> v) => v.map((s) => s.wins / (s.wins + s.losses)).reduce((a, b) => a + b) / n;
    double ones(List<Season> v) => v.where((s) => s.bestRank == 1).length / n;
    // ignore: avoid_print
    print('装備なし 1位 ${ones(plain)} 勝率 ${rate(plain).toStringAsFixed(3)} / 装備あり 1位 ${ones(rich)} 勝率 ${rate(rich).toStringAsFixed(3)}');
    expect(rate(rich), greaterThan(rate(plain)));
    expect(rate(rich) - rate(plain), lessThan(.05));
    expect(ones(rich), lessThan(.4));
  }, timeout: const Timeout(Duration(minutes: 8)));
}
