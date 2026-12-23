import 'dart:math';

import '../text.dart';
import 'scenes.dart';

/// 12個の能力。順番は [abilityLabels] と同じ。
enum Ability {
  driveDistance,
  driveAccuracy,
  wood,
  longIron,
  midIron,
  shortIron,
  wedge,
  bunker,
  rough,
  longPutt,
  shortPutt,
  mental;

  String get label => abilityLabels[index];
}

/// 生まれつきの球筋。図の、どちら側の池や林が怖いかが変わる。
enum Shape {
  fade,
  draw,
  low;

  String get label => shapeTexts[index].$1;
  String get note => shapeTexts[index].$2;
}

/// 性格。重圧の受け方が変わる。
enum Nature {
  fighter,
  calm,
  thinker,
  sunny;

  String get label => natureTexts[index].$1;
  String get note => natureTexts[index].$2;
}

/// 隠れた素質。高校1年は気づくきっかけまで。試合で何度も効くと、その人だけの特性になる。
enum Talent { wind, clutch, touch }

/// 生まれた家。お金と、子どものころの出来事が変わる。
enum Home {
  rich,
  normal,
  range;

  String get label => homeTexts[index].$1;
  String get note => homeTexts[index].$2;
}

/// 袋をかついでくれる相棒。得意な読みが違う。
enum Caddie {
  wind,
  green;

  String get name => caddieNames[index].$1;
  String get note => caddieNames[index].$2;
  String get art => const ['koharu', 'daichi'][index];
}

/// 相手の顔の絵。[rivalNames] と同じ順。
const rivalArts = ['rival', 'amano', 'kurose'];

/// [partnerNames] と同じ順。
const partnerArts = ['minori', 'naoto'];

enum TraitSource { deeds, practice, people, talent }

enum Trait {
  windproof(TraitSource.deeds),
  comeback(TraitSource.deeds),
  holdLead(TraitSource.deeds),
  recovery(TraitSource.deeds),
  fullSwing(TraitSource.practice),
  lowShot(TraitSource.practice),
  highStop(TraitSource.practice),
  bumpRun(TraitSource.practice),
  linePutt(TraitSource.practice),
  coachRhythm(TraitSource.people),
  fatherLine(TraitSource.people),
  rivalFire(TraitSource.people),
  easyWalk(TraitSource.people),
  windSense(TraitSource.talent),
  iceHeart(TraitSource.talent),
  quietHand(TraitSource.talent);

  const Trait(this.source);
  final TraitSource source;
  String get label => traitTexts[index].$1;
  String get note => traitTexts[index].$2;

  static Trait ofTalent(Talent t) => const [windSense, iceHeart, quietHand][t.index];

  /// 課題を乗り越えたときに、その能力から覚えられる特性。
  static Trait forAbility(Ability a) => switch (a) {
        Ability.driveDistance || Ability.driveAccuracy || Ability.wood => fullSwing,
        Ability.longIron || Ability.midIron => lowShot,
        Ability.shortIron || Ability.wedge || Ability.bunker => highStop,
        Ability.rough => bumpRun,
        Ability.longPutt || Ability.shortPutt => linePutt,
        Ability.mental => comeback,
      };
}

/// 終わった人生から、次の人生へ渡すもの。
class Legacy {
  const Legacy({
    required this.gen,
    required this.female,
    required this.kind,
    required this.wins,
    required this.majors,
    required this.caddie,
    required this.money,
    required this.child,
    required this.traits,
    required this.line,
  });
  final int gen, wins, majors, caddie, money;

  /// 親の型。0から順に、名選手・あと一歩・プロになれず・家族を選んだ。
  final int kind;
  final bool female, child;
  final List<int> traits;

  /// 代々の記録。プロか・国内の勝ち・海外の勝ち。
  final List<List<int>> line;

  /// 果たせなかった夢（[dreams] の番号）。
  int get dream => kind == 2
      ? 0
      : wins == 0
          ? 1
          : majors == 0
              ? 2
              : 3;
  Home get home => money >= 10000
      ? Home.rich
      : kind == 2
          ? Home.range
          : Home.normal;

  Map<String, Object?> toJson() => {
        'n': [gen, female ? 1 : 0, kind, wins, majors, caddie, money, child ? 1 : 0],
        'traits': traits,
        'line': line,
      };

