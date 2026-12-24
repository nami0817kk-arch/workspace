import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'main.dart';
import 'text.dart';
import 'theme.dart';
import 'year.dart';

/// 一代記。人生の山と谷・名場面3つ・この人の芯。大会の一覧は奥へ入れる。
class YearEnd extends StatelessWidget {
  const YearEnd(this.career, {super.key});
  final Career career;

  static Widget _head(String text) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 6), child: Text(text, style: title(18)));

  @override
  Widget build(BuildContext context) {
    final c = career, h = c.hero, pro = c.pro, l = h.legacy;
    final rivals = [for (var i = 0; i < rivalNames.length; i++) if (c.friendship[i] != 0 || c.duels[i][0] + c.duels[i][1] > 1) i];
    return LayoutBuilder(
      builder: (_, box) => ListView(padding: EdgeInsets.zero, children: [
        ArtHeader(h.art(pro ? 'farewell' : 'lesson'), height: (box.maxHeight * .34).clamp(180, 420)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(lifeTitles[c.lifeTitle], style: title(29)),
              Text([
                endAgeLife(c.age),
                if (pro) '$statWins ${times(c.wins)}',
                if (pro && c.majors > 0) '$statMajors ${times(c.majors)}',
              ].join('　'), style: small),
              _head(lifeHeading),
              Semantics(label: lifeHeading, child: SizedBox(height: 170, child: CustomPaint(painter: _LifePainter(c)))),
              if (c.highs.isNotEmpty) ...[
                _head(highsHeading),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final (i, x) in c.bestHighs.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(artPath(h.art(High.values[x[1]].art)), height: 112, width: double.infinity, fit: BoxFit.cover, excludeFromSemantics: true),
                        ),
                        const SizedBox(height: 4),
                        Text(ageLabel(15 + x[0] ~/ 12), style: bold(12, clay)),
                        Text(h.say(highTexts[x[1]].$1), style: bold(13.5)),
                        Text(h.say(highTexts[x[1]].$2), style: small.copyWith(fontSize: 11.5)),
                      ]),
                    ),
                  ],
                ]),
              ],
              if (c.ways.isNotEmpty) ...[
                _head(waysHeading),
                for (final w in c.ways)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(children: [
                      SizedBox(width: 50, child: Text(ageLabel(15 + w[2]), style: bold(13, clay))),
                      Expanded(child: Text(Way.values[w[1]].label, style: bold(14))),
                      if (w[3] == 0 || w[3] == 1) Tag(wayMarks[w[3]], w[3] == 1 ? turf : navy),
                    ]),
                  ),
              ],
              _head(leftHeading),
              Text(leftNote(c.legacy.homework(female: h.female).name)),
              _head(yearTraits),
              if (h.traits.isEmpty) const Text(noTraits, style: small),
              for (final t in h.traits) TraitLine(h.say(t.label), h.say(t.note)),
              if (!h.traits.contains(Trait.ofTalent(h.talent))) const Padding(padding: EdgeInsets.only(top: 10), child: Text(talentEnding, style: small)),
              if (l != null) ...[
                _head(h.say(dreamHeading)),
                Panel(
                  child: Row(children: [
                    Expanded(child: Text(dreamName(c.homework!.name, c.homework == finalTest), style: bold(15))),
                    Tag(c.dreamCame(l) ? dreamDone : dreamLeft, c.dreamCame(l) ? clay : navy),
                  ]),
                ),
              ],
              _head(yearPeople),
              for (final (face, text) in [
                if (c.married) (partnerArts[c.partner], partnerEnding(partnerNames[c.partner], c.hasChild)),
                if (c.caddie case final x? when pro) (h.art(x.art), caddieEnding(x.name)),
                for (final i in rivals) (c.face(rivalArts[i]), rivalEnding(rivalShort[i], c.friendship[i])),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [Portrait(face), const SizedBox(width: 12), Expanded(child: Text(h.say(text)))]),
                ),
              TextButton(onPressed: () => _records(context, c), child: Text(showRecords, style: bold(15, turf))),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => HeroScreen(random: Random(), legacy: c.legacy))),
                child: const Text(passTheClub),
              ),
              const SizedBox(height: 4),
              const Text(passTheClubNote, textAlign: TextAlign.center, style: small),
              TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: Text(backToTitle, style: bold(15, turf))),
            ]),
          ),
        ),
      ]),
    );
  }

  /// 数字と大会の一覧と、力の伸び。
  static void _records(BuildContext context, Career c) {
    final h = c.hero, passed = c.records.where((r) => r.event == finalTest && r.passed).firstOrNull;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .86),
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), children: [
              Text(statsHeading, style: title(18)),
              for (final (k, v) in [
                (statTest, passed == null ? neverPassed : passedAt(passed.age)),
                (h.say(statDuel), duelStat(c.duels[0][0], c.duels[0][1])),
                if (c.records.where((r) => r.event == amateurCup).map((r) => r.rank).fold<int?>(null, (a, b) => a == null || b < a ? b : a) case final n?) (statAmateur, place(n)),
                if (c.pupil.isNotEmpty) (statPupil, times(c.pupil[4])),
                if (c.pro) ...[
                  (statYears, years(c.history.where((x) => x[1] != 2).length)),
                  (statWins, times(c.wins)),
                  if (c.majors > 0) (statMajors, times(c.majors)) else if (c.bestMajor case final n?) (statBest, place(n)),
                  (statPrize, yen(c.earned)),
                ],
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [Expanded(child: Text(k, style: const TextStyle(fontSize: 14, height: 1.4))), Text(v, style: title(18, clay))]),
                ),
              _head(yearRecords),
              // 長く挑んでも並びすぎないように、大きな大会と優勝だけ
              for (final r in c.records)
                if (r.rank == 1 || r.event.pass > 0 || r.event.kind == EventKind.big || r.event.tier == EventTier.major)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Text(recordLine(r.age, r.event.name), style: const TextStyle(fontSize: 14, height: 1.4))),
                      const SizedBox(width: 8),
                      Text(r.event.pass > 0 ? (r.passed ? passHeadline : failHeadline) : place(r.rank), style: bold(14, r.rank == 1 || r.passed ? clay : ink)),
                    ]),
                  ),
              if (c.bestShot.isNotEmpty) ...[_head(yearShot), Text(h.say(c.bestShot))],
              _head(yearGrowth),
              AbilityBars(h, start: c.start),
              if (h.legacy != null) ...[
                _head(lineageHeading),
                for (final (i, x) in c.legacy.line.indexed) Text(lineageLine(i, x[0] == 1, x[1], x[2]), style: bold(14.5)),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: FilledButton(onPressed: () => Navigator.of(sheet).pop(), child: const Text(closeLabel)),
          ),
        ]),
      ),
    );
  }
}

