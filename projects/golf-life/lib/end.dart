import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart' hide Hero;

import 'course.dart';
import 'family.dart';
import 'game/career.dart';
import 'game/data.dart';
import 'game/scenes.dart';
import 'main.dart';
import 'self.dart';
import 'room.dart';
import 'text.dart';
import 'theme.dart';

/// 一代記。1枚ずつめくる本と、まとめて見る1枚。
class YearEnd extends StatefulWidget {
  const YearEnd(this.career, {super.key});
  final Career career;

  @override
  State<YearEnd> createState() => _YearEndState();
}

class _YearEndState extends State<YearEnd> {
  final _pages = PageController();
  int _page = 0;
  bool _all = false;

  static const _count = 6, _wax = Color(0xfff3dfae), _brass = Color(0xffe3c27a);

  Career get c => widget.career;
  Hero get h => c.hero;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() =>
      MediaQuery.disableAnimationsOf(context) ? _pages.jumpToPage(_page + 1) : _pages.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeInOut);

  @override
  Widget build(BuildContext context) {
    final cover = _page == 0 && !_all, pale = cover ? _wax : turf;
    return ColoredBox(
      color: cover ? const Color(0xff5b3a25) : paper,
      child: SafeArea(
        child: Column(children: [
          Row(children: [
            const SizedBox(width: 16),
            if (!_all) ExcludeSemantics(child: Dots(_page + 1, _count, color: pale, size: 8)),
            const Spacer(),
            TextButton(
              onPressed: () => setState(() {
                _all = !_all;
                _page = 0;
              }),
              child: Text(_all ? bookBack : bookAll, style: bold(14.5, pale)),
            ),
          ]),
          Expanded(
            child: _all
                ? _Whole(c)
                : LayoutBuilder(
                    builder: (_, box) => PageView(
                      controller: _pages,
                      onPageChanged: (i) => setState(() => _page = i),
                      children: [for (final page in [_cover, _young, _peak, _low, _beside, _tree]) page(box.maxHeight)],
                    ),
                  ),
          ),
          if (!_all && _page < _count - 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: FilledButton(
                style: cover ? FilledButton.styleFrom(backgroundColor: _brass, foregroundColor: const Color(0xff3d2616)) : null,
                onPressed: _next,
                child: const Text(bookNext),
              ),
            ),
        ]),
      ),
    );
  }

  static const _body = TextStyle(fontSize: 16.5, height: 1.75);

  /// 本の1ページ。
  Widget _sheet(String? art, double height, String head, List<Widget> children) => ListView(padding: EdgeInsets.zero, children: [
        if (art != null) ArtHeader(art, height: (height * .4).clamp(130, 420)),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(head, style: title(26)), const SizedBox(height: 10), ...children]),
        ),
      ]);

  Widget _cover(double height) => Container(
        margin: const EdgeInsets.fromLTRB(22, 4, 22, 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(border: Border.all(color: const Color(0xffc9a45c), width: 2), borderRadius: BorderRadius.circular(10)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: Image.asset(artPath(h.female ? 'back_f' : 'back_m'), height: height * .5, excludeFromSemantics: true)),
          SizedBox(height: height * .04),
          FittedBox(child: Text(lifeTitles[c.lifeTitle], style: title(30, _wax))),
          const SizedBox(height: 10),
          FittedBox(child: Text(h.fullName, style: bold(24, Colors.white))),
          const SizedBox(height: 4),
          FittedBox(child: Text(h.kindName, style: title(15, _brass))),
          Text(bookSpan(c.age), style: bold(14, _brass)),
        ]),
      );

  /// 名場面の題と文。
  List<Widget> _high(List<int> x) => [
        Text('${ageLabel(15 + x[0] ~/ 12)}　${h.say(highTexts[x[1]].$1)}', style: bold(17, clay)),
        Text(h.say(highTexts[x[1]].$2), style: _body),
      ];

  Widget _young(double height) => _sheet(h.female ? 'child_f' : 'child', height, bookYoung, [
        const Text(bookStart, style: _body),
        for (final x in c.highs.where((x) => x[0] < 36).take(2)) ...[const SizedBox(height: 14), ..._high(x)],
        if (c.ways.isNotEmpty) ...[const SizedBox(height: 14), Text(bookWay(Way.values[c.ways.first[1]].label), style: _body)],
      ]);

  Widget _peak(double height) {
    final top = c.highs.isEmpty ? null : c.highs.reduce((a, b) => High.values[b[1]].weight > High.values[a[1]].weight ? b : a);
    return _sheet(top == null ? null : h.art(High.values[top[1]].art), height, bookPeak, [
      if (top != null) ..._high(top),
      if (c.bestShot.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(yearShot, style: title(18)),
        const SizedBox(height: 6),
        if (c.bestScene.length == 2) SizedBox(height: 230, child: CourseView(scene: scenes[c.bestScene[0]], picked: c.bestScene[1], succeeded: true, shape: h.shape)),
        const SizedBox(height: 6),
        Text(h.say(c.bestShot)),
      ],
    ]);
  }

  Widget _low(double height) => _sheet(h.art(c.waves.any((w) => w[2] >= 0) ? 'dawn' : 'bench'), height, bookLow, [
        if (c.waves.isEmpty) const Text(bookCalm, style: _body),
        for (final w in c.waves.take(2)) ...[
          Text(bookFell(15 + w[1] ~/ 12, pitNames[w[0]]), style: _body),
          Text(w[2] < 0 ? bookNotRose : bookRose(15 + w[2] ~/ 12), style: _body.copyWith(color: turf, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 10),
        Text(leftHeading, style: title(18)),
        Text(leftNote(c.legacy.homework(female: h.female).name), style: _body),
      ]);

  Widget _beside(double height) => _sheet(null, height, bookBeside, besideRows(c, big: true));

  Widget _tree(double height) => _sheet(null, height, familyTreeHeading, [
        FamilyTree(c.legacy.tree),
        const SizedBox(height: 18),
        ...endButtons(context, c),
      ]);
}

/// 次の人生へ進むか、題名に戻るか。
List<Widget> endButtons(BuildContext context, Career c) => [
      FilledButton(
        onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => HeroScreen(random: Random(), legacy: c.legacy))),
        child: const Text(passTheClub),
      ),
      const SizedBox(height: 4),
      const Text(passTheClubNote, textAlign: TextAlign.center, style: small),
      TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: Text(backToTitle, style: bold(15, turf))),
    ];

