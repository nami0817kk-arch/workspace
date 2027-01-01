// 月の練習を、打たずに済ませる打ち手。測る道具とテストが使う。数字は tool/golf/range.js で測った値
import 'dart:math';

import 'package:golf_life/game/life.dart';

/// 腕ごとの、はじめの3球の1球の点と、「もう1球」の（点、外す割合）。
const hands = {
  'good': (9.0, [(8.3, .05), (7.6, .14), (7.0, .2)]),
  'usual': (8.0, [(7.2, .17), (7.0, .2), (6.0, .28)]),
  'new': (6.6, [(5.8, .33), (5.4, .4), (4.5, .5)]),
};

/// 分野 [area] を多めに、3球と、[more] 球までの「もう1球」を打って、月を終える。[art] は、ひらめいた技。
void practiceAs(Life l, Random r, String who, Area area, {int more = 1, String? art}) {
  final (first, extra) = hands[who]!;
  final unit = (l.rangeMatch()['range'] as Map)['unit'] as double, sure = <String, double>{}, pot = <String, double>{}, marks = <int>[];
  void ball(Map<String, double> to, double n) {
    final own = [...area.parts]..shuffle(r), all = [...Part.values]..shuffle(r), parts = [...own.take(3), ...all.take(2), Area.body.parts[r.nextInt(6)]];
    for (final (i, p) in parts.indexed) {
      to[p.name] = (to[p.name] ?? 0) + n * unit * const [.25, .2, .15, .15, .1, .15][i];
    }
  }

  for (var i = 0; i < 3; i++) {
    ball(sure, first);
    marks.add(2);
  }
  var over = false;
  for (var i = 0; i < more && !over; i++) {
    final (n, miss) = extra[i];
    over = r.nextDouble() < miss;
    marks.add(over ? 0 : 2);
    over ? pot.clear() : ball(pot, n * (1.5 + .5 * i));
  }
  l
    ..range = {'hole': 3, 'place': 'near', 'marks': marks, 'sure': sure, 'pot': pot, 'hits': l.hits, 'arts': [?art], 'over': over}
    ..practice();
}
