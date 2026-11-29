import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/game.dart';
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

  test('負けず嫌いは叱ると発奮し、大舞台で固まる選手は叱ると落ち込む', () {
    final g = Game.newGame(5);
    final f = afterFight(g, -1);
    f.traits
      ..clear()
      ..add(Trait.hatesLosing);
    g.afterWord(f, AfterWord.scold);
    expect(f.moodWeeks, 0);
    expect(f.boostWeeks, greaterThan(0));
    expect(f.talked, isTrue);

    final h = g.fighters[1];
    h.lastResult = -1;
    h.talked = false;
    h.moodWeeks = -4;
    h.traits
      ..clear()
      ..add(Trait.bigStageNerves);
    g.afterWord(h, AfterWord.scold);
    expect(h.moodWeeks, lessThan(-4));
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
