import 'dart:math';

import '../text.dart';

/// 1年ぶんの表。[holes] は assets/golf/phys.js の HOLES の番号（0〜2が町、3〜5が海、6〜8が山）。
/// [pow] は、その年の体で飛ぶ割合。[sd] は相手の間合いのばらつき（ミリ秒。小さいほど上手い）。
/// 難しさは tool/golf/measure.js で測る。この行の書き方を変えるときは、measure.js の読み方も直す。
class Year {
  const Year({required this.holes, required this.pow, required this.foe, required this.sd, required this.foePow, required this.art, required this.after, required this.sky, this.field, this.known = const [], this.slip = 1, required this.age});
  final List<int> holes;
  final double pow, foePow;

  /// 相手の寄せとパットの散らばり。1 がプロ、大きいほど下手。
  final double slip;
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
  Year(holes: [0, 1, 2], pow: .92, foe: 0, sd: 78, slip: 1.8, foePow: .93, art: 'spring', after: ('home', 'home'), sky: 'noon', age: 16),
  Year(holes: [9, 10, 11], pow: .665, foe: 1, sd: 145, foePow: .7, art: 'campus', after: ('win', 'walk'), sky: 'dusk', field: 0.7, known: [2], age: 11),
  Year(holes: [12, 13, 14], pow: .73, foe: 2, sd: 98, foePow: .78, art: 'woods', after: ('win', 'night'), sky: 'dawn', field: 0.25, known: [1], age: 12),
  Year(holes: [3, 4, 5], pow: .81, foe: 3, sd: 104, foePow: .92, art: 'school', after: ('win', 'bench'), sky: 'noon', field: 0.3, known: [1, 2], age: 13),
  Year(holes: [15, 16, 17], pow: .86, foe: 2, sd: 82, foePow: .93, art: 'dawn', after: ('win', 'night'), sky: 'wind', field: 0.1, known: [1, 3], age: 14),
  Year(holes: [6, 7, 8], pow: .9, foe: 4, sd: 80, foePow: 1.0, art: 'autumn', after: ('win', 'walk'), sky: 'dusk', field: 0.1, known: [1, 2], age: 15),
  Year(holes: [12, 13, 14], pow: .93, foe: 2, sd: 54, slip: 1.4, foePow: 1.0, art: 'woods', after: ('win', 'night'), sky: 'rain', field: 0.25, age: 16),
  Year(holes: [21, 22, 23], pow: .95, foe: 4, sd: 58, slip: 1.4, foePow: 1.05, art: 'sea', after: ('win', 'walk'), sky: 'noon', field: -0.1, known: [2], age: 17),
  Year(holes: [18, 19, 20], pow: .975, foe: 2, sd: 54, slip: 1.1, foePow: 1.1, art: 'summer', after: ('win', 'night'), sky: 'dusk', field: 0.1, known: [4], age: 18),
  Year(holes: [6, 7, 8], pow: 1.0, foe: 3, sd: 48, slip: 1.2, foePow: 1.15, art: 'test', after: ('pass', 'pass'), sky: 'rain', field: -0.5, age: 19),
  Year(holes: [9, 10, 11], pow: 1.02, foe: 2, sd: 48, foePow: 1.06, art: 'caddie', after: ('win', 'walk'), sky: 'dawn', field: -0.36, known: [3], age: 23),
  Year(holes: [3, 4, 5], pow: 1.03, foe: 4, sd: 38, foePow: 1.17, art: 'house', after: ('win', 'bench'), sky: 'dusk', field: -0.55, known: [2], age: 30),
  Year(holes: [15, 16, 17], pow: 1.02, foe: 2, sd: 40, foePow: 1.1, art: 'links', after: ('win', 'walk'), sky: 'wind', field: -0.65, age: 38),
  Year(holes: [24, 25, 26], pow: 1.02, foe: 2, sd: 38, foePow: 1.09, art: 'family', after: ('farewell', 'farewell'), sky: 'snow', field: -0.6, age: 45),
  // ここから5つは、第2章（20・21・22・24・25歳）。途中保存が番号で持つので、表では後ろに足してある。通る順は [route]
  Year(holes: [27, 28, 29], pow: 1.0, foe: 3, sd: 50, slip: 1.1, foePow: 1.13, art: 'tea', after: ('win', 'walk'), sky: 'noon', field: -0.25, known: [2], age: 20),
  Year(holes: [30, 31, 32], pow: 1.01, foe: 4, sd: 50, slip: 1.1, foePow: 1.1, art: 'sunflower', after: ('win', 'night'), sky: 'wind', field: -0.42, known: [3], age: 21),
  Year(holes: [33, 34, 35], pow: 1.01, foe: 3, sd: 48, slip: 1, foePow: 1.12, art: 'bamboo', after: ('win', 'bench'), sky: 'dusk', field: -0.58, known: [], age: 22),
  Year(holes: [21, 22, 23], pow: 1.02, foe: 4, sd: 46, slip: 1, foePow: 1.13, art: 'isle', after: ('win', 'walk'), sky: 'noon', field: -0.65, known: [2], age: 24),
  Year(holes: [6, 7, 8], pow: 1.02, foe: 2, sd: 46, slip: 1, foePow: 1.08, art: 'maple', after: ('win', 'night'), sky: 'dusk', field: -0.55, known: [4], age: 25),
];

/// 人生で通る年（[years] の番号）。9 からがプロ。順は年齢のとおりで、番号の順ではない。1〜5 は、10歳から始まっていた 0.29 までの大会で、もう通らない。前に取ったカップと戦績のために、表と名前だけ残してある。
const route = [0, 6, 7, 8, 9, 14, 15, 16, 10, 17, 18, 11, 12, 13];

/// プロの1年は、大会が4つ（春・夏・秋・年間最終戦）。物語の大会が、そのうちのどれに当たるか（[years] の番号 → 何番目か）。
const slots = {10: 0, 11: 2, 12: 1, 13: 3, 14: 2, 15: 1, 16: 2, 17: 1, 18: 2};

/// 間の場面が出る歳。書いていない年は、物語の大会の年。
const _tellAt = {11: 27, 13: 43};

/// 物語の無い大会のコースと空もよう。町（父と打つ短い3ホール）と、雪の2つは入れない。
const _openCourses = [1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15, 16, 18, 19];
const _openSkies = ['noon', 'dawn', 'wind', 'dusk', 'rain'];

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

/// 髪に白いものが混じる歳。
const _grey = 43;

/// その年の、相手のほかの選手の名前。上手い順。
List<String> rivalsOf(int year) {
  if (years[year].field == null) return const [];
  final known = [for (final k in years[year].known) foeNames[k]];
  return [...known, for (var i = 0; i < 6 - known.length; i++) rivalNames[(year * 3 + i) % rivalNames.length]];
}

/// 伸ばせる力。値は [Life.grown] の番号。
enum Power { pow, tight, spin }

/// 3つの力の、くわしい中身。4つずつで、[Power] の順。平均が、その力の数字になる。
enum Part { driver, iron, wind, slope, tee, pin, putt, read, stop, chip, rough, sand }

/// 風・坂・寄せの散らばりが、いっぱいまで伸ばしたときに減る割合。
const partCut = .25;

/// 力が [Life.unit] だけ伸びるごとの効き目。飛ぶ割合・輪の合う間・パットの道筋が見える割合・球の回転・芝や砂に負けない割合。tool/golf/ の道具もここを読む。
const growth = [.04, .09, .07, .15, .1];

/// [Life.heat] 1つごとに、相手の間合いのばらつきが縮む割合と、ほかの選手が良くなる打数（1ホール）。左が優勝の続いたとき、右が逃し続けたとき。tool/golf/measure.js もここを読む。
const sdHeat = [.07, .2], fieldHeat = [.06, .18];

/// 相手の必殺技（[Power] の番号）。最後のホールで1度だけ使う。
const _foeUlts = [null, null, 1, 0, 2];

