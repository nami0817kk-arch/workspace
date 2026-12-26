import 'dart:math';

import 'package:flutter/material.dart';

import 'game/life.dart';
import 'text.dart';
import 'theme.dart';

/// 伸びる前と後の数字。飛距離なら、1打目のヤードも。
class GrewLine extends StatelessWidget {
  const GrewLine(this.life, this.power, {super.key});
  final Life life;
  final Power power;

  @override
  Widget build(BuildContext context) {
    final n = life.grown[power.index];
    String at(int n) => '${gradeMarks[Life.gradeOf(Life.scoreAt(n))]} ${Life.scoreAt(n)}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('${powerTexts[power.index].$1}　${at(n - 1)}', style: bold(17)),
        const Icon(Icons.arrow_right_alt, color: gold),
        Text(at(n), style: bold(17, gold)),
      ]),
      Text(power == Power.pow ? driveGrew(life.driveAt(n - 1), life.driveAt(n)) : powerTexts[power.index].$2, style: small),
    ]);
  }
}

/// 節目に届いたときだけ、覚えた技を出す。
class Learned extends StatelessWidget {
  static bool at(int count) => const [Life.skillAt, Life.ultAt, Life.ultUpAt].contains(count);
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

/// 伸びた差を1球で見せる絵。飛距離は飛ぶ先、間合いは輪の合う幅、回転は落ちてからの戻り。
class GrewView extends StatelessWidget {
  const GrewView(this.life, this.power, {super.key});
  final Life life;
  final Power power;

  @override
  Widget build(BuildContext context) {
    final n = life.grown[power.index];
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: TweenAnimationBuilder(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1800),
          builder: (_, t, _) => CustomPaint(painter: _Painter(power, t, n, life.driveAt(n - 1), life.driveAt(n), DefaultTextStyle.of(context).style)),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.power, this.t, this.n, this.was, this.now, this.font);
  final TextStyle font;
  final Power power;
  final double t;
  final int n, was, now;

  @override
  void paint(Canvas c, Size s) {
    final ground = s.height - 34, line = Paint()..style = PaintingStyle.stroke..strokeWidth = 3, old = navy.withValues(alpha: .35);
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xffbfe3f2));
    c.drawRect(Rect.fromLTRB(0, ground, s.width, s.height), Paint()..color = const Color(0xff8fc46a));
    void ball(Offset o) => c
      ..drawCircle(o, 7, Paint()..color = Colors.white)
      ..drawCircle(o, 7, line..color = navy..strokeWidth = 1.5);
    void mark(double x, Color color, [String? label]) {
      c.drawLine(Offset(x, ground - 20), Offset(x, ground), line..color = color..strokeWidth = 3);
      if (label == null) return;
      final p = TextPainter(text: TextSpan(text: label, style: font.merge(bold(14, navy))), textDirection: TextDirection.ltr)..layout();
      p.paint(c, Offset((x - p.width / 2).clamp(4, s.width - p.width - 4), ground + 8));
    }

    if (power == Power.tight) {
      // 左が前、右が今。金の帯が、輪の合う幅
      final u = Curves.easeOut.transform(t);
      for (final (x, k) in [(.27, 1 + .1 * (n - 1)), (.73, 1 + .1 * (n - 1) + .1 * u)]) {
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
      double at(num yards) => 40 + (s.width - 80) * (yards - was + 14) / (now - was + 18);
      final u = Curves.easeOut.transform(t);
      mark(at(was), old, '$was');
      if (t == 1) mark(at(now), gold, '$now');
      ball(Offset(at(now) * u - 20 * (1 - u), (ground - 7) - (ground - 20) * (1 - u * u)));
      return;
    }
    // 落ちて弾み、旗の方へ戻る
    final drop = s.width * .8, was0 = drop - 14.0 * (n - 1), end = drop - 14.0 * n, u = min(1.0, t / .6), v = Curves.easeOut.transform(max(0, (t - .6) / .4));
    mark(was0, old);
    if (t == 1) mark(end, gold);
    ball(u < 1 ? Offset(x0 + (drop - x0) * u, ground - 7 - 4 * 88 * u * (1 - u)) : Offset(drop + (end - drop) * v, ground - 7));
  }

  @override
  bool shouldRepaint(_Painter o) => o.t != t || o.n != n || o.power != power;
}
