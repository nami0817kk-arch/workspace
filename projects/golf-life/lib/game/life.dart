import 'dart:math';

import '../text.dart';

/// 1年ぶんの表。[holes] は assets/golf/phys.js の HOLES の番号（0〜2が町、3〜5が海、6〜8が山）。
/// [pow] は、その年の体で飛ぶ割合。[sd] は相手の間合いのばらつき（ミリ秒。小さいほど上手い）。
/// 難しさは tool/golf/measure.js で測る。この行の書き方を変えるときは、measure.js の読み方も直す。
class Year {
  const Year({required this.holes, required this.pow, required this.foe, required this.sd, required this.foePow, required this.art, required this.after, required this.sky, this.field, this.known = const [], required this.age});
  final List<int> holes;
  final double pow, foePow;
  final int foe, sd, age;

  /// 空もよう。名前は assets/golf/phys.js の WEATHER、文は text.dart の skyTexts。
  final String sky;

  /// ほかの選手6人のうち、いちばん上手い人の、1ホールの平均（パーとの差）。最初の年は父と2人だけなので無し。
  final double? field;

  /// その中にいる、知っている人（[foeNames] の番号）。先に並べた人ほど上手い。
  final List<int> known;

  /// 場面の絵と、大会のあとの絵（勝ち・負け）。
  final String art;
  final (String, String) after;
}

const years = [
  Year(holes: [0, 1, 2], pow: .92, foe: 0, sd: 85, foePow: .93, art: 'spring', after: ('home', 'home'), sky: 'noon', age: 16),
  Year(holes: [9, 10, 11], pow: .665, foe: 1, sd: 145, foePow: .7, art: 'campus', after: ('win', 'walk'), sky: 'dusk', field: 0.7, known: [2], age: 11),
  Year(holes: [12, 13, 14], pow: .73, foe: 2, sd: 98, foePow: .78, art: 'woods', after: ('win', 'night'), sky: 'dawn', field: 0.25, known: [1], age: 12),
  Year(holes: [3, 4, 5], pow: .81, foe: 3, sd: 104, foePow: .92, art: 'school', after: ('win', 'bench'), sky: 'noon', field: 0.3, known: [1, 2], age: 13),
  Year(holes: [15, 16, 17], pow: .86, foe: 2, sd: 82, foePow: .93, art: 'dawn', after: ('win', 'night'), sky: 'wind', field: 0.1, known: [1, 3], age: 14),
  Year(holes: [6, 7, 8], pow: .9, foe: 4, sd: 80, foePow: 1.0, art: 'autumn', after: ('win', 'walk'), sky: 'dusk', field: 0.1, known: [1, 2], age: 15),
  Year(holes: [12, 13, 14], pow: .93, foe: 2, sd: 54, foePow: 1.0, art: 'woods', after: ('win', 'night'), sky: 'rain', field: -0.8, age: 16),
  Year(holes: [21, 22, 23], pow: .95, foe: 4, sd: 58, foePow: 1.05, art: 'sea', after: ('win', 'walk'), sky: 'noon', field: -0.5, known: [2], age: 17),
  Year(holes: [18, 19, 20], pow: .975, foe: 2, sd: 58, foePow: 1.1, art: 'summer', after: ('win', 'night'), sky: 'dusk', field: -0.25, known: [4], age: 18),
  Year(holes: [6, 7, 8], pow: 1.0, foe: 3, sd: 48, foePow: 1.15, art: 'test', after: ('pass', 'pass'), sky: 'rain', field: -0.7, age: 19),
  Year(holes: [9, 10, 11], pow: 1.02, foe: 2, sd: 48, foePow: 1.06, art: 'caddie', after: ('win', 'walk'), sky: 'dawn', field: -1.1, known: [3], age: 23),
  Year(holes: [3, 4, 5], pow: 1.03, foe: 4, sd: 42, foePow: 1.17, art: 'house', after: ('win', 'bench'), sky: 'dusk', field: -0.75, known: [2], age: 30),
  Year(holes: [15, 16, 17], pow: 1.02, foe: 2, sd: 44, foePow: 1.1, art: 'links', after: ('win', 'walk'), sky: 'wind', field: -0.7, age: 38),
  Year(holes: [24, 25, 26], pow: .95, foe: 2, sd: 42, foePow: 1.09, art: 'family', after: ('farewell', 'farewell'), sky: 'snow', field: -0.7, age: 45),
];

