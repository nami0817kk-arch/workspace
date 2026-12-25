// 「高校1年の春から」の選手の強さを、6歳から育てた選手の高校入学時と並べて見る。
//
//   dart run tool/high_start.dart 400
// ignore_for_file: avoid_print
import 'dart:math';

import 'package:baseball_manager/game/career.dart';
import 'package:baseball_manager/game/game.dart';
import 'package:baseball_manager/game/high_start.dart';
import 'package:baseball_manager/game/path.dart';
import 'package:baseball_manager/game/player.dart';
import 'package:baseball_manager/game/school.dart';

import 'balance.dart' show Policy, plain, skilled;

void _step(Game g, Policy policy, Random pick) {
  g.autoSpend();
  switch (g.phase) {
    case Phase.term:
      policy(g);
    case Phase.event when g.pendingClutch != null:
      g.autoClutch();
    case Phase.event:
      g.resolveEvent(pick.nextInt(g.pendingEvent!.choices.length));
    case Phase.pathChoice:
      g.chooseRoute(Course.university);
    case Phase.retired:
      break;
  }
}

void main(List<String> args) {
  final n = args.isEmpty ? 400 : int.parse(args.first);
  const starts = {
    '壁・控え・名門': HighStart(),
    'かけっこ・陸上・公立': HighStart(
        kid: KidPlay.run, junior: JuniorYears.track, school: School.local),
    '素振り・中心・新設': HighStart(
        kid: KidPlay.swing, junior: JuniorYears.star, school: School.newClub),
  };
  for (final role in [Role.batter, Role.pitcher]) {
    void line(String label, Game Function(int seed) make, Policy after) {
      final at16 = <double>[];
      var firstWins = 0, pro = 0;
      final ms = Stopwatch()..start();
      for (var s = 0; s < n; s++) {
        final g = make(s);
        at16.add(overall(g.player));
        final pick = Random(s + 9);
        while (g.phase != Phase.retired && !g.turnedPro) {
          _step(g, after, pick);
          if (g.phase == Phase.retired) break;
        }
        firstWins +=
            g.records.firstWhere((r) => r.stage == Stage.highSchool).roundsWon;
        if (g.turnedPro) pro++;
      }
      at16.sort();
      final mean = at16.reduce((a, b) => a + b) / n;
      print('${role.name} $label: 入学時の総合 平均${mean.toStringAsFixed(1)}'
          ' (下1割${at16[n ~/ 10].toStringAsFixed(0)}・上1割${at16[n * 9 ~/ 10].toStringAsFixed(0)})'
          '  1年の夏 平均${(firstWins / n).toStringAsFixed(2)}勝'
          '  プロ入り ${(100 * pro / n).toStringAsFixed(1)}%  ${ms.elapsedMilliseconds ~/ n}ms/人');
    }

    Game six(int s, Policy p) {
      final g = Game.newGame(name: 't', role: role, rng: Random(s));
      final pick = Random(s + 5);
      while (g.stage != Stage.highSchool) {
        _step(g, p, pick);
      }
      g.autoSpend();
      return g;
    }

    for (final after in {'平凡': plain, '上手い': skilled}.entries) {
      line('6歳から(${after.key})', (s) => six(s, after.value), after.value);
      for (final h in starts.entries) {
        line('高校から ${h.key}(${after.key})', (s) {
          final g = Game.newGame(name: 't', role: role, rng: Random(s));
          raiseToHighSchool(g, h.value);
          return g;
        }, after.value);
      }
    }
  }
}
