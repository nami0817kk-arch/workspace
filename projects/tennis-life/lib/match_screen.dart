import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'court.dart';
import 'game/data.dart';
import 'game/match.dart';
import 'game/tour.dart';
import 'l10n.dart';
import 'ui.dart';

const _softColor = Color(0xffd8d2c8), _winColor = Color(0xff8fd0ff), _loseColor = Color(0xffffa58c);

class MatchScreen extends StatefulWidget {
  const MatchScreen(this.match, {super.key, required this.onFinished});
  final TennisMatch match;

  /// 勝敗が決まったときに1度だけ呼ぶ。
  final VoidCallback onFinished;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  TennisMatch get _m => widget.match;
  Timer? _timer;
  bool _reported = false;

  /// 選んだあとの打ち合い。[_shown] 打目まで見せ、最後まで見せたらスコアに入れる。
  /// 「続ける」を押すまで出しておく。
  Decision? _result;
  int _shown = 0;
  bool _settled = false, _gameEnded = false;
  Set<Habit> _before = {};

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _run() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 750), (_) => _step());
  }

  void _report() {
    if (_m.winner == null || _reported) return;
    _reported = true;
    widget.onFinished();
  }

  void _step() {
    setState(() {
      _m.playGame();
      if (_m.moment != null || _m.winner != null) _timer?.cancel();
    });
    _report();
  }

  void _skip() {
    setState(() {
      _timer?.cancel();
      while (_m.moment == null && _m.winner == null) {
        _m.playGame();
      }
    });
    _report();
  }

  void _choose(Choice c) {
    // マッチポイントだけは、間を長く取る
    final pace = Duration(milliseconds: _m.matchPoint ? 1700 : 1000);
    setState(() {
      _before = {..._m.known};
      _result = _m.draw(c);
      _shown = 1;
      _settled = false;
    });
    _timer?.cancel();
    _timer = Timer.periodic(pace, (_) => _shown < _result!.rally.length ? setState(() => _shown++) : _settle());
  }

  /// 決着。打ち合いの途中で画面を押したときも、ここへ飛ぶ。
  void _settle() {
    _timer?.cancel();
    if (_settled) return;
    setState(() {
      _shown = _result!.rally.length;
      _settled = true;
      _m.settle(_result!);
      _gameEnded = _m.myPoints + _m.foePoints == 0;
    });
    _report();
  }

  void _continue() {
    setState(() => _result = null);
    if (_m.winner == null) _run();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result, moment = result == null ? _m.moment : null;
    final over = _m.winner != null && result == null;
    return PopScope(
      canPop: over,
      child: over
          ? _summary(context, _m)
          : AnnotatedRegion(
              value: SystemUiOverlayStyle.light,
              child: Scaffold(
                backgroundColor: nightColor,
                body: LayoutBuilder(builder: (context, box) {
                  final inset = MediaQuery.paddingOf(context).top;
                  return Column(children: [
                    SizedBox(
                      height: inset + (box.maxHeight * .43).clamp(230, 560),
                      child: Stack(children: [
                        Positioned.fill(
                          child: CourtView(
                            surface: _m.surface,
                            trait: _m.trait,
                            scene: moment?.scene ?? result?.scene,
                            strokes: result == null ? const [] : result.rally.take(_shown).toList(),
                            inset: inset + 84,
                          ),
                        ),
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 26,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x001b1512), nightColor]),
                            ),
                          ),
                        ),
                        Positioned(top: inset + 6, left: 12, right: 12, child: narrow(_Scoreboard(_m))),
                      ]),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey((moment, result)),
                        child: SafeArea(
                          top: false,
                          child: narrow(Padding(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                            child: DefaultTextStyle.merge(
                              style: const TextStyle(color: Colors.white),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                _Meters(_m),
                                const SizedBox(height: 8),
                                if (moment != null)
                                  ..._momentPanel(moment)
                                else if (result != null)
                                  ..._resultPanel(result)
                                else
                                  ..._playPanel(),
                              ]),
                            ),
                          )),
                        ),
                      ),
                    ),
                  ]);
                }),
              ),
            ),
    );
  }

  /// 相手の癖。決着までは、選ぶ前に見えていたものだけ。
  Widget get _habits => HabitLine(_m.opponent.habits, _result != null && !_settled ? _before : _m.known);

  Widget _face(double size) => Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xff5b6b78), border: Border.all(color: Colors.white, width: 2)),
        child: art(_m.opponent.id == Roster.rivalId ? 'rival' : 'foe_ready', alignment: Alignment.topCenter),
      );

  List<Widget> _momentPanel(Moment m) => [
        Row(children: [
          _face(50),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${m.title}', style: bold(23, sunColor).copyWith(height: 1.2)),
              const SizedBox(height: 3),
              _habits,
            ]),
          ),
        ]),
        const SizedBox(height: 7),
        Text('${m.scene.text}', style: const TextStyle(fontSize: 15, height: 1.45)),
        const SizedBox(height: 9),
        for (final c in m.choices) _ChoiceTile(c, () => _choose(c)),
      ];

  List<Widget> _resultPanel(Decision d) => [
        for (final (i, s) in d.rally.take(_shown).indexed)
          Text('${s.text}', style: i == _shown - 1 ? bold(19, Colors.white) : const TextStyle(fontSize: 15, color: _softColor)),
        const SizedBox(height: 6),
        if (!_settled)
          SideButton(tr('結果へ', 'Skip to the result'), _settle, color: _softColor)
        else ...[
          Text(d.won ? tr('決まった！', 'You win the point!') : tr('取られた……', 'You lose the point…'),
              style: bold(30, d.won ? sunColor : _loseColor)),
          if (d.choice.habit case final h?)
            if (!_before.contains(h))
              Text(tr('癖を見抜いた：${h.label}', 'Habit spotted: ${h.label}'), style: bold(15, _winColor))
            else if (d.won)
              Text(tr('癖を突いて、流れが大きく来た。', 'You hit their weak spot. Momentum surges.'), style: bold(15, _winColor)),
          if (_gameEnded) Text('${_m.lastCall}'),
          const SizedBox(height: 12),
          NextButton(tr('続ける', 'Continue'), _continue),
        ],
      ];

  List<Widget> _playPanel() => [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Text('${_m.lastCall}', style: bold(22, Colors.white)),
        ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _face(64),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_m.foe.name}', style: bold(17, Colors.white)),
              Text('${tr('${_m.foe.style.label}の型。', '${_m.foe.style.label} style. ')}${_m.opponent.intro}',
                  style: const TextStyle(fontSize: 14, height: 1.45, color: _softColor)),
              const SizedBox(height: 6),
              _habits,
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        SideButton(tr('勝負どころまで進める', 'Skip to the next big point'), _skip, color: sunColor),
      ];
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile(this.c, this.onTap);
  final Choice c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = c.special ? inkColor : Colors.white;
    final note = [
      '${c.shot.mine.label}',
      if (c.habit != null && !c.hidden) tr('癖を突く', 'Exploits their habit'),
      if (c.special) tr('決め技：1試合に1回だけ', 'Signature: once per match'),
      if (c.read) tr('相手に読まれている', 'They have seen it'),
      if (c.shot.fatigue > 1) tr('疲れる', 'Tiring'),
      if (c.shot.swing == 2) tr('流れが大きく動く', 'Big swing'),
    ].join(tr('・', ' · '));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: c.special ? sunColor : const Color(0xff382d23),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${c.shot.label}', style: bold(17, ink)),
                  Text(note, style: TextStyle(fontSize: 13, height: 1.35, color: c.special ? inkColor : _softColor)),
                ]),
              ),
              const SizedBox(width: 10),
              Text('${c.odds.label}',
                  style: bold(16, c.special ? inkColor : switch (c.odds) { Odds.good => _winColor, Odds.even => Colors.white, Odds.bad => _loseColor })),
            ]),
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
    TableRow row(Side side, Say name) {
      int of((int, int) s) => side == Side.me ? s.$1 : s.$2;
      Widget cell(String t, {bool strong = false}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(t,
                textAlign: TextAlign.center,
                style: digits(strong ? 25 : 22, strong ? sunColor : Colors.white)),
          );
      return TableRow(children: [
        Row(children: [
          SizedBox(
            width: 16,
            child: m.server == side
                ? Semantics(
                    label: tr('サーブ', 'Serving'),
                    child: const Align(alignment: Alignment.centerLeft, child: CircleAvatar(radius: 4, backgroundColor: ballColor)))
                : null,
          ),
          Expanded(child: Text('$name', maxLines: 1, overflow: TextOverflow.ellipsis, style: bold(16, Colors.white))),
        ]),
        for (var i = 0; i < 3; i++)
          cell(i < m.sets.length
              ? '${of(m.sets[i])}'
              : i == m.sets.length && m.winner == null
                  ? '${side == Side.me ? m.myGames : m.foeGames}'
                  : ''),
        cell(points[side.index], strong: true),
      ]);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xeb101a23), borderRadius: BorderRadius.circular(10)),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(), 1: FixedColumnWidth(28), 2: FixedColumnWidth(28), 3: FixedColumnWidth(28), 4: FixedColumnWidth(44)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [row(Side.me, m.hero.name), row(Side.foe, m.foe.name)],
      ),
    );
  }
}