/// 大会1つで、ふつうに出る回数（遠くへ飛ばして道に残した・会心・旗のそばに寄せた）。tool/golf/measure.js が出す。
const _usual = [1.2, 3.7, 1.7];

/// 伸びやすさ（◎○△）ごとの、大会のあとの伸び。高校のあいだ・間が何年かあく大会・1年ごとの第2章（[Life.pace]）。
const gains = [[8, 6, 5], [2, 1, 1], [1, 0, 0], [0, 0, 0]];

/// 生まれつきの特性。名前と説明は text.dart の traitTexts。[lean] があれば、その力がはじめから伸びやすい。
class Trait {
  const Trait(this.id, {this.lean, this.mods = const [{}, {}, {}], this.touch = 0, this.awake = const [{}, {}, {}], this.awakeTouch = 0});
  final String id;
  final Power? lean;

  /// 木・鉄・パターごとの、クラブに足す効き目。
  final List<Map<String, double>> mods;

  /// 芝や砂に負けない割合に足す分。
  final double touch;

  /// 目覚めたあとの、[mods] と [touch]。
  final List<Map<String, double>> awake;
  final double awakeTouch;
}

const traits = [
  Trait('spring', lean: Power.pow, awake: [{'d': 1.04}, {}, {}]),
  Trait('clock', lean: Power.tight, awake: [{'tight': 1.08}, {'tight': 1.08}, {'tight': 1.08}]),
  Trait('wrist', lean: Power.spin, awakeTouch: .15),
  Trait('wind', mods: [{'wind': .6}, {'wind': .6}, {}], awake: [{'wind': .3}, {'wind': .3}, {}]),
  Trait('mud', touch: .2, awakeTouch: .4),
  Trait('calm', mods: [{}, {}, {'tight': 1.2}], awake: [{}, {}, {'tight': 1.45}]),
  Trait('stage'), // 必殺技が1つたまって始まる
  Trait('grudge'), // 優勝を逃すと、余分に伸びる
  Trait('late'), // 高校では伸びが小さく、プロになってから大きい
];

/// 次の大会の課題と、果たすと伸びる力。文は text.dart の taskTexts。
const tasks = {'water': Power.tight, 'putt': Power.tight, 'sand': Power.spin, 'drive': Power.pow, 'near': Power.spin, 'perfect': Power.tight};

/// 画面に出す、相手の力の真ん中（年ごと。物差しは自分と同じ）と、人ごとの片寄り（[foeNames] の番号）。氷室だけは、こちらの型を見て変わる。
const foeLevels = {0: 44, 6: 48, 7: 52, 8: 57, 9: 62, 14: 63, 15: 65, 16: 68, 10: 69, 17: 72, 18: 73, 11: 75, 12: 78, 13: 80};
const _foeLeans = {0: [-4, 6, 0], 3: [8, -2, -4], 4: [2, -6, 6]};

/// 大会の日数。書いていない年は4日間。最初の親子の勝負だけは、3ホール。
const _days = {6: 2, 7: 3, 8: 3};

/// 大会に出る、自分と相手のほかの人数。
const crowd = 98;

/// 2代目からは、1代目とコースの難しさがちがう分を、ほかの選手の強さで合わせる（正で弱く、負で強く）。
const heirField = {8: -.3, 9: -.12, 11: .2, 12: .17};

/// 2代目からの、1代目とちがうコース（年 → コースの番号）。偶数の代と奇数の代で入れ替わる。無い年は `years` のまま。
/// 偶数：県予選 五重の塔、夏の全国 ラベンダー、最終テスト 滝の谷、日本一 火山、世界 古城、最終戦 氷河。
/// 奇数：竹林、ひまわり、赤い岩、紅葉の山、砂漠（最終戦は雪の山のまま）。
const heirCourses = [
  {6: 15, 8: 14, 9: 13, 11: 12, 12: 16, 13: 17},
  {6: 11, 8: 10, 9: 18, 11: 2, 12: 19},
];

/// コースごとの、ものをいう力（[placeNames] と同じ並び）。
const suits = [Power.spin, Power.pow, Power.tight, Power.spin, Power.pow, Power.tight, Power.tight, Power.spin, Power.pow, Power.spin, Power.pow, Power.tight, Power.pow, Power.tight, Power.spin, Power.tight, Power.spin, Power.tight, Power.pow, Power.pow];

/// 作戦（[Power] の番号）ごとの、1日の打数のばらつき。
const _swing = [2.4, 1.6, 1.9];

/// キャディの読みの確かさ。組んだ年が長いほど当たる。
const _trust = {6: .4, 7: .4, 8: .45, 9: .5, 14: .55, 15: .6, 16: .65, 10: .7, 17: .75, 18: .8, 11: .85, 12: 1.0, 13: 1.0};

/// 予選落ちの大会の、[Life.results] の打数。
const missedCut = 99;

/// プロの1年の成績。[seat] は、その年の大会に出る権利を持っていたか（無ければ予選会から）。
typedef Season = ({int age, int cups, int wins, int best, int rank, bool seat});

/// 終わった人生のひとまとめ。
typedef Elder = ({String name, int wins, int cups, int won, int lost, String? title});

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
  Gear('d1', 0, {'d': 1.1, 'tight': .8}),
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

/// 技。名前と効き目は text.dart の wazaTexts、試合での効き方は phys.js の art を見る所。4つずつではなく、遠くへ4・寄せ3・パット3・心2の順。
const wazas = ['low', 'high', 'easy', 'slope', 'sand', 'dig', 'fringe', 'read', 'lag', 'short', 'back', 'last'];

/// 大会までの、体の過ごし方。鍛える・整える・休む。
enum Care { push, tune, rest }

/// 1年の中の、どこにいるか。season はプロの、間の年の成績。plan は大会の作戦、board は最後の3ホールの前の順位表。
/// between は前の大会との間の場面、daily はその間の日々の出来事、care は体の過ごし方、train はみがく技。年のはじめに出る。
enum Step { season, between, daily, care, train, scene, home, plan, board, result, gift, grow, end }

/// 16歳から引退まで。画面を持たない。
class Life {
  Life({required this.family, required this.given, required this.female, this.trait, Random? random}) : _random = random ?? Random() {
    if (trait?.lean case final p?) grown[p.index] = born;
    // 生まれつきの得意と苦手。名前で決まる
    final from = Random((family + given).runes.fold<int>(1, (a, c) => a * 31 + c & 0xffffff));
    for (final p in Power.values) {
      bias.setAll(p.index * 4, [6, 2, -2, -6]..shuffle(from));
    }
  }

  final String family, given;
  final bool female;
  final Random _random;
  /// 何代目か。2代目からは、最初の相手が親になる。
  int gen = 1;

  /// 生まれつきの特性。
  Trait? trait;

  /// 特性に合った働きをした大会の数。[wakeAt] で目覚める。[stir] は、この大会で 1 近づいた・2 目覚めた。
  int xp = 0, stir = 0;
  static const wakeAt = 2;
  bool get awake => trait != null && xp >= wakeAt;

  /// 次の大会の課題（[tasks]）と、この大会で果たした課題。
  String? task, met;

  /// 終わったばかりの大会の、ホールごとの打数（自分、相手）。延長も入る。
  List<List<int>> played = [];

  /// この大会で起きたこと。池・砂・3回以上かかったパットのホール・深い芝や砂からの寄せ。
  List<int> slips = [0, 0, 0, 0];

  /// 入らなかった1打の、いちばん近い残り（ヤード）と、そのホール（0〜2。延長は3から）。
  double? miss;
  int missAt = 0;

  /// 日々の出来事で選んだ答え（dailies の番号 → 何番目か）。続きの出来事が見る。
  final kept = <int, int>{};

  /// 日々の出来事で選んだ力（[Power] の番号）。古い順。新しい [_recent] 個だけが、伸びやすさに効く。
  List<int> days = [];
  static const _recent = 9;

  /// この年に出る日々の出来事（text.dart の dailies の番号）と、いま何番目か。[told] は、選んだ答え。まだなら null。
  List<int> asks = [];
  int asked = 0;
  int? told;

