import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fighter.dart';
import 'events.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'persona.dart';
import 'match.dart';
import 'rng.dart';
import 'ringsense.dart';
import 'coaching.dart';
import 'rookie.dart';
import 'stats.dart';
import 'world.dart';

/// 相手の直近の試合1つ
class PastBout {
  PastBout(this.win, this.ko, this.round, this.opp);
  final bool win, ko;
  final int round;
  final String opp;
  String get result => win ? tr('勝', 'W') : tr('負', 'L');
  String get method => ko ? tr('KO $round R', 'KO R$round') : tr('判定', 'Dec');
}

/// 相手の詳しい情報（担当トレーナーの読みと、ビデオ研究の回数で見えるものが増える）
class OppReport {
  OppReport({required this.koRate, required this.recent, required this.strengths, required this.weaknesses, required this.hidden, required this.plan, required this.depth, required this.studied, this.weak});
  final double koRate;
  final List<PastBout> recent;
  final List<Stat> strengths, weaknesses;
  final int hidden; // まだ見立てられていない強み・弱みの数
  final GamePlan plan; // よく使う戦い方
  final int depth; // 読みの深さ（トレーナーの腕＋ビデオ研究）
  final int studied; // ビデオ研究の回数
  final Weak? weak; // 見抜いた弱点（試合で効く）
  List<RingTrait> ring = const []; // 読みが深いと見える素質

  /// 読みの深さを言葉で
  String get depthLabel => depth >= 14
      ? tr('よく見えている', 'Clear read')
      : depth >= 9
          ? tr('おおよそ見えている', 'Rough read')
          : tr('まだぼんやり', 'Hazy read');

  /// 連勝・連敗
  String? get form {
    if (recent.isEmpty) return null;
    final first = recent.first.win;
    var n = 0;
    for (final b in recent) {
      if (b.win != first) break;
      n++;
    }
    if (n < 2) return null;
    return first ? tr('$n連勝中', 'Won $n straight') : tr('$n連敗中', 'Lost $n straight');
  }
}

/// 「この話を受けると」の1行
class Outcome {
  Outcome(this.ja, this.en, {this.good = false, this.bad = false});
  final String ja, en;
  final bool good, bad;
  String get text => tr(ja, en);
}

extension OppInfo on Game {
  /// 読みの深さ：担当トレーナーの腕（1〜20）＋元トレーナーの会長は+3＋ビデオ研究1回につき+3
  int readDepth(Fighter f, {Offer? o}) => eyeOf(f).round() + (bg == Background.exTrainer ? 3 : 0) + (o?.studied ?? 0) * (f.has(Trait.studious) ? 4 : 3) + (f.has(Trait.studious) ? 2 : 0) + (f.x['rvi'] == 1 && o != null && o.opp.rival >= 0 ? 6 : 0);

  OppReport oppReport(Fighter f, Npc n, {Offer? o}) {
    final depth = readDepth(f, o: o);
    final body = n.toFighter();
    // 直近の試合：戦績に合わせて種から作る（新しい順）
    final r = Rng(n.seed * 31 + 7);
    var w = n.wins, l = n.losses, k = n.kos;
    final recent = <PastBout>[];
    for (var i = 0; i < 5 && w + l > 0; i++) {
      final win = r.chance(w / (w + l));
      final ko = win ? r.chance(w == 0 ? 0 : k / w) : r.chance(0.3);
      if (win) {
        w--;
        if (ko) k--;
      } else {
        l--;
      }
      final who = Npc(id: 0, seed: r.range(1, 1 << 30), cls: n.cls, region: n.region == 'jp' || r.chance(0.7) ? n.region : 'as', rating: 0, age: 25).fullName;
      recent.add(PastBout(win, ko, ko ? r.range(1, 8) : 0, who));
    }
    // 強みと弱み：能力の上2つと下2つ。読みが浅いと少しずれて、見えない分がある
    final order = [...Stat.values]..sort((a, b) => body.stats[b]!.compareTo(body.stats[a]!));
    var strong = order.take(2).toList(), weakS = order.reversed.take(2).toList();
    final nr = Rng(n.seed + depth * 131);
    if (depth < 9 && nr.chance(0.5)) strong = [strong[0], order[2]]; // 浅い読みは2つ目を取り違える
    var hidden = 0;
    if (depth < 9) {
      hidden = 3;
      strong = strong.take(1).toList();
      weakS = [];
    } else if (depth < 14) {
      hidden = 1;
      weakS = weakS.take(1).toList();
    }
    return OppReport(
      koRate: n.wins == 0 ? 0 : n.kos / n.wins,
      recent: recent,
      strengths: strong,
      weaknesses: weakS,
      hidden: hidden,
      plan: GamePlan.forStyle(body.style, Rng(n.seed)),
      depth: depth,
      studied: o?.studied ?? 0,
      weak: o != null && o.known ? o.weak : null,
    )..ring = depth >= 14 ? npcRingTraits(n.seed) : const [];
  }

