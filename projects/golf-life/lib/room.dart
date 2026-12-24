import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'text.dart';
import 'theme.dart';

/// 力の印。伸びて印が変わったときは、大きく出てから収まる。
class GradeMark extends StatelessWidget {
  const GradeMark(this.grade, {super.key, this.size = 20, this.rose = false});
  final int grade;
  final double size;
  final bool rose;

  @override
  Widget build(BuildContext context) {
    final mark = Semantics(label: gradeNames[grade], child: CustomPaint(size: Size.square(size * .85), painter: _MarkPainter(grade)));
    if (!rose || MediaQuery.disableAnimationsOf(context)) return mark;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 3.2, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutBack,
      builder: (_, k, child) => Transform.scale(scale: k, child: child),
      child: mark,
    );
  }
}

/// 書体の ◎○△ は細くて見分けにくいので、太く描く。
class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.grade);
  final int grade;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .13, c = size.center(Offset.zero), r = (size.width - w) / 2;
    final pen = Paint()
      ..color = const [sub, turf, gold][grade]
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round;
    if (grade == 0) {
      canvas.drawPath(Path()..addPolygon([Offset(c.dx, w), Offset(size.width - w / 2, size.height - w), Offset(w / 2, size.height - w)], true), pen);
      return;
    }
    canvas.drawCircle(c, r, pen);
    if (grade == 2) canvas.drawCircle(c, r * .4, pen);
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.grade != grade;
}

/// 5つの力を横1行に。次の大会で効くクラブは光る。[was] は、前にこの画面を見たときの力。
class ClubRow extends StatelessWidget {
  const ClubRow(this.career, {super.key, this.lit = const {}, this.was, this.onTap});
  final Career career;
  final Set<Club> lit;
  final List<double>? was;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final h = career.hero, stage = career.stage;
    return Semantics(
      container: true,
      child: Material(
        color: card,
        shape: RoundedRectangleBorder(side: const BorderSide(color: line), borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: Row(children: [
              for (final c in Club.values)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: lit.contains(c) ? const Color(0xfffdf0c4) : null,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: lit.contains(c) ? const Color(0xffe0a93a) : Colors.transparent, width: 1.5),
                    ),
                    child: Column(children: [
                      Image.asset(artPath('club_${c.name}'), height: 30, excludeFromSemantics: true),
                      FittedBox(child: Text(c.label, style: bold(11.5))),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        GradeMark(gradeOf(h.club(c), stage), rose: was != null && gradeOf(was![c.index], stage) < gradeOf(h.club(c), stage)),
                        if (was != null && h.club(c) > was![c.index] + .2) const Icon(Icons.arrow_upward, size: 13, color: gold),
                      ]),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 選手の部屋。今いる場所に、本人の後ろ姿と、カップと、そばにいる人。
class RoomHeader extends StatelessWidget {
  const RoomHeader(this.career, {super.key, required this.height, this.was});
  final Career career;
  final double height;
  final List<double>? was;

  String get _place {
    final c = career;
    return switch (c.road) {
      // 春・夏・冬の休みは、家の庭で打つ
      Road.student => const [0, 4, 8, 9, 11].contains(c.month % 12) ? 'garden' : 'school',
      Road.trainee => 'dorm',
      Road.worker => 'night',
      Road.college => 'campus',
      Road.teacher => 'studio',
      Road.tour => c.quarter != Quarter.off ? 'inn' : c.house || c.married || c.wins > 0 ? 'house' : 'dorm',
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = career, h = c.hero, away = c.touring && c.quarter != Quarter.off, home = !away && c.road != Road.trainee;
    final golds = c.wins.clamp(0, 5), silvers = (c.records.where((r) => r.rank == 1).length - c.wins).clamp(0, 5 - golds);
    final near = [
      if (c.road == Road.student) h.art(_place == 'garden' ? 'father' : 'coach'),
      if (c.married && home) partnerArts[c.partner],
      if (c.childAge >= 2 && home) c.childYear.isEven ? 'girl' : 'boy',
      if (away && c.caddie != null) h.art(c.caddie!.art),
    ];
    final up = was == null ? null : Club.values.where((x) => gradeOf(was![x.index], c.stage) < gradeOf(h.club(x), c.stage)).firstOrNull;
    return SizedBox(
      height: height.roundToDouble(),
      child: Stack(fit: StackFit.expand, children: [
        Image.asset(artPath(_place), fit: BoxFit.cover, alignment: const Alignment(0, .6), excludeFromSemantics: true, gaplessPlayback: true),
        Align(
          alignment: const Alignment(-.42, 1),
          child: Image.asset(artPath(h.female ? 'back_f' : 'back_m'), height: height * .78 * h.height(c.age) / (h.female ? 165 : 176), excludeFromSemantics: true, gaplessPlayback: true),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.84, 1], colors: [Color(0x00faf6ea), paper]),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 10,
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (golds + silvers > 0)
              Semantics(
                label: cupsLabel(golds + silvers),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < golds + silvers; i++) Image.asset(artPath(i < golds ? 'cup_gold' : 'cup_silver'), height: i < golds ? 36 : 30, excludeFromSemantics: true),
                ]),
              ),
            const SizedBox(height: 6),
            Row(mainAxisSize: MainAxisSize.min, children: [for (final a in near) Padding(padding: const EdgeInsets.only(left: 6), child: Portrait(a, size: 46))]),
          ]),
        ),
        if (up != null)
          Align(
            alignment: const Alignment(0, -.75),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xeefffdf7), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xffe0a93a), width: 2)),
              child: Text(clubRose(up.label, gradeMarks[gradeOf(h.club(up), c.stage)]), style: title(17, gold)),
            ),
          ),
      ]),
    );
  }
}

/// 名前と年齢と型。
class NameLine extends StatelessWidget {
  const NameLine(this.career, {super.key, this.end});
  final Career career;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final h = career.hero;
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(TextSpan(children: [
              // 打ち込んだ名前は、明朝に無い字もある
              TextSpan(text: h.fullName, style: bold(21)),
              TextSpan(text: '　${ageLabel(career.age)}', style: bold(15, sub)),
            ])),
          ),
          Text(h.kindName, style: title(14.5, turf)),
        ]),
      ),
      ?end,
    ]);
  }
}