  factory Legacy.fromJson(Map<String, dynamic> j) {
    final n = (j['n'] as List).cast<int>();
    return Legacy(
      gen: n[0],
      female: n[1] == 1,
      kind: RangeError.checkValueInInterval(n[2], 0, 3),
      wins: n[3],
      majors: n[4],
      caddie: RangeError.checkValueInInterval(n[5], 0, 1),
      money: n[6],
      child: n[7] == 1,
      traits: [for (final i in (j['traits'] as List).cast<int>()) Trait.values[i].index],
      line: [for (final x in j['line'] as List) (x as List).cast<int>().toList()],
    );
  }
}

class Hero {
  Hero(this.type, this.abilities, this.shape, this.nature, this.talent, [this.home = Home.normal]);

  /// 新しく始めるときの3人。得意は型どおりで、球筋・性格・素質・家は毎回変わる。
  static List<Hero> roll(Random rng) {
    final natures = [...Nature.values]..shuffle(rng);
    final shapes = [...Shape.values]..shuffle(rng);
    final homes = [...Home.values]..shuffle(rng);
    return [
      for (final (i, a) in _starts.indexed) Hero(i, [...a], shapes[i], natures[i], Talent.values[rng.nextInt(3)], homes[i]),
    ];
  }

  static const _starts = [
    [59, 35, 47, 47, 43, 41, 39, 37, 47, 39, 41, 41],
    [41, 51, 43, 51, 51, 49, 41, 37, 35, 39, 39, 39],
    [29, 47, 37, 35, 41, 45, 55, 51, 45, 45, 43, 43],
  ];

  static const maxTraits = 6;

  final int type;
  final List<int> abilities;
  final Shape shape;
  final Nature nature;
  final Talent talent;
  Home home;
  final List<Trait> traits = [];

  /// 女子か。隣に立つ人（[parentLabels]）。親か師匠から継いだもの。始める前に決める。
  bool female = false;
  int elder = 0;
  Legacy? legacy;

  /// 何代目か。0から。
  int get gen => legacy == null ? 0 : legacy!.gen + 1;

  /// 0がふつう、1が飛ばしの時代、2が荒れた風の時代。
  int get era => gen % 3;

  /// 前の人生から継いで始める。[pupil] なら弟子。
  void inherit(Legacy l, {required bool pupil, Trait? gift}) {
    legacy = l;
    elder = pupil
        ? 2
        : l.female
            ? 1
            : 0;
    home = l.home;
    if (gift != null) traits.add(gift);
  }

  late final Map<String, String> _words = {
    if (female) ...girlWords,
    if (elder == 1) ...motherWords,
    if (elder == 2) ...masterWords,
    if (elder == 2) masterCall.$1: masterCall.$2,
    if (elder > 0) fatherName: parentLabels[elder],
    if (legacy?.caddie == 1) ...manCoachWords,
    if (legacy case final l?)
      for (final c in [coachName, for (final n in caddieGiven[0]) coachOf(n)]) c: coachOf(caddieGiven[l.gen % 3][l.caddie]),
    for (final (i, n) in rivalNames.indexed) n: '${rivalShort[i]} ${rivalGiven[female ? 1 : 0][era][i]}',
    for (final (i, n) in caddieGiven[0].indexed) n: caddieGiven[era][i],
  };
  late final _pattern = RegExp((_words.keys.toList()..sort((a, b) => b.length.compareTo(a.length))).map(RegExp.escape).join('|'));

  /// 性別・隣に立つ人・世代に合わせて、文を言い換える。画面に出す直前に通す。
  String say(String text) => text.replaceAllMapped(_pattern, (m) => _words[m[0]]!);

  static const _women = {
    'pass', 'win', 'dawn', 'bench', 'walk', 'home', 'lesson', 'child', 'spring', 'summer', 'autumn', 'winter', 'caddie', 'grad', 'farewell', 'heir', //
    'hero', 'rival', 'amano', 'kurose',
  };

  static const _seasons = {'spring', 'summer', 'autumn', 'winter'};
  bool grown = false;

  /// 主人公と世代に合う絵。隣に立つ人が女性なら、男性の描かれた絵を避ける。コーチが男性のときも同じ。
  String art(String name) => switch (name) {
        'home' when elder > 0 && legacy!.female => female ? 'lesson_f' : 'lesson',
        'child' when elder > 0 && legacy!.female => 'heir_f',
        'grad' when elder > 0 && legacy!.female => art('spring'),
        'lesson' when legacy?.caddie == 1 => art('dawn'),
        'father' when legacy != null => legacy!.female ? 'elder_f' : 'elder',
        'coach' when legacy != null => const ['koharu_old', 'daichi_old'][legacy!.caddie],
        'koharu' when gen.isOdd => 'natsuki',
        'daichi' when gen.isOdd => 'riku',
        'work' when female => 'summer_f',
        _ when female && _women.contains(name) => '${name}_f',
        _ when grown && _seasons.contains(name) => '${name}_m',
        _ => name,
      };

