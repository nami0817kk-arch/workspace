import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';

import 'opponents.dart';
import 'readers.dart';

Season _pro(int seed) => Season(heroes[seed % 4], random: Random(seed))
  ..talk = null
  ..story = null
  ..tv = null;

void main() {
  test('対策練習：予定を決める前に見えた相手と、本当に当たる', () {
    for (var seed = 0; seed < 60; seed++) {
      final s = _pro(seed)..money = 900000;
      if (seed.isOdd) s.results = [for (var i = 0; i < 5; i++) (-9 + i, 1600)];
      final e = s.stops.where((e) => s.canEnter(e) && !e.tier.team).last, seen = s.preview(e), aim = s.studyOf(e);
      final frames = s.framesFor(e, [s.fairOf(e)]);
      s.plan(Practice.serve, e, sides: [], menu: [for (var i = 0; i < frames; i++) i < 2 ? Drill.study : Drill.stretch], mine: true);
      expect([for (final (_, p) in seen) p.id], [for (final p in s.pathOf(s.run!).skip(s.run!.round)) p.id]);
      expect(s.run!.prep, (aim, 2));
      expect(Season.fromJson(s.toJson()).run!.prep, (aim, 2));
      expect(s.newMatch().prep, (aim, 2));
      expect(s.studyOn, isNull);
    }
  });

  test('対策は、当たれば勝ちやすくなり、外れれば何も変わらない', () {
    double rate((Scheme, int)? Function(Opponent) prep, {bool auto = false}) {
      var won = 0, n = 0;
      for (final hero in heroes) {
        for (final foe in opponents) {
          for (var i = 0; i < 120; i++) {
            final m = TennisMatch(hero, foe, random: Random(i), prep: prep(foe));
            auto ? m.playOut() : playBy(m, best);
            n++;
            if (m.winner == Side.me) won++;
          }
        }
      }
      return won / n;
    }

    for (final auto in [false, true]) {
      final none = rate((_) => null, auto: auto), one = rate((f) => (f.usual, 1), auto: auto), two = rate((f) => (f.usual, 2), auto: auto);
      // ignore: avoid_print
      print('${auto ? '結果だけ' : '自分で戦う'}: 対策なし ${none.toStringAsFixed(3)} 1枠 ${one.toStringAsFixed(3)} 2枠 ${two.toStringAsFixed(3)}');
      expect(two - none, inInclusiveRange(.02, .14));
      expect(two, greaterThan(one));
    }
    expect(rate((f) => (Scheme.values.firstWhere((s) => s != f.usual), 2), auto: true), rate((_) => null, auto: true));
  });

  test('体の手入れは衰えを軽くし、磨いた技と教え子は保存に残る', () {
    Season old() => _pro(3)
      ..year = 13
      ..stock = List.filled(6, 2000)
      ..signatures = [Shot.untouchable]
      ..stages = {Shot.untouchable: 2};
    final s = old(), before = s.fadeOf(Ability.footwork, s.age + 1, 0);
    while (s.canTend) {
      s.tend();
    }
    expect(s.tended, Season.tendMost);
    expect(s.fadeOf(Ability.footwork, s.age + 1, s.tended), closeTo(before * .55, .001));
    for (var i = 0; i < Season.honeMost; i++) {
      s.hone(Shot.untouchable);
    }
    expect(s.canHone(Shot.untouchable), isFalse);
    s.teach();
    expect(s.canTeach, isFalse);
    expect(() => s.teach(), throwsStateError);
    expect(s.timeline.last.$2.ja, contains('トマ'));
    final back = Season.fromJson(s.toJson());
    expect((back.tended, back.pupil, back.pupilAt), (3, 1, s.year));
    expect(back.honed, s.honed);
    expect(_pro(1).canTend, isFalse, reason: '若いうちは要らない');
  });
}
