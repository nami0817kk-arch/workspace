// 特性ごとに、本物の Life を最後まで歩かせて、能力の伸びを比べる。dart run tool/golf/traits.dart [人生の数]
import 'dart:io';
import 'dart:math';

import 'package:golf_life/game/life.dart';

void main(List<String> args) {
  final lives = int.parse(args.firstOrNull ?? '24');
  for (final trait in [null, ...traits]) {
    final at = {for (final a in const [19, 25, 31, 45]) a: <double>[]}, ends = <double>[], leans = <double>[];
    for (var n = 0; n < lives; n++) {
      final rng = Random(n), l = Life(family: 'a', given: String.fromCharCode(98 + n % 20), female: false, gifts: [?trait], random: Random(n));
      // 物は買わない
      double sum() => l.skills.fold(0, (a, b) => a + b) / 36;
      final seen = <int>{};
      while (l.step != Step.end) {
        if (at.containsKey(l.age) && seen.add(l.age)) at[l.age]!.add(sum());
        switch (l.step) {
          case Step.month:
            l.tired > 1 && trait?.id != 'tank' ? l.rest() : l.train(l.suggest(l.pts + l.dose));
          case Step.daily:
            l
              ..answer(0)
              ..leaveDaily();
          case Step.tale:
            l.leaveTale();
          case Step.home when l.year > 0:
            l.go(l.advice);
          case Step.home || Step.board:
            final won = rng.nextDouble() < .33, place = won ? 1 : 2 + rng.nextInt(12);
            l
              ..hole({'card': [[4, 4], [4, 4], [won ? 3 : 5, 4]], 'sum': won ? [-30, 0] : [0, -1], 'marks': const <String, dynamic>{}, 'n': 12, 'perf': 2, 'water': 0, 'save': 1, 'putt': 2, 'gauge': 0, 'day': const [2, 4, 2], 'field': const []})
              ..finish(place, won ? 0 : 2);
          case Step.result:
            l.leaveResult();
          case Step.draft:
            l.depart();
          case Step.end:
        }
      }
      ends.add(sum());
      if (trait?.area case final a?) leans.add(l.areaOf(a).toDouble());
    }
    double av(List<double> a) => a.isEmpty ? 0 : a.reduce((x, y) => x + y) / a.length;
    stdout.writeln('${(trait?.id ?? 'なし').padRight(8)} ${[for (final e in at.entries) '${e.key}歳 ${av(e.value).toStringAsFixed(1)}'].join('  ')}  引退 ${av(ends).toStringAsFixed(1)}${leans.isEmpty ? '' : '  その分野 ${av(leans).toStringAsFixed(1)}'}');
  }
}
