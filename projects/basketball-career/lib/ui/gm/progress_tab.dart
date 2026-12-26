import 'dart:async';

import 'package:flutter/material.dart';

import '../../gm/league_base.dart';
import '../../gm/potential_view.dart';
import '../../gm/calendar.dart';
import '../../gm/block_report.dart';
import '../../gm/career.dart';
import '../../gm/game_sim.dart';
import '../../gm/inbox.dart';
import '../../gm/league.dart';
import '../../gm/player.dart';
import '../../gm/rating.dart';
import '../../gm/names.dart';
import '../../gm/summer.dart';
import '../../l10n/lang.dart';
import '../../monetization/monetization.dart';
import '../art/title_art.dart';
import '../gm_controller.dart';
import 'block_report_screen.dart';
import 'box_score.dart';
import 'calendar_screen.dart';
import 'coaches_screen.dart';
import 'common.dart';
import 'champion_screen.dart';
import 'draft_show_screen.dart';
import 'gm_table.dart';
import 'inbox_screen.dart';
import 'live_game_screen.dart';
import 'negotiate_dialog.dart';
import 'offseason_show_screen.dart';
import 'opponent_card.dart';
import 'player_card.dart';
import 'sim_ticker.dart';
import 'skills_screen.dart';
import 'trade_show_screen.dart';
import 'style.dart';

