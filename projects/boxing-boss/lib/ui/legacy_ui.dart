import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/gymbook.dart';
import '../game/rivalgyms.dart';
import '../game/world.dart';
import 'controller.dart';
import 'theme.dart';

/// ⑦ア 宿敵のジム（名簿・王者の数・今年の成績・方針）
class RivalGymsBox extends StatelessWidget {
  const RivalGymsBox({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    const pol = [('育成', 'Development'), ('精鋭', 'Elite'), ('興行', 'Promotion')];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final rg in g.rivalGyms)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: const EdgeInsets.all(12),
          decoration: cardDeco(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${rivals[rg.idx].name}（${tr(pol[rg.policy].$1, pol[rg.policy].$2)}）', style: ts(14, w: FontWeight.w700)),
            Text(tr('会長 ${rivals[rg.idx].bossJa}：${rivals[rg.idx].manJa}', 'Boss ${rivals[rg.idx].bossEn}: ${rivals[rg.idx].manEn}'), style: ts(11, c: C.sub, h: 1.4)),
            Text(tr('選手${rg.roster.length}人・王者${g.rivalChamps(rg)}人・今年${rg.yw}勝${rg.yl}敗・こちらとの対戦 ${rg.h2h >= 0 ? '+' : ''}${rg.h2h}', '${rg.roster.length} fighters · ${g.rivalChamps(rg)} champions · ${rg.yw}-${rg.yl} this year · vs you ${rg.h2h >= 0 ? '+' : ''}${rg.h2h}'),
                style: ts(12, c: C.text, h: 1.4)),
            if (rg.roster.isNotEmpty)
              Text(tr('看板：', 'Top man: ') + (rg.roster.reduce((a, b) => a.rating >= b.rating ? a : b)).name, style: ts(12, w: FontWeight.w700, c: C.gold)),
          ]),
        ),
    ]);
  }
}

/// ⑦カ ジムの歴史（歴代王者・ジムの記録・歴代会長・年間表彰）
class GymHistoryBox extends StatelessWidget {
  const GymHistoryBox({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final rc = g.records;
    const names = {
      'wins': ('最多勝', 'Most wins'), 'kos': ('最多KO', 'Most KOs'), 'streak': ('最長連勝', 'Longest win streak'), 'fastKo': ('最速KO（ラウンド）', 'Fastest KO (round)'),
      'def': ('最多防衛', 'Most defenses'), 'young': ('最年少王者', 'Youngest champion'), 'old': ('最年長王者', 'Oldest champion'), 'classes': ('最多階級制覇', 'Most divisions'),
    };
    final champs = [for (final c in ((g.x['champs'] as List?) ?? [])) c as Map];
    final aw = [for (final a in ((g.x['aw'] as List?) ?? [])) a as Map];
    Widget line(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Text(t, style: ts(12, h: 1.45)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (champs.isEmpty && rc.isEmpty) line(tr('まだ記録はない', 'No records yet')),
      for (final c in champs.reversed.take(12)) line(tr('王者：${c['n']}（${Belt.read(c['b']).ja}・${c['o']}に勝って・${c['a']}歳）', 'Champion: ${c['ne'] ?? c['n']} (${Belt.read(c['b']).en}, beat ${c['oe'] ?? c['o']}, age ${c['a']})')),
      for (final e in names.entries)
        if (rc[e.key] != null) line(tr('${e.value.$1}：${g.recName(rc[e.key] as Map)}（${(rc[e.key] as Map)['v']}）', '${e.value.$2}: ${g.recName(rc[e.key] as Map)} (${(rc[e.key] as Map)['v']})')),
      if (g.legacy.pastBosses.isNotEmpty)
        line(tr('歴代会長：${g.legacy.pastBosses.map(g.pastBossName).join('・')}${g.x['ended'] == 1 ? '' : '・${g.bossJa}'}', 'Bosses: ${g.legacy.pastBosses.map(g.pastBossName).join(', ')}${g.x['ended'] == 1 ? '' : ', ${g.bossEn}'}')),
      for (final a in aw.reversed.take(10)) line(tr('${awardsJa[(a['k'] as num).toInt()]}：${a['f']}', '${awardsEn[(a['k'] as num).toInt()]}: ${a['fe'] ?? a['f']}')),
    ]);
  }
}

/// ⑦エ 後継ぎ（60歳から指名・見習いに任せる仕事・会長を譲る）
class HeirBox extends StatelessWidget {
  const HeirBox({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final h = g.heir;
    if (!g.canNameHeir && h == null) {
      return Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(tr('後継ぎは会長が60歳になってから指名できる', 'You can name a successor from age 60'), style: ts(11, c: C.faint)));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (h != null)
          Text(tr('後継ぎ：${h['n']}（見習いとして${const {'coach': '指導', 'deal': '交渉', 'scout': 'スカウト'}[h['t']]}を任せている・継いだ時の腕 ${(g.heirSkill / 10).toStringAsFixed(1)}）', 'Successor: ${h['ne']} (handling ${const {'coach': 'coaching', 'deal': 'negotiations', 'scout': 'scouting'}[h['t']]}; skill on taking over ${(g.heirSkill / 10).toStringAsFixed(1)})'),
              style: ts(12, w: FontWeight.w700, h: 1.45)),
        for (final c in g.heirCandidates())
          Row(children: [
            Expanded(child: Text('${tr(c.$2, c.$3)}（${tr(const {'trainer': 'トレーナー', 'staff': 'マネージャー', 'kid': '会長の子'}[c.$1]!, const {'trainer': 'coach', 'staff': 'manager', 'kid': 'your child'}[c.$1]!)}）', style: ts(12))),
            for (final t in const ['coach', 'deal', 'scout'])
              TextButton(
                onPressed: () => ctl.act(() => g.nameHeir(c.$1, c.$2, c.$3, c.$4, t)),
                style: TextButton.styleFrom(minimumSize: const Size(0, 30), padding: const EdgeInsets.symmetric(horizontal: 6)),
                child: Text(tr(const {'coach': '指導', 'deal': '交渉', 'scout': 'スカウト'}[t]!, const {'coach': 'Coach', 'deal': 'Deals', 'scout': 'Scout'}[t]!), style: ts(11, w: FontWeight.w700, c: C.gold)),
              ),
          ]),
        if (h != null)
          OutlinedButton(
            onPressed: () => _handOver(context),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: C.red)),
            child: Text(tr('会長を譲る', 'Step down'), style: ts(13, w: FontWeight.w700, c: C.red)),
          ),
      ]),
    );
  }

  Future<void> _handOver(BuildContext context) => askHandOver(context, ctl);
}

