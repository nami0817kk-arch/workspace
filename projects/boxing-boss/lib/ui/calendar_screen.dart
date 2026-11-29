import 'package:flutter/material.dart';

import '../game/game.dart';
import '../game/lang.dart';
import '../game/promo.dart';
import 'controller.dart';
import 'fighter_screen.dart';
import 'theme.dart';

void openCalendar(BuildContext context, GameController ctl) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CalendarScreen(ctl: ctl)));
}

/// 予定（試合・プロテスト・興行・合宿・休養明け・デビューの約束）を半年先まで
List<Plan> allPlans(Game g, {int weeks = 26}) {
  final out = [...g.plans(weeks: weeks)];
  for (final s in g.shows) {
    out.add(Plan(s.week, PlanKind.show, '自主興行（${venues[s.venue].ja}・${s.fighterIds.length}試合）', 'Your show (${venues[s.venue].en}, ${s.fighterIds.length} fights)'));
  }
  for (final e in g.scoutState.debutBy.entries) {
    final f = g.fighter(e.key);
    if (f != null && e.value >= g.week) out.add(Plan(e.value, PlanKind.promise, '${f.shortName}のデビューの約束の期限', 'Deadline for ${f.shortName}\'s promised debut', fighterId: f.id));
  }
  out.sort((a, b) => a.week.compareTo(b.week));
  return out.where((p) => p.week < g.week + weeks).toList();
}

IconData planIcon(PlanKind k) => switch (k) {
      PlanKind.fight => Icons.sports_mma,
      PlanKind.test => Icons.assignment_turned_in_outlined,
      PlanKind.show => Icons.campaign_outlined,
      PlanKind.camp => Icons.terrain,
      PlanKind.rest => Icons.bedtime_outlined,
      PlanKind.promise => Icons.flag_outlined,
    };

Color planColor(PlanKind k) => k == PlanKind.fight ? C.red : k == PlanKind.show ? C.gold : k == PlanKind.promise ? C.warn : C.sub;

/// カレンダー：月ごとに、週の並びで予定を見せる
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key, required this.ctl});
  final GameController ctl;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final plans = allPlans(g);
    final rows = <Widget>[];
    int? month;
    for (var w = g.week; w < g.week + 26; w++) {
      final d = g.dateOf(w);
      if (d.month != month) {
        month = d.month;
        rows.add(SectionTitle(tr('${d.year}年${d.month}月', '${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.year}')));
      }
      final here = plans.where((p) => p.week == w).toList();
      rows.add(Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: w == g.week ? C.surface2 : C.surface,
          borderRadius: BorderRadius.circular(8),
          border: here.any((p) => p.kind == PlanKind.fight) ? Border.all(color: C.red) : null,
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 70,
            child: Text(w == g.week ? tr('今週', 'This week') : tr('${d.month}/${d.day}〜', '${d.month}/${d.day}–'), style: ts(12, w: FontWeight.w700, c: w == g.week ? C.text : C.sub)),
          ),
          Expanded(
            child: here.isEmpty
                ? Text('—', style: ts(12, c: C.faint))
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final p in here)
                      InkWell(
                        onTap: p.fighterId == null ? null : () => openFighter(context, ctl, p.fighterId!),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(planIcon(p.kind), size: 15, color: planColor(p.kind)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(p.kind == PlanKind.fight ? '${g.fightDay(p.week)}　${p.text}' : p.text,
                                  style: ts(12, w: p.kind == PlanKind.fight ? FontWeight.w700 : FontWeight.w400, h: 1.4)),
                            ),
                          ]),
                        ),
                      ),
                  ]),
          ),
        ]),
      ));
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: C.bg, title: Text(tr('カレンダー（半年先まで）', 'Calendar (next 6 months)'), style: ts(17, w: FontWeight.w700))),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: rows),
    );
  }
}

/// ホームに置く「次の予定」（3つまで）
class NextPlans extends StatelessWidget {
  const NextPlans({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final plans = allPlans(g, weeks: 20).take(3).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (plans.isEmpty) Text(tr('決まった予定はまだない', 'Nothing scheduled yet'), style: ts(12, c: C.faint)),
        for (final p in plans)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(planIcon(p.kind), size: 15, color: planColor(p.kind)),
              const SizedBox(width: 6),
              SizedBox(width: 62, child: Text(p.week == g.week ? tr('今週', 'This wk') : tr('あと${p.week - g.week}週', 'in ${p.week - g.week} wk'), style: ts(12, w: FontWeight.w700, c: C.sub))),
              Expanded(child: Text(p.kind == PlanKind.fight ? '${g.fightDay(p.week)}　${p.text}' : p.text, style: ts(12, h: 1.4))),
            ]),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: () => openCalendar(context, ctl), child: Text(tr('カレンダーを見る', 'Open calendar'), style: ts(12, w: FontWeight.w700, c: C.red))),
        ),
      ]),
    );
  }
}
