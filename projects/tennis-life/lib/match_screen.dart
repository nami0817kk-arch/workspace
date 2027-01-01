import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'game/match.dart';
import 'game/rally.dart';
import 'game/season.dart';
import 'game/tactic.dart';
import 'game/tally.dart';
import 'hissatsu_view.dart';
import 'l10n.dart';
import 'stage.dart';
import 'tally_view.dart';
import 'ui.dart';
import 'year_view.dart';

const _softColor = Color(0xffd5e2ec), _winColor = Color(0xff8fe0ff), _loseColor = Color(0xffffa58c);
const _boardColor = Color(0xe6091e32);

/// [loading] コートの用意、[bench] 作戦を決める、[run] 自動で進む、[lead] 大事な1点の前ぶれ、[ask] 勝負をかけるか、[play] その1点、[result] 決着。
enum _Phase { loading, bench, run, lead, ask, play, result }

class MatchScreen extends StatefulWidget {
  const MatchScreen(this.match, {super.key, required this.onFinished, this.ranks, this.past = const [], this.venue = const {}, this.cheer, this.ritual});

  /// 自分と相手の世界の順位。
  final (int, int?)? ranks;

  /// 前に自分で戦った試合（古い順）。答え合わせで、能力ごとの数字をくらべる。
  final List<(List<int>, MatchStats)> past;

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
  var _phase = _Phase.loading;
  bool _opened = false, _reported = false, _cheered = false;

  /// 進め方が替わるたびに増やす。古い待ちは、戻ってきても何もしない。
  int _turn = 0;
  Timer? _timer;

  /// いま映している1点。まだ得点に入っていない。
  Point? _point;

  /// 大事な1点の結果。
  Point? _result;

  /// 流れてきた文。新しいものが先。
  final List<_Line> _log = [];

  /// 前のベンチから後に分かったこと。
  final List<Say> _news = [];

  /// 決めかけの作戦。
  late Tactic _draft = _start();
  int _quick = 9;

