// 名前を決めてから、18歳でプロになるまで。前の版の、学生の途中だった記録もここで見る。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/game/tactic.dart';
import 'package:tennis_life/l10n.dart';

import 'season_test.dart' show playYear, best, careful;

Me someone(int seed) => Me(
      family: const Say('高瀬', 'Takase'),
      given: const Say('蓮', 'Ren'),
      woman: seed.isOdd,
      nation: Nation.values[seed % 10],
      lefty: seed % 5 == 0,
      likes: Surface.values[seed % 3],
      tall: 174 + seed % 19,
      spurt: 12.5 + seed % 18 / 10,
    );

Rolled _roll(int seed) => Rolled.draw(Random(seed + 500));

/// 前の版の、12歳の能力。
Player _child(int seed) => Player(_roll(seed).player.name, _roll(seed).player.style, [for (final v in _roll(seed).player.abilities) 33 + (v - 61) ~/ 2]);

/// プロになる直前。
Season debut(int seed, [Legend? elder]) => Season.eve(someone(seed), _roll(seed), elder: elder, random: Random(seed));

Season _again(Season s) => Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);

void main() {
  test('プロになるとき、強さは新人の幅にそろい、ノアとの通算は残る', () {
    final ranks = <int>[];
    for (var i = 0; i < 240; i++) {
      final s = _again(debut(i));
      expect((s.leavingHome, s.toShow, s.talk, s.run), (true, 0, null, null));
      final shown = [...s.abilities];
      s.turnPro(Coach.values[i % 4], Goal.top300);
      expect(s.abilities, shown, reason: 'つくる画面で見た数字のまま始まる');
      expect((s.age, s.now, s.rank, s.money, s.junior, s.wins, s.lifeRival), (18, 0, Season.startRank, 6000, false, 0, (2, 4)));
      expect(s.abilities.reduce((a, b) => a + b), inInclusiveRange(476, 500));
      expect(s.abilities, everyElement(inInclusiveRange(40, 82)));
      expect(Scheme.values.where(s.knows).length, 3);
      expect(s.skills.values.reduce((a, b) => a + b), inInclusiveRange(3, 4));
      playYear(s, careful, best);
      ranks.add(s.rank);
    }
    ranks.sort();
    // ignore: avoid_print
    print('プロ1年目の順位 ${ranks[24]}/${ranks[120]}/${ranks[216]}');
    expect(ranks[120], inInclusiveRange(160, 360));
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('前の版の、学生の途中だった記録は、プロになる所へ進む', () {
    for (final way in [null, ...Way.values]) {
      for (var i = 0; i < 12; i++) {
        final old = Season.child(someone(i), _child(i), random: Random(i))
          ..way = way
          ..year = way == null ? -6 : -3 + i % 3
          ..slot = i % 4
          ..results = [(-20, 150)];
        // 大会の途中でやめた記録
        final e = old.months[old.slot].$2.first;
        if (i.isEven) old.run = Run(e, 1, qualifying: false);
        final s = _again(old);
        expect((s.leavingHome, s.run, s.talk, s.elder), (true, null, null, null));
        s.turnPro(Coach.mira, Goal.top300);
        expect((s.age, s.way), (18, way));
        expect(s.abilities.reduce((a, b) => a + b), inInclusiveRange(476, 500));
        playYear(s, careful, best);
        expect(_again(s).history.length, 1);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('くじは、強さをそろえたまま、いろいろな選手を出す', () {
    final all = [for (var i = 0; i < 2000; i++) Rolled.draw(Random(i))];
    for (final r in all) {
      expect(r.player.abilities.reduce((a, b) => a + b), Rolled.total);
      expect(r.player.abilities, everyElement(inInclusiveRange(48, 76)));
      expect(r.talents.map((t) => t.bonus).reduce((a, b) => a + b), 4);
      expect((r.player.tilt.length, r.player.tilt.reduce((a, b) => a + b)), (24, 0));
    }
    expect({for (final r in all) r.player.style}, Style.values.toSet());
    expect({for (final r in all) r.shot}.length, 8);
    expect({for (final r in all) ...r.skills.keys}, Skill.values.toSet());
    expect({for (final r in all) r.likes}, Surface.values.toSet());
    final tops = {for (final a in Ability.values) a: all.where((r) => r.talents[a.index] == Talent.gift).length};
    expect(tops.values, everyElement(greaterThan(200)));
  });

  test('背は大人の高さを越えない', () {
    final me = someone(3);
    for (var a = 12.0; a < 18; a += .1) {
      expect(me.heightAt(a), inInclusiveRange(me.tall * .84, me.tall));
      expect(me.heightAt(a + .1), greaterThanOrEqualTo(me.heightAt(a)));
    }
    herTour = true;
    addTearDown(() => herTour = false);
    expect('${Roster.rivalName} ${Roster.starName}', 'リア・ヴァルシュ イリアナ・ソーレ');
  });
}
