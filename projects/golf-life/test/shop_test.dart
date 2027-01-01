import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/gear.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/text.dart';

import 'walk.dart';

Life born() => Life(family: 'a', given: 'b', female: false, random: Random(1));

void main() {
  test('店の物は、値段があり、得意と苦手か、練習で伸びる能力を持つ。名前は重ならない', () {
    expect({for (final g in gears) g.name}, hasLength(gears.length));
    for (final g in gears) {
      expect(g.price > 0, !g.id.endsWith('0'), reason: g.id);
      expect(g.mods.isNotEmpty, g.price > 0 && g.slot != toolSlot, reason: g.id);
      expect(g.parts.isNotEmpty, g.slot == toolSlot, reason: g.id);
      expect(gearTexts[g.id]!.$3.isEmpty, g.up.isEmpty, reason: g.id);
      expect(gearNote(g), isNotEmpty);
      expect(born().levelOf(g.id), 1);
    }
    // 高校のおこづかいで買える物が、練習道具にもある
    expect(gears.where((g) => g.slot == toolSlot && g.price <= Life.pocket + 12 * Life.allowance), isNotEmpty);
  });

  test('買うと所持金が減り、すぐ使う。足りないときと、持っている物は買えない', () {
    final l = born()..cash = 100;
    expect((l.buy('d4'), l.cash, l.use[0]), (true, 40, 'd4'));
    expect((l.buy('d4'), l.buy('d3'), l.cash), (false, false, 40));
    expect((l.buy('t3'), l.cash, l.use.contains('t3')), (true, 0, false));
    l.equip('d0');
    expect(l.use[0], 'd0');
    expect(l.have, containsAll(['d0', 'd4', 't3']));
  });

  test('熟練度は、自分で打った数で上がる。長所が伸びて短所が消え、5でその品だけの効き目が付く', () {
    final l = born()..cash = 1000;
    l.buy('d1');
    cup(l, [[4, 4], [4, 4], [3, 4]], 1, more: {'used': [6, 0, 3, 2, 5], 'n': 16});
    expect((l.used['d1'], l.levelOf('d1'), l.used['b0']), (6, 2, 16));
    expect(l.rose, ['d1']);
    expect(shotsLeft(gearOf('d1'), 6), 4);
    final g = gearOf('d1');
    for (var lv = 2; lv <= masteryMax; lv++) {
      expect(modsAt(g, lv)['d'], greaterThan(modsAt(g, lv - 1)['d']!));
      expect(modsAt(g, lv)['tight'], greaterThan(modsAt(g, lv - 1)['tight']!));
    }
    // はじめの物より、弱くなることがあっても、使いこめば苦手はほとんど消える
    expect(modsAt(g, masteryMax)['tight'], greaterThan(1));
    // 任せた大会では、上がらない
    final p = born()
      ..year = 11
      ..old = 28
      ..leg = 1
      ..step = Step.home;
    p.auto();
    expect(p.used, isEmpty);
    expect(p.earnedPts, 0);
  });

  test('点は、足りる分だけ振れる。高くなるほど、要る点が増える。伸びしろ・道具・コーチで安くなる', () {
    final l = born()
      ..pts = 100
      ..wide = 999
      ..cash = 9999;
    l.talents.fillRange(0, 36, 1);
    l.skills.fillRange(0, 36, 14);
    final add = List.filled(36, 0)..[Part.tap.index] = 2;
    expect(l.priceOf(add), 6 + 10);
    expect((l.spend(add), l.pts, l.at(Part.tap)), (true, 84, 16));
    expect(l.spend(List.filled(36, 9)), isFalse);
    expect((l.pts, l.at(Part.tap)), (84, 16));
    final was = l.costOf(Part.tap);
    l.buy('t1');
    expect(l.costOf(Part.tap), lessThan(was));
    final tooled = l.costOf(Part.tap);
    expect((l.hire(Area.putt, 0), l.hire(Area.far, 0)), (true, false));
    expect(l.costOf(Part.tap), lessThan(tooled));
    expect(l.costOf(Part.driver), 6);
    l.old = 40; // 次の年には、契約が切れる
    expect(l.coach, isNull);
    // おまかせの答えは、いつも振れる
    for (final a in [null, ...Area.values]) {
      expect(l.spend(l.suggest(l.pts, a)), isTrue);
    }
  });

  test('体のケアは、1年に1度だけ、疲れが1つ抜ける', () {
    final l = born()
      ..cash = 100
      ..tired = 2;
    l.care();
    expect((l.tired, l.cash, l.canCare), (1, 100 - carePrice, false));
    l.care();
    expect(l.tired, 1);
  });

  test('賞金は所持金に入る。使った物と点は、途中保存に残る', () {
    final l = born()
      ..year = 11
      ..old = 28
      ..leg = 1
      ..step = Step.home;
    final had = l.cash;
    cup(l, [[4, 4], [4, 4], [3, 4]], 1, more: {'used': [2, 1, 3, 2, 5]});
    final won = l.prizeOf(l.results.last);
    expect([l.cash, Life.netOf(6000) < 1000, Life.netOf(80)], [had + Life.netOf(won), true, 80]);
    expect([for (var p = 1; p < 13000; p++) Life.netOf(p) - Life.netOf(p - 1)], everyElement(greaterThanOrEqualTo(0)));
    l
      ..buy('t1')
      ..hire(Area.putt, 0);
    final again = Life.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>);
    expect(again.toJson(), l.toJson());
    expect(again.coach, l.coach);
  });

  test('0.50 までの人生は、クラブも能力もそのままで続く。賞金の一部が、所持金になる', () {
    final j = born().toJson()
      ..addAll({
        'skills': [for (var i = 0; i < 24; i++) i],
        'talents': [for (var i = 0; i < 24; i++) i % 3],
        'was': List.filled(24, 0),
        'have': ['d0', 'i0', 'p0', 'd1', 'p2'],
        'use': ['d1', 'i0', 'p2'],
        'gifts': ['i1', 'i2'],
        'step': 'gift',
        'results': [[-5, 0, 1, 0, 11, 0, 28, 1, 2, 0]],
      })
      ..removeWhere((k, _) => const ['used', 'pts', 'cash', 'rose', 'earnedPts', 'careAt', 'coachAt', 'hired'].contains(k));
    final l = Life.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
    expect(l.use, ['d1', 'w0', 'i0', 'g0', 'p2', 'b0', 's0']);
    expect(l.have, containsAll(['d1', 'p2']));
    expect(l.skills, hasLength(36));
    expect([l.at(Part.driver), l.at(Part.tough), l.at(Part.tap)], [0, 23, 12]);
    expect(l.cash, greaterThan(Life.pocket));
    expect(l.step, isNot(Step.result));
  });

  test('子には、使いこんだクラブを1本、熟練度ごと渡せる', () {
    final l = born()..cash = 1000;
    l
      ..buy('p2')
      ..buy('d4')
      ..used['p2'] = 60;
    expect(l.heirlooms.first, 'p2');
    final kid = Life.heirOf(l, given: 'c', female: true, club: 'p2');
    expect((kid.use[4], kid.levelOf('p2'), kid.have.contains('d4')), ('p2', l.levelOf('p2'), false));
  });
}
