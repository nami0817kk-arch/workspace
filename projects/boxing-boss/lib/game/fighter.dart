import 'dart:math' as math;

import 'lang.dart';
import 'names.dart';
import 'rng.dart';
import 'stats.dart';

/// 性格。伸び方と、試合中に会長の声を聞くかに効く
enum Trait {
  hatesLosing('負けず嫌い', 'Hates Losing', '負けた後によく伸びる', 'Grows faster after a loss'),
  badCut('減量が苦手', 'Bad Weight Cutter', '減量が当日のスタミナに響きやすい', 'Weight cuts drain more stamina'),
  bigStageNerves('大舞台で固まる', 'Big-Stage Nerves', '大きな試合で力を出しにくい', 'Underperforms in big fights'),
  gymRat('練習の虫', 'Gym Rat', '練習でよく伸びるが疲れやすい', 'Grows faster, tires faster'),
  lazy('怠け癖', 'Lazy', '練習の伸びが鈍い', 'Slower growth in training'),
  moody('気分屋', 'Moody', '週ごとの伸びにむらがある', 'Uneven weekly growth'),
  coachable('素直', 'Coachable', '信頼が早く上がる', 'Builds trust quickly'),
  cocky('自信家', 'Cocky', '信頼が低いと指示を聞かない', 'Ignores orders when trust is low'),
  durable('丈夫', 'Durable', '怪我をしにくい', 'Rarely gets injured');

