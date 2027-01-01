import 'dart:math';

import '../text.dart';
import 'deal.dart';
import 'flair.dart';
import 'gear.dart';
import 'peer.dart';
import 'tour.dart';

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
  Year(holes: [6, 7, 8], pow: 1.0, foe: 3, sd: 48, slip: 1.2, foePow: 1.15, art: 'test', after: ('pass', 'pass'), sky: 'rain', field: -0.9, age: 19),
  Year(holes: [9, 10, 11], pow: 1.02, foe: 2, sd: 48, foePow: 1.06, art: 'caddie', after: ('win', 'walk'), sky: 'dawn', field: -0.36, known: [3], age: 23),
  Year(holes: [3, 4, 5], pow: 1.03, foe: 4, sd: 38, foePow: 1.17, art: 'house', after: ('win', 'bench'), sky: 'dusk', field: -0.75, known: [2], age: 30),
  Year(holes: [15, 16, 17], pow: 1.02, foe: 2, sd: 40, foePow: 1.1, art: 'links', after: ('win', 'walk'), sky: 'wind', field: -0.8, age: 38),
  Year(holes: [24, 25, 26], pow: 1.02, foe: 2, sd: 38, foePow: 1.09, art: 'family', after: ('farewell', 'farewell'), sky: 'snow', field: -0.9, age: 45),
  // ここから5つは、第2章（20・21・22・24・25歳）。途中保存が番号で持つので、表では後ろに足してある。通る順は [route]
  Year(holes: [27, 28, 29], pow: 1.0, foe: 3, sd: 50, slip: 1.1, foePow: 1.13, art: 'tea', after: ('win', 'walk'), sky: 'noon', field: -0.5, known: [2], age: 20),
  Year(holes: [30, 31, 32], pow: 1.01, foe: 4, sd: 50, slip: 1.1, foePow: 1.1, art: 'sunflower', after: ('win', 'night'), sky: 'wind', field: -0.42, known: [3], age: 21),
  Year(holes: [33, 34, 35], pow: 1.01, foe: 3, sd: 48, slip: 1, foePow: 1.12, art: 'bamboo', after: ('win', 'bench'), sky: 'dusk', field: -0.42, known: [], age: 22),
  Year(holes: [21, 22, 23], pow: 1.02, foe: 4, sd: 46, slip: 1, foePow: 1.13, art: 'isle', after: ('win', 'walk'), sky: 'noon', field: -0.65, known: [2], age: 24),
  Year(holes: [6, 7, 8], pow: 1.02, foe: 2, sd: 46, slip: 1, foePow: 1.08, art: 'maple', after: ('win', 'night'), sky: 'dusk', field: -0.55, known: [4], age: 25),
];

/// 人生で通る年（[years] の番号）。9 からがプロ。順は年齢のとおりで、番号の順ではない。1〜5 は、10歳から始まっていた 0.29 までの大会で、もう通らない。前に取ったカップと戦績のために、表と名前だけ残してある。
const route = [0, 6, 7, 8, 9, 14, 15, 16, 10, 17, 18, 11, 12, 13];

/// 物語の大会が、プロの1年の12大会（tour.dart）のどれに当たるか（[years] の番号 → 何番目か）。
const slots = {10: 0, 11: 8, 12: 5, 13: 11, 14: 7, 15: 6, 16: 7, 17: 6, 18: 7};

/// 0.53 までは、1年に大会が4つだった。その番号と、12のうちのどこに当たるか。
const _oldSlots4 = {10: 0, 11: 2, 12: 1, 13: 3, 14: 2, 15: 1, 16: 2, 17: 1, 18: 2}, _oldLegs = [0, 5, 8, 11];

/// 0.53 までの、物語の無い大会のコース。前の結果を読むときだけ使う。
const _openCourses = [1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15, 16, 18, 19];

/// 相手の立体の姿と、顔の絵。服と髪の色は顔の絵に合わせる。体は `assets/golf/man_<body>.js`（女子の人生では、同い年の3人に _f を付ける）。
const _looks = [
  (body: 'chichi', shirt: '#eceae2', hat: '#8d8f90', hair: '#4a4543'),
  (body: 'shota', shirt: '#f0b23c', hat: '#e5402f', hair: '#3a2f2b'),
  (body: 'himuro', shirt: '#b5323c', hat: '#ffffff', hair: '#2f3850'),
  (body: 'kurose', shirt: '#2f4a78', hat: '#2b2f3a', hair: '#2b2624'),
  (body: 'amano', shirt: '#e8b83a', hat: '#ffffff', hair: '#a8743e'),
  // 海の向こうの3人。体は、同い年の3人のものを、髪と服の色を替えて使う
  (body: 'kurose', shirt: '#2f7a4f', hat: '#f2efe6', hair: '#d9b56a'),
  (body: 'amano', shirt: '#1f8f8a', hat: '#22363a', hair: '#2b2320'),
  (body: 'himuro', shirt: '#6a4fa3', hat: '#ffffff', hair: '#a4492e'),
];
const foeArts = ['father', 'boy', 'rival', 'kurose', 'amano', 'halldor', 'ortega', 'moreau'];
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

/// 選手の型になる、3つの力。作戦・必殺技・コースとの相性に使う。数字は、[Part] の平均（[powerParts]）。
enum Power { pow, tight, spin }

/// 能力の6つの分野（飛ばす・正確さ・寄せ・パット・対応・心と体）。
enum Area {
  far, straight, short, putt, field, body;

  List<Part> get parts => Part.values.sublist(index * 6, index * 6 + 6);
}

/// 36の能力。6つずつで、[Area] の順。名前は text.dart の partTexts、試合での効き方は [Life.match]。
enum Part {
  driver, wood, hybrid, iron, short, high, //
  tee, long, pin, near, wedge, miss, //
  chip, lob, sand, rough, stop, curve, //
  tap, mid, lag, read, pace, grade, //
  wind, slope, wet, cold, woods, strange, //
  nerve, rally, chase, hold, stamina, tough;

  Area get area => Area.values[index ~/ 6];
}

/// 3つの力の、もとになる能力。
final powerParts = [Area.far.parts, [...Area.straight.parts, ...Area.putt.parts], Area.short.parts];

/// 能力を1上げるのに要る点。伸びしろ（△○◎）ごとに、0〜14・15〜29・30〜44・45〜59 の4段。
const _costs = [[8, 14, 20, 28], [6, 10, 14, 20], [4, 7, 10, 14]];

/// 練習道具がある能力の、要る点の割合。
const toolCut = .8;

/// 0.50 までの24の能力が、36のどれになるか。無かったものは、近い2つの平均。
const _from24 = [
  [0], [1], [1, 2], [2], [2], [3], //
  [4], [4, 5], [5], [5, 6], [6], [7], //
  [8], [3, 8], [9], [10], [11], [11], //
  [12], [12, 13], [13], [14], [15], [13, 15], //
  [16], [17], [18], [18], [7, 10], [19], //
  [20], [21], [21], [20], [22], [23],
];

/// 0.50 までの持ち物の枠（木・鉄・パター）。
const _oldSlots = [0, 2, 4];

/// 風・坂・寄せの散らばりが、いっぱいまで伸ばしたときに減る割合。
const partCut = .3;

/// ホームで選ぶ、月の過ごし方。練習場で打つ・任せる・出かける。
enum Act { train, trust, meet }

/// 力が [Life.unit] だけ伸びるごとの効き目。飛ぶ割合・輪の合う間・パットの道筋が見える割合・球の回転・芝や砂に負けない割合。tool/golf/ の道具もここを読む。
const growth = [.04, .09, .07, .15, .1];

/// [Life.heat] 1つごとに、相手の間合いのばらつきが縮む割合と、ほかの選手が良くなる打数（1ホール）。左が優勝の続いたとき、右が逃し続けたとき。tool/golf/measure.js もここを読む。
const sdHeat = [.07, .2], fieldHeat = [.06, .18];

/// 相手の必殺技（[Power] の番号）。最後のホールで1度だけ使う。
const _foeUlts = [null, null, 1, 0, 2, 0, 1, 2];

/// 生まれつきの特性。名前と説明は text.dart の traitTexts。[lean] があれば、その力がはじめから伸びやすい。[home] は、伸びやすい分野だけを決めるとき。
class Trait {
  const Trait(this.id, {this.lean, this.home, this.worn = const {}, this.awakeWorn = const {}, this.mods = const [{}, {}, {}], this.touch = 0, this.awake = const [{}, {}, {}], this.awakeTouch = 0});
  final String id;
  final Power? lean;
  final Area? home;
  Area? get area => home ?? (lean == null ? null : Life.leanArea(lean!));

  /// その人の全部に付く効き目と、目覚めたあと（名前は gear.dart）。
  final Map<String, double> worn, awakeWorn;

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
  Trait('wrist', lean: Power.spin, awakeTouch: .3),
  Trait('wind', mods: [{'wind': .5}, {'wind': .5}, {}], awake: [{'wind': .2}, {'wind': .2}, {}]),
  Trait('mud', touch: .35, awakeTouch: .6),
  Trait('calm', mods: [{}, {}, {'tight': 1.35}], awake: [{}, {}, {'tight': 1.8}]),
  // 必殺技が1つ（目覚めれば2つ）たまって始まる。必殺技をまだ覚えていないうちも、最後のホールで輪が合いやすい
  Trait('stage', mods: [{'last': 1.12}, {'last': 1.12}, {'last': 1.12}], awake: [{'last': 1.25}, {'last': 1.25}, {'last': 1.25}]),
  Trait('grudge'), // 優勝を逃すと、余分に伸びる
  Trait('late'), // 高校では伸びが小さく、プロになってから大きい
  // 伸びやすい分野
  Trait('green', home: Area.putt, awakeWorn: {'read': .25}),
  Trait('wild', home: Area.field, awakeWorn: {'lean': .6, 'strange': .6}),
  Trait('heart', home: Area.body, awakeWorn: {'clutch': 1.12, 'rally': 1.12}),
  // 打ち方
  Trait('ruler', mods: [{'wild': .7}, {}, {}], awake: [{'wild': .4}, {}, {}]),
  Trait('hawk', mods: [{}, {'wild': .8}, {}], awake: [{}, {'wild': .55}, {}]),
  Trait('sky', mods: [{}, {'loft': 2, 'bite': 1.25}, {}], awake: [{}, {'loft': 3, 'bite': 1.5}, {}]),
  Trait('bend', mods: [{'side': 1.4, 'wild': .85}, {'side': 1.4, 'wild': .85}, {}], awake: [{'side': 1.8, 'wild': .7}, {'side': 1.8, 'wild': .7}, {}]),
  Trait('thread', mods: [{}, {'back': .12, 'bite': 1.25}, {}], awake: [{}, {'back': .25, 'bite': 1.5}, {}]),
  Trait('swing', mods: [{'d': 1.06, 'wild': 1.2}, {}, {}], awake: [{'d': 1.1, 'wild': 1.05}, {}, {}]),
  Trait('finger', worn: {'near': .6}, awakeWorn: {'near': .35}),
  Trait('nail', worn: {'tap': 1.5}, awakeWorn: {'tap': 2}),
  Trait('bell', worn: {'lag': 1.35, 'pace': .75}, awakeWorn: {'lag': 1.7, 'pace': .5}),
  Trait('voice', worn: {'read': .2}, awakeWorn: {'read': .4}),
  // 試合のようす
  Trait('rain', worn: {'wet': 1.2, 'cold': 1.2}, awakeWorn: {'wet': 1.4, 'cold': 1.4}),
  Trait('chase', worn: {'chase': 1.15}, awakeWorn: {'chase': 1.3}),
  Trait('lead', worn: {'hold': 1.2}, awakeWorn: {'hold': 1.4}),
  Trait('bounce', worn: {'rally': 1.3}, awakeWorn: {'rally': 1.6}),
  Trait('trip', worn: {'strange': .5}, awakeWorn: {'strange': .2}),
  Trait('hill', worn: {'lean': .5}, mods: [{'wild': .85}, {'wild': .85}, {}], awakeWorn: {'lean': .2}, awake: [{'wild': .7}, {'wild': .7}, {}]),
  // 育ち方と、試合の外。dose 練習の点、play 大会の点、craft 熟練度の伸び、shop 店の値段
  Trait('early'), // 高校では伸びが大きく、そのあとは少し小さい
  Trait('study', worn: {'dose': 1.08}, awakeWorn: {'dose': 1.16}),
  Trait('battle', worn: {'play': 1.25}, awakeWorn: {'play': 1.45}),
  Trait('ride'), // 優勝すると、余分に伸びる
  Trait('craft', worn: {'craft': 1.5}, awakeWorn: {'craft': 2}),
  Trait('shop', worn: {'shop': .8}, awakeWorn: {'shop': .65}),
  Trait('tank', worn: {'cups': 1}, awakeWorn: {'cups': 2}), // 何球も打っても、疲れにくい（range.js の free）
];

/// 練習場に来る人。[kind] は duel（3球の勝負）・good（上手い球が [need] つ）・order（頼まれた球を2つ）・save（1度だけ、外しても続く）。
/// [foe] は勝負する相手の番号、[area] は勝つと伸びる分野。文は text.dart の guestTexts、進め方は range.js。
enum Guest {
  himuro('duel', 'near', 2, Area.short),
  kurose('duel', 'tee', 3, Area.far),
  amano('duel', 'putt', 4, Area.putt),
  coach('good'),
  senior('good', 'deep', null, null, 3),
  kid('order', 'near'),
  father('save');

