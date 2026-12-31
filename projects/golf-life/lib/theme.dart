import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import 'game/life.dart';
import 'text.dart';
import 'wrap.dart';

const paper = Color(0xfffaf6ea), card = Color(0xfffffdf7), ink = Color(0xff24352b), sub = Color(0xff667163), line = Color(0xffe2dac3);
const turf = Color(0xff3b7545), leaf = Color(0xffe6f0d3), gold = Color(0xff96680f), clay = Color(0xffb3402c), navy = Color(0xff2c4566);

/// 見出しの明朝。
TextStyle title(double size, [Color color = ink]) =>
    TextStyle(fontFamily: 'ShipporiMincho', fontSize: size, fontWeight: FontWeight.w800, color: color, height: 1.35);
TextStyle bold(double size, [Color color = ink]) => TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.35);
const small = TextStyle(fontSize: 13, color: sub, height: 1.4);
const _shadow = [BoxShadow(color: Color(0x1f5a4a20), blurRadius: 10, offset: Offset(0, 3))];

String artPath(String name) => 'assets/art/$name.webp';

/// 女子の主人公のときに、絵も女子のものへ替える名前。
const _girls = {'child', 'lesson', 'home', 'win', 'walk', 'bench', 'dawn', 'autumn', 'spring', 'summer', 'winter', 'rival', 'amano', 'kurose', 'halldor', 'ortega', 'moreau', 'grad', 'caddie', 'pass', 'farewell', 'heir', 'hero'};
/// 季節の練習場の絵。何も付かないものは子どもの姿なので、男子は大人の姿の _m を使う。
const _seasons = {'spring', 'summer', 'autumn', 'winter'};
String artOf(String name, bool female) => female && _girls.contains(name) ? '${name}_f' : !female && _seasons.contains(name) ? '${name}_m' : name;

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
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundBuilder: (_, states, child) => states.contains(WidgetState.disabled)
              ? ColoredBox(color: const Color(0xffdcd8c8), child: child)
              : Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x55ffffff), width: 1.5),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: states.contains(WidgetState.pressed) ? const [Color(0xff2f6439), Color(0xff285631)] : const [Color(0xff4f9159), Color(0xff2f6439)],
                    ),
                  ),
                  child: child,
                ),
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
  const ArtHeader(this.art, {super.key, this.height, this.child});
  final String art;
  final double? height; // 無ければ、もらった場所いっぱい
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height?.roundToDouble(), // 端数があると、下のふちに線が出る
        child: Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
          // studio の真ん中は網だけなので、クラブの並ぶ左を見せる
          Image.asset(artPath(art), fit: BoxFit.cover, alignment: art == 'studio' ? const Alignment(-.95, 0) : Alignment.center, excludeFromSemantics: true, gaplessPlayback: true),
          const Positioned.fill(
            bottom: -2, // 端数の高さでも、絵のふちに線が出ないように
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [.62, .88, .985],
                  colors: [Color(0x00faf6ea), Color(0xaafaf6ea), paper],
                ),
              ),
            ),
          ),
          ?child,
        ]),
      );
}

/// 画面の上の細い帯。[walked] は、ここまで歩いた人生の割合（下のふちの金の線）。
class StatusBar extends StatelessWidget {
  const StatusBar(this.items, {super.key, this.end, this.walked});
  final double? walked;
  final List<String> items;
  final Widget? end;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xff1f4231), Color(0xff2d5842)])),
        child: SafeArea(
          bottom: false,
          child: Container(
            foregroundDecoration: walked == null ? null : _Walked(walked!),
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
          child: onTap == null
              ? body
              : InkWell(
                  onTap: onTap,
                  child: Ink(decoration: BoxDecoration(gradient: selected ? null : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [card, Color(0xfff6f0dd)])), child: body),
                ),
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

/// 力の帯。[from] があれば、伸びた分だけ色を変える。
class Meter extends StatelessWidget {
  const Meter(this.value, {super.key, this.from, this.color = turf});
  final Color color;
  final int value;
  final int? from;

  static Widget _bar(int v, Color color) =>
      FractionallySizedBox(widthFactor: (v / 97).clamp(0, 1), child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(color, Colors.white, .35)!, color])), child: const SizedBox.expand()));

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: SizedBox(
          height: 9,
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xffe9e2cd))),
            _bar(value, from == null ? color : const Color(0xffe0a93a)),
            if (from != null) _bar(from!, turf),
          ]),
        ),
      );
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
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: _shadow,
          image: DecorationImage(image: AssetImage(artPath(art)), fit: BoxFit.cover),
        ),
      );
}

