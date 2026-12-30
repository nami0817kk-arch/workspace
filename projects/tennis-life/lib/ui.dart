import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'game/tactic.dart';
import 'cast.dart';
import 'l10n.dart';

const inkColor = Color(0xff10202f), subColor = Color(0xff4c5d6c), lineColor = Color(0xffcfdce7);
const paperColor = Color(0xffeef4f9), deepColor = Color(0xff0d2f4f), sunColor = Color(0xffffd84a);
const blueColor = Color(0xff1669ae), redColor = Color(0xffb93a24);

/// 絵の名前。起動のときにまとめて読み込む。
final artNames = [
  'cover', 'hard', 'clay', 'grass', 'indoor', 'reach', 'serve', 'win', 'practice', 'trainer', 'phone', 'deal', //
  'mira', 'dante', 'yuna', 'rival', 'foe_ready', //
  'home', 'impact', 'smash', 'volley', 'back', 'run', 'fist', 'slump', 'noa', 'eyes', 'shoe', 'line',
  // 女子の世界
  'w_reach', 'w_serve', 'w_win', 'w_practice', 'w_trainer', 'w_phone', 'w_rival', 'w_home', 'w_impact', 'w_smash', 'w_volley', 'w_back', 'w_run', 'w_fist', 'w_slump', 'w_noa', 'w_eyes',
  ...castArt, ...kitArt, ...heroArt, ...placeArt,
  // 予定の画面の、土地の絵（3D の会場を写したもの）
  'cal_home', 'cal_altitude', 'cal_heat', 'cal_wind', 'cal_indoor', for (final l in ['field', 'tour', 'city']) for (final s in Surface.values) 'cal_${l}_${s.name}',
  // オフの札（3D の場面を小さく写したもの）
  for (final w in ['', 'w_']) for (final n in ['rest', 'trip', 'back', 'clay', 'grass', 'camp', 'hobby']) '${w}off_$n',
];
String artPath(String name) => 'assets/art/$name.webp';

/// 大会の景色。
String courtArt(Surface s, Trait? t) => t == Trait.indoor ? 'indoor' : s.name;

/// 大きな会場に立つ絵。
String get stageArt => herTour ? 'indoor' : 'cover';

/// 主人公が子どもか。女子かどうかは [herTour]。[peerAge] は、相手も若い17歳まで。
bool kidLook = false, peerAge = false;

/// 主人公の年ごろ。24歳から2、33歳から3。`dressAs` が決める。
int heroAge = 1;

/// 主人公や相手が写っている絵のうち、女子の絵があるもの。
const _hers = {'home', 'impact', 'smash', 'volley', 'back', 'run', 'fist', 'slump', 'noa', 'rival', 'eyes', 'reach', 'serve', 'win', 'practice', 'phone', 'trainer', 'off_rest', 'off_trip', 'off_back', 'off_clay', 'off_grass', 'off_camp', 'off_hobby'};

/// 打つ・走る・喜ぶ場面で、子どもの頃は壁打ちの絵にするもの。
const _kids = {'home', 'impact', 'smash', 'volley', 'back', 'run', 'fist', 'noa', 'practice', 'serve'};

/// いまの主人公に合う絵。子どもの絵が無いものは、人の写っていない絵にする。
String lookArt(String name) => !_hers.contains(name)
    ? name
    : kidLook && !herTour && _kids.contains(name)
    ? 'kid_wall'
    : kidLook
        ? const {'run', 'noa', 'trainer', 'eyes', 'practice'}.contains(name) ? 'shoe' : 'line'
        : herTour
            ? 'w_$name'
            : name;

Widget art(String name, {BoxFit fit = BoxFit.cover, Alignment alignment = Alignment.center}) {
  final file = lookArt(name);
  final whole = Image.asset(artPath(file), fit: fit, alignment: alignment, gaplessPlayback: true, excludeFromSemantics: true);
  return dyed.contains(file) ? Stack(fit: StackFit.passthrough, children: [whole, ...kitOn(file, fit: fit, alignment: alignment)]) : whole;
}

/// 服とラケットの色（`kitOf`）。3D と絵が同じ色になるよう、`dressAs` が決める。
Map<String, Object> kitLook = const {};

/// 服の色が変わる絵。重ね絵は tool/cast/kit.py が作る。
const _dyed = ['home', 'slump', 'fist', 'impact', 'smash', 'volley', 'back', 'run'];
final dyed = {for (final n in _dyed) ...[n, 'w_$n'], ...heroCuts, 'p_kid'};
List<String> _partsOf(String file) => ['shirt', 'shorts', if (file != 'p_kid') 'trim', if (!file.contains(RegExp('run|cup'))) 'frame']; // 走る絵と、優勝杯を持つ絵にラケットは無い
List<String> kitNames(String file) => [for (final p in _partsOf(file)) 'kit_${file}_$p'];
final kitArt = [for (final n in _dyed) ...[...kitNames(n), ...kitNames('w_$n')]];

