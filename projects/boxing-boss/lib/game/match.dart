import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fairmatch.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'rng.dart';
import 'world.dart';
import 'naming.dart';

/// 試合の間隔の方針（選手ごと）。届く話の頻度と、前の試合からあける週が変わる
enum FightPace {
  busy('詰めて', 'Busy', '年5〜6試合。経験と人気が早く伸びるが、怪我と打たれた蓄積が増える', '5–6 fights a year. Faster experience and fans, more injuries and wear', 2, 1.5),
  normal('ふつう', 'Normal', '年3〜4試合', '3–4 fights a year', 3, 1.0),
  patient('じっくり', 'Patient', '年2試合ほど。練習で伸びる時間が増えるが、ランキングと人気は上がりにくい', 'About 2 a year. More time to develop, slower rise in rankings and fans', 12, 0.55);

  const FightPace(this.ja, this.en, this.descJa, this.descEn, this.gap, this.rate);
  final String ja, en, descJa, descEn;
  final int gap; // 前の試合から、話を受け付けるまでの週
  final double rate; // 話の来やすさ
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 試合の時期の希望
enum WhenWanted {
  soon('早め', 'Soon', 7),
  normal('ふつう', 'Normal', 11),
  later('じっくり', 'Later', 16);

  const WhenWanted(this.ja, this.en, this.weeks);
  final String ja, en;
  final int weeks; // 何週後
  String get label => tr(ja, en);
}

/// 自分から申し込んだ試合（相手の陣営の返事待ち）
class MatchAsk {
  MatchAsk({required this.fighterId, required this.opp, required this.week, required this.replyWeek, required this.rounds, required this.purse, required this.ranked, this.tier});
  final int fighterId;
  Npc opp; // 保存を読んだあと付け替える
  final int week, replyWeek, rounds, purse;
  final bool ranked;
  final Tier? tier; // ランキングの選手なら、どの段の（受けてくれる見込みを画面と同じに計算する）

  Map<String, dynamic> toJson() => {'f': fighterId, 'o': opp.toJson(), 'w': week, 'r': replyWeek, 'rd': rounds, 'p': purse, 'k': ranked ? 1 : 0, if (tier != null) 't': tier!.index};
  factory MatchAsk.fromJson(Map<String, dynamic> j) => MatchAsk(
        fighterId: j['f'] ?? 0, opp: Npc.fromJson((j['o'] as Map).cast<String, dynamic>()), week: j['w'] ?? 0, replyWeek: j['r'] ?? 0, rounds: j['rd'] ?? 4, purse: j['p'] ?? 0, ranked: j['k'] == 1,
        tier: j['t'] == null ? null : Tier.values[(j['t'] as num).toInt().clamp(0, Tier.values.length - 1)]);
}

/// 相手の候補1人
class MatchOption {
  MatchOption(this.opp, this.ranked, this.tier);
  final Npc opp;
  final bool ranked;
  final Tier? tier; // ランキングの選手なら、どの段の
}

extension MatchWork on Game {
  /// 相手の候補（6〜8人）：ランキングの近い選手・名前のない新人や中堅・海外の選手。同じ週の間は同じ顔ぶれ
  List<MatchOption> matchOptions(Fighter f) {
    final cached = matchCache[f.id];
    if (cached != null && cached.$1 == week) return cached.$2;
    final r = Rng(seed * 7919 + week * 31 + f.id);
    final out = <MatchOption>[];
    final w = worldOf(f.cls);
    // 王者は王座の懸からない試合を組まない（防衛戦か、上の王座への挑戦）
    if (beltsOf(f).isNotEmpty) {
      matchCache[f.id] = (week, out);
      return out;
    }
    // ランキングの選手：自分の点の近く（上に1.6・下に1.0まで）から3人。下の段・1年以内に戦った相手・ほかの選手と組む相手は出さない
    for (final t in Tier.values.reversed) {
      if (t.index < stageOf(f)) continue;
      if (f.pts < tierFloor(t) - 1.6) continue;
      final near = w.ranked[t]!.where((n) => oppOk(f, n) && n.points - f.pts < 1.6 && f.pts - n.points < 1.0 && !out.any((o) => o.opp.id == n.id)).toList()
        ..sort((a, b) => a.points.compareTo(b.points));
      for (final n in near.take(3 - out.length)) {
        out.add(MatchOption(n, true, t));
      }
      if (out.length >= 3) break;
    }
    // 名前のない相手：格下・同じくらい・少し格上
    for (final d in [-1.5, -0.6, 0.0, 0.6]) {
      out.add(MatchOption(Npc.make(r, nextId++, f.cls, 'jp', (f.overall + d + r.gauss() * 0.3).clamp(2.5, 16.0), journeyman: true)..pts = null, false, null));
    }
    // 海外の選手
    out.add(MatchOption(Npc.make(r, nextId++, f.cls, r.chance(0.6) ? 'as' : 'wd', (f.overall + r.gauss() * 0.6).clamp(2.5, 16.0), journeyman: true)..pts = null, false, null));
    settleNames([for (final o in out) o.opp]);
    matchCache[f.id] = (week, out);
    return out;
  }