  String get name => heroTexts[type].$1;
  String get note => heroTexts[type].$2;
  int operator [](Ability a) => abilities[a.index];

  /// 高い力ほど伸びにくい。実際に動いた分を返す。
  int grow(Ability a, int by) {
    final v = abilities[a.index];
    final real = by <= 0 || v < 80
        ? by
        : v < 88
            ? (by + 1) ~/ 2
            : 1;
    return (abilities[a.index] = (v + real).clamp(1, 97)) - v;
  }

  List<Ability> get best => ([...Ability.values]..sort((a, b) => this[b].compareTo(this[a]))).take(3).toList();
}

enum EventKind {
  /// 結果だけ
  brief,

  /// 勝負どころを自分で選ぶ
  big,
}

enum EventTier { amateur, lower, main, major }

class Event {
  const Event(this.id, this.kind, {required this.level, required this.wind, required this.demands, required this.art, this.pass = 0, this.tier = EventTier.amateur, this.purse = 0});
  final int id;
  final EventKind kind;

  /// コースの難しさ。能力がこの数と同じなら五分。相手の平均は、これより [_fieldGap] 低い。
  final int level;

  /// ふだんの風。0〜3。
  final int wind;

  /// このコースで特に効く能力。
  final List<Ability> demands;
  final String art;

  /// プロの大会の段。
  final EventTier tier;

  /// 優勝の賞金（万円）。女子は [womenRate] 倍にしてある。
  final int purse;
  static const womenRate = .6;

  /// プロテストなら、合格できる順位。ふつうの大会は0。
  final int pass;

  static const _fieldGap = 7;
  double get field => (level - _fieldGap).toDouble();

  (String, String) get _texts => id < eventTexts.length ? eventTexts[id] : proEventTexts[id - eventTexts.length];
  String get name => _texts.$1;
  String get note => _texts.$2;

  /// 飛ばしの時代は、どのコースでも飛距離が効く。
  List<Ability> demandsFor(Hero h) => [...demands, if (h.era == 1) Ability.driveDistance];

  /// コースとの相性を入れた、ふだんのホールの強さ。効く能力は3倍に数える。
  double fit(Hero h) {
    var sum = 0, weight = 0;
    final strong = demandsFor(h);
    for (final a in Ability.values) {
      final w = strong.contains(a) ? 3 : 1;
      sum += h[a] * w;
      weight += w;
    }
    return sum / weight;
  }
}

const _woods = [Ability.driveAccuracy, Ability.midIron, Ability.shortPutt];
const _hills = [Ability.wood, Ability.shortIron, Ability.longPutt];
const _sea = [Ability.longIron, Ability.rough, Ability.wedge];
const _test = [Ability.driveAccuracy, Ability.longIron, Ability.shortPutt];

const springMeet = Event(0, EventKind.brief, level: 45, wind: 1, demands: _woods, art: 'woods');
const summerCup = Event(1, EventKind.big, level: 46, wind: 1, demands: _woods, art: 'woods');
const autumnCup = Event(2, EventKind.brief, level: 48, wind: 1, demands: _hills, art: 'autumn');
const qualifier = Event(3, EventKind.brief, level: 49, wind: 2, demands: _sea, art: 'sea');
const nationalCup = Event(4, EventKind.big, level: 55, wind: 2, demands: _sea, art: 'sea');
const prefectureCup = Event(5, EventKind.big, level: 50, wind: 1, demands: _woods, art: 'woods');
const springMeet2 = Event(6, EventKind.brief, level: 53, wind: 1, demands: _hills, art: 'spring');
const highCup = Event(7, EventKind.big, level: 56, wind: 1, demands: _hills, art: 'woods');
const autumnCup2 = Event(8, EventKind.brief, level: 57, wind: 1, demands: _woods, art: 'autumn');
const qualifier2 = Event(9, EventKind.brief, level: 58, wind: 2, demands: _sea, art: 'sea');
const nationalCup2 = Event(10, EventKind.big, level: 62, wind: 2, demands: _sea, art: 'sea');
const prefectureCup2 = Event(11, EventKind.big, level: 58, wind: 1, demands: _woods, art: 'woods');
const springMeet3 = Event(12, EventKind.brief, level: 64, wind: 1, demands: _woods, art: 'spring');
const highCup2 = Event(13, EventKind.big, level: 68, wind: 1, demands: _sea, art: 'sea');
const firstTest = Event(14, EventKind.brief, level: 69, wind: 1, demands: _hills, art: 'test', pass: 14);
const finalTest = Event(15, EventKind.big, level: 77, wind: 2, demands: _test, art: 'test', pass: 8);
const monthlyCup = Event(16, EventKind.brief, level: 71, wind: 1, demands: _woods, art: 'spring');
const districtOpen = Event(17, EventKind.brief, level: 73, wind: 1, demands: _sea, art: 'sea');

