/// 始まりの物語・同期の20年・名場面・分かれ道（2.0 の1段目）。
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soccer_career/data/save_repository.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/formulas.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/game/rivalry.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/crossroad.dart';
import 'package:soccer_career/models/entourage.dart';
import 'package:soccer_career/models/highlight.dart';
import 'package:soccer_career/models/origin.dart';
import 'package:soccer_career/models/season.dart';
import 'package:soccer_career/state/career_controller.dart';

class _Memory implements SaveRepository {
  CareerState? saved;
  @override
  Future<CareerState?> load() async => saved;
  @override
  Future<void> save(CareerState state) async => saved = state;
  @override
  Future<void> clear() async => saved = null;
}

Future<CareerController> _start(Origin? origin, {int seed = 3}) async {
  final c = CareerController(
    repository: _Memory(),
    careerEngine: CareerEngine(random: Random(seed)),
    matchEngine: MatchEngine(random: Random(seed)),
    random: Random(seed),
  );
  await c.startCareer(
    name: '検証',
    position: Position.st,
    age: 18,
    agent: Agent.pool.first,
    origin: origin,
  );
  return c;
}

Future<void> _season(CareerController c) async {
  while (!c.state!.seasonFinished) {
    await c.simulateMatch();
  }
  await c.finishSeason();
  await c.advanceSeason(accepted: c.renewalOffer ?? c.offers.first);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('どの始まりでも、総合力とポテンシャルの引き方は変わらない', () async {
    // 同じ種で比べられるのは、余分に乱数を引かない始まりだけ。
    final base = (await _start(null)).state!;
    for (final o in Origin.values) {
      final s = (await _start(o)).state!;
      expect(s.origin, o);
      expect(s.rival!.clubId, isNotEmpty, reason: '$o');
      expect(s.rival!.clubId, isNot(s.club.id), reason: '$o');
      if (o == Origin.abroad) {
        expect(s.countryId, isNot(s.nationalTeam));
      } else {
        expect(s.player.overall, base.player.overall, reason: '$o');
        expect(s.player.potential, base.player.potential, reason: '$o');
      }
    }
    final released = (await _start(Origin.released)).state!;
    expect(released.originClubId, released.rival!.clubId);
    expect(released.league.any((c) => c.id == released.originClubId), isTrue);
  });

  test('強豪の控えは最初の数節だけ途中から。見込みと判定が一致する', () async {
    final c = await _start(Origin.powerhouse);
    expect(c.outlook!.likely, Appearance.sub);
    for (var i = 0; i < Formulas.originBenchMatches; i++) {
      await c.simulateMatch();
    }
    expect(
      c.state!.leagueResults.any((r) => r.appearance == Appearance.start),
      isFalse,
    );
    expect(c.outlook!.reserve, isFalse);
  });

  test('足した項目は、保存と季替わりと引退で消えない', () async {
    final c = await _start(Origin.townStar);
    await _season(c);
    await _season(c);
    final s = c.state!;
    expect(s.origin, Origin.townStar);
    expect(s.highlights, isNotEmpty);
    expect(s.rival!.born, isNonZero);
    final back = CareerState.fromJson(
      jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
    );
    expect(jsonEncode(back.toJson()), jsonEncode(s.toJson()));
    final retired = CareerEngine(random: Random(1)).retire(s);
    expect(retired.origin, s.origin);
    expect(retired.originGoalMet, s.originGoalMet);
    expect(retired.highlights.length, s.highlights.length);
    expect(retired.rival!.toJson(), s.rival!.toJson());
  });

  test('2.0 より前の保存データは、今の同期を引き継いで動き出す', () async {
    final c = await _start(null);
    final json = c.state!.toJson();
    for (final k in ['origin', 'originGoalMet', 'originClubId', 'highlights']) {
      json.remove(k);
    }
    json['rival'] = {
      'name': c.state!.rival!.name,
      'clubName': 'X',
      'overall': 60,
      'goals': 4,
      'caps': 1,
    };
    final old = CareerState.fromJson(json);
    expect(old.origin, isNull);
    expect(old.known.length, old.acquaintances.length);
    final next = Rivalry.advance(
      old,
      old.rival!,
      nextClub: old.club,
      nextLeague: old.league,
      myOverall: old.player.overall,
    ).rival;
    expect(next.name, old.rival!.name);
    expect(next.clubId, isNotEmpty);
    expect(next.goals, greaterThanOrEqualTo(4));
  });

  test('同期は22歳までに同じリーグへ来て、いつか引退する。毎回同じ道をたどる', () async {
    final c = await _start(Origin.comeback);
    final s = c.state!;
    Rival walk() {
      var r = s.rival!;
      for (var year = s.year; year < s.year + 22; year++) {
        final json = s.toJson()..['year'] = year;
        r = Rivalry.advance(
          CareerState.fromJson(json),
          r,
          nextClub: s.club,
          nextLeague: s.league,
          myOverall: 70,
        ).rival;
        if (r.ageIn(year + 1) == 22) {
          expect(s.league.any((x) => x.id == r.clubId), isTrue);
        }
      }
      return r;
    }

    final a = walk();
    expect(a.retired, isTrue);
    expect(a.ageIn(a.retiredYear!), inInclusiveRange(33, 37));
    expect(a.peak, greaterThan(s.rival!.overall));
    expect(jsonEncode(walk().toJson()), jsonEncode(a.toJson()));
  });

  test('名場面は、選んだものが先・同じ種類は軽くなる・4つまで', () {
    Highlight h(HighlightKind k, int year) =>
        Highlight(kind: k, year: year, age: 20, clubId: 'x');
    final all = [
      for (var y = 0; y < 5; y++) h(HighlightKind.title, y),
      h(HighlightKind.debut, 0),
      h(HighlightKind.firstGoal, 0),
      h(HighlightKind.lateWinner, 3).withPin(true),
    ];
    final picked = Highlight.pick(all);
    expect(picked.length, Highlight.shown);
    expect(picked.any((x) => x.kind == HighlightKind.lateWinner), isTrue);
    expect(
      picked.where((x) => x.kind == HighlightKind.title).length,
      lessThan(3),
    );
    var many = <Highlight>[];
    for (var y = 0; y < 60; y++) {
      many = Highlight.add(many, [h(HighlightKind.lateWinner, y)]);
    }
    expect(many.length, Highlight.keep);
  });

  test('分かれ道は、戻る先の控えと一緒に残り、増え続けない', () async {
    final c = await _start(Origin.abroad);
    for (var i = 0; i < 4; i++) {
      await _season(c);
    }
    final kept = c.crossroads;
    expect(kept.roads.length, lessThanOrEqualTo(Crossroads.keep));
    expect(kept.snapshots.length, lessThanOrEqualTo(Crossroads.keep + 1));
    for (final r in kept.roads) {
      final back = CareerState.fromJson(
        Crossroads.unpack(kept.snapshots[r.snapshot]!),
      );
      expect(back.player.name, '検証');
    }
    final again = Crossroads.fromJson(
      jsonDecode(jsonEncode(kept.toJson())) as Map<String, dynamic>,
    );
    expect(jsonEncode(again.toJson()), jsonEncode(kept.toJson()));
    await c.deleteCareer();
    expect(c.crossroads.snapshots, isEmpty);
  });
}
