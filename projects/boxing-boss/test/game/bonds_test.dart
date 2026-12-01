import 'package:boxing_boss/game/bonds.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('仲の良さで親友・不仲になり、ジムの空気が変わる。保存しても残る', () {
    final g = Game.newGame(3);
    final a = g.fighters[0], b = g.fighters[1];
    g.addRel(a, b, 70);
    expect(g.bondOf(a, b), Bond.friend);
    expect(g.friendCheer(a), greaterThan(0));
    g.addRel(a, b, -150);
    expect(g.bondOf(a, b), Bond.bad);
    expect(g.gymMood, lessThan(0));
    final g2 = Game.fromJson(g.toJson());
    expect(g2.bondOf(g2.fighters[0], g2.fighters[1]), Bond.bad);
  });

  test('スパーの相手：強い相手ほど伸びが大きく、不仲だと怪我をしやすい。会長が選べる', () {
    final g = Game.newGame(4);
    final f = g.fighters.reduce((x, y) => x.overall < y.overall ? x : y);
    final strong = g.fighters.reduce((x, y) => x.overall > y.overall ? x : y);
    g.setSparPartner(f, strong);
    expect(g.sparPartner(f), strong);
    final (gain, tire, risk) = g.sparDay(f);
    expect(gain, greaterThan(1.0));
    expect(tire, greaterThan(0));
    expect(risk, 1.0);
    g.addRel(f, strong, -200);
    expect(g.sparDay(f).$3, 2.0);
    g.setSparPartner(f, null);
    expect(f.x['spp'], isNull);
  });
}
