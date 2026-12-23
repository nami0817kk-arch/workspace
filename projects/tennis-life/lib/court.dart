import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/rally.dart';

const ballColor = Color(0xffffe27a);

/// 上から見たコート。寸法は本物（単位はメートル、真ん中が原点、下が自分）。
class CourtView extends StatelessWidget {
  const CourtView({super.key, required this.surface, this.scene, this.strokes = const []});
  final Surface surface;
  final Scene? scene;

  /// 選んだあとの打ち合いの、ここまでの分。最後の1打が飛んでいく。
  final List<Stroke> strokes;

  @override
  Widget build(BuildContext context) => Semantics(
        label: scene == null ? '${surface.label}' : '${surface.label}。${scene!.text}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            key: ValueKey((scene, strokes.length)),
            tween: Tween(begin: 0, end: strokes.isEmpty ? 0 : 1),
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            builder: (_, t, _) => CustomPaint(painter: _CourtPainter(surface, scene, strokes, t), size: Size.infinite),
          ),
        ),
      );
}

class _CourtPainter extends CustomPainter {
  _CourtPainter(this.surface, this.scene, this.strokes, this.t);
  final Surface surface;
  final Scene? scene;
  final List<Stroke> strokes;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Color(surface.outer));
    final k = (size.height / 32).clamp(0.0, size.width / 15).toDouble();
    Offset at(double x, double y) => Offset(size.width / 2 + x * k, size.height / 2 + y * k);
    Offset of((double, double) p) => at(p.$1, p.$2);

    final doubles = Rect.fromPoints(at(-5.485, -11.885), at(5.485, 11.885));
    canvas.drawRect(doubles, Paint()..color = Color(surface.color));
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRect(doubles, line);
    canvas.drawRect(Rect.fromPoints(at(-4.115, -11.885), at(4.115, 11.885)), line);
    canvas.drawLine(at(-4.115, -6.4), at(4.115, -6.4), line);
    canvas.drawLine(at(-4.115, 6.4), at(4.115, 6.4), line);
    canvas.drawLine(at(0, -6.4), at(0, 6.4), line);
    canvas.drawLine(at(-6.4, 0), at(6.4, 0), line..strokeWidth = 3.5);

    var me = of(scene?.me ?? (0, 12.6)), foe = of(scene?.foe ?? (0, -12.6));
    // 受ける側が、次の球へ走る
    for (final (i, s) in strokes.indexed) {
      final last = i == strokes.length - 1;
      if (last && s.miss) break;
      final to = Offset.lerp(s.mine ? foe : me, of(s.to), !last ? 1 : i == 0 || strokes.length < 3 ? t : t * .6)!;
      s.mine ? foe = to : me = to;
    }
    if (strokes.isEmpty && scene != null && scene!.turn != Turn.serving) {
      final d = me - foe;
      final dash = Paint()
        ..color = ballColor
        ..strokeWidth = 2;
      for (var i = 0.0; i < d.distance; i += 9) {
        final u = d / d.distance;
        canvas.drawLine(foe + u * i, foe + u * (i + 4.5), dash);
      }
    }
    void player(Offset p, Color c) {
      canvas.drawCircle(p, 9, Paint()..color = c);
      canvas.drawCircle(p, 9, line..strokeWidth = 2);
    }

    for (final (i, s) in strokes.indexed) {
      if (i == strokes.length - 1) break;
      canvas.drawLine(of(s.from), of(s.to), Paint()
        ..color = Colors.white.withValues(alpha: .3)
        ..strokeWidth = 2);
    }
    player(foe, const Color(0xff14212e));
    player(me, const Color(0xffe8f3ff));
    if (strokes.lastOrNull case final s?) {
      final from = of(s.from), end = Offset.lerp(from, of(s.to), t)!;
      canvas.drawLine(from, end, Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5);
      canvas.drawCircle(end, 6, Paint()..color = ballColor);
      if (t == 1 && s.miss) {
        final x = Paint()
          ..color = Colors.white
          ..strokeWidth = 3;
        canvas.drawLine(end + const Offset(-10, -10), end + const Offset(10, 10), x);
        canvas.drawLine(end + const Offset(10, -10), end + const Offset(-10, 10), x);
      }
    }
  }

  @override
  bool shouldRepaint(_CourtPainter o) => o.t != t || o.scene != scene || o.strokes.length != strokes.length || o.surface != surface;
}
