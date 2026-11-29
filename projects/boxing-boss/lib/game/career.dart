import 'dart:math' as math;

import 'bout.dart';
import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'persona.dart';
import 'training.dart';
import 'names.dart';
import 'rng.dart';
import 'stats.dart';
import 'world.dart';

/// 試合の話（他のジム・興行主から届く／自分から申し込んで受けてもらった）
class Offer {
  Offer({required this.fighterId, required this.opp, required this.rounds, required this.purse, required this.week, required this.expires, this.title, this.defense = false, this.challenge = false, required this.fromJa, required this.fromEn, required this.weak});
  final int fighterId;
  final Npc opp;
  final int rounds, purse, week, expires; // 試合の週・返事の期限
  final Tier? title;
  final bool defense, challenge;
  final String fromJa, fromEn;
  final Weak weak; // 相手の弱み（見えない）
  bool known = false; // ビデオ研究で試合前に見抜いた
  String get from => tr(fromJa, fromEn);

  Map<String, dynamic> toJson() => {
        'f': fighterId, 'o': opp.toJson(), 'r': rounds, 'p': purse, 'w': week, 'x': expires, if (title != null) 't': title!.index,
        'd': defense, 'c': challenge, 'fj': fromJa, 'fe': fromEn, 'wk': weak.index, if (known) 'kn': 1,
      };
  factory Offer.fromJson(Map<String, dynamic> j) => Offer(
        fighterId: j['f'] ?? 0, opp: Npc.fromJson((j['o'] as Map).cast<String, dynamic>()), rounds: j['r'] ?? 4, purse: j['p'] ?? 0, week: j['w'] ?? 0, expires: j['x'] ?? 0,
        title: j['t'] == null ? null : Tier.values[j['t']], defense: j['d'] ?? false, challenge: j['c'] ?? false, fromJa: j['fj'] ?? '', fromEn: j['fe'] ?? '',
        weak: Weak.values[((j['wk'] ?? 0) as int).clamp(0, Weak.values.length - 1)])
      ..known = j['kn'] == 1;
}

/// 終わった試合の記録
class FightRec {
  FightRec({required this.week, required this.fighterId, required this.nameJa, required this.nameEn, required this.oppJa, required this.oppEn, required this.result, required this.method, required this.round, this.title});
  final int week, fighterId, result, round; // result 1=勝ち 0=引き分け -1=負け
  final String nameJa, nameEn, oppJa, oppEn;
  final Method method;
  final Tier? title;
  String get name => tr(nameJa, nameEn);
  String get opp => tr(oppJa, oppEn);
  Map<String, dynamic> toJson() => {'w': week, 'f': fighterId, 'nj': nameJa, 'ne': nameEn, 'oj': oppJa, 'oe': oppEn, 'r': result, 'm': method.index, 'rd': round, if (title != null) 't': title!.index};
  factory FightRec.fromJson(Map<String, dynamic> j) => FightRec(
      week: j['w'] ?? 0, fighterId: j['f'] ?? 0, nameJa: j['nj'] ?? '', nameEn: j['ne'] ?? '', oppJa: j['oj'] ?? '', oppEn: j['oe'] ?? '', result: j['r'] ?? 0,
      method: Method.values[((j['m'] ?? 0) as int).clamp(0, Method.values.length - 1)], round: j['rd'] ?? 1, title: j['t'] == null ? null : Tier.values[j['t']]);
}

/// 殿堂（引退した自分のジムの選手）
class HallEntry {
  HallEntry({required this.nameJa, required this.nameEn, required this.face, required this.record, required this.belts, required this.retiredWeek, required this.cls});
  final String nameJa, nameEn, record;
  final int face, retiredWeek, cls;
  final List<int> belts; // 取った王座（Tier の番号）
  String get name => tr(nameJa, nameEn);
  Map<String, dynamic> toJson() => {'nj': nameJa, 'ne': nameEn, 'f': face, 'r': record, 'b': belts, 'w': retiredWeek, 'c': cls};
  factory HallEntry.fromJson(Map<String, dynamic> j) =>
      HallEntry(nameJa: j['nj'] ?? '', nameEn: j['ne'] ?? '', face: j['f'] ?? -1, record: j['r'] ?? '', belts: ((j['b'] as List?) ?? []).cast<int>(), retiredWeek: j['w'] ?? 0, cls: j['c'] ?? 8);
}

