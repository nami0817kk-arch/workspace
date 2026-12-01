import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/spirit.dart';
import 'theme.dart';

/// 戦う理由：面談で聞いた理由と、力を出す場面
class ReasonBox extends StatelessWidget {
  const ReasonBox({super.key, required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final r = f.reason;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.local_fire_department_outlined, size: 18, color: C.gold),
          const SizedBox(width: 6),
          Text(tr('戦う理由', 'Why he fights'), style: ts(12, c: C.sub)),
          const SizedBox(width: 8),
          Expanded(child: Text(r.label, style: ts(14, w: FontWeight.w700, c: C.gold))),
        ]),
        const SizedBox(height: 4),
        Text('「${r.line}」', style: ts(13, h: 1.45)),
        Text(r.desc, style: ts(11, c: C.faint, h: 1.45)),
      ]),
    );
  }
}

/// 会長のメモ：試した言葉ごとに、効いた・いまひとつ・逆効果の回数
class MemoBox extends StatelessWidget {
  const MemoBox({super.key, required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final m = f.memo;
    if (m.isEmpty) return const SizedBox.shrink();
    final rows = [for (final w in AfterWord.values) if (m[w.name] != null) (w, m[w.name]!)];
    rows.sort((a, b) => (b.$2[0] - b.$2[2]).compareTo(a.$2[0] - a.$2[2]));
    Widget n(IconData i, int v, Color c) => Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 14, color: v > 0 ? c : C.faint), const SizedBox(width: 2), Text('$v', style: ts(12, w: FontWeight.w700, c: v > 0 ? c : C.faint))]),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('会長のメモ（試合の後にかけた言葉）', 'Your notes (words after fights)'), style: ts(13, w: FontWeight.w700, c: C.gold)),
        Text(tr('同じ言葉でも効く日と効かない日がある。何度か試すと、この子に合う言葉が見えてくる', 'The same words land some days and not others. Try a few times to learn what works for him'),
            style: ts(11, c: C.faint, h: 1.45)),
        const SizedBox(height: 6),
        for (final (w, v) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              Expanded(child: Text(w.label, style: ts(13))),
              n(Icons.check_circle_outline, v[0], C.good),
              n(Icons.remove_circle_outline, v[1], C.sub),
              n(Icons.cancel_outlined, v[2], C.warn),
            ]),
          ),
      ]),
    );
  }
}
