// ignore_for_file: avoid_print
// 人の手帳・変わっていく町・コーチの物語・しぐさと服。どの人生でも年月が見え、話が順に進み、別れても手紙で続くことを見張る。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';

import 'career_test.dart' show live;
import 'season_test.dart' show careful;

const _three = [Coach.mira, Coach.dante, Coach.yuna];

void main() {
  test('本拠地のひとことは、同じ文ばかりにならず、どんな仲でも必ず1つある', () {
    for (final coach in _three) {
      for (final love in [null, Who.aki, Who.claire, Who.frida]) {
        for (final bond in [-3, 0, 5]) {
          final s = Season(heroes.first, coach: coach, random: Random(1))..love = love;
          s.bonds.fillRange(0, s.bonds.length, bond);
          final said = <String, int>{};
          for (s.year = 1; s.year < 15; s.year++) {
            for (s.slot = 0; s.slot < 9; s.slot++) {
              final w = wordToday(s);
              expect(w.far, bond == -3);
              said[w.say.ja] = (said[w.say.ja] ?? 0) + 1;
            }
          }
          expect(said.values.reduce(max), lessThan(bond == -3 ? 22 : 16), reason: '${coach.name} ${love?.name} $bond $said');
        }
      }
    }
  });

  test('17歳までのひとことも、同じ文ばかりにならない', () {
    for (final way in [null, ...Way.values]) {
      final s = Season.child(const Me(), heroes.first, random: Random(1))..way = way;
      s.firsts.add(First.meet);
      final said = <String, int>{}, slots = way == null ? 4 : 6;
      for (s.year = way == null ? -6 : -3; s.year < (way == null ? -3 : 0); s.year++) {
        for (s.slot = 0; s.slot < slots; s.slot++) {
          final w = wordToday(s);
          said[w.say.ja] = (said[w.say.ja] ?? 0) + 1;
        }
      }
      expect(said.values.reduce(max), lessThanOrEqualTo(3), reason: '${way?.name} $said');
    }
  });

  test('コーチの物語が順に、年に1つまで進む', () {
    final counts = <int, int>{}, facts = <int>[];
    var letterCount = 0;
    for (var i = 0; i < 160; i++) {
      final when = <int, int>{};
      var told = <String>{};
      final s = live(i, careful, yearly: (s) {
        final now = {for (final id in s.told) if (id.contains('_tale')) id};
        when[s.year] = now.difference(told).length;
        told = now;
      }).s;
      expect(when.values.every((n) => n <= 1), true, reason: '1年に2つ以上');
      for (final c in _three) {
        final got = [for (var n = 1; n <= 4; n++) s.told.contains(taleId(c, n))];
        expect(got.lastIndexOf(true) + 1, got.where((x) => x).length, reason: '順番が飛んだ');
        if (s.coach == c) counts[got.where((x) => x).length] = (counts[got.where((x) => x).length] ?? 0) + 1;
        if (s.coach != c) letterCount += got.where((x) => x).length;
      }
      facts.add(factsKnown(s));
    }
    print('最後のコーチの話の数 $counts\n別れたコーチの話の数 $letterCount\n手帳の行 ${facts.reduce(min)}〜${facts.reduce(max)}');
    expect(counts[4] ?? 0, greaterThan(20), reason: '最後まで聞ける人生が少ない');
    expect(facts.reduce(min), greaterThan(12));
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('別れたあとは、続きが手紙で届く', () {
    for (final c in _three) {
      final s = Season(heroes.first, coach: c, random: Random(1))
        ..told.addAll([taleId(c, 1), '${c.name}_past'])
        ..left = {c}
        ..coach = Coach.alone;
      for (final n in [2, 3, 4]) {
        expect(taleNext(s..year = taleAges[n - 1] - 19, c), null, reason: '早すぎる');
        s
          ..year = taleAges[n - 1] - 18
          ..letter = taleId(c, n);
        expect(taleNext(s, c), n);
        final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
        expect(back.letter, s.letter);
        expect(letters[s.letter], isNotNull);
        s.readLetter();
        expect((s.letter, s.told.contains(taleId(c, n)), taleNext(s, c)), (null, true, null));
      }
    }
    expect(letters.length, 9);
    expect(tales.length, 12);
  });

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

  test('手帳の条件は、実在する場面だけを見る', () {
    final ids = {for (final t in [...talks, ...tales, ...laters, ...lasts, ...childhood, ...youth, ...hearts, for (final v in visits.values) v.talk]) t.id};
    // 全部見たことにすると、場面が元の行はすべて出る
    final s = Season(heroes.first, random: Random(1))
      ..year = 21
      ..told = ids
      ..newTrainer = true
      ..ritual = Ritual.sky
      ..met = {for (final f in Face.values) f.id: (5, 5)};
    for (final e in entries) {
      expect(e.met(s), true, reason: e.id);
      expect(e.known(s).length, e.facts.length, reason: e.id);
      expect(e.word(s), isNotNull);
    }
    expect({for (final e in entries) if (e.face != null) e.face}.length, Face.values.length);
  });
}
