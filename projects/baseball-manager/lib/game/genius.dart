import 'player.dart';
import 'skills.dart';
import 'talent.dart';
import 'traits.dart';

/// 天才チケットで、買った人が自分で決める「生まれ持ったもの」(2026-12-27 ユーザー決定)。
/// 運で決まるものは無い。決めたとおりに生まれる(二世でも、親ゆずりよりこちらが勝つ)。
class GeniusBirth {
  const GeniusBirth({
    this.stars = 5,
    this.gifts = const {},
    this.traits = const {},
    this.weaknesses = const {},
  });

  /// 選べる特性の数(レアも数に入れる)。
  static const traitLimit = 3;

  /// 選べる弱点の数(ふつうの生まれと同じ)。
  static const weaknessLimit = 2;

  /// 才能の星 1〜5 の、素質の数字。5 はふつうの生まれのいちばん上(90)。
  static const potentials = [36, 48, 60, 72, 90];

  final int stars;

  /// 能力ごとの得意・苦手(-2〜+2。無いものは 0)。
  final Map<Ability, int> gifts;
  final Set<Trait> traits;
  final Set<Skill> weaknesses;

  int get potential => potentials[stars.clamp(1, 5) - 1];

  int gift(Ability a) => gifts[a] ?? 0;

  /// 役割 `r` で生まれるときの天賦(その役割で使わない能力は 0)。
  Map<Ability, int> giftsFor(Role r) => {
        for (final a in Ability.values)
          a: abilitiesOf(r).contains(a) ? gift(a).clamp(giftMin, giftMax) : 0,
      };

  /// 役割 `r` に当てはまる弱点だけ。
  Set<Skill> weaknessesFor(Role r) => {
        for (final k in weaknesses)
          if (k.appliesTo(r)) k
      };

  /// 特性 `t` を足せない理由(足せるなら null)。
  String? traitBlock(Trait t) {
    for (final h in traits) {
      if (traitsClash(h, t)) return '「${h.label}」とは一緒に持てない';
    }
    return traits.length >= traitLimit ? '特性は$traitLimitつまで' : null;
  }

  GeniusBirth copyWith({
    int? stars,
    Map<Ability, int>? gifts,
    Set<Trait>? traits,
    Set<Skill>? weaknesses,
  }) =>
      GeniusBirth(
        stars: stars ?? this.stars,
        gifts: gifts ?? this.gifts,
        traits: traits ?? this.traits,
        weaknesses: weaknesses ?? this.weaknesses,
      );
}