/// 人生で通る年（[years] の番号）。9 からがプロ。1〜5 は、10歳から始まっていた 0.29 までの大会で、もう通らない。前に取ったカップと戦績のために、表と名前だけ残してある。
const route = [0, 6, 7, 8, 9, 10, 11, 12, 13];

/// 相手の立体の姿と、顔の絵。服と髪の色は顔の絵に合わせる。体は `assets/golf/man_<body>.js`（女子の人生では、同い年の3人に _f を付ける）。
const _looks = [
  (body: 'chichi', shirt: '#eceae2', hat: '#8d8f90', hair: '#4a4543'),
  (body: 'shota', shirt: '#f0b23c', hat: '#e5402f', hair: '#3a2f2b'),
  (body: 'himuro', shirt: '#b5323c', hat: '#ffffff', hair: '#2f3850'),
  (body: 'kurose', shirt: '#2f4a78', hat: '#2b2f3a', hair: '#2b2624'),
  (body: 'amano', shirt: '#e8b83a', hat: '#ffffff', hair: '#a8743e'),
];
const foeArts = ['father', 'boy', 'rival', 'kurose', 'amano'];
const rivalFoe = 2;

/// 風と足元の傾きは、高校の最後の年まで強くなり、そのあとは同じ。tool/golf/ の道具も同じ式。
const _hardest = 8;

/// 髪に白いものが混じる年。
const _grey = 13;

/// その年の、相手のほかの選手の名前。上手い順。
List<String> rivalsOf(int year) {
  if (years[year].field == null) return const [];
  final known = [for (final k in years[year].known) foeNames[k]];
  return [...known, for (var i = 0; i < 6 - known.length; i++) rivalNames[(year * 3 + i) % rivalNames.length]];
}

/// 伸ばせる力。値は [Life.grown] の番号。
enum Power { pow, tight, spin }

/// 力が [Life.unit] だけ伸びるごとの効き目。飛ぶ割合・輪の合う間・パットの道筋が見える割合・球の回転・芝や砂に負けない割合。tool/golf/ の道具もここを読む。
const growth = [.04, .09, .07, .15, .1];

/// [Life.heat] 1つごとに、相手の間合いのばらつきが縮む割合と、ほかの選手が良くなる打数（1ホール）。左が優勝の続いたとき、右が逃し続けたとき。tool/golf/measure.js もここを読む。
const sdHeat = [.07, .2], fieldHeat = [.06, .18];

/// 相手の必殺技（[Power] の番号）。最後のホールで1度だけ使う。
const _foeUlts = [null, null, 1, 0, 2];

/// 大会1つで、ふつうに出る回数（遠くへ飛ばして道に残した・会心・旗のそばに寄せた）。tool/golf/measure.js が出す。
const _usual = [1.2, 3.7, 1.7];

/// 伸びやすさ（◎○△）ごとの、大会のあとの伸び。高校のあいだと、そのあと。tool/golf/measure.js もここを読む。
const gains = [[8, 6, 5], [2, 1, 1]];

/// 生まれつきの特性。名前と説明は text.dart の traitTexts。[lean] があれば、その力がはじめから伸びやすい。
class Trait {
  const Trait(this.id, {this.lean, this.mods = const [{}, {}, {}], this.touch = 0});
  final String id;
  final Power? lean;

  /// 木・鉄・パターごとの、クラブに足す効き目。
  final List<Map<String, double>> mods;

  /// 芝や砂に負けない割合に足す分。
  final double touch;
  String get name => traitTexts[id]!.$1;
  String get note => traitTexts[id]!.$2;
}

const traits = [
  Trait('spring', lean: Power.pow),
  Trait('clock', lean: Power.tight),
  Trait('wrist', lean: Power.spin),
  Trait('wind', mods: [{'wind': .6}, {'wind': .6}, {}]),
  Trait('mud', touch: .2),
  Trait('calm', mods: [{}, {}, {'tight': 1.2}]),
  Trait('stage'), // 必殺技が1つたまって始まる
  Trait('grudge'), // 優勝を逃すと、余分に伸びる
  Trait('late'), // 高校では伸びが小さく、プロになってから大きい
];

