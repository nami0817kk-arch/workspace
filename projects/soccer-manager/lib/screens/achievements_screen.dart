import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/achievement_highlights.dart';
import '../logic/calendar_engine.dart';
import '../models/achievement.dart';
import '../state/game_state.dart';
import '../widgets/quick_access_drawer.dart';
import '../widgets/responsive_body.dart';
import '../l10n/tr.dart';
import '../theme/semantic_colors.dart';
import '../widgets/achievement_badge.dart';

/// 実績(アチーブメント)一覧画面。カテゴリごとに達成済み・未達成の実績を
/// まとめて表示し、長期的なやり込み目標を可視化する。
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gameState = context.watch<GameState>();
    final all = gameState.allAchievements;
    final unlockedCount = gameState.unlockedAchievementCount;
    const categories = AchievementCategory.values;
    // 33件が5つのカテゴリに分かれて並ぶので、手の届く位置にあるものは
    // 全部のバーを見比べないと分からない。近いものだけ先に出す。
    final nearby = gameState.save == null
        ? const <AchievementProgress>[]
        : AchievementHighlights.almostThere(
            all,
            gameState.save!,
            gameState.userTeam,
            isUnlocked: gameState.isAchievementUnlocked,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(Tr.pick('実績', 'Achievements')),
        leading: const BackButton(),
        actions: const [QuickAccessMenuButton()],
      ),
      drawer: const QuickAccessDrawer(),
      body: ResponsiveBody(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.emoji_events,
                        color:
                            SemanticColors.ink(context, Colors.amber.shade700),
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Tr.pick('達成状況', 'Progress'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Tr.pick('${all.length}件中 $unlockedCount件達成',
                                  '$unlockedCount of ${all.length} unlocked'),
                              style: TextStyle(
                                  color: SemanticColors.subtleText(context)),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value:
                                  all.isEmpty ? 0 : unlockedCount / all.length,
                              strokeWidth: 4,
                              // 暗い表示でほぼ白の帯が浮いていたので、テーマの色にする。
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                            ),
                            Text(
                              all.isEmpty
                                  ? '0%'
                                  : '${(unlockedCount / all.length * 100).round()}%',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  if (nearby.isNotEmpty)
                    _NearbySection(nearby: nearby, gameState: gameState),
                  for (final category in categories)
                    _CategorySection(
                      category: category,
                      achievements:
                          all.where((a) => a.category == category).toList(),
                      gameState: gameState,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 達成に近い実績だけを先に並べる欄。
class _NearbySection extends StatelessWidget {
  final List<AchievementProgress> nearby;
  final GameState gameState;

  const _NearbySection({required this.nearby, required this.gameState});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Row(
            children: [
              Icon(Icons.flag_outlined,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                Tr.pick('あと少し', 'Almost there'),
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        for (final p in nearby)
          _AchievementTile(
            achievement: p.achievement,
            gameState: gameState,
            remainingNote: _remainingNote(p),
          ),
      ],
    );
  }

  static String _remainingNote(AchievementProgress p) {
    return Tr.pick('あと${p.remaining}', '${p.remaining} to go');
  }
}

class _CategorySection extends StatelessWidget {
  final AchievementCategory category;
  final List<Achievement> achievements;
  final GameState gameState;

  const _CategorySection({
    required this.category,
    required this.achievements,
    required this.gameState,
  });

  @override
  Widget build(BuildContext context) {
    if (achievements.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Text(
            category.label,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        for (final a in achievements)
          _AchievementTile(achievement: a, gameState: gameState),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final Achievement achievement;
  final GameState gameState;

  /// 「あと少し」の欄に出すときだけ添える残り数。
  final String? remainingNote;

  const _AchievementTile({
    required this.achievement,
    required this.gameState,
    this.remainingNote,
  });

  @override
  Widget build(BuildContext context) {
    final unlocked = gameState.isAchievementUnlocked(achievement.id);
    final season = gameState.achievementUnlockedSeason(achievement.id);
    final date = gameState.achievementUnlockedDate(achievement.id);
    // 未達成の閾値型実績には「現在値/目標」のプログレスバーを添えて、
    // あとどれくらいで達成できるのかを一目で分かるようにする。
    (int, int)? progress;
    if (!unlocked && achievement.progress != null && gameState.save != null) {
      progress = achievement.progress!(gameState.save!, gameState.userTeam);
    }
    // 達成済みは金の色を敷き、左に太い印を付けて一目で分かるように
    // (2026-11-25。以前は未達成の灰色との差が薄かった)。
    final gold = SemanticColors.ink(context, Colors.amber.shade700);
    return Card(
      key: ValueKey(
          'achievement-${achievement.id}-${unlocked ? 'done' : 'open'}'),
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      shape: unlocked
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: gold, width: 1.5),
            )
          : null,
      color: unlocked
          ? Color.alphaBlend(gold.withValues(alpha: 0.14),
              Theme.of(context).colorScheme.surface)
          : Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: AchievementBadge(
          achievement: achievement,
          unlocked: unlocked,
        ),
        title: Text(
          achievement.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: unlocked
                ? null
                : SemanticColors.ink(context, Colors.grey.shade600),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              achievement.description,
              style: TextStyle(
                color: unlocked
                    ? SemanticColors.ink(context, Colors.grey.shade700)
                    : SemanticColors.subtleText(context),
              ),
            ),
            if (unlocked)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 14, color: gold),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        date != null
                            ? Tr.pick(
                                '達成 ${CalendarEngine.formatDate(date)}${season != null ? '(第$season季)' : ''}',
                                'Unlocked ${CalendarEngine.formatDate(date)}${season != null ? ' (season $season)' : ''}')
                            : season != null
                                ? Tr.pick('達成(第$season季)',
                                    'Unlocked (season $season)')
                                : Tr.pick('達成', 'Unlocked'),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: gold),
                      ),
                    ),
                  ],
                ),
              ),
            if (progress != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: progress.$2 <= 0
                            ? 0
                            : (progress.$1 / progress.$2).clamp(0.0, 1.0),
                        minHeight: 6,
                        // 暗い表示でほぼ白の帯が浮いていたので、テーマの色にする。
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    remainingNote == null
                        ? '${progress.$1.clamp(0, progress.$2)} / ${progress.$2}'
                        : '${progress.$1.clamp(0, progress.$2)} / ${progress.$2}'
                            '($remainingNote)',
                    style: TextStyle(
                        fontSize: 11,
                        color: SemanticColors.subtleText(context)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
