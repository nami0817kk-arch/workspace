import 'package:flutter/material.dart';

import 'game/season.dart';
import 'l10n.dart';
import 'ui.dart';

/// 1マスが1週間の帯。[at] はいま過ごしている週。
class WeekStrip extends StatelessWidget {
  const WeekStrip(this.weeks, {super.key, this.at});
  final List<Week> weeks;
  final int? at;

  static const _most = 7;

  @override
  Widget build(BuildContext context) => Semantics(
        label: [for (final w in Week.values) if (weeks.where((x) => x == w).length case final n when n > 0) tr('${w.label}$n週', '${w.label} $n')].join(tr('、', ', ')),
        excludeSemantics: true,
        child: Row(children: [
          for (var i = 0; i < _most; i++)
            Expanded(
              child: i >= weeks.length
                  ? const SizedBox()
                  : Container(
                      height: 34,
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: switch (weeks[i]) {
                          Week.rest => const Color(0x00000000),
                          Week.train => const Color(0xff2470ba),
                          Week.side => const Color(0xff9fdcff),
                          Week.event => Colors.white,
                          Week.work => const Color(0xff4c5d6c),
                        },
                        border: i == at
                            ? Border.all(color: sunColor, width: 3)
                            : weeks[i] == Week.rest
                                ? Border.all(color: const Color(0xff6f94b8), width: 1.5)
                                : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${weeks[i].label}', style: bold(14, weeks[i] == Week.side || weeks[i] == Week.event ? inkColor : Colors.white)),
                      ),
                    ),
            ),
        ]),
      );
}

/// 1年の並び。過ぎた回は薄く、いまの回は明るい帯で見せる。見るだけの画面。
class CalendarView extends StatelessWidget {
  const CalendarView(this.s, {super.key, this.practice, required this.effort, required this.onBack});
  final Season s;

  /// 決めてある練習と過ごし方。いまの回の並びに出す。
  final Practice? practice;
  final Effort effort;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final rows = [for (var i = 0; i < s.months.length; i++) i == s.slot ? s.weeksAt(i, practice: practice, effort: effort) : s.weeksAt(i)];
    int count(bool Function(Week) f) => rows.expand((r) => r).where(f).length;
    Widget total(String name, int n, String unit) => Padding(
          padding: const EdgeInsets.only(right: 18),
          child: Text.rich(TextSpan(text: '$name ', children: [TextSpan(text: '$n', style: digits(25, Colors.white)), TextSpan(text: unit)]), style: const TextStyle(fontSize: 14)),
        );
    Widget row(String name, String note, List<Week> weeks, {bool now = false, bool past = false}) => Container(
          color: now ? const Color(0xff1a4f80) : null,
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Opacity(
            opacity: past ? .55 : 1,
            child: Row(children: [
              SizedBox(
                width: 66,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: bold(15, Colors.white).copyWith(height: 1.2)),
                    Text(note, style: const TextStyle(fontSize: 13, height: 1.2)),
                  ]),
                ),
              ),
              Expanded(child: WeekStrip(weeks)),
            ]),
          ),
        );
    return poster(
      key: ValueKey('calendar${s.now}'),
      back: const [ColoredBox(color: deepColor)],
      top: Row(children: [
        RoundBack(onBack),
        const SizedBox(width: 10),
        Expanded(child: Text(tr('${s.age}歳の1年', 'Your year at ${s.age}'), style: bold(22, Colors.white))),
      ]),
      bottom: [
        Wrap(children: [
          total(tr('練習', 'Training'), count((w) => w == Week.train), tr('週', ' wk')),
          total(tr('大会', 'Events'), count((w) => w == Week.event || w == Week.side), tr('回', '')),
          total(tr('休み', 'Rest'), count((w) => w == Week.rest), tr('週', ' wk')),
        ]),
        const SizedBox(height: 6),
        for (final (i, weeks) in rows.indexed)
          row('${monthName(s.months[i].$1)}', !s.junior && slamAt(i) ? tr('4大大会', 'Slam') : tr('${weeks.length}週', '${weeks.length} wk'), weeks, now: i == s.slot, past: i < s.slot),
        if (!s.junior) row(tr('年末', 'Winter'), tr('$offWeeks週', '$offWeeks wk'), [for (var i = 0; i < offWeeks; i++) i < 5 ? Week.rest : Week.train]),
        const SizedBox(height: 10),
        Text(
            s.junior
                ? tr('1マスが1週間。大会までは、毎日コートに通う。', 'One box is one week. Until the event, you train every day.')
                : tr('1マスが1週間。「合間」は、結果だけ届く小さな大会。これからの回は見込みで、練習を選ぶときに変えられる。',
                    'One box is one week. "Extra" is a smaller event where you only see the result. Later months are a guess; you change them when you choose a practice.'),
            style: const TextStyle(fontSize: 14, height: 1.5)),
        const SizedBox(height: 14),
        NextButton(tr('戻る', 'Back'), onBack),
      ],
    );
  }
}