  const Trait(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 練習の種類（週の献立の1枠）
enum Train {
  mitt('ミット', 'Mitts', 'ミット', 'Mitts', 10, {Stat.jab: 1.0, Stat.cross: 1.0, Stat.hook: 0.8, Stat.upper: 0.7, Stat.speed: 0.8, Stat.read: 0.2}),
  spar('スパーリング', 'Sparring', 'スパー', 'Spar', 16, {Stat.read: 1.0, Stat.slip: 0.8, Stat.guardFace: 0.8, Stat.guardBody: 0.6, Stat.heart: 0.5, Stat.chin: 0.2, Stat.jab: 0.3}),
  road('走り込み', 'Roadwork', '走る', 'Run', 12, {Stat.stamina: 1.2, Stat.foot: 0.9}),
  bag('サンドバッグ', 'Heavy Bag', 'バッグ', 'Bag', 10, {Stat.power: 1.1, Stat.body: 1.0, Stat.hook: 0.5, Stat.stamina: 0.2}),
  rest('休み', 'Rest', '休み', 'Rest', -22, {});

  const Train(this.ja, this.en, this.shortJa, this.shortEn, this.fatigue, this.effects);
  final String ja, en, shortJa, shortEn;
  String get short => tr(shortJa, shortEn);
  final int fatigue;
  final Map<Stat, double> effects;
  String get label => tr(ja, en);
}

/// ライセンス（C級＝4回戦、B級＝6回戦、A級＝8回戦以上）。C級で4勝するとB級、B級で2勝するとA級
enum License {
  c('C級', 'Class C', 4),
  b('B級', 'Class B', 6),
  a('A級', 'Class A', 8);

  const License(this.ja, this.en, this.rounds);
  final String ja, en;
  final int rounds;
  String get label => tr(ja, en);
}

const defaultMenu = [Train.mitt, Train.road, Train.bag, Train.spar, Train.mitt, Train.rest];

class Fighter {
  Fighter({
    required this.id,
    required this.name,
    required this.age,
    required this.walkKg,
    required this.cls,
    required this.stance,
    required this.stats,
    required this.ceil,
    required this.traits,
    required this.faceSeed,
    this.face = -1,
    this.ageWeeks = 0,
    this.trust = 30,
    this.fatigue = 0,
    this.wear = 0,
    this.injuryWeeks = 0,
    this.injuryJa = '',
    this.injuryEn = '',
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.kos = 0,
    this.license = License.c,
    this.winsInLicense = 0,
    this.potSeen = 0,
    this.pts = 0,
    this.lastFight = -99,
    this.lastChallenge = -99,
    this.defenses = 0,
    this.boostWeeks = 0,
    List<int>? belts,
    List<Train>? menu,
    Map<Stat, double>? lastGain,
    List<Stat>? lastUp,
  })  : belts = belts ?? [],
        menu = menu ?? List.of(defaultMenu),
        lastGain = lastGain ?? {},
        lastUp = lastUp ?? [];

  final int id;
  final PersonName name;
  int age, ageWeeks;
  double walkKg; // 普段の体重
  int cls; // 階級（weightClasses の番号）
  final Stance stance;
  final Map<Stat, double> stats; // 今の力（1〜20）
  final Map<Stat, double> ceil; // 伸びしろの天井（見えない）
  final List<Trait> traits;
  final int faceSeed;
  int face; // 顔の絵の番号（faceArts の番号。-1 は絵なし＝仮の顔）
  double trust, fatigue, wear;
  int injuryWeeks;
  String injuryJa, injuryEn;
  int wins, losses, draws, kos;
  License license;
  int winsInLicense;
  double potSeen; // 伸びしろがどれだけ分かっているか（0〜1）
  double pts; // ランキングの点（強さのめやすと同じ目盛り）
  int lastFight, lastChallenge, defenses, boostWeeks;
  List<int> belts; // 取ったことのある王座（Tier の番号）
  final List<Train> menu; // 月〜土の6枠
  Map<Stat, double> lastGain; // 先週の伸び
  List<Stat> lastUp; // 先週、数字が1つ上がった能力（矢印の表示用）

  /// 日曜の休みと夜の眠りで、週の終わりに抜ける疲れ
  static const weeklyRecovery = 28;

  String get fullName => Lang.ja ? '${name.familyJa} ${name.givenJa}' : '${name.givenEn} ${name.familyEn}';
  String get shortName => Lang.ja ? name.familyJa : name.familyEn;
  String get injury => tr(injuryJa, injuryEn);
  bool get injured => injuryWeeks > 0;
  bool has(Trait t) => traits.contains(t);
  String get record => tr('$wins勝$losses敗${draws > 0 ? '$draws分' : ''}（$kos KO）', '$wins-$losses${draws > 0 ? '-$draws' : ''} ($kos KO)');

  int value(Stat s) => stats[s]!.round().clamp(1, 20);

  /// 総合の力（重み付きの平均）
  double get overall {
    const w = {
      Stat.jab: 1.0, Stat.cross: 1.0, Stat.hook: 0.8, Stat.upper: 0.6, Stat.body: 0.7, Stat.power: 1.1, Stat.speed: 1.0,
      Stat.guardFace: 1.0, Stat.guardBody: 0.7, Stat.slip: 0.9, Stat.foot: 0.9, Stat.stamina: 1.0, Stat.chin: 1.0, Stat.read: 1.0, Stat.heart: 0.8,
    };
    var s = 0.0, n = 0.0;
    w.forEach((k, v) { s += stats[k]! * v; n += v; });
    return s / n;
  }

  double get potential => ceil.values.reduce((a, b) => a + b) / ceil.length;

  /// 伸びしろの見え方：「？？？」→ 幅 → ほぼ1つの値
  String get potentialText {
    if (potSeen < 0.15) return '？？？';
    final p = potential, half = ((1 - potSeen) * 6).clamp(0.5, 6.0);
    final lo = (p - half).round().clamp(1, 20), hi = (p + half).round().clamp(1, 20);
    return lo == hi ? '$lo' : '$lo〜$hi';
  }

  /// 戦い方の一言（得意なまとまりから）
  String get styleLine {
    double avg(List<Stat> l) => l.map((s) => stats[s]!).reduce((a, b) => a + b) / l.length;
    final boxer = avg([Stat.jab, Stat.foot, Stat.read]);
    final puncher = avg([Stat.power, Stat.hook, Stat.body]);
    final defensive = avg([Stat.guardFace, Stat.slip, Stat.read]);
    final brawler = avg([Stat.chin, Stat.heart, Stat.stamina]);
    final best = [boxer, puncher, defensive, brawler].reduce(math.max);
    if (best == puncher) return tr('前に出て強打をねじ込む', 'Presses forward with heavy hands');
    if (best == boxer) return tr('ジャブと足で組み立てる', 'Builds behind the jab and feet');
    if (best == defensive) return tr('見切って打ち返すカウンター型', 'Reads and counters');
    return tr('打たれても止まらないファイター', 'Walks through punches');
  }

  /// 年齢による伸び方（若いほど伸び、30を過ぎると落ち始める）
  double get ageGrowth => age <= 21 ? 1.25 : age <= 25 ? 1.0 : age <= 28 ? 0.75 : age <= 31 ? 0.4 : 0.15;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name.toJson(), 'age': age, 'aw': ageWeeks, 'walk': walkKg, 'cls': cls, 'stance': stance.index,
        'stats': {for (final e in stats.entries) e.key.name: e.value},
        'ceil': {for (final e in ceil.entries) e.key.name: e.value},
        'traits': traits.map((t) => t.name).toList(), 'face': faceSeed, 'art': face, 'trust': trust, 'fat': fatigue, 'wear': wear,
        'inj': injuryWeeks, 'injJa': injuryJa, 'injEn': injuryEn, 'w': wins, 'l': losses, 'd': draws, 'ko': kos,
        'lic': license.index, 'wil': winsInLicense, 'pot': potSeen, 'pts': pts, 'lf': lastFight, 'lc': lastChallenge, 'def': defenses, 'bw': boostWeeks, 'belts': belts, 'menu': menu.map((m) => m.name).toList(),
        'gain': {for (final s in Stat.values) if (lastGain[s] != null) s.name: lastGain[s]},
        'up': lastUp.map((s) => s.name).toList(),
      };

  factory Fighter.fromJson(Map<String, dynamic> j) {
    Map<Stat, double> sm(dynamic m, double d) {
      final src = (m as Map?) ?? {};
      return {for (final s in Stat.values) s: ((src[s.name] as num?) ?? d).toDouble()};
    }
    final menuNames = (j['menu'] as List?)?.cast<String>() ?? [];
    final menu = <Train>[
      for (var i = 0; i < 6; i++)
        i < menuNames.length ? Train.values.firstWhere((t) => t.name == menuNames[i], orElse: () => defaultMenu[i]) : defaultMenu[i]
    ];
    final gainSrc = (j['gain'] as Map?) ?? {};
    return Fighter(
      id: j['id'] ?? 0,
      name: PersonName.fromJson((j['name'] as Map?)?.cast<String, dynamic>() ?? {}),
      age: j['age'] ?? 20,
      ageWeeks: j['aw'] ?? 0,
      walkKg: ((j['walk'] as num?) ?? 60).toDouble(),
      cls: j['cls'] ?? 8,
      stance: Stance.values[(j['stance'] ?? 0).clamp(0, 1)],
      stats: sm(j['stats'], 5),
      ceil: sm(j['ceil'], 12),
      traits: ((j['traits'] as List?) ?? []).map((n) => Trait.values.where((t) => t.name == n)).expand((e) => e).toList(),
      faceSeed: j['face'] ?? 0,
      face: j['art'] ?? -1,
      trust: ((j['trust'] as num?) ?? 30).toDouble(),
      fatigue: ((j['fat'] as num?) ?? 0).toDouble(),
      wear: ((j['wear'] as num?) ?? 0).toDouble(),
      injuryWeeks: j['inj'] ?? 0,
      injuryJa: j['injJa'] ?? '',
      injuryEn: j['injEn'] ?? '',
      wins: j['w'] ?? 0,
      losses: j['l'] ?? 0,
      draws: j['d'] ?? 0,
      kos: j['ko'] ?? 0,
      license: License.values[(j['lic'] ?? 0).clamp(0, 2)],
      winsInLicense: j['wil'] ?? 0,
      potSeen: ((j['pot'] as num?) ?? 0).toDouble(),
      pts: ((j['pts'] as num?) ?? 0).toDouble(),
      lastFight: j['lf'] ?? -99,
      lastChallenge: j['lc'] ?? -99,
      defenses: j['def'] ?? 0,
      boostWeeks: j['bw'] ?? 0,
      belts: ((j['belts'] as List?) ?? []).cast<int>(),
      menu: menu,
      lastGain: {for (final s in Stat.values) if (gainSrc[s.name] != null) s: (gainSrc[s.name] as num).toDouble()},
      lastUp: ((j['up'] as List?) ?? []).map((n) => Stat.values.where((s) => s.name == n)).expand((e) => e).toList(),
    );
  }

  /// 新しく作る（入門者・スカウトで見つけた選手）。level は今の力のだいたいの高さ、talent は伸びしろの高さ
  static Fighter create(Rng r, int id, {int? age, double level = 5, double talent = 12}) {
    final a = age ?? r.range(17, 24);
    // 日本の選手は軽い階級が多い（普段の体重 50〜78kg、軽い側に寄せる）
    final walk = 50 + 28 * math.pow(r.next(), 1.7).toDouble();
    final st = <Stat, double>{}, ce = <Stat, double>{};
    // 得意・不得意を少し付ける（全部が同じ高さの選手にしない）
    final strong = <Stat>{r.pick(Stat.values), r.pick(Stat.values)};
    for (final s in Stat.values) {
      final bonus = strong.contains(s) ? 2.5 : 0.0;
      st[s] = (level + r.gauss() * 1.3 + bonus).clamp(1.0, 18.0);
      ce[s] = (talent + r.gauss() * 2.2 + bonus).clamp(st[s]! + 1, 20.0);
    }
    final traits = <Trait>[];
    final n = r.chance(0.35) ? 2 : 1;
    while (traits.length < n) {
      final t = r.pick(Trait.values);
      if (!traits.contains(t) && !(t == Trait.gymRat && traits.contains(Trait.lazy)) && !(t == Trait.lazy && traits.contains(Trait.gymRat))) traits.add(t);
    }
    return Fighter(
      id: id,
      name: PersonName.random(r),
      age: a,
      ageWeeks: r.range(0, 51),
      walkKg: double.parse(walk.toStringAsFixed(1)),
      cls: naturalClassFor(walk),
      stance: r.chance(0.18) ? Stance.southpaw : Stance.orthodox,
      stats: st,
      ceil: ce,
      traits: traits,
      faceSeed: r.range(0, 1 << 20),
      trust: r.between(20, 40),
    );
  }
}
