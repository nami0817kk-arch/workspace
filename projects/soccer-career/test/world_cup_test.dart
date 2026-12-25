import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/data/save_repository.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/game/national.dart';
import 'package:soccer_career/game/world_cup.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/competition.dart';
import 'package:soccer_career/models/cup.dart';
import 'package:soccer_career/models/news.dart';
import 'package:soccer_career/models/season.dart';
import 'package:soccer_career/models/world_cup.dart';
import 'package:soccer_career/state/career_controller.dart';

/// 端末と同じく JSON に落として持つ。
class _JsonRepository implements SaveRepository {
  Map<String, dynamic>? saved;

  @override
  Future<CareerState?> load() async =>
      saved == null ? null : CareerState.fromJson(saved!);

  @override
  Future<void> save(CareerState state) async => saved = state.toJson();

  @override
  Future<void> clear() async => saved = null;
}

CareerController _controller(_JsonRepository repository, int seed) =>
    CareerController(
      repository: repository,
      careerEngine: CareerEngine(random: Random(seed)),
      matchEngine: MatchEngine(random: Random(seed)),
      random: Random(seed),
    );

/// 2030年の季末まで進んだところ。
Future<CareerController> _summer(
  _JsonRepository repository, {
  int seed = 4,
  bool calledUp = true,
  int age = 24,
}) async {
  final c = _controller(repository, seed);
  await c.startCareer(
    name: 'テスト',
    position: Position.cm,
    age: age,
    agent: Agent.pool.first,
  );
  while (!c.state!.seasonFinished) {
    if (c.pendingEvent != null) {
      await c.resolveEvent(c.pendingEvent!.choices.first);
    }
    await c.simulateMatch();
  }
  c.state!
    ..year = 2030
    ..injury = null
    ..calledUp = calledUp
    ..caps = 5;
  return c;
}

void main() {
  test('大会の年でなければ開かない。遠い選手にも発表は来ない', () async {
    final c = await _summer(_JsonRepository(), age: 18);
    c.state!.year = 2029;
    expect(c.openWorldCup(), isFalse);
    c.state!
      ..year = 2030
      ..calledUp = false
      ..caps = 0;
    expect(
      c.openWorldCup(),
      isFalse,
      reason: '代表の線から遠い選手',
    );
  });

  test('発表から帰国まで1試合ずつ進み、キャップは出た試合だけ増える', () async {
    final repository = _JsonRepository();
    final c = await _summer(repository);
    final caps = c.state!.caps;
    expect(c.openWorldCup(), isTrue);
    expect(c.worldCup!.selected, isTrue);
    expect(c.worldCup!.group, hasLength(4));
    expect(
      c.worldCup!.group.first.clubId,
      National.homeFor(c.state!.nationalTeam).id,
    );

    await c.advanceWorldCup();
    expect(c.worldCup!.phase, WorldCupPhase.camp);
    await c.advanceWorldCup();

    // 1試合ごとに落として読み直しても、続きから進む。
    var current = c;
    while (current.worldCup != null) {
      switch (current.worldCup!.phase) {
        case WorldCupPhase.play:
          current.startWorldCupMatch();
          expect(current.currentMatch!.neutral, isTrue);
          expect(
            current.currentMatch!.isFinal,
            current.worldCup!.round == CupRound.finalRound,
          );
          await current.simulateMatch();
        case WorldCupPhase.eve:
          await current.spendWorldCupEve(WorldCupEve.talk);
        case _:
          await current.advanceWorldCup();
      }
      final next = _controller(repository, 9);
      await next.init();
      expect(
        next.state!.worldCup!.toJson(),
        current.state!.worldCup!.toJson(),
      );
      current = next;
    }
    final w = current.state!.worldCup!;
    expect(w.phase, WorldCupPhase.done);
    expect(w.games.length, w.stage.games);
    expect(w.games.length, inInclusiveRange(3, 8));
    expect(
      current.state!.caps,
      caps +
          current.state!.results
              .where(
                (r) =>
                    r.matchday > NewsItem.worldCupMatchday &&
                    r.appearance.played,
              )
              .length,
    );
    // 季末は、戦った結果を読むだけ。
    await current.finishSeason();
    expect(current.state!.worldCupStage, w.stage);
    expect(current.openWorldCup(), isFalse);
  });

  test('大会を開かずに季末へ行っても、最後まで戦って終わる', () async {
    for (var seed = 1; seed <= 6; seed++) {
      final c = await _summer(_JsonRepository(), seed: seed);
      await c.finishSeason();
      final w = c.state!.worldCup!;
      expect(w.phase, WorldCupPhase.done);
      expect(c.state!.worldCupStage, w.stage);
      expect(w.stage.participated, isTrue);
      expect(w.games.length, w.stage.games);
      // 1次リーグの4か国は、全部3試合ずつ。
      expect(w.group.map((r) => r.played), everyElement(3));
    }
  });

  test('選ばれなければ夏を選び、4年後の発表で触れる', () async {
    final c = await _summer(_JsonRepository(), calledUp: false);
    final fame = c.state!.reputation.fame;
    expect(c.openWorldCup(), isTrue);
    expect(c.worldCup!.selected, isFalse);
    await c.advanceWorldCup();
    expect(c.worldCup!.phase, WorldCupPhase.summer);
    await c.spendWorldCupSummer(WorldCupSummer.pundit);
    expect(c.worldCup, isNull);
    expect(c.state!.reputation.fame, greaterThan(fame));
    await c.finishSeason();
    expect(c.state!.worldCupStage, WorldCupStage.none);

    // 4年後。
    c.state!
      ..year = 2034
      ..seasonEndResolved = false
      ..calledUp = true;
    expect(c.openWorldCup(), isTrue);
    expect(c.worldCup!.before, WorldCupSummer.pundit);
  });

  test('大会の記録は、オフを跨いでも残る', () async {
    final c = await _summer(_JsonRepository());
    await c.finishSeason();
    final before = c.state!.worldCup!.toJson();
    final engine = CareerEngine(random: Random(2));
    final next = engine.advanceSeason(
      c.state!,
      accepted: engine.renewalOffer(c.state!),
    );
    expect(next.worldCup!.toJson(), before);
  });

  test('退場した次の試合は出場停止。良い試合をすれば先発に上がる', () {
    WorldCup after({bool sentOff = false, double rating = 6}) => WorldCup(
      year: 2030,
      selected: true,
      group: const [],
      games: [
        WorldCupGame(
          round: CupRound.group,
          opponentId: 'x',
          scored: 1,
          conceded: 0,
          sentOff: sentOff,
          rating: rating,
        ),
      ],
    );
    expect(
      WorldCupEngine.appearanceFor(after(sentOff: true)),
      Appearance.suspended,
    );
    expect(WorldCupEngine.appearanceFor(after()), Appearance.sub);
    expect(WorldCupEngine.appearanceFor(after(rating: 7.4)), Appearance.start);
  });

  test('1年前に、監督が見ている点を記事にする', () async {
    final c = await _summer(_JsonRepository());
    c.state!.year = 2029;
    expect(WorldCupEngine.bubble(c.state!), isNotNull);
    c.state!.year = 2028;
    expect(WorldCupEngine.bubble(c.state!), isNull);
  });

  test('読めない大会は捨てて、キャリアは残す', () async {
    final repository = _JsonRepository();
    await _summer(repository);
    final json = Map<String, dynamic>.from(repository.saved!)
      ..['worldCup'] = {'year': 2030, 'phase': 'こわれた'};
    expect(CareerState.fromJson(json).worldCup, isNull);
  });
}
