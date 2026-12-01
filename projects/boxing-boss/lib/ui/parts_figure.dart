import 'package:flutter/material.dart';

import '../game/bout.dart';
import '../game/lang.dart';
import 'theme.dart';

/// ③F 体の効き方：人の形に7部位の色（緑→黄→赤）。数字は出さない
/// detail：2＝7部位すべて・1＝頭とボディと足だけ・0＝大ざっぱな言葉だけ（相手は見る目で変わる）
class PartsFigure extends StatelessWidget {
  const PartsFigure({super.key, required this.x, required this.title, this.detail = 2});
  final Corner x;
  final String title;
  final int detail;

  static Color tone(double v) => v >= 60 ? C.red : v >= 30 ? const Color(0xFFE2B84A) : C.good;

  @override
  Widget build(BuildContext context) {
    final vague = (100 - x.hp) + x.body * 0.5 + x.legs * 0.5;
    return Column(children: [
      Text(title, style: ts(12, w: FontWeight.w700, c: C.sub)),
      const SizedBox(height: 4),
      if (detail == 0)
        SizedBox(
          height: 120,
          child: Center(
            child: Text(vague > 110 ? tr('かなり効いている', 'Badly hurt') : vague > 50 ? tr('少し効いている', 'Somewhat hurt') : tr('まだ元気そう', 'Looks fresh'), style: ts(12, c: C.sub), textAlign: TextAlign.center),
          ),
        )
      else
        SizedBox(width: 90, height: 120, child: CustomPaint(painter: _Body(x, detail))),
    ]);
  }
}

class _Body extends CustomPainter {
  _Body(this.x, this.detail);
  final Corner x;
  final int detail;

  @override
  void paint(Canvas canvas, Size size) {
    final grey = C.line;
    Paint fill(Color c) => Paint()..color = c;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final full = detail >= 2;
    // 腕（見ている側から：選手の右腕は左に描く）
    canvas.drawLine(const Offset(30, 40), const Offset(12, 72), stroke(full ? PartsFigure.tone(x.armR) : grey, 8));
    canvas.drawLine(const Offset(60, 40), const Offset(78, 72), stroke(full ? PartsFigure.tone(x.armL) : grey, 8));
    // 足
    canvas.drawLine(const Offset(39, 76), const Offset(34, 116), stroke(PartsFigure.tone(x.legs), 9));
    canvas.drawLine(const Offset(51, 76), const Offset(56, 116), stroke(PartsFigure.tone(x.legs), 9));
    // 胴（ボディ）
    canvas.drawRRect(RRect.fromLTRBR(30, 34, 60, 78, const Radius.circular(6)), fill(PartsFigure.tone(x.body)));
    // 頭
    canvas.drawCircle(const Offset(45, 17), 13, fill(PartsFigure.tone(100 - x.hp)));
    if (full) {
      // 目（腫れ）と傷
      canvas.drawCircle(const Offset(50, 15), 3.2, fill(PartsFigure.tone(x.swell)));
      if (x.cut > 0) canvas.drawLine(const Offset(37, 8), const Offset(44, 6), stroke(x.cut >= 2 ? C.red : const Color(0xFFE2B84A), 2.5));
    }
  }

  @override
  bool shouldRepaint(covariant _Body old) => true;
}
