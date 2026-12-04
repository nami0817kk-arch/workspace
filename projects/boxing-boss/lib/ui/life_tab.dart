import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/life.dart';
import 'controller.dart';
import 'opp_sheet.dart';
import 'theme.dart';

/// 歩み：年表 → 名場面 → 戦績表
class LifeTab extends StatelessWidget {
  const LifeTab({super.key, required this.ctl, required this.f, this.wrap});
  final Widget Function(List<Widget>)? wrap; // 選手の画面では、畳んだ見出しの分を下げる入れ物で包む
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final life = f.life;
    final hl = f.highlights;
    final recs = g.history.where((h) => h.fighterId == f.id).toList().reversed.toList();
    final children = <Widget>[
      SectionTitle(tr('年表', 'Timeline')),
      if (life.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text(tr('まだ何もない', 'Nothing yet'), style: ts(12, c: C.faint))),
      for (final l in life) LifeRow(date: g.lifeDate(l), text: l.text, big: l.big),
      SectionTitle(tr('名場面', 'Great moments')),
      if (hl.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text(tr('大きな試合で生まれる', 'Big fights make them'), style: ts(12, c: C.faint))),
      for (final h in hl) LifeRow(date: g.lifeDate(LifeLine(h.week, h.age, '', '', false)), text: h.text, big: true, star: true),
      SectionTitle(tr('戦績表', 'Fight record'), trailing: Text(f.record, style: ts(11, c: C.faint))),
      // 古い試合は記録から消える（ジム全体で300試合まで）。行の数と通算が合わないときは、直近の何試合かを書く
      if (recs.length < f.wins + f.losses + f.draws)
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Text(tr('直近${recs.length}試合（通算は${f.record}）', 'Last ${recs.length} fights (career: ${f.record})'), style: ts(11, c: C.faint))),
      for (final h in recs)
        InkWell(
          onTap: () {
            final n = g.worldOf(f.cls).ranked.values.expand((l) => l).where((n) => n.fullName == h.opp).firstOrNull;
            if (n != null) showOppSheet(context, ctl, f, n);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(children: [
              SizedBox(width: 74, child: Text(g.lifeDate(LifeLine(h.week, 0, '', '', false)).split('（').first.split(' (').first, style: ts(11, c: C.faint))),
              Container(
                width: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: h.result == 1 ? C.redDeep : C.surface2, borderRadius: BorderRadius.circular(4)),
                child: Text(h.result == 1 ? tr('勝', 'W') : h.result == 0 ? tr('分', 'D') : tr('負', 'L'), style: ts(11, w: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(h.opp, style: ts(13), overflow: TextOverflow.ellipsis)),
              Text('${h.method.label}${h.method.name == 'decision' || h.method.name == 'draw' ? '' : ' ${h.round}R'}${h.title != null ? '・${h.title!.label}' : ''}', style: ts(11, c: h.title != null ? C.gold : C.sub)),
            ]),
          ),
        ),
    ];
    return wrap?.call(children) ?? ListView(padding: const EdgeInsets.only(bottom: 32), children: children);
  }
}

class LifeRow extends StatelessWidget {
  const LifeRow({super.key, required this.date, required this.text, this.big = false, this.star = false});
  final String date, text;
  final bool big, star;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 3, 16, 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 4, right: 8), child: Icon(star ? Icons.star : Icons.circle, size: star ? 14 : 7, color: big ? C.gold : C.faint)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(date, style: ts(11, c: C.faint)),
              Text(text, style: ts(13, w: big ? FontWeight.w700 : FontWeight.w400, c: big ? C.gold : C.text, h: 1.4)),
            ]),
          ),
        ]),
      );
}

/// 殿堂から開く：引退した選手の歩み
Future<void> showHallLife(BuildContext context, GameController ctl, HallEntry h) => showSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(0, 0, 0, 16), children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Text(tr('${h.name}の歩み', '${h.name}\'s story'), style: tsH(19))),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(h.record, style: ts(12, c: C.sub))),
          if (h.life.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(tr('記録が残っていない', 'No record kept'), style: ts(12, c: C.faint))),
          for (final m in h.life)
            LifeRow(
                date: ctl.game.lifeDate(LifeLine(((m as Map)['w'] as num).toInt(), (m['a'] as num).toInt(), '', '', false)),
                text: tr('${m['j']}', '${m['e']}'),
                big: m['b'] == 1),
        ]),
      ),
    );
