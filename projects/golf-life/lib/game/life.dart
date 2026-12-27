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

  /// ほかの選手6人のうち、いちばん上手い人の、1ホールの平均（パーとの差）。10歳は父と2人だけなので無し。
  final double? field;

  /// その中にいる、知っている人（[foeNames] の番号）。先に並べた人ほど上手い。
  final List<int> known;

  /// 場面の絵と、大会のあとの絵（勝ち・負け）。
  final String art;
  final (String, String) after;
}

const years = [
  Year(holes: [0, 1, 2], pow: .61, foe: 0, sd: 170, foePow: .62, art: 'child', after: ('home', 'home'), sky: 'noon', age: 10),
  Year(holes: [9, 10, 11], pow: .665, foe: 1, sd: 145, foePow: .7, art: 'campus', after: ('win', 'walk'), sky: 'dusk', field: 0.7, known: [2], age: 11),
  Year(holes: [12, 13, 14], pow: .73, foe: 2, sd: 98, foePow: .78, art: 'woods', after: ('win', 'night'), sky: 'dawn', field: 0.25, known: [1], age: 12),
  Year(holes: [3, 4, 5], pow: .81, foe: 3, sd: 104, foePow: .92, art: 'school', after: ('win', 'bench'), sky: 'noon', field: 0.3, known: [1, 2], age: 13),
  Year(holes: [15, 16, 17], pow: .86, foe: 2, sd: 82, foePow: .93, art: 'dawn', after: ('win', 'night'), sky: 'wind', field: 0.1, known: [1, 3], age: 14),
  Year(holes: [6, 7, 8], pow: .9, foe: 4, sd: 80, foePow: 1.0, art: 'autumn', after: ('win', 'walk'), sky: 'dusk', field: 0.1, known: [1, 2], age: 15),
  Year(holes: [18, 19, 20], pow: .94, foe: 2, sd: 84, foePow: 1.05, art: 'spring', after: ('win', 'bench'), sky: 'rain', field: -0.1, known: [3, 4], age: 16),
  Year(holes: [21, 22, 23], pow: .965, foe: 4, sd: 66, foePow: 1.09, art: 'inn', after: ('win', 'walk'), sky: 'noon', field: -0.3, known: [2], age: 17),
  Year(holes: [24, 25, 26], pow: .975, foe: 2, sd: 72, foePow: 1.1, art: 'winter', after: ('win', 'night'), sky: 'snow', field: 0, known: [4], age: 18),
  Year(holes: [18, 19, 20], pow: 1.0, foe: 3, sd: 84, foePow: 1.1, art: 'test', after: ('pass', 'pass'), sky: 'rain', field: 0, age: 19),
  Year(holes: [9, 10, 11], pow: 1.02, foe: 2, sd: 96, foePow: 1.06, art: 'caddie', after: ('win', 'walk'), sky: 'dawn', field: -0.1, known: [3], age: 23),
  Year(holes: [3, 4, 5], pow: 1.03, foe: 4, sd: 68, foePow: 1.1, art: 'house', after: ('win', 'bench'), sky: 'dusk', field: -0.2, known: [2], age: 30),
  Year(holes: [15, 16, 17], pow: 1.02, foe: 2, sd: 92, foePow: 1.1, art: 'links', after: ('win', 'walk'), sky: 'wind', field: -0.05, age: 38),
  Year(holes: [21, 22, 23], pow: .95, foe: 2, sd: 74, foePow: 1.02, art: 'family', after: ('farewell', 'farewell'), sky: 'dusk', field: -0.2, age: 45),
];

/// 人生で通る年（[years] の番号）。9 からがプロ。間の年は飛ばす。0.22 までは9年とも通ったので、表には残してある（途中の人生が、その年から続けられる）。
const route = [0, 2, 5, 8, 9, 10, 11, 12, 13];

