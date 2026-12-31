import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';

Season _new([int seed = 5]) => Season(heroes[3], random: Random(seed))
  ..talk = null
  ..flaw = null;
Season _back(Season s) => Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);

void main() {
  test('試合の画面が言う「覚える練習」は、練習の画面で選べて、その組み立てを覚える', () {
    final s = _new();
    for (final c in Scheme.values) {
      final p = Practice.teaching(c), w = Work.of(p.abilities.first);
      expect(p.aim.ja, w.label.ja);
      expect(s.themeFor(w).scheme, c, reason: c.name);
    }
  });

  test('ポイントを振ると能力が1つ上がり、足りないとき・偏りすぎ・天井では上げられない', () {
    final s = _new();
    expect(s.canRaise(Facet.forePower), isFalse);
    expect(() => s.raise(Facet.forePower), throwsStateError);
    s.stock = List.filled(6, 5000);
    final before = [for (final f in Facet.values) s.facet(f)], cost = s.costToRaise(Facet.forePower);
    expect(cost.keys, {Pts.power, Pts.touch});
    expect(cost.values.reduce((a, b) => a + b), inInclusiveRange(7, 12));
    s.raise(Facet.forePower);
    expect(s.stock[Pts.power.index], 5000 - cost[Pts.power]!);
    expect([for (final f in Facet.values) s.facet(f)], [for (final (i, v) in before.indexed) v + (i == Facet.forePower.index ? 1 : 0)], reason: 'ほかの23は動かない');
    var times = 0;
    while (s.canRaise(Facet.forePower)) {
      s.raise(Facet.forePower);
      times++;
    }
    expect(times, greaterThan(5));
    expect(s.lopsided(Facet.forePower), isTrue);
    s.autoSpend();
    for (final a in Ability.values) {
      expect(s.abilities[a.index], s.capOf(a), reason: '任せれば、最後は全部天井まで届く');
      expect(Facet.inside(a).fold<int>(0, (n, f) => n + s.tilt[f.index]).abs(), lessThan(2));
    }
    expect(_back(s).stock, s.stock);
  });

  test('記録：入ったポイントから使った分を引くと、いまの残りになる。保存しても残る', () {
    final s = _new(), start = [...s.stock], from = [...s.abilities];
    s.plan(Practice.serve, s.stops.first);
    while (!s.run!.over) {
      s.skip();
    }
    s.stock = [for (final v in s.stock) v + 40];
    s.autoSpend();
    expect(s.yearFrom, from);
    expect([for (var i = 0; i < 6; i++) start[i] + 40 + s.flow[0][i] + s.flow[1][i] - s.flow[2][i]], s.stock);
    final played = s.run!.played;
    expect(played.every((p) => p.got.length == 6), isTrue);
    expect([for (var i = 0; i < 6; i++) played.fold<int>(0, (n, p) => n + p.got[i])], s.runPoints);
    expect(s.courts.fold<int>(0, (n, c) => n + c[0] + c[1]), s.wins + s.losses - s.since[0] - s.since[1]);
    final back = _back(s);
    expect((back.flow, back.courts, back.yearFrom, back.run!.played.first.got).toString(), (s.flow, s.courts, s.yearFrom, played.first.got).toString());
  });

  test('頭を使う練習が中心の組み方のまま、大会に出ずに仕事を選べる', () {
    final s = _new(), menu = [for (var i = 0; i < s.framesFor(null, const []); i++) i.isEven ? Drill.film : Drill.stretch];
    expect(s.themeOf(menu), Practice.prepare);
    final before = s.slot;
    s.plan(Practice.prepare, null, menu: menu);
    expect(s.slot, before + 1);
  });

  test('値段は60台が約10、80台は約25。得意は安く、苦手は高い', () {
    expect(priceOf(62, Talent.normal), inInclusiveRange(8, 11));
    expect(priceOf(82, Talent.normal), inInclusiveRange(22, 34));
    expect(priceOf(66, Talent.gift), lessThan(priceOf(66, Talent.normal)));
    expect(priceOf(66, Talent.slow), greaterThan(priceOf(66, Talent.normal)));
    // どの能力にも2種類。どの種類にも、主に使う能力がある
    expect({for (final f in Facet.values) f.kinds.$1}, Pts.values.toSet());
    expect(Facet.values.every((f) => f.kinds.$1 != f.kinds.$2), isTrue);
  });

  test('練習の枠：1週に2つで、同じ練習の3回目から減る', () {
    final twice = yieldOf(List.filled(2, Drill.target));
    final four = yieldOf(List.filled(4, Drill.target));
    expect(four[Pts.touch.index], closeTo(twice[Pts.touch.index] * 1.5, .001));
    expect(tooHard([Drill.hill, Drill.long, Drill.weights]), isTrue);
    expect(tooHard([Drill.hill, Drill.long, Drill.stretch, Drill.weights]), isFalse);

    final s = _new(), goal = s.fairOf(s.stops.first), frames = s.framesFor(s.stops.first, [goal]);
    expect(frames, 2 * (weeksIn[0] - goal.weeks));
    expect(() => s.plan(Practice.serve, s.stops.first, sides: [], menu: [Drill.hill]), throwsStateError);
    s.plan(Practice.serve, s.stops.first, sides: [], work: Work.serve);
    expect((s.worked, _back(s).worked), (Ability.serve, Ability.serve));
    expect(s.lesson!.points.reduce((a, b) => a + b), greaterThan(0));
    expect(s.runPoints.reduce((a, b) => a + b) == 0, s.run!.played.isEmpty, reason: '試合をすれば、負けてもポイントが入る');
  });

  test('狙った能力の練習が入り、使うポイントが多くたまる。きつい練習は3つ続けず、重い体には休みを入れる', () {
    for (var i = 0; i < 40; i++) {
      final s = _new(i)..fatigue = (i * 7 % 60).toDouble();
      s.stock = [for (var k = 0; k < 6; k++) i * (k + 3) % 40];
      if (i.isEven) s.flaw = Ability.values[i % 8];
      for (final a in Ability.values) {
        final menu = s.menuFor(Work.of(a), 8);
        expect(menu.length, 8);
        expect(tooHard(menu), isFalse);
        if (s.fatigue < 15) expect(menu.where((d) => d.trains(a)).length, greaterThanOrEqualTo(2), reason: '$a');
        if (s.fatigue > 45) expect(menu.where((d) => d.base == Practice.rest).length, greaterThan(1));
        expect(s.themeFor(Work.of(a)) == Practice.flaw, a == s.flaw);
      }
    }
    // 真っさらなら、どの能力を選んでも、そこで一番使うポイントが、ほかを選んだときの平均より多い
    final s = _new(), all = {for (final a in Ability.values) a: s.forecast(s.menuFor(Work.of(a), 8))};
    for (final a in Ability.values) {
      double use(List<double> got) => [for (final f in Facet.inside(a)) got[f.kinds.$1.index]].reduce((x, y) => x + y);
      expect(use(all[a]!), greaterThan(all.values.map(use).reduce((x, y) => x + y) / 8 * 1.1), reason: '$a');
    }
  });

  test('休み・備え・特訓は、選べるときだけ選べる', () {
    final s = _new(), e = s.stops.first;
    expect([s.canDo(Work.study, null), s.canDo(Work.study, e), s.canDo(Work.special, e)], [false, true, false]);
    expect(() => s.plan(Practice.rest, null, work: Work.study), throwsStateError);
    expect(s.menuFor(Work.study, 8).where((d) => d == Drill.study).length, 2);
    s.fatigue = 60;
    expect(s.advice(e).$1, Work.rest);
    s.fatigue = 0;
    s.flaw = Ability.net;
    expect(s.advice(e).$1, Work.net);
    expect(s.menuFor(Work.rest, 6).every((d) => d.base == Practice.rest), isTrue);
  });

  test('必殺技は、条件の能力と特訓4枠で覚え、持っていけるのは3つまで', () {
    final s = _new();
    const shot = Shot.untouchable;
    expect(s.canFeat(shot), isFalse);
    expect(() => s.aimFeat(shot), throwsStateError);
    s.stock = List.filled(6, 5000);
    while (!s.canFeat(shot)) {
      s.raise([Facet.servePace, Facet.servePlace, Facet.serveSecond].where(s.canRaise).reduce((a, b) => s.facet(b) < s.facet(a) ? b : a));
    }
    s.aimFeat(shot);
    var turns = 0;
    while (!s.signatures.contains(shot)) {
      final frames = s.framesFor(null, []);
      s.plan(Practice.serve, null, menu: [Drill.special, Drill.special, for (var i = 2; i < frames; i++) Drill.stretch]);
      s
        ..story = null
        ..talk = null;
      expect(_back(s).featDone, s.featDone);
      turns++;
    }
    expect((turns, s.feat), (2, null));
    expect(() => s.plan(Practice.serve, null, menu: List.filled(s.framesFor(null, []), Drill.special)), throwsStateError);
    s.signatures = [for (final x in Shot.values) if (x.signature) x];
    s.benched = {};
    expect(s.carried.length, 3);
    final first = s.carried.first;
    s.carry(first, false);
    expect(s.carried, isNot(contains(first)));
  });

  test('進化には、決めた回数とポイントの両方が要る。ノアに見切られた技は、特訓2枠で磨き直せる', () {
    final s = _new();
    final shot = s.signatures.first;
    s.mastery = {shot: 11};
    expect(s.ready, isEmpty, reason: 'ポイントを払うまでは進化しない');
    expect(s.canPrime(shot), isFalse);
    s.stock = List.filled(6, 500);
    s.prime(shot);
    expect(s.canPrime(shot), isFalse);
    expect(s.ready, {shot});
    expect(_back(s).ready, {shot});
    s.mastery = {shot: 1};
    expect(s.ready, isEmpty, reason: '決めた回数が足りない');

    expect(s.canFeat(shot), isFalse);
    s.noaRead = shot;
    s.aimFeat(shot);
    s.plan(Practice.serve, null, menu: [Drill.special, Drill.special, for (var i = 2; i < s.framesFor(null, []); i++) Drill.off]);
    expect(s.noaRead, isNull);
  });

  test('前の版の記録：技の段は決めた回数から引き継ぎ、技が4つ以上なら始めの3つを持つ', () {
    final s = _new()
      ..signatures = [Shot.deepBreath, Shot.fingertip, Shot.twentyBalls, Shot.stepIn]
      ..mastery = {Shot.deepBreath: 5, Shot.fingertip: 13};
    final j = s.toJson()
      ..remove('stages')
      ..remove('benched')
      ..remove('stock');
    final back = Season.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
    expect((back.stageOf(Shot.deepBreath), back.stageOf(Shot.fingertip), back.stageOf(Shot.stepIn)), (1, 2, 0));
    expect(back.carried, [Shot.deepBreath, Shot.fingertip, Shot.twentyBalls]);
    expect(back.stock, List.filled(6, 0));
  });
}
