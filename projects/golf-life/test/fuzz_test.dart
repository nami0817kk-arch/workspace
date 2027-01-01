// でたらめに選んでも、人生は最後まで進む。毎回、保存して開いても同じで、画面の文が全部作れて、数字がはみ出さない。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/flair.dart';
import 'package:golf_life/game/gear.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/tour.dart';
import 'package:golf_life/text.dart';

import '../tool/golf/range.dart';

/// いまの画面に出る文を、全部作る。
List<String?> words(Life l) => [
      for (final t in l.gifts) ...[traitName(l, t), traitNote(l, t)], cupName(l), cupNote(l), newsOf(l), hopeOf(l), peerNews(l), l.guide?.name,
      for (final p in Part.values) partEffect(l, p, 1),
      if (l.did != null) didText(l),
      if (l.aim != null) ...flairAim(l, flairOf(l.aim!)),
      ...partsGrew(l),
      if (l.asks.isNotEmpty) actMeet(l),
      for (final (i, r) in l.results.indexed) cupNameOf(l, i, r),
      for (final id in l.use) l.gearName(id),
      if (l.tour) for (var i = 0; i < legs; i++) ...[cupTitle(l, l.cupAt(i)), cupHints(l, l.cupAt(i))],
      if (l.places.isNotEmpty) moneyNow(l),
      if (l.step == Step.draft) draftNews(l),
      if (l.step == Step.home || l.step == Step.board) ...[weakText(l), foeFormText(l), if (!l.direct) adviceText(l), memoryOf(l), if (!l.isStory) cupStake(l)],
      if (l.step == Step.board) boardTitle(l),
      if (l.step == Step.tale) ...[for (final b in beatsOf(taleOf(l)!.$3)) b.$2],
      if (l.step == Step.daily) ...[dailyText(l), for (final c in l.daily.choices) ...[say(c.say, l), say(c.after, l)]],
      if (l.step == Step.result) ...[factOf(l), turnText(l), afterOf(l, l.results.last[3]), if (l.tour && !l.finale) moneyText(l)],
    ];

void check(Life l, String at) {
  final j = jsonEncode(l.toJson()), back = Life.fromJson(jsonDecode(j) as Map<String, dynamic>);
  expect(jsonEncode(back.toJson()), j, reason: '$at 保存');
  for (final t in words(back)) {
    expect(t ?? '', isNot(matches(RegExp(r'null|NaN|Infinity|\{\}|\[コース\]|-\d+(点|万円|位)'))), reason: at);
  }
  expect([l.cash, l.pts, l.tired, l.slot, ...l.skills], everyElement(greaterThanOrEqualTo(0)), reason: '$at 数字');
  expect(l.skills, everyElement(lessThanOrEqualTo(Life.top)), reason: '$at 能力');
  expect(l.tired, lessThanOrEqualTo(Life.tiredMax), reason: '$at 疲れ');
  expect(l.carry.length <= Life.carryMax && l.flair.length <= flairMax, isTrue, reason: '$at 枠');
}

void main() {
  for (final girl in [false, true]) {
    test('でたらめに選んでも、最後まで進む ${girl ? '女子' : '男子'}', () {
      for (var n = 0; n < 3; n++) {
        final r = Random(n * 2 + (girl ? 1 : 0));
        T pick<T>(List<T> of) => of[r.nextInt(of.length)];
        var l = Life(family: '高橋', given: '光', female: girl, gifts: drawTraits(r), random: Random(n));
        for (var gen = 1; gen < 3; gen++) {
          for (var k = 0; l.step != Step.end; k++) {
            final at = '$n番 $gen代目 ${l.age}歳 ${l.step.name} $k手目';
            expect(k, lessThan(2000), reason: at);
            check(l, at);
            // いつでも開ける札
            if (r.nextInt(4) == 0) l.setFlair(pick(flairs).id);
            if (l.waza.isNotEmpty && r.nextInt(6) == 0) l.toggle(pick(l.waza.keys.toList()));
            if (r.nextInt(3) == 0) l.buy(pick(gears).id);
            if (r.nextInt(5) == 0) l.equip(pick([for (final id in l.have) if (gearOf(id).slot < kitSlots) id]));
            if (r.nextInt(9) == 0) l.hire(pick(Area.values), r.nextInt(3));
            if (r.nextInt(5) == 0) l.care();
            if (r.nextInt(3) == 0) l.spend(l.suggest(l.pts, r.nextBool() ? pick(Area.values) : null));
            if (l.tour && r.nextInt(3) == 0) l.flip(r.nextInt(legs));
            switch (l.step) {
              case Step.month:
                if (l.talks.isNotEmpty && r.nextBool()) l.sign(pick(l.talks));
                expect(jsonEncode(l.rangeMatch()), isNot(contains('NaN')), reason: at);
                final had = [...l.skills];
                switch (r.nextInt(4)) {
                  case 0 when l.asks.isNotEmpty: l.meet();
                  case 1: l.entrust(pick(Area.values));
                  default: practiceAs(l, r, pick(const ['good', 'usual', 'new']), pick(Area.values), more: r.nextInt(4), art: r.nextInt(3) == 0 ? pick(wazas) : null);
                }
                expect([for (var i = 0; i < 36; i++) l.skills[i] >= had[i]], everyElement(isTrue), reason: at);
              case Step.daily:
                l.answer(r.nextInt(3));
                check(l, '$at 答え');
                l.leaveDaily();
              case Step.tale: l.leaveTale();
              case Step.draft:
                if (r.nextBool()) l.setTier(pick(l.tiersOpen));
                l.depart();
              case Step.home when l.tour && !l.isStory && r.nextInt(3) == 0: l.skip();
              case Step.home when l.tour && r.nextInt(3) == 0: l.auto();
              case Step.home when l.year > 0: l.go(pick(Power.values));
              case Step.home || Step.board:
                expect(jsonEncode(l.match()), isNot(contains('NaN')), reason: at);
                final won = r.nextInt(3) == 0;
                l
                  ..hole({'card': [[4, 4], [4, 4], [won ? 3 : 5, 4]], 'sum': won ? [-30, 0] : [0, -1], 'marks': const <String, dynamic>{}, 'n': 12, 'perf': r.nextInt(5), 'water': r.nextInt(2), 'sand': r.nextInt(2), 'putt': r.nextInt(4), 'save': r.nextInt(2), 'ob': r.nextInt(2), 'used': [2, 1, 3, 2, 4], 'gauge': r.nextInt(4), 'day': [r.nextInt(3), r.nextInt(3), 0], 'field': [for (var i = 0; i < l.pack.length; i++) [0]]})
                  ..finish(won ? 1 : 2 + r.nextInt(20), won ? 0 : 2);
              case Step.result: l.leaveResult();
              case Step.end:
            }
          }
          check(l, '$n番 $gen代目 引退');
          expect(titleOf(l), isNotEmpty);
          l = Life.heirOf(l, given: '光', female: r.nextBool(), club: l.heirlooms.isEmpty ? null : pick(l.heirlooms), art: l.mastered.isEmpty ? null : pick(l.mastered), gifts: drawTraits(r));
        }
      }
    });
  }
}
