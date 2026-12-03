import 'package:flutter/material.dart';

import '../game/lang.dart';
import 'controller.dart';
import 'end_screen.dart';
import 'fighters_screen.dart';
import 'fights_screen.dart';
import 'gym_screen.dart';
import 'scout_screen.dart';
import 'sound.dart';
import 'start_screen.dart';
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
        home: ListenableBuilder(listenable: ctl, builder: (context, _) => !ctl.started
                ? StartScreen(ctl: ctl)
                : ctl.game.x['ended'] == 1
                    ? EndScreen(ctl: ctl) // ジムを手放した：歴代の記録を見て、新しく始める
                    : Shell(key: ObjectKey(ctl.game), ctl: ctl)),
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
  void initState() {
    super.initState();
    Sound.bgm('bgm_gym');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.ctl,
        builder: (context, _) {
          final pages = [
            HomeScreen(ctl: widget.ctl, goTab: (i) => setState(() => tab = i)),
            FightersScreen(ctl: widget.ctl),
            FightsScreen(ctl: widget.ctl),
            ScoutScreen(ctl: widget.ctl, asTab: true),
            GymScreen(ctl: widget.ctl),
          ];
          return Scaffold(
            body: SafeArea(bottom: false, child: IndexedStack(index: tab, children: pages)),
            bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: tr('ホーム', 'Home')),
                NavigationDestination(icon: const Icon(Icons.groups_outlined), selectedIcon: const Icon(Icons.groups), label: tr('選手', 'Fighters')),
                NavigationDestination(icon: const Icon(Icons.calendar_month_outlined), selectedIcon: const Icon(Icons.calendar_month), label: tr('予定', 'Schedule')),
                NavigationDestination(icon: const Icon(Icons.person_search_outlined), selectedIcon: const Icon(Icons.person_search), label: tr('スカウト', 'Scouting')),
                NavigationDestination(icon: const Icon(Icons.fitness_center_outlined), selectedIcon: const Icon(Icons.fitness_center), label: tr('ジム', 'Gym')),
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
