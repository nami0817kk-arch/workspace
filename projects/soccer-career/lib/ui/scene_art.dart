import 'package:flutter/material.dart';

import '../models/club.dart';
import 'club_identity.dart';

/// 場面の絵（2026-12-04）。
///
/// 絵は Gemini で作った白黒2色の版画風を、`tool/art/make_art.py` で
/// **黒い線だけのアルファの型**に直したもの（`assets/art/`）。
/// 色は持たない。ここでクラブの色に染めるので、**移籍すれば絵の色も変わる**
/// （似顔・選手証・対戦カードと同じく、見た目は `club.id` から生える）。
///
/// - 明るい画面: 生成りの紙に、クラブの色の線。
/// - 暗い画面: クラブの色を明るめにした紙に、墨の線。線を明るくする
///   （ネガにする）と、影絵の人が光って見えて絵が読めなくなった。
///
/// 文字・ロゴ・エンブレム・実在の顔は絵に入れていない（1枚ずつ目で見た。
/// 頼み方は `art_source/README.md`）。
class SceneArt {
  SceneArt._();

  /// 出来事の場面。出来事の ID から引く。
  ///
  /// **全部の出来事に場面がある**ことを `scene_art_test` が見張る。
  /// 出来事を足したら、ここにも足す（README の表も）。
  static const Map<String, List<String>> _scenes = {
    'office': [
      'manager-talk', 'manager-role', 'manager-clash', //
      'promise-weight', 'promise-doubt',
    ],
    'training': [
      'mentor-drill',
      'partner-drill',
      'drill-breakthrough',
      'drill-strain',
      'drill-freekick',
      'push-body',
      'push-notice',
      'tired-choice',
      'competitor-clash',
    ],
    'video': ['drill-video', 'video-night'],
    'locker': [
      'mentor-secret',
      'mentor-limit',
      'mentor-retire',
      'competitor-advice',
      'captain',
      'partner-trust',
      'veteran',
    ],
    'press': ['media', 'fame', 'rival-news'],
    'supporters': ['chant', 'ultras'],
    'night': ['night-out', 'partner-dinner', 'friend', 'rival-meet'],
    'home': ['family', 'sleep', 'dm', 'mental'],
    'clinic': ['kids-clinic', 'charity'],
    'agent': ['agent-plan', 'agent-offer-talk', 'sponsor', 'boots'],
    'rehab': ['competitor-injury', 'injuryFear'],
    'hometown': ['hometown', 'old-coach', 'abroad', 'milestone'],
  };

  static final Map<String, String> _byEvent = {
    for (final e in _scenes.entries)
      for (final id in e.value) id: e.key,
  };

  /// 出来事の絵。場面が無ければ null（出さない）。
  static String? forEvent(String eventId) {
    final scene = _byEvent[eventId];
    return scene == null ? null : 'assets/art/scene/$scene.webp';
  }

  /// 場面の名前の一覧（テスト用）。
  static Iterable<String> get scenes => _scenes.keys;

  /// 拠点の背景（空のスタジアム）。
  static const String ground = 'assets/art/ground.webp';
}

/// 節目の絵。
enum Moment {
  champion,
  promotion,
  transfer,
  callup,
  retire,
  debut;

  String get asset => 'assets/art/moment/$name.webp';
}

/// 紙と線の色。明暗とクラブの色から決める。**新しい色は作らない。**
({Color paper, Color ink}) inkColors(Color club, Brightness brightness) {
  if (brightness == Brightness.dark) {
    return (
      paper: Color.lerp(club, Colors.white, 0.30)!,
      ink: const Color(0xFF171614),
    );
  }
  return (paper: const Color(0xFFF4F1EA), ink: club);
}

/// クラブの色に染めた絵。紙を敷き、その上に線を置く。
class InkArt extends StatelessWidget {
  const InkArt({
    super.key,
    required this.asset,
    required this.club,
    this.aspectRatio = 16 / 9,
    this.alignment = Alignment.center,
    this.borderRadius = BorderRadius.zero,
  });

  final String asset;

  /// 染める色の元。null ならテーマの色（作成画面などクラブが無いとき）。
  final Club? club;

  /// 枠の縦横比。絵は 16:9 で、これより横長なら上下を切る。
  final double aspectRatio;

  /// 切るときにどこを残すか。
  final Alignment alignment;

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = club == null
        ? theme.colorScheme.primary
        : ClubIdentity.of(club!).primary;
    final colors = inkColors(base, theme.brightness);
    return ClipRRect(
      borderRadius: borderRadius,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: colors.paper,
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: alignment,
            color: colors.ink,
            colorBlendMode: BlendMode.srcIn,
            // 絵が読めなくても画面は壊さない（紙だけが残る）。
            errorBuilder: (context, error, stack) => const SizedBox.shrink(),
            excludeFromSemantics: true,
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}

/// 拠点の背景。**高さを取らない**——画面の下に薄く敷くだけ。
///
/// 次節カードと「今の状態」はスマホの1画面に収める制約がある
/// （`ui_test` が何度も落ちた）。背景は Stack の後ろに置き、並びを1px も押さない。
class GroundBackdrop extends StatelessWidget {
  const GroundBackdrop({super.key, required this.club, required this.child});

  final Club? club;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = club == null
        ? theme.colorScheme.primary
        : ClubIdentity.of(club!).primary;
    final dark = theme.brightness == Brightness.dark;
    final ink = dark
        ? Color.lerp(base, Colors.white, 0.55)!.withValues(alpha: 0.10)
        : base.withValues(alpha: 0.09);
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Image.asset(
              SceneArt.ground,
              fit: BoxFit.fitWidth,
              alignment: Alignment.bottomCenter,
              color: ink,
              colorBlendMode: BlendMode.srcIn,
              errorBuilder: (context, error, stack) => const SizedBox.shrink(),
              excludeFromSemantics: true,
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}
