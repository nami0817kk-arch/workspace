import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'game/match.dart';
import 'game/people.dart';
import 'game/tour.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';
import 'year_view.dart';

const _softColor = Color(0xffd5e2ec), _winColor = Color(0xff8fe0ff), _loseColor = Color(0xffffa58c);
const _boardColor = Color(0xe6091e32);

/// [loading] コートの用意、[run] 自動で進む、[lead] 勝負どころの前ぶれ、[ask] 打ち方を選ぶ、[play] 打ち合い、[result] 決着。
enum _Phase { loading, run, lead, ask, play, result }

class MatchScreen extends StatefulWidget {
  const MatchScreen(this.match, {super.key, required this.onFinished, this.venue = const {}, this.cheer, this.ritual});

  /// サーブ前のしぐさ。3D の名前。
  final String? ritual;

  /// 勝った瞬間の、大切な人の姿。
  final Cheer? cheer;

  /// 会場の姿。3D へそのまま渡す。
  final Map<String, Object> venue;
  final TennisMatch match;

  /// 勝敗が決まったときに1度だけ呼ぶ。
  final VoidCallback onFinished;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  TennisMatch get _m => widget.match;
  final _stage = Stage.instance;
  Timer? _timer;
  var _phase = _Phase.loading;
  bool _opened = false, _reported = false, _cheered = false;

  /// 選びかけの打ち方と、選んだあとの結果。
  Choice? _choice;
  Decision? _result;
  bool _gameEnded = false;

