import 'package:flutter/material.dart';

import 'game/match.dart';
import 'game/tally.dart';
import 'l10n.dart';
import 'ui.dart';

String _percent(int a, int b) => b == 0 ? '-' : '${(a * 100 / b).round()}%';

/// 自分・項目・相手の3列の表。良いほうを太くする。[short] なら4行だけ。
class TallyTable extends StatelessWidget {
  const TallyTable(this.t, this.me, this.foe, {super.key, this.short = false});
  final MatchStats t;
  final String me, foe;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final good = goodOn(context), small = smallOn(context);
    Widget row(String name, String Function(Side) text, double Function(Side) of, {bool less = false}) {
      final a = of(Side.me), b = of(Side.foe), win = less ? a < b : a > b;
      Widget cell(Side s, bool best) => Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: s == Side.me ? Alignment.centerLeft : Alignment.centerRight,
              child: Text(text(s), style: best ? thick(13.5, s == Side.me ? good : null) : const TextStyle(fontSize: 13.5)),
            ),
          );
      return Container(
        height: 28,
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: small.color!.withValues(alpha: .3)))),
        child: Row(children: [cell(Side.me, win), Expanded(flex: 4, child: FittedBox(fit: BoxFit.scaleDown, child: Text(name, style: small.copyWith(fontSize: 12)))), cell(Side.foe, a != b && !win)]),
      );
    }

    Widget count(String name, Stat k, {bool less = false}) => row(name, (s) => '${t.at(s, k)}', (s) => t.at(s, k).toDouble(), less: less);
    String of(int a, int b) => '${_percent(a, b)} ($a/$b)';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Flexible(child: Text(me, style: thick(12))), const SizedBox(width: 10), Flexible(child: Text(foe, textAlign: TextAlign.end, style: thick(12)))]),
      ),
      count(tr('取った点', 'Points won'), Stat.points),
      row(tr('1本目が入った', 'First serves in'), (s) => of(t.at(s, Stat.firstIn), t.at(s, Stat.serves)), t.firstIn),
      if (!short) ...[
        row(tr('1本目で取った', 'Won on first serve'), (s) => of(t.at(s, Stat.firstWon), t.at(s, Stat.firstIn)), t.firstWon),
        row(tr('2本目で取った', 'Won on second serve'), (s) => of(t.at(s, Stat.secondWon), t.seconds(s)), t.secondWon),
        count(tr('サービスエース', 'Aces'), Stat.aces),
        count(tr('ダブルフォルト', 'Double faults'), Stat.doubles, less: true),
      ],
      count(tr('自分から決めた点', 'Winners'), Stat.winners),
      count(tr('自分のミス', 'Errors'), Stat.errors, less: true),
      if (!short) ...[
        row(tr('ブレーク／機会', 'Breaks / chances'), (s) => '${t.at(s, Stat.breaks)}/${t.at(s, Stat.chances)}', (s) => t.at(s, Stat.breaks).toDouble()),
        count(tr('長い打ち合いで取った', 'Long rallies won'), Stat.long),
      ],
    ]);
  }
}

/// 数字から分かる弱い所と、効く練習。
List<Widget> tallyHints(MatchStats t, [int matches = 1]) => [
      for (final (what, drill) in t.hints(matches)) Item('$what', note: tr('効く練習：${drill.label}', 'Practice that helps: ${drill.label}')),
    ];