  Tactic _start() => _m.my.copy(scheme: _m.open.reduce((a, b) => _m.fitOf(b) > _m.fitOf(a) ? b : a), aim: _m.rumor);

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
      'top': top,
      'ritual': ?widget.ritual,
      'words': {
        'into': tr('決まった', 'WINNER'), 'net': tr('ネット', 'NET'), 'long': tr('アウト', 'OUT'), 'ace': tr('エース', 'ACE'), 'fault': tr('フォルト', 'FAULT'), //
        'double': tr('ダブルフォルト', 'DOUBLE FAULT'), 'mine': tr('あなたの点', 'Your point'), 'foe': tr('相手の点', 'Their point'),
      },
    });
    // 得点は、球が落ちた瞬間に動かす
    _stage.onCall = () {
      if (mounted && (_phase == _Phase.run || _phase == _Phase.play) && _point != null) setState(_settle);
    };
    _stage.onArt = (mine) async {
      if (!mounted || _phase != _Phase.play) return;
      final shot = _result!.strokes.firstWhere((s) => s.mine == mine && s.art != null);
      await _showArt((done) => Hissatsu(shot.art!, shot.stage, key: ValueKey(mine), foe: mine ? null : _m.opponent, brief: true, done: done));
    };
    if (mounted) _m.bench ? _bench() : _run();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _turn++;
    _stage.stop(this);
    super.dispose();
  }

  void _bench() {
    _turn++;
    _timer?.cancel();
    _stage.idle();
    setState(() {
      if (_m.count.isNotEmpty) _draft = _m.my;
      _phase = _Phase.bench;
    });
  }

  void _sit() {
    if (_m.count.isNotEmpty && !_draft.same(_m.my)) {
      _log.insert(0, _Line(Say('${_draft.scheme.label.ja}・${_draft.aim.label.ja}ねらいでいく', '${_draft.scheme.label.en}, aiming at the ${_draft.aim.label.en.toLowerCase()}')));
      _quick = 9;
    }
    _m.sit(_draft);
    _news.clear();
    // 大事な1点の前に手を替えたときは、そこへ戻る
    _m.moment != null ? _lead(_m.moment!) : _run();
  }

  /// どの点も、サーブから決着まで見せる。手を替えた直後と10点に1点はふつうの速さ、残りは早回し。
  /// どちらも、球が落ちた瞬間に得点が動く。
  Future<void> _run() async {
    final turn = ++_turn;
    _timer?.cancel();
    setState(() => _phase = _Phase.run);
    while (_m.winner == null && !_m.bench) {
      final p = _m.drawPoint();
      if (p == null) break;
      final slow = _quick >= 9;
      _quick = slow ? 0 : _quick + 1;
      setState(() => _point = p);
      if (_stage.ready.value) {
        final fault = p.strokes.first.serve && p.strokes.length > 1 && p.strokes[1].serve ? 1 : 0, serving = p.server == Side.me;
        await _stage.point({
          'server': p.server.name,
          'ad': p.advantage,
          'fast': !slow,
          'strokes': [for (final s in p.strokes) s.json],
          'aim': const {Target.fore: 1, Target.back: -1, Target.body: 0}[_m.my.aim]!,
          if (_m.my.scheme == Scheme.net) 'rush': fault + (serving ? 2 : 3),
          if (_m.foePlan == Scheme.net) 'foeRush': fault + (serving ? 3 : 2),
          if (_m.foePlan == Scheme.grind) 'deep': 1.6,
        });
      } else {
        final c = Completer<void>();
        _timer = Timer(const Duration(milliseconds: 420), c.complete);
        await c.future;
      }
      if (!mounted || turn != _turn) return;
      setState(_settle);
    }
    _check();
  }

  void _settle() {
    final p = _point;
    if (p == null) return;
    _point = null;
    _take(p);
  }

  void _take(Point p) {
    final games = _m.myGames + _m.foeGames, sets = _m.sets.length, news = _m.settle(p);
    final ended = _m.sets.length > sets || _m.myGames + _m.foeGames > games;
    _log.insert(0, _Line(p.text, won: p.won, score: ended ? '' : _m.pointText, last: p.strokes.last, double: p.strokes.length > 1 && p.strokes.last.serve));
    for (final n in news) {
      _log.insert(0, _Line(n));
    }
    _news.insertAll(0, news.reversed);
    if (ended) _log.insert(0, _Line(_m.lastCall, score: _m.winner != null || _m.sets.length > sets ? '' : '${_m.myGames}-${_m.foeGames}'));
    if (_log.length > 12) _log.removeRange(12, _log.length);
  }

  /// 次に決めることがある所まで飛ばす。
  void _skip() {
    _turn++;
    _timer?.cancel();
    setState(() {
      _settle();
      for (var p = _m.drawPoint(); p != null; p = _m.drawPoint()) {
        _take(p);
      }
    });
    _check();
  }

  /// 進んでいる途中で手を替える。
  void _change() {
    _turn++;
    _timer?.cancel();
    setState(_settle);
    _m.winner == null ? _bench() : _check();
  }

  /// 待たれている側の逆へ、ひと押しで替える。
  void _flip() {
    _turn++;
    _timer?.cancel();
    setState(_settle);
    if (_m.winner != null || _m.bench || _m.moment != null) return _check();
    _draft = _m.my.copy(aim: _m.my.aim.other);
    _sit();
  }

  void _check() {
    if (_m.winner != null) {
      if (!_reported) {
        _reported = true;
        widget.onFinished();
      }
      if (mounted) setState(() {});
    } else if (_m.bench) {
      _bench();
    } else if (_m.moment case final m?) {
      _lead(m);
    }
  }

  Future<void> _lead(Moment m) async {
    final turn = ++_turn, serving = _m.server == Side.me;
    setState(() => _phase = _Phase.lead);
    await _stage.moment({
      'title': '${m.title}',
      'score': '${_m.scoreText} (${_m.pointText})',
      'turn': serving ? 'serving' : 'receiving',
      'server': _m.server.name,
      'ad': _m.advantage,
      'second': false,
      'long': false,
      'me': serving ? const [1.0, 12.2] : [3.0, _m.my.ret == 2 ? 11.0 : 12.6],
      'foe': serving ? [3.2, const [-14.2, -12.4, -10.8][_m.foeStand]] : const [1.0, -12.2],
    });
    if (!mounted || turn != _turn) return;
    setState(() => _phase = _Phase.ask);
    _stage.aim((m.shot ?? _m.plainShot).name);
  }

  /// 出している必殺技の大きな絵。終わるか押されるまで待つ。
  Widget? _art;
  Future<void> _showArt(Hissatsu Function(VoidCallback done) of) async {
    final end = Completer<void>();
    setState(() => _art = of(() {
          if (!end.isCompleted) end.complete();
        }));
    await end.future;
    if (mounted) setState(() => _art = null);
  }

  Future<void> _hit(bool go, {bool special = false}) async {
    final m = _m.moment!, shot = go ? m.shot! : _m.plainShot, p = _m.drawKey(go: go, special: special);
    _foeCame = m.foe;
    _point = p;
    setState(() {
      _result = p;
      _phase = _Phase.play;
    });
    // 3D が映らない端末では、技の絵だけを順に見せる。映るなら、打つ瞬間に 3D の側から呼ばれる（onArt）
    if (!_stage.ready.value) {
      for (final s in p.strokes.where((s) => s.art != null)) {
        await _showArt((done) => Hissatsu(s.art!, s.stage, key: ValueKey(s.mine), foe: s.mine ? null : _m.opponent, done: done));
        if (!mounted) return;
      }
    }
    await _stage.hit({
      'shot': shot.name,
      'name': '${special ? shot.arts[_m.stageOf(shot)] : go ? shot.label : _m.my.scheme.label}',
      'hot': go,
      'won': p.won,
      'strokes': [for (final s in p.strokes) s.json],
    });
    if (!mounted) return;
    setState(() {
      _settle();
      _quick = 0;
      _phase = _Phase.result;
    });
    if (_m.winner != null) _check();
  }

  /// 終わった1点で、相手が必殺技を出したか。
  bool _foeCame = false;

  void _continue() {
    setState(() => _result = null);
    if (_m.winner != null) return;
    _m.bench ? _bench() : _run();
  }

  @override
  Widget build(BuildContext context) {
    final over = _m.winner != null && _result == null;
    return PopScope(canPop: over, child: !over
            ? _court(context)
            : widget.cheer != null && !_cheered && _m.winner == Side.me
                ? CheerView(widget.cheer!, onNext: () => setState(() => _cheered = true))
                : _summary(context, _m, widget.past));
  }

  Widget _court(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top, tall = MediaQuery.sizeOf(context).height;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deepColor,
        body: _phase == _Phase.bench ? _Bench(_m, _draft, _news, onPick: (t) => setState(() => _draft = t), onDone: _sit) : Stack(children: [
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
                onTap: _phase == _Phase.play ? () => _stage.finish(_result!.won) : _phase == _Phase.run && _point != null ? _stage.skip : () {},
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
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_Scoreboard(_m, widget.ranks), const SizedBox(height: 8), _soundButton()]),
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
          if (_art case final a?) Positioned.fill(child: a),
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
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('${m.title}', style: bold(26, Colors.white).copyWith(height: 1.2))),
        const SizedBox(height: 4),
        if (!m.foe)
          Text(
            m.shot == null
                ? tr('決め技は、もう使い切った。', 'Your signature shots are spent.')
                : tr('勝負をかけると取りやすくなるが、体力を使う。この試合であと${_m.goLeft}回。', 'Going for it helps, but costs energy. ${_m.goLeft} left this match.'),
            style: const TextStyle(fontSize: 15, height: 1.45)),
        if (m.foe)
          Text(
              _m.foeRead
                  ? tr('相手の必殺技「${_m.foeArt!.arts[_m.foeStage]}」が来る。前に見た技だ。備えられる', '${_m.foeArt!.arts[_m.foeStage]} is coming. You have seen it before, so you can brace')
                  : tr('相手が必殺技の構えに入った。初めて見る技だ', 'They are winding up a special you have never seen'),
              style: bold(15, _loseColor).copyWith(height: 1.45)),
        const SizedBox(height: 10),
        if (_m.canSpecial)
          _askTile(tr('必殺技「${m.shot!.arts[_m.stageOf(m.shot!)]}」', 'Special: ${m.shot!.arts[_m.stageOf(m.shot!)]}'),
              tr('1試合に1回。必ず決まり、次の${_m.flowOf(m.shot!)}点も流れが来る', 'Once a match. It always lands, and the next ${_m.flowOf(m.shot!)} points lean your way'), null, () => _hit(true, special: true), hot: true),
        if (m.shot case final shot?) _askTile(tr('勝負をかける', 'Go for it'), _m.suits(shot) ? tr('${shot.label}（「${_m.my.scheme.label}」から出やすい）', '${shot.label} (flows from ${_m.my.scheme.label})') : '${shot.label}', _m.oddsOf(go: true), () => _hit(true), hot: !_m.canSpecial),
        _askTile(tr('このままいく', 'Stay the course'), '${_m.my.scheme.label}', _m.oddsOf(go: false), () => _hit(false)),
        SideButton(tr('手を替える', 'Change tactics'), _bench, color: Colors.white),
      ];

  Widget _askTile(String title, String note, Odds? odds, VoidCallback onTap, {bool hot = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: hot ? sunColor : const Color(0xff1f4a72),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: bold(18, hot ? inkColor : Colors.white).copyWith(height: 1.25)),
                    Text(note, style: TextStyle(fontSize: 14, height: 1.35, color: hot ? inkColor : _softColor)),
                  ]),
                ),
                const SizedBox(width: 10),
                Text(odds == null ? tr('必ず決まる', 'Sure thing') : '${odds.label}', style: bold(17, hot ? inkColor : Colors.white)),
              ]),
            ),
          ),
        ),
      );

  List<Widget> _resultPanel(Point p) => [
        Text(p.won ? tr('取った！', 'You win the point!') : tr('取られた……', 'You lose the point…'),
            style: bold(english ? 32 : 42, p.won ? sunColor : _loseColor).copyWith(height: 1.2)),
        Text('${p.strokes.last.text}', style: const TextStyle(fontSize: 16, height: 1.45)),
        if (p.special || _foeCame)
          Text(
              p.special && p.won
                  ? tr('必殺技が決まった。流れが来ている', 'Your special landed. The match is leaning your way')
                  : p.won
                      ? tr('相手の必殺技を破った！　流れが来ている', 'You broke their special! The match is leaning your way')
                      : tr('相手の必殺技が決まった。流れが相手に傾いた', 'Their special landed. The match is leaning their way'),
              style: bold(15, p.won ? _winColor : _loseColor)),
        // 決めた1球の速さと回転
        if (p.strokes.last.ball case final b?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text.rich(TextSpan(style: const TextStyle(fontSize: 13, color: _softColor), children: [
              TextSpan(text: '${p.strokes.last.mine ? tr('あなた', 'You') : _m.foe.name}  ${p.strokes.last.name ?? b.kind.label}  '),
              TextSpan(text: '${b.kmh}', style: digits(22, Colors.white)),
              TextSpan(text: ' km/h  ${b.spin} ${b.turns}'),
            ])),
          ),
        if (p.why != Why.go) Text('${p.text}', style: bold(15, p.won ? _winColor : _loseColor)),
        if (_m.myPoints + _m.foePoints == 0) Text('${_m.lastCall}', style: bold(16, Colors.white)),
        const SizedBox(height: 14),
        NextButton(tr('続ける', 'Continue'), _continue),
      ];

  List<Widget> _runPanel() => [
        SizedBox(
          height: 178,
          // 古い行は下へ消えていく
          child: ClipRect(child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.75, 1], colors: [Colors.white, Color(0x00ffffff)]).createShader(r),
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_log.isEmpty) Text(_m.server == Side.me ? tr('あなたのサーブで始まる。', 'You serve first.') : tr('相手のサーブで始まる。', 'They serve first.'), style: bold(19, Colors.white)),
                for (final (i, l) in _log.take(7).indexed) _LogRow(l, first: i == 0),
              ]),
            ),
          )),
        ),
        const SizedBox(height: 6),
        // 自分と相手の、ここまでの数字
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(TextSpan(style: const TextStyle(fontSize: 12.5, color: _softColor), children: [
            for (final (name, k) in [(tr('決めた点', 'Winners'), Stat.winners), (tr('ミス', 'Errors'), Stat.errors), (tr('最速サーブ', 'Top serve'), Stat.topServe)]) ...[
              TextSpan(text: '$name '),
              TextSpan(text: '${_m.tally.at(Side.me, k)}-${_m.tally.at(Side.foe, k)}', style: digits(15, Colors.white)),
              TextSpan(text: k == Stat.topServe ? ' km/h' : '     '),
            ],
          ])),
        ),
        const SizedBox(height: 2),
        Text(_tacticText(_m.my), style: const TextStyle(fontSize: 14, height: 1.4, color: _softColor)),
        const SizedBox(height: 4),
        Row(children: [
          if (_m.cover == _m.my.aim)
            Expanded(child: SideButton(tr('${_m.my.aim.other.label}へ替える', 'Aim ${'${_m.my.aim.other.label}'.toLowerCase()}'), _flip, color: _winColor))
          else
            Expanded(child: SideButton(tr('手を替える', 'Change tactics'), _change, color: Colors.white)),
          Expanded(child: SideButton(tr('決めどころへ', 'Next decision'), _skip, color: sunColor)),
        ]),
      ];
}

