import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/club_legend.dart';
import 'package:soccer_career/game/formulas.dart';
import 'package:soccer_career/game/life_events.dart';
import 'package:soccer_career/game/pyramid.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/club.dart';
import 'package:soccer_career/models/club_bond.dart';
import 'package:soccer_career/models/competition.dart';
import 'package:soccer_career/models/season.dart';
import 'package:soccer_career/ui/story_cards.dart';

import 'ui_test.dart' as ui_test;

/// 1つのクラブの伝説（2.0）。
CareerState _career({int years = 0, int games = 30, int goals = 10}) {
  final s = CareerEngine(random: Random(3)).startCareer(
    name: '南 廉',
    age: 18,
    position: Position.st,
    agent: Agent.pool.first,
    countryId: 'albion',
  );
  return CareerState.fromJson(
    jsonDecode(jsonEncode(s.toJson()))
      ..['history'] = [
        for (var i = 0; i < years; i++) _season(s.club, games, goals).toJson(),
      ],
  );
}

SeasonRecord _season(Club club, int games, int goals, {bool cup = false}) =>
    SeasonRecord(
      year: 2020,
      clubName: club.name,
      clubId: club.id,
      tier: club.tier,
      leaguePosition: 5,
      stats: SeasonStats(
        appearances: games,
        goals: goals,
        assists: 0,
        averageRating: 7,
      ),
      cupStage: cup ? CupStage.winner : CupStage.none,
    );

TransferOffer _offer(Club club, {bool loan = false}) => TransferOffer(
  club: club,
  reason: '',
  salary: 500,
  role: '',
  years: 3,
  loan: loan,
);

ClubBond _bond(CareerState s, List<ClubMoment> moments, {int? chant}) =>
    ClubBond(clubId: s.club.id, moments: moments, chant: chant);

