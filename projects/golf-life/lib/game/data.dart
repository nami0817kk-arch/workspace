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
  final Home home;
  final List<Trait> traits = [];

  String get name => heroTexts[type].$1;
  String get note => heroTexts[type].$2;
  int operator [](Ability a) => abilities[a.index];
  void grow(Ability a, int by) => abilities[a.index] = (abilities[a.index] + by).clamp(1, 99);

  List<Ability> get best => ([...Ability.values]..sort((a, b) => this[b].compareTo(this[a]))).take(3).toList();
}

enum EventKind {
  /// 結果だけ
  brief,

  /// 勝負どころを自分で選ぶ
  big,
}

class Event {
  const Event(this.id, this.kind, {required this.level, required this.wind, required this.demands, required this.art, this.pass = 0});
  final int id;
  final EventKind kind;

  /// コースの難しさ。能力がこの数と同じなら五分。相手の平均は、これより [_fieldGap] 低い。
  final int level;

  /// ふだんの風。0〜3。
  final int wind;

  /// このコースで特に効く能力。
  final List<Ability> demands;
  final String art;

  /// プロテストなら、合格できる順位。ふつうの大会は0。
  final int pass;

  static const _fieldGap = 7;
  double get field => (level - _fieldGap).toDouble();

  String get name => eventTexts[id].$1;
  String get note => eventTexts[id].$2;

  /// コースとの相性を入れた、ふだんのホールの強さ。効く能力は3倍に数える。
  double fit(Hero h) {
    var sum = 0, weight = 0;
    for (final a in Ability.values) {
      final w = demands.contains(a) ? 3 : 1;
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
];

/// 球がどちらへ外れやすいか。1が右、-1が左、0はどちらでもない。
int missSide(Option o) {
  final d = o.miss.$1 - o.to.$1;
  return d > 6 ? 1 : d < -6 ? -1 : 0;
}
