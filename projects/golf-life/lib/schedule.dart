import 'package:flutter/material.dart' hide Step;

import 'game/life.dart';
import 'text.dart';
import 'theme.dart';

/// 「予定」の札。1年の大会を全部並べる。見るだけで、選ぶものは無い。
class ScheduleView extends StatelessWidget {
  const ScheduleView(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 16), children: [
        Text('${ageLabel(life.age)}　${schoolLabel(life.age)}', style: bold(15, turf)),
        Text(scheduleTitle, style: title(28)),
        const Rule(),
        if (life.tour && life.places.isNotEmpty) Text(moneyNow(life.money, life.earned), style: bold(15, gold)),
        if (life.tour) ...[Text(scheduleHow(Life.freeCups(life.at(Part.stamina))), style: small), const SizedBox(height: 10)],
        for (final (i, (month, name, now, done)) in calendarFor(life).indexed)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: _cup(i, month, name, now, done)),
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
              if (done == null && life.tour) Text(cupEntry(at), style: bold(13, gold)),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        if (now) const Tag(scheduleNext, turf) else if (done != null) Text(done, style: bold(16, done == scheduleOff ? sub : gold)),
      ]),
    );
  }
}