class _Walked extends Decoration {
  const _Walked(this.part);
  final double part;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _WalkedPainter(part);
}

class _WalkedPainter extends BoxPainter {
  _WalkedPainter(this.part);
  final double part;

  @override
  void paint(Canvas c, Offset o, ImageConfiguration configuration) {
    final s = configuration.size!, y = o.dy + s.height - 1.5;
    c
      ..drawRect(Rect.fromLTWH(o.dx, y - 1.5, s.width, 3), Paint()..color = const Color(0x33ffffff))
      ..drawRect(Rect.fromLTWH(o.dx, y - 1.5, s.width * part, 3), Paint()..color = const Color(0xffe9b94a))
      ..drawCircle(Offset(o.dx + (s.width * part).clamp(4, s.width - 4), y), 4, Paint()..color = const Color(0xffffe6a3));
  }
}

/// 力の段。F から S まで、上がるほど濃い色になる。
class GradeBadge extends StatelessWidget {
  const GradeBadge(this.mark, this.grade, {super.key, this.size = 24});
  final String mark;
  final int grade;
  final double size;
  static const _colors = [Color(0xff8b938a), Color(0xff6f8a78), Color(0xff4d8a56), Color(0xff2e7fa0), Color(0xff4457a8), Color(0xffa8437c), Color(0xffc98a12)];

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .28),
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(_colors[grade], Colors.white, .28)!, _colors[grade]]),
        ),
        child: Text(mark, textScaler: TextScaler.noScaling, style: bold(size * .66, Colors.white).copyWith(height: 1.1)),
      );
}

/// 持ち物の枠（game/gear.dart の slot）の絵。
int markOf(int slot) => const [3, 3, 4, 4, 5, 7, 8, 9][slot];

