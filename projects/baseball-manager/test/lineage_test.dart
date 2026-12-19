import 'dart:math';

import 'package:baseball_manager/game/career.dart';
import 'package:baseball_manager/game/characters.dart';
import 'package:baseball_manager/game/game.dart';
import 'package:baseball_manager/game/heritage.dart';
import 'package:baseball_manager/game/life.dart';
import 'package:baseball_manager/game/path.dart';
import 'package:baseball_manager/game/player.dart';
import 'package:baseball_manager/game/snapshot.dart';
import 'package:baseball_manager/game/traits.dart';
import 'package:baseball_manager/ui/history.dart';
import 'package:flutter_test/flutter_test.dart';

// 1.1.0 の周回: 殿堂の先輩が出てくる・受け継いだものを見せる・何人目と前の選手との比較。

PlayerSnapshot _parent() => const PlayerSnapshot(
      name: '親',
      role: Role.batter,
      age: 40,
      stage: Stage.retired,
      potential: 95,
      abilities: {Ability.contact: 80},
      traits: {Trait.genius, Trait.clutch},
      gifts: {Ability.contact: 2, Ability.power: 2},
      records: [],
      events: [],
      overallHistory: [10, 20],
      endingTitle: 'レジェンド',
      married: true,
    );

const _senpai = [
  Senpai(
      name: '先輩 一郎',
      number: 1,
      role: Role.batter,
      title: '一流選手',
      homeRuns: 1,
      wins: 0,
      manager: true),
  Senpai(
      name: '先輩 二郎',
      number: 2,
      role: Role.pitcher,
      title: 'レギュラー',
      homeRuns: 0,
      wins: 3),
];

/// プロで数年やって引退するまで進める。
void _playLife(Game g, {int retireAge = 30}) {
  var steps = 0;
  while (g.phase != Phase.retired) {
    if (++steps > 4000) fail('終わらない');
    g.autoSpend();
    switch (g.phase) {
      case Phase.term:
        if (g.stage == Stage.pro && g.player.age >= retireAge) {
          g.retire();
        } else {
          g.choose(g.condition.fatigue >= 60 ? Plan.rest : Plan.train,
              Ability.power);
        }
      case Phase.event:
        g.resolveEvent(0);
      case Phase.pathChoice:
        g.chooseRoute(Course.university);
      case Phase.retired:
        break;
    }
  }
}

