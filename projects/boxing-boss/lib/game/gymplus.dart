import 'dart:math' as math;

import 'career.dart';
import 'names.dart';
import 'rng.dart';
import 'scout.dart';
import 'fighter.dart';
import 'game.dart';
import 'naming.dart';
import 'gym.dart';
import 'lang.dart';
import 'matchmaking.dart';
import 'persona.dart';
import 'rookie.dart';
import 'spirit.dart';

/// ⑥ア ジムの方針
enum Policy {
  develop('育成', 'Development', '若い子がよく伸び、高校生の入門希望が増え、大学の大会を見に行く費用が安い。即戦力には好かれにくい', 'Young fighters grow faster, more high-school walk-ins, cheaper trips to the national amateurs. Elite amateurs are less keen'),
  elite('精鋭', 'Elite', 'プロの枠が1つ減る代わりにトレーナーの効きが上がり、世界戦の話が増える。練習生は集まりにくい', 'One fewer pro slot, but coaching works better and world title offers come more often. Fewer members'),
  promo('興行', 'Promotion', '自主興行・テレビ・人気が伸び、プロモーターと付き合いやすい。練習の伸びは少し落ちる', 'Shows, TV and popularity grow; promoters warm to you. Training gains dip slightly');

  const Policy(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 設備の段の上限（全体と、建物ごと）
int facilityMax(Facility f) => switch (f) {
      Facility.ring || Facility.bags || Facility.weights => 5,
      Facility.shower || Facility.sauna || Facility.camera || Facility.dorm || Facility.care => 4,
      Facility.hypoxic => 3,
      Facility.ring2 => 2,
    };

/// その建物で置ける段（大きな設備は建物で制限）
int facilityCap(Facility f, Premises p) {
  if ((f == Facility.dorm || f == Facility.hypoxic || f == Facility.care) && p == Premises.zakkyo) return 0;
  if (f == Facility.ring2 && p != Premises.own) return 0;
  return math.min(facilityMax(f), p.index + 3);
}

/// ⑥オ スタッフ
enum Staff {
  mgr('マネージャー', 'Manager', '交渉が通りやすく、プロモーターとの付き合いと約束を守りやすい', 'Better negotiations, promoter ties and kept promises', 30000, 60000),
  nut('栄養士', 'Nutritionist', '減量・仕上がり・体重の戻しが良くなる', 'Better weight cuts, peaking and rehydration', 20000, 40000),
  cut('カットマン', 'Cutman', '試合の傷と腫れの手当てがうまい（試合ごとに払う）', 'Closes cuts and swelling in fights (paid per fight)', 20000, 100000),
  pr('広報', 'Publicist', '人気・前評判が伸び、悪い噂を小さくする', 'Grows popularity and buzz; limits bad press', 20000, 50000);

  const Staff(this.ja, this.en, this.descJa, this.descEn, this.payMin, this.payMax);
  final String ja, en, descJa, descEn;
  final int payMin, payMax;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
  bool allowed(Premises p) => p != Premises.zakkyo || this == mgr || this == nut;
}

extension GymPlus on Game {
  // ---------- ⑥ア 方針 ----------
  Policy? get policy => x['pol'] == null ? null : Policy.values[(x['pol'] as num).toInt()];

  /// 方針の効き（経歴の相性で1.2倍・家業は少しずつ。変えてから半年は半分）
  double policyK(Policy p) {
    if (policy != p) return 0;
    final fit = switch (bg) { Background.exTrainer => Policy.develop, Background.exChallenger => Policy.elite, Background.salesman => Policy.promo, _ => null };
    var k = fit == p ? 1.2 : bg == Background.family ? 1.1 : 1.0;
    final t = (x['polT'] as num?)?.toInt();
    if (t != null && week - t < 26) k *= 0.5;
    return k;
  }

  bool get canSetPolicy => policy == null || yearWeek == MatchMaking.planJanuary;

  void setPolicy(Policy p) {
    if (!canSetPolicy || policy == p) return;
    final first = policy == null;
    x['pol'] = p.index;
    if (!first) x['polT'] = week;
    note('ジムの方針を「${p.ja}」にした${first ? '' : '（半年は前の評判が残る）'}', 'The gym\'s policy is now ${p.en}${first ? '' : ' (the old reputation lingers for six months)'}', good: true);
  }

  /// 方針による練習の伸び
  double policyGrowth(Fighter f) => 1 + (f.age <= 21 ? 0.06 * policyK(Policy.develop) : 0) - 0.03 * policyK(Policy.promo);

  // ---------- ⑥エ 設備 ----------
  int facilityUpgradeCost(Facility f) {
    final lv = gym.facilities[f] ?? 0;
    return lv >= facilityMax(f) ? 0 : facilityCost(f, lv);
  }

  bool get inspecting => gym.inspect;
  void setInspect(bool on) => gym.inspect = on;
  static const inspectFee = 8000; // 週（月3万円ほど）

  /// 毎週：設備が傷み、ときどき壊れる（使う量・古さ・段で。点検の契約で半分）
  void facilityWeek(void Function(String, String, {bool good, bool bad}) add) {
    if (gym.inspect) gym.money -= inspectFee;
    // 修理が終わる
    for (final e in [...gym.repairs.entries]) {
      if (e.value <= week) {
        gym.repairs.remove(e.key);
        gym.broken.remove(e.key);
        gym.wear[e.key] = 10;
        add('${e.key.ja}の修理が終わった', 'The ${e.key.en} is fixed', good: true);
      }
    }
    for (final f in Facility.values) {
      final lv = gym.facilities[f] ?? 0;
      if (lv == 0 || gym.broken.contains(f)) continue;
      final use = 0.25 + fighters.length * 0.04 + gym.members / 400;
      gym.wear[f] = math.min(100, (gym.wear[f] ?? 0) + use * (0.8 + lv * 0.1));
      final w = gym.wear[f]!;
      final p = math.max(0.0, (w - 45) / 2500) * (gym.inspect ? 0.5 : 1);
      if (rng.chance(p)) {
        gym.broken.add(f);
        decisions = [...decisions, Decision('fix', -1, week, {'f': f.index})];
        add('${f.ja}が壊れた。修理するまで効きがない', 'The ${f.en} broke. No benefit until it is fixed', bad: true);
      }
    }
    // ケアルーム：怪我の治り・部位・張り
    final care = gym.level(Facility.care);
    if (care > 0) {
      for (final f in fighters) {
        if (f.injured && rng.chance(care * 0.08)) f.injuryWeeks = math.max(0, f.injuryWeeks - 1);
        for (final p in f.parts.keys.toList()) {
          f.parts[p] = math.max(0, f.parts[p]! - care * 0.04);
        }
        if (f.strained && rng.chance(care * 0.1)) f.strainWeeks = 0;
      }
    }
  }

  int repairCost(Facility f) => (facilityCost(f, math.max(0, (gym.facilities[f] ?? 1) - 1)) * 0.25).round();
  int renewCost(Facility f) => facilityCost(f, math.max(0, (gym.facilities[f] ?? 1) - 1));

  /// 壊れた設備：0 修理（2〜3割・1〜2週）・1 新しくする（満額・傷みゼロ）・2 我慢する。
  /// 決まったら true（お金が足りないときは false で、壊れたまま）
  bool fixFacility(Facility f, int choice) {
    if (gym.broken.contains(f) && choice != 2) {
      final c = choice == 0 ? repairCost(f) : renewCost(f);
      if (gym.money < c) return false;
    }
    // 決まった：この設備のカードを片付ける
    decisions = [for (final d in decisions) if (!(d.kind == 'fix' && (d.data['f'] as num).toInt() == f.index)) d];
    if (!gym.broken.contains(f)) return true;
    if (choice == 0) {
      final c = repairCost(f);
      if (gym.money < c) return false;
      gym.money -= c;
      gym.repairs[f] = week + rng.range(1, 2);
      note('${f.ja}の修理を頼んだ（${yen(c)}）', 'Repair booked for the ${f.en} (${yen(c)})');
    } else if (choice == 1) {
      final c = renewCost(f);
      if (gym.money < c) return false;
      gym.money -= c;
      gym.broken.remove(f);
      gym.wear[f] = 0;
      note('${f.ja}を新しくした（${yen(c)}）', 'Replaced the ${f.en} (${yen(c)})', good: true);
    }
    return true;
  }

  // ---------- ⑥イ 練習生の中から育つ ----------
  void traineeWeek(void Function(String, String, {bool good, bool bad}) add) {
    if (prospects.length >= 3) return;
    final pro = gym.layers[Layer.pro] ?? 0;
    final dev = policyK(Policy.develop);
    // プロ志望の練習生から「プロテストを受けたい」子（ほとんど★1〜2、まれに★3以上）
    if (rng.chance(pro / 2200 * (1 + dev * 0.5))) {
      final star = rng.chance(0.06 + dev * 0.04) ? 3 : rng.chance(0.4) ? 2 : 1;
      final p = Fighter.create(rng, nextId++, age: rng.range(17, 24), level: 2.5 + rng.next() * 2.5, talent: starTalent(star, rng) + dev * 0.3, avoid: usedFamilies, prefer: npcFamilies, recruit: true);
      if (rng.chance(0.1)) p.x['blm'] = rng.between(1.8, 3.0); // 化ける子も
      assignFace(p);
      prospects.add(Prospect(p, week + 3, '練習生の中から（プロ志望のクラス）', 'From your own members (pro-hopefuls class)'));
      add('練習生の${p.fullName}が「プロテストを受けたい」と言ってきた', 'Member ${p.fullName} wants to take the pro test', good: true);
    }
    // 子どもクラスの子が高校生になって「プロを目指したい」（信頼とやる気が高い）
    final kids = gym.layers[Layer.kids] ?? 0;
    if (rng.chance(kids / 3500 * (1 + dev * 0.5))) {
      final p = Fighter.create(rng, nextId++, age: rng.range(15, 16), level: 2.5 + rng.next() * 2, talent: 9 + rng.next() * 6 + dev * 0.4, avoid: usedFamilies, prefer: npcFamilies, recruit: true);
      p.trust = math.min(100, p.trust + 25);
      p.motivation = math.min(100, p.motivation + 15);
      p.reason = Reason.home;
      assignFace(p);
      prospects.add(Prospect(p, week + 4, '子どもクラスから育った子', 'Grew up in your kids\' class'));
      add('子どもクラスから通っていた${p.fullName}が、高校生になって「プロを目指したい」と言ってきた', '${p.fullName}, who started in your kids\' class, now wants to turn pro', good: true);
    }
  }

  /// ジムの画面の「目を引く子」：練習生の中で目立つ子（毎年入れ替わる）
  List<String> notableMembers() {
    final r = rngFor(week ~/ 52);
    final n = math.min(3, ((gym.layers[Layer.pro] ?? 0) / 8).floor() + 1);
    // 日本語と英語で同じ子にする（くじは1人に1回）
    final picks = [for (var i = 0; i < n; i++) r.range(0, 4)];
    return [
      for (final k in picks)
        tr(['足が速い高校生', '中学で喧嘩に負けなしの子', '子どもクラスの最年長', 'ダイエットで来た元野球部', 'アマの大会に出たい大学生'][k],
            ['A quick-footed high-schooler', 'A kid who never lost a schoolyard fight', 'The oldest in the kids\' class', 'An ex-baseball player who came to lose weight', 'A college kid itching for amateur bouts'][k]),
    ];
  }

  // ---------- ⑥オ スタッフ ----------
  Map<String, dynamic> get staff => Map<String, dynamic>.from((x['stf'] as Map?) ?? {});
  Map<String, dynamic>? staffOf(Staff s) => staff[s.name] == null ? null : Map<String, dynamic>.from(staff[s.name] as Map);
  int staffSkill(Staff s) => ((staffOf(s)?['s'] as num?) ?? 0).toInt();

  /// 元選手のスタッフの得意（title 王座戦の交渉・young 若手の気持ち・cut 止血・wt 計量後の戻し）
  bool staffKnack(Staff s, String tg) => staffOf(s)?['tg'] == tg;

  List<Map<String, dynamic>> get staffCandidates {
    if (((x['stcW'] as num?) ?? -99).toInt() + 4 <= week) {
      final r = rngFor(week + 977);
      x['stcW'] = week;
      x['stc'] = [
        for (final s in Staff.values)
          if (s.allowed(gym.premises))
            () {
              final sk = r.range(15, 90);
              final n = PersonName.random(r, avoid: usedFamilies); // 選手・トレーナーと苗字が重ならないように
              return {'k': s.name, 'n': '${n.familyJa} ${n.givenJa}', 'ne': '${n.givenEn} ${n.familyEn}', 's': sk, 'w': ((s.payMin + (s.payMax - s.payMin) * sk / 100) / 1000).round() * 1000, 'a': r.range(28, 58)};
            }(),
      ];
    }
    return [for (final m in ((x['stc'] as List?) ?? [])) Map<String, dynamic>.from(m as Map)];
  }

  bool hireStaff(Map<String, dynamic> c) {
    final s = Staff.values.byName('${c['k']}');
    if (!s.allowed(gym.premises)) return false;
    final st = staff..[s.name] = c;
    x['stf'] = st;
    x['stc'] = [for (final m in staffCandidates) if (m['k'] != c['k']) m];
    note('${s.ja}に${c['n']}を雇った', 'Hired ${c['ne']} as ${s.en.toLowerCase()}', good: true);
    return true;
  }

  void fireStaff(Staff s) {
    final st = staff..remove(s.name);
    x['stf'] = st;
    // 後継ぎに指名していたマネージャーなら、指名を外す
    final h = x['heir'] as Map?;
    if (s == Staff.mgr && h != null && h['k'] == 'staff') x.remove('heir');
  }

  /// 週の給料（カットマンは試合ごと）
  int get staffWages => [for (final s in [Staff.mgr, Staff.nut, Staff.pr]) ((staffOf(s)?['w'] as num?) ?? 0).toInt()].fold(0, (a, b) => a + b);

  void staffWeek() {
    gym.money -= staffWages;
    final m = staffSkill(Staff.mgr);
    if (m > 0 && rng.chance(m / 400)) {
      final p = Promoter.values[rng.range(0, Promoter.values.length - 2)];
      proAdd(p, 1); // 付き合いを保つ
    }
    if (staffKnack(Staff.mgr, 'young')) {
      for (final f in fighters.where((f) => f.age <= 22)) {
        f.motivation = (f.motivation + 0.3).clamp(0, 100);
      }
    }
  }

  /// 試合ごとのカットマンの支払い
  void payCutman() {
    final c = staffOf(Staff.cut);
    if (c != null) gym.money -= ((c['w'] as num?) ?? 0).toInt();
  }

  /// 表示や候補のための別の乱数（ゲームの乱数を進めない）
  Rng rngFor(int s) => Rng(((s * 2654435761) ^ (seed * 40503)).toUnsigned(31) | 1);
}
