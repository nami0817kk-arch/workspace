import 'package:flutter/material.dart';

import '../../gm/eras.dart';
import '../../gm/codex.dart';

import '../../gm/career.dart';
import '../../gm/draft.dart';
import '../../gm/league.dart';
import '../../gm/names.dart';
import '../../gm/player.dart';
import '../../l10n/lang.dart';
import '../gm_controller.dart';
import 'codex_screen.dart';
import 'legacy_screen.dart';
import 'common.dart';
import 'draft_board_view.dart';
import 'rankings_view.dart';
import 'gm_table.dart';
import 'history_screen.dart';
import 'player_card.dart';
import 'style.dart';

/// リーグのタブ。順位・各チームの考え・これまでの成績。
/// リーグの画面。上の切り替えで、順位・ランキング(2026-11-16、ユーザー「リーグ内でのランキングがない」)。
class LeagueTab extends StatefulWidget {
  const LeagueTab({super.key, required this.c});
  final GmController c;

  @override
  State<LeagueTab> createState() => _LeagueTabState();
}

class _LeagueTabState extends State<LeagueTab> {
  int _view = 0;

  @override
  Widget build(BuildContext context) {
    final car = widget.c.career!;
    final views = [tr('順位', 'Standings'), tr('ランキング', 'Rankings'), tr('ドラフト', 'Draft')];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Row(
            children: [
              for (final (i, v) in views.indexed)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    visualDensity: const VisualDensity(vertical: -3),
                    showCheckmark: false,
                    label: Text(v, style: const TextStyle(fontSize: 12)),
                    selected: _view == i,
                    onSelected: (_) => setState(() => _view = i),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: switch (_view) {
            1 => Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 8), child: RankingsView(car: car)),
            2 => Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 8), child: DraftBoardView(car: car)),
            _ => _Standings(c: widget.c),
          },
        ),
      ],
    );
  }
}

