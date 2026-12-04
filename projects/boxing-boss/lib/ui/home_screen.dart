import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/career.dart';
import '../game/game.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import '../game/legacy.dart';
import '../game/gymbook.dart';
import '../game/stats.dart';
import 'controller.dart';
import 'face.dart';
import 'bout_screen.dart';
import 'fighter_screen.dart';
import 'fights_screen.dart';
import 'injury_sheet.dart';
import 'theme.dart';
import 'happen_card.dart';
import 'booking_ui.dart';
import '../game/matchmaking.dart';
import 'spirit_ui.dart';
import '../game/review.dart';

/// ホーム：今週やること・選手の様子・最近のできごと、いちばん下に「次の週へ」
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.ctl, required this.goTab});
  final GameController ctl;
  final void Function(int) goTab;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final todos = g.todos();
    final recent = g.log.reversed.take(6).toList();
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
          _GymPicture(ctl: ctl),
          _Header(ctl: ctl),
          _WeekBanner(ctl: ctl),
          if (g.guideText != null) _Guide(ctl: ctl),
          SectionTitle(tr('今週やること', 'This week'), trailing: Text(todos.isEmpty ? tr('なし', 'All clear') : '${todos.length}', style: ts(13, w: FontWeight.w700, c: todos.isEmpty ? C.good : C.text))),
          if (todos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(tr('急ぎの用事はありません。練習を続けて次の週へ。', 'Nothing urgent. Keep training and move on.'), style: ts(13, c: C.sub)),
            ),
          for (final (i, d) in g.decisions.indexed) DecisionCard(key: ValueKey('dc:${d.id}:${_dupe(g.decisions.take(i).map((e) => e.id), d.id)}'), ctl: ctl, d: d),
          for (final (i, t) in todos.indexed) _TodoCard(key: ValueKey('td:${_todoId(t)}:${_dupe(todos.take(i).map(_todoId), _todoId(t))}'), ctl: ctl, todo: t, goTab: goTab),
          SectionTitle(tr('次の試合', 'Next fight')),
          _NextFight(ctl: ctl, goTab: goTab),
          SectionTitle(tr('選手の様子', 'Fighters'), trailing: Text('${g.fighters.length}/${g.gym.slots}', style: ts(13, w: FontWeight.w700, c: C.sub))),
          for (final f in g.fighters) _FighterLine(ctl: ctl, f: f),
          if (g.fighters.any((f) => f.weekReview.isNotEmpty)) ...[
            SectionTitle(tr('今週の練習', 'This week in the gym')),
            WeekReviews(ctl: ctl),
          ],
          SectionTitle(tr('最近のできごと', 'Recent')),
          for (final n in recent)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  margin: const EdgeInsets.only(top: 6, right: 10),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: n.good ? C.good : n.bad ? C.red : C.faint),
                ),
                Expanded(child: Text(n.text, style: ts(13, h: 1.5, c: n.week == g.week - 1 ? C.text : C.sub))),
              ]),
            ),
        ]),
      ),
      _NextWeekBar(ctl: ctl),
    ]);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game, gym = g.gym;
    final weekly = g.weekBook().net; // ジムの画面の「差し引き」・週のまとめと同じ帳簿
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.bg, C.bg]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(gym.name, style: tsH(19))),
          TextButton(
            onPressed: ctl.toggleLang,
            style: TextButton.styleFrom(foregroundColor: C.sub, minimumSize: const Size(44, 32)),
            child: Text(Lang.ja ? 'EN' : '日本語', style: ts(12, w: FontWeight.w700, c: C.sub)),
          ),
        ]),
        Text(g.dateText, style: ts(24, w: FontWeight.w700, h: 1.2)),
        const SizedBox(height: 12),
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(flex: 5, child: _Stat(label: tr('所持金', 'Cash'), value: yen(gym.money), sub: '${weekly >= 0 ? '+' : ''}${yen(weekly)}${tr('／週', '/wk')}', subColor: weekly >= 0 ? C.good : C.red)),
          const SizedBox(width: 8),
          Expanded(flex: 3, child: _Stat(label: tr('練習生', 'Members'), value: tr('${gym.members.round()}人', '${gym.members.round()}'), sub: tr('選手${g.fighters.length}人', '${g.fighters.length} pros'))),
          const SizedBox(width: 8),
          Expanded(flex: 3, child: _Stat(label: tr('評判', 'Reputation'), value: gym.reputation.round().toString(), sub: '/100')),
        ])),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.sub, this.subColor = C.sub});
  final String label, value;
  final String? sub;
  final Color subColor;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: cardDeco(radius: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: ts(11, c: C.sub)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: ts(17, w: FontWeight.w700)),
          ),
          if (sub != null) Text(sub!, style: ts(11, w: FontWeight.w700, c: subColor), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );
}

