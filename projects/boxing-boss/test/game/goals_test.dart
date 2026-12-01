import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/goals.dart';
import 'package:boxing_boss/game/life.dart';
import 'package:boxing_boss/game/spirit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('選手はそれぞれ目標を口にし、かなえると次の目標を3つから一緒に決める', () {
    final g = Game.newGame(6);
    g.nextWeek();
    expect(g.fighters.every((f) => f.goal != null), isTrue);
    final f = g.fighters.first;
    g.setGoal(f, Goal.firstKo);
    f.kos = 1;
    final mot = f.motivation, trust = f.trust;
    g.goalWeek(f, (a, b, {bool good = false, bool bad = false}) {});
    expect(f.goal, isNull);
    expect(f.motivation, greaterThan(mot));
    expect(f.trust, greaterThan(trust));
    expect(f.goalChoices, isNotEmpty);
    expect(f.life.last.big, isTrue);
    final reply = g.chooseGoal(f, f.goalChoices.first);
    expect(reply, isNotEmpty);
    expect(f.goal, isNotNull);
    expect(f.goalChoices, isEmpty);
  });

  test('期限を過ぎて近づいていないと、やる気が下がり、やがて相談に来る', () {
    final g = Game.newGame(7);
    final f = g.fighters.first;
    g.setGoal(f, Goal.world);
    final mot = f.motivation;
    for (var i = 0; i < Goal.world.weeks + 20; i++) {
      g.week++;
      g.goalWeek(f, (a, b, {bool good = false, bool bad = false}) {});
    }
    expect(f.motivation, lessThan(mot));
    expect(f.x['gq'], isNotNull);
  });

  test('戦う理由で目標の選ばれ方が変わる：見返したい子は「あいつに勝ちたい」を選びやすい', () {
    var beat = 0, fame = 0;
    for (var s = 1; s <= 40; s++) {
      final g = Game.newGame(s);
      final f = g.fighters.firstWhere((x) => x.wins + x.losses > 0, orElse: () => g.fighters.first);
      f.x.remove('gl');
      f.x.remove('rh');
      f.reason = Reason.prove;
      f.x['lt'] = g.worldOf(f.cls).ranked.values.first.first.id;
      g.goalWeek(f, (a, b, {bool good = false, bool bad = false}) {});
      if (f.goal == Goal.beat) beat++;
      if (f.goal == Goal.tv) fame++;
    }
    expect(beat, greaterThan(fame));
  });
}
