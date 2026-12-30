import 'dart:math';

import 'package:flutter/material.dart';

import 'game/life.dart';
import 'text.dart';
import 'theme.dart';

int _driveWas(Life life) => life.driveAt(life.grown[0] - life.ups[0], life.partOf(Part.driver) - life.partUps[0]);

/// 力が [was] から [n] になって、何がどれだけ変わったか。[from]・[to] は1打目のヤード。
String _effect(Life life, Power power, int was, int n, int from, int to) => switch (power) {
      Power.pow => driveGrew(from, to),
      Power.tight => '${tightGrew(((Life.tightAt(was) - 1) * 100).round(), ((Life.tightAt(n) - 1) * 100).round())}\n${wildGrew(((1 - Life.wildAt(was) / Life.wildAt(0)) * 100).round(), ((1 - Life.wildAt(n) / Life.wildAt(0)) * 100).round())}',
      Power.spin => touchGrew(Life.touchAt(was), Life.touchAt(n)),
    };

/// 伸びる前と後の数字。飛距離なら、1打目のヤードも。
class GrewLine extends StatelessWidget {
  const GrewLine(this.life, this.power, {super.key});
  final Life life;
  final Power power;

  @override
  Widget build(BuildContext context) {
    final n = life.grown[power.index], was = n - life.ups[power.index], parts = partsGrew(life, power);
    List<Widget> at(int n, Color color) => [
          GradeBadge(gradeMarks[Life.gradeOf(Life.scoreAt(n))], Life.gradeOf(Life.scoreAt(n))),
          const SizedBox(width: 5),
          Text('${Life.scoreAt(n)}', style: bold(19, color)),
        ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('${powerTexts[power.index].$1} ${easeMarks[life.easeOf(power)]}　', style: bold(17)),
        ...at(was, ink),
        const Icon(Icons.arrow_right_alt, color: gold),
        ...at(n, gold),
      ]),
      if (parts.isNotEmpty) Text(parts, style: bold(13, turf)),
      Text(
          _effect(life, power, was, n, _driveWas(life), life.driveAt(n)),
          style: small),
    ]);
  }
}

/// 節目に届いたときだけ、覚えた技を出す。
class Learned extends StatelessWidget {
  /// 今回の伸びで通った節目。
  static List<int> of(Life life, Power p) => [for (final c in const [Life.skillAt, Life.ultAt, Life.ultUpAt]) if (c <= life.grown[p.index] && c > life.grown[p.index] - life.ups[p.index]) c];
  const Learned(this.power, this.count, {super.key});
  final Power power;
  final int count;

  @override
  Widget build(BuildContext context) {
    final u = ultTexts[power.index];
    final (String, String?, String)? t = switch (count) {
      Life.skillAt => (skillHeading, null, skillTexts[power.index]),
      Life.ultAt => (ultHeading, u.$1, u.$2),
      Life.ultUpAt => (ultUpHeading, u.$1, u.$3),
      _ => null,
    };
    if (t == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tag(t.$1, gold),
          if (t.$2 case final name?) Text(name, style: title(30, navy)),
          Text(t.$3, style: bold(15)),
          if (count == Life.ultAt) const Text(ultHow, style: small),
        ]),
      ),
    );
  }
}

/// 段が上がったときだけの札。前の段の始めからの伸びを、まとめて見せる。
class RankUp extends StatelessWidget {
  static bool of(Life life, Power p) => Life.gradeOf(life.score(p)) > _before(life, p);
  /// 上がる前の段の、始めの力。
  static int start(Life life, Power p) => max(0, _before(life, p) * 10 + 30 - Life.scoreAt(0));
  static int _before(Life life, Power p) => Life.gradeOf(Life.scoreAt(life.grown[p.index] - life.ups[p.index]));
  const RankUp(this.life, this.power, {super.key});
  final Life life;
  final Power power;