String _tacticText(Tactic t) => tr(
    ['${t.scheme.label}・${t.aim.label}ねらい', if (t.serve != 1) 'サーブは${serveNames[t.serve]}', if (t.ret != 1) 'リターンは${returnNames[t.ret]}'].join('／'),
    ['${t.scheme.label}, ${t.aim.label}', if (t.serve != 1) 'Serve: ${serveNames[t.serve]}', if (t.ret != 1) 'Return: ${returnNames[t.ret]}'].join(' / '));

/// 流れてくる1行。[won] が無いものは、点ではない知らせ。
class _Line {
  const _Line(this.text, {this.won, this.score = '', this.last, this.double = false});
  final Say text;
  final bool? won;
  final String score;

  /// 決着の1球。
  final Stroke? last;
  final bool double;
}

class _LogRow extends StatelessWidget {
  const _LogRow(this.line, {required this.first});
  final _Line line;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final color = line.won == null ? _winColor : Colors.white;
    return Opacity(
      opacity: first || line.won == null ? 1 : .68,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (line.won case final won?)
            Padding(
              padding: EdgeInsets.only(top: first ? 5 : 3, right: 8),
              child: Icon(won ? Icons.circle : Icons.close, size: 13, color: won ? _winColor : _loseColor, semanticLabel: won ? tr('取った', 'Won') : tr('落とした', 'Lost')),
            ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${line.text}', style: first ? bold(17, color).copyWith(height: 1.3) : TextStyle(fontSize: 14, height: 1.35, color: color)),
              if (line.last case final s?)
                if (s.ball case final b?)
                  Text('${line.double ? '' : '${s.call()}${tr('・', ' · ')}'}${s.mine ? tr('あなたの', 'your ') : tr('相手の', 'their ')}${s.name ?? b.kind.label}  ${b.kmh} km/h  ${b.spin} ${b.turns}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, height: 1.35, color: _softColor)),
            ]),
          ),
          if (line.score.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 8), child: Text(line.score, style: digits(first ? 17 : 14, _softColor))),
        ]),
      ),
    );
  }
}