  /// この人生でもう出た出来事。
  List<int> seen = [];

  /// 覚えた技（[wazas] の名前 → 1 覚えた・2 極めた）、大会へ持っていく技、今年の候補、いま覚えたばかりの技。
  final waza = <String, int>{};
  List<String> carry = [], offers = [];
  String? fresh;
  static const carryMax = 3;

  /// 体の過ごし方と、たまった疲れ、今年けがをしているか、プロになってから鍛えた回数。
  Care? care;
  int tired = 0, trained = 0;
  bool hurt = false;
  static const tiredMax = 3;

  /// 34歳から、飛ぶ割合が毎年少しずつ落ちる。鍛えてきた人ほど、遅い。
  static const slowAt = 33;
  double get faded => max(0, age - slowAt) * .006 * max(.4, 1 - .15 * trained);

  /// 年の功（0〜1）。30歳から、パットの道筋が長く見え、寄せが散らばらなくなる。
  double get sage => (max(0, age - 30) / 15).clamp(0, 1).toDouble();
  static const sageRead = .25, sageNear = .4;

  /// 衰えとけがで残る、飛ぶ割合。
  double get fit => (1 - faded) * (hurt ? .92 : 1);

  /// 体の過ごし方を決める。疲れがいっぱいのまま鍛えると、けがをする（運では決めない）。
  void takeCare(Care c) {
    care = c;
    hurt = c == Care.push && tired >= tiredMax;
    if (c == Care.push && !hurt && !_young) trained++;
    tired = hurt ? 1 : switch (c) { Care.push => tired + 1, Care.tune => tired, Care.rest => max(0, tired - 2) };
    // 覚えかけの技があれば1つは入れる。極めた技は出ない
    final open = [for (final w in wazas) if ((waza[w] ?? 0) < 2) w]..shuffle(_random);
    offers = {...open.where(waza.containsKey).take(1), ...open}.take(3).toList()..sort((a, b) => wazas.indexOf(a) - wazas.indexOf(b));
    fresh = null;
    offers.isEmpty ? _toCup() : step = Step.train;
  }

  /// 技を1つみがく。整えた年は、1年で極まる。持っていく枠が空いていれば、そこに入る。
  void learn(String id) {
    waza[id] = min(2, (waza[id] ?? 0) + (care == Care.tune ? 2 : 1));
    if (carry.length < carryMax && !carry.contains(id)) carry.add(id);
    fresh = id;
    offers = [];
    _toCup();
  }

  /// 持っていく技に入れる・外す。いっぱいなら、入らない。
  void toggle(String id) {
    if (!carry.remove(id) && carry.length < carryMax) carry.add(id);
  }

  /// 子に渡せる、極めた技。
  List<String> get mastered => [for (final w in wazas) if (waza[w] == 2) w];

  /// 伸びやすさ。0 が ◎、1 が ○、2 が △。
  int easeOf(Power p) {
    final near = days.skip(max(0, days.length - _recent)).toList();
    int of(Power q) => 1 + near.where((d) => d == q.index).length + (trait?.lean == q ? 1 : 0);
    final share = of(p) / Power.values.fold(0, (a, q) => a + of(q));
    return share >= .42 ? 0 : share >= .24 ? 1 : 2;
  }

  /// 選手の型になる力。どれも ◎ でなければ null。
  Power? get style => Power.values.where((p) => easeOf(p) == 0).firstOrNull;

  /// 前の代の人たち。古い順に、名前・優勝した数・出た大会の数・氷室との勝ちと負け・呼び名（0.31 までの人には無い）。
  final elders = <Elder>[];

  /// 自分の代を、[elders] と同じ形で。
  Elder get story {
    final (won, lost) = duel(rivalFoe);
    return (name: name, wins: results.where(wonOf).length, cups: results.length, won: won, lost: lost, title: finale ? titleOf(this) : null);
  }

  /// 相手になる親が、母か。
  bool mother = false;

  /// 引退した人の子。名字と、クラブ1本と、親のいちばん得意な力を少しもらって、16歳から始める。
  factory Life.heirOf(Life parent, {required String given, required bool female, String? club, String? art, Trait? trait}) {
    final l = Life(family: parent.family, given: given, female: female, trait: trait)
      ..gen = parent.gen + 1
      ..mother = parent.female
      ..elders.addAll([...parent.elders, parent.story]);
    if (trait != null && trait == parent.trait && parent.awake) l.xp = 1; // 親が目覚めていれば、あと1回
    l.grown[parent.forte.index] += gift;
    if (art != null) {
      l.waza[art] = 2;
      l.carry.add(art);
    }
    if (club != null) {
      l.have.add(club);
      l.use[gearOf(club).slot] = club;
    }
    return l;
  }

  /// 子に渡る力と、特性ではじめから伸びている力。
  static const gift = 6, born = 4;

  /// 同じくらいの力の選手より、1日に縮められる打数。難しさは、ここと years の表で合わせる。
  static const edgeBase = .6;

  /// 予選のあとに寄っていく、首位との差と、1日に寄る割合。
  static const closeAt = 3.2, closeBy = .4;

  /// いちばん得意な力。
  Power get forte => Power.values.reduce((a, b) => grown[b.index] > grown[a.index] ? b : a);

  /// 子にゆずれるクラブ。はじめから持っている3本は除く。
  List<String> get heirlooms => have.where((id) => !id.endsWith('0')).toList();
  int year = 0;
  Step step = Step.scene;

  /// その年の場面で選んだ答え。
  int said = 0;
  final grown = [0, 0, 0];

  /// [Part] ごとの、力の数字との差。力ごとに足すと、0 になる。[partUps] は、いちどに伸びた分。
  final bias = List.filled(12, 0);
  List<int> partUps = List.filled(12, 0);

  /// くわしい力の値（[grown] と同じ物差し）。力がいっぱいなら、4つともいっぱい。
  int partOf(Part p) => min(top, grown[p.index ~/ 4] + bias[p.index]);
  int partScore(Part p) => scoreAt(partOf(p));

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

  /// 最後の3ホールに入る前の通算（パーとの差）。自分、相手、[rivals] の順。親子の勝負と、0.32 までの大会の途中は空。
  List<int> start = [];

  /// 自分と相手の、1日ごとのパーとの差。最後の日は15番まで。
  List<List<int>> rounds = [];

  /// 大会に出ている、ほかの選手（[_names] の番号）。2日目で落ちた人は入らない。
  List<int> pack = [];

  /// 2日目の最後の3ホールを打つときの、予選通過の線（通算）。決勝の3ホールなら null。
  int? cut;

  /// 大会の作戦と、いまの通算（自分、相手）。
  Power? tactic;
  List<int> sums = [];

  /// 終わった大会の、全員の通算（並びは [start] と同じ。落ちた人は [missedCut]）。[_three] は、延長に入る前の自分と相手。
  List<int> ending = [], _three = [];

  /// 賞金の順位の、今年の運。年の初めに決めておき、大会のたびに順位が行ったり来たりしないようにする。
  double? fate;

  /// プロの、これまでの1年ごとの成績と、いま出る権利があるか。
  List<Season> seasons = [];
  bool seat = false;

  /// 前の年に1打目が止まった所。ホールの番号ごと。
  Map<String, Object?> marks = {};

  /// 年ごとの、自分の打数・相手の打数・自分の順位・優勝した人（0 自分、1 相手、2からは [rivalsOf]）・年・場面で選んだ答え。0.13 までの人生は打数だけ、0.22 までは年が、0.28 までは答えが無い。
  final results = <List<int>>[];
  List<String> gifts = [];
  int shots = 0, perfect = 0;

  /// プロの年の、いまの歳と、1年の何番目の大会か（0〜3）。高校とプロテストでは使わない。
  int? at;
  int leg = 0;
  int get age => at ?? now.age;

  /// プロの年か。毎年、大会が4つあり、出るか・任せるか・出ないかを選ぶ。
  bool get tour => year > 9;

