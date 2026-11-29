import 'lang.dart';
import 'names.dart';
import 'stats.dart';

/// 設備（0〜3段）。練習の伸び・疲れの抜け・練習生の集まりに効く
enum Facility {
  ring('リング', 'Ring'),
  bags('サンドバッグ', 'Heavy Bags'),
  weights('筋トレ器具', 'Weights'),
  shower('シャワー', 'Showers'),
  sauna('サウナ', 'Sauna');

  const Facility(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

class Trainer {
  Trainer({required this.id, required this.name, required this.age, required this.focus, required this.skill, required this.salary, List<int>? fighters})
      : fighters = fighters ?? [];
  final int id;
  final PersonName name;
  int age;
  final StatGroup focus; // 得意なまとまり
  int skill; // 1〜20
  int salary; // 週の給料（円）
  final List<int> fighters; // 担当する選手の id

  String get fullName => Lang.ja ? '${name.familyJa} ${name.givenJa}' : '${name.givenEn} ${name.familyEn}';

  Map<String, dynamic> toJson() => {'id': id, 'name': name.toJson(), 'age': age, 'focus': focus.index, 'skill': skill, 'salary': salary, 'f': fighters};
  factory Trainer.fromJson(Map<String, dynamic> j) => Trainer(
        id: j['id'] ?? 0,
        name: PersonName.fromJson((j['name'] as Map?)?.cast<String, dynamic>() ?? {}),
        age: j['age'] ?? 50,
        focus: StatGroup.values[(j['focus'] ?? 0).clamp(0, 3)],
        skill: j['skill'] ?? 8,
        salary: j['salary'] ?? 30000,
        fighters: ((j['f'] as List?) ?? []).cast<int>(),
      );
}

class Gym {
  Gym({
    required this.nameJa,
    required this.nameEn,
    required this.money,
    required this.reputation,
    required this.members,
    Map<Facility, int>? facilities,
    List<Trainer>? trainers,
    this.slots = 6,
    Set<int>? dorm,
  })  : dorm = dorm ?? {},
        facilities = facilities ?? {for (final f in Facility.values) f: 0},
        trainers = trainers ?? [];

  String nameJa, nameEn;
  int money; // 円
  double reputation; // 評判 0〜100
  double members; // 練習生（ダイエット・趣味）の人数
  final Map<Facility, int> facilities;
  final List<Trainer> trainers;
  int slots; // 所属選手の枠
  final Set<int> dorm; // 寮に入れている選手（週2万円）
  static const dormPerWeek = 20000;

  String get name => tr(nameJa, nameEn);
  int level(Facility f) => facilities[f] ?? 0;

  /// 練習生の月謝（1人・週あたり）
  static const feePerWeek = 2600;
  static const rentPerWeek = 40000;

  int get feeIncome => (members.round() * feePerWeek);
  int get upkeep => rentPerWeek + facilities.values.fold(0, (a, b) => a + b) * 3000;
  int get wages => trainers.fold(0, (a, t) => a + t.salary) + dorm.length * dormPerWeek;

  /// 練習生が落ち着く人数（評判と設備で増える）
  double get memberTarget => 24 + reputation * 0.55 + level(Facility.shower) * 6 + level(Facility.sauna) * 5 + level(Facility.weights) * 4;

  Map<String, dynamic> toJson() => {
        'nj': nameJa, 'ne': nameEn, 'money': money, 'rep': reputation, 'mem': members, 'slots': slots,
        'fac': {for (final e in facilities.entries) e.key.name: e.value},
        'tr': trainers.map((t) => t.toJson()).toList(),
        'dorm': dorm.toList(),
      };
  factory Gym.fromJson(Map<String, dynamic> j) {
    final fac = (j['fac'] as Map?) ?? {};
    return Gym(
      nameJa: j['nj'] ?? '下町ボクシングジム',
      nameEn: j['ne'] ?? 'Shitamachi Boxing Gym',
      money: j['money'] ?? 0,
      reputation: ((j['rep'] as num?) ?? 5).toDouble(),
      members: ((j['mem'] as num?) ?? 20).toDouble(),
      slots: j['slots'] ?? 6,
      facilities: {for (final f in Facility.values) f: (fac[f.name] as int?) ?? 0},
      trainers: ((j['tr'] as List?) ?? []).map((t) => Trainer.fromJson((t as Map).cast<String, dynamic>())).toList(),
      dorm: ((j['dorm'] as List?) ?? []).cast<int>().toSet(),
    );
  }
}

/// 円の表示（日本語は「12万円」、英語は「¥120,000」）
String yen(int v) {
  if (!Lang.ja) {
    final s = v.abs().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    return '${v < 0 ? '-' : ''}¥$s';
  }
  final a = v.abs(), sign = v < 0 ? '-' : '';
  if (a >= 100000000) return '$sign${(a / 100000000).toStringAsFixed(a % 100000000 == 0 ? 0 : 2)}億円';
  if (a >= 10000) return '$sign${(a / 10000).round()}万円';
  return '$sign$a円';
}
