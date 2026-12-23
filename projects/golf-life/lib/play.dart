import 'dart:async';

import 'package:flutter/material.dart' hide Hero;

import 'course.dart';
import 'game/data.dart';
import 'game/tournament.dart';
import 'text.dart';
import 'theme.dart';

/// 大会1つ。朝の作戦 → 進行 → 勝負どころ → 結果。
class PlayView extends StatefulWidget {
  const PlayView(this.tournament, {super.key, required this.onDone, this.prize});
  final Tournament tournament;

  /// プロの大会なら、順位から賞金の文を作る。
  final String Function(int rank)? prize;
  final VoidCallback onDone;

  @override
  State<PlayView> createState() => _PlayViewState();
}

class _PlayViewState extends State<PlayView> {
  Tournament get _t => widget.tournament;
  Timer? _timer;

  /// 選んだ直後の結果。「続ける」を押すまで出しておく。
  Decision? _result;
  bool _focusing = false, _focusBack = false;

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
    if (!_t.stopped) _timer = Timer.periodic(const Duration(milliseconds: 1000), (_) => _step());
  }

  void _step() => setState(() {
        _t.step();
        if (_t.stopped) _timer?.cancel();
      });

  void _skip() => setState(() {
        _timer?.cancel();
        while (!_t.stopped) {
          _t.step();
        }
      });

  void _plan(Plan p) {
    setState(() => _t.choosePlan(p));
    _run();
  }

  void _choose(Choice c) => setState(() {
        final left = _t.focus - (_focusing ? 1 : 0);
        _result = _t.choose(c, withFocus: _focusing);
        _focusBack = _t.focus > left;
        _focusing = false;
      });

  void _continue() {
    setState(() => _result = null);
    _run();
  }

  @override
  Widget build(BuildContext context) {
    if (_t.outcome != null && _result == null) return _Summary(_t, onDone: widget.onDone, prize: widget.prize);
    final moment = _result?.moment ?? _t.moment;
    return SafeArea(
      child: LayoutBuilder(
        builder: (_, box) => SingleChildScrollView(
          // 場面が変わったら、いちばん上から見せる
          key: ValueKey((moment, _t.needsPlan, _result)),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _Header(_t, when: moment?.when),
            const SizedBox(height: 10),
            if (moment != null) ...[
              SizedBox(
                height: (box.maxHeight * .37).clamp(200, 460),
                child: CourseView(
                  scene: moment.scene,
                  shape: _t.hero.shape,
                  picked: _result == null ? null : moment.choices.indexOf(_result!.choice),
                  succeeded: _result?.succeeded ?? false,
                ),
              ),
              const SizedBox(height: 10),
              if (_result == null) ..._momentPanel(moment) else ..._resultPanel(_result!),
            ] else ...[
              ClipRRect(borderRadius: BorderRadius.circular(16), child: ArtHeader(_t.hero.art(_t.event.art), height: (box.maxHeight * .26).clamp(120, 280))),
              if (_t.needsPlan) ..._planPanel() else ..._playPanel(),
            ],
          ]),
        ),
      ),
    );
  }

  List<Widget> _planPanel() => [
        Text(_t.call, style: title(18)),
        const SizedBox(height: 14),
        Text(planHeading, style: title(17, turf)),
        const SizedBox(height: 6),
        for (final p in Plan.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              onTap: () => _plan(p),
              child: Row(children: [
                Icon(const [Icons.trending_up, Icons.balance, Icons.shield_outlined][p.index], color: const [clay, turf, navy][p.index], size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.label, style: title(18)), Text(p.note, style: small)]),
                ),
              ]),
            ),
          ),
      ];

  List<Widget> _momentPanel(Moment m) => [
        Text(m.title, style: title(18, clay)),
        Text(m.scene.text, style: const TextStyle(fontSize: 15.5, height: 1.45)),
        if (m.rivalNote.isNotEmpty)
          _Says(_t.hero.art(rivalArts[_t.rivalWho]), m.rivalNote),
        if (m.advice case final n?) _Says(_t.hero.art(_t.caddie!.art), _t.hero.say(caddieSays(_t.caddie!.name, n + 1))),
        const SizedBox(height: 8),
        _FocusBar(_t.focus, on: _focusing, onTap: _t.focus == 0 ? null : () => setState(() => _focusing = !_focusing)),
        const SizedBox(height: 8),
        for (final (i, c) in m.choices.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ChoiceTile(i + 1, c, say: _t.hero.say, first: Decision.firstOf(m), focus: _focusing, onTap: () => _choose(c)),
          ),
      ];

  List<Widget> _resultPanel(Decision d) {
    final color = d.succeeded ? turf : clay, o = d.choice.option;
    return [
      // 球が止まってから結果を出す
      _After(
        key: ValueKey(d),
        delay: const Duration(milliseconds: 1000),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(d.succeeded ? success : failure, style: bold(16, color)),
          Text(d.isFirst ? lieName(d.succeeded, o.good, o.bad) : resultName(d.delta), style: title(32, color)),
          Text(d.choice.label),
          if (_focusBack) Text(focusBack, style: bold(15, gold)),
          if (_t.call.isNotEmpty) Text(_t.call, style: bold(16)),
          const SizedBox(height: 14),
          FilledButton(onPressed: _continue, child: Text(d.isFirst ? nextShot : continueLabel)),
        ]),
      ),
    ];
  }

  List<Widget> _playPanel() => [
        SizedBox(height: 58, child: Text(_t.call, style: title(18))),
        _Leaderboard(_t),
        const SizedBox(height: 8),
        TextButton(onPressed: _skip, child: Text(skipAhead, style: bold(16, turf))),
      ];
}

