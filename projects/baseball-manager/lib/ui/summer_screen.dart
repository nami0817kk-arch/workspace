import 'package:flutter/material.dart';

import '../game/clutch.dart' show ClutchShot;
import '../game/game.dart';
import '../game/summer_card.dart';
import 'art/story_image.dart';
import 'controller.dart';
import 'story_page.dart';

/// 大会の結果の1枚。自分の活躍が主役。全試合は、見たい人だけ開く。
class SummerScreen extends StatefulWidget {
  const SummerScreen(
      {super.key,
      required this.controller,
      required this.game,
      required this.card});
  final GameController controller;
  final Game game;
  final SummerCard card;

  @override
  State<SummerScreen> createState() => _SummerScreenState();
}

class _SummerScreenState extends State<SummerScreen> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return StoryPage(children: [
      StoryArt(
          clutchAssetOf(
              widget.game.stage, c.champion ? ClutchShot.win : ClutchShot.lose),
          key: const Key('summer-art'),
          share: 0.26),
      const SizedBox(height: 12),
      Text('${widget.game.player.age}歳 ${c.title}',
          textAlign: TextAlign.center, style: t.labelLarge),
      Text(c.result,
          key: const Key('summer-result'),
          textAlign: TextAlign.center,
          style: t.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: cs.secondaryContainer,
            borderRadius: BorderRadius.circular(12)),
        child: Text([c.line, ...c.awards].where((x) => x.isNotEmpty).join('\n'),
            key: const Key('summer-line'),
            textAlign: TextAlign.center,
            style: t.titleMedium?.copyWith(
                color: cs.onSecondaryContainer, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 8),
      if (c.highlight != null)
        StoryRow(Icons.star_outline, 'この大会の一打', c.highlight!,
            key: const Key('summer-highlight')),
      StoryRow(Icons.record_voice_over_outlined, '監督の一言', '「${c.word}」',
          key: const Key('summer-word')),
      if (c.goal != null)
        StoryRow(Icons.flag_outlined, '今年の目標', c.goal!,
            key: const Key('summer-goal')),
      if (c.duel != null || c.next != null)
        StoryRow(Icons.sports_mma_outlined, 'ライバル',
            [c.duel, if (c.next != null) '次は${c.next}'].nonNulls.join('\n'),
            key: const Key('summer-rival')),
      const SizedBox(height: 8),
      if (_all)
        for (final g in c.games)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(g, style: t.bodyMedium),
          ),
      const SizedBox(height: 8),
      FilledButton(
        key: const Key('summer-next'),
        onPressed: widget.controller.closeSummer,
        child: const Text('次へ'),
      ),
      if (!_all)
        TextButton(
          key: const Key('summer-all'),
          onPressed: () => setState(() => _all = true),
          child: const Text('全試合を見る'),
        ),
    ]);
  }
}
