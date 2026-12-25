import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/data/save_repository.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/competitions.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/game/world.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/competition.dart';
import 'package:soccer_career/state/career_controller.dart';

/// 世界大会を1試合ずつ戦ったときの成績と、結果だけ振っていた頃の成績を並べる。
///
///   flutter test test/world_cup_sim.dart
///
/// 国の格と選手の総合力ごとに、どこまで勝ち上がるか。
/// **優勝の出やすさを、振っていた頃とだいたい同じに保つ**ための物差し。
class _Memory implements SaveRepository {
  _Memory(this.json);
  final Map<String, dynamic> json;
  @override
  Future<CareerState?> load() async => CareerState.fromJson(json);
  @override
  Future<void> save(CareerState state) async {}
  @override
  Future<void> clear() async {}
}

void main() {
  test('世界大会の勝ち上がり', timeout: const Timeout(Duration(minutes: 20)), () async {
    const n = 300;
    for (final prestige in [2, 3, 4, 5]) {
      final country = World.countries.firstWhere((c) => c.prestige == prestige);
      for (final overall in [75, 82]) {
        final start = CareerEngine(random: Random(3)).startCareer(
          name: 'T',
          position: Position.cm,
          age: 24,
          agent: Agent.pool.first,
          countryId: country.id,
        );
        final c = CareerController(
          repository: _Memory(start.toJson()),
          careerEngine: CareerEngine(random: Random(3)),
          matchEngine: MatchEngine(random: Random(3)),
          random: Random(3),
        );
        await c.init();
        while (!c.state!.seasonFinished) {
          if (c.pendingEvent != null) {
            await c.resolveEvent(c.pendingEvent!.choices.first);
          }
          await c.simulateMatch();
        }
        var attributes = c.state!.player.attributes;
        var guard = 0;
        while (c.state!.player.copyWith(attributes: attributes).overall !=
                overall &&
            guard++ < 60) {
          final up =
              c.state!.player.copyWith(attributes: attributes).overall <
              overall;
          for (final d in Detail.values) {
            attributes = attributes.bumpDetail(d, up ? 1 : -1);
          }
        }
        c.state!
          ..year = 2030
          ..injury = null
          ..calledUp = true
          ..player = c.state!.player.copyWith(attributes: attributes);
        final json = c.state!.toJson();

        final old = <WorldCupStage, int>{};
        final now = <WorldCupStage, int>{};
        final roll = Competitions(random: Random(5));
        for (var i = 0; i < n; i++) {
          final s = roll.runWorldCup(c.state!, calledUp: true);
          old[s] = (old[s] ?? 0) + 1;
          final run = CareerController(
            repository: _Memory(json),
            careerEngine: CareerEngine(random: Random(i)),
            matchEngine: MatchEngine(random: Random(i)),
            random: Random(i),
          );
          await run.init();
          run.openWorldCup();
          await run.simulateWorldCup();
          final t = run.state!.worldCup!.stage;
          now[t] = (now[t] ?? 0) + 1;
        }
        String line(Map<WorldCupStage, int> m) => [
          for (final s in WorldCupStage.values.skip(1))
            '${s.name} ${((m[s] ?? 0) * 100 / n).toStringAsFixed(1)}',
        ].join(' / ');
        // ignore: avoid_print
        print('格$prestige ${country.id} 総合力${c.state!.player.overall}\n  振る: ${line(old)}\n  戦う: ${line(now)}');
      }
    }
  });
}
