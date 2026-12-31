import 'package:flutter/material.dart' hide Step, Text;

import 'game/life.dart';
import 'game/tour.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// プロの1年の12大会。押すと、打つ → 任せる → 休み と替わる。
class PlanList extends StatelessWidget {
  const PlanList(this.life, {super.key, required this.changed});
  final Life life;
  final VoidCallback changed;

  @override
  Widget build(BuildContext context) => Column(children: [for (var i = 0; i < legs; i++) Padding(padding: const EdgeInsets.only(bottom: 6), child: _row(i))]);

  Widget _row(int i) {
    final c = life.cupAt(i), draft = life.step == Step.draft, past = !draft && (i < life.leg || i == life.leg && life.step == Step.result), now = !draft && !past && i == life.leg, plan = life.plans[i], can = life.canPlan(i);
    return Panel(
      selected: now,
      onTap: can
          ? () {
              life.flip(i);
              changed();
            }
          : null,
      padding: const EdgeInsets.fromLTRB(12, 6, 10, 7),
      child: Row(children: [
        SizedBox(width: 40, child: Text(monthLabel(legMonth(life, i)), style: bold(15, now ? turf : ink))),
        const SizedBox(width: 6),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(cupTitle(life, c), style: bold(16, c.kind.major ? gold : navy)),
            Text(cupHints(life, c), style: small),
            if (!past)
              Wrap(spacing: 8, children: [
                if (now) Text(scheduleNext, style: bold(12, turf)),
                if (c.kind.major) Text(majorTag, style: bold(12, gold)),
                if (hardCourses.contains(c.course)) Text(hardTag, style: bold(12, clay)),
                if (suits[c.course] == life.style) Text(planFits, style: bold(12, turf)),
                if (life.loadOf(c.kind) > 1) Text(loadTwice, style: bold(12, clay)),
              ]),
          ]),
        ),
        const SizedBox(width: 6),
        if (past)
          Text(legDone(life, i), style: bold(15, legDone(life, i) == planTags[off] ? sub : gold))
        else ...[
          if (c.story) const Tag(draftStory, gold) else Tag(planTags[plan], plan == self ? turf : plan == leave ? navy : sub),
          if (can) const Icon(Icons.sync, size: 18, color: sub) else const SizedBox(width: 18),
        ],
      ]),
    );
  }
}

/// 今の日程で、どれだけ疲れるか。
class PlanLoad extends StatelessWidget {
  const PlanLoad(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) {
    final all = life.loadIn(life.plans), left = [for (var i = life.step == Step.draft ? 0 : life.leg; i < legs; i++) life.plans[i]];
    return Row(children: [
      Expanded(child: Text(draftLoad(all, life.restLoad), style: bold(14, all > life.restLoad ? clay : turf))),
      Text(draftCount(left.where((p) => p == self).length, left.where((p) => p == leave).length), style: small),
    ]);
  }
}

/// 「予定」の札。1年の大会を全部並べる。プロの年は、まだ先の大会を替えられる。
class ScheduleView extends StatelessWidget {
  const ScheduleView(this.life, {super.key, required this.changed});
  final Life life;
  final VoidCallback changed;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 16), children: [
        Text('${ageLabel(life.age)}　${life.tour ? tierNames[life.tier] : schoolLabel(life.age)}', style: bold(15, turf)),
        Text(scheduleTitle, style: title(28)),
        const Rule(),
        if (life.tour) ...[
          if (life.places.isNotEmpty) Text(moneyNow(life), style: bold(15, gold)),
          Text('$worldHeading ${worldLabel(life.worldRank)}', style: bold(15, navy)),
          PlanLoad(life),
          const Text(draftHow, style: small),
          const SizedBox(height: 8),
          PlanList(life, changed: changed),
        ] else
          for (final (i, (month, name, now, done)) in calendarFor(life).indexed) Padding(padding: const EdgeInsets.only(bottom: 8), child: _cup(i, month, name, now, done)),
      ]);

  Widget _cup(int i, int month, String name, bool now, String? done) {
    final at = cupOn(life, i);
    return Panel(
      selected: now,
      child: Row(children: [
        SizedBox(width: 48, child: Text(monthLabel(month), style: bold(18, now ? turf : ink))),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(at == null ? sideCup(name) : cupName(at), style: bold(16, at == null ? sub : navy)),
            if (at == null) const Text(sideNote, style: small) else ...[
              Text(cupNote(at), style: small.copyWith(color: ink)),
              Text('${placeNames[at.course]}　$foeHeading ${at.foeName}', style: small),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        if (now) const Tag(scheduleNext, turf) else if (done != null) Text(done, style: bold(16, gold)),
      ]),
    );
  }
}