/// 番号は、途中保存に使うので変えない。
const events = [
  springMeet, summerCup, autumnCup, qualifier, nationalCup, prefectureCup, //
  springMeet2, highCup, autumnCup2, qualifier2, nationalCup2, prefectureCup2,
  springMeet3, highCup2, firstTest, finalTest, monthlyCup, districtOpen,
  // 男子ツアー
  Event(18, EventKind.brief, tier: EventTier.lower, purse: 200, level: 78, wind: 1, demands: _woods, art: 'woods'),
  Event(19, EventKind.brief, tier: EventTier.lower, purse: 200, level: 78, wind: 2, demands: _sea, art: 'sea'),
  Event(20, EventKind.brief, tier: EventTier.lower, purse: 200, level: 78, wind: 1, demands: _hills, art: 'spring'),
  Event(21, EventKind.brief, tier: EventTier.lower, purse: 300, level: 79, wind: 1, demands: _test, art: 'autumn'),
  Event(22, EventKind.brief, tier: EventTier.main, purse: 2000, level: 87, wind: 1, demands: _woods, art: 'spring'),
  Event(23, EventKind.brief, tier: EventTier.main, purse: 2000, level: 87, wind: 2, demands: _sea, art: 'sea'),
  Event(24, EventKind.brief, tier: EventTier.main, purse: 2000, level: 88, wind: 1, demands: _hills, art: 'woods'),
  Event(25, EventKind.brief, tier: EventTier.main, purse: 2000, level: 88, wind: 1, demands: _woods, art: 'autumn'),
  Event(26, EventKind.brief, tier: EventTier.main, purse: 4000, level: 90, wind: 1, demands: _test, art: 'crowd'),
  Event(27, EventKind.brief, tier: EventTier.main, purse: 3000, level: 89, wind: 2, demands: _sea, art: 'crowd'),
  Event(28, EventKind.brief, tier: EventTier.major, purse: 12000, level: 94, wind: 2, demands: _sea, art: 'links'),
  Event(29, EventKind.brief, tier: EventTier.major, purse: 12000, level: 94, wind: 1, demands: _test, art: 'crowd'),
  // 女子ツアー
  Event(30, EventKind.brief, tier: EventTier.lower, purse: 120, level: 78, wind: 1, demands: _woods, art: 'woods'),
  Event(31, EventKind.brief, tier: EventTier.lower, purse: 120, level: 78, wind: 2, demands: _sea, art: 'sea'),
  Event(32, EventKind.brief, tier: EventTier.lower, purse: 120, level: 78, wind: 1, demands: _hills, art: 'spring'),
  Event(33, EventKind.brief, tier: EventTier.lower, purse: 180, level: 79, wind: 1, demands: _test, art: 'autumn'),
  Event(34, EventKind.brief, tier: EventTier.main, purse: 1200, level: 87, wind: 1, demands: _hills, art: 'spring'),
  Event(35, EventKind.brief, tier: EventTier.main, purse: 1200, level: 87, wind: 1, demands: _woods, art: 'woods'),
  Event(36, EventKind.brief, tier: EventTier.main, purse: 1200, level: 87, wind: 2, demands: _sea, art: 'sea'),
  Event(37, EventKind.brief, tier: EventTier.main, purse: 1200, level: 88, wind: 1, demands: _hills, art: 'woods'),
  Event(38, EventKind.brief, tier: EventTier.main, purse: 1200, level: 88, wind: 2, demands: _sea, art: 'sea'),
  Event(39, EventKind.brief, tier: EventTier.main, purse: 2400, level: 90, wind: 1, demands: _test, art: 'autumn'),
  Event(40, EventKind.brief, tier: EventTier.main, purse: 1800, level: 89, wind: 2, demands: _sea, art: 'sea'),
  Event(41, EventKind.brief, tier: EventTier.major, purse: 7200, level: 94, wind: 2, demands: _sea, art: 'links'),
  Event(42, EventKind.brief, tier: EventTier.major, purse: 7200, level: 94, wind: 1, demands: _test, art: 'links'),
];

/// 球がどちらへ外れやすいか。1が右、-1が左、0はどちらでもない。
int missSide(Option o) {
  final d = o.miss.$1 - o.to.$1;
  return d > 6 ? 1 : d < -6 ? -1 : 0;
}
