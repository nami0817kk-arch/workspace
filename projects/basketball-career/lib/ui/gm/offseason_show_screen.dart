import 'package:flutter/material.dart';

import '../../gm/career.dart';
import '../../gm/offseason_show.dart';
import '../../gm/player.dart';
import '../../l10n/lang.dart';
import '../gm_controller.dart';
import 'common.dart';
import 'style.dart';

/// 自由契約を1日進め、その日の動きを見せる。
Future<void> nextFaDayWithReport(BuildContext context, GmController c) {
  final car = c.career!;
  final snap = faSnapshot(car);
  c.nextFaDay();
  if (car.faDay == snap.day) return Future.value();
  return showFaDayReport(Navigator.of(context), c, faDayReport(car, snap));
}

String _pct(double v) => '${(v * 100).round()}%';

/// 自由契約の最終日: このオフの勝ち組・負け組(2026-11-16、2K27 の FA の終わりのまとめ)。
List<Widget> _balance(Career car) {
  final (win, lose) = faBalance(car);
  if (win.isEmpty && lose.isEmpty) return const [];
  Widget line(FaBalance b, bool good) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1.5),
    child: Row(children: [
      TeamBadge(team: b.team, size: 18),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          good ? tr('${car.teams[b.team].def.short}(${b.names.take(2).join('・')})', '${car.teams[b.team].def.short} (${b.names.take(2).join(', ')})') : car.teams[b.team].def.short,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: b.team == car.mine ? FontWeight.bold : null, color: b.team == car.mine ? GmColors.ball : null),
        ),
      ),
      Text('${b.net > 0 ? '+' : ''}${b.net}', style: TextStyle(fontWeight: FontWeight.bold, color: good ? GmColors.good : GmColors.bad)),
    ]),
  );
  return [
    Text(tr('このオフの勝ち組・負け組', 'Offseason winners and losers'), style: TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball)),
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final b in win) line(b, true)])),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final b in lose) line(b, false)])),
    ]),
    Text(tr('数字は取った選手と出ていった選手の力の差(力70を超えた分)。', 'Net OVR gained minus lost, counting only OVR above 70.'), style: TextStyle(fontSize: 11, color: GmColors.sub)),
    const SizedBox(height: 8),
  ];
}

