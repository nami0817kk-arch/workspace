import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/faces.dart';
import 'theme.dart';

/// 仮の顔（あとで Gemini で作った顔の絵に差し替える）。種から肌の色・髪型を決めて描く
class Face extends StatelessWidget {
  const Face({super.key, required this.seed, this.art = -1, this.size = 48, this.hurt = false});
  final int seed, art;
  final double size;
  final bool hurt;
  @override
  Widget build(BuildContext context) {
    final has = art >= 0 && art < faceArts.length;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.18),
        child: Stack(fit: StackFit.expand, children: [
          if (has)
            // 顔を大きめに（肩の下とバンテージを切る）
            Transform.scale(
              scale: 1.18,
              alignment: const Alignment(0, -0.35),
              child: Image.asset('assets/faces/${faceArts[art].file}', fit: BoxFit.cover, filterQuality: FilterQuality.medium),
            )
          else
            CustomPaint(painter: _FacePainter(seed, hurt)),
          // 怪我：赤いふちと絆創膏の印
          if (hurt && has) ...[
            DecoratedBox(decoration: BoxDecoration(border: Border.all(color: C.red, width: size * 0.04), borderRadius: BorderRadius.circular(size * 0.18))),
            Positioned(right: size * 0.06, top: size * 0.06, child: Icon(Icons.healing, size: size * 0.28, color: C.red)),
          ],
        ]),
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.seed, this.hurt);
  final int seed;
  final bool hurt;

  @override
  void paint(Canvas c, Size s) {
    final r = math.Random(seed);
    const skins = [Color(0xFFF1C9A5), Color(0xFFE2AE88), Color(0xFFC98E68), Color(0xFFA9714E), Color(0xFF7A4E33)];
    const hairs = [Color(0xFF1B1512), Color(0xFF2B1D14), Color(0xFF4A3020), Color(0xFF151515), Color(0xFF6B4A2E)];
    final skin = skins[r.nextInt(skins.length)], hair = hairs[r.nextInt(hairs.length)];
    final w = s.width, h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = C.surface2);
    // 肩と首
    c.drawOval(Rect.fromCenter(center: Offset(w * 0.5, h * 1.08), width: w * 1.1, height: h * 0.62), Paint()..color = skin.withValues(alpha: 0.92));
    c.drawRect(Rect.fromCenter(center: Offset(w * 0.5, h * 0.78), width: w * 0.26, height: h * 0.2), Paint()..color = skin);
    // 頭
    final head = Rect.fromCenter(center: Offset(w * 0.5, h * 0.47), width: w * 0.52, height: h * 0.6);
    c.drawOval(head, Paint()..color = skin);
    // 髪（坊主・短髪・前髪）
    final style = r.nextInt(3);
    final hp = Paint()..color = hair;
    if (style == 0) {
      c.drawArc(head.inflate(1), math.pi * 1.05, math.pi * 0.9, false, hp..style = PaintingStyle.stroke..strokeWidth = w * 0.06);
    } else {
      final top = Path()
        ..addArc(head.inflate(w * 0.015), math.pi, math.pi)
        ..lineTo(head.right, head.top + head.height * (style == 1 ? 0.32 : 0.4))
        ..quadraticBezierTo(w * 0.5, head.top + head.height * (style == 1 ? 0.2 : 0.36), head.left, head.top + head.height * 0.34)
        ..close();
      c.drawPath(top, Paint()..color = hair);
    }
    // 目・眉・口
    final eye = Paint()..color = const Color(0xFF1A1310);
    for (final dx in [-0.1, 0.1]) {
      c.drawOval(Rect.fromCenter(center: Offset(w * (0.5 + dx), h * 0.5), width: w * 0.06, height: h * (hurt ? 0.02 : 0.05)), eye);
      c.drawLine(Offset(w * (0.5 + dx - 0.05), h * 0.43 + (dx > 0 ? 0 : 1)), Offset(w * (0.5 + dx + 0.05), h * 0.43 + (dx > 0 ? 1 : 0)),
          Paint()
            ..color = hair
            ..strokeWidth = w * 0.025
            ..strokeCap = StrokeCap.round);
    }
    c.drawLine(Offset(w * 0.45, h * 0.66), Offset(w * 0.55, h * 0.66), Paint()..color = const Color(0x99602A20)..strokeWidth = w * 0.02..strokeCap = StrokeCap.round);
    if (hurt) {
      c.drawRect(Rect.fromCenter(center: Offset(w * 0.62, h * 0.42), width: w * 0.12, height: h * 0.04), Paint()..color = const Color(0xFFF4F1EA));
    }
  }

  @override
  bool shouldRepaint(covariant _FacePainter old) => old.seed != seed || old.hurt != hurt;
}
