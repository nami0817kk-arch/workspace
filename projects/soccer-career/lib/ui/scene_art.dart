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
    'press': ['media', 'fame', 'rival-news', 'rival-duel', 'rival-national'],
    'supporters': ['chant', 'club-banner', 'club-testimonial', 'ultras'],
    'night': ['night-out', 'partner-dinner', 'friend', 'rival-meet', 'rival-injury'],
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

/// 試合の局面の絵（1.5.0）。局面の ID から引く。
///
/// 約95の局面を12の場面に割る。**全部の局面に絵がある**ことを
/// `scene_art_test` が見張る。局面を足したら、ここにも足す。
class PlayArt {
  PlayArt._();

  static const Map<String, List<String>> _plays = {
    'save': [
      'gk-oneonone', 'gk-longshot', 'gk-rebound', 'gk-rain', 'gk-line', //
      'gk-sweeper', 'df-goalline',
    ],
    'aerial': [
      'gk-cross', 'gk-lastminute', 'gk-corner', 'gk-hold-cross', //
      'gk-chase-corner', 'fw-cross', 'fw-header', 'fw-chase-corner',
      'df-cross', 'df-setpiece', 'df-longball', 'df-scramble',
      'def-hold-box', 'wg-farpost', 'wg-chase-cross', 'am-late-run',
    ],
    'penalty': ['gk-pk', 'fw-pk', 'df-penaltybox'],
    'finish': [
      'fw-box', 'fw-through', 'fw-lastminute', 'fw-rebound', 'fw-offside', //
      'fw-chase-narrow', 'am-chase-box', 'am-crowded', 'wg-chase-box',
      'wg-chase-run',
    ],
    'longshot': [
      'mf-shot', 'mf-longshot', 'mid-chase-second', 'am-second-ball', //
      'am-chase-edge',
    ],
    'freekick': ['mf-freekick', 'gk-hold-wall'],
    'corner': ['mf-corner'],
    'pass': [
      'gk-distribution', 'gk-chase-quick', 'gk-hold-clock', 'gk-backpass', //
      'mf-build', 'mf-switch', 'mf-late', 'mf-halfspace', 'mf-tempo',
      'mid-chase-jam', 'mid-hold-keep', 'df-buildup', 'def-hold-clock',
      'am-pocket',
    ],
    'dribble': [
      'fw-solo', 'wg-1v1', 'wg-cutin', 'wg-byline', 'am-1v1', //
      'am-hold-carry', 'am-press-escape', 'df-overlap', 'def-chase-overlap',
    ],
    'tackle': [
      'df-duel', 'df-star', 'df-offside', 'df-transition', 'mf-recover', //
      'mf-press', 'mf-transition', 'mid-hold-stop', 'mid-hold-block',
      'mid-chase-high', 'def-hold-duel', 'def-hold-stop', 'def-chase-up',
      'def-chase-line', 'gk-chase-line', 'fw-press', 'fw-chase-press',
      'am-front-press',
    ],
    'counter': ['fw-counter', 'am-counter', 'fw-hold-counter'],
    'shield': [
      'fw-hold', 'fw-hold-alone', 'fw-hold-corner', 'am-edge-turn', //
      'am-hold-corner', 'mid-hold-clock',
    ],
  };

  static final Map<String, String> _byScenario = {
    for (final e in _plays.entries)
      for (final id in e.value) id: e.key,
  };

  /// 局面の絵。割り当てが無ければ null（ピッチの図だけを出す）。
  static String? forScenario(String scenarioId) {
    final play = _byScenario[scenarioId];
    return play == null ? null : 'assets/art/play/$play.webp';
  }

  /// 場面の名前の一覧（テスト用）。
  static Iterable<String> get plays => _plays.keys;

  /// 割り当てた局面の一覧（テスト用。同じ局面を2つに入れていないかを見る）。
  static Iterable<String> get scenarioIds => _plays.values.expand((e) => e);
}

/// タブの見出しの絵（1.5.0）。横 3:1。
enum TabArt {
  player,
  develop,
  club,
  record;

  String get asset => 'assets/art/tab/$name.webp';
}

/// タブの頭に置く横長の絵。**低く置く**（縦横比 4.2）——中身を押し下げすぎない。
class TabHeaderArt extends StatelessWidget {
  const TabHeaderArt({super.key, required this.art, required this.club});

  final TabArt art;
  final Club? club;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: InkArt(
      asset: art.asset,
      club: club,
      aspectRatio: 4.2,
      borderRadius: BorderRadius.circular(16),
    ),
  );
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