/// 山と谷を1本の線に。いちばん高い所と、どん底と、復活だけに名前を付ける。
class _LifePainter extends CustomPainter {
  _LifePainter(this.c) : _line = c.lifeLine;
  final Career c;
  final List<(double, double)> _line;

  @override
  void paint(Canvas canvas, Size size) {
    final end = max(c.age + 1.0, _line.last.$1);
    Offset at((double, double) p) => Offset(10 + (size.width - 20) * (p.$1 - 10) / (end - 10), size.height - 46 - (size.height - 72) * p.$2);
    final pts = [for (final p in _line) at(p)], path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i], mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    canvas
      ..drawPath(
          Path.from(path)
            ..lineTo(pts.last.dx, size.height)
            ..lineTo(pts.first.dx, size.height)
            ..close(),
          Paint()..color = leaf)
      ..drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = turf);
    void mark(Offset o, String text, Color color, {double? row}) {
      final p = TextPainter(text: TextSpan(text: text, style: title(12, color)), textDirection: TextDirection.ltr)..layout();
      final at = Offset((o.dx - p.width / 2).clamp(0, size.width - p.width), row ?? o.dy - 24);
      if (row != null) canvas.drawLine(o, Offset(o.dx, row), Paint()..color = color.withValues(alpha: .45));
      canvas.drawCircle(o, 5, Paint()..color = color);
      p.paint(canvas, at);
      p.dispose();
    }

    final metric = path.computeMetrics().first;
    Offset on(int month) => _onPath(metric, at((15 + month / 12, 0)).dx);
    final top = pts.reduce((a, b) => b.dy < a.dy ? b : a);
    mark(top, '${ageLabel((_line[pts.indexOf(top)].$1).floor())} $peakMark', gold);
    // どん底と復活は、線の下に1行ずつ
    for (final (i, w) in c.waves.take(2).indexed) {
      if (w[2] >= 0) canvas.drawCircle(on(w[2]), 5, Paint()..color = turf);
      mark(on(w[1]), waveMark(15 + w[1] ~/ 12, pitNames[w[0]], w[2] < 0 ? null : 15 + w[2] ~/ 12), clay, row: size.height - 38 + 19 * i);
    }
  }

  /// 線の上で、横の位置が [x] の所。
  static Offset _onPath(PathMetric m, double x) {
    var lo = 0.0, hi = m.length;
    for (var i = 0; i < 20; i++) {
      final mid = (lo + hi) / 2;
      m.getTangentForOffset(mid)!.position.dx < x ? lo = mid : hi = mid;
    }
    return m.getTangentForOffset(lo)!.position;
  }

  @override
  bool shouldRepaint(_LifePainter o) => o.c != c;
}