  /// 物語の大会か。プロの年は、[year] の歳の、決まった1つだけ。ほかは、難しさだけ [year] の表を使う。
  bool get isStory => !tour || at == null || (age == now.age && leg == slots[year]);

  /// 引退の大会か。
  bool get finale => next == null && isStory;

  /// この年に、もう出た大会の順位。
  List<int> get places => [for (final r in results) if (r.length > 6 && r[6] == age) placeOf(r)];

  /// 年間最終戦に出られるか。前の年の賞金の順位が [finalRank] まで、または今年5位までに入った人。
  static const finalRank = 30;
  bool get finalist => places.contains(1) || seat && ((seasons.lastOrNull?.rank ?? 99) <= finalRank || places.any((p) => p < 6));

  /// 2つ目の大会からは、出るたびに疲れが1つたまる。
  bool get tiring => tour && places.isNotEmpty;

  /// 今年の相手（[foeNames] の番号）。物語の無い大会は、同い年の3人が代わる代わる。1代目の黒瀬は、22歳でやめる。
  int get foe => isStory ? now.foe : gen < 2 && age > 22 ? ((age + leg).isEven ? rivalFoe : 4) : const [rivalFoe, 3, 4][(age + leg) % 3];
  String get sky => isStory ? now.sky : _openSkies[(age + 2 * leg + gen) % _openSkies.length];

  /// 日々の出来事の時期。0 高校、1 若いプロ、2 家族ができてから。
  int get stage => tour ? (age < 30 ? 1 : 2) : stageOf(year);
  Year get now => years[year];

  /// 今年のコース（コースの番号と、打つ3ホール）。
  int get course => !isStory ? openCourse(age, leg) : _courseOf(year);
  int _courseOf(int year) => (gen > 1 ? heirCourses[gen % 2][year] : null) ?? years[year].holes.first ~/ 3;
  /// 今年の、ほかの大会の前にいるとした人生（予定を見せるときだけ使う）。
  Life on(int year, int leg) => Life.fromJson(toJson())
    ..year = year
    ..leg = leg;

  /// [age]歳の、物語の大会（[years] の番号）。無い年は null。
  int? storyAt(int age) => path.where((y) => y > 9 && years[y].age == age).firstOrNull;

  /// 物語の無い大会のコース。同じ年の物語の大会とは、重ならない。
  int openCourse(int age, int leg) {
    final story = storyAt(age), i = age * 7 + leg * 3 + gen * 5, c = _openCourses[i % _openCourses.length];
    return story != null && c == _courseOf(story) ? _openCourses[(i + 1) % _openCourses.length] : c;
  }

  List<int> get holes => [for (var i = 0; i < 3; i++) course * 3 + i];

  /// 次に通る年。引退の大会なら null。
  int? get next => path.contains(year) ? path.elementAtOrNull(path.indexOf(year) + 1) : path.firstWhere((y) => y > year);

  /// この人生で通る年。2代目からは、父の謎を追う第2章の5大会を通らない。
  List<int> get path => gen > 1 ? [for (final y in route) if (y < 14) y] : route;

  /// [gains] のどれで伸びるか。
  int get pace => _young ? 0 : age < 19 ? 1 : age < 26 ? 2 : isStory ? 1 : 3;

  /// ここまで歩いた割合（0〜1）。
  double get walked => step == Step.end ? 1 : ((age - 16 + (tour ? leg / 4 : step.index / Step.end.index)) / 30).clamp(0, 1).toDouble();
  String get name => '$family $given';
  double get power => _power(grown[0]);
  double _power(int n) => now.pow * (1 + growth[0] * n / unit);

  /// 画面に出す数字。上がるだけで、体が育っても物差しは変えない。
  int score(Power p) => scoreAt(grown[p.index]);
  static int scoreAt(int n) => min(99, 36 + n);

  /// 段。F（40未満）から、10ごとに E・D・C・B・A、90からが S。
  static int gradeOf(int score) => (score ~/ 10 - 3).clamp(0, 6);

  /// 女子の飛ぶ割合と、女子の大会のコースの長さ。
  static const herFar = .9, herTees = .92;

  /// 1打目で進む目安（ヤード）。落ちてから転がる分も入れる。
  /// [n] は飛距離、[driver] はそのうちの、ドライバーの飛び。
  int get drive => driveAt(grown[0]);
  int driveAt(int n, [int? driver]) => (214 * farOf(_power(driver ?? min(top, n + bias[0])) * ((_mods(0)['d'] as double?) ?? 1)) * (female ? herFar : 1) * fit + (n >= skillAt ? 10 : 0) + _run).round();

  static const _run = 15;

  /// 飛ぶ倍率の頭打ち（phys.js の farOf と同じ式）。
  static double farOf(double k) => k < 1.2 ? k : 1.36 - .16 * exp((1.2 - k) / .16);

  /// 輪の合う間が、伸ばす前の何倍か。
  static double tightAt(int n) => 1 + growth[1] * n / unit;

