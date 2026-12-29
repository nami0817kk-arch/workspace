import 'dart:math';

import '../text.dart';
import 'life.dart';

/// 自己ベストと、取ったカップ。人生をまたいで残る。
class Records {
  Records();

  /// いちばん飛んだ1打（ヤード。まだなら0）と、いちばん寄った1打（まだなら null、直接入れば0）。
  int drive = 0;
  double? near;

  /// 練習場の種目ごとの、5球の合計。
  final drills = <String, double>{};

  /// コースごとの、3ホールのパーとの差。
  final courses = <int, int>{};

  /// 大会（[years] の番号）ごとの、取った人の名前。取るたびに1つ増える。
  final cups = <int, List<String>>{};

  /// 2位の、銀のカップ。
  final silvers = <int, List<String>>{};

  /// 引退した人たちの呼び名。同じものは1つ。
  final titles = <String>[];

  /// 立体の試合に渡す、ここまでのベスト。
  Map<String, Object?> best(int course, String? kind) => {'drive': drive, 'near': near, 'course': courses[course], 'drill': drills[kind]};

  void hole(Map<String, dynamic> m) {
    drive = max(drive, m['drive'] as int? ?? 0);
    if (m['near'] case final num n) near = min(near ?? 999, n.toDouble());
  }

  void drill(String kind, double sum) => drills[kind] = min(drills[kind] ?? 999, sum);

  /// 終わったばかりの大会。[over] は3ホールのパーとの差。
  void cup(Life l, int? over) {
    if (l.step != Step.result) return;
    final course = l.course;
    if (over != null) courses[course] = min(courses[course] ?? 99, over);
    if (!l.isStory) return; // 棚に並ぶのは、物語の大会のカップ
    if (Life.wonOf(l.results.last)) (cups[l.year] ??= []).add(l.name);
    if (l.now.field != null && Life.placeOf(l.results.last) == 2) (silvers[l.year] ??= []).add(l.name);
    if (l.finale && !titles.contains(titleOf(l))) titles.add(titleOf(l));
  }

  /// 記録ができる前の人生で取ったカップ。
  void past(Life l) {
    for (final (i, r) in l.results.indexed) {
      if (Life.wonOf(r) && (r.length < 8 || r[7] == 0)) (cups[Life.yearOf(i, r)] ??= []).add(l.name);
    }
  }

  Map<String, Object?> toJson() => {
        'drive': drive, 'near': near, 'drills': drills, //
        'courses': courses.map((k, v) => MapEntry('$k', v)), 'cups': cups.map((k, v) => MapEntry('$k', v)),
        'silvers': silvers.map((k, v) => MapEntry('$k', v)), 'titles': titles,
      };

  factory Records.fromJson(Map<String, dynamic> j) => Records()
    ..drive = j['drive'] as int
    ..near = (j['near'] as num?)?.toDouble()
    ..drills.addAll((j['drills'] as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toDouble())))
    ..courses.addAll((j['courses'] as Map<String, dynamic>).map((k, v) => MapEntry(int.parse(k), v as int)))
    ..silvers.addAll((j['silvers'] as Map<String, dynamic>? ?? const {}).map((k, v) => MapEntry(int.parse(k), List<String>.from(v as List))))
    ..titles.addAll(List<String>.from(j['titles'] as List? ?? const []))
    ..cups.addAll((j['cups'] as Map<String, dynamic>).map((k, v) => MapEntry(int.parse(k), List<String>.from(v as List))));
}
