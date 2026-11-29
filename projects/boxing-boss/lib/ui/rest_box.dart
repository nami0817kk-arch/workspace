import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/lang.dart';
import 'controller.dart';
import 'theme.dart';

/// 試合の後：休む期間・休む間の過ごし方・一言（結果の画面と、選手の画面の「様子」で使う）
class RestBox extends StatefulWidget {
  const RestBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  State<RestBox> createState() => _RestBoxState();
}

class _RestBoxState extends State<RestBox> {
  String? reply; // 一言をかけたときの選手の様子

  Widget _chips<T>(List<T> items, T? selected, String Function(T) label, void Function(T)? onPick, {bool Function(T)? enabled}) => Wrap(spacing: 6, runSpacing: 6, children: [
        for (final t in items)
          ChoiceChip(
            label: Text(label(t), style: ts(12, w: FontWeight.w700, c: t == selected ? Colors.white : (enabled?.call(t) ?? true) ? C.text : C.faint)),
            selected: t == selected,
            selectedColor: C.redDeep,
            backgroundColor: C.surface2,
            showCheckmark: false,
            side: const BorderSide(color: C.line),
            onSelected: onPick == null || !(enabled?.call(t) ?? true) ? null : (_) => setState(() => onPick(t)),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final f = widget.f, ctl = widget.ctl;
    final mood = f.moodWeeks > 0
        ? tr('乗っている（あと${f.moodWeeks}週、伸びが良い）', 'On a high (${f.moodWeeks} wk, better gains)')
        : f.moodWeeks < 0
            ? tr('落ち込んでいる（あと${-f.moodWeeks}週、伸びが落ちる）', 'Down (${-f.moodWeeks} wk, slower gains)')
            : f.boostWeeks > 0
                ? tr('発奮している（伸びが良い）', 'Fired up (better gains)')
                : tr('落ち着いている', 'Settled');
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(tr('気持ち', 'Mood'), style: ts(12, c: C.sub)),
          const SizedBox(width: 10),
          Expanded(child: Text(mood, style: ts(13, w: FontWeight.w700, c: f.moodWeeks < 0 ? C.warn : f.moodWeeks > 0 || f.boostWeeks > 0 ? C.gold : C.text))),
        ]),
        if (!f.talked) ...[
          const SizedBox(height: 10),
          Text(tr('試合の後の一言（性格と信頼で効き目が変わる）', 'A word after the fight (depends on character and trust)'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          const SizedBox(height: 6),
          _chips<AfterWord>(AfterWord.values, null, (w) => w.label, (w) {
            final r = ctl.afterWord(f, w);
            reply = tr(r[0], r[1]);
          }),
        ],
        if (reply != null && reply!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(reply!, style: ts(13, c: C.gold, h: 1.45))),
        if (f.resting) ...[
          const SizedBox(height: 12),
          Text(tr('休む期間（あと${f.restWeeks}週）', 'Time off (${f.restWeeks} wk left)'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          const SizedBox(height: 6),
          _chips<int>(const [0, -1, 1], f.restChoice, (c) => c == 0 ? tr('医師のすすめ', 'Doctor\'s advice') : c < 0 ? tr('短く（1週早く）', 'Shorter (−1 wk)') : tr('長く（2週延ばす）', 'Longer (+2 wk)'), (c) => ctl.setRestChoice(f, c)),
          const SizedBox(height: 4),
          Text(
              f.restChoice < 0
                  ? tr('早く練習に戻れるが、疲れと打たれた蓄積が残りやすく、張りが出やすい', 'Back sooner, but fatigue and damage linger and stiffness is likely')
                  : f.restChoice > 0
                      ? tr('疲れと傷みがよく抜け、やる気と信頼が少し上がる', 'Better recovery, a little more motivation and trust')
                      : tr('打たれた分に合わせた期間', 'Based on how much he took'),
              style: ts(11, c: C.faint, h: 1.4)),
          const SizedBox(height: 10),
          Text(tr('休む間の過ごし方', 'How he spends it'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          const SizedBox(height: 6),
          _chips<RestWay>(RestWay.values, f.restWay, (w) => w.label, (w) => ctl.setRestWay(f, w), enabled: (w) => w != RestWay.media || f.lastResult == 1),
          const SizedBox(height: 4),
          Text(f.restWay.desc, style: ts(11, c: C.faint, h: 1.4)),
        ],
      ]),
    );
  }
}
