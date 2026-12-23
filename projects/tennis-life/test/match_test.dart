import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';

import 'opponents.dart';

TennisMatch play(int seed, Player hero, Opponent foe, Choice Function(Moment) pick) {
  final m = TennisMatch(hero, foe, random: Random(seed));
  var guard = 0;
  while (m.winner == null) {
    expect(guard++ < 500, isTrue, reason: '試合が終わらない');
    m.moment == null ? m.playGame() : m.choose(pick(m.moment!));
  }
  return m;
}

Choice best(Moment m) => m.choices.reduce((a, b) => a.percent >= b.percent ? a : b);
Choice worst(Moment m) => m.choices.reduce((a, b) => a.percent <= b.percent ? a : b);

void main() {
  test('スコアはテニスとして正しく終わり、勝負どころは3〜5回', () {
    final counts = <int, int>{};
    for (final hero in heroes) {
      for (final foe in opponents) {
        for (var s = 0; s < 300; s++) {
          final m = play(s, hero, foe, best);
          expect(m.sets.length, inInclusiveRange(2, 3));
          for (final (a, b) in m.sets) {
            final hi = max(a, b), lo = min(a, b);
            expect((hi == 6 && lo <= 4) || (hi == 7 && (lo == 5 || lo == 6)), isTrue, reason: '$a-$b');
          }
          final last = m.sets.last;
          expect(m.winner == Side.me, last.$1 > last.$2);
          expect(m.decisions.length, inInclusiveRange(3, 5));
          counts[m.decisions.length] = (counts[m.decisions.length] ?? 0) + 1;
        }
      }
    }
    // ignore: avoid_print
    print('勝負どころの回数: $counts');
  });

  test('選び方で勝率が変わる。どの型にも勝ち目があり、必勝の型はない', () {
    for (final hero in heroes) {
      for (final foe in opponents) {
        double rate(Choice Function(Moment) f) =>
            [for (var s = 0; s < 1000; s++) play(s, hero, foe, f)].where((m) => m.winner == Side.me).length / 1000;
        final good = rate(best), poor = rate(worst);
        // ignore: avoid_print
        print('${hero.style.label.ja} 対 ${foe.player.name.ja}: よい選択 $good / 悪い選択 $poor');
        expect(good - poor, greaterThan(.08));
        expect(good, inInclusiveRange(.2, .92));
      }
    }
  });

  test('決め技は1試合に1回、同じ打ち方は読まれて成功率が下がる', () {
    for (var s = 0; s < 200; s++) {
      final m = play(s, heroes.first, opponents.first, (m) => m.choices.last);
      expect(m.decisions.where((d) => d.choice.special).length, 1);
    }
    final m = TennisMatch(heroes.first, opponents.first, random: Random(1));
    while (m.moment == null) {
      m.playGame();
    }
    final shot = m.moment!.choices.first;
    final before = m.percentOf(shot.shot, 0);
    m.choose(shot);
    expect(m.percentOf(shot.shot, 0), lessThan(before));
  });

  test('場面の表：選択肢は3つで、向き不向きの数とそろっている', () {
    for (final s in scenes) {
      expect(s.options.toSet().length, 3);
      expect(s.edge.length, 3);
    }
    for (final h in heroes) {
      expect(h.abilities.reduce((a, b) => a + b), 488);
    }
  });
}
