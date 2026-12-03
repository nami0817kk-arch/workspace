import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fairmatch.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/legacy.dart';
import 'package:boxing_boss/game/match.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/oppinfo.dart';
import 'package:boxing_boss/game/promo.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// 0.45.0 の点検（試合の組み方・ランキング・王座・世界と他ジム）で見つかった穴を、再現した形のまま確かめる
Fighter _pro(Game g) {
  final f = g.fighters.firstWhere((f) => f.licensed && g.canFight(f), orElse: () => g.fighters.first);
  f.license = License.a;
  if (f.age < 18) f.age = 22;
  f.injuryWeeks = 0;
  return f;
}

Fighter _champ(Game g, Belt b) {
  final f = _pro(g);
  g.worldOf(f.cls).champs[b] = -f.id;
  f.belts = [b.key];
  f.pts = 12.6;
  f.lastFight = g.week;
  return f;
}

Offer _defense(Game g, Fighter f, Belt b, {int inWeeks = 5}) {
  final n = g.ranking(f.cls, b.tier).whereType<Npc>().toList()[6];
  final o = Offer(fighterId: f.id, opp: n, rounds: 10, purse: 1000000, week: g.week + inWeeks, expires: g.week, title: b, defense: true, fromJa: 'テスト防衛', fromEn: 'test', weak: Weak.values.first);
  g.fixtures.add(o);
  return o;
}

