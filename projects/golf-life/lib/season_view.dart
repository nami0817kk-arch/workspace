import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'text.dart';
import 'theme.dart';
import 'room.dart';
import 'self.dart';

/// シーズン帳。今年の順位の動きと、季節ごとの成績と、いまの決断。
class SeasonView extends StatefulWidget {
  const SeasonView(this.career, {super.key, this.was, required this.onGo, required this.onRetire});
  final Career career;
  final List<double>? was;
  final void Function(Stance) onGo;
  final VoidCallback onRetire;

  @override
  State<SeasonView> createState() => _SeasonViewState();
}

class _SeasonViewState extends State<SeasonView> {
  Stance? _picked;
  Career get c => widget.career;

  /// 順位が大きく動いたか、残れる線をまたいだか。帳面とキャディのひとことは、そのときだけ出す。
  bool get _moved {
    if (c.rows.length < 2) return false;
    final now = c.rows.last[6], before = c.rows[c.rows.length - 2][6];
    return (now - before).abs() >= 15 || (now <= c.lineRank) != (before <= c.lineRank);
  }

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

  static Widget _cells(List<String> cells, TextStyle style) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [for (final (i, t) in cells.indexed) Expanded(child: Text(t, textAlign: i == 0 ? TextAlign.left : TextAlign.right, style: style))]),
      );

  Widget _book() {
    if (c.trend.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (c.history.isEmpty) const Text(notebookEmpty, style: small),
        // 冬は、これまでの年を振り返る
        for (final x in c.history.reversed.take(4)) _cells([ageLabel(15 + x[0]), x[1] == 2 ? roadLine(x[4], x[5]) : historyLine(x[1] == 1, x[6], x[5])], bold(14)),
      ]);
    }
    final rank = c.moneyRank;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
    ]);
  }

  /// 教え子の帳面。
  Widget _pupil() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${c.pupilName}　${ageLabel(c.pupil[1])}', style: title(21)),
        const SizedBox(height: 4),
        for (final (k, v) in [(pupilSkill, pupilSkills[(c.pupil[2] ~/ 20).clamp(0, 4)]), (pupilTrust, pupilTrusts[c.pupil[3] ~/ 2]), (pupilWins, times(c.pupil[4]))]) _cells([k, v], bold(14.5)),
      ]);

  @override
  Widget build(BuildContext context) {
    final h = c.hero, q = c.quarter.index, teach = c.road == Road.teacher, open = teach || c.quarter == Quarter.off || _moved, book = open && (c.touring || teach || c.history.isNotEmpty);
    return LayoutBuilder(
      builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        StatusBar(['${ageLabel(c.age)} ${quarterMonths[q]}', c.touring ? tourLabel(c.onMain) : roadNames[c.road.index - 1]], end: SelfButton(c)),
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            RoomHeader(c, height: (box.maxHeight * (open || box.maxHeight < 600 ? .25 : .32)).clamp(120, 460), was: widget.was),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                NameLine(
                  c,
                  end: Wrap(spacing: 4, children: [
                    if (c.slumping || c.aching || c.pit != null) Tag(pitLabels[c.slumping ? 0 : c.aching ? 1 : c.pit!.index], clay),
                    if (!teach) Tag(fatigueLabel(c.fatigue), c.fatigue >= 4 ? clay : turf),
                  ]),
                ),
                const SizedBox(height: 8),
                // 教える道では、自分のクラブより教え子を見る
                if (!teach) ClubRow(c, lit: c.touring ? const {} : {for (final a in c.demandsOf(finalTest)) Club.of(a)}, was: widget.was, onTap: () => showSelf(context, c)),
                const SizedBox(height: 8),
                if (!open && c.touring)
                  Text.rich(TextSpan(children: [
                    TextSpan(text: '$notebookRank　', style: bold(13.5)),
                    TextSpan(text: place(c.moneyRank), style: title(20, c.moneyRank > c.lineRank ? clay : turf)),
                    TextSpan(text: '　${notebookLine(c.lineRank, c.onMain)}', style: small),
                  ])),
                if (book) Text(c.touring ? notebookTitle(c.proNo) : roadBook(c.road.index - 1, c.roadYears), style: title(17)),
                if (book) Panel(padding: const EdgeInsets.fromLTRB(14, 6, 14, 8), child: teach ? _pupil() : _book()),
                if (c.caddie case final x? when _moved && !teach && c.quarter != Quarter.off)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(children: [Portrait(h.art(x.art), size: 38), const SizedBox(width: 10), Expanded(child: Text(h.say(c.caddieNote), style: const TextStyle(fontSize: 14.5, height: 1.45)))]),
                  ),
                if (c.quarter == Quarter.off && !teach) ...[
                  const SizedBox(height: 10),
                  Text(outlookHeading, style: bold(13, turf)),
                  for (final (face, text) in c.outlookLines)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(children: [Portrait(h.art(face), size: 38), const SizedBox(width: 10), Expanded(child: Text(h.say(text), style: const TextStyle(fontSize: 14.5, height: 1.45)))]),
                    ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 10),
                Text(teach ? teachAsk : quarterAsks[q], style: title(19)),
                const SizedBox(height: 6),
                for (final s in c.stances)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      selected: s == _picked,
                      onTap: () => setState(() => _picked = s),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [Expanded(child: Text(h.say(s.label), style: bold(16))), if (s.rare) const Tag(rareTag, gold)]),
                        for (final (k, text, color) in [(stanceGood, s.gain, turf), (stanceBad, s.cost, clay)])
                          Text.rich(TextSpan(children: [TextSpan(text: '$k　', style: bold(12, color)), TextSpan(text: h.say(text), style: small)])),
                      ]),
                    ),
                  ),
                if (c.canRetire) TextButton(onPressed: _retire, child: Text(c.touring ? retireOption : toTeach, style: bold(14.5, clay))),
              ]),
            ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: FilledButton(onPressed: _picked == null ? null : () => widget.onGo(_picked!), child: const Text(goSeason)),
          ),
        ),
      ]),
    );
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
