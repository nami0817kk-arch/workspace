import 'dart:convert';

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/form.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/goals.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/gymbook.dart';
import 'package:boxing_boss/game/gymplus.dart';
import 'package:boxing_boss/game/happen.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/legacy.dart';
import 'package:boxing_boss/game/living.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/rivalgyms.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 担当 d（ジム経営・お金・出来事・一代記・保存）の直し
void main() {
  setUp(() => Lang.ja = true);

  // ---------- 1. 後を継ぐ人がいないまま75歳 ----------
  test('後継ぎもトレーナーもいないまま75歳：ジムを手放して終わる。知らない人が会長にならず、週も進まない', () {
    final g = Game.newGame(9, boss: '岩田');
    g.gym.trainers.clear();
    g.legacy.bossAge = 73;
    g.week = 52;
    g.nextWeek(); // 74歳：来年手放すと知らせる
    expect(g.legacy.bossAge, 74);
    expect(g.log.map((n) => n.ja).join(), contains('ジムを手放すことになる'));
    g.week = 104;
    g.nextWeek(); // 75歳
    expect(g.x['ended'], 1);
    expect(g.boss, '岩田');
    expect(g.legacy.gen, 1);
    expect(g.log.map((n) => n.ja).where((t) => t.contains('代目の会長になった')), isEmpty);
    final w = g.week, m = g.gym.money;
    for (var i = 0; i < 5; i++) {
      g.nextWeek();
    }
    expect(g.week, w);
    expect(g.gym.money, m);
    expect(g.bankrupt, isTrue);
  });

  // ---------- 2. 設備の4・5段目 ----------
  test('設備の4・5段目は3段目より高い。修理代・手放す値も段ごと', () {
    expect(facilityCost(Facility.ring, 3), 7000000);
    expect(facilityCost(Facility.ring, 4), 10000000);
    expect(facilityCost(Facility.bags, 4), 1500000);
    expect(facilityCost(Facility.sauna, 3), 10000000);
    final g = Game.newGame(3);
    g.gym.facilities[Facility.ring] = 5;
    expect(g.facilityValue(Facility.ring), 5000000);
    expect(g.renewCost(Facility.ring), 10000000);
    expect(g.repairCost(Facility.ring), 2500000);
  });

  // ---------- 3. 壊れた設備 ----------
  test('壊れた設備のカードは放っておいても勝手に払わず、直るか我慢を選ぶまで残る', () {
    final g = Game.newGame(21);
    g.gym.facilities[Facility.ring] = 3;
    g.gym.broken.add(Facility.ring);
    g.decisions = [Decision('fix', -1, g.week, {'f': Facility.ring.index})];
    g.gym.money = 0;
    g.decide(g.decisions.first, 0); // お金が足りない：カードは残る
    expect(g.decisions.where((d) => d.kind == 'fix'), hasLength(1));
    g.gym.money = 5000000;
    for (var i = 0; i < 3; i++) {
      g.nextWeek();
    }
    expect(g.decisions.where((d) => d.kind == 'fix'), hasLength(1));
    expect(g.gym.repairs, isEmpty);
    expect(g.gym.broken, contains(Facility.ring));
    g.decide(g.decisions.firstWhere((d) => d.kind == 'fix'), 2); // 我慢する
    expect(g.decisions.where((d) => d.kind == 'fix'), isEmpty);
    expect(g.gym.broken, contains(Facility.ring));
  });

  // ---------- 4. 会長を譲る ----------
  test('後継ぎのトレーナーの担当選手はほかのトレーナーへ。年齢は本人のまま', () {
    final g = Game.newGame(13);
    g.gym.premises = Premises.ekimae;
    g.gym.money = 50000000;
    g.hire(g.trainerCandidates().first);
    g.legacy.bossAge = 62;
    final t = g.gym.trainers.firstWhere((t) => t.fighters.isNotEmpty);
    final mine = [...t.fighters];
    g.nameHeir('trainer', t.fullJa, t.fullEn, t.id, 'coach');
    expect(g.handOver(0), isTrue);
    expect(g.legacy.bossAge, t.age);
    for (final id in mine) {
      expect(g.trainerOf(g.fighter(id)!), isNotNull);
    }
  });

  test('後継ぎに指名したトレーナーを解雇すると指名が外れ、辞めた人は会長にならない', () {
    final g = Game.newGame(12);
    g.gym.premises = Premises.ekimae;
    g.gym.money = 50000000;
    g.hire(g.trainerCandidates().first);
    g.legacy.bossAge = 62;
    final t = g.gym.trainers.first;
    g.nameHeir('trainer', t.fullJa, t.fullEn, t.id, 'coach');
    g.fire(t);
    expect(g.heir, isNull);
    expect(g.handOver(0), isFalse);
    expect(g.boss, isNot(t.fullJa));
  });

  test('会長の子が継いだら、もう候補に残らない', () {
    final g = Game.newGame(11);
    g.legacy.bossAge = 62;
    g.x['kid'] = {'n': '山本 太郎', 'ne': 'Taro Yamamoto', 'b': g.week - 52 * 23};
    g.nameHeir('kid', '山本 太郎', 'Taro Yamamoto', 0, 'coach');
    g.handOver(0);
    expect(g.boss, '山本 太郎');
    expect(g.legacy.bossAge, 23);
    expect(g.heirCandidates().where((c) => c.$1 == 'kid'), isEmpty);
  });

  test('設定の「会長を退く」も、指名した後継ぎに譲る', () {
    final g = Game.newGame(14);
    g.legacy.bossAge = 62;
    g.x['kid'] = {'n': '山本 太郎', 'ne': 'Taro Yamamoto', 'b': g.week - 52 * 25};
    g.nameHeir('kid', '山本 太郎', 'Taro Yamamoto', 0, 'coach');
    g.retireBoss();
    expect(g.boss, '山本 太郎');
    expect(g.legacy.bossAge, 25);
  });

  // ---------- 5. 保存の往復 ----------
  test('保存して読み込んでも、読み込まずに続けた方と同じに進む（試合の相手はランキングの選手と同じもの）', () {
    void play(Game g, int weeks) {
      for (var i = 0; i < weeks; i++) {
        for (final o in [...g.offers]) {
          final f = g.fighter(o.fighterId);
          if (f != null && !f.injured) g.acceptOffer(o);
        }
        for (final p in [...g.pending]) {
          g.answer(p, 0);
        }
        g.nextWeek();
      }
    }

    final a = Game.newGame(4, bg: Background.salesman);
    play(a, 80);
    expect(a.fixtures, isNotEmpty);
    final b = Game.fromJson(jsonDecode(jsonEncode(a.toJson())) as Map<String, dynamic>);
    for (final o in b.fixtures) {
      final live = b.npcById(o.opp.cls, o.opp.id);
      if (live != null) expect(identical(live, o.opp), isTrue);
    }
    for (var w = 0; w < 52; w++) {
      play(a, 1);
      play(b, 1);
      expect(jsonEncode(b.toJson()), jsonEncode(a.toJson()), reason: 'week $w after reload');
    }
  });

  // ---------- 6. 延期の知らせの日付 ----------
  test('怪我で延期した知らせの日付は「○月○日（土）」', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    final opp = g.worldOf(f.cls).ranked.values.first.first;
    final o = Offer(fighterId: f.id, opp: opp, rounds: 4, purse: 60000, week: g.week + 2, expires: g.week, fromJa: '', fromEn: '', weak: Weak.body);
    g.fixtures.add(o);
    f.injuryWeeks = 4;
    for (var i = 0; i < 40 && g.fixtures.contains(o); i++) {
      g.setCare(f, InjuryCare.rest);
      if (g.log.any((n) => n.ja.contains('延期'))) break;
      f.injCare = InjuryCare.undecided;
      if (!g.fixtures.contains(o)) g.fixtures.add(o);
    }
    final n = g.log.lastWhere((n) => n.ja.contains('延期'));
    expect(n.ja, isNot(contains('00:00')));
    expect(n.ja, contains('（土）'));
    expect(n.en, contains('(Sat)'));
  });

  // ---------- 7. 読めない保存 ----------
  test('読めない保存は捨てずに別のキーに残し、知らせる', () async {
    SharedPreferences.setMockInitialValues({'save_v1': '{broken'});
    final c = await GameController.load();
    expect(c.started, isFalse);
    expect(c.saveBroken, isTrue);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('save_v1_broken'), '{broken');
  });

  // ---------- 8. トレーナーの年齢 ----------
  test('トレーナーは年に1つ歳を取り、70歳を過ぎたら引退する（担当の選手はほかのトレーナーへ）', () {
    final g = Game.newGame(6);
    g.gym.premises = Premises.ekimae;
    g.gym.money = 50000000;
    g.hire(g.trainerCandidates().first);
    final old = g.gym.trainers.firstWhere((t) => t.fighters.isNotEmpty);
    final other = g.gym.trainers.firstWhere((t) => t != old);
    other.age = 40;
    old.age = 70;
    final mine = [...old.fighters];
    final a0 = other.age;
    g.week = 52;
    g.nextWeek();
    expect(other.age, a0 + 1);
    expect(g.gym.trainers, isNot(contains(old)));
    for (final id in mine) {
      if (g.fighter(id) != null) expect(g.trainerOf(g.fighter(id)!), isNotNull);
    }
    expect(g.log.map((n) => n.ja).join(), contains('71歳で引退した'));
  });

  // ---------- 9. 週の帳簿 ----------
  test('週のまとめ・ジムの画面・ホームの「／週」は1つの帳簿で、試合のない週の実際の出入りと一致する', () {
    final g = Game.newGame(31);
    g.gym.premises = Premises.ekimae;
    g.gym.money = 20000000;
    g.hireStaff({'k': 'mgr', 'n': '佐藤 一', 'ne': 'Hajime Sato', 's': 50, 'w': 45000});
    g.setInspect(true);
    g.setSupport(g.fighters.first, true);
    for (var i = 0; i < 6; i++) {
      final book = g.weekBook();
      final before = g.gym.money - g.gym.debt;
      final fight = g.fixtures.any((o) => o.week <= g.week);
      final r = g.nextWeek();
      if (fight) continue;
      final actual = g.gym.money - g.gym.debt - before;
      expect(r.moneyDelta, actual, reason: 'week ${g.week}');
      expect(book.net, actual, reason: 'week ${g.week}');
    }
  });

  // ---------- 10. 通算の記録 ----------
  test('通算の勝ち・王座獲得は、試合の記録（300件まで）とは別に数える。古い保存は記録から始める', () {
    final g = Game.newGame(7);
    final f = g.fighters.first;
    final opp = g.worldOf(f.cls).ranked.values.first.first;
    final o = Offer(fighterId: f.id, opp: opp, rounds: 4, purse: 60000, week: g.week, expires: g.week, fromJa: '', fromEn: '', weak: Weak.body);
    for (var i = 0; i < 350; i++) {
      g.tallyFight(1, o);
    }
    expect(g.totalWins, 350);
    final h = Game.newGame(8);
    expect(h.totalWins, 0);
  });

  // ---------- 11. 暦 ----------
  test('暦は年にずれない：何十年たっても大晦日の興行は12月25〜31日、年表の年は土曜で数える', () {
    final g = Game.newGame(1);
    for (var y = 0; y <= 45; y++) {
      final d = g.dateOf(37 + 52 * y).add(const Duration(days: 5));
      expect(d.month, 12, reason: 'year $y');
      expect(d.day, inInclusiveRange(25, 31), reason: 'year $y');
      expect(g.dateOf(52 * y).weekday, DateTime.monday);
      expect(g.yearOf(38 + 52 * y), 2028 + y);
    }
    expect(g.dateOf(0), DateTime(2027, 4, 5));
    for (var w = 0; w < 52 * 30; w++) {
      final gap = g.dateOf(w + 1).difference(g.dateOf(w)).inDays;
      expect(gap == 7 || gap == 14, isTrue);
    }
  });

  // ---------- 12. 一代記の名前 ----------
  test('継いだ会長・歴代の会長・ジムの記録は日本語と英語の両方で残る', () {
    final g = Game.newGame(15, boss: '岩田');
    g.legacy.bossAge = 62;
    final t = g.gym.trainers.first;
    g.nameHeir('trainer', t.fullJa, t.fullEn, t.id, 'coach');
    g.handOver(0);
    expect(g.bossJa, t.fullJa);
    expect(g.bossEn, t.fullEn);
    Lang.ja = false;
    expect(g.bossName, t.fullEn);
    expect(g.legacy.timeline.last.en, contains(t.fullEn));
    Lang.ja = true;
    expect(g.legacy.timeline.last.ja, contains(t.fullJa));
  });

  // ---------- 13. 小さいもの ----------
  test('目を引く練習生は日英で同じ子', () {
    final g = Game.newGame(7);
    g.gym.layers[Layer.pro] = 30;
    Lang.ja = true;
    final ja = g.notableMembers();
    Lang.ja = false;
    final en = g.notableMembers();
    const jaL = ['足が速い高校生', '中学で喧嘩に負けなしの子', '子どもクラスの最年長', 'ダイエットで来た元野球部', 'アマの大会に出たい大学生'];
    const enL = ['A quick-footed high-schooler', 'A kid who never lost a schoolyard fight', 'The oldest in the kids\' class', 'An ex-baseball player who came to lose weight', 'A college kid itching for amateur bouts'];
    expect([for (final x in ja) jaL.indexOf(x)], [for (final x in en) enL.indexOf(x)]);
  });

  // ---------- 14. 調子のカード ----------
  test('調子のカードは選手ごとに6週以上あけ、ジム全体でも3週に1枚まで。1週で消える', () {
    final g = Game.newGame(17);
    final seen = <String>{};
    final last = <int, int>{};
    var lastAny = -99, count = 0;
    for (var w = 0; w < 104; w++) {
      g.nextWeek();
      for (final p in g.pending) {
        if (!g.isFormCard(p)) continue;
        expect(g.week - p.week, lessThanOrEqualTo(1));
        if (!seen.add(p.id)) continue;
        count++;
        expect(p.week - (last[p.fighterId] ?? -99), greaterThanOrEqualTo(6));
        expect(p.week - lastAny, greaterThanOrEqualTo(3));
        last[p.fighterId] = p.week;
        lastAny = p.week;
      }
    }
    expect(count, lessThanOrEqualTo(36));
    expect(g.fighters.first.form, inInclusiveRange(-2, 2));
  });

  // ---------- 15. 目標 ----------
  test('目標「海外で戦う」「地元で試合をする」は1人に1度まで', () {
    final g = Game.newGame(19);
    final f = g.fighters.first;
    var abroad = 0, local = 0;
    for (var i = 0; i < 60; i++) {
      f.x.remove('gl');
      f.x.remove('gc');
      g.goalWeek(f, (a, b, {bool good = false, bool bad = false}) {});
      if (f.goal == Goal.abroad) abroad++;
      if (f.goal == Goal.local) local++;
    }
    expect(abroad, lessThanOrEqualTo(1));
    expect(local, lessThanOrEqualTo(1));
  });
}
