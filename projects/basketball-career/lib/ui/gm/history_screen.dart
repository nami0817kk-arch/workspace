import 'package:flutter/material.dart';

import '../../gm/trade_ledger.dart';
import '../../gm/career.dart';
import '../../gm/league.dart';
import '../../gm/names.dart';
import '../../gm/player.dart';
import '../../gm/records.dart';
import '../../l10n/lang.dart';
import '../gm_controller.dart';
import '../layout.dart';
import 'common.dart';
import 'gm_table.dart';
import 'player_card.dart';
import 'style.dart';

/// リーグの歴史。歴代の優勝・年ごとの表彰・殿堂・現役の通算成績の上位。
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.c});
  final GmController c;

  Widget _tradeRow(BuildContext context, Career car, int i) {
    final t = car.myTrades[i];
    final v = tradeVerdict(car, t);
    final grade = switch (v) { null => tr('まだ', 'Pending'), 1 => tr('勝ち', 'Win'), 0 => tr('五分', 'Even'), _ => tr('負け', 'Loss') };
    final color = switch (v) { null => GmColors.sub, 1 => GmColors.good, 0 => GmColors.gold, _ => GmColors.bad };
    // 名前は描くたびに読み直す(付けたらすぐ出るように)
    return StatefulBuilder(builder: (context, setRow) => _tradeRowBody(context, car, i, t, grade, color, car.tradeNames[i], setRow));
  }

  Widget _tradeRowBody(BuildContext context, Career car, int i, MyTrade t, String grade, Color color, String? name, StateSetter setRow) {
    String side(List<(int, String, int)> ps, int picks) => [
          for (final x in ps) tr('${localName(x.$2)}(${shown(x.$3)}→${car.ovrNow(x.$1) == null ? '引退' : shown(car.ovrNow(x.$1)!)})', '${localName(x.$2)} (${shown(x.$3)} -> ${car.ovrNow(x.$1) == null ? 'retired' : shown(car.ovrNow(x.$1)!)})'),
          if (picks > 0) tr('指名権$picks', plural(picks, 'pick')),
        ].join(tr('・', ', '));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: pick(44, 56),
          child: Text(grade, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (name != null) Text(tr('「$name」', '"$name"'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: GmColors.gold)),
            Text(_tradeTitle(car, t), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
            Text(tr('出: ${side(t.give, t.givePicks)}', 'Sent: ${side(t.give, t.givePicks)}'), style: const TextStyle(fontSize: 12.5)),
            Text(tr('入: ${side(t.get, t.getPicks)}', 'Got: ${side(t.get, t.getPicks)}'), style: const TextStyle(fontSize: 12.5)),
          ]),
        ),
        IconButton(
          tooltip: tr('名前を付ける', 'Name it'),
          icon: const Icon(Icons.edit_rounded, size: 18, color: GmColors.sub),
          onPressed: () async {
            final ctl = TextEditingController(text: name ?? '');
            final got = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(tr('このトレードに名前を付ける', 'Name this trade')),
                content: TextField(controller: ctl, maxLength: 20, autofocus: true),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('やめる', 'Cancel'))),
                  FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: Text(tr('付ける', 'Save'))),
                ],
              ),
            );
            if (got != null) {
              car.nameTrade(i, got);
              // 保存して、この行を描き直す
              c.touch();
              setRow(() {});
            }
          },
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final seasons = {for (final a in car.awards) a.season}.toList()..sort((a, b) => b.compareTo(a));
    return Scaffold(
      appBar: AppBar(title: Text(tr('リーグの歴史', 'League history'))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: contentMaxWidth(context, phone: 620)),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                // GM の経歴(受け持ったチームごと)
                SectionTitle(tr('GMの経歴', 'GM career')),
                _card([
                  for (final r in car.gmCareer())
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        TeamBadge(team: r.team, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            car.teams[r.team].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.bold, color: r.team == car.mine ? GmColors.ball : null),
                          ),
                        ),
                        Text(
                          tr(
                            '${r.from}〜${r.to}年目・${r.wins}勝${r.losses}敗・PO${r.playoffs}回${r.titles > 0 ? '・優勝${r.titles}回' : ''}',
                            'Yr ${r.from}-${r.to}, ${r.wins}-${r.losses}, ${plural(r.playoffs, 'playoff trip')}${r.titles > 0 ? ', ${plural(r.titles, 'title')}' : ''}',
                          ),
                          style: TextStyle(fontSize: 12, color: r.titles > 0 ? GmColors.gold : GmColors.sub),
                        ),
                      ]),
                    ),
                  Text(tr('GM の格 Lv${car.gmLevel}(通算${car.gmPoints}点)', 'GM Level ${car.gmLevel} (${plural(car.gmPoints, 'point')} total)'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                ]),
                if (car.myTrades.isNotEmpty) ...[
                  SectionTitle(tr('トレードの記録帳', 'Trade log')),
                  _card([
                    () {
                      final (w, d, l) = car.tradeRecord;
                      final (best, worst) = car.tradeBestWorst;
                      String nm(int? i) => i == null ? '-' : car.tradeNames[i] ?? _tradeTitle(car, car.myTrades[i]);
                      return Text(tr('通算 $w勝$d分$l敗・いちばんの勝ち ${nm(best)}・いちばんの負け ${nm(worst)}', 'Record $w-$d-$l, best: ${nm(best)}, worst: ${nm(worst)}'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold));
                    }(),
                    Text(tr('出した選手ともらった選手の、今の値打ちで比べる(指名権は1本12)。1年たつまでは「まだ」。判定は年とともに変わる。', 'Compares what each side is worth today (a pick counts as 12). Shows Pending for the first year. Verdicts change over time.'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                    const SizedBox(height: 4),
                    for (var i = car.myTrades.length - 1; i >= 0; i--) _tradeRow(context, car, i),
                  ]),
                ],
                if (car.prehistory.isNotEmpty) ...[
                  SectionTitle(tr('始める前の10年(このリーグの歴史)', 'The 10 years before you (league history)')),
                  _card([
                    for (final (i, (ch, lo)) in car.prehistory.indexed)
                      Text(tr('${i - car.prehistory.length + 1}年目  優勝 ${car.teams[ch].def.short}(ファイナルの相手 ${car.teams[lo].def.short})', 'Year ${i - car.prehistory.length + 1}: ${car.teams[ch].def.short} champions (beat ${car.teams[lo].def.short})'),
                          style: const TextStyle(fontSize: 12.5, height: 1.5)),
                    if (car.legendNames.isNotEmpty)
                      Text(tr('伝説の選手: ${car.legendNames.join('・')}', 'Legends: ${car.legendNames.map(localName).join(', ')}'), style: const TextStyle(fontSize: 12.5, height: 1.5, color: GmColors.gold)),
                  ]),
                ],
                SectionTitle(tr('歴代の優勝', 'Past champions')),
                _card([
                  if (car.champs.isEmpty) Text(tr('まだ優勝したチームはない。', 'No champions yet.'), style: const TextStyle(color: GmColors.sub)),
                  for (final r in car.champs.reversed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        SizedBox(width: 50, child: Text(tr('${r[0]}年目', 'Yr ${r[0]}'), style: const TextStyle(color: GmColors.sub))),
                        TeamBadge(team: r[1], size: 26),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(teamDefs[r[1]].short,
                                style: TextStyle(fontWeight: FontWeight.bold, color: r[1] == car.mine ? GmColors.gold : null)),
                            Text(
                                tr('相手 ${teamDefs[r[2]].short}${_finalsMvp(car, r[0]) == null ? '' : '・ファイナルMVP ${_finalsMvp(car, r[0])}'}', 'vs ${teamDefs[r[2]].short}${_finalsMvp(car, r[0]) == null ? '' : ', Finals MVP ${_finalsMvp(car, r[0])}'}'),
                                maxLines: 2,
                                style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                          ]),
                        ),
                        if (r[1] == car.mine) const Icon(Icons.emoji_events_rounded, color: GmColors.gold, size: 20),
                      ]),
                    ),
                ]),
                SectionTitle(tr('殿堂', 'Hall of Fame')),
                _card([
                  if (car.hall.isEmpty)
                    Text(tr('まだ殿堂に入った選手はいない。表彰やオールスターを重ねた選手が、引退すると入る。', 'No Hall of Famers yet. Players with many awards and All-Star nods get in after retiring.'), style: const TextStyle(color: GmColors.sub, height: 1.4)),
                  for (final h in car.hall.reversed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2, right: 8),
                          child: Icon(Icons.account_balance_rounded, color: GmColors.gold, size: 20),
                        ),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${localName(h.name)}(${h.pos.short})', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(tr('${h.season}年目に殿堂入り・${h.seasons}シーズン${h.team < 0 ? '' : '・最後は${teamDefs[h.team].short}'}', 'Inducted Yr ${h.season}, ${plural(h.seasons, 'season')}${h.team < 0 ? '' : ', last with ${teamDefs[h.team].short}'}'),
                                style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                            Text(tr('通算 ${h.line}', 'Career ${h.line}'), style: const TextStyle(fontSize: 13)),
                            if (h.honors.isNotEmpty) Text(h.honors, style: const TextStyle(fontSize: 12, color: GmColors.gold)),
                          ]),
                        ),
                      ]),
                    ),
                ]),
                SectionTitle(tr('カップ戦(41試合のあと、地区の上位4チームずつ)', 'Cup (top 4 per conference after game 41)')),
                _card([
                  if (car.cupHistory.isEmpty) Text(tr('41試合を終えると行われる。優勝は賞金と人気。', 'Played after game 41. The winner earns prize money and hype.'), style: const TextStyle(color: GmColors.sub)),
                  for (final r in car.cupHistory.reversed.take(8))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        SizedBox(width: 56, child: Text(tr('${r[0]}年目', 'Yr ${r[0]}'), style: const TextStyle(color: GmColors.sub, fontSize: 13))),
                        TeamBadge(team: r[1], size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(tr('${teamDefs[r[1]].short}(準優勝 ${teamDefs[r[2]].short})', '${teamDefs[r[1]].short} (runner-up ${teamDefs[r[2]].short})'),
                              style: TextStyle(fontSize: 13, color: r[1] == car.mine ? GmColors.ball : null)),
                        ),
                      ]),
                    ),
                ]),
                SectionTitle(tr('永久欠番', 'Retired jerseys')),
                _card([
                  if (car.retiredNumbers.isEmpty) Text(tr('自分のチームで4シーズン以上プレーした選手が殿堂に入ると、背番号が永久欠番になる。', 'A player with 4+ seasons on your team gets his number retired when inducted into the Hall of Fame.'), style: const TextStyle(color: GmColors.sub, fontSize: 12)),
                  for (var i = 0; i < car.retiredNumbers.length && i < car.retiredNames.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        SizedBox(width: 44, child: Text('#${car.retiredNumbers[i][0]}', style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.gold))),
                        Expanded(child: Text(tr('${car.retiredNames[i]}(${car.retiredNumbers[i][2]}シーズン・${car.retiredNumbers[i][1]}年目に引退)', '${localName(car.retiredNames[i])} (${plural(car.retiredNumbers[i][2], 'season')}, retired Yr ${car.retiredNumbers[i][1]})'), style: const TextStyle(fontSize: 13))),
                      ]),
                    ),
                ]),
                SectionTitle(tr('宿敵', 'Rival')),
                _card([
                  if (car.rival == null)
                    Text(tr('対戦を重ね、プレーオフで当たると決まる。', 'Set after repeated matchups, especially in the playoffs.'), style: const TextStyle(color: GmColors.sub))
                  else
                    Row(children: [
                      TeamBadge(team: car.rival!, size: 28),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(car.teams[car.rival!].name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(car.rivalLine(car.rival!), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                        ]),
                      ),
                    ]),
                ]),
                SectionTitle(tr('記録帳', 'Records')),
                _card([
                  if (car.records.isEmpty) Text(tr('試合を重ねると出る。破ると知らせる。', 'Shows up as games are played. You are told when one is broken.'), style: const TextStyle(color: GmColors.sub)),
                  for (final e in recordLabels.entries)
                    if (car.records[e.key] != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(children: [
                          Expanded(child: Text(e.value, style: const TextStyle(fontSize: 13))),
                          Text(tr('${recordText(e.key, car.records[e.key]!.value)}  ${car.records[e.key]!.name}(${car.records[e.key]!.season}年目)', '${recordText(e.key, car.records[e.key]!.value)}  ${localName(car.records[e.key]!.name)} (Yr ${car.records[e.key]!.season})'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ]),
                      ),
                ]),
                SectionTitle(tr('通算成績の上位(現役)', 'Career leaders (active)')),
                _card([
                  for (final (label, key) in <(String, int Function(Stats))>[(tr('得点', 'Points'), (s) => s.pts), (tr('リバウンド', 'Rebounds'), (s) => s.reb), (tr('アシスト', 'Assists'), (s) => s.ast)]) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 2),
                      child: Text(label, style: const TextStyle(color: GmColors.ball, fontWeight: FontWeight.bold)),
                    ),
                    for (final (p, team) in car.careerLeaders(key, count: 3))
                      InkWell(
                        onTap: () => showPlayerCard(context, car, p, team),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(children: [
                            TeamBadge(team: team, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(tr('${p.name}(${p.career.length}シーズン)', '${p.name} (${plural(p.career.length, 'season')})'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, color: team == car.mine ? GmColors.ball : null)),
                            ),
                            Text('${key(p.careerTotals)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ]),
                        ),
                      ),
                  ],
                  if (car.careerLeaders((s) => s.pts).isEmpty) Text(tr('1シーズン終えると出る。', 'Shown after one season.'), style: const TextStyle(color: GmColors.sub)),
                ]),
                for (final s in seasons) ...[
                  SectionTitle(tr('$s年目の表彰', 'Year $s awards')),
                  _card([
                    for (final a in car.awardsOf(s).where((a) => !a.kind.allLeague))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(children: [
                          SizedBox(width: 108, child: Text(a.kind.label, style: const TextStyle(fontSize: 12, color: GmColors.sub))),
                          TeamBadge(team: a.team, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: fitText(localName(a.name), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: a.team == car.mine ? GmColors.gold : null)),
                          ),
                        ]),
                      ),
                    for (final k in AwardKind.values.where((k) => k.allLeague))
                      if (car.awardsOf(s).any((a) => a.kind == k))
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(k.label, style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                            Text(
                              car.awardsOf(s).where((a) => a.kind == k).map((a) => '${localName(a.name)}${tr('(', ' (')}${teamDefs[a.team].short})').join(tr('・', ', ')),
                              style: const TextStyle(fontSize: 12, height: 1.4),
                            ),
                          ]),
                        ),
                  ]),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _tradeTitle(Career car, MyTrade t) =>
      tr('${t.season}年目・${car.teams[t.partner].def.short}と', 'Yr ${t.season} vs ${car.teams[t.partner].def.short}');

  String? _finalsMvp(Career car, int season) =>
      car.awardsOf(season).where((a) => a.kind == AwardKind.finalsMvp).map((a) => localName(a.name)).firstOrNull;

  Widget _card(List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );
}
