import 'dart:math';

import 'gear.dart';
import 'life.dart';

/// 用具の契約。[gear] を使って自分で打った大会だけが、数に入る。1年で終わり。物はもらえない（買うのは自分）。
/// [goal] は、play 大会に出る・top 5位までに入る・win 優勝・perf 会心の数。[fee] は結んだときの、[bonus] は果たしたときのお金（万円）。
typedef Deal = ({int maker, String gear, String goal, int need, int fee, int bonus});

/// 去年の賞金の順位ごとの、契約の大きさ（万円）。
int _worth(int rank) => rank <= 10 ? 1600 : rank <= 30 ? 800 : rank <= 50 ? 300 : 100;

/// 年の初めに来る話。1つ目は、いま使っている物での、かたい話。2つ目は、店のちがう物での、大きな話。
List<Deal> dealsFor(Life l) {
  final from = Random(l.age * 31 + l.gen * 7 + l.shots), worth = _worth(l.seasons.lastOrNull?.rank ?? 99);
  T one<T>(List<T> all) => all[from.nextInt(all.length)];
  final mine = [for (final id in l.use) if (gearOf(id).price > 0) gearOf(id)];
  final shop = [for (final g in gears) if (g.slot < kitSlots && g.price > 0 && l.costFor(g) <= l.cash && !l.have.contains(g.id)) g]..sort((a, b) => b.price - a.price);
  final m = from.nextInt(4);
  Deal make(int k, Gear g, (String, int) goal, double size) {
    final all = worth * size + (l.have.contains(g.id) ? 0 : g.price * .4);
    int round(double v) => max(1, v >= 100 ? (v / 10).round() * 10 : v.round());
    return (maker: (m + k) % 4, gear: g.id, goal: goal.$1, need: goal.$2, fee: round(all * .3), bonus: round(all * .7));
  }

  return [
    if (mine.isNotEmpty) make(0, one(mine), one(const [('play', 2), ('perf', 6)]), .7),
    // 手の届くうち、高いほうの4つから
    if (shop.isNotEmpty) make(1, one(shop.take(4).toList()), one(const [('top', 2), ('win', 1), ('perf', 12)]), 1.6),
  ];
}
