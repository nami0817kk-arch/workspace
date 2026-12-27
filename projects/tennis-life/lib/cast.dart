import 'dart:math';

import 'package:flutter/material.dart';

import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 絵で立つ人と、表情を重ねる顔の場所。数字は tool/cast/cast.py が出す。
const _faces = <String, Rect>{
  'mira': Rect.fromLTRB(0.3133, 0.3494, 0.6124, 0.6225),
  'rival': Rect.fromLTRB(0.2892, 0.3775, 0.6145, 0.6406),
  'w_rival': Rect.fromLTRB(0.2892, 0.3795, 0.6185, 0.6426),
  'yuna': Rect.fromLTRB(0.2711, 0.3715, 0.6024, 0.6566),
  'home': Rect.fromLTRB(0.4325, 0.3891, 0.5648, 0.4464),
  'w_home': Rect.fromLTRB(0.4220, 0.2902, 0.5714, 0.3497),
};

/// 重ねる表情。`shut` はまばたき。
const _moods = ['warm', 'focus', 'worry', 'surprise', 'joy'];

final castArt = [
  'court', 'cut_slump', 'cut_w_slump',
  for (final n in _faces.keys) ...['cut_$n', 'cut_${n}_shut', for (final m in _moods) 'cut_${n}_$m'],
];

String _file(String who) => switch (who) { 'noa' => herTour ? 'w_rival' : 'rival', _ => who };

/// 近くで映るとき、絵がある人か。子どもの頃の絵はまだ無いので、その間は 3D のまま。
bool painted(String who) => !kidLook && _faces.containsKey(_file(who));

/// 3D の表情の名前を、絵の表情に替える。
String _moodOf(String mood) => switch (mood) { 'shout' => 'joy', 'regret' => 'worry', 'smile' => 'warm', 'grit' => 'focus', _ => mood };

/// 主人公が立つ場面の後ろ。景色だけを 3D で映し、人は絵で手前に立てる。
/// [high] は、低い画面の本拠地で、顔を順位と札のあいだへ上げる。
List<Widget> heroAt(Map<String, Object> scene, Widget still, {bool high = false}) => kidLook
    ? [Backdrop(scene, still: still)]
    : scene['pose'] == 'fist'
        ? [Push(art('fist', alignment: const Alignment(0, -.6)))]
        : [
            Backdrop({...scene, 'bare': true}, still: art('court')),
            Figure.hero(down: scene['pose'] == 'tired' || scene['pose'] == 'slump', mood: '${scene['mood']}', high: high),
          ];

/// 全面の絵へ、ゆっくり寄っていく。
class Push extends StatelessWidget {
  const Push(this.child, {super.key, this.seconds = 14});
  final Widget child;
  final int seconds;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: TweenAnimationBuilder(
          tween: Tween(begin: 1.0, end: MediaQuery.disableAnimationsOf(context) ? 1.0 : 1.08),
          duration: Duration(seconds: seconds),
          curve: Curves.easeOut,
          builder: (_, t, child) => Transform.scale(scale: t, alignment: const Alignment(0, -.3), child: child),
          child: SizedBox.expand(child: child),
        ),
      );
}

/// 絵の人。息をして、まばたきをする。[near] で顔が近づく。
class Figure extends StatefulWidget {
  const Figure(this.who, {super.key, this.mood = 'warm', this.near = false}) : hero = false, down = false, high = false;
  const Figure.hero({super.key, this.down = false, this.high = false, this.mood = 'focus'}) : who = 'home', hero = true, near = false;
  final String who, mood;
  final bool near, hero, down, high;

  @override
  State<Figure> createState() => _FigureState();
}

class _FigureState extends State<Figure> with SingleTickerProviderStateMixin {
  late final _life = AnimationController(vsync: this, duration: const Duration(seconds: 17));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _life.stop() : _life.repeat();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Widget _image(String name) => Image.asset(artPath(name), fit: BoxFit.fill, gaplessPlayback: true, excludeFromSemantics: true);

  @override
  Widget build(BuildContext context) {
    final name = widget.hero ? '${herTour ? 'w_' : ''}${widget.down ? 'slump' : 'home'}' : _file(widget.who);
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        // 主人公は腰から上が、話す人は胸から上が、字の上に来る
        final Rect at;
        if (widget.hero) {
          final tall = h * (widget.high ? .86 : widget.down ? 1.0 : 1.12), wide = tall * 756 / 1344;
          final head = switch (name) { 'home' => .315, 'w_home' => .2, _ => .09 };
          at = Rect.fromLTWH((w - wide) / 2 + (widget.high ? w * .05 : 0), h * (widget.high ? .14 : .34) - tall * head, wide, tall);
        } else {
          final side = min(w * 1.36, h * .64);
          at = Rect.fromLTWH((w - side) / 2, h * .73 - side, side, side);
        }
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fromRect(
            rect: at,
            child: AnimatedScale(
              scale: widget.near ? 1.14 : 1,
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              alignment: const Alignment(-.08, -.16),
              child: AnimatedBuilder(
                animation: _life,
                builder: (_, child) => Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(1, 1 + .004 * (1 - cos(_life.value * 8 * pi)), 1),
                  child: child,
                ),
                child: _whole(name, at.size),
              ),
            ),
          ),
        ]);
      }),
    );
  }

  Widget _whole(String name, Size size) {
    final face = _faces[name], mood = _moodOf(widget.mood);
    return Stack(fit: StackFit.expand, children: [
      _image('cut_$name'),
      if (widget.hero) ...kitOn(name),
      if (face != null)
        Positioned(
          left: face.left * size.width,
          top: face.top * size.height,
          width: face.width * size.width,
          height: face.height * size.height,
          child: Stack(fit: StackFit.expand, children: [
            AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: SizedBox.expand(key: ValueKey(mood), child: _image('cut_${name}_${_moods.contains(mood) ? mood : 'warm'}'))),
            AnimatedBuilder(
              animation: _life,
              builder: (_, child) => Opacity(opacity: const [.13, .37, .395, .71].any((t) => _life.value > t && _life.value < t + .008) ? 1 : 0, child: child),
              child: _image('cut_${name}_shut'),
            ),
          ]),
        ),
    ]);
  }
}
