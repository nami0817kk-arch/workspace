import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/events.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void _add(String a, String b, {bool good = false, bool bad = false}) {}

(Game, Fighter) _setup(int seed, int yearWeek) {
  final g = Game.newGame(seed);
  final f = g.fighters.firstWhere((x) => g.canFight(x));
  f.license = License.a;
  g.fixtures.clear();
  g.offers.clear();
  g.week = 52 + yearWeek;
  return (g, f);
}

void main() {
  test('最強挑戦者決定戦：11月に日本1〜3位へ話が来て、勝てば日本王座の指名挑戦者', () {
    final (g, f) = _setup(1, EvCal.elimCall);
    f
      ..walkKg = 64.5 // ライト級に置く（種の階級によっては上位2人が同点で、2位に置けない）
      ..cls = 8;
    final top = g.ranking(f.cls, Tier.japan).whereType<Npc>().first;
    f.pts = top.points - 0.01;
    expect(g.rankOf(f, Tier.japan), 2);
    g.eventWeek(_add);
    final o = g.offers.singleWhere((o) => o.fighterId == f.id && o.event == Ev.eliminator);
    expect(o.week - g.week, EvCal.elimFight - EvCal.elimCall);
    expect(Offer.fromJson(o.toJson()).event, Ev.eliminator);
    g.eventAfter(f, o, 1);
    expect(g.rankOf(f, Tier.japan), 1);
    expect(f.shotTier, Tier.japan.index);
    expect(f.shotDue, greaterThan(g.week));
    expect(f.honors.last, contains('最強挑戦者決定戦'));
  });

  test('A級トーナメント：8月に申し込み、3つ勝てば優勝して日本ランキングの上位へ', () {
    final (g, f) = _setup(2, EvCal.aEntryFrom);
    f.pts = 7.0;
    expect(g.canEnterAClass(f), isTrue);
    g.enterAClass(f);
    expect(g.canEnterAClass(f), isFalse);
    // 保存しても残る
    expect(Game.fromJson(g.toJson()).aClass[f.id], 0);
    for (var i = 0; i < 3; i++) {
      g.week = 52 + EvCal.aRounds[i] - 5;
      g.eventWeek(_add);
      final o = g.fixtures.singleWhere((o) => o.fighterId == f.id && o.event == Ev.aClass && o.eventRound == i + 1);
      expect(o.rounds, 8);
      g.fixtures.remove(o);
      g.eventAfter(f, o, 1);
    }
    expect(g.inAClass(f), isFalse);
    expect(g.rankOf(f, Tier.japan), lessThanOrEqualTo(6));
    expect(f.honors.last, contains('A級トーナメント優勝'));
  });

  test('A級トーナメント：負けたらそこで敗退。日本ランキング6位以内やC級は出られない', () {
    final (g, f) = _setup(3, EvCal.aEntryFrom + 1);
    f.pts = 7.0;
    g.enterAClass(f);
    g.week = 52 + EvCal.aRounds[0] - 5;
    g.eventWeek(_add);
    final o = g.fixtures.singleWhere((o) => o.event == Ev.aClass);
    g.eventAfter(f, o, -1);
    expect(g.inAClass(f), isFalse);
    final (g2, f2) = _setup(4, EvCal.aEntryFrom);
    f2.license = License.c;
    expect(g2.canEnterAClass(f2), isFalse);
    f2.license = License.a;
    f2.pts = g2.ranking(f2.cls, Tier.japan).whereType<Npc>().first.points + 0.1;
    expect(g2.canEnterAClass(f2), isFalse);
    g2.week = 52 + EvCal.aEntryTo + 1;
    f2.pts = 7.0;
    expect(g2.canEnterAClass(f2), isFalse); // 申し込みの期間の外
  });

  test('大晦日の興行：人気の高い選手を1人招待、報酬はふつうの2倍、勝てば人気+10', () {
    final (g, f) = _setup(5, EvCal.nyeCall);
    for (final x in g.fighters) {
      x.fans = 5;
    }
    f.fans = 50;
    g.eventWeek(_add);
    final o = g.offers.singleWhere((o) => o.event == Ev.newYear);
    expect(o.fighterId, f.id);
    expect(o.week - g.week, EvCal.nyeFight - EvCal.nyeCall);
    expect(o.purse, greaterThanOrEqualTo(purseFor(o.rounds, ranked: true) * 2 - 1000));
    final fans = f.fans;
    g.eventAfter(f, o, 1);
    expect(f.fans, fans + 10);
    // 人気が足りなければ招待は来ない
    final (g2, _) = _setup(6, EvCal.nyeCall);
    for (final x in g2.fighters) {
      x.fans = 10;
    }
    g2.eventWeek(_add);
    expect(g2.offers.where((o) => o.event == Ev.newYear), isEmpty);
  });

  test('海外遠征：渡航費を払って敵地の試合が決まり、2週前から現地。アメリカは上位の選手だけ', () {
    final (g, f) = _setup(7, 10);
    f.pts = 7.0;
    g.gym.money = 5000000;
    expect(g.tripBlock(f, Trip.usa), isNotNull);
    expect(g.tripBlock(f, Trip.philippines), isNull);
    g.goTrip(f, Trip.mexico);
    expect(g.gym.money, 5000000 - Trip.mexico.cost);
    final o = g.fixtures.singleWhere((o) => o.fighterId == f.id);
    expect(o.away, isTrue);
    expect(o.event, Ev.tripBase + Trip.mexico.index);
    expect(o.week - g.week, inInclusiveRange(6, 10));
    expect(g.abroad(f), isFalse);
    g.week = o.week - 2;
    expect(g.abroad(f), isTrue);
    expect(g.tripBlock(f, Trip.philippines), isNotNull); // もう試合がある
    final chin = f.stats[Stat.chin]!;
    g.eventAfter(f, o, 1);
    expect(f.stats[Stat.chin]!, greaterThan(chin));
  });
}
