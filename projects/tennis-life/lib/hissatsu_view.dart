import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cast.dart';
import 'game/data.dart';
import 'game/tour.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 必殺技の大きな絵。斜めの帯に人、うしろに技ごとの力、前に名前。2秒弱で終わり、押すと飛ばせる。
class Hissatsu extends StatefulWidget {
  const Hissatsu(this.shot, this.stage, {super.key, this.foe, this.spark = false, this.brief = false, required this.done});
  final Shot shot;

  /// 0〜2。上がるほど、力の数と光が増える。
  final int stage;

  /// 相手が出すときの、その相手。
  final Opponent? foe;
  final VoidCallback done;

  /// 特訓を終えて、[stage] の技を覚えたか、前の段から進化したところか。
  final bool spark;

  /// 試合の中では、名前だけを素早く見せて、すぐ球へ戻る。
  final bool brief;

  @override
  State<Hissatsu> createState() => _HissatsuState();
}

/// 技ごとの振動。名前が出てからの時刻（ミリ秒）と、重さ（0 軽い〜2 重い）。
List<(int, int)> _beat(Shot s) => switch (s) {
      Shot.untouchable => const [(0, 2), (90, 0), (170, 0)],
      Shot.stepIn => const [(0, 1), (160, 0), (360, 0)],
      Shot.backFlash => const [(0, 2), (120, 2)],
      Shot.impossibleGet => const [(0, 0), (70, 0), (140, 1), (210, 1), (300, 2)],
      Shot.runningWinner => const [(0, 2), (80, 1), (160, 1), (260, 2)],
      Shot.twentyBalls => const [(0, 1), (260, 1), (520, 2)],
      Shot.fingertip => const [(0, 0), (220, 0)],
      _ => const [(0, 1), (480, 1)],
    };

/// 技ごとの力の色（明るい・濃い）と、主人公の絵。
(Color, Color, String) _lookOf(Shot s) => switch (s) {
      Shot.untouchable => (const Color(0xfffff0b0), const Color(0xff26206e), 'smash'),
      Shot.stepIn => (const Color(0xffa8f0ff), const Color(0xff0a5a86), 'impact'),
      Shot.backFlash => (const Color(0xffe6dcff), const Color(0xff3b1f78), 'back'),
      Shot.impossibleGet => (const Color(0xffc8ffd9), const Color(0xff0c6b4f), 'run'),
      Shot.runningWinner => (const Color(0xffffc46b), const Color(0xffa3170b), 'impact'),
      Shot.twentyBalls => (const Color(0xff9fd4ff), const Color(0xff0b3f9c), 'run'),
      Shot.fingertip => (const Color(0xffffffff), const Color(0xff3f86b8), 'volley'),
      _ => (const Color(0xffdfe6ee), const Color(0xff0a0d14), 'eyes'),
    };

/// 技の色（明るい・濃い）。
(Color, Color) artColors(Shot s) => (_lookOf(s).$1, _lookOf(s).$2);

