import 'dart:math';

import 'package:flutter/material.dart';

import 'game/data.dart';
import 'l10n.dart';
import 'ui.dart';

const _short = [
  Say('サーブ', 'Serve'), Say('リターン', 'Return'), Say('フォア', 'Fore'), Say('バック', 'Back'), //
  Say('ネット', 'Net'), Say('足', 'Feet'), Say('体力', 'Lungs'), Say('心', 'Mind'),
];

/// 8つの能力の図。練習で伸びる所（[growing]）が黄色く張り出す。
class Radar extends StatelessWidget {
  const Radar(this.values, this.growing, this.reach, {super.key, required this.size});
  final List<int> values;
  final List<Ability> growing;

  /// 張り出しの大きさ。実際の伸びは才能しだいなので、目安だけ見せる。
  final int reach;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: [for (final a in Ability.values) '${a.label} ${values[a.index]}'].join(tr('、', ', ')),
        child: CustomPaint(size: Size.square(size), painter: _RadarPainter(values, growing, reach)),
      );
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.values, this.growing, this.reach);
  final List<int> values;
  final List<Ability> growing;
  final int reach;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width * .33;
    Offset at(int i, double v) => c + Offset.fromDirection(i / 8 * 2 * pi - pi / 2, r * v);
    void shape(double Function(int) v, Paint p) => canvas.drawPath(Path()..addPolygon([for (var i = 0; i < 8; i++) at(i, v(i))], true), p);
    // 子どもの頃は力が小さいので、目盛りの底を下げて形が見えるようにする
    final low = (values.reduce(max) - 50).clamp(5, 30);
    double of(num v) => ((v - low) / 65).clamp(.05, 1.15);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x4dffffff);
    for (final v in [.33, .66, 1.0]) {
      shape((_) => v, ring);
    }
    shape((i) => of(values[i] + (growing.contains(Ability.values[i]) ? reach : 0)), Paint()..color = sunColor);
    shape((i) => of(values[i]), Paint()..color = const Color(0xff5ab4f0));
    for (var i = 0; i < 8; i++) {
      final on = growing.contains(Ability.values[i]);
      final t = TextPainter(
        text: TextSpan(text: '${_short[i]}', style: bold(13, on ? sunColor : Colors.white).copyWith(fontFamily: 'TennisText', height: 1.2)),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, at(i, 1.3) - Offset(t.width / 2, t.height / 2));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.growing != growing || old.reach != reach || old.values != values;
}
