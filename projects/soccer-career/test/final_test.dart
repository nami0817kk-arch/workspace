import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/game/scenarios.dart';
import 'package:soccer_career/game/shootout.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/club.dart';
import 'package:soccer_career/models/season.dart';

const _home = Club(id: 'a', name: 'A', strength: 65, tier: 1);
const _away = Club(id: 'b', name: 'B', strength: 65, tier: 1);

MatchInProgress _final(
  int seed, {
  Position position = Position.cm,
  Appearance appearance = Appearance.start,
}) => MatchEngine(random: Random(seed)).start(
  matchday: 1,
  player: CareerEngine(random: Random(1))
      .startCareer(
        name: 'T',
        position: position,
        age: 24,
        agent: Agent.pool.first,
      )
      .player,
  club: _home,
  opponent: _away,
  home: true,
  big: true,
  neutral: true,
  isFinal: true,
  title: '決勝',
  appearance: appearance,
);

/// 画面と同じ順で最後まで進める。
void _play(MatchInProgress m, {int turn = 5}) {
  while (!m.isFinished) {
    if (m.atHalfTime) m.callHalfTime(HalfTime.lead, managerTrust: 50);
    m.choose(m.current.options.first);
  }
  final pens = m.shootout;
  if (pens == null) return;
  pens.begin(turn);
  if (pens.myMoment) pens.take(PenaltySide.left);
}

void main() {
  group('PK戦', () {
    test('どの番・どちらの立場でも、勝つのは五分前後', () {
      for (final keeper in [false, true]) {
        for (final turn in Shootout.turns) {
          for (final side in PenaltySide.values) {
            final random = Random(turn);
            var wins = 0;
            var mine = 0;
            const n = 6000;
            for (var i = 0; i < n; i++) {
              final s = Shootout(keeper: keeper, skill: 70, random: random)
                ..begin(turn);
              if (s.myMoment) s.take(side);
              expect(s.decided, isTrue);
              expect(s.scoredFor, isNot(s.scoredAgainst));
              if (s.won) wins++;
              if (s.kicks.any((k) => k.mine)) mine++;
            }
            expect(
              wins / n,
              inInclusiveRange(0.45, 0.57),
              reason: 'GK=$keeper $turn番目 ${side.label}',
            );
            // 1・3番目は必ず回ってくる。5番目は来ないことがある。
            if (turn < 5) {
              expect(mine, n);
            } else {
              expect(mine / n, inInclusiveRange(0.4, 0.9));
            }
          }
        }
      }
    });
  });

  group('決勝', () {
    test('必ず決着し、延長とPK戦がどちらも起きる', () {
      var extra = 0;
      var pens = 0;
      var won = 0;
      const n = 800;
      for (var seed = 0; seed < n; seed++) {
        final m = _final(seed);
        _play(m);
        final r = m.finish();
        expect(r.drawn, isFalse, reason: 'seed=$seed ${r.scoreLine}');
        if (r.extraTime) extra++;
        if (r.shootoutWon != null) {
          pens++;
          // PK戦に入ったら、そのあとスコアは動かない。
          expect(r.scored, r.conceded);
          expect(r.extraTime, isTrue);
        }
        if (r.won) won++;
        if (r.wonFinal) expect(r.won, isTrue);
        expect(MatchResult.fromJson(r.toJson()).scoreLine, r.scoreLine);
      }
      expect(extra / n, inInclusiveRange(0.12, 0.45));
      expect(pens / n, inInclusiveRange(0.05, 0.3));
      expect(won / n, inInclusiveRange(0.3, 0.75));
    });

    test('まとめて進めても、出番が無くても決着する', () {
      for (final appearance in [
        Appearance.start,
        Appearance.sub,
        Appearance.benched,
        Appearance.suspended,
      ]) {
        for (var seed = 0; seed < 80; seed++) {
          final m = _final(seed, appearance: appearance);
          if (appearance.played) m.autoPlay(SimStyle.balanced);
          final r = m.finish();
          expect(r.drawn, isFalse, reason: '$appearance $seed');
          if (!appearance.played) {
            expect(r.wonFinal, isFalse);
            expect(r.rating, isNull);
          }
        }
      }
    });

    test('先発なら前半3回・後半3回で、間に1度だけ選ぶ', () {
      var asked = 0;
      for (var seed = 0; seed < 40; seed++) {
        final m = _final(seed);
        while (!m.isFinished) {
          if (m.atHalfTime) {
            asked++;
            expect(m.currentIndex, 3);
            m.callHalfTime(HalfTime.rally, managerTrust: 50);
            expect(m.atHalfTime, isFalse);
          }
          m.choose(m.current.options.first);
        }
      }
      expect(asked, greaterThan(30));
    });

    test('ハーフタイムの選択は、画面の内訳と同じだけ効く', () {
      final m = _final(3);
      while (!m.atHalfTime) {
        m.choose(m.current.options.first);
      }
      final before = [for (final o in m.current.options) m.factorsFor(o)];
      m.callHalfTime(HalfTime.lead, managerTrust: 50);
      for (final (i, o) in m.current.options.indexed) {
        final after = m.factorsFor(o);
        expect(after.length - before[i].length, 1);
        final call = after.singleWhere((f) => f.label == HalfTime.lead.label);
        expect(call.value > 0, o.outcome == Outcome.goal);
      }
    });

    test('リーグ戦に延長は無い', () {
      for (var seed = 0; seed < 100; seed++) {
        final m = MatchEngine(random: Random(seed)).start(
          matchday: 1,
          player: _final(1).player,
          club: _home,
          opponent: _away,
          home: true,
          appearance: Appearance.start,
        );
        final r = m.finish();
        expect(r.extraTime, isFalse);
        expect(r.shootoutWon, isNull);
      }
    });
  });
}
