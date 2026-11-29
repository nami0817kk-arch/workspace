import 'package:flutter/material.dart';

/// 暗いジム（濃い灰色の地）＋赤（グローブ・大事なボタン）と金（ベルト・王者）の差し色。数字は太いゴシック
class C {
  static const bg = Color(0xFF17181B);
  static const surface = Color(0xFF212226);
  static const surface2 = Color(0xFF2B2D32);
  static const line = Color(0xFF35373D);
  static const text = Color(0xFFEDEBE7);
  static const sub = Color(0xFF9B9DA4);
  static const faint = Color(0xFF6C6F77);
  static const red = Color(0xFFD7352B);
  static const redDeep = Color(0xFF8E1F19);
  static const gold = Color(0xFFD9A73E);
  static const good = Color(0xFF5BBF86);
  static const warn = Color(0xFFE0A030);
}

const font = 'NotoSansJP';

TextStyle ts(double size, {FontWeight w = FontWeight.w400, Color c = C.text, double? h}) =>
    TextStyle(fontFamily: font, fontSize: size, fontWeight: w, color: c, height: h, fontFeatures: const [FontFeature.tabularFigures()]);

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: font);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: base.colorScheme.copyWith(primary: C.red, secondary: C.gold, surface: C.surface, onSurface: C.text),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF111214),
      indicatorColor: C.redDeep,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => ts(11, w: FontWeight.w700, c: s.contains(WidgetState.selected) ? C.text : C.sub)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? C.text : C.sub)),
      height: 64,
    ),
    dividerColor: C.line,
  );
}

/// 見出し（小さな大文字風の見出し＋右に補足）
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Row(children: [
          Container(width: 3, height: 14, color: C.red),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: ts(13, w: FontWeight.w700, c: C.sub))),
          ?trailing,
        ]),
      );
}

/// 細い横棒（疲れ・信頼など）
class Meter extends StatelessWidget {
  const Meter({super.key, required this.value, required this.color, this.height = 6});
  final double value; // 0〜1
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Stack(children: [
            Container(color: C.line),
            FractionallySizedBox(widthFactor: value.clamp(0.0, 1.0), child: Container(color: color)),
          ]),
        ),
      );
}

class Chip2 extends StatelessWidget {
  const Chip2(this.text, {super.key, this.color = C.surface2, this.fg = C.text});
  final String text;
  final Color color, fg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: ts(11, w: FontWeight.w700, c: fg)),
      );
}

/// 画面を初めて開いたときの一言（閉じると二度と出ない）
class FirstHint extends StatelessWidget {
  const FirstHint({super.key, required this.seen, required this.text, required this.onClose});
  final bool seen;
  final String text;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    if (seen) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(color: const Color(0xFF2A2412), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.gold)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.lightbulb_outline, color: C.gold, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: ts(12, h: 1.5))),
        IconButton(onPressed: onClose, icon: const Icon(Icons.close, size: 18, color: C.faint), visualDensity: VisualDensity.compact),
      ]),
    );
  }
}
