import 'package:flutter/material.dart';

import '../game/lang.dart';
import 'controller.dart';
import 'fighters_screen.dart';
import 'home_screen.dart';
import 'theme.dart';

class BoxingApp extends StatelessWidget {
  const BoxingApp({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Boxing Boss',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: Shell(ctl: ctl),
      );
}

/// 下のタブ5つ：ホーム／選手／試合／ジム／記録
class Shell extends StatefulWidget {
  const Shell({super.key, required this.ctl, this.initialTab = 0});
  final GameController ctl;
  final int initialTab;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int tab = widget.initialTab;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.ctl,
        builder: (context, _) {
          final pages = [
            HomeScreen(ctl: widget.ctl, goTab: (i) => setState(() => tab = i)),
            FightersScreen(ctl: widget.ctl),
            SoonScreen(title: tr('試合', 'Fights'), body: tr('届いた試合の話・日程・結果を、次に作ります。', 'Offers, schedule and results come next.')),
            SoonScreen(title: tr('ジム', 'Gym'), body: tr('お金・設備・トレーナー・スカウトを、このあと作ります。', 'Money, facilities, trainers and scouting come later.')),
            SoonScreen(title: tr('記録', 'Records'), body: tr('ランキング・王者・殿堂・宿敵を、このあと作ります。', 'Rankings, champions, hall of fame and rivals come later.')),
          ];
          return Scaffold(
            body: SafeArea(bottom: false, child: IndexedStack(index: tab, children: pages)),
            bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: tr('ホーム', 'Home')),
                NavigationDestination(icon: const Icon(Icons.groups_outlined), selectedIcon: const Icon(Icons.groups), label: tr('選手', 'Fighters')),
                NavigationDestination(icon: const Icon(Icons.sports_mma_outlined), selectedIcon: const Icon(Icons.sports_mma), label: tr('試合', 'Fights')),
                NavigationDestination(icon: const Icon(Icons.fitness_center_outlined), selectedIcon: const Icon(Icons.fitness_center), label: tr('ジム', 'Gym')),
                NavigationDestination(icon: const Icon(Icons.emoji_events_outlined), selectedIcon: const Icon(Icons.emoji_events), label: tr('記録', 'Records')),
              ],
            ),
          );
        },
      );
}

class SoonScreen extends StatelessWidget {
  const SoonScreen({super.key, required this.title, required this.body});
  final String title, body;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: ts(22, w: FontWeight.w700)),
          const SizedBox(height: 12),
          Text(body, style: ts(14, c: C.sub, h: 1.6)),
        ]),
      );
}
