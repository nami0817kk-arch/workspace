import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/club.dart';
import '../models/look.dart';
import 'club_identity.dart';

/// 選手の似顔。
///
/// **Gemini で描いた下絵を、色分けの層で持つ**（1.5.0）。髪型ごとに2枚
/// （`<髪型>_a.webp` の R=肌・G=髪・B=シャツ、`_b.webp` の R=襟・G=線）。
/// それぞれのチャンネルを透明度として取り出し、肌・髪の色・クラブの色で
/// 染める。だから**移籍すると着ているものも変わる**（以前その場で描いていた
/// のと同じ性質）。素材は髪型6つ × 2枚で、色は保存した番号から引く。
///
/// **実在の人物を思わせる要素は入れない。** 下絵は架空の顔で、文字も印も無い。
class PlayerPortrait extends StatelessWidget {
  const PlayerPortrait({
    super.key,
    required this.look,
    this.club,
    this.squadNumber = 0,
    this.size = 72,
    this.backdrop,
  });

  final PlayerLook look;

  /// 着ているクラブ。無ければ落ち着いた色で描く。
  final Club? club;

  /// 胸に入る番号。0 なら入れない。
  final int squadNumber;

  final double size;

  /// 似顔の背。**色の付いた帯の上に置くときは、呼ぶ側が渡す。**
  /// 既定（テーマの色）のままだと、額の中の似顔が明暗で反転して、
  /// 同じ選手が明るいテーマと暗いテーマで別人の色を着る。
  final Color? backdrop;

  /// 線の色。どの背の上でも読める墨。
  static const ink = Color(0xFF1F1D1A);

  static String layerA(HairStyle hair) => 'assets/art/face/${hair.name}_a.webp';
  static String layerB(HairStyle hair) => 'assets/art/face/${hair.name}_b.webp';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final identity = club == null ? null : ClubIdentity.of(club!);
    final kit = identity?.primary ?? theme.colorScheme.primary;
    final trim = identity?.secondary ?? theme.colorScheme.onPrimary;
    final striped = identity?.striped ?? false;
    final skin = Color(PlayerLook.skinTones[look.skin]);
    final hair = Color(PlayerLook.hairColors[look.hairColor]);
    final a = layerA(look.hair);
    final b = layerB(look.hair);

    Widget shirt = _layer(a, 2, striped ? Colors.white : kit);
    if (striped) {
      // 縞はシャツの型の中にだけ引く。
      shirt = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (rect) => LinearGradient(
          colors: [
            kit,
            kit,
            Color.lerp(kit, trim, 0.55)!,
            Color.lerp(kit, trim, 0.55)!,
          ],
          stops: const [0.0, 0.5, 0.5, 1.0],
          tileMode: TileMode.repeated,
        ).createShader(Rect.fromLTWH(0, 0, rect.width * 0.2, rect.height)),
        child: shirt,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _BackdropPainter(
                backdrop ?? theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            shirt,
            _layer(a, 0, skin),
            _layer(a, 1, hair),
            _layer(b, 0, trim),
            _layer(b, 1, ink),
            if (squadNumber > 0)
              CustomPaint(
                painter: _NumberPainter(
                  squadNumber,
                  trim,
                  theme.textTheme.bodyMedium?.fontFamily,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// [asset] の [channel]（0=R, 1=G, 2=B）を透明度にして [color] で塗る。
  Widget _layer(String asset, int channel, Color color) => ColorFiltered(
    colorFilter: ColorFilter.matrix(channelMatrix(channel, color)),
    child: Image.asset(
      asset,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      gaplessPlayback: true,
      // 絵が読めなくても画面は壊さない（背だけが残る）。
      errorBuilder: (context, error, stack) => const SizedBox.shrink(),
    ),
  );

  /// 1つのチャンネルを透明度にして、色を1色に置き換える行列。
  static List<double> channelMatrix(int channel, Color color) {
    final pick = [0.0, 0.0, 0.0]..[channel] = color.a;
    return [
      0, 0, 0, 0, color.r * 255, //
      0, 0, 0, 0, color.g * 255,
      0, 0, 0, 0, color.b * 255,
      pick[0], pick[1], pick[2], 0, 0,
    ];
  }
}

/// 背。**点光源にする**——上下のグラデーションだけだと壁紙に見える。
class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.backdrop);

  final Color backdrop;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(s * 0.30, s * 0.16),
          s * 1.05,
          [
            Color.lerp(backdrop, Colors.white, 0.45)!,
            backdrop,
            Color.lerp(backdrop, Colors.black, 0.22)!,
          ],
          const [0.0, 0.55, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.backdrop != backdrop;
}

/// 背番号。胸の右に小さく。
class _NumberPainter extends CustomPainter {
  _NumberPainter(this.number, this.color, this.fontFamily);

  final int number;
  final Color color;

  /// **テーマの書体から取る。** 素の `TextStyle` は同梱フォントに乗らず、豆腐になる。
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final painter = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(
          color: color,
          fontFamily: fontFamily,
          fontSize: s * 0.16,
          fontWeight: FontWeight.w700,
          height: 1,
          shadows: const [Shadow(color: Color(0x66000000), blurRadius: 2)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(s * 0.70 - painter.width / 2, s * 0.80 - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_NumberPainter old) =>
      old.number != number ||
      old.color != color ||
      old.fontFamily != fontFamily;
}