void main() {
  test('今までの年数も数え、前に居たときのぶんも足す', () {
    final s = _career(years: 4);
    final f = ClubLegend.footprint(s);
    expect(f.seasons, 5);
    expect(f.games, 120);
    expect(f.goals, 40);
    // ID を持つ前の記録は名前で当たる。
    final old = CareerState.fromJson(
      jsonDecode(jsonEncode(s.toJson()))
        ..['history'].forEach((h) => (h as Map).remove('clubId')),
    );
    expect(ClubLegend.footprint(old).games, 120);
  });

  test('横断幕 → 応援歌 → 記念試合の順に、1つずつ待つ', () {
    expect(ClubLegend.waiting(_career()), isNull);
    final s = _career(years: 11);
    expect(ClubLegend.waiting(s), ClubMoment.banner);
    ClubLegend.settle(s, ClubMoment.banner, 0);
    expect(ClubLegend.waiting(s), ClubMoment.chant);
    expect(ClubLegend.chantFor(s), isNull);
    ClubLegend.settle(s, ClubMoment.chant, 1);
    expect(ClubLegend.chantFor(s), contains('南 廉'));
    expect(ClubLegend.waiting(s), ClubMoment.testimonial);
    final made = ClubLegend.settle(s, ClubMoment.testimonial, 0);
    expect(made.scenes, hasLength(1));
    expect(ClubLegend.waiting(s), isNull);
  });

  test('小さいクラブほど早い。年数だけでなく、得点や優勝も効く', () {
    expect(Formulas.bondSizeFactor(40), greaterThan(Formulas.bondSizeFactor(80)));
    final quiet = _career(years: 5, goals: 0);
    final loud = _career(years: 5, goals: 20);
    expect(ClubLegend.closeness(loud), greaterThan(ClubLegend.closeness(quiet)));
    final won = _career(years: 5, goals: 0);
    won.history.add(_season(won.club, 0, 0, cup: true));
    final idle = _career(years: 5, goals: 0);
    idle.history.add(_season(idle.club, 0, 0));
    expect(ClubLegend.closeness(won), greaterThan(ClubLegend.closeness(idle)));
  });

  test('大きなクラブの誘いを断ると、街が変わる。小さい話では何も起きない', () {
    final s = _career(years: 9)
      ..bonds = [];
    s.bonds = [_bond(s, [ClubMoment.banner, ClubMoment.chant], chant: 0)];
    final small = Club(
      id: 'x', name: 'X', strength: s.club.strength - 5, tier: 2);
    final big = Pyramid.base.league('albion', 1).first;
    var made = ClubLegend.afterChoice(s, s, loan: false, declined: [_offer(small)]);
    expect(made.news, isEmpty);
    made = ClubLegend.afterChoice(s, s, loan: false, declined: [_offer(big)]);
    expect(made.news.single.headline, contains(big.name));
    expect(ClubLegend.bondOf(s).has(ClubMoment.stayed), isTrue);
    expect(ClubLegend.bondOf(s).stays, 1);
  });

  test('去り方で拍手か口笛が決まり、戻れば消えて前の年数が足される', () {
    CareerState at(Club club) => CareerState.fromJson(
      jsonDecode(jsonEncode(_career(years: 9).toJson()))
        ..['club'] = club.toJson(),
    );
    final before = _career(years: 9);
    before.bonds = [_bond(before, [ClubMoment.banner])];
    Farewell? leaveTo(Club club) {
      final next = at(club)..bonds = before.bonds;
      ClubLegend.afterChoice(before, next, loan: false, declined: const []);
      return ClubLegend.bondOf(next, before.club.id).farewell;
    }

    expect(leaveTo(Pyramid.base.league('albion', 1).first), Farewell.whistle);
    expect(leaveTo(Pyramid.base.league('yamato', 1).first), Farewell.applause);

    // 口笛のままでは永久欠番の相手に数えない。戻れば消える。
    final away = at(Pyramid.base.league('albion', 1).first)
      ..bonds = [
        ClubBond(
          clubId: before.club.id,
          moments: const [ClubMoment.banner],
          farewell: Farewell.whistle,
        ),
      ];
    expect(ClubLegend.home(away), isNull);
    final back = at(before.club)..bonds = away.bonds;
    final made = ClubLegend.afterChoice(
      away, back, loan: false, declined: const []);
    expect(made.scenes, hasLength(1));
    expect(ClubLegend.bondOf(back).farewell, isNull);
    expect(ClubLegend.footprint(back).seasons, 10);
  });

  test('最多記録は、抜いた日に1度だけ', () {
    final s = _career(years: 20, games: 38, goals: 2);
    final match = MatchResult(
      matchday: 1,
      opponentName: 'X',
      home: true,
      scored: 1,
      conceded: 0,
      appearance: Appearance.start,
      rating: 7,
      goals: 0,
      assists: 0,
    );
    expect(ClubLegend.chase(s).left, lessThanOrEqualTo(0));
    expect(ClubLegend.afterMatch(s, match).scenes, hasLength(1));
    expect(ClubLegend.afterMatch(s, match).scenes, isEmpty);
  });

  test('引退の日: 深ければ永久欠番、銅像はすべて揃ったときだけ', () {
    final engine = CareerEngine(random: Random(1));
    final short = engine.retire(_career(years: 3));
    expect(ClubLegend.atRetirement(short).news, isEmpty);

    final long = _career(years: 17, goals: 15);
    long.bonds = [_bond(long, [ClubMoment.banner])];
    final plain = engine.retire(long);
    ClubLegend.atRetirement(plain);
    expect(ClubLegend.bondOf(plain).has(ClubMoment.number), isTrue);
    expect(ClubLegend.bondOf(plain).has(ClubMoment.statue), isFalse);

    for (var i = 0; i < 6; i++) {
      long.history.add(_season(long.club, 38, 25, cup: true));
    }
    long.bonds = [
      ClubBond(
        clubId: long.club.id,
        moments: const [
          ClubMoment.banner,
          ClubMoment.stayed,
          ClubMoment.record,
        ],
        stays: 6,
      ),
    ];
    final great = engine.retire(long);
    ClubLegend.atRetirement(great);
    expect(ClubLegend.bondOf(great).has(ClubMoment.statue), isTrue);
  });

  test('保存に乗り、知らない保存データでは空。シーズンも引退も跨ぐ', () {
    final s = _career(years: 2);
    s.bonds = [_bond(s, [ClubMoment.banner, ClubMoment.chant], chant: 2)];
    final json = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
    expect(ClubLegend.chantFor(CareerState.fromJson(json)), isNotNull);
    expect(CareerState.fromJson(json..remove('bonds')).bonds, isEmpty);
    expect(ClubBond.fromJson({'clubId': 3}), isNull);
    final engine = CareerEngine(random: Random(1));
    final next = engine.advanceSeason(s, accepted: engine.renewalOffer(s));
    expect(next.bonds, hasLength(1));
    expect(engine.retire(next).bonds, hasLength(1));
  });

  test('答えないまま季をまたいだ横断幕は、持ち越さない', () async {
    final c = await ui_test.newCareer(age: 24);
    while (!c.state!.seasonFinished) {
      await c.simulateMatch();
    }
    await c.finishSeason();
    c.pendingEvent = LifeEvents.catalogue.firstWhere(
      (e) => e.id == 'club-banner',
    );
    await c.advanceSeason(accepted: c.renewalOffer!);
    expect(c.pendingEvent, isNull);
  });

  testWidgets('足あとのカードは、次に起きることを1つだけ出す', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: FootprintCard(state: _career()))),
    );
    expect(find.textContaining('次は '), findsOneWidget);
    expect(find.text('次は 横断幕'), findsOneWidget);
  });
}
