import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/happen.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:flutter_test/flutter_test.dart';

// 2026-12-02「二つ対応する場合に二つとも処理される」：押した1件だけが片付き、もう1件は残る
void main() {
  test('同じ選手に同じ出来事が2件あっても、答えると1件だけ片付く', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    final a = g.fighters[1], b = g.fighters.length > 2 ? g.fighters[2] : g.fighters[1];
    g.pending = [Pending('love', f.id, g.week, other: a.id), Pending('love', f.id, g.week + 1, other: b.id)];
    final first = g.pending.first; // 画面と同じく、読み出したものを渡す
    expect(g.answer(first, 0), isNotEmpty);
    expect(g.pending.length, 1);
    expect(g.pending.single.week, g.week + 1);
  });

  test('復帰の申し出が2人分あっても、答えると1人分だけ片付く', () {
    final g = Game.newGame(4);
    g.pending = [Pending('comeback', -1, g.week, other: 0), Pending('comeback', -1, g.week, other: 1)];
    g.answer(g.pending.first, 1);
    expect(g.pending.length, 1);
    expect(g.pending.single.other, 1);
  });

  test('同じ週に設備が2つ壊れても、1つを決めるともう1つは残る', () {
    final g = Game.newGame(4);
    g.gym.broken.addAll([Facility.values[0], Facility.values[1]]);
    g.decisions = [
      Decision('fix', -1, g.week, {'f': 0}),
      Decision('fix', -1, g.week, {'f': 1}),
    ];
    g.decide(g.decisions.first, 1);
    expect(g.decisions.length, 1);
    expect((g.decisions.single.data['f'] as num).toInt(), 1);
  });
}
