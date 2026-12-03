import 'package:flutter/material.dart';

import '../game/gymbook.dart';
import '../game/lang.dart';
import '../game/stats.dart';
import '../game/world.dart';
import 'controller.dart';
import 'legacy_ui.dart';
import 'theme.dart';

/// ジムを手放した（後を継ぐ人がいなかった）：歴代の記録を見て、新しく始める。週はもう進まない
class EndScreen extends StatelessWidget {
  const EndScreen({super.key, required this.ctl});
  final GameController ctl;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
            child: Text(tr(g.gym.nameJa, g.gym.nameEn), style: tsH(26)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(tr('後を継ぐ人がおらず、ジムを手放した。${g.legacy.gen}代・${g.yearOf(0)}年から${g.yearOf(g.week)}年まで。', 'With no one to take over, the gym was given up. ${g.legacy.gen} generation(s), ${g.yearOf(0)}–${g.yearOf(g.week)}.'),
                style: ts(14, c: C.sub, h: 1.5)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(tr('通算 ${g.totalWins}勝・王座獲得 ${g.totalTitles}・殿堂 ${g.hall.length}人', '${g.totalWins} wins · ${g.totalTitles} titles won · ${g.hall.length} in the Hall of Fame'), style: ts(15, w: FontWeight.w700)),
          ),
          SectionTitle(tr('ジムの歴史', 'Gym history')),
          GymHistoryBox(ctl: ctl),
          if (g.hall.isNotEmpty) ...[
            SectionTitle(tr('殿堂', 'Hall of Fame')),
            for (final h in g.hall)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text('${h.name}（${weightClasses[h.cls].label}・${h.record}${h.belts.isEmpty ? '' : '・${h.belts.map((b) => Belt.fromKey(b).label).join('・')}'}）', style: ts(13, h: 1.4)),
              ),
          ],
          SectionTitle(tr('年表', 'Timeline')),
          for (final e in g.legacy.timeline.reversed.take(40))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 64, child: Text(tr('${g.yearOf(e.week)}年', '${g.yearOf(e.week)}'), style: ts(12, c: C.faint))),
                Expanded(child: Text(e.text, style: ts(13, h: 1.4))),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: FilledButton(
              onPressed: ctl.restart,
              style: FilledButton.styleFrom(backgroundColor: C.redDeep, minimumSize: const Size.fromHeight(48)),
              child: Text(tr('新しく始める', 'Start a new gym'), style: ts(15, w: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    );
  }
}
