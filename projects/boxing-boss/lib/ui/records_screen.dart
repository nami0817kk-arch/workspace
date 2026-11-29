import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/game.dart';
import '../game/lang.dart';
import '../game/legacy.dart';
import '../game/stats.dart';
import '../game/world.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';

/// 記録：階級ごとのランキングと王者・殿堂・宿敵
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key, required this.ctl});
  final GameController ctl;
  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  int? cls;
  Tier tier = Tier.japan;

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game;
    final classes = {...g.fighters.map((f) => f.cls)}.toList()..sort();
    final c = cls != null && classes.contains(cls) ? cls! : (classes.isNotEmpty ? classes.first : 8);
    final w = g.worldOf(c);
    final list = g.ranking(c, tier);
    final titles = g.history.where((h) => h.result == 1 && h.title != null).length;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text(tr('記録', 'Records'), style: ts(24, w: FontWeight.w700))),
      FirstHint(seen: g.hintSeen('records'), onClose: () => widget.ctl.seeHint('records'), text: tr('ランキングと王者、殿堂、年表、宿敵のジムを見る。世界は4団体それぞれに王者がいる。', 'Rankings, champions, Hall of Fame, timeline and rival gyms. The world has four sanctioning bodies.')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          _Num(tr('勝ち', 'Wins'), '${g.history.where((h) => h.result == 1).length}'),
          _Num(tr('王座獲得', 'Titles won'), '$titles'),
          _Num(tr('殿堂', 'Hall of Fame'), '${g.hall.length}'),
        ]),
      ),
      SectionTitle(tr('ランキング', 'Rankings')),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          for (final k in classes)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(weightClasses[k].label, style: ts(12, w: FontWeight.w700, c: k == c ? Colors.white : C.text)),
                selected: k == c,
                selectedColor: C.redDeep,
                backgroundColor: C.surface2,
                showCheckmark: false,
                onSelected: (_) => setState(() => cls = k),
              ),
            ),
        ]),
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
      // 王者（世界は4団体）
      for (final t in Belt.of(tier)) _champBox(g, c, t, w.champs[t] ?? 0),
      for (var i = 0; i < list.length; i++) _RankRow(rank: i + 1, entry: list[i]),
      SectionTitle(tr('殿堂', 'Hall of Fame')),
      if (g.hall.isEmpty)
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text(tr('王座を取った選手、15勝以上した選手が引退すると入る。', 'Champions and 15-win fighters enter when they retire.'), style: ts(12, c: C.sub))),
      for (final h in g.hall)
        ListTile(
          leading: Face(seed: h.face, art: h.face, size: 40),
          title: Text(h.name, style: ts(14, w: FontWeight.w700)),
          subtitle: Text('${weightClasses[h.cls].label}・${h.record}${h.belts.isEmpty ? '' : '・${h.belts.map((b) => Belt.fromKey(b).label).join('・')}${tr('王座', ' titles')}'}', style: ts(12, c: C.sub)),
        ),
      SectionTitle(tr('会長', 'The boss'), trailing: Text(tr('${g.legacy.gen}代目', 'Generation ${g.legacy.gen}'), style: ts(11, c: C.faint))),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${g.bossName}（${tr('${g.legacy.bossAge}歳', 'age ${g.legacy.bossAge}')}・${g.bg.label}・${tr('腕', 'skill')} ${g.legacy.level}/10）', style: ts(14, w: FontWeight.w700)),
          if (g.legacy.pastBosses.isNotEmpty)
            Text(tr('歴代：${g.legacy.pastBosses.map((b) => b.split('|').first).join('・')}', 'Past bosses: ${g.legacy.pastBosses.map((b) => b.split('|').first).join(', ')}'), style: ts(12, c: C.sub)),
        ]),
      ),
      SectionTitle(tr('年表', 'Timeline')),
      for (final e in g.legacy.timeline.reversed.take(30))
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 64, child: Text(tr('${2027 + (e.week + 13) ~/ 52}年', '${2027 + (e.week + 13) ~/ 52}'), style: ts(12, c: C.faint))),
            Expanded(child: Text(e.text, style: ts(13, h: 1.4))),
          ]),
        ),
      if (g.legacy.feuds.isNotEmpty) ...[
        SectionTitle(tr('因縁', 'Grudges')),
        for (final fd in g.legacy.feuds)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(tr('${g.fighter(fd.fighterId)?.shortName ?? ''} と ${fd.npc.fullName}（${rivals[fd.rival].nameJa}）', '${g.fighter(fd.fighterId)?.shortName ?? ''} vs ${fd.npc.fullName} (${rivals[fd.rival].nameEn})'), style: ts(13, c: C.red)),
          ),
      ],
      SectionTitle(tr('宿敵のジム', 'Rival gyms')),
      for (final r in rivals)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r.name}（${r.tier.label}）', style: ts(14, w: FontWeight.w700)),
            Text(tr('会長 ${r.bossJa}：${r.manJa}', 'Boss ${r.bossEn}: ${r.manEn}'), style: ts(12, c: C.sub, h: 1.4)),
          ]),
        ),
    ]);
  }
}

