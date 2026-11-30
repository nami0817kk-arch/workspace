import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/rookie.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('負傷引き分けはバッティングの傷のときだけ。パンチの傷で止まればTKO', () {
    var draws = 0, tkoByCut = 0;
    for (var i = 0; i < 400; i++) {
      final r = Rng(i + 11);
      final a = Fighter.create(r, 1, level: 10), b = Fighter.create(r, 2, level: 10);
      a.parts[Part.brow] = 80;
      b.parts[Part.brow] = 80;
      final bt = Bout(me: a, opp: b, rounds: 8, rng: Rng(i), oppWeak: Weak.body);
      final res = bt.runToEnd();
      if (res.method == Method.techDraw || res.method == Method.techDecision) {
        draws++;
        expect(bt.c.any((x) => x.buttCuts > 0 && x.buttCuts >= x.punchCuts && x.cut >= 3), isTrue);
      }
      if (bt.calls.any((c) => c.ja.contains('パンチによる傷と判断され'))) {
        tkoByCut++;
        expect(res.method, Method.tko);
      }
    }
    expect(tkoByCut, greaterThan(0));
    expect(draws, lessThan(tkoByCut));
  });

  test('新人王戦：春に申し込むと7月から回が組まれ、勝ち抜けば全日本新人王', () {
    final g = Game.newGame(8);
    final f = g.fighters.firstWhere((x) => x.license == License.c || x.license == License.b);
    f.wins = 2;
    f.losses = 0;
    for (final s in Stat.values) {
      f.stats[s] = 13;
      f.ceil[s] = 16;
    }
    g.fixtures.removeWhere((o) => o.fighterId == f.id);
    expect(g.canEnterRookie(f), isTrue);
    g.enterRookie(f);
    expect(g.inRookie(f), isTrue);
    expect(g.canEnterRookie(f), isFalse);
    var sawRound = false;
    for (var w = 0; w < 50 && !f.honors.any((h) => h.contains('全日本')); w++) {
      f.injuryWeeks = 0;
      f.restWeeks = 0;
      f.fatigue = 0;
      if (g.fixtures.any((o) => o.fighterId == f.id && o.rookieRound > 0)) sawRound = true;
      g.nextWeek();
      if (!g.inRookie(f) && !f.honors.any((h) => h.contains('全日本'))) break;
    }
    expect(sawRound, isTrue);
    // 強い選手なので勝ち抜き、東日本と全日本の新人王になる
    expect(f.honors.any((h) => h.contains('東日本新人王')), isTrue);
    expect(f.honors.any((h) => h.contains('全日本新人王')), isTrue);
    expect(Rookie.rounds.length, 5);
  });
}
