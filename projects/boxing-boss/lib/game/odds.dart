import 'dart:math' as math;

import 'fighter.dart';
import 'persona.dart';
import 'stats.dart';

/// 名伯楽の紹介（有料のスカウトチケット）で来る子の中身の確率。買う前に画面で見せる（Apple 3.1.1）。
/// 数は Fighter.create と同じ決め方から計算する（作り方を変えたら odds_test が落ちる）。値はすべて 0〜1
class MentorOdds {
  MentorOdds._();

  /// 戦い方の型（くじの重みそのまま）
  static Map<Style, double> styles() {
    final total = styleOdds.values.reduce((a, b) => a + b);
    return {for (final e in styleOdds.entries) e.key: e.value / total};
  }

  /// 階級（適正の階級）。普段の体重の引き方を、細かく刻んで積み上げる
  static List<double> classes() {
    final out = List<double>.filled(weightClasses.length, 0);
    const n = 100000;
    for (var i = 0; i < n; i++) {
      final u = (i + 0.5) / n;
      out[naturalClassFor(50.5 + 28 * math.pow(u, 1.7).toDouble())] += 0.97 / n;
      out[naturalClassFor(80 + 25 * u)] += 0.03 / n;
    }
    return out;
  }

  /// 性格ごとの「持っている」確率。1つ（65%）か2つ（35%）持つので、合計は100%を超える
  static Map<Trait, double> traits() {
    const all = Trait.values;
    final one = 1 / all.length;
    final second = {for (final t in all) t: 0.0};
    for (final first in all) {
      final ok = [for (final t in all) if (t != first && !traitClash(t, [first])) t];
      for (final t in ok) {
        second[t] = second[t]! + one / ok.length;
      }
    }
    return {for (final t in all) t: one + 0.35 * second[t]!};
  }

  /// 伸びる時期
  static const growth = {Growth.early: 0.25, Growth.normal: 0.75 * 0.67, Growth.late: 0.75 * 0.33};

  /// 左構えの確率
  static const southpaw = 0.18;

  /// 年齢（同じ確率）
  static const ageFrom = 16, ageTo = 21;
}