/// 会長を譲る（最後の言葉を選ぶ）。後継ぎの欄と、設定の「会長を退く」から
Future<void> askHandOver(BuildContext context, GameController ctl) async {
  final w = await showDialog<int>(
    context: context,
    builder: (ctx) => SimpleDialog(
      backgroundColor: C.surface,
      title: Text(tr('最後の言葉', 'Parting words'), style: ts(16, w: FontWeight.w800)),
      children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 0), child: Text(tr('「選手を頼む」（選手の信頼が上がる）', '"Look after the fighters" (fighters trust the new boss)'), style: ts(13))),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 1), child: Text(tr('「ジムの色を守れ」（方針が続き、評判が上がる）', '"Keep the gym true to itself" (policy stays, reputation up)'), style: ts(13))),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 2), child: Text(tr('「好きにやれ」（方針を選び直せ、腕が上がる）', '"Do it your way" (new policy, more skill)'), style: ts(13))),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx), child: Text(tr('やめる', 'Cancel'), style: ts(13, c: C.sub))),
      ],
    ),
  );
  if (w != null) ctl.act(() => ctl.game.handOver(w));
}

/// ⑦キ 宿命のライバル（選手の様子に）
class DestinedBox extends StatelessWidget {
  const DestinedBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final d = ctl.game.destinedOf(f);
    if (d == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.red),
      child: Text(
          tr('宿命のライバル：${d['j']}（${rivals[(d['g'] as num).toInt()].nameJa}）・対戦成績 ${d['w']}勝${d['l']}敗${d['end'] == 1 ? '・引退した' : ''}',
              'Destined rival: ${d['e']} (${rivals[(d['g'] as num).toInt()].nameEn}) · head to head ${d['w']}-${d['l']}${d['end'] == 1 ? ' · retired' : ''}'),
          style: ts(13, w: FontWeight.w700, h: 1.45)),
    );
  }
}
