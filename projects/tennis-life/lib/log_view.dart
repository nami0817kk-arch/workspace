import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'tally_view.dart';
import 'ui.dart';

/// 記録の画面。今年のポイントの出入り・能力の変化・大会・コートごとの勝敗。
class LogView extends StatelessWidget {
  const LogView(this.s, {super.key, required this.onBack, required this.onAbility});
  final Season s;
  final VoidCallback onBack;
  final void Function(Ability) onAbility;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(fontSize: 11.5, color: subColor), pad = EdgeInsets.symmetric(vertical: 6);
    Widget cell(String t, TextStyle style, {bool left = false}) => Padding(padding: pad, child: FittedBox(fit: BoxFit.scaleDown, alignment: left ? Alignment.centerLeft : Alignment.centerRight, child: Text(t, style: style)));
    final log = [for (final l in s.log) if (l.year == s.year) l]..sort((a, b) => b.week - a.week);
    return board(
      key: const ValueKey('log'),
      title: tr('記録', 'Records'),
      onBack: onBack,
      bottom: [NextButton(tr('本拠地へ戻る', 'Back home'), onBack)],
      children: [
        Head(tr('ポイントの出入り', 'Points in and out'), tr('今年', 'this year')),
        Table(
          columnWidths: const {0: FixedColumnWidth(56)},
          border: const TableBorder(horizontalInside: BorderSide(color: lineColor), bottom: BorderSide(color: lineColor)),
          children: [
            TableRow(children: [cell('', head), for (final p in Pts.values) cell('${p.label}', head), cell(tr('計', 'All'), head)]),
            for (final (i, name) in [tr('練習で', 'Practice'), tr('試合で', 'Matches'), tr('使った', 'Spent')].indexed)
              TableRow(children: [cell(name, const TextStyle(fontSize: 13), left: true), for (final v in s.flow[i]) cell('$v', digits(15)), cell('${s.flow[i].reduce((a, b) => a + b)}', digits(15, blueColor))]),
            TableRow(children: [cell(tr('いま', 'Now'), const TextStyle(fontSize: 13), left: true), for (final v in s.stock) cell('$v', digits(15)), cell('${s.stock.reduce((a, b) => a + b)}', digits(15, blueColor))]),
          ],
        ),
        Head(tr('能力の変化', 'Your abilities'), tr('年の始め → いま／上限', 'start of year → now / limit')),
        for (final a in Ability.values)
          Item('${a.label}', onTap: () => onAbility(a), tail: [
            _Bar(from: s.yearFrom[a.index], now: s.abilities[a.index], cap: s.limitOf(a)),
            Cell('${s.yearFrom[a.index]} → ${s.abilities[a.index]}/${s.limitOf(a)}', 92, strong: true),
          ]),
        Head(tr('今年の大会', 'Events this year'), tr('${s.wins - s.since[0]}勝${s.losses - s.since[1]}敗', '${s.wins - s.since[0]}-${s.losses - s.since[1]}')),
        if (log.isEmpty) Item(tr('まだ出ていない', 'None yet')),
        for (final l in log)
          Item('${l.title}', note: [if (!s.junior) dateOf(dayOf(l.week)), '${l.tier.label}', '${l.surface.label}'].join(tr('・', ' · ')), tail: [
            Cell('${l.result}', 84, strong: l.won, color: l.won ? blueColor : null),
            Cell(tr('+${l.points}点', '+${l.points}'), 50),
          ]),
        Head(tr('コートごとの勝敗', 'By surface'), tr('今年', 'this year')),
        for (final c in Surface.values) Pair('${c.label}', tr('${s.courts[c.index][0]}勝${s.courts[c.index][1]}敗', '${s.courts[c.index][0]}-${s.courts[c.index][1]}')),
        if (s.yearHands > 0) ...[
          Head(tr('自分で戦った試合の数字', 'Numbers from matches you played'), tr('今年・${s.yearHands}試合の合計', 'this year, ${s.yearHands} matches')),
          TallyTable(s.yearTally, tr('あなた', 'You'), tr('相手', 'Opponents')),
          ...tallyHints(s.yearTally, s.yearHands),
        ],
        Head(tr('これまで', 'All time')),
        Pair(tr('勝敗', 'Record'), tr('${s.wins}勝${s.losses}敗', '${s.wins}-${s.losses}')),
        Pair(tr('優勝', 'Titles'), tr('${s.allTitles}回（うち合間の大会 ${s.minorTitles}回）', '${s.allTitles} (${s.minorTitles} in extra events)')),
        Pair(tr('最高順位', 'Best ranking'), tr('${s.bestRank}位', 'No. ${s.bestRank}')),
        Pair(tr('ノアとの対戦', 'Against Noa'), tr('${s.lifeRival.$1}勝${s.lifeRival.$2}敗', '${s.lifeRival.$1}-${s.lifeRival.$2}')),
      ],
    );
  }
}

/// 年の始め（薄い）から、いま（濃い）まで。縦線が上限。
class _Bar extends StatelessWidget {
  const _Bar({required this.from, required this.now, required this.cap});
  final int from, now, cap;

  @override
  Widget build(BuildContext context) {
    Widget fill(int v, Color c) => FractionallySizedBox(widthFactor: v / 100, alignment: Alignment.centerLeft, child: ColoredBox(color: c));
    return ExcludeSemantics(
      child: SizedBox(
        width: 90,
        height: 8,
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Color(0xffe3e5e0)),
          fill(now > from ? now : from, now >= from ? blueColor : redColor),
          fill(now > from ? from : now, const Color(0xff8fa8a0)),
          Align(alignment: Alignment(cap / 50 - 1, 0), child: const SizedBox(width: 2, child: ColoredBox(color: inkColor, child: SizedBox.expand()))),
        ]),
      ),
    );
  }
}
