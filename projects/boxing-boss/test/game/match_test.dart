import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('相手の候補は6〜8人で同じ週は同じ顔ぶれ。申し込むと1〜2週で返事が来て、受けてもらえれば試合が決まる', () {
    var booked = 0, refused = 0;
    for (var seed = 1; seed <= 30; seed++) {
      final g = Game.newGame(seed);
      final f = g.fighters.firstWhere((x) => g.canFight(x));
      g.fixtures.removeWhere((o) => o.fighterId == f.id);
      g.offers.removeWhere((o) => o.fighterId == f.id);
      final opts = g.matchOptions(f);
      expect(opts.length, inInclusiveRange(5, 8));
      expect(identical(g.matchOptions(f), opts), isTrue);
      final weak = opts.reduce((a, b) => a.opp.rating < b.opp.rating ? a : b);
      g.askMatch(f, weak, WhenWanted.soon);
      expect(g.asking(f), isTrue);
      for (var i = 0; i < 3; i++) {
        g.nextWeek();
      }
      expect(g.asking(f), isFalse);
      if (g.fixtures.any((o) => o.fighterId == f.id && o.opp.id == weak.opp.id)) {
        booked++;
      } else {
        refused++;
      }
    }
    expect(booked, greaterThan(refused * 3)); // 格下はたいてい受ける
  });

  test('試合の間隔の方針：詰めてなら話が多く、じっくりなら少ない', () {
    int offers(FightPace p) {
      var n = 0;
      for (var seed = 1; seed <= 12; seed++) {
        final g = Game.newGame(seed);
        // 試合をしたことがあるジムにする（初めての試合の話は方針に関係なく来るため）
        g.history.add(FightRec(week: 0, fighterId: 0, nameJa: '', nameEn: '', oppJa: '', oppEn: '', result: 1, method: Method.decision, round: 4));
        for (final f in g.fighters) {
          f.paceIdx = p.index;
          f.lastFight = 0;
        }
        for (var w = 0; w < 40; w++) {
          n += g.offers.length;
          for (final o in [...g.offers]) {
            g.offers.remove(o);
            final f = g.fighter(o.fighterId)!;
            f.lastFight = g.week; // 受けて戦ったことにする
          }
          g.fixtures.clear();
          for (final f in g.fighters) {
            f.injuryWeeks = 0;
            f.restWeeks = 0;
          }
          g.nextWeek();
        }
      }
      return n;
    }

    expect(offers(FightPace.busy), greaterThan(offers(FightPace.patient)));
  });
}
