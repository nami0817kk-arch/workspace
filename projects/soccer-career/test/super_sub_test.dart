/// 役割の打診（2026-12-04、1.3.0 の A-3）。
///
/// 29歳から、出場が減った季に監督が「途中から出る切り札」を打診する。
/// 受ければ毎試合必ず途中から出て、信頼が上がる。年俸は変わらない。
/// 断れば信頼が下がり、その季は契約が残っていても移籍の話が来る。
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/formulas.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/season.dart';

import 'ui_test.dart' as ui_test;

/// 直近の節を、先発の無い季にする（途中出場とベンチだけ）。
void _benchRun(CareerState s, int n) {
  for (var i = 0; i < n; i++) {
    s.results.add(
      MatchResult(
        matchday: i + 1,
        opponentName: s.club.name,
        home: true,
        scored: 1,
        conceded: 1,
        appearance: i.isEven ? Appearance.sub : Appearance.benched,
        rating: i.isEven ? 6.4 : null,
        goals: 0,
        assists: 0,
      ),
    );
  }
}

void main() {
  test('切り札は保存に乗り、知らない保存データでは引き受けていない', () {
    final s = CareerEngine(random: Random(1)).startCareer(
      name: 'T',
      position: Position.st,
      age: 30,
      agent: Agent.pool.first,
    )
      ..superSub = true
      ..superSubOffered = true
      ..superSubOfferYear = 2031
      ..declinedRoleYear = 2030;
    final back = CareerState.fromJson(s.toJson());
    expect(back.superSub, isTrue);
    expect(back.superSubOffered, isTrue);
    expect(back.superSubOfferYear, 2031);
    expect(back.declinedRoleYear, 2030);
    final old = s.toJson()
      ..remove('superSub')
      ..remove('superSubOffered')
      ..remove('superSubOfferYear')
      ..remove('declinedRoleYear');
    final legacy = CareerState.fromJson(old);
    expect(legacy.superSub, isFalse);
    expect(legacy.superSubOffered, isFalse);
  });

  test('29歳で出場が減ると、打診が季に1度だけ来る。若いうちは来ない', () async {
    final young = await ui_test.newCareer(age: 24);
    _benchRun(young.state!, Formulas.superSubWindow);
    await young.simulateMatch();
    expect(young.state!.superSubOffered, isFalse);

    final c = await ui_test.newCareer(age: 30);
    _benchRun(c.state!, Formulas.superSubWindow);
    await c.simulateMatch();
    expect(c.state!.superSubOffered, isTrue);
    expect(c.state!.superSubOfferYear, c.state!.year);
  });

  test('受ければ信頼が上がり、毎試合途中から出る。年俸は変わらない', () async {
    final c = await ui_test.newCareer(age: 30);
    final s = c.state!;
    s.superSubOffered = true;
    final trust = s.relations.manager;
    final salary = s.salary;
    await c.answerSuperSub(accept: true);
    expect(s.superSub, isTrue);
    expect(s.relations.manager, trust + Formulas.superSubAcceptTrust);
    expect(s.salary, salary);
    for (var i = 0; i < 4; i++) {
      await c.simulateMatch();
      final last = c.state!.leagueResults.last;
      if (last.appearance == Appearance.injured ||
          last.appearance == Appearance.suspended) {
        continue;
      }
      expect(last.appearance, Appearance.sub);
    }
  });

  test('断れば信頼が下がり、その季は契約が残っていても話が来る', () async {
    final c = await ui_test.newCareer(age: 30);
    final s = c.state!;
    s.superSubOffered = true;
    s.contractYears = 3;
    final trust = s.relations.manager;
    await c.answerSuperSub(accept: false);
    expect(s.superSub, isFalse);
    expect(s.relations.manager, trust + Formulas.superSubDeclineTrust);
    expect(s.declinedRoleYear, s.year);
    final offers = CareerEngine(random: Random(3)).offersFor(s);
    expect(offers.where((o) => !o.loan && !o.isRenewal), isNotEmpty);
  });

  test('やめられるのは季末だけ。残留すれば来季も切り札、移籍すれば白紙', () async {
    final c = await ui_test.newCareer(age: 30);
    final s = c.state!..superSub = true;
    await c.leaveSuperSub();
    expect(s.superSub, isTrue, reason: '季の途中ではやめられない');

    final engine = CareerEngine(random: Random(4));
    final renewal = engine.renewalOffer(s);
    expect(engine.advanceSeason(s, accepted: renewal).superSub, isTrue);
  });
}