/// 顔と、ひとこと。
class _Says extends StatelessWidget {
  const _Says(this.art, this.text);
  final String art, text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Portrait(art, size: 34),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: small.copyWith(color: ink))),
        ]),
      );
}

/// 集中力の残りと、次の一打に使うかどうか。
class _FocusBar extends StatelessWidget {
  const _FocusBar(this.left, {required this.on, required this.onTap});
  final int left;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        selected: on,
        onTap: onTap,
        child: Row(children: [
          Text(focusHeading, style: bold(14, gold)),
          const SizedBox(width: 8),
          Dots(left, Tournament.maxFocus, color: gold, size: 12),
          const SizedBox(width: 10),
          Expanded(child: Text(left == 0 ? focusOut : focusHint, style: small.copyWith(fontSize: 11.5, height: 1.25))),
          if (left > 0) ...[
            const SizedBox(width: 6),
            Icon(on ? Icons.check_box : Icons.check_box_outline_blank, color: on ? turf : sub),
            Text(focusUse, style: bold(14, on ? turf : sub)),
          ],
        ]),
      );
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile(this.number, this.choice, {required this.say, required this.first, required this.focus, required this.onTap});
  final int number;
  final Choice choice;
  final String Function(String) say;

  /// 続きのある1打目か。
  final bool first;
  final bool focus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final o = choice.option, odds = choice.odds(focus: focus);
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(children: [
        CircleAvatar(radius: 13, backgroundColor: ink, child: Text('$number', style: title(14, Colors.white).copyWith(height: 1))),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(choice.label, style: bold(16)),
            Wrap(spacing: 6, runSpacing: 2, children: [
              Text(o.ability.label, style: small),
              for (final m in choice.marks) Tag(say(m.text), m.good ? turf : clay),
            ]),
            Text(first ? firstStakes(o.good, o.bad) : stakes(o.good, o.bad), style: small),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          width: 68,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: switch (odds) { Odds.good => turf, Odds.even => gold, Odds.hard => clay },
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(odds.label, textAlign: TextAlign.center, style: bold(14, Colors.white)),
        ),
      ]),
    );
  }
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
        builder: (_, t, child) =>
            Visibility(visible: t == 1, maintainSize: true, maintainAnimation: true, maintainState: true, child: child!),
        child: child,
      );
}

