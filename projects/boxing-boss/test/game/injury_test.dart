import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('疲れていると張り（前触れ）が出て、休ませれば消える。張りのないまま練習で怪我をすることはほぼない', () {
    var strains = 0, eased = 0, injuredWithoutStrain = 0;
    for (var seed = 1; seed <= 20; seed++) {
      final g = Game.newGame(seed);
      final f = g.fighters.first;
      g.fixtures.removeWhere((o) => o.fighterId == f.id);
      for (var d = 0; d < 6; d++) {
        g.setMenu(f, d, d.isEven ? Train.mitt : Train.rest);
      }
      for (var i = 0; i < 10 && !f.injured; i++) {
        final strainedBefore = f.strained;
        f.fatigue = 62;
        g.nextWeek();
        if (f.injured && !strainedBefore && f.fatigue <= 80) injuredWithoutStrain++;
        if (f.strained) {
          strains++;
          g.ease(f);
          g.nextWeek();
          if (!f.strained) eased++;
          break;
        }
      }
    }
    expect(strains, greaterThan(8));
    expect(eased, strains);
    expect(injuredWithoutStrain, lessThanOrEqualTo(2));
  });

  test('治し方：病院は早く治りお金がかかる。手術は重い怪我だけ。無理をさせると練習できる', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    g.injure(f, '肩の痛み', 'Sore shoulder', 5);
    expect(f.injCare, InjuryCare.undecided);
    expect(g.todos().any((t) => t.kind == TodoKind.injury && t.urgent), isTrue);
    g.setCare(f, InjuryCare.surgery);
    expect(f.injCare, InjuryCare.undecided); // 重くないので手術は選べない
    final money = g.gym.money;
    g.setCare(f, InjuryCare.hospital);
    expect(f.injuryWeeks, 3);
    expect(g.gym.money, money - Game.careCost(f, InjuryCare.hospital));
    expect(f.sidelined, isTrue);

    final h = g.fighters[1];
    g.injure(h, '拳の骨折', 'Broken hand', 8, severe: true, part: Part.fist);
    g.setCare(h, InjuryCare.push);
    expect(h.sidelined, isFalse);
    expect(g.canFight(h) || h.license == License.none, isTrue);
    h.fatigue = 0;
    g.nextWeek();
    expect(h.lastGain, isNotEmpty); // 無理をさせると練習する
  });

  test('選ばないまま週が進むと安静になり、休ませる間の試合は延期か中止になる', () {
    final g = Game.newGame(6);
    final f = g.fighters.first;
    final o = Offer(fighterId: f.id, opp: Npc.make(Rng(2), 777, f.cls, 'jp', f.overall), rounds: 4, purse: 60000, week: g.week + 2, expires: g.week, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body);
    g.fixtures.add(o);
    g.injure(f, '肋骨の打撲', 'Bruised ribs', 4);
    g.nextWeek();
    expect(f.injCare, InjuryCare.rest);
    expect(!g.fixtures.contains(o) || o.week > g.week + 2, isTrue);
  });

  test('KO負けの試合のあとは、脳しんとうなどの怪我をしやすい', () {
    var hurt = 0;
    for (var i = 0; i < 40; i++) {
      final g = Game.newGame(100 + i);
      final f = g.fighters.first;
      final o = Offer(fighterId: f.id, opp: Npc.make(Rng(i), 800 + i, f.cls, 'jp', f.overall + 4), rounds: 6, purse: 60000, week: g.week, expires: g.week, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body);
      g.fixtures.add(o);
      final b = g.makeBout(o, coachAbsent: true)..runToEnd();
      if (b.result!.winner != 1 || (b.result!.method != Method.ko && b.result!.method != Method.tko)) continue;
      g.applyBout(o, b);
      if (f.injured) hurt++;
    }
    expect(hurt, greaterThan(5));
  });
}
