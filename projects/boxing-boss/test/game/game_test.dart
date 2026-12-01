import 'dart:convert';

import 'package:boxing_boss/game/faces.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('始めはジムに3人・入門希望が1人', () {
    final g = Game.newGame(42);
    expect(g.fighters.length, 3);
    expect(g.prospects.length, 1);
    expect(g.todos().any((t) => t.kind == TodoKind.prospect), isTrue);
  });

  test('同じ種なら同じ流れになる', () {
    final a = Game.newGame(7), b = Game.newGame(7);
    for (var i = 0; i < 30; i++) {
      a.nextWeek();
      b.nextWeek();
    }
    expect(jsonEncode(a.toJson()), jsonEncode(b.toJson()));
  });

  test('保存して読み直しても同じ', () {
    final g = Game.newGame(3);
    for (var i = 0; i < 10; i++) {
      g.nextWeek();
    }
    final s = jsonEncode(g.toJson());
    final back = Game.fromJson(jsonDecode(s) as Map<String, dynamic>);
    expect(jsonEncode(back.toJson()), s);
    // 読み直した後も同じ続きになる
    g.nextWeek();
    back.nextWeek();
    expect(jsonEncode(back.toJson()), jsonEncode(g.toJson()));
  });

  test('1年練習すると若手は伸び、能力は1〜20に収まる', () {
    final g = Game.newGame(11);
    final hope = g.fighters.first;
    final before = hope.overall;
    for (var i = 0; i < 52; i++) {
      g.nextWeek();
    }
    expect(hope.overall, greaterThan(before + 0.8));
    for (final f in g.fighters) {
      for (final s in Stat.values) {
        expect(f.stats[s], inInclusiveRange(1, 20));
        expect(f.stats[s]! <= f.ceil[s]! + 0.01, isTrue);
      }
    }
  });

  test('休みのない献立を続けると疲れが溜まり、怪我が起きうる', () {
    var injuries = 0;
    for (var seed = 1; seed <= 20; seed++) {
      final g = Game.newGame(seed);
      final f = g.fighters.first;
      for (var d = 0; d < 6; d++) {
        g.setMenu(f, d, Train.spar);
      }
      for (var i = 0; i < 12; i++) {
        g.nextWeek();
        if (f.injured) {
          injuries++;
          break;
        }
      }
      expect(f.fatigue, greaterThanOrEqualTo(0));
    }
    expect(injuries, greaterThan(5));
  });

  test('入門を受けると所属が増える。プロテスト前の子は枠の外で、その枠がいっぱいなら受けられない', () {
    final g = Game.newGame(5);
    final p0 = g.prospects.first;
    g.acceptProspect(p0);
    expect(g.fighters.length, 4);
    // 雑居ビル：プロは4人、プロテスト前の子は3人まで
    expect(g.gym.slots, 4);
    expect(g.gym.premises.trainees, 3);
    while (g.trainees < g.gym.premises.trainees) {
      g.fighters.add(Fighter.create(g.rng, g.nextId++));
    }
    expect(g.traineesFull, isTrue);
    final kid = Fighter.create(g.rng, g.nextId++);
    expect(g.canTake(kid), isFalse);
  });

  test('顔の絵は年ごろの合う日本人の絵から、重ならないように選ぶ', () {
    final g = Game.newGame(21);
    final faces = [...g.fighters.map((f) => f.face), ...g.prospects.map((p) => p.fighter.face)];
    expect(faces.every((i) => i >= 0 && faceArts[i].region == 'jp'), isTrue);
    expect(faces.toSet().length, faces.length);
  });

  test('伸びしろは最初「？？？」で、時間とともに幅が見える', () {
    final g = Game.newGame(9);
    final f = g.fighters.first;
    expect(f.potentialText, '？？？');
    for (var i = 0; i < 20; i++) {
      g.nextWeek();
    }
    expect(f.potentialText, isNot('？？？'));
  });
}
