import 'dart:math' as math;

import 'bout.dart';
import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'legacy.dart';
import 'match.dart';
import 'persona.dart';
import 'training.dart';
import 'rng.dart';
import 'promo.dart';
import 'events.dart';
import 'rookie.dart';
import 'scout.dart';
import 'spirit.dart';
import 'goals.dart';
import 'bonds.dart';
import 'ringsense.dart';
import 'twilight.dart';
import 'life.dart';
import 'coaching.dart';
import 'peak.dart';
import 'craft.dart';
import 'review.dart';
import 'ringcraft.dart';
import 'matchmaking.dart';
import 'fairmatch.dart';
import 'gymplus.dart';
import 'gymbook.dart';
import 'rivalgyms.dart';
import 'naming.dart';
import 'stats.dart';
import 'world.dart';

/// 試合の話（他のジム・興行主から届く／自分から申し込んで受けてもらった）
class Offer {
  Offer({required this.fighterId, required this.opp, required this.rounds, required this.purse, required this.week, required this.expires, this.title, this.defense = false, this.challenge = false, required this.fromJa, required this.fromEn, required this.weak});
  final int fighterId;
  Npc opp; // 保存を読んだあと、ランキングの同じ選手に付け替える（gymbook.dart relinkNpcs）
  final int rounds, expires; // 返事の期限
  int purse, week; // 報酬・試合の週（交渉で変わる）
  bool away = false; // 敵地（報酬は高いが判定が不利）
  bool rematch = false; // 負けたら再戦の約束
  bool negotiated = false; // 交渉は1度だけ
  int show = 0; // 自主興行の番号（0 は他の興行）
  final Belt? title;
  final bool defense, challenge;
  final String fromJa, fromEn;
  final Weak weak; // 相手の弱み（見えない）
  bool known = false; // ビデオ研究で試合前に見抜いた
  Map<String, dynamic> ox = {}; // ④の付け足し（プロモーター・テレビ・前評判・直前の変更・会見など）
  bool mandatory = false; // 防衛戦のうち指名試合（年に1度・上位の相手。断り続けると剥奪）
  bool mandChal = false; // ランキング1位の指名挑戦（断ると挑戦権が次へ移る）
  int rankAt = 0; // 話が来たときの相手のランキング（選択防衛の報酬と評判に効く）
  int rookieRound = 0; // 新人王戦の回（1〜5。0 はふつうの試合）
  int studied = 0; // この相手のビデオ研究の回数（読みが深まる。3回まで）
  int event = 0; // 大会・イベント（Ev の番号。0 はふつうの試合）
  int eventRound = 0; // A級トーナメントの回（1〜3）
  String get from => tr(fromJa, fromEn);

  Map<String, dynamic> toJson() => {
        'f': fighterId, 'o': opp.toJson(), 'r': rounds, 'p': purse, 'w': week, 'x': expires, if (title != null) 't': title!.key,
        'd': defense, 'c': challenge, 'fj': fromJa, 'fe': fromEn, 'wk': weak.index, if (known) 'kn': 1, if (away) 'aw': 1, if (rematch) 'rm': 1, if (negotiated) 'ng': 1, if (show != 0) 'sh': show, if (mandatory) 'md': 1, if (rankAt != 0) 'rk': rankAt, if (mandChal) 'mc': 1, if (rookieRound != 0) 'rr': rookieRound, if (studied != 0) 'sv': studied, if (event != 0) 'ev': event, if (eventRound != 0) 'er': eventRound, if (ox.isNotEmpty) 'ox': ox,
      };
  factory Offer.fromJson(Map<String, dynamic> j) => Offer(
        fighterId: j['f'] ?? 0, opp: Npc.fromJson((j['o'] as Map).cast<String, dynamic>()), rounds: j['r'] ?? 4, purse: j['p'] ?? 0, week: j['w'] ?? 0, expires: j['x'] ?? 0,
        title: j['t'] == null ? null : Belt.read(j['t']), defense: j['d'] ?? false, challenge: j['c'] ?? false, fromJa: j['fj'] ?? '', fromEn: j['fe'] ?? '',
        weak: Weak.values[((j['wk'] ?? 0) as int).clamp(0, Weak.values.length - 1)])
      ..known = j['kn'] == 1
      ..away = j['aw'] == 1
      ..rematch = j['rm'] == 1
      ..negotiated = j['ng'] == 1
      ..show = j['sh'] ?? 0
      ..mandatory = j['md'] == 1
      ..rankAt = j['rk'] ?? 0
      ..mandChal = j['mc'] == 1
      ..rookieRound = j['rr'] ?? 0
      ..studied = j['sv'] ?? 0
      ..event = j['ev'] ?? 0
      ..eventRound = j['er'] ?? 0
      ..ox = Map<String, dynamic>.from((j['ox'] as Map?) ?? {});
}

/// 終わった試合の記録
class FightRec {
  FightRec({required this.week, required this.fighterId, required this.nameJa, required this.nameEn, required this.oppJa, required this.oppEn, required this.result, required this.method, required this.round, this.title});
  final int week, fighterId, result, round; // result 1=勝ち 0=引き分け -1=負け
  final String nameJa, nameEn, oppJa, oppEn;
  final Method method;
  final Belt? title;
  String get name => tr(nameJa, nameEn);
  String get opp => tr(oppJa, oppEn);
  Map<String, dynamic> toJson() => {'w': week, 'f': fighterId, 'nj': nameJa, 'ne': nameEn, 'oj': oppJa, 'oe': oppEn, 'r': result, 'm': method.index, 'rd': round, if (title != null) 't': title!.key};
  factory FightRec.fromJson(Map<String, dynamic> j) => FightRec(
      week: j['w'] ?? 0, fighterId: j['f'] ?? 0, nameJa: j['nj'] ?? '', nameEn: j['ne'] ?? '', oppJa: j['oj'] ?? '', oppEn: j['oe'] ?? '', result: j['r'] ?? 0,
      method: Method.values[((j['m'] ?? 0) as int).clamp(0, Method.values.length - 1)], round: j['rd'] ?? 1, title: j['t'] == null ? null : Belt.read(j['t']));
}

/// 殿堂（引退した自分のジムの選手）
class HallEntry {
  HallEntry({required this.nameJa, required this.nameEn, required this.face, required this.record, required this.belts, required this.retiredWeek, required this.cls, this.life = const []});
  final List life; // 選手の歩み（年表の行）
  final String nameJa, nameEn, record;
  final int face, retiredWeek, cls;
  final List<String> belts; // 取った王座（Belt のキー）
  String get name => tr(nameJa, nameEn);
  Map<String, dynamic> toJson() => {'nj': nameJa, 'ne': nameEn, 'f': face, 'r': record, 'b': belts, 'w': retiredWeek, 'c': cls, 'tl': life};
  factory HallEntry.fromJson(Map<String, dynamic> j) =>
      HallEntry(nameJa: j['nj'] ?? '', nameEn: j['ne'] ?? '', face: j['f'] ?? -1, record: j['r'] ?? '', belts: ((j['b'] as List?) ?? []).map((b) => b is int ? const ['japan', 'asia', 'w0'][b.clamp(0, 2)] : '$b').toList(), retiredWeek: j['w'] ?? 0, cls: j['c'] ?? 8, life: (j['tl'] as List?) ?? const []);
}

/// スカウトに行く先

/// 設備を1段上げる費用
int facilityCost(Facility fac, int level) {
  final l = switch (fac) {
      Facility.ring => const [500000, 2000000, 4000000, 7000000, 10000000], // 中古のリング→新品→試合にも使える公式のリング→…
      Facility.bags => const [100000, 250000, 500000, 1000000, 1500000], // サンドバッグを足す→吊り方を良く→ウォーターバッグ→…
      Facility.weights => const [300000, 800000, 2000000, 4000000, 6000000],
      Facility.shower => const [500000, 1500000, 3000000, 5000000], // 工事が要る
      Facility.sauna => const [1500000, 3000000, 6000000, 10000000],
      Facility.camera => const [800000, 2000000, 4000000, 8000000],
      Facility.dorm => const [3000000, 8000000, 15000000, 30000000],
      Facility.hypoxic => const [8000000, 15000000, 30000000],
      Facility.care => const [2000000, 5000000, 10000000, 15000000],
      Facility.ring2 => const [15000000, 30000000],
    };
  return l[level.clamp(0, l.length - 1)];
}

/// 試合の報酬（選手の取り分。ジムはその3分の1を受け取る）
int purseFor(int rounds, {Belt? title, bool ranked = false, double reputation = 0}) {
  if (title != null) return switch (title.tier) { Tier.japan => 1200000, Tier.asia => 2000000, Tier.world => 9000000 };
  final base = switch (rounds) { <= 4 => 60000, <= 6 => 100000, <= 8 => 180000, _ => 350000 };
  return ((base * (ranked ? 1.5 : 1) * (1 + reputation / 200)) / 1000).round() * 1000;
}

const gymCut = 1 / 3;

extension Career on Game {
  ClassWorld worldOf(int cls) {
    final had = world.containsKey(cls);
    final w = world.putIfAbsent(cls, () => buildClassWorld(Rng(seed * 31 + cls), cls, () => nextId++));
    if (!had) settleNames(); // 新しい階級の選手の名前も、ほかと重ならないように
    return w;
  }