  /// いま映している、ふつうの1点。
  Point? _point;
  Set<Habit> _before = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opened) return;
    _opened = true;
    _open(MediaQuery.paddingOf(context).top);
  }

  Future<void> _open(double top) async {
    await _stage.open(this, {
      'surface': _m.surface.name,
      'venue': widget.venue,
      'foe': _m.opponent.id,
      'style': _m.foe.style.name,
      'noa': _m.opponent.id == Roster.rivalId,
      'top': top,
      'ritual': ?widget.ritual,
    });
    if (mounted) _run();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stage.stop(this);
    super.dispose();
  }

  /// サーブから決着まで1点を見せ、残りのゲームは得点だけで早く進める。
  Future<void> _run() async {
    _timer?.cancel();
    final p = _m.drawPoint();
    setState(() {
      _phase = _Phase.run;
      _point = p;
    });
    if (p != null) {
      await _stage.point({'server': p.server.name, 'ad': p.advantage, 'strokes': [for (final s in p.strokes) s.json]});
      // 飛ばされていたら、もう得点に入っている
      if (!mounted || _point != p) return;
      setState(_settlePoint);
    }
    _check();
    if (_m.moment != null || _m.winner != null) return;
    _stage.idle();
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) => _step());
  }

  void _settlePoint() {
    if (_point case final p?) _m.settlePoint(p);
    _point = null;
  }

  void _step() {
    setState(_m.playGame);
    _check();
  }

  void _skip() {
    setState(() {
      _settlePoint();
      while (_m.moment == null && _m.winner == null) {
        _m.playGame();
      }
    });
    _check();
  }

  void _check() {
    if (_m.moment == null && _m.winner == null) return;
    _timer?.cancel();
    if (_m.winner != null && !_reported) {
      _reported = true;
      widget.onFinished();
    }
    if (_m.moment case final m?) _lead(m);
  }

  Future<void> _lead(Moment m) async {
    setState(() => _phase = _Phase.lead);
    await _stage.moment({
      'title': '${m.title}',
      'score': '${_m.scoreText} (${_m.pointText})',
      'turn': m.scene.turn.name,
      'server': _m.server.name,
      'ad': _m.advantage,
      'second': m.scene.second,
      'long': m.scene.long,
      'me': [m.scene.me.$1, m.scene.me.$2],
      'foe': [m.scene.foe.$1, m.scene.foe.$2],
    });
    if (!mounted) return;
    _phase = _Phase.ask;
    _pick(m.choices.first);
  }

  void _pick(Choice c) {
    setState(() => _choice = c);
    _stage.aim(c.shot.name);
  }

  Future<void> _hit() async {
    final c = _choice!, d = _m.draw(c);
    setState(() {
      _before = {..._m.known};
      _result = d;
      _phase = _Phase.play;
    });
    await _stage.hit({
      'shot': c.shot.name,
      'name': '${c.label}',
      'hot': c.special,
      'won': d.won,
      'strokes': [for (final s in d.rally) s.json],
    });
    if (!mounted) return;
    setState(() {
      _m.settle(d);
      _gameEnded = _m.myPoints + _m.foePoints == 0;
      _phase = _Phase.result;
    });
    _check();
  }

  void _continue() {
    setState(() => _result = null);
    if (_m.winner != null) return;
    _run();
  }

  @override
  Widget build(BuildContext context) {
    final over = _m.winner != null && _result == null;
    return PopScope(canPop: over, child: !over
            ? _court(context)
            : widget.cheer != null && !_cheered && _m.winner == Side.me
                ? CheerView(widget.cheer!, onNext: () => setState(() => _cheered = true))
                : _summary(context, _m));
  }

  Widget _court(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top, tall = MediaQuery.sizeOf(context).height;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deepColor,
        body: Stack(children: [
          Positioned.fill(
            child: _stage.view(Stack(fit: StackFit.expand, children: [
              art(courtArt(_m.surface, _m.trait)),
              if (_phase == _Phase.loading) Center(child: Text(tr('コートを用意しています', 'Preparing the court'), style: bold(18, Colors.white))),
            ])),
          ),
          Positioned.fill(
            child: Semantics(
              button: _phase == _Phase.play,
              label: _phase == _Phase.play ? tr('結果へ', 'Skip to the result') : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: _phase != _Phase.play,
                onTap: _phase == _Phase.play ? () => _stage.finish(_result!.won) : () {},
              ),
            ),
          ),
          Positioned(
            top: top + 10,
            left: 14,
            right: 88,
            child: ValueListenableBuilder(
              valueListenable: _stage.cut,
              builder: (context, cut, child) => Visibility(visible: !cut || _phase == _Phase.result, child: child!),
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_Scoreboard(_m), const SizedBox(height: 8), _soundButton()]),
                ),
              ),
            ),
          ),
          if (_phase case _Phase.run || _Phase.ask || _Phase.result)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                constraints: BoxConstraints(maxHeight: tall - top - 72),
                padding: EdgeInsets.only(top: _phase == _Phase.result ? 90 : tall < 700 ? 28 : 54),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00071a2c), Color(0xe6071a2c), Color(0xf5071a2c)],
                    stops: [0, .3, 1],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: narrow(Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: Colors.white),
                      child: _panel(switch (_phase) {
                        _Phase.ask => _askPanel(_m.moment!),
                        _Phase.result => _resultPanel(_result!),
                        _ => _runPanel(),
                      }),
                    ),
                  )),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  /// 最後の1つ（ボタン）は必ず見せ、入りきらない分は流せるようにする。
  Widget _panel(List<Widget> all) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: all.sublist(0, all.length - 1)),
          ),
        ),
        all.last,
      ]);

  Widget _soundButton() => ValueListenableBuilder(
        valueListenable: _stage.sound,
        builder: (context, on, _) => IconButton(
          style: IconButton.styleFrom(backgroundColor: _boardColor, minimumSize: const Size.square(44)),
          tooltip: on ? tr('音を消す', 'Mute') : tr('音を出す', 'Unmute'),
          onPressed: _stage.toggleSound,
          icon: Icon(on ? Icons.volume_up : Icons.volume_off, color: Colors.white, size: 22),
        ),
      );

  List<Widget> _askPanel(Moment m) => [
        Text('${m.title}', style: bold(24, sunColor).copyWith(height: 1.2)),
        Text('${m.scene.text}', style: const TextStyle(fontSize: 15, height: 1.45)),
        const SizedBox(height: 4),
        Wrap(spacing: 14, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [HabitLine(_m.opponent.habits, _m.known), _Flow(_m)]),
        const SizedBox(height: 8),
        for (var i = 0; i < m.choices.length; i += 2)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final c in m.choices.skip(i).take(2)) ...[
                if (c != m.choices[i]) const SizedBox(width: 8),
                Expanded(child: _ChoiceTile(c, selected: c == _choice, onTap: () => _pick(c))),
              ],
            ]),
          ),
        NextButton('${_choice!.label}', _hit),
      ];

  List<Widget> _resultPanel(Decision d) => [
        Text(d.won ? tr('決まった！', 'You win the point!') : tr('取られた……', 'You lose the point…'),
            style: bold(english ? 32 : 42, d.won ? sunColor : _loseColor).copyWith(height: 1.2)),
        Text('${d.rally.last.text}', style: const TextStyle(fontSize: 16, height: 1.45)),
        if (d.choice.habit case final h?)
          if (!_before.contains(h))
            Text(tr('癖を見抜いた：${h.label}', 'Habit spotted: ${h.label}'), style: bold(15, _winColor))
          else if (d.won)
            Text(tr('癖を突いて、流れが大きく来た。', 'You hit their weak spot. Momentum surges.'), style: bold(15, _winColor)),
        if (_gameEnded) Text('${_m.lastCall}', style: bold(16, Colors.white)),
        const SizedBox(height: 14),
        NextButton(tr('続ける', 'Continue'), _continue),
      ];

  List<Widget> _runPanel() => [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Align(alignment: Alignment.bottomLeft, child: Text(
                  switch (_point?.server) {
                    Side.me => tr('あなたのサーブ。', 'Your serve.'),
                    Side.foe => tr('相手のサーブ。', 'Their serve.'),
                    null => '${_m.lastCall}',
                  },
                  style: bold(23, Colors.white).copyWith(height: 1.3))),
        ),
        const SizedBox(height: 6),
        Text('${tr('${_m.foe.style.label}の型。', '${_m.foe.style.label} style. ')}${_m.opponent.intro}',
            style: const TextStyle(fontSize: 14, height: 1.45, color: _softColor)),
        const SizedBox(height: 6),
        Wrap(spacing: 14, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          HabitLine(_m.opponent.habits, _m.known),
          _Flow(_m),
          Text('${tr('体', 'Body')} ${Load.of(_m.fatigue - 8).label}', style: const TextStyle(fontSize: 14, color: _softColor)),
        ]),
        SideButton(tr('勝負どころまで進める', 'Skip to the next big point'), _skip, color: sunColor),
      ];
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile(this.c, {required this.selected, required this.onTap});
  final Choice c;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final note = [
      '${c.shot.mine.label}',
      if (c.habit != null && !c.hidden) tr('癖を突く', 'Exploits their habit'),
      if (c.skill != null) tr('身につけた一打', 'Learned in practice'),
      if (c.special) tr('1試合に1回', 'Once per match'),
      if (c.read) tr('読まれている', 'They have seen it'),
      if (c.shot.fatigue > 1) tr('疲れる', 'Tiring'),
      if (c.shot.swing == 2) tr('流れが大きく動く', 'Big swing'),
    ].join(tr('・', ' · '));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? const Color(0xff17456d) : const Color(0x24ffffff),
          shape: Border.all(color: selected ? sunColor : Colors.transparent, width: 2.5),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 8, 10, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${c.label}', style: bold(15, c.special ? sunColor : Colors.white).copyWith(height: 1.3)),
                const SizedBox(height: 2),
                Text('${c.odds.label}',
                    style: bold(14, switch (c.odds) { Odds.good => _winColor, Odds.even => Colors.white, Odds.bad => _loseColor }).copyWith(height: 1.25)),
                Text(note, style: const TextStyle(fontSize: 13, height: 1.35, color: _softColor)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Scoreboard extends StatelessWidget {
  const _Scoreboard(this.m);
  final TennisMatch m;

  @override
  Widget build(BuildContext context) {
    final points = m.pointText.split('-');
    final games = [...m.sets, if (m.winner == null) (m.myGames, m.foeGames)];
    TableRow row(Side side, Say name) {
      int of((int, int) s) => side == Side.me ? s.$1 : s.$2;
      Widget cell(String t) => Text(t, textAlign: TextAlign.center, style: digits(20, Colors.white));
      return TableRow(children: [
        Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Row(children: [
            SizedBox(
              width: 14,
              child: m.server == side
                  ? Semantics(
                      label: tr('サーブ', 'Serving'),
                      child: const Align(alignment: Alignment.centerLeft, child: CircleAvatar(radius: 4, backgroundColor: Color(0xffe4f531))))
                  : null,
            ),
            Expanded(child: Text('$name', maxLines: 1, overflow: TextOverflow.ellipsis, style: bold(14, Colors.white))),
          ]),
        ),
        for (var i = 0; i < 3; i++)
          // 右づめ。いちばん右が、いまのゲーム数
          cell(switch (i - 3 + games.length) { < 0 => '', final n => '${of(games[n])}' }),
        Container(
          color: sunColor,
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(points[side.index], textAlign: TextAlign.center, style: digits(21)),
        ),
      ]);
    }

    return ColoredBox(
      color: _boardColor,
      child: Table(
        columnWidths: const {0: FlexColumnWidth(), 1: FixedColumnWidth(22), 2: FixedColumnWidth(22), 3: FixedColumnWidth(22), 4: FixedColumnWidth(40)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [row(Side.me, m.hero.name), row(Side.foe, m.foe.name)],
      ),
    );
  }
}

/// 試合の流れが、どちらに来ているか。
class _Flow extends StatelessWidget {
  const _Flow(this.m);
  final TennisMatch m;

  @override
  Widget build(BuildContext context) {
    final flow = m.momentum > 2
        ? tr('大きくこちら', 'All yours')
        : m.momentum > .6
            ? tr('こちら', 'With you')
            : m.momentum < -2
                ? tr('大きく相手', 'All theirs')
                : m.momentum < -.6
                    ? tr('相手', 'Against you')
                    : tr('互角', 'Level');
    return Text('${tr('流れ：', 'Momentum: ')}$flow', style: bold(14, m.momentum < -.6 ? _loseColor : m.momentum > .6 ? _winColor : _softColor));
  }
}

Widget _summary(BuildContext context, TennisMatch m) {
  final won = m.winner == Side.me;
  return page(
    banner: Scenery(won ? 'fist' : 'slump',
        tall: true,
        alignment: const Alignment(0, -.75),
        title: won ? tr('勝利', 'Victory') : tr('敗戦', 'Defeat'),
        sub: '${m.opponent.round}${tr('・対 ', ' · vs ')}${m.foe.name}'),
    bottom: [NextButton(tr('大会へ戻る', 'Back to the event'), () => Navigator.of(context).pop())],
    children: [
      Text(m.scoreText, style: digits(44, won ? blueColor : redColor)),
      const SizedBox(height: 18),
      Text(tr('勝負どころ', 'Big points'), style: bold(19)),
      for (final d in m.decisions)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(d.won ? Icons.check_circle : Icons.cancel,
                color: d.won ? blueColor : redColor, semanticLabel: d.won ? tr('取った', 'Won') : tr('落とした', 'Lost')),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${d.choice.label}${tr('（', ' (')}${d.choice.odds.label}${tr('）', ')')}', style: bold(16)),
                Text('${d.title}  ${d.score}', style: const TextStyle(fontSize: 13, color: subColor)),
              ]),
            ),
          ]),
        ),
    ],
  );
}
