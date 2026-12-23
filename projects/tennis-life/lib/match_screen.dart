import 'dart:async';

import 'package:flutter/material.dart';

import 'court.dart';
import 'game/data.dart';
import 'game/match.dart';
import 'l10n.dart';
import 'ui.dart';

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

  /// 選んだ直後の場面と結果。「続ける」を押すまで出しておく。
  Scene? _scene;
  Decision? _result;
  bool _gameEnded = false;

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
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) => _step());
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
    setState(() {
      _scene = _m.moment!.scene;
      _result = _m.choose(c);
      _gameEnded = _m.myPoints + _m.foePoints == 0;
    });
    _report();
  }

  void _continue() {
    setState(() {
      _scene = null;
      _result = null;
    });
    if (_m.winner == null) _run();
  }

  @override
  Widget build(BuildContext context) {
    final moment = _m.moment;
    final over = _m.winner != null && _result == null;
    return PopScope(
      canPop: over,
      child: page(over
          ? _Summary(_m)
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: LayoutBuilder(
                builder: (_, box) => SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _Scoreboard(_m),
                    const SizedBox(height: 8),
                    _Meters(_m),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: (box.maxHeight * .4).clamp(200, 420),
                      child: CourtView(
                        surface: _m.surface,
                        scene: moment?.scene ?? _scene,
                        shot: _result?.choice.shot,
                        won: _result?.won ?? false,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (moment != null) ..._momentPanel(moment) else if (_result != null) ..._resultPanel(_result!) else ..._playPanel(),
                  ]),
                ),
              ),
            )),
    );
  }

  List<Widget> _momentPanel(Moment m) => [
        Text('${m.title}', style: bold(19, redColor)),
        Text('${m.scene.text}'),
        const SizedBox(height: 8),
        for (final c in m.choices)
          Tile(
            title: c.special ? '${tr('決め技：', 'Signature: ')}${c.shot.label}' : '${c.shot.label}',
            note: [
              '${c.shot.mine.label}',
              if (c.special) tr('1試合に1回だけ', 'Once per match'),
              if (c.read) tr('相手に読まれている', 'They have seen it'),
              if (c.shot.fatigue > 1) tr('疲れる', 'Tiring'),
              if (c.shot.swing == 2) tr('流れが大きく動く', 'Big swing'),
            ].join(tr('・', ' · ')),
            trailing: _OddsTag(c.odds),
            onTap: () => _choose(c),
          ),
      ];

  List<Widget> _resultPanel(Decision d) => [
        Text(d.won ? tr('決まった！', 'You win the point!') : tr('取られた……', 'You lose the point…'),
            style: bold(24, d.won ? blueColor : redColor)),
        Text('${d.choice.shot.label}'),
        if (_gameEnded) Text('${_m.lastCall}'),
        const SizedBox(height: 14),
        FilledButton(onPressed: _continue, child: Text(tr('続ける', 'Continue'), style: bold(17, Colors.white))),
      ];

  List<Widget> _playPanel() => [
        SizedBox(height: 56, child: Text('${_m.lastCall}', style: const TextStyle(fontSize: 17, height: 1.5))),
        TextButton(onPressed: _skip, child: Text(tr('勝負どころまで進める', 'Skip to the next big point'))),
      ];
}

class _OddsTag extends StatelessWidget {
  const _OddsTag(this.odds);
  final Odds odds;

  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(minWidth: english ? 74 : 52),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: switch (odds) { Odds.good => blueColor, Odds.even => subColor, Odds.bad => redColor },
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text('${odds.label}', textAlign: TextAlign.center, style: bold(14, Colors.white)),
      );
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
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text(t,
                textAlign: TextAlign.center,
                style: bold(18, strong ? ballColor : Colors.white).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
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
      decoration: BoxDecoration(color: inkColor, borderRadius: BorderRadius.circular(8)),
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
    final flow = m.momentum > .8
        ? tr('こちら', 'With you')
        : m.momentum < -.8
            ? tr('相手', 'Against you')
            : tr('互角', 'Level');
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(children: [
        Text('${tr('疲労', 'Fatigue')} ${m.fatigue.round()}', style: const TextStyle(fontSize: 14, color: subColor)),
        const SizedBox(width: 8),
        SizedBox(
          width: 110,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(value: m.fatigue / 100, minHeight: 6, backgroundColor: lineColor, color: redColor),
          ),
        ),
        const SizedBox(width: 16),
        Text('${tr('流れ：', 'Momentum: ')}$flow', style: const TextStyle(fontSize: 14, color: subColor)),
      ]),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.m);
  final TennisMatch m;

  @override
  Widget build(BuildContext context) {
    final won = m.winner == Side.me;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(won ? tr('勝利', 'Victory') : tr('敗戦', 'Defeat'), style: bold(34, won ? blueColor : redColor)),
      Text(m.scoreText, style: bold(26)),
      Text('${m.opponent.round}${tr('・対 ', ' · vs ')}${m.foe.name}'),
      const SizedBox(height: 22),
      Text(tr('勝負どころ', 'Big points'), style: bold(18)),
      for (final d in m.decisions)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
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
      const SizedBox(height: 20),
      NextButton(tr('大会へ戻る', 'Back to the event'), () => Navigator.of(context).pop()),
    ]);
  }
}
