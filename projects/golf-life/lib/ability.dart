import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import 'flair.dart';
import 'game/life.dart';
import 'shelf_screen.dart';
import 'spend.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 「自分」の札。6つの分野と、36の能力。分野を押すと、試合で何が変わるかが出る。
class AbilityView extends StatefulWidget {
  const AbilityView(this.life, {super.key, required this.kit});
  final Life life;

  /// 持ち物の札。
  final Widget kit;

  @override
  State<AbilityView> createState() => _AbilityViewState();
}

class _AbilityViewState extends State<AbilityView> {
  Life get life => widget.life;
  final _open = <Area>{};

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 16), children: [
        Text(life.name, style: title(28)),
        const Rule(),
        Row(children: [
          Hexagon(life, size: 176, foe: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(styleTexts[life.style?.index ?? 3], style: bold(17, navy)),
              const SizedBox(height: 4),
              Text(youLabel, style: bold(13, turf)),
              Text('$foeHeading　${life.foeName}', style: bold(13, clay)),
              Text(weakText(life), style: small),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        if (life.gifts.isNotEmpty) ...[
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(traitLabel, style: bold(13, gold)),
              Text(mixedName(life), style: title(20, navy)),
              if (life.sole) const Text(soleHow, style: small),
              for (final c in life.combos) Text(life.combos.length > 1 ? '${comboTexts[c].$1}：${comboLine(life, c)}' : comboLine(life, c), style: small),
              for (final t in life.gifts) ...[
                const SizedBox(height: 4),
                Text(traitName(life, t), style: bold(16, navy)),
                Text(traitNote(life, t), style: small),
                Text(drillHow(t), style: small),
                if (!life.awake(t)) Text(wakeLeft(traitTexts[t.id]!.$3, Life.wakeAt - (life.xp[t.id] ?? 0)), style: small.copyWith(color: turf)),
              ],
              if (!life.gifts.every(life.awake)) const Text(wakeToo, style: small),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        if (life.pts > 0) ...[PointsPanel(life, changed: () => setState(() {})), const SizedBox(height: 8)],
        if (life.opens(Guide.flair)) ...[FlairPanel(life, changed: () => setState(() {})), const SizedBox(height: 8)],
        Text('$capHeading　${capLeft(life.room)}', style: bold(14, life.room > 0 ? turf : clay)),
        const Text(capHow, style: small),
        const SizedBox(height: 6),
        const Text(talentHow, style: small),
        if (life.faded > 0) Text(careFaded((life.drive / (1 - life.faded)).round() - life.drive), style: bold(13, clay)),
        if (life.sage > 0) Text(careSage((Life.sageRead * life.sage * 100).round(), (Life.sageNear * life.sage * 100).round()), style: bold(13, turf)),
        const SizedBox(height: 8),
        for (final a in Area.values) Padding(padding: const EdgeInsets.only(bottom: 9), child: _area(a)),
        widget.kit,
        const SizedBox(height: 9),
        Panel(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PracticeScreen(life))),
          child: Row(children: [Expanded(child: Text(practiceLabel, style: bold(15, navy))), const Icon(Icons.chevron_right, size: 20, color: turf)]),
        ),
      ]);

  Widget _area(Area a) {
    final open = _open.contains(a);
    return Panel(
      onTap: () => setState(() => open ? _open.remove(a) : _open.add(a)),
      padding: const EdgeInsets.fromLTRB(14, 9, 10, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(areaTexts[a.index], style: title(19, navy))),
          GradeBadge(gradeMarks[Life.gradeOf(life.areaOf(a))], Life.gradeOf(life.areaOf(a))),
          const SizedBox(width: 6),
          Text('${life.areaOf(a)}', style: bold(18)),
          Icon(open ? Icons.expand_less : Icons.expand_more, size: 22, color: turf),
        ]),
        for (final p in a.parts) ...[
          const SizedBox(height: 4),
          Row(children: [
            SizedBox(width: 166, child: Text('${talentMarks[life.talents[p.index]]} ${partTexts[p.index]}', style: bold(13.5))),
            Expanded(child: Meter(life.partScore(p))),
            SizedBox(width: 30, child: Text('${life.partScore(p)}', textAlign: TextAlign.right, style: bold(14, life.at(p) >= Life.top ? gold : ink))),
          ]),
          if (open) Text('${partEffect(life, p, life.at(p))}${life.at(p) >= Life.top ? '　$talentFull' : ''}', style: small),
        ],
      ]),
    );
  }
}

/// 6つの分野の六角形。[foe] なら、次の相手も重ねる。
class Hexagon extends StatelessWidget {
  const Hexagon(this.life, {super.key, required this.size, this.foe = false});
  final Life life;
  final double size;
  final bool foe;

  @override
  Widget build(BuildContext context) => Semantics(
        label: [for (final a in Area.values) '${areaTexts[a.index]} ${life.areaOf(a)}'].join(separator),
        child: CustomPaint(
          size: Size(size, size),
          painter: _HexPainter([for (final a in Area.values) life.areaOf(a)], foe ? [for (final a in Area.values) life.foeArea(a)] : null, DefaultTextStyle.of(context).style),
        ),
      );
}

class _HexPainter extends CustomPainter {
  _HexPainter(this.mine, this.foe, this.font);
  final List<int> mine;
  final List<int>? foe;
  final TextStyle font;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), r = s.width * .31;
    Offset at(int i, double k) => o + Offset(sin(i * pi / 3), -cos(i * pi / 3)) * r * k;
    Path ring(double Function(int) k) => Path()..addPolygon([for (var i = 0; i < 6; i++) at(i, k(i))], true);
    double of(int n) => ((n - 20) / 76).clamp(.08, 1);
    final edge = Paint()..style = PaintingStyle.stroke;
    c.drawCircle(o, s.width / 2, Paint()..color = const Color(0xe6fffdf7));
    for (final k in const [1 / 3, 2 / 3, 1.0]) {
      c.drawPath(ring((_) => k), edge..color = line..strokeWidth = 1);
    }
    if (foe case final f?) c.drawPath(ring((i) => of(f[i])), edge..color = clay..strokeWidth = 2);
    c
      ..drawPath(ring((i) => of(mine[i])), Paint()..color = turf.withValues(alpha: .35))
      ..drawPath(ring((i) => of(mine[i])), edge..color = turf..strokeWidth = 2);
    for (var i = 0; i < 6; i++) {
      final t = TextPainter(text: TextSpan(text: areaTexts[i], style: font.merge(bold(s.width < 150 ? 10.5 : 12.5))), textDirection: TextDirection.ltr)..layout();
      t.paint(c, at(i, 1.3) - Offset(t.width / 2, t.height / 2));
    }
  }

  @override
  bool shouldRepaint(_HexPainter o) => true;
}