  const Guest(this.kind, [this.place, this.foe, this.area, this.need = 2]);
  final String kind;
  final String? place;
  final int? foe;
  final Area? area;

  /// 3球のうち、できればよい数。深い芝と砂は、だれでも上手い球になりやすいので3つ。
  final int need;
}

/// 先生の特訓。場所と、そこで見る能力。いちばん低い所が、お題になる。
const _drills = {
  'tee': [Part.driver, Part.tee],
  'far': [Part.iron, Part.long, Part.pin],
  'near': [Part.wedge, Part.short, Part.near],
  'deep': [Part.rough, Part.sand],
  'slope': [Part.slope, Part.woods],
  'putt': [Part.tap, Part.mid, Part.lag, Part.read],
};

/// 特性の6つの系統（飛ばす・操る・荒れ地・空模様・勝負・体）。2つの特性の系統で、組の名前と技（text.dart の comboTexts）が決まる。
const _kins = ['spring swing ruler hawk sky', 'bend calm thread finger nail bell voice green', 'hill mud wild wrist', 'rain wind trip', 'stage grudge chase lead bounce ride battle', 'late early study tank heart clock craft shop'];
int kinOf(Trait t) => _kins.indexWhere((k) => k.split(' ').contains(t.id));

/// 組の技で伸びる能力。系統ごとに2つ。
const kinParts = [(Part.driver, Part.tee), (Part.curve, Part.pin), (Part.rough, Part.slope), (Part.wind, Part.wet), (Part.nerve, Part.rally), (Part.miss, Part.stamina)];

/// 組の番号（0〜20）から、系統2つ。
final kinPairs = [for (var a = 0; a < 6; a++) for (var c = a; c < 6; c++) (a, c)];

/// 特性どうしの組。同じ系統が2つあると同じ組になるので、重なりは除く。
List<int> mixOf(List<Trait> ts) => {
      for (final (i, a) in ts.indexed) for (final c in ts.skip(i + 1)) kinPairs.indexOf((min(kinOf(a), kinOf(c)), max(kinOf(a), kinOf(c)))),
    }.toList();

/// 生まれたときに付く特性を、1〜3個引く。[parent] があれば、2回に1回、親の特性が1つ入る。遅咲きと早咲きは、打ち消し合うので一緒には付かない。
List<Trait> drawTraits(Random r, [List<Trait> parent = const []]) {
  final all = {if (parent.isNotEmpty && r.nextBool()) parent[r.nextInt(parent.length)], ...[...traits]..shuffle(r)}.toList(), first = all.indexWhere((t) => t.id == 'late' || t.id == 'early');
  final clash = all[first].id == 'late' ? 'early' : 'late';
  return all.where((t) => t.id != clash).take(1 + r.nextInt(3)).toList();
}

/// 次の大会の課題と、果たすと伸びる力。文は text.dart の taskTexts。
const tasks = {'water': Part.tee, 'putt': Part.lag, 'sand': Part.sand, 'drive': Part.driver, 'near': Part.pin, 'perfect': Part.miss};

/// 画面に出す、相手の力の真ん中（年ごと。物差しは自分と同じ）と、人ごとの片寄り（[foeNames] の番号）。氷室だけは、こちらの型を見て変わる。
const foeLevels = {0: 44, 6: 48, 7: 52, 8: 57, 9: 62, 14: 61, 15: 62, 16: 64, 10: 66, 17: 67, 18: 68, 11: 69, 12: 71, 13: 72};
const _foeAreas = {
  0: [-6, 2, 8, 6, 2, -10],
  1: [0, 0, 0, 0, 0, 0],
  2: [0, 3, 1, 5, -6, 2],
  3: [10, 1, -3, -9, 2, -2],
  4: [2, -7, 8, 1, 0, 6],
  5: [12, -3, -5, -6, 2, 3],
  6: [-8, 4, 0, 10, -4, 0],
  7: [-3, 0, 11, 0, 3, -5],
};
/// 人ごとの、とくに強い所と弱い所。
const _foeParts = {
  0: {Part.nerve: -8, Part.driver: -4},
  2: {Part.wind: -12, Part.wet: 8, Part.nerve: 6},
  3: {Part.tap: -10, Part.driver: 4},
  4: {Part.tee: -8, Part.chip: 5, Part.wet: -8},
  5: {Part.lag: -8, Part.driver: 4},
  6: {Part.wind: -9, Part.tap: 4},
  7: {Part.stamina: -8, Part.lob: 5},
};

/// 大会の日数。書いていない年は4日間。最初の親子の勝負だけは、3ホール。
const _days = {6: 2, 7: 3, 8: 3};

/// 大会に出る、自分と相手のほかの人数。
const crowd = 98;

/// 2代目からは、1代目とコースの難しさがちがう分を、ほかの選手の強さで合わせる（正で弱く、負で強く）。
const heirField = {8: -.3, 9: -.12, 10: -.1, 11: .08, 12: -.03, 13: -.12};

/// 2代目からの、1代目とちがうコース（年 → コースの番号）。偶数の代と奇数の代で入れ替わる。無い年は `years` のまま。
/// 偶数：県予選 五重の塔、夏の全国 ラベンダー、最終テスト 滝の谷、日本一 火山、世界 古城、最終戦 氷河。
/// 奇数：竹林、ひまわり、赤い岩、紅葉の山、砂漠（最終戦は雪の山のまま）。
const heirCourses = [
  {6: 15, 8: 14, 9: 13, 11: 12, 12: 16, 13: 17},
  {6: 11, 8: 10, 9: 18, 11: 2, 12: 19},
];

/// コースごとの、ものをいう力（[placeNames] と同じ並び）。
const suits = [Power.spin, Power.pow, Power.tight, Power.spin, Power.pow, Power.tight, Power.tight, Power.spin, Power.pow, Power.spin, Power.pow, Power.tight, Power.pow, Power.tight, Power.spin, Power.tight, Power.spin, Power.tight, Power.pow, Power.pow, Power.pow, Power.spin, Power.tight, Power.tight, Power.spin, Power.pow, Power.tight, Power.spin, Power.pow, Power.tight, Power.tight, Power.spin, Power.spin, Power.pow, Power.spin, Power.tight, Power.tight, Power.spin, Power.tight, Power.pow, Power.tight, Power.pow, Power.tight, Power.tight, Power.pow, Power.spin, Power.pow, Power.tight, Power.spin, Power.pow];

/// 作戦（[Power] の番号）ごとの、1日の打数のばらつき。
const _swing = [2.4, 1.6, 1.9];

/// キャディの読みの確かさ。組んだ年が長いほど当たる。
const _trust = {6: .4, 7: .4, 8: .45, 9: .5, 14: .55, 15: .6, 16: .65, 10: .7, 17: .75, 18: .8, 11: .85, 12: 1.0, 13: 1.0};

/// 予選落ちの大会の、[Life.results] の打数。
const missedCut = 99;

/// プロの1年の成績。[seat] は、その年の大会に出る権利を持っていたか（無ければ予選会から）。
/// [tier] は舞台（0 下部・1 国内・2 世界）、[world] は年の終わりの世界ランキング（0.53 までの年は0）。出なかった年の [best] は0。
typedef Season = ({int age, int cups, int wins, int best, int rank, bool seat, int tier, int world});

/// 終わった人生のひとまとめ。
typedef Elder = ({String name, int wins, int cups, int won, int lost, String? title});

/// 技。名前と効き目は text.dart の wazaTexts、試合での効き方は phys.js の art を見る所。4つずつではなく、遠くへ4・寄せ3・パット3・心2の順。
const wazas = ['low', 'high', 'easy', 'slope', 'sand', 'dig', 'fringe', 'read', 'lag', 'short', 'back', 'last'];

/// 1年の中の、どこにいるか。draft は年の初めの日程、month はホーム（大会までの月）、home は大会の月、board は最後の3ホールの前の順位表、
/// result は大会のあと、tale は節目の会話。
enum Step { month, home, board, result, tale, end, draft }

/// 1代目のはじめの1年に、1つずつ開くもの。
enum Guide { points, shop, flair }

/// 16歳から引退まで。画面を持たない。
class Life {
  Life({required this.family, required this.given, required this.female, this.gifts = const [], Random? random}) : _random = random ?? Random() {
    // 生まれつきの伸びしろ。名前と特性で決まる。得意な分野が2つ、苦手が1つ
    final from = Random((family + given).runes.fold<int>(1, (a, c) => a * 31 + c & 0xffffff)), order = [...Area.values]..shuffle(from);
    final lean = [for (final a in order) if (easy(a)) a];
    order
      ..removeWhere(easy)
      ..insertAll(0, lean);
    for (final (i, a) in order.indexed) {
      _bless(a, i < max(2, lean.length) ? const [2, 2, 2, 1, 1, 1] : i < 5 ? const [2, 1, 1, 1, 1, 0] : const [1, 1, 1, 0, 0, 0], from);
    }
    for (final a in lean) {
      _raise(a, born);
    }
  }

  void _bless(Area a, List<int> marks, Random from) {
    for (final (i, t) in ([...marks]..shuffle(from)).indexed) {
      talents[a.index * 6 + i] = t;
      skills[a.index * 6 + i] = max(skills[a.index * 6 + i], 2 * t);
    }
  }

  void _raise(Area a, int by) {
    for (final p in a.parts) {
      skills[p.index] = min(top, skills[p.index] + by);
    }
  }

  static Area leanArea(Power p) => const [Area.far, Area.straight, Area.short][p.index];

  final String family, given;
  final bool female;
  final Random _random;
  /// 何代目か。2代目からは、最初の相手が親になる。
  int gen = 1;

  /// 生まれつきの特性。
  List<Trait> gifts;

  /// 特性ごとの、合った働きをした大会の数。[wakeAt] で目覚める。[stirred] は、この大会で合った働きをした特性。
  final xp = <String, int>{};
  List<Trait> stirred = [];
  static const wakeAt = 2;

  /// 練習で、合った打ち方を決めた数。[repsFor] たまるごとに、大会1回分として [xp] に入る。1つだけの人（一途）は、早い。
  final reps = <String, int>{};
  bool get sole => gifts.length == 1;
  int get repsFor => sole ? 6 : 10;

  /// 伸びやすい打ち方の、伸びの増え方。1つだけの人は、大きい。
  double fitRate(Trait t) => (sole ? .7 : .4) + (awake(t) ? .25 : 0);

  /// 組の番号。[alias] は名乗っている組、[mixes] はもうひらめいた組の技、[mixed] は前の伸びでひらめいた分、[woke] は前の練習で目覚めた特性。
  List<int> get combos => mixOf(gifts);
  int? alias;
  int? get combo => combos.contains(alias) ? alias : combos.firstOrNull;
  final mixes = <int>[];
  List<int> mixed = [];
  List<Trait> woke = [];

  /// 組の技で、能力1つに付く分。組が多い人は、広く浅く。
  int get mixUp => const [4, 4, 3, 2][combos.length];

  /// 両方が目覚めた組の技がひらめく。系統の能力が伸び、その分は「伸ばせる量」を使わない。
  void _mix() {
    mixed = [for (final c in mixOf([...gifts.where(awake)])) if (!mixes.contains(c)) c];
    for (final c in mixed) {
      mixes.add(c);
      final (a, b) = kinPairs[c];
      final add = List.filled(36, 0);
      for (final k in [a, b]) {
        for (final p in [kinParts[k].$1, kinParts[k].$2]) {
          add[p.index] = min(top - at(p), add[p.index] + mixUp);
        }
      }
      wide += weightOf(add);
      for (final p in Part.values) {
        skills[p.index] += add[p.index];
      }
    }
  }
  bool awake(Trait t) => (xp[t.id] ?? 0) >= wakeAt;

  /// 特性 [id] の段。0 無い・1 ある・2 目覚めた。
  int _gift(String id) => gifts.any((t) => t.id == id) ? ((xp[id] ?? 0) >= wakeAt ? 2 : 1) : 0;

  /// 次の大会の課題（[tasks]）と、この大会で果たした課題。
  String? task, met;

  /// 終わったばかりの大会の、ホールごとの打数（自分、相手）。延長も入る。
  List<List<int>> played = [];

  /// この大会で起きたこと。池・砂・3回以上かかったパットのホール・深い芝や砂からの寄せ。
  List<int> slips = [0, 0, 0, 0, 0];

  /// 入らなかった1打の、いちばん近い残り（ヤード）と、そのホール（0〜2。延長は3から）。
  double? miss;
  int missAt = 0;

  /// 前に会った人（いまは、教えた小学生の kidDaily だけ。0.65 までは、出来事の答えも入っている）。
  final kept = <int, int>{};

  /// 日々の出来事で選んだ力（[Power] の番号）。古い順。新しい [_recent] 個だけが、伸びやすさに効く。
  List<int> days = [];
  static const _recent = 9;


  /// 覚えた技（[wazas] の名前 → 1 覚えた・2 極めた）、その打ち方を練習で決めた数、大会へ持っていく技、いま覚えたばかりの技。
  final waza = <String, int>{}, hits = <String, int>{};
  List<String> carry = [];
  String? fresh;
  static const carryMax = 3, artNeed = [6, 16];

