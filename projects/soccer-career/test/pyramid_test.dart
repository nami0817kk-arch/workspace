import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/pyramid.dart';
import 'package:soccer_career/game/world.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/club.dart';

/// 他のクラブの昇降格と浮き沈み（2.0）。
CareerState _start({int seed = 1, String country = 'albion'}) =>
    CareerEngine(random: Random(seed)).startCareer(
      name: 'テスト$seed',
      age: 18,
      position: Position.cm,
      agent: Agent.pool.first,
      countryId: country,
    );

/// 自分のクラブを、最後の順位が [place] 位の季にする。
void _finish(CareerState s, int place) {
  final others = [
    for (final r in s.table)
      if (r.clubId != s.club.id) r,
  ];
  for (final (i, r) in others.indexed) {
    r.won = 0;
    for (var k = 0; k < others.length - i; k++) {
      r.record(scored: 2, conceded: 0);
    }
  }
  final mine = s.table.firstWhere((r) => r.clubId == s.club.id);
  // 上に居るのは place-1 クラブ。勝点を1つ上のクラブのすぐ下に置く。
  final wins = others.length - (place - 1);
  for (var k = 0; k < wins; k++) {
    mine.record(scored: 3, conceded: 0);
  }
}

void main() {
  test('はしごは動かない。居るクラブだけが入れ替わる', () {
    var s = _start();
    for (var season = 0; season < 20; season++) {
      _finish(s, 9);
      final engine = CareerEngine(random: Random(season));
      s = engine.advanceSeason(s, accepted: engine.renewalOffer(s));
      final seen = <String>{};
      for (final c in World.countries) {
        for (var t = 1; t <= c.tiers; t++) {
          final now = s.pyramid.league(c.id, t);
          expect(
            now.map((x) => x.strength),
            World.buildLeague(c.id, t).map((x) => x.strength),
          );
          seen.addAll(now.map((x) => x.id));
        }
      }
      // 1つのクラブが2か所に居ない。
      expect(
        seen.length,
        World.countries.fold<int>(
          0,
          (n, c) => n + [for (var t = 1; t <= c.tiers; t++) c.clubsInTier(t)]
              .fold(0, (a, b) => a + b),
        ),
      );
      expect(s.league.any((c) => c.id == s.club.id), isTrue);
      expect(s.club.tier, s.pyramid.club(s.club.id)!.tier);
    }
    // 20年経てば、1部の顔ぶれは変わっている。ただし別の世界にはならない。
    final first = World.buildLeague('gallia', 1).map((c) => c.id).toSet();
    final now = s.pyramid.league('gallia', 1).map((c) => c.id).toSet();
    expect(now.difference(first), isNotEmpty);
    expect(now.intersection(first).length, greaterThan(first.length ~/ 3));
  });

  test('毎年3つずつ入れ替わる', () {
    final s = _start();
    _finish(s, 9);
    final next = s.pyramid.after(s, up: 0);
    for (final c in World.countries.where((c) => c.tiers > 1)) {
      final before = s.pyramid.league(c.id, 1).map((x) => x.id).toSet();
      final after = next.league(c.id, 1).map((x) => x.id).toSet();
      expect(after.difference(before), hasLength(3), reason: c.id);
    }
  });

  test('季末に見せた行き先の部と、入った後の部が同じ', () {
    for (var seed = 0; seed < 40; seed++) {
      final s = _start(seed: seed);
      _finish(s, 1 + seed % 20);
      final engine = CareerEngine(random: Random(seed));
      final fate = engine.fateOf(s);
      for (var i = 0; i < 5; i++) {
        expect(engine.fateOf(s), fate);
      }
      for (final offer in [engine.renewalOffer(s), ...engine.offersFor(s)]) {
        final next = engine.advanceSeason(s, accepted: offer);
        expect(next.club.id, offer.club.id);
        expect(next.club.tier, offer.club.tier);
        expect(next.club.strength, offer.club.strength);
      }
      final stay = engine.renewalOffer(s).club;
      expect(
        stay.tier - s.club.tier,
        switch (fate) {
          ClubFate.promoted => -1,
          ClubFate.relegated => 1,
          ClubFate.stay => 0,
        },
      );
    }
  });

  test('保存して読むと同じ世界。無い・壊れている保存でも落ちない', () {
    final s = _start();
    _finish(s, 9);
    final next = s.pyramid.after(s, up: 0);
    final read = Pyramid.fromJson(jsonDecode(jsonEncode(next.toJson())));
    for (final c in World.countries) {
      expect(
        read.league(c.id, 1).map((x) => x.id),
        next.league(c.id, 1).map((x) => x.id),
      );
    }
    expect(Pyramid.fromJson(null), same(Pyramid.base));
    expect(Pyramid.fromJson({'albion': [0, 0, 1]}), same(Pyramid.base));
    expect(Pyramid.fromJson({'albion': 'x'}), same(Pyramid.base));
  });

  test('昇格した後の古い保存からでも、次の季に顔ぶれが壊れない', () {
    final s = _start(seed: 3);
    // 2.0 より前の形: 並びは無く、自分のクラブが1部の最弱と入れ替わっている。
    final up = World.buildLeague('albion', 1);
    final own = World.buildLeague('albion', 2).first;
    final mine = Club(
      id: own.id,
      name: own.name,
      strength: own.strength + 6,
      tier: 1,
      countryId: 'albion',
    );
    s
      ..club = mine
      ..league = [...up.take(up.length - 1), mine]
      ..table = [
        for (final c in [...up.take(up.length - 1), mine])
          TableRow(clubId: c.id, clubName: c.name),
      ];
    _finish(s, 8);
    final json = s.toJson()..remove('pyramid');
    final old = CareerState.fromJson(
      jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
    );
    expect(old.pyramid, same(Pyramid.base));
    final engine = CareerEngine(random: Random(1));
    final next = engine.advanceSeason(old, accepted: engine.renewalOffer(old));
    expect(next.club.id, own.id);
    expect(next.club.tier, 1);
    expect(next.league.map((c) => c.id).toSet(), hasLength(up.length));
    final all = [
      for (var t = 1; t <= World.byId('albion').tiers; t++)
        ...next.pyramid.league('albion', t).map((c) => c.id),
    ];
    expect(all.toSet(), hasLength(all.length));
  });
}
