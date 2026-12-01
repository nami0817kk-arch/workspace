import 'package:boxing_boss/game/events.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/happen.dart';
import 'package:boxing_boss/game/spirit.dart';
import 'package:boxing_boss/game/twilight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('引退後の道：スカウト係は1週の行動が増え、解説者は評判が上がり、自分のジムは系列になる', () {
    final g = Game.newGame(3);
    final a = g.fighters[0], b = g.fighters[1], c = g.fighters[2];
    a.trust = 80;
    g.retireTo(a, Path.scout);
    expect(g.scoutStaff, 1);
    b.belts = ['japan'];
    b.trust = 80;
    final rep = g.gym.reputation;
    g.retireTo(b, Path.pundit);
    expect(g.punditName, isNotNull);
    expect(g.gym.reputation, greaterThan(rep));
    c.belts = [];
    g.retireTo(c, Path.gym); // 王者でないので選べない→地元へ
    expect(g.sisterGyms, isEmpty);
    expect(g.alumni.length, 3);
    expect(g.fighters.contains(a), isFalse);
  });

  test('花道の試合が組め、チケットが多く売れる。引退を勧めても、亡き父の夢の子はたいてい拒む', () {
    final g = Game.newGame(4);
    final f = g.fighters.firstWhere((x) => !g.booked(x));
    g.farewell(f);
    final o = g.fixtures.firstWhere((x) => x.fighterId == f.id);
    expect(o.event, Ev.farewell);
    o.event = 0;
    final normal = g.ticketSales(f, o);
    o.event = Ev.farewell;
    expect(g.ticketSales(f, o), greaterThan(normal));
    final h = g.fighters.firstWhere((x) => x.id != f.id);
    h.reason = Reason.father;
    h.x.remove('rh');
    var accepted = 0;
    for (var i = 0; i < 40; i++) {
      g.pending = [];
      g.adviseRetire(h);
      if (g.pending.isNotEmpty) accepted++;
    }
    expect(accepted, lessThan(20));
  });

  test('復帰：引退した選手を、年と衰えを足して戻せる', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    final id = f.id;
    g.retireTo(f, Path.home);
    g.week += 60;
    final p = Pending('comeback', -1, g.week, other: 0);
    g.pending = [p];
    final r = g.answer(p, 0);
    expect(r, isNotEmpty);
    expect(g.fighters.any((x) => x.id == id), isTrue);
    expect(g.alumni, isEmpty);
  });
}
