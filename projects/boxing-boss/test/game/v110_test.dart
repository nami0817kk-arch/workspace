import 'dart:convert';

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/gymplus.dart';
import 'package:boxing_boss/game/happen.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/scoutplus.dart';
import 'package:boxing_boss/game/twilight.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// 1.1.0：指名の延期・スタッフとして残る・図鑑の入門時と今の★
void main() {
  // 世界2団体の統一王者と、1団体目の指名試合の話を作る
  (Game, Offer) unified(int seed, {double fans = 50}) {
    final g = Game.newGame(seed);
    final f = g.fighters.first;
    final w = g.worldOf(f.cls);
    w.champs[Belt.all[2]] = -f.id;
    w.champs[Belt.all[3]] = -f.id;
    f.fans = fans;
    final opp = g.ranking(f.cls, Tier.world).whereType<Npc>().first;
    final o = Offer(fighterId: f.id, opp: opp, rounds: 12, purse: 1000000, week: g.week + 12, expires: g.week + 2, title: Belt.all[2], defense: true, fromJa: '指名試合', fromEn: 'Mandatory', weak: Weak.values.first)
      ..mandatory = true;
    g.offers.add(o);
    return (g, o);
  }

  group('統一王者の指名の延期', () {
    test('延ばせるのは世界王座を2つ以上持つ王者の指名試合だけ。1つの指名試合に1度', () {
      final (g, o) = unified(1);
      expect(g.canAskDelay(o), isTrue);
      final f = g.fighter(o.fighterId)!;
      g.worldOf(f.cls).champs[Belt.all[3]] = 0; // 1団体だけになると重ならない
      expect(g.canAskDelay(o), isFalse);
    });

    test('通れば話は消え、警告は付かず、半年ほど後に同じ団体から指名がもう一度来る（そのときは延ばせない）', () {
      var done = false;
      for (var seed = 1; seed <= 60 && !done; seed++) {
        final (g, o) = unified(seed, fans: 100);
        final f = g.fighter(o.fighterId)!;
        if (!g.askDelay(o)) continue;
        done = true;
        expect(g.offers.contains(o), isFalse);
        expect(f.mandMisses, 0);
        expect(f.x['mdb'], 'w0');
        // 保存して読み直しても残る
        final back = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
        expect(back.fighter(f.id)!.x['mdb'], 'w0');
        // 半年後：同じ団体の指名試合が来る
        g.week += 26;
        f.lastFight = g.week - 20;
        g.careerWeek((a, b, {good = false, bad = false}) {});
        final again = g.offers.where((x) => x.fighterId == f.id && x.mandatory).toList();
        expect(again, isNotEmpty);
        expect(again.first.title, Belt.all[2]);
        expect(g.canAskDelay(again.first), isFalse);
        expect(f.x['mdb'], isNull);
      }
      expect(done, isTrue);
    });

    test('通らないこともある。通らなければ話は残り、受ける・断る・返上は今までどおり。断り続けると剥奪', () {
      var done = false;
      for (var seed = 1; seed <= 60 && !done; seed++) {
        final (g, o) = unified(seed, fans: 0);
        final f = g.fighter(o.fighterId)!;
        if (g.askDelay(o)) continue;
        done = true;
        expect(g.offers.contains(o), isTrue);
        expect(o.ox['dl'], 0);
        expect(g.canAskDelay(o), isFalse);
        g.declineOffer(o);
        expect(f.mandMisses, 1);
      }
      expect(done, isTrue);
    });

    test('格と付き合いで通りやすさが変わる', () {
      final (g, o) = unified(3, fans: 0);
      final low = g.delayChance(o);
      g.fighter(o.fighterId)!.fans = 100;
      g.fighter(o.fighterId)!.defenses = 6;
      expect(g.delayChance(o), greaterThan(low + 0.2));
    });
  });

  group('引退後にスタッフとして残る', () {
    test('信頼と在籍の長さで開く。マネージャーは元王者なら王座戦の交渉が得意で、今のマネージャーと入れ替わる', () {
      final g = Game.newGame(4);
      final f = g.fighters.first;
      f.trust = 30;
      expect(g.pathOk(f, Path.mgr), isFalse);
      f.trust = 75;
      f.x['jw'] = g.week - 52 * 5;
      f.belts = ['japan'];
      expect(g.pathOk(f, Path.mgr), isTrue);
      g.hireStaff({'k': 'mgr', 'n': '前任 太郎', 'ne': 'Taro Zennin', 's': 40, 'w': 40000, 'a': 50});
      g.retireTo(f, Path.mgr);
      final m = g.staffOf(Staff.mgr)!;
      expect(m['ob'], 1);
      expect(m['tg'], 'title');
      expect(m['n'], contains(f.name.familyJa));
      expect(g.staffSkill(Staff.mgr), inInclusiveRange(15, 85));
      expect(g.staffKnack(Staff.mgr, 'title'), isTrue);
      expect(g.fighters.contains(f), isFalse);
      expect(g.alumni.last['p'], Path.mgr.index);
    });

    test('カットマンは駅前のビルから。試合を重ね、よく切れた人は止血が得意で、腕は歩みで上がる', () {
      final g = Game.newGame(6);
      final a = g.fighters[0], b = g.fighters[1];
      for (final f in [a, b]) {
        f.trust = 60;
        f.x['jw'] = g.week - 52 * 5;
      }
      expect(g.pathOk(a, Path.cutman), isFalse); // 雑居ビル
      g.gym.premises = Premises.ekimae;
      expect(g.pathOk(a, Path.cutman), isTrue);
      a.wins = 30;
      a.parts[Part.brow] = 40;
      b.wins = 3;
      b.parts[Part.brow] = 0;
      final sa = g.exFighterStaff(a, Staff.cut), sb = g.exFighterStaff(b, Staff.cut);
      expect(sa['tg'], 'cut');
      expect(sb['tg'], 'wt');
      expect((sa['s'] as int) > (sb['s'] as int), isTrue);
      g.retireTo(a, Path.cutman);
      expect(g.staffKnack(Staff.cut, 'cut'), isTrue);
    });

    test('引退後の道の話し合いでもスタッフを選べる。スタッフになった元選手は復帰を言い出さない', () {
      final g = Game.newGame(8);
      final f = g.fighters.first;
      f.trust = 80;
      f.x['jw'] = g.week - 52 * 4;
      final p = Pending('retirePath', f.id, g.week);
      g.pending = [p];
      final i = happenings.firstWhere((h) => h.key == 'retirePath').choices.indexWhere((c) => c.ja == 'マネージャーとして残る');
      expect(g.choiceOk(p, i), isTrue);
      g.answer(p, i);
      expect(g.staffOf(Staff.mgr)?['ob'], 1);
      for (var w = 0; w < 120; w++) {
        g.week++;
        g.twilightWeek((a, b, {good = false, bad = false}) {});
      }
      expect(g.pending.where((x) => x.key == 'comeback'), isEmpty);
    });
  });

  group('図鑑の入門時の★と今の★', () {
    test('入門した子は入門時の見立ての★と今の★を持ち、化けると印が付く。保存しても残る', () {
      final g = Game.newGame(9);
      final c = g.mentorReferral()!;
      g.gym.money += 10000000;
      expect(g.signMentor(c), isTrue);
      final m = g.sc.met.first;
      expect(m.fid, c.f.id);
      expect(m.joinStar, 5);
      expect(m.nowStar, 5);
      expect(m.bloomed, isFalse);
      // 化けた子（印が付いて、今の★が上がる）
      final f = g.fighter(c.f.id)!;
      f.x['bloomed'] = 1;
      g.scoutPlusWeek((a, b, {good = false, bad = false}) {});
      expect(m.bloomed, isTrue);
      final back = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
      final bm = back.sc.met.first;
      expect(bm.fid, f.id);
      expect(bm.joinStar, 5);
      expect(bm.bloomed, isTrue);
    });

    test('前の版の図鑑（番号なし）はそのまま読める', () {
      final m = MetKid.fromJson({'nj': '山田 一郎', 'ne': 'Ichiro Yamada', 's': 3, 'p': 0, 'w': 5, 'g': 1});
      expect(m.signed, isTrue);
      expect(m.fid, isNull);
      expect(m.nowStar, isNull);
    });
  });
}