  /// その段のランキング（王者を除く）。自分の選手も点で混ぜる
  List<Object> ranking(int cls, Tier t) {
    final w = worldOf(cls);
    final champs = w.champIds(t);
    final list = <Object>[...w.ranked[t]!.where((n) => !champs.contains(n.id))];
    for (final f in fighters) {
      if (f.cls != cls || champs.contains(-f.id)) continue;
      final st = stageOf(f);
      if (st > t.index) continue; // 上の段にいる選手は、下の段のランキングに載らない
      if (f.pts >= tierFloor(t) - 0.4 || st == t.index && f.belts.isNotEmpty) list.add(f);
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
  List<Belt> beltsOf(Fighter f) => [for (final t in Belt.all) if (worldOf(f.cls).champs[t] == -f.id) t];

  /// 名前のある選手が持っている王座
  Belt? titleOfNpc(int cls, int id) => worldOf(cls).titleOf(id);

  Npc? npcById(int cls, int id) {
    for (final t in Tier.values) {
      for (final n in worldOf(cls).ranked[t]!) {
        if (n.id == id) return n;
      }
    }
    return null;
  }

  bool booked(Fighter f) => fixtures.any((o) => o.fighterId == f.id) || offers.any((o) => o.fighterId == f.id && o.challenge);

  int licenseRounds(Fighter f) => f.license == License.a ? (f.pts >= 10 ? 10 : 8) : f.license == License.none ? 4 : f.license.rounds;

  /// 試合までの週数（話が来てから。ふつうは2〜3か月、王座戦は3〜5か月先）
  int fightLead(Belt? title) => title == null ? rng.range(8, 13) : rng.range(13, 21);

  /// 試合に出られるか（ライセンスがあり、17歳以上）
  bool canFight(Fighter f) => f.licensed && f.age >= 17;

  /// 「試合を探す」を頼む：1〜2週のうちに話が届く
  void seekFight(Fighter f, {int kind = 0}) {
    if (!canFight(f) || booked(f)) return;
    f.seekWeek = week + rng.range(1, 2);
    f.seekKind = kind;
    note('${f.shortName}の${kind == 1 ? 'ランキング戦' : kind == 2 ? '調整試合' : '試合'}を探してもらうよう、興行主に頼んだ', 'You asked promoters to find ${f.shortName} a ${kind == 1 ? 'ranked fight' : kind == 2 ? 'tune-up' : 'fight'}');
  }

  /// 選手が目指すランキングの段（日本・東洋・世界。今いる段）
  Tier rankTier(Fighter f) => Tier.values[stageOf(f)];

  /// 今の段のランキングの一番下の点（入るための目安）。入っていれば null
  double? rankingGap(Fighter f) {
    final t = rankTier(f);
    if (rankOf(f, t) != null || beltsOf(f).isNotEmpty) return null;
    final r = worldOf(f.cls).ranked[t]!.where((n) => !worldOf(f.cls).isChamp(n.id)).map((n) => n.points).toList()..sort((a, b) => b.compareTo(a));
    final last = r.length >= t.size ? r[t.size - 1] : tierFloor(t);
    return math.max(last, tierFloor(t) - 0.4) - f.pts;
  }

  /// 今の段のランキング入りまで、あと何勝ほどか（1勝で0.35ほど上がる）
  int? winsToRanking(Fighter f) {
    final gap = rankingGap(f);
    if (gap == null) return null;
    return math.max(1, (gap / 0.35).ceil());
  }

  // ---------- プロテスト（2か月に1回。16〜34歳。筆記とスパーリング） ----------
  static const testFee = 20000;
  bool isTestWeek(int w) => w % 8 == 4;
  int get nextTestWeek {
    var w = week;
    while (!isTestWeek(w)) {
      w++;
    }
    return w;
  }

  bool canEnterTest(Fighter f) => !f.licensed && !f.testEntered && f.age >= 16 && f.age <= 34 && gym.money >= testFee;

  void enterTest(Fighter f) {
    if (!canEnterTest(f)) return;
    gym.money -= testFee;
    f.testEntered = true;
    note('${f.shortName}をプロテストに申し込んだ', 'Entered ${f.shortName} in the pro test');
  }

  /// プロテストの日：筆記（読み）と実技（今の力とスパーリングの出来）
  void _proTest(void Function(String, String, {bool good, bool bad}) add) {
    if (!isTestWeek(week)) return;
    for (final f in fighters.where((f) => f.testEntered).toList()) {
      f.testEntered = false;
      if (f.sidelined) {
        add('${f.shortName}は怪我でプロテストを受けられなかった', '${f.shortName} missed the pro test with an injury', bad: true);
        continue;
      }
      final written = rng.chance((0.72 + f.value(Stat.read) * 0.02).clamp(0.0, 0.98));
      final practical = f.overall * 0.75 + f.value(Stat.heart) * 0.15 + rng.gauss() * 0.8 >= 5.0;
      if (written && practical && slotsFull) {
        f.x['pw'] = week; // 受かったが、プロの枠が空くまで待つ
        add('${f.shortName}がプロテストに合格した。プロの枠が空くまでデビューは待ち', '${f.shortName} passed the pro test, but must wait for a roster spot to debut', good: true);
      } else if (written && practical) {
        f.license = License.c;
        f.winsInLicense = 0;
        f.motivation = math.min(100, f.motivation + 12);
        if (trainerOf(f) == null) freeCoach()?.fighters.add(f.id);
        add('${f.shortName}がプロテストに合格した！C級ライセンス（4回戦）${f.age < 17 ? '。試合は17歳から' : ''}', '${f.shortName} passed the pro test! Class C license${f.age < 17 ? '. He can fight from 17' : ''}', good: true);
      } else {
        f.motivation = math.max(0, f.motivation - 6);
        add('${f.shortName}はプロテストに落ちた（${!written ? '筆記' : 'スパーリング'}）。次の回に受け直せる', '${f.shortName} failed the pro test (${!written ? 'written' : 'sparring'}). He can retake it next time', bad: true);
      }
    }
  }

  Weak _randWeak() => Weak.values[rng.range(0, Weak.values.length - 1)];

  /// 落とす重さ（kg）。普段の体重の92%が階級の上限を超える分
  double cutKg(Fighter f) => f.walkKg * 0.92 - weightClasses[f.cls].limit;

  /// 減量の重さ（当日のスタミナから引く）。早めに落とすと軽く、水抜きは中くらい（代わりに打たれ弱くなる）
  double weightPenalty(Fighter f, {bool raw = false}) {
    final over = cutKg(f);
    if (over <= 0) return 0;
    final p = over * 9 * (f.has(Trait.badCut) ? 1.6 : 1) * (trainerOf(f)?.spec == Spec.cut && !raw ? 0.8 : 1);
    if (raw) return p;
    return p * (1 - staffSkill(Staff.nut) / 250) * (1 - gym.level(Facility.sauna) * 0.04) * switch (f.cutPlan) { CutPlan.early => 0.55, CutPlan.normal => 1.0, CutPlan.water => 0.7 };
  }

  /// 計量に失敗するか（重い減量・水抜きほど起きやすい）
  bool _missesWeight(Fighter f) {
    final over = cutKg(f) * (f.has(Trait.badCut) ? 1.3 : 1);
    final limit = switch (f.cutPlan) { CutPlan.early => 5.0, CutPlan.normal => 4.0, CutPlan.water => 3.0 } + (trainerOf(f)?.spec == Spec.cut ? 1 : 0);
    return over > limit && rng.chance(((over - limit) / 3).clamp(0.0, 0.9));
  }

  // ---------- 毎週：試合の話・世界の動き・スポンサー ----------
  void careerWeek(void Function(String, String, {bool good, bool bad}) add) {
    // 返事をしないまま期限が過ぎた指名試合は、断ったのと同じ
    for (final o in offers.where((o) => o.expires < week && o.mandatory).toList()) {
      _missMandatory(o);
    }
    for (final o in offers.where((o) => o.expires < week && o.mandChal).toList()) {
      _passChallenge(o);
    }
    offers.removeWhere((o) => o.expires < week);
    if (week % 52 == 51) ageWorld(add); // 名前のある選手は毎年歳を取り、衰え、引退する
    settleVacancies();
    _proTest(add);
    // スポンサー（王座を持っている間）
    final sponsor = sponsorNow;
    if (sponsor > 0) {
      gym.money += sponsor;
      lastSponsor = sponsor;
    } else {
      lastSponsor = 0;
    }
    // 試合の話
    for (final f in fighters) {
      if (f.sidelined || booked(f) || inRookie(f) || inAClass(f) || offers.any((o) => o.fighterId == f.id) || !canFight(f)) continue;
      final seek = f.seekWeek >= 0 && week >= f.seekWeek;
      if (!seek && week - f.lastFight < 3) continue;
      if (asking(f)) continue; // 自分から申し込んで返事待ち
      final belts = beltsOf(f);
      // 指名挑戦者：その段で1位になったら、8〜16週のうちに必ず王座挑戦の話が来る（上の段から見る）
      var called = false;
      for (final t in Tier.values.reversed) {
        final rk = t == Tier.world ? Belt.of(Tier.world).map((b) => orgRank(f, b)).reduce(math.min) : rankOf(f, t); // 世界は団体ごとの順位
        final holds = beltsOf(f).any((b) => b.tier == t);
        if (rk != 1 || holds || t.index < stageOf(f)) {
          if (f.shotTier == t.index) {
            f.shotTier = -1;
            f.shotDue = -1;
          }
          continue;
        }
        if (f.shotTier != t.index) {
          f.shotTier = t.index;
          f.shotDue = week + rng.range(8, 16);
          add('${f.shortName}が${t.ja}ランキング1位になった。指名挑戦者として、近いうちに王座挑戦の話が来る', '${f.shortName} is now #1 in the ${t.en} rankings — the mandatory challenger. A title shot is coming', good: true);
        }
        if (f.shotDue >= 0 && week >= f.shotDue) {
          final open0 = [for (final x in Belt.of(t)) if ((worldOf(f.cls).champs[x] ?? 0) > 0 && !oppTaken(f, npcById(f.cls, worldOf(f.cls).champs[x]!)!)) x];
          final first = t == Tier.world ? open0.where((x) => orgRank(f, x) == 1).toList() : open0;
          final open = first.isNotEmpty ? first : open0;
          if (open.isNotEmpty) {
            final b = open[rng.range(0, open.length - 1)];
            final champ = npcById(f.cls, worldOf(f.cls).champs[b]!)!;
            _offer(f, champ, b.titleRounds, pay(f, 0, title: b), title: b, mandChal: true, fromJa: '${b.ja}の指名挑戦者として', fromEn: 'As the ${b.en} mandatory challenger');
            add('${f.shortName}に${b.ja}王座への指名挑戦の話が来た！', '${f.shortName} gets his ${b.en} mandatory title shot!', good: true);
            f.shotDue = -3; // 話は出した
            called = true;
          }
        }
        break;
      }
      if (called) continue;
      // 王者：防衛戦の話。指名試合は70週に1度（1・2位と）、ほかは選択防衛（6〜15位から3人、相手を選ぶ）
      // 防衛戦の話は、前の試合から12週を過ぎると来はじめ、16週で必ず来る
      if (belts.isNotEmpty && (week - f.lastFight >= 16 || week - f.lastFight >= 12 && rng.chance(0.35))) {
        final topT = belts.map((b) => b.tier.index).reduce(math.max);
        final tb = belts.where((b) => b.tier.index == topT).toList(); // 防衛するのは一番上の段の王座
        final held = Belt.read(f.x['mdb'] ?? '-');
        final t = f.x['mdb'] != null && tb.contains(held) ? held : tb[(week ~/ 70) % tb.length]; // 統一王者は団体が順に指名する（延期を頼んだ団体はその団体から）
        final r = ranking(f.cls, t.tier).whereType<Npc>().toList();
        if (r.isNotEmpty) {
          if (week - f.lastMandatory >= 70 || f.mandMisses > 0 || r.length < 6) {
            final i = rng.range(0, math.min(1, r.length - 1));
            _offer(f, r[i], t.titleRounds, pay(f, 0, title: t), title: t, defense: true, mandatory: true, rankAt: i + 1,
                fromJa: '${t.ja}のコミッションから指名試合（${i + 1}位）', fromEn: '${t.en} mandatory defense (#${i + 1})');
            if (f.x.remove('mdb') != null) offers.last.ox['dl'] = 1; // 延期した指名試合は、もう延ばせない
            add(f.mandMisses > 0 ? '${f.shortName}に${t.ja}王座の指名試合がまた来た。今度断ると剥奪される' : '${f.shortName}に${t.ja}王座の指名試合が来た（${i + 1}位と）',
                f.mandMisses > 0 ? '${f.shortName} has the ${t.en} mandatory again. Decline and he is stripped' : '${f.shortName} has a ${t.en} mandatory defense (vs #${i + 1})',
                good: f.mandMisses == 0, bad: f.mandMisses > 0);
          } else {
            final pool = [for (var i = 5; i < r.length && i < 15; i++) if (!oppTaken(f, r[i])) i]..shuffle(_ShuffleRng(rng));
            final picks = pool.take(3).toList()..sort();
            for (final i in picks) {
              final k = i < 6 ? 1.0 : i < 10 ? 0.8 : 0.6;
              _offer(f, r[i], t.titleRounds, (pay(f, 0, title: t) * k).round(), title: t, defense: true, rankAt: i + 1,
                  fromJa: '選択防衛の候補（${t.ja}${i + 1}位）', fromEn: 'Voluntary defense option (${t.en} #${i + 1})');
            }
            add('${f.shortName}の${t.ja}王座の選択防衛：相手を${picks.length}人から選べる', '${f.shortName}\'s voluntary ${t.en} defense: choose from ${picks.length} challengers', good: true);
          }
          continue;
        }
      }
      // 上の段のランキング上位なら王座挑戦の話（世界王者なら、他の団体との統一戦）
      Belt? shotAt;
      for (final t in Tier.values) {
        if (t.index < stageOf(f) || belts.any((b) => b.tier.index > t.index)) continue; // 下の段の王座は狙わない
        final open = [for (final x in Belt.of(t)) if (!belts.contains(x) && (worldOf(f.cls).champs[x] ?? 0) > 0 && !oppTaken(f, npcById(f.cls, worldOf(f.cls).champs[x]!)!)) x];
        if (open.isEmpty) continue;
        final rk = rankOf(f, t);
        final holdsWorld = t == Tier.world && belts.any((b) => b.world);
        if ((rk != null && rk <= 3) || holdsWorld) {
          shotAt = open[rng.range(0, open.length - 1)];
          break;
        }
      }
      if (shotAt != null && rng.chance(shotAt.world ? 0.009 * (1 + 0.3 * policyK(Policy.elite)) : 0.15)) {
        final champ = npcById(f.cls, worldOf(f.cls).champs[shotAt]!)!;
        _offer(f, champ, shotAt.titleRounds, pay(f, 0, title: shotAt), title: shotAt, fromJa: '${shotAt.ja}王者の陣営から', fromEn: 'The ${shotAt.en} champion\'s camp');
        add('${f.shortName}に${shotAt.ja}王座挑戦の話が来た！', '${f.shortName} gets a ${shotAt.en} title shot offer!', good: true);
        continue;
      }
      if (belts.isNotEmpty) continue; // 王者に来るのは防衛戦・上の段の王座・統一戦・大会だけ
      // 試合の間隔の方針（ふつうの試合の話だけ）：前の試合からあける週と、話の来やすさ
      final pace = FightPace.values[f.paceIdx];
      if (!seek && week - f.lastFight < pace.gap) continue;
      final first = history.isEmpty && fixtures.isEmpty;
      if (!first && !seek && !rng.chance((0.32 + gym.reputation * 0.003) * pace.rate * offerRate)) continue;
      if (first && !seek && (week < 1 || offers.isNotEmpty)) continue;
      final kind = f.seekWeek >= 0 ? f.seekKind : 0; // 頼んでいる間は、届く話にも頼んだ種類が効く
      f.seekWeek = -1;
      f.seekKind = 0;
      // 相手は決まり（fairmatch.dart）で選ぶ：ランキングの近くで勝てる見込み2〜9割の相手か、名前の無い相手。デビューから3戦と調整試合は格下
      final (opp, ranked) = first && kind != 1 ? (journeymanFor(f, 0.7, 0.85), false) : pickOpponent(f, kind);
      final rounds = licenseRounds(f);
      const promoters = [
        ['後楽園の興行', 'A Korakuen Hall card'], ['地方の興行', 'A regional show'], ['新人王戦', 'Rookie of the Year bracket'], ['テレビ中継の前座', 'TV undercard'], ['他のジムの興行', 'Another gym\'s show'],
      ];
      final pr = f.license == License.c && rng.chance(0.3) ? promoters[2] : rng.pick(promoters);
      _offer(f, opp, rounds, pay(f, rounds, ranked: ranked), fromJa: ranked ? '${pr[0]}・ランキング戦' : '${pr[0]}・調整試合', fromEn: ranked ? '${pr[1]} · ranked bout' : '${pr[1]} · tune-up');
    }
    // 世界の動き：強さが少し揺れる・王者が替わることがある
    for (final w in world.values) {
      for (final t in Tier.values) {
        for (final n in w.ranked[t]!) {
          n.rating = (n.rating + rng.gauss() * 0.02).clamp(2.0, 19.5);
          // 名前のある選手も年に2〜3試合する（戦績だけ進める。流れを変えないよう別の乱数で）
          final rr = Rng(((seed * 0x9E3779B1) ^ (week * 0x85EBCA6B) ^ (n.id * 0xC2B2AE35)).toUnsigned(31))..next()..next();
          if (rr.chance(0.05)) {
            final champ = w.isChamp(n.id);
            final rel = ((n.rating - tierFloor(t)) / (tierTop(t) - tierFloor(t))).clamp(0.0, 1.4);
            if (rr.chance(champ ? 0.9 : 0.6 + rel * 0.25)) {
              n.wins++;
              if (rr.chance(n.wins == 0 ? 0.5 : (n.kos / n.wins).clamp(0.2, 0.85))) n.kos++;
            } else {
              n.losses++;
            }
          }
        }
      }
      final busy = bookedOpps; // 自分の選手と予定・話のある王者は、ここでは替わらない
      for (final t in Belt.all) {
        final ch = w.champs[t] ?? 0;
        final upset = ch > 0 && rng.chance(0.006 + ((npcById(w.cls, ch)?.age ?? 30) - 30).clamp(0, 6) * 0.002);
        if (ch <= 0 || busy.contains(ch)) continue;
        final cur = npcById(w.cls, ch);
        final r = w.ranked[t.tier]!.where((n) => !w.isChamp(n.id)).toList();
        if (r.isEmpty) continue;
        Npc? nw;
        if (upset) {
          nw = r.reduce((a, b) => a.rating >= b.rating ? a : b); // 王者を破るのは、その段でいちばん強い選手
        } else if (cur != null) {
          // 年に1度ほど：ランキング上位5人のうち王者より強い選手が指名挑戦し、勝てば王者が替わる（流れを変えないよう別の乱数で）
          final mr = Rng(((seed * 0x2545F491) ^ (week * 0x9E3779B1) ^ (w.cls * 0x85EBCA6B) ^ (Belt.all.indexOf(t) * 0xC2B2AE35)).toUnsigned(31) | 1)..next();
          if (mr.chance(1 / 52)) {
            final top = ([...r]..sort((a, b) => b.points.compareTo(a.points))).take(5).where((n) => n.rating > cur.rating).toList();
            if (top.isNotEmpty) {
              final c = top.reduce((a, b) => a.rating >= b.rating ? a : b);
              if (mr.chance(1 / (1 + math.exp(-1.1 * (c.rating - cur.rating))))) nw = c;
            }
          }
        }
        {
          if (nw != null) {
            w.champs[t] = nw.id;
            // 王者が替わった：前の王者に負け、新しい王者に勝ちが1つ付く
            final old = npcById(w.cls, ch);
            if (old != null) old.losses++;
            nw.wins++;
            if (fighters.any((f) => f.cls == w.cls)) {
              add(nw.rival >= 0 ? '宿敵${rivals[nw.rival].nameJa}の${nw.fullName}が${weightClasses[w.cls].ja}の${t.ja}王者になった' : '${weightClasses[w.cls].ja}の${t.ja}王者が替わった：${nw.fullName}',
                  nw.rival >= 0 ? '${nw.fullName} of rival ${rivals[nw.rival].name} is the new ${weightClasses[w.cls].en} ${t.en} champion' : 'New ${weightClasses[w.cls].en} ${t.en} champion: ${nw.fullName}',
                  bad: nw.rival >= 0);
            }
          }
        }
      }
    }
    // 指名戦の義務：王者が40週戦わないと剥奪（防衛戦が決まっている王座は、その試合を待つ）
    for (final f in fighters) {
      if (week - f.lastFight < 40 || f.x['rest'] == 1) continue; // 休養王者は剥奪されない
      for (final t in beltsOf(f)) {
        if (fixtures.any((o) => o.fighterId == f.id && o.title == t && o.defense)) continue;
        worldOf(f.cls).vacate(t);
        dropTitleBookings(f, t, 'strip');
        add('${f.shortName}は防衛戦をしなかったため、${t.ja}王座を剥奪された', '${f.shortName} was stripped of the ${t.en} title for not defending', bad: true);
      }
    }
    champBookings(add); // 相手が王者になった試合は、王座戦に替えるか流す
    bookingWeek(add);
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

  void _offer(Fighter f, Npc opp, int rounds, int purse, {Belt? title, bool defense = false, bool mandatory = false, bool mandChal = false, int rankAt = 0, required String fromJa, required String fromEn}) {
    // 敵地：海外の王者への挑戦や、海外の相手は敵地になりやすい（報酬は3割増し）
    final away = (title != null && !defense && title.tier != Tier.japan && rng.chance(0.6)) || (title == null && opp.region != 'jp' && rng.chance(0.3));
    offers.add(Offer(fighterId: f.id, opp: opp, rounds: rounds, purse: away ? (purse * 1.3).round() : purse, week: week + fightLead(title), expires: week + 2, title: title, defense: defense, fromJa: fromJa, fromEn: fromEn, weak: _randWeak())
      ..away = away
      ..mandatory = mandatory
      ..mandChal = mandChal
      ..rankAt = rankAt);
    tagOffer(f, offers.last);
  }

  /// 指名挑戦を断った（期限切れも同じ）：挑戦権は次の選手へ。1位から落ちて上がり直すまで来ない
  void _passChallenge(Offer o) {
    final f = fighter(o.fighterId);
    if (f == null) return;
    f.shotDue = -2;
    note('${f.shortName}は指名挑戦を見送った。挑戦権は次の選手へ移った', '${f.shortName} passed on the mandatory shot. It goes to the next man', bad: true);
  }

  /// 指名試合を断った（期限切れも同じ）。1度目は警告、2度目は剥奪
  void _missMandatory(Offer o) {
    final f = fighter(o.fighterId);
    if (f == null || o.title == null) return;
    f.mandMisses++;
    if (f.mandMisses >= 2) {
      worldOf(f.cls).champs[o.title!] = o.opp.id;
      f.mandMisses = 0;
      dropTitleBookings(f, o.title!, 'strip');
      note('${f.shortName}は指名試合を2度断り、${o.title!.ja}王座を剥奪された', '${f.shortName} ducked the mandatory twice and was stripped of the ${o.title!.en} title', bad: true);
    } else {
      note('${f.shortName}は${o.title!.ja}王座の指名試合を断った。次も断ると剥奪される', '${f.shortName} passed on the ${o.title!.en} mandatory. Another pass and he is stripped', bad: true);
    }
  }

  void acceptOffer(Offer o) {
    if (!offers.contains(o)) return;
    final f = fighter(o.fighterId);
    // 予定がある選手は2つ目の試合を受けない（話は流れる）
    if (fixtures.any((x) => x.fighterId == o.fighterId)) {
      offers.remove(o);
      if (f != null) note('${f.shortName}にはもう決まった試合があるので、${o.opp.fullName}戦の話は受けられない', '${f.shortName} already has a fight booked, so the ${o.opp.fullName} offer is off', bad: true);
      return;
    }
    offers.remove(o);
    offers.removeWhere((x) => x.fighterId == o.fighterId);
    fixtures.add(o);
    onAccept(o);
    // 返事待ちの申し込みは取り下げる（知らせを出す）
    for (final a in matchAsks.where((a) => a.fighterId == o.fighterId).toList()) {
      matchAsks.remove(a);
      if (f != null) note('${f.shortName}の試合が決まったので、${a.opp.fullName}への申し込みは取り下げた', 'With ${f.shortName} now booked, the request to fight ${a.opp.fullName} was withdrawn');
    }
    if (f != null) note('${f.shortName}の試合が決まった：${o.opp.fullName}戦（${o.rounds}回戦）', '${f.shortName} vs ${o.opp.fullName} is booked (${o.rounds} rounds)', good: true);
  }

  void declineOffer(Offer o) {
    if (!offers.remove(o)) return;
    onDecline(o);
    // 指名試合を断ると、1度目は警告、2度目は剥奪。選択防衛は断ってもよい
    if (o.defense && o.mandatory) _missMandatory(o);
    if (o.mandChal) _passChallenge(o);
  }

  /// 自分から申し込める相手（ランキングで上の5人と、上位なら王者。世界王者なら他の団体の王者）
  List<(Npc, Tier, bool)> challengeTargets(Fighter f) {
    final out = <(Npc, Tier, bool)>[];
    final belts = beltsOf(f);
    for (final t in Tier.values) {
      if (t.index < stageOf(f) || belts.any((b) => b.tier.index > t.index)) continue; // 下の段は見ない
      if (f.pts < tierFloor(t) - 1.2 && stageOf(f) != t.index) continue;
      final w = worldOf(f.cls);
      final r = ranking(f.cls, t);
      final mine = r.indexOf(f);
      final above = (mine < 0 ? r : r.sublist(0, mine)).whereType<Npc>().toList();
      // 王者は王座の懸からない試合を申し込まない
      if (belts.isEmpty) {
        for (final n in above.where((n) => oppOk(f, n)).toList().reversed.take(4)) {
          out.add((n, t, false));
        }
      }
      final holdsWorld = t == Tier.world && belts.any((b) => b.world);
      if ((mine >= 0 && mine < 5) || holdsWorld) {
        for (final x in Belt.of(t)) {
          final id = w.champs[x] ?? 0;
          if (id > 0 && !belts.contains(x)) out.add((npcById(f.cls, id)!, t, true));
        }
      }
    }
    return out;
  }

  /// 申し込む。受けるかどうかは相手しだい（強い相手は格下の挑戦を受けやすい、王者は上位の挑戦者だけ）
  bool challenge(Fighter f, Npc opp, Tier t, bool title) {
    if (booked(f) || f.sidelined || !canFight(f)) return false;
    final edge = opp.points - f.pts;
    var p = (0.35 + edge * 0.25).clamp(0.08, 0.85);
    // 王座への挑戦は受けてもらいにくい（世界はなおさら）
    if (title) p = ((rankOf(f, t) ?? 99) <= 3 ? 0.6 : 0.25) * (t == Tier.world ? 0.22 : 1);
    f.lastChallenge = week;
    if (!rng.chance(p)) {
      note('${opp.fullName}の陣営は、${f.shortName}の申し込みを断った', '${opp.fullName}\'s camp turned down ${f.shortName}', bad: true);
      return false;
    }
    final rounds = title ? t.titleRounds : licenseRounds(f);
    final tt = title ? (titleOfNpc(f.cls, opp.id) ?? Belt.of(t).first) : null;
    fixtures.add(Offer(fighterId: f.id, opp: opp, rounds: rounds, purse: tt != null ? pay(f, 0, title: tt) : pay(f, rounds, ranked: true), week: week + fightLead(tt), expires: week, title: tt, challenge: true, fromJa: '自分から申し込んだ', fromEn: 'Your challenge', weak: _randWeak()));
    note('${opp.fullName}が${f.shortName}の申し込みを受けた！', '${opp.fullName} accepted ${f.shortName}\'s challenge!', good: true);
    return true;
  }

  /// 試合を作る（見る・結果だけ）
  /// 試合の怪我：内容に応じて（KO負けはあご・脳しんとう、顔に多くもらうと鼻や眼窩底、強打を打つと拳、深い傷は縫合）
  void _fightInjury(Fighter f, Bout b, int res, BoutResult r) {
    final me = b.c[0], o = b.c[1];
    final ko = res == -1 && (r.method == Method.ko || r.method == Method.tko) && b.towelSide != 0;
    final cands = <(double, String, String, int, int, bool, Part?)>[
      if (ko) (0.15, 'あごの骨折', 'Broken jaw', 8, 14, true, Part.chin),
      if (ko) (0.55, '脳しんとう', 'Concussion', 4, 6, false, Part.eye),
      if (o.power >= 28) (0.05, '眼窩底の骨折', 'Orbital fracture', 10, 16, true, Part.eye),
      if (o.power >= 18) (0.05 + (o.power - 18) * 0.006, '鼻の骨折', 'Broken nose', 4, 6, false, null),
      if (me.power >= 18) (0.03 + f.parts[Part.fist]! / 600, '拳の骨折', 'Broken hand', 6, 10, true, Part.fist),
      if (me.cut >= 2) (0.85, '傷の縫合', 'Stitches', 3, 5, false, Part.brow) else if (me.cut == 1) (0.6, 'カットの傷', 'Cut', 2, 3, false, Part.brow),
    ];
    for (final c in cands) {
      if (rng.chance(c.$1 * (f.has(Trait.durable) ? 0.6 : 1))) {
        injure(f, c.$2, c.$3, rng.range(c.$4, c.$5), severe: c.$6, part: c.$7);
        return;
      }
    }
  }

  /// 勝てる見込み（担当トレーナーの見立て。腕が低いと少しずれる）：力の差・型の相性・減量・怪我から
  double winChance(Fighter f, Npc opp) {
    var d = f.overall - opp.rating + styleEdge(f.style, opp.style) * 0.5 - weightPenalty(f) * 0.03 - (f.injured ? 0.4 : 0);
    final skill = eyeOf(f);
    d += Rng(opp.id * 13 + f.id * 7).gauss() * (12 - skill).clamp(0, 12) * 0.06;
    return 1 / (1 + math.exp(-1.1 * d));
  }

  /// チケットの売り上げ（ジムに入る分）：回戦の大きさ＋人気。王座戦は2倍、敵地は半分
  int ticketSales(Fighter f, Offer o) {
    final base = switch (o.rounds) { <= 4 => 45000, <= 6 => 65000, <= 8 => 90000, _ => 130000 };
    final v = (base + f.fans * 700) * (o.away ? 0.5 : 1) * (o.event == Ev.farewell ? 1.5 + f.fans / 50 : 1) * (1 + o.hype / 200); // 前評判
    return (v / 1000).round() * 1000;
  }

  Bout makeBout(Offer o, {bool coachAbsent = false}) {
    final f = fighter(o.fighterId)!;
    final opp = o.opp.toFighter();
    o.ox['mw'] ??= _missesWeight(f) ? 1 : 0; // 計量の結果は1度だけ決める（画面に入り直しても変わらない）
    final b = Bout(me: f, opp: opp, rounds: o.rounds, rng: Rng(rng.range(1, 1 << 30)), oppWeak: o.weak, weightPenaltyMe: weightPenalty(f) + f.fatigue * 0.12 + (f.injured ? 12 : 0), coachAbsent: coachAbsent, big: o.title != null, careBonus: (bg == Background.exTrainer ? 0.15 : 0) + (trainerOf(f)?.a('care') ?? 0) * 0.008 + staffSkill(Staff.cut) * 0.004 + (staffKnack(Staff.cut, 'cut') ? 0.06 : 0),
        waterCut: f.cutPlan == CutPlan.water && cutKg(f) > 0, missedWeight: o.ox['mw'] == 1, away: o.away,
        eye: eyeOf(f).round() + (bg == Background.exTrainer ? 3 : 0));
    if (o.known) b.found.add(o.weak);
    // 王者の防衛戦：王者の貫禄（防衛を重ねるほど）と、国内なら判定が少し王者寄り
    if (o.defense) {
      b.c[0].poise = math.min(0.04, 0.02 + f.defenses * 0.004);
      b.homeChamp = !o.away;
    }
    if (f.lessonStyle >= 0 && f.lessonStyle == opp.style.index) b.c[0].lesson = 0.025; // 振り返った型の相手
    // 戦う理由の力を出す場面・家族が客席に来る
    final (drive, familyWatch) = reasonDrive(f, o, coachAbsent: coachAbsent);
    final (pkHit, pkSt) = peakEffect(f);
    b.c[0].drive = drive + friendCheer(f) + pkHit;
    b.c[0].st = math.min(100, b.c[0].st + pkSt);
    b.peak = f.peaking ? f.peak.round() : -1;
    b.cornerPenalty = cornerPenalty(f);
    // 海外のスパーリングパートナー：この試合の相手と同じ型で練習した
    if (f.x['fsp'] == opp.style.index) b.c[0].lesson = math.max(b.c[0].lesson, 0.02);
    // 宿敵のジムへの出稽古：こちらの手の内も向こうに伝わった
    if (f.x['rvl'] == 1 && o.opp.rival >= 0) b.c[1].drive += 0.01;
    // スパーで次の相手と同じ型の選手と組んだ
    if (f.x['sps'] == opp.style.index) b.c[0].lesson = math.max(b.c[0].lesson, 0.015);
    b.familyWatch = familyWatch;
    b.reasonIdx = f.hasReason ? f.reason.index : -1;
    b.punditName = punditLabel();
    b.trueReasonIdx = f.trueReason.index;
    // 試合の外：リングの広さ（会場で決まる）・会場の空気・計量の後の戻し・構えの慣れ
    b.ringSize = ringSizeOf(o);
    // 癖・素行・ジャッジ（③B・E・D）
    b.c[0].quirks = f.quirks;
    b.c[1].quirks = rollQuirks(Rng(o.opp.seed ^ 0x51ed27));
    b.c[0].conduct = f.conduct;
    b.c[1].conduct = npcConduct(o.opp.seed);
    b.panel = pickJudges(o.opp.seed + o.week, away: o.away);
    final rr = Rng(o.opp.seed + o.week * 31);
    for (final q in b.c[1].quirks) {
      if (rr.chance(o.studied * 0.35 * (f.has(Trait.studious) ? 1.3 : 1))) b.c[1].seen.add(q); // ビデオ研究で見抜いている
    }
    if (o.title != null) {
      for (final q in b.c[0].quirks) {
        if (rr.chance(0.3)) b.c[0].seen.add(q); // 王座戦の相手陣営はこちらを研究している
      }
    }
    // 相手の配分（型から）
    b.c[1].plan.pacing = switch (opp.style) {
      Style.outBoxer || Style.counter || Style.hitAway => Pacing.late,
      Style.slugger || Style.pressure => Pacing.early,
      _ => Pacing.even,
    };
    // ③A 上位・王者の陣営はこちらの直近の戦い方を研究してくる（人気が高いほど）
    final strongCamp = o.title != null || o.opp.rating >= f.overall;
    // 研究してきたかは1度だけ決める（画面に入り直しても変わらない）
    final lastWays = [for (final w in ((f.x['lw'] as List?) ?? [])) (w as num).toInt()];
    final su = o.ox['su'] as num?;
    if (su == null) {
      o.ox['su'] = strongCamp && rng.chance(0.25 + f.fans / 200) ? 1 : 0;
    }
    if (o.ox['su'] == 1) b.studyUs(lastWays, 1);
    final t = trainerOf(f);
    b.strictCoach = t?.temper == Temper.strict;
    b.coachCare = (t?.a('care') ?? 6).round();
    b.trainerDecides = f.cornerDelegated;
    // ④ 交渉・直前の変更・会見と前評判
    if (o.ox['nj'] == 1) b.neutralJudges = true;
    if (o.ox['sub'] == 1) {
      b.c[1].st = math.max(40, b.c[1].st - 10); // 代役は仕上がり不十分
      b.c[1].seen.clear();
    }
    if (o.ox['om'] == 1) {
      b.c[1].rebound += 2;
      b.c[1].drive += 0.01;
    }
    final up = (o.ox['up'] as num?)?.toInt();
    if (up != null) {
      b.c[0].st = math.min(100, b.c[0].st + 6); // 減量は楽
      b.c[1].rebound += 2.5 * (up - f.cls); // 相手が大きい
    }
    if (o.ox['shf'] == 1) b.c[0].drive -= 0.01; // 日程がずれて仕上げが狂った
    switch (o.ox['pc']) {
      case 1:
        if (f.has(Trait.aggressive) || f.has(Trait.showoff)) b.c[0].drive += 0.015;
        if (f.has(Trait.bigStageNerves)) b.c[0].drive -= 0.015;
        b.c[1].drive += 0.01;
      case 2:
        if (f.has(Trait.calm)) b.c[0].drive += 0.01;
      case 3:
        b.c[0].drive += 0.005;
    }
    if (f.x['rvj'] == 1 && o.opp.rival >= 0) b.c[0].drive += 0.01;
    b.c[0].drive += destinedDrive(f, o); // 宿命のライバル
    if (o.ox['opv'] == 1 && (f.has(Trait.aggressive) || f.hasRing(RingTrait.hotHead))) b.c[0].drive += 0.01;
    if (o.ox['ow'] == 1 && b.c[0].quirks.isNotEmpty) b.c[0].seen.add(b.c[0].quirks.first); // 公開練習で癖を読まれる
    b.hype = o.hype;
    b.seed = o.opp.seed + o.week * 131; // 見立ての揺れを試合ごとに変える
    b.crowd = o.title != null || o.event != 0 || f.fans >= 40 || o.hype >= 50 || o.tv || o.show != 0 ? 2 : f.fans < 10 && !o.away ? 0 : 1; // 前評判・テレビ・興行も満員に
    b.c[0].rebound = math.max(0, cutKg(f)) * 0.8 + staffSkill(Staff.nut) / 50 + (staffKnack(Staff.cut, 'wt') ? 0.8 : 0);
    b.c[1].rebound = 1.5 + (o.opp.seed % 30) / 10;
    if (opp.stance != f.stance && f.stance == Stance.orthodox) b.c[0].spFam = math.min(1.0, ((f.x['spf'] as num?) ?? 0) / 4);
    if (opp.stance != f.stance && opp.stance == Stance.orthodox) b.c[1].spFam = 0.6;
    return b;
  }

  /// リングの広さ：会場ごとに決まり、試合の前に分かる（0 狭い・1 ふつう・2 広い）
  int ringSizeOf(Offer o) {
    final s = shows.where((x) => x.id == o.show).firstOrNull;
    return s != null ? venues[s.venue].ring : (o.opp.seed + o.week * 7) % 3;
  }

  static String ringSizeLabel(int s) => [tr('狭い（詰める側が有利）', 'Small (favours pressure)'), tr('ふつう', 'Standard'), tr('広い（足を使う側が有利）', 'Large (favours movers)')][s];

  /// 試合の結果を反映する
  FightRec applyBout(Offer o, Bout b) {
    fixtures.remove(o);
    final f = fighter(o.fighterId)!;
    final r = b.result!;
    final me = b.c[0];
    if (b.c[1].f.stance == Stance.southpaw && f.stance == Stance.orthodox) f.x['spf'] = ((f.x['spf'] as num?) ?? 0) + 1; // サウスポーに慣れる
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
    f.lessonStyle = -1; // 振り返りはこの試合で使った
    f.lastOppStyle = b.c[1].f.style.index;
    final oppPts = o.opp.pts ?? o.opp.rating;
    noteOpp(f, o.opp); // 1年は同じ相手と組まない
    final ko = r.method == Method.ko || r.method == Method.tko;
    f.streak = res == 1 ? f.streak + 1 : 0;
    if (res == 1) {
      // 1勝で0.32（KOは0.45）、3連勝からは0.05ずつ上乗せ（0.15まで）。ランキングの選手に勝てば、その少し上へ
      final gain = (ko ? 0.45 : 0.32) + (f.streak >= 3 ? math.min(0.15, (f.streak - 2) * 0.05) : 0);
      f.pts = math.max(f.pts + gain, oppPts + (npcById(f.cls, o.opp.id) != null ? 0.15 : gain * 0.6));
      if (o.opp.pts != null || npcById(f.cls, o.opp.id) != null) {
        final n = npcById(f.cls, o.opp.id);
        if (n != null) {
          n.losses++;
          n.pts = n.points - 0.5;
          n.rating -= 0.1;
        }
      }
    } else if (res == -1) {
      f.pts = math.max(0, f.pts - (b.towelSide == 0 ? 0.5 : ko ? 0.7 : 0.6)); // タオルはKO負けより下がりが小さい
      final n = npcById(f.cls, o.opp.id);
      if (n != null) {
        n.wins++;
        n.pts = n.points + 0.15;
      }
    }
    // 王座（懸かっていた王座の持ち主が試合の時点で違えば、王座は動かさない）
    final tw = o.title == null ? null : worldOf(f.cls);
    final holder = tw == null ? 0 : tw.champs[o.title!] ?? 0;
    final titleLive = o.title != null && (o.defense ? holder == -f.id : o.ox['vac'] == 1 ? holder == 0 || holder == o.opp.id : holder == o.opp.id);
    if (o.title != null && titleLive) {
      final w = tw!;
      if (res == 1 && !o.defense) {
        w.champs[o.title!] = -f.id;
        f.belts = {...f.belts, o.title!.key}.toList();
        raiseStage(f, o.title!.tier);
        // 上の段の王座を取ったら、下の段の王座は返上する（防衛しない王座を持ち続けない）
        {
          for (final lb in beltsOf(f).where((b) => b.tier.index < o.title!.tier.index)) {
            w.champs[lb] = 0;
            note('${f.shortName}は${o.title!.ja}王者になったので、${lb.ja}王座を返上した', '${f.shortName} vacates the ${lb.en} title now that he holds the ${o.title!.en} belt');
            fillVacancy(w, lb, not: f);
          }
        }
        f.lastMandatory = week;
        f.mandMisses = 0;
        gym.reputation = math.min(100, gym.reputation + switch (o.title!.tier) { Tier.japan => 10, Tier.asia => 18, Tier.world => 35 });
        final unified = beltsOf(f).where((b) => b.world).length;
        note(unified >= 2 ? '${f.fullName}、統一戦に勝った！世界$unified団体の王者' : '${f.fullName}、${o.title!.ja}王座を獲得！', unified >= 2 ? '${f.fullName} wins the unification! Now holds $unified world titles' : '${f.fullName} wins the ${o.title!.en} title!', good: true);
      } else if (res == -1 && (o.defense || o.title!.world) && o.ox['om'] != 1) {
        // 負けたら懸かっていた王座を失う。世界の統一戦（防衛でも挑戦でも）は、持っている世界王座もすべて懸かる
        final lost = <Belt>{if (o.defense) o.title!, if (o.title!.world) ...beltsOf(f).where((b) => b.world)};
        for (final b in lost) {
          w.champs[b] = o.opp.id;
          if (npcById(f.cls, o.opp.id) == null) w.vacate(b); // 名前のある選手でなければ、ランキングの一番上が王者に
        }
        if (lost.isNotEmpty) note('${f.shortName}は${lost.map((b) => b.ja).join('・')}王座を失った', '${f.shortName} lost the ${lost.map((b) => b.en).join(' & ')} title${lost.length > 1 ? 's' : ''}', bad: true);
      } else if (res == 1 && o.defense) {
        f.defenses++;
        // 評判：指名試合は大きく、選択防衛は相手の順位しだい（下位の相手だと少し）
        gym.reputation = math.min(100, gym.reputation + (o.mandatory ? 4 : o.rankAt <= 6 ? 3 : o.rankAt <= 10 ? 2 : 1));
        if (!o.mandatory && o.rankAt >= 11) f.motivation = (f.motivation - 6).clamp(0, 100);
      }
      if (o.defense && o.mandatory) {
        f.lastMandatory = week;
        f.mandMisses = 0;
      }
    }
    // 人気：勝ち・KO・王座・ダウンを奪う・宿敵で上がり、負けると下がる
    f.fans = (f.fans +
            (res == 1 ? 3 + (ko ? 2 : 0) : res == -1 ? (ko ? -3 : -2) : 0) +
            b.c[1].downs * 1.0 +
            (o.opp.rival >= 0 ? 3 : 0) +
            (res == 1 && o.title != null && !o.defense ? switch (o.title!.tier) { Tier.japan => 15, Tier.asia => 25, Tier.world => 40 } : 0))
        .clamp(0, 100);
    // チケット：選手が売った分がジムに入る（試合の大きさ×人気。自主興行は別に精算）
    if (o.show == 0) {
      final t = ticketSales(f, o);
      gym.money += t;
      lastTickets = t;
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
    final taken = ((100 - me.hp).clamp(0, 100) / 45 + me.downs * 1.2 + me.body / 150) * (b.towelSide == 0 ? 0.7 : 1);
    f.wear = (f.wear + taken).clamp(0, 100);
    f.fatigue = math.min(100, f.fatigue + 35);
    _fightInjury(f, b, res, r);
    // 試合の後の休養：判定なら1週、打たれた分だけ長く、KO負けは4週
    final stopped = res == -1 && (r.method == Method.ko || r.method == Method.tko) && b.towelSide != 0;
    f.restWeeks = b.towelSide == 0 ? 2 : stopped ? 4 : (1 + ((100 - me.hp).clamp(0, 100) / 35).floor() + me.downs).clamp(1, 3);
    f.trust = (f.trust + (res == 1 ? 5 : res == -1 ? -2 : 1)).clamp(0, 100);
    _afterFight(f, o, b, res, r);
    _craftAfter(f, o, b, res, r);
    payCutman();
    matchAfter(f, o, b, res);
    legacyPlusAfter(f, o, b, res, r);
    // 自主興行の当日の熱：KO・接戦・勝ちで上がる
    if (o.show != 0) {
      final h = Map<String, dynamic>.from((x['shh'] as Map?) ?? {});
      final ko = r.method == Method.ko || r.method == Method.tko;
      h['${o.show}'] = ((h['${o.show}'] as num?) ?? 0) + (ko ? 2 : 0) + (res == 1 ? 1 : 0) + (r.method == Method.decision && b.scoreDiff.abs() <= 2 ? 1 : 0);
      x['shh'] = h;
    }
    rookieAfter(f, o, res);
    eventAfter(f, o, res);
    reasonAfterFight(f, o, res);
    goalAfterFight(f, o, res, familyWatch: b.familyWatch);
    bondAfterFight(f, o, res, stopped);
    ringAfterFight(
        f,
        RingSeen(tookPower: b.c[1].power, downs: b.c[0].downs, won: res == 1, ko: r.method == Method.ko || r.method == Method.tko, rounds: b.round, cut: b.c[0].punchCuts + b.c[0].buttCuts, lowHp: b.c[0].minHp < 50, big: o.title != null || o.event != 0, landedMore: b.c[0].landed > b.c[1].landed),
        (ja, en, {bool good = false, bool bad = false}) => note(ja, en, good: good, bad: bad));
    f.x.remove('sps');
    lifeAfterFight(f, o, res, b, r);
    craftAfterFight(f, b, o, res, r);
    farewellAfter(f, o, res);
    f.x.remove('pk');
    f.x.remove('fsp');
    if (o.opp.rival >= 0) f.x.remove('rvl');
    // 担当トレーナーも勝つと腕が上がる
    final coach = trainerOf(f);
    if (coach != null && res == 1 && coach.gainXp(o.title != null ? 1.5 : 0.4, area: 'corner')) note('トレーナー${coach.fullName}のセコンドの腕が上がった', 'Coach ${coach.fullName} got better in the corner', good: true);
    scoutAfterFight(f, res, o.title != null && !o.defense);
    rematchAfter(o, res);
    final wonTitle = res == 1 && o.title != null && !o.defense;
    legacyAfterFight(f, o, res, wonTitle, wonTitle && o.title!.world && beltsOf(f).where((b) => b.world).length >= 2);
    f.potSeen = math.min(1, f.potSeen + 0.12);
    if (res == -1 && f.has(Trait.hatesLosing)) f.boostWeeks = 6;
    // 試合の後の気持ち：勝てば乗る（KO・王座は長く）、負ければ落ち込む（性格で変わる）
    final big = r.method == Method.ko || r.method == Method.tko || (o.title != null && res == 1);
    f.moodWeeks = res == 1
        ? (big ? 6 : 3)
        : res == -1
            ? (f.has(Trait.hatesLosing) ? 0 : (f.has(Trait.moody) ? -7 : -4) - (r.method == Method.ko ? 1 : 0)) // 負けず嫌いは落ち込まず発奮する
            : 0;
    f.lastResult = res;
    f.talked = false;
    f.restChoice = 0;
    f.restWay = RestWay.full;
    f.restPerks = 0;
    final rec = FightRec(week: week, fighterId: f.id, nameJa: '${f.name.familyJa} ${f.name.givenJa}', nameEn: '${f.name.givenEn} ${f.name.familyEn}', oppJa: _npcJa(o.opp), oppEn: _npcEn(o.opp), result: res, method: r.method, round: r.round, title: o.title);
    tallyFight(res, o); // 通算の勝ち・王座獲得は history（300件まで）とは別に数える
    history.add(rec);
    if (history.length > 300) history.removeAt(0);
    final how = '${r.method.ja}${r.method == Method.decision || r.method == Method.draw ? '' : '（${r.round}R）'}';
    final howEn = '${r.method.en}${r.method == Method.decision || r.method == Method.draw ? '' : ' (R${r.round})'}';
    note(res == 1 ? '${f.shortName}が${rec.oppJa}に$howで勝った（ジムに${yen(cut)}）' : res == -1 ? '${f.shortName}は${rec.oppJa}に$howで負けた' : '${f.shortName}と${rec.oppJa}は引き分け',
        res == 1 ? '${f.shortName} beat ${rec.oppEn} by $howEn (+${yen(cut)} to the gym)' : res == -1 ? '${f.shortName} lost to ${rec.oppEn} by $howEn' : '${f.shortName} drew with ${rec.oppEn}',
        good: res == 1, bad: res == -1);
    return rec;
  }

  /// ③の試合の後：戦い方の記録・足と腕・反則の処分・タオルの受け止め方
  void _craftAfter(Fighter f, Offer o, Bout b, int res, BoutResult r) {
    final me = b.c[0];
    final lw = [for (final w in ((f.x['lw'] as List?) ?? [])) (w as num).toInt(), Bout.nearestWay(me.plan).index];
    f.x['lw'] = lw.length > 3 ? lw.sublist(lw.length - 3) : lw;
    if (me.legs > 70 || math.max(me.armL, me.armR) > 70) f.restWeeks += 1; // 重い部位は休養が延びる
    // 反則：分かった素行・コミッションの処分
    if (me.fouls.isNotEmpty) f.x['cdk'] = 1;
    final dqd = r.method == Method.dq && res == -1;
    if (dqd || me.deduct >= 2) {
      final fine = dqd ? 200000 : 80000;
      gym.money -= fine;
      gym.reputation = math.max(0, gym.reputation - (dqd ? 2 : 1));
      f.fans = math.max(0, f.fans - (dqd ? 5 : 2));
      if (dqd) f.restWeeks = math.max(f.restWeeks, 8); // 出場停止
      note(dqd ? '${f.shortName}は反則負け。コミッションは罰金${yen(fine)}と出場停止を決めた' : '${f.shortName}の反則に、コミッションから罰金${yen(fine)}',
          dqd ? '${f.shortName} was disqualified. The commission fined him ${yen(fine)} and suspended him' : 'The commission fined ${f.shortName} ${yen(fine)} for fouling',
          bad: true);
      x['evq'] = [...((x['evq'] as List?) ?? []), {'k': 'foul', 'f': f.id, 'at': week}];
    }
    if (b.c[1].fouls.length >= 2 && f.conduct == 0) {
      f.fans = math.min(100, f.fans + 2);
      note('反則を受けても耐えた${f.shortName}に、拍手が送られた', 'The crowd applauded ${f.shortName} for keeping his cool through the fouls', good: true);
    }
    // タオル：早すぎると信頼が大きく下がる。悔しがる子も、ありがたがる子もいる
    if (b.towelSide == 0) {
      if (me.hp > 45 && me.downs == 0) {
        f.trust = (f.trust - 8).clamp(0, 100);
        note('${f.shortName}「まだやれました」。タオルが早すぎたと思っている', '${f.shortName}: "I could have kept going." He thinks the towel came too soon', bad: true);
      } else if (f.has(Trait.hatesLosing) || f.reason == Reason.prove || f.reason == Reason.father) {
        f.trust = (f.trust - 3).clamp(0, 100);
        note('${f.shortName}は悔しさで顔を上げられない', '${f.shortName} can barely lift his head for the frustration', bad: true);
      } else if (f.trust >= 60 || f.has(Trait.coachable)) {
        f.trust = (f.trust + 3).clamp(0, 100);
        note('${f.shortName}「止めてくれて、ありがとうございました」', '${f.shortName}: "Thank you for stopping it"', good: true);
      }
    }
  }

  /// 試合の後に残るもの：部位の傷み・やる気・性格の変化
  void _afterFight(Fighter f, Offer o, Bout b, int res, BoutResult r) {
    final me = b.c[0];
    final headTaken = (100 - me.hp).clamp(0, 100).toDouble();
    final stopped = res == -1 && (r.method == Method.ko || r.method == Method.tko) && b.towelSide != 0;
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
    final lv = gym.rawLevel(fac);
    if (lv >= facilityCap(fac, gym.premises)) return false;
    final cost = facilityCost(fac, lv);
    if (gym.money < cost) return false;
    gym.money -= cost;
    gym.facilities[fac] = lv + 1;
    note('${fac.ja}を${lv + 1}段目に良くした（${yen(cost)}）', 'Upgraded ${fac.en} to level ${lv + 1} (${yen(cost)})');
    return true;
  }

  /// 雇えるトレーナーの候補（4週ごとに入れ替わる）
  List<Trainer> trainerCandidates() {
    final r = Rng(seed * 7 + week ~/ 4);
    final avoid = usedFamilies, out = <Trainer>[];
    for (var i = 0; i < 3; i++) {
      out.add(Trainer.random(r, 100000 + week ~/ 4 * 10 + i, avoid: avoid, prefer: npcFamilies));
      avoid.addAll([out.last.name.familyJa, out.last.name.familyEn]);
    }
    return out;
  }

  bool hire(Trainer t) {
    if (!canHireCoach || gym.trainers.any((x) => x.id == t.id)) return false;
    gym.trainers.add(Trainer(id: nextId++, name: t.name, age: t.age, focus: t.focus, skill: t.skill, salary: t.salary, spec: t.spec, temper: t.temper, teaches: {...t.teaches}, ab: {...t.ab}));
    note('トレーナー${t.fullName}を雇った（週${yen(t.salary)}）', 'Hired coach ${t.fullName} (${yen(t.salary)}/wk)', good: true);
    return true;
  }

  void fire(Trainer t) {
    if (gym.trainers.length <= 1) return;
    final moved = t.fighters.toList();
    gym.trainers.remove(t);
    for (final id in moved) {
      freeCoach()?.fighters.add(id);
    }
    note('トレーナー${t.fullName}が辞めた', 'Coach ${t.fullName} left');
    // 後継ぎに指名していたら、指名を外す（辞めた人は会長にならない）
    final h = heir;
    if (h != null && h['k'] == 'trainer' && (h['id'] as num).toInt() == t.id) {
      x.remove('heir');
      note('後継ぎに指名していた${t.fullJa}が辞めたので、後継ぎは選び直しになる', '${t.fullEn} was your named successor. You will need to choose again', bad: true);
    }
  }

  /// 担当を決める（1人のトレーナーが見るのは3人まで）。空きがなければ false
  bool assign(Fighter f, Trainer t) {
    if (t.fighters.length >= coachLimit && !t.fighters.contains(f.id)) return false;
    for (final x in gym.trainers) {
      x.fighters.remove(f.id);
    }
    t.fighters.add(f.id);
    return true;
  }

  /// 契約を切る（試合の予定も消える）
  void release(Fighter f) {
    fighters.remove(f);
    gym.dorm.remove(f.id);
    fixtures.removeWhere((o) => o.fighterId == f.id);
    offers.removeWhere((o) => o.fighterId == f.id);
    for (final t in gym.trainers) {
      t.fighters.remove(f.id);
    }
    // 持っている王座はどの階級のものも空ける（上の階級の王座を取って移るかを決める間も）
    for (final w in world.values) {
      for (final t in Belt.all) {
        if (w.champs[t] == -f.id) w.vacate(t);
      }
    }
    decisions = [for (final d in decisions) if (d.fid != f.id) d];
    note('${f.fullName}との契約を切った', 'Released ${f.fullName}');
  }

  /// 引退。殿堂に入れ、望めばトレーナーとして残す
  void retire(Fighter f, {bool asTrainer = false}) {
    if (f.belts.isNotEmpty || f.wins >= 15) {
      era('${f.fullName}が引退し、殿堂に入った（${f.wins}勝${f.losses}敗）', '${f.fullName} retired into the Hall of Fame (${f.wins}-${f.losses})');
      hall.add(HallEntry(nameJa: '${f.name.familyJa} ${f.name.givenJa}', nameEn: '${f.name.givenEn} ${f.name.familyEn}', face: f.face, record: '${f.wins}-${f.losses}-${f.draws} (${f.kos} KO)', belts: f.belts, retiredWeek: week, cls: f.cls, life: [...((f.x['tl'] as List?) ?? [])]));
    }
    if (asTrainer && canHireCoach) {
      double avg(StatGroup g) => Stat.values.where((s) => s.group == g).map((s) => f.stats[s]!).reduce((a, b) => a + b) / Stat.values.where((s) => s.group == g).length;
      final best = StatGroup.values.reduce((a, b) => avg(a) >= avg(b) ? a : b);
      final skill = (6 + f.overall * 0.5 + f.belts.length * 2).round().clamp(5, 18);
      final spec = switch (f.style) {
        Style.outBoxer || Style.counter => Spec.defense,
        Style.slugger || Style.bodyPuncher => Spec.mitt,
        Style.bull || Style.infighter => Spec.body,
        _ => Spec.values[rng.range(0, Spec.values.length - 1)],
      };
      gym.trainers.add(Trainer(id: nextId++, name: f.name, age: f.age, focus: best, skill: skill, salary: 20000 + skill * 2500, spec: spec, temper: Temper.values[rng.range(0, 1)], teaches: {...f.techs}));
    }
    final champ = f.belts.isNotEmpty || f.wins >= 15; // 殿堂に入る条件と同じ
    release(f);
    note('${f.fullName}が引退した${asTrainer ? '。トレーナーとしてジムに残る' : ''}${champ ? '（殿堂入り）' : ''}', '${f.fullName} retired${asTrainer ? ' and joins the coaching staff' : ''}${champ ? ' (Hall of Fame)' : ''}', good: true);
  }

  /// 階級を変える（普段の体重に合う範囲で）
  bool changeClass(Fighter f, int cls) {
    if (cls < 0 || cls >= weightClasses.length || booked(f)) return false;
    final (lo, hi) = classRangeFor(f.walkKg);
    if (cls < lo || cls > hi) return false; // 下は落としきれない・上は体が小さすぎる
    f.cls = cls;
    f.pts = math.max(0, f.pts - 1.0); // 新しい階級では少し下から
    offers.removeWhere((o) => o.fighterId == f.id); // 前の階級の話は流れる
    matchAsks.removeWhere((a) => a.fighterId == f.id);
    for (final w in world.values) {
      for (final t in Belt.all) {
        if (w.champs[t] == -f.id) w.vacate(t);
      }
    }
    note('${f.shortName}は${weightClasses[cls].ja}へ移った', '${f.shortName} moved to ${weightClasses[cls].en}');
    lifeLog(f, '${weightClasses[cls].ja}へ階級を変えた', 'Moved to ${weightClasses[cls].en}');
    return true;
  }

  // ---------- 建物・借金 ----------
  /// 次の建物に移れるか（評判とお金）
  Premises? get nextPremises => gym.premises.index + 1 < Premises.values.length ? Premises.values[gym.premises.index + 1] : null;
  bool canMove() {
    final n = nextPremises;
    return n != null && gym.reputation >= n.rep && gym.money >= n.cost && !gym.crisis;
  }

  bool move() {
    if (!canMove()) return false;
    final n = nextPremises!;
    gym.money -= n.cost;
    gym.premises = n;
    gym.reputation = math.min(100, gym.reputation + 3);
    note('${n.ja}に移った。選手の枠は${n.slots}人に', 'Moved into the ${n.en}. Room for ${n.slots} fighters', good: true);
    era('ジムが${n.ja}に移った', 'The gym moved into the ${n.en}');
    return true;
  }

  /// 借金を返す
  int repay(int amount) {
    final v = math.min(amount, math.min(gym.money, gym.debt));
    if (v <= 0) return 0;
    gym.money -= v;
    gym.debt -= v;
    if (gym.crisis && gym.debt <= gym.debtLimit) gym.crisis = false;
    note('借金を${yen(v)}返した（残り${yen(gym.debt)}）', 'Repaid ${yen(v)} (${yen(gym.debt)} left)');
    return v;
  }

  /// 山場の手：選手を大手に売る（値は強さと王座で決まる）
  int saleValue(Fighter f) => (math.max(1000000, (f.overall - 7) * 1500000 + beltsOf(f).length * 5000000) / 10000).round() * 10000;
  void sellFighter(Fighter f) {
    final v = saleValue(f);
    release(f);
    gym.debt = math.max(0, gym.debt - v);
    if (gym.debt <= gym.debtLimit) gym.crisis = false;
    note('${f.fullName}を${rivals[2].nameJa}に売った（${yen(v)}）。ジムの空気が重い', 'Sold ${f.fullName} to ${rivals[2].name} for ${yen(v)}. The gym is quiet', bad: true);
    for (final x in fighters) {
      x.motivation = math.max(0, x.motivation - 8);
    }
  }

  /// 山場の手：いちばん高い設備を手放す（買った値の半分）
  int facilityValue(Facility fac) {
    final lv = gym.rawLevel(fac);
    return lv == 0 ? 0 : facilityCost(fac, lv - 1) ~/ 2;
  }

  void sellFacility(Facility fac) {
    final v = facilityValue(fac);
    if (v == 0) return;
    gym.facilities[fac] = gym.rawLevel(fac) - 1;
    gym.debt = math.max(0, gym.debt - v);
    if (gym.debt <= gym.debtLimit) gym.crisis = false;
    note('${fac.ja}を手放した（${yen(v)}）', 'Sold off the ${fac.en} (${yen(v)})', bad: true);
  }

  /// これ以上手放せる物がないか（ジムをたたむしかない）
  bool get bankrupt => x['ended'] == 1 || gym.crisis && fighters.isEmpty && Facility.values.every((f) => gym.rawLevel(f) == 0);

  // ---------- 減量の予定 ----------
  /// 試合までの週ごとの目安の体重（普段の体重から計量の体重へ）。進め方で落とし方が違う
  List<(int, double)> cutSchedule(Fighter f, Offer o) {
    final limit = weightClasses[f.cls].limit;
    final total = f.walkKg - limit;
    final n = o.week - week;
    if (total <= 0 || n < 0) return [];
    // (何週前から落とし始めるか, 試合の週の直前に落とす割合)
    final (span, last) = switch (f.cutPlan) { CutPlan.early => (8, 0.0), CutPlan.normal => (5, 0.3), CutPlan.water => (3, 0.6) };
    final s = math.min(span, n);
    final out = <(int, double)>[];
    for (var w = week; w <= o.week; w++) {
      final left = o.week - w; // 試合まであと何週
      final steady = total * (1 - last);
      final done = s == 0 ? steady : steady * ((s - left).clamp(0, s) / s);
      out.add((w, f.walkKg - done - (w == o.week ? total * last : 0)));
    }
    return out;
  }

  /// 減量のペースの一言（1週に何kg・無理がないか）
  String cutPace(Fighter f, Offer o) {
    final limit = weightClasses[f.cls].limit;
    final total = f.walkKg - limit;
    if (total <= 0) return tr('減量はいらない（普段 ${f.walkKg.toStringAsFixed(1)}kg・計量 ${limit.toStringAsFixed(1)}kg）', 'No cut needed (walks ${f.walkKg.toStringAsFixed(1)} kg, limit ${limit.toStringAsFixed(1)} kg)');
    final n = o.week - week;
    final (span, last) = switch (f.cutPlan) { CutPlan.early => (8, 0.0), CutPlan.normal => (5, 0.3), CutPlan.water => (3, 0.6) };
    final s = math.max(1, math.min(span, n));
    final perWeek = total * (1 - last) / s;
    final head = tr('普段 ${f.walkKg.toStringAsFixed(1)}kg → 計量 ${limit.toStringAsFixed(1)}kg（−${total.toStringAsFixed(1)}kg）・あと$n週',
        'Walks ${f.walkKg.toStringAsFixed(1)} kg → weigh-in ${limit.toStringAsFixed(1)} kg (−${total.toStringAsFixed(1)} kg) · $n wk');
    final pace = tr('${f.cutPlan.ja}：${s == n ? '今から' : '$s週前から'}1週に−${perWeek.toStringAsFixed(2)}kg${last > 0 ? '、試合の週に−${(total * last).toStringAsFixed(1)}kg' : ''}',
        '${f.cutPlan.en}: −${perWeek.toStringAsFixed(2)} kg/wk ${s == n ? 'from now' : 'from $s wk out'}${last > 0 ? ', −${(total * last).toStringAsFixed(1)} kg in fight week' : ''}');
    final warn = perWeek > 1.0 || total * last > 3.0 ? tr('。このペースは無理がある（計量に失敗しやすい）', '. That pace is too much (risk of missing weight)') : '';
    return '$head\n$pace$warn';
  }
}

/// Rng を List.shuffle に渡すための包み
class _ShuffleRng implements math.Random {
  _ShuffleRng(this.r);
  final Rng r;
  @override
  int nextInt(int max) => r.range(0, max - 1);
  @override
  double nextDouble() => r.next();
  @override
  bool nextBool() => r.chance(0.5);
}