  /// たまった疲れ、けがをしているか、飛ばす力か体に点を振った回数。
  int tired = 0, trained = 0;
  bool hurt = false;
  static const tiredMax = 3;

  /// 34歳から、飛ぶ割合が毎年少しずつ落ちる。鍛えてきた人ほど、遅い。
  static const slowAt = 33;
  double get faded => max(0, age - slowAt) * .006 * max(.4, 1 - .02 * trained);

  /// 年の功（0〜1）。30歳から、パットの道筋が長く見え、寄せが散らばらなくなる。
  double get sage => (max(0, age - 30) / 15).clamp(0, 1).toDouble();
  static const sageRead = .25, sageNear = .4;

  /// 衰えとけがで残る、飛ぶ割合。
  double get fit => (1 - faded) * (hurt ? 1 - hurtLoss(at(Part.tough)) : 1);

  /// 大会までの月（1〜12）と、いま何番目か。[did] は、前の月にしたこと。
  List<int> get months => monthsOf(this);
  int slot = 0;
  Act? did;

  /// 伸ばせる量が残り少ないほど、伸びはゆっくりになる（急に止まらないように）。
  double get _ease => sqrt((room / (cap * .08)).clamp(0, 1));

  /// 練習を任せた月に入る点。自分で打てば、出来しだいで変わる。会いに行った先でも、これだけ伸びる。
  int get dose => ((_young || !tour ? 46 : age < 26 ? 28 : age < 31 ? 25 : 20) *
          _ease *
          _worn('dose') *
          (_young ? const [1, 1.2, 1.3][_gift('early')] : const [1, 1.1, 1.2][_gift('late')] * const [1, .95, 1][_gift('early')]))
      .round();

  /// 練習場の途中（中身は range.js の R）。まだ打っていなければ null。
  Map<String, dynamic>? range;

  /// 練習で入った点の、まだ能力1つ分に足りない残り。
  final seeds = List.filled(36, 0.0);

  /// 能力を [n] から1つ上げると減る、伸ばせる量。画面の 60・80・90 から重くなる。
  static int weightAt(int n) => n < 24 ? 1 : n < 44 ? 2 : n < 54 ? 3 : 5;
  int weightOf(List<int> add) => [for (final p in Part.values) for (var i = 0; i < add[p.index]; i++) weightAt(at(p) + i)].fold(0, (a, b) => a + b);

  /// 伸ばせる量の合計。体が育つ・年を重ねる・勝つ・特性が目覚めると広がる。[wide] は、0.63 までの人生に足す分。
  int get cap {
    final grew = [for (final y in const [0, 6, 7, 8]) if (y < year || y == year && results.isNotEmpty && yearOf(results.length - 1, results.last) == y) _bodyBase(y)].fold<int>(0, (a, b) => a + b);
    return 160 + 36 * grew + 20 * (age - 16) + 8 * min<int>(20, results.where(wonOf).length) + (gifts.isEmpty ? 0 : 120 * gifts.where(awake).length ~/ gifts.length) + //
        (_gift('early') > 0 ? 60 : 0) + (_gift('late') > 0 ? 5 * max<int>(0, age - 20) : 0) + wide;
  }
  int wide = 0;
  int get _used => [for (final n in skills) for (var i = 0; i < n; i++) weightAt(i)].fold(0, (a, b) => a + b);
  int get room => max(0, cap - _used);

  /// 高校のあいだに、体が育って全部の能力に付く分。
  static int _bodyBase(int y) => switch (y) { 0 => 5, 6 || 7 => 6, 8 => 2, _ => 0 };
  int _bodyAt(int y) => _bodyBase(y) + (y >= _hardest ? 0 : _gift('early') > 0 ? 1 : _gift('late') > 0 ? -1 : 0);

  /// 付けている持ち味と、めざしている持ち味。
  List<String> flair = [];
  String? aim;
  int flairLv(String id) => flairLevel(flairOf(id), skills);

  /// 前の伸びで、身についたか、極まった持ち味。
  List<String> get freshFlair => [for (final f in flairs) if (flairLevel(f, skills) > flairLevel(f, was)) f.id];

  /// 持ち味 [f] の次の段まで、[p] に足りない分。
  int flairLack(Flair f, Part p) => max(0, flairAt[min(1, flairLevel(f, skills))] - at(p));
  bool aims(Part p) => aim != null && flairOf(aim!).parts.contains(p) && flairLack(flairOf(aim!), p) > 0;

  /// 付ける・外す。いっぱいなら、先に付けたほうと入れ替わる。まだ身についていなければ、めざす。
  void setFlair(String id) {
    if (flairLv(id) == 0) {
      aim = aim == id ? null : id;
    } else if (!flair.remove(id)) {
      if (flair.length >= flairMax) flair.removeAt(0);
      flair.add(id);
    }
  }

  void _fit() {
    for (final f in flairs) {
      if (flair.length < flairMax && !flair.contains(f.id) && flairLevel(f, skills) > 0) flair.add(f.id);
    }
    if (aim != null && flairLv(aim!) > 0) aim = null;
  }

  /// まだ振っていない点。
  int pts = 0;

  /// 生まれつきの特性で伸びやすい分野は、少ない点で上がる。
  bool easy(Area a) => gifts.any((t) => t.area == a);
  static const leanCut = .75;

  /// 能力 [p] が [n] のとき、1つ上げるのに要る点。伸びしろ・練習道具・コーチ・特性で変わる。
  int costOf(Part p, [int? n]) {
    final base = _costs[talents[p.index]][min(3, (n ?? at(p)) ~/ 15)], tool = have.any((id) => id.startsWith('t') && gearOf(id).parts.contains(p)), c = coach;
    return max(1, (base * (tool ? toolCut : 1) * (c != null && c.$1 == p.area ? coaches[c.$2].$2 : 1) * (easy(p.area) ? leanCut : 1)).round());
  }

  /// [add] のとおりに上げるのに要る、全部の点。
  int priceOf(List<int> add) => [for (final p in Part.values) for (var i = 0; i < add[p.index]; i++) costOf(p, at(p) + i)].fold(0, (a, b) => a + b);

  /// おまかせの振り方。[a] があれば、その分野の中だけ。次のコースで要るもの・前の大会で困ったもの・少ない点で上がるものが先。
  /// [on] は、もう振ることにした分。答えには、それも入る。
  List<int> suggest(int pts, [Area? a, List<int>? on]) => _deal(a?.parts ?? Part.values, pts - (on == null ? 0 : priceOf(on)), _need, on);

  /// 持っている点を振る。[add] は、能力ごとに上げる数。足りないとき、上限をこえるときは、振らない。
  bool spend(List<int> add) {
    final price = priceOf(add);
    if (price > pts || weightOf(add) > room || Part.values.any((p) => add[p.index] < 0 || at(p) + add[p.index] > top)) return false;
    if (price == 0) return true;
    pts -= price;
    _shape(add);
    _gain(add);
    return true;
  }

  /// いちばん多く使った力が、選手の型になっていく。
  void _shape(List<num> by) {
    final to = [for (final parts in powerParts) parts.fold<num>(0, (a, p) => a + by[p.index])], most = to.reduce(max);
    if (most > 0) days.add(to.indexOf(most));
    if ([...Area.far.parts, ...Area.body.parts].any((p) => by[p.index] > 0)) trained++;
  }

  /// 自分で打った月を終える。[range] の点を能力に替え、ひらめいた技を覚える。
  void practice() {
    final r = range;
    if (r == null || (r['marks'] as List).length < 3) return;
    final balls = (r['marks'] as List).length, by = List.filled(36, 0.0);
    for (final part in [r['sure'], r['pot']]) {
      for (final MapEntry(:key, :value) in (part as Map).entries) {
        by[Part.values.byName(key as String).index] += (value as num).toDouble();
      }
    }
    woke = [];
    for (final MapEntry(:key, :value) in (r['fits'] as Map? ?? const {}).entries) {
      final t = gifts.firstWhere((t) => t.id == key);
      if (awake(t)) continue;
      reps[t.id] = (reps[t.id] ?? 0) + (value as int);
      while (!awake(t) && reps[t.id]! >= repsFor) {
        reps[t.id] = reps[t.id]! - repsFor;
        xp[t.id] = (xp[t.id] ?? 0) + 1;
      }
      if (awake(t)) woke.add(t);
    }
    hits.addAll(Map<String, int>.from(r['hits'] as Map));
    fresh = null;
    for (final id in List<String>.from(r['arts'] as List)) {
      waza[id] = min(2, (waza[id] ?? 0) + 1);
      if (carry.length < carryMax && !carry.contains(id)) carry.add(id);
      fresh = id;
    }
    if (joined) _hosted(r, by);
    _shape(by);
    _feed(by);
    _mix();
    final felt = (balls - (r['free'] as num? ?? 0)).floor(); // 続けても疲れない球は、数えない
    balls > 3 ? tired = min(tiredMax, tired + (felt > 6 ? 2 : felt > 4 ? 1 : 0)) : _rest();
    if (visited case (Guest.senior, true) when joined) tired = 0;
    _pass(joined ? Act.meet : Act.train);
  }

  /// 点を能力へ。伸ばせる量が足りなければ、そこで止まる。
  void _feed(List<double> by) {
    final got = List.filled(36, 0);
    var left = room;
    for (final p in [...Part.values]..sort((a, b) => by[b.index].compareTo(by[a.index]))) {
      seeds[p.index] += by[p.index];
      for (var n = at(p); by[p.index] > 0; n++) {
        final cost = n < top ? costOf(p, n) : 0;
        if (n >= top || weightAt(n) > left) {
          seeds[p.index] = 0;
          break;
        }
        if (seeds[p.index] < cost) break;
        seeds[p.index] -= cost;
        left -= weightAt(n);
        got[p.index]++;
      }
    }
    _gain(got);
  }

  /// この月は任せる。分野 [a] だけを決める。
  void entrust(Area a) {
    woke = [];
    mixed = [];
    final got = _deal(a.parts, dose, _need);
    pts += dose - priceOf(got);
    _shape(got);
    _gain(got);
    fresh = null;
    _rest();
    _pass(Act.trust);
  }

  bool get spent => tired >= tiredMax;
  void _rest() {
    tired = max(0, tired - 2);
    hurt = false;
  }

  /// 所持金（万円）、物ごとに自分で打った数、体のケアを受けた歳、コーチ（担当の分野・段）と、契約した歳。
  int cash = pocket;
  final used = <String, int>{};

  /// この大会で、熟練度が上がった物。
  List<String> rose = [];
  int? careAt, coachAt;
  (Area, int)? hired;
  (Area, int)? get coach => coachAt == age ? hired : null;

  /// はじめの所持金と、高校とプロテストまでの、1か月のおこづかい。
  static const pocket = 5, allowance = 2;

  int levelOf(String id) => masteryOf(gearOf(id), used[id] ?? 0);

  /// クラブごとの歩み：[大会の数, 優勝の数, いちばんの1打]。1打は、ドライバーと長いクラブが飛んだ距離、アイアンとウェッジが旗までの残り、パターが入れた長さ（ヤード）。
  final feats = <String, List<num?>>{};

  /// 相棒に付けた名前と、前に使っていた人（古い順）。
  final nicks = <String, String>{}, owners = <String, List<String>>{};
  String gearName(String id) => nicks[id] ?? gearOf(id).name;
  bool canName(String id) => gearOf(id).slot < 5 && levelOf(id) >= masteryMax;

  void _feat(String id, num v) {
    final f = feats[id] ??= [0, 0, null], less = const [2, 3].contains(gearOf(id).slot);
    if (f[2] == null || (less ? v < f[2]! : v > f[2]!)) f[2] = v;
  }

  /// 今年の契約の話と、結んだ契約、進み具合。[paid] は、終わったばかりの大会で入った契約のお金。
  List<Deal> talks = [];
  Deal? deal;
  int dealt = 0, paid = 0;
  bool get dealOn => deal != null && use.contains(deal!.gear);
  void sign(Deal d) {
    deal = d;
    dealt = 0;
    talks = [];
    cash += d.fee;
  }

  /// 契約の進み。果たしたら、残りのお金が入る。
  void _count(int n) {
    final d = deal;
    if (d == null || n == 0 || !dealOn || dealt >= d.need) return;
    dealt = min(d.need, dealt + n);
    if (dealt < d.need) return;
    cash += d.bonus;
    paid = d.bonus;
  }

  /// 案内を読んだもの。
  final guided = <Guide>{};

  /// もう使えるか。2代目からは、はじめから全部。
  bool opens(Guide g) => gen > 1 || guided.contains(g) || switch (g) {
        Guide.points => true,
        Guide.shop => results.length > 1,
        Guide.flair => results.length > 2 || results.length > 1 && slot > 1 || flairs.any((f) => flairLevel(f, skills) > 0),
      };

  /// ホームで案内する、開いたばかりのもの。
  Guide? get guide => gen > 1 ? null : Guide.values.where((g) => !guided.contains(g) && opens(g)).firstOrNull;

  /// 攻略帳。ホールの番号 → [回った数, いちばん良い打数（分からなければ0）]。子に、そのまま渡る。
  final book = <int, List<int>>{};
  int bookAt(int hole) => book[hole]?[0] ?? 0;

  /// 試合の流れ（-3〜3）と、この大会で深呼吸を使ったか。
  int flow = 0;
  bool breathed = false;

