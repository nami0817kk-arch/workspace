import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'game/scenes.dart';
import 'text.dart';

const _ink = Color(0xff17302b);

/// コースの図を塗る水彩の素材。起動のときに読む。読めなければ、ただの色で塗る。
abstract final class CourseArt {
  static final Map<String, ui.Image> images = {};

  static Future<void> load() async {
    for (final n in const ['tex_rough', 'tex_fairway', 'tex_water', 'tex_sand', 'trees']) {
      final data = await rootBundle.load('assets/art/$n.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      images[n] = (await codec.getNextFrame()).image;
    }
  }
}

/// 上から見たコースの図。薄い色を少しずつずらして重ね、水彩のにじみを出す。
class CourseView extends StatelessWidget {
  const CourseView({super.key, required this.scene, this.picked, this.aimed, this.succeeded = false, this.shape = Shape.draw});
  final Scene scene;

  /// 選んだあとの番号。入ると球が飛ぶ。
  final int? picked;
  final bool succeeded;

  /// 選びかけの番号。その球の道と、外したときの落ち場所を見せる。
  final int? aimed;

  /// 球の曲がる向き。
  final Shape shape;

  @override
  Widget build(BuildContext context) => Semantics(
        label: scene.text,
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: CustomPaint(painter: _GroundPainter(scene))),
            TweenAnimationBuilder<double>(
              key: ValueKey((scene, picked)),
              tween: Tween(begin: 0, end: picked == null ? 0 : 1),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 1100),
              curve: Curves.easeInOut,
              builder: (_, t, _) => CustomPaint(painter: _ShotPainter(scene, picked, aimed, succeeded, shape, t)),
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

  /// 絵の素材が読めないときの色。
  static const _colors = {
    Ground.green: Color(0xffc4e08f),
    Ground.water: Color(0xff6fb0d4),
    Ground.sand: Color(0xfff3e6c2),
    Ground.trees: Color(0xff2f6b45),
    Ground.rough: Color(0xff557f3c),
  };

