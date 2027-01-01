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
  final unit = (l.rangeMatch()['range'] as Map)['unit'] as double, sure = <String, double>{}, pot = <String, double>{}, marks = <int>[], fits = <String, int>{};
  void ball(Map<String, double> to, double n) {
    // 狙って打つ特性は7割、ほかは3割ほど、伸びやすい打ち方に当たる（range_traits.js で測った得に合わせた）
    final lead = l.gifts.isEmpty ? 0 : l.slot % l.gifts.length;
    for (final (i, t) in l.gifts.indexed) {
      if (r.nextDouble() > (i == lead ? .7 : .3)) continue;
      n *= 1 + l.fitRate(t);
      fits[t.id] = (fits[t.id] ?? 0) + 1;
    }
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
  // お題は、上手い人で7割、ふつうで5割、始めたばかりで3割（range_guests.js）
  l
    ..range = {'won': r.nextDouble() < const {'good': .7, 'usual': .5, 'new': .3}[who]!, 'hole': 3, 'place': 'near', 'marks': marks, 'sure': sure, 'pot': pot, 'hits': l.hits, 'arts': [?art], 'over': over, 'fits': fits}
    ..practice();
}