  /// 打った球の散らばり。1 で横に2度・距離に4%ほど（phys.js の WILD）。16歳は大きく、間合いが伸びると小さくなる。
  static double wildAt(int n) => 2.2 - 1.2 * n / top;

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
      if ((r.length > 8 ? r[8] : years[yearOf(i, r)].foe) != foe) continue;
      if (r[0] < r[1]) w++;
      if (r[0] > r[1]) l++;
    }
    return (w, l);
  }

  List<int>? _resultAt(int y) => results.indexed.where((e) => yearOf(e.$1, e.$2) == y && (e.$2.length < 8 || e.$2[7] == 0)).firstOrNull?.$2;

  /// その年に、相手より少ない打数だったか。同じ打数か、通っていない年は null。
  bool? beat(int y) => switch (_resultAt(y)) { final r? when r[0] != r[1] => r[0] < r[1], _ => null };

  /// その年の場面で選んだ答え。0.28 までの結果には無い。
  int? saidAt(int y) => _resultAt(y)?.elementAtOrNull(5);

  /// その年の相手の名前。
  String get foeName => foe == 0 && mother ? motherName : foeNames[foe];
  Scene get scene => sceneOf(this);

  void choose(int i) {
    said = i;
    _ready();
    final p = scene.choices[i].power;
    _up(p, _young ? 2 : 1);
    grew = ups[p.index] > 0 ? p : null;
    step = Step.home;
  }

  void _ready() {
    day = [0, 0, 0];
    gauge = trait?.id != 'stage' ? 0 : awake ? 2 : 1;
    slips = [0, 0, 0, 0];
    miss = null;
    _calm();
  }

  void _calm() {
    ups = [0, 0, 0];
    partUps = List.filled(12, 0);
  }

  /// 次の大会の前へ。物語の大会は場面から。年間最終戦は、出られる人だけ。
  void _toCup() {
    _clear();
    if (tour) fate ??= _luck();
    if (isStory) {
      step = Step.scene;
    } else if (leg == 3 && !finalist) {
      _endYear();
    } else {
      said = 0;
      grew = null;
      _ready();
      step = Step.home;
    }
  }

  void _clear() {
    start = [];
    rounds = [];
    pack = [];
    ending = [];
    cut = null;
    tactic = null;
  }

  /// この大会には出ない。
  void skip() => leg < 3 ? _next() : _endYear();
  void _next() {
    leg++;
    _toCup();
  }

  /// 高校のあいだか。
  bool get _young => year < _hardest;

  void _up(Power p, int by) {
    final n = min(by, top - grown[p.index]);
    _share(p, n);
    grown[p.index] += n;
    ups[p.index] += n;
    if (knows(p)) ult ??= p;
  }

  /// 力が [n] 伸びる分を、4つの中身に分ける。この大会で使ったもの、困ったものほど、多く伸びる。
  void _share(Power p, int n) {
    final own = Part.values.sublist(p.index * 4, p.index * 4 + 4), got = {for (final q in own) q: 0};
    int at(Part q) => partOf(q) + got[q]!;
    for (var i = 0; i < 4 * n; i++) {
      final low = own.map(at).reduce(min);
      final q = own.where((q) => at(q) < min(top, low + _apart)).reduce((a, b) => _use(b) / (got[b]! + 1) > _use(a) / (got[a]! + 1) ? b : a);
      got[q] = got[q]! + 1;
    }
    for (final q in own) {
      bias[q.index] += got[q]! - n;
      partUps[q.index] += got[q]!;
    }
  }

  /// 同じ力の中で、いちばん低いものとの差の上限。
  static const _apart = 20;

  /// この大会での、使い方と困り方。
  int _use(Part p) => 1 + switch (p) {
        Part.driver => 2 * day[0],
        Part.wind => sky == 'wind' ? 3 : 0,
        Part.slope => suit == Power.tight ? 1 : 0,
        Part.tee => 2 * slips[0],
        Part.iron || Part.pin || Part.stop => day[2],
        Part.putt || Part.read => 2 * slips[2],
        Part.chip => 1 + slips[3],
        Part.rough => 2 * slips[3],
        Part.sand => 2 * slips[1],
      };

  /// 優勝が続いた数（続けて逃していれば、2つ目から負の数）。相手の強さが、これに合わせて少し動く。
  int get heat {
    var n = 0;
    for (final r in results.reversed) {
      if (n != 0 && wonOf(r) != n > 0) break;
      n += wonOf(r) ? 1 : -1;
    }
    return (n < 0 ? n + 1 : n).clamp(-3, 3);
  }

  /// 氷室が備えてくる力。こちらの型の、1つ先。
  Power? get counter => foe != rivalFoe || style == null ? null : Power.values[(style!.index + 1) % 3];

  /// 相手の3つの力を、画面の数字で。
  List<int> get foeScores {
    final lean = _foeLeans[foe] ?? (counter == null ? const [0, 0, 0] : [for (final p in Power.values) p == counter ? 8 : -3]);
    return [for (final d in lean) (foeLevels[year]! + d + 2 * heat).clamp(36, 96)];
  }

  /// ほかの選手の名前。いま出ている人だけ。
  List<String> get rivals {
    final all = _names;
    return pack.isEmpty ? all.take(6).toList() : [for (final i in pack) all[i]];
  }

  /// 大会に出る全員の名前。はじめの6人が上手い。昔教えた小学生が、プロになって入ることがある。
  List<String> get _names {
    final all = rivalsOf(year);
    if (stage == 2 && kept.containsKey(kidDaily)) all[1] = kidOf(gen);
    final more = [for (final n in crowdNames) if (n != family) n];
    return [...all, for (var i = 0; i < crowd - 6; i++) more[(year * 17 + i) % more.length]];
  }

  double _shift(List<double> by) => heat * by[heat < 0 ? 1 : 0];

  Map<String, Object> _mods(int slot) {
    final m = {...gearOf(use[slot]).mods};
    for (final MapEntry(:key, :value) in ((awake ? trait?.awake : trait?.mods)?[slot] ?? const <String, double>{}).entries) {
      m[key] = value * (m[key] as num? ?? 1);
    }
    return m;
  }

  /// 試合に渡すクラブの効き目。くわしい力の、3つの力からの差を足す。
  Map<String, Object> _swung(int slot) {
    final m = _mods(slot), n = grown[1], tight = tightAt(partOf(const [Part.tee, Part.pin, Part.putt][slot])) / tightAt(n);
    void by(String k, double v) => m[k] = v * (m[k] as num? ?? 1);
    by('tight', tight);
    if (slot > 1) return m;
    by('d', _power(partOf(slot == 0 ? Part.driver : Part.iron)) / power);
    by('wild', wildAt(partOf(slot == 0 ? Part.tee : Part.pin)) / wildAt(n));
    by('wind', _cut(Part.wind));
    return m;
  }

  double _cut(Part p) => 1 - partCut * partOf(p) / top;

  /// 真ん中が0、ばらつきが1の乱数。
  double _luck() => (_random.nextDouble() + _random.nextDouble() + _random.nextDouble() - 1.5) * 2;

  /// その作戦で、1日に縮められる打数の目安。力・コースとの相性・選手の型から決まる。
  double edgeOf(Power p) {
    final own = (Power.values.fold(0, (a, q) => a + score(q)) + 2 * score(p)) / 5;
    return ((own - foeLevels[year]!) * .06).clamp(-1.0, .8) + (suit == p ? .4 : 0) + (style == p ? .3 : 0);
  }

  Power get suit => suits[course];

  /// キャディ。[trust] は読みの確かさ。すすめる作戦は、はじめはコースだけ、慣れるとこちらの力も見る。
  double? get trust => _trust[year];
  Power get advice => trust! < .6 ? suit : Power.values.reduce((a, b) => edgeOf(b) > edgeOf(a) ? b : a);

  /// 大会の日数。
  int get dayCount => _days[year] ?? 4;

  /// ほかの選手と相手の、1日の打数。[i] は [_names] の番号、-1 が相手。[part] は1日のうちの割合。
  int _round(int i, [double part = 1]) {
    final base = year < _hardest + 1 ? 1.5 : -1.5, top = base - heat * .1;
    return ((i < 0 ? top - .5 : i < 6 ? top + .1 * i : base + .5 + .012 * i) * part + _luck() * (i < 6 ? 1.8 : 2.4) * sqrt(part)).round();
  }

  int _mine([double part = 1]) => (((year < _hardest + 1 ? 1.5 : -1.5) - edgeBase - edgeOf(tactic!) + (stageOf(year) > 0 && !seat && year > 9 ? .25 : 0) + (hurt ? .5 : 0)) * part + _luck() * _swing[tactic!.index] * sqrt(part)).round();

  /// 大会の前の画面から進む。親子の勝負と、前の版の途中の大会は、そのまま打つ。
  bool get direct => year == 0 || card.isNotEmpty;
  void leaveHome() => step = Step.plan;

  /// 作戦を決めて、最後の3ホールの前まで進める。プロの大会は、2日目に予選通過の線がある。
  void go(Power p) {
    tactic = p;
    if (tiring) {
      hurt = hurt || tired >= tiredMax;
      tired = tired >= tiredMax ? 1 : tired + 1;
    }
    const last = 15 / 18;
    pack = [for (var i = 0; i < crowd; i++) i];
    cut = null;
    rounds = [[], []];
    final all = [for (var i = -2; i < crowd; i++) 0];
    void play(double part) {
      for (final i in pack) {
        all[i + 2] += _round(i, part);
      }
      final now = [_mine(part), _round(-1, part)];
      if (rounds[0].length > (year > 9 ? 1 : 0)) {
        // 予選のあとは、力に見合った差へ寄っていく。自分で打つ3ホールで、ひっくり返せるように
        final best = min(all[1] + now[1], pack.map((i) => all[i + 2]).reduce(min));
        now[1] -= ((all[1] + now[1] - pack.map((i) => all[i + 2]).reduce(min) - 1) * closeBy).round();
        now[0] -= ((all[0] + now[0] - best - closeAt + 2 * edgeOf(p) - heat * (heat < 0 ? .25 : .3)) * closeBy).round();
      }
      for (final (k, n) in now.indexed) {
        rounds[k].add(n);
        all[k] += n;
      }
    }

    var left = dayCount;
    if (year > 9) {
      play(1);
      play(last);
      left -= 2;
      final line = ([...all]..sort())[crowd ~/ 2];
      if (all[0] >= line) {
        // 線の外にいる。2日目の最後の3ホールは、自分で打つ
        cut = line;
        final over = all[0] - line - 1; // 線まで、あと1打以内から
        if (over > 0) {
          rounds[0].last -= over;
          all[0] -= over;
        }
        start = [all[0], all[1], for (final i in pack) all[i + 2]];
        step = Step.board;
        return;
      }
      pack = [for (final i in pack) if (all[i + 2] <= line) i];
      if (all[1] > line) {
        rounds[1].last -= all[1] - line;
        all[1] = line;
      }
    }
    for (; left > 1; left--) {
      play(1);
    }
    play(last);
    start = [all[0], all[1], for (final i in pack) all[i + 2]];
    step = Step.board;
  }

  /// [start] と、終えたホールまでの順位。良い順に、番号（0 自分、1 相手、2から [rivals]）と通算。
  List<(int, int)> get board => [for (final (i, n) in start.indexed) (i, n)]..sort((a, b) => a.$2 != b.$2 ? a.$2 - b.$2 : a.$1 - b.$1);
  int rankIn(List<(int, int)> board, int i) {
    final n = board.firstWhere((e) => e.$1 == i).$2;
    return 1 + board.where((e) => e.$2 < n).length;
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
        'holes': holes,
        if (female) 'tees': herTees,
        // 風の強さの上限（m/秒）と、足元の傾きの効き方。最初の年は弱い。measure.js も同じ式で測る
        'wind': 2 + .6 * min(year, _hardest),
        'lean': .3 + .09 * min(year, _hardest),
        'sky': sky,
        'skyText': [skyTexts[sky]!.$1, skyTexts[sky]!.$2],
        'rivals': [
          if (now.field case final f?)
            for (final (i, n) in rivals.indexed) {'name': n, 's': f + (gen > 1 ? heirField[year] ?? 0 : 0) + (pack.isEmpty || pack[i] < 6 ? .15 * (pack.isEmpty ? i : pack[i]) - _shift(fieldHeat) : .8), if (start.isNotEmpty) 'start': start[i + 2]},
        ],
        'start': start.isEmpty ? null : start.take(2).toList(),
        'cut': cut,
        'caddie': trust == null ? null : {'name': caddieName(this), 'trust': trust},
        'field': field,
        'talk': foe == 0 && mother ? motherTalk : isStory ? foeTalks[year]! : openTalks[foe],
        'memory': isStory ? memoryOf(this) : null,
        'task': taskTexts[task],
        'me': {
          'pow': power,
          if (female || fit < 1) 'far': (female ? herFar : 1) * fit,
          'tight': tightAt(grown[1]),
          'wild': wildAt(grown[1]),
          'read': min(1, growth[2] * partOf(Part.read) / unit + sageRead * sage + (carry.contains('read') ? .3 * waza['read']! : 0)),
          'near': (1 - sageNear * sage) * _cut(Part.chip),
          'lean': _cut(Part.slope),
          'arts': {for (final w in carry) w: waza[w]},
          'artNames': {for (final w in carry) w: wazaTexts[w]!.$1},
          'spin': 1 + growth[3] * partOf(Part.stop) / unit,
          for (final (k, p) in const [('touch', Part.rough), ('sandy', Part.sand)]) k: max(0, growth[4] * partOf(p) / unit + ((awake ? trait?.awakeTouch : trait?.touch) ?? 0)),
          'gear': [for (var slot = 0; slot < 3; slot++) _swung(slot)],
          'lv': [for (final n in grown) n / unit],
          if (ult case final u?) 'ult': _ultOf(u, grown[u.index] >= ultUpAt),
          'size': 1,
          'body': female ? 'girl' : 'boy',
          'shirt': (female ? const ['#c94f6d', '#7a5bb5', '#1f8f8a'] : const ['#1f5fbf', '#2a8f5f', '#c8642a'])[(gen - 1) % 3],
          'hat': '#ffffff',
          if (age >= _grey) 'hair': '#77706b',
        },
        'foe': {
          'name': foeName,
          'pow': now.foePow * (counter == Power.pow ? 1.03 : 1),
          if (foe == 0 ? mother : female) 'far': herFar,
          'tight': 1,
          'spin': counter == Power.spin ? 1.2 : 1,
          if (counter == Power.spin) 'touch': .2,
          'gear': const [{}, {}, {}],
          'slip': now.slip * (foe == 0 && gen > 1 ? .7 : 1),
          'sd': now.sd * (1 - _shift(sdHeat)) * (counter == Power.tight ? .94 : 1),
          if (_foeUlts[foe] case final u?) 'ult': _ultOf(Power.values[u], false),
          'size': foe == 0 ? 1.08 : 1,
          'body': _looks[foe].body + (female && foe > 1 ? '_f' : ''),
          'shirt': _looks[foe].shirt,
          'hat': _looks[foe].hat,
          'hair': age >= _grey ? '#8b8f97' : _looks[foe].hair,
          // 2代目からの最初の相手は、父か母になった、前の主人公
          if (foe == 0 && gen > 1) ...{'pow': 1.0, 'sd': now.sd, 'size': 1.0, 'body': mother ? 'mama' : 'papa', 'shirt': '#3c4f63', 'hair': '#77706b'},
        },
        'marks': marks,
        'gauge': gauge,
        'day': day,
        'card': card,
      };

  /// 練習場に渡す設定。[kind] は near（旗に寄せる）か out（深い芝と砂から出す）。必殺技は無し。
  Map<String, Object?> drill(String kind) {
    final m = match();
    return {...m, 'drill': kind, 'sky': 'noon', 'skyText': null, 'rivals': const [], 'start': null, 'cut': null, 'caddie': null, 'field': const [], 'talk': null, 'marks': const <String, Object?>{}, 'gauge': 0, 'card': const [], 'me': {...m['me'] as Map<String, Object?>}..remove('ult')};
  }

  /// 1ホール終わるたびに、立体の試合から届く。
  void hole(Map<String, dynamic> m) {
    card = [for (final c in m['card'] as List) List<int>.from(c as List)];
    marks = Map.of(m['marks'] as Map<String, dynamic>);
    field = [for (final f in m['field'] as List) List<int>.from(f as List)];
    sums = [for (final p in [0, 1]) (m['sum'] as List?)?[p] as int? ?? (start.elementAtOrNull(p) ?? 0) + _total(p)];
    if (card.length <= 3) _three = [...sums];
    gauge = m['gauge'] as int;
    day = List<int>.from(m['day'] as List);
    shots += m['n'] as int;
    perfect += m['perf'] as int;
    int of(String k) => m[k] as int? ?? 0;
    for (final (i, n) in [of('water'), of('sand'), of('putt') > 2 ? 1 : 0, of('save')].indexed) {
      slips[i] += n;
    }
    if (m['miss'] case final num d when d < (miss ?? 99)) {
      miss = d.toDouble();
      missAt = card.length - 1;
    }
  }

  int _total(int p) => card.fold(0, (a, c) => a + c[p]);

  /// 立体の試合が決めた順位と優勝した人を受け取る。相手と首位で並んだままなら、延長戦がまだある。
  void finish(int place, int champion) {
    if ((step != Step.home && step != Step.board) || card.length < 3 || (cut == null && champion < 2 && sums[0] == sums[1])) return;
    _close(place, champion, true);
  }

  /// 任せる。作戦はキャディのすすめ。最後の3ホールも、力どおりに計算する。首位で並んだら、延長はくじ。
  void auto() {
    go(advice);
    const part = 3 / 18;
    sums = [start[0] + _mine(part), start[1] + _round(-1, part)];
    field = [for (final i in pack) [_round(i, part)]];
    final all = [...sums, for (final (i, f) in field.indexed) start[i + 2] + f[0]], lead = all.reduce(min);
    final champion = ([for (final (i, n) in all.indexed) if (n == lead) i]..shuffle(_random)).first;
    _close(champion == 0 ? 1 : max(2, 1 + all.where((n) => n < all[0]).length), champion, false);
  }

  /// 結果の行は、打数2つ・順位・優勝した人・年・場面の答え・歳・物語の無い大会なら何番目か（1〜4。物語は0）・相手・任せたなら1。
  static bool autoOf(List<int> r) => r.elementAtOrNull(9) == 1;
  void _close(int place, int champion, bool mine) {
    if (cut case final line?) {
      (place, champion) = _weekend(line);
    } else if (start.isNotEmpty) {
      ending = [...mine && _three.length == 2 ? _three : sums, for (final (i, n) in start.skip(2).indexed) n + (field.elementAtOrNull(i) ?? const <int>[]).fold<int>(0, (a, b) => a + b)];
    }
    results.add([...start.isEmpty ? [_total(0), _total(1)] : sums, place, champion, year, said, age, isStory ? 0 : leg + 1, foe, mine ? 0 : 1]);
    met = mine && task != null && _did(task!) ? task : null;
    if (mine) task = _nextTask();
    stir = 0;
    if (mine && trait != null && !awake && _stirs(place)) stir = ++xp >= wakeAt ? 2 : 1;
    played = card;
    card = [];
    field = [];
    step = Step.result;
  }

  /// 予選通過を争ったあとの、残りの2日。落ちた人の通算は [missedCut]。通っても、優勝には届かない。
  (int, int) _weekend(int line) {
    final all = [...sums, for (final (i, n) in start.skip(2).indexed) n + (field.elementAtOrNull(i) ?? const <int>[]).fold<int>(0, (a, b) => a + b)];
    final at = 1 + all.where((n) => n < all[0]).length;
    for (final (i, n) in all.indexed) {
      all[i] = n > line ? missedCut : n + (i == 0 ? _mine(2) : _round(i == 1 ? -1 : pack[i - 2], 2));
    }
    final others = all.skip(1).toList()..sort();
    if (all[0] < missedCut) all[0] = max(all[0], others[2] + 1);
    sums = all.take(2).toList();
    ending = all;
    return (all[0] == missedCut ? at : 1 + others.where((n) => n < all[0]).length, all.indexOf(others.first, 1));
  }

  /// 最終の順位表。良い順に、番号（[board] と同じ）・通算・順位（落ちた人は null）。
  List<(int, int, int?)> get finals {
    if (ending.isEmpty || results.isEmpty) return const [];
    final r = results.last, champion = championOf(r);
    int rank(int i) => i == champion ? 1 : i == 0 ? placeOf(r) : max(2, 1 + ending.where((n) => n < ending[i]).length);
    return [for (final (i, n) in ending.indexed) (i, n, n == missedCut ? null : rank(i))]..sort((a, b) {
        final (x, y) = (a.$3 ?? missedCut * 2, b.$3 ?? missedCut * 2);
        return x != y ? x - y : a.$1 - b.$1;
      });
  }

  /// その結果の賞金（万円）。1代目の21歳までは、小さな大会しか出られない。
  int prizeOf(List<int> r) {
    if (r.length < 8 || r[6] < 20 || r[0] == missedCut) return 0;
    final purse = gen < 2 && r[6] < 22 ? 400 : r[7] == 0 && r[4] == 12 ? 50000 : r[7] == 0 && r[4] == 11 ? 20000 : r[7] == 4 || r[4] == 13 && r[7] == 0 ? 15000 : r[6] < 26 ? 5000 : 10000, p = placeOf(r);
    return max(1, (purse * (p == 1 ? .2 : .11 * pow(p - 1, -.75))).round());
  }

  /// 今年の賞金の合計（万円）。
  int get earned => results.where((r) => r.length > 6 && r[6] == age).fold(0, (a, r) => a + prizeOf(r));

  /// 今の賞金の順位と、終わったばかりの大会の前の順位。
  int get money => _rank(places);
  int get moneyWas => _rank(places.take(max(0, places.length - 1)).toList());

  bool _did(String task) => switch (task) { 'water' => slips[0] == 0, 'sand' => slips[1] == 0, 'putt' => slips[2] == 0, 'drive' => day[0] > 1, 'near' => day[2] > 1, _ => day[1] > 3 };

  /// この大会で、いちばん足りなかったこと。果たしたばかりの課題は続けない。
  String _nextTask() => const ['water', 'putt', 'sand', 'near', 'drive', 'perfect'].firstWhere((t) => t != met && !_did(t), orElse: () => met == 'perfect' ? 'near' : 'perfect');

  /// 特性に合った働きができたか。文は traitTexts の3つ目。
  bool _stirs(int place) {
    final before = results.length > 1 ? results[results.length - 2] : null;
    return switch (trait!.id) {
      'spring' => day[0] > 1,
      'clock' => day[1] > 3,
      'wrist' => day[2] > 1,
      'wind' => slips[0] == 0 && day[0] > 0,
      'mud' => slips[3] > 0,
      'calm' => slips[2] == 0,
      'stage' => card.length > 2 && card[2][0] < card[2][1],
      'grudge' => before != null && !wonOf(before) && place < placeOf(before),
      _ => !_young && place < 4,
    };
  }

  /// 差がいちばん大きかったホール（0〜2）と、その差（正なら負けた打数）。どのホールも同じなら null。
  (int, int)? get turning {
    (int, int)? at;
    for (final (i, c) in played.take(3).indexed) {
      final d = c[0] - c[1];
      if (d != 0 && (at == null || d.abs() > at.$2.abs() || (d.abs() == at.$2.abs() && (d > 0) != wonOf(results.last) && (at.$2 > 0) == wonOf(results.last)))) at = (i, d);
    }
    return at;
  }

  void leaveResult() {
    // 最後の大会のあとは、もう試合が無い
    if (finale) {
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

  /// 鍛えた年に、大会のあとで余分に伸びる分。
  int get pushUp => care != Care.push || hurt || _minor || !(isStory || age < primeEnd) ? 0 : _young ? 3 : 1;

  /// その年の2つ目からの大会か。力は、5位までに入ったときだけ1つ伸びる。
  bool get _minor => tour && places.length > 1;

  /// 力が伸びる歳の終わり。そのあとは、物語の大会でだけ伸びる。
  static const primeEnd = 30;

  /// 3つとも伸びやすさの分だけ伸び、その日の打ち方に合う力は、もう少し伸びる。伸ばした直後に保存されるので、開き直しても2度は伸びない。
  void _toGrow() {
    final p = best;
    if (p == null) return leaveGrow();
    _calm();
    final late = isStory && trait?.id == 'late', grudge = isStory && trait?.id == 'grudge' && !wonOf(results.last);
    final grows = isStory || age < primeEnd, mine = !autoOf(results.last);
    for (final q in Power.values) {
      if (grows && !_minor) _up(q, gains[pace][easeOf(q)] - (late && _young ? 1 : 0));
    }
    final by = !mine || !grows ? 0 : _young ? 2 : _minor ? (placeOf(results.last) < 6 ? 1 : 0) : pace == 2 && ups[p.index] > 0 ? 0 : 1;
    _up(p, by + (grudge ? (_young ? 3 : 1) + (awake ? _young ? 2 : 1 : 0) : 0) + (late && !_young ? awake ? 3 : 2 : 0) + pushUp);
    if (met case final t? when grows) _up(tasks[t]!, _young ? 2 : 1);
    if (ups.every((n) => n == 0)) {
      grew = null;
      return leaveGrow();
    }
    grew = p;
    step = Step.grow;
  }

  void leaveGrow() {
    if (tour) return leg < 3 ? _next() : _endYear();
    year = next!;
    if (tour) {
      at = 20;
      leg = 0;
    }
    _clear();
    leaveSeason();
  }

  /// 年が明ける。その年の成績を残して、次の歳へ。
  void _endYear() {
    _live();
    at = age + 1;
    leg = 0;
    if (at! > now.age) year = next!;
    step = Step.season;
  }

  /// 間の場面は、決まった歳にだけ出る。
  void leaveSeason() => (!tour || age == (_tellAt[year] ?? now.age)) && betweenOf(this) != null ? step = Step.between : leaveBetween();

  /// 今年の大会の順位 [mine] での、賞金の順位。力・運・権利で決まり、5位までに入るたびに上がる。
  int _rank(List<int> mine) {
    final own = Power.values.fold(0, (a, p) => a + score(p)) / 3;
    final raw = (44 - (own - foeLevels[year]! + 6) * 1.8 + (fate ?? 0) * 14 + (seat ? 0 : 10) + (age == hurtAge ? 70 : 0) + max(0, age - 40) * 2 - min(45, mine.fold(0, (a, p) => a + (p == 1 ? 25 : p < 6 ? 8 : 0)))).round().clamp(1, 140);
    return gen < 2 && age < 22 ? seatRank + (raw + 1) ~/ 2 : raw; // 第2章の最初の2年は、小さな大会だけ。まだ権利に届かない
  }

  /// 前の大会の年から、次の大会の前の年までの、プロの1年ごとの成績。賞金の順位が [seatRank] より下なら、次の年は予選会から。
  static const seatRank = 50, hurtAge = 27;
  void _live() {
    {
      final hurt = age == hurtAge, mine = places;
      fate ??= _luck();
      final rank = _rank(mine);
      fate = null;
      var wins = mine.where((p) => p == 1).length;
      if (!hurt && _random.nextDouble() < (30 - rank) / 32) wins++;
      if (rank < 4 && _random.nextBool()) wins++;
      final best = wins > 0 ? 1 : min(mine.fold<int>(99, min), 2 + rank ~/ 9 + _random.nextInt(6));
      seasons.add((age: age, cups: hurt ? 6 : (seat ? 22 : 9) + _random.nextInt(5), wins: wins, best: best, rank: rank, seat: seat));
      seat = rank <= seatRank;
    }
  }

  /// いま出てきた、間の年の成績。
  List<Season> get lately => seasons.skip(max(0, seasons.length - 5)).toList();

  /// 間の場面のあと、日々の出来事が3つ（1年ごとの第2章は2つ）。この人生でまだ出ていないものから選ぶ。
  void leaveBetween() {
    // 27歳は、けがで1年出られない
    if (tour && age == hurtAge) return _endYear();
    final all = [for (final (i, d) in dailies.indexed) if (d.$1 == stage) i]..shuffle(_random);
    // 2代目からは、親とのことを1つ。前に会った人の続きがあれば、最後に1つ
    final more = [
      ...all.where((i) => gen > 1 && heirDailies.contains(i) && !seen.contains(i)).take(1),
      ...all.where((i) => sequels.containsKey(i) && kept.containsKey(sequels[i]) && !seen.contains(i)).take(1),
    ];
    all.removeWhere((i) => sequels.containsKey(i) || heirDailies.contains(i));
    // 物語の無い年は1つだけ。プロの年は、同じ出来事をくり返さない
    final want = age != now.age ? 1 : age < 26 && tour || pace == 2 ? 2 : 3;
    asks = [...[...all.where((i) => !seen.contains(i)), if (!tour) ...all.where(seen.contains)].take(max(0, want - more.length)), ...more];
    asked = 0;
    told = null;
    step = asks.isEmpty ? Step.care : Step.daily;
  }

  Scene get daily => dailies[asks[asked]].$3;

  void answer(int i) {
    told = i;
    days.add(daily.choices[i].power.index);
    seen.add(asks[asked]);
    kept[asks[asked]] = i;
  }

  void leaveDaily() {
    told = null;
    if (++asked >= asks.length) step = Step.care;
  }

  Map<String, Object?> toJson() => {
        'gen': gen, 'mother': mother, 'elders': [for (final e in elders) [e.name, e.wins, e.cups, e.won, e.lost, e.title]], //
        'family': family, 'given': given, 'female': female, 'year': year, 'step': step.name, 'said': said, 'grown': grown, 'have': have, 'use': use, //
        'card': card, 'field': field, 'marks': marks, 'results': results, 'gifts': gifts, 'shots': shots, 'perfect': perfect,
        'ult': ult?.name, 'grew': grew?.name, 'ups': ups, 'gauge': gauge, 'day': day,
        'trait': trait?.id, 'days': days, 'asks': asks, 'asked': asked, 'told': told, 'seen': seen,
        'start': start, 'rounds': rounds, 'pack': pack, 'cut': cut, 'tactic': tactic?.name, 'sums': sums, 'seat': seat, 'seasons': [for (final s in seasons) [s.age, s.cups, s.wins, s.best, s.rank, s.seat ? 1 : 0]],
        'bias': bias, 'partUps': partUps, 'ending': ending, 'three': _three, 'fate': fate,
        'waza': waza, 'carry': carry, 'offers': offers, 'fresh': fresh, 'care': care?.name, 'tired': tired, 'trained': trained, 'hurt': hurt, 'at': at, 'leg': leg,
        'xp': xp, 'stir': stir, 'task': task, 'met': met, 'played': played, 'slips': slips, 'miss': miss, 'missAt': missAt, 'kept': kept.map((k, v) => MapEntry('$k', v)),
      };

  factory Life.fromJson(Map<String, dynamic> j) {
    final l = Life(family: j['family'] as String, given: j['given'] as String, female: j['female'] as bool)
      ..gen = j['gen'] as int? ?? 1
      ..mother = j['mother'] as bool? ?? false
      ..elders.addAll([for (final e in j['elders'] as List? ?? const []) (name: e[0] as String, wins: e[1] as int, cups: e[2] as int, won: e[3] as int, lost: e[4] as int, title: (e as List).elementAtOrNull(5) as String?)])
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
      ..told = j['told'] as int?
      ..xp = j['xp'] as int? ?? 0
      ..stir = j['stir'] as int? ?? 0
      ..task = j['task'] as String?
      ..met = j['met'] as String?
      ..played = [for (final c in j['played'] as List? ?? const []) List<int>.from(c as List)]
      ..slips = List<int>.from(j['slips'] as List? ?? const [0, 0, 0, 0])
      ..miss = (j['miss'] as num?)?.toDouble()
      ..missAt = j['missAt'] as int? ?? 0
      ..kept.addAll({for (final MapEntry(:key, :value) in (j['kept'] as Map? ?? const {}).entries) int.parse(key as String): value as int});
    List<int> ints(Object? v) => List<int>.from(v as List? ?? const []);
    l
      ..bias.setAll(0, j.containsKey('bias') ? ints(j['bias']) : List.filled(12, 0)) // 0.48 までの人生は、4つとも同じ数字から
      ..partUps = j.containsKey('partUps') ? ints(j['partUps']) : List.filled(12, 0)
      ..ending = ints(j['ending'])
      .._three = ints(j['three'])
      ..fate = (j['fate'] as num?)?.toDouble()
      ..start = ints(j['start'])
      ..rounds = [for (final r in j['rounds'] as List? ?? const []) ints(r)]
      ..pack = ints(j['pack'])
      ..cut = j['cut'] as int?
      ..tactic = Power.values.asNameMap()[j['tactic']]
      ..sums = ints(j['sums'])
      ..seat = j['seat'] as bool? ?? l.year > 10 // 0.32 までのプロは、権利を持っていたことにする
      ..seasons = [for (final s in (j['seasons'] as List? ?? const []).map(ints)) (age: s[0], cups: s[1], wins: s[2], best: s[3], rank: s[4], seat: s[5] == 1)];
    l
      ..waza.addAll(Map<String, int>.from(j['waza'] as Map? ?? const {}))
      ..carry = List<String>.from(j['carry'] as List? ?? const [])
      ..offers = List<String>.from(j['offers'] as List? ?? const [])
      ..fresh = j['fresh'] as String?
      ..care = Care.values.asNameMap()[j['care']]
      ..tired = j['tired'] as int? ?? 0
      ..trained = j['trained'] as int? ?? 0
      ..hurt = j['hurt'] as bool? ?? false
      // 0.46 までのプロの年は、物語の大会だけだった。その大会の前にいたことにする
      ..at = j.containsKey('leg') ? j['at'] as int? : l.tour ? l.now.age : null
      ..leg = j['leg'] as int? ?? slots[l.year] ?? 0;
    // 0.45 までの人生には、技が無い。通った大会の数だけ、覚えたことにする
    if (!j.containsKey('waza')) {
      for (final w in const ['slope', 'read', 'last'].take(l.results.length ~/ 3)) {
        l
          ..waza[w] = 1
          ..carry.add(w);
      }
    }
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
    if (l.step == Step.end && !l.finale) l.step = Step.result;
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
