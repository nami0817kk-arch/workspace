import 'dart:math';

import 'life.dart';

/// プロの1年に並ぶ、大会の数。
const legs = 12;

/// 大会の格。保存が番号で持つので、並びを変えない。
/// [hard] は強さ（0 下部・1 国内）、[purse] は賞金の総額（万円）、[points] は世界ランキングの点。flower から後ろの4つが、メジャー。
enum Kind {
  low(0, 600, 10),
  lowEnd(.3, 1200, 16),
  home(1, 7000, 25),
  crown(1.2, 20000, 40),
  homeEnd(1.2, 15000, 35),
  world(1.7, 30000, 60),
  worldEnd(1.9, 60000, 80),
  flower(2, 50000, 100),
  rock(2, 50000, 100),
  hill(2, 50000, 100),
  wind(2, 50000, 100);

  const Kind(this.hard, this.purse, this.points);
  final double hard;
  final int purse, points;
  bool get major => index >= Kind.flower.index;
}

/// 1年の中の、1つの大会。[story] は物語の大会か。
typedef Cup = ({int leg, Kind kind, int course, String sky, int foe, bool story});

/// メジャーのある所（何番目か → 格）と、いつも同じコース。
const _majors = {1: (Kind.flower, 14), 3: (Kind.rock, 18), 4: (Kind.hill, 4), 5: (Kind.wind, 5)};

/// 回るコース。町（父と打つ短い3ホール）と、雪の2つは入れない。国内は、メジャーに呼ばれない年だけ、後ろの4つも使う。
const _homeCourses = [1, 27, 2, 23, 30, 3, 34, 20, 6, 39, 32, 7, 28, 24, 9, 44, 36, 10, 29, 21, 45, 11, 41, 35, 25, 12, 46, 38, 13, 37, 22, 48, 15, 43, 40, 16, 33, 26, 19, 31, 42, 47, 14, 18, 4, 5], _worldCourses = [7, 23, 35, 32, 12, 46, 20, 28, 36, 16, 48, 24, 45, 41, 13, 39, 21, 29, 43, 6, 37, 25, 27, 47, 3, 40, 22, 30, 33, 10, 26, 44, 38, 1, 49, 34, 42, 31];
/// 世界ツアーの最終戦が回る、いちばん難しいコース。
const _lastCourses = [20, 21, 22, 23, 24, 25, 26, 47, 36, 49];
const _skies = ['noon', 'dawn', 'wind', 'dusk', 'rain'];

/// 海の向こうのライバル（[foeNames] の番号）。
const abroad = [5, 6, 7];

/// 物語の大会の格（[years] の番号）。
Kind storyKind(int year) => switch (year) { 11 => Kind.crown, 12 => Kind.wind, 13 => Kind.homeEnd, 10 || 17 || 18 => Kind.home, _ => Kind.low };

/// 自分で打つ（2）・任せる（1）・出ない（0）。
const off = 0, leave = 1, self = 2;

/// 舞台（0 下部・1 国内・2 世界）と、1年の日程。
extension Tour on Life {
  /// 今年の、物語の大会が何番目か。無い年は null。
  int? get storyLeg => slots[storyAt(age)];

  /// 今年の [leg] 番目の大会。歳・代・舞台だけで決まる。
  Cup cupAt(int leg) {
    final story = storyLeg == leg ? storyAt(age) : null;
    if (story != null) return (leg: leg, kind: storyKind(story), course: courseOf(story), sky: years[story].sky, foe: years[story].foe, story: true);
    final at = called ? _majors[leg] : null;
    final kind = at?.$1 ?? (leg == legs - 1 ? const [Kind.lowEnd, Kind.homeEnd, Kind.worldEnd][tier] : leg == slots[11] && tier == 1 ? Kind.crown : const [Kind.low, Kind.home, Kind.world][tier]);
    var course = at?.$2 ?? 0;
    if (at == null && kind == Kind.worldEnd) {
      course = _lastCourses[age % _lastCourses.length];
    } else if (at == null) {
      final pool = tier == 2 ? _worldCourses : called ? _homeCourses.sublist(0, 42) : _homeCourses, from = age * 11 + gen * 5;
      course = pool[(from + leg) % pool.length];
      // 物語の大会と同じ所は、1年に並べない
      if (storyLeg != null && course == courseOf(storyAt(age)!)) course = pool[(from + legs) % pool.length];
    }
    final near = peersNow, far = [...abroad, if (near.contains(rivalFoe)) rivalFoe];
    return (
      leg: leg,
      kind: kind,
      course: course,
      sky: kind == Kind.wind ? 'wind' : kind == Kind.flower ? 'noon' : _skies[(age + 2 * leg + gen) % _skies.length],
      foe: kind.major ? far[(age + leg) % far.length] : tier == 2 ? abroad[(age + leg) % abroad.length] : near[(age + leg) % near.length],
      story: false,
    );
  }

