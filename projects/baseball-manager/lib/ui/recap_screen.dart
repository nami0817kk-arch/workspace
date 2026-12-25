import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/game.dart';
import '../game/marks.dart' show untilTournament;
import '../game/path.dart' show Course;
import '../game/rival_story.dart';
import 'art/story_image.dart';
import 'controller.dart';
import 'story_page.dart';

/// 数時間あけて開いたときだけ出す1枚。前回までのあらすじと、次に待っていること。
class RecapScreen extends StatelessWidget {
  const RecapScreen({super.key, required this.controller, required this.game});
  final GameController controller;
  final Game game;

  /// 前回までのこと(新しい順ではなく、起きた順)。
  static List<String> past(Game g) {
    final last = g.records.lastOrNull;
    final duel = g.cast.rivalLast;
    return [
      if (last != null) '${last.age}歳の夏: ${last.resultText}',
      if (duel != null)
        '${g.cast.rival!.name}との対決は${duel.won ? '勝ち' : '負け'}「${duel.headline}」'
            '(通算${g.cast.rivalWins}勝${g.cast.rivalLosses}敗)',
      if (last == null) '${g.affiliation}で、野球を始めた。',
    ];
  }

  /// 次に待っていること。
  static List<String> next(Game g) {
    final u = untilTournament(g.stage, g.slot,
        corporate: g.route == Course.corporate);
    final s = storyOfCharacter(g.cast.rival)?.avoiding(g.proTeam);
    final duel = g.nextDuel;
    return [
      if (g.pendingClutch != null)
        '${g.pendingClutch!.heading}、勝負の場面の途中'
      else if (u != null)
        u.left == 0 ? '${u.name}は、いよいよ今' : '${u.name}まで あと${u.left}${u.unit}'
      else
        g.stage == Stage.pro ? '次のシーズンの開幕' : '来年の夏の大会',
      if (duel != null) duel,
      if (s != null) '${s.name}: ${rivalStatus(s, g.player.age)}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return StoryPage(children: [
      StoryArt(backdropAssetOf(game.stage),
          key: const Key('recap-art'), share: 0.28),
      const SizedBox(height: 12),
      Text('${game.player.name} ${game.player.age}歳 ${game.slotName}',
          key: const Key('recap-title'),
          textAlign: TextAlign.center,
          style: t.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      Text(game.affiliation, textAlign: TextAlign.center, style: t.labelLarge),
      const SizedBox(height: 12),
      StoryRow(Icons.history, '前回まで', past(game).join('\n'),
          key: const Key('recap-past')),
      StoryRow(Icons.arrow_forward, '次は――', next(game).join('\n'),
          key: const Key('recap-next')),
      const SizedBox(height: 16),
      FilledButton(
        key: const Key('recap-go'),
        onPressed: controller.closeRecap,
        child: const Text('つづきから'),
      ),
    ]);
  }
}
