import 'dart:convert';

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/training.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// 自動で遊ぶ会長：話は受け、入門は枠まで取り、疲れたら休ませる
void autoplay(Game g, int weeks, {bool scout = true}) {
  for (var i = 0; i < weeks; i++) {
    // 選択防衛は、候補のうち一番下の順位の相手を選ぶ
    for (final o in [...g.offers]..sort((a, b) => b.rankAt.compareTo(a.rankAt))) {
      final f = g.fighter(o.fighterId);
      if (f != null && !f.injured) g.acceptOffer(o);
    }
    for (final p in [...g.prospects]) {
      if (!g.slotsFull && p.fighter.potential > 11) g.acceptProspect(p);
    }
    // スカウト：選手が少なければ大会を見に行き、伸びそうな子に通って口説く
    if (scout && g.fighters.length < 4 && g.gym.money > 1500000 && g.canVisit(Place.college) && g.scoutState.candidates.length < 3) g.visitPlace(Place.college);
    for (final c in [...g.scoutState.candidates]) {
      if (g.slotsFull || g.visitsLeft <= 0) break;
      if (c.f.potential < 12.5 && !c.bullied) continue;
      if (c.watched == 0) {
        g.watch(c);
        continue;
      }
      final line = g.linesFor(c).firstWhere((l) => l.wish == c.wish);
      g.persuade(c, line, Terms(bonus: g.gym.money > 3000000 ? 300000 : 0, coach: true));
    }
    // ライセンスのない子はプロテストに申し込む
    for (final f in g.fighters) {
      if (g.canEnterTest(f)) g.enterTest(f);
    }
    // お金：借金は余裕があれば返し、建物は余裕をもって移る。山場では一番弱い選手を売る
    if (g.gym.debt > 0 && g.gym.money > 2000000) g.repay(g.gym.money - 1500000);
    if (g.canMove() && g.gym.money > g.nextPremises!.cost * 1.3) g.move();
    if (g.gym.crisis && g.fighters.isNotEmpty) g.sellFighter(g.fighters.reduce((a, b) => a.overall < b.overall ? a : b));
    // 移籍の話：話して引き留める
    for (final l in [...g.scoutState.leaves]) {
      g.keep(l, pay: g.gym.money > 20000000);
    }
    for (final f in [...g.fighters]) {
      // 献立：疲れていれば休みを増やし、普段は満遍なく（週ごとに攻めと守りを入れ替える）
      const a = [Train.mitt, Train.spar, Train.road, Train.defense, Train.weights, Train.rest];
      const b = [Train.mitt, Train.bag, Train.core, Train.tech, Train.spar, Train.rest];
      final menu = g.week.isEven ? a : b;
      for (var d = 0; d < 6; d++) {
        g.setMenu(f, d, f.fatigue > 60 && d.isEven ? Train.rest : menu[d]);
      }
      // 減量：重くなったら階級を上げ、普段は早めに落とす
      f.cutPlan = CutPlan.early;
      if (g.cutKg(f) > 2.5 && !g.booked(f)) g.changeClass(f, f.cls + 1);
      // 技：覚えられる物があれば覚える
      if (f.learning == null) {
        for (final t in Tech.values) {
          if (f.canLearn(t)) {
            g.startLearning(f, t);
            break;
          }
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
    final found = g.visitPlace(Place.school);
    expect(found, isNotEmpty);
    final vet = g.fighters.firstWhere((f) => f.license == License.b);
    vet.pts = 9.5;
    final t = g.challengeTargets(vet);
    expect(t, isNotEmpty);
    g.retire(vet, asTrainer: true);
    expect(g.gym.trainers.length, 2);
  });
}
