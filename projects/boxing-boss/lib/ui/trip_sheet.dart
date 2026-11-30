import 'package:flutter/material.dart';

import '../game/events.dart';
import '../game/fighter.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import 'controller.dart';
import 'theme.dart';

/// 海外遠征：行き先3つから選ぶ（渡航費を払い、6〜10週後に敵地で試合）
Future<void> showTripSheet(BuildContext context, GameController ctl, Fighter f) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(tr('${f.shortName}の海外遠征', 'Take ${f.shortName} abroad'), style: tsH(19)),
          const SizedBox(height: 4),
          Text(tr('試合は6〜10週後。どこも敵地なので判定は相手寄り。試合の2週前から現地に入り、練習は軽めになる', 'The fight is 6–10 weeks out. Every trip is an away fight, so the judges lean his way. He spends the last two weeks abroad training lightly'),
              style: ts(11, c: C.faint, h: 1.45)),
          const SizedBox(height: 10),
          for (final t in Trip.values) _TripCard(ctl: ctl, f: f, t: t),
        ]),
      ),
    );

class _TripCard extends StatelessWidget {
  const _TripCard({required this.ctl, required this.f, required this.t});
  final GameController ctl;
  final Fighter f;
  final Trip t;
  @override
  Widget build(BuildContext context) {
    final block = ctl.game.tripBlock(f, t);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: block == null ? C.gold : C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(t.label, style: ts(15, w: FontWeight.w700))),
          Text(tr('報酬 ${t.purseMult}倍', 'Purse ×${t.purseMult}'), style: ts(12, w: FontWeight.w700, c: C.gold)),
        ]),
        const SizedBox(height: 4),
        Text(t.desc, style: ts(12, c: C.text, h: 1.45)),
        Text(tr('渡航費 ${yen(t.cost)}', 'Travel ${yen(t.cost)}'), style: ts(12, c: C.sub)),
        const SizedBox(height: 6),
        Row(children: [
          if (block != null) Expanded(child: Text(block, style: ts(12, c: C.warn))) else const Spacer(),
          FilledButton(
            onPressed: block != null
                ? null
                : () {
                    ctl.goTrip(f, t);
                    Navigator.of(context).pop();
                  },
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
            child: Text(tr('遠征する', 'Go'), style: ts(13, w: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }
}