/// 東西の順位・MVP争い・オールスター・くじの見込みなど。
class _Standings extends StatelessWidget {
  const _Standings({required this.c});
  final GmController c;

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final started = car.phase == Phase.season || car.phase == Phase.playoffs || car.phase == Phase.seasonEnd;
    // 自分の地区を先に
    final confs = [car.me.east, !car.me.east];
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      children: [
        // 東西の順位を横に並べた表(2026-11-14、詰めた表に)
        LayoutBuilder(builder: (context, cons) {
          final tables = [for (final east in confs) _standingsTable(context, car, east, started)];
          if (cons.maxWidth < 640) return Column(children: [for (final t in tables) Padding(padding: const EdgeInsets.only(bottom: 8), child: t)]);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: tables[0]),
            const SizedBox(width: 8),
            Expanded(child: tables[1]),
          ]);
        }),
        const SizedBox(height: 4),
        Text(
          started ? tr('1〜6位はプレーオフ(金)、7〜10位はプレーイン(橙)。チームを押すと選手が見られる。', 'Seeds 1-6 make the playoffs (gold), 7-10 the Play-In (orange). Tap a team to see its players.') : tr('シーズン前は戦力の順。チームを押すと選手が見られる。', 'Preseason order is by team strength. Tap a team to see its players.'),
          style: const TextStyle(fontSize: 11, color: GmColors.sub),
        ),
        if (car.phase == Phase.season && car.mvpRace().isNotEmpty) ...[
          SectionTitle(tr('MVP争い', 'MVP race')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (final (i, (p, team)) in car.mvpRace().indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 22,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(color: GmColors.gold, fontWeight: FontWeight.bold),
                            ),
                          ),
                          TeamBadge(team: team, size: 20),
                          const SizedBox(width: 6),
                          Expanded(
                            child: fitText(p.name, style: TextStyle(color: team == car.mine ? GmColors.ball : null),
                            ),
                          ),
                          Text(p.stats.line, style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (car.allStarIds.isNotEmpty) ...[
          SectionTitle(tr('オールスター', 'All-Star')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final east in [true, false]) ...[
                    Text(
                      east ? tr('東', 'East') : tr('西', 'West'),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        for (final t in car.teams.where((t) => t.east == east))
                          for (final p in t.roster)
                            if (car.allStarIds.contains(p.id)) tr('${p.name}(${t.def.short})', '${p.name} (${t.def.short})'),
                      ].join(tr('、', ', ')),
                      style: const TextStyle(fontSize: 13, height: 1.5),
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (car.phase == Phase.season || car.phase == Phase.playoffs) ...[
          SectionTitle(tr('ドラフトのくじ(今の順位なら)', 'Draft lottery (at current standings)')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (final e in (lotteryOdds(car.teams).entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          TeamBadge(team: e.key, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              () {
                                final pk = car.picks.where((p) => p.season == car.season && p.round == 1 && p.from == e.key).firstOrNull;
                                final owner = pk == null || pk.owner == e.key ? '' : tr(' → ${teamDefs[pk.owner].short}が持つ', ' -> held by ${teamDefs[pk.owner].short}');
                                return '${teamDefs[e.key].short}$owner';
                              }(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: e.key == car.mine ? GmColors.ball : null),
                            ),
                          ),
                          Text(tr('1位 ${(e.value * 100).toStringAsFixed(1)}%', '#1 ${(e.value * 100).toStringAsFixed(1)}%'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(tr('プレーオフに出ない14チームのくじで、上位4つの順番が決まる。成績が悪いほど見込みが高い。', 'The 14 non-playoff teams enter a lottery for the top 4 picks. Worse records have better odds.'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                  ),
                ],
              ),
            ),
          ),
        ],
        SectionTitle(tr('指名権', 'Draft picks')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('持っている', 'Owned'),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.good),
                ),
                for (final i in car.picksOf(car.mine)..sort((a, b) => car.picks[a].season.compareTo(car.picks[b].season)))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Text(tr('・${car.picks[i].label(car.teams, car.season)}', '- ${car.picks[i].label(car.teams, car.season)}'), style: const TextStyle(fontSize: 13)),
                  ),
                if (car.picksOwedBy(car.mine).isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    tr('ほかのチームに渡した', 'Traded away'),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.bad),
                  ),
                  for (final i in car.picksOwedBy(car.mine))
                    Text(tr('・${car.picks[i].label(car.teams, car.season)} → ${teamDefs[car.picks[i].owner].short}', '- ${car.picks[i].label(car.teams, car.season)} -> ${teamDefs[car.picks[i].owner].short}'), style: const TextStyle(fontSize: 13)),
                ],
              ],
            ),
          ),
        ),
        if (car.finals != null) ...[
          SectionTitle(tr('プレーオフの山', 'Playoff bracket')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var round = 0; round <= 4; round++) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 2),
                      child: Text(
                        [tr('プレーイン', 'Play-In'), tr('1回戦', 'First Round'), tr('2回戦', 'Second Round'), tr('地区決勝', 'Conf. Finals'), tr('ファイナル', 'Finals')][round],
                        style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball),
                      ),
                    ),
                    for (final sr in car.playoffs.where((x) => x.round == round))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            TeamBadge(team: sr.over ? sr.winner : sr.high, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                sr.over
                                    ? '${teamDefs[sr.winner].short} ${sr.winner == sr.high ? sr.highWins : sr.lowWins}-${sr.winner == sr.high ? sr.lowWins : sr.highWins} ${teamDefs[sr.loser].short}'
                                    : tr('${teamDefs[sr.high].short} ${sr.highWins}-${sr.lowWins} ${teamDefs[sr.low].short}(戦っている途中)', '${teamDefs[sr.high].short} ${sr.highWins}-${sr.lowWins} ${teamDefs[sr.low].short} (in progress)'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: sr.high == car.mine || sr.low == car.mine ? FontWeight.bold : null,
                                  color: sr.high == car.mine || sr.low == car.mine ? GmColors.ball : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (car.leaders((s) => s.ppg).isNotEmpty) ...[
          SectionTitle(tr('個人成績の上位(1試合あたり)', 'League leaders (per game)')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, key) in <(String, double Function(Stats))>[
                    (tr('得点', 'Points'), (s) => s.ppg),
                    (tr('リバウンド', 'Rebounds'), (s) => s.rpg),
                    (tr('アシスト', 'Assists'), (s) => s.apg),
                    (tr('スティール', 'Steals'), (s) => s.spg),
                    (tr('ブロック', 'Blocks'), (s) => s.bpg),
                    // 成功率は、1試合に5本(3ポイントは2本)以上打った選手だけ
                    ('FG%', (s) => s.gp > 0 && s.fga / s.gp >= 5 ? s.fgPct * 100 : 0),
                    ('3P%', (s) => s.gp > 0 && s.tpa / s.gp >= 2 ? s.tpPct * 100 : 0),
                  ]) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 2),
                      child: Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball),
                      ),
                    ),
                    for (final (p, team) in car.leaders(key))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            TeamBadge(team: team, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: fitText(p.name, style: TextStyle(color: team == car.mine ? GmColors.ball : null, fontSize: 13),
                              ),
                            ),
                            Text(key(p.stats).toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (car.monthly.any((a) => a.season == car.season)) ...[
          SectionTitle(tr('月間MVP', 'Player of the Month')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final a in car.monthly.where((a) => a.season == car.season).toList().reversed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      SizedBox(
                        width: 74,
                        child: Text(tr('${a.block}区切り目・${teamDefs[a.team].east ? '東' : '西'}', 'Stretch ${a.block}, ${teamDefs[a.team].east ? 'East' : 'West'}'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                      ),
                      TeamBadge(team: a.team, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('${localName(a.name)}  ${a.line}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: a.team == car.mine ? GmColors.gold : null)),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
        ],
        if (started && car.teams.any((t) => t.roster.any((p) => p.injured > 0))) ...[
          SectionTitle(tr('けが人', 'Injuries')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (t, p) in [
                  for (final t in [car.me, ...car.teams.where((t) => t.index != car.mine)])
                    for (final p in t.roster)
                      if (p.injured > 0 && (t.index == car.mine || p.ovr >= 70)) (t, p),
                ].take(14))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(children: [
                      TeamBadge(team: t.index, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(tr('${p.name}(${p.pos.short}・OVR ${shown(p.ovr)})', '${p.name} (${p.pos.short}, OVR ${shown(p.ovr)})'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: t.index == car.mine ? GmColors.ball : null)),
                      ),
                      Text(tr('あと${p.injured}試合', 'Out ${plural(p.injured, 'game')}'), style: const TextStyle(fontSize: 12, color: GmColors.bad, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(tr('自分のチームの全員と、ほかのチームの主力(OVR 82以上)。', 'All of your players, plus other teams\' key players (OVR 82+).'), style: const TextStyle(fontSize: 11, color: GmColors.sub)),
                ),
              ]),
            ),
          ),
        ],
        SectionTitle(tr('リーグの流行', 'League trends')),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('今は「${car.era.label}」', 'Now: ${car.era.label}'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: GmColors.gold)),
              Text(car.era.text, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              for (final e in Era.values)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(children: [
                    SizedBox(width: 110, child: Text(e.label, style: const TextStyle(fontSize: 11.5))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(value: car.eraWeights[e.index], minHeight: 7, color: e == car.era ? GmColors.gold : GmColors.ball, backgroundColor: GmColors.line),
                      ),
                    ),
                  ]),
                ),
              const SizedBox(height: 6),
              Text(tr('次は「${car.nextEra.label}」が来るといううわさ。流行から外れた型の選手は、トレードでも FA でも安い。', 'Word is ${car.nextEra.label} is next. Players whose archetype is out of fashion come cheap in trades and free agency.'), style: const TextStyle(fontSize: 11.5, color: GmColors.sub)),
              if (car.eraHistory.isNotEmpty)
                Text(
                    tr(
                      'これまで: ${[for (var i = 0; i < car.eraHistory.length; i++) '${i + 1}年目 ${Era.values[car.eraHistory[i]].label.replaceAll('の時代', '')}'].join('・')}',
                      'Past: ${[for (var i = 0; i < car.eraHistory.length; i++) 'Yr ${i + 1} ${Era.values[car.eraHistory[i]].label}'].join(', ')}',
                    ),
                    style: const TextStyle(fontSize: 11.5, color: GmColors.sub)),
            ]),
          ),
        ),
        SectionTitle(tr('リーグの歴史', 'League history')),
        Card(
          child: ListTile(
            key: const Key('codex'),
            leading: const Icon(Icons.menu_book_rounded, color: GmColors.gold),
            title: Text(tr('図鑑', 'Codex'), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(tr('見つけたもの ${c.profile.codex.length} / ${codexEntries.length}(組み合わせ・相性・伸び方の型・隠れた特性・ドラフトの年)', 'Found ${c.profile.codex.length} / ${codexEntries.length} (combos, chemistry, growth types, hidden traits, draft classes)'),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CodexScreen(profile: c.profile, career: car))),
          ),
        ),
        Card(
          child: ListTile(
            key: const Key('legacy'),
            leading: const Icon(Icons.auto_stories_rounded, color: GmColors.gold),
            title: Text(tr('GMの名鑑', 'GM legacy'), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(tr('任期ごとの札・育てた名選手・名場面(任期をまたいで残る)', 'Tenure cards, stars you developed, big moments (kept across tenures)'), maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LegacyScreen(profile: c.profile, career: car))),
          ),
        ),
        if (car.legendNames.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Text(tr('このリーグの伝説の選手: ${car.legendNames.join('・')}(前の任期で育てた名選手。若手の憧れになっている)', 'League legends: ${car.legendNames.map(localName).join(', ')} (stars from your earlier tenure, idolized by young players)'),
                  style: const TextStyle(fontSize: 12.5)),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.account_balance_rounded, color: GmColors.gold),
            title: Text(tr('歴代の優勝・表彰・殿堂', 'Champions, awards, Hall of Fame'), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
              tr(
                '優勝 ${car.champs.length}回分・殿堂 ${car.hall.length}人${car.awards.isEmpty ? '' : '・最新のMVP ${car.awards.lastWhere((a) => a.kind == AwardKind.mvp, orElse: () => car.awards.last).name}'}',
                'Titles ${car.champs.length}, Hall of Fame ${car.hall.length}${car.awards.isEmpty ? '' : ', latest MVP ${localName(car.awards.lastWhere((a) => a.kind == AwardKind.mvp, orElse: () => car.awards.last).name)}'}',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => HistoryScreen(c: c))),
          ),
        ),
        if (car.log.isNotEmpty) ...[
          SectionTitle(tr('リーグのニュース', 'League news')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final n in car.log.take(20))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(n, style: const TextStyle(fontSize: 13, height: 1.4)),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (car.history.isNotEmpty) ...[
          SectionTitle(tr('これまでの成績', 'Season history')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (final h in car.history.reversed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 52,
                            child: Text(tr('${h.season}年目', 'Yr ${h.season}'), style: const TextStyle(color: GmColors.sub)),
                          ),
                          SizedBox(width: 78, child: Text(tr('${h.wins}勝${h.losses}敗', '${h.wins}-${h.losses}'))),
                          SizedBox(
                            width: 36,
                            child: Text(tr('${h.rank}位', '#${h.rank}'), style: const TextStyle(color: GmColors.sub)),
                          ),
                          Expanded(
                            child: Text(
                              h.resultLabel,
                              style: TextStyle(color: h.champion ? GmColors.gold : null, fontWeight: h.champion ? FontWeight.bold : null),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 地区の順位の表。
  Widget _standingsTable(BuildContext context, Career car, bool east, bool started) {
    final list = started ? standings(car.teams, east: east) : ([...car.teams.where((t) => t.east == east)]..sort((a, b) => b.strength.compareTo(a.strength)));
    final leader = list.first;
    final byStr = [...car.teams]..sort((a, b) => b.strength.compareTo(a.strength));
    return GmTable(
      title: tr('${east ? '東' : '西'}地区 ${started ? '順位' : '戦力の順(シーズン前)'}', '${east ? 'East' : 'West'} ${started ? 'standings' : 'by strength (preseason)'}'),
      cols: [
        GmCol('#', width: 28),
        GmCol(tr('チーム', 'Team'), flex: 5, align: TextAlign.left),
        GmCol(tr('勝', 'W'), width: 28),
        GmCol(tr('敗', 'L'), width: 28),
        GmCol(tr('勝率', 'PCT'), width: 40),
        GmCol(tr('差', 'GB'), width: 32),
        GmCol(tr('連', 'Str'), width: 34),
        GmCol(tr('戦力', 'Pwr'), width: 34),
      ],
      rows: [
        for (final (i, t) in list.indexed)
          GmRow(
            [
              numCell('${i + 1}',
                  bold: true,
                  color: !started
                      ? GmColors.sub
                      : i < directSeeds
                          ? GmColors.gold
                          : i < playInSeeds
                              ? GmColors.ball
                              : GmColors.sub),
              Row(children: [
                TeamBadge(team: t.index, size: 18),
                const SizedBox(width: 5),
                Flexible(
                  flex: 3,
                  child: fitText(t.def.short, style: TextStyle(fontWeight: FontWeight.bold, color: t.index == car.mine ? GmColors.ball : null)),
                ),
                if (t.index != car.mine) ...[
                  const SizedBox(width: 4),
                  Flexible(flex: 2, child: Text(t.mode.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, color: GmColors.sub))),
                ],
              ]),
              numCell('${t.wins}'),
              numCell('${t.losses}'),
              numCell(t.wins + t.losses == 0 ? '-' : t.winPct.toStringAsFixed(3).replaceFirst('0.', '.')),
              numCell(() {
                final gb = gamesBehind(leader, t);
                return !started || gb == 0 ? '-' : gb.toStringAsFixed(gb == gb.roundToDouble() ? 0 : 1);
              }()),
              numCell(t.streak == 0 ? '-' : t.streak > 0 ? tr('${t.streak}勝', 'W${t.streak}') : tr('${-t.streak}敗', 'L${-t.streak}'),
                  color: t.streak >= 3
                      ? GmColors.good
                      : t.streak <= -3
                          ? GmColors.bad
                          : GmColors.sub),
              numCell('${byStr.indexOf(t) + 1}', color: GmColors.sub),
            ],
            highlight: t.index == car.mine,
            divider: started && (i == directSeeds || i == playInSeeds),
            onTap: () => _showTeam(context, car, t),
          ),
      ],
    );
  }

  Future<void> _showTeam(BuildContext context, Career car, Team t) => showGmSheet<void>(
    context,
    builder: (ctx) => ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Row(
          children: [
            TeamBadge(team: t.index, size: 56),
            const SizedBox(width: 10),
            Expanded(
              child: Text(t.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (t.index != car.mine) Text('${t.mode.label}: ${t.mode.wants}', style: const TextStyle(color: GmColors.sub)),
        const SizedBox(height: 8),
        PayrollBar(payroll: t.payroll),
        const SizedBox(height: 10),
        for (final p in lineup(t.roster))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: PlayerRow(p: p, team: t.index, onTap: () => showPlayerCard(context, car, p, t.index)),
          ),
      ],
    ),
  );
}
