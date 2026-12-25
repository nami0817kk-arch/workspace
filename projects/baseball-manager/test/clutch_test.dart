import 'dart:convert';
import 'dart:math';

import 'package:baseball_manager/game/career.dart';
import 'package:baseball_manager/game/clutch.dart';
import 'package:baseball_manager/game/competition.dart';
import 'package:baseball_manager/game/game.dart';
import 'package:baseball_manager/game/life.dart';
import 'package:baseball_manager/game/path.dart';
import 'package:baseball_manager/game/player.dart';
import 'package:baseball_manager/game/season.dart';
import 'package:baseball_manager/game/skills.dart';
import 'package:flutter_test/flutter_test.dart';

Player _p(Role role, {int v = 60, Set<Skill> skills = const {}}) => Player(
    name: 't',
    role: role,
    age: 17,
    potential: 80,
    skills: skills,
    abilities: {for (final a in abilitiesOf(role)) a: v});

Clutch _clutch(int seed,
        {bool pitcher = false, double margin = 0.1, bool easy = false}) =>
    Clutch.create(Random(seed),
        kind: ClutchKind.tournament,
        asPitcher: pitcher,
        autoMargin: margin,
        foeName: '相手',
        foeLevel: 60,
        teamLevel: 60,
        heading: '夏の大会',
        stage: Stage.highSchool,
        easy: easy);

/// 手がかりを信じる(または逆をつく)手で、最後まで決める。
ClutchResult _play(Clutch start, Player p, Random rng, {bool trust = true}) {
  Clutch? c = start;
  while (true) {
    final slow = c!.hint[c.step] == Pitch.breaking;
    final r = c.play((slow == c.asPitcher) == trust ? 0 : 1, p, rng);
    if (r.result.settled) return r.result;
    c = r.next;
  }
}

/// 山場まで進める。
Game _at(bool Function(Clutch) stop, Role role, {int tries = 40}) {
  for (var s = 0; s < tries; s++) {
    final g =
        Game.newGame(name: 't', role: role, rng: Random(s), potential: 100);
    while (g.phase != Phase.retired) {
      final c = g.pendingClutch;
      if (c != null) {
        if (stop(c)) return g;
        g.autoClutch();
        continue;
      }
      g.autoSpend();
      switch (g.phase) {
        case Phase.term:
          g.choose(g.condition.fatigue >= 60 ? Plan.rest : Plan.train,
              mainAbilitiesOf(role)[g.turnCount % 3]);
        case Phase.event:
          g.resolveEvent(0);
        case Phase.pathChoice:
          g.chooseRoute(Course.university);
        case Phase.retired:
          break;
      }
    }
  }
  fail('その山場が見つからない');
}

Map<String, dynamic> _json(Game g) =>
    jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>;

