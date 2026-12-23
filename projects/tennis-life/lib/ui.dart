import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'l10n.dart';

const inkColor = Color(0xff17232e), subColor = Color(0xff55616d), lineColor = Color(0xffddd5c6);
const creamColor = Color(0xfff4efe6), nightColor = Color(0xff1b1512), sunColor = Color(0xffffd84a);
const blueColor = Color(0xff1f5f9e), redColor = Color(0xffa4492a);

/// 絵の名前。起動のときにまとめて読み込む。
const artNames = [
  'cover', 'hard', 'clay', 'grass', 'indoor', 'reach', 'serve', 'win', 'practice', 'trainer', 'phone', 'deal', //
  'mira', 'dante', 'yuna', 'rival', 'me_ready', 'me_hit', 'foe_ready', 'foe_hit',
];
String artPath(String name) => 'assets/art/$name.webp';

/// 大会の景色。
String courtArt(Surface s, Trait? t) => t == Trait.indoor ? 'indoor' : s.name;

Widget art(String name, {BoxFit fit = BoxFit.cover, Alignment alignment = Alignment.center}) =>
    Image.asset(artPath(name), fit: fit, alignment: alignment, gaplessPlayback: true, excludeFromSemantics: true);

/// 左の端を地の色に溶かす。
Widget fadeLeft(Widget child) => ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const LinearGradient(colors: [Color(0x00000000), Color(0xff000000)], stops: [0, .35]).createShader(r),
      child: child,
    );

/// iPad でも間延びしない幅に収める。
Widget narrow(Widget child) =>
    Align(alignment: Alignment.topCenter, heightFactor: 1, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child));

/// どの画面も同じ骨組み。[top] は固定、[banner] は中身と一緒に流れる絵、[bottom] は下に固定のボタン。
Widget page({Key? key, Widget? top, Widget? banner, required List<Widget> children, List<Widget> bottom = const []}) => AnnotatedRegion(
      value: top == null && banner == null ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: creamColor,
        body: Column(children: [
          ?top,
          Expanded(
            child: SingleChildScrollView(
              key: key,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ?banner,
                SafeArea(
                  top: top == null && banner == null,
                  bottom: bottom.isEmpty,
                  child: narrow(Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                  )),
                ),
              ]),
            ),
          ),
          if (bottom.isNotEmpty)
            SafeArea(
              top: false,
              child: narrow(Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: bottom),
              )),
            ),
        ]),
      ),
    );

TextStyle bold(double size, [Color color = inkColor]) => TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: color, height: 1.35);

/// 順位・点・お金の数字。
TextStyle digits(double size, [Color color = inkColor]) =>
    TextStyle(fontFamily: 'TennisNumber', fontFamilyFallback: const ['TennisText'], fontSize: size, fontWeight: FontWeight.w900, color: color, height: 1.1);

/// 画面の上に敷く絵。下のほうに題を重ねる。
class Scenery extends StatelessWidget {
  const Scenery(this.image, {super.key, required this.title, this.sub, this.status, this.alignment = Alignment.center, this.tall = false});
  final String image, title;
  final String? sub, status;
  final Alignment alignment;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).height, inset = MediaQuery.paddingOf(context).top;
    return Stack(children: [
      Positioned.fill(child: art(image, alignment: alignment)),
      const Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x9917232e), Color(0x0017232e), Color(0x2217232e), Color(0xe617232e)],
              stops: [0, .35, .5, 1],
            ),
          ),
        ),
      ),
      if (status != null) Positioned(top: inset + 10, left: 0, right: 0, child: narrow(_wide(Text(status!, style: bold(14, Colors.white))))),
      Container(
        constraints: BoxConstraints(minHeight: inset + screen * (tall ? .4 : .24)),
        padding: EdgeInsets.only(top: inset + 48, bottom: 14),
        alignment: Alignment.bottomCenter,
        child: narrow(_wide(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: bold(28, Colors.white).copyWith(height: 1.2)),
          if (sub != null) Text(sub!, style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.45)),
        ]))),
      ),
    ]);
  }

  Widget _wide(Widget child) => Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 18), child: child);
}

