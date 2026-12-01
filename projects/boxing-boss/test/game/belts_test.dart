import 'dart:convert';

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/promo.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('世界には4団体の王者がいて、全員ちがう選手', () {
    final g = Game.newGame(1);
    final w = g.worldOf(g.fighters.first.cls);
    final ids = [for (final t in Belt.of(Tier.world)) w.champs[t]];
    expect(ids.toSet(), hasLength(4));
    expect(ids.every((id) => id! > 0), isTrue);
    // 王者はランキングの一覧に出ない
    final r = g.ranking(w.cls, Tier.world);
    expect(r.whereType<Npc>().any((n) => ids.contains(n.id)), isFalse);
  });

  test('古い保存（世界王座が1つ）も4団体に直して読める', () {
    final g = Game.newGame(2);
    final w = g.worldOf(g.fighters.first.cls);
    final j = w.toJson();
    final ch = j['ch'] as Map;
    ch..remove('w1')..remove('w2')..remove('w3');
    ch['world'] = ch.remove('w0');
    final back = ClassWorld.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
    expect({for (final t in Belt.of(Tier.world)) back.champs[t]}, hasLength(4));
  });

  test('世界王者が他の団体の王者に勝つと、ベルトが2本になる（統一）', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    final w = g.worldOf(f.cls);
    final a = Belt.of(Tier.world)[0], b = Belt.of(Tier.world)[1];
    w.champs[a] = -f.id;
    final opp = g.npcById(f.cls, w.champs[b]!)!;
    final o = Offer(fighterId: f.id, opp: opp, rounds: 12, purse: 1000, week: g.week, expires: g.week, title: b, fromJa: '', fromEn: '', weak: Weak.body);
    g.fixtures.add(o);
    for (final s in f.stats.keys.toList()) {
      f.stats[s] = 19;
    }
    for (var i = 0; i < 100; i++) {
      final x = g.makeBout(o)..runToEnd();
      if (x.result!.winner == 0) {
        g.applyBout(o, x);
        break;
      }
    }
    expect(g.beltsOf(f), containsAll([a, b]));
  });

  test('王者が40週戦わないと王座を剥奪される', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    g.worldOf(f.cls).champs[Belt.japan] = -f.id;
    f.lastFight = g.week - 41;
    g.nextWeek();
    expect(g.beltsOf(f), isEmpty);
  });

  test('交渉：通れば条件が変わり、流れれば話が消える', () {
    var passed = 0, walked = 0;
    for (var seed = 1; seed <= 40; seed++) {
      final g = Game.newGame(seed);
      final f = g.fighters.first;
      final opp = Npc.make(Rng(seed), 999, f.cls, 'jp', f.overall);
      final o = Offer(fighterId: f.id, opp: opp, rounds: 6, purse: 100000, week: g.week + 5, expires: g.week + 1, fromJa: '', fromEn: '', weak: Weak.body);
      g.offers.add(o);
      final r = g.haggle(o, const Ask(morePurse: true, rematch: true));
      if (r == 1) {
        passed++;
        expect(o.purse, 125000);
        expect(o.rematch, isTrue);
        expect(g.negotiate(o, const Ask(later: true)), isFalse); // 2度目はない
      } else if (r == 2) {
        // 逆提案：報酬+10%だけなら受ける
        g.takeCounter(o);
        expect(o.purse, 110000);
        expect(g.offers, contains(o));
      } else {
        walked++;
        expect(g.offers, isNot(contains(o)));
      }
    }
    expect(passed, greaterThan(0));
    expect(walked, greaterThan(0));
  });

  test('敵地ではジャッジが相手寄りになる', () {
    var home = 0, away = 0;
    final r = Rng(7);
    for (var i = 0; i < 300; i++) {
      final g = Game.newGame(1);
      final a = g.fighters.first, b = Npc.make(r, 500 + i, a.cls, 'as', a.overall).toFighter();
      for (final aw in [false, true]) {
        final bout = Bout(me: a, opp: b, rounds: 8, rng: Rng(i + 1), oppWeak: Weak.body, away: aw)..runToEnd();
        if (bout.result!.method == Method.decision && bout.result!.winner == 0) aw ? away++ : home++;
      }
    }
    expect(home, greaterThan(away));
  });

  test('自主興行：試合を組み、全部終わると収支が出る', () {
    final g = Game.newGame(5);
    g.gym.reputation = 60;
    final card = g.showable();
    final money = g.gym.money;
    final s = g.planShow(1, true, card)!;
    expect(g.fixtures.where((o) => o.show == s.id), hasLength(card.length));
    for (var w = 0; w < 20 && g.shows.isNotEmpty; w++) { // 怪我で1試合が延びることがある
      g.nextWeek();
    }
    expect(g.shows, isEmpty);
    expect(g.gym.money, isNot(money));
    final js = jsonEncode(g.toJson());
    expect(jsonEncode(Game.fromJson(jsonDecode(js) as Map<String, dynamic>).toJson()), js);
  });
}