void main() {
  test('返上すると、決まっていた防衛戦は王座の懸からない試合になる（負けても新しい王者は王座を失わない）', () {
    final g = Game.newGame(3);
    const jb = Belt.japan;
    final f = _champ(g, jb);
    final w = g.worldOf(f.cls);
    _defense(g, f, jb);
    g.vacateBelt(f, jb, 0);
    g.settleVacancies();
    expect(g.fixtures.where((o) => o.fighterId == f.id && o.title != null), isEmpty);
    final holder = w.champs[jb];
    expect(holder, isNot(-f.id));
    // 替わった試合に負けても、王座は動かない
    final o = g.fixtures.firstWhere((o) => o.fighterId == f.id);
    o.opp.rating = 21;
    o.week = g.week;
    g.autoFightsDue();
    expect(w.champs[jb], holder);
  });

  test('階級を上げて返上：予定があっても階級は変わり、王座と予定は片付く。上げられない体なら返上もしない', () {
    final g = Game.newGame(5);
    const jb = Belt.japan;
    final f = _champ(g, jb);
    final cls0 = f.cls;
    _defense(g, f, jb);
    final (_, hi) = classRangeFor(f.walkKg);
    if (cls0 + 1 <= hi) {
      g.vacateBelt(f, jb, 1);
      expect(f.cls, cls0 + 1);
      expect(g.beltsOf(f), isEmpty);
      expect(g.fixtures.where((o) => o.fighterId == f.id), isEmpty);
    }
    // 体が小さすぎて上げられない選手は、返上もしない
    final g2 = Game.newGame(5);
    final f2 = _champ(g2, jb);
    f2.walkKg = weightClasses[f2.cls].limit; // 1つ上は重すぎる
    if (f2.cls + 1 > classRangeFor(f2.walkKg).$2) {
      expect(g2.canMoveUpClass(f2), isFalse);
      g2.vacateBelt(f2, jb, 1);
      expect(g2.beltsOf(f2), contains(jb));
    }
  });

  test('防衛戦が決まっている王座は40週の剥奪を待つ', () {
    final g = Game.newGame(4);
    const jb = Belt.japan;
    final f = _champ(g, jb);
    f.lastFight = g.week - 45;
    _defense(g, f, jb, inWeeks: 3);
    g.careerWeek((a, b, {bool good = false, bool bad = false}) {});
    expect(g.beltsOf(f), contains(jb));
  });

  test('予定・話の相手になっている王者は毎週の王者交代で替わらない。替わっても挑戦の相手は新しい王者になる', () {
    final g = Game.newGame(6);
    final f = _pro(g);
    final w = g.worldOf(f.cls);
    const jb = Belt.japan;
    final champ = g.npcById(f.cls, w.champs[jb]!)!;
    final o = Offer(fighterId: f.id, opp: champ, rounds: 10, purse: 1, week: g.week + 30, expires: g.week, title: jb, challenge: true, fromJa: 'x', fromEn: 'x', weak: Weak.values.first);
    g.fixtures.add(o);
    champ.age = 40; // 歳を取った王者ほど替わりやすい
    for (var i = 0; i < 25; i++) {
      g.careerWeek((a, b, {bool good = false, bool bad = false}) {});
      expect(w.champs[jb], champ.id);
    }
    // 外から王者を替えると、挑戦の相手も替わる
    final nw = w.ranked[Tier.japan]!.firstWhere((n) => !w.isChamp(n.id) && n.id != champ.id);
    w.champs[jb] = nw.id;
    g.champBookings((a, b, {bool good = false, bool bad = false}) {});
    final now = g.fixtures.where((x) => x.fighterId == f.id && x.title == jb).toList();
    expect(now, hasLength(1));
    expect(now.first.opp.id, nw.id);
  });

  test('王座戦の相手が試合の時点で持ち主でなければ、王座は動かない', () {
    final g = Game.newGame(8);
    final f = _pro(g);
    final w = g.worldOf(f.cls);
    const jb = Belt.japan;
    final champ = g.npcById(f.cls, w.champs[jb]!)!;
    final other = w.ranked[Tier.japan]!.firstWhere((n) => !w.isChamp(n.id));
    final o = Offer(fighterId: f.id, opp: other, rounds: 10, purse: 1, week: g.week, expires: g.week, title: jb, fromJa: 'x', fromEn: 'x', weak: Weak.values.first);
    other.rating = 1;
    g.fixtures.add(o);
    g.autoFightsDue();
    expect(w.champs[jb], champ.id);
  });

  test('上の階級の王座を取って迷う間に引退しても、上の階級の王座に持ち主のいない王者が残らない', () {
    final g = Game.newGame(9);
    final f = _pro(g);
    final up = f.cls + 1;
    final b = Belt.of(Tier.world)[1];
    g.worldOf(up).champs[b] = -f.id;
    g.decisions = [...g.decisions, Decision('up', f.id, g.week + 6, {'c': up, 'b': b.key})];
    g.retire(f);
    expect(g.worldOf(up).champs[b], isNot(-f.id));
    expect(g.decisions.where((d) => d.fid == f.id), isEmpty);
    // 持ち主のいない王座が残っていても、毎週の片付けで拾う
    g.worldOf(up).champs[b] = -999;
    g.settleVacancies();
    expect((g.worldOf(up).champs[b] ?? 0) >= 0, isTrue);
  });

  test('休養王者は怪我の選手だけ。暫定王座が決まってから、戻ると暫定王者との統一戦', () {
    final g = Game.newGame(7);
    const jb = Belt.japan;
    final f = _champ(g, jb);
    void add(String a, String b, {bool good = false, bool bad = false}) {}
    g.vacateBelt(f, jb, 2);
    expect(f.x['rest'], isNull);
    f.injuryWeeks = 12;
    g.vacateBelt(f, jb, 2);
    expect(f.x['rest'], 1);
    expect(f.x['rint'], isNull); // まだ暫定王者はいない
    for (var i = 0; i < 7; i++) {
      g.week++;
      g.restWeek(f, add);
    }
    final interim = (f.x['rint'] as num?)?.toInt();
    expect(interim, isNotNull);
    f.injuryWeeks = 0;
    g.restWeek(f, add);
    final u = g.offers.where((o) => o.fighterId == f.id).toList();
    expect(u, hasLength(1));
    expect(u.first.opp.id, interim);
    expect(u.first.mandatory, isTrue);
  });

  test('王者は自主興行に出さない。興行は6週後', () {
    final g = Game.newGame(11);
    final f = _champ(g, Belt.japan);
    g.gym.reputation = 100;
    g.gym.money = 100000000;
    expect(g.showable(), isNot(contains(f)));
    expect(g.planShow(0, false, [f]), isNull);
    final pool = g.showable();
    if (pool.isNotEmpty) {
      final s = g.planShow(0, false, [pool.first])!;
      expect(s.week - g.week, 6);
    }
  });

  test('階級を変えると前の階級の相手との因縁は保留（同じ階級に戻れば再開）', () {
    var tried = 0;
    for (var seed = 1; seed <= 40 && tried < 5; seed++) {
      final g = Game.newGame(seed);
      for (final f in g.fighters.where((f) => f.licensed)) {
        final (lo, hi) = classRangeFor(f.walkKg);
        final to = f.cls + 1 <= hi ? f.cls + 1 : f.cls - 1 >= lo ? f.cls - 1 : -1;
        if (to < 0) continue;
        final n = g.worldOf(f.cls).ranked[Tier.japan]!.where((n) => !g.worldOf(f.cls).isChamp(n.id)).last;
        n.rival = 0;
        g.lg.feuds.add(Feud(n, f.id, 0, g.week - 20));
        if (!g.changeClass(f, to)) continue;
        tried++;
        for (var i = 0; i < 150; i++) {
          g.offers.removeWhere((o) => o.fighterId == f.id && o.opp.id != n.id);
          g.legacyWeek((a, b, {bool good = false, bool bad = false}) {});
          g.week++;
        }
        expect(g.offers.where((o) => o.fighterId == f.id && o.opp.id == n.id), isEmpty);
        expect(g.lg.feuds.where((x) => x.npc.id == n.id), isNotEmpty); // 因縁は消えない
        break;
      }
    }
    expect(tried, greaterThan(0));
  });

  test('予定がある選手は2つ目の試合の話を受けない。受けると返事待ちの申し込みは知らせを出して取り下げる', () {
    final g = Game.newGame(12);
    final f = _pro(g);
    final j1 = g.journeymanFor(f, 0.6, 0.8), j2 = g.journeymanFor(f, 0.6, 0.8);
    final a = Offer(fighterId: f.id, opp: j1, rounds: 8, purse: 1, week: g.week + 8, expires: g.week + 2, fromJa: 'a', fromEn: 'a', weak: Weak.values.first);
    final b = Offer(fighterId: f.id, opp: j2, rounds: 8, purse: 1, week: g.week + 20, expires: g.week + 2, fromJa: 'b', fromEn: 'b', weak: Weak.values.first);
    final opt = g.matchOptions(f).last;
    g.askMatch(f, opt, WhenWanted.normal);
    expect(g.asking(f), isTrue);
    g.offers.add(a);
    g.acceptOffer(a);
    expect(g.asking(f), isFalse);
    expect(g.log.any((n) => n.ja.contains('申し込みは取り下げた')), isTrue);
    g.offers.add(b);
    g.acceptOffer(b);
    expect(g.fixtures.where((o) => o.fighterId == f.id), hasLength(1));
  });

  test('東洋を狙う段の選手には、日本ランキングでなく東洋のランキングで見せる', () {
    final g = Game.newGame(3);
    final f = _champ(g, Belt.japan);
    f.pts = 12.0;
    g.vacateBelt(f, Belt.japan, 0);
    expect(g.stageOf(f), 1);
    expect(g.rankTier(f), Tier.asia);
    final jm = g.journeymanFor(f, 0.6, 0.8);
    final o = Offer(fighterId: f.id, opp: jm, rounds: 10, purse: 1, week: g.week + 10, expires: g.week + 2, fromJa: 'x', fromEn: 'x', weak: Weak.values.first);
    final txt = g.offerOutcome(f, o).map((l) => l.ja).join('|');
    expect(txt, isNot(contains('日本ランキング')));
  });

  test('相手を選ぶ画面の報酬と受けてくれる見込みは、申し込んで決まる試合と同じ', () {
    final g = Game.newGame(21);
    final f = _pro(g);
    f.x['stg'] = 2;
    f.fans = 60;
    f.pts = 14.5;
    final o = g.matchOptions(f).first;
    final shown = g.pay(f, g.licenseRounds(f), ranked: o.ranked);
    final acc = g.acceptChance(f, o);
    g.askMatch(f, o, WhenWanted.normal);
    final a = g.matchAsks.last;
    expect(a.purse, shown);
    expect(g.acceptChance(f, MatchOption(a.opp, a.ranked, a.tier)), acc);
    expect(MatchAsk.fromJson(a.toJson()).tier, a.tier);
  });

  test('話のカード：統一戦は世界王座を全部失うと書く・上の階級の王座の指名は王座の話・選択防衛の英語に空の順位を出さない', () {
    final g = Game.newGame(13);
    final f = _pro(g);
    final w = g.worldOf(f.cls);
    final b0 = Belt.of(Tier.world)[0], b1 = Belt.of(Tier.world)[1];
    w.champs[b0] = -f.id;
    f.belts = [b0.key];
    final champ = g.npcById(f.cls, w.champs[b1]!)!;
    final u = Offer(fighterId: f.id, opp: champ, rounds: 12, purse: 1, week: g.week + 14, expires: g.week + 3, title: b1, fromJa: '統一戦', fromEn: 'unify', weak: Weak.values.first);
    expect(g.offerOutcome(f, u).map((l) => l.ja).join('|'), isNot(contains('挑戦者の立場は残る')));
    // 上の階級の王座が懸かる指名
    final g2 = Game.newGame(15);
    final f2 = _pro(g2);
    final up = f2.cls + 1;
    final ch = g2.npcById(up, g2.worldOf(up).champs[Belt.japan]!)!;
    final o = Offer(fighterId: f2.id, opp: ch, rounds: 10, purse: 1, week: g2.week + 12, expires: g2.week + 2, fromJa: 'x', fromEn: 'x', weak: Weak.values.first)..ox = {'up': up, 'ub': Belt.japan.key};
    final t2 = g2.offerOutcome(f2, o).map((l) => l.ja).join('|');
    expect(t2, contains('王者'));
    expect(t2, isNot(contains('ランキング入り')));
    // 選択防衛で順位がないとき
    final d = Offer(fighterId: f.id, opp: champ, rounds: 12, purse: 1, week: g.week + 14, expires: g.week + 3, title: b0, defense: true, fromJa: 'x', fromEn: 'x', weak: Weak.values.first);
    expect(g.offerOutcome(f, d).map((l) => l.en).join('|'), isNot(contains('ranked )')));
  });

  test('上の階級の王座の指名に勝つと、取った王座に残る', () {
    final g = Game.newGame(15);
    final f = _champ(g, Belt.japan);
    final up = f.cls + 1;
    final ch = g.npcById(up, g.worldOf(up).champs[Belt.japan]!)!;
    final o = Offer(fighterId: f.id, opp: ch, rounds: 10, purse: 1, week: g.week, expires: g.week, fromJa: 'x', fromEn: 'x', weak: Weak.values.first)..ox = {'up': up, 'ub': Belt.japan.key};
    ch.rating = 1;
    g.fixtures.add(o);
    final rec = g.autoFightsDue().first;
    if (rec.result == 1) {
      expect(g.worldOf(up).champs[Belt.japan], -f.id);
      expect(f.belts, contains(Belt.japan.key));
      expect(g.decisions.any((d) => d.kind == 'up' && d.fid == f.id), isTrue);
    }
  });

  test('10年たっても、王者より強いランキングの選手は1人ほど（王者は強さで替わる）', () {
    var sum = 0.0, n = 0;
    for (var seed = 1; seed <= 2; seed++) {
      final g = Game.newGame(seed);
      for (var w = 0; w < 52 * 10; w++) {
        g.careerWeek((a, b, {bool good = false, bool bad = false}) {});
        g.week++;
      }
      for (final cw in g.world.values) {
        for (final b in Belt.all) {
          final id = cw.champs[b] ?? 0;
          final ch = id > 0 ? g.npcById(cw.cls, id) : null;
          if (ch == null) continue;
          sum += cw.ranked[b.tier]!.where((x) => !cw.isChamp(x.id) && x.rating > ch.rating).length;
          n++;
        }
      }
    }
    expect(sum / n, lessThan(1.5));
  });
}
