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
int fullPlays = 0, taps = 0, stops = 0;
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
      if (b.stops) stops++;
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
    Quarter.late => c.touring ? [Stance.allIn, c.moneyRank <= c.lineRank ? Stance.rest : tired ? Stance.hold : Stance.push] : [Stance.back, Stance.test],
  };
  return want.where(s.contains).firstOrNull ?? s[1];
}

Hero flatHero(int n) => Hero(0, List.filled(12, n), Shape.low, Nature.sunny, Talent.touch);

int _passedAt(Career c) => c.records.where((r) => r.event == finalTest && r.passed).firstOrNull?.age ?? 99;

void main() {
  test('一生の厳しさと、代の重なり', () {
    final n = int.parse(Platform.environment['N'] ?? '400');
    double rate(Iterable<Career> l, bool Function(Career) f) => l.isEmpty ? 0 : l.where(f).length / l.length * 100;
    double mean(Iterable<Career> l, num Function(Career) f) => l.isEmpty ? 0 : l.fold<num>(0, (a, c) => a + f(c)) / l.length;
    bool main(Career c) => c.history.any((x) => x[1] == 1);
    bool high(Career c, High h) => c.highs.any((x) => x[1] == h.index);

    List<Career> run(String name, Style style, {bool female = false, List<Career>? parents}) {
      fullPlays = taps = stops = 0;
      var beats = 0;
      watch = (_) => beats++;
      final l = [for (var s = 0; s < n; s++) live(s + (parents == null ? 0 : 7919 * (parents[s].hero.gen + 1)), style, female: female, parent: parents?[s].legacy)];
      watch = null;
      final pros = l.where((c) => c.pro).toList();
      // ignore: avoid_print
      print('$name: プロ ${rate(l, (c) => c.pro).round()}%（現役 ${rate(l, (c) => _passedAt(c) == 17).round()}%） → 国内 ${rate(pros, main).round()}% → 1勝 ${rate(l.where(main), (c) => c.wins > 0).round()}%（全体 ${rate(l, (c) => c.wins > 0).toStringAsFixed(1)}%）'
          ' / どん底 ${rate(l, (c) => c.waves.isNotEmpty).round()}% うち復活 ${rate(l.where((c) => c.waves.isNotEmpty), (c) => high(c, High.rebirth)).round()}% 決着 ${rate(l, (c) => c.settled).round()}%'
          ' / アマ日本一 ${rate(l, (c) => high(c, High.amateur)).round()}% 教える道 ${rate(l, (c) => c.pupil.isNotEmpty).round()}%'
          ' / 分かれ道 ${mean(l, (c) => c.ways.length).toStringAsFixed(1)} 名場面 ${mean(l, (c) => c.highs.length).toStringAsFixed(1)}（2つ以下 ${rate(l, (c) => c.highs.length <= 2).round()}%）'
          ' / 選択 ${taps ~/ n} 場面 ${beats ~/ n}（止まる ${stops ~/ n}） 自分で戦う 全体 ${(fullPlays / n).toStringAsFixed(1)} 終わり ${mean(l, (c) => c.age).toStringAsFixed(1)}歳');
      return l;
    }

    final one = run('考えて・1代目', careful), two = run('考えて・2代目', careful, parents: one), three = run('考えて・3代目', careful, parents: two);
    final wild = run('でたらめ', reckless);
    run('いろいろ', anything);
    run('考えて・女子', careful, female: true);
    double won(List<Career> l) => rate(l, (c) => c.wins > 0);
    expect(rate(one, (c) => c.pro), inInclusiveRange(38, 62));
    expect(won(one), inInclusiveRange(2, 14));
    expect(won(three), inInclusiveRange(10, 30));
    expect(won(three), greaterThan(won(one)));
    expect(rate(one, (c) => c.pro), greaterThan(rate(wild, (c) => c.pro) * 1.5));
    // 勝てない人生にも、語れる場面が残る
    for (final l in [one, wild]) {
      expect(rate(l, (c) => c.highs.isEmpty), 0);
      expect(mean(l, (c) => c.ways.length), inInclusiveRange(3, 5.5));
    }
    // 子の力は、親がどこまで行っても底上げしない
    double start(List<Career> l) => mean(l, (c) => c.start.reduce((a, b) => a + b));
    expect(start(three), closeTo(start(one), start(one) * .05));
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('見立ては、だいたい当たる', () {
    // 「届く」と言われた年は、「まだ遠い」と言われた年より、ずっと受かる
    final ok = [0, 0, 0], all = [0, 0, 0];
    for (var s = 0; s < 150; s++) {
      final said = <int, int>{};
      watch = (c) {
        if (!c.touring && c.outlook.isNotEmpty) said[c.season] = c.outlook[0] % 3;
      };
      final c = live(s, careful);
      watch = null;
      // 同じ年に一次と最終があれば、1回と数える
      final years = <int>{};
      for (final r in c.records.where((r) => (r.event == firstTest || r.event == finalTest) && years.add((r.month + 4) ~/ 12))) {
        final x = said[(r.month + 4) ~/ 12];
        if (x == null) continue;
        all[x]++;
        if (c.records.any((q) => q.event == finalTest && q.passed && (q.month + 4) ~/ 12 == (r.month + 4) ~/ 12)) ok[x]++;
      }
    }
    // ignore: avoid_print
    print('見立て 届く・五分・遠い: ${[for (var i = 0; i < 3; i++) '${ok[i]}/${all[i]}']}');
    expect(ok[0] / max(1, all[0]), greaterThan(ok[2] / max(1, all[2])));
  });

  test('どんな過ごし方でも、途中で保存しても、終わりまで行ける', () {
    for (var s = 0; s < 300; s++) {
      final c = live(s, anything, save: s.isEven, quit: s % 5 == 0, female: s % 4 < 2);
      expect(c.ending == Ending.pro, c.records.any((r) => r.passed && r.event == finalTest));
      expect(c.age, inInclusiveRange(24, 50));
    }
  });

  test('若いうちは、力も段も下がらない', () {
    // 選んで打ち方を直した年などは下がるので、割合で見る
    var years = 0, worse = 0, marks = 0;
    for (var s = 0; s < 150; s++) {
      final power = <int, int>{}, mark = <int, List<int>>{};
      watch = (c) => power.putIfAbsent(c.age, () {
            mark[c.age] = [for (final x in Club.values) gradeOf(c.hero.club(x))];
            return c.hero.abilities.reduce((a, b) => a + b);
          });
      live(s, s.isEven ? careful : anything);
      watch = null;
      for (var a = 15; a < 29; a++) {
        if (power[a + 1] == null) break;
        years++;
        if (power[a + 1]! < power[a]! - 4) worse++;
        for (var i = 0; i < 5; i++) {
          if (mark[a + 1]![i] < mark[a]![i]) marks++;
        }
      }
      if (power[29] != null) expect(power[29]!, greaterThan(power[18]! - 30), reason: '$s');
    }
    // ignore: avoid_print
    print('下がった年 $worse/$years 段が下がった $marks回/150人');
    expect(worse / years, lessThan(.2));
    expect(marks / 150, lessThan(1.5));
  });

  test('受かったテストは、二度と受けない', () {
    var again = 0, back = 0, home = 0;
    for (var s = 0; s < 300; s++) {
      watch = (c) {
        if (c.pro && c.seasonal) expect(c.stances, isNot(contains(Stance.test)));
      };
      final c = live(s, s % 3 == 0 ? anything : careful, quit: s.isEven, save: s % 5 == 0);
      watch = null;
      for (final e in [firstTest, finalTest]) {
        final l = [for (final r in c.records) if (r.event == e) r.passed];
        expect(l.indexOf(true), anyOf(-1, l.length - 1), reason: '$s ${e.name}');
      }
      if (c.records.where((r) => r.event == finalTest).length > c.records.where((r) => r.event == firstTest).length) again++;
      if (c.records.any((r) => r.event == tourTrial)) back++;
      if (c.records.any((r) => r.event == tourTrial && r.passed)) home++;
    }
    // ignore: avoid_print
    print('一次を飛ばした $again人、予選会に出た $back人 戻れた $home人');
    expect(again, greaterThan(0));
    expect(back, greaterThan(0));
  });

  test('名前と体は、家で受け継がれ、保存しても残る', () {
    for (var s = 0; s < 200; s++) {
      final h = Hero.roll(Random(s))[s % 3]
        ..family = '高橋'
        ..given = '樹'
        ..female = s.isOdd;
      final before = h.abilities.reduce((a, b) => a + b);
      h.applyBody();
      expect(h.abilities.reduce((a, b) => a + b), before, reason: '体つきで、力の合計は変わらない');
      for (var a = 10; a < 25; a++) {
        expect(h.height(a + 1), greaterThanOrEqualTo(h.height(a)));
      }
      expect(h.height(18), h.female ? inInclusiveRange(142, 178) : inInclusiveRange(153, 191));
    }
    final c = live(3, careful);
    c.hero
      ..family = '高橋'
      ..given = '樹';
    final l = Legacy.fromJson(jsonDecode(jsonEncode(c.legacy.toJson())) as Map<String, dynamic>);
    expect(l.tree.single.take(2), ['高橋', '樹']);
    final child = Hero.roll(Random(1)).first..inherit(l, pupil: false), pupil = Hero.roll(Random(1)).first..inherit(l, pupil: true);
    expect((child.family, pupil.family), ('高橋', ''));
    // 名前の無かった版の続きは、名前だけが空で始まる
    final old = (Career(Hero.roll(Random(1)).first, random: Random(1))
          ..tournament = null
          ..beats.clear())
        .toJson()
      ..['v'] = 4
      ..remove('name')
      ..remove('body');
    expect(Career.fromJson(jsonDecode(jsonEncode(old)) as Map<String, dynamic>).hero.given, '');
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

  test('分かれ道の無い前の版の保存を、プロでも研修生でも続けられる', () {
    for (final pro in [true, false]) {
      var done = false;
      for (var s = 0; s < 60 && !done; s++) {
        Map<String, dynamic>? j;
        // 途中の1日を抜き出し、新しい版で足した項目を消す
        watch = (c) {
          if (j == null && c.beats.isEmpty && c.tournament == null && !c.over && (pro ? c.touring && c.season > c.proYear + 2 : c.road == Road.trainee && c.age >= 20)) {
            j = jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>;
          }
        };
        live(s, careful);
        watch = null;
        if (j == null) continue;
        done = true;
        j!['v'] = 3;
        (j!['now'] as List)[6] = pro ? 0 : 1;
        for (final k in ['ways', 'road', 'outlook', 'pupil', 'memories']) {
          j!.remove(k);
        }
        final c = Career.fromJson(j!, random: Random(1));
        expect((c.touring, c.seasonal), (pro, true));
        expect(c.stances.length, 3);
        final power = c.hero.abilities.reduce((a, b) => a + b);
        for (var i = 0; !c.over; i++) {
          expect(i, lessThan(4000));
          if (i == 6) expect(c.hero.abilities.reduce((a, b) => a + b), greaterThan(power * .9), reason: '続きを始めたとたんに、力がしぼんではいけない');
          if (c.beats.isNotEmpty) {
            c.advance(c.beats.first.options.isEmpty ? null : 0);
          } else if (c.tournament != null) {
            _tournament(c.tournament!);
            c.finishTournament();
          } else {
            c.decide(c.stances.first);
          }
        }
      }
      expect(done, isTrue);
    }
  });

  test('前に外した場面を決めると、乗り越えたことになる', () {
    final hero = flatHero(60);
    Tournament at(bool ok, int seed) => Tournament(hero, summerCup, random: Random(seed), past: {for (final s in scenes) s.id: (ago: 3, ok: ok, pick: 0, rival: 1)});
    double odds(bool ok) {
      final t = at(ok, 5)..choosePlan(Plan.steady);
      while (t.moment == null) {
        t.step();
      }
      expect(t.moment!.memory, memoryText(ok, 3));
      return t.moment!.choices.first.percent;
    }

    expect(odds(false), lessThan(odds(true)));
    var over = 0;
    for (var s = 0; s < 20; s++) {
      final t = at(false, s);
      _tournament(t);
      for (final d in t.decisions) {
        if (d.moment.past != null) expect(d.overcame, d.succeeded);
        if (d.overcame) over++;
      }
    }
    expect(over, greaterThan(0));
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
