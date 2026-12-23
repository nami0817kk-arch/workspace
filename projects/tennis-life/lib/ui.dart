import 'package:flutter/material.dart';

const inkColor = Color(0xff14212e), subColor = Color(0xff526273), lineColor = Color(0xffcdd7e0);
const blueColor = Color(0xff1f5f9e), redColor = Color(0xffa4492a);

/// iPad でも間延びしない幅に収める。
Widget page(Widget child) => Scaffold(
      body: SafeArea(
        child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child)),
      ),
    );

TextStyle bold(double size, [Color color = inkColor]) => TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.35);

class Tile extends StatelessWidget {
  const Tile({super.key, required this.title, required this.note, this.trailing, this.selected = false, this.onTap});
  final String title, note;
  final Widget? trailing;
  final bool selected;

  /// null なら選べない。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          button: true,
          selected: selected,
          enabled: onTap != null,
          child: Material(
            color: selected
                ? const Color(0xffe3eef9)
                : onTap == null
                    ? const Color(0xffe9eef2)
                    : Colors.white,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: selected ? blueColor : lineColor, width: selected ? 2 : 1),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: bold(16, onTap == null ? subColor : inkColor)),
                      Text(note, style: const TextStyle(fontSize: 13, color: subColor, height: 1.4)),
                    ]),
                  ),
                  if (trailing != null) ...[const SizedBox(width: 10), trailing!],
                ]),
              ),
            ),
          ),
        ),
      );
}

class NextButton extends StatelessWidget {
  const NextButton(this.label, this.onPressed, {super.key});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      FilledButton(onPressed: onPressed, child: Text(label, textAlign: TextAlign.center, style: bold(17, Colors.white)));
}