/// 作戦を決める画面。試合の前・ベンチ・手を替えるときに出る。
class _Bench extends StatelessWidget {
  const _Bench(this.m, this.draft, this.news, {required this.onPick, required this.onDone});
  final TennisMatch m;
  final Tactic draft;
  final List<Say> news;
  final ValueChanged<Tactic> onPick;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final first = m.count.isEmpty;
    return SafeArea(
      child: narrow(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(first ? tr('最初の作戦', 'Opening plan') : m.bench ? tr('ベンチ', 'On the bench') : tr('手を替える', 'Change tactics'), style: bold(24, Colors.white).copyWith(height: 1.2)),
            Text(first ? tr('${m.foe.name}と3セット。相手に強い手を当てる', 'Best of three against ${m.foe.name}. Pick what beats them') : '${tr('対 ', 'vs ')}${m.foe.name}${tr('　', '  ')}${m.scoreText}${m.bench ? '' : tr('（${m.pointText}）', ' (${m.pointText})')}',
                style: const TextStyle(fontSize: 14, height: 1.4, color: _softColor)),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
            _head(first ? tr('相手の情報', 'Scouting report') : tr('見えたこと', 'What you see')),
            for (final (i, l) in (first ? _heard() : _seen()).indexed) _dot(l, strong: i == 0),
            _head(tr('組み立て', 'Game plan')),
            for (final s in m.open) _scheme(s),
            if (Scheme.values.where((s) => !m.open.contains(s)).toList() case final shut when shut.isNotEmpty) _locked(shut),
            _head(tr('ねらう所', 'Aim')),
            _row([for (final t in Target.values) _cell('${t.label}', draft.aim == t, t, () => onPick(draft.copy(aim: t)))]),
            // 最初の試合では、サーブとリターンは先生に任せる
            if (!m.novice) ...[
              _head(tr('自分のサーブ', 'Your serve')),
              _row([for (final (i, n) in serveNames.indexed) _cell('$n', draft.serve == i, ('serve', i), () => onPick(draft.copy(serve: i)))]),
              _head(tr('リターン', 'Your return')),
              _row([for (final (i, n) in returnNames.indexed) _cell('$n', draft.ret == i, ('ret', i), () => onPick(draft.copy(ret: i)))]),
            ],
            // 選ぶものが先。数字はその下
            if (!m.tally.empty) ...[
              _head(tr('ここまでの数字', 'Numbers so far')),
              InkWell(
                key: const ValueKey('tally'),
                onTap: () => sheet(context, tr('ここまでの数字', 'Numbers so far'), (_) => [
                  TallyTable(m.tally, '${m.hero.name}', '${m.foe.name}'),
                  if (m.read case final s?) if (m.against[s] case (final n, final w)) Item(tr('相手の「${s.label}」には、$n本中$w点', 'Against ${s.label}: $w of $n points')),
                ]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  tone(true, TallyTable(m.tally, tr('あなた', 'You'), '${m.foe.name}', short: true)),
                  Padding(padding: const EdgeInsets.only(top: 4), child: Text(tr('押すと、全部の数字', 'Tap for all the numbers'), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: _softColor))),
                ]),
              ),
            ],
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: NextButton(first ? tr('試合を始める', 'Start the match') : tr('コートへ戻る', 'Back on court'), onDone),
        ),
      ])),
    );
  }

  /// 相手の強い所・弱い所と、それが効く組み立て。
  List<String> _edges() {
    final o = m.opponent;
    Scheme on(Facet f) => Scheme.values[Facet.tested.indexOf(f) ~/ 2];
    final hit = on(o.soft), wall = on(o.strong);
    return [
      tr('弱い所は「${o.soft.label}」＝「${hit.label}」が通る。強い所は「${o.strong.label}」＝「${wall.label}」は通りにくい', 'Weak: ${o.soft.label}, so ${hit.label} gets through. Strong: ${o.strong.label}, so ${wall.label} is harder'),
    ];
  }

  List<String> _heard() => [
        if (m.tip case final s?)
          tr('ふだんは「${s.label}」で来る', 'Usually plays: ${s.label}')
        else
          tr('ふだんの手は分からない。最初のゲームで見る', 'No word on their usual plan. Watch the first games'),
        if (!m.novice) ..._edges(),
        if (!m.novice)
          for (final k in m.foeKnacks)
            tr(
                '「${k.label.ja}」。${switch (k) {
                  Knack.slowStart => '最初の3ゲームが狙い目',
                  Knack.fastStart => '最初の3ゲームは耐える',
                  Knack.fade => '最終セットまで持ち込めば有利',
                  Knack.closer => '最終セットの前に決めたい',
                  Knack.tight => '1セット取られても、まだ崩せる',
                  Knack.comeback => '1セット取っても油断できない',
                  Knack.tiebreak => 'タイブレークの前に決めたい',
                  _ => '大きな会場では固くなる',
                }}',
                '${k.label.en}. ${switch (k) {
                  Knack.slowStart => 'Go hard in the first three games',
                  Knack.fastStart => 'Hang on through the first three games',
                  Knack.fade => 'Take it to a decider',
                  Knack.closer => 'Finish before a decider',
                  Knack.tight => 'A set down is not over',
                  Knack.comeback => 'A set up is not safe',
                  Knack.tiebreak => 'Finish before a tiebreak',
                  _ => 'Stiff on the big stages',
                }}'),
        if (m.novice)
          if (m.advice case final s?)
            tr('それなら「${s.label}」が効く。効かなくなったら、相手が手を替えた合図。その時は替えよう', '${s.label} beats that. If it stops working, they have changed plans, so change yours')
          else
            tr('効かなくなったら、相手が手を替えた合図。その時は替えよう', 'If your plan stops working, they have changed theirs, so change yours'),
        if (m.known.contains(Habit.shallowBack))
          '${cureOf(Habit.shallowBack)}'
        else if (m.note != null)
          tr('${m.rumor.label}が弱い。前に戦って確かめた', 'The ${'${m.rumor.label}'.toLowerCase()} is weak. You have seen it yourself')
        else if (m.coach == Coach.mira)
          tr('${m.rumor.label}が弱い。まず間違いない', 'The ${'${m.rumor.label}'.toLowerCase()} is weak. Almost certain')
        else
          tr('${m.rumor.label}が弱いらしい。うわさは外れることもある', 'Word is the ${'${m.rumor.label}'.toLowerCase()} is weak. Rumors can be wrong'),
        if (m.note case (final s, final n, final w)?) tr('前は「${s.label}」で$n本中$w点', 'Last time, ${s.label} won $w of $n'),
        '${const [Say('サーブはゆるい', 'A soft serve'), Say('サーブの速さはふつう', 'An average serve'), Say('サーブが速い', 'A fast serve')][m.opponent.pace]}',
        ...switch (m.coach) {
          Coach.mira => ['${_stand()}'],
          Coach.dante => [
              m.foe[Ability.stamina] < m.foe.mean - 4
                  ? tr('体力が無い。「粘る」で走らせれば、足が止まる', 'Poor stamina. Grind, and their legs will go')
                  : tr('体力はある。長引いても落ちない', 'Good stamina. Long matches won\'t break them'),
            ],
          Coach.yuna || Coach.elder => [
              if (m.advice case final s?)
                tr('あなたなら「${s.label}」でいける', 'For you, ${s.label} should work')
              else
                tr('この相手に強い手は、まだ覚えていない', 'You haven\'t learned a plan that beats them yet'),
            ],
          _ => const <String>[],
        },
        ..._habits(),
      ];

  Say _stand() => const [Say('リターンは後ろで構えている', 'They return from deep'), Say('リターンはふつうの位置', 'They return from a normal spot'), Say('リターンは前で構えている', 'They stand in to return')][m.foeStand];

  List<String> _seen() => [
        if (m.read case final s?) tr('相手は${s.seen}（${s.label}）', '${s.seen} (${s.label})') else tr('相手が動きを変えた。まだ読めない', 'They changed something. Hard to read yet'),
        '${_stand()}',
        if (m.cover case final c?) tr('${c.label}側で待ち始めた', 'They\'re guarding the ${'${c.label}'.toLowerCase()}'),
        ..._habits(),
        tr('足は、あなたが${Load.of(m.fatigue - 8).label}、相手は${Load.of(m.foeFatigue - 8).label}', 'Legs: you ${'${Load.of(m.fatigue - 8).label}'.toLowerCase()}, them ${'${Load.of(m.foeFatigue - 8).label}'.toLowerCase()}'),
      ];

  List<String> _habits() => [for (final h in m.opponent.habits) if (m.known.contains(h)) tr('癖：${h.label}。${cureOf(h)}', 'Habit: ${h.label}. ${cureOf(h)}')];

  Widget _head(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(t, style: bold(16, Colors.white)));

  Widget _dot(String t, {bool strong = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 8, right: 9), child: ColoredBox(color: _winColor, child: SizedBox.square(dimension: 7))),
          Expanded(child: Text(t, style: strong ? bold(15, Colors.white) : const TextStyle(fontSize: 15, height: 1.45, color: Colors.white))),
        ]),
      );

  Widget _tally(Object key, {TextAlign align = TextAlign.right}) {
    final c = m.count[key];
    if (c == null) return const SizedBox.shrink();
    final rate = c.$2 / c.$1, color = c.$1 < 5 ? _softColor : rate >= .55 ? _winColor : rate <= .43 ? _loseColor : _softColor;
    return Text(tr('${c.$1}本中${c.$2}点', '${c.$2} of ${c.$1}'), textAlign: align, style: TextStyle(fontSize: 13, height: 1.35, color: color, fontWeight: FontWeight.w700));
  }

  Widget _pick(bool on, VoidCallback onTap, Widget child) => Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? const Color(0xff25567f) : const Color(0xff163c5e),
          shape: Border.all(color: on ? sunColor : Colors.transparent, width: 2.5),
          child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7), child: child)),
        ),
      );

  /// まだ覚えていない組み立てと、それを覚える練習。小さい画面でも「ねらう所」が見えるよう、1行に並べる。
  Widget _locked(List<Scheme> shut) => _row([
        for (final s in shut)
          Container(
            key: ValueKey(s),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: const Color(0xff2b5478))),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text.rich(
                TextSpan(children: [
                  const WidgetSpan(alignment: PlaceholderAlignment.middle, child: Icon(Icons.lock_outline, size: 14, color: _softColor)),
                  TextSpan(text: ' ${s.label}'),
                ]),
                textAlign: TextAlign.center,
                style: bold(14, _softColor).copyWith(height: 1.3),
              ),
              FittedBox(fit: BoxFit.scaleDown, child: Text(tr('練習：${Practice.teaching(s).aim}', 'Train ${Practice.teaching(s).aim}'), style: const TextStyle(fontSize: 12, height: 1.3, color: _softColor))),
            ]),
          ),
      ]);

  /// 相手の手。始めはうわさ、ベンチでは見えたもの。分からなければ null。
  Scheme? get _facing => m.count.isEmpty ? m.tip : m.read;

  /// その手で出る、覚えたスキル。
  static const _skillOf = {
    Scheme.attack: Skill.forehandBold, Scheme.counter: Skill.backhandBold, Scheme.mix: Skill.backhandClever, Scheme.net: Skill.netBold, Scheme.grind: Skill.staminaBold, //
    ('serve', 2): Skill.serveBold, ('serve', 1): Skill.serveClever, ('ret', 2): Skill.returningBold, ('ret', 0): Skill.returningClever,
  };

  Widget _scheme(Scheme s) {
    final fit = m.fitOf(s), mark = m.polished.contains(s) || fit > .012 ? tr('得意', 'Strong') : fit < -.012 ? tr('苦手', 'Weak') : null;
    return Padding(
      key: ValueKey(s),
      padding: const EdgeInsets.only(bottom: 6),
      child: _pick(
        draft.scheme == s,
        () => onPick(draft.copy(scheme: s)),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: '${s.label}', style: bold(17, Colors.white).copyWith(height: 1.3)),
                if (mark != null) TextSpan(text: '  $mark', style: bold(13, mark == tr('得意', 'Strong') ? _winColor : _loseColor)),
              ])),
              Text.rich(TextSpan(style: const TextStyle(fontSize: 14, height: 1.35, color: _softColor), children: [
                TextSpan(text: tr('', 'Beats ')),
                // いま分かっている相手の手に勝てるなら、その名前を光らせる
                for (final (i, b) in s.beats.indexed) ...[
                  if (i > 0) TextSpan(text: tr('', ' and ')),
                  TextSpan(text: tr('「${b.label}」', '${b.label}'), style: b == _facing ? bold(14, _winColor).copyWith(height: 1.35) : null),
                ],
                TextSpan(text: tr('に強い', '')),
              ])),
              if (_skillOf[s] case final k? when m.skills.containsKey(k))
                Text('${k.label} ${'★' * m.skills[k]!}', style: bold(13, _winColor).copyWith(height: 1.35)),
            ]),
          ),
          _tally(s),
        ]),
      ),
    );
  }

  Widget _row(List<Widget> cells) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, c) in cells.indexed) ...[if (i > 0) const SizedBox(width: 6), Expanded(child: c)],
        ]),
      );

  Widget _cell(String name, bool on, Object key, VoidCallback onTap) => _pick(
      on,
      onTap,
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 34),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(name, textAlign: TextAlign.center, style: bold(15, Colors.white).copyWith(height: 1.3)),
          if (_skillOf[key] case final k? when m.skills.containsKey(k)) Text(tr('スキル', 'Skill ') + '★' * m.skills[k]!, textAlign: TextAlign.center, style: bold(12, _winColor).copyWith(height: 1.3)),
          _tally(key, align: TextAlign.center),
        ]),
      ));
}

