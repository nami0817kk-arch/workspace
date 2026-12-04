import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/game.dart';
import '../game/lang.dart';
import '../game/stats.dart';
import 'controller.dart';
import 'face.dart';
import 'fighter_screen.dart';
import 'theme.dart';
import 'fighter_strip.dart';
import '../game/goals.dart';
import '../game/career.dart';
import '../game/world.dart';
import 'rankings_view.dart';

/// 選手の一覧（総合の力・階級・ランキングと王座・戦績・状態）。並べ替え・絞り込み（状態と階級）と全階級のランキング
class FightersScreen extends StatefulWidget {
  const FightersScreen({super.key, required this.ctl});
  final GameController ctl;
  @override
  State<FightersScreen> createState() => _FightersScreenState();
}

enum _Sort { ovr, cls, rank }

/// 絞り込みの状態（2026-12-04）
enum _Filter { all, free, booked, worn, ranked, amateur }

/// 絞り込みが選手に当てはまるか
bool _match(Game g, Fighter f, _Filter k) => switch (k) {
      _Filter.all => true,
      _Filter.free => f.licensed && g.nextFixture(f) == null,
      _Filter.booked => g.nextFixture(f) != null,
      _Filter.worn => f.injured || f.fatigue >= 70,
      _Filter.ranked => f.licensed && (g.beltsOf(f).isNotEmpty || Tier.values.any((t) => g.rankOf(f, t) != null)),
      _Filter.amateur => !f.licensed,
    };

class _FightersScreenState extends State<FightersScreen> {
  // 並べ替えと絞り込みは、ほかのタブへ移っても残す（アプリを閉じると戻る）
  static _Sort sort = _Sort.ovr;
  static _Filter filter = _Filter.all;
  static int? cls;

  /// ランキングの並べ替えの重み：王者（上の段ほど先）→ 上の段の順位 → ランキング外
  int _rankKey(Fighter f) {
    final g = widget.ctl.game;
    final belts = g.beltsOf(f);
    if (belts.isNotEmpty) return -1000 - belts.map((b) => b.tier.index).reduce((a, b) => a > b ? a : b) * 100;
    for (final t in Tier.values.reversed) {
      final r = g.rankOf(f, t);
      if (r != null) return (2 - t.index) * 100 + r;
    }
    return 10000;
  }

