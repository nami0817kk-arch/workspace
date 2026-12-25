import 'package:flutter/material.dart';

import '../game/clutch.dart';
import '../game/game.dart';
import '../game/traits.dart' show traitAdjusted;
import 'art/story_image.dart';
import 'controller.dart';
import 'game_screen.dart' show contentMaxWidth;
import 'labels.dart';

/// 試合の山場の画面。上に絵、下に場面・かかっているもの・相手の手がかり・手。
/// 選ぶと「投げた――」でひと呼吸おき、絵が切り替わって結果が大きく出る(絵は動かさない)。
class ClutchScreen extends StatefulWidget {
  const ClutchScreen({super.key, required this.controller, required this.game});
  final GameController controller;
  final Game game;

  /// 「投げた――」で待つ長さ。
  static const pause = Duration(milliseconds: 900);

  @override
  State<ClutchScreen> createState() => _ClutchScreenState();
}

class _ClutchScreenState extends State<ClutchScreen> {
  bool _pitched = false;

  Future<void> _choose(int i) async {
    setState(() => _pitched = true);
    await Future<void>.delayed(ClutchScreen.pause);
    if (!mounted) return;
    setState(() => _pitched = false);
    widget.controller.playClutch(i);
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.controller.clutchResult;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: contentMaxWidth),
            child: ListView(
              // 結果に切り替わったら、上から見せる
              key:
                  ValueKey((result, _pitched, widget.game.pendingClutch?.step)),
              padding: const EdgeInsets.all(12),
              children: result != null
                  ? _result(context, result)
                  : _scene(context, widget.game.pendingClutch!),
            ),
          ),
        ),
      ),
    );
  }

  // shortcut: 結果の絵は今ある背景を使い回し, 2.0 の4段目で場面ごとの絵24枚に替える
  Widget _art(String asset, String label, {Color? tint}) => ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * 0.36).clamp(140, 360),
            width: double.infinity,
            child: Image.asset(
              asset,
              key: Key('clutch-art-$label'),
              fit: BoxFit.cover,
              color: tint,
              colorBlendMode: tint == null ? null : BlendMode.softLight,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      );

  List<Widget> _scene(BuildContext context, Clutch c) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = traitAdjusted(widget.game.player);
    final moves = c.moves(p);
    return [
      _art(finalMomentImageAsset, 'scene'),
      const SizedBox(height: 10),
      Text('${c.heading} vs ${c.foeName}',
          key: const Key('clutch-heading'), style: t.labelLarge),
      Text(c.situation,
          key: const Key('clutch-situation'),
          style: t.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      Text(c.stake,
          key: const Key('clutch-stake'),
          style: t.titleMedium?.copyWith(
              color: c.scene == ClutchScene.behind ||
                      c.asPitcher && c.scene == ClutchScene.tie
                  ? cs.error
                  : cs.primary,
              fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (_pitched)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Text(c.asPitcher ? '投げた――' : '投げてきた――',
              key: const Key('clutch-pause'),
              textAlign: TextAlign.center,
              style: t.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
        )
      else ...[
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: cs.secondaryContainer,
              borderRadius: BorderRadius.circular(12)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.visibility_outlined,
                size: 20, color: cs.onSecondaryContainer),
            const SizedBox(width: 8),
            Expanded(
                child: Text(c.tell,
                    key: const Key('clutch-tell'),
                    style: TextStyle(color: cs.onSecondaryContainer))),
          ]),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < moves.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: _MoveButton(
              key: Key('event-$i'),
              move: moves[i],
              aptitude: c.aptitude(p, moves[i]),
              value: p.of(moves[i].ability),
              onPressed: () => _choose(i),
            ),
          ),
        const SizedBox(height: 4),
        Text('◎○△ は、相手とくらべた自分の力。',
            textAlign: TextAlign.center, style: t.bodySmall),
      ],
    ];
  }

  List<Widget> _result(BuildContext context, ClutchResult r) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final good = r.settled ? r.win! : r.success;
    final color = good ? const Color(0xFFF9A825) : const Color(0xFF455A64);
    return [
      _art(backdropAssetOf(widget.game.stage), 'result', tint: color),
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(r.headline,
            key: const Key('clutch-headline'),
            textAlign: TextAlign.center,
            style: t.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 8),
      Text(r.note,
          key: const Key('clutch-note'),
          textAlign: TextAlign.center,
          style: t.bodyLarge),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12)),
        child: Text(r.detail,
            key: const Key('clutch-detail'),
            textAlign: TextAlign.center,
            style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 16),
      FilledButton(
        key: const Key('clutch-next'),
        onPressed: widget.controller.closeClutch,
        child: Text(r.settled ? 'つづける' : (r.asPitcher ? '次の打者と勝負' : '次の球で勝負')),
      ),
    ];
  }
}

class _MoveButton extends StatelessWidget {
  const _MoveButton(
      {super.key,
      required this.move,
      required this.aptitude,
      required this.value,
      required this.onPressed});
  final ClutchMove move;
  final String aptitude;
  final int value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final star = move.skill;
    final sub = '$aptitude ${abilityLabel(move.ability)} $value';
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(children: [
        Text(move.label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(star == null ? sub : '★${star.label}  $sub',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
      ]),
    );
    return star == null
        ? FilledButton(onPressed: onPressed, child: child)
        : FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF9A825),
                foregroundColor: Colors.black),
            onPressed: onPressed,
            child: child);
  }
}
