import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  /// 表紙。起動したときだけ出る。
  bool _cover = true;

  // 始める前に決めること
  int _step = 0;
  Player _start = heroes.first;
  Coach _coach = Coach.mira;
  Goal _goal = Goal.top300;

  /// 練習を決めて、大会を選んでいる。
  bool _atEvents = false;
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final n in artNames) {
      precacheImage(AssetImage(artPath(n)), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (_cover) return _coverView(s);
    if (s == null) return _startView();
    if (s.cards.isNotEmpty) return _cardView(s);
    if (s.finished) return _endView(s);
    if (s.run != null) return _runView(s);
    if (s.story != null) return _storyView(s);
    if (s.out > 0) return _outView(s);
    if (s.needsCare) return _careView(s);
    return _atEvents ? _eventView(s) : _practiceView(s);
  }

  // ---- 表紙と、始める前 ----

  Widget _coverView(Season? s) => AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: nightColor,
          body: Stack(children: [
            Positioned.fill(child: art('cover')),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x332b130b), Color(0x002b130b), Color(0xd92b130b)],
                    stops: [0, .6, 1],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: narrow(Padding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(tr('テニス\n人生', 'Tennis\nLife Story'),
                      style: bold(58, Colors.white)
                          .copyWith(height: 1.12, shadows: const [Shadow(color: Color(0x995a2a1a), blurRadius: 14, offset: Offset(0, 2))])),
                  const SizedBox(height: 8),
                  Text(tr('18歳、プロ1年目。', 'Age 18. Your first year as a pro.'),
                      style: bold(16, Colors.white).copyWith(shadows: const [Shadow(color: Color(0xcc5a2a1a), blurRadius: 10)])),
                  const Spacer(),
                  if (s != null) ...[
                    NextButton(
                        s.finished
                            ? tr('続きから　1年の終わり', 'Continue: end of the year')
                            : tr('続きから　${_month(s.month)}・世界${_rank(s.rank)}', 'Continue: ${_month(s.month)}, ${_rank(s.rank)}'),
                        () => setState(() => _cover = false)),
                    SideButton(tr('新しい人生を始める', 'Start a new life'), _askRestart, color: Colors.white),
                  ] else
                    NextButton(tr('新しい人生を始める', 'Start a new life'), () => setState(() => _cover = false)),
                ]),
              )),
            ),
          ]),
        ),
      );

  Future<void> _askRestart() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('新しく始めますか？', 'Start over?'), style: bold(20)),
        content: Text(tr('途中の1年は消えます。', 'Your current year will be erased.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('やめる', 'Cancel'), style: bold(16))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('新しく始める', 'Start over'), style: bold(16, redColor))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    _do(() {
      _s = null;
      _cover = false;
    });
  }

  Widget _startView() => switch (_step) {
        0 => page(
            key: const ValueKey('style'),
            bottom: [NextButton(tr('コーチを選ぶ', 'Choose a coach'), () => setState(() => _step = 1))],
            children: [
              Text(tr('あなたの型', 'Your style'), style: bold(28)),
              Text(
                  tr('才能の出やすさも変わる。型は、練習と打ち方で途中から変わることもある。',
                      'It also shapes the talents you were born with, and can change with how you train and play.'),
                  style: _note),
              const SizedBox(height: 14),
              for (final h in heroes)
                ArtTile(
                  switch (h.style) { Style.power => 'serve', Style.grinder => 'reach', Style.net => 'grass', Style.allRound => 'practice' },
                  title: '${h.style.label}',
                  space: 92,
                  selected: h == _start,
                  onTap: () => setState(() => _start = h),
                  children: [Text('${h.style.note}')],
                ),
            ],
          ),
        1 => page(
            key: const ValueKey('coach'),
            bottom: [
              NextButton(
                  _coach == Coach.alone
                      ? tr('一人で始める', 'Start on your own')
                      : tr('${_coach.label.ja.split('・').first}と契約する', 'Sign ${_coach.label.en.split(' ').first}'),
                  () => setState(() => _step = 2)),
              _back(0),
            ],
            children: [
              Text(tr('誰と戦うか', 'Who is in your corner?'), style: bold(28)),
              Text(tr('1年契約。給料は大会のたびにかかる。残高 ${_usd(6000)}', 'A one-year deal, paid at every stop. You have ${_usd(6000)}.'), style: _note),
              const SizedBox(height: 14),
              for (final c in [Coach.mira, Coach.dante, Coach.yuna, Coach.alone]) _coachTile(c),
            ],
          ),
        _ => page(
            key: const ValueKey('goal'),
            banner: Scenery('win',
                title: tr('今年の目標', 'Your goal this year'), sub: tr('難しいほど、達成したときの強化費が多い。', 'The harder it is, the bigger the grant.')),
            bottom: [
              NextButton(tr('1年を始める', 'Start the year'), () => _do(() {
                    _s = Season(_start, coach: _coach, goal: _goal);
                    _step = 0;
                  })),
              _back(1),
            ],
            children: [
              for (final g in Goal.values)
                Tile(
                  title: '${g.label}',
                  note: tr('達成したときの強化費', 'Grant if you make it'),
                  trailing: Text(_usd(g.reward), style: digits(25)),
                  selected: g == _goal,
                  onTap: () => setState(() => _goal = g),
                ),
            ],
          ),
      };

  Widget _coachTile(Coach c) {
    final color = switch (c) {
      Coach.mira => const Color(0xff3c7a54),
      Coach.dante => const Color(0xffb45a20),
      Coach.yuna => const Color(0xff2f6390),
      Coach.alone => const Color(0xff4a4038),
    };
    return Pressable(
      color: color,
      selected: c == _coach,
      onTap: () => setState(() => _coach = c),
      child: Stack(children: [
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: 150,
          child: fadeLeft(c == Coach.alone ? art('cover', alignment: const Alignment(0, .55)) : art(c.name, alignment: Alignment.topCenter)),
        ),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 134),
          padding: const EdgeInsets.fromLTRB(16, 14, 138, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${c.label}', style: bold(20, Colors.white)),
            const SizedBox(height: 4),
            Text('${c.note}', style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4)),
            const SizedBox(height: 8),
            c.salary == 0
                ? Text(tr('給料なし', 'No salary'), style: bold(16, Colors.white))
                : Text(tr('1回 ${_usd(c.salary)}', '${_usd(c.salary)} per stop'), style: digits(22, Colors.white)),
          ]),
        ),
      ]),
    );
  }

  Widget _back(int step) => SideButton(tr('戻る', 'Back'), () => setState(() => _step = step));

  // ---- 共通 ----

  /// 絵のある画面の、いちばん上の1行。
  String _status(Season s) => [
        tr('18歳${_month(s.month)}', 'Age 18, ${_month(s.month)}'),
        tr('世界${_rank(s.rank)}', _rank(s.rank)),
        _usd(s.money),
        '${tr('疲労', 'Fatigue')} ${s.fatigue.round()}',
      ].join('   ');

  /// 練習と大会を選ぶあいだ、上に固定しておく。順位と次の壁が主役。
  Widget _header(Season s) {
    final wall = Wall.next(s.rank), gap = wall?.gap(s.points) ?? 0;
    const small = TextStyle(fontSize: 13, color: Colors.white, height: 1.4);
    return Container(
      color: inkColor,
      child: SafeArea(
        bottom: false,
        child: narrow(Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('18歳 ${_month(s.month)}', 'Age 18, ${_month(s.month)}'), style: small),
                      Text(tr('世界', 'World No.'), style: bold(16, Colors.white)),
                    ]),
                    const SizedBox(width: 10),
                    Text('${s.rank}', style: digits(56, Colors.white).copyWith(height: .95)),
                    if (!english) Text('位', style: bold(18, Colors.white)),
                  ]),
                ),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(_usd(s.money), style: digits(26, Colors.white)),
                Text.rich(TextSpan(style: small, children: [
                  TextSpan(
                      text: '${tr('疲労', 'Fatigue')} ${s.fatigue.round()}',
                      style: s.fatigue > Season.freshLine ? bold(13, const Color(0xffffa58c)) : null),
                  TextSpan(text: _dot),
                  TextSpan(
                      text: _form(s),
                      style: s.form >= .8
                          ? bold(13, sunColor)
                          : s.form <= -.8
                              ? bold(13, const Color(0xffffa58c))
                              : null),
                ])),
              ]),
            ]),
            if (wall != null) ...[
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                    value: s.points / (s.points + gap), minHeight: 6, backgroundColor: const Color(0xff3b4a58), color: sunColor),
              ),
            ],
            const SizedBox(height: 5),
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: 14, children: [
              if (wall != null) Text(tr('あと約$gap点で${wall.rank}位（${wall.label}）', '$gap pts to No. ${wall.rank}: ${wall.label}'), style: small),
              Text('${Roster.rivalName} ${_rank(s.rivalRank)}', style: s.rivalRank < s.rank ? bold(13, const Color(0xffffa58c)) : small),
            ]),
          ]),
        )),
      ),
    );
  }

  String _talent(Season s, Ability a) => s.talentKnown(a) ? '${s.talents[a.index].label}' : tr('？', '?');

  String _form(Season s) => s.form >= .8
      ? tr('好調', 'Hot')
      : s.form <= -.8
          ? tr('不調', 'Cold')
          : tr('ふつう', 'Steady');

  Widget _box(List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: const Color(0xffeae2d3), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _line(String a, String b) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
        child: Row(children: [Expanded(child: Text(a)), const SizedBox(width: 8), Text(b, style: digits(21))]),
      );

  /// 前の回のあとに起きたこと。何も無ければ何も出さない。
  List<Widget> _news(Season s) {
    final lines = [
      if (s.gains.isNotEmpty)
        '${tr('練習の成果：', 'Practice: ')}${s.gains.map((g) => '${g.ability.label} +${g.amount}').join(tr('、', ', '))}',
      for (final n in s.news) '$n',
      if (s.changedTo case final t?)
        tr('型が「${t.label}」に変わった。決め技は「${Shot.specialOf(t).label}」。',
            'Your style is now ${t.label}. Signature shot: ${Shot.specialOf(t).label}.'),
    ];
    if (lines.isEmpty) return const [];
    return [
      _box([for (final l in lines) Text(l, style: bold(14, blueColor))]),
    ];
  }

  // ---- 起きたときだけの画面 ----

  /// 「初めて」の場面。新聞の見出しは、このときだけ出る。
  Widget _cardView(Season s) {
    final c = s.cards.first;
    final first = First.values.firstWhere((f) => f.title.ja == c.title.ja, orElse: () => First.win);
    return page(
      key: ValueKey('card${s.timeline.length}${s.cards.length}'),
      banner: Scenery(
        switch (first) {
          First.win => 'serve',
          First.champion || First.slamWin => 'win',
          First.rival => 'rival',
          First.tour => 'indoor',
          First.slam => 'cover',
          First.comeback => 'reach',
        },
        tall: true,
        alignment: switch (first) { First.slam => const Alignment(0, .4), First.rival => const Alignment(0, -.6), _ => Alignment.center },
        title: '${c.title}',
      ),
      bottom: [NextButton(tr('年表に刻む', 'Add it to your story'), () => _do(() => s.cards.removeAt(0)))],
      children: [
        Text('${c.text}', style: const TextStyle(fontSize: 18, height: 1.8)),
        const SizedBox(height: 26),
        Transform.rotate(
          angle: -.026,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 6),
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            decoration: const BoxDecoration(
                color: Color(0xfffffdf6), boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 4, child: ColoredBox(color: inkColor)),
              const SizedBox(height: 2),
              const SizedBox(height: 1, child: ColoredBox(color: inkColor)),
              const SizedBox(height: 10),
              Text(tr('翌日の新聞', 'The next morning'), style: _note),
              Text('${c.headline}', style: bold(23)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _storyView(Season s) {
    final t = s.story!;
    return page(
      key: ValueKey('story${s.slot}'),
      banner: Scenery(t == Story.sponsor ? 'deal' : 'phone', title: '${t.title}', status: _status(s), tall: true),
      bottom: [
        NextButton('${t.yes}', () => _do(() => s.answer(true))),
        SideButton('${t.no}', () => _do(() => s.answer(false))),
      ],
      children: [
        ..._news(s),
        Text('${t.text}', style: const TextStyle(fontSize: 17, height: 1.75)),
        if (t == Story.sponsor) ...[
          const SizedBox(height: 12),
          Text(tr('目標：4回のうちに世界${(s.rank * .85).round()}位', 'Target: No. ${(s.rank * .85).round()} within 4 stops'), style: bold(18, redColor)),
        ],
      ],
    );
  }

  Widget _outView(Season s) => page(
        key: ValueKey('out${s.slot}${s.out}'),
        banner: Scenery('trainer',
            title: s.out > 1 || s.comingBack ? tr('長い離脱', 'A long time out') : tr('けがで離脱', 'Out injured'),
            sub: tr('あと${s.out}回休む', '${s.out} more ${s.out == 1 ? 'stop' : 'stops'} to miss'),
            status: _status(s),
            tall: true),
        bottom: [NextButton(tr('休んで治す', 'Rest and recover'), () => _do(() => s.plan(Practice.rest, null)))],
        children: [
          ..._news(s),
          Text(
              tr('${s.pain!.label}を痛めている。トレーナーは首を振った。「今は、治すことだけ考えよう」。',
                  'Your ${s.pain!.label} is hurt. The trainer shakes their head. "Right now, think only about healing."'),
              style: const TextStyle(fontSize: 17, height: 1.75)),
          if (s.comingBack) ...[
            const SizedBox(height: 12),
            _box([
              Text(tr('復帰したあとの4大会は、けがの前の順位（${s.protectedRank}位）で出られる。',
                  'For four events after you return, you can enter with your old ranking (No. ${s.protectedRank}).')),
            ]),
          ],
        ],
      );

  Widget _careView(Season s) => page(
        key: ValueKey('care${s.slot}'),
        banner: Scenery('trainer', title: tr('${s.pain!.label}に違和感', 'Something in your ${s.pain!.label}'), status: _status(s), tall: true),
        children: [
          ..._news(s),
          Text(
              s.painCount > 0
                  ? tr('トレーナーが眉をひそめた。「前にも言ったよ。このままだと、大きなけがになる」。',
                      'The trainer frowns. "I warned you before. Keep this up and it will be serious."')
                  : tr('トレーナーが押すと、鈍い痛みが走る。「今なら軽い。どうする？」',
                      'The trainer presses, and a dull pain answers. "It is still minor. What do you want to do?"'),
              style: const TextStyle(fontSize: 17, height: 1.75)),
          const SizedBox(height: 14),
          for (final c in Care.values)
            Tile(
              title: '${c.label}',
              note: c == Care.guard
                  ? tr('${s.pain!.weakened.map((a) => a.label).join('と')}が下がる。悪化はしにくい',
                      'Weaker ${s.pain!.weakened.map((a) => a.label.en.toLowerCase()).join(' and ')}, lower risk')
                  : '${c.note}',
              trailing: const Icon(Icons.chevron_right, color: subColor),
              onTap: () => _do(() => s.decideCare(c)),
            ),
        ],
      );

  // ---- 予定 ----

  Widget _practiceView(Season s) {
    final p = _practice;
    return page(
      key: ValueKey('practice${s.slot}'),
      top: _header(s),
      bottom: [
        if (p != null && p != Practice.rest) ...[
          SegmentedButton<Effort>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
                backgroundColor: Colors.white, selectedBackgroundColor: inkColor, selectedForegroundColor: Colors.white, side: BorderSide.none),
            segments: [
              for (final f in Effort.values)
                ButtonSegment(value: f, label: Text('${f.label}\n${tr('疲労', 'Fatigue')} +${(p.fatigue * f.tiring).round()}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.3))),
            ],
            selected: {_effort},
            onSelectionChanged: (v) => setState(() => _effort = v.first),
          ),
          const SizedBox(height: 8),
        ],
        NextButton(p == null ? tr('練習を1つ選ぶ', 'Pick one practice') : tr('大会選びへ', 'On to the events'),
            p == null ? null : () => setState(() => _atEvents = true)),
      ],
      children: [
        ..._news(s),
        _aims(s),
        Text(tr('練習を選ぶ', 'Pick a practice'), style: bold(22)),
        if (s.tooTired)
          Text(tr('疲れすぎて、練習が身につきにくい。体も痛めやすい。', 'Too tired to learn much, and at risk of injury.'), style: bold(14, redColor))
        else
          Text(
              tr('疲労${Season.freshLine}までは試合に響かない。？は、まだ分からない伸びやすさ。',
                  'Fatigue up to ${Season.freshLine} does not affect matches. "?" is hidden talent.'),
              style: _note),
        const SizedBox(height: 10),
        if (s.flaw case final f?)
          ArtTile(
            'reach',
            title: '${Practice.flaw.label}',
            space: 16,
            selected: p == Practice.flaw,
            onTap: () => setState(() => _practice = Practice.flaw),
            children: [
              Text('${flawOf(f)}', style: bold(15, sunColor)),
              Text(s.exposure >= 2
                  ? tr('相手に知られ始めた。試合で狙われる。', 'Word is out. Rivals are targeting it.')
                  : tr('放っておくと、狙ってくる相手が増える。', 'Leave it, and more rivals will target it.')),
              Text(tr('直ると能力が大きく伸び、決め技を覚える', 'Fixing it brings a big jump and a signature shot')),
              Text('${tr('残り', 'Left')} ${s.flawLeft}$_dot${_tiredness(Practice.flaw)}'),
            ],
          ),
        for (var i = 0; i < 6; i += 2)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _practiceTile(s, Practice.values[i])),
              const SizedBox(width: 10),
              Expanded(child: _practiceTile(s, Practice.values[i + 1])),
            ]),
          ),
        for (final q in const [Practice.prepare, Practice.rest])
          Tile(
            title: '${q.label}',
            note: [
              q == Practice.rest
                  ? tr('合間の小さな大会にも出ない', 'Also skips the minor events')
                  : tr('この大会のあいだ、勝負どころが有利になる', 'Better odds on big points for this event'),
              _tiredness(q),
            ].join(_dot),
            selected: q == p,
            onTap: () => setState(() => _practice = q),
          ),
      ],
    );
  }

  Widget _eventView(Season s) {
    final p = _practice!, e = _event;
    final needsEvent = p == Practice.prepare && _job;
    final pays = e == null || s.canPay(e, coach: _withCoach, trainer: _withTrainer);
    final ready = (_job || e != null) && !needsEvent && pays;
    return page(
      key: ValueKey('event${s.slot}'),
      top: _header(s),
      bottom: [
        NextButton(
          ready
              ? e == null
                  ? tr('仕事をして次の月へ', 'Work and move on')
                  : tr('${e.title}に出る', 'Enter the ${e.title}')
              : needsEvent
                  ? tr('備える大会を選ぶ', 'Pick an event to prepare for')
                  : !pays
                      ? tr('お金が足りない', 'Not enough money')
                      : tr('大会を1つ選ぶ', 'Pick one event'),
          ready
              ? () => _do(() {
                    s.plan(p, e, effort: _effort, withCoach: _withCoach, withTrainer: _withTrainer);
                    _atEvents = false;
                    _practice = null;
                    _event = null;
                    _effort = Effort.normal;
                    _job = _withCoach = _withTrainer = false;
                  })
              : null,
        ),
      ],
      children: [
        Text(tr('大会を選ぶ', 'Pick an event'), style: bold(22)),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _atEvents = false),
            icon: const Icon(Icons.chevron_left, color: blueColor),
            label: Text('${tr('練習を選び直す：', 'Change practice: ')}${p.label}', style: bold(15, blueColor)),
          ),
        ),
        const SizedBox(height: 4),
        for (final x in s.stops) ...[
          _eventTile(s, x),
          if (x == e && s.coachCan(x))
            _companion(tr('${s.coach.label}を連れて行く', 'Bring ${s.coach.label}'), tr('相手ごとに癖を1つ見抜く', 'Spots one habit of every opponent'),
                _withCoach, (v) => _withCoach = v),
          if (x == e && s.trainerCan(x))
            _companion(tr('トレーナーを連れて行く', 'Bring the trainer'), tr('試合の疲れが半分になる', 'Halves match fatigue'), _withTrainer,
                (v) => _withTrainer = v),
        ],
        Tile(
          title: tr('大会に出ず、練習相手の仕事', 'Skip events, work as a hitting partner'),
          note: tr('疲れない', 'No fatigue'),
          trailing: Text('+${_usd(Season.jobPay)}', style: digits(22)),
          selected: _job,
          onTap: () => setState(() {
            _job = true;
            _event = null;
            _withCoach = _withTrainer = false;
          }),
        ),
        Text(
            tr('どれを選んでも、生活費${s.coach.salary > 0 ? 'と給料' : ''} ${_usd(Season.living + s.coach.salary)} がかかる',
                'Living costs${s.coach.salary > 0 ? ' and salary' : ''} of ${_usd(Season.living + s.coach.salary)} apply either way'),
            style: _note),
      ],
    );
  }

  /// 自分の目標・契約・ライバルとの対戦。壁は上に固定した所にある。
  Widget _aims(Season s) => _box([
        Text('${tr('今年の目標：', 'Goal: ')}${s.goal.label}${s.goalMet ? tr('（達成）', ' (done)') : ''}', style: bold(14)),
        if (s.deal case final d?)
          Text(tr('契約：あと${d.until - s.slot}回のうちに${d.target}位', 'Sponsor: reach No. ${d.target} within ${d.until - s.slot} stops'), style: bold(14)),
        Text(
            tr('ライバル ${Roster.rivalName}に${s.rivalWins}勝${s.rivalLosses}敗', 'Against your rival ${Roster.rivalName}: ${s.rivalWins}-${s.rivalLosses}'),
            style: _note),
      ]);

  Widget _companion(String title, String note, bool on, void Function(bool) set) => Tile(
        title: title,
        note: '$note$_dot${tr('遠征費 +', 'Travel +')}${_usd(Season.travelWith)}',
        trailing: Icon(on ? Icons.check_box : Icons.check_box_outline_blank, color: blueColor),
        onTap: () => setState(() => set(!on)),
      );

  String _tiredness(Practice p) => '${tr('疲労', 'Fatigue')} ${p.fatigue > 0 ? '+' : '-'}${p.fatigue.abs()}';

  Widget _practiceTile(Season s, Practice p) => Pressable(
        selected: p == _practice,
        onTap: () => setState(() => _practice = p),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: EdgeInsets.only(right: p == _practice ? 18 : 0), child: Text('${p.label}', style: bold(16).copyWith(height: 1.25))),
            const SizedBox(height: 4),
            for (final a in p.abilities)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // 1つだけのときは、題が能力の名前になっている
                      if (p.abilities.length > 1) Text('${a.label}', style: const TextStyle(fontSize: 13, height: 1.25)),
                      Text('${tr('伸び', 'Growth')} ${_talent(s, a)}', style: const TextStyle(fontSize: 12, color: subColor, height: 1.25)),
                    ]),
                  ),
                  Text('${s.abilities[a.index]}', style: digits(28, blueColor)),
                ]),
              ),
            Text(_tiredness(p), style: const TextStyle(fontSize: 12, color: subColor)),
          ]),
        ),
      );

  Widget _eventTile(Season s, Event e) {
    final enter = s.canEnter(e), pay = s.canPay(e), fit = s.style.on(e.surface);
    return ArtTile(
      courtArt(e.surface, e.trait),
      title: '${e.title}',
      // 同じ景色が並んでも違って見えるように、大会ごとに見せる所をずらす
      x: const [-.9, -.35, .3, .85][e.title.ja.length % 4],
      selected: e == _event,
      onTap: enter && pay
          ? () => setState(() {
                _event = e;
                _job = false;
                if (!s.coachCan(e)) _withCoach = false;
                if (!s.trainerCan(e)) _withTrainer = false;
              })
          : null,
      children: [
        Text(['${e.tier.label}', e.far ? tr('遠い', 'far') : tr('近い', 'near')].join(_dot)),
        if (e.trait case final t?) Text('${t.label}${tr('：', ': ')}${t.note}'),
        if (!enter)
          Text(tr('${_rank(e.tier.qualifyingRank)}以内なら予選に出られる', 'Qualifying opens at ${_rank(e.tier.qualifyingRank)}'), style: bold(14, sunColor))
        else if (!s.inMain(e))
          Text(tr('予選から（${_rank(e.tier.mainRank)}以内なら本戦から）', 'Via qualifying (direct entry at ${_rank(e.tier.mainRank)})')),
        if (enter && !pay) Text(tr('お金が足りない', 'Not enough money'), style: bold(14, sunColor)),
        SizedBox(
          width: double.infinity,
          child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, children: [
            Text(['${e.surface.label}', if (fit != 0) fit > 0 ? tr('得意', 'suits you') : tr('苦手', 'a poor fit')].join(_dot), style: bold(14, Colors.white)),
            Text('${tr('遠征費', 'Cost')} ${_usd(e.cost)}', style: digits(17, Colors.white)),
            Text(tr('優勝 ${e.tier.points.last}点', 'Win +${e.tier.points.last}'), style: digits(17, Colors.white)),
          ]),
        ),
      ],
    );
  }

  // ---- 大会 ----

  Widget _runView(Season s) {
    final r = s.run!, won = r.champion;
    return page(
      key: ValueKey('run${s.slot}${r.played.length}'),
      banner: Scenery(
        won ? 'win' : courtArt(r.event.surface, r.event.trait),
        title: won ? tr('優勝！', 'Champion!') : '${r.event.title}',
        sub: won
            ? '${r.event.title}$_dot${tr('${s.titles}つ目のトロフィー', 'Trophy No. ${s.titles}')}'
            : ['${r.event.tier.label}', '${r.event.surface.label}', if (r.event.trait case final t?) '${t.label}'].join(_dot),
        status: _status(s),
        tall: won,
      ),
      bottom: r.over
          ? [NextButton(s.slot + 1 < calendar.length ? tr('次の月へ', 'Next month') : tr('1年の終わりへ', 'End of the year'), () => _do(s.leave))]
          : [
              NextButton(tr('試合をする', 'Play the match'), () => _openMatch(s)),
              SideButton(tr('この試合は結果だけ見る', 'Just show the result'), () => _do(s.skip)),
            ],
      children: [
        ..._news(s),
        if (s.gap case final g?)
          Text(
              tr('合間の小さな大会：${g.events}大会で${g.wins}勝${g.losses}敗、+${g.points}点${g.titles > 0 ? '。優勝もした' : ''}',
                  'Minor events in between: ${g.events} played, ${g.wins}-${g.losses}, +${g.points} pts${g.titles > 0 ? ', with a title' : ''}'),
              style: _note),
        for (final p in r.played) _playedRow(p),
        const SizedBox(height: 14),
        if (r.over) ..._runResult(s) else _nextMatch(s),
      ],
    );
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
          Text(p.score, style: digits(20)),
        ]),
      );

  Widget _nextMatch(Season s) {
    final r = s.run!, foe = s.opponent, rival = r.rivalNext;
    final gap = foe.player.overall - s.hero.overall;
    final past = s.met[foe.id];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: inkColor, borderRadius: BorderRadius.circular(12)),
      child: Stack(children: [
        Positioned(
          right: rival ? 0 : 6,
          bottom: rival ? 0 : -46,
          width: rival ? 146 : 132,
          height: rival ? 146 : 182,
          child: rival ? fadeLeft(art('rival')) : art('foe_ready', fit: BoxFit.contain, alignment: Alignment.topCenter),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${tr('次は', 'Next: ')}${r.roundName(r.round)}${rival ? tr('・ライバル対決', ' · Rival match') : ''}', style: bold(15, sunColor)),
              Text('${foe.player.name}', style: bold(24, Colors.white)),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(right: 134),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      '${gap > 4 ? tr('格上', 'Stronger') : gap <= -4 ? tr('格下', 'Weaker') : tr('互角', 'Even')}$_dot'
                      '${tr('${foe.player.style.label}の型', '${foe.player.style.label} style')}',
                      style: bold(15, Colors.white)),
                  Text(past == null ? tr('初対戦', 'First meeting') : tr('対戦 ${past.$1}勝${past.$2}敗', 'Head-to-head ${past.$1}-${past.$2}')),
                  Text('${foe.intro}'),
                  const SizedBox(height: 8),
                  HabitLine(foe.habits, s.knownHabits),
                ]),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  void _openMatch(Season s) {
    final m = s.newMatch();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(m, onFinished: () => _do(() => s.play(m)))));
  }

  List<Widget> _runResult(Season s) {
    final r = s.run!;
    return [
      if (!r.champion) Text(tr('${r.roundName(r.round)}で敗退', 'Out: ${r.roundName(r.round)}'), style: bold(26, redColor)),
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
    ];
  }

  // ---- 年の終わり ----

  Widget _endView(Season s) {
    final word = s.rank <= Wall.tourMain.rank
        ? tr('ツアーの本戦に、予選なしで出られる所まで来た。', 'You have earned direct entry to tour events.')
        : s.rank <= Wall.slamQualifying.rank
            ? tr('4大大会の予選に手が届いた。来年が楽しみだ。', 'Grand slam qualifying is within reach. Next year looks bright.')
            : s.rank < Season.startRank
                ? tr('少しずつ、世界が近づいている。', 'Step by step, the world is getting closer.')
                : tr('プロの壁は厚かった。それでも、まだ18歳だ。', 'The pro tour hit back hard. But you are only 18.');
    return page(
      key: const ValueKey('end'),
      banner: Scenery(s.trophies.isNotEmpty ? 'win' : 'cover',
          title: tr('18歳の1年が終わった', 'Your year at 18 is over'), sub: word, tall: true, alignment: Alignment(0, s.trophies.isNotEmpty ? 0 : .3)),
      bottom: [NextButton(tr('もう一度、1年目から', 'Play the year again'), () => _do(() => _s = null))],
      children: [
        Text(tr('世界の順位', 'World ranking'), style: bold(16)),
        Text('${Season.startRank} → ${s.rank}', style: digits(56, s.rank < Season.startRank ? blueColor : redColor)),
        const SizedBox(height: 8),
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
      ],
    );
  }
}
