import 'dart:math' as math;

import 'lang.dart';
import 'names.dart';
import 'rng.dart';
import 'stats.dart';
import 'training.dart';

/// 設備（0〜3段）。練習の伸び・疲れの抜け・練習生の集まりに効く
enum Facility {
  ring('リング', 'Ring'),
  bags('サンドバッグ', 'Heavy Bags'),
  weights('筋トレ器具', 'Weights'),
  shower('シャワー', 'Showers'),
  sauna('サウナ', 'Sauna'),
  // ⑥エで足した設備（保存は名前なので後ろに足す）
  camera('分析用のカメラ', 'Video Analysis'),
  dorm('寮', 'Dormitory'),
  hypoxic('低酸素室', 'Altitude Room'),
  care('ケアルーム', 'Treatment Room'),
  ring2('第2リング', 'Second Ring');

  const Facility(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// トレーナーの得意分野
enum Spec {
  mitt('ミット', 'Mitts', 'ミット打ち・サンドバッグがよく伸びる', 'Better mitt and bag work'),
  defense('守り', 'Defense', 'ディフェンス練習・スパー・マスがよく伸びる', 'Better defense, sparring and mass work'),
  body('体作り', 'Conditioning', 'ロードワーク・筋トレ・腹筋がよく伸びる', 'Better roadwork, strength and core'),
  cut('減量', 'Weight cuts', '減量が楽になり、計量の失敗が減る', 'Easier weight cuts, fewer misses'),
  care('傷の手当て', 'Cutman', '試合の傷を塞ぎやすく、怪我の治りが早い', 'Closes cuts, heals injuries faster');

  const Spec(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// トレーナーの人柄（選手の性格と相性がある）
enum Temper {
  strict('厳しい', 'Strict', '怠け癖の選手を引き締めるが、自信家や気の弱い選手とはぶつかる', 'Straightens out lazy fighters; clashes with cocky or nervous ones'),
  gentle('優しい', 'Gentle', '素直な選手や気の弱い選手が伸びるが、怠け癖は甘やかす', 'Brings on coachable and nervous fighters; lets lazy ones coast');

  const Temper(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

class Trainer {
  Trainer({required this.id, required this.name, required this.age, required this.focus, required this.skill, required this.salary, List<int>? fighters,
      this.spec = Spec.mitt, this.temper = Temper.strict, Set<Tech>? teaches, this.xp = 0, Map<String, double>? ab})
      : fighters = fighters ?? [],
        teaches = teaches ?? {},
        ab = ab ?? deriveAbilities(skill.toDouble(), spec);
  final int id;
  final PersonName name;
  int age;
  final StatGroup focus; // 得意なまとまり
  int skill; // 1〜20
  int salary; // 週の給料（円）
  final List<int> fighters; // 担当する選手の id
  final Spec spec; // 得意分野
  final Temper temper; // 人柄
  final Set<Tech> teaches; // 教えられる技（覚えるのが早い）
  double xp; // 経験（たまると腕が上がる）
  final Map<String, double> ab; // 能力5つ（指導 coach・見る目 eye・ケア care・技術指導 tech・セコンド corner。中身は1〜20、画面では×5）

  /// 能力（中身の1〜20）
  double a(String k) => ab[k] ?? skill.toDouble();

  /// 能力の平均（腕の目安）
  double get avg => ab.values.fold<double>(0, (s, v) => s + v) / ab.length;

  /// 能力の名前
  static const keys = ['coach', 'eye', 'care', 'tech', 'corner'];
  static String keyLabel(String k) => switch (k) {
        'coach' => tr('指導', 'Coaching'),
        'eye' => tr('見る目', 'Eye'),
        'care' => tr('ケア', 'Care'),
        'tech' => tr('技術指導', 'Technique'),
        _ => tr('セコンド', 'Corner'),
      };

  /// 得意分野と腕から能力5つを作る（続きのセーブ・候補）
  static Map<String, double> deriveAbilities(double sk, Spec spec, [Rng? r]) {
    double n() => r == null ? 0 : r.gauss() * 1.5;
    final m = {for (final k in keys) k: (sk + n()).clamp(1.0, 20.0)};
    final fav = switch (spec) {
      Spec.mitt => 'coach',
      Spec.defense => 'corner',
      Spec.body => 'coach',
      Spec.care => 'care',
      Spec.cut => 'eye',
    };
    m[fav] = (m[fav]! + 2).clamp(1.0, 20.0);
    return m;
  }

  String get fullName => Lang.ja ? '${name.familyJa} ${name.givenJa}' : '${name.givenEn} ${name.familyEn}';

  /// 経験を積む。よく使った能力（area）が上がったら true
  bool gainXp(double v, {String area = 'corner'}) {
    xp += v;
    if (xp < 10) return false;
    xp -= 10;
    if (a(area) >= 20) return false;
    ab[area] = math.min(20, a(area) + 1);
    skill = avg.round();
    salary += 2000;
    return true;
  }

  /// 候補を作る（得意・人柄・教えられる技はくじ）
  static Trainer random(Rng r, int id, {int? skill, Set<String> avoid = const {}, Set<String> prefer = const {}}) {
    final sk = skill ?? r.range(6, 16);
    final techs = <Tech>{};
    for (var i = 0, n = r.range(0, 2); i < n; i++) {
      techs.add(r.pick(Tech.values));
    }
    final spec = Spec.values[r.range(0, Spec.values.length - 1)];
    final ab = deriveAbilities(sk.toDouble(), spec, r);
    final total = ab.values.fold<double>(0, (s, v) => s + v);
    return Trainer(id: id, name: PersonName.random(r, avoid: avoid, prefer: prefer), age: r.range(35, 68), focus: StatGroup.values[r.range(0, 3)], skill: sk, salary: (18000 + total / 5 * 3500).round(),
        spec: spec, temper: Temper.values[r.range(0, 1)], teaches: techs, ab: ab);
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name.toJson(), 'age': age, 'focus': focus.index, 'skill': skill, 'salary': salary, 'f': fighters,
        'sp': spec.index, 'tm': temper.index, 'te': teaches.map((t) => t.name).toList(), 'xp': xp, 'ab': ab,
      };
  factory Trainer.fromJson(Map<String, dynamic> j) => Trainer(
        id: j['id'] ?? 0,
        name: PersonName.fromJson((j['name'] as Map?)?.cast<String, dynamic>() ?? {}),
        age: j['age'] ?? 50,
        focus: StatGroup.values[(j['focus'] ?? 0).clamp(0, 3)],
        skill: j['skill'] ?? 8,
        salary: j['salary'] ?? 30000,
        fighters: ((j['f'] as List?) ?? []).cast<int>(),
        spec: Spec.values[((j['sp'] as int?) ?? 0).clamp(0, Spec.values.length - 1)],
        temper: Temper.values[((j['tm'] as int?) ?? 0).clamp(0, 1)],
        teaches: ((j['te'] as List?) ?? []).map((n) => Tech.values.where((t) => t.name == n)).expand((e) => e).toSet(),
        xp: ((j['xp'] as num?) ?? 0).toDouble(),
        ab: (j['ab'] as Map?)?.map((k, v) => MapEntry('$k', (v as num).toDouble())),
      );
}

/// ジムの建物（移転で大きくなる）
enum Premises {
  zakkyo('下町の雑居ビル', 'Backstreet walk-up', 4, 25000, 40, 0, 0, 2, 3),
  ekimae('駅前のビル', 'Station-front building', 8, 150000, 100, 40, 5000000, 3, 5),
  own('自社ビル', 'Your own building', 12, 250000, 200, 70, 150000000, 4, 8); // 自社ビルは家賃の代わりに維持費と税

  const Premises(this.ja, this.en, this.slots, this.rent, this.cap, this.rep, this.cost, this.coaches, this.trainees);
  final String ja, en;
  final int slots, rent, cap, rep, cost, coaches, trainees; // trainees：プロテスト前の子（枠の外） // coaches：雇えるトレーナーの数 // 選手の枠・週の家賃（維持）・練習生の上限・移れる評判・移転の費用
  String get label => tr(ja, en);
}

/// 練習生の層（増え方と月謝が違う）
enum Layer {
  // 月謝（週あたり）：子ども 月8,000円・一般（ダイエット・趣味）月13,000円・プロ志望 月11,000円
  kids('子ども', 'Kids', 1850),
  diet('ダイエット・趣味', 'Fitness', 3000),
  pro('プロ志望', 'Pro hopefuls', 2550);

  const Layer(this.ja, this.en, this.fee);
  final String ja, en;
  final int fee; // 1人・週あたり
  String get label => tr(ja, en);
}

class Gym {
  Gym({
    required this.nameJa,
    required this.nameEn,
    required this.money,
    required this.reputation,
    double members = 20,
    Map<Layer, double>? layers,
    Map<Facility, int>? facilities,
    List<Trainer>? trainers,
    Set<int>? dorm,
    this.premises = Premises.zakkyo,
    this.debt = 0,
    this.crisis = false,
    this.inspect = false,
    Set<Facility>? broken,
    Map<Facility, double>? wear,
    Map<Facility, int>? repairs,
  })  : dorm = dorm ?? {},
        broken = broken ?? {},
        wear = wear ?? {},
        repairs = repairs ?? {},
        layers = layers ?? {Layer.kids: members * 0.3, Layer.diet: members * 0.5, Layer.pro: members * 0.2},
        facilities = {for (final f in Facility.values) f: facilities?[f] ?? 0},
        trainers = trainers ?? [];

  String nameJa, nameEn;
  int money; // 円
  double reputation; // 評判 0〜100
  final Map<Layer, double> layers; // 練習生の層ごとの人数
  final Map<Facility, int> facilities;
  final List<Trainer> trainers;
  final Set<int> dorm; // 寮に入れている選手（週2万円）
  Premises premises; // 建物
  int debt; // 借金
  bool crisis; // 借金が返せない山場
  bool inspect; // 設備の点検の契約
  final Set<Facility> broken; // 壊れている設備（修理まで効きなし）
  final Map<Facility, double> wear; // 設備の傷み（0〜100）
  final Map<Facility, int> repairs; // 修理が終わる週
  static const dormPerWeek = 20000;

  double get members => layers.values.fold(0.0, (a, b) => a + b);
  int get slots => premises.slots; // 所属選手の枠（建物で決まる）
  int get debtLimit => const [10000000, 30000000, 80000000][premises.index];

  /// 練習生の層ごとの落ち着く人数（評判・設備・建物・王者の数で増える。建物の上限まで）
  double layerTarget(Layer l, int champs) {
    final p = premises.index;
    final t = switch (l) {
      Layer.kids => 6 + reputation * 0.12 + p * 8,
      Layer.diet => 10 + reputation * 0.15 + level(Facility.shower) * 5 + level(Facility.sauna) * 5 + level(Facility.weights) * 3 + p * 15,
      Layer.pro => 4 + reputation * 0.25 + champs * 6,
    };
    return t * premises.cap / 100 * (p == 0 ? 1.6 : 1);
  }

  String get name => tr(nameJa, nameEn);
  int level(Facility f) => broken.contains(f) ? 0 : facilities[f] ?? 0; // 壊れていると効きなし
  int rawLevel(Facility f) => facilities[f] ?? 0;

  int get feeIncome => [for (final e in layers.entries) e.value.round() * e.key.fee].fold(0, (a, b) => a + b);
  /// 家賃（維持費）＋設備の維持（1段週6000円）＋指導員・光熱費（練習生1人あたり週700〜1200円。大きいジムほど人手が要る）
  int get upkeep => premises.rent + facilities.entries.fold<int>(0, (a, e) => a + e.value * const [6000, 3000, 5000, 5000, 7000, 6000, 12000, 15000, 10000, 20000][e.key.index]) + (members * const [250, 900, 1500][premises.index]).round();
  int get interest => (debt * 0.002).round(); // 借金の利子（週）
  int get wages => trainers.fold(0, (a, t) => a + t.salary) + dorm.length * dormPerWeek;


  Map<String, dynamic> toJson() => {
        'nj': nameJa, 'ne': nameEn, 'money': money, 'rep': reputation, 'mem': members, 'pr': premises.index, 'debt': debt, if (crisis) 'cr': 1,
        'ly': {for (final e in layers.entries) e.key.name: e.value},
        'fac': {for (final e in facilities.entries) e.key.name: e.value},
        'tr': trainers.map((t) => t.toJson()).toList(),
        'dorm': dorm.toList(),
        if (inspect) 'ins': 1,
        if (broken.isNotEmpty) 'brk': [for (final f in broken) f.name],
        if (wear.isNotEmpty) 'wr': {for (final e in wear.entries) e.key.name: e.value},
        if (repairs.isNotEmpty) 'rp': {for (final e in repairs.entries) e.key.name: e.value},
      };
  factory Gym.fromJson(Map<String, dynamic> j) {
    final fac = (j['fac'] as Map?) ?? {};
    return Gym(
      nameJa: j['nj'] ?? '下町ボクシングジム',
      nameEn: j['ne'] ?? 'Shitamachi Boxing Gym',
      money: j['money'] ?? 0,
      reputation: ((j['rep'] as num?) ?? 5).toDouble(),
      members: ((j['mem'] as num?) ?? 20).toDouble(),
      layers: j['ly'] == null ? null : {for (final l in Layer.values) l: (((j['ly'] as Map)[l.name] as num?) ?? 0).toDouble()},
      premises: Premises.values[((j['pr'] as int?) ?? 0).clamp(0, Premises.values.length - 1)],
      debt: j['debt'] ?? 0,
      crisis: j['cr'] == 1,
      facilities: {for (final f in Facility.values) f: (fac[f.name] as int?) ?? 0},
      trainers: ((j['tr'] as List?) ?? []).map((t) => Trainer.fromJson((t as Map).cast<String, dynamic>())).toList(),
      dorm: ((j['dorm'] as List?) ?? []).cast<int>().toSet(),
      inspect: j['ins'] == 1,
      broken: {for (final n in ((j['brk'] as List?) ?? [])) ...Facility.values.where((f) => f.name == n)},
      wear: {for (final f in Facility.values) if ((j['wr'] as Map?)?[f.name] != null) f: ((j['wr'] as Map)[f.name] as num).toDouble()},
      repairs: {for (final f in Facility.values) if ((j['rp'] as Map?)?[f.name] != null) f: ((j['rp'] as Map)[f.name] as num).toInt()},
    );
  }
}

/// 円の表示（日本語は「12万円」、英語は「￥120,000」。同梱の字体 NotoSansJP に半角の円記号 U+00A5 が無いので全角を使う）
String yen(int v) {
  if (!Lang.ja) {
    final s = v.abs().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    return '${v < 0 ? '-' : ''}￥$s';
  }
  final a = v.abs(), sign = v < 0 ? '-' : '';
  if (a >= 100000000) return '$sign${(a / 100000000).toStringAsFixed(a % 100000000 == 0 ? 0 : 2)}億円';
  if (a >= 10000) return '$sign${(a / 10000).round()}万円';
  return '$sign$a円';
}