/// 力とクラブの小さな絵。0〜2 は力（飛距離・間合い・回転）、3〜5 はクラブ（木・鉄・パター）、6 は必殺技、7 ボール、8 手袋、9 練習道具。
class Mark extends StatelessWidget {
  const Mark(this.kind, {super.key, this.size = 40});
  final int kind;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarkPainter(kind));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.kind);
  final int kind;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 40);
    Paint pen(Color color, double w) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final face = kind == 6 ? const [Color(0xffffc65c), Color(0xffe0701f)] : kind < 3 ? const [Color(0xff5c9d66), Color(0xff2f6439)] : const [Color(0xfff1f4e6), Color(0xffd3dfc4)];
    c.drawCircle(const Offset(20, 20), 20, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: face).createShader(const Rect.fromLTWH(0, 0, 40, 40)));
    final white = pen(Colors.white, 2.6), steel = pen(const Color(0xff7f8d94), 2.4), ball = Paint()..color = Colors.white;
    switch (kind) {
      case 0: // 高く遠くへ
        c
          ..drawPath(Path()..moveTo(7, 28)..quadraticBezierTo(18, 3, 30, 19), white)
          ..drawCircle(const Offset(31, 21), 4, ball)
          ..drawLine(const Offset(9, 32), const Offset(31, 32), pen(const Color(0x99ffffff), 2));
      case 1: // 輪が重なる
        c
          ..drawCircle(const Offset(20, 20), 12, white)
          ..drawCircle(const Offset(20, 20), 7, pen(const Color(0xffffd84a), 2.6))
          ..drawCircle(const Offset(20, 20), 2.4, ball);
      case 2: // 球が回る
        c
          ..drawCircle(const Offset(20, 20), 5.5, ball)
          ..drawArc(const Rect.fromLTRB(9, 9, 31, 31), -.5, 4.6, false, white)
          ..drawPath(Path()..moveTo(29, 9)..lineTo(30, 15.5)..lineTo(23.5, 15), white);
      case 3:
        c
          ..drawLine(const Offset(29, 6), const Offset(23, 25), steel)
          ..drawPath(Path()..moveTo(24, 23)..cubicTo(28, 26, 27, 32, 22, 33)..cubicTo(15, 35, 9, 33, 8, 29)..cubicTo(8, 24, 16, 21, 24, 23), Paint()..color = const Color(0xffb5322a))
          ..drawArc(const Rect.fromLTRB(11, 24, 23, 32), 3.6, 1.6, false, pen(const Color(0xffffb3a8), 1.4));
      case 4:
        final head = Path()..moveTo(26, 23)..lineTo(24, 32)..cubicTo(18, 35, 12, 34, 9, 32)..cubicTo(8, 27, 10, 23, 14, 21)..close();
        c
          ..drawLine(const Offset(29, 6), const Offset(25, 24), steel)
          ..drawPath(head, Paint()..color = const Color(0xffc3ced5))
          ..drawPath(head, pen(const Color(0xff6b7a84), 1.2))
          ..drawLine(const Offset(13, 27), const Offset(23, 27), pen(const Color(0xff87969f), 1.2))
          ..drawLine(const Offset(13, 30), const Offset(22, 30), pen(const Color(0xff87969f), 1.2));
      case 5:
        c
          ..drawLine(const Offset(20, 6), const Offset(20, 27), steel)
          ..drawRRect(RRect.fromLTRBR(8, 25, 32, 32, const Radius.circular(2.6)), Paint()..color = const Color(0xff50616a))
          ..drawLine(const Offset(20, 26), const Offset(20, 31), pen(Colors.white, 1.8));
      case 7:
        c
          ..drawCircle(const Offset(20, 20), 11, ball)
          ..drawCircle(const Offset(20, 20), 11, pen(const Color(0xff9aa79a), 1.4));
        for (final o in const [Offset(16, 16), Offset(23, 15), Offset(19, 21), Offset(26, 21), Offset(14, 23), Offset(22, 27)]) {
          c.drawCircle(o, 1.3, Paint()..color = const Color(0xffb9c4b6));
        }
      case 8:
        final palm = pen(const Color(0xff4b6f9c), 5);
        c.drawRRect(RRect.fromLTRBR(12, 18, 27, 33, const Radius.circular(5)), Paint()..color = const Color(0xff4b6f9c));
        for (final (x, y) in const [(14.5, 10.0), (19.5, 8.0), (24.5, 10.0)]) {
          c.drawLine(Offset(x, 20), Offset(x, y), palm);
        }
        c
          ..drawLine(const Offset(27, 25), const Offset(32, 19), palm)
          ..drawLine(const Offset(13, 29), const Offset(26, 29), pen(Colors.white, 1.8));
      case 9:
        c
          ..drawCircle(const Offset(20, 20), 12, Paint()..color = const Color(0xffb5322a))
          ..drawCircle(const Offset(20, 20), 8, ball)
          ..drawCircle(const Offset(20, 20), 4, Paint()..color = const Color(0xffb5322a));
      default: // 光る星
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final a = -pi / 2 + i * pi / 5, r = i.isEven ? 13.0 : 5.8, p = Offset(20 + cos(a) * r, 20.5 + sin(a) * r);
          i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        c.drawPath(star..close(), Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.kind != kind;
}

/// 家の歩み。1代目から今の人まで、1代に1つ。
class FamilyLines extends StatelessWidget {
  const FamilyLines(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(familyHeading, style: title(20)),
        const Rule(),
        for (final (i, e) in [...life.elders, life.story].indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              SizedBox(width: 52, child: Text(genLabel(life.gen - life.elders.length + i), style: small)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.name, style: bold(15)),
                  if (e.title case final t?) Text(t, style: bold(14, gold)),
                  Text(familyLine(e.wins, e.cups, e.won, e.lost), style: small),
                ]),
              ),
            ]),
          ),
      ]);
}

/// 見出しの下の、金の細い線。
class Rule extends StatelessWidget {
  const Rule({super.key});

  @override
  Widget build(BuildContext context) => Container(
        height: 2,
        margin: const EdgeInsets.only(top: 5, bottom: 9),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xffd0a13a), Color(0x00d0a13a)])),
      );
}