/// クラブ。名前と説明は text.dart の gearTexts、[mods] は立体の試合に渡す効き目。
class Gear {
  const Gear(this.id, this.slot, this.mods);
  final String id;

  /// 0 木、1 鉄、2 パター。
  final int slot;
  final Map<String, Object> mods;
  String get name => gearTexts[id]!.$1;
  String get note => gearTexts[id]!.$2;
}

const gears = [
  Gear('d0', 0, {}),
  Gear('d1', 0, {'d': 1.1, 'tight': .72}),
  Gear('d2', 0, {'d': .96, 'tight': 1.4}),
  Gear('d3', 0, {'d': 1.03, 'wind': .2}),
  Gear('i0', 1, {}),
  Gear('i1', 1, {'d': .96, 'back': .5}),
  Gear('i2', 1, {'tough': .8}),
  Gear('i3', 1, {'side': 2.2}),
  Gear('p0', 2, {}),
  Gear('p1', 2, {'tight': 1.7}),
  Gear('p2', 2, {'line': true}),
];
Gear gearOf(String id) => gears.firstWhere((g) => g.id == id);

/// 1年の中の、どこにいるか。
/// between は前の大会との間の場面、daily はその間の日々の出来事。年のはじめに出る。
enum Step { between, daily, scene, home, result, gift, grow, end }

/// 16歳から引退まで。画面を持たない。
class Life {
  Life({required this.family, required this.given, required this.female, this.trait, Random? random}) : _random = random ?? Random() {
    if (trait?.lean case final p?) grown[p.index] = born;
  }

  final String family, given;
  final bool female;
  final Random _random;
  /// 何代目か。2代目からは、最初の相手が親になる。
  int gen = 1;

  /// 生まれつきの特性。
  Trait? trait;

  /// 日々の出来事で選んだ力（[Power] の番号）。古い順。新しい [_recent] 個だけが、伸びやすさに効く。
  List<int> days = [];
  static const _recent = 9;

  /// この年に出る日々の出来事（text.dart の dailies の番号）と、いま何番目か。[told] は、選んだ答え。まだなら null。
  List<int> asks = [];
  int asked = 0;
  int? told;

  /// この人生でもう出た出来事。
  List<int> seen = [];

  /// 伸びやすさ。0 が ◎、1 が ○、2 が △。
  int easeOf(Power p) {
    final near = days.skip(max(0, days.length - _recent)).toList();
    int of(Power q) => 1 + near.where((d) => d == q.index).length + (trait?.lean == q ? 1 : 0);
    final share = of(p) / Power.values.fold(0, (a, q) => a + of(q));
    return share >= .42 ? 0 : share >= .24 ? 1 : 2;
  }

  /// 選手の型になる力。どれも ◎ でなければ null。
  Power? get style => Power.values.where((p) => easeOf(p) == 0).firstOrNull;

  /// 前の代の人たち。古い順に、名前・優勝した数・出た大会の数・氷室との勝ちと負け。
  final elders = <({String name, int wins, int cups, int won, int lost})>[];

  /// 自分の代を、[elders] と同じ形で。
  ({String name, int wins, int cups, int won, int lost}) get story {
    final (won, lost) = duel(rivalFoe);
    return (name: name, wins: results.where(wonOf).length, cups: results.length, won: won, lost: lost);
  }

  /// 相手になる親が、母か。
  bool mother = false;

  /// 引退した人の子。名字と、クラブ1本と、親のいちばん得意な力を少しもらって、16歳から始める。
  factory Life.heirOf(Life parent, {required String given, required bool female, String? club, Trait? trait}) {
    final l = Life(family: parent.family, given: given, female: female, trait: trait)
      ..gen = parent.gen + 1
      ..mother = parent.female
      ..elders.addAll([...parent.elders, parent.story]);
    l.grown[parent.forte.index] += gift;
    if (club != null) {
      l.have.add(club);
      l.use[gearOf(club).slot] = club;
    }
    return l;
  }

  /// 子に渡る力と、特性ではじめから伸びている力。
  static const gift = 6, born = 4;

  /// いちばん得意な力。
  Power get forte => Power.values.reduce((a, b) => grown[b.index] > grown[a.index] ? b : a);

  /// 子にゆずれるクラブ。はじめから持っている3本は除く。
  List<String> get heirlooms => have.where((id) => !id.endsWith('0')).toList();
  int year = 0;
  Step step = Step.scene;

