import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fairmatch.dart';
import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'matchmaking.dart';
import 'gymplus.dart';
import 'world.dart';

/// 交渉で求めること（④イ：報酬・会場・日程・ジャッジ・再戦の約束・テレビの枠）
class Ask {
  const Ask({bool morePurse = false, int purseUp = 0, this.home = false, this.neutral = false, this.earlier = false, this.later = false, this.judges = false, this.rematch = false, this.tvSlot = false})
      : purseUp = morePurse ? 2 : purseUp;
  final int purseUp; // 報酬 0 そのまま・1 +10%・2 +25%・3 +50%
  final bool home; // 地元でやる（敵地なら）
  final bool neutral; // 中立の会場
  final bool earlier, later; // 早める（2週）・遅らせる（3週）
  final bool judges; // 中立の国のジャッジ
  final bool rematch; // 負けたら再戦の約束
  final bool tvSlot; // テレビの枠
  bool get morePurse => purseUp > 0;
  int get count => [morePurse, home, neutral, earlier, later, judges, rematch, tvSlot].where((x) => x).length;
  Map<String, dynamic> toJson() => {'p': purseUp, 'h': home, 'n': neutral, 'e': earlier, 'l': later, 'j': judges, 'r': rematch, 't': tvSlot};
  factory Ask.fromJson(Map<String, dynamic> j) => Ask(purseUp: (j['p'] as num?)?.toInt() ?? 0, home: j['h'] == true, neutral: j['n'] == true, earlier: j['e'] == true, later: j['l'] == true, judges: j['j'] == true, rematch: j['r'] == true, tvSlot: j['t'] == true);
}

/// 自主興行の会場
class Venue {
  const Venue(this.ja, this.en, this.seats, this.cost, this.rep, [this.ring = 1]);
  final String ja, en;
  final int seats, cost, rep;
  final int ring; // リングの広さ（0 狭い・1 ふつう・2 広い）
  String get label => tr(ja, en);
}

const venues = [
  Venue('地元の体育館', 'Local sports hall', 600, 400000, 35, 0),
  Venue('中ホール', 'Mid-size hall', 2000, 1500000, 50, 1),
  Venue('大きなアリーナ', 'Big arena', 10000, 8000000, 70, 2),
  // ④キで足した会場（保存は番号なので後ろに足す）
  Venue('区の総合体育館', 'Ward sports centre', 1200, 700000, 42, 1),
  Venue('スタジアム', 'Stadium', 30000, 25000000, 88, 2),
];

/// 会場を小さい順に
const venueOrder = [0, 3, 1, 2, 4];

/// 興行の宣伝（費用・客の入りの上乗せ）
const showPromos = [
  ('ポスターを貼る', 'Posters', 100000, 0.04),
  ('後援会に声をかける', 'Supporters club', 50000, 0.05),
  ('テレビCM', 'TV ads', 800000, 0.15),
];

const ticketPrice = 5000;
const tvRep = 55;

/// 自主興行（自分のジムが主催する興行）
class Show {
  Show(this.id, this.week, this.venue, this.tv, this.fighterIds, [this.promo = 0]);
  final int id, week, venue;
  final bool tv;
  final List<int> fighterIds;
  final int promo; // 宣伝（ビット：1 ポスター・2 後援会・4 テレビCM）
  Map<String, dynamic> toJson() => {'id': id, 'w': week, 'v': venue, 'tv': tv ? 1 : 0, 'f': fighterIds, if (promo != 0) 'pr': promo};
  factory Show.fromJson(Map<String, dynamic> j) => Show(j['id'] ?? 0, j['w'] ?? 0, ((j['v'] as int?) ?? 0).clamp(0, venues.length - 1), j['tv'] == 1, ((j['f'] as List?) ?? []).cast<int>(), j['pr'] ?? 0);
}

extension Promo on Game {
  // ---------- 交渉 ----------
  /// 話が流れる見込み（求めることが多いほど・相手が格上ほど高い。評判が高いと下がる）
  double walkRisk(Offer o, Ask a) => askRisk(o, a);

  /// 条件を返す。通れば条件が変わり、だめなら話が流れる
  bool negotiate(Offer o, Ask a) => haggle(o, a) == 1;

  /// 負けたら再戦の約束：しばらくして話が来る
  void rematchAfter(Offer o, int res) {
    if (!o.rematch || res != -1) return;
    final f = fighter(o.fighterId);
    if (f == null) return;
    // 相手がその後に王者になっていれば、王座の懸かる再戦にする
    final t = titleOfNpc(f.cls, o.opp.id) ?? o.title;
    if (t != null && t.tier.index < stageOf(f)) return;
    offers.add(Offer(fighterId: f.id, opp: o.opp, rounds: o.rounds, purse: o.purse, week: week + 14, expires: week + 3, title: t, fromJa: '再戦の約束', fromEn: 'Rematch clause', weak: o.weak)..known = true);
    note('約束どおり、${o.opp.fullName}との再戦の話が来た', 'As agreed, ${o.opp.fullName} offers the rematch', good: true);
  }