class _Meters extends StatelessWidget {
  const _Meters(this.m);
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
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(children: [
        Text('${tr('疲労', 'Fatigue')} ${m.fatigue.round()}', style: const TextStyle(fontSize: 14, color: _softColor)),
        const SizedBox(width: 8),
        SizedBox(
          width: 110,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(value: m.fatigue / 100, minHeight: 6, backgroundColor: const Color(0xff4a3d31), color: const Color(0xffe58a62)),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 90,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
                value: (.5 + m.momentum / 9).clamp(0, 1), minHeight: 6, backgroundColor: const Color(0xffb4533a), color: const Color(0xff4d9bd6)),
          ),
        ),
        const SizedBox(width: 8),
        Text('${tr('流れ：', 'Momentum: ')}$flow', style: bold(14, m.momentum < -.6 ? _loseColor : m.momentum > .6 ? _winColor : _softColor)),
      ]),
    );
  }
}

Widget _summary(BuildContext context, TennisMatch m) {
  final won = m.winner == Side.me;
  return page(
    banner: Scenery(won ? 'serve' : courtArt(m.surface, m.trait),
        title: won ? tr('勝利', 'Victory') : tr('敗戦', 'Defeat'), sub: '${m.opponent.round}${tr('・対 ', ' · vs ')}${m.foe.name}'),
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
                Text('${d.choice.shot.label}${tr('（', ' (')}${d.choice.odds.label}${tr('）', ')')}', style: bold(16)),
                Text('${d.title}  ${d.score}', style: const TextStyle(fontSize: 13, color: subColor)),
              ]),
            ),
          ]),
        ),
    ],
  );
}
