import 'package:flutter/material.dart';

import 'game/data.dart';

const ballColor = Color(0xffffe27a);

/// 上から見たコート。寸法は本物（単位はメートル、真ん中が原点、下が自分）。
class CourtView extends StatelessWidget {
  const CourtView({super.key, required this.surface, this.scene, this.shot, this.won = false});
  final Surface surface;
  final Scene? scene;

  /// 選んだあとの打ち方。入ると球が飛ぶ。
  final Shot? shot;
  final bool won;

  @override
  Widget build(BuildContext context) => Semantics(
        label: scene == null ? '${surface.label}' : '${surface.label}。${scene!.text}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            key: ValueKey((scene, shot)),
            tween: Tween(begin: 0, end: shot == null ? 0 : 1),
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 650),
            curve: Curves.easeOut,
            builder: (_, t, _) => CustomPaint(painter: _CourtPainter(surface, scene, shot, won, t), size: Size.infinite),
          ),
        ),
      );
}

class _CourtPainter extends CustomPainter {
  _CourtPainter(this.surface, this.scene, this.shot, this.won, this.t);
  final Surface surface;
  final Scene? scene;
  final Shot? shot;
  final bool won;
  final double t;

  Offset get _target {
    final (fx, _) = scene!.foe;
    final away = fx > 0 ? -1.0 : 1.0;
    if (!won) return shot!.style == Style.power ? Offset(away * 3.4, -13.2) : Offset(away * 1.5, -.1);
    return switch (shot!) {
      Shot.drop || Shot.fingertip => Offset(away * 2.6, -2.4),
      Shot.bigServe || Shot.spinServe || Shot.serveVolley => Offset(away * 3.4, -5.8),
      _ => Offset(away * 3.5, -11),
    };
  }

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

    final me = of(scene?.me ?? (0, 12.6)), foe = of(scene?.foe ?? (0, -12.6));
    if (scene != null && scene!.turn != Turn.serving) {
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

    player(foe, const Color(0xff14212e));
    player(me, const Color(0xffe8f3ff));
    if (shot != null) {
      final end = Offset.lerp(me, at(_target.dx, _target.dy), t)!;
      canvas.drawLine(me, end, Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5);
      canvas.drawCircle(end, 6, Paint()..color = ballColor);
      if (t == 1 && !won) {
        final x = Paint()
          ..color = Colors.white
          ..strokeWidth = 3;
        canvas.drawLine(end + const Offset(-10, -10), end + const Offset(10, 10), x);
        canvas.drawLine(end + const Offset(10, -10), end + const Offset(-10, 10), x);
      }
    }
  }

  @override
  bool shouldRepaint(_CourtPainter o) => o.t != t || o.scene != scene || o.shot != shot || o.surface != surface || o.won != won;
}