/// 自由契約の1日の発表。自分の申し込みの結果・その日の契約・まだ決まっていない大物。
Future<void> showFaDayReport(NavigatorState nav, GmController c, FaDayReport r) {
  final car = c.career!;
  Widget moveLine(FaMove m) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1.5),
        child: Row(children: [
          TeamBadge(team: m.team, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text('${m.name}(OVR${shown(m.ovr)})', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: m.team == car.mine ? FontWeight.bold : null, color: m.team == car.mine ? GmColors.good : null)),
          ),
          Text(tr('${m.years}年 ${money(m.salary)}', '${m.years}-yr ${money(m.salary)}'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
        ]),
      );

  Widget bidLine(BidResult b) {
    final (IconData icon, Color color, String text) = switch (b.outcome) {
      BidOutcome.signed => (Icons.check_circle_rounded, GmColors.good, tr('${b.name}が申し込みを受けた(${b.move!.years}年 ${money(b.move!.salary)})', '${b.name} accepted your offer (${b.move!.years}-yr ${money(b.move!.salary)})')),
      BidOutcome.lost => (Icons.cancel_rounded, GmColors.bad, tr('${b.name}は${car.teams[b.move!.team].def.short}を選んだ(${b.move!.years}年 ${money(b.move!.salary)})', '${b.name} chose ${car.teams[b.move!.team].def.short} (${b.move!.years}-yr ${money(b.move!.salary)})')),
      BidOutcome.pending => (
          Icons.hourglass_top_rounded,
          GmColors.gold,
          // 見込みは「ほかのチームと比べて選ばれる見込み」。ほかに申し込みが無いと100%になり、
          // 「まだ迷っている。見込み100%」と食い違って見えた(2026-11-23)
          b.rivalsAfter == 0
              ? tr('${b.name}はまだ返事をしていない。申し込みは自分のチームだけ(このまま返事が来れば取れる)', '${b.name} has not replied. Yours is the only offer (you get him if he accepts).')
              : tr(
                  '${b.name}はまだ迷っている。ほかのチームより選ばれる見込み ${_pct(b.chanceBefore)} → ${_pct(b.chanceAfter)}'
                  '${b.rivalsAfter > b.rivalsBefore ? '(新しく${b.rivalsAfter - b.rivalsBefore}チームが申し込んだ)' : ''}',
                  '${b.name} is still deciding. Chance he picks you over other teams: ${_pct(b.chanceBefore)} -> ${_pct(b.chanceAfter)}'
                  '${b.rivalsAfter > b.rivalsBefore ? ' (${plural(b.rivalsAfter - b.rivalsBefore, 'new team')} offered)' : ''}',
                )
        ),
      BidOutcome.dropped => (Icons.remove_circle_outline_rounded, GmColors.sub, tr('${b.name}への申し込みは取り消しになった(人数か年俸の枠が足りない)', 'Your offer to ${b.name} was withdrawn (not enough roster or cap room)')),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
      ]),
    );
  }

  final quiet = r.mine.isEmpty && r.signed.isEmpty && !r.newSheet;
  return showDialog<void>(
    context: nav.context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('自由契約 ${r.day}日目の動き', 'Free agency, day ${r.day}')),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            if (r.newSheet)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: GmColors.panelHi, borderRadius: BorderRadius.circular(8), border: Border.all(color: GmColors.gold)),
                child: Text(tr('${car.sheetPlayer?.name ?? '自分の選手'}にオファーシートが届いた。契約の画面で、残すか見送るかを決める。', '${car.sheetPlayer?.name ?? 'Your player'} received an offer sheet. Decide on the Contracts screen whether to match or let him go.'),
                    style: const TextStyle(color: GmColors.gold, fontWeight: FontWeight.bold, height: 1.4)),
              ),
            if (r.mine.isNotEmpty) ...[
              Text(tr('自分の申し込み', 'Your offers'), style: TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball)),
              for (final b in r.mine) bidLine(b),
              const SizedBox(height: 8),
            ],
            if (r.signed.isNotEmpty) ...[
              Text(tr('この日の契約(${r.signed.length}件)', 'Signings today (${r.signed.length})'), style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball)),
              for (final m in r.signed.take(8)) moveLine(m),
              if (r.signed.length > 8) Text(tr('ほか${r.signed.length - 8}件', '${r.signed.length - 8} more'), style: const TextStyle(color: GmColors.sub, fontSize: 12)),
              const SizedBox(height: 8),
            ],
            if (quiet) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('この日は大きな動きがなかった。', 'A quiet day.'), style: const TextStyle(color: GmColors.sub))),
            if (r.open.isNotEmpty && r.daysLeft > 0) ...[
              Text(tr('まだ決まっていない大物', 'Top free agents still available'), style: TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball)),
              for (final (p, n) in r.open)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(children: [
                    Expanded(child: Text(tr('${p.name}(${p.pos.short}・OVR${shown(p.ovr)})', '${p.name} (${p.pos.short}, OVR ${shown(p.ovr)})'), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Text(n == 0 ? tr('申し込みなし', 'No offers') : tr('$nチームが申し込み', plural(n, 'offer')), style: TextStyle(fontSize: 12, color: n > 0 ? GmColors.gold : GmColors.sub)),
                    // いま傾いているチーム
                    if (car.leaningTo(p) >= 0) ...[
                      const SizedBox(width: 8),
                      Text(tr('有力', 'Leader'), style: const TextStyle(fontSize: 11, color: GmColors.sub)),
                      const SizedBox(width: 3),
                      TeamBadge(team: car.leaningTo(p), size: 18),
                    ],
                  ]),
                ),
              const SizedBox(height: 8),
            ],
            if (r.daysLeft <= 0) ..._balance(car),
            Text(r.daysLeft > 0 ? tr('あと${r.daysLeft}日。日が進むほど、迷っている選手も決めていく。', '${plural(r.daysLeft, 'day')} left. Undecided players commit as the days pass.') : tr('自由契約の日程は終わった。', 'Free agency is over.'),
                style: const TextStyle(fontSize: 12, color: GmColors.sub)),
          ]),
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(tr('続ける', 'Continue')))],
    ),
  );
}

