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

  // 始める前に決めること
  int _step = 0;
  Player _start = heroes.first;
  Coach _coach = Coach.mira;
  Goal _goal = Goal.top300;

  Practice? _practice;
  Effort _effort = Effort.normal;

  /// 選んだ大会。[_job] なら出ずに仕事をする。
  Event? _event;
  bool _job = false, _withCoach = false, _withTrainer = false;

  void _do(VoidCallback change) {
    setState(change);
    widget.save(_s);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final (key, children) = s == null
        ? ('start$_step', _startView())
        : s.cards.isNotEmpty
            ? ('card${s.timeline.length}${s.cards.length}', _cardView(s))
            : s.finished
                ? ('end', _endView(s))
                : s.run != null
                    ? ('run${s.slot}', _runView(s))
                    : s.story != null
                        ? ('story${s.slot}', _storyView(s))
                        : s.out > 0
                            ? ('out${s.slot}', _outView(s))
                            : s.needsCare
                                ? ('care${s.slot}', _careView(s))
                                : ('plan${s.slot}', _planView(s));
    // 画面が変わったら一番上から見せる
    return page(ListView(key: ValueKey(key), padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: children));
  }

  // ---- 始める前 ----

  List<Widget> _startView() => switch (_step) {
        0 => [
            Text(tr('テニス人生', 'Tennis Life Story'), style: bold(30)),
            Text(tr('18歳、プロ1年目。世界${Season.startRank}位から始まる。勝ったり負けたりしながら、少しずつ上を目指す1年です。',
                'Age 18, your first year as a pro, ranked No. ${Season.startRank}. You will win some, lose some, and climb step by step.')),
            const SizedBox(height: 18),
            Text(tr('あなたの型', 'Your style'), style: bold(18)),
            Text(tr('持って生まれた才能の出やすさも変わります。型は、練習と打ち方で途中から変わることもあります。',
                'It also shapes which talents you were born with. Your style can change with how you train and play.'), style: _note),
            const SizedBox(height: 8),
            for (final h in heroes)
              Tile(title: '${h.style.label}', note: '${h.style.note}', selected: h == _start, onTap: () => setState(() => _start = h)),
            const SizedBox(height: 12),
            NextButton(tr('コーチを選ぶ', 'Choose a coach'), () => setState(() => _step = 1)),
          ],
        1 => [
            Text(tr('誰と戦うか', 'Who is in your corner?'), style: bold(26)),
            Text(tr('コーチは1年契約。給料は大会のたびにかかります。残高は ${_usd(6000)} です。',
                'Coaches sign for a year and are paid at every stop. You have ${_usd(6000)}.')),
            const SizedBox(height: 12),
            for (final c in Coach.values.reversed)
              Tile(
                title: '${c.label}',
                note: '${c.note}\n${c.salary == 0 ? tr('給料なし', 'No salary') : tr('1回 ${_usd(c.salary)}', '${_usd(c.salary)} per stop')}',
                selected: c == _coach,
                onTap: () => setState(() => _coach = c),
              ),
            const SizedBox(height: 12),
            NextButton(tr('目標を決める', 'Set a goal'), () => setState(() => _step = 2)),
            _back(0),
          ],
        _ => [
            Text(tr('今年の目標', 'Your goal this year'), style: bold(26)),
            Text(tr('1つだけ選びます。難しいほど、達成したときの強化費が多くなります。', 'Pick one. The harder it is, the bigger the grant when you reach it.')),
            const SizedBox(height: 12),
            for (final g in Goal.values)
              Tile(
                title: '${g.label}',
                note: tr('達成で ${_usd(g.reward)}', '${_usd(g.reward)} if you make it'),
                selected: g == _goal,
                onTap: () => setState(() => _goal = g),
              ),
            const SizedBox(height: 12),
            NextButton(tr('1年を始める', 'Start the year'), () => _do(() {
                  _s = Season(_start, coach: _coach, goal: _goal);
                  _step = 0;
                })),
            _back(1),
          ],
      };

  Widget _back(int step) => TextButton(onPressed: () => setState(() => _step = step), child: Text(tr('戻る', 'Back')));

  // ---- 共通 ----

  Widget _header(Season s) => Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(color: inkColor, borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _two(
              tr('18歳 ${_month(s.month)}（${s.slot + 1}/${calendar.length}）', 'Age 18, ${_month(s.month)} (${s.slot + 1}/${calendar.length})'),
              tr('世界 ${_rank(s.rank)}', 'World ${_rank(s.rank)}')),
          _two('${tr('型：', 'Style: ')}${s.style.label}', '${tr('残高', 'Balance')} ${_usd(s.money)}'),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text('${tr('疲労', 'Fatigue')} ${s.fatigue.round()}', style: bold(14, Colors.white))),
            Text('${tr('調子：', 'Form: ')}${_form(s)}',
                style: bold(14, s.form >= .8 ? const Color(0xff9fd0ff) : s.form <= -.8 ? const Color(0xffffb39a) : Colors.white)),
          ]),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
                value: s.fatigue / 100, minHeight: 7, backgroundColor: const Color(0xff3c4c5c), color: const Color(0xffe58a62)),
          ),
        ]),
      );

  String _talent(Season s, Ability a) => s.talentKnown(a) ? '${s.talents[a.index].label}' : tr('？', '?');

  String _form(Season s) => s.form >= .8
      ? tr('好調', 'Hot')
      : s.form <= -.8
          ? tr('不調', 'Cold')
          : tr('ふつう', 'Steady');

  Widget _two(String a, String b) => Row(children: [
        Expanded(child: Text(a, style: bold(15, Colors.white))),
        Text(b, style: bold(15, Colors.white)),
      ]);

  Widget _box(List<Widget> children, {Color color = Colors.white}) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: color, border: Border.all(color: lineColor), borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _line(String a, String b) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
        child: Row(children: [Expanded(child: Text(a)), const SizedBox(width: 8), Text(b, style: bold(17))]),
      );

  List<Widget> _news(Season s) => [
        if (s.gains.isNotEmpty)
          Text('${tr('練習の成果：', 'Practice: ')}${s.gains.map((g) => '${g.ability.label} +${g.amount}').join(tr('、', ', '))}',
              style: bold(15, blueColor)),
        for (final n in s.news) Text('$n', style: bold(15, blueColor)),
        if (s.changedTo case final t?)
          Text(
              tr('型が「${t.label}」に変わった。決め技は「${Shot.specialOf(t).label}」。',
                  'Your style is now ${t.label}. Signature shot: ${Shot.specialOf(t).label}.'),
              style: bold(15, redColor)),
      ];

  // ---- 起きたときだけの画面 ----

  /// 「初めて」の場面。新聞の見出しは、このときだけ出る。
  List<Widget> _cardView(Season s) {
    final c = s.cards.first;
    return [
      const SizedBox(height: 28),
      Text(tr('人生の1ページ', 'A page of your life'), textAlign: TextAlign.center, style: _note),
      Text('${c.title}', textAlign: TextAlign.center, style: bold(30, blueColor)),
      const SizedBox(height: 18),
      Text('${c.text}', style: const TextStyle(fontSize: 18, height: 1.8)),
      const SizedBox(height: 26),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xfffbf7ec), border: Border.all(color: const Color(0xffb9ae94))),
        child: Column(children: [
          Text(tr('翌日の新聞', 'The next morning'), style: _note),
          const Divider(color: Color(0xffb9ae94)),
          Text('${c.headline}', textAlign: TextAlign.center, style: bold(21)),
        ]),
      ),
      const SizedBox(height: 26),
      NextButton(tr('年表に刻む', 'Add it to your story'), () => _do(() => s.cards.removeAt(0))),
    ];
  }

  List<Widget> _storyView(Season s) {
    final t = s.story!;
    return [
      _header(s),
      const SizedBox(height: 16),
      ..._news(s),
      Text('${t.title}', style: bold(24)),
      const SizedBox(height: 6),
      Text('${t.text}', style: const TextStyle(fontSize: 17, height: 1.7)),
      if (t == Story.sponsor)
        Text(tr('目標：4回のうちに世界${(s.rank * .85).round()}位', 'Target: No. ${(s.rank * .85).round()} within 4 stops'), style: bold(17, redColor)),
      const SizedBox(height: 18),
      NextButton('${t.yes}', () => _do(() => s.answer(true))),
      const SizedBox(height: 10),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
        onPressed: () => _do(() => s.answer(false)),
        child: Text('${t.no}', textAlign: TextAlign.center, style: bold(16)),
      ),
    ];
  }

  List<Widget> _outView(Season s) => [
        _header(s),
        const SizedBox(height: 16),
        ..._news(s),
        Text(s.out > 1 || s.comingBack ? tr('長い離脱', 'A long time out') : tr('けがで離脱', 'Out injured'), style: bold(24, redColor)),
        Text(tr('${s.pain!.label}を痛めている。トレーナーは首を振った。「今は、治すことだけ考えよう」。',
            'Your ${s.pain!.label} is hurt. The trainer shakes their head. "Right now, think only about healing."')),
        const SizedBox(height: 6),
        Text(tr('あと${s.out}回休む', '${s.out} more ${s.out == 1 ? 'stop' : 'stops'} to miss'), style: bold(16)),
        if (s.comingBack)
          Text(tr('復帰したあとの4大会は、けがの前の順位（${s.protectedRank}位）で出られる。',
              'For four events after you return, you can enter with your old ranking (No. ${s.protectedRank}).'), style: _note),
        const SizedBox(height: 14),
        NextButton(tr('休んで治す', 'Rest and recover'), () => _do(() => s.plan(Practice.rest, null))),
      ];

  List<Widget> _careView(Season s) => [
        _header(s),
        const SizedBox(height: 16),
        ..._news(s),
        Text(tr('${s.pain!.label}に違和感', 'Something in your ${s.pain!.label}'), style: bold(24, redColor)),
        Text(s.painCount > 0
            ? tr('トレーナーが眉をひそめた。「前にも言ったよ。このままだと、大きなけがになる」。',
                'The trainer frowns. "I warned you before. Keep this up and it will be serious."')
            : tr('トレーナーが押すと、鈍い痛みが走る。「今なら軽い。どうする？」', 'The trainer presses, and a dull pain answers. "It is still minor. What do you want to do?"')),
        const SizedBox(height: 14),
        for (final c in Care.values)
          Tile(
            title: '${c.label}',
            note: c == Care.guard
                ? tr('${s.pain!.weakened.map((a) => a.label).join('と')}が下がる。悪化はしにくい',
                    'Weaker ${s.pain!.weakened.map((a) => a.label.en.toLowerCase()).join(' and ')}, lower risk')
                : '${c.note}',
            onTap: () => _do(() => s.decideCare(c)),
          ),
      ];

  // ---- 予定 ----

  List<Widget> _planView(Season s) {
    final p = _practice, e = _event;
    final needsEvent = p == Practice.prepare && _job;
    final pays = e == null || s.canPay(e, coach: _withCoach, trainer: _withTrainer);
    final ready = p != null && (_job || e != null) && !needsEvent && pays;
    return [
      _header(s),
      const SizedBox(height: 10),
      ..._news(s),
      const SizedBox(height: 4),
      _aims(s),
      if (s.flaw case final f?)
        _box([
          Text(tr('今の課題', 'Current flaw'), style: _note),
          Text('${flawOf(f)}', style: bold(16, redColor)),
          Text(
              s.exposure >= 2
                  ? tr('相手に知られ始めた。試合で狙われる。', 'Word is out. Rivals are targeting it.')
                  : tr('放っておくと、狙ってくる相手が増える。', 'Leave it, and more rivals will target it.'),
              style: _note),
        ]),
      const SizedBox(height: 4),
      Text(tr('練習を選ぶ', 'Pick a practice'), style: bold(18)),
      if (s.tooTired)
        Text(tr('疲れすぎて、練習が身につきにくい。体も痛めやすい。', 'Too tired to learn much, and at risk of injury.'), style: bold(14, redColor))
      else
        Text(tr('疲労${Season.freshLine}までは試合に響かない。休むと、合間の小さな大会にも出ない。',
            'Fatigue up to ${Season.freshLine} does not affect matches. Resting also skips the minor events.'), style: _note),
      Text(tr('？は伸びやすさ。練習や試合を重ねると分かる。', '"?" is hidden talent. Train and play to reveal it.'), style: _note),
      const SizedBox(height: 6),
      if (s.flaw != null) _practiceTile(s, Practice.flaw),
      _practiceTile(s, Practice.prepare),
      for (var i = 0; i < 6; i += 2)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _practiceTile(s, Practice.values[i])),
            const SizedBox(width: 8),
            Expanded(child: _practiceTile(s, Practice.values[i + 1])),
          ]),
        ),
      _practiceTile(s, Practice.rest),
      if (p != null && p != Practice.rest) ...[
        Text(tr('練習の強さ', 'How hard?'), style: bold(16)),
        const SizedBox(height: 6),
        SegmentedButton<Effort>(
          showSelectedIcon: false,
          segments: [for (final f in Effort.values) ButtonSegment(value: f, label: Text('${f.label}'))],
          selected: {_effort},
          onSelectionChanged: (v) => setState(() => _effort = v.first),
        ),
        const SizedBox(height: 4),
        Text('${tr('疲労', 'Fatigue')} +${(p.fatigue * _effort.tiring).round()}', style: _note),
      ],
      const SizedBox(height: 8),
      Text(tr('大会を選ぶ', 'Pick an event'), style: bold(18)),
      Text(
          tr('どれを選んでも、生活費${s.coach.salary > 0 ? 'と給料' : ''} ${_usd(Season.living + s.coach.salary)} がかかる',
              'Living costs${s.coach.salary > 0 ? ' and salary' : ''} of ${_usd(Season.living + s.coach.salary)} apply either way'),
          style: _note),
      const SizedBox(height: 6),
      for (final e in s.stops) _eventTile(s, e),
      Tile(
        title: tr('大会に出ず、練習相手の仕事', 'Skip events, work as a hitting partner'),
        note: '+${_usd(Season.jobPay)}$_dot${tr('疲れない', 'No fatigue')}',
        selected: _job,
        onTap: () => setState(() {
          _job = true;
          _event = null;
          _withCoach = _withTrainer = false;
        }),
      ),
      if (e != null && s.coachCan(e))
        _companion(tr('${s.coach.label}を連れて行く', 'Bring ${s.coach.label}'), tr('相手ごとに癖を1つ見抜く', 'Spots one habit of every opponent'), _withCoach,
            (v) => _withCoach = v),
      if (e != null && s.trainerCan(e))
        _companion(tr('トレーナーを連れて行く', 'Bring the trainer'), tr('試合の疲れが半分になる', 'Halves match fatigue'), _withTrainer, (v) => _withTrainer = v),
      const SizedBox(height: 8),
      NextButton(
        ready
            ? tr('この予定で進む', 'Go with this plan')
            : needsEvent
                ? tr('備える大会を選ぶ', 'Pick an event to prepare for')
                : !pays
                    ? tr('お金が足りない', 'Not enough money')
                    : tr('練習と大会を1つずつ選ぶ', 'Pick one practice and one event'),
        ready
            ? () => _do(() {
                  s.plan(p, e, effort: _effort, withCoach: _withCoach, withTrainer: _withTrainer);
                  _practice = null;
                  _event = null;
                  _effort = Effort.normal;
                  _job = _withCoach = _withTrainer = false;
                })
            : null,
      ),
    ];
  }

  /// 目標はここに1か所だけ。壁・自分の目標・契約・ライバル。
  Widget _aims(Season s) {
    final wall = Wall.next(s.rank);
    return _box([
      if (wall != null)
        Text(tr('あと約${wall.gap(s.points)}点で${wall.label}（${wall.rank}位）', 'About ${wall.gap(s.points)} pts to ${wall.label} (No. ${wall.rank})'),
            style: bold(16, blueColor)),
      Text('${tr('今年の目標：', 'Goal: ')}${s.goal.label}${s.goalMet ? tr('（達成）', ' (done)') : ''}', style: const TextStyle(fontSize: 14, height: 1.6)),
      if (s.deal case final d?)
        Text(tr('契約：あと${d.until - s.slot}回のうちに${d.target}位', 'Sponsor: reach No. ${d.target} within ${d.until - s.slot} stops'),
            style: const TextStyle(fontSize: 14, height: 1.6)),
      Text(
          tr('ライバル ${Roster.rivalName}：${s.rivalRank}位（${s.rivalWins}勝${s.rivalLosses}敗）',
              'Rival ${Roster.rivalName}: No. ${s.rivalRank} (${s.rivalWins}-${s.rivalLosses})'),
          style: TextStyle(fontSize: 14, height: 1.6, color: s.rivalRank < s.rank ? redColor : inkColor)),
    ]);
  }

  Widget _companion(String title, String note, bool on, void Function(bool) set) => Tile(
        title: title,
        note: '$note$_dot${tr('遠征費 +', 'Travel +')}${_usd(Season.travelWith)}',
        trailing: Icon(on ? Icons.check_box : Icons.check_box_outline_blank, color: blueColor),
        selected: on,
        onTap: () => setState(() => set(!on)),
      );

  Widget _practiceTile(Season s, Practice p) {
    final tired = '${tr('疲労', 'Fatigue')} ${p.fatigue > 0 ? '+' : '-'}${p.fatigue.abs()}';
    return Tile(
      title: '${p.label}',
      note: switch (p) {
        Practice.flaw => '${tr('直ると能力が大きく伸び、決め技を覚える', 'Fixing it brings a big jump and a signature shot')}$_dot${tr('残り', 'Left')} ${s.flawLeft}$_dot$tired',
        Practice.prepare => '${tr('この大会のあいだ、勝負どころが有利になる', 'Better odds on big points for this event')}$_dot$tired',
        Practice.rest => tired,
        _ => [
            for (final a in p.abilities) tr('${a.label} ${s.abilities[a.index]}（${_talent(s, a)}）', '${a.label} ${s.abilities[a.index]} (${_talent(s, a)})'),
            tired,
          ].join('\n'),
      },
      selected: p == _practice,
      onTap: () => setState(() => _practice = p),
    );
  }

  Widget _eventTile(Season s, Event e) {
    final enter = s.canEnter(e), pay = s.canPay(e), fit = s.style.on(e.surface);
    return Tile(
      title: '${e.title}',
      note: [
        [
          '${e.tier.label}',
          '${e.surface.label}',
          if (fit != 0) fit > 0 ? tr('得意', 'suits you') : tr('苦手', 'a poor fit'),
          e.far ? tr('遠い', 'far') : tr('近い', 'near'),
        ].join(_dot),
        if (e.trait case final t?) '${t.label}${tr('：', ': ')}${t.note}',
        '${tr('遠征費', 'Travel')} ${_usd(e.cost)}$_dot${tr('優勝で${e.tier.points.last}点', '${e.tier.points.last} pts to win')}',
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
                if (!s.coachCan(e)) _withCoach = false;
                if (!s.trainerCan(e)) _withTrainer = false;
              })
          : null,
    );
  }

  // ---- 大会 ----

  List<Widget> _runView(Season s) {
    final r = s.run!;
    return [
      _header(s),
      const SizedBox(height: 10),
      ..._news(s),
      if (s.gap case final g?)
        Text(
            tr('合間の小さな大会：${g.events}大会で${g.wins}勝${g.losses}敗、+${g.points}点${g.titles > 0 ? '。優勝もした' : ''}',
                'Minor events in between: ${g.events} played, ${g.wins}-${g.losses}, +${g.points} pts${g.titles > 0 ? ', with a title' : ''}'),
            style: _note),
      const SizedBox(height: 6),
      Text('${r.event.title}', style: bold(24)),
      Text(['${r.event.tier.label}', '${r.event.surface.label}', if (r.event.trait case final t?) '${t.label}'].join(_dot), style: _note),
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
    final r = s.run!, foe = s.opponent;
    final gap = foe.player.overall - s.hero.overall;
    final past = s.met[foe.id];
    return [
      _box([
        Text('${tr('次は', 'Next: ')}${r.roundName(r.round)}', style: bold(15, redColor)),
        if (r.rivalNext) Text(tr('ライバル対決', 'Rival match'), style: bold(17, blueColor)),
        Text('${foe.player.name}', style: bold(22)),
        Text(
            '${gap > 4 ? tr('格上', 'Stronger') : gap <= -4 ? tr('格下', 'Weaker') : tr('互角', 'Even')}$_dot'
            '${tr('${foe.player.style.label}の型', '${foe.player.style.label} style')}$_dot'
            '${past == null ? tr('初対戦', 'First meeting') : tr('対戦 ${past.$1}勝${past.$2}敗', 'Head-to-head ${past.$1}-${past.$2}')}',
            style: bold(15)),
        Text('${foe.intro}'),
        const SizedBox(height: 6),
        HabitLine(foe.habits, s.knownHabits),
      ]),
      const SizedBox(height: 8),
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
      if (r.champion)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: inkColor, borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            const Icon(Icons.emoji_events, size: 64, color: Color(0xffffd257)),
            Text(tr('優勝！', 'Champion!'), style: bold(30, Colors.white)),
            Text('${r.event.title}', textAlign: TextAlign.center, style: bold(16, Colors.white)),
            Text(tr('${s.titles}つ目のトロフィー', 'Trophy No. ${s.titles}'), style: bold(14, const Color(0xffffd257))),
          ]),
        )
      else
        Text(tr('${r.roundName(r.round)}で敗退', 'Out: ${r.roundName(r.round)}'), style: bold(26, redColor)),
      const SizedBox(height: 6),
      _line(tr('順位の点', 'Ranking points'), '+${r.points}'),
      _line(tr('賞金', 'Prize money'), '+${_usd(r.prize)}'),
      _line(tr('世界の順位', 'World ranking'), tr('${_rank(s.rankBefore)} → ${_rank(s.rank)}', '${s.rankBefore} → ${s.rank}')),
      if (s.rank > s.rankBefore) Text(tr('去年のこの月の点が消え、順位が下がった。', 'Last year\'s points for this month dropped off.'), style: _note),
      if (s.pain case final b?)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
              s.out > 0
                  ? tr('${b.label}を痛めた。しばらく大会に出られない。', 'You hurt your ${b.label}. No events for a while.')
                  : tr('${b.label}に違和感がある。', 'Something feels wrong in your ${b.label}.'),
              style: bold(15, redColor)),
        ),
      const SizedBox(height: 16),
      NextButton(s.slot + 1 < calendar.length ? tr('次の月へ', 'Next month') : tr('1年の終わりへ', 'End of the year'), () => _do(s.leave)),
    ];
  }

  // ---- 年の終わり ----

  List<Widget> _endView(Season s) {
    final word = s.rank <= Wall.tourMain.rank
        ? tr('ツアーの本戦に、予選なしで出られる所まで来た。', 'You have earned direct entry to tour events.')
        : s.rank <= Wall.slamQualifying.rank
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
      ..._news(s),
      _line(tr('目標', 'Goal'), s.goalMet ? tr('達成', 'Reached') : tr('届かず', 'Missed')),
      _line(tr('今年いちばんの順位', 'Best ranking'), _rank(s.bestRank)),
      _line(tr('出た大会', 'Events played'), '${s.events}'),
      _line(tr('勝敗', 'Record'), tr('${s.wins}勝 ${s.losses}敗', '${s.wins}-${s.losses}')),
      _line(tr('ライバルとの対戦', 'Against your rival'), tr('${s.rivalWins}勝 ${s.rivalLosses}敗', '${s.rivalWins}-${s.rivalLosses}')),
      _line(tr('稼いだお金', 'Earned'), _usd(s.earned)),
      _line(tr('使ったお金', 'Spent'), _usd(s.spent)),
      _line(tr('残高', 'Balance'), _usd(s.money)),
      const SizedBox(height: 18),
      Text(tr('トロフィーの棚', 'Trophy shelf'), style: bold(18)),
      if (s.trophies.isEmpty && s.minorTitles == 0) Text(tr('まだ空っぽ。最初の1つを待っている。', 'Still empty, waiting for the first one.'), style: _note),
      for (final t in s.trophies)
        Row(children: [const Icon(Icons.emoji_events, color: Color(0xffc79a1e)), const SizedBox(width: 8), Expanded(child: Text('$t', style: bold(16)))]),
      if (s.minorTitles > 0) Text(tr('小さな大会の優勝：${s.minorTitles}回', 'Minor event titles: ${s.minorTitles}'), style: _note),
      const SizedBox(height: 18),
      Text(tr('年表', 'Your story so far'), style: bold(18)),
      for (final (slot, t) in s.timeline)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: english ? 84 : 76, child: Text(tr('18歳${_month(calendar[slot].$1)}', '18, ${_month(calendar[slot].$1)}'), style: bold(14, blueColor))),
            Expanded(child: Text('$t')),
          ]),
        ),
      const SizedBox(height: 18),
      Text(tr('能力（${s.style.label}）', 'Abilities (${s.style.label})'), style: bold(18)),
      for (final a in Ability.values)
        _line('${a.label}$_dot${tr('伸び', 'Growth')} ${_talent(s, a)}', '${s.abilities[a.index]}'),
      const SizedBox(height: 10),
      Text('${tr('決め技：', 'Signature shots: ')}${s.signatures.map((x) => '${x.label}').join(tr('、', ', '))}'),
      const SizedBox(height: 18),
      NextButton(tr('もう一度、1年目から', 'Play the year again'), () => _do(() => _s = null)),
    ];
  }
}
