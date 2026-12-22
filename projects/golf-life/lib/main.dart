import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'course.dart';
import 'game/data.dart';
import 'game/tournament.dart';
import 'text.dart';

void main() => runApp(const GolfLifeApp());

const _ink = Color(0xff17302b), _sub = Color(0xff516a64), _line = Color(0xffc3d6d0);
const _turf = Color(0xff2c7550), _flag = Color(0xffb23528), _paper = Color(0xffeef5f3);

class GolfLifeApp extends StatelessWidget {
  const GolfLifeApp({super.key, this.fontFamily});

  /// 画面を撮る道具だけが使う。
  final String? fontFamily;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appTitle,
        debugShowCheckedModeBanner: false,
        locale: const Locale('ja'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ja')],
        theme: ThemeData(
          fontFamily: fontFamily,
          colorScheme: ColorScheme.fromSeed(seedColor: _turf, primary: _turf, surface: _paper),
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
const _small = TextStyle(fontSize: 13, color: _sub, height: 1.4);

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.note, this.leading, this.trailing, this.selected = false, required this.onTap});
  final String title, note;
  final Widget? leading, trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: selected ? const Color(0xffdcece3) : Colors.white,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: selected ? _turf : _line, width: selected ? 2 : 1),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 10)],
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: _bold(16)),
                      Text(note, style: _small),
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
  Golfer _hero = heroes.first;
  Event _event = events.first;

  @override
  Widget build(BuildContext context) => _page(ListView(padding: const EdgeInsets.all(20), children: [
        Text(appTitle, style: _bold(32)),
        Text(appSubtitle, style: _bold(15, _sub)),
        const SizedBox(height: 10),
        const Text(prototypeNote),
        const SizedBox(height: 18),
        Text(chooseHero, style: _bold(18)),
        const SizedBox(height: 8),
        for (final h in heroes)
          _Tile(
            title: h.name,
            // 全部同じ選手には、得意の欄を出さない
            note: h.abilities.toSet().length == 1 ? h.note : '${h.note}\n$strengths：${h.best.map((a) => a.label).join(separator)}',
            selected: h == _hero,
            onTap: () => setState(() => _hero = h),
          ),
        const SizedBox(height: 12),
        Text(chooseEvent, style: _bold(18)),
        const SizedBox(height: 8),
        for (final e in events)
          _Tile(
            title: e.name,
            note: '${e.grade}\n${e.note}',
            selected: e == _event,
            onTap: () => setState(() => _event = e),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EventScreen(_hero, _event))),
          child: Text(startEvent, style: _bold(17, Colors.white)),
        ),
      ]));
}

class EventScreen extends StatefulWidget {
  const EventScreen(this.hero, this.event, {super.key, this.random});
  final Golfer hero;
  final Event event;
  final Random? random;

  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen> {
  late final Tournament _t = Tournament(widget.hero, widget.event, random: widget.random);
  Timer? _timer;

  /// 選んだ直後の結果。「続ける」を押すまで出しておく。
  Decision? _result;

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

  bool get _stopped => _t.moment != null || _t.outcome != null;

  void _run() {
    _timer?.cancel();
    if (!_stopped) _timer = Timer.periodic(const Duration(milliseconds: 1000), (_) => _step());
  }

  void _step() => setState(() {
        _t.step();
        if (_stopped) _timer?.cancel();
      });

  void _skip() => setState(() {
        _timer?.cancel();
        while (!_stopped) {
          _t.step();
        }
      });

  void _choose(Choice c) => setState(() => _result = _t.choose(c));

  void _continue() {
    setState(() => _result = null);
    _run();
  }

  @override
  Widget build(BuildContext context) {
    final over = _t.outcome != null && _result == null;
    final moment = _result?.moment ?? _t.moment;
    return PopScope(
      canPop: over,
      child: _page(over
          ? _Summary(_t)
          : LayoutBuilder(
              builder: (_, box) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _Header(_t, when: moment?.when),
                  const SizedBox(height: 8),
                  if (moment == null)
                    ..._playPanel()
                  else ...[
                    SizedBox(
                      height: (box.maxHeight * .42).clamp(210, 460),
                      child: CourseView(
                        scene: moment.scene,
                        picked: _result == null ? null : moment.choices.indexOf(_result!.choice),
                        succeeded: _result?.succeeded ?? false,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_result == null) ..._momentPanel(moment) else ..._resultPanel(_result!),
                  ],
                ]),
              ),
            )),
    );
  }

  List<Widget> _momentPanel(Moment m) => [
        Text(m.title, style: _bold(18, _flag)),
        Text(m.scene.text),
        const SizedBox(height: 8),
        for (final (i, c) in m.choices.indexed)
          _Tile(
            leading: CircleAvatar(radius: 12, backgroundColor: _ink, child: Text('${i + 1}', style: _bold(14, Colors.white))),
            title: c.label,
            note: '${c.option.ability.label}\n${stakes(c.option.good, c.option.bad)}',
            trailing: _OddsTag(c.odds),
            onTap: () => _choose(c),
          ),
      ];

  List<Widget> _resultPanel(Decision d) => [
        // 球が止まってから結果を出す
        _After(
          key: ValueKey(d),
          delay: const Duration(milliseconds: 1000),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(d.succeeded ? success : failure, style: _bold(16, d.succeeded ? _turf : _flag)),
            Text(resultName(d.delta), style: _bold(30, d.succeeded ? _turf : _flag)),
            Text(d.choice.label),
            if (_t.call.isNotEmpty) Text(_t.call, style: _bold(16)),
            const SizedBox(height: 14),
            FilledButton(onPressed: _continue, child: Text(continueLabel, style: _bold(17, Colors.white))),
          ]),
        ),
      ];

  List<Widget> _playPanel() => [
        SizedBox(height: 58, child: Text(_t.call, style: const TextStyle(fontSize: 18, height: 1.5))),
        _Leaderboard(_t),
        const SizedBox(height: 8),
        TextButton(onPressed: _skip, child: Text(skipAhead, style: _bold(16, _turf))),
      ];
}

