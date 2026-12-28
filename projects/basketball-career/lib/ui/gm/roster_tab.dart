import 'package:flutter/material.dart';

import '../../gm/combos.dart';
import '../../gm/potential_view.dart';
import '../../gm/career.dart';
import '../../gm/league.dart';
import '../../gm/player.dart';
import '../../l10n/lang.dart';
import '../gm_controller.dart';
import 'coaches_screen.dart';
import 'box_score.dart';
import 'common.dart';
import 'gm_table.dart';
import 'player_face.dart';
import 'minutes_screen.dart';
import 'negotiate_dialog.dart';
import 'player_card.dart';
import 'policy_screen.dart';
import 'rookie_screen.dart';
import 'rotation_screen.dart';
import 'stats_screen.dart';
import 'style.dart';
import 'training_screen.dart';

/// 区切りの「・」。
String get _dot => tr('・', ' / ');

/// 選手の並べ方。
enum RosterSort {
  lineup(Say('先発の順', 'Lineup')),
  ovr(Say('力', 'OVR')),
  salary(Say('年俸', 'Salary')),
  years(Say('残り年数', 'Years left')),
  morale(Say('気持ち', 'Morale')),
  age(Say('年齢', 'Age'));

  const RosterSort(this._label);
  final Say _label;
  String get label => _label.t;
}

/// チームのタブ。先発と控え、年俸。選手を押すと詳しく見て、放せる。
class RosterTab extends StatefulWidget {
  const RosterTab({super.key, required this.c});
  final GmController c;

  @override
  State<RosterTab> createState() => _RosterTabState();
}

class _RosterTabState extends State<RosterTab> {
  GmController get c => widget.c;
  RosterSort _sort = RosterSort.lineup;