  @override
  Widget build(BuildContext context) {
    final was = _before(life, power), now = Life.gradeOf(life.score(power)), n = life.grown[power.index], from = start(life, power);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        child: Row(children: [
          GradeBadge(gradeMarks[was], was, size: 34),
          const Icon(Icons.arrow_right_alt, color: gold),
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (_, t, child) => Transform.scale(scale: t, child: child),
            child: GradeBadge(gradeMarks[now], now, size: 58),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rankUp(powerTexts[power.index].$1, gradeMarks[now]), style: bold(17, navy)),
              Text(rankTexts[power.index][now - 1], style: bold(15)),
              const SizedBox(height: 3),
              const Text(rankWas, style: small),
              Text(_effect(life, power, from, n, life.driveAt(from), life.driveAt(n)), style: small),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// 伸びた差を1球で見せる絵。飛距離は飛ぶ先、間合いは輪の合う幅、回転は落ちてからの戻り。
class GrewView extends StatelessWidget {
  const GrewView(this.life, this.power, {super.key});
  final Life life;
  final Power power;

  @override
  Widget build(BuildContext context) {
    final n = life.grown[power.index], up = RankUp.of(life, power), by = up ? n - RankUp.start(life, power) : life.ups[power.index]; // 段が上がったときは、前の段の始めから
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 190,
        child: TweenAnimationBuilder(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1800),
          builder: (_, t, _) => CustomPaint(painter: _Painter(power, t, n, by, up ? life.driveAt(n - by) : _driveWas(life), life.driveAt(n), DefaultTextStyle.of(context).style)),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.power, this.t, this.n, this.by, this.was, this.now, this.font);
  final TextStyle font;
  final Power power;
  final double t;
  final int n, by, was, now;

  @override
  void paint(Canvas c, Size s) {
    final ground = s.height - 34, line = Paint()..style = PaintingStyle.stroke..strokeWidth = 3, old = navy.withValues(alpha: .35);
    Paint wash(Rect r, List<Color> colors) => Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors).createShader(r);
    final all = Offset.zero & s, grass = Rect.fromLTRB(0, ground, s.width, s.height);
    c.drawRect(all, wash(all, const [Color(0xff7fc0e6), Color(0xffe4f3f2)]));
    for (final (y, h, w, color) in const [(.30, 26.0, 2.1, Color(0xffa9cbd6)), (.18, 20.0, 3.4, Color(0xff86b48f)), (.06, 13.0, 6.2, Color(0xff5d9560))]) {
      final hill = Path()..moveTo(0, s.height);
      for (var x = 0.0; x <= s.width; x += 4) {
        hill.lineTo(x, ground - ground * y - h * sin(x / s.width * w * pi + w) * .6);
      }
      c.drawPath(hill..lineTo(s.width, s.height), Paint()..color = color);
    }
    c.drawRect(grass, wash(grass, const [Color(0xff9acb63), Color(0xff6fa345)]));
    for (var i = 0; i < 9; i += 2) {
      final a = s.width / 9;
      c.drawPath(Path()..addPolygon([Offset(a * i, ground), Offset(a * (i + 1), ground), Offset(a * (i + 1) + (i - 4) * 9, s.height), Offset(a * i + (i - 4) * 9, s.height)], true), Paint()..color = const Color(0x22ffffff));
    }
    void ball(Offset o) => c
      ..drawOval(Rect.fromCenter(center: Offset(o.dx + 2, ground), width: 15, height: 4), Paint()..color = const Color(0x44203a18))
      ..drawCircle(o, 8, Paint()..shader = const RadialGradient(center: Alignment(-.35, -.4), colors: [Colors.white, Color(0xffc3ccd2)]).createShader(Rect.fromCircle(center: o, radius: 8)));
    void mark(double x, Color color, [String? label]) {
      c.drawLine(Offset(x, ground - 20), Offset(x, ground), line..color = color..strokeWidth = 3);
      if (label == null) return;
      final p = TextPainter(text: TextSpan(text: label, style: font.merge(bold(14, navy))), textDirection: TextDirection.ltr)..layout();
      p.paint(c, Offset((x - p.width / 2).clamp(4, s.width - p.width - 4), ground + 8));
    }

    if (power == Power.tight) {
      // 左が前、右が今。金の帯が、輪の合う幅
      c.drawRect(all, wash(all, const [Color(0xff3f7a4a), Color(0xff1f4231)]));
      final u = Curves.easeOut.transform(t);
      for (final (x, k) in [(.27, Life.tightAt(n - by)), (.73, Life.tightAt(n - by) + (Life.tightAt(n) - Life.tightAt(n - by)) * u)]) {
        final o = Offset(s.width * x, s.height * .46);
        c
          ..drawCircle(o, 40, line..color = gold.withValues(alpha: x < .5 ? .45 : 1)..strokeWidth = 14 * k)
          ..drawCircle(o, 40, line..color = Colors.white..strokeWidth = 3);
      }
      c.drawCircle(Offset(s.width * .73, s.height * .46), 40 + 34 * (1 - u), line..color = const Color(0xffe5402f)..strokeWidth = 4);
      return;
    }
    const x0 = 26.0;
    if (power == Power.pow) {
      // 落ちる所だけを大きく映す。球は左の外から来る
      double at(num yards) => 40 + (s.width - 80) * ((yards - was) / max(1, now - was) + 1.5) / 3.5;
      final u = Curves.easeOut.transform(t);
      mark(at(was), old, '$was');
      if (t == 1) mark(at(now), gold, '$now');
      ball(Offset(at(now) * u - 20 * (1 - u), (ground - 7) - (ground - 20) * (1 - u * u)));
      return;
    }
    // 落ちて弾み、旗の方へ戻る
    final drop = s.width * .8, was0 = drop - 14.0 * (n - by) / Life.unit, end = drop - 14.0 * n / Life.unit, u = min(1.0, t / .6), v = Curves.easeOut.transform(max(0, (t - .6) / .4));
    mark(was0, old);
    if (t == 1) mark(end, gold);
    ball(u < 1 ? Offset(x0 + (drop - x0) * u, ground - 7 - 4 * 88 * u * (1 - u)) : Offset(drop + (end - drop) * v, ground - 7));
  }

  @override
  bool shouldRepaint(_Painter o) => o.t != t || o.n != n || o.power != power;
}