  /// その年の場面で選んだ答え。
  int said = 0;
  final grown = [0, 0, 0];

  /// 力の上限と、[growth] の1回ぶん。
  static const top = 60, unit = 8;

  /// 力がここに届くと、いつも効く技・必殺技・必殺技の強い形を覚える（画面の 60・64・90）。
  static const skillAt = 24, ultAt = 28, ultUpAt = 54;

  /// 使う必殺技。まだ無ければ null。
  Power? ult;

  /// いちばん新しく伸びた力。場面と大会のあとの画面が、差を見せるのに使う。
  Power? grew;

  /// 力ごとの、いちどに伸びた分。
  List<int> ups = [0, 0, 0];

  /// 会心でたまる必殺技（3で使える）と、その日の良かったこと。大会ごとに0から。
  int gauge = 0;
  List<int> day = [0, 0, 0];
  final have = ['d0', 'i0', 'p0'], use = ['d0', 'i0', 'p0'];

  /// 大会の途中の、ホールごとの打数（自分、相手）。
  List<List<int>> card = [];

  /// ほかの選手の、ホールごとのパーとの差。立体の試合が決めて、1ホール終わると届く。
  List<List<int>> field = [];

  /// 前の年に1打目が止まった所。ホールの番号ごと。
  Map<String, Object?> marks = {};

  /// 年ごとの、自分の打数・相手の打数・自分の順位・優勝した人（0 自分、1 相手、2からは [rivalsOf]）・年・場面で選んだ答え。0.13 までの人生は打数だけ、0.22 までは年が、0.28 までは答えが無い。
  final results = <List<int>>[];
  List<String> gifts = [];
  int shots = 0, perfect = 0;

  int get age => now.age;
  Year get now => years[year];

  /// 次に通る年。引退の大会なら null。
  int? get next => route.where((y) => y > year).firstOrNull;

  /// ここまで歩いた割合（0〜1）。
  double get walked => step == Step.end ? 1 : (route.where((y) => y < year).length + step.index / Step.end.index) / route.length;
  String get name => '$family $given';
  double get power => _power(grown[0]);
  double _power(int n) => now.pow * (1 + growth[0] * n / unit);

  /// 画面に出す数字。上がるだけで、体が育っても物差しは変えない。
  int score(Power p) => scoreAt(grown[p.index]);
  static int scoreAt(int n) => min(99, 36 + n);

  /// 段。F（40未満）から、10ごとに E・D・C・B・A、90からが S。
  static int gradeOf(int score) => (score ~/ 10 - 3).clamp(0, 6);

  /// 1打目で飛ぶ目安（ヤード）。
  int get drive => driveAt(grown[0]);
  int driveAt(int n) => (214 * _power(n) * ((gearOf(use[0]).mods['d'] as double?) ?? 1) + (n >= skillAt ? 10 : 0)).round();

  /// 輪の合う間が、伸ばす前の何倍か。
  static double tightAt(int n) => 1 + growth[1] * n / unit;

  /// 芝や砂で失う力が、何%減るか。C の技のぶんも入れる（phys.js の touchOf と同じ）。
  static int touchAt(int n) => (100 * min(.95, growth[4] * n / unit + (n >= skillAt ? .15 : 0))).round();

  /// [i] 番目の結果 [r] の年。0.22 までは1年ずつ通ったので、並び順がそのまま年。
  static int yearOf(int i, List<int> r) => r.length > 4 ? r[4] : i;
  static int placeOf(List<int> r) => r.length > 2 ? r[2] : r[0] < r[1] ? 1 : 2;
  static int championOf(List<int> r) => r.length > 3 ? r[3] : r[0] < r[1] ? 0 : 1;
  static bool wonOf(List<int> r) => championOf(r) == 0;

  /// その相手との、これまでの勝ち負け。同じ打数は数えない。
  (int, int) duel(int foe) {
    var w = 0, l = 0;
    for (final (i, r) in results.indexed) {
      if (years[yearOf(i, r)].foe != foe) continue;
      if (r[0] < r[1]) w++;
      if (r[0] > r[1]) l++;
    }
    return (w, l);
  }

  List<int>? _resultAt(int y) => results.indexed.where((e) => yearOf(e.$1, e.$2) == y).firstOrNull?.$2;

