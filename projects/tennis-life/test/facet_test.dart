import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/l10n.dart';

import 'season_test.dart' show playBy, best;

void main() {
  test('24の能力は、能力8つを変えずに、練習の強さで形が変わる', () {
    for (final e in Effort.values) {
      final s = Season(heroes[3], random: Random(5))..talk = null;
      final before = [...s.tilt];
      s.plan(Practice.values.firstWhere((p) => p.abilities.contains(Ability.forehand)), null, effort: e);
      for (final a in Ability.values) {
        expect(Facet.inside(a).fold<int>(0, (n, f) => n + s.tilt[f.index]), 0, reason: '$a の3つの合計は0');
      }
      expect(s.tilt.every((t) => t.abs() <= 6), isTrue);
      final f = Season.favored(Ability.forehand, e);
      expect(s.tilt[f.index], greaterThan(before[f.index]), reason: '$e で ${f.name} が伸びる');
      final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.tilt, s.tilt);
    }
  });

  test('24の能力は、どれを磨いても勝ちが増える', () {
    double rate(Facet? f) {
      var won = 0;
      final hero = Player(heroes[3].name, heroes[3].style, heroes[3].abilities, tilt: [for (final x in Facet.values) x == f ? 30 : 0]);
      for (var i = 0; i < 700; i++) {
        final foe = Opponent(heroes[i % 4], Surface.values[i % 3], const Say('', ''), const Say('', ''), id: i % 40);
        final m = TennisMatch(hero, foe, random: Random(i));
        playBy(m, (m) {
          // サーブとリターンの打ち方も、ひととおり使う
          final t = best(m);
          return Tactic(scheme: t.scheme, aim: t.aim, serve: i % 3, ret: i ~/ 3 % 3);
        });
        if (m.winner == Side.me) won++;
      }
      return won / 700;
    }

    final plain = rate(null), ups = <Facet, double>{};
    for (final f in [for (final f in Facet.values) if (f != Facet.bodyTough) f]) {
      final up = rate(f);
      // ignore: avoid_print
      print('${f.name} ${((up - plain) * 100).toStringAsFixed(1)}');
      ups[f] = up;
    }
    expect([for (final e in ups.entries) if (e.value <= plain) e.key], isEmpty, reason: '試合に効いていない');
    final a = Season(heroes[3], random: Random(5)), b = Season(heroes[3], random: Random(5))..tilt[Facet.bodyTough.index] = 6;
    expect(b.painRisk, lessThan(a.painRisk));
  });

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
