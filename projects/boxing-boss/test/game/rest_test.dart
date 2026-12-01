import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/spirit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Fighter afterFight(Game g, int res) {
    final f = g.fighters.first;
    f.restWeeks = 2;
    f.lastResult = res;
    f.talked = false;
    f.restChoice = 0;
    f.restWay = RestWay.full;
    f.restPerks = 0;
    f.moodWeeks = res == 1 ? 3 : -4;
    return f;
  }

  test('休む期間を選べる：短くで1週減り、長くで2週延びる。戻すと元の週', () {
    final g = Game.newGame(2);
    final f = afterFight(g, 1);
    g.setRestChoice(f, -1);
    expect(f.restWeeks, 1);
    g.setRestChoice(f, 1);
    expect(f.restWeeks, 4);
    g.setRestChoice(f, 0);
    expect(f.restWeeks, 2);
  });

  test('過ごし方：労うはお金と引き換えに信頼とやる気、取材は勝った後だけ', () {
    final g = Game.newGame(3);
    final f = afterFight(g, -1);
    final money = g.gym.money, trust = f.trust;
    expect(g.setRestWay(f, RestWay.media), isFalse);
    expect(g.setRestWay(f, RestWay.treat), isTrue);
    expect(g.gym.money, money - 20000);
    expect(f.trust, greaterThan(trust));
    expect(f.moodWeeks, greaterThan(-4)); // 落ち込みが短くなる
    // 2度目は払わない
    g.setRestWay(f, RestWay.full);
    g.setRestWay(f, RestWay.treat);
    expect(g.gym.money, money - 20000);
  });

  test('試合を見返すと読みが伸び、休養が明けると知らせが出る', () {
    final g = Game.newGame(4);
    final f = afterFight(g, 1);
    f.restWeeks = 1;
    final read = f.stats[Stat.read]!;
    f.ceil[Stat.read] = 20;
    g.setRestWay(f, RestWay.film);
    final notes = g.nextWeek().notes.map((n) => n.ja).toList();
    expect(f.stats[Stat.read]!, greaterThan(read));
    expect(notes.any((n) => n.contains('休養が明け')), isTrue);
    expect(f.restWay, RestWay.full);
  });

  test('叱ると、見返したい負けず嫌いには効きやすく、期待を背負う大舞台で固まる選手には裏目に出やすい（揺れはある）', () {
    final g = Game.newGame(5);
    final f = afterFight(g, -1);
    final h = g.fighters[1];
    f.traits
      ..clear()
      ..add(Trait.hatesLosing);
    f.reason = Reason.prove;
    h.traits
      ..clear()
      ..add(Trait.bigStageNerves);
    h.reason = Reason.expect;
    for (final x in [f, h]) {
      x.x['tw'] = {};
      x.x.remove('rh'); // 本当の理由は隠していない
      x.fatigue = 20;
    }
    for (var i = 0; i < 200; i++) {
      for (final x in [f, h]) {
        x.lastResult = -1;
        x.talked = false;
        x.trust = 50;
        g.afterWord(x, AfterWord.scold);
      }
    }
    final fm = f.memo['scold']!, hm = h.memo['scold']!;
    expect(fm[0], greaterThan(120)); // ◎：7割ほど効く
    expect(hm[2], greaterThan(80)); // ×：半分ほど逆効果
    expect(fm[2], greaterThan(0)); // ◎でも、たまに裏目に出る
    expect(f.talked, isTrue);
  });

  test('乗っていると伸びが良く、落ち込んでいると伸びが落ちる', () {
    double gain(int mood) {
      final g = Game.newGame(9);
      final f = g.fighters.first;
      for (var d = 0; d < 6; d++) {
        g.setMenu(f, d, d == 5 ? Train.rest : Train.mitt);
      }
      f.fatigue = 0;
      f.moodWeeks = mood;
      g.nextWeek();
      return f.lastGain.values.fold(0.0, (a, b) => a + b);
    }

    expect(gain(3), greaterThan(gain(0)));
    expect(gain(-3), lessThan(gain(0)));
  });
}
