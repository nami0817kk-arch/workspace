import 'package:flutter/material.dart';

import 'game/ball.dart';
import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'tally_view.dart';
import 'ui.dart';

/// 記録の画面。今年のポイントの出入り・能力の変化・大会・コートごとの勝敗。
class LogView extends StatelessWidget {
  const LogView(this.s, {super.key, required this.onBack, required this.onAbility, required this.onWorld, required this.onHouse, required this.onTown});
  final Season s;
  final VoidCallback onBack, onWorld, onTown;

  /// 17歳までは家が無い。
  final VoidCallback? onHouse;
  final void Function(Ability) onAbility;

  @override
  Widget build(BuildContext context) {
    final log = [for (final l in s.log) if (l.year == s.year) l]..sort((a, b) => b.week - a.week);
    return board(
      key: const ValueKey('log'),
      title: tr('記録', 'Records'),
      onBack: onBack,
      bottom: [NextButton(tr('本拠地へ戻る', 'Back home'), onBack)],
      children: [
        _door('log_world', tr('世界の選手', 'World players'), tr('順位・戦い方・弱い所・対戦成績', 'Ranking, game plans, weak spots, head-to-head'), false, onWorld),
        if (onHouse case final go?) _door('log_house', tr('家へ', 'Go home'), tr('家具・車・思い出の棚・本と旅', 'Furniture, cars, keepsakes, books and trips'), s.lifeAt != s.now, go),
        _door('log_town', tr('町', 'Town'), tr('育った町を歩く', 'Walk around your home town'), s.townSeen != townOf(s).mark, onTown),
        Head(tr('育ち方', 'Growth'), tr('今年', 'this year')),
        Pair(tr('練習で上がった数', 'Raised in practice'), '+${s.flow[2]}'),
        Pair(tr('もらった成長ポイント', 'Growth points earned'), '${s.flow[0]}'),
        Pair(tr('使った成長ポイント', 'Growth points spent'), '${s.flow[1]}'),
        Pair(tr('残り', 'Left'), '${s.stock}'),
        Head(tr('能力の変化', 'Your abilities'), tr('年の始め → いま', 'start of year → now')),
        for (final a in Ability.values)
          Item('${a.label}', onTap: () => onAbility(a), tail: [
            _Bar(from: s.yearFrom[a.index], now: s.abilities[a.index]),
            Cell('${s.yearFrom[a.index]} → ${s.abilities[a.index]}', 72, strong: true),
          ]),
        Head(tr('球の速さと回転', 'Ball speed and spin'), tr('いつもの1球', 'your usual ball')),
        ...ballRows(Arm(s.hero, tall: s.me.tall)),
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
      ],
    );
  }
}

/// ほかの画面への入口。[fresh] は、新しいことがある印。
Widget _door(String key, String title, String note, bool fresh, VoidCallback go) => Item(title, key: ValueKey(key), strong: true, note: note, onTap: go, tail: [
      if (fresh) Text(tr('新しいことがある', 'Something new'), style: thick(12, blueColor)),
      const Icon(Icons.chevron_right, size: 18, color: subColor),
    ]);

/// 年の始め（薄い）から、いま（濃い）まで。
class _Bar extends StatelessWidget {
  const _Bar({required this.from, required this.now});
  final int from, now;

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
        ]),
      ),
    );
  }
}
