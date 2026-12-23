import 'dart:math';

import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/rally.dart';
import 'ui.dart';

const ballColor = Color(0xffe6f04a);

/// 自分の後ろから見たコート。奥行きは本物の遠近で、選手だけ大きめに描く。
class CourtView extends StatelessWidget {
  const CourtView({super.key, required this.surface, this.trait, this.scene, this.strokes = const [], this.inset = 0});
  final Surface surface;
  final Trait? trait;
  final Scene? scene;

  /// 選んだあとの打ち合いの、ここまでの分。最後の1打が飛んでいく。
  final List<Stroke> strokes;

  /// 上に重なるスコアの高さ。奥の選手の頭がかからないように空ける。
  final double inset;

  @override
  Widget build(BuildContext context) => Semantics(
        label: scene == null ? '${surface.label}' : '${surface.label}。${scene!.text}',
        child: ClipRect(
          child: LayoutBuilder(
            builder: (_, box) => TweenAnimationBuilder<double>(
              key: ValueKey((scene, strokes.length)),
              tween: Tween(begin: 0, end: strokes.isEmpty ? 0 : 1),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (_, t, _) => _stack(_View(box.biggest, inset), t),
            ),
          ),
        ),
      );

  Widget _stack(_View v, double t) {
    var me = scene?.me ?? (0.0, 12.6), foe = scene?.foe ?? (0.0, -12.6);
    // 受ける側が、次の球へ走る
    for (final (i, s) in strokes.indexed) {
      final last = i == strokes.length - 1;
      if (last && s.miss) break;
      final from = s.mine ? foe : me, u = !last ? 1.0 : i == 0 || strokes.length < 3 ? t : t * .6;
      final to = (from.$1 + (s.to.$1 - from.$1) * u, from.$2 + (s.to.$2 - from.$2) * u);
      s.mine ? foe = to : me = to;
    }
    final hitter = strokes.lastOrNull?.mine;
    final mine = _Sprite(v, me, mine: true, hit: hitter ?? false), theirs = _Sprite(v, foe, mine: false, hit: !(hitter ?? true));
    final sceneHeight = v.far / .7;
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: 0,
        right: 0,
        top: v.far - sceneHeight * .76,
        height: sceneHeight,
        child: art(courtArt(surface, trait), fit: BoxFit.cover),
      ),
      Positioned.fill(child: CustomPaint(painter: _GroundPainter(v, surface, dark: trait == Trait.indoor))),
      theirs.widget,
      Positioned.fill(child: CustomPaint(painter: _NetPainter(v))),
      mine.widget,
      Positioned.fill(child: CustomPaint(painter: _BallPainter(v, scene, strokes, t, mine.racket, theirs.racket))),
    ]);
  }
}

/// メートルの座標（真ん中が原点、下が自分）を画面の点にする。
class _View {
  _View(this.size, double inset) {
    far = max(size.height * .44, inset + size.height * .19);
    near = size.height * .92;
    _nearScale = min(size.width * .94, size.height * .9) / 10.97;
    _rise = (near - far) / (_nearScale - _nearScale / _ratio);
    _horizon = far - _rise * _nearScale / _ratio;
  }
  final Size size;

  /// 奥と手前のベースラインの高さ。
  late final double far, near;
  late final double _nearScale, _rise, _horizon;

  static const _base = 11.885, _ratio = 2.8, _camera = _base * (_ratio + 1) / (_ratio - 1);

  /// その奥行きでの1メートルの長さ。
  double scale(double y) => _nearScale * (_camera - _base) / (_camera - y);
  Offset at(double x, double y, [double up = 0]) =>
      Offset(size.width / 2 + x * scale(y), _horizon + _rise * scale(y) - up * scale(y));
  Offset of(Spot p, [double up = 0]) => at(p.$1, p.$2, up);
}

class _Sprite {
  _Sprite(this.v, Spot spot, {required this.mine, required this.hit}) : foot = v.of(spot) {
    // 手前と奥の差を本物より縮めて、奥の選手も見えるようにする
    final depth = ((spot.$2 + _View._base) / (2 * _View._base)).clamp(-.15, 1.1);
    _height = v.size.height * (.17 + .16 * depth);
  }
  final _View v;
  final bool mine, hit;
  final Offset foot;
  late final double _height;

  /// 絵の縦横比と、足の真ん中・ラケットの面の位置（絵の幅と高さに対する割合）。
  (double, double, Offset) get _shape => switch ((mine, hit)) {
        (true, true) => (393 / 426, .4, const Offset(.88, .3)),
        (true, false) => (290 / 418, .5, const Offset(.88, .32)),
        (false, true) => (400 / 425, .55, const Offset(.12, .35)),
        (false, false) => (302 / 416, .5, const Offset(.8, .33)),
      };

  double get _width => _height * _shape.$1;
  Offset get _corner => Offset(foot.dx - _width * _shape.$2, foot.dy - _height * .97);
  Offset get racket => _corner + Offset(_width * _shape.$3.dx, _height * _shape.$3.dy);

