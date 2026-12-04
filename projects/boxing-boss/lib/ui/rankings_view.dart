import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/stats.dart';
import '../game/world.dart';
import 'controller.dart';
import 'records_screen.dart';
import 'theme.dart';

/// ランキングを1枚の画面で開く（選手の一覧の右上から）
void openRankings(BuildContext context, GameController ctl, {int? cls}) => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ListenableBuilder(
        listenable: ctl,
        builder: (context, _) => Scaffold(
          appBar: AppBar(backgroundColor: C.bg, title: Text(tr('ランキング', 'Rankings'), style: ts(17, w: FontWeight.w700))),
          body: ListView(padding: const EdgeInsets.only(top: 8, bottom: 24), children: [RankingsPanel(ctl: ctl, cls: cls)]),
        ),
      ),
    ));

/// 階級（全部）と段（日本・東洋・世界）を選んで、王者と順位を見る。自分の選手がいる階級に印
class RankingsPanel extends StatefulWidget {
  const RankingsPanel({super.key, required this.ctl, this.cls});
  final GameController ctl;
  final int? cls;
  @override
  State<RankingsPanel> createState() => _RankingsPanelState();
}

class _RankingsPanelState extends State<RankingsPanel> {
  late int? cls = widget.cls;
  Tier tier = Tier.japan;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game;
    final own = {...g.fighters.map((f) => f.cls)};
    final first = own.isEmpty ? 8 : (own.toList()..sort()).first;
    final c = cls ?? first;
    // 自分の選手がいる階級を先に並べ、そのあと軽い順に全階級
    final order = [...(own.toList()..sort()), for (var k = 0; k < weightClasses.length; k++) if (!own.contains(k)) k];
    final w = g.worldOf(c);
    final list = g.ranking(c, tier);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          for (final k in order)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                avatar: own.contains(k) ? Icon(Icons.person, size: 14, color: k == c ? Colors.white : C.gold) : null,
                label: Text(weightClasses[k].label, style: ts(12, w: FontWeight.w700, c: k == c ? Colors.white : own.contains(k) ? C.gold : C.text)),
                selected: k == c,
                selectedColor: C.redDeep,
                backgroundColor: C.surface2,
                showCheckmark: false,
                onSelected: (_) => setState(() => cls = k),
              ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Text(tr('人の印は自分の選手がいる階級', 'The person icon marks classes where you have a fighter'), style: ts(11, c: C.faint)),
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SegmentedButton<Tier>(
          segments: [for (final t in Tier.values) ButtonSegment(value: t, label: Text(t.label, style: ts(12, w: FontWeight.w700)))],
          selected: {tier},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => tier = s.first),
        ),
      ),
      const SizedBox(height: 8),
      for (final t in Belt.of(tier)) champBox(context, widget.ctl, g, c, t, w.champs[t] ?? 0, tier),
      for (var i = 0; i < list.length; i++) RankRow(ctl: widget.ctl, tier: tier, rank: i + 1, entry: list[i]),
      if (list.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(tr('まだランキングがない', 'No rankings yet'), style: ts(13, c: C.sub))),
    ]);
  }
}

/// 自分の選手がその階級にいるか（いなければ相手の札は開かない）
bool hasFighterIn(GameController ctl, int cls) => ctl.game.fighters.any((Fighter f) => f.cls == cls);
