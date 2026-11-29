import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('評判30から大学・アマの大会にアマのトップが出る。契約金が足りないと話にならず、入門するとB級かA級', () {
    Candidate? elite;
    late Game g;
    for (var seed = 1; seed < 40 && elite == null; seed++) {
      g = Game.newGame(seed);
      g.gym.reputation = 40;
      g.gym.money = 20000000;
      for (var i = 0; i < 6 && elite == null; i++) {
        g.scoutState.visits = 2;
        g.visitPlace(Place.college);
        elite = g.scoutState.candidates.where((c) => c.elite).firstOrNull;
        g.scoutState.lastElite = -999;
      }
    }
    expect(elite, isNotNull);
    final c = elite!;
    expect(c.f.overall, greaterThanOrEqualTo(9.5));
    expect(c.minBonus, greaterThanOrEqualTo(2000000));
    while (g.slotsFull) {
      g.fighters.removeLast();
    }
    g.scoutState.visits = 2;
    final line = g.linesFor(c).first;
    expect(g.persuade(c, line, const Terms(bonus: 1000000)), isFalse);
    c.interest = 100;
    c.rival = -1;
    var ok = false;
    for (var i = 0; i < 20 && !ok; i++) {
      g.scoutState.visits = 2;
      ok = g.persuade(c, line, const Terms(bonus: 5000000, debut: true, coach: true));
    }
    expect(ok, isTrue);
    expect([License.a, License.b], contains(c.f.license));
  });

  test('候補の見立ては、伸びしろが見えていないうちは「まだ分からない」', () {
    final g = Game.newGame(3);
    final f = Fighter.create(g.rng, 999)..potSeen = 0;
    expect(g.scoutRead(f)[0], contains('まだ'));
    f.potSeen = 1;
    expect(g.scoutRead(f)[0], isNot(contains('まだ')));
  });
}