  /// その年に、相手より少ない打数だったか。同じ打数か、通っていない年は null。
  bool? beat(int y) => switch (_resultAt(y)) { final r? when r[0] != r[1] => r[0] < r[1], _ => null };

  /// その年の場面で選んだ答え。0.28 までの結果には無い。
  int? saidAt(int y) => _resultAt(y)?.elementAtOrNull(5);

  /// その年の相手の名前。
  String get foeName => now.foe == 0 && mother ? motherName : foeNames[now.foe];
  Scene get scene => sceneOf(this);

  void choose(int i) {
    said = i;
    day = [0, 0, 0];
    gauge = trait?.id == 'stage' ? 1 : 0;
    final p = scene.choices[i].power;
    ups = [0, 0, 0];
    _up(p, _young ? 2 : 1);
    grew = ups[p.index] > 0 ? p : null;
    step = Step.home;
  }

  /// 高校のあいだか。
  bool get _young => year < _hardest;

  void _up(Power p, int by) {
    final n = min(by, top - grown[p.index]);
    grown[p.index] += n;
    ups[p.index] += n;
    if (knows(p)) ult ??= p;
  }

  /// 優勝が続いた数（続けて逃していれば、2つ目から負の数）。相手の強さが、これに合わせて少し動く。
  int get heat {
    var n = 0;
    for (final r in results.reversed) {
      if (n != 0 && wonOf(r) != n > 0) break;
      n += wonOf(r) ? 1 : -1;
    }
    return (n < 0 ? n + 1 : n).clamp(-3, 3);
  }

  double _shift(List<double> by) => heat * by[heat < 0 ? 1 : 0];

  Map<String, Object> _mods(int slot) {
    final m = {...gearOf(use[slot]).mods};
    for (final MapEntry(:key, :value) in (trait?.mods[slot] ?? const <String, double>{}).entries) {
      m[key] = value * (m[key] as num? ?? 1);
    }
    return m;
  }

  bool knows(Power p) => grown[p.index] >= ultAt;

  /// 覚えている、次の必殺技に替える。
  void swapUlt() {
    final own = Power.values.where(knows).toList();
    ult = own[(own.indexOf(ult!) + 1) % own.length];
  }

  /// その日いちばん良かったことに合う力。もう伸びない力は選ばない。
  Power? get best {
    final open = Power.values.where((p) => grown[p.index] < top);
    double of(Power p) => day[p.index] / _usual[p.index];
    return open.isEmpty ? null : open.reduce((a, b) => of(b) > of(a) ? b : a);
  }

  static Map<String, Object> _ultOf(Power p, bool up) => {'k': p.index, 'name': ultTexts[p.index].$1, 'up': up};

  /// 次の、持っているクラブに替える。
  void swap(int slot) {
    final own = have.where((id) => gearOf(id).slot == slot).toList();
    use[slot] = own[(own.indexOf(use[slot]) + 1) % own.length];
  }

  /// 立体の試合に渡す設定。
  Map<String, Object?> match() => {
        'holes': now.holes,
        // 風の強さの上限（m/秒）と、足元の傾きの効き方。最初の年は弱い。measure.js も同じ式で測る
        'wind': 2 + .6 * min(year, _hardest),
        'lean': .3 + .09 * min(year, _hardest),
        'sky': now.sky,
        'skyText': [skyTexts[now.sky]!.$1, skyTexts[now.sky]!.$2],
        'rivals': [for (final (i, n) in rivalsOf(year).indexed) {'name': n, 's': now.field! + .15 * i - _shift(fieldHeat)}],
        'field': field,
        'talk': now.foe == 0 && mother ? motherTalk : foeTalks[year]!,
        'memory': memoryOf(this),
        'me': {
          'pow': power,
          'tight': tightAt(grown[1]),
          'read': growth[2] * grown[1] / unit,
          'spin': 1 + growth[3] * grown[2] / unit,
          'touch': growth[4] * grown[2] / unit + (trait?.touch ?? 0),
          'gear': [for (var slot = 0; slot < 3; slot++) _mods(slot)],
          'lv': [for (final n in grown) n / unit],
          if (ult case final u?) 'ult': _ultOf(u, grown[u.index] >= ultUpAt),
          'size': 1,
          'body': female ? 'girl' : 'boy',
          'shirt': (female ? const ['#c94f6d', '#7a5bb5', '#1f8f8a'] : const ['#1f5fbf', '#2a8f5f', '#c8642a'])[(gen - 1) % 3],
          'hat': '#ffffff',
          if (year >= _grey) 'hair': '#77706b',
        },
        'foe': {
          'name': foeName,
          'pow': now.foePow,
          'tight': 1,
          'spin': 1,
          'gear': const [{}, {}, {}],
          'sd': now.sd * (1 - _shift(sdHeat)),
          if (_foeUlts[now.foe] case final u?) 'ult': _ultOf(Power.values[u], false),
          'size': now.foe == 0 ? 1.08 : 1,
          'body': _looks[now.foe].body + (female && now.foe > 1 ? '_f' : ''),
          'shirt': _looks[now.foe].shirt,
          'hat': _looks[now.foe].hat,
          'hair': year >= _grey ? '#8b8f97' : _looks[now.foe].hair,
          // 2代目からの最初の相手は、父か母になった、前の主人公
          if (now.foe == 0 && gen > 1) ...{'pow': 1.0, 'sd': now.sd, 'size': 1.0, 'body': mother ? 'mama' : 'papa', 'shirt': '#3c4f63', 'hair': '#77706b'},
        },
        'marks': marks,
        'gauge': gauge,
        'day': day,
        'card': card,
      };

