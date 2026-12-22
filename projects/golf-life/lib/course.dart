import 'dart:math';

import 'package:flutter/material.dart';

import 'game/scenes.dart';

const _ink = Color(0xff17302b);

/// 上から見たコースの図。薄い色を少しずつずらして重ね、水彩のにじみを出す。
class CourseView extends StatelessWidget {
  const CourseView({super.key, required this.scene, this.picked, this.succeeded = false});
  final Scene scene;

  /// 選んだあとの番号。入ると球が飛ぶ。
  final int? picked;
  final bool succeeded;

  @override
  Widget build(BuildContext context) => Semantics(
        label: scene.text,
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: CustomPaint(painter: _GroundPainter(scene))),
            TweenAnimationBuilder<double>(
              key: ValueKey((scene, picked)),
              tween: Tween(begin: 0, end: picked == null ? 0 : 1),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 1100),
              curve: Curves.easeInOut,
              builder: (_, t, _) => CustomPaint(painter: _ShotPainter(scene, picked, succeeded, t)),
            ),
          ]),
        ),
      );
}

/// 図の座標（横100・縦120）を、縦横の比を保って画面に合わせる。余りは草地のまま。
class _Fit {
  _Fit(Size s)
      : k = min(s.width / 100, s.height / 120),
        dx = s.width / 2,
        dy = s.height / 2;
  final double k, dx, dy;
  Offset at(Pt p) => Offset(dx + (p.$1 - 50) * k, dy + (p.$2 - 60) * k);
}

class _GroundPainter extends CustomPainter {
  _GroundPainter(this.scene);
  final Scene scene;

