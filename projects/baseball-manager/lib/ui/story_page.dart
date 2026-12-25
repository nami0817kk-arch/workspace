import 'package:flutter/material.dart';

import 'game_screen.dart' show contentMaxWidth;
import 'hints.dart';

/// 画面いっぱいの1枚(試合の山場・大会の結果・前回まで)の枠。
class StoryPage extends StatelessWidget {
  const StoryPage(
      {super.key, required this.children, this.scrollKey, this.hint});
  final List<Widget> children;
  final Key? scrollKey;

  /// いちばん下に出す一言。
  final Hint? hint;

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar:
            hint == null ? null : SafeArea(child: HintBar(hint!)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentMaxWidth),
              child: ListView(
                key: scrollKey,
                padding: const EdgeInsets.all(12),
                children: children,
              ),
            ),
          ),
        ),
      );
}

/// 1枚の上に置く大きな絵。`share` は画面の高さに対する割合。
// shortcut: 結果の絵は今ある背景を使い回し, 2.0 の4段目で場面ごとの絵24枚に替える
class StoryArt extends StatelessWidget {
  const StoryArt(this.asset, {super.key, this.tint, this.share = 0.36});
  final String asset;
  final Color? tint;
  final double share;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * share).clamp(120, 360),
            width: double.infinity,
            child: Image.asset(
              asset,
              fit: BoxFit.cover,
              color: tint,
              colorBlendMode: tint == null ? null : BlendMode.softLight,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
}

/// 見出しつきの1行(「この大会の一打」など)。
class StoryRow extends StatelessWidget {
  const StoryRow(this.icon, this.label, this.text, {super.key});
  final IconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ExcludeSemantics(
            child: Icon(icon,
                size: 20, color: Theme.of(context).colorScheme.primary)),
        const SizedBox(width: 8),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: t.labelMedium),
            Text(text, style: t.bodyLarge),
          ]),
        ),
      ]),
    );
  }
}
