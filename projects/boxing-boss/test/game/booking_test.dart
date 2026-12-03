import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/promo.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('④ア 届いた話にプロモーターが付き、付き合いは受ける・断るで動く', () {
    final g = Game.newGame(3);
    for (var i = 0; i < 30 && g.offers.isEmpty; i++) {
      g.nextWeek();
    }
    expect(g.offers, isNotEmpty);
    final o = g.offers.first;
    expect(o.ox['pm'], isNotNull);
    final before = g.proRel[o.promoter.index];
    g.acceptOffer(o);
    expect(g.proRel[o.promoter.index], greaterThan(before));
    // 専属契約は付き合い60から
    expect(g.canSign(Promoter.majorTv), isFalse);
    g.proAdd(Promoter.majorTv, 60);
    expect(g.signExclusive(Promoter.majorTv), isTrue);
    expect(g.exclusive, Promoter.majorTv);
  });

  test('④イ 交渉の6項目・求めるほど流れやすい・保存', () {
    final g = Game.newGame(4);
    for (var i = 0; i < 30 && g.offers.isEmpty; i++) {
      g.nextWeek();
    }
    final o = g.offers.first;
    final small = g.askRisk(o, const Ask(purseUp: 1));
    final big = g.askRisk(o, const Ask(purseUp: 3, later: true, judges: true, rematch: true, tvSlot: true));
    expect(big, greaterThan(small));
    final a = Ask.fromJson(const Ask(purseUp: 2, judges: true).toJson());
    expect(a.purseUp, 2);
    expect(a.judges, isTrue);
    final j = Offer.fromJson(o.toJson());
    expect(j.ox['pm'], o.ox['pm']);
  });

  test('④エ 団体ごとの世界ランキングは団体で違い、返上の理由で後が変わる', () {
    final g = Game.newGame(5);
    final f = g.fighters.first;
    f
      ..walkKg = 64.5 // ライト級に置く（種で階級が変わると世界ランキングの顔ぶれも変わるため）
      ..cls = 8;
    f.pts = tierFloor(Tier.world) + 0.5;
    final ranks = [for (final b in Belt.of(Tier.world)) g.orgRank(f, b)];
    expect(ranks.every((r) => r < 99), isTrue);
    expect(g.orgRanksLine(f), contains('位'));
    final w = g.worldOf(f.cls);
    w.champs[Belt.japan] = -f.id;
    g.vacateBelt(f, Belt.japan, 2);
    expect(f.x['rest'], isNull); // 元気なら休養王者にはなれない（0.45.0）
    f.injuryWeeks = 10;
    g.vacateBelt(f, Belt.japan, 2);
    expect(f.x['rest'], 1); // 怪我・休養は休養王者
    expect(g.beltsOf(f), contains(Belt.japan));
    f.x.remove('rest');
    g.vacateBelt(f, Belt.japan, 0);
    expect(g.beltsOf(f), isNot(contains(Belt.japan)));
    expect(f.pts, greaterThanOrEqualTo(tierFloor(Tier.asia)));
  });

  test('④キ 会場は5つ・宣伝で客の入りが増える', () {
    final g = Game.newGame(6);
    expect(venues.length, 5);
    final card = g.fighters.take(1).toList();
    expect(g.showFill(card, promo: 7), greaterThan(g.showFill(card)));
  });
}
