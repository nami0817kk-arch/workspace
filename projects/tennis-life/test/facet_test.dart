import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/l10n.dart';

import 'season_test.dart' show playBy, best;

void main() {
  test('24の能力は、どれを磨いても勝ちが増える', () {
    double rate(Facet? f, [int n = 3000]) {
      var won = 0;
      final hero = Player(heroes[3].name, heroes[3].style, heroes[3].abilities, tilt: [for (final x in Facet.values) x == f ? 30 : 0]);
      for (var i = 0; i < n; i++) {
        final foe = Opponent(heroes[i % 4], Surface.values[i % 3], const Say('', ''), const Say('', ''), id: i % 40);
        final m = TennisMatch(hero, foe, random: Random(i));
        playBy(m, (m) {
          // サーブとリターンの打ち方も、ひととおり使う
          final t = best(m);
          return Tactic(scheme: t.scheme, aim: t.aim, serve: i % 3, ret: i ~/ 3 % 3);
        });
        if (m.winner == Side.me) won++;
      }
      return won / n;
    }

    final plain = rate(null), ups = <Facet, double>{};
    for (final f in [for (final f in Facet.values) if (f != Facet.bodyTough) f]) {
      final up = rate(f);
      // ignore: avoid_print
      print('${f.name} ${((up - plain) * 100).toStringAsFixed(1)}');
      ups[f] = up;
    }
    // 効き目の小さい所は、3000試合ではたまたま逆転する。数を増やして確かめる
    final low = [for (final e in ups.entries) if (e.value <= plain) e.key], base = low.isEmpty ? 0.0 : rate(null, 15000);
    expect([for (final f in low) if (rate(f, 15000) <= base) f], isEmpty, reason: '試合に効いていない');
    final a = Season(heroes[3], random: Random(5)), b = Season(heroes[3], random: Random(5))..tilt[Facet.bodyTough.index] = 6;
    expect(b.painRisk, lessThan(a.painRisk));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('組み立てが使う所と試す所は、どれも別の24のうちにある', () {
    for (final s in Scheme.values) {
      expect({...s.facets, ...s.tests}.length, 4);
    }
    for (var id = 0; id < 60; id++) {
      final o = Opponent(const Player(Say('a', 'a'), Style.power, [50, 50, 50, 50, 50, 50, 50, 50]), Surface.hard, const Say('', ''), const Say('', ''), id: id);
      expect(o.strong, isNot(o.soft));
    }
  });
}