  static const _colors = {
    Ground.green: Color(0xffb9df94),
    Ground.water: Color(0xff5aa3cf),
    Ground.sand: Color(0xfff0dda4),
    Ground.trees: Color(0xff2f6b45),
    Ground.rough: Color(0xff5d8a43),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final f = _Fit(size), rng = Random(scene.id.length * 97 + scene.pin.$1.round());
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xff86b46d));
    for (var i = 0; i < 26; i++) {
      final c = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
      canvas.drawPath(
        _blob(rng, c, size.width * (.1 + rng.nextDouble() * .14), size.height * (.05 + rng.nextDouble() * .1)),
        Paint()..color = (i.isEven ? const Color(0xffa5cc83) : const Color(0xff6f9f5c)).withValues(alpha: .22),
      );
    }

    if (scene.fairway.isNotEmpty) {
      final pts = scene.fairway.map(f.at).toList();
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = i == pts.length - 2 ? pts.last : Offset.lerp(pts[i], pts[i + 1], .5)!;
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      if (pts.length == 2) path.lineTo(pts.last.dx, pts.last.dy);
      for (final (w, a) in const [(31.0, .3), (27.0, .4), (22.0, .55)]) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = w * f.k
            ..color = const Color(0xffaed785).withValues(alpha: a),
        );
      }
    }

    for (final p in scene.patches) {
      final c = f.at((p.x, p.y)), rx = p.rx * f.k, ry = p.ry * f.k, color = _colors[p.ground]!;
      if (p.ground == Ground.trees) {
        _trees(canvas, rng, c, rx, ry, f.k);
        continue;
      }
      for (final (grow, a) in const [(1.09, .3), (1.0, .55), (.88, .55)]) {
        canvas.drawPath(_blob(rng, c, rx * grow, ry * grow), Paint()..color = color.withValues(alpha: a));
      }
      if (p.ground == Ground.green || p.ground == Ground.rough) continue;
      // ふちに絵の具がたまった線
      canvas.drawPath(
        _blob(rng, c, rx, ry),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = f.k * .7
          ..color = Color.lerp(color, _ink, .35)!.withValues(alpha: .45),
      );
      if (p.ground == Ground.water) {
        for (var i = 0; i < 4; i++) {
          final o = c + Offset((rng.nextDouble() - .7) * rx, (rng.nextDouble() - .5) * ry * 1.2);
          canvas.drawLine(o, o + Offset(rx * .35, 0), Paint()
            ..strokeWidth = f.k * .8
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: .4));
        }
      }
    }

    if (scene.phase == Phase.putt) _slope(canvas, f);
    final pin = f.at(scene.pin), h = 12 * f.k;
    canvas.drawOval(Rect.fromCenter(center: pin, width: 4 * f.k, height: 2.6 * f.k), Paint()..color = _ink);
    canvas.drawLine(pin, pin - Offset(0, h), Paint()
      ..color = _ink
      ..strokeWidth = f.k * .7);
    canvas.drawPath(
      Path()
        ..moveTo(pin.dx, pin.dy - h)
        ..relativeLineTo(8 * f.k, 2.6 * f.k)
        ..relativeLineTo(-8 * f.k, 2.6 * f.k)
        ..close(),
      Paint()..color = const Color(0xffcf3f31),
    );
  }

  /// グリーンの坂。矢印は下っていく向き。
  void _slope(Canvas canvas, _Fit f) {
    final paint = Paint()
      ..color = const Color(0xff3f7d4a).withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = f.k * .8
      ..strokeCap = StrokeCap.round;
    for (var y = 24.0; y <= 100; y += 19) {
      for (var x = 20.0; x <= 82; x += 20) {
        final a = f.at((x, y)), b = f.at((x + 7, y - 3));
        canvas.drawLine(a, b, paint);
        canvas.drawLine(b, b + Offset(-2.6, -1.0) * f.k, paint);
        canvas.drawLine(b, b + Offset(-1.6, 2.6) * f.k, paint);
      }
    }
  }

  void _trees(Canvas canvas, Random rng, Offset c, double rx, double ry, double k) {
    final n = (rx * ry / (k * k) / 9).clamp(9, 60).round();
    for (var i = 0; i < n; i++) {
      final a = rng.nextDouble() * 2 * pi, r = sqrt(rng.nextDouble());
      final o = c + Offset(cos(a) * r * rx, sin(a) * r * ry), size = k * (3.2 + rng.nextDouble() * 2.2);
      canvas.drawPath(_blob(rng, o + Offset(k, k), size, size), Paint()..color = _ink.withValues(alpha: .18));
      final green = Color.lerp(_colors[Ground.trees], const Color(0xff7fae57), rng.nextDouble() * .6)!;
      canvas.drawPath(_blob(rng, o, size, size), Paint()..color = green.withValues(alpha: .8));
    }
  }

  /// ふちがゆらいだ、だ円。
  Path _blob(Random rng, Offset c, double rx, double ry) {
    const n = 12;
    final pts = [
      for (var i = 0; i < n; i++)
        c + Offset(cos(i / n * 2 * pi) * rx, sin(i / n * 2 * pi) * ry) * (.93 + rng.nextDouble() * .14),
    ];
    Offset mid(int i) => Offset.lerp(pts[i % n], pts[(i + 1) % n], .5)!;
    final path = Path()..moveTo(mid(0).dx, mid(0).dy);
    for (var i = 1; i <= n; i++) {
      path.quadraticBezierTo(pts[i % n].dx, pts[i % n].dy, mid(i).dx, mid(i).dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_GroundPainter o) => o.scene != scene;
}

class _ShotPainter extends CustomPainter {
  _ShotPainter(this.scene, this.picked, this.succeeded, this.t);
  final Scene scene;
  final int? picked;
  final bool succeeded;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final f = _Fit(size), ball = f.at(scene.ball), putt = scene.phase == Phase.putt;

    /// 打った球の通り道。パットは坂で曲がり、ほかは少しふくらむ。
    Path route(Offset end) {
      final d = end - ball, side = Offset(-d.dy, d.dx) * (putt ? -.16 : .1);
      final c = Offset.lerp(ball, end, .5)! + side;
      return Path()
        ..moveTo(ball.dx, ball.dy)
        ..quadraticBezierTo(c.dx, c.dy, end.dx, end.dy);
    }

    if (picked == null) {
      final targets = <Offset>[];
      for (final o in scene.options) {
        var p = f.at(o.to);
        // 同じ所を狙う手どうしは、番号が重ならないように横へずらす
        while (targets.any((q) => (q - p).distance < 24)) {
          p += const Offset(26, 0);
        }
        targets.add(p);
        for (final m in route(f.at(o.to)).computeMetrics()) {
          for (var d = 0.0; d < m.length - 10; d += 9) {
            canvas.drawPath(m.extractPath(d, d + 5), Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = Colors.white.withValues(alpha: .85));
          }
        }
      }
      for (final (i, p) in targets.indexed) {
        canvas.drawCircle(p, 11, Paint()..color = Colors.white);
        canvas.drawCircle(p, 11, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = _ink);
        final text = TextPainter(
          text: TextSpan(text: '${i + 1}', style: const TextStyle(fontSize: 14, height: 1, fontWeight: FontWeight.w700, color: _ink)),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, p - Offset(text.width / 2, text.height / 2));
        text.dispose();
      }
      _ball(canvas, ball, 6);
      return;
    }

    final o = scene.options[picked!], end = f.at(succeeded ? o.to : o.miss);
    final m = route(end).computeMetrics().first;
    canvas.drawPath(m.extractPath(0, m.length * t), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = Colors.white);
    // 高く上がるほど球が大きく見える。パットは転がる
    _ball(canvas, m.getTangentForOffset(m.length * t)!.position, 6 + (putt ? 0 : sin(pi * t) * 6));
    if (t == 1) {
      canvas.drawCircle(end, 14, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = succeeded ? Colors.white : const Color(0xffcf3f31));
    }
  }

  void _ball(Canvas canvas, Offset p, double r) {
    canvas.drawCircle(p + const Offset(1.5, 2), r, Paint()..color = _ink.withValues(alpha: .35));
    canvas.drawCircle(p, r, Paint()..color = Colors.white);
    canvas.drawCircle(p, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _ink);
  }

  @override
  bool shouldRepaint(_ShotPainter o) => o.t != t || o.scene != scene || o.picked != picked || o.succeeded != succeeded;
}