  /// 練習場に渡す設定。[kind] は near（旗に寄せる）か out（深い芝と砂から出す）。必殺技は無し。
  Map<String, Object?> drill(String kind) {
    final m = match();
    return {...m, 'drill': kind, 'sky': 'noon', 'skyText': null, 'rivals': const [], 'field': const [], 'talk': null, 'marks': const <String, Object?>{}, 'gauge': 0, 'card': const [], 'me': {...m['me'] as Map<String, Object?>}..remove('ult')};
  }

  /// 1ホール終わるたびに、立体の試合から届く。
  void hole(Map<String, dynamic> m) {
    card = [for (final c in m['card'] as List) List<int>.from(c as List)];
    marks = Map.of(m['marks'] as Map<String, dynamic>);
    field = [for (final f in m['field'] as List) List<int>.from(f as List)];
    gauge = m['gauge'] as int;
    day = List<int>.from(m['day'] as List);
    shots += m['n'] as int;
    perfect += m['perf'] as int;
  }

  int _total(int p) => card.fold(0, (a, c) => a + c[p]);

  /// 立体の試合が決めた順位と優勝した人を受け取る。相手と首位で並んだままなら、延長戦がまだある。
  void finish(int place, int champion) {
    if (step != Step.home || card.length < 3 || (champion < 2 && _total(0) == _total(1))) return;
    results.add([_total(0), _total(1), place, champion, year, said]);
    card = [];
    field = [];
    step = Step.result;
  }

  void leaveResult() {
    // 最後の大会のあとは、もう試合が無い
    if (next == null) {
      step = Step.end;
      return;
    }
    if (!wonOf(results.last)) return _toGrow();
    gifts = ([for (final g in gears) if (!have.contains(g.id)) g.id]..shuffle(_random)).take(2).toList();
    gifts.isEmpty ? _toGrow() : step = Step.gift;
  }

  void take(String id) {
    have.add(id);
    use[gearOf(id).slot] = id;
    gifts = [];
    _toGrow();
  }

  /// 3つとも伸びやすさの分だけ伸び、その日の打ち方に合う力は、もう少し伸びる。伸ばした直後に保存されるので、開き直しても2度は伸びない。
  void _toGrow() {
    final p = best;
    if (p == null) return leaveGrow();
    ups = [0, 0, 0];
    final late = trait?.id == 'late', grudge = trait?.id == 'grudge' && !wonOf(results.last);
    for (final q in Power.values) {
      _up(q, gains[_young ? 0 : 1][easeOf(q)] - (late && _young ? 1 : 0));
    }
    _up(p, (_young ? 2 : 1) + (grudge ? _young ? 3 : 1 : 0) + (late && !_young ? 2 : 0));
    grew = p;
    step = Step.grow;
  }

  void leaveGrow() {
    year = next!;
    step = Step.between;
  }

