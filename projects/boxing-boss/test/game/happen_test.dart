import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/happen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('出来事はどの答えを選んでも動き、結果の一言が返る（全種類・全答え）', () {
    for (final h in happenings.where((h) => h.key != 'comeback')) {
      for (var i = 0; i < h.choices.length; i++) {
        final g = Game.newGame(3 + i);
        final f = g.fighters.first, o = g.fighters[1];
        final p = Pending(h.key, f.id, g.week, other: o.id);
        g.pending = [p];
        if (!g.choiceOk(p, i)) continue; // 選べない道（画面では押せない）
        final r = g.answer(p, i);
        expect(r, isNotEmpty, reason: '${h.key} $i');
        expect(g.pending.where((x) => x.key == h.key && x.fighterId == f.id), isEmpty);
      }
    }
  });

  test('出来事は時々起きて今週やることに出る。2週答えないと「何も言わなかった」', () {
    final g = Game.newGame(5);
    var seen = 0;
    for (var i = 0; i < 52; i++) {
      g.nextWeek();
      seen += g.pending.length;
    }
    expect(seen, greaterThan(0));
    expect(g.pending.length, lessThanOrEqualTo(3));
    final f = g.fighters.first;
    g.pending = [Pending('press', f.id, g.week)];
    expect(g.todos().any((t) => t.happen != null), isTrue);
    for (var i = 0; i < 3; i++) {
      g.nextWeek();
    }
    expect(g.pending.where((p) => p.key == 'press' && p.fighterId == f.id), isEmpty);
  });

  test('後日談：恋人を応援すると、しばらくして結婚の話が来ることがある', () {
    final g = Game.newGame(7);
    final f = g.fighters.first;
    f.trust = 100;
    final p = Pending('love', f.id, g.week);
    g.pending = [p];
    g.answer(p, 0);
    final q = (g.x['evq'] as List?) ?? [];
    if (q.isNotEmpty) expect((q.first as Map)['k'], 'marry');
  });
}
