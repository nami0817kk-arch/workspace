import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'match_screen.dart';
import 'ui.dart';

String _usd(int v) => '\$${'$v'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}';
String _rank(int r) => tr('$r位', 'No. $r');
String get _dot => tr('・', ' · ');

String _month(int m) => english
    ? const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1]
    : '$m月';

const _note = TextStyle(fontSize: 14, color: subColor, height: 1.45);

/// 1年を進める画面。始め・予定・大会・年の終わりを [Season] の状態で切り替える。
class SeasonScreen extends StatefulWidget {
  const SeasonScreen({super.key, this.saved, required this.save});
  final Season? saved;
  final void Function(Season?) save;

  @override
  State<SeasonScreen> createState() => _SeasonScreenState();
}

class _SeasonScreenState extends State<SeasonScreen> {
  late Season? _s = widget.saved;
  Player _start = heroes.first;
  Practice? _practice;

  /// 選んだ大会。[_job] なら出ずに仕事をする。
  Event? _event;
  bool _job = false;

  void _do(VoidCallback change) {
    setState(change);
    widget.save(_s);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final (key, children) = s == null
        ? ('start', _startView())
        : s.finished
            ? ('end', _endView(s))
            : s.run != null
                ? ('run${s.slot}', _runView(s))
                : ('plan${s.slot}', _planView(s));
    // 画面が変わったら一番上から見せる
    return page(ListView(key: ValueKey(key), padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: children));
  }

  List<Widget> _startView() => [
        Text(tr('テニス人生', 'Tennis Life Story'), style: bold(30)),
        Text(tr('18歳、プロ1年目。1年を9回に分けて、練習と大会を選びます。世界${Season.startRank}位から、どこまで上がれるか。',
            'Age 18, your first year as a pro. Nine stops, each with one practice and one event. You start at No. ${Season.startRank}. How high can you climb?')),
        const SizedBox(height: 20),
        Text(tr('あなたの型', 'Your style'), style: bold(18)),
        Text(tr('練習と打ち方で、途中で変わることもあります。', 'It can change with how you train and play.'), style: _note),
        const SizedBox(height: 8),
        for (final h in heroes)
          Tile(title: '${h.style.label}', note: '${h.style.note}', selected: h == _start, onTap: () => setState(() => _start = h)),
        const SizedBox(height: 12),
        NextButton(tr('1年を始める', 'Start the year'), () => _do(() => _s = Season(_start))),
      ];