/// オフを終えたときのまとめ。入った・出た選手、強さの順位の変化、リーグの大きな移籍。
class OffSummaryScreen extends StatelessWidget {
  const OffSummaryScreen({super.key, required this.c});
  final GmController c;

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final s = offSummary(car);
    Widget changeLine(OffChange x, {required bool arrived}) {
      final p = x.p;
      return Container(
        margin: const EdgeInsets.only(bottom: 5),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: GmColors.panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: GmColors.line)),
        child: Row(children: [
          Icon(arrived ? Icons.login_rounded : Icons.logout_rounded, size: 20, color: arrived ? GmColors.good : GmColors.bad),
          const SizedBox(width: 8),
          Expanded(
            child: Text(tr('${p.name}(${p.pos.short}・${p.age}歳・OVR${shown(p.ovr)})', '${p.name} (${p.pos.short}, age ${p.age}, OVR ${shown(p.ovr)})'),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 6),
          Text(x.how, style: const TextStyle(fontSize: 12, color: GmColors.sub)),
        ]),
      );
    }

    final up = s.rankBefore < 0 ? 0 : s.rankBefore - s.rankAfter;
    return Scaffold(
      appBar: AppBar(title: Text(tr('${car.season}年目に向けたオフのまとめ', 'Offseason recap: heading into Year ${car.season}')), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 左: 自分のチームの強さと出入り
                Expanded(
                  child: ListView(padding: const EdgeInsets.fromLTRB(14, 8, 4, 16), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    const Icon(Icons.leaderboard_rounded, color: GmColors.gold),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('チームの強さ(リーグの順位)', 'Team strength (league rank)'), style: TextStyle(color: GmColors.sub, fontSize: 12)),
                        Text(
                          s.rankBefore < 0 ? tr('${s.rankAfter + 1}位', '#${s.rankAfter + 1}') : tr('オフの前 ${s.rankBefore + 1}位 → いま ${s.rankAfter + 1}位', 'Before: #${s.rankBefore + 1} -> Now: #${s.rankAfter + 1}'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ]),
                    ),
                    if (s.rankBefore >= 0)
                      Text(
                        up > 0 ? tr('$upつ上がった', 'Up $up') : up < 0 ? tr('${-up}つ下がった', 'Down ${-up}') : tr('変わらず', 'No change'),
                        style: TextStyle(fontWeight: FontWeight.bold, color: up > 0 ? GmColors.good : up < 0 ? GmColors.bad : GmColors.sub),
                      ),
                  ]),
                ),
              ),
              SectionTitle(tr('入った選手(${s.arrived.length}人)', 'Arrivals (${s.arrived.length})')),
              if (s.arrived.isEmpty) Text(tr('いない', 'None'), style: const TextStyle(color: GmColors.sub)),
              for (final x in s.arrived) changeLine(x, arrived: true),
              SectionTitle(tr('出た選手(${s.left.length}人)', 'Departures (${s.left.length})')),
              if (s.left.isEmpty) Text(tr('いない', 'None'), style: const TextStyle(color: GmColors.sub)),
              for (final x in s.left) changeLine(x, arrived: false),
                  ]),
                ),
                // 右: リーグ全体のオフの成長と、来季の強さ予想・大きな移籍(2026-11-16)
                Expanded(
                  child: ListView(padding: const EdgeInsets.fromLTRB(4, 0, 14, 16), children: [
              if (car.leagueGrowth.isNotEmpty) ...[
                SectionTitle(tr('リーグのオフの成長', 'League offseason growth')),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _GrowthList(car: car, title: tr('大きく伸びた', 'Big gains'), list: car.leagueRisers(), up: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _GrowthList(car: car, title: tr('大きく落ちた', 'Big drops'), list: car.leagueFallers(), up: false)),
                ]),
              ],
              SectionTitle(tr('来季の強さ予想', 'Next season power rankings')),
              _PowerRanking(car: car),
              if (s.bigMoves.isNotEmpty) ...[
                SectionTitle(tr('リーグの大きな移籍', 'Biggest moves around the league')),
                for (final m in s.bigMoves)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(children: [
                      TeamBadge(team: m.team, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(tr('${m.name}(OVR${shown(m.ovr)})が${car.teams[m.team].def.short}へ', '${m.name} (OVR ${shown(m.ovr)}) to ${car.teams[m.team].def.short}'),
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: m.team == car.mine ? GmColors.good : null)),
                      ),
                      Text(tr('${m.years}年 ${money(m.salary)}', '${m.years}-yr ${money(m.salary)}'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                    ]),
                  ),
              ],
                  ]),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('シーズン前へ', 'To preseason'))),
            ),
          ),
        ]),
      ),
    );
  }
}