class _Num extends StatelessWidget {
  const _Num(this.l, this.v);
  final String l, v;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: ts(11, c: C.sub)), Text(v, style: ts(20, w: FontWeight.w700))]),
        ),
      );
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.rank, required this.entry});
  final int rank;
  final Object entry;
  @override
  Widget build(BuildContext context) {
    final mine = entry is Fighter;
    final name = mine ? (entry as Fighter).fullName : (entry as Npc).fullName;
    final rec = mine ? (entry as Fighter).record : (entry as Npc).record;
    final face = mine ? Face(seed: (entry as Fighter).faceSeed, art: (entry as Fighter).face, size: 32) : Face(seed: (entry as Npc).seed, art: (entry as Npc).face, size: 32);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: mine ? C.redDeep : C.surface, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        SizedBox(width: 26, child: Text('$rank', style: ts(14, w: FontWeight.w700, c: mine ? Colors.white : C.sub))),
        face,
        const SizedBox(width: 8),
        Expanded(child: Text(name, style: ts(13, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
        if (!mine && (entry as Npc).rival >= 0) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(tr('宿敵', 'Rival'), color: C.redDeep)),
        Text(rec, style: ts(11, c: mine ? Colors.white70 : C.sub)),
      ]),
    );
  }
}

Widget _champBox(Game g, int c, Belt t, int champId) {
  final champNpc = champId > 0 ? g.npcById(c, champId) : null;
  final champMine = champId < 0 ? g.fighter(-champId) : null;
  return Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: const Color(0xFF2A2412), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.gold)),
    child: Row(children: [
      const Icon(Icons.emoji_events, color: C.gold),
      const SizedBox(width: 8),
      if (champMine != null) Face(seed: champMine.faceSeed, art: champMine.face, size: 40) else if (champNpc != null) Face(seed: champNpc.seed, art: champNpc.face, size: 40),
      const SizedBox(width: 8),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.world ? tr('${Org.values[t.org].ja}（${Org.values[t.org].short}）世界王者', '${Org.values[t.org].en} (${Org.values[t.org].short}) champion') : tr('${t.ja}王者', '${t.en} champion'), style: ts(11, c: C.gold)),
          Text(champMine?.fullName ?? champNpc?.fullName ?? tr('空位', 'Vacant'), style: ts(15, w: FontWeight.w700, c: champMine != null ? C.gold : C.text)),
          Text(champMine != null ? tr('自分のジム・${champMine.record}', 'Your gym · ${champMine.record}') : champNpc != null ? '${champNpc.record}${champNpc.rival >= 0 ? tr('・宿敵', ' · rival') : ''}${champNpc.rating >= 18 ? tr('・絶対王者', ' · dominant champion') : ''}' : '', style: ts(11, c: C.sub)),
        ]),
      ),
    ]),
  );
}