  /// いまの大会の格。高校とプロテストでは、使わない。
  Kind get kind => isStory ? storyKind(year) : cupAt(leg).kind;

  /// 出るとたまる疲れの目安。海を渡ってメジャーに出ると、2つ分。
  int loadOf(Kind k) => k.major && tier < 2 ? 2 : 1;

  /// 1年に、疲れずに出られる分と、もう出た分。
  int get restLoad => 4 + 2 * restCups();
  int get loaded => [for (final r in results) if (r.length > 6 && r[6] == age) loadOf(kindOf(r))].fold(0, (a, b) => a + b);

  /// [plan] のとおりに出ると、たまる疲れ。もう終わった大会は、出た分だけ数える。
  int loadIn(List<int> plan) => [for (var i = step == Step.draft ? 0 : step == Step.result ? leg + 1 : leg; i < legs; i++) if (plan[i] > off) loadOf(cupAt(i).kind)].fold(step == Step.draft ? 0 : loaded, (a, b) => a + b);

  /// 前の大会を休んで、体が軽い。
  bool get rested => tour && leg > 0 && plans.length == legs && plans[leg - 1] == off;

  /// この舞台で、来年の権利が残る順位。
  int get seatLine => const [20, Life.seatRank, 70][tier];

  /// 世界ランキング。[worldIn] より上なら、世界ツアーとメジャーに出られる。
  int get worldRank => (worldIn * pow(_worldAt / max(1, wp), 2.7)).round().clamp(1, 999);
  static const worldIn = 50, _worldAt = 260;

  /// 今年、選べる舞台。
  List<int> get tiersOpen {
    final s = seasons.lastOrNull;
    return [seat ? 1 : 0, if (worldRank <= worldIn || s != null && s.age == age - 1 && (s.tier == 2 && s.rank <= 70 || s.tier == 1 && s.rank <= 5)) 2];
  }

  /// おまかせの日程。大事な3つを自分で打ち、あとは疲れない分だけ任せる。
  List<int> suggestPlans() {
    final all = [for (var i = 0; i < legs; i++) cupAt(i)], plan = List.filled(legs, leave), mine = <int>[];
    double worth(Cup c) => c.story ? 1e6 : c.kind.points * 1.0 + (suits[c.course] == style ? 6 : 0) - (mine.any((i) => (i - c.leg).abs() < 3) ? 12 : 0);
    while (mine.length < 3) {
      mine.add(all.where((c) => !mine.contains(c.leg)).reduce((a, b) => worth(b) > worth(a) ? b : a).leg);
    }
    for (final i in mine) {
      plan[i] = self;
    }
    final rest = all.where((c) => !mine.contains(c.leg)).toList()..sort((a, b) => a.kind.points != b.kind.points ? a.kind.points - b.kind.points : b.leg - a.leg);
    for (final c in rest) {
      if (loadIn(plan) > restLoad) plan[c.leg] = off;
    }
    return plan;
  }

  /// 結果の行の、大会の格。0.53 までの結果には無いので、歳と番号から決める。
  Kind kindOf(List<int> r) => r.length > 10 ? Kind.values[r[10]] : r.length < 8 || r[7] == 0 ? storyKind(Life.yearOf(0, r)) : r[7] == 4 ? Kind.homeEnd : gen < 2 && r[6] < 22 ? Kind.low : Kind.home;

  /// その結果で入る、世界ランキングの点。
  double worldPoints(List<int> r) => r[0] == missedCut ? 0 : kindOf(r).points * (Life.placeOf(r) == 1 ? 1 : .6 * pow(Life.placeOf(r) - 1, -.7));

  /// 勝ったメジャーと、その回数。
  Map<Kind, int> get majorWins => {for (final k in Kind.values) if (k.major) k: results.where((r) => r.length > 6 && r[6] > 19 && Life.wonOf(r) && kindOf(r) == k).length};
}
