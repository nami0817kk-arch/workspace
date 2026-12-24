import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'game/scenes.dart';
import 'text.dart';
import 'theme.dart';

/// 体の動き。それぞれ8コマの絵が、男女に1枚ずつある。[kid] は子どものころ。
enum Move { swing, chip, bunker, putt, kid }

/// 打つ1回分の中身。
class Stroke {
  const Stroke(this.move, {required this.female, required this.art, required this.ok, this.close = false, this.tee = false, this.low = false, this.hazard});

  factory Stroke.of(Hero hero, Event event, Scene s, Option o, bool ok) => Stroke(
        event.mini
            ? Move.kid
            : s.phase == Phase.putt || o.ability == Ability.longPutt
                ? Move.putt
                : o.ability == Ability.bunker
                    ? Move.bunker
                    : s.phase == Phase.around || o.ability == Ability.wedge
                        ? Move.chip
                        : Move.swing,
        female: hero.female,
        art: const {'sea', 'links'}.contains(event.art) ? event.art : 'woods',
        ok: ok,
        close: o.good < 0,
        tee: s.phase == Phase.tee,
        low: o.shot == Shot.low || o.shot == Shot.roll,
        hazard: ok ? null : s.groundAt(o.miss),
      );

  final Move move;
  final bool female, ok, close, tee, low;
  final String art;
  final Ground? hazard;
  String get sheet => '${move.name}_${female ? 'f' : 'm'}';
  bool get putt => move == Move.putt;
}

/// 打つ場面。構え → スイング → 球の軌跡 → 落ちて転がる。画面を押すと最後まで飛ぶ。
class SwingView extends StatefulWidget {
  const SwingView(this.stroke, {super.key, required this.onDone, this.big = false});
  final Stroke stroke;

  /// 優勝のかかった一打。ゆっくり見せる。
  final bool big;
  final VoidCallback onDone;

  static final Map<String, ui.Image> images = {};

  /// 打つ前に読んでおく。構えたときに人がいないと、球だけが飛ぶ。
  static void warm(Iterable<Stroke> strokes) {
    for (final name in {for (final s in strokes) ...[s.art, s.sheet]}) {
      load(name);
    }
  }

  /// 絵を読む。大きいので、使うものだけを読み、増えすぎたら古いものから手放す。
  static Future<void> load(String name) async {
    if (images.containsKey(name)) return;
    try {
      final data = await rootBundle.load(artPath(name));
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      images[name] = (await codec.getNextFrame()).image;
      if (images.length > 8) images.remove(images.keys.first);
    } catch (e) {
      // 絵が無くても、球は飛ぶ
      debugPrint('swing art: $e');
    }
  }

  @override
  State<SwingView> createState() => SwingViewState();
}

class SwingViewState extends State<SwingView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: (_Times(widget.stroke).end * (widget.big ? 1.35 : 1)).round()));
  bool _hit = false;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(() {
        if (!_hit && _c.value * _Times(widget.stroke).end >= _Times(widget.stroke).impact) {
          _hit = true;
          HapticFeedback.mediumImpact();
        }
      })
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      });
    Future.wait([SwingView.load(widget.stroke.art), SwingView.load(widget.stroke.sheet)]).then((_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      MediaQuery.disableAnimationsOf(context) ? skip() : _c.forward();
    });
  }

  /// 終わりまで飛ばす。
  void skip() {
    if (_c.isCompleted) return;
    _hit = true;
    _c
      ..stop()
      ..value = 1;
    // 値を直に入れても、終わりの知らせは1度だけ届く
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: skip,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) {
              final times = _Times(widget.stroke), at = _c.value * times.end;
              return Stack(fit: StackFit.expand, children: [
                CustomPaint(painter: _SwingPainter(widget.stroke, times, at, widget.big, SwingView.images.length)),
                if (_c.value < 1)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Text(times.caption(widget.stroke, at),
                        textAlign: TextAlign.center, style: title(widget.big ? 22 : 18, Colors.white).copyWith(shadows: const [Shadow(blurRadius: 8, color: Colors.black87), Shadow(blurRadius: 2, color: Colors.black54)])),
                  ),
              ]);
            },
          ),
        ),
      );
}