  /// 池に入れたホール（ホールの番号 → 回数）。
  final ponds = <int, int>{};

  /// 店の値段。
  int costFor(Gear g) => (g.price * _worn('shop')).round();

  /// 店で買う。クラブや身につける物は、そのまま使う。
  bool buy(String id) {
    final g = gearOf(id);
    if (have.contains(id) || costFor(g) > cash) return false;
    cash -= costFor(g);
    have.add(id);
    if (g.slot < kitSlots) use[g.slot] = id;
    return true;
  }

  bool get canCare => careAt != age && tired > 0 && cash >= carePrice;
  void care() {
    if (!canCare) return;
    cash -= carePrice;
    careAt = age;
    tired--;
  }

  /// コーチと、今年いっぱいの契約をする。
  bool hire(Area a, int tier) {
    if (coach != null || coaches[tier].$1 > cash) return false;
    cash -= coaches[tier].$1;
    hired = (a, tier);
    coachAt = age;
    return true;
  }

  /// 来ている人（いなければ null）と、いっしょに打つことにしたか。
  Guest? guest;
  bool joined = false;

  /// 会った回数・勝った回数・前に勝ったか（1 か 0）。鍵は [bondOf]。小学生だけは、年がたつと別の子になる。
  final bonds = <String, List<int>>{};
  String bondOf(Guest g) => g == Guest.kid ? '${g.name}$stage' : g.name;

  /// 前の月にいっしょに打った人と、勝ったか。
  (Guest?, bool) visited = (null, false);

  /// 先生が見る、いちばん低い所。
  String get weakSpot {
    double of(String k) => _drills[k]!.fold(0, (a, p) => a + at(p)) / _drills[k]!.length;
    return _drills.keys.reduce((a, c) => of(c) < of(a) ? c : a);
  }

  bool _comes(Guest g) => switch (g) {
        Guest.himuro || Guest.kurose || Guest.amano => (!tour || peersAt(age).contains(g.foe)) && !(gen < 2 && g == Guest.himuro && age > 19 && age < 23), // 1代目の20〜22歳は、氷室と気まずい
        Guest.father => gen > 1 || age < 21 || age > 24, // 1代目の21〜24歳は、家に帰らない
        Guest.senior => tour,
        _ => true,
      };

  /// この月のごほうび。[by] は能力ごとの点。
  void _hosted(Map<String, dynamic> r, List<double> by) {
    final g = guest!, won = r['won'] == true, old = bonds[bondOf(g)] ?? [0, 0, 0];
    bonds[bondOf(g)] = [old[0] + 1, old[1] + (won ? 1 : 0), won ? 1 : 0];
    visited = (g, won);
    if (g == Guest.kid && stage == 0) kept[kidDaily] = 1;
    if (!won) return;
    final parts = g.area?.parts ?? (g == Guest.coach ? _drills[weakSpot]! : const <Part>[]);
    // 散らすと見えないので、いちばん低い1つに集める
    if (parts.isNotEmpty) by[parts.reduce((a, c) => at(c) < at(a) ? c : a).index] += dose * .5;
    if (g == Guest.kid) {
      for (final w in wazas) {
        hits[w] = (hits[w] ?? 0) + 2;
      }
    }
  }

  void _pass(Act a) {
    digest = [];
    did = a;
    range = null;
    if (!tour) cash += allowance;
    slot++;
    guest = null;
    joined = false;
    if (slot < months.length) {
      _invite();
      step = Step.month;
    } else {
      _arrive();
    }
  }

