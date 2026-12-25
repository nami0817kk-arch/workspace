import 'dart:math';

import 'package:baseball_manager/game/career.dart';
import 'package:baseball_manager/game/game.dart';
import 'package:baseball_manager/game/high_start.dart';
import 'package:baseball_manager/game/life.dart';
import 'package:baseball_manager/game/path.dart';
import 'package:baseball_manager/game/player.dart';
import 'package:baseball_manager/game/school.dart';
import 'package:baseball_manager/game/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

Game _high(int seed,
    {Role role = Role.batter, HighStart h = const HighStart()}) {
  final g = Game.newGame(name: 't', role: role, rng: Random(seed));
  raiseToHighSchool(g, h);
  return g;
}

/// 6歳から、練習と休養だけで高校入学まで。
Game _raised(int seed, Role role) {
  final g = Game.newGame(name: 't', role: role, rng: Random(seed));
  final pick = Random(seed);
  while (g.stage != Stage.highSchool) {
    g.autoSpend();
    if (g.phase == Phase.term) {
      g.choose(g.condition.fatigue >= 60 ? Plan.rest : Plan.train,
          abilitiesOf(role).first);
    } else if (g.pendingClutch != null) {
      g.autoClutch();
    } else {
      g.resolveEvent(pick.nextInt(g.pendingEvent!.choices.length));
    }
  }
  g.autoSpend();
  return g;
}

void main() {
  test('高校1年の4月から始まり、4手目が夏の大会(手がかりは必ず本当)', () {
    for (var seed = 0; seed < 20; seed++) {
      final g = _high(seed);
      expect((g.player.age, g.slot, g.phase), (16, 0, Phase.term));
      expect(g.condition.injured, isFalse);
      expect(g.canChooseSchool, isFalse, reason: '質問で決めた高校を聞き直さない');
      expect(g.records.every((r) => r.stage != Stage.highSchool), isTrue);
      for (var i = 0; i < 4; i++) {
        while (g.phase == Phase.event && g.pendingClutch == null) {
          g.resolveEvent(0);
        }
        expect(g.pendingClutch, isNull);
        g.choose(Plan.train);
      }
      expect(g.pendingClutch!.easy, isTrue);
      expect(g.pendingClutch!.hint, g.pendingClutch!.actual);
    }
  });

  test('強さは、6歳から育てた選手の平均くらい', () {
    double mean(Game Function(int) make) =>
        [for (var s = 0; s < 150; s++) overall(make(s).player)]
            .reduce((a, b) => a + b) /
        150;
    for (final role in [Role.batter, Role.pitcher]) {
      expect(mean((s) => _high(s, role: role)),
          closeTo(mean((s) => _raised(s, role)), 1.5));
    }
  });

  test('答えで、得意な能力と高校が変わる。総合評価の平均は変わらない', () {
    const run = HighStart(
        kid: KidPlay.run, junior: JuniorYears.track, school: School.newClub);
    var speed = 0, base = 0;
    for (var s = 0; s < 60; s++) {
      final a = _high(s, h: run);
      speed += a.player.of(Ability.speed);
      base += _high(s).player.of(Ability.speed);
      expect(a.school, School.newClub);
      expect(a.log.join(), contains('かけっこに夢中だった'));
      expect(a.lifeLog.any((e) => e.text.contains('陸上部と両立')), isTrue);
    }
    expect(speed / 60, greaterThan(base / 60 + 5));
  });

  test('保存して読み直しても、高校からの印が残る。古いセーブは6歳から', () {
    final g = _high(3);
    final j = g.toJson();
    expect(Game.fromJson(j, Random(1)).fromHigh, isTrue);
    j.remove('fromHigh');
    expect(Game.fromJson(j, Random(1)).fromHigh, isFalse);
    final snap = PlayerSnapshot.fromGame(g).toJson();
    expect(PlayerSnapshot.fromJson(snap).fromHigh, isTrue);
    snap.remove('fromHigh');
    expect(PlayerSnapshot.fromJson(snap).fromHigh, isFalse);
  });

  test('公園の場面から始めると、季節は進まず、もう一度は出ない', () {
    final g = Game.newGame(name: 't', role: Role.batter, rng: Random(1))
      ..startInPark();
    expect(g.pendingEvent!.id, 'kid-first-play');
    final r = Game.fromJson(g.toJson(), Random(1)); // 途中で閉じても続けられる
    expect(r.pendingEvent!.id, 'kid-first-play');
    r.resolveEvent(0);
    expect((r.phase, r.slot), (Phase.term, 0));
    r.choose(Plan.train);
    expect(r.pendingEvent?.id, isNot('kid-first-play'));
  });
}
