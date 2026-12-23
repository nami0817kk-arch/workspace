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

/// 隠れた素質。最初の1年は、気づくきっかけまで。
enum Talent { wind, clutch, touch }

enum TraitSource { deeds, practice, people }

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
  easyWalk(TraitSource.people);

  const Trait(this.source);
  final TraitSource source;
  String get label => traitTexts[index].$1;
  String get note => traitTexts[index].$2;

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
  Hero(this.type, this.abilities, this.shape, this.nature, this.talent);

  /// 新しく始めるときの3人。得意は型どおりで、球筋・性格・素質は毎回変わる。
  static List<Hero> roll(Random rng) {
    final natures = [...Nature.values]..shuffle(rng);
    final shapes = [...Shape.values]..shuffle(rng);
    return [
      for (final (i, a) in _starts.indexed) Hero(i, [...a], shapes[i], natures[i], Talent.values[rng.nextInt(3)]),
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
  const Event(this.id, this.kind, {required this.level, required this.wind, required this.demands, required this.art});
  final int id;
  final EventKind kind;

  /// コースの難しさ。能力がこの数と同じなら五分。相手の平均は、これより [_fieldGap] 低い。
  final int level;

  /// ふだんの風。0〜3。
  final int wind;

  /// このコースで特に効く能力。
  final List<Ability> demands;
  final String art;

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

const springMeet = Event(0, EventKind.brief, level: 45, wind: 1, demands: _woods, art: 'woods');
const summerCup = Event(1, EventKind.big, level: 46, wind: 1, demands: _woods, art: 'woods');
const autumnCup = Event(2, EventKind.brief, level: 48, wind: 1, demands: _hills, art: 'autumn');
const qualifier = Event(3, EventKind.brief, level: 49, wind: 2, demands: _sea, art: 'sea');
const nationalCup = Event(4, EventKind.big, level: 55, wind: 2, demands: _sea, art: 'sea');
const prefectureCup = Event(5, EventKind.big, level: 50, wind: 1, demands: _woods, art: 'woods');
const events = [springMeet, summerCup, autumnCup, qualifier, nationalCup, prefectureCup];

/// 球がどちらへ外れやすいか。1が右、-1が左、0はどちらでもない。
int missSide(Option o) {
  final d = o.miss.$1 - o.to.$1;
  return d > 6 ? 1 : d < -6 ? -1 : 0;
}
