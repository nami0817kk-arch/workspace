import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/lang.dart';
import '../models/career.dart';
import '../models/highlight.dart';
import '../state/career_controller.dart';

/// 始まりの物語の目標（2.0）。届くまで拠点に出し続ける。
class OriginGoalCard extends StatelessWidget {
  const OriginGoalCard({super.key, required this.state});

  final CareerState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final origin = state.origin!;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('最初の目標', 'Your first goal'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(origin.goal, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              state.history.isEmpty
                  ? tr('${origin.label}・${origin.hard}', '${origin.label} - ${origin.hard}')
                  : origin.label,
              style: muted,
            ),
            if (state.rival != null && state.history.isEmpty)
              Text(
                tr(
                  '同期の${state.rival!.name}: ${origin.meeting}',
                  '${state.rival!.name}: ${origin.meeting}',
                ),
                style: muted,
              ),
          ],
        ),
      ),
    );
  }
}

/// 自分と同期を左右に並べた1枚（2.0）。記録タブと引退画面で共用。
class RivalryCard extends StatelessWidget {
  const RivalryCard({super.key, required this.state});

  final CareerState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final rival = state.rival!;
    final myPeak = state.history.fold(
      state.player.overall,
      (m, h) => max(m, h.overall),
    );
    final rows = <(String, int, int)>[
      if (!state.retired && !rival.retired)
        (tr('総合力', 'Overall'), state.player.overall, rival.overall),
      (tr('最高の総合力', 'Peak overall'), myPeak, max(rival.peak, rival.overall)),
      (tr('ゴール', 'Goals'), state.careerTotals.goals, rival.goals),
      (tr('代表', 'Caps'), state.caps, rival.caps),
    ];

    Widget number(int value, int other) => Expanded(
      child: Text(
        '$value',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          color: value > other ? theme.colorScheme.primary : null,
        ),
      ),
    );
    Widget name(String who, String where) => Expanded(
      child: Column(
        children: [
          Text(
            who,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall,
          ),
          Text(where, textAlign: TextAlign.center, style: muted),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('同期との歩み', 'You and your old rival'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name(
                  state.player.name,
                  state.retired
                      ? tr('${state.player.age}歳で引退', 'Retired at ${state.player.age}')
                      : state.club.name,
                ),
                SizedBox(
                  width: 92,
                  child: Text(
                    rival.tie.label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
                ),
                name(
                  rival.name,
                  rival.retired
                      ? tr(
                          '${rival.ageIn(rival.retiredYear!)}歳で引退',
                          'Retired at ${rival.ageIn(rival.retiredYear!)}',
                        )
                      : rival.clubName,
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final (label, mine, theirs) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    number(mine, theirs),
                    SizedBox(
                      width: 92,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: muted,
                      ),
                    ),
                    number(theirs, mine),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              rival.games == 0
                  ? tr('直接対決はまだない。', 'You have not faced each other yet.')
                  : tr(
                      '直接対決 ${rival.recordLabel}（あなたから見て）',
                      'Head to head ${rival.recordLabel} (won-drawn-lost, from your side)',
                    ),
              style: muted,
            ),
            if (state.retired || rival.retired) ...[
              const SizedBox(height: 8),
              Text(rival.tie.farewell, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

/// 名場面（2.0）。重い順に4つ。自分で選んで残すこともできる。
class HighlightCard extends StatelessWidget {
  const HighlightCard({super.key, required this.controller});

  final CareerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = controller.state!.highlights;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('名場面', 'Highlights'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                if (all.length > Highlight.shown)
                  TextButton(
                    onPressed: () => _choose(context),
                    child: Text(tr('選び直す', 'Choose')),
                  ),
              ],
            ),
            for (final h in Highlight.pick(all)) _row(theme, h),
          ],
        ),
      ),
    );
  }

  static Widget _row(ThemeData theme, Highlight h) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          h.pinned ? Icons.push_pin : Icons.star_outline,
          size: 18,
          color: theme.colorScheme.tertiary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(h.kind.label, style: theme.textTheme.bodyMedium),
              Text(
                h.detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Future<void> _choose(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final all = controller.state?.highlights ?? const <Highlight>[];
        final full = all.where((h) => h.pinned).length >= Highlight.shown;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    tr(
                      '残したい場面を${Highlight.shown}つまで選ぶ。空いた所は重い場面が入る。',
                      'Pick up to ${Highlight.shown}. The weightiest ones fill the rest.',
                    ),
                  ),
                ),
                for (final h in all.reversed)
                  CheckboxListTile(
                    value: h.pinned,
                    onChanged: full && !h.pinned
                        ? null
                        : (_) => controller.toggleHighlight(h),
                    title: Text(h.kind.label),
                    subtitle: Text(h.detail),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