  /// 勝ったら今の段（rankTier）のランキングで何位くらいになるか（null はまだランキング外）
  int? rankAfterWin(Fighter f, MatchOption o) {
    final t = rankTier(f);
    final gain = 0.32 + (f.streak >= 2 ? 0.05 : 0);
    final pts = math.max(f.pts + gain, o.opp.points + (o.ranked ? 0.15 : gain * 0.6));
    if (pts < tierFloor(t) - 0.4) return null;
    final w = worldOf(f.cls);
    final above = w.ranked[t]!.where((n) => !w.isChamp(n.id) && n.id != o.opp.id && n.points > pts).length;
    final rank = above + 1;
    return rank <= t.size ? rank : null;
  }

  /// 相手の陣営が受けてくれる見込み：格下や同じくらいならたいてい、格上・ランキング上位ほど断られやすい
  double acceptChance(Fighter f, MatchOption o) {
    // ランキングの選手は点で、名前のない相手は強さで比べる
    final gap = o.ranked ? o.opp.points - f.pts : o.opp.rating - f.overall;
    var p = gap <= 0 ? 0.92 : gap <= 0.5 ? 0.72 : gap <= 1.0 ? 0.45 : 0.22;
    if (o.ranked && o.tier == Tier.world) p *= 0.6;
    p += gym.reputation / 400;
    return p.clamp(0.05, 0.97);
  }

  bool asking(Fighter f) => matchAsks.any((a) => a.fighterId == f.id);

  /// 申し込む：1〜2週で返事が来る
  /// 申し込めない理由（王者は王座の懸からない試合をしない・上の段に上がった選手は下の段のランキングの相手と組まない）
  String? askBlock(Fighter f, MatchOption o) {
    if (beltsOf(f).isNotEmpty) return tr('王者は王座の懸からない試合を組まない。防衛戦の話を待つか、「試合を組む」の「ランキング上位に挑む」で上の王座へ挑む', 'Champions do not take non-title fights. Wait for a defence, or go for a bigger title via "Make a fight" → "Challenge the rankings"');
    final t = o.tier;
    if (t != null && t.index < stageOf(f)) return tr('${f.shortName}はもう${rankTier(f).ja}の段の選手。${t.ja}ランキングの相手とは組まない', '${f.shortName} is at the ${rankTier(f).en} level now and does not fight ${t.en}-ranked opponents');
    return null;
  }

  void askMatch(Fighter f, MatchOption o, WhenWanted when) {
    if (!canFight(f) || booked(f) || asking(f) || askBlock(f, o) != null) return;
    final rounds = licenseRounds(f);
    matchAsks.add(MatchAsk(fighterId: f.id, opp: o.opp, week: week + when.weeks, replyWeek: week + rng.range(1, 2), rounds: rounds, purse: pay(f, rounds, ranked: o.ranked), ranked: o.ranked, tier: o.tier));
    matchCache.remove(f.id);
    note('${f.shortName}の相手に${o.opp.fullName}を申し込んだ（${when.ja}・返事は1〜2週）', 'You asked for ${o.opp.fullName} for ${f.shortName} (${when.en.toLowerCase()}, reply in 1–2 wk)');
  }

  /// 毎週：返事が来たものを決める（受けてもらえたら試合が決まる）
  void matchWeek(void Function(String, String, {bool good, bool bad}) add) {
    for (final a in [...matchAsks]) {
      if (a.replyWeek > week) continue;
      matchAsks.remove(a);
      final f = fighter(a.fighterId);
      if (f == null) continue;
      if (booked(f) || !canFight(f)) {
        add('${f.shortName}の${a.opp.fullName}への申し込みは、${booked(f) ? 'ほかの試合が決まったので' : '今は試合ができないので'}取り下げた', 'The request to fight ${a.opp.fullName} for ${f.shortName} was withdrawn (${booked(f) ? 'another fight is booked' : 'he cannot fight right now'})');
        continue;
      }
      final o = MatchOption(a.opp, a.ranked, a.tier);
      if (rng.chance(acceptChance(f, o))) {
        fixtures.add(Offer(fighterId: f.id, opp: a.opp, rounds: a.rounds, purse: a.purse, week: a.week, expires: a.week, fromJa: a.ranked ? '申し込んだ試合・ランキング戦' : '申し込んだ試合・調整試合', fromEn: a.ranked ? 'Your request · ranked bout' : 'Your request · tune-up', weak: Weak.values[rng.range(0, Weak.values.length - 1)]));
        add('${a.opp.fullName}の陣営が受けた。${f.shortName}の試合が決まった（${fightDay(a.week)}）', '${a.opp.fullName}\'s camp said yes. ${f.shortName} fights on ${fightDay(a.week)}', good: true);
      } else {
        add('${a.opp.fullName}の陣営に断られた。別の相手を選ぼう', '${a.opp.fullName}\'s camp turned it down. Pick someone else', bad: true);
      }
    }
  }
}
