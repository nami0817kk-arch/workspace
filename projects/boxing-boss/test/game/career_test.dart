import 'dart:convert';

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// 自動で遊ぶ会長：話は受け、入門は枠まで取り、疲れたら休ませる
void autoplay(Game g, int weeks, {bool scout = true}) {
  for (var i = 0; i < weeks; i++) {
    for (final o in [...g.offers]) {
      final f = g.fighter(o.fighterId);
      if (f != null && !f.injured) g.acceptOffer(o);
    }
    for (final p in [...g.prospects]) {
      if (!g.slotsFull && p.fighter.potential > 11) g.acceptProspect(p);
    }
    if (scout && g.fighters.length < 4 && g.gym.money > 1500000 && g.canScout(Scout.amateur)) g.scout(Scout.amateur);
    for (final f in [...g.fighters]) {
      if (f.fatigue > 60) {
        for (var d = 0; d < 6; d++) {
          g.setMenu(f, d, d.isEven ? Train.rest : defaultMenu[d]);
        }
      } else {
        for (var d = 0; d < 6; d++) {
          g.setMenu(f, d, defaultMenu[d]);
        }
      }
      if (f.age >= 35 || f.wear > 70 || f.retireAdvised) {
        g.retire(f, asTrainer: g.gym.trainers.length < 2);
        continue;
      }
      // 話が来ないときは、勝てそうな上の相手か王座に自分から申し込む
      if (!g.booked(f) && !f.injured && g.week - f.lastFight > 8 && g.week - f.lastChallenge > 8) {
        final t = g.challengeTargets(f).where((x) => x.$3 || x.$1.points < f.pts + 0.3).toList();
        if (t.isNotEmpty) {
          final pick = t.firstWhere((x) => x.$3, orElse: () => t.first);
          g.challenge(f, pick.$1, pick.$2, pick.$3);
        }
      }
    }
    g.nextWeek();
  }
}

void main() {
  test('試合は最後まで決着する（KO・判定など）', () {
    final r = Rng(5);
    var kos = 0, decisions = 0;
    for (var i = 0; i < 200; i++) {
      final a = Fighter.create(r, 1, level: 8, talent: 12), b = Fighter.create(r, 2, level: 8, talent: 12);
      final bout = Bout(me: a, opp: b, rounds: 6, rng: Rng(i + 1), oppWeak: Weak.body);
      final res = bout.runToEnd();
      expect(res.round, inInclusiveRange(1, 6));
      if (res.method == Method.ko || res.method == Method.tko) kos++;
      if (res.method == Method.decision) decisions++;
    }
    // 同じ力どうしなら KO も判定もそれなりにある
    expect(kos, greaterThan(20));
    expect(decisions, greaterThan(40));
  });

  test('強い方がたいてい勝つ', () {
    final r = Rng(8);
    var wins = 0;
    for (var i = 0; i < 100; i++) {
      final a = Fighter.create(r, 1, level: 11, talent: 14), b = Fighter.create(r, 2, level: 7, talent: 10);
      if (Bout(me: a, opp: b, rounds: 8, rng: Rng(i + 9), oppWeak: Weak.stamina).runToEnd().winner == 0) wins++;
    }
    expect(wins, greaterThan(75));
  });

  test('5年遊ぶと試合を重ね、ランキングに入る選手が出る。保存も通る', () {
    var ranked = 0, champs = 0, broke = 0;
    for (var seed = 1; seed <= 8; seed++) {
      final g = Game.newGame(seed);
      autoplay(g, 52 * 5);
      expect(g.history.length, greaterThan(15));
      if (g.fighters.any((f) => Tier.values.any((t) => g.rankOf(f, t) != null)) || g.hall.isNotEmpty) ranked++;
      if (g.history.any((h) => h.title != null && h.result == 1)) champs++;
      if (g.gym.money < 0) broke++;
      final s = jsonEncode(g.toJson());
      expect(jsonEncode(Game.fromJson(jsonDecode(s) as Map<String, dynamic>).toJson()), s);
      // ignore: avoid_print
      print('seed $seed: money ${g.gym.money} rep ${g.gym.reputation.round()} fights ${g.history.length} '
          'W${g.history.where((h) => h.result == 1).length} titles ${g.history.where((h) => h.title != null && h.result == 1).map((h) => h.title!.name).toList()} '
          'best ${g.fighters.isEmpty ? '-' : g.fighters.map((f) => f.overall.toStringAsFixed(1)).join(',')}');
    }
    expect(ranked, greaterThanOrEqualTo(4));
    expect(broke, lessThanOrEqualTo(3));
    // ignore: avoid_print
    print('ranked $ranked/8 champs $champs/8 broke $broke/8');
  });

  test('申し込み・スカウト・設備・引退が通る', () {
    final g = Game.newGame(4);
    g.gym.money = 5000000;
    expect(g.upgrade(g.gym.facilities.keys.first), isTrue);
    final found = g.scout(Scout.school);
    expect(found, isNotEmpty);
    final vet = g.fighters.firstWhere((f) => f.license == License.b);
    vet.pts = 9.5;
    final t = g.challengeTargets(vet);
    expect(t, isNotEmpty);
    g.retire(vet, asTrainer: true);
    expect(g.gym.trainers.length, 2);
  });
}
