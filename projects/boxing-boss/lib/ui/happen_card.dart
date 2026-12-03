import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/happen.dart';
import '../game/twilight.dart';
import '../game/lang.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';

/// 選手の出来事：答えを選ぶ（結果には揺れがある）
class HappenCard extends StatefulWidget {
  const HappenCard({super.key, required this.ctl, required this.p});
  final GameController ctl;
  final Pending p;
  @override
  State<HappenCard> createState() => _HappenCardState();
}

class _HappenCardState extends State<HappenCard> {
  String? reply;

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game, p = widget.p;
    // 復帰の話は、ジムを離れた元選手（殿堂の記録から名前と顔を出す）
    final ob = p.key == 'comeback' ? g.comebackOf(p) : null;
    final f = g.fighter(p.fighterId) ?? (ob == null ? null : Fighter.fromJson((ob['j'] as Map).cast<String, dynamic>()));
    if (f == null) return const SizedBox.shrink();
    final h = p.h;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10), border: const Border(left: BorderSide(color: C.gold, width: 3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Face(seed: f.faceSeed, art: f.face, size: 40),
          const SizedBox(width: 10),
          Expanded(child: Text(g.fill(tr(h.ja, h.en), p), style: ts(13, h: 1.45))),
        ]),
        const SizedBox(height: 8),
        if (reply != null)
          Text(reply!, style: ts(13, w: FontWeight.w700, c: C.gold, h: 1.45))
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < h.choices.length; i++)
              OutlinedButton(
                onPressed: g.choiceOk(p, i) ? () => setState(() => reply = widget.ctl.answer(p, i)) : null,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: BorderSide(color: i == 0 ? C.gold : C.line)),
                child: Text(h.choices[i].label, style: ts(12, w: FontWeight.w700)),
              ),
          ]),
        if (reply == null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr('2週答えないと、何も言わなかったことになる', 'Leave it two weeks and it counts as saying nothing'), style: ts(10, c: C.faint))),
      ]),
    );
  }
}
