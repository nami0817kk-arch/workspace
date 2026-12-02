import 'dart:convert';

import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-12-02「身長、リーチ、適正体重、可能な階級がおかしい」
  test('身長は階級ごとの実際のだいたいの平均、リーチは身長より少し長い', () {
    final r = Rng(42);
    final by = <int, List<Fighter>>{};
    for (var i = 0; i < 3000; i++) {
      final f = Fighter.create(r, i);
      by.putIfAbsent(f.cls, () => []).add(f);
      expect(f.reachCm - f.heightCm, inInclusiveRange(-4, 12));
    }
    double avgH(int c) => by[c]!.map((f) => f.heightCm).reduce((a, b) => a + b) / by[c]!.length;
    expect(avgH(0), inInclusiveRange(155, 161)); // ミニマム級
    expect(avgH(4), inInclusiveRange(162, 168)); // バンタム級
    expect(avgH(8), inInclusiveRange(168, 174)); // ライト級
    expect(avgH(12), inInclusiveRange(178, 185)); // ミドル級
    final all = by.values.expand((l) => l).toList();
    final reach = all.map((f) => f.reachCm - f.heightCm).reduce((a, b) => a + b) / all.length;
    expect(reach, inInclusiveRange(2, 4.5));
    // 軽い階級に寄せるが、ミニマム級ばかりにしない。重い階級もまれに出る
    expect(by[0]!.length / all.length, lessThan(0.13));
    expect(all.where((f) => f.cls >= 14).length, greaterThan(0));
  });

  test('選べる階級は適正の2つ下から3つ上まで', () {
    final g = Game.newGame(3);
    final f = g.fighters.first;
    f.walkKg = 60.4; // 適正はフェザー級（6）
    f.cls = naturalClassFor(f.walkKg);
    expect(f.cls, 6);
    expect(classRangeFor(f.walkKg), (4, 9));
    expect(g.changeClass(f, 3), isFalse); // 3つ下は落としきれない
    expect(g.changeClass(f, 10), isFalse); // 4つ上は体が小さすぎる
    expect(g.changeClass(f, 4), isTrue);
    expect(g.changeClass(f, 9), isTrue);
  });

  test('古い保存の選手は、読み込みで身長とリーチが1度だけ引き直される', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    f.heightCm = 150;
    f.reachCm = 139;
    final j = g.toJson();
    (j['x'] as Map).remove('bd'); // 古い保存には印が無い
    final back = Game.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>)..fixBodies();
    final b = back.fighters.first;
    expect(b.reachCm - b.heightCm, inInclusiveRange(-4, 12));
    final h = b.heightCm;
    back.fixBodies();
    expect(back.fighters.first.heightCm, h); // 2度目は変えない
    // 新しいゲームは初めから印が付いていて、引き直さない
    final n = Game.newGame(5);
    final h0 = n.fighters.first.heightCm;
    n.fixBodies();
    expect(n.fighters.first.heightCm, h0);
  });
}
