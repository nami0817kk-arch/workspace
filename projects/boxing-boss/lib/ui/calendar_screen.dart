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

/// 月のマス目のカレンダー（試合・計量・プロテスト・興行などの日に印。左右で月を送る。日を押すとその日の予定）
class MonthCalendar extends StatefulWidget {
  const MonthCalendar({super.key, required this.ctl});
  final GameController ctl;
  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  int offset = 0; // 今月から何か月先か
  DateTime? picked;

  /// 予定の日付（試合・興行・プロテストは土曜、計量は金曜、それ以外はその週の月曜）
  List<(DateTime, Plan, bool)> _days(Game g) {
    final out = <(DateTime, Plan, bool)>[];
    for (final p in allPlans(g, weeks: 40)) {
      final mon = g.dateOf(p.week);
      final sat = p.kind == PlanKind.fight || p.kind == PlanKind.show || p.kind == PlanKind.test;
      out.add((mon.add(Duration(days: sat ? 5 : 0)), p, false));
      if (p.kind == PlanKind.fight) out.add((mon.add(const Duration(days: 4)), p, true)); // 計量
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game;
    final now = g.date;
    final first = DateTime(now.year, now.month + offset, 1);
    final days = DateTime(first.year, first.month + 1, 0).day;
    final lead = first.weekday - 1; // 月曜はじまり
    final marks = _days(g);
    bool same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
    final weekStart = g.dateOf(g.week);
    final sel = picked == null ? <(DateTime, Plan, bool)>[] : marks.where((m) => same(m.$1, picked!)).toList();
    const wd = [['月', 'M'], ['火', 'T'], ['水', 'W'], ['木', 'T'], ['金', 'F'], ['土', 'S'], ['日', 'S']];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Row(children: [
          IconButton(onPressed: offset > 0 ? () => setState(() => offset--) : null, icon: const Icon(Icons.chevron_left)),
          Expanded(child: Text(tr('${first.year}年${first.month}月', '${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][first.month - 1]} ${first.year}'), textAlign: TextAlign.center, style: ts(15, w: FontWeight.w700))),
          IconButton(onPressed: offset < 8 ? () => setState(() => offset++) : null, icon: const Icon(Icons.chevron_right)),
        ]),
        Row(children: [for (final d in wd) Expanded(child: Text(tr(d[0], d[1]), textAlign: TextAlign.center, style: ts(11, c: C.faint)))]),
        const SizedBox(height: 4),
        for (var row = 0; row * 7 < lead + days; row++)
          Row(children: [
            for (var col = 0; col < 7; col++)
              Expanded(
                child: Builder(builder: (_) {
                  final n = row * 7 + col - lead + 1;
                  if (n < 1 || n > days) return const SizedBox(height: 40);
                  final d = DateTime(first.year, first.month, n);
                  final here = marks.where((m) => same(m.$1, d)).toList();
                  final fight = here.any((m) => m.$2.kind == PlanKind.fight && !m.$3);
                  final thisWeek = !d.isBefore(weekStart) && d.isBefore(weekStart.add(const Duration(days: 7)));
                  return InkWell(
                    onTap: () => setState(() => picked = d),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 40,
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: fight ? C.redDeep : thisWeek ? C.surface2 : null,
                        borderRadius: BorderRadius.circular(6),
                        border: picked != null && same(picked!, d) ? Border.all(color: C.gold) : null,
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('$n', style: ts(12, w: fight ? FontWeight.w700 : FontWeight.w400, c: d.isBefore(weekStart) ? C.faint : C.text)),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          for (final m in here.take(3))
                            Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(shape: BoxShape.circle, color: m.$3 ? C.warn : planColor(m.$2.kind))),
                        ]),
                      ]),
                    ),
                  );
                }),
              ),
          ]),
        if (picked != null) ...[
          const Divider(height: 16),
          Align(alignment: Alignment.centerLeft, child: Text(tr('${picked!.month}月${picked!.day}日', '${picked!.month}/${picked!.day}'), style: ts(12, w: FontWeight.w700, c: C.sub))),
          if (sel.isEmpty) Align(alignment: Alignment.centerLeft, child: Text(tr('予定なし', 'Nothing on'), style: ts(12, c: C.faint))),
          for (final m in sel)
            InkWell(
              onTap: m.$2.fighterId == null ? null : () => openFighter(context, widget.ctl, m.$2.fighterId!),
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(m.$3 ? Icons.monitor_weight_outlined : planIcon(m.$2.kind), size: 15, color: m.$3 ? C.warn : planColor(m.$2.kind)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(m.$3 ? tr('計量：${m.$2.ja}', 'Weigh-in: ${m.$2.en}') : m.$2.text, style: ts(12, h: 1.4))),
                ]),
              ),
            ),
        ] else
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr('赤い日が試合。日を押すとその日の予定が出る', 'Red days are fights. Tap a day to see what is on'), style: ts(11, c: C.faint))),
      ]),
    );
  }
}
