import 'package:flutter/material.dart';

import '../../gm/career.dart';
import '../../gm/draft.dart';
import '../../gm/draft_show.dart';
import '../../gm/league.dart';
import '../../gm/personality.dart';
import '../../gm/player.dart';
import '../../l10n/lang.dart';
import '../../monetization/monetization.dart';
import '../gm_controller.dart';
import 'common.dart';
import 'draft_show_screen.dart';
import 'gm_table.dart';
import 'motion.dart';
import 'player_face.dart';
import 'rookie_screen.dart';
import 'style.dart';

/// 幅の「〜」。
String get _to => tr('〜', '-');

/// 候補の並べ方。
enum _Sort { mock, mid, board }

/// ドラフト。候補の力は幅でしか見えない。スカウトを送ると幅が狭まる。
/// 模擬ドラフトの予想順位・経歴・身体測定を見て、自分のボード(注目の印)を作る。
/// 左に候補の表、右に選んだ候補の詳しい情報とここまでの指名(2026-11-15、表の形に組み直した)。
class DraftView extends StatefulWidget {
  const DraftView({super.key, required this.c});
  final GmController c;

  @override
  State<DraftView> createState() => _DraftViewState();
}

class _DraftViewState extends State<DraftView> {
  _Sort _sort = _Sort.mock;

  /// 右の欄に出す候補(選手の id)。
  int? _sel;

  GmController get c => widget.c;