  List<Player> _sorted(List<Player> list) {
    final out = [...list];
    switch (_sort) {
      case RosterSort.lineup:
        break;
      case RosterSort.ovr:
        out.sort((a, b) => b.ovr.compareTo(a.ovr));
      case RosterSort.salary:
        out.sort((a, b) => b.salary.compareTo(a.salary));
      case RosterSort.years:
        out.sort((a, b) => a.years.compareTo(b.years));
      case RosterSort.morale:
        out.sort((a, b) => a.morale.compareTo(b.morale));
      case RosterSort.age:
        out.sort((a, b) => a.age.compareTo(b.age));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final me = car.me;
    final order = me.order;
    final rank = car.strengthRank(car.mine) + 1;
    void go(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    // 左: チームの要点と設定。右: 選手の表(2026-11-14、詰めた表に)
    final side = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: GmColors.panel, borderRadius: BorderRadius.circular(8), border: Border.all(color: GmColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            TeamBadge(team: car.mine, size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                fitText(me.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                Text(tr('戦力 ${me.strength.toStringAsFixed(1)}・$rank位・${me.roster.length}人', 'Power ${me.strength.toStringAsFixed(1)}, ${ordinal(rank)}, ${plural(me.roster.length, 'player')}'), style: const TextStyle(fontSize: 11, color: GmColors.sub)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          PayrollBar(payroll: me.payroll, compact: true),
          const SizedBox(height: 4),
          Text(
              tr(
                  '上限 ${money(salaryCap)}・税 ${money(taxLine)}・第1の壁 ${money(firstApron)}・第2の壁 ${money(secondApron)}'
                  '${me.deadCap > 0 ? '\n放した選手の年俸 ${money(me.deadCap)}が今季に残る' : ''}${me.deadLater.any((x) => x > 0) ? '(来季以降も${me.deadLater.length}年分)' : ''}',
                  'Cap ${money(salaryCap)} / Tax ${money(taxLine)} / 1st apron ${money(firstApron)} / 2nd apron ${money(secondApron)}'
                  '${me.deadCap > 0 ? '\nDead money ${money(me.deadCap)} counts this season' : ''}${me.deadLater.any((x) => x > 0) ? ' (${plural(me.deadLater.length, 'more year')} after)' : ''}'),
              style: const TextStyle(fontSize: 10, color: GmColors.sub, height: 1.4)),
        ]),
      ),
      const SizedBox(height: 6),
      _tile(Icons.swap_vert_rounded, tr('先発と控えの順', 'Rotation'), me.rotation.isEmpty ? tr('いまは自動', 'Auto') : tr('自分で決めた順', 'Custom'), () => go(RotationScreen(c: c))),
      _tile(Icons.timer_outlined, tr('出場時間', 'Minutes'), me.minutes.isEmpty ? tr('いまは自動', 'Auto') : tr('自分で決めた時間', 'Custom'), () => go(MinutesScreen(c: c))),
      _tile(Icons.badge_rounded, tr('コーチ陣', 'Coaches'), 'HC ${(isEn ? me.coachOf(Staff.coach)?.name.split(' (').first.split(' ').last : me.coachOf(Staff.coach)?.name) ?? coachLevelLabels[me.staffLevel(Staff.coach) - 1]}', () => go(CoachesScreen(c: c))),
      _tile(Icons.fitness_center_rounded, tr('練習', 'Practice'), tr('強さ ${trainingLabels[me.training]}・重点 ${me.roster.where((p) => p.focus != null).length}人', trainingLabels[me.training]), () => go(TrainingScreen(c: c))),
      _tile(Icons.groups_rounded, tr('チームの相性', 'Chemistry'), tr('${me.chem}(強さ ${me.chemEffect >= 0 ? '+' : ''}${me.chemEffect.toStringAsFixed(1)})', '${me.chem} (power ${me.chemEffect >= 0 ? '+' : ''}${me.chemEffect.toStringAsFixed(1)})'), () => _chemSheet(context, car)),
      _tile(Icons.tune_rounded, tr('チームの方針', 'Philosophy'), me.policy.every((x) => x == 1) ? tr('いまは全部ふつう', 'All normal') : tr('強さ ${me.policyEffect >= 0 ? '+' : ''}${me.policyEffect.toStringAsFixed(1)}', 'Power ${me.policyEffect >= 0 ? '+' : ''}${me.policyEffect.toStringAsFixed(1)}'), () => go(PolicyScreen(c: c))),
      _tile(Icons.table_chart_rounded, tr('チームの成績', 'Team stats'), tr('シュート・スティールなど', 'Splits'), () => go(StatsScreen(c: c))),
      if (c.money != null && car.phase != Phase.over)
        _tile(Icons.person_add_alt_1_rounded, tr('新人を作る', 'New rookie'), car.rookieNext != null ? tr('ドラフトに出る', 'In the draft') : tr('チケット${c.money!.tickets.count}枚', plural(c.money!.tickets.count, 'ticket')), () => openRookie(context, c)),
    ]);
    final lineup = _sort == RosterSort.lineup;
    final starters = lineup ? bySlot(order.take(5).toList()) : <(Pos, Player)>[];
    final rows = <(Pos?, Player)>[
      if (lineup) ...[for (final x in starters) (x.$1, x.$2), for (final p in order.skip(5)) (null, p)] else for (final p in _sorted(order)) (null, p),
    ];
    final table = _rosterTable(context, car, rows, lineup ? 5 : -1);
    final twoWay = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 8),
      if (me.twoWay.isEmpty)
        Text(tr('2ウェイ契約(0/$twoWayMax人): いない。若手(リーグ$twoWayMaxExp年目まで)を登録と年俸の合計に数えずに抱えられる(補強の画面で取れる)。', 'Two-way contracts (0/$twoWayMax): none. Keep young players (through league year $twoWayMaxExp) off the roster and payroll count (sign them in Free Agents).'),
            style: const TextStyle(fontSize: 11, color: GmColors.sub))
      else ...[
        SectionTitle(tr('2ウェイ契約(${me.twoWay.length}/$twoWayMax人)', 'Two-way contracts (${me.twoWay.length}/$twoWayMax)')),
        for (final p in me.twoWay) _twoWayRow(context, car, p),
      ],
    ]);
    return LayoutBuilder(builder: (context, cons) {
      final wide = cons.maxWidth >= 720;
      return ListView(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 20),
        children: [
          if (wide)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 216, child: side),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [table, twoWay])),
            ])
          else ...[
            side,
            const SizedBox(height: 8),
            table,
            twoWay,
          ],
        ],
      );
    });
  }

  /// 選手の表。[split] 行目の前に先発と控えの区切り(-1 なら区切らない)。見出しを押すと並べ替え。
  Widget _rosterTable(BuildContext context, Career car, List<(Pos?, Player)> rows, int split) {
    GmCol col(String label, RosterSort? sort, {double? width, int flex = 1, TextAlign align = TextAlign.center}) => GmCol(label,
        width: width,
        flex: flex,
        align: align,
        sorted: sort != null && _sort == sort,
        onTap: sort == null ? null : () => setState(() => _sort = _sort == sort ? RosterSort.lineup : sort));
    String one(double v) => v.toStringAsFixed(1);
    return GmTable(
      title: _sort == RosterSort.lineup ? tr('先発と控え', 'Starters & bench') : tr('全員(${_sort.label}の順)', 'All players (by ${_sort.label})'),
      trailing: Text(tr('見出しで並べ替え・選手を押すと詳しく', 'Tap headers to sort, a player for details'), style: TextStyle(fontSize: 10, color: GmColors.sub)),
      cols: [
        col(tr('位置', 'Pos'), RosterSort.lineup, width: 34),
        col(tr('選手', 'Player'), null, flex: 6, align: TextAlign.left),
        col(tr('歳', 'Age'), RosterSort.age, width: pick(26.0, 30.0)),
        col('OVR', RosterSort.ovr, width: 40),
        col(tr('伸', 'POT'), null, width: 40),
        col(tr('点', 'PPG'), null, width: pick(38.0, 40.0)),
        col(tr('リ', 'RPG'), null, width: pick(38.0, 40.0)),
        col(tr('ア', 'APG'), null, width: pick(34.0, 40.0)),
        col(tr('分', 'MPG'), null, width: pick(30.0, 40.0)),
        col(tr('年俸', 'Salary'), RosterSort.salary, width: 74, align: TextAlign.right),
        col(tr('残', 'Yrs'), RosterSort.years, width: pick(24.0, 30.0)),
        col(tr('気', 'Mor'), RosterSort.morale, width: pick(24.0, 30.0)),
      ],
      rows: [
        for (final (i, (slot, p)) in rows.indexed)
          () {
            final s = p.stats.gp > 0 ? p.stats : p.prev;
            final last = p.stats.gp == 0 && p.prev.gp > 0;
            final pv = potentialShown(p);
            final d = shownDelta(p.ovr, p.lastDelta);
            final off = slot != null && slot != p.pos;
            return GmRow(
              [
                numCell(slot == null ? (split >= 0 ? tr('控', 'BN') : p.pos.short) : slot.short, bold: slot != null, color: off ? GmColors.gold : slot != null ? GmColors.text : GmColors.sub),
                Row(children: [
                  PlayerFace(p: p, team: car.mine, size: 20),
                  const SizedBox(width: 5),
                  Flexible(
                    child: fitText(p.name, style: TextStyle(fontWeight: FontWeight.bold, color: p.injured > 0 ? GmColors.bad : null)),
                  ),
                  const SizedBox(width: 4),
                  // 英語の印は長いので、入らなければ縮める(日本語は今までどおり)
                  if (isEn)
                    Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(mainAxisSize: MainAxisSize.min, children: _markRow(car, p, slot))))
                  else
                    ..._markRow(car, p, slot),
                ]),
                numCell('${p.age}'),
                // 伸び縮みの数字が付くと狭い欄から溢れていた(日本語でも)。入らなければ縮める
                FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                  numCell('${shown(p.ovr)}', bold: true, color: GmColors.ovr(p.ovr)),
                  if (d != 0) Text(d > 0 ? '+$d' : '$d', style: TextStyle(fontSize: 9, color: d > 0 ? GmColors.good : GmColors.bad)),
                ])),
                numCell(pv.worthShowing ? pv.shortText : '', color: pv.bright ? GmColors.gold : GmColors.sub),
                numCell(s.gp == 0 ? '-' : one(s.ppg), color: last ? GmColors.sub : null),
                numCell(s.gp == 0 ? '-' : one(s.rpg), color: last ? GmColors.sub : null),
                numCell(s.gp == 0 ? '-' : one(s.apg), color: last ? GmColors.sub : null),
                numCell(s.gp == 0 ? '-' : s.mpg.round().toString(), color: last ? GmColors.sub : null),
                numCell(money(p.salary), color: GmColors.salary(p.salary, fairSalary(p.ovr, p.age))),
                numCell(p.years <= 0 ? tr('切', 'Exp') : '${p.years}', color: p.years == 1 ? GmColors.gold : null),
                MoraleIcon(p: p, size: 14),
              ],
              divider: i == split,
              dim: p.injured > 0,
              onTap: () => _detail(context, car, p),
            );
          }(),
      ],
    );
  }

  /// 相性の中身(何で上がり下がりするか)。
  void _chemSheet(BuildContext context, Career car) {
    final f = car.chemFactors;
    showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(tr('チームの相性 ${car.me.chem}', 'Chemistry ${car.me.chem}')),
        content: Text(
            tr(
                '選手どうしの相性。50がふつうで、強さに足される。仲が良くても少し(最大 +0.2)だが、悪いと大きく下がる(最大 -1.5)。区切りごとに目標へ寄っていく。\n\n'
                '・今のチームに1年以上いる主力 ${(f.continuity * 100).round()}%(新しい選手が多いと下がる)\n'
                '・気持ちが高い主力 ${f.happy}人(多いと上がる)\n'
                '・不満を持つ主力 ${f.unhappy}人(1人ごとに下がる)\n'
                '・勝ち(勝率が高いと上がる)\n\n'
                '自由契約の選手が、このチームを選びやすいかにも効く。',
                'How well players fit together. 50 is normal and it adds to team power. Good chemistry helps a little (max +0.2), but bad chemistry hurts a lot (max -1.5). It moves toward its target each stretch.\n\n'
                '- Core players with the team 1+ years: ${(f.continuity * 100).round()}% (drops with many new players)\n'
                '- Core players with high morale: ${f.happy} (more raises it)\n'
                '- Unhappy core players: ${f.unhappy} (each one lowers it)\n'
                '- Winning (a high win rate raises it)\n\n'
                'It also affects how likely free agents are to choose this team.'),
            style: const TextStyle(height: 1.5)),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(tr('閉じる', 'Close')))],
      ),
    );
  }

  Widget _twoWayRow(BuildContext context, Career car, Player p) {
    final problem = car.promoteProblem(p);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PlayerRow(
        p: p,
        team: car.mine,
        showDelta: true,
        salaryText: tr('2ウェイ ${money(p.salary)}(残り${p.years}年)', 'Two-way ${money(p.salary)} (${plural(p.years, 'year')} left)'),
        extra: Wrap(spacing: 8, children: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10)),
            onPressed: problem != null || c.busy ? null : () => c.promoteTwoWay(p.id),
            child: Text(problem ?? tr('登録に上げる(${money(minSalary)}・2年)', 'Promote (${money(minSalary)}, 2 years)'), style: const TextStyle(fontSize: 12)),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 6), foregroundColor: GmColors.bad),
            onPressed: c.busy ? null : () => c.waiveTwoWay(p.id),
            child: Text(tr('放す', 'Release'), style: TextStyle(fontSize: 12)),
          ),
        ]),
        onTap: () => _detail(context, car, p),
      ),
    );
  }

  Widget _tile(IconData icon, String title, String sub, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: GmColors.panel,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 5, 4, 5),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: GmColors.line)),
              child: Row(children: [
                Icon(icon, size: 16, color: GmColors.ball),
                const SizedBox(width: 6),
                Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                const SizedBox(width: 6),
                Expanded(child: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: const TextStyle(fontSize: 10.5, color: GmColors.sub))),
                const Icon(Icons.chevron_right_rounded, size: 16, color: GmColors.sub),
              ]),
            ),
          ),
        ),
      );

  List<Widget> _markRow(Career car, Player p, Pos? slot) => [
        Text(p.pos.short, style: const TextStyle(fontSize: 9.5, color: GmColors.sub)),
        for (final (txt, color) in _marks(car, p, slot))
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: Text(txt, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: color)),
          ),
      ];

  /// 選手の印(けが・不満・今季で契約切れ・トレードブロック・生え抜き)を短い字で。
  List<(String, Color)> _marks(Career car, Player p, Pos? slot) => [
        if (p.injured > 0) (tr('負傷${p.injured}', 'Inj ${p.injured}'), GmColors.bad),
        if (p.morale < 20) (tr('不満', 'Unhappy'), GmColors.bad) else if (p.morale < 45) (tr('不満ぎみ', 'Upset'), GmColors.gold),
        if (p.years == 1 && car.phase != Phase.contracts) (tr('今季まで', 'Expiring'), GmColors.gold),
        if (car.tradeBlock.contains(p.id)) (tr('ブロック', 'Block'), GmColors.ball),
        if (p.wear >= wearRestLine && p.injured == 0) (tr('疲れ${p.wear}', 'Tired ${p.wear}'), p.wear > wearSlumpLine ? GmColors.bad : GmColors.gold),
        if (car.restIds.contains(p.id)) (tr('休ませる', 'Rest'), GmColors.sub),
        if (car.draftedIds.contains(p.id)) (tr('生え抜き', 'Homegrown'), GmColors.good),
      ];

  Future<void> _detail(BuildContext context, Career car, Player p) => showGmSheet<void>(
        context,
        builder: (ctx) {
          final canRelease = !car.expiring.contains(p.id) &&
              (car.phase == Phase.preseason || car.phase == Phase.season || car.phase == Phase.contracts);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                PlayerCardHeader(p: p, team: car.mine),
                RatingsPanel(p: p),
                const SizedBox(height: 10),
                // シーズン前とオフは、今季の成績がまだ前のシーズンのもの
                if (p.stats.gp > 0) _line(car.seasonStarted ? tr('今季', 'This season') : tr('昨季', 'Last season'), tr('${p.stats.line}(${p.stats.gp}試合)', '${p.stats.line} (${plural(p.stats.gp, 'game')})')),
                if (p.stats.fga > 0)
                  _line(tr('シュート', 'Shooting'), 'FG ${(p.stats.fgPct * 100).toStringAsFixed(1)}%${_dot}3P ${p.stats.tpa == 0 ? '-' : '${(p.stats.tpPct * 100).toStringAsFixed(1)}%'}${_dot}FT ${p.stats.fta == 0 ? '-' : '${(p.stats.ftPct * 100).toStringAsFixed(1)}%'}'),
                if (p.prev.gp > 0) _line(car.seasonStarted ? tr('昨季', 'Last season') : tr('2季前', '2 seasons ago'), tr('${p.prev.line}(${p.prev.gp}試合)', '${p.prev.line} (${plural(p.prev.gp, 'game')})')),
                if (awardsSummary(car, p).isNotEmpty) _line(tr('表彰', 'Awards'), awardsSummary(car, p)),
                if (p.allStars > 0) _line('All-Star', tr('${p.allStars}回', 'x${p.allStars}')),
                _line(tr('気持ち', 'Morale'), '${p.moraleLabel} (${p.morale})'),
                if (car.me.roster.contains(p) && (p.wear > 0 || car.restIds.contains(p.id)))
                  _line(
                    tr('疲れ', 'Fatigue'),
                    tr(
                        '${p.wear}(${p.wear > wearSlumpLine ? 'シュートが落ちている' : p.wear >= wearRestLine ? 'けがしやすい' : 'ふつう'})${car.restIds.contains(p.id) ? '・疲れたら休ませる(今季${p.restGames}試合)' : ''}',
                        '${p.wear} (${p.wear > wearSlumpLine ? 'shooting is down' : p.wear >= wearRestLine ? 'injury-prone' : 'normal'})${car.restIds.contains(p.id) ? ', rests when tired (${plural(p.restGames, 'game')} this season)' : ''}')),
                _line(tr('年俸', 'Salary'), tr('${money(p.salary)}(残り${p.years}年)', '${money(p.salary)} (${plural(p.years, 'year')} left)')),
                _line(tr('力に見合う年俸', 'Fair salary'), money(fairSalary(p.ovr, p.age))),
                _line(tr('伸びしろ', 'Potential'), potentialLine(car, p)),
            if (p.age < 30) _line(tr('伸び方', 'Growth'), growthLine(car, p)),
            _line(tr('望み', 'Wants'), wishLine(car, p)),
            if (car.idolOf(p) case final idol?) _line(tr('憧れ', 'Idol'), tr('$idol(このリーグの伝説の選手)', '$idol (league legend)')),
            _line(tr('組み合わせの型', 'Role'), '${roleOf(p).label} (${roleOf(p).text})'),
                if (p.drafted != null) _line(tr('ドラフト', 'Draft'), p.drafted!),
                RecentGames(car: car, p: p),
                if (p.career.isNotEmpty) CareerTable(p: p),
                const SizedBox(height: 14),
                if (car.extendProblem(p) == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await negotiateExtension(context, c, p);
                      },
                      icon: const Icon(Icons.edit_document),
                      label: Text(tr('契約の延長を申し出る', 'Offer extension')),
                    ),
                  )
                else if (p.years == 1 && car.me.roster.contains(p))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(tr('延長: ${car.extendProblem(p)}', 'Extension: ${car.extendProblem(p)}'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                  ),
                if (p.nextSalary != null) _line(tr('延長', 'Extension'), tr('来季から${money(p.nextSalary!)}(残り${p.years}年)', 'From next season ${money(p.nextSalary!)} (${plural(p.years, 'year')} left)')),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final on = car.tradeBlock.contains(p.id);
                      c.toggleTradeBlock(p.id);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(on ? tr('${p.name}をトレードブロックから外した', '${p.name} removed from the trade block') : tr('${p.name}をトレードブロックに載せた。申し込みが届きやすくなる(本人の気持ちは少し下がる)', '${p.name} added to the trade block. Offers are more likely (his morale dips a little)'))));
                    },
                    icon: Icon(car.tradeBlock.contains(p.id) ? Icons.remove_circle_outline_rounded : Icons.campaign_rounded),
                    label: Text(car.tradeBlock.contains(p.id) ? tr('トレードブロックから外す', 'Remove from trade block') : tr('トレードブロックに載せる', 'Add to trade block')),
                  ),
                ),
                if (car.me.roster.contains(p))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final on = car.restIds.contains(p.id);
                        c.toggleRest(p.id);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(on ? tr('${p.name}は疲れても出し続ける', '${p.name} will play through fatigue') : tr('${p.name}は、疲れが$wearRestLineに届いたら次の試合を休ませる(その試合はチームが少し弱くなる)', '${p.name} will sit the next game once fatigue reaches $wearRestLine (the team is a bit weaker that game)'))));
                      },
                      icon: Icon(car.restIds.contains(p.id) ? Icons.directions_run_rounded : Icons.battery_charging_full_rounded),
                      label: Text(car.restIds.contains(p.id) ? tr('疲れても出し続ける', 'Play through fatigue') : tr('疲れたら休ませる', 'Rest when tired')),
                    ),
                  ),
                if (car.me.roster.contains(p) && car.toTwoWayProblem(p) == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton.icon(
                      onPressed: () {
                        c.toTwoWay(p.id);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('${p.name}を2ウェイ契約に下げた(登録に1人空く)', '${p.name} moved to a two-way contract (opens a roster spot)'))));
                      },
                      icon: const Icon(Icons.south_rounded),
                      label: Text(tr('2ウェイ契約に下げる', 'Move to two-way contract')),
                    ),
                  ),
                if (canRelease && car.me.roster.contains(p))
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: GmColors.bad),
                    onPressed: () async {
                      final mode = await showDialog<ReleaseMode>(
                        context: ctx,
                        builder: (d) => SimpleDialog(
                          title: Text(tr('${p.name}を放す(年俸 ${money(p.salary)}・残り${p.years}年)', 'Release ${p.name} (${money(p.salary)}, ${plural(p.years, 'year')} left)')),
                          children: [
                            for (final m in ReleaseMode.values)
                              if (car.releaseProblem(p, m) == null)
                                SimpleDialogOption(
                                  onPressed: () => Navigator.pop(d, m),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(m.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Text(
                                        tr(
                                            '${m.text}\n今季 ${money(car.releaseCost(p, m).now)}・来季以降 合計 ${money(car.releaseCost(p, m).later.fold(0, (a, b) => a + b))}',
                                            '${m.text}\nThis season ${money(car.releaseCost(p, m).now)} / later total ${money(car.releaseCost(p, m).later.fold(0, (a, b) => a + b))}'),
                                        style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.4)),
                                  ]),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                                  child: Text('${m.label}: ${car.releaseProblem(p, m)}', style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                                ),
                            SimpleDialogOption(onPressed: () => Navigator.pop(d), child: Text(tr('やめる', 'Cancel'))),
                          ],
                        ),
                      );
                      if (mode != null) {
                        c.release(p.id, mode: mode);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(tr('この選手を放す', 'Release player')),
                  ),
              ]),
            ),
          );
        },
      );

  Widget _line(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          SizedBox(width: pick(110.0, 126.0), child: Text(k, style: const TextStyle(color: GmColors.sub))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.bold))),
        ]),
      );
}