/// 時間割（ミリ秒）。
class _Times {
  _Times(Stroke s)
      : frames = s.putt ? const [(0, 900), (1, 240), (2, 260), (3, 90), (4, 260), (5, 250)] : const [(0, 1000), (1, 170), (2, 150), (3, 330), (2, 55), (4, 55), (5, 60), (6, 130), (7, 0)],
        fly = s.putt ? 0 : s.move == Move.swing || s.move == Move.kid ? 1900 : 1100,
        react = s.putt ? 900 : 0 {
    var t = 0;
    for (final (i, ms) in frames) {
      if (i == (s.putt ? 3 : 5)) impact = t;
      t += ms;
    }
    // パットは振り終わるまで見せてから、球を追う
    flyEnd = s.putt ? t : impact + 60 + fly + 200;
    rollEnd = flyEnd + 1900;
    end = rollEnd + react;
  }
  final List<(int, int)> frames;
  final int fly, react;
  late final int impact, flyEnd, rollEnd, end;

  int frame(double at) {
    var t = 0;
    for (final (i, ms) in frames) {
      t += ms;
      if (at < t) return i;
    }
    return frames.last.$1;
  }

  String caption(Stroke s, double at) => at < impact
      ? swingCaptions[0]
      : at < flyEnd
          ? (s.putt ? '' : swingCaptions[s.low ? 2 : 1])
          : at < rollEnd
              ? swingCaptions[s.putt ? 4 : 3]
              : '';
}

/// 1200×673 の絵の座標で描き、縦の長さに合わせて切り取る。
class _SwingPainter extends CustomPainter {
  _SwingPainter(this.s, this.times, this.at, this.big, this.loaded);
  final Stroke s;
  final _Times times;
  final double at;
  final bool big;

  /// 絵が読み終わったら描き直す。
  final int loaded;

