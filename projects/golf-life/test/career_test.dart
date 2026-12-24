import 'dart:convert';
import 'dart:io';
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
      t.choose(m.choices.reduce((a, b) => v(a) <= v(b) ? a : b), withFocus: t.focus > 0 && t.day == t.lastDay);
    } else {
      t.step();
    }
  }
}

/// 数えもの。自分で戦った大会の数と、月を選んだ回数。
int fullPlays = 0, taps = 0;
void Function(Career)? watch;

/// 1つの人生を最後まで。[save] なら、毎月いちど書き出して読み直す。
Career live(int seed, Style style, {bool save = false, bool quit = false, bool female = false, Legacy? parent}) {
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
      c.advance(n == 0
          ? null
          : b.title == crossTitle && quit && c.road != Road.student
              ? n - 1
              : b.title == crossTitle && style == careful
                  ? _cross(c, b)
                  : b.title == lastTryTitle && style == careful
                      ? 0
                      : rng.nextInt(n));
      watch?.call(c);
    } else if (c.tournament != null) {
      fullPlays++;
      _tournament(c.tournament!);
      c.finishTournament();
    } else {
      if (save) {
        final j = jsonEncode(c.toJson());
        c = Career.fromJson(jsonDecode(j) as Map<String, dynamic>, random: Random(guard));
        expect(jsonEncode(c.toJson()), j);
      }
      expect(c.gradeLabel, isNotEmpty);
      if (c.seasonal) {
        c.canRetire && rng.nextDouble() < (!c.touring ? (c.age >= 40 ? .3 : .03) : c.age >= 42 ? .4 : c.onMain ? .02 : .1) ? c.retire() : c.decide(season(c, style, rng));
      } else {
        expect(c.suggestions.length, 3);
        for (final (_, s, _) in c.suggestions) {
          expect(c.spends, contains(s));
        }
        final (p, s) = style(c, rng);
        c.playMonth(p, s);
      }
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

/// 考える人の分かれ道。いまの自分に合う道を選び、夢をあきらめない。
int _cross(Career c, Beat b) {
  const best = [Way.trainee, Way.dive, Way.guard, Way.surgery, Way.less, Way.again, Way.rebuild];
  for (final w in best) {
    final i = b.options.indexWhere((o) => o.startsWith(w.label));
    if (i >= 0) return i;
  }
  return 0;
}

/// 季節の決断。考える人は、疲れと順位を見て決める。
Stance season(Career c, Style style, Random rng) {
  final s = c.stances;
  expect(s.toSet().length, 3);
  if (style != careful) return s[style == reckless ? 0 : rng.nextInt(3)];
  final tired = c.fatigue >= 5;
  final want = switch (c.quarter) {
    Quarter.off => tired ? [Stance.ease, Stance.homeWinter] : [if (c.age < 26 && c.waves.isEmpty) Stance.remodel, Stance.tutor, Stance.south, Stance.rivalCamp, Stance.weak],
    Quarter.early => c.touring ? [Stance.scout, c.fatigue <= 1 ? Stance.steady : Stance.few] : [Stance.camp],
    Quarter.middle => c.touring ? [if (c.fatigue <= 4) Stance.abroad, Stance.kid, Stance.train] : [tired ? Stance.family : Stance.camp],
    Quarter.late => c.touring ? [Stance.allIn, c.moneyRank <= c.lineRank ? Stance.rest : tired ? Stance.hold : Stance.push] : [Stance.test],
  };
  return want.where(s.contains).firstOrNull ?? s[1];
}

int _passedAt(Career c) => c.records.where((r) => r.event == finalTest && r.passed).firstOrNull?.age ?? 99;

void main() {
  test('プロの一生は、考えて過ごすほど実る', () {
    double run(String name, Style style, {bool female = false, int gen = 0}) {
      final n = int.parse(Platform.environment['N'] ?? '80');
      fullPlays = taps = 0;
      var beats = 0;
      watch = (_) => beats++;
      Legacy? parent(int s, int g) => g == 0 ? null : live(s + g * 7919, style, parent: parent(s, g - 1)).legacy;
      final parents = [for (var s = 0; s < n; s++) parent(s, gen)];
      fullPlays = taps = beats = 0;
      final lives = [for (var s = 0; s < n; s++) live(s, style, female: female, parent: parents[s])];
      double all(bool Function(Career) f, [bool Function(Career)? of]) {
        final base = lives.where(of ?? (_) => true);
        return base.isEmpty ? 0 : base.where(f).length / base.length * 100;
      }
      bool main(Career c) => c.history.any((x) => x[1] == 1);
      // ignore: avoid_print
      print('$name: 道のり プロ ${all((c) => c.pro).round()}% → 国内 ${all(main, (c) => c.pro).round()}% → 1勝 ${all((c) => c.wins > 0, main).round()}%（全体 ${all((c) => c.wins > 0).toStringAsFixed(1)}%）'
          ' / 復活 ${all((c) => c.waves.any((w) => w[2] >= 0), (c) => c.waves.isNotEmpty).round()}% 決着 ${all((c) => c.settled).round()}%'
          ' / アマ日本一 ${all((c) => c.highs.any((x) => x[1] == High.amateur.index)).round()}% 教え子 ${all((c) => c.pupil.isNotEmpty).round()}% うちプロ ${all((c) => c.highs.any((x) => x[1] == High.pupilPro.index), (c) => c.pupil.isNotEmpty).round()}%'
          ' / 分かれ道 ${(lives.fold(0, (a, c) => a + c.ways.length) / n).toStringAsFixed(1)} 名場面 ${(lives.fold(0, (a, c) => a + c.highs.length) / n).toStringAsFixed(1)}（1つ以下 ${all((c) => c.highs.length < 2).round()}%）'
          ' / 選択 ${taps ~/ n} 場面 ${beats ~/ n} 自分で戦う ${(fullPlays / n).toStringAsFixed(1)} 終わり ${(lives.fold(0, (a, c) => a + c.age) / n).toStringAsFixed(1)}歳');
      if (gen > 0) return 0;
      watch = null;
      final pros = lives.where((c) => c.pro).toList();
      double mean(num Function(Career) f) => pros.map(f).reduce((a, b) => a + b) / pros.length;
      double rate(bool Function(Career) f) => pros.where(f).length / pros.length * 100;
      final wins = mean((c) => c.wins);
      // ignore: avoid_print
      print('$name: プロ ${pros.length} / 国内優勝 ${wins.toStringAsFixed(1)}（0勝 ${rate((c) => c.wins == 0).round()}% 10勝以上 ${rate((c) => c.wins >= 10).round()}%）'
          ' / 海外優勝あり ${rate((c) => c.majors > 0).round()}% 海外出場あり ${rate((c) => c.bestMajor != null).round()}%'
          ' / 国内に上がる ${rate((c) => c.history.any((x) => x[1] == 1)).round()}% その年 ${mean((c) => 15 + (c.history.where((x) => x[1] == 1).firstOrNull?[0] ?? 25)).toStringAsFixed(1)}歳'
          ' / どん底 ${[for (var k = 0; k < 5; k++) '$k回${rate((c) => min(4, c.waves.length) == k).round()}%'].join(' ')}'
          ' 不調 ${rate((c) => c.slumps > 0).round()}% けが ${rate((c) => c.hurts > 0).round()}% 復活 ${rate((c) => c.waves.any((w) => w[2] >= 0)).round()}%（優勝で ${rate((c) => c.waves.any((w) => w[3] == 1)).round()}%）'
          ' / 芯 ${mean((c) => c.hero.traits.length).toStringAsFixed(1)} 決着 ${rate((c) => c.settled).round()}% 氷室 ${mean((c) => c.duels[0][0]).toStringAsFixed(1)}勝${mean((c) => c.duels[0][1]).toStringAsFixed(1)}敗'
          ' / 引退 ${mean((c) => c.age).toStringAsFixed(1)}歳 賞金 ${mean((c) => c.earned).round()}万 残り ${mean((c) => c.money).round()}万 結婚 ${rate((c) => c.married).round()}% 子 ${rate((c) => c.hasChild).round()}%'
          ' / 親の型 ${[for (var k = 0; k < 4; k++) lives.where((c) => c.legacy.kind == k).length]}'
          ' / 1人あたり 月の選択 ${taps ~/ n} 場面 ${beats ~/ n} 自分で戦う大会 ${(fullPlays / n).toStringAsFixed(1)}');
      for (final (lo, hi) in [(18, 22), (23, 27), (28, 32), (33, 37), (38, 42), (43, 50)]) {
        final r = [for (final c in pros) ...c.history.where((x) => x[1] == 1 && 15 + x[0] >= lo && 15 + x[0] <= hi)];
        double avg(int i) => r.map((x) => x[i]).reduce((a, b) => a + b) / r.length;
        // ignore: avoid_print
        if (r.isNotEmpty) print('   $lo-$hi歳 国内 ${r.length}年 試合 ${avg(2).toStringAsFixed(1)} 通過 ${avg(3).toStringAsFixed(1)} 年の優勝 ${avg(5).toStringAsFixed(2)} 賞金順位 ${avg(6).toStringAsFixed(1)} 残留 ${(r.where((x) => x[6] <= 60).length / r.length * 100).round()}%');
      }
      return wins;
    }

    final a = run('考えて', careful), b = run('でたらめ', reckless);
    run('いろいろ', anything);
    run('考えて・2代目', careful, gen: 1);
    run('考えて・3代目', careful, gen: 2);
    run('考えて・女子', careful, female: true);
    expect(a, greaterThan(b * 1.5));
  });

  test('どんな過ごし方でも、途中で保存しても、終わりまで行ける', () {
    for (var s = 0; s < 300; s++) {
      final c = live(s, anything, save: s.isEven, quit: s % 5 == 0, female: s % 4 < 2);
      expect(c.ending == Ending.pro, c.records.any((r) => r.passed && r.event == finalTest));
      expect(c.age, inInclusiveRange(24, 50));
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

  test('芯は、素質1つと経験2つまで。古い経験から思い出になる', () {
    final h = Hero(0, List.filled(12, 50), Shape.low, Nature.calm, Talent.wind);
    for (final t in [Trait.bigWin, Trait.windSense, Trait.rebirth, Trait.duel]) {
      h.carry(t);
    }
    expect(h.traits, [Trait.windSense, Trait.rebirth, Trait.duel]);
    expect(h.known, {Trait.bigWin});
    expect(h.powers, isNot(contains(Trait.bigWin)));
  });

  test('月ごとに過ごしていた前の版の保存を、季節の頭から続けられる', () {
    // プロになって3年目の夏の途中。特性は5つ、打ち方を直している最中
    final own = Trait.ofTalent(Hero.roll(Random(5)).first.talent);
    var c = Career(Hero.roll(Random(5)).first, random: Random(5))
      ..tournament = null
      ..beats.clear();
    final j = c.toJson()
      ..['v'] = 2
      ..['now'] = [52, 9, 1, 300, -1, 55, 0, 0, 0]
      ..['life'] = [3, 400, 2400, 20, 0, -1, 0, 0, -1, 0, 3]
      ..['yes'] = [true, false, false, false, false, false]
      ..['traits'] = [0, 4, 9, own.index, 11]
      ..['records'] = [
        [15, 31, 3, 280, 0, 5],
        [18, 37, 4, 280, 0, 9],
        [22, 49, 1, 280, 0, 4],
        [22, 51, 20, 280, 1, 4],
      ];
    for (final k in ['known', 'asked', 'season', 'log', 'trend', 'history', 'waves', 'highs', 'duels']) {
      j.remove(k);
    }
    c = Career.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
    expect(c.hero.traits, [own]);
    expect(c.hero.known, {Trait.windproof, Trait.fullSwing, Trait.coachRhythm, Trait.rivalFire});
    expect(c.duels[0], [3, 0]);
    expect((c.month, c.quarter, c.onMain), (50, Quarter.middle, true));
    expect(c.history.single.take(3), [3, 0, 1]);
    // そのまま引退まで行ける
    final rng = Random(1);
    for (var i = 0; !c.over; i++) {
      expect(i, lessThan(4000));
      if (c.beats.isNotEmpty) {
        c.advance(c.beats.first.options.isEmpty ? null : 0);
      } else if (c.tournament != null) {
        _tournament(c.tournament!);
        c.finishTournament();
      } else {
        c.decide(c.stances[rng.nextInt(3)]);
      }
    }
    expect(c.legacy.traits, contains(own.index));
  });

  test('課題は3回で乗り越え、力か技のどちらかを選ぶ', () {
    for (final pick in [0, 1]) {
      final c = Career(Hero.roll(Random(1)).first, random: Random(1))
        ..tournament = null
        ..beats.clear();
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
        expect(c.hero.known, contains(Trait.highStop));
      }
    }
  });
}
