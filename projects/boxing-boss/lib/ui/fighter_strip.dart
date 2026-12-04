import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/events.dart';
import '../game/fighter.dart';
import '../game/game.dart';
import '../game/lang.dart';
import '../game/match.dart';
import 'theme.dart';
import '../game/world.dart';
import '../game/goals.dart';
import '../game/living.dart';
import '../game/form.dart';
import '../game/peak.dart';

/// 次の試合のひとこと（決まっていなければ今の状態）
(String, Color) nextFightLine(Game g, Fighter f) {
  final o = g.nextFixture(f);
  if (o != null) {
    final w = o.week - g.week;
    final pk = f.peaking ? tr('・仕上がり${g.peakRead(f)}', ' · readiness ${g.peakRead(f)}') : '';
    return (tr('次の試合 ${g.fightDay(o.week)}・${o.opp.fullName}・${w <= 0 ? '今週' : 'あと$w週'}$pk', 'Next: ${g.fightDay(o.week)} vs ${o.opp.fullName} · ${w <= 0 ? 'this week' : 'in $w wk'}$pk'), w <= 2 ? C.red : C.text);
  }
  if (g.offers.any((x) => x.fighterId == f.id)) return (tr('試合の話が来ている', 'An offer is waiting'), C.gold);
  if (g.asking(f)) return (tr('申し込んで返事待ち', 'Waiting on a reply'), C.sub);
  if (!g.canFight(f)) return (tr('まだ試合に出られない', 'Not cleared to fight yet'), C.sub);
  return (tr('試合は決まっていない', 'No fight booked'), C.sub);
}

/// ランキングと王座のひとこと（王者は金・ランカーは順位・それ以外はランキング外）
(String, Color) standingLine(Game g, Fighter f) {
  if (!f.licensed) return (tr('プロのライセンスなし', 'No pro license'), C.faint);
  final belts = g.beltsOf(f);
  if (belts.isNotEmpty) return (tr('${belts.map((t) => t.ja).join('・')}王者', '${belts.map((t) => t.en).join(' & ')} champion'), C.gold);
  final ranks = [for (final t in Tier.values) if (g.rankOf(f, t) != null) tr('${t.ja}${g.rankOf(f, t)}位', '${t.en} #${g.rankOf(f, t)}')];
  if (ranks.isEmpty) return (tr('ランキング外', 'Unranked'), C.sub);
  return (ranks.join(tr('・', ' · ')), const Color(0xFFE8CF9A));
}

/// 今週の練習の負荷のひとこと
(String, Color) loadLine(Game g, Fighter f) {
  if (f.resting) return (tr('試合の後の休養 あと${f.restWeeks}週', 'Resting after the fight · ${f.restWeeks} wk'), C.sub);
  if (g.abroad(f)) return (tr('遠征先で軽く調整', 'Training lightly abroad'), C.sub);
  if (f.sidelined) return (tr('怪我で練習を休んでいる', 'Out injured'), C.red);
  final load = f.menu.fold<int>(0, (a, t) => a + t.fatigue);
  final net = load - Fighter.weeklyRecovery;
  final next = (f.fatigue + net + f.living.tire).clamp(0, 100).round();
  final word = net >= 12 ? tr('きつい', 'hard') : net >= 0 ? tr('ふつう', 'normal') : tr('軽い', 'light');
  final gr = g.livingGrowth(f);
  final fm = f.form != 0 ? tr('・調子 ${f.formLabel}', ' · ${f.formLabel}') : '';
  final night = gr < 1 ? tr('・${f.living.ja}（伸び$gr倍）', ' · ${f.living.en.toLowerCase()} (gains ×$gr)') : '';
  final c = next >= 70 ? C.red : net >= 12 ? C.warn : C.good;
  return (tr('練習 $word（負荷+$load）・疲れ ${f.fatigue.round()}→$next$fm$night', 'Training $word (+$load) · fatigue ${f.fatigue.round()}→$next$fm$night'), c);
}

/// 選手の画面の上：次の試合と練習の負荷（押すとそのタブへ）
class FighterStrip extends StatelessWidget {
  const FighterStrip({super.key, required this.g, required this.f});
  final Game g;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final (a, ac) = nextFightLine(g, f);
    final (b, bc) = loadLine(g, f);
    Widget item(IconData icon, String t, Color c, int tab) => Expanded(
          child: InkWell(
            onTap: () => DefaultTabController.maybeOf(context)?.animateTo(tab),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 15, color: c),
                const SizedBox(width: 4),
                Expanded(child: Text(t, style: ts(11.5, w: FontWeight.w700, c: c, h: 1.35))),
              ]),
            ),
          ),
        );
    final gp = g.goalProgress(f);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(8), border: Border.all(color: C.goldEdge)),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          item(Icons.sports_mma, a, ac, 0),
          Container(width: 1, height: 30, margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), color: C.line),
          item(Icons.fitness_center, b, bc, 2),
        ]),
        if (gp.isNotEmpty) ...[
          Container(height: 1, color: C.line),
          Row(children: [item(Icons.flag_outlined, gp, g.week > f.goalDue && f.goal != null ? C.warn : C.gold, 0)]),
        ],
      ]),
    );
  }
}