  /// 名前のある選手の今の順位（一番上の段から。王者は王座の名前）
  String? npcRankLabel(int cls, Npc n) {
    final b = titleOfNpc(cls, n.id);
    if (b != null) return tr('${b.ja}王者', '${b.en} champion');
    for (final t in Tier.values.reversed) {
      final i = ranking(cls, t).indexWhere((o) => o is Npc && o.id == n.id);
      if (i >= 0) return tr('${t.ja}${i + 1}位', '${t.en} #${i + 1}');
    }
    return null;
  }

  /// 今の段（rankTier）のランキングで点 pts なら何位くらいか（相手 skip を除く。ランキング外は null）
  int? rankForPts(Fighter f, double pts, {int skip = -1}) {
    final t = rankTier(f);
    if (pts < tierFloor(t) - 0.4) return null;
    final w = worldOf(f.cls);
    final above = w.ranked[t]!.where((n) => !w.isChamp(n.id) && n.id != skip && n.points > pts).length;
    return above + 1 <= t.size ? above + 1 : null;
  }

  /// この話を受けると、何が起きるか（勝ったら・負けたら・お金・休み）
  List<Outcome> offerOutcome(Fighter f, Offer o) {
    final out = <Outcome>[];
    final ranked = npcById(f.cls, o.opp.id) != null;
    final rt = rankTier(f); // 今の段のランキングで見る（東洋・世界を狙う選手に日本ランキングを出さない）
    final now = rankOf(f, rt);
    final upC = (o.ox['up'] as num?)?.toInt();
    final ub = o.ox['ub'] == null ? null : Belt.read(o.ox['ub']);
    if (upC != null) {
      // 上の階級からの指名：今の階級のランキングは動かない
      final cn = weightClasses[upC.clamp(0, weightClasses.length - 1)];
      out.add(ub != null
          ? Outcome('勝てば${cn.ja}の${ub.ja}王者。上の階級へ移るか、今の階級に残って返上するかを決める', 'Win and he is the ${cn.en} ${ub.en} champion. Then decide: move up, or stay and vacate it', good: true)
          : Outcome('${cn.ja}の体重で戦う。勝てばランキングの点が少し上がる', 'He fights at the ${cn.en} limit. A win adds a few ranking points', good: true));
      out.add(Outcome(ub != null ? '負けても今の階級の王座はそのまま。人気は下がる' : '負けると人気が下がる', ub != null ? 'A loss leaves his own title alone, but costs fans' : 'A loss costs fans', bad: true));
    } else if (o.event == Ev.eliminator) {
      out.add(Outcome('勝てば日本王座の指名挑戦者。2〜4か月のうちに挑戦の話が必ず来る', 'Win and he is the mandatory challenger: a national title shot within 2–4 months', good: true));
      out.add(Outcome('負けるとランキングの点が下がる', 'Lose and he drops in the rankings', bad: true));
    } else if (o.event == Ev.aClass) {
      final i = o.eventRound - 1;
      out.add(i >= 2
          ? Outcome('勝てば優勝。日本ランキングの5位前後に入り、人気+8・評判+3', 'Win and he takes the tournament: about #5 nationally, +8 fans, +3 reputation', good: true)
          : Outcome('勝てば${EvCal.aNamesJa[i + 1]}へ進む', 'Win and he goes on to the ${EvCal.aNamesEn[i + 1]}', good: true));
      out.add(Outcome('負けたらそこで敗退', 'Lose and he is out', bad: true));
    } else if (o.event == Ev.newYear) {
      out.add(Outcome('勝てば人気+10・評判+3。テレビの前で名前が売れる', 'Win and he gains 10 fans and 3 reputation in front of the nation', good: true));
      out.add(Outcome('負けても、人気の下がり方はふつうの半分', 'Even a loss costs only half the usual fans'));
      out.add(Outcome('断っても悪いことは起きない', 'Turning it down costs nothing'));
    } else if (o.event == Ev.farewell) {
      out.add(Outcome('引退試合。地元の客の前で、リングを降りる', 'His farewell. One last night in front of the home crowd', good: true));
    } else if (Ev.isTrip(o.event)) {
      out.add(Outcome(Trip.values[o.event - Ev.tripBase].descJa, Trip.values[o.event - Ev.tripBase].descEn, good: true));
      out.add(Outcome('試合の2週前から現地で軽く調整する（練習は止まる）', 'He spends the last two weeks abroad, training lightly'));
    } else if (o.rookieRound > 0) {
      final i = o.rookieRound - 1;
      out.add(i == 4
          ? Outcome('勝てば全日本新人王。日本ランキングに入り、人気+12', 'Win and he is All-Japan Rookie of the Year: national ranking, +12 fans', good: true)
          : i == 3
              ? Outcome('勝てば東日本新人王。12月の全日本新人王決定戦へ', 'Win and he is East Japan Rookie of the Year, on to the December final', good: true)
              : Outcome('勝てば${Rookie.namesJa[i + 1]}へ進む', 'Win and he goes on to the ${Rookie.namesEn[i + 1]}', good: true));
      out.add(Outcome('負けたら新人王戦はそこで終わり', 'Lose and his tournament is over', bad: true));
    } else if (o.title != null && !o.defense) {
      final t = o.title!.tier;
      final fans = switch (t) { Tier.japan => 15, Tier.asia => 25, Tier.world => 40 };
      final sp = switch (t) { Tier.japan => 12000, Tier.asia => 25000, Tier.world => 45000 };
      out.add(Outcome('勝てば${o.title!.ja}王者。人気+$fans・スポンサー料が週${yen(sp)}', 'Win and he is ${o.title!.en} champion: +$fans fans, sponsors pay ${yen(sp)} a week', good: true));
      final held = beltsOf(f).where((b) => b.world).toList();
      out.add(o.title!.world && held.isNotEmpty
          ? Outcome('負けると、持っている${held.map((b) => b.ja).join('・')}王座も失う（統一戦）', 'Lose and he also loses his ${held.map((b) => b.en).join(' & ')} title${held.length > 1 ? 's' : ''} (unification)', bad: true)
          : Outcome('負けても挑戦者の立場は残る（ランキングの点が少し下がる）', 'Lose and he stays a contender (a few ranking points lost)'));
      if (o.mandChal) out.add(Outcome('断ると、挑戦権は次の選手へ移る', 'Turn it down and the shot passes to the next man', bad: true));
    } else if (o.defense) {
      out.add(Outcome(o.mandatory ? '指名試合。断ると1度目は警告、2度目は王座を取り上げられる' : '選択防衛（相手は${o.rankAt > 0 ? '${o.rankAt}位' : 'ランキングの選手'}）。勝てば防衛回数が増え、評判が上がる。断っても何も起きない',
          o.mandatory ? 'Mandatory defence. Decline once for a warning, twice and he is stripped' : 'Voluntary defence (${o.rankAt > 0 ? 'opponent ranked #${o.rankAt}' : 'a ranked opponent'}). A win adds a defence and reputation. Declining costs nothing',
          good: !o.mandatory));
      out.add(Outcome('負けると王座を失う', 'Lose and the title is gone', bad: true));
    } else {
      final after = rankAfterWin(f, MatchOption(o.opp, ranked, null));
      if (after != null && (now == null || after < now)) {
        out.add(Outcome('勝てば${rt.ja}ランキング$after位くらい${now == null ? '（ランキング入り）' : '（今は$now位）'}', 'Win and he climbs to about #$after in the ${rt.en} rankings${now == null ? ' (into the rankings)' : ' (now #$now)'}', good: true));
      } else if (after == null) {
        final need = winsToRanking(f) ?? 0;
        out.add(Outcome(ranked ? '勝てば${rt.ja}ランキングに近づく' : '勝ってもまだ${rt.ja}ランキング外${need > 0 ? '（あと約$need勝）' : ''}。人気と経験が付く', ranked ? 'A win moves him toward the ${rt.en} rankings' : 'Still outside the ${rt.en} rankings even with a win${need > 0 ? ' (about $need more wins)' : ''}. Fans and experience'));
      } else {
        out.add(Outcome('勝っても順位はほぼ変わらない（今は$now位）。人気と経験が付く', 'A win barely moves his ranking (now #$now). Fans and experience'));
      }
      final down = rankForPts(f, math.max(0, f.pts - 0.6));
      out.add(now != null
          ? Outcome(down == null ? '負けるとランキングから落ちるかもしれない' : '負けると$down位くらいに下がる', down == null ? 'A loss may drop him out of the rankings' : 'A loss drops him to about #$down', bad: true)
          : Outcome('負けるとランキングから遠のき、人気も下がる', 'A loss sets him back and costs fans', bad: true));
    }
    if (o.opp.rival >= 0) out.add(Outcome('宿敵のジムの選手。勝てば人気と評判が大きく上がり、負けると因縁が残る', 'A rival gym\'s fighter. A win means big fans and reputation; a loss starts a feud'));
    if (o.away) out.add(Outcome('敵地：判定は相手寄り、チケットは半分', 'Away: judges lean his way, half the ticket money', bad: true));
    if (o.show == 0) {
      final cut = (o.purse * gymCut).round(), tk = ticketSales(f, o);
      out.add(Outcome('ジムの収入の見込み ${yen(cut + tk)}（報酬の取り分${yen(cut)}＋チケット${yen(tk)}）', 'Gym takes about ${yen(cut + tk)} (purse cut ${yen(cut)} + tickets ${yen(tk)})'));
    }
    out.add(Outcome('試合の後は1〜4週の休養（打たれ方しだい）', 'After the fight he rests 1–4 weeks, depending on the damage'));
    return out;
  }
}