  /// 水彩の素材で塗る。[zoom] は模様の大きさ。
  Paint _fill(String texture, Color fallback, double k, {double zoom = 1}) {
    final image = CourseArt.images[texture];
    if (image == null) return Paint()..color = fallback;
    final s = k * 70 * zoom / image.width;
    return Paint()
      ..shader = ImageShader(image, TileMode.mirror, TileMode.mirror, Matrix4.diagonal3Values(s, s, 1).storage, filterQuality: FilterQuality.medium);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final f = _Fit(size), k = f.k, rng = Random(scene.id.length * 97 + scene.pin.$1.round());
    canvas.drawRect(Offset.zero & size, _fill('tex_rough', const Color(0xff7ea765), k, zoom: 1.5));

    if (scene.fairway.isNotEmpty) {
      final pts = scene.fairway.map(f.at).toList();
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = i == pts.length - 2 ? pts.last : Offset.lerp(pts[i], pts[i + 1], .5)!;
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      if (pts.length == 2) path.lineTo(pts.last.dx, pts.last.dy);
      Paint road(double w, Paint p) => p
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w * k;
      canvas.drawPath(path, road(30, Paint()..color = const Color(0xffa9cc74).withValues(alpha: .55))..maskFilter = MaskFilter.blur(BlurStyle.normal, k * 1.2));
      canvas.drawPath(path, road(25.6, Paint()..color = const Color(0xff5d8a43).withValues(alpha: .4)));
      canvas.drawPath(path, road(24.4, _fill('tex_fairway', const Color(0xffb7d983), k)));
    }

    for (final p in scene.patches) {
      final c = f.at((p.x, p.y)), rx = p.rx * k, ry = p.ry * k;
      switch (p.ground) {
        case Ground.trees:
          _trees(canvas, rng, c, rx, ry, k);
        case Ground.rough:
          final shape = _blob(rng, c, rx, ry);
          canvas.drawPath(shape, Paint()
            ..color = const Color(0xff2f5226).withValues(alpha: .5)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, k * 1.6));
          _tufts(canvas, rng, c, rx, ry, k);
        case Ground.green:
          canvas.drawPath(_blob(rng, c, rx * 1.12, ry * 1.12), Paint()..color = const Color(0xff9dc46a).withValues(alpha: .8));
          final shape = _blob(rng, c, rx, ry);
          canvas.drawPath(shape, _fill('tex_fairway', _colors[Ground.green]!, k, zoom: .55));
          canvas.drawPath(shape, Paint()..color = const Color(0xffe3f2b4).withValues(alpha: .45));
          _rim(canvas, shape, const Color(0xff6c9a48), k, .5);
        case Ground.water:
          final shape = _blob(rng, c, rx, ry);
          canvas.drawPath(shape, Paint()
            ..color = const Color(0xffd9e6b0)
            ..style = PaintingStyle.stroke
            ..strokeWidth = k * 2.6);
          canvas.drawPath(shape, _fill('tex_water', _colors[Ground.water]!, k, zoom: 1.1));
          _rim(canvas, shape, const Color(0xff2f6f9b), k, .7);
        case Ground.sand:
          final shape = _blob(rng, c, rx, ry);
          canvas.drawPath(shape.shift(Offset(0, -k * .9)), Paint()..color = const Color(0xff7d7a45).withValues(alpha: .55));
          canvas.drawPath(shape, _fill('tex_sand', _colors[Ground.sand]!, k));
          _rim(canvas, shape, const Color(0xffa98d55), k, .5);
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

  /// ふちに絵の具がたまった線。
  void _rim(Canvas canvas, Path shape, Color color, double k, double width) => canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = k * width
        ..color = color.withValues(alpha: .6));

  /// 深い草の、筆の跡。
  void _tufts(Canvas canvas, Random rng, Offset c, double rx, double ry, double k) {
    for (var i = 0; i < rx * ry / (k * k) / 3; i++) {
      final a = rng.nextDouble() * 2 * pi, r = sqrt(rng.nextDouble());
      final o = c + Offset(cos(a) * r * rx, sin(a) * r * ry), h = k * (2.4 + rng.nextDouble() * 2);
      final paint = Paint()
        ..color = Color.lerp(const Color(0xff31551f), const Color(0xffa6bf62), rng.nextDouble())!.withValues(alpha: .8)
        ..strokeWidth = k * .45
        ..strokeCap = StrokeCap.round;
      for (final x in const [-.5, 0.0, .5]) {
        canvas.drawLine(o, o + Offset(x * h * .8, -h), paint);
      }
    }
  }

  void _trees(Canvas canvas, Random rng, Offset c, double rx, double ry, double k) {
    final image = CourseArt.images['trees'];
    final n = (rx * ry / (k * k) / 16).clamp(6, 44).round();
    final spots = [
      for (var i = 0; i < n; i++)
        () {
          final a = rng.nextDouble() * 2 * pi, r = sqrt(rng.nextDouble());
          return (c + Offset(cos(a) * r * rx, sin(a) * r * ry), k * (5.4 + rng.nextDouble() * 2.6), rng.nextInt(9), rng.nextDouble() * 6);
        }(),
    ]..sort((a, b) => a.$1.dy.compareTo(b.$1.dy));
    for (final (o, r, _, _) in spots) {
      canvas.drawCircle(o + Offset(r * .3, r * .38), r * .86, Paint()..color = const Color(0xff16301c).withValues(alpha: .28));
    }
    for (final (o, r, kind, turn) in spots) {
      if (image == null) {
        canvas.drawPath(_blob(rng, o, r * .8, r * .8), Paint()..color = _colors[Ground.trees]!.withValues(alpha: .85));
        continue;
      }
      final cell = image.height.toDouble();
      canvas
        ..save()
        ..translate(o.dx, o.dy)
        ..rotate(turn);
      canvas.drawImageRect(image, Rect.fromLTWH(kind * cell, 0, cell, cell), Rect.fromCircle(center: Offset.zero, radius: r), Paint()..filterQuality = FilterQuality.medium);
      canvas.restore();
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
  _ShotPainter(this.scene, this.picked, this.aimed, this.succeeded, this.shape, this.t);
  final Scene scene;
  final int? picked, aimed;
  final bool succeeded;
  final Shape shape;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final f = _Fit(size), ball = f.at(scene.ball), putt = scene.phase == Phase.putt;

    /// 打った球の通り道。パットは坂で曲がり、ほかは少しふくらむ。
    Path route(Offset end) {
      final d = end - ball, side = Offset(-d.dy, d.dx) * (putt ? -.16 : switch (shape) { Shape.fade => -.14, Shape.draw => .14, Shape.low => .02, Shape.high => .05, Shape.straight => 0.0 });
      final c = Offset.lerp(ball, end, .5)! + side;
      return Path()
        ..moveTo(ball.dx, ball.dy)
        ..quadraticBezierTo(c.dx, c.dy, end.dx, end.dy);
    }

    if (picked == null) {
      final targets = <Offset>[];
      for (final (i, o) in scene.options.indexed) {
        var p = f.at(o.to);
        // 同じ所を狙う手どうしは、番号が重ならないように横へずらす
        while (targets.any((q) => (q - p).distance < 24)) {
          p += const Offset(26, 0);
        }
        targets.add(p);
        for (final m in route(f.at(o.to)).computeMetrics()) {
          if (aimed == i) {
            canvas.drawPath(m.extractPath(0, m.length), Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.5
              ..strokeCap = StrokeCap.round
              ..color = Colors.white);
            continue;
          }
          for (var d = 0.0; d < m.length - 10; d += 9) {
            canvas.drawPath(m.extractPath(d, d + 5), Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = Colors.white.withValues(alpha: aimed == null ? .85 : .3));
          }
        }
      }
      for (final (i, p) in targets.indexed) {
        if (aimed != null && aimed != i) continue;
        canvas.drawCircle(p, 11, Paint()..color = Colors.white);
        canvas.drawCircle(p, 11, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = _ink);
        final text = TextPainter(
          text: TextSpan(text: '${i + 1}', style: const TextStyle(fontFamily: 'ShipporiMincho', fontSize: 14, height: 1, fontWeight: FontWeight.w800, color: _ink)),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, p - Offset(text.width / 2, text.height / 2));
        text.dispose();
      }
      if (aimed case final i?) _missMark(canvas, size, f.at(scene.options[i].miss));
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

  /// 外したときに落ちる所。
  void _missMark(Canvas canvas, Size size, Offset p) {
    const red = Color(0xffcf3f31);
    canvas.drawCircle(p, 13, Paint()..color = red.withValues(alpha: .25));
    canvas.drawCircle(p, 13, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = red);
    final text = TextPainter(
      text: const TextSpan(text: missHere, style: TextStyle(fontFamily: 'ShipporiMincho', fontSize: 13, height: 1.2, fontWeight: FontWeight.w800, color: Colors.white)),
      textDirection: TextDirection.ltr,
    )..layout();
    final at = Offset((p.dx - text.width / 2).clamp(8, size.width - text.width - 8), p.dy + 42 > size.height ? p.dy - 38 : p.dy + 20);
    canvas.drawRRect(RRect.fromRectAndRadius((at & text.size).inflate(4), const Radius.circular(6)), Paint()..color = red);
    text.paint(canvas, at);
    text.dispose();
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
  bool shouldRepaint(_ShotPainter o) => o.t != t || o.scene != scene || o.picked != picked || o.aimed != aimed || o.succeeded != succeeded || o.shape != shape;
}
