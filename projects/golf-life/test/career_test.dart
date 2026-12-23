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

/// 数えもの。自分で戦った大会の数と、月を選んだ回数。
int fullPlays = 0, taps = 0;
void Function(Career)? watch;

/// 1つの人生を最後まで。[save] なら、毎月いちど書き出して読み直す。
Career live(int seed, Style style, {bool save = false, bool quit = false, bool skip = false, bool female = false, Legacy? parent}) {
  final rng = Random(seed), hero = Hero.roll(rng)[seed % 3]..female = female;
  if (parent != null) hero.inherit(parent, pupil: !parent.child, gift: parent.traits.isEmpty ? null : Trait.values[parent.traits.first]);
  var c = Career(hero, random: Random(seed));
  var guard = 0;
  while (!c.over || c.beats.isNotEmpty) {
    expect(guard++ < 6000, isTrue, reason: '人生が終わらない');
    if (c.beats.isNotEmpty) {
      final b = c.beats.first, n = b.options.length;
      expect(b.title, isNotEmpty);
      expect(b.text, isNotEmpty);
      // 教える道は、受からないまま10年たったら選ぶ
      final giveUp = b.options.isNotEmpty && b.options.last == roadOptions.last;
      c.advance(n == 0
          ? null
          : giveUp
              ? (quit || c.year >= 10 ? n - 1 : rng.nextInt(max(1, n - 1)))
              : b.options.last == retireOption
                  ? (rng.nextDouble() < .06 ? 1 : 0)
                  : rng.nextInt(n));
      watch?.call(c);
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
      if (skip && c.pro && c.next.$2 >= 2) {
        c.playUntilEvent(p, s);
      } else {
        c.playMonth(p, s);
      }
      if (c.tournament != null) fullPlays++;
      taps++;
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

int _passedAt(Career c) => c.records.where((r) => r.event == finalTest && r.passed).firstOrNull?.age ?? 99;

void main() {
  test('プロの一生は、考えて過ごすほど実る', () {
    double run(String name, Style style, {bool female = false}) {
      const n = 200;
      fullPlays = taps = 0;
      var beats = 0;
      watch = (_) => beats++;
      final lives = [for (var s = 0; s < n; s++) live(s, style, skip: true, female: female)];
      watch = null;
      final pros = lives.where((c) => c.pro && _passedAt(c) < 30).toList();
      double mean(num Function(Career) f) => pros.map(f).reduce((a, b) => a + b) / pros.length;
      double rate(bool Function(Career) f) => pros.where(f).length / pros.length * 100;
      final wins = mean((c) => c.wins);
      // ignore: avoid_print
      print('$name: プロ ${pros.length} / 国内優勝 ${wins.toStringAsFixed(1)}（0勝 ${rate((c) => c.wins == 0).round()}% 10勝以上 ${rate((c) => c.wins >= 10).round()}%）'
          ' / 海外優勝あり ${rate((c) => c.majors > 0).round()}% 海外出場あり ${rate((c) => c.bestMajor != null).round()}%'
          ' / 国内に上がる ${rate((c) => c.records.any((r) => r.event.tier == EventTier.main)).round()}% その年 ${mean((c) => (c.records.where((r) => r.event.tier == EventTier.main).firstOrNull?.age ?? 40)).toStringAsFixed(1)}歳'
          ' / 引退 ${mean((c) => c.age).toStringAsFixed(1)}歳 賞金 ${mean((c) => c.earned).round()}万 残り ${mean((c) => c.money).round()}万 結婚 ${rate((c) => c.married).round()}% 子 ${rate((c) => c.hasChild).round()}%'
          ' / 親の型 ${[for (var k = 0; k < 4; k++) lives.where((c) => c.legacy.kind == k).length]}'
          ' / 1人あたり 月の選択 ${taps ~/ n} 場面 ${beats ~/ n} 自分で戦う大会 ${(fullPlays / n).toStringAsFixed(1)}');
      for (final (lo, hi) in [(18, 22), (23, 27), (28, 32), (33, 37), (38, 42), (43, 50)]) {
        final r = [for (final c in pros) ...c.records.where((r) => r.event.tier == EventTier.main && r.age >= lo && r.age <= hi)];
        // ignore: avoid_print
        if (r.isNotEmpty) print('   $lo-$hi歳 国内 ${r.length} 優勝 ${(r.where((x) => x.rank == 1).length / r.length * 100).toStringAsFixed(1)}% 平均順位 ${(r.map((x) => x.rank).reduce((a, b) => a + b) / r.length).toStringAsFixed(1)}');
      }
      return wins;
    }

    final a = run('考えて', careful), b = run('でたらめ', reckless);
    run('いろいろ', anything);
    run('考えて・女子', careful, female: true);
    expect(a, greaterThan(b * 1.5));
  });

  test('どんな過ごし方でも、途中で保存しても、終わりまで行ける', () {
    for (var s = 0; s < 300; s++) {
      final c = live(s, anything, save: s.isEven, quit: s % 5 == 0, skip: s % 3 == 0, female: s % 4 < 2);
      expect(c.ending == Ending.pro, c.records.any((r) => r.passed && r.event == finalTest));
      expect(c.age, inInclusiveRange(33, 50));
    }
  });

  test('考えて過ごすほうが、プロに近い', () {
    (double, double) sum(String name, Style style) {
      const n = 400;
      final lives = [for (var s = 0; s < n; s++) live(s, style)];
      double rate(bool Function(Career) f) => lives.where(f).length / n * 100;
      bool won(Career c, Event e) => c.records.any((r) => r.event == e && r.rank == 1);
      double mean(num Function(Career) f) => lives.map(f).reduce((a, b) => a + b) / n;
      final first = rate((c) => _passedAt(c) == 17);
      // ignore: avoid_print
      print('$name: 現役合格 ${first.round()}% / 19歳まで ${rate((c) => _passedAt(c) <= 19).round()}% / いつか ${rate((c) => _passedAt(c) < 99).round()}%'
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