void main() {
  group('山場の仕組み', () {
    test('かかっている場面は、試合の余裕で決まる', () {
      expect(_clutch(1, margin: -0.1).scene, ClutchScene.behind);
      expect(_clutch(1, margin: 0.1).scene, ClutchScene.tie);
      expect(_clutch(1, margin: 0.9).scene, ClutchScene.ahead);
      expect(_clutch(1, margin: -0.1, pitcher: true).scene, ClutchScene.tie);
      expect(_clutch(1, margin: 0.1, pitcher: true).scene, ClutchScene.lead);
    });

    test('最大2回で必ず決着し、個人の成績と勝ち負けが付く', () {
      for (final role in [Role.batter, Role.pitcher]) {
        final p = _p(role);
        for (var s = 0; s < 300; s++) {
          Clutch? c = _clutch(s,
              pitcher: role == Role.pitcher, margin: (s % 10) / 10 - 0.3);
          final rng = Random(s + 100003);
          var steps = 0;
          while (c != null) {
            final n = c.moves(p).length;
            final r = c.play(rng.nextInt(n), p, rng);
            steps++;
            if (r.next == null) {
              expect(r.result.win, isNotNull);
              expect(r.line.atBats + r.line.walks + r.line.faced + r.line.outs,
                  greaterThan(0));
              // 投手: 打たれなければ点は入らない
              if (r.result.success) expect(r.runs, 0);
            }
            c = r.next;
          }
          expect(steps, lessThanOrEqualTo(2));
        }
      }
    });

    test('手がかりを信じる方が、逆をつくより成功する。能力が高いほど成功する', () {
      for (final role in [Role.batter, Role.pitcher]) {
        int ok(int v, bool trust) {
          var n = 0;
          for (var s = 0; s < 2000; s++) {
            final c = _clutch(s, pitcher: role == Role.pitcher);
            if (_play(c, _p(role, v: v), Random(s + 100003), trust: trust).success) n++;
          }
          return n;
        }

        expect(ok(60, true), greaterThan(ok(60, false) + 60));
        expect(ok(85, true), greaterThan(ok(35, true) + 200));
      }
    });

    test('はじめての大会の手がかりは、いつも本当。ふだんは外れることもある', () {
      for (var s = 0; s < 200; s++) {
        final c = _clutch(s, easy: true);
        expect(c.hint, c.actual);
        expect(c.tell, startsWith('監督「'));
      }
      expect(
          [for (var s = 0; s < 200; s++) _clutch(s)]
              .where((c) => c.hint[0] != c.actual[0])
              .length,
          inInclusiveRange(25, 80));
    });

    test('特殊能力があると★の手が1つだけ増える。手は4つまで', () {
      final all = {for (final s in clutchSkills) s};
      expect(all.length, inInclusiveRange(12, 15));
      for (final role in [Role.batter, Role.pitcher]) {
        for (final margin in [-0.1, 0.1, 0.9]) {
          final c = _clutch(3, pitcher: role == Role.pitcher, margin: margin);
          expect(c.moves(_p(role)).length, 3);
          final m = c.moves(_p(role, skills: all));
          expect(m.length, 4);
          expect(m.where((x) => x.skill != null).length, 1);
        }
      }
      // 粘り打ちは、追い込まれてからの手
      final p = _p(Role.batter, skills: {Skill.tenacious});
      expect(_clutch(1).moves(p).length, 3);
    });

    test('保存して読み直しても同じ', () {
      for (var s = 0; s < 20; s++) {
        final c = _clutch(s, pitcher: s.isEven);
        final back = Clutch.fromJson(
            jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
        expect(jsonEncode(back.toJson()), jsonEncode(c.toJson()));
        expect(back.tell, c.tell);
      }
    });

    test('投手が山場で点を取られたら、無失点のままにはならない', () {
      const game = Line(games: 1, starts: 1, faced: 24, outs: 18, runsRaw: -9);
      final after = addClutchLine(
          game, const Line(faced: 1, hitsAllowed: 1, runsRaw: 0.5), 2);
      expect(after.runsAllowed, closeTo(2, 0.01));
      expect(isShutout(after), isFalse);
    });

    test('日本シリーズの星取りは、山場の勝ち負けに合う', () {
      var seen = 0;
      for (var age = 20; age < 60; age++) {
        for (final won in [true, false]) {
          final ps = playPostseason(
              name: 't',
              age: age,
              rank: 1,
              winPct: 0.6,
              rating: 60,
              seriesWon: won);
          if (ps.finalist == null) continue;
          seen++;
          expect(ps.champion, won);
          expect(ps.lines.last, contains(won ? '4勝' : '4敗'));
        }
      }
      expect(seen, greaterThan(10));
    });
  });

  group('ゲームの中', () {
    test('アマの大会には毎年1〜2回、プロは1年に2回まで', () {
      final g = Game.newGame(
          name: 't', role: Role.batter, rng: Random(3), potential: 100);
      final byAge = <int, int>{};
      while (g.phase != Phase.retired) {
        if (g.pendingClutch != null) {
          if (g.pendingClutch!.step == 0) {
            byAge.update(g.player.age, (v) => v + 1, ifAbsent: () => 1);
          }
          g.resolveEvent(0);
          continue;
        }
        g.autoSpend();
        switch (g.phase) {
          case Phase.term:
            g.choose(Plan.train, mainAbilitiesOf(Role.batter)[g.turnCount % 3]);
          case Phase.event:
            g.resolveEvent(0);
          case Phase.pathChoice:
            g.chooseRoute(Course.university);
          case Phase.retired:
            break;
        }
      }
      for (var a = 6; a <= 18; a++) {
        expect(byAge[a], inInclusiveRange(1, 2), reason: '$a歳');
      }
      expect(byAge.values.every((v) => v <= 2), isTrue);
    });

    for (final kind in ClutchKind.values) {
      test('${kind.name}: 途中で保存して読み直しても続けられ、結果が記録に残る', () {
        for (final role in [Role.batter, Role.pitcher]) {
          final g = _at((c) => c.kind == kind, role);
          final back = Game.fromJson(_json(g), Random(5));
          expect(back.phase, Phase.event);
          expect(jsonEncode(back.toJson()), jsonEncode(g.toJson()));
          final games = back.seasonProgress?.games ?? 0;
          final recs = back.records.length;
          back.autoClutch();
          expect(back.pendingClutch, isNull);
          expect(back.log.any((l) => l.contains('山場「')), isTrue);
          if (kind == ClutchKind.tournament || kind == ClutchKind.series) {
            expect(back.records.length, recs + 1);
            if (kind == ClutchKind.series) {
              expect(back.records.last.line.games, lessThanOrEqualTo(143));
              expect(
                  back.records.last.teamWins + back.records.last.teamLosses,
                  143);
            }
          } else {
            expect(back.seasonProgress!.games, games + 20);
          }
        }
      });
    }

    test('1.1.0 の「決勝の見せ場」で止まったセーブは、決勝の山場から続けられる', () {
      final j = _json(_at((c) => c.kind == ClutchKind.tournament, Role.batter));
      final line = const Line(games: 1, atBats: 4, hits: 2).toJson();
      for (final k in ['clutch', 'clutchRun', 'clutchAge']) {
        j.remove(k);
      }
      j['pendingEvent'] = 'final-moment';
      j['pendingFinal'] = {
        'games': [
          for (final o in [25, 30, 35])
            {'opponent': o, 'won': true, 'line': line}
        ],
        'line': line,
        'roundsWon': 3,
        'rounds': 4,
        'opponent': 40,
        'finalLine': line,
        'pWin': 0.5,
      };
      final g = Game.fromJson(j, Random(1));
      expect(g.pendingClutch!.heading, contains('決勝'));
      final recs = g.records.length;
      g.autoClutch();
      expect(g.records.length, recs + 1);
      expect(g.records.last.rounds, 4);
      expect(g.records.last.roundsWon, greaterThanOrEqualTo(3));
    });
  });
}