/// カードの目印：答えたカードの表示（答えの一言など）が、次のカードに移らないようにする
String _todoId(Todo t) => '${t.kind.name}|${t.happen?.id ?? ''}|${t.offer == null ? '' : identityHashCode(t.offer)}|${t.prospect == null ? '' : identityHashCode(t.prospect)}|${t.fighterId ?? ''}|${t.ja}';
int _dupe(Iterable<String> before, String id) => before.where((e) => e == id).length;

class _TodoCard extends StatelessWidget {
  const _TodoCard({super.key, required this.ctl, required this.todo, required this.goTab});
  final GameController ctl;
  final Todo todo;
  final void Function(int) goTab;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final p = todo.prospect;
    if (todo.kind == TodoKind.happen && todo.happen != null) return HappenCard(ctl: ctl, p: todo.happen!);
    if (todo.kind == TodoKind.offer && todo.offer != null) return OfferCard(ctl: ctl, o: todo.offer!, mode: OfferMode.offer);
    if (todo.kind == TodoKind.fight && todo.offer != null) return OfferCard(ctl: ctl, o: todo.offer!, mode: OfferMode.due);
    final icon = switch (todo.kind) {
      TodoKind.happen => Icons.chat_bubble_outline,
      TodoKind.goal => Icons.flag_outlined,
      TodoKind.fight || TodoKind.offer => Icons.sports_mma,
      TodoKind.fightSoon => Icons.event,
      TodoKind.license => Icons.badge_outlined,
      TodoKind.prospect => Icons.person_add_alt_1,
      TodoKind.injury => Icons.healing,
      TodoKind.tired => Icons.battery_alert,
      TodoKind.noRest => Icons.event_busy,
      TodoKind.money => Icons.warning_amber,
      TodoKind.mood => Icons.sentiment_dissatisfied,
      TodoKind.doctor => Icons.local_hospital,
      TodoKind.proposal => Icons.lightbulb_outline,
      TodoKind.camp => Icons.terrain,
      TodoKind.leave => Icons.logout,
      TodoKind.candidate => Icons.person_search,
      TodoKind.crisis => Icons.money_off,
      TodoKind.strain => Icons.report_problem_outlined,
    };
    final color = todo.urgent ? C.red : todo.kind == TodoKind.prospect ? C.gold : C.warn;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: todo.kind == TodoKind.crisis
          ? _Crisis(ctl: ctl, text: todo.text)
          : todo.leave != null
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 20, color: C.red),
                const SizedBox(width: 10),
                Expanded(child: Text(todo.text, style: ts(13, h: 1.45))),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton(
                  onPressed: () => ctl.keep(todo.leave!),
                  style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 40)),
                  child: Text(tr('話して引き留める', 'Talk him round'), style: ts(12, w: FontWeight.w700)),
                ),
                OutlinedButton(
                  onPressed: ctl.game.gym.money >= (todo.leave!.poach ? todo.leave!.fee ~/ 10 : 1000000) ? () => ctl.keep(todo.leave!, pay: true) : null,
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.line)),
                  child: Text(tr('${yen(todo.leave!.poach ? todo.leave!.fee ~/ 10 : 1000000)}積んで引き留める', 'Pay ${yen(todo.leave!.poach ? todo.leave!.fee ~/ 10 : 1000000)} to keep him'), style: ts(12, w: FontWeight.w700)),
                ),
                OutlinedButton(
                  onPressed: () => ctl.letGo(todo.leave!),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.line)),
                  child: Text(tr('送り出す（${yen(todo.leave!.fee)}）', 'Let him go (${yen(todo.leave!.fee)})'), style: ts(12, w: FontWeight.w700, c: C.sub)),
                ),
              ]),
            ])
          : todo.proposal != null
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 20, color: C.gold),
                const SizedBox(width: 10),
                Expanded(child: Text(todo.text, style: ts(13, h: 1.45))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => ctl.acceptProposal(todo.proposal!),
                    style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 40)),
                    child: Text(tr('やらせてみる', 'Try it'), style: ts(13, w: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => ctl.declineProposal(todo.proposal!),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.line)),
                    child: Text(tr('やめておく', 'Pass'), style: ts(13, w: FontWeight.w700, c: C.sub)),
                  ),
                ),
              ]),
            ])
          : p == null
          ? InkWell(
              onTap: todo.kind == TodoKind.candidate || todo.kind == TodoKind.prospect
                  ? () => goTab(3)
                  : todo.kind == TodoKind.injury && (g.fighter(todo.fighterId!)?.injCare == InjuryCare.undecided || g.fighter(todo.fighterId!)?.injCare == InjuryCare.push)
                      ? () => showCareSheet(context, ctl, g.fighter(todo.fighterId!)!)
                      : todo.fighterId == null
                          ? null
                          : () => openFighter(context, ctl, todo.fighterId!),
              child: Row(children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(child: Text(todo.text, style: ts(13, h: 1.45))),
                if (todo.kind == TodoKind.strain)
                  TextButton(
                    onPressed: () => ctl.ease(g.fighter(todo.fighterId!)!),
                    child: Text(tr('休ませる', 'Rest him'), style: ts(13, w: FontWeight.w700, c: C.red)),
                  )
                else if (todo.fighterId != null)
                  const Icon(Icons.chevron_right, color: C.faint),
              ]),
            )
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Face(seed: p.fighter.faceSeed, art: p.fighter.face, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(icon, size: 14, color: color),
                      const SizedBox(width: 4),
                      Text(tr('入門希望', 'Wants to join'), style: ts(11, w: FontWeight.w700, c: color)),
                      const SizedBox(width: 6),
                      if (p.expires <= g.week) Chip2(tr('今週まで', 'Last week'), color: C.redDeep),
                    ]),
                    const SizedBox(height: 2),
                    Text(p.fighter.fullName, style: ts(16, w: FontWeight.w700)),
                    Text('${tr('${p.fighter.age}歳', 'Age ${p.fighter.age}')}・${weightClasses[p.fighter.cls].label}・${p.fighter.stance.label}', style: ts(12, c: C.sub)),
                  ]),
                ),
              ]),
              const SizedBox(height: 8),
              Text('「${p.from}」', style: ts(12, c: C.sub, h: 1.4)),
              const SizedBox(height: 4),
              Text('${tr('伸びしろ', 'Potential')} ${p.fighter.potentialText}　${tr('型', 'Style')} ${p.fighter.style.label}', style: ts(12, c: C.sub)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: !g.canTake(p.fighter) ? null : () => ctl.acceptProspect(p),
                    style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 44)),
                    child: Text(!g.canTake(p.fighter) ? tr('枠がいっぱい', 'No open slot') : tr('入門させる', 'Sign him'), style: ts(14, w: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => ctl.declineProspect(p),
                  style: OutlinedButton.styleFrom(foregroundColor: C.sub, side: const BorderSide(color: C.line), minimumSize: const Size(88, 44)),
                  child: Text(tr('断る', 'Pass'), style: ts(14, w: FontWeight.w700, c: C.sub)),
                ),
              ]),
            ]),
    );
  }
}

