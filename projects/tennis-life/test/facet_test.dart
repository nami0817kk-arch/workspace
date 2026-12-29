import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/l10n.dart';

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
