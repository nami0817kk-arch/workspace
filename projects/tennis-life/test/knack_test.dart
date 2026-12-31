import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/l10n.dart';

import 'career_test.dart' show live;
import 'season_test.dart' show careful;

void main() {
  // 互角の相手に、特性1つでどれだけ勝率が動くか。小さく、向きが合っていること
  double rate(Set<Knack> mine, int foeId) {
    const p = Player(Say('a', 'a'), Style.allRound, [60, 60, 60, 60, 60, 60, 60, 60]);
    var won = 0;
    for (var i = 0; i < 1500; i++) {
      final m = TennisMatch(p, Opponent(p, Surface.hard, const Say('', ''), const Say('', ''), id: foeId), random: Random(i), knacks: mine, grand: true)..playOut();
      if (m.winner == Side.me) won++;
    }
    return won / 1500;
  }

  test('特性は場面でだけ効き、勝率を大きくは動かさない', () {
    // 相手の特性が無い番号は無いので、同じ相手で比べる
    final none = rate({}, 1);
    for (final k in Knack.values) {
      final r = rate({k}, 1);
      // ignore: avoid_print
      print('${k.name.padRight(12)} ${(r * 100).toStringAsFixed(1)}%（無し ${(none * 100).toStringAsFixed(1)}%）');
      expect((r - none).abs(), lessThan(.09), reason: '${k.name} が強すぎる');
      if (k != Knack.clay && k != Knack.grass && k != Knack.finals) expect(k.good ? r >= none - .02 : r <= none + .02, isTrue, reason: '${k.name} の向き');
    }
  });

  // 前は、条件を満たした特性が3つ以上あると、毎試合1つ付いて1つ外れていた
  test('良い特性は、付いてすぐ外れるのをくり返さない', () {
    var matches = 0, gained = 0;
    for (var seed = 0; seed < 4; seed++) {
      final s = live(seed, (s) {
        gained += s.news.where((n) => n.ja.startsWith('良い特性')).length;
        return careful(s);
      }).s;
      matches += s.wins + s.losses;
    }
    // ignore: avoid_print
    print('$matches 試合で、良い特性が $gained 回');
    expect(gained, greaterThan(8));
    expect(gained / matches, lessThan(.1));
  });

  test('相手の特性は1つか2つ', () {
    for (var id = 0; id < 120; id++) {
      final o = Opponent(const Player(Say('a', 'a'), Style.power, [50, 50, 50, 50, 50, 50, 50, 50]), Surface.hard, const Say('', ''), const Say('', ''), id: id);
      expect(o.knacks.length, inInclusiveRange(1, 2));
    }
  });
}
