import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('潰れかけのジムを継ぐと、始めは週1〜2万円ほどの赤字（月謝で家賃はまかなえ、トレーナーの給料の分を試合の報酬で埋める）', () {
    final g = Game.newGame(1, mode: StartMode.inherit);
    final net = g.gym.feeIncome - g.gym.upkeep - g.gym.wages;
    expect(net, inInclusiveRange(-25000, -5000));
  });

  test('ゼロから開いても、始めの赤字は大きすぎない', () {
    final g = Game.newGame(1, mode: StartMode.scratch);
    final net = g.gym.feeIncome - g.gym.upkeep - g.gym.wages;
    expect(net, inInclusiveRange(-40000, 0));
  });
}
