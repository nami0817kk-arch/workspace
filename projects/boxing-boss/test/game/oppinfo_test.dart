import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/match.dart';
import 'package:boxing_boss/game/oppinfo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('相手の詳しい情報：直近の試合は戦績と食い違わず、同じ相手なら毎回同じ', () {
    for (var seed = 1; seed <= 20; seed++) {
      final g = Game.newGame(seed);
      final f = g.fighters.first;
      for (final o in g.matchOptions(f)) {
        final n = o.opp;
        final a = g.oppReport(f, n), b = g.oppReport(f, n);
        expect(a.recent.length, (n.wins + n.losses).clamp(0, 5));
        expect(a.recent.where((x) => x.win).length, lessThanOrEqualTo(n.wins));
        expect(a.recent.where((x) => !x.win).length, lessThanOrEqualTo(n.losses));
        expect(a.recent.where((x) => x.win && x.ko).length, lessThanOrEqualTo(n.kos));
        expect([for (final x in a.recent) x.opp], [for (final x in b.recent) x.opp]);
        expect(a.koRate, inInclusiveRange(0, 1));
        expect(a.strengths, isNotEmpty);
      }
    }
  });

  test('ビデオ研究を重ねると読みが深まり、弱みが見えてくる', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    final n = g.matchOptions(f).first.opp;
    final o = Offer(fighterId: f.id, opp: n, rounds: 4, purse: 100000, week: g.week + 6, expires: g.week + 6, fromJa: '', fromEn: '', weak: Weak.body);
    final before = g.oppReport(f, n, o: o);
    o.studied = 3;
    final after = g.oppReport(f, n, o: o);
    expect(after.depth, before.depth + 9);
    expect(after.hidden, lessThanOrEqualTo(before.hidden));
    expect(after.weaknesses.length, greaterThanOrEqualTo(before.weaknesses.length));
    // 保存しても回数は残る
    expect(Offer.fromJson(o.toJson()).studied, 3);
  });

  test('「この話を受けると」：勝ったら・負けたら・お金・休みが並ぶ', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    final n = g.matchOptions(f).first.opp;
    final o = Offer(fighterId: f.id, opp: n, rounds: 4, purse: 100000, week: g.week + 6, expires: g.week + 6, fromJa: '', fromEn: '', weak: Weak.body);
    final lines = g.offerOutcome(f, o);
    expect(lines.any((l) => l.good || l.ja.startsWith('勝')), isTrue);
    expect(lines.any((l) => l.bad), isTrue);
    expect(lines.any((l) => l.ja.contains('チケット')), isTrue);
    expect(lines.last.ja, contains('休養'));
  });
}