/// オフに大きく伸びた(落ちた)選手の一覧。自分の選手は橙。
class _GrowthList extends StatelessWidget {
  const _GrowthList({required this.car, required this.title, required this.list, required this.up});
  final Career car;
  final String title;
  final List<GrowthLine> list;
  final bool up;

  @override
  Widget build(BuildContext context) {
    final color = up ? GmColors.good : GmColors.bad;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(color: GmColors.panel, borderRadius: BorderRadius.circular(8), border: Border.all(color: GmColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
        if (list.isEmpty) Text(tr('いない', 'None'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
        for (final (i, g) in list.indexed)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 300 + 80 * i),
            builder: (context, t, child) {
              final k = ((t * (300 + 80 * i) - 80 * i) / 300).clamp(0.0, 1.0);
              return Opacity(opacity: k, child: child);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                if (g.team >= 0) TeamBadge(team: g.team, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tr('${g.name}(${g.age}歳)', '${g.name} (${g.age})'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: g.team == car.mine ? FontWeight.bold : null, color: g.team == car.mine ? GmColors.ball : null),
                  ),
                ),
                Text('${shown(g.before)}→${shown(g.after)}', style: const TextStyle(fontSize: 11, color: GmColors.sub)),
                const SizedBox(width: 6),
                SizedBox(
                  width: 30,
                  child: Text(
                    '${up ? '+' : ''}${shown(g.after) - shown(g.before)}',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// 来季の強さ予想。上位10チームと、自分のチーム(10位より下なら最後に)。
class _PowerRanking extends StatelessWidget {
  const _PowerRanking({required this.car});
  final Career car;

  @override
  Widget build(BuildContext context) {
    final order = car.powerRanking();
    final myRank = order.indexOf(car.mine);
    final shownRows = [for (var i = 0; i < 10 && i < order.length; i++) i, if (myRank >= 10) myRank];
    final top = car.teams[order.first].strength;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(color: GmColors.panel, borderRadius: BorderRadius.circular(8), border: Border.all(color: GmColors.line)),
      child: Column(children: [
        for (final i in shownRows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              SizedBox(width: 26, child: Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.bold, color: i < 3 ? GmColors.gold : GmColors.sub))),
              TeamBadge(team: order[i], size: 18),
              const SizedBox(width: 6),
              SizedBox(
                width: 190,
                child: Text(
                  car.teams[order[i]].name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: order[i] == car.mine ? FontWeight.bold : null, color: order[i] == car.mine ? GmColors.ball : null),
                ),
              ),
              // 1位との差を帯で
              Expanded(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (1 - (top - car.teams[order[i]].strength) / 12).clamp(0.05, 1.0)),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => LinearProgressIndicator(
                    value: v,
                    minHeight: 6,
                    color: order[i] == car.mine ? GmColors.ball : GmColors.sub,
                    backgroundColor: GmColors.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}
