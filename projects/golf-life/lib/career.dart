import 'package:flutter/material.dart' hide Text;

import 'book.dart';
import 'game/life.dart';
import 'game/peer.dart';
import 'game/tour.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 出た大会と成績。物語の無い大会は、優勝だけを並べる。
List<Widget> careerRows(Life life) => [
      for (final (i, r) in life.results.indexed)
        if (r.length < 8 || r[7] == 0 || Life.wonOf(r))
          Row(children: [
            SizedBox(width: 52, child: Text(ageLabel(cupAgeOf(i, r)), style: small)),
            Expanded(child: Text(cupNameOf(life, i, r), style: bold(14))),
            Text(Life.wonOf(r) ? wonHeadline(Life.yearOf(i, r)) : years[Life.yearOf(i, r)].field == null ? lostHeadline : r[0] == missedCut ? missedHeadline : placeLabel(Life.placeOf(r)), style: bold(14, Life.wonOf(r) ? gold : ink)),
          ]),
    ];

/// 今年の賞金の順位。自分と、同い年の3人。
class Standing extends StatelessWidget {
  const Standing(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) {
    final all = life.peersIn(life.age).where((p) => p.shape != Shape.gone || life.shapeOf(p.foe, life.age - 1) != Shape.gone).toList(), at = all.where((p) => p.rank != null && p.rank! < life.money).length;
    Widget line(int? rank, String name, String note, bool me) => ColoredBox(
          color: me ? leaf : Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
            child: Row(children: [
              SizedBox(width: 56, child: Text(rank == null ? '' : rankLabel(rank), style: bold(15, me ? turf : ink))),
              Expanded(child: Text(name, style: bold(15))),
              Text(note, style: small),
            ]),
          ),
        );
    // 3人は国内にいる。自分がほかの舞台のときは、順位を比べず、いる場所だけ
    final rows = [for (final p in all) line(p.rank, foeNames[p.foe], peerLine(p), false)]..insert(life.tier == 1 ? at : 0, line(life.money, youLabel, life.tier == 1 ? '' : tierNames[life.tier], true));
    return Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text('$standHeading　$rankHeading', style: bold(15, navy)), const SizedBox(height: 4), ...rows]));
  }
}

/// 世界ランキングと、勝ったメジャー。
class Majors extends StatelessWidget {
  const Majors(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) {
    final won = life.majorWins;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(worldHeading, style: bold(15, navy))), Text(worldLabel(life.worldRank), style: bold(18, turf))]),
        const SizedBox(height: 6),
        Text(majorsHeading, style: bold(15, navy)),
        for (final MapEntry(key: k, value: n) in won.entries)
          Row(children: [
            Icon(n > 0 ? Icons.emoji_events : Icons.emoji_events_outlined, size: 18, color: n > 0 ? gold : sub),
            const SizedBox(width: 8),
            Expanded(child: Text(majorNames[k]!, style: bold(14, n > 0 ? ink : sub))),
            if (n > 0) Text(winsLabel(n), style: bold(14, gold)),
          ]),
        Text(won.values.every((n) => n > 0) ? majorsDone : majorsHow, style: small),
      ]),
    );
  }
}

/// 「あゆみ」の札。プロの1年ごとの成績と、出た大会。
class CareerView extends StatelessWidget {
  const CareerView(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) {
    Widget cell(String t, TextStyle s) => Expanded(child: Text(t, textAlign: TextAlign.center, style: s));
    final (won, lost) = life.duel(rivalFoe);
    final wins = life.results.where(Life.wonOf).length;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 16), children: [
      Text(historyTitle, style: title(28)),
      const Rule(),
      if (life.results.isEmpty) const Text(noCups) else ...[
        Text(endWins(wins, life.results.length), style: bold(16)),
        Text(endRival(won, lost), style: bold(16)),
      ],
      const SizedBox(height: 8),
      BookPanel(life),
      if (life.tour) ...[
        const SizedBox(height: 8),
        Standing(life),
        const SizedBox(height: 8),
        Majors(life),
        const SizedBox(height: 14),
        Text(seasonTitle, style: title(20)),
        const Rule(),
        if (life.seasons.isNotEmpty)
          Panel(
            child: Column(children: [
              Row(children: [for (final h in seasonHeads) cell(h, small)]),
              for (final s in life.seasons.reversed) ...[
                const SizedBox(height: 4),
                Row(children: [
                  cell('${s.age} ${tierShort[s.tier]}', bold(14)),
                  cell('${s.cups}', bold(15)),
                  cell('${s.wins}', bold(15, s.wins > 0 ? gold : ink)),
                  cell(rankLabel(s.rank), bold(15)),
                  cell(s.world == 0 ? '' : worldLabel(s.world), bold(15, navy)),
                ]),
                Align(alignment: Alignment.centerRight, child: Text(peersLine(life.peersIn(s.age)), style: small)),
              ],
            ]),
          ),
        const SizedBox(height: 8),
        const Text(seasonHow, style: small),
      ],
      if (life.results.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text(cupsHeading, style: title(20)),
        const Rule(),
        ...careerRows(life).reversed,
      ],
      if (life.gen > 1) ...[const SizedBox(height: 14), FamilyLines(life)],
    ]);
  }
}
