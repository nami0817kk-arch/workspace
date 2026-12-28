import 'package:flutter/material.dart';

import '../../gm/difficulty.dart';
import '../../gm/profile.dart';
import '../../gm/scenario.dart';
import '../../l10n/lang.dart';
import '../art/title_art.dart';
import '../gm_controller.dart';
import '../howto_screen.dart';
import '../layout.dart';
import '../settings_screen.dart';
import 'style.dart';
import 'team_pick_screen.dart';

/// アプリの名前(ホーム画面とタイトル)。
String get appTitle => tr('バスケGM', 'Basuke GM');

/// ストアの名前(STORE_LISTING.md と同じ)。
String get appFullName => tr('バスケGM：バスケットボール球団の経営ゲーム', 'Basuke GM: Basketball Manager');

/// タイトルの画面(横画面)。左に絵と「続きから」「GMに就任する」、右に記録・実績・遊び方・設定。
class GmHomeScreen extends StatelessWidget {
  const GmHomeScreen({super.key, required this.c});
  final GmController c;

  Future<void> _start(BuildContext context) async {
    final car = c.career;
    if (car != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('新しく任される?', 'Take a new job?')),
          content: Text(tr('いまの任期の続きは消える。', 'Your current tenure will be erased.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('やめる', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('消して始める', 'Erase and start'))),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    final seed = c.newSeed();
    final pick = await Navigator.of(context).push<(int, Difficulty, int)>(MaterialPageRoute(builder: (_) => TeamPickScreen(seed: seed)));
    if (pick == null || !context.mounted) return;
    // 選ぶ画面で別のリーグに作り直したなら、その種で始める(D-3)
    final (team, difficulty, chosenSeed) = pick;
    if (!c.howtoSeen) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (ctx) => HowToScreen(onStart: () => Navigator.pop(ctx))));
      await c.markHowtoSeen();
    }
    c.newCareer(team, seed: chosenSeed, difficulty: difficulty);
  }

  /// お題を選んで始める(チームはお題に合わせて決まる)。
  Future<void> _scenario(BuildContext context) async {
    final s = await showDialog<Scenario>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('シナリオで始める', 'Start a scenario')),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final s in Scenario.values)
                // 遊ぶうちに出てくるお題(D-2): 出ていないものは「？？？」と、出る条件
                if (c.profile.scenarioOpen(s))
                  Card(
                    child: ListTile(
                      title: Text(s.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(tr('${s.goal}(期限 ${s.years}年)', '${s.goal} (${plural(s.years, 'year')})'), style: const TextStyle(fontSize: 12.5)),
                      onTap: () => Navigator.pop(ctx, s),
                    ),
                  )
                else
                  Card(
                    child: ListTile(
                      enabled: false,
                      title: const Text('???', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('(${scenarioLock(s) ?? ''})', style: const TextStyle(fontSize: 12.5)),
                    ),
                  ),
              if (c.career != null) Text(tr('始めると、いまの任期の続きは消える。', 'Starting erases your current tenure.'), style: TextStyle(fontSize: 12, color: GmColors.bad)),
            ]),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('やめる', 'Cancel')))],
      ),
    );
    if (s == null || !context.mounted) return;
    if (!c.howtoSeen) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (ctx) => HowToScreen(onStart: () => Navigator.pop(ctx))));
      await c.markHowtoSeen();
    }
    c.newScenario(s);
  }

  @override
  Widget build(BuildContext context) {
    final p = c.profile;
    final car = c.career;
    final left = Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Stack(children: [
        const TitleArt(height: 190),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: Column(children: [
            Text(appTitle,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black.withValues(alpha: 0.8), blurRadius: 10)],
                )),
            Text(tr('球団を勝たせろ', 'Win It All'),
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black.withValues(alpha: 0.8), blurRadius: 8)],
                )),
          ]),
        ),
      ]),
      const SizedBox(height: 14),
      if (car != null) ...[
        FilledButton.icon(
          onPressed: c.resume,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(tr('続きから(${car.season}年目・${car.me.def.short})', 'Continue (Year ${car.season}, ${car.me.def.short})'), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        const SizedBox(height: 8),
      ],
      (car == null ? FilledButton.icon : OutlinedButton.icon)(
        onPressed: () => _start(context),
        icon: const Icon(Icons.badge_rounded),
        label: Text(tr('GMに就任する', 'Become a GM')),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const Key('scenario'),
        onPressed: () => _scenario(context),
        icon: const Icon(Icons.flag_rounded),
        label: Text(tr('シナリオで始める', 'Start a scenario')),
      ),
    ]);
    final right = ListView(
      padding: EdgeInsets.zero,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('これまでの記録', 'Your records'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Wrap(spacing: 18, runSpacing: 6, children: [
                _stat(tr('任期', 'Tenures'), tr('${p.careers}回', '${p.careers}')),
                _stat(tr('優勝', 'Titles'), tr('${p.titles}回', '${p.titles}')),
                _stat(tr('1任期の最多優勝', 'Most titles in a tenure'), tr('${p.bestTitles}回', '${p.bestTitles}')),
                _stat(tr('最多勝', 'Most wins'), tr('${p.bestWins}勝', '${p.bestWins}')),
                _stat(tr('最高の格', 'Best GM level'), p.bestLevel == 0 ? '-' : 'Lv${p.bestLevel}'),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('実績 ${p.done.length}/${Achievement.values.length}', 'Achievements ${p.done.length}/${Achievement.values.length}'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              for (final a in Achievement.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Icon(p.has(a) ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
                        size: 18, color: p.has(a) ? GmColors.gold : GmColors.sub),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: a.title, style: TextStyle(fontWeight: FontWeight.bold, color: p.has(a) ? null : GmColors.sub)),
                        TextSpan(text: '  ${a.text}', style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                      ])),
                    ),
                  ]),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HowToScreen())),
              icon: const Icon(Icons.menu_book_rounded),
              label: Text(tr('遊び方', 'How to play')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(money: c.money))),
              icon: const Icon(Icons.settings_rounded),
              label: Text(tr('設定', 'Settings')),
            ),
          ),
        ]),
        const SizedBox(height: 10),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: contentMaxWidth(context, phone: 820)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(flex: 5, child: left),
                const SizedBox(width: 16),
                Expanded(flex: 5, child: right),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(String k, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: const TextStyle(fontSize: 12, color: GmColors.sub)),
        Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ]);
}
