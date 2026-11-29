import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'persona.dart';
import 'world.dart';

/// 交渉で求めること
class Ask {
  const Ask({this.morePurse = false, this.home = false, this.later = false, this.rematch = false});
  final bool morePurse; // 報酬を上げる（+25%）
  final bool home; // 地元でやる（敵地なら）
  final bool later; // 試合を3週あとにする
  final bool rematch; // 負けたら再戦の約束
  int get count => [morePurse, home, later, rematch].where((x) => x).length;
}

/// 自主興行の会場
class Venue {
  const Venue(this.ja, this.en, this.seats, this.cost, this.rep);
  final String ja, en;
  final int seats, cost, rep;
  String get label => tr(ja, en);
}

const venues = [
  Venue('地元の体育館', 'Local sports hall', 600, 400000, 35),
  Venue('中ホール', 'Mid-size hall', 2000, 1500000, 50),
  Venue('大きなアリーナ', 'Big arena', 10000, 8000000, 75),
];

const ticketPrice = 5000;
const tvRep = 55;

/// 自主興行（自分のジムが主催する興行）
class Show {
  Show(this.id, this.week, this.venue, this.tv, this.fighterIds);
  final int id, week, venue;
  final bool tv;
  final List<int> fighterIds;
  Map<String, dynamic> toJson() => {'id': id, 'w': week, 'v': venue, 'tv': tv ? 1 : 0, 'f': fighterIds};
  factory Show.fromJson(Map<String, dynamic> j) => Show(j['id'] ?? 0, j['w'] ?? 0, ((j['v'] as int?) ?? 0).clamp(0, venues.length - 1), j['tv'] == 1, ((j['f'] as List?) ?? []).cast<int>());
}

extension Promo on Game {
  // ---------- 交渉 ----------
  /// 話が流れる見込み（求めることが多いほど・相手が格上ほど高い。評判が高いと下がる）
  double walkRisk(Offer o, Ask a) {
    if (a.count == 0) return 0;
    final f = fighter(o.fighterId);
    final up = f == null ? 0.0 : (o.opp.rating - f.overall).clamp(-2.0, 3.0);
    return (0.06 + a.count * 0.1 + (a.morePurse ? 0.06 : 0) + (o.title != null ? 0.05 : 0) + up * 0.04 - gym.reputation / 600 - (bg == Background.salesman ? 0.08 : 0)).clamp(0.03, 0.85);
  }

  /// 条件を返す。通れば条件が変わり、だめなら話が流れる
  bool negotiate(Offer o, Ask a) {
    if (!offers.contains(o) || o.negotiated || a.count == 0) return false;
    o.negotiated = true;
    if (rng.chance(walkRisk(o, a))) {
      offers.remove(o);
      note('${o.opp.fullName}の陣営は条件をのまず、話は流れた', '${o.opp.fullName}\'s camp walked away from the deal', bad: true);
      return false;
    }
    if (a.morePurse) o.purse = (o.purse * 1.25).round();
    if (a.home && o.away) {
      o.away = false;
      o.purse = (o.purse / 1.3).round();
    }
    if (a.later) o.week += 3;
    if (a.rematch) o.rematch = true;
    note('${o.opp.fullName}の陣営が条件をのんだ', '${o.opp.fullName}\'s camp agreed to your terms', good: true);
    return true;
  }

  /// 負けたら再戦の約束：しばらくして話が来る
  void rematchAfter(Offer o, int res) {
    if (!o.rematch || res != -1) return;
    final f = fighter(o.fighterId);
    if (f == null) return;
    final t = o.title == null ? null : (titleOfNpc(f.cls, o.opp.id) ?? o.title);
    offers.add(Offer(fighterId: f.id, opp: o.opp, rounds: o.rounds, purse: o.purse, week: week + 14, expires: week + 3, title: t, fromJa: '再戦の約束', fromEn: 'Rematch clause', weak: o.weak)..known = true);
    note('約束どおり、${o.opp.fullName}との再戦の話が来た', 'As agreed, ${o.opp.fullName} offers the rematch', good: true);
  }

