import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/career.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/game/tournament.dart';

typedef Style = (Practice, Spend) Function(Career c, Random rng);

void _tournament(Tournament t) {
  while (t.outcome == null) {
    final m = t.moment;
    if (t.needsPlan) {
      t.choosePlan(Plan.steady);
    } else if (m != null) {
      final first = m.scene.role == Role.first;
      double v(Choice c) => Tournament.expected(c, first: first);
      t.choose(m.choices.reduce((a, b) => v(a) <= v(b) ? a : b), withFocus: t.focus > 0 && t.day == 2);
    } else {
      t.step();
    }
  }
}

Career live(int seed, Style style) {
  final rng = Random(seed);
  final c = Career(Hero.roll(rng)[seed % 3], random: Random(seed));
  var guard = 0, months = 0;
  while (!c.over || c.beats.isNotEmpty) {
    expect(guard++ < 400, isTrue, reason: '1年が終わらない');
    if (c.beats.isNotEmpty) {
      final n = c.beats.first.options.length;
      expect(c.beats.first.text, isNotEmpty);
      c.advance(n == 0 ? null : rng.nextInt(n));
    } else if (c.tournament != null) {
      _tournament(c.tournament!);
      c.finishTournament();
    } else {
      final (p, s) = style(c, rng);
      c.playMonth(p, s);
      months++;
    }
    expect(c.hero.traits.length, lessThanOrEqualTo(Hero.maxTraits));
    expect(c.hero.traits.toSet().length, c.hero.traits.length);
    expect(c.issues.length, lessThanOrEqualTo(Career.maxIssues));
  }
  expect(months, 12);
  expect(c.records.length, 5);
  return c;
}

/// 次の大会に備え、課題があれば向き合い、疲れたら休む。
(Practice, Spend) careful(Career c, Random rng) {
  final need = c.next.$1.demands.reduce((a, b) => c.hero[a] <= c.hero[b] ? a : b);
  final spend = c.fatigue >= 4 ? Spend.rest : Spend.values[1 + c.month % 3];
  return (c.issues.isNotEmpty && c.prep >= 1 ? FaceIssue(c.issues.first) : TrainAbility(need), spend);
}

(Practice, Spend) reckless(Career c, Random rng) => (TrainAbility(Ability.values[rng.nextInt(12)]), Spend.rival);

(Practice, Spend) anything(Career c, Random rng) {
  final all = <Practice>[
    TrainAbility(Ability.values[rng.nextInt(12)]),
    for (final i in c.issues) FaceIssue(i),
    for (final t in c.learnable) LearnTrait(t),
  ];
  return (all[rng.nextInt(all.length)], Spend.values[rng.nextInt(4)]);
}

void main() {
  test('どんな過ごし方でも1年が終わる', () {
    for (var s = 0; s < 500; s++) {
      live(s, anything);
    }
  });

  test('考えて過ごすほうが、でたらめより勝つ', () {
    (double, double, double, double) sum(Style style) {
      var win = 0, last = 0, qualified = 0, traits = 0;
      const n = 1500;
      for (var s = 0; s < n; s++) {
        final c = live(s, style);
        if (c.records[1].rank == 1) win++;
        if (c.records.last.rank == 1) last++;
        if (c.qualified) qualified++;
        traits += c.hero.traits.length;
      }
      return (win / n * 100, last / n * 100, qualified / n * 100, traits / n);
    }

    final a = sum(careful), b = sum(reckless);
    // ignore: avoid_print
    print('夏の優勝・春の優勝・全国出場（%）・特性の数: 考えて $a / でたらめ $b');
    expect(a.$1, greaterThan(b.$1));
    expect(a.$2, greaterThan(b.$2 * 1.3));
    expect(a.$3, greaterThan(b.$3));
    expect(a.$2, inInclusiveRange(8, 45));
    expect(a.$4, inInclusiveRange(1.5, 6));
  });

  test('特性が6つあるときは、1つ手放して受け取る', () {
    final c = Career(Hero.roll(Random(1)).first, random: Random(1));
    c.advance();
    c.hero.traits.addAll(Trait.values.take(6));
    c.offer(Trait.fatherLine);
    expect(c.beats.first.options.length, 7);
    c.advance(0);
    expect(c.hero.traits.length, 6);
    expect(c.hero.traits.first, Trait.fatherLine);
  });

  test('課題は3回で乗り越え、力か技のどちらかを選ぶ', () {
    for (final pick in [0, 1]) {
      final c = Career(Hero.roll(Random(1)).first, random: Random(1));
      c.advance();
      final issue = Issue(Ability.wedge);
      c.issues.add(issue);
      for (var i = 0; i < 2; i++) {
        c.playMonth(FaceIssue(issue), Spend.rest);
        while (c.beats.isNotEmpty) {
          c.advance(c.beats.first.options.isEmpty ? null : 0);
        }
        c.issues.removeWhere((x) => x != issue);
      }
      final before = c.hero[Ability.wedge];
      c.playMonth(FaceIssue(issue), Spend.rest);
      expect(c.issues, isNot(contains(issue)));
      while (c.beats.first.options.isEmpty) {
        c.advance();
      }
      c.advance(pick);
      if (pick == 0) {
        expect(c.hero[Ability.wedge], greaterThan(before + 7));
      } else {
        expect(c.hero.traits, contains(Trait.highStop));
      }
    }
  });
}