/// 押せる札の外側。選ぶと黄色い枠と印が付く。
class Pressable extends StatelessWidget {
  const Pressable({super.key, required this.child, this.selected = false, this.color = Colors.white, this.onTap});
  final Widget child;
  final bool selected;
  final Color color;

  /// null なら選べない。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Semantics(
          button: true,
          selected: selected,
          enabled: onTap != null,
          child: Stack(children: [
            Material(
              color: color,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                child,
                Positioned.fill(child: Material(type: MaterialType.transparency, child: InkWell(onTap: onTap))),
              ]),
            ),
            if (selected) ...[
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: sunColor, width: 4), borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const Positioned(
                top: 8,
                right: 8,
                child: IgnorePointer(child: CircleAvatar(radius: 11, backgroundColor: sunColor, child: Icon(Icons.check, size: 16, color: inkColor))),
              ),
            ],
          ]),
        ),
      );
}

/// 文だけの札。
class Tile extends StatelessWidget {
  const Tile({super.key, required this.title, required this.note, this.trailing, this.selected = false, this.onTap});
  final String title, note;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        selected: selected,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: bold(17)),
                Text(note, style: const TextStyle(fontSize: 13, color: subColor, height: 1.4)),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            // 選んだ印と重ならないように
            if (selected) const SizedBox(width: 18),
          ]),
        ),
      );
}

/// 絵を敷いた札。文は下に寄せる。
class ArtTile extends StatelessWidget {
  const ArtTile(this.image, {super.key, required this.title, required this.children, this.x = 0, this.space = 58, this.selected = false, this.onTap});
  final String image, title;
  final List<Widget> children;

  /// 絵の見せる所（-1〜1）と、文の上に空ける高さ。
  final double x, space;
  final bool selected;
  final VoidCallback? onTap;

  static const _gray = ColorFilter.matrix([.3, .5, .2, 0, 0, .3, .5, .2, 0, 0, .3, .5, .2, 0, 0, 0, 0, 0, 1, 0]);

  @override
  Widget build(BuildContext context) {
    final off = onTap == null, picture = art(image, alignment: Alignment(x, -.4));
    return Pressable(
      selected: selected,
      onTap: onTap,
      color: inkColor,
      child: Stack(children: [
        Positioned.fill(child: off ? ColorFiltered(colorFilter: _gray, child: picture) : picture),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: off ? const [Color(0xb317232e), Color(0xcc17232e)] : const [Color(0x0017232e), Color(0x1a17232e), Color(0xcc17232e), Color(0xf017232e)],
                stops: off ? null : const [0, .28, .62, 1],
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16, off ? 12 : space, 16, 12),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.45),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: bold(20, Colors.white)), ...children]),
          ),
        ),
      ]),
    );
  }
}

/// 相手の癖。見抜いていないものは「？」。
class HabitLine extends StatelessWidget {
  const HabitLine(this.habits, this.known, {super.key});
  final List<Habit> habits;
  final Set<Habit> known;

  /// 暗い地の上だけで使う。
  @override
  Widget build(BuildContext context) => Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(tr('相手の癖', 'Their habits'), style: const TextStyle(fontSize: 13, color: Color(0xffd8d2c8))),
        for (final h in habits)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: known.contains(h) ? Colors.white : const Color(0x33ffffff), borderRadius: BorderRadius.circular(4)),
            child: Text(known.contains(h) ? '${h.label}' : tr('？', '?'), style: bold(13, known.contains(h) ? inkColor : Colors.white)),
          ),
      ]);
}

class NextButton extends StatelessWidget {
  const NextButton(this.label, this.onPressed, {super.key});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      FilledButton(onPressed: onPressed, child: Text(label, textAlign: TextAlign.center, style: bold(18, onPressed == null ? subColor : inkColor)));
}

/// 黄色いボタンの下に添える、控えめなほう。
class SideButton extends StatelessWidget {
  const SideButton(this.label, this.onPressed, {super.key, this.color = inkColor});
  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(46)),
        onPressed: onPressed,
        child: Text(label, textAlign: TextAlign.center, style: bold(15, color)),
      );
}