  // ---------- 自主興行 ----------
  bool get canPromote => gym.reputation >= venues.first.rep && shows.isEmpty;
  bool venueOpen(int v) => gym.reputation >= venues[v].rep;
  List<Fighter> showable() => [for (final f in fighters) if (!booked(f) && !f.sidelined && !f.away && canFight(f)) f];

  /// 興行の目玉の格（王座・順位）
  int starOf(Fighter f) {
    final b = beltsOf(f);
    if (b.any((x) => x.world)) return 5;
    if (b.any((x) => x.tier == Tier.asia)) return 3;
    if (b.isNotEmpty) return 2;
    return Tier.values.any((t) => rankOf(f, t) != null) ? 1 : 0;
  }

  /// 客の入りの見込み（0〜1）
  double showFill(List<Fighter> card) {
    final star = card.isEmpty ? 0 : card.map(starOf).reduce(math.max);
    return (0.2 + gym.reputation / 200 + star * 0.12 + card.length * 0.03).clamp(0.1, 1.0);
  }

  /// 見込み（入り・出）
  (int, int) showEstimate(int v, bool tv, List<Fighter> card) {
    final star = card.isEmpty ? 0 : card.map(starOf).reduce(math.max);
    final income = (venues[v].seats * showFill(card) * ticketPrice).round() + (tv ? 2000000 * (1 + star) : 0);
    final purses = card.fold<int>(0, (a, f) => a + _showPurse(f));
    return (income, venues[v].cost + purses);
  }

  int _showPurse(Fighter f) => purseFor(licenseRounds(f), ranked: Tier.values.any((t) => rankOf(f, t) != null), reputation: gym.reputation);

  /// 興行を打つ：6週後、選んだ選手それぞれに相手を付けて試合を組む
  Show? planShow(int v, bool tv, List<Fighter> card) {
    if (!canPromote || !venueOpen(v) || card.isEmpty || (tv && gym.reputation < tvRep)) return null;
    final when = week + 8;
    final s = Show(nextId++, when, v, tv, [for (final f in card) f.id]);
    for (final f in card) {
      // 相手は同じくらいの力（ランキングの近くにいればその選手）
      Npc? opp;
      for (final t in Tier.values.reversed) {
        final near = worldOf(f.cls).ranked[t]!.where((n) => !worldOf(f.cls).isChamp(n.id) && (n.points - f.pts).abs() < 0.8).toList();
        if (near.isNotEmpty) {
          opp = rng.pick(near);
          break;
        }
      }
      opp ??= Npc.make(rng, nextId++, f.cls, rng.chance(0.7) ? 'jp' : 'as', (f.overall + rng.gauss() * 0.6 - 0.3).clamp(2.5, 16.0), journeyman: true)..pts = null;
      fixtures.add(Offer(fighterId: f.id, opp: opp, rounds: licenseRounds(f), purse: _showPurse(f), week: when, expires: week, fromJa: '自主興行（${venues[v].ja}）', fromEn: 'Your own show (${venues[v].en})', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
        ..show = s.id);
    }
    shows.add(s);
    note('${venues[v].ja}で興行を打つことにした（${when - week}週後・${card.length}試合${tv ? '・テレビ中継' : ''}）', 'Your show at the ${venues[v].en} is set (${when - week} wk, ${card.length} fights${tv ? ', on TV' : ''})', good: true);
    return s;
  }

  /// 興行の日が過ぎ、試合が全部終わったら収支を出す
  void settleShows(void Function(String, String, {bool good, bool bad}) add) {
    shows.removeWhere((s) {
      if (week < s.week || fixtures.any((o) => o.show == s.id)) return false;
      final card = [for (final id in s.fighterIds) if (fighter(id) != null) fighter(id)!];
      final (income, cost) = showEstimate(s.venue, s.tv, card);
      final net = income - cost;
      gym.money += net;
      gym.reputation = math.min(100, gym.reputation + (net >= 0 ? 2 : 0.5));
      add(net >= 0 ? '興行は黒字だった（${yen(net)}）' : '興行は赤字だった（${yen(-net)}）', net >= 0 ? 'The show made money (${yen(net)})' : 'The show lost money (${yen(-net)})', good: net >= 0, bad: net < 0);
      return true;
    });
  }
}