  @override
  Widget build(BuildContext context) {
    final ctl = widget.ctl, g = ctl.game;
    final classes = {for (final f in g.fighters) f.cls}.toList()..sort();
    if (cls != null && !classes.contains(cls)) cls = null;
    final list = [for (final f in g.fighters) if (_match(g, f, filter) && (cls == null || f.cls == cls)) f];
    final narrowed = filter != _Filter.all || cls != null;
    switch (sort) {
      case _Sort.ovr:
        list.sort((a, b) => b.overall.compareTo(a.overall));
      case _Sort.cls:
        list.sort((a, b) => a.cls != b.cls ? a.cls.compareTo(b.cls) : b.overall.compareTo(a.overall));
      case _Sort.rank:
        list.sort((a, b) {
          final c = _rankKey(a).compareTo(_rankKey(b));
          return c != 0 ? c : b.overall.compareTo(a.overall);
        });
    }
    final labels = {_Sort.ovr: tr('総合', 'Overall'), _Sort.cls: tr('階級', 'Class'), _Sort.rank: tr('ランキング', 'Rank')};
    final fLabels = {
      _Filter.all: tr('すべて', 'All'),
      _Filter.free: tr('試合なし', 'No fight'),
      _Filter.booked: tr('試合あり', 'Booked'),
      _Filter.worn: tr('怪我・疲れ', 'Hurt / tired'),
      _Filter.ranked: tr('ランカー・王者', 'Ranked / champs'),
      _Filter.amateur: tr('ライセンスなし', 'No license'),
    };
    Widget chip(String label, bool on, VoidCallback tap) => ChoiceChip(
          label: Text(label, style: ts(12, w: FontWeight.w700, c: on ? Colors.white : C.text)),
          selected: on,
          selectedColor: C.redDeep,
          backgroundColor: C.surface2,
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          onSelected: (_) => tap(),
        );
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      TabBanner(asset: 'assets/banner/players.jpg', title: tr('選手', 'Fighters'), sub: narrowed
              ? tr('表示 ${list.length}人／全${g.fighters.length}人・枠${g.gym.slots}', 'Showing ${list.length} of ${g.fighters.length} · ${g.gym.slots} slots')
              : tr('${g.fighters.length}人／枠${g.gym.slots}', '${g.fighters.length} / ${g.gym.slots} slots')),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Row(children: [
          Expanded(child: Text(tr('数字は総合の力（世界王者で80前後）。タップで能力と練習の献立。', 'Number = overall (world champions sit around 80). Tap for ratings and training.'), style: ts(12, c: C.sub, h: 1.4))),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => openRankings(context, ctl),
            icon: const Icon(Icons.leaderboard, size: 16, color: C.gold),
            label: Text(tr('ランキング', 'Rankings'), style: ts(12, w: FontWeight.w700, c: C.gold)),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 10), side: const BorderSide(color: C.goldEdge)),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Row(children: [
          Text(tr('並べ替え', 'Sort'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          const SizedBox(width: 8),
          for (final k in _Sort.values)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: chip(labels[k]!, k == sort, () => setState(() => sort = k)),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(tr('絞り込み', 'Filter'), style: ts(12, w: FontWeight.w700, c: C.sub))),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final k in _Filter.values) chip(fLabels[k]!, k == filter, () => setState(() => filter = k)),
              Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: cls != null ? C.redDeep : C.surface2, borderRadius: BorderRadius.circular(8)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    key: const ValueKey('cls-filter'),
                    value: cls,
                    isDense: true,
                    dropdownColor: C.surface2,
                    iconEnabledColor: C.text,
                    style: ts(12, w: FontWeight.w700, c: C.text),
                    items: [
                      DropdownMenuItem<int?>(value: null, child: Text(tr('全階級', 'All classes'), style: ts(12, w: FontWeight.w700, c: C.text))),
                      for (final c in classes) DropdownMenuItem<int?>(value: c, child: Text(weightClasses[c].label, style: ts(12, w: FontWeight.w700, c: C.text))),
                    ],
                    selectedItemBuilder: (_) => [
                      Text(tr('全階級', 'All classes'), style: ts(12, w: FontWeight.w700, c: C.text)),
                      for (final c in classes) Text(weightClasses[c].label, style: ts(12, w: FontWeight.w700, c: Colors.white)),
                    ],
                    onChanged: (v) => setState(() => cls = v),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Center(child: Text(tr('当てはまる選手はいません', 'No fighters match'), style: ts(13, c: C.sub))),
        ),
      for (final f in list) _Row(ctl: ctl, f: f),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => openFighter(context, ctl, f.id),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.all(12),
          decoration: cardDeco(),
          child: Row(children: [
            Face(seed: f.faceSeed, art: f.face, size: 54, hurt: f.injured),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(f.fullName, style: ts(16, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 6),
                  Chip2(f.license.label),
                ]),
                const SizedBox(height: 2),
                Text('${tr('${f.age}歳', 'Age ${f.age}')}・${weightClasses[f.cls].label}・${f.stance.label}・${f.record}', style: ts(12, c: C.sub)),
                const SizedBox(height: 2),
                if (f.licensed) Builder(builder: (_) {
                  final (st, sc) = standingLine(ctl.game, f);
                  final champ = ctl.game.beltsOf(f).isNotEmpty;
                  return champ
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(color: const Color(0xFF3A2E12), borderRadius: BorderRadius.circular(4), border: Border.all(color: C.gold)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.emoji_events, size: 13, color: C.gold),
                            const SizedBox(width: 3),
                            Flexible(child: Text(st, style: ts(12, w: FontWeight.w800, c: C.gold))),
                          ]),
                        )
                      : Text(st, style: ts(12, w: FontWeight.w700, c: sc));
                }),
                const SizedBox(height: 4),
                Builder(builder: (_) {
                  final (a, ac) = nextFightLine(ctl.game, f);
                  final (b, bc) = loadLine(ctl.game, f);
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(a, style: ts(11.5, w: FontWeight.w700, c: ac, h: 1.35)),
                    Text(b, style: ts(11.5, c: bc, h: 1.35)),
                    if (ctl.game.goalProgress(f).isNotEmpty) Text(ctl.game.goalProgress(f), style: ts(11.5, c: C.gold, h: 1.35)),
                  ]);
                }),
                if (f.injured || f.fatigue >= 70) ...[
                const SizedBox(height: 6),
                Row(children: [
                  if (f.injured) Chip2(tr('怪我 あと${f.injuryWeeks}週', 'Injured ${f.injuryWeeks}wk'), color: C.redDeep),
                  if (!f.injured && f.fatigue >= 70) Chip2(tr('疲れ ${f.fatigue.round()}', 'Fatigue ${f.fatigue.round()}'), color: const Color(0xFF5A3D12), fg: C.warn),
                ]),
                ],
              ]),
            ),
            Column(children: [
              Text('${f.ovr}', style: ts(26, w: FontWeight.w700, c: f.overall >= 14 ? C.gold : C.text)),
              Text(tr('総合', 'OVR'), style: ts(10, c: C.faint)),
            ]),
          ]),
        ),
      );
}