/// 進行のタブ。いまやること・試合の結果・届いた申し込み・オフの知らせ。
class ProgressTab extends StatelessWidget {
  const ProgressTab({super.key, required this.c, required this.goTab});
  final GmController c;
  final void Function(int) goTab;

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final scene = _sceneOf(car);
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      children: [
        if (scene != null) ...[SceneStrip(scene.$1, scene.$2, key: Key(scene.$1)), const SizedBox(height: 8)],
        ...switch (car.phase) {
        Phase.preseason => _preseason(context, car),
        Phase.season => _season(context, car),
        Phase.playoffs => car.poLive ? _livePlayoffs(context, car) : _beforePlayoffs(context, car),
        Phase.seasonEnd => _seasonEnd(context, car),
        Phase.contracts => _contracts(context, car),
        Phase.over => _over(context, car),
        Phase.draft => const [],
      },
      ],
    );
    if (car.phase != Phase.contracts) return list;
    // オフの契約は長い一覧なので、「オフを終える」を下に固定して、いつでも押せるようにする
    final left = car.expiring.length;
    return Column(children: [
      Expanded(child: list),
      Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        decoration: const BoxDecoration(color: GmColors.panelHi, border: Border(top: BorderSide(color: GmColors.line))),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          onPressed: c.busy ? null : () => _finish(context, left),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(tr('オフを終えて、シーズン前へ', 'Finish offseason')),
        ),
      ),
    ]);
  }

  /// いまの時期の場面の絵と名前(プレーオフ・シーズンの終わりは、それぞれの画面の絵があるので出さない)。
  (String, String)? _sceneOf(Career car) => switch (car.phase) {
        Phase.preseason => ('assets/art/scene_preseason.jpg', tr('${car.season}年目・開幕前', 'Year ${car.season}, preseason')),
        Phase.season when car.block == tradeDeadlineBlock - 1 => ('assets/art/scene_deadline.jpg', tr('トレードの締め切りが近い', 'Trade deadline is near')),
        Phase.season => ('assets/art/scene_season.jpg', tr('${car.season}年目・シーズン ${car.roundAt}/$gamesPerSeason試合', 'Year ${car.season}, game ${car.roundAt}/$gamesPerSeason')),
        Phase.contracts => ('assets/art/scene_offseason.jpg', tr('${car.season}年目・オフ', 'Year ${car.season}, offseason')),
        _ => null,
      };

  Widget _card(List<Widget> children, {Color? edge, Key? key}) => Card(
        key: key,
        shape: edge == null
            ? null
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: edge, width: 1.5)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );

  Widget _head(String t, {IconData icon = Icons.flag_rounded, Color color = GmColors.ball}) => Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Expanded(child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
      ]);

  // ------------------------------------------------------------ シーズン前

  /// シナリオのお題と、いまの様子。
  List<Widget> _scenarioCard(Career car) {
    final s = car.scenarioOf;
    if (s == null) return const [];
    final left = s.years - car.season;
    final (text, color) = switch (car.scenarioResult) {
      1 => (tr('達成した', 'Achieved'), GmColors.good),
      -1 => (tr('果たせなかった', 'Failed'), GmColors.bad),
      _ => (
          left > 0
              ? tr('期限まであと$left年(今季を入れて${left + 1}シーズン)', '${plural(left, 'year')} left (${plural(left + 1, 'season')} incl. this one)')
              : tr('今季が期限', 'Deadline is this season'),
          GmColors.gold
        ),
    };
    return [
      _card(edge: color, [
        _head(tr('シナリオ: ${s.label}', 'Scenario: ${s.label}'), icon: Icons.flag_rounded, color: color),
        const SizedBox(height: 4),
        Text(s.goal, style: const TextStyle(fontSize: 13, height: 1.4)),
        Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: color)),
      ]),
    ];
  }

  List<Widget> _preseason(BuildContext context, Career car) {
    final problem = car.startProblem;
    final rank = car.strengthRank(car.mine) + 1;
    return [
      ..._scenarioCard(car),
      _card([
        _head(tr('${car.season}年目のシーズン前', 'Year ${car.season} preseason')),
        const SizedBox(height: 8),
        Text(
            car.season == 1
                ? tr('${car.outlook.text}\nトレードと補強で、勝てるチームを作ろう。準備ができたら開幕する。',
                    '${car.outlook.text}\nBuild a winner through trades and free agency. Start the season when ready.')
                : tr('トレードと補強ができる。準備ができたら開幕する。', 'Trades and free agency are open. Start the season when ready.'),
            style: const TextStyle(color: GmColors.sub, height: 1.5)),
        const SizedBox(height: 10),
        _kv(tr('いまの戦力', 'Strength'), tr('30チーム中 $rank位', '${ordinal(rank)} of 30')),
        if (car.declaredNow > 0) _kv(tr('方針の宣言', 'Declared goal'), Career.declareLabels[car.declaredNow], color: GmColors.gold),
        if (car.sponsorNow > 0) _kv(tr('スポンサー', 'Sponsor'), Career.sponsorLabels[car.sponsorNow]),
        if (car.namingSold) _kv(tr('アリーナ', 'Arena'), car.arenaName),
        if (car.forecastRank > 0)
          _kv(
              tr('記者の予想', 'Press forecast'),
              tr('${car.me.east ? '東' : '西'}地区 ${car.forecastRank}位${switch (car.forecastBet) { 1 => '(覆すと答えた)', 2 => '(妥当と答えた)', _ => '(受信箱で答えられる)' }}',
                  '${ordinal(car.forecastRank)} in ${car.me.east ? 'East' : 'West'}${switch (car.forecastBet) { 1 => ' (you said: beat it)', 2 => ' (you said: fair)', _ => ' (reply in Inbox)' }}')),
        _kv(tr('登録', 'Roster'), tr('${car.me.roster.length}人($minRoster〜$maxRoster人)', '${car.me.roster.length} ($minRoster-$maxRoster)'), color: car.me.roster.length > maxRoster ? GmColors.bad : null),
        if (problem != null) ...[
          const SizedBox(height: 8),
          Text(problem, style: const TextStyle(color: GmColors.bad, fontWeight: FontWeight.bold)),
        ],
        _todo(_preseasonTodo(car, problem)),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: problem == null && !c.busy ? c.startSeason : null,
          icon: const Icon(Icons.sports_basketball_rounded),
          label: Text(tr('開幕する', 'Start season')),
        ),
        if (problem != null && car.me.roster.length < minRoster) ...[
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => goTab(3), child: Text(tr('補強で選手を取る', 'Sign free agents'))),
        ],
      ]),
      _ownerCard(car),
      _card(key: const Key('mentor-card'), [..._mentorSection(context, car)]),
      ..._offerCard(context, car),
      _goalsCard(car),
      _moneyCard(car),
      _staffCard(context, car),
    ];
  }

  /// オーナーの性格と、シーズン前の面談(予算を決める)。
  Widget _ownerCard(Career car) => _card([
        _head(tr('オーナー(${car.ownerType.label})', 'Owner (${car.ownerType.label})'), icon: Icons.business_center_rounded),
        const SizedBox(height: 6),
        Text(car.ownerType.text, style: const TextStyle(color: GmColors.sub, fontSize: 12, height: 1.4)),
        const SizedBox(height: 8),
        _kv(tr('今季の予算', 'Budget'), tr('${budgetLabels[car.budgetLevel]}(${money(car.budgetCap)})', '${budgetLabels[car.budgetLevel]} (${money(car.budgetCap)})')),
        if (car.meetingOpen) ...[
          const SizedBox(height: 6),
          Text(
              tr('面談: 予算を決める。低く約束して守ると、シーズンの終わりに信頼が上がる(上限まで +6、ぜいたく税の手前まで +3)。約束を超える補強やトレードはできなくなる。',
                  'Meeting: set the budget. Promise low and keep it for Trust at season end (+6 under the cap, +3 under the tax line). Moves over the promise are blocked.'),
              style: const TextStyle(color: GmColors.sub, fontSize: 12, height: 1.4)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (var i = 0; i < budgetLabels.length; i++)
              OutlinedButton(
                onPressed: c.busy ? null : () => c.ownerMeeting(i),
                child: Text(tr('${budgetLabels[i]}(${money(const [salaryCap, taxLine, secondApron][i])})', '${budgetLabels[i]} (${money(const [salaryCap, taxLine, secondApron][i])})'), style: const TextStyle(fontSize: 12)),
              ),
          ]),
        ] else
          Text(tr('今季の面談は済んだ。', 'Meeting done for this season'), style: const TextStyle(color: GmColors.sub, fontSize: 12)),
      ]);

  /// 「やること」の一行(金色の太字)。
  Widget _todo(String t) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.lightbulb_rounded, size: 18, color: GmColors.gold),
          const SizedBox(width: 6),
          Expanded(child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: GmColors.gold, height: 1.4))),
        ]),
      );

  /// シーズン前のやること。
  String _preseasonTodo(Career car, String? problem) {
    if (car.meetingOpen) return tr('やること: まず下の「オーナー」で今季の予算を決める。', 'To do: first set the budget under "Owner" below');
    if (car.me.roster.length < minRoster) return tr('やること: 登録が$minRoster人に足りない。「補強」で選手を取る。', 'To do: roster is under $minRoster. Sign players in "Free Agents"');
    if (car.me.roster.length > maxRoster) return tr('やること: 登録が$maxRoster人を超えている。「チーム」で選手を放すか、トレードに出す。', 'To do: roster is over $maxRoster. Release or trade players in "Team"');
    if (problem != null) return tr('やること: $problem', 'To do: $problem');
    return tr('やること: 準備ができていれば「開幕する」。補強やトレードをしてからでもよい。', 'To do: tap "Start season" when ready. You can trade or sign players first');
  }

  /// シーズン中のやること。
  String _seasonTodo(Career car) {
    if (car.incoming != null) return tr('やること: トレードの申し込みが届いている。下で受けるか断る。', 'To do: a trade offer is in. Accept or decline below');
    if (car.inbox.any((m) => m.needsAnswer)) return tr('やること: 受信箱に返事を待つ知らせがある。', 'To do: a message in your Inbox needs a reply');
    if (car.block < tradeDeadlineBlock && car.block == tradeDeadlineBlock - 1) {
      return tr('やること: 次の区切りでトレードの締め切り。補強するならいま。済んだら試合を進める。', 'To do: the trade deadline comes after this stretch. Make moves now, then play on');
    }
    return tr('やること: 「次の試合へ」で試合を進める。けが人や不調があれば「チーム」で先発を見直す。', 'To do: tap "Next game" to play. Adjust starters in "Team" for injuries or slumps');
  }

  /// 直近10試合の○●と、この区切りの見どころ。
  Widget _formCard(BuildContext context, Career car) {
    final hl = car.highlightsOf(car.lastGames).take(4).toList();
    final w = car.form.where((d) => d > 0).length;
    return _card([
      Row(children: [
        Text(tr('直近${car.form.length}試合 $w勝${car.form.length - w}敗', 'Last ${car.form.length}: $w-${car.form.length - w}'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(spacing: 3, runSpacing: 3, children: [
            for (final d in car.form)
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: d > 0 ? GmColors.good : GmColors.bad, shape: BoxShape.circle),
                child: Text(d > 0 ? tr('勝', 'W') : tr('負', 'L'), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black)),
              ),
          ]),
        ),
      ]),
      if (hl.isNotEmpty) ...[
        const SizedBox(height: 8),
        for (final h in hl)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Text(tr('・$h', '- $h'), style: const TextStyle(fontSize: 13, height: 1.4)),
          ),
      ],
    ]);
  }

  Widget _kv(String k, String v, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          // 項目名は1行に収める(「収支を黒字にする」が2行に割れていた)
          SizedBox(width: 112, child: fitText(k, style: const TextStyle(fontSize: 12.5, color: GmColors.sub))),
          const SizedBox(width: 6),
          Expanded(child: Text(v, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: color))),
        ]),
      );

  // ------------------------------------------------------------ シーズン中

  List<Widget> _season(BuildContext context, Career car) {
    final me = car.me;
    final played = car.roundAt;
    final next = car.block < blocksPerSeason ? blockStart(car.block + 1) - played : 0;
    final month = roundsLeftInMonth(car.season, played);
    final toDeadline = blockStart(tradeDeadlineBlock) - played;
    final last = car.lastGames.length;
    final conf = me.east ? tr('東地区', 'East') : tr('西地区', 'West');
    final deadline = car.block < tradeDeadlineBlock;
    final blockWins = car.lastGames.where((g) => g.winner == car.mine).length;
    return [
      ..._scenarioCard(car),
      _card([
        _head(played == 0
            ? tr('開幕(${roundLabel(car.season, 0)})', 'Opening night (${roundLabel(car.season, 0)})')
            : tr('${roundLabel(car.season, played - 1)}まで・$played試合を終えて', 'Through ${roundLabel(car.season, played - 1)}, ${plural(played, 'game')} played')),
        const SizedBox(height: 8),
        _kv(tr('成績', 'Record'), tr('${me.wins}勝${me.losses}敗($conf ${car.confRank}位)', '${me.wins}-${me.losses} (${ordinal(car.confRank)} in $conf)')),
        if (played < gamesPerSeason) _kv(tr('次の試合', 'Next game'), roundLabel(car.season, played)),
        _kv(tr('オーナーの目標', 'Owner target'), tr('${car.target}勝', plural(car.target, 'win')), color: me.wins + (gamesPerSeason - played) < car.target ? GmColors.bad : null),
        _kv(
            tr('トレード', 'Trades'),
            deadline
                ? tr('${dateLabel(deadlineDate(car.season))}に締め切り(あと${blockStart(tradeDeadlineBlock) - played}試合)',
                    'Deadline ${dateLabel(deadlineDate(car.season))} (${plural(blockStart(tradeDeadlineBlock) - played, 'game')} left)')
                : tr('締め切りを過ぎた', 'Deadline passed'), color: deadline ? null : GmColors.sub),
        _todo(_seasonTodo(car)),
        const SizedBox(height: 12),
        // 進めるのは大きいボタン1つ(1試合ずつ。2026-11-22)。采配と、まとめて進める方法は横に寄せる
        Row(children: [
          if (car.nextMyGame != null) ...[
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('live-game'),
                onPressed: c.busy ? null : () => _live(context, car),
                icon: const Icon(Icons.sports_basketball_rounded, size: 18),
                label: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('1試合を采配', 'Coach a game'))),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              key: const Key('sim-one'),
              onPressed: c.busy ? null : () => _runOne(context),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(tr('次の試合へ', 'Next game')),
            ),
          ),
          const SizedBox(width: 6),
          PopupMenuButton<String>(
            key: const Key('sim-more'),
            tooltip: tr('ほかの進め方', 'More sim options'),
            enabled: !c.busy,
            icon: const Icon(Icons.more_horiz_rounded, color: GmColors.sub),
            onSelected: (v) {
              switch (v) {
                case 'block':
                  _run(context, () => runSimTicker(context, c, next, tr('次の$next試合', 'Next ${plural(next, 'game')}'), stops: false));
                case 'week':
                  _run(context, () => runSimTicker(context, c, Career.daysPerWeek, tr('1週間', 'One week')));
                case 'month':
                  _run(context, () => runSimTicker(context, c, month, tr('${roundDate(car.season, played).month}月の終わりまで', 'To end of month')));
                case 'deadline':
                  _run(context, () => runSimTicker(context, c, toDeadline, tr('トレードの締め切りまで', 'To trade deadline')));
                case 'season':
                  _run(context, () => runSimTicker(context, c, gamesPerSeason - played, tr('シーズンの終わりまで', 'To end of season')));
                case 'date':
                  _pickDate(context);
                case 'stops':
                  _stopsDialog(context);
              }
            },
            itemBuilder: (_) => [
              if (next > 1) PopupMenuItem(key: const Key('sim-block'), value: 'block', child: _menuRow(Icons.fast_forward_rounded, tr('次の区切りまで($next試合)', 'To end of stretch (${plural(next, 'game')})'))),
              if (gamesPerSeason - played > Career.daysPerWeek)
                PopupMenuItem(value: 'week', child: _menuRow(Icons.calendar_view_week_rounded, tr('1週間(${Career.daysPerWeek}試合)進める', 'One week (${plural(Career.daysPerWeek, 'game')})'))),
              if (month > 1) PopupMenuItem(key: const Key('sim-month'), value: 'month', child: _menuRow(Icons.calendar_month_rounded, tr('${roundDate(car.season, played).month}月の終わりまで($month試合)', 'To end of month (${plural(month, 'game')})'))),
              if (deadline) PopupMenuItem(value: 'deadline', child: _menuRow(Icons.fast_forward_rounded, tr('締め切りまで($toDeadline試合)', 'To deadline (${plural(toDeadline, 'game')})'))),
              PopupMenuItem(value: 'season', child: _menuRow(Icons.skip_next_rounded, tr('シーズンの終わりまで(${gamesPerSeason - played}試合)', 'To end of season (${plural(gamesPerSeason - played, 'game')})'))),
              PopupMenuItem(key: const Key('sim-date'), value: 'date', child: _menuRow(Icons.event_rounded, tr('日付を選んで進める', 'Sim to a date'))),
              const PopupMenuDivider(),
              PopupMenuItem(key: const Key('sim-stops'), value: 'stops', child: _menuRow(Icons.tune_rounded, tr('まとめて進めるときに止まる場面', 'Sim stop settings'))),
            ],
          ),
        ]),
      ]),
      if (car.form.isNotEmpty) _formCard(context, car),
      ..._offerCard(context, car),
      ..._inboxCard(context, car),
      ..._scheduleCard(context, car),
      if (car.phase == Phase.season) NextOpponentCard(car: car),
      ..._columnCard(car),
      _pressCard(car),
      ..._fanCard(car),
      _goalsCard(car),
      ..._injuryCard(car),
      ..._wearCard(car),
      // 試合の結果を先に見せ、経営はそのあと
      if (car.lastGames.isNotEmpty)
        _card([
          Text(tr('この$last試合: $blockWins勝${last - blockWins}敗', 'Last ${plural(last, 'game')}: $blockWins-${last - blockWins}'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          for (final g in car.lastGames)
            InkWell(onTap: () => showBoxScore(context, g, car.mine), child: GameRow(g: g, mine: car.mine)),
          Text(tr('試合を押すと、ボックススコアが見られる。', 'Tap a game for the box score'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
        ]),
      _moneyCard(car),
    ];
  }

  List<Widget> _offerCard(BuildContext context, Career car) {
    final o = car.incoming;
    if (o == null || !car.canTrade) return const [];
    final them = car.teams[o.partner];
    final give = car.me.roster.where((p) => o.give.contains(p.id)).toList();
    final get = them.roster.where((p) => o.get.contains(p.id)).toList();
    return [
      const SizedBox(height: 4),
      _card(edge: GmColors.gold, [
        _head(tr('${them.name}から申し込み', 'Offer from ${them.name}'), icon: Icons.mail_rounded, color: GmColors.gold),
        const SizedBox(height: 4),
        Text(tr('相手の考え: ${them.mode.label}。${them.mode.wants}。', 'Their stance: ${them.mode.label}. ${them.mode.wants}.'), style: const TextStyle(color: GmColors.sub, fontSize: 13)),
        const SizedBox(height: 8),
        Text(tr('出す', 'You give'), style: const TextStyle(color: GmColors.bad, fontWeight: FontWeight.bold)),
        for (final p in give) Padding(padding: const EdgeInsets.only(top: 4), child: PlayerRow(p: p, team: car.mine)),
        for (final i in o.givePicks) _pickLine(car, i),
        const SizedBox(height: 8),
        Text(tr('受け取る', 'You get'), style: const TextStyle(color: GmColors.good, fontWeight: FontWeight.bold)),
        for (final p in get) Padding(padding: const EdgeInsets.only(top: 4), child: PlayerRow(p: p, team: o.partner)),
        for (final i in o.getPicks) _pickLine(car, i),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: c.declineIncoming, child: Text(tr('断る', 'Decline')))),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: () => tradeWithShow(context, c, o, () {
                final before = car.tradesDone;
                c.acceptIncoming();
                return car.tradesDone > before;
              }),
              child: Text(tr('受ける', 'Accept')),
            ),
          ),
        ]),
      ]),
    ];
  }

  /// トレードの申し込みに入っている指名権の1行。
  Widget _pickLine(Career car, int i) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [
          const Icon(Icons.confirmation_number_rounded, size: 18, color: GmColors.gold),
          const SizedBox(width: 8),
          Expanded(child: Text(car.picks[i].label(car.teams, car.season), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold))),
        ]),
      );

  /// オフにほかの GM から電話で届いたトレードの申し込み。
  List<Widget> _callCards(BuildContext context, Career car) {
    return [
      for (var i = 0; i < car.calls.length; i++)
        if (car.callValid(car.calls[i]))
          Builder(builder: (context) {
            final o = car.calls[i];
            final them = car.teams[o.partner];
            final give = car.me.roster.where((p) => o.give.contains(p.id)).toList();
            final get = them.roster.where((p) => o.get.contains(p.id)).toList();
            return _card(key: Key('call-$i'), edge: GmColors.gold, [
              _head(tr('他チームからの電話: ${them.name}', 'Call from ${them.name}'), icon: Icons.phone_in_talk_rounded, color: GmColors.gold),
              const SizedBox(height: 4),
              Text(tr('相手の考え: ${them.mode.label}。${them.mode.wants}。', 'Their stance: ${them.mode.label}. ${them.mode.wants}.'), style: const TextStyle(color: GmColors.sub, fontSize: 13)),
              const SizedBox(height: 8),
              Text(tr('出す', 'You give'), style: const TextStyle(color: GmColors.bad, fontWeight: FontWeight.bold)),
              for (final p in give) Padding(padding: const EdgeInsets.only(top: 4), child: PlayerRow(p: p, team: car.mine)),
              for (final i in o.givePicks) _pickLine(car, i),
              const SizedBox(height: 8),
              Text(tr('受け取る', 'You get'), style: const TextStyle(color: GmColors.good, fontWeight: FontWeight.bold)),
              for (final p in get) Padding(padding: const EdgeInsets.only(top: 4), child: PlayerRow(p: p, team: o.partner)),
              for (final i in o.getPicks) _pickLine(car, i),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: OutlinedButton(key: Key('call-decline-$i'), onPressed: c.busy ? null : () => c.declineCall(i), child: Text(tr('断る', 'Decline')))),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: Key('call-accept-$i'),
                    onPressed: c.busy ? null : () => tradeWithShow(context, c, o, () => c.acceptCall(i)),
                    child: Text(tr('受ける', 'Accept')),
                  ),
                ),
              ]),
            ]);
          }),
    ];
  }

  /// 返事を待っている知らせがあれば、受信箱への案内を出す。
  List<Widget> _inboxCard(BuildContext context, Career car) {
    final waiting = car.inbox.where((m) => m.needsAnswer).toList();
    if (waiting.isEmpty) return const [];
    return [
      _card(edge: GmColors.gold, [
        _head(tr('返事を待っている知らせ ${waiting.length}件', '${plural(waiting.length, 'message')} awaiting reply'), icon: Icons.mail_rounded, color: GmColors.gold),
        const SizedBox(height: 4),
        for (final m in waiting.take(3)) Text(tr('・${m.title}', '- ${m.title}'), style: const TextStyle(height: 1.6)),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => InboxScreen(c: c))),
          child: Text(tr('受信箱を開く', 'Open Inbox')),
        ),
      ]),
    ];
  }

  /// これからの日程(次の5試合)。
  List<Widget> _scheduleCard(BuildContext context, Career car) {
    final next = car.upcoming();
    if (next.isEmpty) return const [];
    return [
      _card([
        _head(tr('これからの日程', 'Upcoming games'), icon: Icons.event_rounded),
        const SizedBox(height: 4),
        for (final (i, (opp, home)) in next.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              SizedBox(width: 44, child: Text(dateShort(roundDate(car.season, car.roundAt + i)), style: const TextStyle(fontSize: 12, color: GmColors.sub))),
              SizedBox(width: 22, child: Text(home ? 'vs' : '@', style: const TextStyle(fontSize: 12, color: GmColors.sub))),
              TeamBadge(team: opp, size: 20),
              const SizedBox(width: 6),
              Expanded(child: Text(car.teams[opp].name, maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text(record(car.teams[opp]), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
            ]),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const Key('open-calendar'),
            onPressed: () => _pickDate(context),
            icon: const Icon(Icons.calendar_month_rounded, size: 16),
            label: Text(tr('日程表(82試合)を見る', 'Full schedule (82 games)'), style: const TextStyle(fontSize: 12.5)),
          ),
        ),
      ]),
    ];
  }

  /// けがで休んでいる自分の選手。
  List<Widget> _injuryCard(Career car) {
    final hurt = [for (final p in car.me.roster) if (p.injured > 0) p];
    if (hurt.isEmpty) return const [];
    return [
      _card([
        _head(tr('けが人', 'Injuries'), icon: Icons.healing_rounded, color: GmColors.bad),
        const SizedBox(height: 4),
        for (final p in hurt) Text(tr('・${p.name}(${p.pos.short}・OVR${shown(p.ovr)}) あと${p.injured}試合', '- ${p.name} (${p.pos.short}, OVR ${shown(p.ovr)}) out ${plural(p.injured, 'game')}'), style: const TextStyle(height: 1.6)),
      ]),
    ];
  }

  /// 疲れがたまっている自分の選手。休ませるかをその場で決められる。
  List<Widget> _wearCard(Career car) {
    final tired = car.tiredPlayers.where((p) => p.injured == 0).take(5).toList();
    if (tired.isEmpty || car.phase != Phase.season) return const [];
    return [
      _card(edge: tired.any((p) => p.wear > wearSlumpLine) ? GmColors.bad : null, [
        _head(tr('疲れがたまっている', 'Fatigue'), icon: Icons.battery_alert_rounded, color: GmColors.gold),
        const SizedBox(height: 2),
        Text(
            tr('疲れが多いほどけがしやすく、$wearSlumpLineを超えるとシュートも落ちる。休ませると、疲れが$wearRestLineに届いた試合を1つ休む。',
                'More fatigue means more injuries; over $wearSlumpLine, shooting drops too. Rest sits him one game once fatigue hits $wearRestLine.'),
            style: const TextStyle(fontSize: 11, color: GmColors.sub, height: 1.4)),
        for (final p in tired)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(children: [
              Expanded(child: Text(tr('${p.name}(${p.pos.short}・${p.age}歳)', '${p.name} (${p.pos.short}, age ${p.age})'), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text(tr('疲れ${p.wear}', 'Fatigue ${p.wear}'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: p.wear > wearSlumpLine ? GmColors.bad : GmColors.gold)),
              const SizedBox(width: 8),
              FilterChip(
                visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                label: Text(car.restIds.contains(p.id) ? tr('休ませる(今季${p.restGames}試合)', 'Rest (${plural(p.restGames, 'game')} so far)') : tr('休ませる', 'Rest'), style: const TextStyle(fontSize: 11)),
                selected: car.restIds.contains(p.id),
                onSelected: (_) => c.toggleRest(p.id),
              ),
            ]),
          ),
      ]),
    ];
  }

  /// オーナーの目標(シーズン中は、いまの見込みで印を付ける)。
  Widget _goalsCard(Career car) {
    if (car.goals.isEmpty || car.phase != Phase.season) return const SizedBox.shrink();
    return _card([
      _head(tr('オーナーの目標', 'Owner goals'), icon: Icons.checklist_rounded),
      const SizedBox(height: 6),
      for (final g in car.goals)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Icon(car.goalOk(g) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: 18, color: car.goalOk(g) ? GmColors.good : GmColors.sub),
            const SizedBox(width: 8),
            Expanded(child: Text(g.kind == GoalKind.wins ? tr('${car.target}勝する(いま${car.me.wins}勝)', 'Win ${car.target} (now ${car.me.wins})') : g.kind.label)),
          ]),
        ),
      const SizedBox(height: 4),
      Text(tr('果たすと信頼が+$goalTrust、外すと-$goalTrust(勝ち数は差の1.5倍)。', 'Met: Trust +$goalTrust, missed: -$goalTrust (wins: 1.5x the gap)'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
    ]);
  }

  /// コーチ陣(シーズン前とオフの契約のときに入れ替えられる)。
  Widget _staffCard(BuildContext context, Career car) {
    if (!car.canChangeStaff) return const SizedBox.shrink();
    return _card([
      _head(tr('コーチ陣', 'Coaching staff'), icon: Icons.groups_2_rounded),
      const SizedBox(height: 6),
      for (final s in Staff.values)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            SizedBox(width: 104, child: Text(s.label, style: const TextStyle(fontSize: 13, color: GmColors.sub))),
            Expanded(
              child: Text(
                  car.me.coachOf(s) == null
                      ? coachLevelLabels[car.me.staffLevel(s) - 1]
                      : tr('${car.me.coachOf(s)!.name}(${car.me.coachOf(s)!.rating})', '${car.me.coachOf(s)!.name} (${car.me.coachOf(s)!.rating})'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
      const SizedBox(height: 6),
      Text(tr('給料 1シーズン ${money(car.me.staffCost)}(収支の支出に入る)。いまなら入れ替えられる。', 'Salaries ${money(car.me.staffCost)}/season (an expense). You can make changes now.'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CoachesScreen(c: c))),
        icon: const Icon(Icons.badge_rounded),
        label: Text(tr('コーチを見る・雇う', 'View / hire coaches')),
      ),
    ]);
  }

  /// 入場料・観客の入り・人気・収支。
  Widget _moneyCard(Career car) => _card([
        _head(tr('経営', 'Business'), icon: Icons.account_balance_rounded),
        const SizedBox(height: 8),
        Text(tr('入場料', 'Ticket price'), style: const TextStyle(color: GmColors.sub, fontSize: 13)),
        const SizedBox(height: 4),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (var i = 0; i < ticketPrices.length; i++)
              ButtonSegment(value: i, label: Text('${ticketLabels[i]}\n\$${ticketPrices[i]}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
          ],
          selected: {car.priceLevel},
          onSelectionChanged: (v) => c.setPrice(v.first),
        ),
        const SizedBox(height: 8),
        Text(tr('売店の値段', 'Concession prices'), style: const TextStyle(color: GmColors.sub, fontSize: 13)),
        const SizedBox(height: 4),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (var i = 0; i < concessionPrices.length; i++)
              ButtonSegment(value: i, label: Text('${concessionLabels[i]}\n\$${concessionPrices[i]}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
          ],
          selected: {car.concessionLevel},
          onSelectionChanged: (v) => c.setConcession(v.first),
        ),
        const SizedBox(height: 8),
        _kv(
            tr('観客の入り', 'Attendance'),
            tr('${(car.attendance * 100).round()}%(1試合 入場 ${money(car.gatePerGame)}・売店 ${money(car.concessionPerGame)})',
                '${(car.attendance * 100).round()}% (per game: gate ${money(car.gatePerGame)}, concessions ${money(car.concessionPerGame)})')),
        _kv(tr('人気', 'Hype'), '${car.hype}'),
        _kv(tr('市場の大きさ', 'Market size'), tr('${car.market.toStringAsFixed(2)}倍(スポンサーとグッズに掛かる)', '${car.market.toStringAsFixed(2)}x (sponsors and merch)')),
        _kv(
            tr('ファン', 'Fans'),
            tr('${leagueBaseOf(car.seed, car.mine).fans.label}(${leagueBaseOf(car.seed, car.mine).fans.text})',
                '${leagueBaseOf(car.seed, car.mine).fans.label} (${leagueBaseOf(car.seed, car.mine).fans.text})')),
        const SizedBox(height: 4),
        Text(tr('今季の収入', 'Revenue this season'), style: const TextStyle(color: GmColors.sub, fontSize: 13)),
        for (final i in Income.values) _kv(i.label, money(car.incomeBy[i.index])),
        _kv(
            tr('今季の収支', 'Profit this season'),
            tr('${car.profit >= 0 ? '+' : ''}${money(car.profit)}(見込み ${car.projectedProfit >= 0 ? '+' : ''}${money(car.projectedProfit)})',
                '${car.profit >= 0 ? '+' : ''}${money(car.profit)} (proj. ${car.projectedProfit >= 0 ? '+' : ''}${money(car.projectedProfit)})'),
            color: car.projectedProfit >= 0 ? GmColors.good : GmColors.bad),
        Text(
            tr('人気が高いほど、入場料が安いほど客が入る。人気は勝ちとプレーオフで上がる。ぜいたく税は超えた分の1.5倍を払う。',
                'Higher Hype and lower prices draw bigger crowds. Hype rises with wins and the Playoffs. Luxury tax is 1.5x the amount over.'),
            style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.4)),
        const SizedBox(height: 10),
        Text(tr('施設', 'Facilities'), style: const TextStyle(color: GmColors.sub, fontSize: 13)),
        for (final f in Facility.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${f.label}  ${'★' * car.facilityLevel(f)}${'☆' * (3 - car.facilityLevel(f))}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  Text(f.text, style: const TextStyle(fontSize: 11, color: GmColors.sub, height: 1.3)),
                ]),
              ),
              const SizedBox(width: 8),
              if (car.facilityLevel(f) < 3)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 8)),
                  onPressed: car.facilityProblem(f) != null || c.busy ? null : () => c.upgradeFacility(f),
                  child: Text(tr('上げる ${money(facilityUpgradeCost[car.facilityLevel(f) + 1])}', 'Upgrade ${money(facilityUpgradeCost[car.facilityLevel(f) + 1])}'), style: const TextStyle(fontSize: 12)),
                ),
            ]),
          ),
        Text(
          tr(
              '上げた費用は次の開幕の支出に入る(この先の分 ${money(car.facilityDebt)})。維持費 1シーズン ${money(car.facilityUpkeepTotal)}。'
              '${car.phase == Phase.preseason || car.phase == Phase.contracts ? '' : '上げられるのはシーズン前とオフの契約のとき。'}',
              'Upgrade costs are charged at next season start (pending ${money(car.facilityDebt)}). Upkeep ${money(car.facilityUpkeepTotal)}/season.'
              '${car.phase == Phase.preseason || car.phase == Phase.contracts ? '' : ' Upgrades only in the preseason and offseason.'}'),
          style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.4),
        ),
      ]);

  // ------------------------------------------------------------ プレーオフ

  List<Widget> _beforePlayoffs(BuildContext context, Career car) {
    final me = car.me;
    final st = standings(car.teams, east: me.east);
    final rank = car.confRank;
    final text = rank <= directSeeds
        ? tr('地区$rank位。そのままプレーオフに出る。どの回戦も4勝で勝ち抜け。', '${ordinal(rank)} in the conference. Straight into the Playoffs. Every round is best of 7.')
        : rank <= playInSeeds
            ? tr('地区$rank位。プレーイン(1試合勝負)を勝ち抜けば、プレーオフに出られる。', '${ordinal(rank)} in the conference. Win the Play-In (single games) to reach the Playoffs.')
            : tr('地区$rank位。プレーオフには届かなかった。', '${ordinal(rank)} in the conference. Missed the Playoffs.');
    return [
      SceneStrip('assets/art/scene_playoffs.jpg', tr('プレーオフ', 'Playoffs'), height: 110),
      const SizedBox(height: 8),
      _card([
        _head(tr('レギュラーシーズン終了', 'Regular season over'), icon: Icons.emoji_events_rounded, color: GmColors.gold),
        const SizedBox(height: 8),
        _kv(tr('成績', 'Record'), tr('${record(me)}(${me.east ? '東' : '西'}地区 $rank位)', '${record(me)} (${ordinal(rank)} in ${me.east ? 'East' : 'West'})')),
        _kv(tr('オーナーの目標', 'Owner target'), tr('${car.target}勝', plural(car.target, 'win')), color: me.wins >= car.target ? GmColors.good : GmColors.bad),
        const SizedBox(height: 6),
        Text(text, style: TextStyle(color: rank <= playInSeeds ? GmColors.good : GmColors.sub)),
        const SizedBox(height: 8),
        for (var i = 0; i < playInSeeds; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              SizedBox(width: 22, child: Text('${i + 1}', style: TextStyle(color: i < directSeeds ? GmColors.gold : GmColors.sub))),
              TeamBadge(team: st[i].index, size: 20),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(st[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: st[i].index == car.mine ? FontWeight.bold : FontWeight.normal, color: st[i].index == car.mine ? GmColors.ball : null))),
              if (i == directSeeds) Padding(padding: const EdgeInsets.only(right: 6), child: Tag(tr('プレーイン', 'Play-In'))),
              Text(record(st[i])),
            ]),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: c.busy ? null : () => _playoffs(context),
          icon: const Icon(Icons.emoji_events_rounded),
          label: Text(rank <= playInSeeds ? tr('プレーオフを戦う', 'Play the Playoffs') : tr('プレーオフの結果を見る', 'See Playoff results')),
        ),
      ]),
    ];
  }

  /// 次の自分の試合を、区切りごとに見ながら采配する。確定したら、その節を進めてボックススコアを見せる。
  Future<void> _live(BuildContext context, Career car) async {
    final calls = await showLiveGame(context, car);
    if (calls == null || !context.mounted) return;
    final before = car.lastGames.length;
    final blockBefore = car.block;
    await _run(context, () => c.playLive(calls));
    if (!context.mounted || car.block != blockBefore || car.lastGames.length <= before) return;
    await showBoxScore(context, car.lastGames.last, car.mine);
  }
  /// 1試合だけ進め、その試合のボックススコアを見せる(区切りの終わりなら区切りの報告)。
  Future<void> _runOne(BuildContext context) async {
    final car = c.career!;
    final block = car.block;
    final before = car.seasonLog.length;
    final nav = Navigator.of(context);
    final report = await c.simRounds(1);
    if (!nav.mounted) return;
    if (car.block != block || car.phase != Phase.season) {
      await showBlockReport(nav, c, report);
    } else if (car.seasonLog.length > before && car.lastGames.isNotEmpty) {
      await showBoxScore(nav.context, car.lastGames.last, car.mine);
    }
    await _askInjury(nav);
  }

  /// 日程表を開き、押した試合の手前まで進める。
  Future<void> _pickDate(BuildContext context) async {
    final target = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => CalendarScreen(c: c)));
    final car = c.career;
    if (target == null || car == null || !context.mounted) return;
    final n = car.roundsUntil(target);
    if (n <= 0) return;
    await _run(context, () => runSimTicker(context, c, n, tr('${dateLabel(roundDate(car.season, target))}の試合の前まで', 'Up to ${dateLabel(roundDate(car.season, target))}')));
  }

  /// まとめて進めるときに止まる場面を選ぶ。
  Future<void> _stopsDialog(BuildContext context) => showDialog<void>(
        context: context,
        builder: (ctx) => ListenableBuilder(
          listenable: c,
          builder: (ctx, _) => AlertDialog(
            title: Text(tr('まとめて進めるときに止まる場面', 'Sim stop settings')),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final s in SimStop.values.where((s) => s != SimStop.deadline))
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.label, style: const TextStyle(fontSize: 13.5)),
                      value: c.career!.stopsOn(s),
                      onChanged: (_) => c.toggleSimStop(s),
                    ),
                  Text(tr('区切り(20試合ほど)ごとに見て、当てはまれば止まる。', 'Checked after each stretch (about 20 games). The sim stops if one applies.'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                ]),
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('閉じる', 'Close')))],
          ),
        ),
      );

  /// 試合を進め、終わったら報告を画面いっぱいに出す。
  Widget _menuRow(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18, color: GmColors.sub),
        const SizedBox(width: 10),
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]);

  Future<void> _run(BuildContext context, Future<BlockReport?> Function() play) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await showBlockReport(nav, c, await play());
    final why = c.simStopReason;
    if (why != null) {
      c.simStopReason = null;
      messenger.showSnackBar(SnackBar(content: Text(tr('止まった: ${why.label}', 'Stopped: ${why.label}'))));
    }
    await _askInjury(nav);
  }

  /// 先発のけがで止まっていたら、組み直すかを聞く。
  Future<void> _askInjury(NavigatorState nav) async {
    final hurt = c.injuryStop;
    if (hurt == null || !nav.mounted) return;
    // 先発がけがをした: 組み直すかを聞く
    final auto = await showDialog<bool>(
      context: nav.context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.healing_rounded, color: GmColors.bad, size: 36),
        title: Text(tr('${hurt.name}がけが', '${hurt.name} injured')),
        content: SizedBox(
          width: 460,
          child: Text(
            tr(
                '先発の${hurt.name}(${hurt.pos.short}・OVR${shown(hurt.ovr)})が${hurt.injuryText.isEmpty ? 'けがで、あと${hurt.injured}試合休む' : hurt.injuryText}。\n'
                    '自動で組み直すと、けが人を順の後ろへ回し、出場時間を自動に戻す。今のままなら、決めた順と出場時間を残し、休む分は上の選手から足す。',
                'Starter ${hurt.name} (${hurt.pos.short}, OVR ${shown(hurt.ovr)}): ${hurt.injuryText.isEmpty ? 'out ${plural(hurt.injured, 'game')}' : hurt.injuryText}.\n'
                    'Auto-adjust moves the injured down the rotation and resets minutes to auto. Keep as is to keep your order and minutes; the next players up fill in.'),
            style: const TextStyle(height: 1.5),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('今のまま', 'Keep as is'))),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(tr('自動で組み直す', 'Auto-adjust'))),
        ],
      ),
    );
    if (auto == true) {
      c.benchInjured();
    } else {
      c.keepRotation();
    }
  }

  /// プレーオフを戦い、自分のシリーズを1試合ずつ見せる。
  Future<void> _playoffs(BuildContext context) async {
    final nav = Navigator.of(context);
    final car = c.career!;
    // 出られるチームは、1試合ずつ戦う(試合の間に先発や出場時間を変えられる)
    if (car.confRank <= playInSeeds) {
      await c.startPlayoffs();
      if (c.career?.phase != Phase.seasonEnd) return;
      await nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => PlayoffRunScreen(c: c)));
      await c.askReview();
      return;
    }
    await c.playPlayoffs();
    if (c.career?.phase != Phase.seasonEnd) return;
    await nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => PlayoffRunScreen(c: c)));
    await c.askReview();
  }

  /// プレーオフを1試合ずつ戦っている途中の画面。
  List<Widget> _livePlayoffs(BuildContext context, Career car) {
    final s = car.myLiveSeries;
    if (s == null) return const [];
    final opp = s.high == car.mine ? s.low : s.high;
    final myWins = s.high == car.mine ? s.highWins : s.lowWins;
    final theirWins = s.high == car.mine ? s.lowWins : s.highWins;
    final n = s.games.length + 1;
    final home = s.highHomeNext == (s.high == car.mine);
    final single = s.need == 1;
    return [
      SceneStrip('assets/art/scene_playoffs.jpg', tr('プレーオフ', 'Playoffs'), height: 90),
      const SizedBox(height: 8),
      _card(key: const Key('po-live'), edge: GmColors.gold, [
        _head('${s.label} vs ${car.teams[opp].name}', icon: Icons.emoji_events_rounded, color: GmColors.gold),
        const SizedBox(height: 8),
        Row(children: [
          TeamBadge(team: car.mine, size: 34),
          Expanded(
            child: Column(children: [
              Text(single ? tr('1試合勝負', 'Single game') : '$myWins - $theirWins', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              Text(single ? tr('負けたら終わり', 'Win or go home') : tr('先に4勝で勝ち抜け', 'First to 4 wins'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
            ]),
          ),
          TeamBadge(team: opp, size: 34),
        ]),
        const SizedBox(height: 8),
        for (final (i, g) in s.games.indexed)
          InkWell(
            onTap: () => showBoxScore(context, g, car.mine),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(width: 52, child: Text(tr('第${i + 1}戦', 'G${i + 1}'), style: const TextStyle(fontSize: 13, color: GmColors.sub))),
                Tag(g.winner == car.mine ? tr('勝', 'W') : tr('負', 'L'), color: g.winner == car.mine ? GmColors.good : GmColors.bad),
                const SizedBox(width: 8),
                Text('${g.ptsOf(car.mine)}-${g.ptsAgainst(car.mine)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Text(g.home == car.mine ? tr('ホーム', 'Home') : tr('アウェー', 'Away'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                const Spacer(),
                const Icon(Icons.chevron_right_rounded, size: 18, color: GmColors.sub),
              ]),
            ),
          ),
        const SizedBox(height: 6),
        Text(
            tr('次は${single ? '' : '第$n戦・'}${home ? 'ホーム' : 'アウェー'}。試合の間に、チームの画面で先発・出場時間・休ませる選手を変えられる。',
                'Next: ${single ? '' : 'Game $n, '}${home ? 'home' : 'away'}. Between games, adjust starters, minutes, and rest in Team.'),
            style: const TextStyle(fontSize: 12.5, color: GmColors.sub, height: 1.4)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('po-live-game'),
              onPressed: c.busy ? null : () => _poGame(context, live: true),
              icon: const Icon(Icons.sports_basketball_rounded, size: 18),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(single ? tr('采配する', 'Coach it') : tr('第$n戦を采配', 'Coach Game $n'))),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              key: const Key('po-next'),
              onPressed: c.busy ? null : () => _poGame(context, live: false),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(single ? tr('試合へ', 'Play game') : tr('第$n戦へ', 'Play Game $n')),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          if (!single)
            Expanded(
              child: TextButton(
                key: const Key('po-series'),
                onPressed: c.busy ? null : () => _poAfter(context, c.playPlayoffSeries),
                child: Text(tr('このシリーズの終わりまで', 'Sim series')),
              ),
            ),
          Expanded(
            child: TextButton(
              key: const Key('po-all'),
              onPressed: c.busy ? null : () => _poAfter(context, c.playPlayoffs),
              child: Text(tr('プレーオフの終わりまで', 'Sim Playoffs')),
            ),
          ),
        ]),
      ]),
    ];
  }

  /// プレーオフの次の1試合(采配するなら試合の画面から)。終わったらボックススコアを見せる。
  Future<void> _poGame(BuildContext context, {required bool live}) async {
    final car = c.career!;
    List<LiveCall>? calls;
    if (live) {
      calls = await showLiveGame(context, car);
      if (calls == null || !context.mounted) return;
    }
    await _poAfter(context, () => c.playPlayoffGame(calls: calls), box: true);
  }

  /// プレーオフを進めたあと: 1試合ならボックススコア、終わっていれば優勝の画面か結果の流れ。
  Future<void> _poAfter(BuildContext context, Future<void> Function() step, {bool box = false}) async {
    final nav = Navigator.of(context);
    await step();
    final car = c.career;
    if (car == null || !nav.mounted) return;
    final g = car.myLastPlayoffGame;
    if (box && g != null) await showBoxScore(nav.context, g, car.mine);
    if (car.phase == Phase.seasonEnd && nav.mounted && car.myResult >= 5) {
      await nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => ChampionScreen(car: car)));
    }
    await c.askReview();
  }

  /// オフへ。指名権が無くドラフトがその場で終わったときも、くじとドラフトのまとめは見せる。
  Future<void> _offseason(BuildContext context) async {
    final nav = Navigator.of(context);
    unawaited(c.askReview()); // 広告の直後で見送った分
    c.toOffseason();
    final car = c.career;
    if (car == null || car.phase != Phase.contracts || car.lotteryPre.isEmpty) return;
    c.lotteryShownSeason = car.season;
    await nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => LotteryScreen(c: c)));
    if (!nav.mounted) return;
    await nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => DraftSummaryScreen(c: c)));
  }

  // ------------------------------------------------------------ シーズン終了

  List<Widget> _seasonEnd(BuildContext context, Career car) {
    final h = car.history.last;
    final champ = h.champion;
    return [
      if (champ) ...[
        const ArtBanner('assets/art/scene_national.jpg', height: 130),
        const SizedBox(height: 8),
      ],
      _card(edge: champ ? GmColors.gold : null, [
        _head(champ ? tr('優勝!', 'Champions!') : tr('${car.season}年目の結果', 'Year ${car.season} results'), icon: champ ? Icons.emoji_events_rounded : Icons.flag_rounded, color: champ ? GmColors.gold : GmColors.ball),
        const SizedBox(height: 8),
        _kv(tr('成績', 'Record'), tr('${h.wins}勝${h.losses}敗(${car.me.east ? '東' : '西'}地区 ${h.rank}位)', '${h.wins}-${h.losses} (${ordinal(h.rank)} in ${car.me.east ? 'East' : 'West'})')),
        _kv(tr('プレーオフ', 'Playoffs'), h.resultLabel, color: champ ? GmColors.gold : null),
        _kv(tr('優勝', 'Champion'), car.teams[car.champion].name),
        if (car.playoffs.any((s) => s.high == car.mine || s.low == car.mine))
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('po-review'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => PlayoffRunScreen(c: c))),
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: Text(tr('プレーオフを振り返る', 'Review Playoffs')),
            ),
          ),
      ]),
      _card([
        _head(tr('オーナーの評価', 'Owner review'), icon: Icons.handshake_rounded),
        const SizedBox(height: 8),
        _kv(tr('勝ち数', 'Wins'), tr('${h.wins}勝(目標 ${h.target}勝)  ${_signed(((h.wins - h.target) * 1.5).round())}', '${h.wins} (target ${h.target})  ${_signed(((h.wins - h.target) * 1.5).round())}'),
            color: h.wins >= h.target ? GmColors.good : GmColors.bad),
        _kv(tr('プレーオフ', 'Playoffs'), '${h.resultLabel}  ${_signed(resultTrust[h.result])}'),
        if (car.lastTax > 0) _kv(tr('ぜいたく税', 'Luxury tax'), tr('年俸が${money(taxLine)}を超えた  ${_signed(-car.lastTax)}', 'Payroll over ${money(taxLine)}  ${_signed(-car.lastTax)}'), color: GmColors.bad),
        for (final g in car.goals.where((g) => g.kind != GoalKind.wins))
          _kv(g.kind.label, tr('${g.met == true ? '果たした' : '果たせなかった'}  ${_signed(g.met == true ? goalTrust : -goalTrust)}', '${g.met == true ? 'Met' : 'Missed'}  ${_signed(g.met == true ? goalTrust : -goalTrust)}'),
              color: g.met == true ? GmColors.good : GmColors.bad),
        _kv(tr('収支', 'Profit'), tr('${car.lastProfit >= 0 ? '+' : ''}${money(car.lastProfit)}(人気 ${car.hype})', '${car.lastProfit >= 0 ? '+' : ''}${money(car.lastProfit)} (Hype ${car.hype})'), color: car.lastProfit >= 0 ? GmColors.good : GmColors.bad),
        const Divider(height: 18),
        _kv(tr('信頼', 'Trust'), tr('${car.trust}(${_signed(car.lastTrustDelta)})', '${car.trust} (${_signed(car.lastTrustDelta)})'), color: car.trust >= 30 ? null : GmColors.bad),
      ]),
      _ratingCard(context, car),
      if (car.awardsOf(car.season).isNotEmpty)
        _card([
          _head(tr('表彰', 'Awards'), icon: Icons.military_tech_rounded, color: GmColors.gold),
          const SizedBox(height: 6),
          // オールリーグは15人いるので、自分の選手だけ(全員はリーグの歴史で見る)
          for (final a in car.awardsOf(car.season).where((a) => !a.kind.allLeague || a.team == car.mine))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(width: pick(104.0, 140.0), child: Text(a.kind.label, style: const TextStyle(color: GmColors.sub))),
                TeamBadge(team: a.team, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('${localName(a.name)}  ${a.line}',
                      maxLines: 2,
                      style: TextStyle(fontWeight: FontWeight.bold, color: a.team == car.mine ? GmColors.gold : null)),
                ),
              ]),
            ),
        ]),
      // 自分のチームの戦いと、ファイナル
      for (final s in car.playoffs)
        if (s.high == car.mine || s.low == car.mine || s.round == 4) _seriesCard(car, s),
      const SizedBox(height: 8),
      if (car.fired) ...[
        _card(edge: GmColors.bad, [
          _head(tr('解任', 'Fired'), icon: Icons.gavel_rounded, color: GmColors.bad),
          const SizedBox(height: 6),
          Text(tr('オーナーの信頼がなくなった。このままでは任期はここで終わる。', 'The owner has lost trust in you. Your tenure ends here unless you win him back.'), style: const TextStyle(height: 1.5)),
          if (car.canRescue) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: c.busy ? null : () => _rescue(context),
              icon: Icon(c.needsAd ? Icons.smart_display_rounded : Icons.handshake_rounded),
              label: Text(c.needsAd ? tr('動画を見て、オーナーを説得する(1回だけ)', 'Watch a video to win the owner back (once)') : tr('オーナーを説得する(1回だけ)', 'Win the owner back (once)')),
            ),
          ],
          // ほかのチームからの誘い(2026-11-16。受けると、格と実績を持ってそのチームの GM になる)
          if (car.canTakeJob) ...[
            const SizedBox(height: 12),
            _head(tr('ほかのチームからの誘い', 'Job offers'), icon: Icons.mark_email_unread_rounded, color: GmColors.gold),
            const SizedBox(height: 4),
            Text(
                tr('GM の格 Lv${car.gmLevel}を見て、声がかかった。受けると、そのチームの GM としてオフから続ける(信頼は40から)。',
                    'Teams noticed your GM Level ${car.gmLevel}. Accept to continue as their GM from the offseason (Trust starts at 40).'),
                style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.5)),
            for (final t in car.jobOffers)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  TeamBadge(team: t, size: 30),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(car.teams[t].name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                          tr('${record(car.teams[t])}・強さ${car.strengthRank(t) + 1}位・${Outlook.of(car.strengthRank(t)).label}',
                              '${record(car.teams[t])}, strength ${ordinal(car.strengthRank(t) + 1)}, ${Outlook.of(car.strengthRank(t)).label}'),
                          style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                    ]),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 34)),
                    onPressed: c.busy ? null : () => c.takeJob(t),
                    child: Text(tr('このチームへ', 'Take job')),
                  ),
                ]),
              ),
          ],
          const SizedBox(height: 8),
          OutlinedButton(onPressed: c.busy ? null : c.toOffseason, child: Text(tr('任期を終える', 'End tenure'))),
        ]),
      ] else
        FilledButton.icon(
          onPressed: c.busy ? null : () => _offseason(context),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(tr('オフへ(ドラフト・契約)', 'To offseason (draft, contracts)')),
        ),
      if (!car.fired) ...[
        const SizedBox(height: 8),
        // 任期に上限は無い。やめたいときは、ここで自分から終える
        OutlinedButton(onPressed: c.busy ? null : () => _confirmEnd(context), child: Text(tr('ここで任期を終える', 'End tenure here'))),
      ],
    ];
  }

  Future<void> _confirmEnd(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('任期を終える?', 'End tenure?')),
        content: Text(tr('ここまでの成績と GM の格が記録に残り、はじめの画面に戻る。続きはできない。', 'Your record and GM Level are saved and you return to the title screen. You cannot continue this career.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('続ける', 'Continue'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('終える', 'End'))),
        ],
      ),
    );
    if (ok == true) c.endCareer();
  }

  /// 見出しとファンの声。
  Widget _pressCard(Career car) => _card([
        _head(tr('報道', 'Press'), icon: Icons.newspaper_rounded),
        const SizedBox(height: 6),
        if (car.headlines.isEmpty) Text(tr('区切りを終えると、見出しが出る。', 'Headlines appear after each stretch.'), style: const TextStyle(color: GmColors.sub, fontSize: 12)),
        for (final h in car.headlines.take(3)) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(tr('・$h', '- $h'), style: const TextStyle(fontSize: 13, height: 1.4))),
        const SizedBox(height: 6),
        Text(tr('ファンの声: 「${car.fanVoice}」', 'Fans say: "${car.fanVoice}"'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
      ]);

  /// 週ごとのリーグの話題。
  List<Widget> _columnCard(Career car) {
    final items = car.leagueColumn;
    if (items.isEmpty) return const [];
    return [
      _card([
        _head(tr('リーグの話題', 'League buzz'), icon: Icons.campaign_rounded),
        const SizedBox(height: 6),
        for (final n in items) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(tr('・$n', '- $n'), style: const TextStyle(fontSize: 13, height: 1.4))),
      ]),
    ];
  }

  /// 自分の動きへのファンの反応(SNS 風)。
  List<Widget> _fanCard(Career car) {
    if (car.fanPosts.isEmpty) return const [];
    return [
      _card([
        _head(tr('ファンの反応', 'Fan reactions'), icon: Icons.forum_rounded),
        const SizedBox(height: 6),
        for (final f in car.fanPosts.take(4))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.account_circle_rounded, size: 18, color: GmColors.sub),
              const SizedBox(width: 6),
              Expanded(child: Text(f.substring(f.indexOf('|') + 1), style: const TextStyle(fontSize: 13, height: 1.4))),
              const SizedBox(width: 6),
              const Icon(Icons.favorite_rounded, size: 13, color: GmColors.bad),
              Text(' ${f.substring(0, f.indexOf('|'))}', style: const TextStyle(fontSize: 11.5, color: GmColors.sub)),
            ]),
          ),
      ]),
    ];
  }

  /// GM の格。このシーズンの点の内訳と、通算・次の段階。
  Widget _ratingCard(BuildContext context, Career car) {
    final total = car.lastRating.fold(0, (n, x) => n + x.points);
    final next = nextRatingFloor(car.gmPoints);
    return _card([
      _head(tr('GMの格 Lv${car.gmLevel}(${ratingNameOf(car.gmLevel)})', 'GM Level ${car.gmLevel} (${ratingNameOf(car.gmLevel)})'), icon: Icons.workspace_premium_rounded, color: GmColors.gold),
      const SizedBox(height: 6),
      if (car.levelBefore != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(tr('格が上がった! Lv${car.levelBefore} → Lv${car.gmLevel}', 'Level up! Lv${car.levelBefore} → Lv${car.gmLevel}'), style: const TextStyle(color: GmColors.gold, fontWeight: FontWeight.bold)),
        ),
      if (car.lastRating.isEmpty)
        Text(tr('このシーズンは点が入らなかった。', 'No points this season'), style: const TextStyle(color: GmColors.sub))
      else
        for (final x in car.lastRating)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(child: Text(x.label, style: const TextStyle(color: GmColors.sub))),
              Text('+${x.points}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ]),
          ),
      const Divider(height: 18),
      _kv(tr('このシーズン', 'This season'), tr('+$total点', '+${plural(total, 'pt')}')),
      _kv(
          tr('通算', 'Career'),
          next == null
              ? tr('${car.gmPoints}点(最高の段階)', '${plural(car.gmPoints, 'pt')} (max level)')
              : tr('${car.gmPoints}点(次の段階まで ${next - car.gmPoints}点)', '${plural(car.gmPoints, 'pt')} (${plural(next - car.gmPoints, 'pt')} to next)')),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SkillsScreen(c: c))),
        icon: const Icon(Icons.account_tree_rounded),
        label: Text(tr('GMの技能(使える点 ${car.skillPoints})', 'GM skills (${plural(car.skillPoints, 'pt')} to spend)')),
      ),
    ]);
  }

  String _signed(int v) => v > 0 ? '+$v' : '$v';

  Widget _seriesCard(Career car, Series s) {
    final mineIn = s.high == car.mine || s.low == car.mine;
    return _card(edge: mineIn ? GmColors.ball : null, [
      Text(s.label, style: const TextStyle(color: GmColors.sub, fontSize: 12)),
      const SizedBox(height: 4),
      for (final t in [s.high, s.low])
        Row(children: [
          TeamBadge(team: t, size: 20),
          const SizedBox(width: 6),
          Expanded(
              child: Text(car.teams[t].name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: s.winner == t ? FontWeight.bold : FontWeight.normal))),
          Text(tr('${t == s.high ? s.highWins : s.lowWins}勝', '${t == s.high ? s.highWins : s.lowWins}'),
              style: TextStyle(fontWeight: FontWeight.bold, color: s.winner == t ? GmColors.good : GmColors.sub)),
        ]),
    ]);
  }

  Future<void> _rescue(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final g = await c.rescueWithAd(onWaiting: () => messenger.showSnackBar(SnackBar(content: Text(tr('動画を読み込んでいます…', 'Loading video...')))));
    if (g == RecoverGate.unavailable) {
      messenger.showSnackBar(SnackBar(content: Text(tr('動画の準備ができていません。少し待ってからもう一度。', 'The video is not ready. Wait a moment and try again.'))));
    }
  }

  // ------------------------------------------------------------ 契約

  List<Widget> _contracts(BuildContext context, Career car) {
    final exp = [for (final id in car.expiring) car.me.roster.firstWhere((p) => p.id == id)];
    return [
      _card([
        _head(tr('オフ・契約', 'Offseason contracts')),
        const SizedBox(height: 6),
        Text(
            tr('来シーズンに向けて、選手の入れ替えをする時期。下の「やること」を上から順にこなして、最後に「オフを終えて、シーズン前へ」を押す。',
                'Time to reshape the roster for next season. Work down the to-do list below, then tap "Finish offseason".'),
            style: const TextStyle(color: GmColors.sub, height: 1.5)),
        if (car.news.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(tr('このオフの知らせ', 'Offseason news'), style: const TextStyle(fontWeight: FontWeight.bold)),
          for (final n in car.news) Text(tr('・$n', '- $n'), style: const TextStyle(fontSize: 13, height: 1.5)),
        ],
      ]),
      _contractsGuide(car, exp.length),
      _summerCard(context, car),
      ..._callCards(context, car),
      ..._fanCard(car),
      if (car.growth.isNotEmpty) _growthCard(car),
      if (car.sheetPlayer != null) _sheetCard(context, car),
      if (car.optionPending.isNotEmpty) ...[
        SectionTitle(tr('チームの選択権(${car.optionPending.length}人)', 'Team options (${car.optionPending.length})')),
        Text(
            tr('新人の契約の最後の年。使えば次の年も少し高い年俸で契約が続き、使わなければ契約が切れて、再契約か自由契約になる。',
                'Option year of a rookie deal. Exercise to keep him another year at a slightly higher salary; decline and he becomes a re-sign or free agent case.'),
            style: const TextStyle(color: GmColors.sub, fontSize: 12, height: 1.4)),
        const SizedBox(height: 6),
        for (final id in car.optionPending)
          if (car.me.roster.where((p) => p.id == id).firstOrNull case final p?) ...[
            _optionRow(context, car, p),
            const SizedBox(height: 6),
          ],
      ],
      SectionTitle(tr('契約が切れた選手(${exp.length}人)', 'Expiring contracts (${exp.length})')),
      if (exp.isEmpty) Text(tr('いない', 'None'), style: const TextStyle(color: GmColors.sub)),
      for (final p in exp) ...[
        _expiringRow(context, car, p),
        const SizedBox(height: 6),
      ],
      _staffCard(context, car),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () => goTab(3), icon: const Icon(Icons.person_add_alt_1_rounded), label: Text(tr('自由契約の選手を見る', 'View free agents'))),
    ];
  }

  /// 夏の過ごし方(サマーリーグ)。
  Widget _summerCard(BuildContext context, Career car) {
    final problem = car.summerProblem;
    final players = car.summerPlayers;
    return _card(key: const Key('summer-card'), [
      _head(tr('夏の過ごし方', 'Summer'), icon: Icons.wb_sunny_rounded, color: GmColors.gold),
      const SizedBox(height: 6),
      if (!car.summerDone) ...[
        Text(
            tr('サマーリーグに若手(24歳まで・2年目まで)を出す。$summerGames試合で、出来が良いと少し伸びて気持ちが上がる。出た選手は性格が分かる。',
                'Send young players (age 24 or under, up to 2nd year) to Summer League. Over ${plural(summerGames, 'game')}, a strong showing brings a small boost and better Morale. Their personalities are revealed.'),
            style: const TextStyle(color: GmColors.sub, fontSize: 12.5, height: 1.5)),
        if (players.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(tr('出る選手: ${[for (final p in players) p.name].join('・')}', 'Playing: ${[for (final p in players) p.name].join(', ')}'), style: const TextStyle(fontSize: 12.5, height: 1.4)),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('summer-play'),
            onPressed: c.busy || problem != null ? null : c.playSummerLeague,
            icon: const Icon(Icons.sports_basketball_rounded),
            label: Text(tr('サマーリーグを開く', 'Play Summer League')),
          ),
        ),
        if (problem != null && players.isEmpty) Text(problem, style: const TextStyle(fontSize: 12, color: GmColors.sub)),
      ] else ...[
        Text(tr('サマーリーグ ${car.summerWins}勝${summerGames - car.summerWins}敗', 'Summer League ${car.summerWins}-${summerGames - car.summerWins}'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        for (final x in car.summer)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(child: fitText(localName(x.name), style: const TextStyle(fontSize: 13))),
              const SizedBox(width: 10),
              SizedBox(width: 112, child: Text(tr('${x.pts}点 ${x.reb}リ ${x.ast}ア', '${x.pts}P ${x.reb}R ${x.ast}A'), style: const TextStyle(fontSize: 12.5, color: GmColors.sub))),
              SizedBox(
                width: 72,
                child: Text(summerGradeText(x.grade),
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: x.grade == 'A' ? GmColors.gold : x.grade == 'D' ? GmColors.bad : GmColors.text)),
              ),
              SizedBox(width: 44, child: Text(x.delta > 0 ? 'OVR+${x.delta}' : '', style: const TextStyle(fontSize: 12, color: GmColors.good))),
            ]),
          ),
      ],
      const Divider(height: 22),
      Text(tr('個人練習(${car.campUsed}/${car.campSlots}人)', 'Workouts (${car.campUsed}/${car.campSlots})'), style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 2),
      Text(
          tr('オフを終えるときに、選んだ能力が上がる。若手は伸びやすく、30歳を過ぎた選手は衰えを取り戻すことがある。枠は練習施設を上げると増える。',
              'The chosen skill improves when the offseason ends. Young players gain more; players past 30 may win back lost ground. Upgrade the practice facility for more slots.'),
          style: const TextStyle(color: GmColors.sub, fontSize: 12.5, height: 1.5)),
      for (final e in car.camp.entries)
        if ([...car.me.roster, ...car.me.twoWay].where((p) => p.id == e.key).firstOrNull case final p?)
          Row(children: [
            Expanded(child: fitText(tr('${p.name}(${p.age}歳・OVR${shown(p.ovr)})', '${p.name} (age ${p.age}, OVR ${shown(p.ovr)})'), style: const TextStyle(fontSize: 13))),
            const SizedBox(width: 8),
            Text(e.value.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: GmColors.gold)),
            IconButton(
              key: Key('camp-remove-${p.id}'),
              tooltip: tr('外す', 'Remove'),
              visualDensity: VisualDensity.compact,
              onPressed: c.busy ? null : () => c.setCamp(p.id, null),
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ]),
      if (car.campUsed < car.campSlots) ...[
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const Key('camp-add'),
            onPressed: c.busy ? null : () => _pickCamp(context, car),
            icon: const Icon(Icons.fitness_center_rounded),
            label: Text(tr('練習する選手を選ぶ', 'Pick a player')),
          ),
        ),
      ],
      const Divider(height: 22),
      ..._mentorSection(context, car),
    ]);
  }

  /// 若手の指導役(ベテラン1人を若手1人に付ける)。
  List<Widget> _mentorSection(BuildContext context, Career car) {
    final pair = car.mentor.length == 2
        ? (car.me.roster.where((p) => p.id == car.mentor[0]).firstOrNull, car.me.roster.where((p) => p.id == car.mentor[1]).firstOrNull)
        : (null, null);
    final (vet, young) = pair;
    return [
      Text(tr('若手の指導役', 'Mentor'), style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 2),
      Text(
          tr('ベテラン(29歳から)を1人、若手(24歳まで)に付ける。次のオフに若手が伸びやすくなり、ベテランは頼られて気持ちが上がる。リーダーや練習の虫だと効きやすく、問題児だと逆効果。',
              'Pair one veteran (29+) with a young player (24 or under). The youngster grows more next offseason and the vet gets a Morale boost. Leaders and gym rats work best; troublemakers backfire.'),
          style: const TextStyle(color: GmColors.sub, fontSize: 12.5, height: 1.5)),
      const SizedBox(height: 4),
      if (vet != null && young != null)
        Row(children: [
          Expanded(child: fitText(tr('${vet.name}(${vet.age}歳) → ${young.name}(${young.age}歳)', '${vet.name} (${vet.age}) → ${young.name} (${young.age})'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold))),
          IconButton(
            key: const Key('mentor-clear'),
            tooltip: tr('外す', 'Remove'),
            visualDensity: VisualDensity.compact,
            onPressed: c.busy ? null : c.clearMentor,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ])
      else
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const Key('mentor-add'),
            onPressed: c.busy ? null : () => _pickMentor(context, car),
            icon: const Icon(Icons.handshake_rounded),
            label: Text(tr('指導役を決める', 'Set mentor')),
          ),
        ),
    ];
  }

  Future<void> _pickMentor(BuildContext context, Career car) async {
    final vets = [for (final p in car.me.roster) if (car.mentorVet(p) && !(car.phase == Phase.contracts && car.expiring.contains(p.id))) p]
      ..sort((a, b) => b.ovr.compareTo(a.ovr));
    final youngs = [for (final p in car.me.roster) if (car.mentorYoung(p)) p]..sort((a, b) => (b.pot - b.ovr).compareTo(a.pot - a.ovr));
    if (vets.isEmpty || youngs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(vets.isEmpty ? tr('29歳からの選手がいない', 'No players aged 29+') : tr('24歳までの選手がいない', 'No players aged 24 or under'))));
      return;
    }
    String traits(Player p) {
      final shown = traitsShown(car, p).$1;
      return shown.isEmpty
          ? tr('・性格はまだ分からない', ', personality unknown')
          : tr('・${shown.map((t) => t.label).join('・')}', ', ${shown.map((t) => t.label).join(', ')}');
    }
    final vet = await showDialog<Player>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('指導役にするベテラン', 'Choose a veteran mentor')),
        children: [
          for (final p in vets)
            SimpleDialogOption(onPressed: () => Navigator.pop(ctx, p), child: Text(tr('${p.name}(${p.pos.short}・${p.age}歳・OVR${shown(p.ovr)}${traits(p)})', '${p.name} (${p.pos.short}, age ${p.age}, OVR ${shown(p.ovr)}${traits(p)})'))),
        ],
      ),
    );
    if (vet == null || !context.mounted) return;
    final young = await showDialog<Player>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('${vet.name}が教える若手', 'Young player for ${vet.name}')),
        children: [
          for (final p in youngs)
            SimpleDialogOption(onPressed: () => Navigator.pop(ctx, p), child: Text(tr('${p.name}(${p.pos.short}・${p.age}歳・OVR${shown(p.ovr)}・伸びしろ${potentialShown(p).text})',
                    '${p.name} (${p.pos.short}, age ${p.age}, OVR ${shown(p.ovr)}, POT ${potentialShown(p).text})'))),
        ],
      ),
    );
    if (young == null) return;
    c.setMentor(vet.id, young.id);
  }

  /// 個人練習に呼ぶ選手と、伸ばす能力を選ぶ。
  Future<void> _pickCamp(BuildContext context, Career car) async {
    final options = [
      for (final p in [...car.me.roster, ...car.me.twoWay])
        if (!car.camp.containsKey(p.id) && car.campProblem(p) == null) p
    ]..sort((a, b) => a.age.compareTo(b.age));
    final p = await showDialog<Player>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('個人練習に呼ぶ選手', 'Choose a player for workouts')),
        children: [
          if (options.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(tr('選べる選手がいない', 'No eligible players'))),
          for (final p in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, p),
              child: Text(tr('${p.name}(${p.pos.short}・${p.age}歳・OVR${shown(p.ovr)})${p.age <= 25 && p.ovr < p.pot ? '・伸びやすい' : p.age >= 31 ? '・衰えを取り戻す' : ''}',
                  '${p.name} (${p.pos.short}, age ${p.age}, OVR ${shown(p.ovr)})${p.age <= 25 && p.ovr < p.pot ? ', grows fast' : p.age >= 31 ? ', may bounce back' : ''}')),
            ),
        ],
      ),
    );
    if (p == null || !context.mounted) return;
    final a = await showDialog<Attr>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('${p.name}に伸ばしてほしい所', 'Skill for ${p.name} to improve')),
        children: [
          for (final a in Attr.values)
            SimpleDialogOption(onPressed: () => Navigator.pop(ctx, a), child: Text(tr('${a.label}(いま${shown(p.attr(a))})', '${a.label} (now ${shown(p.attr(a))})'))),
        ],
      ),
    );
    if (a == null) return;
    c.setCamp(p.id, a);
  }

  /// オフの「やること」の一覧。済んだものにはチェックが付き、いま手を付けるものが太字で出る。
  Widget _contractsGuide(Career car, int expiringCount) {
    final steps = <(bool, String, String)>[
      if (car.sheetPlayer != null) (false, tr('オファーシートに答える', 'Answer the offer sheet'), tr('下の「同じ条件で残す」か「見送る」を押す', 'Tap "Match" or "Pass" below')),
      if (car.inbox.where((m) => m.kind == MsgKind.offTalk && m.needsAnswer).length case final n when n > 0)
        (
          false,
          tr('選手との面談に答える($n人)', 'Answer player meetings ($n)'),
          tr('受信箱に、話をしたい選手から知らせが来ている。答えないままオフを終えると、考えを説明したことになる',
              'Players want to talk; see your Inbox. If you finish the offseason without answering, you just explain your plans.')
        ),
      if (car.inbox.where((m) => const [MsgKind.offCamp, MsgKind.offNational, MsgKind.offRetire].contains(m.kind) && m.needsAnswer).length case final n when n > 0)
        (
          false,
          tr('オフの出来事に答える($n件)', 'Answer offseason events ($n)'),
          tr('合宿の場所・代表・引退した選手の送り出しなど。受信箱で選ぶ。答えないままオフを終えると、効き目なしで閉じる',
              'Camp site, national team, send-offs for retirees and more. Choose in your Inbox. Unanswered ones close with no effect.')
        ),
      if (car.optionPending.isNotEmpty)
        (
          false,
          tr('新人の選択権を決める(${car.optionPending.length}人)', 'Decide team options (${car.optionPending.length})'),
          tr('「使う」なら契約が1年続く。「使わない」なら契約切れ', '"Exercise" adds a year. "Decline" ends the deal.')
        ),
      if (expiringCount > 0)
        (
          false,
          tr('契約が切れた選手を決める($expiringCount人)', 'Decide expiring contracts ($expiringCount)'),
          tr('残したい選手は「再契約」、いらない選手は「放す」。そのままだと出ていく', '"Re-sign" to keep, "Release" to let go. Undecided players leave.')
        )
      else
        (true, tr('契約が切れた選手は決め終わった', 'Expiring contracts all decided'), ''),
      (
        car.summerDone,
        car.summerDone ? tr('サマーリーグは済んだ', 'Summer League done') : tr('お好みで: サマーリーグで若手を試す', 'Optional: try young players in Summer League'),
        car.summerDone ? '' : tr('下の「夏の過ごし方」。出来が良い若手は少し伸びる', 'See "Summer" below. Strong showings bring small gains.')
      ),
      (
        false,
        tr('お好みで: 自由契約の選手を取って補強する', 'Optional: sign free agents'),
        tr('左のメニューの「補強」か、下の「自由契約の選手を見る」(しなくてもよい)', '"Free Agents" in the left menu, or "View free agents" below')
      ),
      (
        false,
        tr('終わったら「オフを終えて、シーズン前へ」を押す', 'When done, tap "Finish offseason"'),
        tr('画面の下に固定してあるボタン。次はトレードをして、開幕する', 'The button pinned at the bottom. Next: trades, then opening night.')
      ),
    ];
    final firstTodo = steps.indexWhere((s) => !s.$1);
    return _card([
      _head(tr('オフの「やること」', 'Offseason to-do'), icon: Icons.checklist_rounded, color: GmColors.gold),
      const SizedBox(height: 8),
      for (var i = 0; i < steps.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(steps[i].$1 ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: 20, color: steps[i].$1 ? GmColors.good : (i == firstTodo ? GmColors.ball : GmColors.sub)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${i + 1}. ${steps[i].$2}',
                    style: TextStyle(fontWeight: i == firstTodo ? FontWeight.bold : FontWeight.normal, fontSize: 14)),
                if (steps[i].$3.isNotEmpty) Text(steps[i].$3, style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.3)),
              ]),
            ),
          ]),
        ),
    ], edge: GmColors.gold);
  }

  /// ほかのチームから届いたオファーシート(同じ条件で残すか、見送るか)。
  Widget _sheetCard(BuildContext context, Career car) {
    final p = car.sheetPlayer!;
    final s = car.sheet!;
    final problem = car.matchProblem();
    return Card(
      color: GmColors.panelHi,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('オファーシートが届いた', 'Offer sheet received'), style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.gold)),
          const SizedBox(height: 4),
          Text(
              tr('${car.teams[s[1]].name}が${p.name}に${s[3]}年 ${money(s[2])}を出した。同じ条件で残せば、上限を超えていても契約できる。見送ると、そのチームへ行く。答えないまま日が進むと、見送りになる。',
                  '${car.teams[s[1]].name} offered ${p.name} ${plural(s[3], 'year')} at ${money(s[2])}. Match to keep him, even over the cap. Pass and he leaves. If days pass with no answer, you pass.'),
              style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.4)),
          const SizedBox(height: 6),
          PlayerRow(p: p, team: car.mine, onLongPress: () => showPlayerCard(context, car, p, car.mine)),
          if (problem != null) Text(problem, style: const TextStyle(fontSize: 12, color: GmColors.bad)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                onPressed: c.busy ? null : c.declineSheet,
                child: Text(tr('見送る', 'Pass')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                onPressed: problem != null || c.busy ? null : c.matchSheet,
                child: Text(tr('同じ条件で残す(${money(s[2])}・${s[3]}年)', 'Match (${money(s[2])}, ${plural(s[3], 'yr')})')),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _optionRow(BuildContext context, Career car, Player p) => Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PlayerRow(p: p, team: car.mine, onLongPress: () => showPlayerCard(context, car, p, car.mine)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                  onPressed: c.busy ? null : () => c.declineOption(p.id),
                  child: Text(tr('使わない', 'Decline')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                  onPressed: c.busy ? null : () => c.exerciseOption(p.id),
                  child: Text(tr('使う(年俸 ${money(car.optionSalary(p))})', 'Exercise (${money(car.optionSalary(p))})')),
                ),
              ),
            ]),
          ]),
        ),
      );

  /// オフの成長の報告(伸びた順)。
  Widget _growthCard(Career car) {
    final list = [...car.growth]..sort((a, b) => b.delta.compareTo(a.delta));
    return _card([
      _head(tr('オフの成長', 'Offseason growth'), icon: Icons.trending_up_rounded),
      const SizedBox(height: 6),
      Text(tr('伸びは年齢で大きく決まり、育成コーチ・練習・出場時間・性格で上下します', 'Growth depends mostly on age, adjusted by the development coach, practice, minutes, and personality'),
          style: const TextStyle(fontSize: 11, color: GmColors.sub)),
      const SizedBox(height: 4),
      for (final g in list)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    tr('${g.name}(${g.age}歳)${g.focus == null ? '' : '・重点 ${g.focus!.label}'}',
                        '${localName(g.name)} (age ${g.age})${g.focus == null ? '' : ', Focus ${g.focus!.label}'}'),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                if (g.parts.isNotEmpty)
                  Text.rich(
                    TextSpan(children: [
                      for (final (i, (l, v)) in g.parts.indexed)
                        TextSpan(
                          text: tr('${i == 0 ? '' : '・'}$l${v > 0 ? '+' : ''}$v', '${i == 0 ? '' : ', '}$l${v > 0 ? '+' : ''}$v'),
                          style: TextStyle(color: i == 0 ? GmColors.sub : v > 0 ? GmColors.good : GmColors.bad),
                        ),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
              ]),
            ),
            Text('${shown(g.before)} → ${shown(g.after)}', style: const TextStyle(fontSize: 13, color: GmColors.sub)),
            SizedBox(
              width: 40,
              child: Text(
                shown(g.after) - shown(g.before) == 0 ? '±0' : '${shown(g.after) > shown(g.before) ? '+' : ''}${shown(g.after) - shown(g.before)}',
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: g.delta > 0
                        ? GmColors.good
                        : g.delta < 0
                            ? GmColors.bad
                            : GmColors.sub),
              ),
            ),
          ]),
        ),
    ]);
  }

  Widget _expiringRow(BuildContext context, Career car, Player p) {
    final ask = car.askOf(p, car.me);
    final problem = car.resignProblem(p);
    return PlayerRow(
      p: p,
      team: car.mine,
      salaryText: tr('求める年俸 ${money(ask.salary)}(最長${ask.maxYears}年)・${car.birdOf(p).label}',
          'Asks ${money(ask.salary)} (up to ${plural(ask.maxYears, 'yr')}), ${car.birdOf(p).label}'),
      showDelta: true,
      extra: Row(children: [
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(36)),
            onPressed: problem != null
                ? null
                : () => negotiate(context, c, p, freeAgent: false),
            child: Text(tr('再契約', 'Re-sign')),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(36)),
            onPressed: car.signAndTradeProblem(p) != null || c.busy ? null : () => c.signAndTrade(p.id),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('サイン＆トレード', 'Sign & trade'))),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(36)),
            onPressed: () => c.letGo(p.id),
            child: Text(tr('放す', 'Release')),
          ),
        ),
      ]),
    );
  }

  Future<void> _finish(BuildContext context, int left) async {
    if (left > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('オフを終える?', 'End offseason?')),
          content: Text(tr('話し合っていない$left人は、自由契約になって出ていく。', 'Undecided: ${plural(left, 'player')}. They will leave as free agents.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('やめる', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('終える', 'End'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!context.mounted) return;
    final nav = Navigator.of(context);
    c.finishContracts();
    if (c.career?.phase == Phase.preseason) await nav.push(MaterialPageRoute<void>(builder: (_) => OffSummaryScreen(c: c)));
  }

  // ------------------------------------------------------------ 任期の終わり

  List<Widget> _over(BuildContext context, Career car) {
    final titles = car.titles;
    final wins = car.history.fold(0, (s, h) => s + h.wins);
    final losses = car.history.fold(0, (s, h) => s + h.losses);
    return [
      _card(edge: titles > 0 ? GmColors.gold : null, [
        _head(car.fired ? tr('解任された', 'Fired') : tr('任期を終えた', 'Tenure over'), icon: titles > 0 ? Icons.emoji_events_rounded : Icons.flag_rounded, color: titles > 0 ? GmColors.gold : GmColors.ball),
        const SizedBox(height: 8),
        _kv(tr('任されたとき', 'When hired'), tr('${car.outlook.label}(戦力${car.startRank + 1}位)', '${car.outlook.label} (strength ${ordinal(car.startRank + 1)})')),
        _kv(tr('務めた年数', 'Tenure'), tr('${car.history.length}年', plural(car.history.length, 'season'))),
        _kv(tr('優勝', 'Titles'), tr('$titles回', '$titles'), color: titles > 0 ? GmColors.gold : null),
        _kv(tr('通算', 'Career'), tr('$wins勝$losses敗', '$wins-$losses')),
        _kv(tr('トレード', 'Trades'), tr('${car.tradesDone}回', '${car.tradesDone}')),
        _kv(tr('GMの格', 'GM Level'), tr('Lv${car.gmLevel}(${ratingNameOf(car.gmLevel)})・通算${car.gmPoints}点', 'Lv${car.gmLevel} (${ratingNameOf(car.gmLevel)}), ${plural(car.gmPoints, 'pt')} total'), color: GmColors.gold),
      ]),
      SectionTitle(tr('年ごとの成績', 'By season')),
      for (final h in car.history)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(width: 50, child: Text(tr('${h.season}年目', 'Yr ${h.season}'), style: const TextStyle(color: GmColors.sub))),
            SizedBox(width: 80, child: Text(tr('${h.wins}勝${h.losses}敗', '${h.wins}-${h.losses}'))),
            Expanded(child: Text(h.resultLabel, style: TextStyle(color: h.champion ? GmColors.gold : null, fontWeight: h.champion ? FontWeight.bold : null))),
          ]),
        ),
      const SizedBox(height: 16),
      FilledButton(onPressed: c.closeCareer, child: Text(tr('はじめの画面へ', 'Title screen'))),
    ];
  }
}