/// スカウトに行く先
enum Scout {
  school('高校の大会', 'High school tournament', 50000, '若くて伸びしろのある子', 'Young kids with upside'),
  amateur('アマチュアの全国大会', 'National amateur championships', 180000, '今の力がある大学生', 'College boxers who can already fight'),
  street('喧嘩の強い不良', 'Street fighters', 20000, '当たり外れが大きい', 'Hit or miss'),
  overseas('海外の合宿', 'Overseas camp', 400000, 'まれに大物の素質', 'Rare elite talent');

  const Scout(this.ja, this.en, this.cost, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  final int cost;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 設備を1段上げる費用
int facilityCost(int level) => const [300000, 900000, 2500000][level.clamp(0, 2)];

/// 試合の報酬（選手の取り分。ジムはその3分の1を受け取る）
int purseFor(int rounds, {Tier? title, bool ranked = false, double reputation = 0}) {
  if (title != null) return switch (title) { Tier.japan => 1200000, Tier.asia => 3000000, Tier.world => 25000000 };
  final base = switch (rounds) { <= 4 => 60000, <= 6 => 100000, <= 8 => 180000, _ => 350000 };
  return ((base * (ranked ? 1.5 : 1) * (1 + reputation / 200)) / 1000).round() * 1000;
}

const gymCut = 1 / 3;

extension Career on Game {
  ClassWorld worldOf(int cls) => world.putIfAbsent(cls, () => buildClassWorld(Rng(seed * 31 + cls), cls, () => nextId++));

  /// その段のランキング（王者を除く）。自分の選手も点で混ぜる
  List<Object> ranking(int cls, Tier t) {
    final w = worldOf(cls);
    final champ = w.champs[t];
    final list = <Object>[...w.ranked[t]!.where((n) => n.id != champ)];
    for (final f in fighters) {
      if (f.cls == cls && f.pts >= tierFloor(t) - 0.4 && champ != -f.id) list.add(f);
    }
    double pts(Object o) => o is Npc ? o.points : (o as Fighter).pts;
    list.sort((a, b) => pts(b).compareTo(pts(a)));
    return list.take(t.size).toList();
  }

  /// その選手のランキングの順位（入っていなければ null）
  int? rankOf(Fighter f, Tier t) {
    final i = ranking(f.cls, t).indexOf(f);
    return i < 0 ? null : i + 1;
  }

  /// 王者なら持っている王座
  List<Tier> beltsOf(Fighter f) => [for (final t in Tier.values) if (worldOf(f.cls).champs[t] == -f.id) t];

  Npc? npcById(int cls, int id) {
    for (final t in Tier.values) {
      for (final n in worldOf(cls).ranked[t]!) {
        if (n.id == id) return n;
      }
    }
    return null;
  }

  bool booked(Fighter f) => fixtures.any((o) => o.fighterId == f.id) || offers.any((o) => o.fighterId == f.id && o.challenge);

  int licenseRounds(Fighter f) => f.license == License.a ? (f.pts >= 10 ? 10 : 8) : f.license.rounds;

  Weak _randWeak() => Weak.values[rng.range(0, Weak.values.length - 1)];

  /// 落とす重さ（kg）。普段の体重の92%が階級の上限を超える分
  double cutKg(Fighter f) => f.walkKg * 0.92 - weightClasses[f.cls].limit;

  /// 減量の重さ（当日のスタミナから引く）。早めに落とすと軽く、水抜きは中くらい（代わりに打たれ弱くなる）
  double weightPenalty(Fighter f, {bool raw = false}) {
    final over = cutKg(f);
    if (over <= 0) return 0;
    final p = over * 9 * (f.has(Trait.badCut) ? 1.6 : 1);
    if (raw) return p;
    return p * switch (f.cutPlan) { CutPlan.early => 0.55, CutPlan.normal => 1.0, CutPlan.water => 0.7 };
  }

  /// 計量に失敗するか（重い減量・水抜きほど起きやすい）
  bool _missesWeight(Fighter f) {
    final over = cutKg(f) * (f.has(Trait.badCut) ? 1.3 : 1);
    final limit = switch (f.cutPlan) { CutPlan.early => 5.0, CutPlan.normal => 4.0, CutPlan.water => 3.0 };
    return over > limit && rng.chance(((over - limit) / 3).clamp(0.0, 0.9));
  }

  // ---------- 毎週：試合の話・世界の動き・スポンサー ----------
  void careerWeek(void Function(String, String, {bool good, bool bad}) add) {
    offers.removeWhere((o) => o.expires < week);
    // スポンサー（王座を持っている間）
    var sponsor = 0;
    for (final f in fighters) {
      for (final t in beltsOf(f)) {
        sponsor += switch (t) { Tier.japan => 30000, Tier.asia => 90000, Tier.world => 450000 };
      }
    }
    if (bg == Background.salesman) sponsor = (sponsor * 1.2).round();
    if (sponsor > 0) {
      gym.money += sponsor;
      lastSponsor = sponsor;
    } else {
      lastSponsor = 0;
    }
    // 試合の話
    for (final f in fighters) {
      if (f.injured || booked(f) || offers.any((o) => o.fighterId == f.id)) continue;
      if (week - f.lastFight < 5) continue;
      final belts = beltsOf(f);
      // 王者：防衛戦の話（指名試合）
      if (belts.isNotEmpty && week - f.lastFight >= 12 && rng.chance(0.5)) {
        final t = belts.last;
        final r = ranking(f.cls, t).whereType<Npc>().toList();
        if (r.isNotEmpty) {
          final opp = r[rng.range(0, math.min(2, r.length - 1))];
          _offer(f, opp, t.titleRounds, purseFor(0, title: t), title: t, defense: true, fromJa: '${t.ja}のコミッションから指名試合', fromEn: '${t.en} mandatory defense');
          add('${f.shortName}に${t.ja}王座の防衛戦の話が来た', '${f.shortName} has a ${t.en} title defense offer', good: true);
          continue;
        }
      }
      // 上の段のランキング上位なら王座挑戦の話
      Tier? shotAt;
      for (final t in Tier.values) {
        if (belts.contains(t)) continue;
        final rk = rankOf(f, t);
        final champ = worldOf(f.cls).champs[t]!;
        if (rk != null && rk <= 3 && champ > 0) {
          shotAt = t;
          break;
        }
      }
      if (shotAt != null && rng.chance(0.3)) {
        final champ = npcById(f.cls, worldOf(f.cls).champs[shotAt]!)!;
        _offer(f, champ, shotAt.titleRounds, purseFor(0, title: shotAt), title: shotAt, fromJa: '${shotAt.ja}王者の陣営から', fromEn: 'The ${shotAt.en} champion\'s camp');
        add('${f.shortName}に${shotAt.ja}王座挑戦の話が来た！', '${f.shortName} gets a ${shotAt.en} title shot offer!', good: true);
        continue;
      }
      if (!rng.chance(0.32 + gym.reputation * 0.003)) continue;
      // ランキングの近くの相手か、名前の無い相手
      Npc? opp;
      for (final t in Tier.values.reversed) {
        if (f.pts >= tierFloor(t) - 0.6) {
          final near = worldOf(f.cls).ranked[t]!.where((n) => n.id != worldOf(f.cls).champs[t] && (n.points - f.pts).abs() < 0.9).toList();
          if (near.isNotEmpty) {
            opp = rng.pick(near);
            break;
          }
        }
      }
      final ranked = opp != null;
      opp ??= Npc.make(rng, nextId++, f.cls, rng.chance(0.85) ? 'jp' : 'as', (f.overall + rng.gauss() * 0.8 - 0.25).clamp(2.5, 16.0), journeyman: true)..pts = null;
      final rounds = licenseRounds(f);
      const promoters = [
        ['後楽園の興行', 'A Korakuen Hall card'], ['地方の興行', 'A regional show'], ['新人王戦', 'Rookie of the Year bracket'], ['テレビ中継の前座', 'TV undercard'], ['他のジムの興行', 'Another gym\'s show'],
      ];
      final pr = f.license == License.c && rng.chance(0.3) ? promoters[2] : rng.pick(promoters);
      _offer(f, opp, rounds, purseFor(rounds, ranked: ranked, reputation: gym.reputation), fromJa: pr[0], fromEn: pr[1]);
    }
    // 世界の動き：強さが少し揺れる・王者が替わることがある
    for (final w in world.values) {
      for (final t in Tier.values) {
        for (final n in w.ranked[t]!) {
          n.rating = (n.rating + rng.gauss() * 0.02).clamp(2.0, 19.5);
        }
        final ch = w.champs[t]!;
        if (ch > 0 && rng.chance(0.006)) {
          final r = w.ranked[t]!.where((n) => n.id != ch).toList();
          if (r.isNotEmpty) {
            final nw = r.first;
            w.champs[t] = nw.id;
            if (fighters.any((f) => f.cls == w.cls)) add('${weightClasses[w.cls].ja}の${t.ja}王者が替わった：${nw.fullName}', 'New ${weightClasses[w.cls].en} ${t.en} champion: ${nw.fullName}');
          }
        }
      }
    }
    // 宿敵の動き
    if (rng.chance(0.025)) {
      final rv = rivals[rng.range(0, 2)];
      add('${rv.nameJa}の${rv.bossJa}会長が、また有望な若手を取ったらしい', '${rv.boss} of ${rv.name} signed another hot prospect', bad: true);
    }
    if (prospects.isNotEmpty && rng.chance(0.04)) {
      final p = prospects.removeAt(rng.range(0, prospects.length - 1));
      add('入門希望の${p.fighter.fullName}は、黒崎ボクシングジムに取られた', '${p.fighter.fullName} signed with Kurosaki Boxing Gym instead', bad: true);
    }
    // 試合の日が来たのに戦っていない試合は、結果だけで進める
  }

  void _offer(Fighter f, Npc opp, int rounds, int purse, {Tier? title, bool defense = false, required String fromJa, required String fromEn}) {
    offers.add(Offer(fighterId: f.id, opp: opp, rounds: rounds, purse: purse, week: week + rng.range(4, 7), expires: week + 1, title: title, defense: defense, fromJa: fromJa, fromEn: fromEn, weak: _randWeak()));
  }

  void acceptOffer(Offer o) {
    if (!offers.remove(o)) return;
    offers.removeWhere((x) => x.fighterId == o.fighterId);
    fixtures.add(o);
    final f = fighter(o.fighterId);
    if (f != null) note('${f.shortName}の試合が決まった：${o.opp.fullName}戦（${o.rounds}回戦）', '${f.shortName} vs ${o.opp.fullName} is booked (${o.rounds} rounds)', good: true);
  }

  void declineOffer(Offer o) {
    offers.remove(o);
    if (o.defense) {
      // 指名試合を断ると王座を返上
      final f = fighter(o.fighterId);
      if (f != null && o.title != null) {
        worldOf(f.cls).champs[o.title!] = o.opp.id;
        note('${f.shortName}は指名試合を断り、${o.title!.ja}王座を返上した', '${f.shortName} vacated the ${o.title!.en} title', bad: true);
      }
    }
  }

  /// 自分から申し込める相手（ランキングで上の5人と、上位なら王者）
  List<(Npc, Tier, bool)> challengeTargets(Fighter f) {
    final out = <(Npc, Tier, bool)>[];
    for (final t in Tier.values) {
      if (f.pts < tierFloor(t) - 1.2) continue;
      final w = worldOf(f.cls);
      final r = ranking(f.cls, t);
      final mine = r.indexOf(f);
      final above = (mine < 0 ? r : r.sublist(0, mine)).whereType<Npc>().toList();
      for (final n in above.reversed.take(4)) {
        out.add((n, t, false));
      }
      if (mine >= 0 && mine < 5 && w.champs[t]! > 0 && !beltsOf(f).contains(t)) out.add((npcById(f.cls, w.champs[t]!)!, t, true));
    }
    return out;
  }

  /// 申し込む。受けるかどうかは相手しだい（強い相手は格下の挑戦を受けやすい、王者は上位の挑戦者だけ）
  bool challenge(Fighter f, Npc opp, Tier t, bool title) {
    if (booked(f) || f.injured) return false;
    final edge = opp.points - f.pts;
    var p = (0.35 + edge * 0.25).clamp(0.08, 0.85);
    if (title) p = (rankOf(f, t) ?? 99) <= 3 ? 0.6 : 0.25;
    f.lastChallenge = week;
    if (!rng.chance(p)) {
      note('${opp.fullName}の陣営は、${f.shortName}の申し込みを断った', '${opp.fullName}\'s camp turned down ${f.shortName}', bad: true);
      return false;
    }
    final rounds = title ? t.titleRounds : licenseRounds(f);
    fixtures.add(Offer(fighterId: f.id, opp: opp, rounds: rounds, purse: purseFor(rounds, title: title ? t : null, ranked: true, reputation: gym.reputation), week: week + rng.range(5, 8), expires: week, title: title ? t : null, challenge: true, fromJa: '自分から申し込んだ', fromEn: 'Your challenge', weak: _randWeak()));
    note('${opp.fullName}が${f.shortName}の申し込みを受けた！', '${opp.fullName} accepted ${f.shortName}\'s challenge!', good: true);
    return true;
  }

  /// 試合を作る（見る・結果だけ）
  Bout makeBout(Offer o, {bool coachAbsent = false}) {
    final f = fighter(o.fighterId)!;
    final opp = o.opp.toFighter();
    final b = Bout(me: f, opp: opp, rounds: o.rounds, rng: Rng(rng.range(1, 1 << 30)), oppWeak: o.weak, weightPenaltyMe: weightPenalty(f) + f.fatigue * 0.12, coachAbsent: coachAbsent, big: o.title != null, careBonus: bg == Background.exTrainer ? 0.15 : 0,
        waterCut: f.cutPlan == CutPlan.water && cutKg(f) > 0, missedWeight: _missesWeight(f));
    if (o.known) b.found.add(o.weak);
    return b;
  }

  /// 試合の結果を反映する
  FightRec applyBout(Offer o, Bout b) {
    fixtures.remove(o);
    final f = fighter(o.fighterId)!;
    final r = b.result!;
    final me = b.c[0];
    final res = r.winner == 0 ? 1 : r.winner == 1 ? -1 : 0;
    f.lastFight = week;
    // 戦績
    if (res == 1) {
      f.wins++;
      if (r.method == Method.ko || r.method == Method.tko) f.kos++;
      f.winsInLicense++;
      if (f.license == License.c && f.winsInLicense >= 4) {
        f.license = License.b;
        f.winsInLicense = 0;
        note('${f.shortName}がB級に上がった（6回戦）', '${f.shortName} earned a Class B license (6 rounders)', good: true);
      } else if (f.license == License.b && f.winsInLicense >= 2) {
        f.license = License.a;
        f.winsInLicense = 0;
        note('${f.shortName}がA級に上がった（8回戦以上）', '${f.shortName} earned a Class A license (8+ rounders)', good: true);
      }
    } else if (res == -1) {
      f.losses++;
    } else {
      f.draws++;
    }
    // ランキングの点：勝てば相手の点の少し上へ、負ければ下がる
    final oppPts = o.opp.pts ?? o.opp.rating;
    if (res == 1) {
      f.pts = math.max(f.pts + 0.25, oppPts + (r.method == Method.ko || r.method == Method.tko ? 0.35 : 0.25));
      if (o.opp.pts != null || npcById(f.cls, o.opp.id) != null) {
        final n = npcById(f.cls, o.opp.id);
        if (n != null) {
          n.losses++;
          n.pts = n.points - 0.5;
          n.rating -= 0.1;
        }
      }
    } else if (res == -1) {
      f.pts = math.max(0, f.pts - 0.6);
      final n = npcById(f.cls, o.opp.id);
      if (n != null) {
        n.wins++;
        n.pts = n.points + 0.15;
      }
    }
    // 王座
    if (o.title != null) {
      final w = worldOf(f.cls);
      if (res == 1 && !o.defense) {
        w.champs[o.title!] = -f.id;
        f.belts = {...f.belts, o.title!.index}.toList();
        gym.reputation = math.min(100, gym.reputation + switch (o.title!) { Tier.japan => 10, Tier.asia => 18, Tier.world => 35 });
        note('${f.fullName}、${o.title!.ja}王座を獲得！', '${f.fullName} wins the ${o.title!.en} title!', good: true);
      } else if (res == -1 && o.defense) {
        w.champs[o.title!] = o.opp.id;
        note('${f.shortName}は${o.title!.ja}王座を失った', '${f.shortName} lost the ${o.title!.en} title', bad: true);
      } else if (res == 1 && o.defense) {
        f.defenses++;
        gym.reputation = math.min(100, gym.reputation + 3);
      }
    }
    // お金：報酬の3分の1がジムへ（計量に失敗すると2割を相手に払う）
    final cut = (o.purse * gymCut * (bg == Background.salesman ? 1.1 : 1) * (b.missedWeight ? 0.8 : 1)).round();
    if (b.missedWeight) {
      f.pts = math.max(0, f.pts - 0.3);
      note('${f.shortName}は計量に失敗した。報酬の2割を失い、階級を上げることも考えたい', '${f.shortName} missed weight, forfeiting 20% of the purse. Time to think about moving up', bad: true);
    }
    gym.money += cut;
    // 評判
    if (res == 1) gym.reputation = math.min(100, gym.reputation + (r.method == Method.ko || r.method == Method.tko ? 0.9 : 0.6) + (o.opp.rival >= 0 ? 1.5 : 0));
    // 体：打たれた分の蓄積・怪我・疲れ
    final taken = (100 - me.hp).clamp(0, 100) / 45 + me.downs * 1.2 + me.body / 150;
    f.wear = (f.wear + taken).clamp(0, 100);
    f.fatigue = math.min(100, f.fatigue + 35);
    if (me.cut > 0) {
      f.injuryWeeks = math.max(f.injuryWeeks, 1 + me.cut);
      f.injuryJa = 'カットの傷';
      f.injuryEn = 'Cut';
    }
    if (res == -1 && (r.method == Method.ko || r.method == Method.tko)) {
      f.injuryWeeks = math.max(f.injuryWeeks, 4);
      f.injuryJa = 'KO負けの休養';
      f.injuryEn = 'Post-KO rest';
    }
    f.trust = (f.trust + (res == 1 ? 5 : res == -1 ? -2 : 1)).clamp(0, 100);
    _afterFight(f, o, b, res, r);
    f.potSeen = math.min(1, f.potSeen + 0.12);
    if (res == -1 && f.has(Trait.hatesLosing)) f.boostWeeks = 6;
    final rec = FightRec(week: week, fighterId: f.id, nameJa: '${f.name.familyJa} ${f.name.givenJa}', nameEn: '${f.name.givenEn} ${f.name.familyEn}', oppJa: _npcJa(o.opp), oppEn: _npcEn(o.opp), result: res, method: r.method, round: r.round, title: o.title);
    history.add(rec);
    if (history.length > 300) history.removeAt(0);
    final how = '${r.method.ja}${r.method == Method.decision || r.method == Method.draw ? '' : '（${r.round}R）'}';
    final howEn = '${r.method.en}${r.method == Method.decision || r.method == Method.draw ? '' : ' (R${r.round})'}';
    note(res == 1 ? '${f.shortName}が${rec.oppJa}に$howで勝った（ジムに${yen(cut)}）' : res == -1 ? '${f.shortName}は${rec.oppJa}に$howで負けた' : '${f.shortName}と${rec.oppJa}は引き分け',
        res == 1 ? '${f.shortName} beat ${rec.oppEn} by $howEn (+${yen(cut)} to the gym)' : res == -1 ? '${f.shortName} lost to ${rec.oppEn} by $howEn' : '${f.shortName} drew with ${rec.oppEn}',
        good: res == 1, bad: res == -1);
    return rec;
  }

  /// 試合の後に残るもの：部位の傷み・やる気・性格の変化
  void _afterFight(Fighter f, Offer o, Bout b, int res, BoutResult r) {
    final me = b.c[0];
    final headTaken = (100 - me.hp).clamp(0, 100).toDouble();
    final stopped = res == -1 && (r.method == Method.ko || r.method == Method.tko);
    void hurt(Part p, double v) => f.parts[p] = (f.parts[p]! + v).clamp(0, 100);
    hurt(Part.fist, me.power * 0.06 + (rng.chance(0.05) ? rng.between(4, 10) : 0));
    hurt(Part.brow, me.cut * 4.0 + me.swell * 0.03);
    hurt(Part.chin, headTaken * 0.04 + me.downs * 2.5 + (stopped ? 4 : 0));
    hurt(Part.back, rng.between(0, 1.2) + (f.age > 30 ? 0.6 : 0));
    hurt(Part.eye, headTaken * 0.012 + me.downs * 0.8 + (stopped ? 2.5 : 0) + me.swell * 0.01);
    // 部位の傷みは試合のない間に少しずつ和らぐ分もある（下の nextWeek で）
    if (f.parts[Part.eye]! >= 60 && !f.retireAdvised) {
      f.retireAdvised = true;
      f.partsChecked = week;
      note('${f.shortName}の目に異常が見つかった。医師は引退を勧めている', 'A problem was found in ${f.shortName}\'s eye. The doctor advises retirement', bad: true);
    }
    // やる気
    f.motivation = (f.motivation + (res == 1 ? 10 : res == -1 ? (f.has(Trait.hatesLosing) ? -4 : -12) : 2) + (o.title != null && res == 1 && !o.defense ? 15 : 0)).clamp(0, 100);
    // 先輩の勝ち負けは後輩にも響く
    for (final x in fighters) {
      if (x.mentor == f.id) x.motivation = (x.motivation + (res == 1 ? 3 : res == -1 ? -3 : 0)).clamp(0, 100);
    }
    // 性格：試合で分かることが多い
    if (rng.chance(0.3)) {
      final t = f.revealTrait(rng);
      if (t != null) note('試合で${f.shortName}の「${t.ja}」な所が見えた', 'The fight showed ${f.shortName} is "${t.en}"');
    }
    // 性格が出来事で変わる
    void gain(Trait t, String ja, String en) {
      if (f.traits.contains(t)) return;
      if (t == Trait.lazy) f.traits.remove(Trait.gymRat);
      if (t == Trait.gymRat) f.traits.remove(Trait.lazy);
      f.traits.add(t);
      f.traitsKnown.add(t);
      note(ja, en);
    }
    void lose(Trait t, String ja, String en) {
      if (!f.traits.remove(t)) return;
      f.traitsKnown.remove(t);
      note(ja, en, good: true);
    }
    final firstLoss = res == -1 && f.losses == 1;
    if (firstLoss && rng.chance(0.35)) gain(Trait.hatesLosing, '初黒星で${f.shortName}の目つきが変わった（負けず嫌い）', 'His first loss lit a fire in ${f.shortName} (Hates Losing)');
    if (res == -1 && o.title != null && rng.chance(0.2)) gain(Trait.bigStageNerves, '${f.shortName}は大舞台の負けを引きずっている（大舞台で固まる）', '${f.shortName} carries the big-fight loss (Big-Stage Nerves)');
    if (res == 1 && o.title != null && !o.defense && rng.chance(0.2)) gain(Trait.lazy, '王者になった${f.shortName}は、練習に身が入らなくなってきた（怠け癖）', 'Since winning the belt, ${f.shortName} has been coasting (Lazy)');
    if (res == 1 && f.wins >= 8 && f.losses == 0 && rng.chance(0.15)) gain(Trait.cocky, '無敗の${f.shortName}が天狗になってきた（自信家）', 'Unbeaten ${f.shortName} is getting full of himself (Cocky)');
    if (res == -1 && rng.chance(0.3)) lose(Trait.lazy, '負けて${f.shortName}の目が覚めた（怠け癖が抜けた）', 'The loss woke ${f.shortName} up (no longer Lazy)');
    if (res == -1 && rng.chance(0.4)) lose(Trait.cocky, '${f.shortName}は負けて天狗の鼻が折れた（自信家が抜けた）', 'Losing humbled ${f.shortName} (no longer Cocky)');
    if (res == 1 && o.title != null && rng.chance(0.4)) lose(Trait.bigStageNerves, '大舞台で勝って、${f.shortName}は硬さが取れた', 'Winning on the big stage cured ${f.shortName}\'s nerves');
  }

  String _npcJa(Npc n) {
    final s = Lang.ja;
    Lang.ja = true;
    final v = n.fullName;
    Lang.ja = s;
    return v;
  }

  String _npcEn(Npc n) {
    final s = Lang.ja;
    Lang.ja = false;
    final v = n.fullName;
    Lang.ja = s;
    return v;
  }

  /// この週の試合をまだしていなければ、結果だけで済ませる（会長がいない分だけ少し不利）
  List<FightRec> autoFightsDue() {
    final due = fixtures.where((o) => o.week <= week).toList();
    final out = <FightRec>[];
    for (final o in due) {
      final b = makeBout(o, coachAbsent: true);
      b.runToEnd();
      out.add(applyBout(o, b));
    }
    return out;
  }

  // ---------- ジム ----------
  bool upgrade(Facility fac) {
    final lv = gym.level(fac);
    if (lv >= 3) return false;
    final cost = facilityCost(lv);
    if (gym.money < cost) return false;
    gym.money -= cost;
    gym.facilities[fac] = lv + 1;
    note('${fac.ja}を${lv + 1}段目に良くした（${yen(cost)}）', 'Upgraded ${fac.en} to level ${lv + 1} (${yen(cost)})');
    return true;
  }

  /// 雇えるトレーナーの候補（4週ごとに入れ替わる）
  List<Trainer> trainerCandidates() {
    final r = Rng(seed * 7 + week ~/ 4);
    return [
      for (var i = 0; i < 3; i++)
        () {
          final skill = r.range(6, 16);
          return Trainer(id: 100000 + week ~/ 4 * 10 + i, name: PersonName.random(r), age: r.range(35, 68), focus: StatGroup.values[r.range(0, 3)], skill: skill, salary: (18000 + skill * 3500).round());
        }()
    ];
  }

  bool hire(Trainer t) {
    if (gym.trainers.length >= 4 || gym.trainers.any((x) => x.id == t.id)) return false;
    gym.trainers.add(Trainer(id: nextId++, name: t.name, age: t.age, focus: t.focus, skill: t.skill, salary: t.salary));
    note('トレーナー${t.fullName}を雇った（週${yen(t.salary)}）', 'Hired coach ${t.fullName} (${yen(t.salary)}/wk)', good: true);
    return true;
  }

  void fire(Trainer t) {
    if (gym.trainers.length <= 1) return;
    final moved = t.fighters.toList();
    gym.trainers.remove(t);
    gym.trainers.first.fighters.addAll(moved);
    note('トレーナー${t.fullName}が辞めた', 'Coach ${t.fullName} left');
  }

  void assign(Fighter f, Trainer t) {
    for (final x in gym.trainers) {
      x.fighters.remove(f.id);
    }
    t.fighters.add(f.id);
  }

  bool canScout(Scout s) => gym.money >= s.cost && week - lastScout >= 4;

  /// スカウトに行く：入門希望が1〜2人見つかる
  List<Prospect> scout(Scout s) {
    if (!canScout(s)) return [];
    gym.money -= s.cost;
    lastScout = week;
    final found = <Prospect>[];
    final n = s == Scout.overseas ? 1 : rng.range(1, 2);
    for (var i = 0; i < n; i++) {
      final (age, level, talent) = switch (s) {
        Scout.school => (rng.range(16, 18), 3.0 + rng.next() * 2, 11 + rng.next() * 6),
        Scout.amateur => (rng.range(19, 22), 6.0 + rng.next() * 2.5, 11 + rng.next() * 5),
        Scout.street => (rng.range(17, 24), 3.0 + rng.next() * 3, 7 + rng.next() * 11),
        Scout.overseas => (rng.range(18, 22), 5.5 + rng.next() * 2, 15 + rng.next() * 4.5),
      };
      final f = Fighter.create(rng, nextId++, age: age, level: level, talent: talent);
      if (s == Scout.street && !f.traits.contains(Trait.cocky) && rng.chance(0.5)) f.traits.add(Trait.cocky);
      f.potSeen = s == Scout.amateur ? 0.3 : 0.15;
      assignFace(f);
      final p = Prospect(f, week + 3, s.ja, s.en);
      prospects.add(p);
      found.add(p);
    }
    note('${s.ja}で${found.length}人に声をかけた（${yen(s.cost)}）', 'Scouted ${found.length} at the ${s.en} (${yen(s.cost)})', good: true);
    return found;
  }

  /// 契約を切る（試合の予定も消える）
  void release(Fighter f) {
    fighters.remove(f);
    fixtures.removeWhere((o) => o.fighterId == f.id);
    offers.removeWhere((o) => o.fighterId == f.id);
    for (final t in gym.trainers) {
      t.fighters.remove(f.id);
    }
    for (final t in Tier.values) {
      final w = worldOf(f.cls);
      if (w.champs[t] == -f.id) w.champs[t] = w.ranked[t]!.first.id;
    }
    note('${f.fullName}との契約を切った', 'Released ${f.fullName}');
  }

  /// 引退。殿堂に入れ、望めばトレーナーとして残す
  void retire(Fighter f, {bool asTrainer = false}) {
    if (f.belts.isNotEmpty || f.wins >= 15) {
      hall.add(HallEntry(nameJa: '${f.name.familyJa} ${f.name.givenJa}', nameEn: '${f.name.givenEn} ${f.name.familyEn}', face: f.face, record: '${f.wins}-${f.losses}-${f.draws} (${f.kos} KO)', belts: f.belts, retiredWeek: week, cls: f.cls));
    }
    if (asTrainer && gym.trainers.length < 4) {
      double avg(StatGroup g) => Stat.values.where((s) => s.group == g).map((s) => f.stats[s]!).reduce((a, b) => a + b) / Stat.values.where((s) => s.group == g).length;
      final best = StatGroup.values.reduce((a, b) => avg(a) >= avg(b) ? a : b);
      final skill = (6 + f.overall * 0.5 + f.belts.length * 2).round().clamp(5, 18);
      gym.trainers.add(Trainer(id: nextId++, name: f.name, age: f.age, focus: best, skill: skill, salary: 20000 + skill * 2500));
    }
    final champ = f.belts.isNotEmpty;
    release(f);
    note('${f.fullName}が引退した${asTrainer ? '。トレーナーとしてジムに残る' : ''}${champ ? '（殿堂入り）' : ''}', '${f.fullName} retired${asTrainer ? ' and joins the coaching staff' : ''}${champ ? ' (Hall of Fame)' : ''}', good: true);
  }

  /// 階級を変える（普段の体重に合う範囲で）
  bool changeClass(Fighter f, int cls) {
    if (cls < 0 || cls >= weightClasses.length || (cls - f.cls).abs() > 2 || booked(f)) return false;
    if (weightClasses[cls].limit < f.walkKg * 0.86) return false; // 落としきれない
    f.cls = cls;
    f.pts = math.max(0, f.pts - 1.0); // 新しい階級では少し下から
    for (final t in Tier.values) {
      for (final w in world.values) {
        if (w.champs[t] == -f.id) w.champs[t] = w.ranked[t]!.first.id;
      }
    }
    note('${f.shortName}は${weightClasses[cls].ja}へ移った', '${f.shortName} moved to ${weightClasses[cls].en}');
    return true;
  }
}