  @override
  void initState() {
    super.initState();
    // ドラフトが始まったら、まずくじの結果を見せる(シーズンごとに1度)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final car = c.career;
      if (!mounted || car == null || car.lotteryPre.isEmpty || c.lotteryShownSeason == car.season) return;
      c.lotteryShownSeason = car.season;
      Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => LotteryScreen(c: c)));
    });
  }

  /// 指名して、答え合わせと次の番までの指名を見せる。最後の指名ならドラフトのまとめへ。
  Future<void> _pick(Prospect p) async {
    final nav = Navigator.of(context);
    final car = c.career!;
    final before = car.draftLog.length;
    c.pickProspect(p);
    final since = picksSince(car, before);
    if (since.isEmpty || since.first != p) return;
    await showPickIntro(nav, p);
    if (!nav.mounted) return;
    await showPickReveal(nav, c, p, since.skip(1).toList());
    await _summaryIfOver(nav);
  }

  /// 自分で作った選手を指名する(見せ方は、ほかの候補の指名と同じ)。
  Future<void> _pickRookie() async {
    final nav = Navigator.of(context);
    final car = c.career!;
    final before = car.draftLog.length;
    c.pickRookie();
    final since = picksSince(car, before);
    if (since.isEmpty) return;
    await showPickIntro(nav, since.first);
    if (!nav.mounted) return;
    await showPickReveal(nav, c, since.first, since.skip(1).toList());
    await _summaryIfOver(nav);
  }

  /// 指名を待っている、自分で作った選手の行。
  Widget _rookieRow(Career car) {
    final r = car.rookieNext!;
    return Padding(
      key: const Key('draft-rookie'),
      padding: const EdgeInsets.only(top: 3),
      child: Row(children: [
        PlayerFace(p: r.toPlayer(0), team: car.mine, size: 24),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            car.rookieMustPick && car.draftProblem == null
                ? tr('最後の指名権。作った選手 ${r.name.trim()}(${r.pos.short})を指名する', 'Your last pick goes to your rookie, ${r.name.trim()} (${r.pos.short})')
                : tr('作った選手 ${r.name.trim()}(${r.pos.short}): 自分の番で指名できる。指名しなければ、最後にドラフト外で入る', 'Your rookie ${r.name.trim()} (${r.pos.short}): pick him on your turn, or he joins undrafted at the end'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: GmColors.gold),
          ),
        ),
        miniButton(tr('直す', 'Edit'), c.busy ? null : () => openRookie(context, c)),
        const SizedBox(width: 4),
        miniButton(tr('この選手を指名', 'Pick him'), car.canDraftPick && !c.busy ? _pickRookie : null, filled: true),
      ]),
    );
  }

  Future<void> _pass() async {
    final nav = Navigator.of(context);
    c.passPick();
    await _summaryIfOver(nav);
  }

  Future<void> _summaryIfOver(NavigatorState nav) async {
    if (c.career!.phase == Phase.draft || !nav.mounted) return;
    await nav.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => DraftSummaryScreen(c: c)));
  }

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final ranks = mockRanks(car.prospects);
    final before = car.picksBeforeMine();
    final all = car.prospects.where((p) => p.pickedBy == null).toList();
    final open = switch (_sort) {
      _Sort.mock => all..sort((a, b) => ranks[a]!.compareTo(ranks[b]!)),
      _Sort.mid => all..sort((a, b) => b.mid.compareTo(a.mid)),
      _Sort.board => [
        for (final id in car.board)
          for (final p in all)
            if (p.player.id == id) p,
      ],
    };
    // 選んでいた候補が取られたら、表の先頭へ
    final sel = all.where((p) => p.player.id == _sel).firstOrNull ?? (open.isNotEmpty ? open.first : (all.isNotEmpty ? all.first : null));
    final taken = [for (var k = car.draftLog.length - 1; k >= 0; k--) (k + 1, car.prospects[car.draftLog[k]])];
    final wide = MediaQuery.sizeOf(context).width >= 940;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(car),
          const SizedBox(height: 6),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _table(car, open, all.length, ranks, before, sel, wide)),
                const SizedBox(width: 8),
                SizedBox(
                  width: wide ? 270 : 220,
                  child: ListView(
                    children: [
                      if (sel != null)
                        SlideInSwitcher(
                          id: sel.player.id,
                          child: _ProspectPanel(c: c, p: sel, rank: ranks[sel]!, onPick: _pick),
                        ),
                      if (taken.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        GmTable(
                          title: tr('ここまでの指名(${taken.length})', 'Picks so far (${taken.length})'),
                          rowHeight: 24,
                          cols: [
                            GmCol(tr('順', '#'), width: 26),
                            const GmCol('', width: 24),
                            GmCol(tr('選手', 'Player'), flex: 1, align: TextAlign.left),
                            GmCol(tr('位', 'Pos'), width: pick(30.0, 32.0)),
                          ],
                          rows: [
                            for (final (k, p) in taken)
                              GmRow([
                                numCell('$k', color: GmColors.sub),
                                TeamBadge(team: p.pickedBy!, size: 16),
                                fitText(p.player.name, ),
                                Text(p.player.pos.short, style: const TextStyle(fontSize: 10, color: GmColors.sub)),
                              ], highlight: p.pickedBy == car.mine),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ドラフトのうわさ(次の自分の指名までに取られそうな候補)。押すと全部見られる。
  List<Widget> _rumorLine(Career car) {
    final r = car.draftRumors();
    if (r.isEmpty) return const [];
    String line((int, int, Prospect) x) {
      final leak = car.workedOut.contains(x.$3.player.id);
      final short = car.teams[x.$2].def.short;
      final name = x.$3.player.name;
      return tr('${x.$1}番 $short→$name${leak ? '(ワークアウトの話が漏れた)' : ''}', '#${x.$1} $short: $name${leak ? ' (workout leaked)' : ''}');
    }
    return [
      InkWell(
        key: const Key('draft-rumors'),
        onTap: () => showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(tr('ドラフトのうわさ', 'Draft rumors')),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('次のこちらの指名までに、ほかのチームが狙っているらしい候補(当たるとは限らない)。', 'Prospects other teams reportedly want before your next pick (not guaranteed).'), style: TextStyle(fontSize: 12, color: GmColors.sub)),
                  const SizedBox(height: 6),
                  for (final x in r) Text(tr('・${line(x)}', '- ${line(x)}'), style: const TextStyle(fontSize: 13, height: 1.5)),
                ]),
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('閉じる', 'Close')))],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(tr('うわさ: ${r.take(3).map(line).join('、')}${r.length > 3 ? ' ほか' : ''}', 'Rumors: ${r.take(3).map(line).join(', ')}${r.length > 3 ? ' and more' : ''}'),
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: GmColors.gold)),
        ),
      ),
    ];
  }

  /// 上の欄(指名の番・スカウトの残り・やること)。候補の表を広く見せるため細くする。知らせはたたんでおく。
  Widget _header(Career car) {
    final pick = car.currentPick;
    final before = car.picksBeforeMine();
    final myPicks = [
      for (var k = car.draftAt; k < car.order.length; k++)
        if (car.picks[car.order[k]].owner == car.mine) k + 1,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.how_to_reg_rounded, color: GmColors.ball, size: 18),
                const SizedBox(width: 6),
                Text(pick == null ? tr('ドラフト', 'Draft') : tr('${car.draftAt + 1}番目の指名(${pick.round}巡目)', 'Pick ${car.draftAt + 1} (Rd ${pick.round})'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    myPicks.isEmpty
                        ? tr('もう指名権がない。他チームの指名が終わるまで進める', 'No picks left. Advance until the draft ends')
                        : tr('こちらの番: ${myPicks.map((k) => '$k番目').join('・')}', 'Your pick: ${myPicks.map((k) => '#$k').join(', ')}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: GmColors.gold),
                  ),
                ),
                const Icon(Icons.travel_explore_rounded, size: 15, color: GmColors.sub),
                const SizedBox(width: 4),
                Text(tr('スカウト 残り${car.scoutsLeft}・ワークアウト 残り${car.workoutsLeft}', 'Scouts ${car.scoutsLeft} / Workouts ${car.workoutsLeft}'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                if (car.lotteryPre.isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => LotteryScreen(c: c))),
                    child: Text(tr('くじ', 'Lottery'), style: TextStyle(fontSize: 12)),
                  ),
                if (car.canAddScouts)
                  TextButton.icon(
                    onPressed: c.busy ? null : () => _moreScouts(context),
                    icon: Icon(c.needsAd ? Icons.smart_display_rounded : Icons.add_rounded, size: 15),
                    label: Text(c.needsAd ? tr('動画で+2', 'Ad: +2') : '+2', style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ),
            Row(children: [
              Expanded(child: Text(
              [
                if (myPicks.isNotEmpty) tr('欲しい選手の「指名」を押す(迷ったら予想順位が高い選手)', 'Tap "Pick" on the player you want (if unsure, the top mock rank)'),
                if (before != null && before > 0) tr('次の指名までに$before人取られる(予想順位が赤い選手)', '${plural(before, 'player')} go before your pick (red mock ranks)'),
                if (car.prepScouted > 0) tr('シーズン中の下調べで${car.prepScouted}人を調査済み', '${plural(car.prepScouted, 'prospect')} pre-scouted in season'),
                tr('契約中 ${car.signedCount}人(オフは$offseasonRoster人まで・開幕までに$maxRoster人)', 'Signed: ${car.signedCount} (offseason max $offseasonRoster, $maxRoster by opening night)'),
              ].join(tr('・', ' / ')),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: GmColors.sub, height: 1.4),
            )),
              if (c.money != null && !car.rookieInDraft)
                KeyedSubtree(key: const Key('draft-create'), child: miniButton(tr('新人選手を作る', 'Create a rookie'), c.busy ? null : () => openRookie(context, c))),
            ]),
            if (car.rookieInDraft) _rookieRow(car),
            ..._rumorLine(car),
            if (car.myTurn && car.draftProblem != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(car.draftProblem!, style: const TextStyle(color: GmColors.bad, fontSize: 12)),
                    ),
                    OutlinedButton(onPressed: _pass, child: Text(tr('この指名を見送る', 'Skip this pick'))),
                  ],
                ),
              ),
            if (car.news.isNotEmpty)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  dense: true,
                  tilePadding: EdgeInsets.zero,
                  visualDensity: const VisualDensity(vertical: -4),
                  minTileHeight: 26,
                  title: Text(tr('このオフの知らせ(${car.news.length})', 'Offseason news (${car.news.length})'), style: const TextStyle(fontSize: 12)),
                  children: [
                    for (final n in car.news)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(tr('・$n', '- $n'), style: const TextStyle(fontSize: 12, height: 1.5)),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 候補の表。行を押すと右の欄に詳しく出る。☆は自分のボード。
  Widget _table(Career car, List<Prospect> open, int total, Map<Prospect, int> ranks, int? before, Prospect? sel, bool wide) {
    final canPick = car.canDraftPick && !car.rookieMustPick && !c.busy;
    GmCol sortCol(String label, _Sort s, {double? width, int flex = 1, TextAlign align = TextAlign.center}) =>
        GmCol(label, width: width, flex: flex, align: align, sorted: _sort == s, onTap: () => setState(() => _sort = s));
    return ListView(
      children: [
        GmTable(
          title: _sort == _Sort.board ? tr('自分のボード(${open.length}人)', 'My board (${open.length})') : tr('候補($total人)', 'Prospects ($total)'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (s, label) in [(_Sort.mock, tr('予想順', 'Mock')), (_Sort.mid, tr('見込み順', 'Proj. OVR')), (_Sort.board, tr('注目だけ(${car.board.length})', 'Starred (${car.board.length})'))])
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: ChoiceChip(
                    visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    showCheckmark: false,
                    label: Text(label, style: const TextStyle(fontSize: 11)),
                    selected: _sort == s,
                    onSelected: (_) => setState(() => _sort = s),
                  ),
                ),
            ],
          ),
          rowHeight: 30,
          cols: [
            sortCol(tr('予想', 'Mock'), _Sort.mock, width: pick(30.0, 36.0)),
            sortCol('☆', _Sort.board, width: 24),
            GmCol(tr('選手', 'Player'), flex: 3, align: TextAlign.left),
            GmCol(tr('位', 'Pos'), width: pick(28.0, 32.0)),
            GmCol(tr('歳', 'Age'), width: pick(24.0, 30.0)),
            if (wide) GmCol(tr('去年 点-リ-ア', 'PPG-RPG-APG'), width: pick(86.0, 104.0)),
            sortCol('OVR', _Sort.mid, width: wide ? 82 : 66),
            GmCol('POT', width: wide ? 82 : 66),
            GmCol('', width: car.myTurn ? 124 : 70, align: TextAlign.right),
          ],
          rows: [
            for (final p in open)
              () {
                final pl = p.player;
                final rank = ranks[p]!;
                final gone = before != null && rank <= before;
                final starred = car.board.contains(pl.id);
                final st = amateurStatsOf(p);
                return GmRow(
                  [
                    numCell('$rank', color: gone ? GmColors.bad : null, bold: true),
                    InkWell(
                      onTap: c.busy ? null : () => c.toggleBoard(p),
                      child: PopIcon(
                        on: starred,
                        onIcon: Icons.star_rounded,
                        offIcon: Icons.star_border_rounded,
                        size: 18,
                        onColor: GmColors.gold,
                        offColor: GmColors.sub,
                      ),
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: fitText(pl.name, style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (p.scouted) ...[const SizedBox(width: 4), PopIn(child: isEn ? const Icon(Icons.verified_rounded, size: 16, color: GmColors.gold) : Tag(tr('調査済', 'Scouted'), color: GmColors.gold))],
                      ],
                    ),
                    Text(pl.pos.short, style: const TextStyle(fontSize: 11, color: GmColors.sub)),
                    numCell('${pl.age}'),
                    if (wide) Text('${st.ppg}-${st.rpg}-${st.apg}', maxLines: 1, style: const TextStyle(fontSize: 11, color: GmColors.sub)),
                    _RangeCell(key: ValueKey(pl.id), lo: p.ovrLo, hi: p.ovrHi),
                    _RangeCell(key: ValueKey(pl.id), lo: p.potLo, hi: p.potHi),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!p.scouted) miniButton(tr('スカウト', 'Scout'), car.scoutsLeft > 0 && !c.busy ? () => c.scoutProspect(p) : null),
                          if (car.myTurn) ...[const SizedBox(width: 4), miniButton(tr('指名', 'Pick'), canPick ? () => _pick(p) : null, filled: true)],
                        ],
                      ),
                    ),
                  ],
                  highlight: p == sel,
                  onTap: () => setState(() => _sel = pl.id),
                );
              }(),
          ],
        ),
        if (_sort == _Sort.board && open.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(tr('候補の☆を押すと、ここに並ぶ(押した順)。', 'Star a prospect to list him here (in the order starred)'), style: TextStyle(color: GmColors.sub, fontSize: 12)),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(tr('OVR・POT は見えている幅(スカウトで狭まる)。行を押すと右に経歴・身体測定・見立て。', 'OVR and POT show a range (narrows with scouting). Tap a row for background, measurements and outlook.'), style: TextStyle(fontSize: 10, color: GmColors.sub)),
        ),
      ],
    );
  }

  Future<void> _moreScouts(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final g = await c.scoutsWithAd(onWaiting: () => messenger.showSnackBar(SnackBar(content: Text(tr('動画を読み込んでいます…', 'Loading ad...')))));
    if (g == RecoverGate.unavailable) {
      messenger.showSnackBar(SnackBar(content: Text(tr('動画の準備ができていません。少し待ってからもう一度。', 'Ad not ready. Wait a moment and try again.'))));
    }
  }
}