  static const _w = 1200.0, _h = 673.0, _cellW = 347.0, _cellH = 391.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (at < times.flyEnd) {
      // 構えのあいだ少し寄り、球が上がると引く
      final near = Curves.easeInOut.transform((at / times.impact).clamp(0, 1)) * (1 - ((at - times.impact) / 600).clamp(0, 1));
      _camera(canvas, size, 520, zoom: 1 + near * (big ? .5 : .35), low: true);
      _person(canvas);
    } else if (at < times.rollEnd || !s.putt) {
      _camera(canvas, size, s.tee ? 620 : 780);
      _landing(canvas, ((at - times.flyEnd) / (times.rollEnd - times.flyEnd)).clamp(0, 1).toDouble());
    } else {
      _camera(canvas, size, 520, zoom: 1.35, low: true);
      _person(canvas, react: true);
    }
    canvas.restore();
  }

  void _camera(Canvas canvas, Size size, double x, {double zoom = 1, bool low = false}) {
    final k = max(size.width / _w, size.height / _h) * zoom, half = size.width / 2 / k;
    final cx = x.clamp(half, max(half, _w - half)).toDouble(), top = low ? _h - size.height / k : (_h - size.height / k) / 2;
    canvas
      ..save()
      ..scale(k)
      ..translate(half - cx, -top);
    final art = SwingView.images[s.art];
    if (art == null) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), Paint()..color = const Color(0xff9cbf7d));
    } else {
      canvas.drawImageRect(art, Rect.fromLTWH(0, 0, art.width * 1.0, art.height * 1.0), const Rect.fromLTWH(0, 0, _w, _h), Paint()..filterQuality = FilterQuality.medium);
    }
  }

  /// 絵の中のクラブの先に合わせた、球の場所。
  Offset get _ball => switch (s.move) { Move.putt => const Offset(556, 598), Move.bunker => const Offset(520, 606), _ => const Offset(592, 590) };

  void _person(Canvas canvas, {bool react = false}) {
    if (!s.putt) _flag(canvas, const Offset(660, 452), 42);
    canvas.save();
    if (s.move == Move.kid) {
      // 子どもは、球の場所を支点に小さく描く
      canvas
        ..translate(_ball.dx * .2, _ball.dy * .2)
        ..scale(.8);
    }
    canvas.drawOval(Rect.fromCenter(center: const Offset(462, 612), width: 124, height: 18), Paint()..color = const Color(0x551c3a1c));
    final frame = react ? (s.ok ? 6 : 7) : times.frame(at), since = at - times.impact;
    // 振り抜くクラブの残像
    if (s.move != Move.chip && !s.putt && since > -110 && since < 70) {
      canvas.drawPath(
          Path()
            ..moveTo(560, 318)
            ..cubicTo(660, 400, 655, 545, 592, 590),
          _line(16, const Color(0x4dffffff)));
    }
    final sheet = SwingView.images[s.sheet];
    if (sheet != null) {
      final k = sheet.height / _cellH;
      canvas.drawImageRect(sheet, Rect.fromLTWH(frame * _cellW * k, 0, _cellW * k, _cellH * k), const Rect.fromLTWH(330, 285, 312, 352), Paint()..filterQuality = FilterQuality.medium);
    }
    canvas.restore();
    if (react) return;
    if (since < 0) {
      canvas.drawCircle(_ball, 6, Paint()..color = Colors.white);
    } else if (s.putt) {
      final e = Curves.easeOut.transform((since / 700).clamp(0, 1));
      canvas.drawCircle(Offset.lerp(_ball, const Offset(640, 500), e)!, 6 - 2 * e, Paint()..color = Colors.white);
    } else {
      // 中継のように、軌跡だけを残して飛んでいく
      final miss = s.ok ? 0.0 : (s.hazard == Ground.water ? -110.0 : 120.0), end = Offset(650 + miss, 462);
      final path = Path()
        ..moveTo(_ball.dx, _ball.dy)
        ..quadraticBezierTo((_ball.dx + end.dx) / 2 - 20, s.low ? 180 : -260, end.dx, end.dy);
      final m = path.computeMetrics().first, k = ((since - 60) / times.fly).clamp(0, 1).toDouble(), e = 1 - pow(1 - k, 1.7).toDouble();
      canvas
        ..drawPath(m.extractPath(0, m.length * e), _line(5, const Color(0xfffff4a8)))
        ..drawCircle(m.getTangentForOffset(m.length * e)!.position, 6 - 3 * e, Paint()..color = Colors.white);
    }
  }

  static Paint _line(double w, Color c) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w
    ..color = c;

  void _flag(Canvas canvas, Offset p, double h, {double? w, double? f}) {
    final x = f ?? h * .5;
    canvas
      ..drawLine(p, p - Offset(0, h), _line(w ?? h / 14, Colors.white))
      ..drawPath(
          Path()
            ..moveTo(p.dx, p.dy - h)
            ..relativeLineTo(x, x * .32)
            ..relativeLineTo(-x, x * .36)
            ..close(),
          Paint()..color = const Color(0xffd8321f));
  }

  void _landing(Canvas canvas, double k) {
    const pin = Offset(846, 503);
    final Offset end;
    if (s.putt) {
      end = s.ok && s.close ? pin : s.ok ? const Offset(790, 512) : const Offset(905, 496);
    } else if (s.tee) {
      end = s.ok ? const Offset(640, 505) : const Offset(500, 535);
    } else {
      end = !s.ok ? const Offset(690, 545) : s.close ? const Offset(822, 505) : const Offset(742, 512);
    }
    if (s.hazard case final g? when !s.putt) {
      final (color, rim) = switch (g) {
        Ground.water => (const Color(0xff6fb0d4), const Color(0xff2f6f9b)),
        Ground.sand => (const Color(0xfff0e0b4), const Color(0xffa98d55)),
        _ => (const Color(0xff3f6a35), const Color(0xff2b4a25)),
      };
      final r = Rect.fromCenter(center: end + const Offset(0, 6), width: 210, height: 62);
      canvas
        ..drawOval(r, Paint()..color = color.withValues(alpha: .92))
        ..drawOval(r, _line(3, rim.withValues(alpha: .6)));
    }
    if (!s.tee) {
      canvas.drawOval(Rect.fromCenter(center: pin, width: 30, height: 8), Paint()..color = const Color(0xff1c2a1c));
      _flag(canvas, pin, 330, w: 5, f: 72);
    }
    final Offset ball;
    if (s.putt) {
      final e = 1 - pow(1 - k, 2.2).toDouble(), start = const Offset(610, 590);
      ball = Offset.lerp(start, end, e)! + Offset(0, sin(e * pi) * 14);
    } else {
      final e = 1 - pow(1 - k, 2.4).toDouble(), b = min(k * 2.2, 1.0);
      ball = Offset((end.dx - 136) + 136 * e, end.dy - (cos(b * pi * 1.5)).abs() * (1 - b) * 230);
    }
    final sunk = k > .97 && (s.putt && s.ok && s.close), wet = s.hazard == Ground.water && !s.putt && k > .3;
    if (wet) {
      for (final r in const [20.0, 38.0]) {
        canvas.drawOval(Rect.fromCenter(center: end + const Offset(0, 4), width: r * 2 * (.6 + k * .6), height: r * .6), _line(2, Colors.white.withValues(alpha: 1 - k * .5)));
      }
    }
    if (sunk || wet) return;
    canvas
      ..drawOval(Rect.fromCenter(center: Offset(ball.dx + 3, end.dy + 6), width: 16, height: 6), Paint()..color = const Color(0x55000000))
      ..drawCircle(ball, 7, Paint()..color = Colors.white)
      ..drawCircle(ball, 7, _line(1, const Color(0xff999999)));
  }

  @override
  bool shouldRepaint(_SwingPainter o) => o.at != at || o.s != s || o.loaded != loaded;
}
