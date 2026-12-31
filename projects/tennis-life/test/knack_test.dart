import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/l10n.dart';

void main() {
  // 互角の相手に、結果だけの試合でどれだけ勝率が動くか
  double rate(Map<Skill, int> mine, int foeId) {
    const p = Player(Say('a', 'a'), Style.allRound, [60, 60, 60, 60, 60, 60, 60, 60]);
    var won = 0;
    for (var i = 0; i < 1500; i++) {
      final m = TennisMatch(p, Opponent(p, Surface.hard, const Say('', ''), const Say('', ''), id: foeId), random: Random(i), skills: mine, grand: true)..playOut();
      if (m.winner == Side.me) won++;
    }
    return won / 1500;
  }

  test('スキルは、1つでは勝率を大きく動かさず、全部★3なら、はっきり効く', () {
    final none = rate({}, 1), scenes = rate({for (final k in Skill.values) if (k.knack != null) k: 3}, 1), all = rate({for (final k in Skill.values) k: 3}, 1);
    // ignore: avoid_print
    print('スキル 無し ${(none * 100).toStringAsFixed(1)}% 場面8つ★3 ${(scenes * 100).toStringAsFixed(1)}% 全部★3 ${(all * 100).toStringAsFixed(1)}%');
    for (final k in [Skill.tiebreak, Skill.fastStart, Skill.serveBold]) {
      expect((rate({k: 3}, 1) - none).abs(), lessThan(.09), reason: '${k.name} が強すぎる');
    }
    expect(all - none, inInclusiveRange(.05, .4));
    expect(all, greaterThan(scenes));
  });

  test('相手の得意・苦手な場面は1つか2つ', () {
    for (var id = 0; id < 120; id++) {
      final o = Opponent(const Player(Say('a', 'a'), Style.power, [50, 50, 50, 50, 50, 50, 50, 50]), Surface.hard, const Say('', ''), const Say('', ''), id: id);
      expect(o.knacks.length, inInclusiveRange(1, 2));
    }
  });
}