void main() {
  group('受け継いだもの', () {
    test('ふつうに始めた選手は空、二世は親ゆずりのぶんが残る', () {
      final plain =
          Game.newGame(name: 'こ', role: Role.batter, rng: Random(1));
      expect(plain.heritage.isEmpty, isTrue);

      var withTrait = 0, withGift = 0;
      for (var s = 0; s < 200; s++) {
        final g = Game.newGame(
            name: 'こ', role: Role.batter, rng: Random(s), parent: _parent());
        final h = g.heritage;
        // 親の素質95の子は、ふつうに生まれたときより必ず素質が上がる
        expect(h.potentialBonus, greaterThan(0), reason: 'seed=$s');
        for (final t in h.parentTraits) {
          expect(g.player.traits, contains(t));
          expect(_parent().traits, contains(t));
        }
        if (h.parentTraits.isNotEmpty) withTrait++;
        if (h.giftAbility != null) {
          withGift++;
          expect(g.player.gifts[h.giftAbility!], greaterThanOrEqualTo(-1));
        }
      }
      expect(withTrait, greaterThan(50));
      expect(withGift, greaterThan(50));
    });

    test('継承ポイントで持たせた特性が残る', () {
      final g = Game.newGame(
          name: 'こ',
          role: Role.batter,
          rng: Random(3),
          carry: Trait.clutch);
      expect(g.heritage.carried, Trait.clutch);
      expect(g.heritage.traits, contains(Trait.clutch));
    });

    test('先輩を渡しても生まれ(乱数の並び)は変わらない', () {
      for (var s = 0; s < 30; s++) {
        final a = Game.newGame(
            name: 'こ', role: Role.batter, rng: Random(s), parent: _parent());
        final b = Game.newGame(
            name: 'こ',
            role: Role.batter,
            rng: Random(s),
            parent: _parent(),
            senpai: _senpai);
        expect(b.player.potential, a.player.potential);
        expect(b.player.traits, a.player.traits);
        expect(b.player.gifts, a.player.gifts);
      }
    });

    test('保存して読み直しても残る(古いセーブは空)', () {
      final g = Game.newGame(
          name: 'こ',
          role: Role.batter,
          rng: Random(5),
          parent: _parent(),
          carry: Trait.clutch,
          senpai: _senpai);
      g.senpaiManager = '先輩 一郎';
      g.senpaiPassed = true;
      final r = Game.fromJson(g.toJson(), Random(0));
      expect(r.heritage.toJson(), g.heritage.toJson());
      expect([for (final s in r.senpai) s.toJson()],
          [for (final s in g.senpai) s.toJson()]);
      expect(r.senpaiManager, '先輩 一郎');
      expect(r.senpaiPassed, isTrue);
      // 写しにも入る
      final snap = PlayerSnapshot.fromJson(PlayerSnapshot.fromGame(g).toJson());
      expect(snap.heritage.toJson(), g.heritage.toJson());

      final old = g.toJson()
        ..remove('heritage')
        ..remove('senpai')
        ..remove('senpaiManager')
        ..remove('senpaiPassed');
      final o = Game.fromJson(old, Random(0));
      expect(o.heritage.isEmpty, isTrue);
      expect(o.senpai, isEmpty);
      expect(o.senpaiManager, isNull);
      expect(o.senpaiPassed, isFalse);
    });

    test('コーチの肩書きは保存で残る', () {
      final c = Character(
          id: 'coach', name: '先輩 一郎', kind: Kind.coach, note: '殿堂の先輩・x');
      expect(Character.fromJson(c.toJson()).note, '殿堂の先輩・x');
      expect(
          Character.fromJson({'id': 'coach', 'kind': 'coach'}).note, isNull);
    });
  });

  group('殿堂の先輩が出てくる', () {
    test('先輩がコーチ・監督になり、記録を超えると知らせる。先輩がいなければ何も出ない', () {
      var coached = 0, managed = 0, passed = 0, pros = 0;
      for (var s = 0; s < 30; s++) {
        final g = Game.newGame(
            name: 't',
            role: Role.batter,
            rng: Random(s),
            potential: 100,
            senpai: _senpai);
        _playLife(g);
        if (g.log.any((l) => l.contains('新しいコーチは、殿堂の先輩'))) {
          coached++;
          expect(g.lifeLog.any((e) => e.kind == 'senpai'), isTrue);
        }
        if (g.turnedPro) pros++;
        if (g.senpaiManager != null) {
          managed++;
          // 監督になれるのは、引退後に監督を選んだ先輩だけ
          expect(g.senpaiManager, '先輩 一郎');
        }
        if (g.senpaiPassed) {
          passed++;
          expect(g.log.any((l) => l.contains('通算1本塁打を超えた')), isTrue);
        }
      }
      expect(coached, greaterThan(0));
      expect(pros, greaterThan(0));
      expect(managed, greaterThan(0));
      expect(passed, greaterThan(0));

      final none = Game.newGame(
          name: 't', role: Role.batter, rng: Random(0), potential: 100);
      _playLife(none);
      expect(none.log.any((l) => l.contains('殿堂の先輩')), isFalse);
      expect(none.senpaiManager, isNull);
    });

    test('先輩の記録は役割で比べる(打者は本塁打、投手は勝利)。記録が0の人は選ばない', () {
      expect(senpaiRecordHolder(_senpai, Role.batter)?.name, '先輩 一郎');
      expect(senpaiRecordHolder(_senpai, Role.twoWay)?.name, '先輩 一郎');
      expect(senpaiRecordHolder(_senpai, Role.pitcher)?.name, '先輩 二郎');
      expect(senpaiRecordHolder(const [], Role.batter), isNull);
      expect(
          senpaiRecordHolder([_senpai[1]], Role.batter), isNull); // 本塁打0
    });
  });

  group('歴代の一覧', () {
    HistoryEntry e(String name, {int number = 0, int peak = 50}) =>
        HistoryEntry(
          name: name,
          title: 'レギュラー',
          role: Role.batter,
          madePro: true,
          proYears: 5,
          peakOverall: peak,
          championships: 0,
          married: false,
          wasTwoWay: false,
          number: number,
        );

    test('番号の無い古い記録は、古い順に1から振る。次は最大+1', () {
      final h = numberHistory([e('c'), e('b'), e('a')]);
      expect([for (final x in h) x.number], [3, 2, 1]);
      expect(nextNumber(h), 4);
      // 新しい記録が乗っても、古い記録の番号はずれない
      final h2 = numberHistory([e('d', number: 4), ...h]);
      expect([for (final x in h2) x.number], [4, 3, 2, 1]);
      expect(nextNumber(const []), 1);
      // 保存して読み直しても番号が残る
      expect(HistoryEntry.fromJson(h2.first.toJson()).number, 4);
    });

    test('前の選手と比べた差に ↑↓ が付く', () {
      expect(const Compare('最高評価', 5).text, '最高評価 ↑5');
      expect(const Compare('最高評価', -3).text, '最高評価 ↓3');
      expect(const Compare('最高評価', 0).text, '最高評価 →');
      final cs = compareWith(_parent(), 70, null, 60);
      expect(cs.single.text, '最高評価 ↑10');
      final two = compareWith(_parent(), 70, _parent(), 60);
      expect([for (final c in two) c.label], ['最高評価', '通算本塁打']);
    });

    test('先輩になるのはプロ入りした選手だけ', () {
      final pro = e('p', number: 2);
      final amateur = HistoryEntry(
        name: 'a',
        title: '',
        role: Role.batter,
        madePro: false,
        proYears: 0,
        peakOverall: 30,
        championships: 0,
        married: false,
        wasTwoWay: false,
        snapshot: _parent(),
        number: 1,
      );
      final withSnap = HistoryEntry(
        name: pro.name,
        title: pro.title,
        role: pro.role,
        madePro: true,
        proYears: 5,
        peakOverall: 50,
        championships: 0,
        married: false,
        wasTwoWay: false,
        snapshot: _parent(),
        number: 2,
      );
      final s = senpaiOf([withSnap, amateur]);
      expect(s.length, 1);
      expect(s.single.number, 2);
      expect(s.single.label, '親(2人目・レギュラー)');
    });
  });
}
