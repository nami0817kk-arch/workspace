/// 落ちてから戻るまで（2026-12-04、1.3.0 の B）。
///
/// ①市場は悪い季を2季（30歳からは3季）覚える ②新しい監督の信頼は
/// 来た経緯で変わる ③構想外から戻る道を選べる、どれにも代償がある。
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/formulas.dart';
import 'package:soccer_career/game/market_memory.dart';
import 'package:soccer_career/game/world.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/comeback.dart';
import 'package:soccer_career/models/reputation.dart';
import 'package:soccer_career/models/season.dart';

import 'ui_test.dart' as ui_test;

CareerState _career({int seed = 3, int age = 26}) =>
    CareerEngine(random: Random(seed)).startCareer(
      name: 'T',
      position: Position.cm,
      age: age,
      agent: Agent.pool.first,
    );

SeasonRecord _record(
  int year, {
  bool frozenOut = false,
  bool relegated = false,
  int apps = 30,
  double rating = 7.0,
}) => SeasonRecord(
  year: year,
  clubName: 'X',
  tier: 1,
  leaguePosition: 8,
  stats: SeasonStats(
    appearances: apps,
    goals: 0,
    assists: 0,
    averageRating: rating,
  ),
  frozenOut: frozenOut,
  relegated: relegated,
);

