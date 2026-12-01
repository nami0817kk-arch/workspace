import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/scoutplus.dart';
import 'package:boxing_boss/game/spirit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('⑤ア 見つけた子に人となりが付き、通うほど見える', () {
    final g = Game.newGame(8);
    g.gym.money = 10000000;
    final c = g.visitPlace(Place.school).first;
    expect(c.f.hasReason, isTrue);
    expect(g.sideOf(c), Side.parents);
    final r0 = g.candidateReveals(c).length;
    g.watch(c);
    expect(g.candidateReveals(c).length, greaterThan(r0));
    expect(g.linesFor(c).length, 4); // 戦う理由に刺さる台詞が増える
  });

  test('⑤イ 周りを口説くと気持ちが動き、約束は帳面に残る', () {
    final g = Game.newGame(9);
    g.gym.money = 10000000;
    final c = g.visitPlace(Place.school).first;
    final before = g.supportOf(c);
    g.sc.visits = 3;
    expect(g.talkSide(c, 0), isTrue);
    expect(g.supportOf(c), isNot(before));
    expect((c.f.x['pb0'] as List), contains('school'));
  });

  test('⑤キ 見立ての★は通うほど本当に近づく', () {
    final g = Game.newGame(10);
    g.gym.money = 10000000;
    final c = g.visitPlace(Place.school).first;
    expect(g.seenStar(c.f, watched: 4), c.f.stars);
  });
}
