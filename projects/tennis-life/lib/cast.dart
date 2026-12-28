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

/// 主人公の、時期ごとの姿とまぶたの場所。数字は tool/cast/pose.py が出す。大会の前（calm）は目を閉じている。
const _lids = <String, Rect>{
  'good': Rect.fromLTRB(0.4193, 0.3125, 0.5780, 0.3571),
  'cup': Rect.fromLTRB(0.4193, 0.2857, 0.5780, 0.3318),
  'w_good': Rect.fromLTRB(0.4140, 0.2805, 0.5820, 0.3244),
  'w_cup': Rect.fromLTRB(0.4193, 0.2448, 0.5913, 0.2865),
  'home2': Rect.fromLTRB(0.4272, 0.2879, 0.5780, 0.3318),
  'good2': Rect.fromLTRB(0.4193, 0.2991, 0.5780, 0.3423),
  'cup2': Rect.fromLTRB(0.4101, 0.2805, 0.5714, 0.3244),
  'w_home2': Rect.fromLTRB(0.4193, 0.2693, 0.5913, 0.3147),
  'w_good2': Rect.fromLTRB(0.4299, 0.2842, 0.5952, 0.3296),
  'w_cup2': Rect.fromLTRB(0.4193, 0.2455, 0.5886, 0.2902),
  'home3': Rect.fromLTRB(0.4233, 0.2917, 0.5780, 0.3348),
  'good3': Rect.fromLTRB(0.4193, 0.2991, 0.5780, 0.3423),
  'cup3': Rect.fromLTRB(0.4127, 0.2619, 0.5714, 0.3073),
  'w_home3': Rect.fromLTRB(0.4167, 0.2530, 0.5913, 0.2961),
  'w_good3': Rect.fromLTRB(0.4140, 0.2708, 0.5794, 0.3147),
  'w_cup3': Rect.fromLTRB(0.4140, 0.2448, 0.5913, 0.2872),
};
const _calmEyes = {'calm': .353, 'calm2': .320, 'calm3': .325, 'w_calm': .305, 'w_calm2': .3125, 'w_calm3': .301};

/// 立ち姿 [pose] の、いまの性別と年ごろの絵。沈んだ姿は年ごろで分けていない。
String heroFile(String pose) => '${herTour ? 'w_' : ''}$pose${heroAge > 1 && pose != 'slump' ? heroAge : ''}';
const heroPoses = ['home', 'good', 'calm', 'cup'];
final heroCuts = [..._lids.keys, ..._calmEyes.keys];
List<String> _heroFiles(String n) => ['cut_$n', if (_lids.containsKey(n)) 'cut_${n}_shut', ...kitNames(n)];
final heroArt = [for (final n in heroCuts) ..._heroFiles(n)];

/// いまの主人公の姿だけ。全部を起動のときに読むと重い。
List<String> get heroNow => [for (final p in heroPoses) if (heroCuts.contains(heroFile(p))) ..._heroFiles(heroFile(p))];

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
List<Widget> heroAt(Map<String, Object> scene, Widget still) => kidLook
    ? [Backdrop(scene, still: still)]
    : [
        Backdrop({...scene, 'bare': true}, still: art('court')),
        Figure.hero(_poseOf(scene), mood: '${scene['mood']}'),
      ];

/// 3D の姿の名前を、絵の立ち姿に替える。4大大会の前（`eve`）は、疲れても沈んでもいなければ目を閉じて集中する。
String _poseOf(Map<String, Object> scene) => switch (scene['pose']) {
      'fist' => 'cup',
      'tired' || 'slump' => 'slump',
      _ when scene['mood'] == 'focus' && (scene['venue'] as Map)['eve'] == true => 'calm',
      'carry' when scene['mood'] == 'joy' => 'good',
      _ => 'home',
    };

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
  const Figure(this.who, {super.key, this.mood = 'warm', this.near = false}) : hero = false;

  /// 主人公。[who] は立ち姿（[heroPoses] と slump）。
  const Figure.hero(this.who, {super.key, this.mood = 'focus'}) : hero = true, near = false;
  final String who, mood;
  final bool near, hero;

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
    final name = widget.hero ? heroFile(widget.who) : _file(widget.who);
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        // 主人公は腰から上が、話す人は胸から上が、字の上に来る
        final Rect at;
        if (widget.hero) {
          final tall = h * (widget.who == 'slump' ? 1.0 : 1.12), wide = tall * 756 / 1344;
          final head = switch (name) { 'home' => .315, 'w_home' => .2, _ => widget.who == 'slump' ? .09 : (_lids[name]?.center.dy ?? _calmEyes[name]!) - (herTour ? .107 : .09) };
          at = Rect.fromLTWH((w - wide) / 2, h * .34 - tall * head, wide, tall);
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
    final face = _faces[name] ?? _lids[name], mood = _moodOf(widget.mood);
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
            if (_faces.containsKey(name)) AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: SizedBox.expand(key: ValueKey(mood), child: _image('cut_${name}_${_moods.contains(mood) ? mood : 'warm'}'))),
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