class _FighterLine extends StatelessWidget {
  const _FighterLine({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => openFighter(context, ctl, f.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(children: [
            Face(seed: f.faceSeed, art: f.face, size: 36, hurt: f.injured),
            const SizedBox(width: 10),
            SizedBox(width: 92, child: Text(f.shortName, style: ts(14, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('疲れ', 'Fatigue'), style: ts(10, c: C.faint)),
                const SizedBox(height: 3),
                Meter(value: f.fatigue / 100, color: f.fatigue >= 70 ? C.red : f.fatigue >= 45 ? C.warn : C.good),
              ]),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 64,
              child: Text(
                f.injured ? tr('怪我', 'Injured') : f.fatigue >= 70 ? tr('ばて気味', 'Worn out') : tr('元気', 'Fresh'),
                textAlign: TextAlign.right,
                style: ts(12, w: FontWeight.w700, c: f.injured ? C.red : f.fatigue >= 70 ? C.warn : C.good),
              ),
            ),
          ]),
        ),
      );
}

class _NextWeekBar extends StatelessWidget {
  const _NextWeekBar({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final blocking = ctl.game.prospects.where((p) => p.expires <= ctl.game.week).length;
    final due = ctl.game.fightsDue;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(color: C.bg, border: Border(top: BorderSide(color: C.line))),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () async {
            // 今週の試合が残っていれば、先に試合へ（見ないなら結果だけで進む）
            final due = ctl.game.fixtures.where((o) => o.week <= ctl.game.week).toList();
            if (due.isNotEmpty) {
              await openBout(context, ctl, due.first);
              return;
            }
            // 週のまとめはホームの上の帯に出す（止めずに続けて進める）。全画面広告の番ならその前に出す（13週に1度）
            await ctl.advanceWeek();
          },
          icon: Icon(due ? Icons.sports_mma : Icons.skip_next, color: Colors.white),
          style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          label: Text(
            due ? tr('今週の試合へ（済ませると次の週へ進める）', 'To this week\'s fight (then you can move on)') : blocking > 0 ? tr('次の週へ（返事をしないと入門希望は帰ります）', 'Next week (unanswered walk-ins leave)') : tr('次の週へ', 'Next week'),
            style: ts(blocking > 0 || due ? 13 : 16, w: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

void showWeekReport(BuildContext context, WeekReport r) {
  showSheet<void>(
    context: context,
    backgroundColor: C.surface,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('今週のまとめ', 'Week summary'), style: ts(18, w: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(children: [
            Text(tr('収支', 'Net'), style: ts(13, c: C.sub)),
            const SizedBox(width: 8),
            Text('${r.moneyDelta >= 0 ? '+' : ''}${yen(r.moneyDelta)}', style: ts(18, w: FontWeight.w700, c: r.moneyDelta >= 0 ? C.good : C.red)),
            const SizedBox(width: 12),
            Text(tr('月謝 ${yen(r.income)}・出費 ${yen(r.costs)}', 'Fees ${yen(r.income)} · Costs ${yen(r.costs)}'), style: ts(12, c: C.sub)),
          ]),
          const SizedBox(height: 12),
          if (r.notes.isEmpty) Text(tr('大きなできごとはなかった。', 'A quiet week.'), style: ts(13, c: C.sub)),
          for (final n in r.notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(n.good ? Icons.arrow_upward : n.bad ? Icons.error_outline : Icons.circle, size: n.good || n.bad ? 16 : 6, color: n.good ? C.good : n.bad ? C.red : C.faint),
                const SizedBox(width: 8),
                Expanded(child: Text(n.text, style: ts(13, h: 1.45))),
              ]),
            ),
        ]),
      ),
    ),
  );
}

