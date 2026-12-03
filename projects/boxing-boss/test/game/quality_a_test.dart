import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// 試合本番の点検で見つかった不具合の再発防止（担当 a）
void main() {
  (Fighter, Fighter) pair(int seed) {
    final r = Rng(seed * 7 + 1);
    final a = Fighter.create(r, 1, level: 11, talent: 12);
    final b = Fighter.create(r, 2, level: 11, talent: 12);
    b.stats.addAll(a.stats);
    for (final f in [a, b]) {
      f.traits.clear();
      f.techs.clear();
    }
    return (a, b);
  }

  /// 作戦を固定して最後まで
  Bout fixed(int i, GamePlan mine, GamePlan his, {void Function(Bout)? setup}) {
    final (a, b) = pair(i);
    final bt = Bout(me: a, opp: b, rounds: 10, rng: Rng(i * 31 + 5), oppWeak: Weak.stamina);
    setup?.call(bt);
    bt.c[0].plan = mine.copy();
    bt.c[0].basePlan = mine.copy();
    bt.c[1].plan = his.copy();
    bt.c[1].basePlan = his.copy();
    while (!bt.over) {
      bt.step();
      if (bt.betweenRounds) {
        bt.setCorner(mine, [if (bt.c[0].cut > 0) Care.cut, Care.breath]);
        bt.c[1].plan = his.copy();
        bt.c[1].basePlan = his.copy();
      }
    }
    return bt;
  }

  test('深い傷：結果だけの山場は、傷が深くなったその時だけ止まる（1場面ごとに出続けない）', () {
    for (var i = 0; i < 20; i++) {
      final (a, b) = pair(i);
      final bt = Bout(me: a, opp: b, rounds: 10, rng: Rng(i + 1), oppWeak: Weak.body, coachAbsent: true);
      bt.c[0].cut = 2; // 始めから深い傷
      var stops = 0, lastRound = -1, lastMoment = -1, consec = 0, maxConsec = 0;
      while (bt.runUntilDrama()) {
        stops++;
        consec = bt.round == lastRound && bt.moment == lastMoment + 1 ? consec + 1 : 1;
        if (consec > maxConsec) maxConsec = consec;
        lastRound = bt.round;
        lastMoment = bt.moment;
      }
      expect(maxConsec, lessThan(3));
      expect(stops, lessThan(15));
    }
  });

  test('結果だけ：合間で止まってから結果を待つと、手当ては1度だけかかる', () {
    var checked = 0;
    for (var i = 0; i < 40 && checked < 5; i++) {
      final (a, b) = pair(i);
      final bt = Bout(me: a, opp: b, rounds: 6, rng: Rng(i + 9), oppWeak: Weak.body, coachAbsent: true);
      while (bt.runUntilDrama()) {
        if (!bt.betweenRounds) continue;
        // 合間で止まった：まだ手当てはかかっていない（リングに向かえば画面で1度だけかける）
        final st = bt.c[0].st;
        if (st > 90) continue;
        bt.setCorner(bt.c[0].plan, const [Care.breath]);
        expect(bt.c[0].st, greaterThan(st));
        checked++;
        break;
      }
    }
    expect(checked, greaterThan(0));
  });

  test('命中率は100%を超えない（カウンターも打った数に入る）', () {
    for (var i = 0; i < 80; i++) {
      final bt = fixed(i, Way.counterWait.plan(), Way.swarm.plan());
      for (final x in bt.c) {
        expect(x.landed, lessThanOrEqualTo(x.thrown));
      }
      expect(bt.reasons().any((r) => RegExp(r'命中(1[0-9]{2}|[2-9][0-9]{2})%').hasMatch(r[0])), isFalse);
    }
  });

  test('ダウンを奪った側が10、奪われた側は 9−ダウンの差（9-9 にならない）。10-10 はたまに', () {
    var rounds = 0, even = 0, downRounds = 0;
    for (var i = 0; i < 150; i++) {
      final r = Rng(i * 7 + 1);
      final a = Fighter.create(r, 1, level: 11, talent: 12), b = Fighter.create(r, 2, level: 11, talent: 12);
      final bt = Bout(me: a, opp: b, rounds: 10, rng: Rng(i + 5), oppWeak: Weak.chin);
      bt.c[0].conduct = 0; // 減点が混ざらないように
      bt.c[1].conduct = 0;
      final last = [0, 0];
      while (!bt.over) {
        final cards = bt.roundCards.length;
        final d0 = bt.c[0].downs, d1 = bt.c[1].downs;
        bt.step();
        if (bt.roundCards.length == cards) continue;
        final n0 = d0 - last[0] + (bt.c[0].downs - d0), n1 = d1 - last[1] + (bt.c[1].downs - d1);
        last[0] = bt.c[0].downs;
        last[1] = bt.c[1].downs;
        for (final p in bt.roundCards.last.points) {
          rounds++;
          if (p[0] == 10 && p[1] == 10) even++;
          if (n0 != n1) {
            downRounds++;
            final w = n0 < n1 ? 0 : 1;
            expect(p[w], 10, reason: '$p');
            expect(p[1 - w], 9 - (n0 - n1).abs(), reason: '$p');
          } else if (n0 == 0) {
            expect(p.contains(10), isTrue, reason: 'ダウンのないラウンドで 9-9 は付かない $p');
          }
        }
      }
    }
    expect(downRounds, greaterThan(0));
    expect(even / rounds, lessThan(0.06));
  });

  test('故意のバッティングの傷で止まれば反則した側の失格・偶然の傷は4R終了前なら負傷引き分け', () {
    var dqByButt = 0;
    for (var i = 0; i < 400; i++) {
      final bt = fixed(i, Way.bodyAttack.plan(), Way.bodyAttack.plan(), setup: (b) {
        b.c[0].conduct = 2;
        b.c[1].conduct = 2;
      });
      final res = bt.result!;
      final calls = bt.calls.map((c) => c.ja).toList();
      if (calls.any((t) => t.contains('故意のバッティングによる傷と判断され'))) {
        dqByButt++;
        expect(res.method, Method.dq);
      }
      // 反則した側が「パンチの傷」のTKOで勝つことはない
      if (res.method == Method.tko && calls.any((t) => t.contains('パンチによる傷'))) {
        final loser = bt.c[1 - res.winner];
        expect(loser.foulCuts > 0 && loser.foulCuts >= loser.punchCuts, isFalse);
      }
      if (calls.any((t) => t.contains('バッティングによる傷と判断された'))) {
        if (res.round <= 4) {
          expect(res.method, Method.techDraw);
        } else {
          expect([Method.techDecision, Method.techDraw], contains(res.method));
          expect(bt.roundCards.last.round, res.round); // 止まったラウンドも採点した
        }
      }
    }
    expect(dqByButt, greaterThan(0));
  });

  test('相手の最初の作戦：basePlan と plan は別の物', () {
    final (a, b) = pair(3);
    final bt = Bout(me: a, opp: b, rounds: 8, rng: Rng(3), oppWeak: Weak.body);
    expect(identical(bt.c[1].plan, bt.c[1].basePlan), isFalse);
    expect(bt.c[1].plan.summary, bt.c[1].basePlan!.summary);
  });

  test('英語の実況：ジャブの文に動詞がある・距離の言葉は文頭', () {
    for (var i = 0; i < 20; i++) {
      final bt = fixed(i, Way.jabOut.plan(), Way.jabOut.plan());
      for (final c in bt.calls) {
        expect(c.en.contains(', a sharp jab'), isFalse, reason: c.en);
        expect(RegExp(r'^\S+ (from range|up close|stepping in),').hasMatch(c.en), isFalse, reason: c.en);
      }
    }
  });

  test('サウスポーのストレートは左・フックは右（カウンターの文も）', () {
    var lefts = 0, found = 0;
    for (var s = 0; found < 15 && s < 400; s++) {
      final r = Rng(s * 3 + 2);
      final a = Fighter.create(r, 1, level: 11, talent: 12), b = Fighter.create(r, 2, level: 11, talent: 12);
      if (a.stance != Stance.southpaw || b.stance != Stance.southpaw) continue;
      found++;
      final bt = Bout(me: a, opp: b, rounds: 10, rng: Rng(s), oppWeak: Weak.body);
      bt.runToEnd(plan: Way.trade.plan());
      final mine = bt.calls.where((c) => c.side >= 0).map((c) => c.ja);
      expect(mine.any((t) => t.contains('右ストレート') || t.contains('左フック')), isFalse);
      lefts += mine.where((t) => t.contains('左ストレート') || t.contains('右フック')).length;
    }
    expect(lefts, greaterThan(0));
  });

  test('見立ての揺れは試合ごとの種で変わる', () {
    Lang.ja = true;
    final reads = <String>{};
    for (var s = 0; s < 30; s++) {
      final (a, b) = pair(5);
      final bt = Bout(me: a, opp: b, rounds: 6, rng: Rng(11), oppWeak: Weak.body, eye: 2)..seed = s * 1001;
      while (!bt.betweenRounds) {
        bt.step();
      }
      reads.add(bt.scoreRead());
    }
    expect(reads.length, greaterThan(1));
  });

  test('計量の失敗と研究してきたかは、画面に入り直しても変わらない', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    f.x['lw'] = [Way.jabOut.index, Way.jabOut.index];
    final opp = g.ranking(f.cls, Tier.japan).whereType<Npc>().first;
    final o = Offer(fighterId: f.id, opp: opp, rounds: 8, purse: 1, week: g.week, expires: g.week, fromJa: '', fromEn: '', weak: Weak.body);
    g.fixtures.add(o);
    final first = g.makeBout(o);
    for (var i = 0; i < 10; i++) {
      final again = g.makeBout(o);
      expect(again.missedWeight, first.missedWeight);
      expect(again.studied, first.studied);
    }
  });

  test('戦い方「頭を振って潜る」は強すぎない・カウンター待ちに負け越す。「よける」は同じ作戦でガードより大きく勝たない', () {
    double vs(GamePlan a, GamePlan b, {int n = 120}) {
      var pts = 0.0;
      for (var i = 0; i < n; i++) {
        final r = fixed(i, a, b).result!;
        pts += r.winner == 0 ? 1 : r.winner == -1 ? 0.5 : 0;
      }
      return pts / n;
    }

    expect(vs(Way.duckIn.plan(), Way.counterWait.plan()), lessThan(0.45));
    expect(vs(Way.duckIn.plan(), Way.trade.plan()), lessThan(0.97));
    final slip = Way.trade.plan()..guard = Guard.slip;
    expect(vs(slip, Way.trade.plan()), lessThan(0.75));
  });

  test('「倒しに行け」を毎回かけても得にならない。相手が弱った時に使えば得', () {
    double rate({required bool always, bool weakOnly = false}) {
      var pts = 0.0;
      const n = 300;
      for (var i = 0; i < n; i++) {
        final (a, b) = pair(i);
        a.trust = 60;
        final bt = Bout(me: a, opp: b, rounds: 10, rng: Rng(i * 13 + 7), oppWeak: Weak.stamina);
        final mine = Way.trade.plan(), his = Way.trade.plan();
        bt.c[0].plan = mine.copy();
        bt.c[0].basePlan = mine.copy();
        bt.c[1].plan = his.copy();
        bt.c[1].basePlan = his.copy();
        while (!bt.over) {
          bt.step();
          if (bt.betweenRounds) {
            final use = always || (weakOnly && bt.c[1].hp < 45);
            bt.setCorner(mine, [if (bt.c[0].cut > 0) Care.cut, Care.breath], word: use ? Word.goForKo : null);
            bt.c[1].plan = his.copy();
            bt.c[1].basePlan = his.copy();
          }
        }
        final r = bt.result!;
        pts += r.winner == 0 ? 1 : r.winner == -1 ? 0.5 : 0;
      }
      return pts / n;
    }

    final none = rate(always: false), always = rate(always: true), weak = rate(always: false, weakOnly: true);
    expect(always, lessThan(none + 0.04));
    expect(weak, greaterThan(always));
  });
}