/// 見えている幅(数字と細い帯)。
class _RangeCell extends StatelessWidget {
  const _RangeCell({super.key, required this.lo, required this.hi});
  final int lo, hi;

  /// スカウトで幅が狭まると、数字と帯が寄っていく。
  @override
  Widget build(BuildContext context) => AnimatedRange(lo: lo, hi: hi, builder: (context, l, h) => _bar(l, h));

  Widget _bar(double lo, double hi) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        '${shown(lo.round())}$_to${shown(hi.round())}',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: GmColors.ovr(hi.round())),
      ),
      LayoutBuilder(
        builder: (context, cons) {
          final w = cons.maxWidth;
          double x(double v) => w * ((v - 35) / 65).clamp(0.0, 1.0);
          return SizedBox(
            height: 4,
            child: Stack(
              children: [
                Positioned.fill(child: Container(color: GmColors.line)),
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: x(lo),
                  width: (x(hi) - x(lo)).clamp(3.0, w),
                  child: Container(color: GmColors.ovr(hi.round())),
                ),
              ],
            ),
          );
        },
      ),
    ],
  );
}

/// 選んだ候補の詳しい情報(経歴・身体測定・去年の成績・見立て)と、注目・スカウト・指名。
class _ProspectPanel extends StatelessWidget {
  const _ProspectPanel({required this.c, required this.p, required this.rank, required this.onPick});
  final GmController c;
  final Prospect p;
  final int rank;
  final void Function(Prospect) onPick;

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final pl = p.player;
    final (h, w, span) = physicalOf(pl);
    final cb = combineOf(p);
    final st = amateurStatsOf(p);
    final (good, bad) = strengthsOf(pl);
    final starred = car.board.contains(pl.id);
    Widget head(String s) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 1),
      child: Text(
        s,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: GmColors.ball),
      ),
    );
    Widget line(String k, String v, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(k, style: const TextStyle(fontSize: 11, color: GmColors.sub)),
          ),
          Expanded(
            child: Text(
              v,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );
    Widget range(String k, int lo, int hi) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(k, style: const TextStyle(fontSize: 11, color: GmColors.sub)),
          ),
          Expanded(
            child: AnimatedRange(
              lo: lo,
              hi: hi,
              builder: (context, l, h) => Text(
                '${shown(l.round())}$_to${shown(h.round())}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: GmColors.ovr(h.round())),
              ),
            ),
          ),
        ],
      ),
    );
    // スカウトすると枠が金色に光り、得意・苦手・性格が開く
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: GmColors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.scouted ? GmColors.gold.withValues(alpha: 0.6) : GmColors.line, width: p.scouted ? 1.5 : 1),
        boxShadow: [if (p.scouted) BoxShadow(color: GmColors.gold.withValues(alpha: 0.18), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: fitText(pl.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              Tag(pl.pos.short),
            ],
          ),
          Text(tr('${pl.age}歳・${backgroundOf(p)}・予想$rank位', 'Age ${pl.age} / ${backgroundOf(p)} / Mock #$rank'), maxLines: 2, style: const TextStyle(fontSize: 11, color: GmColors.sub)),
          // 媒体ごとの模擬ドラフト(同じ候補でも順位が違う)
          Text(
            tr(
              '各社の予想: ${[for (var m = 0; m < mockMedia.length; m++) '${mockMedia[m]}${mediaRanks(car.prospects, m)[p] ?? '-'}位'].join('・')}',
              'Mock drafts: ${[for (var m = 0; m < mockMedia.length; m++) '${mockMedia[m]} #${mediaRanks(car.prospects, m)[p] ?? '-'}'].join(', ')}',
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: GmColors.sub),
          ),
          head(tr('見立て', 'Outlook')),
          range('OVR', p.ovrLo, p.ovrHi),
          range('POT', p.potLo, p.potHi),
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              // 前の中身はすぐ消し、新しい中身だけを浮かび上がらせる(重なって読めなくならないように)
              switchOutCurve: const Threshold(1),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.15), end: Offset.zero).animate(a),
                  child: child,
                ),
              ),
              layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
              child: Column(
                key: ValueKey(p.scouted),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.scouted) ...[
                    line(tr('得意', 'Strengths'), good.map((a) => a.label).join(tr('・', ', ')), color: GmColors.good),
                    line(tr('苦手', 'Weakness'), bad.label, color: GmColors.bad),
                    line(tr('性格', 'Personality'), personalityOf(pl).line, color: GmColors.gold),
                    Text(
                      tr(
                        '${[personalityOf(pl).value.text, for (final t in personalityOf(pl).traits) t.text].join('。')}。',
                        '${[personalityOf(pl).value.text, for (final t in personalityOf(pl).traits) t.text].join('. ')}.',
                      ),
                      style: const TextStyle(fontSize: 10, color: GmColors.sub, height: 1.4),
                    ),
                  ] else ...[
                    line(tr('得意・苦手・性格', 'Strengths / weakness / personality'), tr('スカウトで分かる', 'Revealed by scouting')),
                    Builder(
                      builder: (_) {
                        final k = (car.me.staffLevel(Staff.scout) - 1).clamp(0, 2);
                        final om = (p.ovrLo + p.ovrHi) ~/ 2, pm = (p.potLo + p.potHi) ~/ 2;
                        final ov = shown(om + scoutOvrHalf[k]) - shown(om), pt = shown(pm + scoutPotHalf[k]) - shown(pm);
                        return Text(
                          tr('いまのスカウト(段階${k + 1})なら OVR ±$ov・POT ±$pt ほどまで狭まる', 'With your scout (level ${k + 1}), OVR narrows to +/-$ov and POT to +/-$pt'),
                          style: const TextStyle(fontSize: 10, color: GmColors.sub, height: 1.4),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          head(tr('コンバイン(身体測定)', 'Combine')),
          line(tr('身長・体重', 'Height / weight'), tr('${h}cm・${w}kg', '${h}cm / ${w}kg')),
          line(tr('ウイングスパン', 'Wingspan'), '${span}cm'),
          line(tr('垂直跳び', 'Vertical'), '${cb.vertical}cm'),
          line(tr('4分の3コート', '3/4-court sprint'), tr('${cb.sprint}秒', '${cb.sprint}s')),
          head(tr('去年の成績(1試合あたり)', 'Last year (per game)')),
          line(tr('得点・リバ・アシ', 'PTS / REB / AST'), tr('${st.ppg}点 ${st.rpg}リ ${st.apg}ア', '${st.ppg} / ${st.rpg} / ${st.apg}')),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(30), padding: EdgeInsets.zero),
                  onPressed: c.busy ? null : () => c.toggleBoard(p),
                  icon: PopIcon(on: starred, onIcon: Icons.star_rounded, offIcon: Icons.star_border_rounded, size: 16, onColor: GmColors.gold),
                  label: Text(starred ? tr('注目を外す', 'Unstar') : tr('注目する', 'Star'), style: const TextStyle(fontSize: 12)),
                ),
              ),
              if (!p.scouted) ...[
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(30), padding: EdgeInsets.zero),
                    onPressed: car.scoutsLeft > 0 && !c.busy ? () => c.scoutProspect(p) : null,
                    child: Text(tr('スカウト(残り${car.scoutsLeft})', 'Scout (${car.scoutsLeft} left)'), style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ],
          ),
          if (p.pickedBy == null && !car.workedOut.contains(p.player.id)) ...[
            const SizedBox(height: 6),
            OutlinedButton.icon(
              key: const Key('workout'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(30), padding: EdgeInsets.zero),
              onPressed: car.workoutsLeft > 0 && !c.busy ? () => c.workout(p) : null,
              icon: const Icon(Icons.fitness_center_rounded, size: 15),
              label: Text(tr('ワークアウトに呼ぶ(残り${car.workoutsLeft})・正確に分かるが狙いが漏れる', 'Workout (${car.workoutsLeft} left): exact ratings, leaks your target'), style: const TextStyle(fontSize: 11.5)),
            ),
          ] else if (car.workedOut.contains(p.player.id))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(tr('ワークアウト済み: 力は正確。ほかのチームもこの候補を高く見ている', 'Worked out: ratings exact. Other teams rate him higher too'), style: TextStyle(fontSize: 11.5, color: GmColors.gold)),
            ),
          if (car.myTurn && p.pickedBy == null) ...[
            const SizedBox(height: 6),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(34)),
              onPressed: car.canDraftPick && !car.rookieMustPick && !c.busy ? () => onPick(p) : null,
              child: Text(tr('指名する', 'Draft him'), style: TextStyle(fontSize: 14)),
            ),
          ],
        ],
      ),
    );
  }
}
