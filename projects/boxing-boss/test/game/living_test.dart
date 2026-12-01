import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/living.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('暮らし：夜だけ来る子は伸びが遅く、生活費を出すと専念できてお金がかかる', () {
    final g = Game.newGame(3);
    g.nextWeek();
    final f = g.fighters.firstWhere((x) => x.living == Living.partTime);
    expect(g.livingGrowth(f), 0.85);
    final money = g.gym.money;
    g.setSupport(f, true);
    expect(f.living, Living.full);
    expect(g.livingGrowth(f), 1.0);
    g.livingWeek(f, (a, b, {bool good = false, bool bad = false}) {});
    expect(g.gym.money, money - supportPerWeek);
    g.setSupport(f, false);
    expect(f.living, Living.partTime);
    g.introduceJob(f);
    expect(f.living, Living.shop);
    expect(Fighter.fromJson(f.toJson()).living, Living.shop);
  });

  test('学校を辞めるとやる気が上がり、親が反対する出来事の種が残る。日本ランキングに入ると仕事を辞める', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    f.living = Living.student;
    f.x['hs'] = 1;
    final mot = f.motivation;
    g.quitSchool(f);
    expect(f.living, Living.partTime);
    expect(f.motivation, greaterThan(mot));
    expect(f.x['po'], 2);
    f.pts = 30; // ランキングの一番上
    g.livingWeek(f, (a, b, {bool good = false, bool bad = false}) {});
    expect(f.living, Living.full);
  });
}
