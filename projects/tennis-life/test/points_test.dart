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

  test('成長ポイントを振ると能力が1つ上がり、足りないとき・偏りすぎでは上げられない。上限は無く、どれも99まで行ける', () {
    final s = _new()..stock = 0;
    expect(s.canRaise(Facet.forePower), isFalse);
    expect(() => s.raise(Facet.forePower), throwsStateError);
    s.stock = 5000;
    final before = [for (final f in Facet.values) s.facet(f)], cost = s.costToRaise(Facet.forePower);
    expect(cost, inInclusiveRange(7, 12));
    s.raise(Facet.forePower);
    expect(s.stock, 5000 - cost);
    expect([for (final f in Facet.values) s.facet(f)], [for (final (i, v) in before.indexed) v + (i == Facet.forePower.index ? 1 : 0)], reason: 'ほかの23は動かない');
    while (s.canRaise(Facet.forePower)) {
      s.raise(Facet.forePower);
    }
    expect(s.lopsided(Facet.forePower), isTrue);
    s.stock = 1000000;
    final (_, learned) = s.autoSpend();
    expect(s.abilities, everyElement(99));
    expect(learned.length, Skill.values.length * Skill.most, reason: '任せれば、スキルも全部★3になる');
    expect(_back(s).stock, s.stock);
  });

  test('練習すると、その能力の3つがその場で上がる。幅は日によって違い、高いほど・苦手なほど伸びにくい', () {
    double mean(int value, Talent talent, {int n = 300}) {
      var sum = 0;
      for (var i = 0; i < n; i++) {
        final s = _new(i);
        s.abilities[Ability.net.index] = value;
        s.talents[Ability.net.index] = talent;
        s.plan(Practice.rest, null, work: Work.net);
        sum += s.lesson!.raised.fold(0, (n, x) => n + x.$2);
      }
      return sum / n;
    }

    final low = mean(62, Talent.normal);
    expect(low, inInclusiveRange(2, 9));
    expect(mean(84, Talent.normal), lessThan(low * .5));
    expect(mean(62, Talent.gift), greaterThan(low * 1.1));
    expect(mean(62, Talent.slow), lessThan(low * .95));

    final shapes = <String>{};
    for (var i = 0; i < 30; i++) {
      final s = _new(i), before = [for (final f in Facet.values) s.facet(f)];
      s.plan(Practice.rest, null, work: Work.net);
      expect([for (final f in Facet.values) s.facet(f) - before[f.index]], [for (final f in Facet.values) s.lesson!.raised.where((x) => x.$1 == f).firstOrNull?.$2 ?? 0]);
      shapes.add([for (final (_, n) in s.lesson!.raised) n].join(','));
      expect(_back(s).grain, s.grain);
    }
    expect(shapes.length, greaterThan(6));
  });

  test('記録：もらったポイントから使った分を引くと、いまの残りになる。保存しても残る', () {
    final s = _new(), start = s.stock, from = [...s.abilities];
    s.plan(Practice.serve, s.stops.first);
    while (!s.run!.over) {
      s.skip();
    }
    s.stock += 40;
    s.autoSpend();
    expect(s.yearFrom, from);
    expect(start + 40 + s.flow[0] - s.flow[1], s.stock);
    final played = s.run!.played;
    expect(played.fold<int>(0, (n, p) => n + p.got), s.runPoints);
    expect(played.every((p) => p.got > 0), isTrue, reason: '負けても入る');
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
  });

  test('練習の枠は1週に2つ。きつい練習は3つ続けず、重い体には休みを入れる', () {
    expect(tooHard([Drill.hill, Drill.long, Drill.weights]), isTrue);
    expect(tooHard([Drill.hill, Drill.long, Drill.stretch, Drill.weights]), isFalse);
    final s = _new(), goal = s.fairOf(s.stops.first), frames = s.framesFor(s.stops.first, [goal]);
    expect(frames, 2 * (weeksIn[0] - goal.weeks));
    expect(() => s.plan(Practice.serve, s.stops.first, sides: [], menu: [Drill.hill]), throwsStateError);
    s.plan(Practice.serve, s.stops.first, sides: [], work: Work.serve);
    expect((s.worked, _back(s).worked), (Ability.serve, Ability.serve));

    for (var i = 0; i < 40; i++) {
      final s = _new(i)..fatigue = (i * 7 % 60).toDouble();
      if (i.isEven) s.flaw = Ability.values[i % 8];
      for (final a in Ability.values) {
        final menu = s.menuFor(Work.of(a), 8);
        expect(menu.length, 8);
        expect(tooHard(menu), isFalse);
        expect(menu.every((d) => d.trains(a) || d.base == Practice.rest), isTrue);
        // 体が重くないのに、選んだ練習が1つも入らない回を作らない
        for (final n in [2, 4, 8]) {
          if (s.fatigue < 40) expect(s.menuFor(Work.of(a), n).where((d) => d.trains(a)).length, greaterThanOrEqualTo(1), reason: '$a ${s.fatigue}');
        }
        if (s.fatigue < 15) expect(menu.where((d) => d.trains(a)).length, greaterThanOrEqualTo(6), reason: '$a');
        if (s.fatigue > 45) expect(menu.where((d) => d.base == Practice.rest).length, greaterThan(1));
        expect(s.themeFor(Work.of(a)) == Practice.flaw, a == s.flaw);
      }
    }
  });

  test('スキルは、コツがたまるほど安い成長ポイントで覚え、同じものを3段まで磨ける', () {
    final s = _new()..skills = {};
    const k = Skill.netClever;
    final full = s.skillCost(k);
    s.hints[k] = Season.hintMost;
    expect(s.skillCost(k), closeTo(full / 2, 1));
    s.stock = 0;
    expect(() => s.learn(k), throwsStateError);
    s.stock = 5000;
    s.learn(k);
    expect((s.stepOf(k), s.hints[k], s.stock), (1, null, 5000 - (full / 2).round()));
    expect(s.skillCost(k), greaterThan(full));
    s
      ..learn(k)
      ..learn(k);
    expect(s.canLearn(k), isFalse);
    expect(_back(s).skills, s.skills);
    expect(s.finds, contains('skill:netClever'));

    // 能力ごとに3つ。3つ目は、試合の場面の得意
    for (final a in Ability.values) {
      expect(Skill.of(a).map((k) => k.ability).toSet(), {a});
      expect([for (final k in Skill.of(a)) k.knack == null], [true, true, false]);
    }
    expect({for (final x in Shot.values) if (x.signature) x.root!.shot}.length, 8);
  });

  test('試合での戦い方から、コツが入る', () {
    final got = <Skill>{};
    for (var i = 0; i < 12; i++) {
      final s = _new(i)..skills = {};
      s.plan(Practice.serve, s.stops.first, mine: true);
      while (!s.run!.over) {
        final m = s.newMatch();
        while (m.winner == null) {
          if (m.bench) m.sit(Tactic(scheme: m.open.first, serve: 2, ret: 0));
          if (m.drawPoint() case final p?) {
            m.settle(p);
          } else if (!m.bench) {
            m.settle(m.drawKey(go: false));
          }
        }
        s.play(m);
      }
      got.addAll(s.hints.keys);
      expect(s.hints.values, everyElement(inInclusiveRange(1, Season.hintMost)));
      expect(_back(s).hints, s.hints);
    }
    expect(got, contains(Skill.serveBold));
    expect(got.length, greaterThan(5));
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

  /// 特訓を1か月。
  void drill(Season s) {
    s.plan(Practice.rest, null, work: Work.special);
    s
      ..story = null
      ..talk = null
      ..fatigue = 0;
  }

  test('必殺技は、元のスキルを★3まで磨くと特訓でき、重ねると覚える。覚えたものは全部使える', () {
    final s = _new()..skills = {};
    const shot = Shot.untouchable;
    expect([s.meets(shot), s.canFeat(shot)], [false, false]);
    expect(() => s.aimFeat(shot), throwsStateError);
    s.stock = 5000;
    for (var i = 0; i < Skill.most; i++) {
      s.learn(shot.root!);
    }
    expect(s.nextFeat, shot);
    s.aimFeat(shot);
    var turns = 0;
    while (!s.signatures.contains(shot)) {
      drill(s);
      expect(_back(s).featDone, s.featDone);
      turns++;
    }
    expect(turns, inInclusiveRange(1, 3));
    expect((s.feat, s.lesson!.art), (null, (shot, 0)));
    expect(() => s.plan(Practice.serve, null, work: Work.special), throwsStateError);
    s
      ..signatures = [for (final x in Shot.values) if (x.signature) x]
      ..plan(Practice.serve, s.stops.first, mine: true);
    expect(s.newMatch().signatures.length, 8);
  });

  test('決めた回数がそろったら、特訓で進化する。ノアに見切られた技は、特訓で磨き直せる', () {
    final s = _new()..skills = {};
    final shot = s.signatures.first;
    s.mastery = {shot: Shot.steps[0] - 1};
    expect(s.canFeat(shot), isFalse, reason: '決めた回数が足りない');
    s.mastery = {shot: Shot.steps[0]};
    expect([s.ripe(shot), s.nextFeat == shot, s.stageOf(shot)], [true, true, 0]);
    while (s.stageOf(shot) == 0) {
      drill(s);
    }
    expect(s.lesson!.art, (shot, 1));
    expect(s.canFeat(shot), isFalse);

    s.noaRead = shot;
    drill(s);
    expect((s.noaRead, s.stageOf(shot)), (null, 1));
  });

  test('前の版の記録：6種のポイントは合わせ、できることと良い特性はスキルに換わり、悪い特性は消える', () {
    final s = _new()
      ..signatures = [Shot.deepBreath, Shot.fingertip]
      ..mastery = {Shot.deepBreath: 5, Shot.fingertip: 13};
    final j = s.toJson()
      ..remove('stages')
      ..remove('hints')
      ..addAll({
        'stock': [1, 2, 3, 4, 5, 6],
        'runPoints': [1, 0, 0, 0, 0, 1],
        'flow': [[1, 1, 1, 1, 1, 1], [2, 0, 0, 0, 0, 0], [0, 3, 0, 0, 0, 0]],
        'skills': ['serveBold', 'serveBold2', 'netClever2', 'mentalBold'],
        'knacks': ['tiebreak', 'stageFright', 'clay'],
        'primed': ['deepBreath'],
        'honed': {'fingertip': 1},
        'library': ['netBold2'],
        'reading': ['netBold2'],
        'benched': ['fingertip'],
      });
    final back = _back(Season.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>));
    expect((back.stageOf(Shot.deepBreath), back.stageOf(Shot.fingertip)), (1, 2));
    expect((back.stock, back.runPoints), (21 + 210 + 180, 2));
    expect(back.flow, [8, 3, 0]);
    expect(back.skills, {Skill.serveBold: 2, Skill.netClever: 2, Skill.mentalBold: 1, Skill.tiebreak: 1, Skill.clay: 1});
    expect([back.library, back.reading], [{Skill.netBold}, {Skill.netBold}]);
  });
}