/// 隣にいた人と、最後のひとこと。
List<Widget> besideRows(Career c, {bool big = false}) {
  final h = c.hero;
  return [
    for (final (face, text) in [
      if (big) (h.art('father'), endingFather(c.fatherGone)),
      if (c.married) (partnerArts[c.partner], partnerEnding(partnerNames[c.partner], c.hasChild)),
      if (c.caddie case final x? when c.pro) (h.art(x.art), caddieEnding(x.name)),
      for (var i = 0; i < rivalNames.length; i++)
        if (i == 0 && big || c.friendship[i] != 0 || c.duels[i][0] + c.duels[i][1] > 1) (c.face(rivalArts[i]), rivalEnding(rivalShort[i], c.friendship[i])),
    ])
      Padding(
        padding: EdgeInsets.only(bottom: big ? 18 : 8),
        child: Row(children: [Portrait(face, size: big ? 76 : 56), const SizedBox(width: 14), Expanded(child: Text(h.say(text)))]),
      ),
  ];
}

/// まとめて見る1枚。人生の山と谷・名場面3つ・この人の芯。大会の一覧は奥へ入れる。
class _Whole extends StatelessWidget {
  const _Whole(this.career);
  final Career career;

  static Widget _head(String text) => heading(text);

  @override
  Widget build(BuildContext context) {
    final c = career, h = c.hero, pro = c.pro, l = h.legacy;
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
              ...wayRows(c),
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
              ...besideRows(c),
              TextButton(onPressed: () => _records(context, c), child: Text(showRecords, style: bold(15, turf))),
              const SizedBox(height: 8),
              ...endButtons(context, c),
            ]),
          ),
        ),
      ]),
    );
  }

  /// 数字と大会の一覧と、力の伸び。
  static void _records(BuildContext context, Career c) {
    final h = c.hero;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .86),
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), children: [
              ...recordRows(c),
              _head(yearGrowth),
              AbilityBars(h, start: c.start),
              _head(familyTreeHeading),
              FamilyTree(c.legacy.tree),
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

class AbilityBars extends StatelessWidget {
  const AbilityBars(this.hero, {super.key, required this.start});
  final Hero hero;
  final List<int> start;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final a in Ability.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 146, child: Text(a.label, style: const TextStyle(fontSize: 14, height: 1.3))),
              Expanded(child: Meter(hero[a], from: start[a.index])),
              SizedBox(width: 50, child: Align(alignment: Alignment.centerRight, child: PowerMark(hero[a], size: 14))),
            ]),
          ),
      ]);
}
