import 'package:flutter/material.dart' hide TableRow;

import '../../game/national.dart';
import '../../game/world_cup.dart';
import '../../l10n/lang.dart';
import '../../models/career.dart';
import '../../models/club.dart';
import '../../models/competition.dart';
import '../../models/season.dart' show Appearance;
import '../../models/world_cup.dart';
import '../../state/career_controller.dart';
import '../club_identity.dart';
import '../final_cards.dart';
import '../readable_width.dart';
import '../scene_art.dart';
import 'match_screen.dart';

/// 世界大会の夏（2.0）。発表から帰国まで、この1画面で進む。
class WorldCupScreen extends StatelessWidget {
  const WorldCupScreen({super.key, required this.controller});

  final CareerController controller;

  Future<void> _play(BuildContext context) async {
    controller.startWorldCupMatch();
    if (controller.currentMatch == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MatchScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final state = controller.state;
      final w = state?.worldCup;
      if (state == null || w == null) return const SizedBox.shrink();
      return Scaffold(
        appBar: AppBar(
          title: Text(tr('世界大会 ${w.year}', 'World tournament ${w.year}')),
        ),
        body: SafeArea(
          child: ReadableWidth(
            child: ListView(
              // 場面が変わったら、上から読み始める。
              key: ValueKey('${w.phase.name}${w.games.length}'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                ..._phase(context, state, w),
                if (w.phase == WorldCupPhase.play ||
                    w.phase == WorldCupPhase.eve)
                  TextButton(
                    onPressed: controller.simulateWorldCup,
                    child: Text(
                      tr('残りをまとめて進める', 'Play out the rest of the tournament'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  List<Widget> _phase(BuildContext context, CareerState s, WorldCup w) {
    final country = National.homeFor(s.nationalTeam);
    switch (w.phase) {
      case WorldCupPhase.announcement:
        return [
          _Announcement(state: s, cup: w, onDone: controller.advanceWorldCup),
        ];
      case WorldCupPhase.camp:
        return [
          FinalCard(
            club: country,
            asset: 'assets/art/scene/training.webp',
            title: tr('合宿', 'Training camp'),
            text: w.starter
                ? tr(
                    '渡されたシャツの番号は${w.number}。監督は、先発で考えていると言った。',
                    'The shirt you are handed says ${w.number}. The manager says you are in the starting plans.',
                  )
                : tr(
                    '渡されたシャツの番号は${w.number}。まずはベンチから。良い試合をすれば、先発が見えてくる。',
                    'The shirt you are handed says ${w.number}. You begin on the bench. Play well and a start will come.',
                  ),
          ),
          const SizedBox(height: 12),
          _GroupTable(cup: w),
          const SizedBox(height: 16),
          _next(tr('大会へ', 'Into the tournament'), controller.advanceWorldCup),
        ];
      case WorldCupPhase.play:
        return [
          _NextGame(
            state: s,
            cup: w,
            foe: controller.worldCupOpponent!,
            onPlay: () => _play(context),
          ),
          const SizedBox(height: 12),
          _GroupTable(cup: w),
          _Games(cup: w),
        ];
      case WorldCupPhase.eve:
        return [
          FinalCard(
            club: country,
            asset: 'assets/art/scene/night.webp',
            title: tr('${w.nextLabel}の前の晩', 'The night before: ${w.nextLabel}'),
            text: WorldCupEngine.eveScene(w, controller.worldCupOpponent!.name),
          ),
          const SizedBox(height: 16),
          for (final choice in WorldCupEve.values)
            ChoiceButton(
              label: choice.label,
              effect: choice.effect,
              onPressed: () => controller.spendWorldCupEve(choice),
            ),
          _Games(cup: w),
        ];
      case WorldCupPhase.summer:
        return [
          FinalCard(
            club: country,
            asset: 'assets/art/scene/home.webp',
            title: tr('選ばれなかった夏', 'The summer without you'),
            text: tr(
              '電話は鳴らないまま、大会が始まった。この夏を、どう過ごすか。',
              'The phone stayed silent and the tournament began. How will you spend the summer?',
            ),
          ),
          const SizedBox(height: 16),
          for (final choice in WorldCupSummer.values)
            ChoiceButton(
              label: choice.label,
              effect: choice.effect,
              onPressed: () => controller.spendWorldCupSummer(choice),
            ),
        ];
      case WorldCupPhase.home || WorldCupPhase.done:
        return [
          if (w.selected) ...[
            FinalCard(
              club: country,
              asset: w.stage == WorldCupStage.winner
                  ? Moment.champion.asset
                  : 'assets/art/scene/supporters.webp',
              title: tr('帰国の日  ${w.stage.label}', 'Homecoming  ${w.stage.label}'),
              text: WorldCupEngine.homeScene(s, w),
            ),
            _Games(cup: w),
          ] else
            FinalCard(
              club: country,
              asset: 'assets/art/scene/home.webp',
              title: w.summer?.label ?? '',
              text: w.summer?.scene ?? '',
            ),
          const SizedBox(height: 16),
          _next(tr('クラブに戻る', 'Back to the club'), () async {
            // 帰国の場面でなければ、進めても何も起きない。
            await controller.advanceWorldCup();
            if (context.mounted) Navigator.of(context).pop();
          }),
        ];
    }
  }
}

Widget _next(String label, VoidCallback onPressed) => FilledButton(
  onPressed: onPressed,
  child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(label),
  ),
);

/// 次の相手と、入る形。
class _NextGame extends StatelessWidget {
  const _NextGame({
    required this.state,
    required this.cup,
    required this.foe,
    required this.onPlay,
  });

  final CareerState state;
  final WorldCup cup;
  final Club foe;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              cup.nextLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ClubCrest(club: foe, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'vs ${foe.name}',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                switch (WorldCupEngine.appearanceFor(cup)) {
                  Appearance.start => tr('先発', 'Starting'),
                  Appearance.sub => tr('ベンチから', 'On the bench'),
                  final other => other.label,
                },
                tr('コンディション', 'Condition'),
                state.player.condition,
              ].join('  '),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _next(tr('試合へ', 'Into the match'), onPlay),
          ],
        ),
      ),
    );
  }
}

/// 発表の日。1人ずつ読み上げ、最後に自分の番が来る（来ない）。
class _Announcement extends StatelessWidget {
  const _Announcement({
    required this.state,
    required this.cup,
    required this.onDone,
  });

  final CareerState state;
  final WorldCup cup;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rival = state.rival;
    final names = [
      ...WorldCupEngine.namesCalled(state),
      if (rival != null && WorldCupEngine.rivalCalled(state))
        tr('${rival.name}（同期）', '${rival.name} (your old rival)'),
    ];
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: names.length + 1.0),
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : Duration(milliseconds: 450 * (names.length + 1)),
      builder: (context, value, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FinalCard(
            club: National.homeFor(state.nationalTeam),
            asset: 'assets/art/scene/press.webp',
            title: tr('メンバー発表', 'The squad announcement'),
            // 前の夏に選ばれなかった人には、その続きから始まる。
            text: [
              ?cup.before?.later,
              tr('監督が、紙を開いた。', 'The manager unfolds a sheet of paper.'),
            ].join(pick('', ' ')),
          ),
          const SizedBox(height: 16),
          for (final name in names.take(value.floor()))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
          if (value > names.length) ...[
            const SizedBox(height: 14),
            Text(
              cup.selected
                  ? tr('「${cup.number}番、${state.player.name}」', '"Number ${cup.number}, ${state.player.name}."')
                  : tr('最後まで、あなたの名前は呼ばれなかった。', 'The list ends. Your name was not on it.'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: cup.selected ? theme.colorScheme.primary : null,
              ),
            ),
            const SizedBox(height: 20),
            _next(
              cup.selected
                  ? tr('合宿へ', 'To the training camp')
                  : tr('テレビを消す', 'Turn off the television'),
              onDone,
            ),
          ],
        ],
      ),
    );
  }
}

