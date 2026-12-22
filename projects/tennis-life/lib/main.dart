import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'court.dart';
import 'game/data.dart';
import 'game/match.dart';
import 'l10n.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  english = PlatformDispatcher.instance.locale.languageCode != 'ja';
  runApp(const TennisLifeApp());
}

const _ink = Color(0xff14212e), _sub = Color(0xff526273), _line = Color(0xffcdd7e0), _blue = Color(0xff1f5f9e);

class TennisLifeApp extends StatelessWidget {
  const TennisLifeApp({super.key, this.fontFamily});

  /// 画面を撮る道具だけが使う。
  final String? fontFamily;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: tr('テニス人生', 'Tennis Life Story'),
        debugShowCheckedModeBanner: false,
        locale: Locale(english ? 'en' : 'ja'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ja'), Locale('en')],
        theme: ThemeData(
          fontFamily: fontFamily,
          colorScheme: ColorScheme.fromSeed(seedColor: _blue, primary: _blue, surface: const Color(0xfff3f6f9)),
          textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 16, height: 1.5, color: _ink)),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
        home: const SetupScreen(),
      );
}

/// iPad でも間延びしない幅に収める。
Widget _page(Widget child) => Scaffold(
      body: SafeArea(
        child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child)),
      ),
    );

TextStyle _bold(double size, [Color color = _ink]) => TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.35);

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.note, this.trailing, this.selected = false, required this.onTap});
  final String title, note;
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: selected ? const Color(0xffe3eef9) : Colors.white,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: selected ? _blue : _line, width: selected ? 2 : 1),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: _bold(16)),
                      Text(note, style: const TextStyle(fontSize: 13, color: _sub, height: 1.4)),
                    ]),
                  ),
                  if (trailing != null) ...[const SizedBox(width: 10), trailing!],
                ]),
              ),
            ),
          ),
        ),
      );
}

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  Player _hero = heroes.first;
  Opponent _foe = opponents.first;

  @override
  Widget build(BuildContext context) => _page(ListView(padding: const EdgeInsets.all(20), children: [
        Text(tr('テニス人生', 'Tennis Life Story'), style: _bold(30)),
        Text(tr('試合だけの試作です。勝負どころで打ち方を選びます。', 'Match prototype. Pick your shot when it matters most.')),
        const SizedBox(height: 20),
        Text(tr('あなたの型', 'Your style'), style: _bold(18)),
        const SizedBox(height: 8),
        for (final h in heroes)
          _Tile(
            title: '${h.style.label}',
            note: '${h.style.note}',
            selected: h == _hero,
            onTap: () => setState(() => _hero = h),
          ),
        const SizedBox(height: 14),
        Text(tr('相手', 'Opponent'), style: _bold(18)),
        const SizedBox(height: 8),
        for (final o in opponents)
          _Tile(
            title: '${o.player.name}',
            note: '${o.round}${tr('・', ' · ')}${o.surface.label}\n${o.intro}',
            selected: o == _foe,
            onTap: () => setState(() => _foe = o),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(_hero, _foe))),
          child: Text(tr('試合を始める', 'Start the match'), style: _bold(17, Colors.white)),
        ),
      ]));
}

class MatchScreen extends StatefulWidget {
  const MatchScreen(this.hero, this.opponent, {super.key, this.random});
  final Player hero;
  final Opponent opponent;
  final Random? random;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  late final TennisMatch _m = TennisMatch(widget.hero, widget.opponent, random: widget.random);
  Timer? _timer;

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

  void _step() => setState(() {
        _m.playGame();
        if (_m.moment != null || _m.winner != null) _timer?.cancel();
      });

  void _skip() => setState(() {
        _timer?.cancel();
        while (_m.moment == null && _m.winner == null) {
          _m.playGame();
        }
      });

  void _choose(Choice c) => setState(() {
        _scene = _m.moment!.scene;
        _result = _m.choose(c);
        _gameEnded = _m.myPoints + _m.foePoints == 0;
      });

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
      child: _page(over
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
        Text('${m.title}', style: _bold(19, const Color(0xffa4492a))),
        Text('${m.scene.text}'),
        const SizedBox(height: 8),
        for (final c in m.choices)
          _Tile(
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
            style: _bold(24, d.won ? _blue : const Color(0xffa4492a))),
        Text('${d.choice.shot.label}'),
        if (_gameEnded) Text('${_m.lastCall}'),
        const SizedBox(height: 14),
        FilledButton(onPressed: _continue, child: Text(tr('続ける', 'Continue'), style: _bold(17, Colors.white))),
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
          color: switch (odds) { Odds.good => _blue, Odds.even => _sub, Odds.bad => const Color(0xffa4492a) },
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text('${odds.label}', textAlign: TextAlign.center, style: _bold(14, Colors.white)),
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
                style: _bold(18, strong ? ballColor : Colors.white).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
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
          Expanded(child: Text('$name', maxLines: 1, overflow: TextOverflow.ellipsis, style: _bold(16, Colors.white))),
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
      decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(8)),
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
        Text('${tr('疲労', 'Fatigue')} ${m.fatigue.round()}', style: const TextStyle(fontSize: 14, color: _sub)),
        const SizedBox(width: 8),
        SizedBox(
          width: 110,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(value: m.fatigue / 100, minHeight: 6, backgroundColor: _line, color: const Color(0xffa4492a)),
          ),
        ),
        const SizedBox(width: 16),
        Text('${tr('流れ：', 'Momentum: ')}$flow', style: const TextStyle(fontSize: 14, color: _sub)),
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
      Text(won ? tr('勝利', 'Victory') : tr('敗戦', 'Defeat'), style: _bold(34, won ? _blue : const Color(0xffa4492a))),
      Text(m.scoreText, style: _bold(26)),
      Text('${m.opponent.round}${tr('・対 ', ' · vs ')}${m.foe.name}'),
      const SizedBox(height: 22),
      Text(tr('勝負どころ', 'Big points'), style: _bold(18)),
      for (final d in m.decisions)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(d.won ? Icons.check_circle : Icons.cancel,
                color: d.won ? _blue : const Color(0xffa4492a), semanticLabel: d.won ? tr('取った', 'Won') : tr('落とした', 'Lost')),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${d.choice.shot.label}${tr('（', ' (')}${d.choice.odds.label}${tr('）', ')')}', style: _bold(16)),
                Text('${d.title}  ${d.score}', style: const TextStyle(fontSize: 13, color: _sub)),
              ]),
            ),
          ]),
        ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => Navigator.of(context)
            .pushReplacement(MaterialPageRoute<void>(builder: (_) => MatchScreen(m.hero, m.opponent))),
        child: Text(tr('同じ相手ともう一度', 'Rematch'), style: _bold(17, Colors.white)),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('型と相手を選び直す', 'Change style and opponent'))),
    ]);
  }
}
