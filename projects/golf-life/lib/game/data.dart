import '../text.dart';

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

/// 主人公。[abilities] は [Ability] の順に12個、1〜100。試作の4人は合計を 744 にそろえてある。
class Golfer {
  const Golfer(this.id, this.abilities);
  final int id;
  final List<int> abilities;

  String get name => heroTexts[id].$1;
  String get note => heroTexts[id].$2;
  int operator [](Ability a) => abilities[a.index];

  List<Ability> get best => ([...Ability.values]..sort((a, b) => this[b].compareTo(this[a]))).take(3).toList();
}

const heroes = [
  Golfer(0, [78, 54, 66, 66, 62, 60, 58, 56, 66, 58, 60, 60]),
  Golfer(1, [60, 70, 62, 70, 70, 68, 60, 56, 54, 58, 58, 58]),
  Golfer(2, [48, 66, 56, 54, 60, 64, 74, 70, 64, 64, 62, 62]),
  Golfer(3, [62, 62, 62, 62, 62, 62, 62, 62, 62, 62, 62, 62]),
];

class Event {
  const Event(this.id, {required this.field, required this.wind, required this.demands});
  final int id;

  /// 相手の強さの平均。
  final double field;

  /// ふだんの風。0〜3。
  final int wind;

  /// このコースで特に効く能力。
  final List<Ability> demands;

  String get name => eventTexts[id].$1;
  String get grade => eventTexts[id].$2;
  String get note => eventTexts[id].$3;

  /// コースとの相性を入れた、ふだんのホールの強さ。効く能力は3倍に数える。
  double fit(Golfer g) {
    var sum = 0, weight = 0;
    for (final a in Ability.values) {
      final w = demands.contains(a) ? 3 : 1;
      sum += g[a] * w;
      weight += w;
    }
    return sum / weight;
  }
}

const events = [
  Event(0, field: 52, wind: 1, demands: [Ability.driveAccuracy, Ability.midIron, Ability.shortPutt]),
  Event(1, field: 52, wind: 2, demands: [Ability.rough, Ability.bunker, Ability.wedge]),
  Event(2, field: 56, wind: 1, demands: [Ability.driveDistance, Ability.longIron, Ability.longPutt]),
];
