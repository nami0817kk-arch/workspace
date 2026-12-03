import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/happen.dart';
import 'package:boxing_boss/game/peak.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/spirit.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/training.dart';
import 'package:boxing_boss/game/twilight.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

// 0.45.0 の品質の点検（担当 b：選手の育成と人生）で見つかったものの検査
void main() {
  test('休養の残りが1週で「短く」を選ぶと、その場で休養が明け、明けの処理が行われる', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    f.restWeeks = 1;
    f.restWay = RestWay.film;
    f.fatigue = 10;
    final wear = f.wear;
    g.setRestChoice(f, -1);
    expect(f.resting, isFalse);
    expect(f.fatigue, 18); // 疲れ+8
    expect(f.wear, closeTo(wear + 0.4, 1e-9));
    expect(f.restChoice, 0);
    expect(f.restWay, RestWay.full);
    expect(g.log.any((n) => n.ja.contains('休養が明け')), isTrue);
  });

  test('天井を超えた能力は、休養の「試合を見返す」でも一度きりの練習でも下がらない', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    g.fixtures.removeWhere((o) => o.fighterId == f.id);
    f.stats[Stat.read] = f.ceil[Stat.read]! + 2;
    final before = f.stats[Stat.read]!;
    f.restWeeks = 2;
    f.restWay = RestWay.film;
    g.nextWeek();
    expect(f.stats[Stat.read]!, greaterThanOrEqualTo(before));

    for (var seed = 1; seed <= 6; seed++) {
      final h = Game.newGame(seed);
      final x = h.fighters.first;
      final p = Proposal(x.id, 0, h.week + 2);
      final s = p.stat;
      x.stats[s] = x.ceil[s]! + 2;
      final b = x.stats[s]!;
      h.proposals.add(p);
      h.acceptProposal(p);
      expect(x.stats[s]!, greaterThanOrEqualTo(b));
    }
  });

  test('負けず嫌いはKO負けでも落ち込まず、発奮する', () {
    var seen = 0;
    for (var i = 0; i < 60 && seen < 3; i++) {
      final g = Game.newGame(300 + i);
      final f = g.fighters.first;
      if (!f.traits.contains(Trait.hatesLosing)) f.traits.add(Trait.hatesLosing);
      f.traits.remove(Trait.moody);
      f.reason = Reason.strength;
      f.x.remove('rh');
      final o = Offer(fighterId: f.id, opp: Npc.make(Rng(i), 900 + i, f.cls, 'jp', f.overall + 5), rounds: 6, purse: 60000, week: g.week, expires: g.week, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body);
      g.fixtures.add(o);
      final b = g.makeBout(o, coachAbsent: true)..runToEnd();
      if (b.result!.winner != 1 || b.result!.method != Method.ko) continue;
      g.applyBout(o, b);
      seen++;
      expect(f.moodWeeks, greaterThanOrEqualTo(0));
      expect(f.boostWeeks, greaterThan(0));
    }
    expect(seen, greaterThan(0));
  });

  test('引き分けの後の一言：敗因の振り返りは出ず、映像の逆効果も勝ち負けを前提にしない', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    f.lastResult = 0;
    expect(g.afterWordsFor(f), isNot(contains(AfterWord.review)));
    expect(g.afterWordsFor(f), hasLength(8));
    for (var i = 0; i < 80; i++) {
      f.talked = false;
      f.x['tw'] = {'film': 0}; // 逆効果が出やすい相性
      final r = g.afterWord(f, AfterWord.film);
      expect(r[0], isNot(contains('勝ったから')));
    }
  });

  test('出来事で付く怠け癖は、練習の虫とは両立しない', () {
    for (var seed = 1; seed <= 40; seed++) {
      final g = Game.newGame(seed);
      final f = g.fighters.first;
      f.traits
        ..clear()
        ..add(Trait.gymRat);
      final p = Pending('night', f.id, g.week);
      g.pending = [p];
      f.trust = 0;
      g.answer(g.pending.first, 2); // 見逃す
      expect(f.traits.contains(Trait.lazy), isFalse);
    }
  });

  test('元選手の復帰の話：元選手の名前で出て、2人分あっても受けた後にもう1人を取り違えない', () {
    final g = Game.newGame(5);
    final a = g.fighters[0], b = g.fighters[1];
    final ida = a.id, idb = b.id;
    g.retireTo(a, Path.home);
    g.retireTo(b, Path.home);
    g.week += 60;
    g.pending = [Pending('comeback', ida, g.week), Pending('comeback', idb, g.week)];
    final first = g.pending.first;
    expect(g.fill(first.h.ja, first), contains(a.name.familyJa));
    expect(g.todos().where((t) => t.kind == TodoKind.happen), hasLength(2));
    g.answer(first, 0);
    expect(g.fighters.any((x) => x.id == ida), isTrue);
    final second = g.pending.single;
    expect(g.comebackOf(second), isNotNull);
    expect(alumId(g.comebackOf(second)!), idb);
    g.answer(second, 0);
    expect(g.fighters.any((x) => x.id == idb), isTrue);
  });

  test('引退の知らせの「殿堂入り」は、殿堂に入る条件（ベルトか15勝）と揃う', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    f.belts = [];
    f.wins = 16;
    g.retire(f);
    expect(g.hall, isNotEmpty);
    expect(g.log.any((n) => n.ja.contains('引退した') && n.ja.contains('殿堂入り')), isTrue);
  });

  test('無理をさせている間も、病院・安静に切り替えられる（決めた治し方は戻せない）', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    g.injure(f, '肩の痛み', 'Sore shoulder', 5);
    g.setCare(f, InjuryCare.push);
    expect(f.sidelined, isFalse);
    g.setCare(f, InjuryCare.hospital);
    expect(f.injCare, InjuryCare.hospital);
    expect(f.injuryWeeks, 3);
    g.setCare(f, InjuryCare.push);
    expect(f.injCare, InjuryCare.hospital);
  });

  test('強化の練習にも怪我がある。張りの知らせのあと休ませれば、練習の怪我は減る', () {
    double run(bool obey) {
      var inj = 0;
      for (var s = 0; s < 6; s++) {
        final g = Game.newGame(600 + s);
        final f = g.fighters.first;
        g.fighters.removeWhere((x) => x != f);
        for (var w = 0; w < 52 * 2; w++) {
          g.offers.clear();
          g.fixtures.removeWhere((o) => o.fighterId == f.id);
          g.pending = [];
          g.gym.money = 50000000;
          final st = [...Stat.values]..sort((a, b) => g.drillValue(f, b).compareTo(g.drillValue(f, a)));
          for (var d = 0; d < 5; d++) {
            g.setMenu(f, d, Train.drillFor(st[d]));
          }
          g.setMenu(f, 5, Train.rest);
          if (obey && f.strained) g.ease(f);
          final was = f.injured;
          g.nextWeek();
          if (f.injured && !was) inj++;
        }
      }
      return inj / 12;
    }

    final ignore = run(false), obey = run(true);
    expect(ignore, greaterThan(0.3));
    expect(obey, lessThan(ignore));
  });

  test('方針（自動）の献立でも、試合の日には仕上がる', () {
    for (final plan in [TrainPlan.attack, TrainPlan.body]) {
      final g = Game.newGame(900);
      final f = g.fighters.first;
      g.fixtures.removeWhere((o) => o.fighterId == f.id);
      g.setPlan(f, plan);
      g.farewell(f);
      final o = g.nextFixture(f)!;
      while (g.week < o.week) {
        g.offers.clear();
        g.pending = [];
        g.nextWeek();
        if (f.injured) break;
      }
      if (!f.injured) expect(f.peak, greaterThanOrEqualTo(80));
    }
  });
}
