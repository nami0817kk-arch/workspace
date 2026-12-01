import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/life.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('歩み：入門・試合の節目が年表に書かれ、同じ節目は一度だけ。古い順に並ぶ', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    expect(f.life.any((l) => l.ja.contains('入門')), isTrue);
    g.lifeLog(f, 'テスト', 'test', key: 'k');
    g.lifeLog(f, 'テスト', 'test', key: 'k');
    expect(f.life.where((l) => l.ja == 'テスト').length, 1);
    g.lifeLog(f, '昔のこと', 'long ago', atWeek: g.week - 60);
    final ws = f.life.map((l) => l.week).toList();
    expect(ws, [...ws]..sort());
    expect(g.lifeDate(f.life.first), contains('年'));
  });

  test('15年遊ぶと、選手の年表に試合の節目が残る', () {
    final g = Game.newGame(6);
    for (var i = 0; i < 52 * 3; i++) {
      for (final o in [...g.offers]) {
        g.acceptOffer(o);
      }
      g.nextWeek();
    }
    final all = [for (final f in g.fighters) ...f.life];
    expect(all.any((l) => l.ja.contains('デビュー') || l.ja.contains('初勝利')), isTrue);
  });
}
