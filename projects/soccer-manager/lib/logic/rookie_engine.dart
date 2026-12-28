import '../models/player.dart';
import '../models/player_stub.dart';
import '../models/rookie_plan.dart';
import 'player_generator.dart';

/// 自分で作った若手([RookiePlan])を選手にする。
class RookieEngine {
  /// そのポジションで選べる特徴(一生発動しないものは除く)。
  static List<PlayerTrait> traitChoices(Position position) {
    final p = Player(
        id: '',
        name: '',
        age: RookiePlan.age,
        position: position,
        potential: 99);
    return [
      for (final t in PlayerTrait.values)
        if (PlayerGenerator.traitPlausibleAtGeneration(p, t,
            isGk: position == Position.gk))
          t
    ];
  }

  /// [plan] の若手。入ったときの総合力は [overall](その年の新人で一番良い子)。
  /// 種を決めて作るので、同じ [plan] からは同じ能力の形になる。
  static Player create(RookiePlan plan, {required int overall}) {
    final p = PlayerGenerator.withSeed(
      1,
      () => PlayerGenerator.generate(
        position: plan.position,
        strengthTier: 70,
        ageOverride: RookiePlan.age,
      ),
    );
    plan.shape(p);
    PlayerStub.matchOverall(
        p, overall < plan.potential ? overall : plan.potential);
    p
      ..name = plan.name.trim()
      ..potential = plan.potential
      ..personality = plan.personality
      ..trait = plan.traits.firstOrNull
      ..growthType = PlayerGrowthType.balanced
      ..injuryProneness = 10
      ..homegrown = true
      ..made = plan;
    p.wage = p.fairWeeklyWage();
    return p;
  }
}