/// 先週のまとめの帯（「次の週へ」で止めずに、ホームの上に出す。押すと全部・×で閉じる）
class _WeekBanner extends StatelessWidget {
  const _WeekBanner({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final r = ctl.game.lastReport;
    if (r == null || r.week != ctl.game.week || ctl.reportSeen == r.week) return const SizedBox.shrink();
    final top = [...r.notes.where((n) => n.good || n.bad), ...r.notes.where((n) => !n.good && !n.bad)].take(2).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.goldEdge)),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => showWeekReport(context, r),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(tr('先週のまとめ', 'Last week'), style: ts(12, w: FontWeight.w700, c: C.gold)),
                  const SizedBox(width: 8),
                  Text('${r.moneyDelta >= 0 ? '+' : ''}${yen(r.moneyDelta)}', style: ts(13, w: FontWeight.w700, c: r.moneyDelta >= 0 ? C.good : C.red)),
                  const Spacer(),
                  if (r.notes.length > top.length) Text(tr('ほか${r.notes.length - top.length}件', '+${r.notes.length - top.length} more'), style: ts(11, c: C.sub)),
                ]),
                if (top.isEmpty) Text(tr('大きなできごとはなかった', 'A quiet week'), style: ts(12, c: C.sub)),
                for (final n in top) Text(n.text, style: ts(12, h: 1.4, c: n.bad ? const Color(0xFFF08A7E) : n.good ? C.good : C.text), maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
            IconButton(
              onPressed: () => ctl.seeReport(r.week),
              icon: const Icon(Icons.close, size: 18, color: C.sub),
              visualDensity: VisualDensity.compact,
              tooltip: tr('閉じる', 'Close'),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 借金が返せない山場：選手を売る・設備を手放す・ジムをたたむ
class _Crisis extends StatelessWidget {
  const _Crisis({required this.ctl, required this.text});
  final GameController ctl;
  final String text;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final facs = [for (final f in Facility.values) if (g.facilityValue(f) > 0) f];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.money_off, size: 20, color: C.red),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: ts(13, h: 1.45, w: FontWeight.w700))),
      ]),
      const SizedBox(height: 8),
      Text(tr('選手を大手に売る', 'Sell a fighter to a big promoter'), style: ts(12, c: C.sub)),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final f in g.fighters)
          OutlinedButton(
            onPressed: () => ctl.sellFighter(f),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), side: const BorderSide(color: C.line)),
            child: Text('${f.shortName}（${yen(g.saleValue(f))}）', style: ts(12, w: FontWeight.w700)),
          ),
      ]),
      const SizedBox(height: 6),
      Text(tr('設備を手放す', 'Sell a facility'), style: ts(12, c: C.sub)),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final f in facs)
          OutlinedButton(
            onPressed: () => ctl.sellFacility(f),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), side: const BorderSide(color: C.line)),
            child: Text('${f.label}（${yen(g.facilityValue(f))}）', style: ts(12, w: FontWeight.w700)),
          ),
      ]),
      if (g.bankrupt) ...[
        const SizedBox(height: 8),
        FilledButton(
          onPressed: ctl.restart,
          style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size.fromHeight(44)),
          child: Text(tr('ジムをたたむ（最初からやり直す）', 'Close the gym (start over)'), style: ts(13, w: FontWeight.w700)),
        ),
      ],
    ]);
  }
}

