import 'package:flutter/material.dart';

const paper = Color(0xfffaf6ea), card = Color(0xfffffdf7), ink = Color(0xff24352b), sub = Color(0xff667163), line = Color(0xffe2dac3);
const turf = Color(0xff3b7545), leaf = Color(0xffe6f0d3), gold = Color(0xff96680f), clay = Color(0xffb3402c), navy = Color(0xff2c4566);

/// 見出しの明朝。
TextStyle title(double size, [Color color = ink]) =>
    TextStyle(fontFamily: 'ShipporiMincho', fontSize: size, fontWeight: FontWeight.w800, color: color, height: 1.35);
TextStyle bold(double size, [Color color = ink]) => TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.35);
const small = TextStyle(fontSize: 13, color: sub, height: 1.4);
const _shadow = [BoxShadow(color: Color(0x1f5a4a20), blurRadius: 10, offset: Offset(0, 3))];

String artPath(String name) => 'assets/art/$name.webp';

ThemeData appTheme(String? fontFamily) => ThemeData(
      fontFamily: fontFamily,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: turf, primary: turf, surface: paper),
      textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 16, height: 1.6, color: ink)),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: paper, surfaceTintColor: Colors.transparent),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontFamily: 'ShipporiMincho', fontSize: 18, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );

/// iPad でも間延びしない幅に収める。
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
        ),
      );
}

/// 水彩の絵。下のふちが紙に溶ける。
class ArtHeader extends StatelessWidget {
  const ArtHeader(this.art, {super.key, required this.height, this.child});
  final String art;
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height.roundToDouble(), // 端数があると、下のふちに線が出る
        child: Stack(fit: StackFit.expand, children: [
          Image.asset(artPath(art), fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [.6, .86, 1],
                colors: [Color(0x00faf6ea), Color(0xaafaf6ea), paper],
              ),
            ),
          ),
          ?child,
        ]),
      );
}

/// 画面の上の細い帯。
class StatusBar extends StatelessWidget {
  const StatusBar(this.items, {super.key, this.end});
  final List<String> items;
  final Widget? end;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xff264a38),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Row(children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(children: [
                      for (final (i, t) in items.indexed) Padding(padding: const EdgeInsets.only(right: 14), child: Text(t, style: bold(i == 0 ? 16 : 13.5, Colors.white))),
                    ]),
                  ),
                ),
                ?end,
              ]),
            ),
          ),
        ),
      );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.selected = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
  });
  final Widget child;
  final bool selected;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding, child: child);
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), boxShadow: _shadow),
        child: Material(
          color: selected ? leaf : card,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: selected ? turf : line, width: selected ? 2 : 1),
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: onTap == null ? body : InkWell(onTap: onTap, child: body),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, this.color, {super.key});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
        decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: bold(12, color)),
      );
}

/// 能力の帯。数字は出さない。[from] があれば、伸びた分だけ色を変える。
class Meter extends StatelessWidget {
  const Meter(this.value, {super.key, this.from});
  final int value;
  final int? from;

  static Widget _bar(int v, Color color) =>
      FractionallySizedBox(widthFactor: (v / 97).clamp(0, 1), child: ColoredBox(color: color, child: const SizedBox.expand()));

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 7,
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xffe9e2cd))),
            _bar(value, from == null ? turf : const Color(0xffe0a93a)),
            if (from != null) _bar(from!, turf),
          ]),
        ),
      );
}

/// 丸の並び。[on] 個だけ塗る。
class Dots extends StatelessWidget {
  const Dots(this.on, this.total, {super.key, this.color = turf, this.size = 9});
  final int on, total;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < total; i++)
          Container(
            width: size,
            height: size,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(shape: BoxShape.circle, color: i < on ? color : null, border: Border.all(color: color, width: 1.3)),
          ),
      ]);
}

class Portrait extends StatelessWidget {
  const Portrait(this.art, {super.key, this.size = 56});
  final String art;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: _shadow,
          image: DecorationImage(image: AssetImage(artPath(art)), fit: BoxFit.cover),
        ),
      );
}
