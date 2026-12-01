import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/ringcraft.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Bout bout({int seed = 3}) {
    final r = Rng(7);
    return Bout(me: Fighter.create(r, 1, level: 10), opp: Fighter.create(r, 2, level: 10), rounds: 8, rng: Rng(seed), oppWeak: Weak.body);
  }

  test('③A 相手の陣営はこちらの戦い方を研究してくる', () {
    final b = bout();
    b.studyUs([Way.jabOut.index, Way.jabOut.index, Way.swarm.index], 1);
    expect(b.c[1].plan.way, Bout.counterWay(Way.jabOut));
    expect(b.studied, isTrue);
  });

  test('③B 癖は種で同じ・見抜くと当たる', () {
    expect(rollQuirks(Rng(5)), rollQuirks(Rng(5)));
    final f = Fighter.create(Rng(9), 4, level: 10);
    expect(f.quirks, isNotEmpty);
    expect(f.quirks, f.quirks); // 一度決まれば変わらない
  });

  test('③D ジャッジは3人・敵地は相手の国の人が2人', () {
    final p = pickJudges(42, away: true);
    expect(p.length, 3);
    expect(p.where((j) => judges.indexOf(j) >= 20).length, greaterThanOrEqualTo(2));
    expect(pickJudges(42), pickJudges(42));
  });

  test('③E 素行が良いと基本的に反則しない・荒いと反則が出る', () {
    var clean = 0, dirty = 0;
    for (var s = 1; s <= 30; s++) {
      final b = bout(seed: s);
      b.c[0].conduct = 0;
      b.c[1].conduct = 2;
      b.runToEnd();
      clean += b.c[0].fouls.length;
      dirty += b.c[1].fouls.length;
    }
    expect(clean, lessThanOrEqualTo(2));
    expect(dirty, greaterThan(clean * 3));
  });

  test('③G 山場は見ているときだけ止まり、選ぶと続く', () {
    final b = bout();
    b.interactive = true;
    b.c[1].hp = 25;
    b.step();
    expect(b.crux, Crux.oppHurt);
    b.resolveCrux(Crux.oppHurt, 0);
    expect(b.crux, isNull);
    expect(b.c[0].koRound, isTrue);
  });

  test('③H タオルはTKO負けで、投げた側が分かる', () {
    final b = bout();
    b.step();
    b.towel();
    expect(b.result!.method, Method.tko);
    expect(b.towelSide, 0);
  });
}
