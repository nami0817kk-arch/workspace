import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'text.dart';
import 'theme.dart';
import 'room.dart';
import 'self.dart';

/// シーズン帳。今年の順位の動きと、季節ごとの成績と、いまの決断。
class SeasonView extends StatefulWidget {
  const SeasonView(this.career, {super.key, this.was, this.news = const [], required this.onGo, required this.onRetire});
  final Career career;
  final List<double>? was;
  final List<News> news;
  final void Function(Stance) onGo;
  final VoidCallback onRetire;

  @override
  State<SeasonView> createState() => _SeasonViewState();
}

class _SeasonViewState extends State<SeasonView> {
  Career get c => widget.career;

  Future<void> _retire() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: paper,
        content: Text(c.touring ? retireAsk : toTeachAsk),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialog).pop(false), child: const Text(cancelLabel)),
          TextButton(onPressed: () => Navigator.of(dialog).pop(true), child: Text(c.touring ? retireYes : toTeach)),
        ],
      ),
    );
    if (yes == true && mounted) widget.onRetire();
  }

  /// 教え子の帳面。
  Widget _pupil() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${c.pupilName}　${ageLabel(c.pupil[1])}', style: title(17)),
        for (final (k, v) in [(pupilSkill, pupilSkills[(c.pupil[2] ~/ 20).clamp(0, 4)]), (pupilTrust, pupilTrusts[c.pupil[3] ~/ 2]), (pupilWins, times(c.pupil[4]))]) _cells([k, v], bold(14)),
      ]);

  @override
  Widget build(BuildContext context) {
    final h = c.hero, q = c.quarter.index, teach = c.road == Road.teacher, rows = c.rows;
    final by = rows.length < 2 ? 0 : rows[rows.length - 2][6] - rows.last[6];
    // 順位が大きく動いたか、残れる線をまたいだときだけ、キャディがひとこと言う
    final moved = rows.length > 1 && (by.abs() >= 15 || (rows.last[6] <= c.lineRank) != (rows[rows.length - 2][6] <= c.lineRank));
    return RoomPage(
      c,
      bar: ['${ageLabel(c.age)} ${quarterMonths[q]}', c.touring ? tourLabel(c.onMain) : roadNames[c.road.index - 1]],
      was: widget.was,
      news: [
        ...widget.news,
        if (c.caddie case final x? when moved && !teach && c.quarter != Quarter.off) (face: h.art(x.art), title: x.name, text: c.caddieNote, gains: const []),
        if (c.quarter == Quarter.off && !teach)
          for (final (face, text) in c.outlookLines) (face: h.art(face), title: outlookHeading, text: text, gains: const []),
      ],
      body: [
        NameLine(
          c,
          end: Wrap(spacing: 4, children: [
            if (c.slumping || c.aching || c.pit != null) Tag(pitLabels[c.slumping ? 0 : c.aching ? 1 : c.pit!.index], clay),
            if (!teach) Tag(fatigueLabel(c.fatigue), c.fatigue >= 4 ? clay : turf),
          ]),
        ),
        const SizedBox(height: 6),
        // 教える道では、自分のクラブより教え子を見る
        if (teach)
          Panel(padding: const EdgeInsets.fromLTRB(14, 6, 14, 6), child: _pupil())
        else
          ClubRow(c, lit: c.touring ? const {} : {for (final a in c.demandsOf(finalTest)) Club.of(a)}, was: widget.was, onTap: () => showSelf(context, c)),
        const SizedBox(height: 6),
        if (c.trend.isNotEmpty)
          InkWell(
            onTap: () => showSelf(context, c, 2),
            child: Row(children: [
              Text(notebookRank, style: bold(13.5)),
              const SizedBox(width: 6),
              Text(place(c.moneyRank), style: title(20, c.moneyRank > c.lineRank ? clay : turf)),
              if (by != 0) Text(' ${rankMoved(by)}', style: bold(13, by > 0 ? turf : clay)),
              const SizedBox(width: 8),
              Expanded(child: Text(notebookLine(c.lineRank, c.onMain), maxLines: 1, overflow: TextOverflow.ellipsis, style: small.copyWith(fontSize: 12))),
              const Icon(Icons.chevron_right, size: 18, color: turf),
            ]),
          ),
        Row(children: [
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(teach ? teachAsk : quarterAsks[q], style: title(18)))),
          if (c.canRetire) TextButton(onPressed: _retire, child: Text(c.touring ? retireOption : toTeach, style: bold(13.5, clay))),
        ]),
        const SizedBox(height: 4),
        for (final s in c.stances)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Panel(
              onTap: () => widget.onGo(s),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [Expanded(child: Text(h.say(s.label), style: bold(15.5))), if (s.rare) const Tag(rareTag, gold)]),
                    for (final (k, text, color) in [(stanceGood, s.gain, turf), (stanceBad, s.cost, clay)])
                      Text.rich(maxLines: 1, overflow: TextOverflow.ellipsis, TextSpan(children: [TextSpan(text: '$k　', style: bold(12, color)), TextSpan(text: h.say(text), style: small.copyWith(height: 1.3))])),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: turf),
              ]),
            ),
          ),
      ],
    );
  }
}