void main() {
  group('市場は悪い季を覚えている', () {
    test('悪い季の種類を、重いほうから1つ数える', () {
      BadSeason? kind({
        bool frozen = false,
        int apps = 30,
        double rating = 7.0,
        bool relegated = false,
        bool loan = false,
      }) => MarketMemory.kindOf(
        frozenOut: frozen,
        appearances: apps,
        averageRating: rating,
        relegated: relegated,
        onLoan: loan,
      );
      expect(kind(), isNull);
      expect(kind(frozen: true, apps: 0), BadSeason.frozenOut);
      expect(kind(apps: 0), BadSeason.noApps);
      // ローンの季は、出られる場所へ行った季。無出場に数えない。
      expect(kind(apps: 0, loan: true), isNull);
      expect(kind(relegated: true), BadSeason.relegated);
      expect(kind(rating: Formulas.stainRating - 0.1), BadSeason.poorRating);
      // 出場が少ない季の評価は数えない（数試合の平均は当てにならない）。
      expect(kind(apps: 3, rating: 5.0), isNull);
    });

    test('2季覚える。30歳からは3季', () {
      List<SeasonRecord> three(int year) => [
        _record(year - 3, apps: 0),
        _record(year - 2, apps: 0),
        _record(year - 1, apps: 0),
      ];
      final young = _career(age: 25);
      young.history = three(young.year);
      // 季の途中は、終えた季から数える。3年前の無出場はもう忘れている。
      expect(MarketMemory.of(young).count, 2);

      final old = _career(age: 31);
      old.history = three(old.year);
      expect(MarketMemory.of(old).count, 3);
    });

    test('季の途中は、今季を数えない（出場0を無出場と取り違えない）', () {
      final s = _career();
      expect(s.seasonStats.appearances, 0);
      expect(MarketMemory.of(s).isEmpty, isTrue);
    });

    test('覚えている季が多いほど、届く先が下がり年俸が低く出る', () {
      const one = MarketMemory([(year: 2030, kind: BadSeason.noApps)]);
      const two = MarketMemory([
        (year: 2030, kind: BadSeason.noApps),
        (year: 2029, kind: BadSeason.relegated),
      ]);
      expect(two.reachPenalty, greaterThan(one.reachPenalty));
      expect(two.salaryFactor, lessThan(one.salaryFactor));
      expect(const MarketMemory([]).label, isNull);
      expect(two.label, contains('2030'));
    });

    test('構想外の季は、市場の話の年俸を下げる', () {
      final clean = _career(seed: 5);
      final stained = _career(seed: 5);
      stained.history = [_record(stained.year - 1, frozenOut: true)];
      clean.history = [_record(clean.year - 1)];
      double best(CareerState s) {
        final offers = CareerEngine(random: Random(1))
            .offersFor(s..contractYears = 1)
            .where((o) => !o.loan && !o.isRenewal)
            .map((o) => o.salary)
            .toList();
        return offers.isEmpty ? 0 : offers.reduce(max).toDouble();
      }

      final a = best(clean);
      final b = best(stained);
      if (a > 0 && b > 0) expect(b, lessThan(a));
    });

    test('季の記録は構想外と降格を保存に乗せ、古い保存データでは false', () {
      final r = _record(2030, frozenOut: true, relegated: true);
      final back = SeasonRecord.fromJson(r.toJson());
      expect(back.frozenOut, isTrue);
      expect(back.relegated, isTrue);
      final old = r.toJson()
        ..remove('frozenOut')
        ..remove('relegated');
      final legacy = SeasonRecord.fromJson(old);
      expect(legacy.frozenOut, isFalse);
      expect(legacy.relegated, isFalse);
    });
  });

  group('構想外から戻る道', () {
    test('構想外でなければ選べない。一度選んだら決め直せない', () async {
      final c = await ui_test.newCareer(age: 26);
      await c.setComeback(Comeback.stay);
      expect(c.state!.comeback, isNull);

      c.state!.relations = const Relations(manager: Formulas.frozenOutTrust - 1);
      await c.setComeback(Comeback.drop);
      expect(c.state!.comeback, Comeback.drop);
      await c.setComeback(Comeback.stay);
      expect(c.state!.comeback, Comeback.drop);
    });

    test('残って課題をこなせば、毎節、信頼が戻り、気持ちが削れる', () async {
      final c = await ui_test.newCareer(age: 26);
      final s = c.state!;
      s.relations = const Relations(manager: Formulas.frozenOutTrust - 6);
      await c.setComeback(Comeback.stay);
      final trust = s.relations.manager;
      await c.simulateMatch();
      // 構想外のあいだは出られないので、ほかの理由で信頼は動かない。
      expect(c.state!.relations.manager, greaterThan(trust));
    });

    test('区切りまで進めると、構想外なら残って課題を選ぶ。人が選んでいれば触らない', () async {
      final c = await ui_test.newCareer(age: 26);
      await c.simulateMatch();
      expect(c.state!.comeback, isNull, reason: '1試合ずつ進めるときは選ばない');
      c.state!.relations = const Relations(manager: Formulas.frozenOutTrust - 1);
      await c.simulateMatch();
      expect(c.state!.comeback, isNull, reason: '1試合ずつ進めるときは選ばない');
      await c.simulateUntilEvent(limit: 1);
      expect(c.state!.comeback, Comeback.stay);

      final chosen = await ui_test.newCareer(age: 26);
      chosen.state!.relations =
          const Relations(manager: Formulas.frozenOutTrust - 1);
      await chosen.setComeback(Comeback.loan);
      await chosen.simulateUntilEvent(limit: 1);
      expect(chosen.state!.comeback, Comeback.loan);
    });

    test('保存に乗り、知らない保存データでは「まだ決めていない」', () {
      final s = _career()..comeback = Comeback.loan;
      expect(CareerState.fromJson(s.toJson()).comeback, Comeback.loan);
      final old = s.toJson()..remove('comeback');
      expect(CareerState.fromJson(old).comeback, isNull);
    });

    test('格下へ移る道は、季末に自分より下のクラブから必ず話が来る', () {
      final s = _career(age: 28);
      s.relations = const Relations(manager: Formulas.frozenOutTrust - 1);
      s.comeback = Comeback.drop;
      final offers = CareerEngine(random: Random(2)).offersFor(s);
      final down = offers.where(
        (o) => !o.loan && o.club.strength <= s.player.overall - 3,
      );
      expect(down, isNotEmpty);
    });

    test('期限付きの道は、ローンの話が必ず1件来る', () {
      final s = _career(age: 28);
      s.relations = const Relations(manager: Formulas.frozenOutTrust - 1);
      s.comeback = Comeback.loan;
      final offers = CareerEngine(random: Random(2)).offersFor(s);
      expect(offers.where((o) => o.loan).length, 1);
    });
  });

  group('新しい監督の信頼は、来た経緯で変わる', () {
    int trustAfterMove(Comeback? path, {required bool frozen}) {
      final engine = CareerEngine(random: Random(4));
      final s = _career(age: 28);
      if (frozen) {
        s.relations = const Relations(manager: Formulas.frozenOutTrust - 1);
      }
      s.comeback = path;
      // 同じ国のリーグから、別のクラブを1つ。話の中身ではなく、
      // 移ったときの信頼だけを見る。
      final other = World.buildLeague(s.club.countryId, s.club.tier)
          .firstWhere((c) => c.id != s.club.id);
      final offer = TransferOffer(
        club: other,
        reason: '',
        salary: s.salary,
        role: '',
        years: 2,
      );
      return engine.advanceSeason(s, accepted: offer).relations.manager;
    }

    test('ふつうに移れば 50、逃げるように来れば低く、格下へ移る道なら高い', () {
      expect(trustAfterMove(null, frozen: false), 50);
      expect(trustAfterMove(null, frozen: true), Formulas.fledTrust);
      expect(
        trustAfterMove(Comeback.drop, frozen: true),
        Formulas.comebackDropTrust,
      );
    });

    test('戻り方は季をまたいで残さない', () {
      final engine = CareerEngine(random: Random(4));
      final s = _career(age: 28)
        ..relations = const Relations(manager: Formulas.frozenOutTrust - 1)
        ..comeback = Comeback.stay;
      final renewal = engine.renewalOffer(s);
      final next = engine.advanceSeason(s, accepted: renewal);
      expect(next.comeback, isNull);
    });
  });
}