  // ---------- 自主興行 ----------
  bool get canPromote => gym.reputation >= venues.first.rep && shows.isEmpty;
  bool venueOpen(int v) => gym.reputation >= venues[v].rep;
  /// 興行に出せる選手（王者は王座の懸からない試合をしないので出さない。防衛戦の話を待つ）
  List<Fighter> showable() => [for (final f in fighters) if (!booked(f) && !f.sidelined && !f.away && canFight(f) && beltsOf(f).isEmpty) f];

  /// 興行の目玉の格（王座・順位）
  int starOf(Fighter f) {
    final b = beltsOf(f);
    if (b.any((x) => x.world)) return 5;
    if (b.any((x) => x.tier == Tier.asia)) return 3;
    if (b.isNotEmpty) return 2;
    return Tier.values.any((t) => rankOf(f, t) != null) ? 1 : 0;
  }

  /// 客の入りの見込み（0〜1）
  double showFill(List<Fighter> card, {int promo = 0}) {
    final star = card.isEmpty ? 0 : card.map(starOf).reduce(math.max);
    var p = 0.0;
    for (var i = 0; i < showPromos.length; i++) {
      if (promo & (1 << i) != 0) p += showPromos[i].$4;
    }
    final regular = ((x['rsn'] as num?) ?? 0) * 0.05; // 定期興行：決まった時期に打つと客が付く
    return (0.2 + gym.reputation / 200 + star * 0.12 + card.length * 0.03 + p + regular + 0.08 * policyK(Policy.promo)).clamp(0.1, 1.0);
  }

  int promoCost(int promo) => [for (var i = 0; i < showPromos.length; i++) if (promo & (1 << i) != 0) showPromos[i].$3].fold(0, (a, b) => a + b);

  /// 見込み（入り・出）
  (int, int) showEstimate(int v, bool tv, List<Fighter> card, {int promo = 0}) {
    final star = card.isEmpty ? 0 : card.map(starOf).reduce(math.max);
    final income = (venues[v].seats * showFill(card, promo: promo) * ticketPrice).round() + (tv ? 2000000 * (1 + star) : 0);
    final purses = card.fold<int>(0, (a, f) => a + _showPurse(f));
    return (income, venues[v].cost + purses + promoCost(promo));
  }

  int _showPurse(Fighter f) => purseFor(licenseRounds(f), ranked: Tier.values.any((t) => rankOf(f, t) != null), reputation: gym.reputation);

  /// 興行を打つ：6週後、選んだ選手それぞれに相手を付けて試合を組む
  Show? planShow(int v, bool tv, List<Fighter> card, {int promo = 0}) {
    if (!canPromote || !venueOpen(v) || card.isEmpty || (tv && gym.reputation < tvRep)) return null;
    if (card.any((f) => beltsOf(f).isNotEmpty)) return null; // 王者は出さない
    final when = week + 6;
    final s = Show(nextId++, when, v, tv, [for (final f in card) f.id], promo);
    for (final f in card) {
      // 相手は同じくらいの力（ランキングの近くにいればその選手）
      Npc? opp;
      for (final t in Tier.values.reversed) {
        final near = worldOf(f.cls).ranked[t]!.where((n) => t.index >= stageOf(f) && oppOk(f, n) && (n.points - f.pts).abs() < 0.8).toList();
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
      final (income, cost0) = showEstimate(s.venue, s.tv, card, promo: s.promo);
      // 怪我などで流れた試合の報酬は払わない（興行の日の前後に試合の記録がない選手）
      final off = card.where((f) => !history.any((h) => h.fighterId == f.id && h.week >= s.week - 8 && h.week <= week));
      final cost = cost0 - off.fold<int>(0, (a, f) => a + _showPurse(f));
      // 当日の熱（前座のKO・接戦）で物販が増える
      final heat = (((x['shh'] as Map?) ?? {})['${s.id}'] as num?)?.toInt() ?? 0;
      final merch = (heat * venues[s.venue].seats * showFill(card, promo: s.promo) * 60).round();
      final net = income + merch - cost;
      gym.money += net;
      final great = net >= 0 && heat >= 4;
      gym.reputation = (gym.reputation + (great ? 3 : net >= 0 ? 2 : -1)).clamp(0, 100).toDouble();
      if (great) {
        proAdd(Promoter.local, 5);
        proAdd(Promoter.mid, 3);
      }
      // 定期興行：前の年と同じ時期（前後4週）なら客が付く
      final last = (x['rsw'] as num?)?.toInt();
      x['rsn'] = last != null && (s.week - last - 52).abs() <= 4 ? ((x['rsn'] as num?) ?? 0) + 1 : 0;
      x['rsw'] = s.week;
      (x['shh'] as Map?)?.remove('${s.id}');
      add(great ? '興行は大成功！（${yen(net)}・物販${yen(merch)}）' : net >= 0 ? '興行は黒字だった（${yen(net)}）' : '興行は赤字だった（${yen(-net)}）',
          great ? 'The show was a smash! (${yen(net)}, merch ${yen(merch)})' : net >= 0 ? 'The show made money (${yen(net)})' : 'The show lost money (${yen(-net)})',
          good: net >= 0, bad: net < 0);
      return true;
    });
  }
}
