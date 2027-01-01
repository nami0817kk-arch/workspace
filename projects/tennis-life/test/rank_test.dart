import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';

import 'readers.dart';
import 'season_test.dart' show playYear, ways;

void main() {
  test('順位の点が動いたわけは、足すと前の点との差になる', () {
    var seen = 0;
    for (var i = 0; i < 6; i++) {
      final s = Season(heroes[i % 4], coach: Coach.mira, random: Random(i));
      playYear(s, ways['ふつうだけ']!.$1, (m) {
        if (s.run!.played.isEmpty) expect(s.rankOfPro(s.opponent.id), isNotNull);
        return best(m);
      }, onOver: () {
      for (final e in s.rankMoves) {
        seen += e.$2.abs();
      }
      expect(s.rankMoves.fold(0, (a, e) => a + e.$2), s.rankMoves.isEmpty ? 0 : s.points - s.pointsBefore);
      final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.pointsBefore, s.pointsBefore);
      });
    }
    expect(seen, greaterThan(0));
  });

  test('下の段でも、同じ人ばかりには当たらない', () {
    for (var seed = 0; seed < 20; seed++) {
      final r = Roster(seed, Style.power), rng = Random(seed), ids = <int>{};
      for (var i = 0; i < 60; i++) {
        final p = r.near(60, rng, const {}, 0);
        expect(p.level, inInclusiveRange(50, 70));
        ids.add(p.id);
      }
      expect(ids.length, greaterThan(9), reason: '$seed');
      expect({for (final p in r.prosIn(0)) '${p.name}'}.length, r.prosIn(0).length, reason: '同じ名前の人がいない');
    }
  });
}
