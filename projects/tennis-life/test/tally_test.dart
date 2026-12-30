import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/tally.dart';

import 'opponents.dart';
import 'readers.dart';

void main() {
  test('試合の数字は得点と合い、1本目は攻めるほど外れ、入ったときのほうが取れる', () {
    final safe = MatchStats(), big = MatchStats();
    for (var seed = 0; seed < 300; seed++) {
      final m = TennisMatch(heroes[seed % heroes.length], opponents[seed % opponents.length], random: Random(seed)), serve = seed.isEven ? 0 : 2;
      var mine = 0, all = 0;
      while (m.winner == null) {
        if (m.bench) m.sit(best(m).copy(serve: serve));
        final p = m.drawPoint() ?? m.drawKey(go: m.moment!.shot != null);
        all++;
        if (p.won) mine++;
        m.settle(p);
      }
      final t = m.tally;
      expect((t.at(Side.me, Stat.points), t.at(Side.foe, Stat.points)), (mine, all - mine));
      expect(m.against.values.fold(0, (a, v) => a + v.$1), all);
      var ends = 0;
      for (final s in Side.values) {
        expect(t.at(s, Stat.firstIn), lessThanOrEqualTo(t.at(s, Stat.serves)));
        expect(t.at(s, Stat.breaks), lessThanOrEqualTo(t.at(s, Stat.chances)));
        ends += t.at(s, Stat.aces) + t.at(s, Stat.winners) + t.at(s.other, Stat.doubles) + t.at(s.other, Stat.errors);
        // 決めた点＋相手のミスが、取った点になる
        expect(t.at(s, Stat.aces) + t.at(s, Stat.winners) + t.at(s.other, Stat.doubles) + t.at(s.other, Stat.errors), t.at(s, Stat.points));
      }
      expect(ends, all);
      expect(MatchStats.from(t.json).json, t.json);
      (serve == 0 ? safe : big).merge(t);
    }
    // ignore: avoid_print
    print('1本目 入れにいく ${safe.firstIn(Side.me)} 攻める ${big.firstIn(Side.me)} ／1本目で ${big.firstWon(Side.me)} 2本目で ${big.secondWon(Side.me)} ／1試合あたり ${[for (final k in Stat.values) '${k.name} ${(big.at(Side.me, k) / 150).toStringAsFixed(1)}'].join(' ')}');
    expect(safe.firstIn(Side.me), greaterThan(big.firstIn(Side.me) + .1));
    expect(big.firstWon(Side.me), greaterThan(big.secondWon(Side.me) + .08));
  });
}