class _Header extends StatelessWidget {
  const _Header(this.t, {this.when});
  final Tournament t;
  final String? when;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xff2b4a38), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Text(scoreLabel(t.me.total), style: title(32, t.me.total < 0 ? const Color(0xffffb3a0) : Colors.white).copyWith(height: 1.2)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${when ?? dayLabel(t.day, t.hole)}  ${rankLabel(t.rankOf(t.me), t.tied(t.me))}', style: bold(16, Colors.white)),
              Text([windLabel(t.wind), formLabel(t.form), t.isTest ? lineLabel(t.gap) : gapLabel(t.gap)].join(separator), style: small.copyWith(color: const Color(0xffd5e2c8))),
            ]),
          ),
        ]),
      );
}

/// 上位5人。自分とライバルが入っていなければ、下に足す。
class _Leaderboard extends StatelessWidget {
  const _Leaderboard(this.t);
  final Tournament t;

  @override
  Widget build(BuildContext context) {
    final all = t.standings, shown = {...all.take(5), t.me, t.rival, ?t.second};
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(leaderboardHeading, style: title(16)),
        for (final e in all.where(shown.contains))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(color: e.isHero ? leaf : null, border: const Border(top: BorderSide(color: line))),
            child: Row(children: [
              SizedBox(width: 34, child: Text('${t.rankOf(e)}', style: title(16, sub))),
              Expanded(
                child: Text(t.hero.say(e.name), style: e.isHero ? bold(16) : e.isRival ? bold(16, clay) : const TextStyle(fontSize: 16, height: 1.35)),
              ),
              Text(scoreLabel(e.total), style: title(17, e.total < 0 ? clay : ink)),
            ]),
          ),
      ]),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.t, {required this.onDone, this.prize});
  final Tournament t;
  final VoidCallback onDone;
  final String Function(int rank)? prize;

  @override
  Widget build(BuildContext context) {
    final rank = t.finalRank, won = rank == 1 && t.outcome == Outcome.won, passed = t.isTest && t.gap <= 0;
    final text = t.isTest
        ? (passed ? passLine : failLine)
        : won
        ? wonLine
        : t.outcome == Outcome.playoffLost
            ? playoffLostLine
            : rank <= 5
                ? topLine
                : alsoRanLine;
    return LayoutBuilder(
      builder: (_, box) => ListView(padding: EdgeInsets.zero, children: [
        ArtHeader(t.hero.art(passed ? 'pass' : won ? 'win' : rank <= 5 ? t.event.art : 'bench'), height: (box.maxHeight * .38).clamp(190, 460)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t.event.name, style: bold(15, sub)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text(
                    t.isTest
                        ? (passed ? passHeadline : failHeadline)
                        : won
                            ? wonHeadline
                            : rankLabel(rank, t.outcome == Outcome.finished && t.tied(t.me)),
                    style: title(42, won || passed ? clay : ink)),
                const SizedBox(width: 14),
                Text(scoreLabel(t.me.total), style: title(24, t.me.total < 0 ? clay : sub)),
                if (t.isTest) ...[const SizedBox(width: 10), Text(rankLabel(rank, t.tied(t.me)), style: title(18, sub))],
              ])),
              Text(text),
              if (prize != null) Text(prize!(rank), style: bold(16, gold)),
              const SizedBox(height: 4),
              for (final (who, e) in [(t.rivalWho, t.rival), if (t.second case final s?) (t.secondWho!, s)])
                _Says(t.hero.art(rivalArts[who]), rivalFinished(rivalShort[who], t.rankOf(e), won || rank < t.rankOf(e))),
              const SizedBox(height: 18),
              Text(decisionsHeading, style: title(18)),
              for (final d in t.decisions)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(d.succeeded ? Icons.check_circle : Icons.cancel,
                        color: d.succeeded ? turf : clay, semanticLabel: d.succeeded ? success : failure),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${d.choice.label}（${d.choice.odds(focus: d.focused).label}）', style: bold(15)),
                        Text(
                          [
                            d.moment.when,
                            d.isFirst ? lieName(d.succeeded, d.choice.option.good, d.choice.option.bad) : resultName(d.delta),
                            if (d.focused) focusHeading,
                          ].join(separator),
                          style: small,
                        ),
                      ]),
                    ),
                  ]),
                ),
              const SizedBox(height: 14),
              FilledButton(onPressed: onDone, child: const Text(continueLabel)),
            ]),
          ),
        ),
      ]),
    );
  }
}
