import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/people.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/game/tally.dart';
import 'package:tennis_life/game/tour.dart';
import 'package:tennis_life/l10n.dart';

import 'opponents.dart';
import 'readers.dart';

void main() {
  test('組み立ての相性は、どれも2つに強く2つに弱い', () {
    for (final s in Scheme.values) {
      expect(s.beats.toSet().length, 2);
      expect(s.beats, isNot(contains(s)));
      expect(Scheme.values.where((o) => o.beats.contains(s)).length, 2);
      for (final o in s.beats) {
        expect(o.beats, isNot(contains(s)));
      }
    }
    for (final h in heroes) {
      expect(h.abilities.reduce((a, b) => a + b), 488);
    }
  });

  test('何が効いたかの内訳は、全部足すと取った点に合う。スキルと必殺技を持つと、その分が出る', () {
    (double, double) of(Map<Skill, int> skills, Map<Shot, int> stages) {
      var skill = 0.0, art = 0.0, luck = 0.0;
      for (var i = 0; i < 300; i++) {
        final m = TennisMatch(heroes[i % 4], opponents[i % opponents.length], random: Random(i), skills: skills, signatures: stages.keys.toList(), stages: stages);
        final (p, _, _) = playBy(m, best);
        expect(m.worth.fold(0.0, (a, b) => a + b), closeTo(m.tally.at(Side.me, Stat.points) - p / 2, 1e-6));
        luck += m.worth[Part.luck.index] / 300;
        if (i >= 60) continue;
        skill += m.worth[Part.skill.index] / 60;
        art += m.worth[Part.art.index] / 60;
      }
      // 運の分は、ならせば0に近い。大きく寄るなら、内訳が試合の計算と合っていない
      // ignore: avoid_print
      print('流れと運の平均 $luck');
      expect(luck.abs(), lessThan(1));
      return (skill, art);
    }

    final none = of(const {}, const {}), full = of({for (final k in Skill.values) k: 3}, {Shot.values.firstWhere((s) => s.signature): 2});
    // ignore: avoid_print
    print('スキル・必殺技の分: なし $none 全部 $full');
    expect(none.$1, 0);
    expect(full.$1, greaterThan(1));
    expect(full.$2, greaterThan(none.$2 + .5));
  });

  test('伸ばした能力は、その場面の数字に出る。ほかの場面の数字は下がらない', () {
    MatchStats play(Ability a, int up) {
      final h = heroes[3], t = MatchStats(), me = Player(h.name, h.style, [for (final (i, v) in h.abilities.indexed) v + (i == a.index ? up : 0)]);
      for (var i = 0; i < 150; i++) {
        final m = TennisMatch(me, Opponent(heroes[i % 4], Surface.hard, const Say('', ''), const Say('', ''), id: i % 40), random: Random(i));
        playBy(m, (m) => best(m).copy(serve: 1));
        t.merge(m.tally);
      }
      return t;
    }

    const s = Side.me;
    final plain = play(Ability.serve, 0), serve = play(Ability.serve, 30), back = play(Ability.returning, 30), fore = play(Ability.forehand, 30);
    expect(serve.at(s, Stat.aces), greaterThan(plain.at(s, Stat.aces) * 1.7));
    expect(serve.at(s, Stat.doubles), lessThan(plain.at(s, Stat.doubles)));
    expect(serve.served(s), greaterThan(plain.served(s) + .03));
    expect(serve.returned(s), closeTo(plain.returned(s), .03));
    expect(back.returned(s), greaterThan(plain.returned(s) + .025));
    expect(back.at(Side.foe, Stat.aces), lessThan(plain.at(Side.foe, Stat.aces) * .6));
    expect(fore.wonOn(s, Stat.onFore), greaterThan(plain.wonOn(s, Stat.onFore) + .05));
    expect(fore.wonOn(s, Stat.onBack), closeTo(plain.wonOn(s, Stat.onBack), .04));
  });

  test('2本目のサーブで取る割合は、実際のテニスに近い', () {
    final t = MatchStats();
    for (var i = 0; i < 400; i++) {
      final m = TennisMatch(heroes[i % 4], opponents[i % opponents.length], random: Random(i));
      playBy(m, i.isEven ? best : loose);
      t.merge(m.tally);
    }
    for (final s in Side.values) {
      // ignore: avoid_print
      print('$s 1本目 ${t.firstWon(s).toStringAsFixed(2)} 2本目 ${t.secondWon(s).toStringAsFixed(2)}');
      expect(t.secondWon(s), inInclusiveRange(.42, .56));
      expect(t.firstWon(s), greaterThan(t.secondWon(s) + .1));
    }
  });

  test('スコアはテニスとして正しく終わり、手を止める回数は多すぎない', () {
    var points = 0, benches = 0, keys = 0, n = 0;
    for (final hero in heroes) {
      for (final foe in opponents) {
        for (var s = 0; s < 200; s++) {
          final m = TennisMatch(hero, foe, random: Random(s));
          final (p, b, k) = playBy(m, s.isEven ? best : loose);
          points += p;
          benches += b;
          keys += k;
          n++;
          expect(m.sets.length, inInclusiveRange(2, 3));
          for (final (a, b) in m.sets) {
            final hi = max(a, b), lo = min(a, b);
            expect((hi == 6 && lo <= 4) || (hi == 7 && (lo == 5 || lo == 6)), isTrue, reason: '$a-$b');
          }
          expect(m.winner == Side.me, m.sets.last.$1 > m.sets.last.$2);
          expect(m.goLeft, inInclusiveRange(0, 2));
          expect(k, lessThanOrEqualTo(6));
          expect(m.leaned.length, p ~/ 35);
        }
      }
    }
    // ignore: avoid_print
    print('1試合: 点 ${points / n} ベンチ ${benches / n} 大事な1点 ${keys / n}');
    expect(benches / n, inInclusiveRange(5, 9));
    expect(keys / n, inInclusiveRange(3, 6));
  });

  test('読めば勝てる。替えなければ苦しい。格上には、読めても負ける', () {
    (double, double, double, double) rates(double diff) {
      double rate(Reader? r) {
        var won = 0;
        for (var i = 0; i < 1500; i++) {
          final hero = heroes[i % 4], pro = Roster(i, hero.style).near(64, Random(i), const {}, 0), at = Surface.values[i % 3];
          final m = TennisMatch(hero, pro.on(at, const Say('', ''), hero.overall + diff - pro.on(at, const Say('', ''), 0).player.overall), random: Random(i));
          r == null ? m.playOut() : playBy(m, r);
          if (m.winner == Side.me) won++;
        }
        return won / 1500;
      }

      final r = (rate(best), rate(loose), rate(keep), rate(null));
      // ignore: avoid_print
      print('力の差 ${-diff}: 読む ${r.$1.toStringAsFixed(2)} 適当 ${r.$2.toStringAsFixed(2)} 替えない ${r.$3.toStringAsFixed(2)} 結果だけ ${r.$4.toStringAsFixed(2)}');
      return r;
    }

    final (even, loosely, still, auto) = rates(0);
    expect(even, inInclusiveRange(.72, .88));
    expect(even - loosely, greaterThan(.12));
    expect(loosely - still, greaterThan(.1));
    expect(auto, inInclusiveRange(loosely, even), reason: '結果だけの試合は、読む人と読まない人の間');
    final (above, _, hard, _) = rates(8);
    expect(above, inInclusiveRange(.24, .45), reason: '格上には、読めても半分は負ける。弱い所を突く練習をして五分に近づく');
    expect(hard, greaterThan(.02));
    expect(rates(-8).$3, lessThan(.9), reason: '格下でも、替えなければ落とすことがある');
  });

  test('うわさの当たりやすさはコーチで違い、一人だと相手のふだんの手も分からない', () {
    double miss(Coach? c) => [for (var i = 0; i < 2000; i++) TennisMatch(heroes.first, opponents.first, random: Random(i), coach: c)].where((m) => m.rumor != m.opponent.weak).length / 2000;
    expect(miss(Coach.mira), lessThan(miss(Coach.dante) - .1));
    expect(miss(Coach.dante), lessThan(miss(Coach.alone) - .1));
    expect(TennisMatch(heroes.first, opponents.first, coach: Coach.alone).tip, isNull);
    expect(TennisMatch(heroes.first, opponents.first, coach: Coach.yuna).tip, opponents.first.usual);
  });

  test('決め技は、組み立てに合うものが先に出て、同じものは続けない', () {
    for (var i = 0; i < 60; i++) {
      final m = TennisMatch(heroes.first, opponents.first, random: Random(i), signatures: [Shot.runningWinner, Shot.fingertip, Shot.twentyBalls]);
      final used = <Shot>[];
      while (m.winner == null) {
        if (m.bench) m.sit(const Tactic(scheme: Scheme.net));
        if (m.drawPoint() case final p?) {
          m.settle(p);
        } else if (m.moment case final k?) {
          if (k.shot case final s?) used.add(s);
          m.settle(m.drawKey(go: k.shot != null));
        }
      }
      expect(used.firstOrNull, anyOf(isNull, Shot.fingertip));
      expect(used.toSet().length, used.length);
    }
  });

  test('相手の組み立ては6点見るまで分からず、同じ側をねらい続けると待たれる', () {
    final m = TennisMatch(heroes.first, opponents.first, random: Random(4));
    expect(m.drawPoint(), isNull, reason: '作戦を決めるまで始まらない');
    m.sit(const Tactic(aim: Target.back));
    expect(m.read, isNull);
    for (var i = 0; i < 6; i++) {
      m.settle(m.drawPoint() ?? m.drawKey(go: false));
    }
    expect(m.read, m.foePlan);
    var waited = false;
    for (var s = 0; s < 20; s++) {
      final m = TennisMatch(heroes.first, opponents.first, random: Random(s));
      while (m.winner == null) {
        if (m.bench) m.sit(const Tactic(aim: Target.back));
        m.settle(m.drawPoint() ?? m.drawKey(go: false));
        waited |= m.cover == Target.back;
      }
    }
    expect(waited, isTrue);
  });

  test('点の理由は、日英とも必ず文になる', () {
    for (final why in Why.values) {
      for (final my in Scheme.values) {
        for (final foe in Scheme.values) {
          for (final won in [true, false]) {
            for (final aim in Target.values) {
              final s = reasonOf(why, won, serving: won, my: Tactic(scheme: my, aim: aim), foe: foe, habit: Habit.impatient, skill: Skill.values.first);
              expect(s.ja.isNotEmpty && s.en.isNotEmpty, isTrue);
            }
          }
        }
      }
    }
  });

  test('覚えたスキルは、試合の言葉に出る。磨くほど多く、うるさくはならない', () {
    double heard(int step) {
      var said = 0;
      for (var s = 0; s < 60; s++) {
        final m = TennisMatch(heroes.first, opponents.first, random: Random(s), skills: {if (step > 0) Skill.forehandBold: step});
        while (m.winner == null) {
          if (m.bench) m.sit(const Tactic());
          final p = m.drawPoint() ?? m.drawKey(go: false);
          if (p.text.ja.contains(Skill.forehandBold.label.ja)) said++;
          m.settle(p);
        }
      }
      return said / 60;
    }

    final (none, one, three) = (heard(0), heard(1), heard(3));
    expect(none, 0);
    expect(one, inInclusiveRange(1, 6));
    expect(three, inInclusiveRange(one, 14));
  });
}