class _Scoreboard extends StatelessWidget {
  const _Scoreboard(this.m, this.ranks);
  final (int, int?)? ranks;
  final TennisMatch m;

  @override
  Widget build(BuildContext context) {
    final points = m.pointText.split('-');
    final games = [...m.sets, if (m.winner == null) (m.myGames, m.foeGames)];
    TableRow row(Side side, Say name) {
      final rank = side == Side.me ? ranks?.$1 : ranks?.$2;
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
            Expanded(
              child: Text.rich(
                  TextSpan(children: [
                    if (rank != null) TextSpan(text: tr('$rank位 ', 'No.$rank '), style: const TextStyle(fontSize: 11, color: _softColor)),
                    TextSpan(text: '$name'),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bold(14, Colors.white)),
            ),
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

/// 何が何点分効いたか。棒は真ん中から、右が自分・左が相手。
List<Widget> _worth(TennisMatch m) {
  final top = m.worth.map((v) => v.abs()).reduce(max), lit = m.lit.keys.toList()..sort((a, b) => m.lit[b]! - m.lit[a]!);
  final plans = [for (final e in m.plans.entries) if (e.value.abs() >= .05) e]..sort((a, b) => b.value.abs().compareTo(a.value.abs()));
  return [
    Head(tr('何が効いたか', 'What made the difference'), tr('点に直した分', 'in points')),
    for (final (p, name, note) in [
      (Part.ability, tr('能力', 'Abilities'), tr('総合 ${m.hero.overall.round()} 対 ${m.foe.overall.round()}', 'Overall ${m.hero.overall.round()} vs ${m.foe.overall.round()}')),
      (Part.skill, tr('スキル', 'Skills'), lit.isEmpty ? m.worth[Part.skill.index].abs() < .05 ? tr('出る場面が無かった', 'None came into play') : tr('得意な場面で効いた', 'Helped in your kind of moments') : tr('「${lit.first.label}」が${m.lit[lit.first]}点で出た', '${lit.first.label}: in play on ${m.lit[lit.first]} points')),
      (Part.art, tr('必殺技と決め技', 'Specials'), m.shown == null ? tr('必殺技は出していない', 'No special used') : tr('「${m.shown!.arts[m.stageOf(m.shown!)]}」を決めた', 'Landed ${m.shown!.arts[m.stageOf(m.shown!)]}')),
      (Part.tactic, tr('作戦', 'Tactics'), [for (final e in plans.take(2)) '${e.key} ${signed(e.value)}'].join(tr('・', ' · '))),
      (Part.body, tr('体・調子・コート', 'Body, form, court'), null),
      (Part.foe, tr('相手の得意と必殺技', 'Their strengths'), null),
      (Part.luck, tr('流れと運', 'Momentum and luck'), null),
    ])
      Item(name, key: ValueKey('worth_${p.name}'), note: note, tail: [
        SizedBox(
          width: 96,
          height: 8,
          child: Row(children: [
            for (final mine in const [false, true])
              Expanded(
                child: Align(
                  alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: m.worth[p.index] > 0 == mine ? m.worth[p.index].abs() / top : 0,
                    heightFactor: 1,
                    child: ColoredBox(color: mine ? blueColor : redColor),
                  ),
                ),
              ),
          ]),
        ),
        Cell(signed(m.worth[p.index]), 46, strong: true, color: m.worth[p.index] >= .05 ? blueColor : m.worth[p.index] <= -.05 ? redColor : null),
      ]),
  ];
}

/// 能力ごとの働き。伸ばした分・相手のぶつかる能力・その所で取った割合・点に直した分。
List<Widget> _deeds(TennisMatch m, List<(List<int>, MatchStats)> past) {
  const me = Side.me;
  final before = MatchStats();
  for (final (_, t) in past) {
    before.merge(t);
  }
  return [
    Head(tr('能力ごとの働き', 'What each ability did'), tr('右は点に直した分', 'right: in points')),
    for (final a in Ability.values)
      () {
        final (name, rate) = switch (a) {
          Ability.serve => (tr('サーブの点', 'on serve'), (MatchStats t) => t.at(me, Stat.serves) == 0 ? null : t.served(me)),
          Ability.returning => (tr('受ける点', 'on return'), (MatchStats t) => t.at(Side.foe, Stat.serves) == 0 ? null : t.returned(me)),
          Ability.mental => (tr('ブレークの機会', 'break chances'), (MatchStats t) => t.at(me, Stat.chances) == 0 ? null : t.at(me, Stat.breaks) / t.at(me, Stat.chances)),
          _ => () {
              final (n, k) = switch (a) {
                Ability.forehand => (tr('フォアの勝負', 'forehand points'), Stat.onFore),
                Ability.backhand => (tr('バックの勝負', 'backhand points'), Stat.onBack),
                Ability.net => (tr('ネットの勝負', 'net points'), Stat.onNet),
                Ability.footwork => (tr('走り合い', 'running points'), Stat.onLegs),
                _ => (tr('長い打ち合い', 'long rallies'), Stat.long),
              };
              return (n, (MatchStats t) => t.at(me, k) + t.at(Side.foe, k) == 0 ? null : t.wonOn(me, k));
            }(),
        };
        String percent(double? v) => v == null ? '-' : '${(v * 100).round()}%';
        final foe = TennisMatch.facing(a), up = past.isEmpty ? 0 : m.hero[a] - past.first.$1[a.index], was = rate(before), v = m.abilityWorth[a] ?? 0;
        return Item(
          '${a.label} ${m.hero[a]}${up == 0 ? '' : ' (${up > 0 ? '+' : '−'}${up.abs()})'}',
          key: ValueKey('deed_${a.name}'),
          note: tr('相手の${foe.label}${m.foe[foe]}・$name ${percent(rate(m.tally))}${was == null ? '' : '（前は${percent(was)}）'}', 'vs ${foe.label} ${m.foe[foe]} · $name ${percent(rate(m.tally))}${was == null ? '' : ' (was ${percent(was)})'}'),
          tail: [Cell(signed(v), 46, strong: true, color: v >= .05 ? blueColor : v <= -.05 ? redColor : null)],
        );
      }(),
    if (past.isNotEmpty) Item(tr('（ ）は、自分で戦った前の${past.length}試合とのちがい', 'Brackets compare with your last ${past.length} ${past.length == 1 ? 'match' : 'matches'}')),
  ];
}

/// 小数1桁の、符号付きの数。
String signed(double v) => v.abs() < .05 ? '0.0' : '${v > 0 ? '+' : '−'}${v.abs().toStringAsFixed(1)}';

Widget _summary(BuildContext context, TennisMatch m, List<(List<int>, MatchStats)> past) {
  final won = m.winner == Side.me;
  Widget rate(String name, (int, int)? c) => c == null
      ? const SizedBox.shrink()
      : Item(name, tail: [
          Cell(tr('${c.$1}本中${c.$2}点', '${c.$2} of ${c.$1}'), 92),
          Cell('${(c.$2 * 100 / c.$1).round()}%', 40, strong: true, color: c.$1 < 5 ? null : c.$2 / c.$1 >= .55 ? blueColor : c.$2 / c.$1 <= .43 ? redColor : null),
        ]);
  final hints = tallyHints(m.tally);
  return board(
    key: const ValueKey('answers'),
    head: SizedBox(
      height: 96,
      child: Stack(children: [
        Positioned.fill(child: Align(alignment: Alignment.centerRight, child: FractionallySizedBox(widthFactor: .42, heightFactor: 1, child: fadeLeft(art(won ? 'fist' : 'slump', alignment: const Alignment(0, -.6)))))),
        Padding(
          // 右は顔の絵
          padding: const EdgeInsets.fromLTRB(14, 8, 124, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(won ? tr('勝利', 'Victory') : tr('敗戦', 'Defeat'), style: thick(14, won ? paleColor : warnColor)),
            FittedBox(fit: BoxFit.scaleDown, child: Text(m.scoreText, style: digits(27, Colors.white))),
            FittedBox(fit: BoxFit.scaleDown, child: Text('${m.opponent.round}${tr('・対 ', ' · vs ')}${m.foe.name}', style: const TextStyle(fontSize: 12.5))),
          ]),
        ),
      ]),
    ),
    bottom: [NextButton(tr('大会へ戻る', 'Back to the event'), () => Navigator.of(context).pop())],
    children: [
      if (m.worth.any((v) => v != 0)) ..._worth(m),
      if (m.abilityWorth.isNotEmpty) ..._deeds(m, past),
      if (!m.tally.empty) ...[
        Head(tr('試合の数字', 'Match numbers')),
        TallyTable(m.tally, '${m.hero.name}', '${m.foe.name}'),
        if (hints.isNotEmpty) ...[Head(tr('数字から分かること', 'What the numbers say')), ...hints],
      ],
      Head(tr('答え合わせ', 'The answers')),
      for (final t in [
        tr('弱かったのは${m.opponent.weak.label}${m.rumor == m.opponent.weak ? '' : '（うわさは外れ）'}', 'The weak side was the ${'${m.opponent.weak.label}'.toLowerCase()}${m.rumor == m.opponent.weak ? '' : ' (the rumor was wrong)'}'),
        if (m.missing case (final foe, final mine))
          tr('「${foe.label}」に勝てる手が無かった。「${mine.label}」は、練習「${Practice.teaching(mine).aim}」で覚えられる', 'You had no answer to ${foe.label}. Learn ${mine.label} by practicing ${Practice.teaching(mine).label}'),
        tr('組み立ての読みが当たって取った点は${m.readWon}、外して失った点は${m.readLost}', 'Points won by reading the game plan: ${m.readWon}. Lost by misreading: ${m.readLost}'),
      ])
        Item(t),
      Head(tr('自分の手ごと', 'Your tactics'), tr('打った数と、取った点', 'points played and won')),
      for (final s in Scheme.values) rate('${s.label}', m.count[s]),
      for (final t in Target.values) rate(tr('${t.label}ねらい', 'Aim: ${t.label}'), m.count[t]),
      for (final (i, n) in serveNames.indexed) rate(tr('サーブを$n', 'Serve: $n'), m.count[('serve', i)]),
      for (final (i, n) in returnNames.indexed) rate(tr('リターンを$n', 'Return: $n'), m.count[('ret', i)]),
      Head(tr('相手の組み立てごと', 'Against each game plan')),
      for (final s in Scheme.values) rate(tr('「${s.label}」に対して', 'Against ${s.label}'), m.against[s]),
    ],
  );
}