/// 相手の立体の姿と、顔の絵。服と髪の色は顔の絵に合わせる。体は `assets/golf/man_<body>.js`（女子の人生では、同い年の3人に _f を付ける）。
const _looks = [
  (body: 'chichi', shirt: '#eceae2', hat: '#8d8f90', hair: '#4a4543', size: 1.0),
  (body: 'shota', shirt: '#f0b23c', hat: '#e5402f', hair: '#3a2f2b', size: .84),
  (body: 'himuro', shirt: '#b5323c', hat: '#ffffff', hair: '#2f3850', size: 1.0),
  (body: 'kurose', shirt: '#2f4a78', hat: '#2b2f3a', hair: '#2b2624', size: 1.0),
  (body: 'amano', shirt: '#e8b83a', hat: '#ffffff', hair: '#a8743e', size: 1.0),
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

/// 1回伸びるごとの効き目。飛ぶ割合・輪の合う間・パットの道筋が見える割合・球の回転・芝や砂に負けない割合。tool/golf/ の道具もここを読む。
const growth = [.04, .09, .07, .15, .1];

/// 相手の必殺技（[Power] の番号）。中学から、最後のホールで1度だけ使う。
const _foeUlts = [null, null, 1, 0, 2];
const _firstUltYear = 3;

/// 大会1つで、ふつうに出る回数（遠くへ飛ばして道に残した・会心・旗のそばに寄せた）。tool/golf/measure.js が出す。
const _usual = [1.2, 3.7, 1.7];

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
/// between は、前の大会との間の場面。年のはじめに出る。
enum Step { between, scene, home, result, gift, grow, end }

/// 10歳から引退まで。画面を持たない。
class Life {
  Life({required this.family, required this.given, required this.female, Random? random}) : _random = random ?? Random();

  final String family, given;
  final bool female;
  final Random _random;
  /// 何代目か。2代目からは、最初の相手が親になる。
  int gen = 1;

  /// 前の代の人たち。古い順に、名前・優勝した数・出た大会の数・氷室との勝ちと負け。
  final elders = <({String name, int wins, int cups, int won, int lost})>[];

  /// 自分の代を、[elders] と同じ形で。
  ({String name, int wins, int cups, int won, int lost}) get story {
    final (won, lost) = duel(rivalFoe);
    return (name: name, wins: results.where(wonOf).length, cups: results.length, won: won, lost: lost);
  }

  /// 相手になる親が、母か。
  bool mother = false;

  /// 引退した人の子。名字と、クラブ1本と、親のいちばん得意な力を少しもらって、10歳から始める。
  factory Life.heirOf(Life parent, {required String given, required bool female, String? club}) {
    final l = Life(family: parent.family, given: given, female: female)
      ..gen = parent.gen + 1
      ..mother = parent.female
      ..elders.addAll([...parent.elders, parent.story]);
    l.grown[parent.forte.index] = gift;
    if (club != null) {
      l.have.add(club);
      l.use[gearOf(club).slot] = club;
    }
    return l;
  }

  /// 子に渡る力の回数。
  static const gift = 2;

  /// いちばん得意な力。
  Power get forte => Power.values.reduce((a, b) => grown[b.index] > grown[a.index] ? b : a);

  /// 子にゆずれるクラブ。はじめから持っている3本は除く。
  List<String> get heirlooms => have.where((id) => !id.endsWith('0')).toList();
  int year = 0;
  Step step = Step.scene;

  /// その年の場面で選んだ答え。
  int said = 0;
  final grown = [0, 0, 0];
  static const top = 8;

  /// 伸ばした回数がここに届くと、いつも効く技・必殺技・必殺技の強い形を覚える（段の C・B・S）。
  static const skillAt = 3, ultAt = 5, ultUpAt = 7;

  /// 使う必殺技。まだ無ければ null。
  Power? ult;

  /// いちばん新しく伸びた力。場面と大会のあとの画面が、差を見せるのに使う。
  Power? grew;

  /// 力ごとの、いちどに伸びた回数。大会のあとは3つとも伸びて、[grew] だけ1回多い。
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
  double _power(int n) => now.pow * (1 + growth[0] * n);

  /// 画面に出す数字。上がるだけで、体が育っても物差しは変えない。
  int score(Power p) => scoreAt(grown[p.index]);
  static int scoreAt(int n) => min(99, 36 + 8 * n);

  /// 段。F（40未満）から、10ごとに E・D・C・B・A、90からが S。
  static int gradeOf(int score) => (score ~/ 10 - 3).clamp(0, 6);

  /// 1打目で飛ぶ目安（ヤード）。
  int get drive => driveAt(grown[0]);
  int driveAt(int n) => (214 * _power(n) * ((gearOf(use[0]).mods['d'] as double?) ?? 1) + (n >= skillAt ? 10 : 0)).round();

  /// 輪の合う間が、伸ばす前の何倍か。
  static double tightAt(int n) => 1 + growth[1] * n;

  /// 芝や砂で失う力が、何%減るか。C の技のぶんも入れる（phys.js の touchOf と同じ）。
  static int touchAt(int n) => (100 * min(.95, growth[4] * n + (n >= skillAt ? .15 : 0))).round();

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
    gauge = 0;
    final p = scene.choices[i].power;
    ups = [0, 0, 0];
    _up(p);
    grew = ups[p.index] > 0 ? p : null;
    step = Step.home;
  }

  void _up(Power p) {
    if (grown[p.index] >= top) return;
    grown[p.index]++;
    ups[p.index]++;
    if (grown[p.index] == ultAt) ult ??= p;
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
        // 風の強さの上限（m/秒）と、足元の傾きの効き方。小さいうちは弱い。measure.js も同じ式で測る
        'wind': 2 + .6 * min(year, _hardest),
        'lean': .3 + .09 * min(year, _hardest),
        'sky': now.sky,
        'skyText': [skyTexts[now.sky]!.$1, skyTexts[now.sky]!.$2],
        'rivals': [for (final (i, n) in rivalsOf(year).indexed) {'name': n, 's': now.field! + .15 * i}],
        'field': field,
        'talk': now.foe == 0 && mother ? motherTalk : foeTalks[year],
        'memory': memoryOf(this),
        'me': {
          'pow': power,
          'tight': tightAt(grown[1]),
          'read': growth[2] * grown[1],
          'spin': 1 + growth[3] * grown[2],
          'touch': growth[4] * grown[2],
          'gear': [for (final id in use) gearOf(id).mods],
          'lv': grown,
          if (ult case final u?) 'ult': _ultOf(u, grown[u.index] >= ultUpAt),
          'size': min(1, .74 + .045 * year),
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
          'sd': now.sd,
          if (_foeUlts[now.foe] case final u? when year >= _firstUltYear) 'ult': _ultOf(Power.values[u], false),
          'size': now.foe == 0 ? 1.08 : min(1, _looks[now.foe].size * (.76 + .045 * year)),
          'body': _looks[now.foe].body + (female && now.foe > 1 ? '_f' : ''),
          'shirt': _looks[now.foe].shirt,
          'hat': _looks[now.foe].hat,
          'hair': year >= _grey ? '#8b8f97' : _looks[now.foe].hair,
          // 2代目からの最初の相手は、父か母になった、前の主人公
          if (now.foe == 0 && gen > 1) ...{'pow': .68, 'sd': 140, 'size': 1.0, 'body': mother ? 'mama' : 'papa', 'shirt': '#3c4f63', 'hair': '#77706b'},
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

  /// 打ち方に合う力が伸びる。伸ばした直後に保存されるので、開き直しても2度は伸びない。
  void _toGrow() {
    final p = best;
    if (p == null) return leaveGrow();
    ups = [0, 0, 0];
    _up(p);
    // 子どものあいだは、年を飛ばすあいだの練習で3つとも伸びる。プロ（表の並びが続いている）は、手ごたえのあった1つだけ
    if (next! > year + 1) Power.values.forEach(_up);
    grew = p;
    step = Step.grow;
  }

  void leaveGrow() {
    year = next!;
    step = betweenOf(this) == null ? Step.scene : Step.between;
  }

  void leaveBetween() => step = Step.scene;

  Map<String, Object?> toJson() => {
        'gen': gen, 'mother': mother, 'elders': [for (final e in elders) [e.name, e.wins, e.cups, e.won, e.lost]], //
        'family': family, 'given': given, 'female': female, 'year': year, 'step': step.name, 'said': said, 'grown': grown, 'have': have, 'use': use, //
        'card': card, 'field': field, 'marks': marks, 'results': results, 'gifts': gifts, 'shots': shots, 'perfect': perfect,
        'ult': ult?.name, 'grew': grew?.name, 'ups': ups, 'gauge': gauge, 'day': day,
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
    l.grown.setAll(0, List<int>.from(j['grown'] as List));
    // 0.10 までの人生には、ここから下が無い
    Power? named(String k) => Power.values.asNameMap()[j[k]];
    l
      ..ult = named('ult') ?? Power.values.where(l.knows).firstOrNull
      ..grew = named('grew')
      ..ups = List<int>.from(j['ups'] as List? ?? [for (final p in Power.values) p == named('grew') ? j['by'] as int? ?? 1 : 0])
      ..gauge = j['gauge'] as int? ?? 0
      ..field = [for (final f in j['field'] as List? ?? const []) List<int>.from(f as List)]
      ..day = List<int>.from(j['day'] as List? ?? const [0, 0, 0]);
    // 0.24 までは、高校卒業で終わっていた。結果の画面に戻すと、そのままプロへ続く
    if (l.step == Step.end && l.next != null) l.step = Step.result;
    if (l.step == Step.grow && l.grew == null) l._toGrow();
    l.have
      ..clear()
      ..addAll(List<String>.from(j['have'] as List));
    l.use.setAll(0, List<String>.from(j['use'] as List));
    return l;
  }
}
