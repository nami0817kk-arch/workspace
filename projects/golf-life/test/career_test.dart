import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/career.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/game/tournament.dart';
import 'package:golf_life/text.dart';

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

/// 1つの人生を最後まで。[save] なら、毎月いちど書き出して読み直す。
Career live(int seed, Style style, {bool save = false, bool quit = false}) {
  final rng = Random(seed);
  var c = Career(Hero.roll(rng)[seed % 3], random: Random(seed));
  var guard = 0;
  while (!c.over || c.beats.isNotEmpty) {
    expect(guard++ < 3000, isTrue, reason: '人生が終わらない');
    if (c.beats.isNotEmpty) {
      final b = c.beats.first, n = b.options.length;
      expect(b.title, isNotEmpty);
      expect(b.text, isNotEmpty);
      // 教える道は、受からないまま10年たったら選ぶ
      final giveUp = b.options.isNotEmpty && b.options.last == roadOptions.last;
      c.advance(n == 0
          ? null
          : giveUp
              ? (quit || c.year >= 10 ? 2 : rng.nextInt(2))
              : rng.nextInt(n));
    } else if (c.tournament != null) {
      _tournament(c.tournament!);
      c.finishTournament();
    } else {
      if (save) {
        final j = jsonEncode(c.toJson());
        c = Career.fromJson(jsonDecode(j) as Map<String, dynamic>, random: Random(guard));
        expect(jsonEncode(c.toJson()), j);
      }
      expect(c.gradeLabel, isNotEmpty);
      final (p, s) = style(c, rng);
      c.playMonth(p, s);
    }
    expect(c.money, greaterThanOrEqualTo(0));
    expect(c.hero.traits.length, lessThanOrEqualTo(Hero.maxTraits));
    expect(c.hero.traits.toSet().length, c.hero.traits.length);
    expect(c.issues.length, lessThanOrEqualTo(Career.maxIssues));
  }
  return c;
}

/// 次の大会に備え、課題があれば向き合い、疲れたら休む。
(Practice, Spend) careful(Career c, Random rng) {
  final need = c.next.$1.demands.reduce((a, b) => c.hero[a] <= c.hero[b] ? a : b);
  final spend = c.fatigue >= 4 ? Spend.rest : c.spends[1 + c.month % (c.spends.length - 1)];
  return (c.issues.isNotEmpty && c.prep >= 1 ? FaceIssue(c.issues.first) : TrainAbility(need), spend);
}

(Practice, Spend) reckless(Career c, Random rng) => (TrainAbility(Ability.values[rng.nextInt(12)]), Spend.rival);

(Practice, Spend) anything(Career c, Random rng) {
  final all = <Practice>[
    TrainAbility(Ability.values[rng.nextInt(12)]),
    for (final i in c.issues) FaceIssue(i),
    for (final t in c.learnable) LearnTrait(t),
  ];
  return (all[rng.nextInt(all.length)], c.spends[rng.nextInt(c.spends.length)]);
}

void main() {
  test('どんな過ごし方でも、途中で保存しても、終わりまで行ける', () {
    for (var s = 0; s < 300; s++) {
      final c = live(s, anything, save: s.isEven, quit: s % 5 == 0);
      expect(c.ending == Ending.pro, c.records.last.passed && c.records.last.event == finalTest);
    }
  });

  test('考えて過ごすほうが、プロに近い', () {
    (double, double) sum(String name, Style style) {
      const n = 1000;
      final lives = [for (var s = 0; s < n; s++) live(s, style)];
      double rate(bool Function(Career) f) => lives.where(f).length / n * 100;
      bool won(Career c, Event e) => c.records.any((r) => r.event == e && r.rank == 1);
      double mean(num Function(Career) f) => lives.map(f).reduce((a, b) => a + b) / n;
      final first = rate((c) => c.ending == Ending.pro && c.year == 2);
      // ignore: avoid_print
      print('$name: 現役合格 ${first.round()}% / 19歳まで ${rate((c) => c.ending == Ending.pro && c.year <= 4).round()}% / いつか ${rate((c) => c.ending == Ending.pro).round()}%'
          ' / 一次 ${rate((c) => c.records.any((r) => r.event == firstTest && r.month == 29 && r.passed)).round()}%'
          ' / 優勝 夏1 ${rate((c) => won(c, summerCup)).round()} 高2夏 ${rate((c) => won(c, highCup)).round()} 高2春 ${rate((c) => won(c, nationalCup2) || won(c, prefectureCup2)).round()} 高3夏 ${rate((c) => won(c, highCup2)).round()}'
          ' / 最後の力の平均 ${mean((c) => c.hero.abilities.reduce((a, b) => a + b) / 12).toStringAsFixed(1)} / 特性 ${mean((c) => c.hero.traits.length).toStringAsFixed(1)}'
          ' / 素質に気づく ${rate((c) => c.hero.traits.contains(Trait.ofTalent(c.hero.talent))).round()}%');
      return (first, rate((c) => won(c, highCup)));
    }

    final a = sum('考えて', careful), b = sum('でたらめ', reckless);
    expect(a.$1, greaterThan(b.$1 * 1.4));
    expect(a.$2, greaterThan(b.$2));
    expect(a.$1, inInclusiveRange(30, 60));
    expect(b.$1, inInclusiveRange(5, 35));
  });

  test('特性が6つあるときは、1つ手放して受け取る', () {
    final c = Career(Hero.roll(Random(1)).first, random: Random(1))..beats.clear();
    c.hero.traits.addAll(Trait.values.take(6));
    c.offer(Trait.fatherLine);
    expect(c.beats.first.options.length, 7);
    c.advance(0);
    expect(c.hero.traits.length, 6);
    expect(c.hero.traits.first, Trait.fatherLine);
  });

  test('課題は3回で乗り越え、力か技のどちらかを選ぶ', () {
    for (final pick in [0, 1]) {
      final c = Career(Hero.roll(Random(1)).first, random: Random(1))..beats.clear();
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