class _HissatsuState extends State<Hissatsu> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: Duration(milliseconds: widget.brief ? 1050 + widget.stage * 120 : 1700 + widget.stage * 250 + (widget.spark ? 700 : 0)))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.done();
    })
    ..forward();

  final _taps = <Timer>[];

  @override
  void initState() {
    super.initState();
    Stage.instance.art(widget.shot.name, widget.stage);
    final slam = (_time.duration!.inMilliseconds * .24).round();
    for (final (at, weight) in [if (widget.spark) (-220, 0), ..._beat(widget.shot), if (widget.stage == 2) (700, 2)]) {
      _taps.add(Timer(Duration(milliseconds: slam + at), const [HapticFeedback.lightImpact, HapticFeedback.mediumImpact, HapticFeedback.heavyImpact][weight]));
    }
  }

  @override
  void dispose() {
    for (final t in _taps) {
      t.cancel();
    }
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (light, dark, picture) = _lookOf(widget.shot);
    final name = '${widget.shot.arts[widget.stage]}', foe = widget.foe;
    final still = MediaQuery.disableAnimationsOf(context), way = foe == null ? 1.0 : -1.0;
    return Semantics(
      button: true,
      label: '$name. ${tr('結果へ', 'Skip to the result')}',
      excludeSemantics: true,
      onTap: widget.done,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.done,
        child: AnimatedBuilder(
          animation: _time,
          child: CustomPaint(
            foregroundPainter: _Edge(way, light),
            child: ClipPath(
            clipper: _Slant(way),
            child: foe == null
                ? art(picture, alignment: Alignment(0, picture == 'eyes' ? 0 : -.92))
                : foe.id == Roster.rivalId
                    ? art('noa', alignment: const Alignment(0, -.6))
                    : ColoredBox(color: dark, child: Image.asset(foeArtPath(foe.id, foe.player.style.name), fit: BoxFit.cover, alignment: Alignment.topCenter, excludeFromSemantics: true)),
            ),
          ),
          builder: (context, picture) {
            final t = still ? .6 : _time.value;
            double ease(double from, double to, [Curve c = Curves.easeOutCubic]) => c.transform(((t - from) / (to - from)).clamp(0, 1));
            final enter = ease(0, .16), slam = ease(.2, .34, Curves.easeOutBack);
            return LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              return Stack(fit: StackFit.expand, children: [
                CustomPaint(painter: _Power(widget.shot, widget.stage, t, light, dark, back: true)),
                Positioned(
                  left: 0,
                  right: 0,
                  top: h * .2,
                  height: h * .44,
                  child: Transform.translate(offset: Offset((1 - enter) * -w * way + t * 12 * way, 0), child: picture),
                ),
                IgnorePointer(child: CustomPaint(size: box.biggest, painter: _Power(widget.shot, widget.stage, t, light, dark, back: false))),
                Positioned(
                  left: 18,
                  right: 18,
                  top: h * .62,
                  child: Opacity(
                    opacity: slam.clamp(0, 1),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.skewX(-.14)..scaleByDouble(2.2 - slam * 1.2, 2.2 - slam * 1.2, 1, 1),
                      child: Column(children: [
                        if (widget.spark) ...[
                          Text(widget.stage == 0 ? tr('会得した！', 'Learned!') : tr('進化した！', 'Evolved!'), style: bold(26, Colors.white).copyWith(shadows: [Shadow(color: light, blurRadius: 18)])),
                          FittedBox(fit: BoxFit.scaleDown, child: Text(widget.stage == 0 ? tr('特訓の末に、新しい必殺技', 'A new special, earned in training') : tr('「${widget.shot.arts[widget.stage - 1]}」が、変わる', '${widget.shot.arts[widget.stage - 1]} becomes'), style: bold(18, Colors.white).copyWith(shadows: [for (var i = 0; i < 3; i++) Shadow(color: dark, blurRadius: 6)]))),
                        ] else
                          Text(foe == null ? tr('必殺技', 'SPECIAL') : tr('${foe.player.name}の必殺技', '${foe.player.name}: SPECIAL'), textAlign: TextAlign.center, style: bold(17, light)),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Stack(children: [
                            Text(name, style: bold(60).copyWith(height: 1.2, foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 10..strokeJoin = StrokeJoin.round..color = dark)),
                            Text(name, style: bold(60, Colors.white).copyWith(height: 1.2, shadows: [Shadow(color: light, blurRadius: 24)])),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
                // 名前が出た瞬間の光
                if (!still && t > .2 && t < .32) IgnorePointer(child: ColoredBox(color: light.withValues(alpha: .7 * (1 - (t - .2) / .12)))),
              ]);
            });
          },
        ),
      ),
    );
  }
}

/// 斜めの帯の四隅。左上から時計回り。
List<Offset> _corners(Size s, double way) {
  final l = way > 0 ? s.height * .16 : 0.0, r = s.height * .16 - l;
  return [Offset(0, l), Offset(s.width, r), Offset(s.width, s.height - l), Offset(0, s.height - r)];
}

/// 帯の上と下のふち。
class _Edge extends CustomPainter {
  const _Edge(this.way, this.color);
  final double way;
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final k = _corners(s, way), p = Paint()
      ..color = color
      ..strokeWidth = 5;
    c.drawLine(k[0], k[1], p);
    c.drawLine(k[3], k[2], p);
  }

  @override
  bool shouldRepaint(_Edge old) => old.way != way || old.color != color;
}

class _Slant extends CustomClipper<Path> {
  const _Slant(this.way);
  final double way;
  @override
  Path getClip(Size s) => Path()..addPolygon(_corners(s, way), true);

  @override
  bool shouldReclip(_Slant old) => old.way != way;
}

/// 技の力。[back] はうしろの空と集中線、そうでなければ人の前を飛ぶもの。
class _Power extends CustomPainter {
  _Power(this.shot, this.stage, this.t, this.light, this.dark, {required this.back});
  final Shot shot;
  final int stage;
  final double t;
  final Color light, dark;
  final bool back;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, mid = Offset(w * .5, h * .42), r = Random(shot.index * 7 + (back ? 1 : 2)), p = Paint();
    if (back) {
      c.drawRect(Offset.zero & s, p..shader = RadialGradient(center: const Alignment(0, -.16), radius: .9, colors: [Color.lerp(dark, light, .45)!, dark, Color.lerp(dark, Colors.black, .6)!], stops: const [0, .5, 1]).createShader(Offset.zero & s));
      p.shader = null;
      // 集中線
      for (var i = 0; i < 40 + stage * 14; i++) {
        final a = r.nextDouble() * pi * 2 + t * .25, wide = .008 + r.nextDouble() * .022, from = h * (.2 + r.nextDouble() * .16);
        Offset at(double angle, double d) => mid + Offset(cos(angle), sin(angle)) * d;
        c.drawPath(Path()..addPolygon([at(a, from), at(a - wide, h), at(a + wide, h)], true), p..color = light.withValues(alpha: .1 + r.nextDouble() * .22));
      }
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final n = (back ? 1 : .6) * (1 + stage * .6);
    int many(int x) => (x * n).round();
    double loop(double speed) => (r.nextDouble() + t * speed) % 1;
    switch (shot) {
      case Shot.runningWinner:
        // 下から巻き上がる炎
        for (var i = 0; i < many(70); i++) {
          final x = r.nextDouble() * w, k = loop(1.1 + r.nextDouble()), y = h * (1.05 - k * .95), z = w * (.05 + r.nextDouble() * .1) * (1 - k * .7);
          final sway = sin(k * 9 + i) * w * .03;
          c.drawPath(
              Path()
                ..moveTo(x + sway * 2, y - z * 3.6)
                ..cubicTo(x + sway * 1.4, y - z * 1.8, x + z * 1.5, y - z * 1.2, x + z, y)
                ..cubicTo(x + z * .8, y + z, x - z * .8, y + z, x - z, y)
                ..cubicTo(x - z * 1.3, y - z * 1.1, x - z * .2 + sway, y - z * 1.6, x + sway * 2, y - z * 3.6),
              p
                ..blendMode = BlendMode.plus
                ..maskFilter = MaskFilter.blur(BlurStyle.normal, z * .16)
                ..color = Color.lerp(const Color(0xffffb02e), const Color(0xffff2a00), (k * 1.6).clamp(0, 1))!.withValues(alpha: (1 - k) * .55));
        }
      case Shot.untouchable:
        // 斜めに降る星
        for (var i = 0; i < many(26); i++) {
          final k = loop(.9 + r.nextDouble() * 1.2), x = w * (r.nextDouble() * 1.6 - .1) - k * w * .5, y = h * (k * 1.3 - .15), l = w * (.12 + r.nextDouble() * .3);
          final head = Offset(x, y), tail = head + Offset(l * .45, -l);
          c.drawLine(head, tail, line
            ..strokeWidth = 2 + r.nextDouble() * 3
            ..shader = LinearGradient(begin: Alignment.bottomLeft, end: Alignment.topRight, colors: [light, light.withValues(alpha: 0)]).createShader(Rect.fromPoints(head, tail)));
          line.shader = null;
          _star(c, head, 5 + r.nextDouble() * 9, p..color = light);
        }
      case Shot.stepIn:
        // 広がる水の輪と、はねる粒
        for (var i = 0; i < many(8); i++) {
          final k = (i / many(8) + t * 1.2) % 1;
          c.drawOval(Rect.fromCenter(center: Offset(w * .5, h * .6), width: w * 2.2 * k, height: h * .5 * k), line..strokeWidth = 5 * (1 - k) + 1..color = light.withValues(alpha: (1 - k) * .9));
        }
        for (var i = 0; i < many(26); i++) {
          final k = loop(1.3), a = r.nextDouble() * pi;
          c.drawCircle(Offset(w * .5 + cos(a) * w * .7 * k, h * .6 - sin(a) * h * .5 * k + k * k * h * .3), 2 + r.nextDouble() * 6, p..color = light.withValues(alpha: (1 - k) * .9));
        }
      case Shot.backFlash:
        // 横切る三日月
        for (var i = 0; i < many(7); i++) {
          final k = ((t * 1.5 + i * .17) % 1), z = w * (.3 + r.nextDouble() * .4), at = Offset(w * (r.nextDouble() * .3 - .3 + k * 1.6), h * (.15 + r.nextDouble() * .65));
          c.save();
          c.translate(at.dx, at.dy);
          c.rotate(-.5 + r.nextDouble());
          c.drawPath(Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: z / 2)), Path()..addOval(Rect.fromCircle(center: Offset(-z * .14, 0), radius: z * .5))),
              p..color = light.withValues(alpha: sin(k * pi) * .95));
          c.restore();
        }
      case Shot.impossibleGet:
        // 巻く風
        for (var i = 0; i < many(16); i++) {
          final k = loop(1.4), y = h * (.95 - r.nextDouble() * .9), z = w * (.3 + r.nextDouble() * .5);
          c.drawArc(Rect.fromCenter(center: Offset(w * .5, y), width: z * 2, height: z * .5), k * pi * 2, 1.2 + r.nextDouble() * 1.6, false, line..strokeWidth = 2 + r.nextDouble() * 6..color = light.withValues(alpha: .25 + r.nextDouble() * .5));
        }
      case Shot.twentyBalls:
        // 重なる大波
        final rows = many(5);
        for (var i = 0; i < rows; i++) {
          final base = h * ((back ? .55 : .82) + i * .07 - sin((t * 1.3).clamp(0, 1) * pi / 2) * .06 * (stage + 1)), big = h * (.03 + stage * .012);
          final wave = Path()..moveTo(0, h);
          for (var x = 0.0; x <= w + 8; x += 8) {
            wave.lineTo(x, base + sin(x / w * pi * 2.6 + t * 9 + i * 1.3) * big);
          }
          c.drawPath(wave..lineTo(w, h), p..color = Color.lerp(dark, light, .25 + i * .1)!.withValues(alpha: .5));
          c.drawPath(wave, line..strokeWidth = 3..color = Colors.white.withValues(alpha: .5));
        }
      case Shot.fingertip:
        // 舞う雪の羽根
        for (var i = 0; i < many(34); i++) {
          final k = loop(.35 + r.nextDouble() * .3), z = 7 + r.nextDouble() * 20, x = w * r.nextDouble() + sin(k * 8 + i) * 26;
          c.save();
          c.translate(x, h * (k * 1.1 - .05));
          c.rotate(sin(k * 6 + i) * 1.1);
          c.drawPath(
              Path()
                ..moveTo(0, -z)
                ..quadraticBezierTo(z * .55, 0, 0, z)
                ..quadraticBezierTo(-z * .55, 0, 0, -z),
              p..color = light.withValues(alpha: .35 + r.nextDouble() * .6));
          c.restore();
        }
      default:
        // 音が消える輪と、止まった光の粒
        for (var i = 0; i < 3 + stage * 2; i++) {
          final k = (t * .9 + i / (3 + stage * 2)) % 1;
          c.drawCircle(mid, h * .7 * k, line..strokeWidth = 2..color = light.withValues(alpha: (1 - k) * .7));
        }
        for (var i = 0; i < many(60); i++) {
          c.drawCircle(Offset(w * r.nextDouble(), h * r.nextDouble()), 1 + r.nextDouble() * 2.6, p..color = light.withValues(alpha: .3 + r.nextDouble() * .6));
        }
    }
  }

  void _star(Canvas c, Offset at, double z, Paint p) => c.drawPath(
      Path()
        ..addPolygon([
          for (var i = 0; i < 8; i++) at + Offset(cos(i * pi / 4), sin(i * pi / 4)) * (i.isEven ? z : z * .28),
        ], true),
      p);

  @override
  bool shouldRepaint(_Power old) => old.t != t;
}
