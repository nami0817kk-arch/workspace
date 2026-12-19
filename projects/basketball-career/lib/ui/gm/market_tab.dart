import 'package:flutter/material.dart';

import '../../gm/career.dart';
import '../../gm/player.dart';
import '../../l10n/lang.dart';
import '../gm_controller.dart';
import 'common.dart';
import 'negotiate_dialog.dart';
import 'offseason_show_screen.dart';
import 'style.dart';

/// 自由契約の選手の並べ方。
enum _FaSort { ovr, salary, age }

/// 補強のタブ。自由契約の選手と契約する。
class MarketTab extends StatefulWidget {
  const MarketTab({super.key, required this.c});
  final GmController c;

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  GmController get c => widget.c;
  Pos? _pos;
  bool _onlyAvailable = false;
  _FaSort _sort = _FaSort.ovr;

  /// いま取れる(契約・申し込み・2ウェイ・10日契約のどれかができる)か。
  bool _available(Career car, Player p) {
    if (car.isBigFa(p)) return car.bidProblem(p) == null;
    if (car.signProblem(p) == null) return true;
    if (p.exp <= twoWayMaxExp && car.canSign && car.twoWayProblem(p) == null) return true;
    return car.phase == Phase.season && car.tenDayProblem(p) == null;
  }

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final askCache = <int, int>{};
    int askOf(Player p) => askCache.putIfAbsent(p.id, () => car.askOf(p, car.me).salary);
    final fa = [
      for (final p in car.freeAgents)
        if ((_pos == null || p.pos == _pos) && (!_onlyAvailable || _available(car, p))) p,
    ]..sort(switch (_sort) {
        _FaSort.ovr => (a, b) => b.ovr.compareTo(a.ovr),
        _FaSort.salary => (a, b) => askOf(a).compareTo(askOf(b)),
        _FaSort.age => (a, b) => a.age.compareTo(b.age),
      });
    final (maxOffer, maxFrom) = car.maxOfferNow;
    final note = switch (car.phase) {
      Phase.contracts => tr(
          '大物(最低年俸より高く求める選手)は、ほかのチームと競り合う。申し込むと、日が進むたびに行き先を決める。'
          '最低年俸(${money(minSalary)})の選手は、上限を超えていてもすぐ取れる。',
          'Top free agents are contested by other teams: after you offer, they pick a destination as days pass. '
          'Minimum-salary (${money(minSalary)}) players can be signed right away, even over the cap.'),
      Phase.preseason => tr('年俸の上限まで空きがあれば、誰とでも契約できる。最低年俸(${money(minSalary)})の選手は、上限を超えていても取れる。',
          'With cap space you can sign anyone. Minimum-salary (${money(minSalary)}) players can be signed even over the cap.'),
      Phase.season => tr('シーズン中は、最低年俸の選手だけ取れる。', 'During the season you can only sign minimum-salary players.'),
      _ => tr('今は契約できない(シーズン前・シーズン中・オフの契約で取れる)。', 'No signings now (available in the preseason, in season and in offseason contracts).'),
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(tr('自由契約の選手', 'Free agents'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(note, style: const TextStyle(fontSize: 11.5, color: GmColors.sub, height: 1.4)),
              const SizedBox(height: 6),
              PayrollBar(payroll: car.me.payroll, compact: true),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: tr('いま出せる年俸: ', 'Max offer now: '), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                    TextSpan(text: tr('最大 ${money(maxOffer)}', 'up to ${money(maxOffer)}'), style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.gold, fontSize: 13)),
                    TextSpan(text: '($maxFrom)', style: const TextStyle(color: GmColors.sub, fontSize: 12)),
                  ])),
                ),
                IconButton(
                  tooltip: tr('例外枠の決まり', 'Exception rules'),
                  icon: const Icon(Icons.info_outline_rounded, size: 20, color: GmColors.sub),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: Text(tr('例外枠', 'Exceptions')),
                      content: Text(
                          tr(
                              '年俸の上限を超えていても、例外枠を使えば自由契約の選手を取れる。\n\n'
                              '・中くらい: ${money(mleSalary)}まで(1年に1回)${car.mleUsed ? '…今年は使用済み' : ''}\n'
                              '・課税者用: ${money(taxMleSalary)}まで(第1の壁 ${money(firstApron)} を超えるとき)\n'
                              '・2年ごと: ${money(biennialSalary)}まで${car.biennialReady ? '' : '…去年使った'}\n\n'
                              '第2の壁(${money(secondApron)})を超えると、どれも使えない。最低年俸(${money(minSalary)})の選手はいつでも取れる。',
                              'Even over the cap, exceptions let you sign free agents.\n\n'
                              '- Mid-level: up to ${money(mleSalary)} (once a year)${car.mleUsed ? ' - used this year' : ''}\n'
                              '- Taxpayer MLE: up to ${money(taxMleSalary)} (when over the first apron, ${money(firstApron)})\n'
                              '- Bi-annual: up to ${money(biennialSalary)}${car.biennialReady ? '' : ' - used last year'}\n\n'
                              'Over the second apron (${money(secondApron)}), none can be used. Minimum-salary (${money(minSalary)}) players can always be signed.'),
                          style: const TextStyle(height: 1.5)),
                      actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(tr('閉じる', 'Close')))],
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              Text(tr('登録 ${car.me.roster.length - car.expiring.length}人 / $maxRoster人・2ウェイ ${car.me.twoWay.length}人 / $twoWayMax人', 'Roster ${car.me.roster.length - car.expiring.length}/$maxRoster, two-way ${car.me.twoWay.length}/$twoWayMax'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
              if (car.phase == Phase.contracts) ...[
                const Divider(height: 20),
                Row(children: [
                  Expanded(
                    child: Text(car.faDay < faDays ? tr('自由契約 ${car.faDay + 1}日目 / $faDays日', 'Free agency: day ${car.faDay + 1} of $faDays') : tr('自由契約の日程は終わった', 'Free agency is over'),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball)),
                  ),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                    onPressed: car.faDay >= faDays || c.busy ? null : () => nextFaDayWithReport(context, c),
                    icon: const Icon(Icons.wb_sunny_rounded, size: 18),
                    label: Text(tr('次の日へ', 'Next day')),
                  ),
                ]),
                if (car.faDay < faDays)
                  Text(tr('オフを終えると、残りの日は自動で進む。', 'Ending the offseason auto-plays the remaining days.'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
              ],
            ]),
          ),
        ),
        if (car.phase == Phase.contracts && car.faLog.isNotEmpty) ...[
          SectionTitle(tr('このオフの移籍', 'Moves this offseason')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final n in car.faLog.take(8)) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(n, style: const TextStyle(fontSize: 13))),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 8),
        // 絞り込みと並べ替え
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final p in <Pos?>[null, ...Pos.values])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(p == null ? tr('全員', 'All') : p.short, style: const TextStyle(fontSize: 12)),
                  selected: _pos == p,
                  onSelected: (_) => setState(() => _pos = p),
                ),
              ),
            const SizedBox(width: 6),
            FilterChip(
              visualDensity: VisualDensity.compact,
              label: Text(tr('いま取れる選手だけ', 'Signable only'), style: const TextStyle(fontSize: 12)),
              selected: _onlyAvailable,
              onSelected: (v) => setState(() => _onlyAvailable = v),
            ),
            const SizedBox(width: 10),
            for (final (s, label) in [(_FaSort.ovr, tr('力の順', 'By OVR')), (_FaSort.salary, tr('安い順', 'Cheapest')), (_FaSort.age, tr('若い順', 'Youngest'))])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(label, style: const TextStyle(fontSize: 12)),
                  selected: _sort == s,
                  onSelected: (_) => setState(() => _sort = s),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        if (fa.isEmpty) Text(tr('いない', 'None'), style: const TextStyle(color: GmColors.sub)),
        // 広い画面では2列に並べる(2026-11-14、詰めた画面に)
        LayoutBuilder(builder: (context, cons) {
          final cols = cons.maxWidth >= 700 ? 2 : 1;
          final w = (cons.maxWidth - 6 * (cols - 1)) / cols;
          return Wrap(spacing: 6, runSpacing: 6, children: [for (final p in fa) SizedBox(width: w, child: _row(context, car, p))]);
        }),
      ],
    );
  }

  Widget _row(BuildContext context, Career car, Player p) {
    final ask = car.askOf(p, car.me);
    if (car.isBigFa(p)) return _bigRow(context, car, p, ask);
    final problem = car.signProblem(p);
    return PlayerRow(
      p: p,
      team: car.mine,
      salaryText: tr('求める年俸 ${money(ask.salary)}', 'Asks ${money(ask.salary)}'),
      trailing: SizedBox(
        height: 32,
        child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(56, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
          onPressed: problem != null || c.busy
              ? null
              : () => negotiate(context, c, p, freeAgent: true),
          child: Text(tr('契約', 'Sign')),
        ),
      ),
      extra: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (problem != null && car.canSign) Text(problem, style: const TextStyle(fontSize: 11, color: GmColors.sub)),
        _twoWayButton(car, p),
        _tenDayButton(car, p),
      ]),
    );
  }

  /// シーズン中、最低年俸の選手を5試合だけ取る(日割りの年俸・2回まで)。
  Widget _tenDayButton(Career car, Player p) {
    if (car.phase != Phase.season) return const SizedBox.shrink();
    final problem = car.tenDayProblem(p);
    if (problem != null && p.tenDayCount < 2) return const SizedBox.shrink();
    return TextButton(
      style: TextButton.styleFrom(minimumSize: const Size(0, 26), padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
      onPressed: problem != null || c.busy ? null : () => c.signTenDay(p.id),
      child: Text(problem ?? tr('10日契約で取る($tenDayRounds試合・${money(tenDaySalary)})', 'Sign 10-day contract (${plural(tenDayRounds, 'game')}, ${money(tenDaySalary)})'), style: const TextStyle(fontSize: 11)),
    );
  }

  /// 若手には「2ウェイで」の札を出す(登録の人数に数えない)。
  Widget _twoWayButton(Career car, Player p) {
    if (p.exp > twoWayMaxExp || !car.canSign) return const SizedBox.shrink();
    final problem = car.twoWayProblem(p);
    return TextButton(
      style: TextButton.styleFrom(minimumSize: const Size(0, 26), padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
      onPressed: problem != null || c.busy ? null : () => c.signTwoWay(p.id),
      child: Text(problem ?? tr('2ウェイで取る(${money(twoWaySalary)}・登録に数えない)', 'Sign two-way (${money(twoWaySalary)}, off the roster count)'), style: const TextStyle(fontSize: 12)),
    );
  }

  /// 大物に会いに行き、話すことを選ぶ。
  Future<void> _pitch(BuildContext context, Career car, Player p) async {
    final kind = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('${p.name}に会って、何を話すか', 'Meet ${p.name}: what do you tell him?')),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
                tr('大事にしていることに合い、本当らしく聞こえる話ほど、関心が上がる。口だけだと逆効果。'
                    '(優勝: 戦力が10位以内なら本当らしい。主役: 自分より力が上の選手が2人まで。街: 人気が50以上)',
                    'The more a pitch fits what he values and sounds believable, the more his interest rises. Empty talk backfires. '
                    '(Title: believable if you rank top 10 in strength. Star role: at most 2 players better than him. City: hype 50 or more)'),
                style: const TextStyle(fontSize: 12.5, color: GmColors.sub, height: 1.5)),
          ),
          for (var i = 0; i < Career.pitchLines.length; i++)
            SimpleDialogOption(
              key: Key('pitch-line-$i'),
              onPressed: () => Navigator.pop(ctx, i),
              child: Text(tr('「${Career.pitchLines[i]}」${i == 1 ? '(取れたら、来季は先発で使う約束になる)' : ''}', '"${Career.pitchLines[i]}"${i == 1 ? ' (if signed, you promise him a starting role next season)' : ''}')),
            ),
        ],
      ),
    );
    if (kind == null || !context.mounted) return;
    c.pitch(p.id, kind);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('${p.name}は${c.career!.pitchReaction(p)}', '${p.name}: ${c.career!.pitchReaction(p)}'))));
    }
  }

  /// 大物の行。関心・ほかの申し込み・自分の申し込みを見せる。
  Widget _bigRow(BuildContext context, Career car, Player p, Ask ask) {
    final mine = car.myBid(p.id);
    final problem = car.bidProblem(p);
    final rivals = car.rivalBids(p.id);
    return PlayerRow(
      p: p,
      team: car.mine,
      salaryText: tr('求める年俸 ${money(ask.salary)}(最長${ask.maxYears}年)', 'Asks ${money(ask.salary)} (up to ${plural(ask.maxYears, 'year')})'),
      trailing: SizedBox(
        height: 32,
        child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(56, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
          onPressed: (problem != null && mine == null) || c.busy ? null : () => negotiateBid(context, c, p),
          child: Text(mine == null ? tr('申し込む', 'Offer') : tr('変える', 'Change')),
        ),
      ),
      extra: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            tr('関心 ${interestLabel(car.interest(p, car.mine))}・重く見る ${car.faPriority(p)}・ほかの申し込み ${rivals == 0 ? 'なし' : '$rivalsチーム'}'
                '${car.leaningTo(p) >= 0 ? '・いま有力 ${car.teams[car.leaningTo(p)].def.short}' : ''}',
                'Interest ${interestLabel(car.interest(p, car.mine))}, values: ${car.faPriority(p)}, other offers: ${rivals == 0 ? 'none' : plural(rivals, 'team')}'
                '${car.leaningTo(p) >= 0 ? ', leaning: ${car.teams[car.leaningTo(p)].def.short}' : ''}'),
            style: TextStyle(fontSize: 12, color: rivals > 0 ? GmColors.gold : GmColors.sub)),
        _twoWayButton(car, p),
        if (car.pitches[p.id] case final k?)
          Text(tr('会った: 「${Career.pitchLines[k]}」と話した。${car.pitchReaction(p)}', 'Met: pitched "${Career.pitchLines[k]}". ${car.pitchReaction(p)}'),
              style: TextStyle(fontSize: 12, color: car.pitchBonus(p) >= 5 ? GmColors.good : GmColors.sub))
        else if (car.pitchProblem(p) == null)
          TextButton.icon(
            key: Key('pitch-${p.id}'),
            style: TextButton.styleFrom(minimumSize: const Size(0, 26), padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
            onPressed: c.busy ? null : () => _pitch(context, car, p),
            icon: const Icon(Icons.restaurant_rounded, size: 16),
            label: Text(tr('会いに行く(このオフあと${Career.pitchMax - car.pitches.length}人)', 'Meet him (${Career.pitchMax - car.pitches.length} left this offseason)'), style: const TextStyle(fontSize: 12)),
          ),
        if (mine != null) ...[
          Text(tr('申し込み中 ${mine.years}年 ${money(mine.salary)}・選ばれる見込み ${(car.winChanceOf(p) * 100).round()}%', 'Offered ${plural(mine.years, 'year')}, ${money(mine.salary)}, ${(car.winChanceOf(p) * 100).round()}% to be chosen'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: GmColors.good)),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 26), padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
            onPressed: c.busy ? null : () => c.withdrawBid(p.id),
            child: Text(tr('申し込みを取り下げる', 'Withdraw offer'), style: const TextStyle(fontSize: 12)),
          ),
        ] else if (problem != null && car.faDay < faDays)
          Text(problem, style: const TextStyle(fontSize: 11, color: GmColors.sub)),
      ]),
    );
  }
}
