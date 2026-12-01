import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/stats.dart';
import 'controller.dart';
import 'face.dart';
import 'fighter_screen.dart';
import 'theme.dart';
import 'fighter_strip.dart';
import '../game/goals.dart';

/// 選手の一覧（総合の力・階級・戦績・状態）
class FightersScreen extends StatelessWidget {
  const FightersScreen({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final list = [...g.fighters]..sort((a, b) => b.overall.compareTo(a.overall));
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      TabBanner(asset: 'assets/banner/players.jpg', title: tr('選手', 'Fighters'), sub: tr('${g.fighters.length}人／枠${g.gym.slots}', '${g.fighters.length} / ${g.gym.slots} slots')),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(tr('数字は総合の力（世界王者で80前後）。タップで能力と練習の献立。', 'Number = overall (world champions sit around 80). Tap for ratings and training.'), style: ts(12, c: C.faint)),
      ),
      for (final f in list) _Row(ctl: ctl, f: f),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => openFighter(context, ctl, f.id),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.all(12),
          decoration: cardDeco(),
          child: Row(children: [
            Face(seed: f.faceSeed, art: f.face, size: 54, hurt: f.injured),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(f.fullName, style: ts(16, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 6),
                  Chip2(f.license.label),
                ]),
                const SizedBox(height: 2),
                Text('${tr('${f.age}歳', 'Age ${f.age}')}・${weightClasses[f.cls].label}・${f.stance.label}', style: ts(12, c: C.sub)),
                const SizedBox(height: 2),
                Text(f.record, style: ts(12, c: C.sub)),
                const SizedBox(height: 4),
                Builder(builder: (_) {
                  final (a, ac) = nextFightLine(ctl.game, f);
                  final (b, bc) = loadLine(ctl.game, f);
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(a, style: ts(11.5, w: FontWeight.w700, c: ac), overflow: TextOverflow.ellipsis),
                    Text(b, style: ts(11.5, c: bc), overflow: TextOverflow.ellipsis),
                    if (ctl.game.goalProgress(f).isNotEmpty) Text(ctl.game.goalProgress(f), style: ts(11.5, c: C.gold), overflow: TextOverflow.ellipsis),
                  ]);
                }),
                const SizedBox(height: 6),
                Row(children: [
                  if (f.injured) Chip2(tr('怪我 あと${f.injuryWeeks}週', 'Injured ${f.injuryWeeks}wk'), color: C.redDeep),
                  if (!f.injured && f.fatigue >= 70) Chip2(tr('疲れ ${f.fatigue.round()}', 'Fatigue ${f.fatigue.round()}'), color: const Color(0xFF5A3D12), fg: C.warn),
                ]),
              ]),
            ),
            Column(children: [
              Text('${f.ovr}', style: ts(26, w: FontWeight.w700, c: f.overall >= 14 ? C.gold : C.text)),
              Text(tr('総合', 'OVR'), style: ts(10, c: C.faint)),
            ]),
          ]),
        ),
      );
}