/// 最初の導き（トレーナーが隣について1つずつ教える）
class _Guide extends StatelessWidget {
  const _Guide({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFF2A2412), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.gold)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.record_voice_over, color: C.gold, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text('${g.guideName}（${g.legacy.guide + 1}/${guideSteps.length}）', style: ts(12, w: FontWeight.w700, c: C.gold))),
          TextButton(onPressed: ctl.skipGuide, child: Text(tr('もう大丈夫', 'Got it'), style: ts(12, c: C.faint))),
        ]),
        Text('「${g.guideText}」', style: ts(13, h: 1.5)),
      ]),
    );
  }
}

/// 次の試合（1つだけ。あと何週）。押すと予定のタブへ
class _NextFight extends StatelessWidget {
  const _NextFight({required this.ctl, required this.goTab});
  final GameController ctl;
  final void Function(int) goTab;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final next = [...g.fixtures]..sort((a, b) => a.week.compareTo(b.week));
    return InkWell(
      onTap: () => goTab(2),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(12),
        decoration: cardDeco(),
        child: next.isEmpty
            ? Row(children: [
                Expanded(child: Text(tr('決まった試合はまだない。届いた話は予定のタブで返事する', 'No fight booked yet. Answer offers on the Schedule tab'), style: ts(12, c: C.sub, h: 1.4))),
                const Icon(Icons.chevron_right, color: C.faint),
              ])
            : Row(children: [
                const Icon(Icons.sports_mma, color: C.red, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${g.fightDay(next.first.week)}（${next.first.week <= g.week ? tr('今週', 'this week') : tr('あと${next.first.week - g.week}週', 'in ${next.first.week - g.week} wk')}）', style: ts(13, w: FontWeight.w700, c: C.red)),
                    Text('${g.fighter(next.first.fighterId)?.shortName ?? ''} ${tr('対', 'vs')} ${next.first.opp.fullName}${next.first.title != null ? tr('（${next.first.title!.ja}王座）', ' (${next.first.title!.en} title)') : ''}${next.length > 1 ? tr('　ほか${next.length - 1}試合', '  +${next.length - 1} more') : ''}', style: ts(13, h: 1.4)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: C.faint),
              ]),
      ),
    );
  }
}

/// ジムの中の絵（建物で変わる。雑居ビル・駅前・自社ビル）
class _GymPicture extends StatelessWidget {
  const _GymPicture({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final p = ctl.game.gym.premises;
    return SizedBox(
      height: 180,
      child: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/gym/${p.name}.jpg', fit: BoxFit.cover, alignment: Alignment.center),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), C.bg], stops: [0.55, 1.0]))),
        Positioned(left: 16, bottom: 8, child: Text(p.label, style: ts(11, w: FontWeight.w700, c: C.sub))),
      ]),
    );
  }
}