  /// 5か月に3か月は、だれかが練習場に来ている。同じ人は続けて来ない。
  void _invite() {
    joined = false;
    final all = [for (final g in Guest.values) if (g != visited.$1 && _comes(g)) g];
    guest = _random.nextDouble() < .6 ? all[_random.nextInt(all.length)] : null;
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
    int of(Power q) => 1 + near.where((d) => d == q.index).length + gifts.where((t) => t.lean == q).length;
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
  factory Life.heirOf(Life parent, {required String given, required bool female, String? club, String? art, List<Trait> gifts = const []}) {
    final l = Life(family: parent.family, given: given, female: female, gifts: gifts)
      ..gen = parent.gen + 1
      ..mother = parent.female
      ..elders.addAll([...parent.elders, parent.story]);
    for (final t in gifts) {
      if (parent.gifts.contains(t) && parent.awake(t)) l.xp[t.id] = 1; // 親が目覚めていれば、あと1回
    }
    l
      .._bless(parent.pride, const [2, 2, 2, 1, 1, 1], Random(parent.gen))
      .._raise(parent.pride, gift);
    if (art != null) {
      l.waza[art] = 2;
      l.carry.add(art);
    }
    l.book.addAll({for (final MapEntry(:key, :value) in parent.book.entries) key: [...value]});
    if (club != null) {
      if (!l.have.contains(club)) l.have.add(club);
      l.use[gearOf(club).slot] = club;
      if (parent.used[club] case final n?) l.used[club] = n;
      if (parent.feats[club] case final f?) l.feats[club] = [...f];
      if (parent.nicks[club] case final n?) l.nicks[club] = n;
      l.owners[club] = [...?parent.owners[club], parent.name];
    }
    return l;
  }

  /// いちばん得意な分野。子に少し伝わる。
  Area get pride => Area.values.reduce((a, b) => areaOf(b) > areaOf(a) ? b : a);

  /// 子に渡る力と、特性ではじめから伸びている力。
  static const gift = 6, born = 4;

  /// 同じくらいの力の選手より、1日に縮められる打数。難しさは、ここと years の表で合わせる。
  static const edgeBase = .6;

  /// 予選のあとに寄っていく、首位との差と、1日に寄る割合。
  static const closeAt = 3.2, closeBy = .4, proEase = .8;

  /// 相手が寄っていく、ほかの選手の首位との差。1 のころは、最後の3ホールの前に平均3打うしろで、相手はほとんど優勝しなかった（3％）。
  /// 高校は 1 のままで14％ほど勝つ。プロは近づけた分だけ、自分も [proEase] 寄せて、優勝の割合を保つ。
  static const foeAt = -1.5;

  /// 物語の無い大会で、首位との差と、ほかの選手の3ホールに足す分。舞台ごとの分（[gap]）は、このほかに足す。
  static const openFar = 1.5, openField = .28;

  /// 日本一・風の世界選手権・年間最終戦は、物語の大会でも、同じ格の大会に近い強さにする。
  static const _storyFar = {11: .5, 12: 2.2, 13: 1.4};
  double get _far => isStory ? _storyFar[year] ?? 0 : openFar + .3 * gap;
  double get _deep => isStory ? .2 * _far : openField + .08 * gap;

  /// いちばん得意な力。
  Power get forte => Power.values.reduce((a, b) => grown[b.index] > grown[a.index] ? b : a);

  /// 子にゆずれるクラブ。使いこんだ順。はじめから持っている物は、熟練度が上がっていれば入る。
  List<String> get heirlooms => [for (final (_, id) in ([for (final (i, id) in have.indexed) if (gearOf(id).slot < 5 && (gearOf(id).price > 0 || levelOf(id) > 1)) (i, id)]..sort((a, b) => levelOf(a.$2) != levelOf(b.$2) ? levelOf(b.$2) - levelOf(a.$2) : a.$1 - b.$1))) id].take(8).toList();
  int year = 0;
  Step step = Step.tale;

  /// 節目の会話が、大会のあとのものか（大会の前なら false）。
  bool past = false;

  /// 36の能力（[Part] の順）。画面の数字は [scoreAt]。[talents] は伸びしろ（0 △・1 ○・2 ◎）で、少ない点で上がるかどうか。上限は、どれも [top]。[was] は、前の伸びの前の値。
  final skills = List.filled(36, 0), talents = List.filled(36, 1);
  List<int> was = List.filled(36, 0);
  int at(Part p) => skills[p.index];
  int upOf(Part p) => max(0, skills[p.index] - was[p.index]);
  int partScore(Part p) => scoreAt(at(p));

  static int _mean(Iterable<Part> parts, List<int> of) => (parts.fold(0, (a, p) => a + of[p.index]) / parts.length).round();
  int areaOf(Area a) => scoreAt(_mean(a.parts, skills));
  int areaWas(Area a) => scoreAt(_mean(a.parts, was));

  /// 3つの力。36の能力のうち、その力の、いちばん良い半分から決まる（得意をみがいた人が、強く見えるように）。
  List<int> get grown => [for (final parts in powerParts) _best(parts, skills)];
  List<int> get grownWas => [for (final parts in powerParts) _best(parts, was)];
  static int _best(List<Part> parts, List<int> of) => _mean(([...parts]..sort((a, b) => of[b.index] - of[a.index])).take(parts.length ~/ 2), of);

  /// 力の上限と、[growth] の1回ぶん。
  static const top = 60, unit = 8;

  /// 力がここに届くと、いつも効く技・必殺技・必殺技の強い形を覚える（画面の 60・64・82）。
  static const skillAt = 24, ultAt = 28, ultUpAt = 46;

  /// 使う必殺技。まだ無ければ null。
  Power? ult;

  /// 会心でたまる必殺技（3で使える）と、その日の良かったこと。大会ごとに0から。
  int gauge = 0;
  List<int> day = [0, 0, 0];
  final have = [..._first], use = [..._first];
  static const _first = ['d0', 'w0', 'i0', 'g0', 'p0', 'b0', 's0'];

  /// 大会の途中の、ホールごとの打数（自分、相手）。
  List<List<int>> card = [];

  /// ほかの選手の、ホールごとのパーとの差。立体の試合が決めて、1ホール終わると届く。
  List<List<int>> field = [];

  /// ホールの途中（旗・風・2人の球と打数・飛んでいる球）。1打ごとに届き、そのホールが終わると消える。中身は game.js の keep だけが読み書きする。
  Map<String, dynamic>? mid;

  /// 大会を打っている途中か。
  bool get midway => card.isNotEmpty || mid != null;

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
  int shots = 0, perfect = 0;

  /// 今年の舞台（0 下部・1 国内・2 世界）と、12大会の予定（tour.dart の off・leave・self）。
  int tier = 0;
  List<int> plans = [];

  /// 世界ランキングの点。少しずつ減る（1年で7割）。[called] は、今年メジャーに呼ばれているか。[invite] は、優勝でもらった招待が続く歳。
  double wp = 0;
  bool called = false;
  int invite = 0;

  /// 任せて終わった大会の、[results] の番号。ホームで見せるまで残る。
  List<int> digest = [];

  /// プロの年の、いまの歳と、1年の何番目の大会か（0〜11）。高校とプロテストでは使わない。
  int? old;
  int leg = 0;
  int get age => old ?? now.age;

  /// プロの年か。毎年、大会が12あり、年の初めに、自分で打つ・任せる・出ないを決める。
  bool get tour => year > 9;

  /// 物語の大会か。プロの年は、[year] の歳の、決まった1つだけ。ほかは、難しさだけ [year] の表を使う。
  bool get isStory => !tour || old == null || (age == now.age && leg == slots[year]);

  /// 引退の大会か。
  bool get finale => next == null && isStory;

  /// この年に、もう出た大会の順位。
  List<int> get places => [for (final r in results) if (r.length > 6 && r[6] == age) placeOf(r)];

  /// 年間最終戦に出られるか。前の年に同じ舞台で [finalRank] まで、または今年5位までに入った人。
  static const finalRank = 30;
  bool get finalist => places.any((p) => p < 6) || seasons.lastOrNull?.tier == tier && seasons.last.rank <= finalRank;

  /// 体力の分だけは、出ても疲れない。そのあとは、出るたびに疲れが1つたまる。
  bool get tiring => tour && loaded + loadOf(kind) > restLoad;

  int restCups([int? n]) => freeCups(n ?? at(Part.stamina)) + _worn('cups', 0).round();

  /// 今年の相手（[foeNames] の番号）。物語の無い大会は、同い年の3人のうち、出ている人が代わる代わる（peer.dart）。
  int get foe => isStory ? now.foe : cupAt(leg).foe;
  List<int> get peersNow => peersAt(age);
  String get sky => isStory ? now.sky : cupAt(leg).sky;

  /// 同じ表を使う大会のあいだの、強さのちがい。物語の大会は0。表は、22歳までが下部、そのあとは国内の強さ。
  double get gap => isStory ? 0 : _gapOf(kind);
  double _gapOf(Kind k) => k.hard - (const {14, 15, 16}.contains(year) ? 0 : 1);

  /// 相手とほかの選手の、力の真ん中（画面の数字）。
  int get level => foeLevels[year]! + (6 * gap).round();
  int cupLevel(Cup c) => foeLevels[year]! + (c.story ? 0 : (6 * _gapOf(c.kind)).round());

  /// 日々の出来事の時期。0 高校、1 若いプロ、2 家族ができてから。
  int get stage => tour ? (age < 30 ? 1 : 2) : stageOf(year);
  Year get now => years[year];

  /// 今年のコース（コースの番号と、打つ3ホール）。
  int get course => !isStory ? cupAt(leg).course : courseOf(year);

  /// 今年のコースを、この人生で打つのが初めてか。
  bool get firstTime => !results.any((r) => courseIn(r) == course);
  /// その結果の、コースの番号。
  int courseIn(List<int> r) => r.length > 11 ? r[11] : r.length > 7 && r[7] > 0 ? openCourse(r[6], r[7] - 1) : courseOf(yearOf(0, r));
  int courseOf(int year) => (gen > 1 ? heirCourses[gen % 2][year] : null) ?? years[year].holes.first ~/ 3;
  /// 今年の、ほかの大会の前にいるとした人生（予定を見せるときだけ使う）。
  Life on(int year, int leg) => Life.fromJson(toJson())
    ..year = year
    ..leg = leg;

  /// [age]歳の、物語の大会（[years] の番号）。無い年は null。
  int? storyAt(int age) => path.where((y) => y > 9 && years[y].age == age).firstOrNull;

  /// 0.53 までの、物語の無い大会のコース。
  int openCourse(int age, int leg) {
    final story = storyAt(age), i = age * 7 + leg * 3 + gen * 5, c = _openCourses[i % _openCourses.length];
    return story != null && c == courseOf(story) ? _openCourses[(i + 1) % _openCourses.length] : c;
  }

  List<int> get holes => [for (var i = 0; i < 3; i++) course * 3 + i];

  /// 次に通る年。引退の大会なら null。
  int? get next => path.contains(year) ? path.elementAtOrNull(path.indexOf(year) + 1) : path.firstWhere((y) => y > year);

  /// この人生で通る年。2代目からは、父の謎を追う第2章の5大会を通らない。
  List<int> get path => gen > 1 ? [for (final y in route) if (y < 14) y] : route;

  /// ここまで歩いた割合（0〜1）。
  double get walked => step == Step.end ? 1 : ((age - 16 + (tour ? leg / legs : 0)) / 30).clamp(0, 1).toDouble();
  String get name => '$family $given';
  /// 画面に出す数字。上がるだけで、体が育っても物差しは変えない。
  int score(Power p) => scoreAt(grown[p.index]);
  static int scoreAt(int n) => min(99, 36 + n);

  /// 段。F（40未満）から、10ごとに E・D・C・B・A、90からが S。
  static int gradeOf(int score) => (score ~/ 10 - 3).clamp(0, 6);

  /// 女子の飛ぶ割合と、女子の大会のコースの長さ。
  static const herFar = .9, herTees = .92;

  /// 1打目で進む目安（ヤード）。落ちてから転がる分も入れる。[n] は、ドライバーの飛び。
  int get drive => driveAt(at(Part.driver));
  int driveAt(int n) => (carryAt(214, n, 0) + (grown[0] >= skillAt ? 10 : 0) + _run).round();

  /// 平らな所で [base] ヤード飛ぶクラブが、能力 [n] で飛ぶ距離。
  double carryAt(int base, int n, int slot) => base * farOf(now.pow * farAt(n) * (_mods(slot)['d'] ?? 1)) * (female ? herFar : 1) * fit;

  static const _run = 15;

  /// 飛ぶ倍率の頭打ち（phys.js の farOf と同じ式）。
  static double farOf(double k) => k < 1.2 ? k : 1.36 - .16 * exp((1.2 - k) / .16);

  // 能力 n（0〜[top]）の、試合での効き目。[match] と、画面の文（text.dart の partEffect）の両方が使う。
  static double farAt(int n) => 1 + growth[0] * n / unit;
  static double missCut(int n) => 1 - .4 * n / top;
  static double paceAt(int n) => 1 - .5 * n / top;
  static double cutAt(int n) => 1 - partCut * n / top;
  static double loftAt(int n) => 2 * n / top;
  static double readAt(int n) => growth[2] * n / unit;
  static double stopAt(int n) => 1 + growth[3] * n / unit;
  static double toughAt(int n) => growth[4] * n / unit;
  static double wetAt(int n) => .92 + .22 * n / top;
  static double strangeAt(int n) => 1.15 - .3 * n / top;
  static double nerveAt(int n) => .93 + .2 * n / top;
  static double leadAt(int n) => .96 + .14 * n / top;
  static double gradeAt(int n) => .93 + .3 * n / top;
  static double woodsAt(int n) => .88 + .4 * n / top;
  static double curveAt(int n) => .8 + .7 * n / top;
  static double hurtLoss(int n) => .08 - .06 * n / top;

  /// 1年に、疲れずに出られる大会の数。
  static int freeCups(int n) => scoreAt(n) < 50 ? 1 : scoreAt(n) < 70 ? 2 : 3;

  /// 輪の合う間が、伸ばす前の何倍か。
  static double tightAt(int n) => 1 + growth[1] * n / unit;

  /// 打った球の散らばり。1 で横に2度・距離に4%ほど（phys.js の WILD）。16歳は大きく、間合いが伸びると小さくなる。
  static double wildAt(int n) => 2.2 - 1.2 * n / top;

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

  /// ホームへ。次の大会までの月が始まる。
  void _open() {
    start = [];
    rounds = [];
    pack = [];
    ending = [];
    cut = null;
    tactic = null;
    if (tour) fate ??= _luck();
    talks = tour && leg == 0 ? dealsFor(this) : [];
    if (leg == 0) deal = null;
    slot = 0;
    did = null;
    _calm();
    if (months.isEmpty) return _arrive();
    _invite();
    step = Step.month;
  }

  /// 大会の月に着く。節目の年は、先に会話がある。
  void _arrive() {
    if (tour && plans.length != legs) plans = suggestPlans();
    if (tour && !isStory) {
      if (plans[leg] == off || leg == legs - 1 && !finalist) return skip();
      if (plans[leg] == leave) {
        auto();
        hurt = false;
        digest.add(results.length - 1);
        return _turn();
      }
    }
    day = [0, 0, 0];
    gauge = min(3, _gift('stage') + _worn('gauge', 0).round());
    slips = [0, 0, 0, 0, 0];
    flow = 0;
    breathed = false;
    rose = [];
    paid = 0;
    miss = null;
    past = false;
    step = isStory && taleOf(this) != null ? Step.tale : Step.home;
  }

  /// 節目の会話のあと。
  void leaveTale() {
    if (!past) {
      step = Step.home;
    } else if (finale) {
      step = Step.end;
    } else {
      _turn();
    }
  }

  void _calm() => was = [...skills];

  /// この大会には出ない。
  void skip() {
    if (plans.length != legs) plans = suggestPlans();
    plans[leg] = off;
    _turn();
  }

  /// 次の大会へ。プロの年は、12終わると年が明ける。
  void _turn() {
    if (!tour) {
      year = next!;
      leg = 0;
      if (tour) {
        old = 20;
        return _newYear();
      }
    } else {
      wp *= _fade;
      if (leg == legs - 1) return _endYear();
      leg++;
    }
    _open();
  }
  static final _fade = pow(.7, 1 / legs).toDouble();

  /// 年の初め。出られる舞台と大会を決めて、日程を組む画面へ。
  void _newYear() {
    called = worldRank <= Tour.worldIn || age <= invite || seasons.lastOrNull?.tier == 2 && seasons.last.rank <= finalRank;
    step = Step.draft;
    setTier(tiersOpen.contains(tier) ? tier : tiersOpen.first);
  }

  /// 舞台を替える。日程は、おまかせに戻る。
  void setTier(int t) {
    tier = t;
    plans = suggestPlans();
  }

  /// [i] 番目の大会を、自分で打つ → 任せる → 出ない の順に替える。物語の大会と、もう終わった大会は替えられない。
  bool canPlan(int i) => i != storyLeg && (step == Step.draft || i > leg || i == leg && step == Step.month);
  void flip(int i) {
    if (canPlan(i)) plans[i] = (plans[i] + 2) % 3;
  }

  /// 日程が決まった。
  void depart() {
    digest = [];
    _open();
  }

  /// 次に出る大会（自分で打つものが先）。もう無ければ、いまの所。
  int get ahead {
    int? find(int plan) => [for (var i = leg; i < legs; i++) if (plans.elementAtOrNull(i) == plan) i].firstOrNull;
    return find(self) ?? find(leave) ?? leg;
  }

  /// 高校のあいだか。
  bool get _young => year < _hardest;

  /// [pts] の点で、[from] の中を1つずつ上げる。要るもの（[want]）ほど、少ない点で上がるものほど、多くもらう。
  List<int> _deal(Iterable<Part> from, int pts, double Function(Part) want, [List<int>? on]) {
    var wide = room - (on == null ? 0 : weightOf(on));
    final got = [...on ?? List.filled(36, 0)], wants = {for (final p in from) p: want(p)};
    int cost(Part p) => costOf(p, at(p) + got[p.index]);
    double pull(Part p) => wants[p]! / cost(p) / (got[p.index] + 1);
    for (var left = pts; true;) {
      final open = from.where((p) => at(p) + got[p.index] < top && cost(p) <= left && weightAt(at(p) + got[p.index]) <= wide);
      if (open.isEmpty) return got;
      final p = open.reduce((a, b) => pull(b) > pull(a) ? b : a);
      left -= cost(p);
      wide -= weightAt(at(p) + got[p.index]);
      got[p.index]++;
    }
  }

  void _gain(List<int> got) {
    _calm();
    for (final p in Part.values) {
      skills[p.index] = min(top, at(p) + got[p.index]);
    }
    ult ??= Power.values.where(knows).firstOrNull;
    _fit();
  }

  /// 次の大会で要るもの。
  double _need(Part p) => 1 + .4 * _use(p) + (suitsNext(p) ? 2 : 0) + (aims(p) ? 4 : 0);
  bool suitsNext(Part p) {
    final (:course, :sky, leg: _, kind: _, foe: _, story: _) = _next;
    final suit = suits[course];
    return switch (p) {
        Part.wind => sky == 'wind',
        Part.wet => _wetIn(sky),
        Part.cold => _coldIn(sky),
        Part.strange => !results.any((r) => courseIn(r) == course),
        Part.slope || Part.tee => suit == Power.tight,
        Part.driver || Part.wood => suit == Power.pow,
        Part.chip || Part.stop || Part.lob => suit == Power.spin,
        Part.stamina => tour && loaded + 2 > restLoad,
        _ => false,
      };
  }

  /// 練習でめざす大会。
  Cup get _next => tour && old != null ? cupAt(ahead) : (leg: leg, kind: Kind.low, course: course, sky: sky, foe: foe, story: true);
  static bool _wetIn(String sky) => sky == 'rain' || sky == 'dawn';
  static bool _coldIn(String sky) => sky == 'snow' || sky == 'dawn' || sky == 'dusk';
  bool get _wet => _wetIn(sky);
  bool get _cold => _coldIn(sky);

  /// ぬれた日・雪と朝夕の、輪の合う間。朝は、両方の間を取る。
  double get _damp => [if (_wet) wetAt(at(Part.wet)), if (_cold) wetAt(at(Part.cold))].reduce((a, b) => (a + b) / 2) * (_wet ? _worn('wet') : 1) * (_cold ? _worn('cold') : 1);

  /// 終わった大会での困り方。おまかせの振り方に使う。
  double _use(Part p) => switch (p) {
        Part.driver => 1.5 * day[0],
        Part.wood || Part.hybrid || Part.high => .5 * day[0],
        Part.iron || Part.short || Part.stop || Part.near => day[2] * 1.0,
        Part.tee || Part.long => 2.0 * (slips[0] + slips[4]),
        Part.pin || Part.wedge => day[2] * .8,
        Part.miss => 1.0 * slips[0] + .5 * slips[1],
        Part.chip || Part.rough || Part.lob => 1.5 * slips[3],
        Part.sand => 2.0 * slips[1],
        Part.tap || Part.mid || Part.lag || Part.read || Part.pace || Part.grade => 1.0 * slips[2],
        Part.tough => hurt ? 3 : 0,
        _ => 0,
      };

  /// いちばん伸びた能力（前の月の、変わったことの1行に使う）。
  Part? get topUp => switch (Part.values.where((p) => upOf(p) > 0)) { final all when all.isEmpty => null, final all => all.reduce((a, b) => upOf(b) > upOf(a) ? b : a) };

  /// 大会のあと。自分で打てば点が入る。高校のあいだは、体が育つ分が全部に付く。
  void _learn(int place, bool mine) {
    final late = _gift('late'), rides = wonOf(results.last) ? _gift('ride') : 0, lost = results.length > 1 && place > 1 ? _gift('grudge') : 0;
    final body = _bodyAt(year);
    var n = !mine ? 0 : _young || !tour ? 60 : isStory ? (age < 26 ? 40 : age < 31 ? 35 : 25) : (age < 31 ? 12 : 8) + (place < 6 ? 8 : 0);
    n = (n * (1 + const [0, .25, .45][lost] + (_young ? 0 : const [0, .3, .5][late]) + const [0, .6, 1][rides]) * _worn('play')).round();
    earnedPts = n;
    pts += n;
    final got = List.filled(36, body);
    if (met case final t? when mine) got[tasks[t]!.index] += _young ? 4 : 2;
    _gain(got);
  }

  /// 終わったばかりの大会で入った点。
  int earnedPts = 0;

  /// 優勝が続いた数（続けて逃していれば、2つ目から負の数）。相手の強さが、これに合わせて少し動く。
  int get heat {
    var n = 0;
    for (final r in results.reversed.where((r) => !autoOf(r))) {
      if (n != 0 && wonOf(r) != n > 0) break;
      n += wonOf(r) ? 1 : -1;
    }
    return (n < 0 ? n + 1 : n).clamp(-3, 3);
  }

  /// 氷室が備えてくる力。こちらの型の、1つ先。
  Power? get counter => foe != rivalFoe || style == null ? null : Power.values[(style!.index + 1) % 3];

  int _mend(int n) => n < 0 ? min(0, n + mended) : n;

  /// 相手の、36の能力。
  int foePart(Part p) => (level + _foeAreas[foe]![p.area.index] + _mend(_foeParts[foe]?[p] ?? 0) + (4 * foeForm).round() + (counter == null || !powerParts[counter!.index].contains(p) ? 0 : 6) + 2 * heat).clamp(36, 96);
  int foeArea(Area a) => (a.parts.fold(0, (n, p) => n + foePart(p)) / a.parts.length).round();

  /// 相手の、いちばん弱い所。
  Part get foeWeak => Part.values.reduce((a, b) => foePart(b) < foePart(a) ? b : a);

  /// 相手の3つの力を、画面の数字で。
  List<int> get foeScores {
    return [for (final parts in powerParts) (parts.fold(0, (a, p) => a + foePart(p)) / parts.length).round()];
  }

  /// ほかの選手の名前。いま出ている人だけ。
  List<String> get rivals {
    final all = _names;
    return pack.isEmpty ? all.take(6).toList() : [for (final i in pack) all[i]];
  }

  /// 大会に出る全員の名前。はじめの6人が上手い。昔教えた小学生が、プロになって入ることがある。
  List<String> get _names {
    final far = kind.hard > 1.5, all = isStory && !far ? rivalsOf(year) : _openRivals();
    if (stage == 2 && kept.containsKey(kidDaily)) all[1] = kidOf(gen);
    final more = [if (far) for (final n in worldNames) if (!all.contains(n)) n, for (final n in crowdNames) if (n != family) n];
    return [...all, for (var i = 0; i < crowd - 6; i++) more[(year * 17 + i) % more.length]];
  }

  /// 物語の無い大会の、上手い6人。知っている人が、2人まで入る。
  List<String> _openRivals() {
    final far = kind.hard > 1.5, known = [for (final k in far ? abroad : peersNow) if (k != foe) foeNames[k]].take(2).toList(), pool = far ? worldNames : rivalNames;
    return [...known, for (var i = 0; i < 6 - known.length; i++) pool[(age * 5 + leg * 3 + i) % pool.length]];
  }

  double _shift(List<double> by) => heat * by[heat < 0 ? 1 : 0];

  /// 枠 [slot] のクラブで打つときの効き目。ボールと身につける物、特性も重ねる。
  Map<String, double> _mods(int slot) {
    final m = <String, double>{};
    for (final id in {use[slot], use[5], use[6]}) {
      mixMods(m, modsAt(gearOf(id), levelOf(id)));
    }
    if (nicks.containsKey(use[slot])) mixMods(m, const {'last': buddyLast});
    for (final f in flair.map(flairOf)) {
      if (f.slots.contains(slot)) mixMods(m, flairMods(f, flairLevel(f, skills)));
    }
    // 特性の表は、木・鉄・パターの3つ
    for (final t in gifts) {
      mixMods(m, (awake(t) ? t.awake : t.mods)[const [0, 0, 1, 1, 2][slot]]);
    }
    return m;
  }

  /// 持ち物と持ち味の全部での、効き目 [k]（[zero] は、何も無いときの値）。
  double _worn(String k, [double zero = 1]) {
    final m = <String, double>{};
    for (final id in use) {
      mixMods(m, modsAt(gearOf(id), levelOf(id)));
    }
    for (final f in flair.map(flairOf)) {
      mixMods(m, flairMods(f, flairLevel(f, skills)));
    }
    for (final t in gifts) {
      mixMods(m, awake(t) ? t.awakeWorn : t.worn);
    }
    return m[k] ?? zero;
  }

  /// 真ん中が0、ばらつきが1の乱数。
  double _luck() => (_random.nextDouble() + _random.nextDouble() + _random.nextDouble() - 1.5) * 2;

  /// その作戦で、1日に縮められる打数の目安。力・コースとの相性・選手の型から決まる。
  double edgeOf(Power p) {
    final own = (Power.values.fold(0, (a, q) => a + score(q)) + 2 * score(p)) / 5;
    final tough = scoreAt(_best([...Area.field.parts, ...Area.body.parts], skills));
    return ((own - level) * .05 + (tough - level) * .015).clamp(-1.0, .9) + (suit == p ? .4 : 0) + (style == p ? .3 : 0) + (rested ? .15 : 0);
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

  /// 自分で打つ大会か。任せた大会は、見せ場のための下駄（[edgeBase]・[closeAt]）をはかせない。
  bool _hands = true;

  int _mine([double part = 1]) => (((year < _hardest + 1 ? 1.5 : -1.5) - (_hands ? edgeBase : -.25 - .2 * max(0, gap)) - edgeOf(tactic!) + (isStory && !seat && year > 9 ? .25 : 0) + (hurt ? .5 : 0)) * part + _luck() * _swing[tactic!.index] * sqrt(part)).round();

  /// 大会の前の画面から進む。親子の勝負と、前の版の途中の大会は、そのまま打つ。
  bool get direct => year == 0 || midway;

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
    final far = _far;
    void play(double part) {
      for (final i in pack) {
        all[i + 2] += _round(i, part);
      }
      final now = [_mine(part), _round(-1, part)];
      if (_hands && rounds[0].length > (year > 9 ? 1 : 0)) {
        // 予選のあとは、力に見合った差へ寄っていく。自分で打つ3ホールで、ひっくり返せるように
        final best = min(all[1] + now[1], pack.map((i) => all[i + 2]).reduce(min));
        now[1] -= ((all[1] + now[1] - pack.map((i) => all[i + 2]).reduce(min) - (year > 9 ? foeAt : 1)) * closeBy).round();
        now[0] -= ((all[0] + now[0] - best - closeAt + (year > 9 ? proEase : 0) - far + 2 * edgeOf(p) - heat * (heat < 0 ? .25 : .3)) * closeBy).round();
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

  /// 前の伸びで、通った節目（いつも効く技・必殺技・強い形）。
  List<(Power, int)> get reached => [for (final p in Power.values) for (final c in const [skillAt, ultAt, ultUpAt]) if (grown[p.index] >= c && grownWas[p.index] < c) (p, c)];

  /// 覚えている、次の必殺技に替える。
  void swapUlt() {
    final own = Power.values.where(knows).toList();
    ult = own[(own.indexOf(ult!) + 1) % own.length];
  }

  static Map<String, Object> _ultOf(Power p, bool up) => {'k': p.index, 'name': ultTexts[p.index].$1, 'up': up};

  /// 持っている物の中で、枠の物を替える。
  void equip(String id) => use[gearOf(id).slot] = id;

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
            for (final (i, n) in rivals.indexed) {'name': n, 's': f - _deep + (gen > 1 ? heirField[year] ?? 0 : 0) + (pack.isEmpty || pack[i] < 6 ? .15 * (pack.isEmpty ? i : pack[i]) - _shift(fieldHeat) : .8), if (start.isNotEmpty) 'start': start[i + 2]},
        ],
        'start': start.isEmpty ? null : start.take(2).toList(),
        'cut': cut,
        'caddie': trust == null ? null : {'name': caddieName(this), 'trust': min(1, trust! + .08 * min(3, bookAt(holes.first)))},
        'field': field,
        'crowd': tour ? kind.hard.round() : 0,
        'talk': foe == 0 && mother ? motherTalk : isStory ? foeTalks[year]! : openTalks[foe],
        'memory': memoryOf(this),
        'task': taskTexts[task],
        'me': {
          'pow': now.pow,
          if (female || fit < 1) 'far': (female ? herFar : 1) * fit,
          'tight': 1,
          'wild': firstTime && year > 0 ? strangeAt(at(Part.strange)) * _worn('strange') : 1,
          'kinds': {
            'd': [for (final p in const [Part.driver, Part.wood, Part.hybrid, Part.iron, Part.short, Part.short]) farAt(at(p))],
            'tight': [for (final p in const [Part.tee, Part.long, Part.long, Part.pin, Part.near, Part.wedge]) tightAt(at(p))],
            'wild': [for (final p in const [Part.tee, Part.long, Part.long, Part.pin, Part.near, Part.wedge]) wildAt(at(p))],
          },
          'putts': [tightAt(at(Part.tap)) * _worn('tap'), tightAt(at(Part.mid)), tightAt(at(Part.lag)) * _worn('lag')],
          'grade': gradeAt(at(Part.grade)) * _worn('grade'),
          'woods': woodsAt(at(Part.woods)),
          'curve': curveAt(at(Part.curve)),
          'chase': leadAt(at(Part.chase)) * _worn('chase'),
          'hold': leadAt(at(Part.hold)) * _worn('hold'),
          'pace': paceAt(at(Part.pace)) * _worn('pace'),
          'miss': missCut(at(Part.miss)),
          'loft': loftAt(at(Part.high)),
          'lob': loftAt(at(Part.lob)),
          'clutch': nerveAt(at(Part.nerve)) * _worn('clutch'),
          'rally': nerveAt(at(Part.rally)) * _worn('rally'),
          if (_wet || _cold) 'damp': _damp,
          'read': min(1, readAt(at(Part.read)) + _worn('read', 0) + sageRead * sage + (carry.contains('read') ? .3 * waza['read']! : 0)),
          'near': (1 - sageNear * sage) * cutAt(at(Part.chip)) * _worn('near'),
          'lean': cutAt(at(Part.slope)) * _worn('lean'),
          'arts': {for (final w in carry) w: waza[w]},
          'artNames': {for (final w in carry) w: wazaTexts[w]!.$1},
          'spin': stopAt(at(Part.stop)),
          for (final (k, p) in const [('touch', Part.rough), ('sandy', Part.sand)]) k: max(0, toughAt(at(p)) + (k == 'sandy' ? _worn('sand', 0) : 0) + gifts.fold(0.0, (a, t) => a + (awake(t) ? t.awakeTouch : t.touch))),
          'gear': [for (var slot = 0; slot < 5; slot++) _mods(slot)..update('wind', (v) => v * cutAt(at(Part.wind)), ifAbsent: () => cutAt(at(Part.wind)))],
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
          'gear': const [{}, {}, {}, {}, {}],
          'slip': now.slip * (foe == 0 && gen > 1 ? .7 : 1),
          if (foe != 0) ...{
            'slipPutt': now.slip * (1 + (level + 2 * heat - foeArea(Area.putt)) * .02).clamp(.6, 1.6),
            'clutch': 1 + (foePart(Part.nerve) - level - 2 * heat) * .008,
          },
          // 苦手な空もようの日は、相手も輪が合いにくい
          'sd': now.sd * (1 - .1 * gap) * (1 - _shift(sdHeat)) * (1 - .07 * foeForm) * (counter == Power.tight ? .94 : 1) * (foe == 0 || !_wet && sky != 'wind' ? 1 : 1 + (level + 2 * heat - foePart(_wet ? Part.wet : Part.wind)) * .012),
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
        'mid': mid,
        'notes': [for (final h in holes) bookAt(h) == 0 ? null : {'n': bookAt(h), 'best': book[h]![1], 'tips': notesOf(h, bookAt(h))}],
        'flow': flow,
        'breath': breathed,
      };

  /// 練習場に渡す設定。[kind] は near（旗に寄せる）か out（深い芝と砂から出す）。必殺技は無し。
  Map<String, Object?> drill(String kind) {
    final m = match();
    return {...m, 'drill': kind, 'sky': 'noon', 'skyText': null, 'rivals': const [], 'start': null, 'cut': null, 'caddie': null, 'field': const [], 'mid': null, 'talk': null, 'marks': const <String, Object?>{}, 'notes': null, 'flow': 0, 'gauge': 0, 'card': const [], 'me': {...m['me'] as Map<String, Object?>}..remove('ult')};
  }

  /// いっしょに打つ人。[rolls] は相手の3球の出来（平均0の散らばり）で、開き直しても変わらない。[level] は、勝つほど上がる相手の力。
  Map<String, Object?> _guestFor(Guest g) {
    final dice = Random((family + given).runes.fold<int>(0, (a, c) => a * 31 + c & 0xffffff) + age * 131 + leg * 17 + slot * 7 + gen), bond = bonds[bondOf(g)] ?? const [0, 0, 0];
    final (ask, _, ends, prize) = guestTexts[g.index];
    return {
      'name': guestName(this, g), 'kind': g.kind, 'need': g.need, 'place': g == Guest.coach ? weakSpot : g.place, 'level': min(5, bond[1]), 'ask': ask, 'says': guestSays(this, g), 'win': ends.$1, 'lose': ends.$2, 'prize': prize,
      'rolls': [for (var i = 0; i < 3; i++) dice.nextDouble() + dice.nextDouble() + dice.nextDouble() - 1.5], 'orders': [0, 1, 2]..shuffle(dice), 'balls': kidOrders,
    };
  }

  /// 月の練習に渡す設定。中身は range.js が読む。[unit] は、出来の点1つごとの、能力へ入る点。
  Map<String, Object?> rangeMatch() {
    final sky = const ['noon', 'rain', 'wind', 'noon', 'dusk', 'dawn'][(age * 5 + gen + months[slot]) % 6];
    return {
      ...drill('near'),
      'sky': sky,
      'range': {
        'month': months[slot], 'sky': skyTexts[sky]!.$1, 'unit': dose / 15 * (gifts.isEmpty ? 1 : .55), // 伸びやすい打ち方で増える分を、もとの点から引いておく
        'tired': tired, 'room': room, 'first': hits.isEmpty && range == null, 'at': range, //
        'traits': [for (final t in gifts) {'id': t.id, 'up': awake(t), 'rate': fitRate(t), 'name': traitName(this, t), 'grow': traitDrills[t.id]!.$1, 'rule': traitDrills[t.id]!.$2}],
        'guest': joined ? _guestFor(guest!) : null,
        'hits': hits, 'waza': waza, 'need': artNeed, 'arts': {for (final w in wazas) w: [wazaTexts[w]!.$1, wazaTexts[w]!.$2, wazaTexts[w]!.$3]},
        'names': {for (final p in Part.values) p.name: partTexts[p.index]},
        'cost': {for (final p in Part.values) p.name: at(p) < top ? costOf(p) : 1e6},
        'fresh': [for (var c = 0; c < placeNames.length; c++) if (![0, 1, 2].any((h) => bookAt(c * 3 + h) > 0)) c],
      },
    };
  }

  /// 1ホール終わるたびに、立体の試合から届く。
  void hole(Map<String, dynamic> m) {
    mid = null;
    card = [for (final c in m['card'] as List) List<int>.from(c as List)];
    marks = Map.of(m['marks'] as Map<String, dynamic>);
    field = [for (final f in m['field'] as List) List<int>.from(f as List)];
    sums = [for (final p in [0, 1]) (m['sum'] as List?)?[p] as int? ?? (start.elementAtOrNull(p) ?? 0) + _total(p)];
    if (card.length <= 3) _three = [...sums];
    gauge = m['gauge'] as int;
    day = List<int>.from(m['day'] as List);
    shots += m['n'] as int;
    perfect += m['perf'] as int;
    // クラブごとに打った数。ボールと身につける物は、全部の打数
    for (final (i, n) in [...(m['used'] as List? ?? const [0, 0, 0, 0, 0]).cast<int>(), m['n'] as int, m['n'] as int].indexed) {
      final id = use[i], was = levelOf(id);
      if (n > 0) used[id] = (used[id] ?? 0) + (n * _worn('craft')).round();
      if (gearOf(id).mods.isNotEmpty && levelOf(id) > was && !rose.contains(id)) rose.add(id);
    }
    int of(String k) => m[k] as int? ?? 0;
    flow = of('flow');
    breathed = m['breath'] == true;
    final at = holes[card.length > 3 ? const [1, 0, 1, 2][(card.length - 1) % 4] : card.length - 1], mine = card.last[0], page = book[at] ??= [0, 0];
    page[0]++;
    if (page[1] == 0 || mine < page[1]) page[1] = mine;
    for (final (i, v) in (m['feat'] as List? ?? const []).indexed) {
      if (v case final num v) _feat(use[i], v);
    }
    if (of('water') > 0) ponds.update(at, (n) => n + of('water'), ifAbsent: () => of('water'));
    if (deal?.goal == 'perf') _count(of('perf'));
    for (final (i, n) in [of('water'), of('sand'), of('putt') > 2 ? 1 : 0, of('save'), of('ob')].indexed) {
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
    _hands = false;
    go(advice);
    const part = 3 / 18;
    sums = [start[0] + _mine(part), start[1] + _round(-1, part)];
    field = [for (final i in pack) [_round(i, part)]];
    final all = [...sums, for (final (i, f) in field.indexed) start[i + 2] + f[0]], lead = all.reduce(min);
    final champion = ([for (final (i, n) in all.indexed) if (n == lead) i]..shuffle(_random)).first;
    _close(champion == 0 ? 1 : max(2, 1 + all.where((n) => n < all[0]).length), champion, false);
    _hands = true;
  }

  /// 結果の行は、打数2つ・順位・優勝した人・年・場面の答え・歳・物語の無い大会なら何番目か（1〜12。物語は0）・相手・任せたなら1・格（[Kind]）・コース。0.53 までは、何番目かが1〜4で、格とコースが無い。
  static bool autoOf(List<int> r) => r.elementAtOrNull(9) == 1;
  void _close(int place, int champion, bool mine) {
    if (cut case final line?) {
      (place, champion) = _weekend(line);
    } else if (start.isNotEmpty) {
      ending = [...mine && _three.length == 2 ? _three : sums, for (final (i, n) in start.skip(2).indexed) n + (field.elementAtOrNull(i) ?? const <int>[]).fold<int>(0, (a, b) => a + b)];
    }
    results.add([...start.isEmpty ? [_total(0), _total(1)] : sums, place, champion, year, 0, age, isStory ? 0 : leg + 1, foe, mine ? 0 : 1, if (tour) ...[kind.index, course]]);
    if (tour) {
      wp += worldPoints(results.last);
      // メジャーに勝てば5年、日本一なら次の年の、メジャーの招待が届く
      if (champion == 0 && kind.major) invite = max(invite, age + 5);
      if (champion == 0 && kind == Kind.crown) invite = max(invite, age + 1);
      plans = plans.length == legs ? ([...plans]..[leg] = mine ? self : leave) : plans;
    }
    met = mine && task != null && _did(task!) ? task : null;
    if (mine) task = _nextTask();
    stirred = [if (mine) for (final t in gifts) if (!awake(t) && _stirs(t, place)) t];
    for (final t in stirred) {
      xp[t.id] = (xp[t.id] ?? 0) + 1;
    }
    played = card;
    card = [];
    mid = null;
    _learn(place, mine);
    _mix();
    field = [];
    cash += netOf(prizeOf(results.last));
    if (mine) {
      for (final id in use.take(5)) {
        final f = feats[id] ??= [0, 0, null];
        f[0] = f[0]! + 1;
        if (champion == 0) f[1] = f[1]! + 1;
      }
      _count(switch (deal?.goal) { 'play' => 1, 'top' when place < 6 && results.last[0] != missedCut => 1, 'win' when champion == 0 => 1, _ => 0 });
    }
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

  /// その結果の賞金（万円）。
  int prizeOf(List<int> r) {
    if (r.length < 8 || r[6] < 20 || r[0] == missedCut) return 0;
    final p = placeOf(r);
    return max(1, (kindOf(r).purse * (p == 1 ? .2 : .11 * pow(p - 1, -.75))).round());
  }

  /// 賞金 [prize] のうち、所持金に入る分。大きな賞金ほど、税・遠征・家族に多くまわる。
  /// 全部入れると、30歳で店の物がそろい、引退まで10億円より多く余った。今は35〜38歳でそろう。
  static int netOf(int prize) => prize <= netFull ? prize : (netFull + (prize - netFull) * netShare).round();
  static const netFull = 200, netShare = .12;

  /// 今年の賞金の合計（万円）。
  int get earned => results.where((r) => r.length > 6 && r[6] == age).fold(0, (a, r) => a + prizeOf(r));

  /// 今の賞金の順位と、終わったばかりの大会の前の順位。
  int get money => _rank(places);
  int get moneyWas => _rank(places.take(max(0, places.length - 1)).toList());

  bool _did(String task) => switch (task) { 'water' => slips[0] == 0, 'sand' => slips[1] == 0, 'putt' => slips[2] == 0, 'drive' => day[0] > 1, 'near' => day[2] > 1, _ => day[1] > 3 };

  /// この大会で、いちばん足りなかったこと。果たしたばかりの課題は続けない。
  String _nextTask() => const ['water', 'putt', 'sand', 'near', 'drive', 'perfect'].firstWhere((t) => t != met && !_did(t), orElse: () => met == 'perfect' ? 'near' : 'perfect');

  /// 特性 [t] に合った働きができたか。文は traitTexts の3つ目。
  bool _stirs(Trait t, int place) {
    final before = results.length > 1 ? results[results.length - 2] : null;
    return switch (t.id) {
      'spring' => day[0] > 1,
      'clock' => day[1] > 3,
      'wrist' => day[2] > 1,
      'wind' => slips[0] == 0 && day[0] > 0,
      'mud' => slips[3] > 0,
      'calm' => slips[2] == 0,
      'stage' => card.length > 2 && card[2][0] < card[2][1],
      'grudge' => before != null && !wonOf(before) && place < placeOf(before),
      'late' => !_young && place < 4,
      'green' || 'bell' || 'voice' => slips[2] == 0,
      'wild' || 'trip' => firstTime && place < 6,
      'heart' || 'bounce' => card.indexed.any((a) => a.$2[0] > a.$2[1] && card.skip(a.$1 + 1).any((c) => c[0] < c[1])),
      'ruler' => slips[0] + slips[4] == 0 && day[1] > 2,
      'hawk' || 'sky' || 'thread' => day[2] > 1,
      'bend' => day[0] > 0 && day[2] > 0,
      'swing' => day[0] > 1,
      'finger' => slips[3] > 0,
      'nail' || 'hill' => card.every((c) => c[0] <= c[1]),
      'rain' => (_wet || _cold) && place < 6,
      'chase' => start.isNotEmpty && place < rankIn(board, 0),
      'lead' || 'ride' => place == 1,
      'study' => met != null,
      'craft' => day[1] > 3,
      _ => place < 6, // early・battle・shop・tank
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
    digest = [];
    hurt = false;
    past = true;
    if (isStory && taleOf(this) != null) {
      step = Step.tale;
    } else {
      leaveTale();
    }
  }

  /// 年が明ける。その年の成績を残して、次の歳へ。27歳は、けがで1年出られない。
  void _endYear() {
    do {
      _live();
      old = age + 1;
      leg = 0;
      if (old! > now.age) year = next!;
      if (age == hurtAge) {
        wp *= .7;
        digest = [];
      }
    } while (age == hurtAge);
    _newYear();
  }

  /// 今年の大会の順位 [mine] での、いまの舞台の賞金の順位。力・運・権利で決まり、出るたび、上に入るたびに上がる。
  int _rank(List<int> mine) {
    final own = scoreAt(_best(Part.values, skills)), at = foeLevels[year]! + 6 * (const [0, 1, 1.7][tier] - (const {14, 15, 16}.contains(year) ? 0 : 1));
    final got = mine.fold<int>(0, (a, p) => a + (p == 1 ? 14 : p < 6 ? 5 : p < 11 ? 2 : 0));
    final raw = (const [58, 62, 104][tier] - (own - at + 6) * 1.8 + (fate ?? 0) * 14 + (age == hurtAge ? 70 : 0) + max(0, age - 40) * 2 - 1.5 * min(8, mine.length) - min(45, got)).round().clamp(1, 140);
    return gen < 2 && age < 22 ? 20 + (raw + 1) ~/ 2 : raw; // 第2章の最初の2年は、まだ国内の権利に届かない
  }

  /// 1年の成績を残す。順位で、次の年に出られる舞台が決まる（[Tour.seatLine]・[Tour.tiersOpen]）。
  static const seatRank = 50, hurtAge = 27;
  void _live() {
    final mine = places;
    fate ??= _luck();
    final rank = _rank(mine);
    fate = null;
    seasons.add((age: age, cups: mine.length, wins: mine.where((p) => p == 1).length, best: mine.isEmpty ? 0 : mine.reduce(min), rank: rank, seat: seat, tier: tier, world: worldRank));
    // 世界ツアーで落ちても、国内の権利は残る
    seat = age != hurtAge && (tier == 2 || rank <= seatLine);
  }

  /// いま出てきた、間の年の成績。
  List<Season> get lately => seasons.skip(max(0, seasons.length - 5)).toList();

  Map<String, Object?> toJson() => {
        'gen': gen, 'mother': mother, 'elders': [for (final e in elders) [e.name, e.wins, e.cups, e.won, e.lost, e.title]], //
        'family': family, 'given': given, 'female': female, 'year': year, 'step': step.name, 'past': past, 'skills': skills, 'talents': talents, 'was': was, 'slot': slot, 'did': did?.name, 'have': have, 'use': use, 'used': used, 'rose': rose, 'pts': pts, 'earnedPts': earnedPts, 'cash': cash, 'careAt': careAt, 'coachAt': coachAt, 'hired': hired == null ? null : [hired!.$1.index, hired!.$2], //
        'guided': [for (final g in guided) g.name], 'book': book.map((k, v) => MapEntry('$k', v)), 'flow': flow, 'breathed': breathed,
        'range': range, 'seeds': [for (final n in seeds) (n * 100).round() / 100], 'wide': wide, 'hits': hits, 'flair': flair, 'aim': aim, 'feats': feats, 'nicks': nicks, 'owners': owners, 'ponds': ponds.map((k, v) => MapEntry('$k', v)),
        'talks': talks.map(_dealOut).toList(), 'deal': deal == null ? null : _dealOut(deal!), 'dealt': dealt, 'paid': paid,
        'card': card, 'field': field, 'marks': marks, 'mid': mid, 'results': results, 'shots': shots, 'perfect': perfect,
        'ult': ult?.name, 'gauge': gauge, 'day': day,
        'traits': {for (final t in gifts) t.id: xp[t.id] ?? 0}, 'stirred': [for (final t in stirred) t.id], 'reps': reps, 'alias': alias, 'mixes': mixes, 'mixed': mixed, 'days': days, 'guest': guest?.name, 'joined': joined, 'bonds': bonds, 'visited': [visited.$1?.name, visited.$2],
        'start': start, 'rounds': rounds, 'pack': pack, 'cut': cut, 'tactic': tactic?.name, 'sums': sums, 'seat': seat, 'seasons': [for (final s in seasons) [s.age, s.cups, s.wins, s.best, s.rank, s.seat ? 1 : 0, s.tier, s.world]],
        'tier': tier, 'plans': plans, 'wp': wp, 'called': called, 'invite': invite, 'digest': digest,
        'ending': ending, 'three': _three, 'fate': fate,
        'waza': waza, 'carry': carry, 'fresh': fresh, 'tired': tired, 'trained': trained, 'hurt': hurt, 'at': old, 'leg': leg,
        'task': task, 'met': met, 'played': played, 'slips': slips, 'miss': miss, 'missAt': missAt, 'kept': kept.map((k, v) => MapEntry('$k', v)),
      };

  static List<Object> _dealOut(Deal d) => [d.maker, d.gear, d.goal, d.need, d.fee, d.bonus];
  static Deal _dealIn(Object? v) => switch (v) { [final int m, final String g, final String k, final int n, final int f, final int b] => (maker: m, gear: g, goal: k, need: n, fee: f, bonus: b), _ => throw FormatException('$v') };

  factory Life.fromJson(Map<String, dynamic> j) {
    final l = _read(j);
    if (l.tour && !j.containsKey('plans')) l._adopt();
    if (j['seeds'] case final List n) {
      l
        ..seeds.setAll(0, n.map((v) => (v as num).toDouble()))
        ..wide = j['wide'] as int;
    } else {
      // 0.63 までの人生は、能力に上限の合計が無かった。下げずに、続きを伸ばせるだけ広げる。月の数も多かった
      l.wide = max(0, l._used + _spare - l.cap);
      if ((l.step == Step.month) && l.slot >= l.months.length) l._arrive();
    }
    return l;
  }

  static const _spare = 60;

  /// 0.53 までのプロの途中。1年の大会が4つだったので、12の日程の、いちばん近い所から続ける。
  void _adopt() {
    tier = seat ? 1 : 0;
    wp = seasons.fold(0, (a, s) => a * .7 + 2.5 * max(6, 55 - s.rank));
    plans = suggestPlans();
    if (isStory && step != Step.month || step == Step.end) return;
    if (step == Step.result) return leaveResult();
    if (step == Step.month) return _open();
    // 物語の無い大会の途中なら、その大会の前から
    card = [];
    mid = null;
    field = [];
    start = [];
    cut = null;
    step = Step.home;
  }

  static Life _read(Map<String, dynamic> j) {
    final l = Life(family: j['family'] as String, given: j['given'] as String, female: j['female'] as bool)
      ..gen = j['gen'] as int? ?? 1
      ..mother = j['mother'] as bool? ?? false
      ..elders.addAll([for (final e in j['elders'] as List? ?? const []) (name: e[0] as String, wins: e[1] as int, cups: e[2] as int, won: e[3] as int, lost: e[4] as int, title: (e as List).elementAtOrNull(5) as String?)])
      ..year = j['year'] as int
      ..step = j['step'] == 'daily' ? Step.month : Step.values.asNameMap()[j['step']] ?? Step.home // daily は 0.65 までの「出かける」
      ..past = j['past'] as bool? ?? false
      ..slot = j['slot'] as int? ?? 0
      ..did = Act.values.asNameMap()[j['did']]
      ..card = [for (final c in j['card'] as List) List<int>.from(c as List)]
      ..marks = Map.of(j['marks'] as Map<String, dynamic>)
      ..shots = j['shots'] as int
      ..perfect = j['perfect'] as int
      ..results.addAll([for (final r in j['results'] as List) List<int>.from(r as List)]);
    // 0.30 までは、力が8回まで伸びる物差しだった。画面の数字はそのまま。特性は、名前から決まる
    // 0.62 までは、特性が1つだけ
    List<int> ints(Object? v) => List<int>.from(v as List? ?? const []);
    final gifts = j['traits'] as Map<String, dynamic>?, old = gifts == null && !j.containsKey('trait');
    l.reps.addAll((j['reps'] as Map? ?? const {}).cast<String, int>());
    l.mixes.addAll(ints(j['mixes']));
    l.xp.addAll(gifts?.cast<String, int>() ?? {if (j['trait'] case final String id) id: j['xp'] as int? ?? 0});
    l.gifts = old ? [traits[(l.family + l.given).runes.fold(0, (a, c) => a + c) % 9]] : [for (final id in l.xp.keys.toList()) ...traits.where((t) => t.id == id)];
    l.days.addAll(ints(j['days']));
    l.bonds.addAll({for (final MapEntry(:key, :value) in (j['bonds'] as Map? ?? const {}).entries) key as String: ints(value)});
    l
      ..guest = Guest.values.asNameMap()[j['guest']]
      ..joined = j['joined'] as bool? ?? false
      ..visited = switch (j['visited']) { [final String g, final bool won] => (Guest.values.asNameMap()[g], won), _ => (null, false) }
      ..alias = j['alias'] as int?
      ..mixed = ints(j['mixed'])
      ..stirred = [for (final id in j['stirred'] as List? ?? const []) ...traits.where((t) => t.id == id)]
      ..task = j['task'] as String?
      ..met = j['met'] as String?
      ..played = [for (final c in j['played'] as List? ?? const []) List<int>.from(c as List)]
      ..slips = [...?(j['slips'] as List?)?.cast<int>(), 0].take(5).toList() // 0.57 までは、OB が無い
      ..miss = (j['miss'] as num?)?.toDouble()
      ..missAt = j['missAt'] as int? ?? 0
      ..kept.addAll({for (final MapEntry(:key, :value) in (j['kept'] as Map? ?? const {}).entries) int.parse(key as String): value as int});
    // 0.52 までの人生は、案内が済んだことにし、攻略帳は、自分で打った大会のコースから数だけ起こす
    l
      ..guided.addAll([for (final g in Guide.values) if (!j.containsKey('guided') || (j['guided'] as List).contains(g.name)) g])
      ..flow = j['flow'] as int? ?? 0
      ..breathed = j['breathed'] as bool? ?? false
      ..book.addAll({for (final MapEntry(:key, :value) in (j['book'] as Map? ?? const {}).entries) int.parse(key as String): ints(value)});
    if (!j.containsKey('book')) {
      for (final r in l.results.where((r) => !autoOf(r))) {
        for (var h = l.courseIn(r) * 3, i = 0; i < 3; i++) {
          (l.book[h + i] ??= [0, 0])[0]++;
        }
      }
    }
    l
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
      ..seasons = [for (final s in (j['seasons'] as List? ?? const []).map(ints)) (age: s[0], cups: s[1], wins: s[2], best: s[3], rank: s[4], seat: s[5] == 1, tier: s.elementAtOrNull(6) ?? s[5], world: s.elementAtOrNull(7) ?? 0)]
      ..tier = j['tier'] as int? ?? 0
      ..plans = ints(j['plans'])
      ..wp = (j['wp'] as num?)?.toDouble() ?? 0
      ..called = j['called'] as bool? ?? false
      ..invite = j['invite'] as int? ?? 0
      ..digest = ints(j['digest']);
    l
      ..waza.addAll(Map<String, int>.from(j['waza'] as Map? ?? const {}))
      ..carry = List<String>.from(j['carry'] as List? ?? const [])
      ..fresh = j['fresh'] as String?
      ..tired = j['tired'] as int? ?? 0
      ..trained = j['trained'] as int? ?? 0
      ..hurt = j['hurt'] as bool? ?? false
      // 0.46 までのプロの年は、物語の大会だけだった。その大会の前にいたことにする
      ..old = j.containsKey('leg') ? j['at'] as int? : l.tour ? l.now.age : null
      ..leg = j['leg'] as int? ?? _oldSlots4[l.year] ?? 0;
    if (l.tour && !j.containsKey('plans')) l.leg = l.leg == _oldSlots4[l.storyAt(l.age)] ? slots[l.storyAt(l.age)]! : _oldLegs[l.leg];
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
      ..ult = named('ult')
      ..gauge = j['gauge'] as int? ?? 0
      ..field = [for (final f in j['field'] as List? ?? const []) List<int>.from(f as List)]
      ..mid = j['mid'] as Map<String, dynamic>?
      ..day = List<int>.from(j['day'] as List? ?? const [0, 0, 0]);
    // 0.29 までの、もう通らない年の途中なら、次の大会の前へ
    final lost = !route.contains(l.year);
    if (lost) {
      l
        ..card = []
        ..mid = null
        ..field = []
        ..year = l.next!
        ..step = Step.home;
    }
    l.have
      ..clear()
      ..addAll({...Life._first, ...List<String>.from(j['have'] as List)});
    // 0.50 までの持ち物は、木・鉄・パターの3つ。クラブは優勝の賞品で、お金は使えなかったので、これまでの賞金の一部を持たせる
    final use = List<String>.from(j['use'] as List);
    for (final (i, id) in use.indexed) {
      l.use[use.length == 3 ? _oldSlots[i] : i] = id;
    }
    l
      ..used.addAll(Map<String, int>.from(j['used'] as Map? ?? const {}))
      ..rose = List<String>.from(j['rose'] as List? ?? const [])
      ..pts = j['pts'] as int? ?? 0
      ..earnedPts = j['earnedPts'] as int? ?? 0
      ..cash = j['cash'] as int? ?? min(3000, pocket + l.results.fold(0, (a, r) => a + l.prizeOf(r)) ~/ 5)
      ..careAt = j['careAt'] as int?
      ..coachAt = j['coachAt'] as int?
      ..hired = switch (j['hired']) { [final int a, final int t] => (Area.values[a], t), _ => null };
    // 0.50 までの能力は、24だった
    List<int> wide(List<int> n) => n.length == 36 ? n : [for (final at in _from24) (at.fold(0, (a, i) => a + n[i]) / at.length).round()];
    if (j.containsKey('skills')) {
      l.skills.setAll(0, wide(ints(j['skills'])));
      l.talents.setAll(0, wide(ints(j['talents'])));
      l.was = wide(ints(j['was']));
      l
        ..range = j['range'] as Map<String, dynamic>?
        ..hits.addAll(Map<String, int>.from(j['hits'] as Map? ?? const {}))
        ..flair = List<String>.from(j['flair'] as List? ?? const [])
        ..aim = j['aim'] as String?
        ..feats.addAll({for (final MapEntry(:key, :value) in (j['feats'] as Map? ?? const {}).entries) key as String: List<num?>.from(value as List)})
        ..nicks.addAll(Map<String, String>.from(j['nicks'] as Map? ?? const {}))
        ..owners.addAll({for (final MapEntry(:key, :value) in (j['owners'] as Map? ?? const {}).entries) key as String: List<String>.from(value as List)})
        ..ponds.addAll({for (final MapEntry(:key, :value) in (j['ponds'] as Map? ?? const {}).entries) int.parse(key as String): value as int})
        ..talks = [for (final d in j['talks'] as List? ?? const []) _dealIn(d)]
        ..deal = j['deal'] == null ? null : _dealIn(j['deal'])
        ..dealt = j['dealt'] as int? ?? 0
        ..paid = j['paid'] as int? ?? 0;
      if (!j.containsKey('flair')) l._fit(); // 0.51 までの人生は、もう届いている持ち味を付ける
      if (j['step'] == 'gift') l.leaveResult(); // 0.50 までの、クラブをもらう画面
      return l;
    }
    // 0.49 までの人生は、力が3つ（中身が4つずつ）だった。画面の数字がだいたい同じになるように、24へ分け、さらに36へ広げる
    final n = [for (final n in j['grown'] as List) old ? min(top, unit * (n as int)) : n as int], bias = j.containsKey('bias') ? ints(j['bias']) : List.filled(12, 0);
    final rest = n.fold(0, (a, v) => a + v) ~/ 3;
    int from(int k, int part) => n[k] + bias[k * 4 + part];
    final parts = [
      from(0, 0), n[0], from(0, 1), n[0], //
      from(1, 0), from(1, 1), from(1, 1), n[1], //
      from(2, 1), from(2, 3), from(2, 2), from(2, 0), //
      from(1, 2), from(1, 2), from(1, 3), n[1], //
      from(0, 2), from(0, 3), rest, rest, rest, rest, rest, rest,
    ];
    l.skills.setAll(0, wide([for (final v in parts) v.clamp(0, top)]));
    l
      .._calm()
      ..ult ??= Power.values.where(l.knows).firstOrNull
      ..slips = l.slips.length < 5 ? [0, 0, 0, 0, 0] : l.slips;
    if (j['step'] == 'gift') l.leaveResult();
    if (l.card.isNotEmpty || j['step'] == 'gift' || l.step == Step.result || l.step == Step.board) return l;
    // 大会の途中でなければ、その大会の前の月から。力の画面にいた人は、次の大会へ
    if (j['step'] == 'grow' && !lost) {
      l._turn();
    } else if (j['step'] == 'end' && l.finale) {
      l.step = Step.end;
    } else if (j['step'] == 'end') {
      l.step = Step.result; // 0.24 までは、高校卒業で終わっていた。そのままプロへ続く
    } else if (lost || !const ['home', 'plan'].contains(j['step'])) {
      l._open();
    }
    return l;
  }
}
