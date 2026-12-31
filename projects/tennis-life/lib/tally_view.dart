import 'package:flutter/material.dart';

import 'game/ball.dart';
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
      if (t.at(Side.me, Stat.topServe) > 0) row(tr('いちばん速いサーブ', 'Fastest serve'), (s) => '${t.at(s, Stat.topServe)} km/h', (s) => t.at(s, Stat.topServe).toDouble()),
      if (!short && t.at(Side.me, Stat.topServe) > 0) ...[
        row(tr('1本目の平均', 'Average first serve'), (s) => '${t.mean(s, Stat.firstKmh, Stat.firsts)} km/h', (s) => t.mean(s, Stat.firstKmh, Stat.firsts).toDouble()),
        for (final (name, kmh, rpm, n) in [(tr('フォアの平均', 'Average forehand'), Stat.foreKmh, Stat.foreRpm, Stat.fores), (tr('バックの平均', 'Average backhand'), Stat.backKmh, Stat.backRpm, Stat.backs)])
          row(name, (s) => tr('${t.mean(s, kmh, n)} km/h・${t.mean(s, rpm, n)}回転', '${t.mean(s, kmh, n)} km/h, ${t.mean(s, rpm, n)} rpm'), (s) => t.mean(s, kmh, n).toDouble()),
      ],
      if (!short) ...[
        row(tr('ブレーク／機会', 'Breaks / chances'), (s) => '${t.at(s, Stat.breaks)}/${t.at(s, Stat.chances)}', (s) => t.at(s, Stat.breaks).toDouble()),
        count(tr('長い打ち合いで取った', 'Long rallies won'), Stat.long),
      ],
    ]);
  }
}

/// 球質。いつもの速さと回転を、球の種類ごとに並べる。[foe] を渡すと、相手とくらべる。
List<Widget> ballRows(Arm me, {Arm? foe, List<Kind> only = const [Kind.first, Kind.second, Kind.fore, Kind.back, Kind.slice, Kind.volley]}) => [
      for (final k in only)
        if ((me.usual(k), foe?.usual(k)) case (final a, final b))
          Item('${k.label}', note: b == null ? '${a.spin} ${a.turns}${tr('回転/分', ' rpm')}' : tr('回転 ${a.turns}／${b.turns}', 'Spin ${a.turns} / ${b.turns}'), tail: [
            Cell('${a.kmh}', 38, strong: b == null || a.kmh >= b.kmh, color: b != null && a.kmh > b.kmh ? blueColor : null),
            if (b != null) Cell('${b.kmh}', 38, strong: b.kmh > a.kmh, color: b.kmh > a.kmh ? redColor : null),
            const Cell('km/h', 36),
          ]),
    ];

/// 数字から分かる弱い所と、効く練習。
List<Widget> tallyHints(MatchStats t, [int matches = 1]) => [
      for (final (what, on) in t.hints(matches)) Item('$what', note: tr('効く練習：${on.label}', 'Practice that helps: ${on.label}')),
    ];
