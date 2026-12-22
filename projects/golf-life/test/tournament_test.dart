import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/game/tournament.dart';
import 'package:golf_life/text.dart';

typedef Pick = Choice Function(Tournament t);

Tournament play(int seed, Golfer hero, Event event, Pick pick) {
  final t = Tournament(hero, event, random: Random(seed));
  var guard = 0;
  while (t.outcome == null) {
    expect(guard++ < 200, isTrue, reason: '大会が終わらない');
    t.moment == null ? t.step() : t.choose(pick(t));
  }
  return t;
}

Choice _min(Tournament t, num Function(Choice) f) => t.moment!.choices.reduce((a, b) => f(a) <= f(b) ? a : b);

Choice wise(Tournament t) => _min(t, (c) => c.expected);
Choice poor(Tournament t) => _min(t, (c) => -c.expected);
Choice safest(Tournament t) => _min(t, (c) => -c.percent);
Choice boldest(Tournament t) => _min(t, (c) => c.option.good * 10 - c.option.bad);

void main() {
  test('大会は正しく終わり、勝負どころは予選落ちで2回、ほかは3〜5回（プレーオフは別）', () {
    final counts = <int, int>{};
    for (final hero in heroes) {
      for (final event in events) {
        for (var s = 0; s < 300; s++) {
          final t = play(s, hero, event, wise);
          if (t.outcome == Outcome.missedCut) {
            expect(t.day, 2);
            expect(t.decisions.length, 2);
          } else {
            expect((t.day, t.hole), (4, 18));
            expect(t.decisions.where((d) => d.moment.when != playoffLabel).length, inInclusiveRange(3, 5));
            expect(t.entrants, contains(t.me));
          }
          if (t.outcome == Outcome.won) expect(t.rankOf(t.me), 1);
          if (t.outcome == Outcome.finished) expect(t.rankOf(t.me), greaterThan(1));
          final when = t.decisions.map((d) => d.moment.when).toSet();
          expect(when.length, t.decisions.length);
          counts[t.decisions.length] = (counts[t.decisions.length] ?? 0) + 1;
        }
      }
    }
    // ignore: avoid_print
    print('勝負どころの回数: $counts');
  });

  test('最終ホールの見出しどおりの結果で優勝する', () {
    var seen = 0;
    for (var s = 0; s < 1500; s++) {
      final t = Tournament(heroes[s % 4], events[0], random: Random(s));
      while (t.outcome == null) {
        if (t.moment == null) {
          t.step();
          continue;
        }
        final last = t.day == 4 && t.hole == 17;
        final win = -t.gap - 1;
        final d = t.choose(wise(t));
        if (!last) continue;
        seen++;
        if (d.delta <= win) expect(t.outcome, Outcome.won);
        if (d.delta == win + 1) expect(t.moment?.title, titlePlayoff);
        if (d.delta > win + 1) expect(t.outcome, Outcome.finished);
      }
    }
    expect(seen, greaterThan(100));
  });

  test('選び方で結果が変わり、どの選手にも勝ち目がある', () {
    for (final event in events) {
      for (final hero in heroes) {
        (double, double) rate(Pick f) {
          final all = [for (var s = 0; s < 1500; s++) play(s, hero, event, f).outcome];
          return (all.where((o) => o == Outcome.won).length / 15, all.where((o) => o == Outcome.missedCut).length / 15);
        }

        final a = rate(wise), b = rate(poor), c = rate(safest), d = rate(boldest);
        String f((double, double) r) => '優勝${r.$1.toStringAsFixed(1)}% 予選落ち${r.$2.toStringAsFixed(0)}%';
        // ignore: avoid_print
        print('${event.name} ${hero.name}: 得な手 ${f(a)} / 損な手 ${f(b)} / 安全 ${f(c)} / 攻め ${f(d)}');
        expect(a.$1, greaterThan(b.$1 * 1.25));
        expect(a.$2, lessThan(b.$2));
        expect(a.$1, inInclusiveRange(3, 45));
      }
    }
  });

  test('重圧と風で下がり、心の強さで軽くなる', () {
    final t = Tournament(heroes[3], events[0], random: Random(1));
    final attack = scenes.first.options.first, safe = scenes.first.options.last;
    expect(t.percentOf(attack, 10), lessThan(t.percentOf(attack, 0)));
    expect(t.percentOf(attack, 0) - t.percentOf(attack, 10), greaterThan(t.percentOf(safe, 0) - t.percentOf(safe, 10)));
    t.wind = 0;
    final calm = t.percentOf(attack, 0);
    t.wind = 3;
    expect(t.percentOf(attack, 0), lessThan(calm));
  });

  test('場面と文の表がそろっている', () {
    // 能力が全部同じ選手なら、どの場面でも攻める手と守る手の損得が近い
    for (final s in scenes) {
      final t = Tournament(heroes[3], events[0], random: Random(1))
        ..wind = 1
        ..form = 0;
      final e = [for (final o in s.options) Choice(o, '', t.percentOf(o, 3)).expected];
      expect(e.reduce(max) - e.reduce(min), lessThan(.45), reason: '${s.id} $e');
    }
    expect(sceneTexts.keys.toSet(), scenes.map((s) => s.id).toSet());
    expect(abilityLabels.length, Ability.values.length);
    for (final s in scenes) {
      expect(sceneTexts[s.id]!.$2.length, s.options.length, reason: s.id);
      expect(s.options.any((o) => o.good <= -1), isTrue, reason: '${s.id} に縮める手がない');
      // 同じ能力を使う手どうしで、見返りも失敗も成功しやすさも負けている手を置かない
      for (final a in s.options) {
        for (final b in s.options) {
          if (a == b || a.ability != b.ability) continue;
          expect(a.good >= b.good && a.bad >= b.bad && a.base <= b.base, isFalse, reason: '${s.id} に選ぶ意味のない手がある');
        }
      }
      for (final o in s.options) {
        expect(o.good, lessThan(o.bad));
      }
    }
    // 2打差を追う最終ホールに出せる場面がある
    expect(scenes.any((s) => s.options.any((o) => o.good == -2)), isTrue);
    for (final h in heroes) {
      expect(h.abilities.reduce((a, b) => a + b), 744);
    }
  });
}
