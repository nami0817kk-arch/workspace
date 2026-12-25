import 'package:flutter/material.dart';

import '../game/world.dart';
import '../l10n/lang.dart';
import '../models/club.dart';
import '../models/competition.dart';
import '../models/crossroad.dart';
import '../models/legend.dart';
import '../share/share_service.dart';
import '../state/career_controller.dart';
import 'club_identity.dart';
import 'player_banner.dart';
import 'player_portrait.dart';
import 'share_card.dart';
import 'share_sheet.dart';

/// 引退した選手の、最後のクラブ。似顔と色に使う。
Club? clubOfLegend(Legend legend) => legend.clubId.isEmpty
    ? null
    : Club(
        id: legend.clubId,
        name: World.clubNameFor(legend.clubId) ?? '',
        strength: 0,
        tier: 1,
      );

/// 引退の画面に出す「あの時の選択」（2.0）。
///
/// 元の人生では戻れる日の一覧、もしもの人生では2つの人生の比較を出す。
class CrossroadsCard extends StatelessWidget {
  const CrossroadsCard({
    super.key,
    required this.controller,
    required this.legend,
  });

  final CareerController controller;

  /// 今の画面の選手の記録。
  final Legend legend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final road = legend.whatIf;
    final original = controller.original;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              road == null
                  ? tr('あの時の選択', 'The road not taken')
                  : tr('もしもの人生', 'The other life'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            if (road == null) ...[
              Text(
                tr(
                  '1つ選ぶと、その日に戻って、選ばなかったほうを生き直せる。'
                      'この人生はそのまま残る。',
                  'Pick one to go back to that day and live the other choice. This life stays as it is.',
                ),
                style: muted,
              ),
              for (final r in controller.crossroads.roads)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.label),
                  subtitle: Text(r.made),
                  trailing: const Icon(Icons.replay),
                  onTap: () => _start(context, r),
                ),
            ] else ...[
              Text(road.label, style: theme.textTheme.bodyMedium),
              if (original != null) ...[
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () {
                    final card = TwoLivesCard(
                      first: Legend.from(
                        original,
                        secondCareer:
                            original.secondCareer ?? legend.secondCareer,
                      ),
                      second: legend,
                    );
                    showShareSheet(
                      context,
                      card: card,
                      text: card.text,
                      canSend: !legend.tampered,
                    );
                  },
                  child: Text(tr('2つの人生を並べる', 'Compare both lives')),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: controller.returnHome,
                  child: Text(tr('元の人生に戻る', 'Back to the first life')),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _start(BuildContext context, Crossroad road) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(road.label),
        content: Text(
          tr(
            '強さはその日のまま、試合は引き直しになる。'
                '引退すると「もしもの人生」として別に残り、'
                '次の選手に残す点は増えない。',
            'You are as strong as you were that day, and every match is played afresh. It is kept apart as another life, and leaves no points for the next player.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr('やめる', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tr('その日に戻る', 'Go back')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!await controller.startWhatIf(road)) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(tr('この日には戻れなかった。', 'Could not go back to that day.')),
        ),
      );
    }
  }
}

/// もしもの途中でやめて、元の人生に戻る。**ここまでは残らない**ので確かめる。
Future<void> confirmReturnHome(
  BuildContext context,
  CareerController controller,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('元の人生に戻りますか', 'Go back to the first life?')),
      content: Text(
        tr(
          'もしもの人生は途中で終わり、記録に残りません。',
          'This other life ends here and is not recorded.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(tr('続ける', 'Keep playing')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(tr('戻る', 'Go back')),
        ),
      ],
    ),
  );
  if (ok == true) await controller.returnHome();
}

/// 季末の1行。「元の人生では…」。もしもの人生でなければ null。
String? originalLifeLine(CareerController controller) {
  final state = controller.state;
  final original = controller.original;
  if (state?.whatIf == null || original == null) return null;
  final then = controller.originalSeason(state!.year);
  if (then == null) {
    return tr('元の人生では、もう引退していた。', 'In your first life, you had already retired.');
  }
  final club = World.clubNameFor(then.clubId) ?? then.clubName;
  return tr(
    '元の人生では、この年$clubで${then.stats.appearances}試合'
        '${then.stats.goals}ゴール。${then.tier}部${then.leaguePosition}位だった。',
    'In your first life: ${plural(then.stats.appearances, 'game')} and ${plural(then.stats.goals, 'goal')} for $club, #${then.leaguePosition} in tier ${then.tier}.',
  );
}

/// 2つの人生を左右に並べた1枚。大きさは他の送る1枚と同じ。
class TwoLivesCard extends StatelessWidget {
  const TwoLivesCard({super.key, required this.first, required this.second});

  final Legend first;
  final Legend second;

  static const Color _paper = Color(0xFFF7F5EC);
  static const Color _ink = Color(0xFF26251F);
  static const Color _muted = Color(0xFF6B6A60);

  @override
  Widget build(BuildContext context) {
    String world(Legend l) => l.worldCupBest == WorldCupStage.none
        ? '-'
        : l.worldCupBest.label;
    final rows = <(String, String, String)>[
      (tr('出場', 'Games'), '${first.appearances}', '${second.appearances}'),
      (tr('ゴール', 'Goals'), '${first.goals}', '${second.goals}'),
      (tr('代表', 'Caps'), '${first.caps}', '${second.caps}'),
      (tr('最高の総合力', 'Peak'), '${first.peakOverall}', '${second.peakOverall}'),
      (tr('タイトル', 'Trophies'), '${first.titles}', '${second.titles}'),
      (tr('世界大会', 'World'), world(first), world(second)),
      (tr('引退後', 'After'), first.secondCareer.label, second.secondCareer.label),
    ];
    return SizedBox(
      width: cardWidth,
      height: cardHeight,
      child: ColoredBox(
        color: _paper,
        child: Column(
          children: [
            SizedBox(
              height: 156,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _side(first, tr('選んだ人生', 'The life you chose'))),
                  Expanded(child: _side(second, tr('もしもの人生', 'The other life'))),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Text(
                second.whatIf?.label ?? '',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final (label, a, b) in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          _value(a),
                          SizedBox(
                            width: 84,
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          _value(b),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: _ink,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                ShareText.appName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _value(String text) => Expanded(
    child: Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: _ink,
        // 数字は大きく、言葉は小さく。
        fontSize: int.tryParse(text) == null ? 12 : 19,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _side(Legend legend, String title) {
    final club = clubOfLegend(legend);
    final color = club == null ? _muted : ClubIdentity.of(club).primary;
    final on = readableOn(color);
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                color: on,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            PlayerPortrait(
              look: legend.look,
              club: club,
              squadNumber: legend.squadNumber,
              size: 68,
              backdrop: const Color(0xFFF2F0E6),
            ),
            const SizedBox(height: 4),
            Text(
              club?.name ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: on, fontSize: 12),
            ),
            Text(
              tr('${legend.retiredAge}歳で引退', 'Retired at ${legend.retiredAge}'),
              style: TextStyle(color: on, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  String get text => ShareText.compose([
    tr(
      '${second.whatIf?.label ?? ''}。2つの人生を比べた。',
      '${second.whatIf?.label ?? ''}? Two lives, side by side.',
    ),
    tr(
      '選んだ人生 ${first.appearances}試合${first.goals}ゴール、'
          'もしもの人生 ${second.appearances}試合${second.goals}ゴール。',
      'The life I chose: ${plural(first.appearances, 'game')}, ${plural(first.goals, 'goal')}. The other: ${plural(second.appearances, 'game')}, ${plural(second.goals, 'goal')}.',
    ),
  ]);
}
