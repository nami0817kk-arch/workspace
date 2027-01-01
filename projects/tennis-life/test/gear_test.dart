import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/gear.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';

import 'career_test.dart' show live;
import 'season_test.dart' show careful;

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
    expect(m.hero.at(Facet.servePace), s.facet(Facet.servePace) + 1);
    expect(m.hero.at(Facet.forePower), s.facet(Facet.forePower) + 1);
    expect(m.hero.at(Facet.backPower), s.facet(Facet.backPower), reason: '3つ目は、いちばん上の段から');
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

  test('鍵は能力・スキル・必殺技。装備は、どれよりもずっと小さい', () {
    final h = heroes[3];
    double rate({int up = 0, List<Gear> gear = const [], int skills = 0, int arts = 1, int stage = 0}) {
      final me = Player(h.name, h.style, [for (final a in h.abilities) a + up], tilt: [for (final f in Facet.values) gear.where((g) => g.at(Gear.most).contains(f)).length]);
      final own = [for (final k in Skill.values) if (k.knack == null) k].take(skills), shots = [for (final s in Shot.values) if (s.signature) s].take(arts).toList();
      var won = 0;
      for (var i = 0; i < 4000; i++) {
        final foe = Opponent(heroes[i % 4], Surface.values[i % 3], const Say('', ''), const Say('', ''), id: i % 40);
        final m = TennisMatch(me, foe, random: Random(i), skills: {for (final k in own) k: 3}, signatures: shots, stages: {for (final s in shots) s: stage}, traits: true)..playOut();
        if (m.winner == Side.me) won++;
      }
      return won / 40;
    }

    final base = rate(), able = rate(up: 5) - base, skill = rate(skills: 10) - base, art = rate(arts: 3, stage: 2) - base, all = rate(gear: [Gear.rapid, Gear.spin, Gear.hardShoes]) - base;
    // ignore: avoid_print
    print('効き目 能力+5 ${able.toStringAsFixed(1)} スキル10 ${skill.toStringAsFixed(1)} 必殺技3 ${art.toStringAsFixed(1)} 装備全部 ${all.toStringAsFixed(1)}');
    for (final v in [able, skill, art]) {
      expect(v, greaterThan(all * 1.8));
    }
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
    expect(rate(rich) - rate(plain), lessThan(.03));
    expect(ones(rich), lessThan(.06));
  }, timeout: const Timeout(Duration(minutes: 8)));
}
