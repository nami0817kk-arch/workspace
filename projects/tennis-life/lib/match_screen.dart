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
                    const SizedBox(height: 6),
                    _Habits(_m, result != null && !_settled ? _before : _m.known),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: (box.maxHeight * .37).clamp(190, 420),
                      child: CourtView(
                        surface: _m.surface,
                        scene: moment?.scene ?? result?.scene,
                        strokes: result == null ? const [] : result.rally.take(_shown).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (moment != null)
                      ..._momentPanel(moment)
                    else if (result != null)
                      ..._resultPanel(result)
                    else
                      ..._playPanel(),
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
              if (c.habit != null && !c.hidden) tr('癖を突く', 'Exploits their habit'),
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
        for (final (i, s) in d.rally.take(_shown).indexed)
          Text('${s.text}', style: i == _shown - 1 ? bold(17) : const TextStyle(fontSize: 15, color: subColor)),
        const SizedBox(height: 6),
        if (!_settled)
          TextButton(onPressed: _settle, child: Text(tr('結果へ', 'Skip to the result')))
        else ...[
          Text(d.won ? tr('決まった！', 'You win the point!') : tr('取られた……', 'You lose the point…'),
              style: bold(24, d.won ? blueColor : redColor)),
          if (d.choice.habit case final h?)
            if (!_before.contains(h))
              Text(tr('癖を見抜いた：${h.label}', 'Habit spotted: ${h.label}'), style: bold(15, blueColor))
            else if (d.won)
              Text(tr('癖を突いて、流れが大きく来た。', 'You hit their weak spot. Momentum surges.'), style: bold(15, blueColor)),
          if (_gameEnded) Text('${_m.lastCall}'),
          const SizedBox(height: 12),
          FilledButton(onPressed: _continue, child: Text(tr('続ける', 'Continue'), style: bold(17, Colors.white))),
        ],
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

/// 相手の癖。見抜くまでは「？」。
class _Habits extends StatelessWidget {
  const _Habits(this.m, this.known);
  final TennisMatch m;
  final Set<Habit> known;

  @override
  Widget build(BuildContext context) => HabitLine(m.opponent.habits, known);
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
        SizedBox(
          width: 90,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
                value: (.5 + m.momentum / 9).clamp(0, 1), minHeight: 8, backgroundColor: redColor, color: blueColor),
          ),
        ),
        const SizedBox(width: 8),
        Text('${tr('流れ：', 'Momentum: ')}$flow', style: bold(14, m.momentum < -.6 ? redColor : m.momentum > .6 ? blueColor : subColor)),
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