/// 絵の上に重ねる、選んだ色の服とラケット。
List<Widget> kitOn(String file, {BoxFit fit = BoxFit.fill, Alignment alignment = Alignment.center}) => [
      if (dyed.contains(file))
        for (final p in _partsOf(file))
          if (kitLook[p] case final int c)
            Image.asset(artPath('kit_${file}_$p'), fit: fit, alignment: alignment, color: Color(0xff000000 | c), colorBlendMode: BlendMode.modulate, gaplessPlayback: true, excludeFromSemantics: true),
    ];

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
        backgroundColor: paperColor,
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

/// 絵を全面に敷く画面。[top] は上、[bottom] は下に寄せ、入りきらなければ流せる。[fixed] は流れない下のボタン。
Widget poster({Key? key, required List<Widget> back, Widget? top, required List<Widget> bottom, Widget? fixed}) => AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deepColor,
        body: Stack(children: [
          for (final b in back) Positioned.fill(child: b),
          SafeArea(
            child: Column(children: [
              if (top != null) narrow(Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: top)),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SingleChildScrollView(
                    key: key,
                    child: narrow(Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                      child: DefaultTextStyle.merge(
                        style: const TextStyle(color: Colors.white),
                        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: bottom),
                      ),
                    )),
                  ),
                ),
              ),
              if (fixed != null) narrow(Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 10), child: fixed)),
            ]),
          ),
        ]),
      ),
    );

/// 3D の上の白い字に付ける影。
const inkShadow = [Shadow(color: Color(0xe60b2239), blurRadius: 8)];

/// 下へ向かって [color] に沈める。
Widget sink(Color color, double from, double to) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0), color], stops: [from, to]),
      ),
    );

/// 上の白い字を読めるように、画面の上を暗くする。
Widget shade(double to) => RotatedBox(quarterTurns: 2, child: sink(const Color(0xd9071a2c), 1 - to, 1));

/// 斜めに切った形。ボタンと大きな札に使う。
class Slant extends OutlinedBorder {
  const Slant([this.cut = 14]);
  final double cut;

  @override
  Path getOuterPath(Rect r, {TextDirection? textDirection}) =>
      Path()..addPolygon([r.topLeft + Offset(cut, 0), r.topRight, r.bottomRight - Offset(cut, 0), r.bottomLeft], true);
  @override
  Path getInnerPath(Rect r, {TextDirection? textDirection}) => getOuterPath(r);
  @override
  void paint(Canvas canvas, Rect r, {TextDirection? textDirection}) {}
  @override
  Slant copyWith({BorderSide? side}) => this;
  @override
  Slant scale(double t) => Slant(cut * t);
}

/// 絵の上に置く、丸い戻るボタン。
class RoundBack extends StatelessWidget {
  const RoundBack(this.onTap, {super.key});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        style: IconButton.styleFrom(backgroundColor: const Color(0x8c0a1e32), minimumSize: const Size.square(46)),
        tooltip: tr('戻る', 'Back'),
        onPressed: onTap,
        icon: const Icon(Icons.chevron_left, color: Colors.white, size: 30),
      );
}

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
              colors: [Color(0x9910202f), Color(0x0010202f), Color(0x2210202f), Color(0xe610202f)],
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
              borderRadius: BorderRadius.circular(3),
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
                    decoration: BoxDecoration(border: Border.all(color: sunColor, width: 4), borderRadius: BorderRadius.circular(3)),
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
                colors: off ? const [Color(0xb310202f), Color(0xcc10202f)] : const [Color(0x0010202f), Color(0x1a10202f), Color(0xcc10202f), Color(0xf010202f)],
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
/// 手帳に残した、前に戦った相手のこと。
String noteText(Opponent foe, Note n) => tr('手帳：ふだんは「${foe.usual.label}」、${foe.weak.label}が弱い。前は「${n.$1.label}」で${n.$2}本中${n.$3}点',
    'Notes: usually ${foe.usual.label}, weak ${'${foe.weak.label}'.toLowerCase()}. Last time ${n.$1.label} won ${n.$3} of ${n.$2}');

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
            decoration: BoxDecoration(color: known.contains(h) ? Colors.white : const Color(0x33ffffff), borderRadius: BorderRadius.circular(2)),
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