  Widget get widget => Positioned(
        left: _corner.dx,
        top: _corner.dy,
        width: _width,
        height: _height,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: _width * (_shape.$2 - .32),
            bottom: -_height * .01,
            width: _width * .64,
            height: _height * .07,
            child: const DecoratedBox(decoration: ShapeDecoration(color: Color(0x55000000), shape: OvalBorder())),
          ),
          Positioned.fill(child: art('${mine ? 'me' : 'foe'}_${hit ? 'hit' : 'ready'}', fit: BoxFit.fill)),
        ]),
      );
}

class _GroundPainter extends CustomPainter {
  _GroundPainter(this.v, this.surface, {required this.dark});
  final _View v;
  final Surface surface;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    Color tone(int c) => dark ? Color.lerp(Color(c), nightColor, .35)! : Color(c);
    canvas.drawRect(Rect.fromLTRB(0, v.far - size.height * .02, size.width, size.height), Paint()..color = tone(surface.outer));
    Path box(double x, double y) => Path()
      ..addPolygon([v.at(-x, -y), v.at(x, -y), v.at(x, y), v.at(-x, y)], true);
    final court = box(5.485, 11.885);
    canvas.drawPath(court, Paint()..color = tone(surface.color));
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2;
    canvas.drawPath(court, line);
    canvas.drawPath(box(4.115, 11.885), line);
    canvas.drawPath(box(4.115, 6.4), line);
    canvas.drawLine(v.at(0, -6.4), v.at(0, 6.4), line);
  }

  @override
  bool shouldRepaint(_GroundPainter o) => o.v.size != v.size || o.surface != surface;
}

class _NetPainter extends CustomPainter {
  _NetPainter(this.v);
  final _View v;

  @override
  void paint(Canvas canvas, Size size) {
    final a = v.at(-6.4, 0, 1), b = v.at(6.4, 0);
    canvas.drawRect(Rect.fromPoints(a, b), Paint()..color = const Color(0x661d2b27));
    final mesh = Paint()
      ..color = const Color(0x2effffff)
      ..strokeWidth = .7;
    for (var x = a.dx; x < b.dx; x += 5) {
      canvas.drawLine(Offset(x, a.dy), Offset(x, b.dy), mesh);
    }
    for (var y = a.dy; y < b.dy; y += 5) {
      canvas.drawLine(Offset(a.dx, y), Offset(b.dx, y), mesh);
    }
    final post = Paint()
      ..color = const Color(0xff173329)
      ..strokeWidth = 4;
    canvas.drawLine(a, Offset(a.dx, b.dy + 1), post);
    canvas.drawLine(Offset(b.dx, a.dy), b + const Offset(0, 1), post);
    canvas.drawLine(a, Offset(b.dx, a.dy), Paint()
      ..color = Colors.white
      ..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_NetPainter o) => o.v.size != v.size;
}

class _BallPainter extends CustomPainter {
  _BallPainter(this.v, this.scene, this.strokes, this.t, this.mine, this.theirs);
  final _View v;
  final Scene? scene;
  final List<Stroke> strokes;
  final double t;

  /// ラケットの面。球はここから出る。
  final Offset mine, theirs;

  /// 山なりの軌道の、[u]（0〜1）の点。
  Offset _on(Offset start, Offset end, double lift, double u) => Offset.lerp(start, end, u)! - Offset(0, lift * 4 * u * (1 - u));

  void _dots(Canvas canvas, Offset start, Offset end, double lift, double until) {
    final n = max(8, ((end - start).distance + lift) ~/ 9);
    for (var i = 0; i <= n * until; i++) {
      canvas.drawCircle(_on(start, end, lift, i / n), 1.9, Paint()..color = const Color(0xffffe75c));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final lift = size.height * .1;
    if (strokes.isEmpty) {
      if (scene == null) return;
      if (scene!.turn == Turn.serving) return _ball(canvas, mine);
      _dots(canvas, theirs, mine, lift, 1);
      return _ball(canvas, mine);
    }
    final s = strokes.last, start = s.mine ? mine : theirs;
    // 初めの2打は必ず返るので、受ける側のラケットで終わる。ネットにかかった球は途中の高さで止まる
    final end = strokes.length < 3 ? (s.mine ? theirs : mine) : v.of(s.to, s.miss && s.to.$2.abs() < 1 ? .5 : 0);
    _dots(canvas, start, end, lift, t);
    final now = _on(start, end, lift, t);
    _ball(canvas, now);
    if (t < 1 || !s.miss) return;
    for (final (c, w) in const [(nightColor, 7.0), (Colors.white, 3.5)]) {
      final x = Paint()
        ..color = c
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w;
      canvas.drawLine(end + const Offset(-10, -10), end + const Offset(10, 10), x);
      canvas.drawLine(end + const Offset(10, -10), end + const Offset(-10, 10), x);
    }
  }

  void _ball(Canvas canvas, Offset p) {
    canvas.drawCircle(p, 7, Paint()..color = const Color(0xff7d8a14));
    canvas.drawCircle(p, 6, Paint()..color = ballColor);
  }

  @override
  bool shouldRepaint(_BallPainter o) => o.t != t || o.scene != scene || o.strokes.length != strokes.length || o.v.size != v.size;
}
