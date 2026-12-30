import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'hissatsu_view.dart';
import 'l10n.dart';
import 'ui.dart';

/// これまでの人生で出会った、必殺技・特性・異名。代が替わっても、人生をやり直しても残る。
class ZukanView extends StatelessWidget {
  const ZukanView(this.found, {super.key});

  /// 見つけたもの（[Season.finds] の印）。
  final Set<String> found;

  static final shots = [for (final s in Shot.values) if (s.signature) s];
  static final nicks = [for (final d in Deed.values) if (d.nick != null) d];
  static final total = shots.length * 3 + Knack.values.length + Combo.values.length + nicks.length;

  Future<void> _show(BuildContext context, Shot s, int stage) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) {
        var gone = false;
        return Scaffold(
            body: Hissatsu(s, stage, done: () {
          if (gone) return;
          gone = true;
          Navigator.pop(context);
        }));
      }));

  Widget _head(String title, int have, int all) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Row(children: [Expanded(child: Text(title, style: bold(20))), Text('$have / $all', style: digits(20, blueColor))]),
      );

  Widget _row(bool on, String name, String note, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
        decoration: BoxDecoration(color: Colors.white, border: Border(left: BorderSide(width: 6, color: on ? color : lineColor))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(on ? name : '？？？', style: bold(17, on ? inkColor : subColor)),
          Text(note, style: const TextStyle(fontSize: 14, height: 1.45, color: subColor)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    bool art(Shot s, int i) => found.contains('art:${s.name}:$i');
    final arts = [for (final s in shots) for (var i = 0; i < 3; i++) if (art(s, i)) s].length;
    final knacks = Knack.values.where((k) => found.contains('knack:${k.name}')).length;
    final combos = Combo.values.where((c) => found.contains('combo:${c.name}')).length;
    final names = nicks.where((d) => found.contains('nick:${d.name}')).length;
    return page(
      key: const ValueKey('zukan'),
      bottom: [NextButton(tr('表紙へ戻る', 'Back to the cover'), () => Navigator.pop(context))],
      children: [
        Row(children: [Expanded(child: Text(tr('図鑑', 'Collection'), style: bold(28))), Text('${arts + knacks + combos + names} / $total', style: digits(28, blueColor))]),
        Text(tr('どの人生で見つけたものも、ここに残る。', 'Everything you find, in any life, stays here.'), style: const TextStyle(fontSize: 15, height: 1.45)),
        _head(tr('必殺技', 'Specials'), arts, shots.length * 3),
        for (final s in shots)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            color: Colors.white,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${s.label}', style: bold(14, subColor)),
              const SizedBox(height: 6),
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: art(s, i) ? artColors(s).$2 : paperColor,
                    child: InkWell(
                      onTap: art(s, i) ? () => _show(context, s, i) : null,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(children: [
                            Expanded(child: Text(art(s, i) ? '${s.arts[i]}' : '？？？', style: bold(17, art(s, i) ? Colors.white : subColor))),
                            if (art(s, i))
                              Icon(Icons.play_arrow, color: artColors(s).$1, semanticLabel: tr('見る', 'Watch'))
                            else
                              Text(i == 0 ? tr('特訓で覚える', 'Learn it in training') : tr('仕込んで${Shot.steps[i - 1]}回決める', 'Prepare, land it ${Shot.steps[i - 1]}x'), style: const TextStyle(fontSize: 14, color: subColor)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        _head(tr('特性', 'Traits'), knacks, Knack.values.length),
        for (final k in Knack.values) _row(found.contains('knack:${k.name}'), '${k.label}', '${k.note}', k.good ? const Color(0xff2470ba) : const Color(0xffb4532a)),
        _head(tr('練習の組み合わせ', 'Practice combos'), combos, Combo.values.length),
        for (final c in Combo.values)
          _row(found.contains('combo:${c.name}'), '${c.label}', tr('同じ日に続けると、${c.boosts.map((b) => b.label).join('と')}が5割多く入り、疲れも軽い', 'Back to back: 50% more ${c.boosts.map((b) => b.label).join(' and ')}, less tiring'), const Color(0xff2f7d43)),
        _head(tr('異名', 'Nicknames'), names, nicks.length),
        for (final d in nicks) _row(found.contains('nick:${d.name}'), d.nick!.ja.contains('{') ? tr('数字で呼ばれる人', 'Known by a Number') : '${d.nick}', tr(d.why!.ja.replaceAll('{n}', 'たくさん'), d.why!.en.replaceAll('{n}', 'many')), blueColor),
      ],
    );
  }
}