  Widget _header(Season s) => Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(color: inkColor, borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _pair(
              tr('18歳 ${_month(s.month)}（${s.slot + 1}/${calendar.length}）', 'Age 18, ${_month(s.month)} (${s.slot + 1}/${calendar.length})'),
              tr('世界 ${_rank(s.rank)}', 'World ${_rank(s.rank)}')),
          _pair('${tr('型：', 'Style: ')}${s.style.label}', '${tr('残高', 'Balance')} ${_usd(s.money)}'),
          const SizedBox(height: 6),
          Row(children: [
            Text('${tr('疲労', 'Fatigue')} ${s.fatigue.round()}', style: bold(14, Colors.white)),
            const SizedBox(width: 10),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                    value: s.fatigue / 100, minHeight: 7, backgroundColor: const Color(0xff3c4c5c), color: const Color(0xffe58a62)),
              ),
            ),
          ]),
        ]),
      );

  Widget _pair(String a, String b) => Row(children: [
        Expanded(child: Text(a, style: bold(15, Colors.white))),
        Text(b, style: bold(15, Colors.white)),
      ]);

  List<Widget> _news(Season s) => [
        if (s.gains.isNotEmpty)
          Text('${tr('練習の成果：', 'Practice: ')}${s.gains.map((g) => '${g.ability.label} +${g.amount}').join(tr('、', ', '))}',
              style: bold(15, blueColor)),
        if (s.changedTo case final t?)
          Text(
              tr('型が「${t.label}」に変わった。決め技は「${Shot.specialOf(t).label}」。',
                  'Your style is now ${t.label}. Signature shot: ${Shot.specialOf(t).label}.'),
              style: bold(15, redColor)),
      ];

  List<Widget> _planView(Season s) {
    if (s.injured) {
      return [
        _header(s),
        const SizedBox(height: 16),
        Text(tr('けがをした', 'Injured'), style: bold(22, redColor)),
        Text(tr('疲れをためたまま戦い、足を痛めた。この月は大会に出られない。', 'You pushed a tired body too far and hurt your leg. No event this month.')),
        const SizedBox(height: 14),
        NextButton(tr('休んで治す', 'Rest and recover'), () => _do(() => s.plan(Practice.rest, null))),
      ];
    }
    final ready = _practice != null && (_job || _event != null);
    return [
      _header(s),
      const SizedBox(height: 10),
      ..._news(s),
      const SizedBox(height: 6),
      Text(tr('練習を選ぶ', 'Pick a practice'), style: bold(18)),
      if (s.tooTired)
        Text(tr('疲れすぎて、練習が身につきにくい。けがもしやすい。', 'Too tired to learn much, and at risk of injury.'), style: bold(14, redColor))
      else
        Text(tr('疲労${Season.freshLine}までは試合に響かない', 'Fatigue up to ${Season.freshLine} does not affect matches'), style: _note),
      const SizedBox(height: 6),
      for (var i = 0; i < Practice.values.length; i += 2)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _practiceTile(s, Practice.values[i])),
            const SizedBox(width: 8),
            Expanded(child: i + 1 < Practice.values.length ? _practiceTile(s, Practice.values[i + 1]) : const SizedBox()),
          ]),
        ),
      const SizedBox(height: 8),
      Text(tr('大会を選ぶ', 'Pick an event'), style: bold(18)),
      Text(tr('どれを選んでも生活費 ${_usd(Season.living)} がかかる', 'Living costs of ${_usd(Season.living)} apply either way'), style: _note),
      const SizedBox(height: 6),
      for (final e in s.events) _eventTile(s, e),
      Tile(
        title: tr('大会に出ず、練習相手の仕事', 'Skip events, work as a hitting partner'),
        note: '+${_usd(Season.jobPay)}$_dot${tr('疲れない', 'No fatigue')}',
        selected: _job,
        onTap: () => setState(() {
          _job = true;
          _event = null;
        }),
      ),
      const SizedBox(height: 8),
      NextButton(
        ready ? tr('この予定で進む', 'Go with this plan') : tr('練習と大会を1つずつ選ぶ', 'Pick one practice and one event'),
        ready
            ? () => _do(() {
                  s.plan(_practice!, _event);
                  _practice = null;
                  _event = null;
                  _job = false;
                })
            : null,
      ),
    ];
  }

  Widget _practiceTile(Season s, Practice p) => Tile(
        title: '${p.label}',
        note: [
          for (final (i, a) in p.abilities.indexed) '${a.label} ${s.abilities[a.index]} +${s.gainOf(a, second: i > 0)}',
          '${tr('疲労', 'Fatigue')} ${p.fatigue > 0 ? '+' : '-'}${p.fatigue.abs()}',
        ].join('\n'),
        selected: p == _practice,
        onTap: () => setState(() => _practice = p),
      );

  Widget _eventTile(Season s, Event e) {
    final enter = s.canEnter(e), pay = s.canPay(e), fit = s.style.on(e.surface);
    final points = e.tier.points.last;
    return Tile(
      title: '${e.title}',
      note: [
        [
          '${e.surface.label}',
          if (fit != 0) fit > 0 ? tr('得意', 'suits you') : tr('苦手', 'a poor fit'),
          e.far ? tr('遠い', 'far') : tr('近い', 'near'),
        ].join(_dot),
        '${tr('遠征費', 'Travel')} ${_usd(e.cost)}$_dot${tr('優勝で$points点', '$points pts to win')}',
        if (!enter)
          tr('${_rank(e.tier.qualifyingRank)}以内なら予選に出られる', 'Qualifying opens at ${_rank(e.tier.qualifyingRank)}')
        else if (!s.inMain(e))
          tr('予選から（${_rank(e.tier.mainRank)}以内なら本戦から）', 'Via qualifying (direct entry at ${_rank(e.tier.mainRank)})'),
        if (enter && !pay) tr('お金が足りない', 'Not enough money'),
      ].join('\n'),
      selected: e == _event,
      onTap: enter && pay
          ? () => setState(() {
                _event = e;
                _job = false;
              })
          : null,
    );
  }

  List<Widget> _runView(Season s) {
    final r = s.run!;
    return [
      _header(s),
      const SizedBox(height: 10),
      ..._news(s),
      const SizedBox(height: 6),
      Text('${r.event.title}', style: bold(24)),
      Text('${r.event.surface.label}', style: _note),
      const SizedBox(height: 8),
      for (final p in r.played) _playedRow(p),
      const SizedBox(height: 12),
      if (r.over) ..._runResult(s) else ..._nextMatch(s),
    ];
  }

  Widget _playedRow(Played p) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Icon(p.won ? Icons.check_circle : Icons.cancel,
              color: p.won ? blueColor : redColor, semanticLabel: p.won ? tr('勝ち', 'Won') : tr('負け', 'Lost')),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p.round}$_dot${p.foe}', style: bold(15)),
              if (p.auto) Text(tr('結果だけ', 'Result only'), style: _note.copyWith(fontSize: 13)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(p.score, style: bold(15)),
        ]),
      );

  List<Widget> _nextMatch(Season s) {
    final r = s.run!, foe = r.opponent;
    final gap = foe.player.overall - s.hero.overall;
    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: lineColor), borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${tr('次は', 'Next: ')}${r.roundName(r.round)}', style: bold(15, redColor)),
          Text('${foe.player.name}', style: bold(22)),
          Text(
              '${gap > 4 ? tr('格上', 'Stronger') : gap <= -4 ? tr('格下', 'Weaker') : tr('互角', 'Even')}$_dot'
              '${tr('${foe.player.style.label}の型', '${foe.player.style.label} style')}',
              style: bold(15)),
          Text('${foe.intro}'),
        ]),
      ),
      const SizedBox(height: 14),
      NextButton(tr('試合をする', 'Play the match'), () => _openMatch(s)),
      TextButton(onPressed: () => _do(s.skip), child: Text(tr('この試合は結果だけ見る', 'Just show the result'))),
    ];
  }

  void _openMatch(Season s) {
    final m = s.newMatch();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(m, onFinished: () => _do(() => s.play(m)))));
  }

  List<Widget> _runResult(Season s) {
    final r = s.run!;
    return [
      Text(r.champion ? tr('優勝！', 'Champion!') : tr('${r.roundName(r.round)}で敗退', 'Out: ${r.roundName(r.round)}'),
          style: bold(26, r.champion ? blueColor : redColor)),
      const SizedBox(height: 6),
      _line(tr('順位の点', 'Ranking points'), '+${r.points}'),
      _line(tr('賞金', 'Prize money'), '+${_usd(r.prize)}'),
      _line(tr('世界の順位', 'World ranking'), tr('${_rank(s.rankBefore)} → ${_rank(s.rank)}', '${s.rankBefore} → ${s.rank}')),
      if (s.rank > s.rankBefore)
        Text(tr('去年のこの月の点が消え、順位が下がった。', 'Last year\'s points for this month dropped off.'), style: _note),
      if (s.injured)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(tr('疲れがたまり、足を痛めた。次の月は休むことになる。', 'Worn down, you hurt your leg. Next month is for recovery.'),
              style: bold(15, redColor)),
        ),
      const SizedBox(height: 16),
      NextButton(s.slot + 1 < calendar.length ? tr('次の月へ', 'Next month') : tr('1年の終わりへ', 'End of the year'), () => _do(s.leave)),
    ];
  }

  Widget _line(String a, String b) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
        child: Row(children: [Expanded(child: Text(a)), Text(b, style: bold(17))]),
      );

  List<Widget> _endView(Season s) {
    final word = s.rank <= Tier.tour.mainRank
        ? tr('ツアーの本戦に、予選なしで出られる所まで来た。', 'You have earned direct entry to tour events.')
        : s.rank <= Tier.slam.qualifyingRank
            ? tr('4大大会の予選に手が届いた。来年が楽しみだ。', 'Grand slam qualifying is within reach. Next year looks bright.')
            : s.rank < Season.startRank
                ? tr('少しずつ、世界が近づいている。', 'Step by step, the world is getting closer.')
                : tr('プロの壁は厚かった。それでも、まだ18歳だ。', 'The pro tour hit back hard. But you are only 18.');
    return [
      Text(tr('18歳の1年が終わった', 'Your year at 18 is over'), style: bold(26)),
      const SizedBox(height: 4),
      Text(word),
      const SizedBox(height: 14),
      Text(tr('世界 ${_rank(Season.startRank)} → ${_rank(s.rank)}', 'World No. ${Season.startRank} → ${s.rank}'),
          style: bold(24, s.rank < Season.startRank ? blueColor : redColor)),
      const SizedBox(height: 6),
      _line(tr('勝敗', 'Record'), tr('${s.wins}勝 ${s.losses}敗', '${s.wins}-${s.losses}')),
      _line(tr('優勝', 'Titles'), tr('${s.titles}回', '${s.titles}')),
      _line(tr('稼いだお金', 'Earned'), _usd(s.earned)),
      _line(tr('使ったお金', 'Spent'), _usd(s.spent)),
      _line(tr('残高', 'Balance'), _usd(s.money)),
      _line(tr('型', 'Style'), '${s.style.label}'),
      const SizedBox(height: 18),
      Text(tr('能力', 'Abilities'), style: bold(18)),
      for (final a in Ability.values) _line('${a.label}', '${s.abilities[a.index]}'),
      const SizedBox(height: 18),
      NextButton(tr('もう一度、1年目から', 'Play the year again'), () => _do(() => _s = null)),
    ];
  }
}
