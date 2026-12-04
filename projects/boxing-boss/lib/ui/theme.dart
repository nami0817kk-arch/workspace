import 'package:flutter/material.dart';

import '../game/lang.dart';

/// 夜のジム（2026-11-29 決定・少し明るめ）：裸電球の暖かい焦げ茶の地に、金の細い縁と赤。見出しは明朝、本文と数字は太いゴシック
class C {
  static const bg = Color(0xFF211A15);
  static const surface = Color(0xFF2D241E);
  static const surface2 = Color(0xFF3B3027);
  static const line = Color(0xFF574738);
  static const text = Color(0xFFF5ECDF);
  static const sub = Color(0xFFC6B5A0);
  static const faint = Color(0xFFA89782); // 小さな説明の字（背景との差を広げて読みやすく）
  static const red = Color(0xFFD03C2F);
  static const redDeep = Color(0xFF98271D);
  static const gold = Color(0xFFE2BC72);
  static const good = Color(0xFF7FCD9B);
  static const warn = Color(0xFFEDB04A);
  static const goldEdge = Color(0x47E2BC72); // カードの金の縁（少し透ける）
  static const nav = Color(0xFF18130F);
}

const font = 'NotoSansJP';
const headFont = 'ShipporiMincho';

/// 見出しの明朝
TextStyle tsH(double size, {Color c = C.gold, double spacing = 1.2}) =>
    TextStyle(fontFamily: headFont, fontSize: size, fontWeight: FontWeight.w800, color: c, letterSpacing: spacing, height: 1.25, fontFamilyFallback: const [font]);

/// カード：革のような暖かいグラデーションと金の細い縁
BoxDecoration cardDeco({Color border = C.goldEdge, double radius = 10}) => BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF332920), Color(0xFF29201A)]),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
      boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3))],
    );

TextStyle ts(double size, {FontWeight w = FontWeight.w400, Color c = C.text, double? h}) =>
    TextStyle(fontFamily: font, fontSize: size, fontWeight: w, color: c, height: h, fontFeatures: const [FontFeature.tabularFigures()]);

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: font);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: base.colorScheme.copyWith(primary: C.red, secondary: C.gold, surface: C.surface, onSurface: C.text),
    appBarTheme: AppBarTheme(backgroundColor: C.bg, foregroundColor: C.text, titleTextStyle: tsH(18), surfaceTintColor: Colors.transparent),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.nav,
      indicatorColor: C.redDeep,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => ts(11, w: FontWeight.w700, c: s.contains(WidgetState.selected) ? C.gold : C.sub)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? C.gold : C.sub)),
      height: 64,
    ),
    // 大事なボタンは赤に金の細い縁
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: Color(0x8CE2BC72)),
        elevation: 2,
        shadowColor: const Color(0x66D03C2F),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: C.surface, surfaceTintColor: Colors.transparent, dragHandleColor: C.faint),
    dialogTheme: DialogThemeData(backgroundColor: C.surface, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: C.goldEdge))),
    switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.gold : C.sub)),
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
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
        child: Row(children: [
          Transform.rotate(angle: 0.785, child: Container(width: 7, height: 7, color: C.gold)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: tsH(15))),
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

/// タブの一番上の絵（Gemini で作った。下は地の色へ溶ける）と明朝の題
class TabBanner extends StatelessWidget {
  const TabBanner({super.key, required this.asset, required this.title, this.sub, this.trailing, this.height = 150});
  final String asset, title;
  final String? sub;
  final Widget? trailing;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          Image.asset(asset, fit: BoxFit.cover, alignment: Alignment.center),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x10000000), Color(0x00000000), C.bg], stops: [0.0, 0.45, 1.0]))),
          Positioned(
            left: 16,
            right: 8,
            bottom: 8,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(title, style: tsH(26, spacing: 2).copyWith(shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 10)])),
              const SizedBox(width: 10),
              if (sub != null) Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(sub!, style: ts(12, w: FontWeight.w700, c: C.text).copyWith(shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 8)])))) else const Spacer(),
              ?trailing,
            ]),
          ),
        ]),
      );
}

/// 下から出す画面：右上に「閉じる」を付ける（下へ引いても、外を押しても閉じる）
Future<T?> showSheet<T>({required BuildContext context, required WidgetBuilder builder, Color? backgroundColor, bool showDragHandle = true, bool isScrollControlled = false}) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: backgroundColor,
      showDragHandle: showDragHandle,
      isScrollControlled: isScrollControlled,
      builder: (ctx) => SheetFrame(child: builder(ctx)),
    );

class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              style: TextButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 10), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              icon: const Icon(Icons.close, size: 18, color: C.sub),
              label: Text(tr('閉じる', 'Close'), style: ts(13, w: FontWeight.w700, c: C.sub)),
            ),
          ),
        ),
        Flexible(child: child),
      ]);
}