  /// 間の場面のあと、日々の出来事が3つ。この人生でまだ出ていないものから選ぶ。
  void leaveBetween() {
    final all = [for (final (i, d) in dailies.indexed) if (d.$1 == stageOf(year)) i]..shuffle(_random);
    asks = [...all.where((i) => !seen.contains(i)), ...all.where(seen.contains)].take(3).toList();
    asked = 0;
    told = null;
    step = Step.daily;
  }

  Scene get daily => dailies[asks[asked]].$3;

  void answer(int i) {
    told = i;
    days.add(daily.choices[i].power.index);
    seen.add(asks[asked]);
  }

  void leaveDaily() {
    told = null;
    if (++asked >= asks.length) step = Step.scene;
  }

  Map<String, Object?> toJson() => {
        'gen': gen, 'mother': mother, 'elders': [for (final e in elders) [e.name, e.wins, e.cups, e.won, e.lost]], //
        'family': family, 'given': given, 'female': female, 'year': year, 'step': step.name, 'said': said, 'grown': grown, 'have': have, 'use': use, //
        'card': card, 'field': field, 'marks': marks, 'results': results, 'gifts': gifts, 'shots': shots, 'perfect': perfect,
        'ult': ult?.name, 'grew': grew?.name, 'ups': ups, 'gauge': gauge, 'day': day,
        'trait': trait?.id, 'days': days, 'asks': asks, 'asked': asked, 'told': told, 'seen': seen,
      };

  factory Life.fromJson(Map<String, dynamic> j) {
    final l = Life(family: j['family'] as String, given: j['given'] as String, female: j['female'] as bool)
      ..gen = j['gen'] as int? ?? 1
      ..mother = j['mother'] as bool? ?? false
      ..elders.addAll([for (final e in j['elders'] as List? ?? const []) (name: e[0] as String, wins: e[1] as int, cups: e[2] as int, won: e[3] as int, lost: e[4] as int)])
      ..year = j['year'] as int
      ..step = Step.values.byName(j['step'] as String)
      ..said = j['said'] as int
      ..card = [for (final c in j['card'] as List) List<int>.from(c as List)]
      ..marks = Map.of(j['marks'] as Map<String, dynamic>)
      ..gifts = List<String>.from(j['gifts'] as List)
      ..shots = j['shots'] as int
      ..perfect = j['perfect'] as int
      ..results.addAll([for (final r in j['results'] as List) List<int>.from(r as List)]);
    // 0.30 までは、力が8回まで伸びる物差しだった。画面の数字はそのまま。特性は、名前から決まる
    final old = !j.containsKey('trait');
    l.grown.setAll(0, [for (final n in j['grown'] as List) old ? min(top, unit * (n as int)) : n as int]);
    l.trait = old ? traits[(l.family + l.given).runes.fold(0, (a, c) => a + c) % traits.length] : traits.where((t) => t.id == j['trait']).firstOrNull;
    for (final (to, k) in [(l.days, 'days'), (l.asks, 'asks'), (l.seen, 'seen')]) {
      to.addAll(List<int>.from(j[k] as List? ?? const []));
    }
    l
      ..asked = j['asked'] as int? ?? 0
      ..told = j['told'] as int?;
    // 0.10 までの人生には、ここから下が無い
    Power? named(String k) => Power.values.asNameMap()[j[k]];
    l
      ..ult = named('ult') ?? Power.values.where(l.knows).firstOrNull
      ..grew = named('grew')
      ..ups = [for (final n in j['ups'] as List? ?? [for (final p in Power.values) p == named('grew') ? j['by'] as int? ?? 1 : 0]) old ? unit * (n as int) : n as int]
      ..gauge = j['gauge'] as int? ?? 0
      ..field = [for (final f in j['field'] as List? ?? const []) List<int>.from(f as List)]
      ..day = List<int>.from(j['day'] as List? ?? const [0, 0, 0]);
    // 0.24 までは、高校卒業で終わっていた。結果の画面に戻すと、そのままプロへ続く
    if (l.step == Step.end && l.next != null) l.step = Step.result;
    if (l.step == Step.grow && l.grew == null) l._toGrow();
    // 0.29 までの、もう通らない年の途中なら、次の大会の前へ
    if (!route.contains(l.year)) {
      l
        ..card = []
        ..field = []
        ..gifts = []
        ..leaveGrow();
    }
    l.have
      ..clear()
      ..addAll(List<String>.from(j['have'] as List));
    l.use.setAll(0, List<String>.from(j['use'] as List));
    return l;
  }
}