/// 1次リーグの表。
class _GroupTable extends StatelessWidget {
  const _GroupTable({required this.cup});

  final WorldCup cup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final head = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget line(List<String> cells, TextStyle? style) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              cells.first,
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (final c in cells.skip(1))
            SizedBox(
              width: 40,
              child: Text(c, textAlign: TextAlign.end, style: style),
            ),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            line([
              tr('1次リーグ', 'Group stage'),
              tr('試合', 'P'),
              tr('得失', 'GD'),
              tr('勝点', 'Pts'),
            ], head),
            for (final (i, r) in cup.standings.indexed)
              line(
                [
                  '${i + 1}  ${r.clubName}',
                  '${r.played}',
                  '${r.goalDifference > 0 ? '+' : ''}${r.goalDifference}',
                  '${r.points}',
                ],
                theme.textTheme.bodyMedium?.copyWith(
                  // 先頭に置いてあるのが自分の国。
                  fontWeight: r.clubId == cup.group.first.clubId
                      ? FontWeight.w800
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ここまでの試合。
class _Games extends StatelessWidget {
  const _Games({required this.cup});

  final WorldCup cup;

  @override
  Widget build(BuildContext context) {
    if (cup.games.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('ここまで', 'So far'), style: theme.textTheme.titleSmall),
            for (final g in cup.games)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${WorldCup.roundLabel(g.round)}  ${National.byId(g.opponentId).name}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      [
                        '${g.scored} - ${g.conceded}',
                        if (g.onPenalties)
                          g.advanced == true
                              ? tr('（PK勝ち）', ' (won on pens)')
                              : tr('（PK負け）', ' (lost on pens)'),
                      ].join(),
                      style: theme.textTheme.titleSmall,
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
