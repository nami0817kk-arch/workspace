import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/game.dart';
import '../game/lang.dart';
import 'controller.dart';
import 'fighter_screen.dart' show yenShort;
import 'theme.dart';

/// 怪我の治し方を選ぶ（安静・病院・手術・無理をさせる）
Future<void> showCareSheet(BuildContext context, GameController ctl, Fighter f) {
  final g = ctl.game;
  final clash = g.clashes(f);
  return showSheet<void>(
    context: context,
    backgroundColor: C.surface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('${f.shortName}の治し方', 'Treatment for ${f.shortName}'), style: ts(18, w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(tr('${f.injuryJa}（${f.injuryWeeks}週）${f.injSevere ? '・重い怪我' : ''}', '${f.injuryEn} (${f.injuryWeeks} wk)${f.injSevere ? ' · serious' : ''}'), style: ts(14, w: FontWeight.w700, c: C.red)),
          if (clash.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                tr('この間に${clash.map((o) => '${o.opp.fullName}戦').join('・')}がある。休ませるなら延期を頼む（相手が断ると試合は流れる）。無理をさせれば予定どおり出る',
                    'He has ${clash.map((o) => 'the ${o.opp.fullName} fight').join(', ')} in this time. Resting means asking to postpone (the other side may cancel). Playing through keeps the date'),
                style: ts(12, c: C.warn, h: 1.5),
              ),
            ),
          const SizedBox(height: 10),
          if (f.injCare == InjuryCare.push)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('いまは無理をさせている。休ませる治し方に切り替えられる', 'He is playing through it. You can switch him to a treatment'), style: ts(12, c: C.sub, h: 1.5))),
          for (final c in InjuryCare.values.where((c) => c != InjuryCare.undecided && !(c == InjuryCare.push && f.injCare == InjuryCare.push))) _option(ctx, ctl, f, c),
        ]),
      ),
    ),
  );
}

Widget _option(BuildContext ctx, GameController ctl, Fighter f, InjuryCare c) {
  final cost = Game.careCost(f, c);
  final ok = (c != InjuryCare.surgery || f.injSevere) && cost <= ctl.game.gym.money;
  final weeks = switch (c) {
    InjuryCare.hospital => (f.injuryWeeks * 0.6).ceil().clamp(1, 99),
    InjuryCare.surgery => (f.injuryWeeks * 1.15).ceil(),
    _ => f.injuryWeeks,
  };
  final note = c == InjuryCare.surgery && !f.injSevere
      ? tr('重い怪我ではないので要らない', 'Not serious enough for surgery')
      : c == InjuryCare.rest && f.injSevere
          ? tr('${c.desc}。重い怪我なので、治っても古傷として少し残る', '${c.desc}. A serious injury, so some damage will remain')
          : c.desc;
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: OutlinedButton(
      onPressed: ok
          ? () {
              ctl.setCare(f, c);
              Navigator.of(ctx).pop();
            }
          : null,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        side: BorderSide(color: c == InjuryCare.push ? C.redDeep : C.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(c.label, style: ts(15, w: FontWeight.w700, c: ok ? (c == InjuryCare.push ? C.red : C.text) : C.faint))),
          Text(cost == 0 ? tr('無料', 'Free') : yenShort(cost), style: ts(13, w: FontWeight.w700, c: ok ? C.gold : C.faint)),
        ]),
        const SizedBox(height: 2),
        Text(c == InjuryCare.push ? note : tr('$weeks週で治る。$note', 'Heals in $weeks wk. $note'), style: ts(12, c: C.sub, h: 1.45)),
      ]),
    ),
  );
}
