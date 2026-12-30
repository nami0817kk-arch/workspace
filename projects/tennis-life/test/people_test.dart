// 変わっていく町と、しぐさと服。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';

void main() {
  test('町は5つの姿になり、優勝が無くても変わる', () {
    final s = Season(heroes.first, random: Random(1));
    final plain = <String>{}, won = <String>{};
    for (final year in [-6, 0, 6, 12, 18]) {
      s.year = year;
      s
        ..titles = 0
        ..trophies = [];
      final t = townOf(s);
      expect((t.title.ja, t.street.ja, t.changes.length), ('', '', 3));
      plain.add(t.mark);
      s
        ..titles = 2
        ..trophies = [for (final n in slamTitles.take(2)) Say(n, n)];
      won.add(townOf(s).mark);
    }
    expect((plain.length, won.length), (5, 5));
    expect(townOf(s).title.ja, '4大大会 2度の優勝');
    expect(townOf(s).street.ja, endsWith('通り'));
  });

  test('服とラケットは成し遂げたことで増え、保存しても残る', () {
    final s = Season(heroes.first, random: Random(1));
    List<bool> open() => [for (final t in Shirt.values) t.openTo(s), for (final f in Frame.values) f.openTo(s)];
    expect(open(), [true, false, false, false, true, false, false, false]);
    final grass = [for (final (_, es) in calendar) ...es].firstWhere((e) => e.surface == Surface.grass && e.tier == Tier.slam);
    s
      ..titles = 1
      ..bestRank = 40
      ..trophies = [grass.title];
    expect(open(), [true, true, false, true, true, true, true, true]);
    s
      ..shirt = Shirt.grass
      ..frame = Frame.black
      ..ritual = Ritual.sky;
    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect((back.shirt, back.frame, back.ritual, '${back.kit}'), (s.shirt, s.frame, s.ritual, '${s.kit}'));
    // 前の版の記録には無い
    final old = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>..removeWhere((k, _) => const {'shirt', 'frame', 'ritual', 'letter', 'taleYears', 'bookSeen', 'townSeen'}.contains(k));
    expect((Season.fromJson(old).shirt, Season.fromJson(old).ritual), (Shirt.white, null));
  });
}