/// [delay] のあとに現れる。動きを減らす設定ではすぐ出す。
class _After extends StatelessWidget {
  const _After({super.key, required this.delay, required this.child});
  final Duration delay;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : delay,
        builder: (_, t, child) => Visibility(visible: t == 1, maintainSize: true, maintainAnimation: true, maintainState: true, child: child!),
        child: child,
      );
}

class _OddsTag extends StatelessWidget {
  const _OddsTag(this.odds);
  final Odds odds;

  @override
  Widget build(BuildContext context) => Container(
        width: 70,
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: switch (odds) { Odds.good => _turf, Odds.even => _sub, Odds.hard => _flag },
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(odds.label, textAlign: TextAlign.center, style: _bold(14, Colors.white)),
      );
}

class _Header extends StatelessWidget {
  const _Header(this.t, {this.when});
  final Tournament t;
  final String? when;

  @override
  Widget build(BuildContext context) {
    final score = t.me.total;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        Text(scoreLabel(score), style: _bold(30, score < 0 ? const Color(0xffff9d8f) : Colors.white)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${when ?? dayLabel(t.day, t.hole)}  ${rankLabel(t.rankOf(t.me), t.tied(t.me))}', style: _bold(16, Colors.white)),
            Text([windLabel(t.wind), formLabel(t.form), gapLabel(t.gap)].join(separator),
                style: const TextStyle(fontSize: 13, color: Color(0xffc3d6d0), height: 1.4)),
          ]),
        ),
      ]),
    );
  }
}

/// 上位5人。自分が入っていなければ、いちばん下に足す。
class _Leaderboard extends StatelessWidget {
  const _Leaderboard(this.t);
  final Tournament t;

  @override
  Widget build(BuildContext context) {
    final all = t.standings, rows = all.take(5).toList();
    if (!rows.contains(t.me)) rows.add(t.me);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(leaderboardHeading, style: _bold(16)),
      for (final e in rows)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: e.isHero ? const Color(0xffdcece3) : null,
            border: const Border(bottom: BorderSide(color: _line)),
          ),
          child: Row(children: [
            SizedBox(width: 36, child: Text('${t.rankOf(e)}', style: _bold(16, _sub))),
            Expanded(child: Text(e.name, style: e.isHero ? _bold(16) : null)),
            Text(scoreLabel(e.total), style: _bold(17, e.total < 0 ? _flag : _ink)),
          ]),
        ),
    ]);
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.t);
  final Tournament t;

  @override
  Widget build(BuildContext context) {
    final rank = t.rankOf(t.me), won = t.outcome == Outcome.won, missed = t.outcome == Outcome.missedCut;
    final lostPlayoff = t.outcome == Outcome.playoffLost;
    final line = won
        ? wonLine
        : missed
            ? missedLine
            : lostPlayoff
                ? playoffLostLine
                : rank <= 10
                    ? topTenLine
                    : alsoRanLine;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(t.event.name, style: _bold(16, _sub)),
      Text(won ? wonHeadline : missed ? missedHeadline : lostPlayoff ? rankLabel(2, false) : rankLabel(rank, t.tied(t.me)),
          style: _bold(38, won ? _turf : _ink)),
      Text(scoreLabel(t.me.total), style: _bold(24, t.me.total < 0 ? _flag : _ink)),
      Text(line),
      const SizedBox(height: 22),
      Text(decisionsHeading, style: _bold(18)),
      for (final d in t.decisions)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(d.succeeded ? Icons.check_circle : Icons.cancel,
                color: d.succeeded ? _turf : _flag, semanticLabel: d.succeeded ? success : failure),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${d.choice.label}（${d.choice.odds.label}）', style: _bold(16)),
                Text([d.moment.when, d.choice.option.ability.label, resultName(d.delta)].join(separator), style: _small),
              ]),
            ),
          ]),
        ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => EventScreen(t.hero, t.event))),
        child: Text(playAgain, style: _bold(17, Colors.white)),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(chooseAgain, style: _bold(16, _turf))),
    ]);
  }
}