Widget _cells(List<String> cells, TextStyle style) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [for (final (i, t) in cells.indexed) Expanded(child: Text(t, textAlign: i == 0 ? TextAlign.left : TextAlign.right, style: style))]),
    );

/// 帳面。今年の順位の線と季節ごとの成績。冬は、これまでの年を振り返る。
class SeasonBook extends StatelessWidget {
  const SeasonBook(this.career, {super.key});
  final Career career;

  @override
  Widget build(BuildContext context) {
    final c = career, rank = c.moneyRank;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(c.touring ? notebookTitle(c.proNo) : roadBook(c.road.index - 1, c.roadYears), style: title(18)),
      const SizedBox(height: 6),
      Panel(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (c.trend.isEmpty) ...[
            if (c.history.isEmpty) const Text(notebookEmpty, style: small),
            for (final x in c.history.reversed.take(6)) _cells([ageLabel(15 + x[0]), x[1] == 2 ? roadLine(x[4], x[5]) : historyLine(x[1] == 1, x[6], x[5])], bold(14)),
          ] else ...[
            Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Text(notebookRank, style: bold(15)),
              const SizedBox(width: 8),
              Text(place(rank), style: title(32, rank > c.lineRank ? clay : turf)),
              const SizedBox(width: 8),
              Expanded(child: Text(notebookLine(c.lineRank, c.onMain), style: small)),
            ]),
            Semantics(label: nowRank(rank), child: SizedBox(height: 116, child: CustomPaint(painter: _RankPainter([...c.trend], [for (final r in c.rows) r[1]], c.lineRank, c.onMain ? 24 : 15)))),
            const SizedBox(height: 6),
            _cells(notebookHead, bold(12.5, turf)),
            for (final r in c.rows) _cells([quarterNames[r[0]], '${r[1]}', '${r[2]}', notebookBest(r[3], r[4])], bold(14)),
          ],
        ]),
      ),
    ]);
  }
}

/// 試合ごとの賞金順位の線。上ほど良い。赤い所に入ると、来年はここにいられない。
class _RankPainter extends CustomPainter {
  const _RankPainter(this.trend, this.starts, this.line, this.whole);
  final List<int> trend, starts;
  final int line, whole;

  @override
  void paint(Canvas canvas, Size size) {
    final low = line * 1.6;
    double y(num rank) => 16 + (size.height - 24) * ((rank - 1) / low).clamp(0, 1);
    final last = trend.length > whole ? trend.length : whole;
    Offset at(int i) => Offset(12 + (size.width - 60) * (i + 1) / last, y(trend[i]));
    final cutY = y(line);
    canvas.drawRect(Rect.fromLTRB(0, cutY, size.width, size.height), Paint()..color = const Color(0xfff3d9d0));
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, cutY), Offset(x + 5, cutY), Paint()
        ..color = clay
        ..strokeWidth = 1.4);
    }
    _text(canvas, size, rankLineNote(whole == 24), Offset(size.width, cutY + 6), 12, clay);
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < trend.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = turf);
    final end = at(trend.length - 1), under = trend.last > line;
    canvas.drawCircle(end, 6, Paint()..color = under ? clay : turf);
    _text(canvas, size, nowRank(trend.last), end + Offset(-14, end.dy < 34 ? 9 : -26), 13, ink);
  }

  static void _text(Canvas canvas, Size size, String text, Offset at, double fontSize, Color color) {
    final p = TextPainter(text: TextSpan(text: text, style: title(fontSize, color)), textDirection: TextDirection.ltr)..layout();
    p.paint(canvas, Offset(at.dx.clamp(0, size.width - p.width), at.dy));
    p.dispose();
  }

  @override
  bool shouldRepaint(_RankPainter o) => true;
}
