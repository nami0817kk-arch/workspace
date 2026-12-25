import 'package:flutter/material.dart';

import '../game/match_engine.dart';
import '../game/shootout.dart';
import '../l10n/lang.dart';
import '../models/club.dart';
import 'scene_art.dart';

/// 決勝だけの場面（2.0）: 入場・ハーフタイム。絵1枚と短い文、その下に選ぶもの。
class FinalCard extends StatelessWidget {
  const FinalCard({
    super.key,
    required this.club,
    required this.asset,
    required this.title,
    required this.text,
    this.children = const [],
  });

  final Club club;
  final String asset;
  final String title;
  final String text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkArt(asset: asset, club: club, aspectRatio: 2.6),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(text, style: theme.textTheme.bodyLarge),
                  if (children.isNotEmpty) const SizedBox(height: 20),
                  ...children,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 名前と効きを2行で書いた、選ぶためのボタン。
class ChoiceButton extends StatelessWidget {
  const ChoiceButton({
    super.key,
    required this.label,
    required this.effect,
    required this.onPressed,
  });

  final String label;
  final String effect;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          alignment: Alignment.centerLeft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            const SizedBox(height: 2),
            Text(
              effect,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// PK戦。蹴る番を選び、方向を選び、最後まで見届ける。
class ShootoutCard extends StatelessWidget {
  const ShootoutCard({
    super.key,
    required this.match,
    required this.onTurn,
    required this.onTake,
    required this.onDone,
  });

  final MatchInProgress match;
  final void Function(int) onTurn;
  final void Function(PenaltySide) onTake;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pens = match.shootout!;
    final count = pens.kicks.length;
    return SingleChildScrollView(
      // 1本ずつ見せる。動きを減らす設定なら一度に出す。
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: count.toDouble()),
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 2400),
        builder: (context, value, _) {
          final shown = value.floor().clamp(0, count);
          final settled = shown == count;
          final seen = pens.kicks.take(shown).toList();
          final mine = seen.where((k) => k.mine).firstOrNull;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr('PK戦', 'Penalty shoot-out'),
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _row(theme, match.club.name, [
                    for (final k in seen)
                      if (k.ours) k,
                  ]),
                  const SizedBox(height: 6),
                  _row(theme, match.opponent.name, [
                    for (final k in seen)
                      if (!k.ours) k,
                  ]),
                  if (mine != null) ...[
                    const SizedBox(height: 14),
                    Text(_mine(pens, mine), style: theme.textTheme.bodyLarge),
                  ],
                  const SizedBox(height: 18),
                  if (pens.turn == null) ...[
                    Text(
                      pens.keeper
                          ? tr('何本目に山を張るか。', 'Which kick will you gamble on?')
                          : tr('何番目に蹴るか。', 'Which kick will you take?'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    for (final turn in Shootout.turns)
                      ChoiceButton(
                        label: tr('$turn番目', 'Kick $turn'),
                        effect: _pressure(pens, turn),
                        onPressed: () => onTurn(turn),
                      ),
                  ] else if (settled && pens.myMoment) ...[
                    Text(
                      pens.keeper
                          ? tr('相手が助走に入る。どちらへ飛ぶか。', 'The run-up begins. Which way do you go?')
                          : tr('ボールを置いた。GKと目が合う。', 'You set the ball down and meet the keeper\'s eye.'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final side in PenaltySide.values)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: FilledButton(
                                onPressed: () => onTake(side),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                child: Text(side.label),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ] else if (settled && pens.decided) ...[
                    if (mine == null && pens.turn! > 0) ...[
                      Text(
                        tr('あなたの番が来る前に、終わった。', 'It was over before your turn came.'),
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton(
                      onPressed: onDone,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(tr('試合終了', 'Full time')),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _pressure(Shootout pens, int turn) {
    if (pens.keeper) {
      return turn == 5
          ? tr('来る前に終わることもある', 'It may be over before then')
          : tr('必ず回ってくる', 'It is sure to come');
    }
    final cost = (Shootout.pressureAt(turn) * 100).round();
    return switch (turn) {
      1 => tr('流れを作る。重圧はまだ軽い', 'Sets the tone. The pressure is light'),
      3 => tr('重圧で成功率 −$cost%', 'Pressure: -$cost%'),
      _ => tr('重圧は最大で −$cost%。来る前に終わることもある', 'The most pressure: -$cost%. It may be over before then'),
    };
  }

  static String _mine(Shootout pens, PenaltyKick k) {
    final aim = k.aim!.label;
    final dive = k.dive!.label;
    final a = aim.toLowerCase();
    final d = dive.toLowerCase();
    if (pens.keeper) {
      return k.scored
          ? tr('相手は$aim、あなたは$dive。決められた。', 'The kick went $a, you went $d. Scored.')
          : tr('相手は$aim、あなたは$dive。決めさせなかった。', 'The kick went $a, you went $d. No goal!');
    }
    return k.scored
        ? tr('$aimへ蹴った。GKは$dive。決めた。', 'You went $a, the keeper went $d. Scored!')
        : tr('$aimへ蹴った。GKは$dive。決まらなかった。', 'You went $a, the keeper went $d. No goal.');
  }

  Widget _row(ThemeData theme, String name, List<PenaltyKick> kicks) => Row(
    children: [
      SizedBox(
        width: 104,
        child: Text(
          name,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall,
        ),
      ),
      Expanded(
        child: Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final k in kicks)
              Icon(
                k.scored ? Icons.circle : Icons.close,
                size: 18,
                color: k.mine
                    ? theme.colorScheme.tertiary
                    : k.scored
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
                semanticLabel: k.scored
                    ? tr('成功', 'Scored')
                    : tr('失敗', 'Missed'),
              ),
          ],
        ),
      ),
      Text(
        '${kicks.where((k) => k.scored).length}',
        style: theme.textTheme.titleLarge,
      ),
    ],
  );
}
