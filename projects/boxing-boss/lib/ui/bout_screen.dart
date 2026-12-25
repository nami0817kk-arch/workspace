import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/bout.dart';
import '../game/career.dart';
import '../game/gym.dart';
import '../game/gymbook.dart';
import '../game/world.dart';
import '../game/persona.dart';
import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/rng.dart';
import '../game/stats.dart';
import '../game/training.dart';
import 'controller.dart';
import 'face.dart';
import 'opp_sheet.dart';
import '../game/craft.dart';
import '../game/review.dart';
import 'rest_box.dart';
import 'parts_figure.dart';
import '../game/ringcraft.dart';
import 'sound.dart';
import 'theme.dart';

/// 試合へ。勝って結果を閉じたら、評価のお願いの番か確かめる
Future<void> openBout(BuildContext context, GameController ctl, Offer o) async {
  final before = ctl.game.totalWins;
  await _openBout(context, ctl, o);
  final wins = ctl.game.totalWins;
  if (wins > before) await ctl.review?.afterWin(wins);
}

/// 見る（実況と合間の指示）か、結果だけ。結果を閉じるまで待つ
Future<void> _openBout(BuildContext context, GameController ctl, Offer o) async {
  final watch = await showSheet<bool>(
    context: context,
    backgroundColor: C.surface,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('試合の見方', 'How to follow the fight'), style: ts(18, w: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(tr('見ると、合間の作戦・手当てとラウンド中の声かけができます。結果だけにすると、会長がいない分だけ少し不利です。', 'Watch to give corner instructions and shouts. Results-only fights a bit worse without you in the corner.'),
              style: ts(13, c: C.sub, h: 1.5)),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 50)),
            child: Text(tr('セコンドにつく（見る）', 'Work the corner (watch)'), style: ts(15, w: FontWeight.w700)),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), side: const BorderSide(color: C.line)),
            child: Text(tr('結果だけ', 'Results only'), style: ts(14, w: FontWeight.w700, c: C.text)),
          ),
        ]),
      ),
    ),
  );
  if (watch == null || !context.mounted) return;
  if (!watch) {
    // 結果だけ：山場（ダウン・深い傷・終盤の接戦）が来たら、リングに向かうか聞く
    final b = ctl.game.makeBout(o, coachAbsent: true);
    while (b.runUntilDrama()) {
      if (!context.mounted) return;
      final go = await _askRing(context, b);
      if (go == true && context.mounted) {
        b.coachAbsent = false;
        await Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => BoutScreen(ctl: ctl, offer: o, existing: b)));
        return;
      }
    }
    if (!b.over) b.runToEnd();
    final r = ctl.finishBout(o, b);
    if (context.mounted) await showResult(context, r, reasons: b.reasons());
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => BoutScreen(ctl: ctl, offer: o)));
}

/// 山場：「リングに向かいますか？」
Future<bool?> _askRing(BuildContext context, Bout b) {
  final recent = b.calls.reversed.where((c) => c.big).take(2).toList().reversed.map((c) => c.text).join('\n');
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.surface,
      title: Text(tr('第${b.round}ラウンド。試合が動いた', 'Round ${b.round}. Something is happening'), style: ts(17, w: FontWeight.w700)),
      content: Text('$recent\n\n${tr('リングに向かいますか？', 'Head to the ring?')}', style: ts(14, h: 1.6)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('結果を待つ', 'Wait for the result'), style: ts(14, c: C.sub))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('リングに向かう', 'Go to the ring'), style: ts(14, w: FontWeight.w700, c: C.red))),
      ],
    ),
  );
}

Future<void> showResult(BuildContext context, FightRec r, {List<List<String>> reasons = const []}) {
  final win = r.result == 1, draw = r.result == 0;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.surface,
      title: Text(win ? tr('勝利！', 'Victory!') : draw ? tr('引き分け', 'Draw') : tr('敗戦', 'Defeat'), style: ts(22, w: FontWeight.w700, c: win ? C.gold : draw ? C.text : C.red)),
      content: Text(
        '${r.name}　${tr('対', 'vs')}　${r.opp}\n${r.method.label}${r.method == Method.decision || r.method == Method.draw ? '' : tr('（${r.round}R）', ' (R${r.round})')}${r.title != null && win ? '\n${tr('${r.title!.ja}王座', '${r.title!.en} title')}' : ''}'
        '${reasons.isEmpty ? '' : '\n\n${tr('勝ち負けを分けたこと', 'What decided it')}\n${reasons.map((x) => '・${tr(x[0], x[1])}').join('\n')}'}',
        style: ts(15, h: 1.6),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('閉じる', 'Close'), style: ts(14, w: FontWeight.w700, c: C.red)))],
    ),
  );
}

class BoutScreen extends StatefulWidget {
  const BoutScreen({super.key, required this.ctl, required this.offer, this.existing});
  final GameController ctl;
  final Offer offer;
  final Bout? existing; // 途中から入るときの試合
  @override
  State<BoutScreen> createState() => _BoutScreenState();
}

/// 試合の流れ：計量 → 相手の情報 → 作戦 → 試合（合間はコーナー）→ 判定の読み上げ → 結果
enum _Phase { weigh, scout, plan, fight, corner, reading, result }

class _BoutScreenState extends State<BoutScreen> {
  late final Bout bout = widget.existing ?? widget.ctl.game.makeBout(widget.offer);
  late final Fighter me = widget.ctl.game.fighter(widget.offer.fighterId)!;
  late final List<int?> rankBefore; // 試合の前のランキング（initState で先に読む。試合の後に読むと動きが出ない）
  Timer? timer;
  int speed = 2; // 1秒に何場面（×1 で1ラウンド約30秒）
  _Phase phase = _Phase.weigh;
  late GamePlan plan = GamePlan.forStyle(me.style, Rng(me.id + 7))..aim = null;
  final Set<Care> care = {};
  Word? word;
  bool take = false; // このラウンドは取りに行く
  FightRec? done;
  int read = 0; // 読み上げたジャッジの数
  final scroll = ScrollController();

  int heard = 0; // 音にした実況の数
  Timer? jingle; // 勝ち負けの曲を少し遅らせて鳴らす
  // ダウンのカウント
  bool counting = false;
  int downCount = 0, downTarget = 0, downSide = 0;
  int downAt = 0; // カウントの間は、ダウンの行までしか見せない（結果を先に出さない）
  Timer? countTimer;
  bool dialogOpen = false; // タオル・山場の確認が開いている間は試合を進めない

  @override
  void initState() {
    super.initState();
    rankBefore = [for (final t in Tier.values) widget.ctl.game.rankOf(me, t)];
    Sound.bgm('bgm_fight', volume: 0.3);
    // 途中から入ったとき：合間ならコーナー、ラウンド中なら続きから
    if (widget.existing != null) {
      plan = bout.c[0].plan.copy();
      if (bout.betweenRounds) {
        phase = _Phase.corner;
      } else {
        phase = _Phase.fight;
        WidgetsBinding.instance.addPostFrameCallback((_) => _run());
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    jingle?.cancel();
    countTimer?.cancel();
    Sound.crowd(false);
    Sound.bgm('bgm_gym');
    super.dispose();
  }

  /// 新しい実況を音にする（ゴング・パンチ・ダウン）
  void _sounds() {
    var punched = false;
    for (final c in bout.calls.skip(heard)) {
      if (c.down) {
        Sound.sfx('down');
        Sound.surge();
      } else if (c.big && (c.kind == CallKind.crowd || c.kind == CallKind.flow)) {
        Sound.surge();
      } else if (c.side < 0 && c.big && (c.ja.contains('ラウンド開始') || c.ja.contains('ラウンド終了'))) {
        Sound.sfx('gong');
      } else if (c.side >= 0 && !punched && (c.ja.contains('当た') || c.ja.contains('入った') || c.big)) {
        Sound.punch(heavy: c.big);
        punched = true;
      }
    }
    heard = bout.calls.length;
  }

  void _run() {
    bout.interactive = true;
    timer?.cancel();
    if (counting || dialogOpen) return; // カウント中・確認の途中は進めない（終わった所からまた呼ばれる）
    timer = Timer.periodic(Duration(milliseconds: (1000 / speed).round()), (_) => _tick());
  }

  void _tick() {
    if (bout.over) {
      timer?.cancel();
      _finish();
      return;
    }
    final before = bout.calls.length;
    bout.step();
    final down = bout.calls.skip(before).where((c) => c.down).firstOrNull;
    _sounds();
    if (down != null) {
      // ダウン：画面が揺れて暗くなり、カウントを1つずつ読む
      timer?.cancel();
      downAt = bout.calls.indexOf(down) + 1;
      _countDown(1 - down.side);
      setState(() {});
      _scrollEnd();
      return;
    }
    if (bout.crux != null) {
      timer?.cancel();
      setState(() {});
      _scrollEnd();
      WidgetsBinding.instance.addPostFrameCallback((_) => _askCrux());
      return;
    }
    _afterStep();
  }

  /// ③G 山場：一時止めて選ぶ
  Future<void> _askCrux() async {
    final k = bout.crux;
    if (k == null || !mounted) return;
    dialogOpen = true;
    final i = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(k.label, style: ts(17, w: FontWeight.w800, c: C.gold)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var j = 0; j < k.options.length; j++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx, j),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: C.goldEdge), padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12)),
                child: Column(children: [
                  Text(tr(k.options[j].$1, k.options[j].$2), style: ts(14, w: FontWeight.w700)),
                  if (bout.cruxHint(k, j).isNotEmpty) Text(bout.cruxHint(k, j), style: ts(11, c: C.sub)),
                ]),
              ),
            ),
        ]),
      ),
    );
    dialogOpen = false;
    bout.resolveCrux(k, i ?? 0);
    if (!mounted) return;
    setState(() {});
    _run();
  }

  /// ③H タオル：押すと確認画面
  Future<void> _askTowel() async {
    timer?.cancel();
    final me0 = bout.c[0];
    final advice = bout.eye < 12 ? '' : me0.hp < 30 || me0.downs >= 2 ? tr('トレーナー「止めるべきです」', 'Coach: "Stop it"') : tr('トレーナー「まだ戦えます」', 'Coach: "He can still fight"');
    dialogOpen = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(tr('タオルを投げますか？', 'Throw in the towel?'), style: ts(17, w: FontWeight.w800, c: C.red)),
        content: Text(tr('TKO負けになる。重い怪我と蓄積は抑えられる。${advice.isEmpty ? '' : '\n$advice'}', 'He loses by TKO, but it limits serious injury and wear.${advice.isEmpty ? '' : '\n$advice'}'), style: ts(13, h: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('やめる', 'Cancel'), style: ts(14, c: C.sub))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('投げる', 'Throw it'), style: ts(14, w: FontWeight.w800, c: C.red))),
        ],
      ),
    );
    dialogOpen = false;
    if (!mounted) return;
    if (ok == true) {
      setState(() {
        bout.towel();
        _finish();
      });
    } else if (phase == _Phase.fight && !bout.over) {
      _run();
    }
  }

  void _scrollEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
      });

  /// ダウンのカウント（立てば8、KOなら10、3度目のダウンはそこで終わり）
  void _countDown(int downed) {
    downSide = downed;
    downCount = 0;
    downTarget = bout.over ? (bout.result!.method == Method.ko ? 10 : 0) : 8;
    counting = true;
    countTimer?.cancel();
    countTimer = Timer.periodic(const Duration(milliseconds: 450), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (downCount < downTarget) {
        setState(() => downCount++);
        return;
      }
      t.cancel();
      countTimer = Timer(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        counting = false;
        _afterStep();
        if (!bout.over && !bout.betweenRounds) _run();
      });
    });
  }

  void _afterStep() {
    if (bout.betweenRounds) {
      timer?.cancel();
      phase = _Phase.corner;
      plan = bout.c[0].plan.copy();
      care.clear();
      word = null;
      // セコンドを任せている：トレーナーが手当てと言葉を選んでおく（会長は見ているだけ）
      if (me.cornerDelegated) {
        final (c0, w0) = widget.ctl.game.trainerCorner(bout, me);
        care.addAll(c0);
        word = w0;
      }
    }
    if (bout.over) {
      timer?.cancel();
      _finish();
    }
    setState(() {});
    _scrollEnd();
  }

  bool get _decision => const [Method.decision, Method.techDecision, Method.draw, Method.techDraw].contains(bout.result!.method) && bout.result!.cards.isNotEmpty;

  /// 試合が終わった：結果を記録し、判定なら読み上げへ
  void _finish() {
    if (done != null) return;
    done = widget.ctl.finishBout(widget.offer, bout);
    Sound.crowd(false);
    Sound.sfx('gong');
    jingle = Timer(const Duration(milliseconds: 900), () => Sound.sfx(done!.result == 1 ? 'win' : 'lose'));
    if (_decision && (bout.result!.method == Method.decision || bout.result!.method == Method.draw)) {
      phase = _Phase.reading;
      read = 0;
      timer = Timer.periodic(const Duration(milliseconds: 1400), (t) {
        if (!mounted) return;
        setState(() => read++);
        if (read >= 3) {
          t.cancel();
          Future.delayed(const Duration(milliseconds: 1600), () {
            if (mounted) setState(() => phase = _Phase.result);
          });
        }
      });
    } else {
      phase = _Phase.result;
    }
    setState(() {});
  }

  void _gong() {
    bout.setCorner(plan, const []);
    heard = bout.calls.length;
    Sound.crowd(true);
    phase = _Phase.fight;
    _run();
    setState(() {});
  }

  void _nextRound() {
    bout.setCorner(plan, care.toList(), word: word, take: take);
    take = false;
    phase = _Phase.fight;
    _run();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final inFight = phase == _Phase.fight || phase == _Phase.corner || phase == _Phase.reading;
    return PopScope(
      canPop: !inFight,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: C.bg,
          automaticallyImplyLeading: !inFight,
          // 相手のこと・作戦では、一つ前の段へ戻る（計量で戻ると試合の前の画面へ）
          leading: phase == _Phase.scout || phase == _Phase.plan
              ? IconButton(icon: const Icon(Icons.arrow_back), tooltip: tr('戻る', 'Back'), onPressed: () => setState(() => phase = phase == _Phase.plan ? _Phase.scout : _Phase.weigh))
              : null,
          title: Text(switch (phase) {
            _Phase.weigh => tr('計量', 'Weigh-in'),
            _Phase.scout => tr('相手のこと', 'The opponent'),
            _Phase.plan => tr('作戦', 'Game plan'),
            _Phase.fight => tr('第${bout.round}ラウンド／${bout.rounds}R', 'Round ${bout.round} of ${bout.rounds}'),
            _Phase.corner => tr('インターバル（第${bout.round - 1}R終了）', 'Between rounds (after R${bout.round - 1})'),
            _Phase.reading => tr('判定', 'The scorecards'),
            _Phase.result => tr('結果', 'Result'),
          }, style: ts(16, w: FontWeight.w700)),
          actions: [
            if (phase == _Phase.fight)
              TextButton(
                onPressed: counting ? null : () => setState(() {
                  speed = speed == 1 ? 2 : speed == 2 ? 4 : 1;
                  _run();
                }),
                child: Text('×$speed', style: ts(14, w: FontWeight.w700, c: C.sub)),
              ),
          ],
        ),
        body: SafeArea(
          child: switch (phase) {
            _Phase.weigh => _weigh(),
            _Phase.scout => _scout(),
            _Phase.plan => _plan(),
            _Phase.fight => _fight(),
            _Phase.corner => _corner(),
            _Phase.reading => _reading(),
            _Phase.result => _result(),
          },
        ),
      ),
    );
  }

  Widget _page(List<Widget> children, String button, VoidCallback onTap) => Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: children)),
        _Bottom(child: FilledButton(onPressed: onTap, style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(double.infinity, 52)), child: Text(button, style: ts(16, w: FontWeight.w700)))),
      ]);

  // ---------- 計量 ----------
  Widget _weigh() {
    final limit = weightClasses[me.cls].limit;
    final st = bout.c[0].st;
    final feel = st >= 95
        ? tr('減量は順調。当日は元気だ', 'The cut went well. He looks fresh')
        : st >= 85
            ? tr('少しきつかった。当日のスタミナが少し落ちる', 'A bit of a struggle. A little stamina lost')
            : tr('かなりきつかった。頬がこけ、当日のスタミナが落ちる', 'A hard cut. He looks drawn and will tire sooner');
    return _page([
      _Tape(bout: bout, offer: widget.offer),
      const SizedBox(height: 8),
      Text(tr('${weightClasses[me.cls].ja}（${limit.toStringAsFixed(1)}kg）', '${weightClasses[me.cls].en} (${limit.toStringAsFixed(1)} kg)'), style: ts(13, c: C.sub)),
      const SizedBox(height: 6),
      if (bout.missedWeight)
        Text(tr('${me.shortName}は計量に失敗した（体重オーバー）。報酬の2割を相手に払い、当日は相手が楽になる', '${me.shortName} missed weight. He forfeits 20% of the purse and the opponent has it easier'), style: ts(15, w: FontWeight.w700, c: C.red, h: 1.5))
      else
        Text(tr('${me.shortName}、一発でパス', '${me.shortName} makes weight'), style: ts(18, w: FontWeight.w800, c: C.good)),
      const SizedBox(height: 6),
      Text('${me.cutPlan.label}：$feel', style: ts(13, h: 1.5)),
      if (bout.waterCut) Text(tr('水抜きで落としたので、当日は打たれ弱い', 'He cut water, so he will be easier to hurt tonight'), style: ts(12, c: C.warn, h: 1.5)),
      const SizedBox(height: 6),
      Text(tr('${widget.offer.opp.fullName}もパス', '${widget.offer.opp.fullName} makes weight too'), style: ts(13, c: C.sub)),
      if (widget.offer.away) Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr('敵地の試合。判定は相手寄りになりやすい', 'Away fight. The judges may lean his way'), style: ts(12, c: C.warn))),
    ], tr('次へ', 'Next'), () => setState(() => phase = _Phase.scout));
  }

  // ---------- 相手の情報 ----------
  Widget _scout() {
    final o = widget.offer, opp = bout.c[1].f;
    final e = styleEdge(me.style, opp.style);
    final reach = me.reachCm - opp.reachCm;
    return _page([
      Row(children: [
        Face(seed: o.opp.seed, art: o.opp.face, size: 72),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(o.opp.fullName, style: ts(18, w: FontWeight.w800)),
            Text('${o.opp.record}・${o.opp.regionLabel}${o.opp.rival >= 0 ? tr('・宿敵 ${rivalsName(o.opp.rival)}', ' · rival ${rivalsName(o.opp.rival)}') : ''}', style: ts(12, c: C.sub)),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      _info(tr('型', 'Style'), '${opp.style.label}${e > 0 ? tr('（${me.shortName}が有利）', ' (favours ${me.shortName})') : e < 0 ? tr('（${me.shortName}が苦手）', ' (bad for ${me.shortName})') : ''}', e > 0 ? C.good : e < 0 ? C.warn : C.text),
      _info(tr('身長・リーチ', 'Height / reach'), tr('${opp.heightCm.round()}cm・${opp.reachCm.round()}cm（リーチは${reach >= 0 ? '${me.shortName}が${reach.round()}cm長い' : '相手が${(-reach).round()}cm長い'}）', '${opp.heightCm.round()} cm · ${opp.reachCm.round()} cm (${reach >= 0 ? '${me.shortName} has ${reach.round()} cm more reach' : 'he has ${(-reach).round()} cm more reach'})'), C.text),
      _info(tr('見立て', 'Read'), _strength(o.opp.rating - me.overall), C.text),
      _info(tr('リング', 'Ring'), Career.ringSizeLabel(bout.ringSize), C.text),
      if (bout.panel.length == 3) _info(tr('ジャッジ', 'Judges'), bout.panel.map((j) => tr('${j.ja}（${j.eye.ja}）', '${j.en} (${j.eye.en})')).join(tr('・', ', ')), C.text),
      if (bout.judgeAdvice().isNotEmpty) _info(tr('トレーナー', 'Coach'), bout.judgeAdvice(), C.gold),
      if (bout.studied && bout.eye >= 12) _info(tr('相手の作戦', 'His plan'), tr('こちらを研究して「${bout.c[1].plan.way?.ja ?? ''}」で来そうだ', 'They have studied us; expect "${bout.c[1].plan.way?.en ?? ''}"'), C.warn),
      if (bout.eye >= 12) _info(tr('相手の配分', 'His pacing'), bout.c[1].plan.pacing.label, C.text),
      if (bout.c[1].conduct == 2) _info(tr('素行', 'Conduct'), tr('荒っぽい（反則が多い）', 'Dirty (fouls a lot)'), C.warn),
      if (opp.stance != me.stance) _info(tr('構え', 'Stance'), opp.stance == Stance.southpaw ? tr('サウスポー（慣れ ${(bout.c[0].spFam * 100).round()}%）', 'Southpaw (familiarity ${(bout.c[0].spFam * 100).round()}%)') : tr('右構え', 'Orthodox'), bout.c[0].spFam < 0.5 ? C.warn : C.text),
      if (opp.techs.isNotEmpty) _info(tr('得意な技', 'Signature moves'), opp.techs.map((t) => t.label).join(tr('・', ', ')), C.text),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => showOppSheet(context, widget.ctl, me, o.opp, offer: o),
          icon: const Icon(Icons.search, size: 16, color: C.gold),
          label: Text(tr('戦績・強みと弱みを詳しく見る', 'Record, strengths and weaknesses'), style: ts(12, w: FontWeight.w700, c: C.gold)),
        ),
      ),
      _info(tr('弱み', 'Weakness'), bout.found.isNotEmpty ? tr('ビデオで見抜いた：${bout.found.first.ja}', 'Spotted on film: ${bout.found.first.en}') : tr('まだ分からない。戦いながら読む', 'Unknown. Read it as you go'), bout.found.isNotEmpty ? C.gold : C.sub),
    ], tr('作戦を決める', 'Set the game plan'), () => setState(() => phase = _Phase.plan));
  }

  Widget _info(String l, String v, Color c) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 92, child: Text(l, style: ts(12, c: C.sub))),
          Expanded(child: Text(v, style: ts(13, w: FontWeight.w700, c: c, h: 1.4))),
        ]),
      );

  String _strength(double d) {
    if (d > 1.5) return tr('かなり格上', 'Well above him');
    if (d > 0.5) return tr('少し格上', 'A step above');
    if (d > -0.5) return tr('五分', 'Even');
    if (d > -1.5) return tr('少し格下', 'A step below');
    return tr('格下', 'Well below');
  }

  // ---------- 作戦 ----------
  Widget _plan() => _page([
        Text(tr('4つを組み合わせて作戦を立てる。初めは${me.shortName}の型（${me.style.ja}）に合った形。相手の型と作戦との相性で効き目が変わる', 'Combine four choices. It starts from ${me.shortName}\'s style (${me.style.en}). How well it works depends on the opponent\'s style and plan'),
            style: ts(12, c: C.sub, h: 1.5)),
        const SizedBox(height: 4),
        ..._planEditor(),
      ], tr('ゴング', 'Ring the bell'), _gong);

  /// 作戦の4つの軸＋狙わせる技
  List<Widget> _planEditor() {
    Widget head(String t, String d) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t, style: ts(12, w: FontWeight.w700, c: C.sub)),
            if (d.isNotEmpty) Text(d, style: ts(11, c: C.faint, h: 1.4)),
          ]),
        );
    return [
      head(tr('戦い方（◎向いている ○ふつう △不向き）', 'Approach (◎ suits him · ○ fine · △ poor fit)'), plan.way?.desc ?? tr('選ぶと下の4つがそろう。下を手で変えると自分の組み立てになる', 'Pick one to set the four choices below; change them by hand to build your own')),
      _Choices<Way>(items: Way.values, selected: plan.way, label: (w) => '${w.mark(me)} ${w.label}', onPick: (w) => setState(() {
            final aim = plan.aim;
            plan = w.plan()..aim = aim;
          })),
      head(tr('距離', 'Distance'), plan.range.desc),
      _Choices<Range>(items: Range.values, selected: plan.range, label: (t) => t.label, onPick: (t) => setState(() => plan..range = t..way = null)),
      head(tr('主に使うパンチ（2つまで）', 'Main punches (up to 2)'), tr('選んだパンチを多く打つ。距離に合うパンチほど当たる', 'He throws these most. Punches that suit the distance land more')),
      _Choices<Stat>(
          items: planPunches,
          selected: null,
          multi: plan.punches,
          label: (t) => '${punchLabel(t)} ${me.shownStat(t)}',
          onPick: (t) => setState(() {
                plan.way = null;
                if (plan.punches.contains(t)) {
                  if (plan.punches.length > 1) plan.punches.remove(t);
                } else {
                  if (plan.punches.length >= 2) plan.punches.remove(plan.punches.first);
                  plan.punches.add(t);
                }
              })),
      head(tr('手数', 'Output'), plan.pace.desc),
      _Choices<Pace>(items: Pace.values, selected: plan.pace, label: (t) => t.label, onPick: (t) => setState(() => plan..pace = t..way = null)),
      head(tr('守り', 'Defence'), plan.guard.desc),
      _Choices<Guard>(items: Guard.values, selected: plan.guard, label: (t) => t.label, onPick: (t) => setState(() => plan..guard = t..way = null)),
      head(tr('ラウンドの配分', 'Pacing'), plan.pacing.desc),
      _Choices<Pacing>(items: Pacing.values, selected: plan.pacing, label: (t) => t.label, onPick: (t) => setState(() => plan.pacing = t)),
      if (plan.pacing == Pacing.peak) ...[
        head(tr('全力のラウンド（2つまで）', 'All-out rounds (up to 2)'), ''),
        _Choices<int>(
            items: [for (var r = 1; r <= bout.rounds; r++) r],
            selected: null,
            multi: plan.peaks,
            label: (r) => '${r}R',
            onPick: (r) => setState(() {
                  if (!plan.peaks.remove(r)) {
                    if (plan.peaks.length >= 2) plan.peaks.remove(plan.peaks.first);
                    plan.peaks.add(r);
                  }
                })),
      ],
      if (me.techs.isNotEmpty) ...[
        head(tr('狙わせる技', 'Signature move to look for'), plan.aim == null ? tr('選ぶと、その技を出す回数が増え、決まりやすくなる', 'Pick one and he looks for it more, and it lands better') : plan.aim!.desc),
        _Choices<Tech>(items: me.techs.toList(), selected: plan.aim, label: (t) => t.label, onPick: (t) => setState(() => plan.aim = plan.aim == t ? null : t)),
      ],
    ];
  }

  /// 前のラウンドの数字（パンチの種類ごとの当たり／手数・自分の距離で戦えた割合）
  Widget _roundStats() {
    final a = bout.c[0], b = bout.c[1];
    String cell(Corner x, Stat t) => (x.thrownR[t] ?? 0) == 0 ? '−' : '${x.landedR[t] ?? 0}/${x.thrownR[t]}';
    TableRow row(String l, String x, String y, {bool bold = false}) => TableRow(children: [
          Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(l, style: ts(12, c: C.sub))),
          Text(x, textAlign: TextAlign.center, style: ts(13, w: bold ? FontWeight.w800 : FontWeight.w700)),
          Text(y, textAlign: TextAlign.center, style: ts(13, w: bold ? FontWeight.w800 : FontWeight.w700, c: const Color(0xFFE59A93))),
        ]);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('第${bout.round - 1}ラウンドの数字（当たり／手数）', 'Round ${bout.round - 1} numbers (landed / thrown)'), style: ts(12, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 4),
        Table(columnWidths: const {0: FlexColumnWidth(1.3), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1)}, children: [
          row('', me.shortName, b.f.shortName),
          for (final t in planPunches)
            if ((a.thrownR[t] ?? 0) + (b.thrownR[t] ?? 0) > 0) row(punchLabel(t) + (a.plan.punches.contains(t) ? tr('（主）', ' (main)') : ''), cell(a, t), cell(b, t)),
          row(tr('合計', 'Total'), '${a.landedRoundAll}/${a.thrownRound}', '${b.landedRoundAll}/${b.thrownRound}', bold: true),
          row(tr('自分の距離', 'Own distance'), '${(a.rangeShareR * 100).round()}%', '${(b.rangeShareR * 100).round()}%'),
        ]),
        const SizedBox(height: 6),
        if (bout.roundCards.isNotEmpty) Text(tr('採点：', 'Scoring: ') + bout.roundCards.last.reason, style: ts(12, c: C.gold, h: 1.4)),
      ]),
    );
  }

  // ---------- 試合：上にリングの枠、下に実況 ----------
  Widget _fight() => Stack(children: [
        Column(children: [
        Transform.translate(offset: Offset(counting && downCount.isOdd ? 5 : 0, counting && downCount.isOdd ? -2 : 0), child: _Ring(bout: bout, offer: widget.offer, upTo: counting ? downAt : null)),
        Expanded(
          child: ListView.builder(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            itemCount: counting ? downAt : bout.calls.length,
            itemBuilder: (_, i) => _CallLine(call: bout.calls[i], names: [bout.c[0].f.shortName, bout.c[1].f.shortName]),
          ),
        ),
        LinearProgressIndicator(value: bout.moment / Bout.momentsPerRound, minHeight: 3, color: C.red, backgroundColor: C.line),
        _Bottom(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(bout.shoutsLeft > 0 ? tr('声かけ（このラウンドあと1回）', 'Shout (1 left this round)') : tr('声かけ（次のラウンドまで待つ）', 'Shout (wait for next round)'), style: ts(11, c: C.faint))),
              TextButton(onPressed: bout.over || counting ? null : _askTowel, style: TextButton.styleFrom(minimumSize: const Size(0, 28), padding: const EdgeInsets.symmetric(horizontal: 8)), child: Text(tr('タオル', 'Towel'), style: ts(12, w: FontWeight.w700, c: C.red))),
            ]),
            const SizedBox(height: 4),
            LayoutBuilder(builder: (context, box) {
              final w = (box.maxWidth - 18) / 4;
              return Wrap(spacing: 6, runSpacing: 6, children: [
                for (final s in bout.shoutsFor())
                  SizedBox(
                    width: w,
                    child: OutlinedButton(
                      onPressed: bout.shoutsLeft > 0 ? () => setState(() => bout.shout(s)) : null,
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.line), padding: const EdgeInsets.symmetric(horizontal: 2)),
                      child: Text(s.label, style: ts(11, w: FontWeight.w700, c: bout.shoutsLeft > 0 ? C.text : C.faint), textAlign: TextAlign.center, maxLines: 2),
                    ),
                  ),
              ]);
            }),
          ]),
        ),
        ]),
        if (counting) Positioned.fill(child: _DownOverlay(name: bout.c[downSide].f.shortName, mine: downSide == 0, count: downCount, target: downTarget)),
      ]);

  // ---------- 合間：画面全体がコーナー ----------
  Widget _corner() {
    final signs = <String>[for (var i = 0; i + 1 < bout.oppSigns.length; i += 2) tr(bout.oppSigns[i], bout.oppSigns[i + 1])];
    Widget step(String n, String t) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Row(children: [
            Container(width: 20, height: 20, alignment: Alignment.center, decoration: const BoxDecoration(color: C.redDeep, shape: BoxShape.circle), child: Text(n, style: ts(11, w: FontWeight.w800))),
            const SizedBox(width: 8),
            Expanded(child: Text(t, style: ts(13, w: FontWeight.w700, h: 1.4))),
          ]),
        );
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Face(seed: me.faceSeed, art: me.face, size: 72, hurt: bout.c[0].hp < 50 || bout.c[0].cut > 0),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(bout.scoreRead(), style: ts(15, w: FontWeight.w800, c: C.gold)),
                const SizedBox(height: 4),
                Text('${me.shortName}：${bout.mySigns().join('・')}', style: ts(13, h: 1.45)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          if (signs.isNotEmpty) Text(tr('相手：', 'Opponent: ') + signs.join('・'), style: ts(13, c: const Color(0xFFE59A93), h: 1.45)),
          if (bout.found.isNotEmpty || bout.c[1].seen.isNotEmpty)
            Text(tr('見抜いたこと：', 'You know: ') + [...bout.found.map((w) => w.label), ...bout.c[1].seen.map((q) => q.label)].join('・'), style: ts(13, c: C.gold, h: 1.45)),
          if (bout.c[0].seen.isNotEmpty) Text(tr('読まれている癖：', 'Habits they have read: ') + bout.c[0].seen.map((q) => q.label).join('・'), style: ts(13, c: C.warn, h: 1.45)),
          if (bout.oppChangeSeen && bout.oppChangeJa.isNotEmpty) Text(tr('相手は「${bout.oppChangeJa}」に変えてきた', 'He has switched to "${bout.oppChangeEn}"'), style: ts(13, w: FontWeight.w700, c: C.warn, h: 1.45)),
          if (bout.paceNote.isNotEmpty) Text(bout.paceNote, style: ts(13, c: C.sub, h: 1.45)),
          _roundStats(),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('${widget.ctl.game.trainerOf(me)?.fullName ?? tr('トレーナー', 'Coach')}${bout.coachLine()}', style: ts(13, w: FontWeight.w700, h: 1.45)),
          ),
          step('1', tr('作戦（相手は${bout.c[1].plan.summary}）', 'Game plan (he is going ${bout.c[1].plan.summary})')),
          ..._planEditor(),
          step('2', tr('手当て（2つまで）', 'Corner work (up to 2)')),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            PartsFigure(x: bout.c[0], title: me.shortName),
            PartsFigure(x: bout.c[1], title: bout.c[1].f.shortName, detail: bout.eye >= 12 ? 2 : bout.eye >= 7 ? 1 : 0),
          ]),
          Text(bout.c[0].partsLine(), style: ts(12, c: C.sub, h: 1.4)),
          _Choices<Care>(items: Care.values, selected: null, multi: care, label: (k) => '${_careNeeded(k) ? '● ' : ''}${k.label}', onPick: (k) => setState(() {
            if (!care.remove(k) && care.length < 2) care.add(k);
          })),
          SwitchListTile(
            value: take,
            onChanged: (v) => setState(() => take = v),
            contentPadding: EdgeInsets.zero,
            activeThumbColor: C.gold,
            title: Text(tr('このラウンドは取りに行く', 'Go and win this round'), style: ts(14, w: FontWeight.w700)),
            subtitle: Text(tr('このラウンドだけ手数と当たりが上がる。スタミナを多く使う', 'More output and accuracy this round only. Costs more stamina'), style: ts(11, c: C.sub)),
          ),
          step('3', tr('かける言葉（性格と信頼で効き目が変わる）', 'What to tell him (depends on character and trust)')),
          _Choices<Word>(items: bout.wordsFor(), selected: word, label: (w) => w.label, onPick: (w) => setState(() => word = word == w ? null : w)),
        ]),
      ),
      _Bottom(
        child: Row(children: [
          OutlinedButton(
            onPressed: _askTowel,
            style: OutlinedButton.styleFrom(minimumSize: const Size(96, 50), side: const BorderSide(color: C.red)),
            child: Text(tr('タオル', 'Towel'), style: ts(14, w: FontWeight.w700, c: C.red)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: _nextRound,
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 50)),
              child: Text(tr('第${bout.round}ラウンドへ', 'Round ${bout.round}'), style: ts(15, w: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ]);
  }

  // ---------- 判定の読み上げ ----------
  Widget _reading() {
    final cards = bout.result!.cards;
    final a = me.shortName, b = bout.c[1].f.shortName;
    String line(List<int> c) => c[0] == c[1] ? tr('${c[0]}-${c[1]} 引き分け', '${c[0]}-${c[1]} even') : c[0] > c[1] ? '${c[0]}-${c[1]} $a' : '${c[1]}-${c[0]} $b';
    return Column(children: [
      _Ring(bout: bout, offer: widget.offer),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 16), children: [
          Text(tr('判定の結果を読み上げます', 'We go to the scorecards'), style: ts(15, w: FontWeight.w700, c: C.sub)),
          const SizedBox(height: 10),
          for (var j = 0; j < 3 && j < read; j++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(tr('ジャッジ${j + 1}：${line(cards[j])}', 'Judge ${j + 1}: ${line(cards[j])}'), style: ts(20, w: FontWeight.w800, c: cards[j][0] > cards[j][1] ? C.gold : cards[j][0] < cards[j][1] ? const Color(0xFFE59A93) : C.text)),
            ),
        ]),
      ),
    ]);
  }

  // ---------- 結果 ----------
  /// 手当てで戻せる部位がたまっている
  bool _careNeeded(Care k) {
    final x = bout.c[0];
    return switch (k) {
      Care.cut => x.cut > 0,
      Care.swelling => x.swell > 30,
      Care.breath => x.st < 70 || x.body > 30,
      Care.legs => x.legs > 30,
      Care.arms => x.armL > 30 || x.armR > 30,
      Care.cool => x.basePlan != null && x.plan.summary != x.basePlan!.summary,
    };
  }

  Widget _result() {
    final g = widget.ctl.game, r = done!;
    final win = r.result == 1, draw = r.result == 0;
    final after = [for (final t in Tier.values) g.rankOf(me, t)];
    final moves = <String>[
      for (var i = 0; i < Tier.values.length; i++)
        if (rankBefore[i] != after[i])
          after[i] == null
              ? tr('${Tier.values[i].ja}ランキングから外れた', 'Dropped out of the ${Tier.values[i].en} rankings')
              : rankBefore[i] == null
                  ? tr('${Tier.values[i].ja}ランキングに${after[i]}位で入った', 'Entered the ${Tier.values[i].en} rankings at #${after[i]}')
                  : tr('${Tier.values[i].ja}ランキング ${rankBefore[i]}位 → ${after[i]}位', '${Tier.values[i].en} rankings #${rankBefore[i]} → #${after[i]}'),
    ];
    return _page([
      Text(win ? tr('勝利！', 'Victory!') : draw ? tr('引き分け', 'Draw') : tr('敗戦', 'Defeat'), style: ts(32, w: FontWeight.w800, c: win ? C.gold : draw ? C.text : C.red)),
      Text('${r.method.label}${r.method == Method.decision || r.method == Method.draw ? '' : tr('（${r.round}R）', ' (R${r.round})')}', style: ts(15, c: C.sub)),
      if (bout.result!.cards.isNotEmpty && (r.method == Method.decision || r.method == Method.techDecision || r.method == Method.draw))
        Text(bout.result!.cards.map((c) => '${c[0]}-${c[1]}').join(' / '), style: ts(13, c: C.sub)),
      if (r.title != null && win) Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr('${r.title!.ja}王座', '${r.title!.en} title'), style: ts(16, w: FontWeight.w800, c: C.gold))),
      const SizedBox(height: 14),
      const SizedBox(height: 4),
      Text(tr('勝ち負けを分けたこと', 'What decided it'), style: ts(13, w: FontWeight.w700, c: C.sub)),
      const SizedBox(height: 4),
      for (final x in bout.reasons()) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('・${tr(x[0], x[1])}', style: ts(14, h: 1.45))),
      if (bout.roundCards.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text(tr('ラウンドごとの採点（ジャッジ3人）', 'Round by round (3 judges)'), style: ts(13, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 4),
        for (final rc in bout.roundCards)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text('${rc.round}R　${rc.points.map((p) => '${p[0]}-${p[1]}').join(' ')}　${rc.reason}', style: ts(12, c: C.sub, h: 1.4)),
          ),
      ],
      const SizedBox(height: 10),
      _info(tr('ジムの取り分', 'Gym share'), yen((widget.offer.purse * gymCut * (bout.missedWeight ? 0.8 : 1)).round()), C.text),
      if (widget.offer.show == 0) _info(tr('チケット', 'Tickets'), tr('${yen(widget.ctl.game.lastTickets)}（人気 ${me.fans.round()}）', '${yen(widget.ctl.game.lastTickets)} (popularity ${me.fans.round()})'), C.gold),
      for (final m in moves) _info(tr('ランキング', 'Rankings'), m, C.text),
      if (fightGains(me).isNotEmpty) _info(tr('この試合で伸びた', 'Grew in this fight'), fightGains(me).take(4).map((e) => '${e.$1.label(me.stance)} +${e.$2.toStringAsFixed(1)}').join(tr('・', ', ')), C.good),
      _info(tr('戦績', 'Record'), me.record, C.text),
      _info(tr('終わった時の体', 'Body at the end'), bout.c[0].partsLine(), C.sub),
      if (bout.c[0].deduct > 0) _info(tr('減点', 'Deductions'), '${bout.c[0].deduct}（${bout.c[0].fouls.map((k) => k.label).toSet().join('・')}）', C.warn),
      const SizedBox(height: 8),
      Text(tr('試合の後', 'After the fight'), style: ts(13, w: FontWeight.w700, c: C.sub)),
      const SizedBox(height: 6),
      RestBox(ctl: widget.ctl, f: me),
    ], tr('ジムへ戻る', 'Back to the gym'), () => Navigator.pop(context));
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(color: C.surface, border: Border(top: BorderSide(color: C.line))),
        child: child,
      );
}

/// 両者の並び（顔・名前・戦績）
class _Tape extends StatelessWidget {
  const _Tape({required this.bout, required this.offer});
  final Bout bout;
  final Offer offer;
  @override
  Widget build(BuildContext context) {
    final a = bout.c[0].f, b = bout.c[1].f;
    Widget side(dynamic f, String name, String sub, bool right) => Expanded(
          child: Column(crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
            Face(seed: f.faceSeed, art: f.face, size: 56),
            const SizedBox(height: 4),
            Text(name, style: ts(14, w: FontWeight.w700), overflow: TextOverflow.ellipsis),
            Text(sub, style: ts(11, c: C.sub)),
          ]),
        );
    return Column(children: [
      if (offer.title != null)
        Padding(padding: const EdgeInsets.only(bottom: 6), child: Chip2(tr('${offer.title!.ja}タイトルマッチ', '${offer.title!.en} title fight'), color: C.gold, fg: const Color(0xFF241A06))),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        side(a, a.fullName, a.record, false),
        Padding(padding: const EdgeInsets.only(top: 18), child: Text('VS', style: ts(20, w: FontWeight.w700, c: C.red))),
        side(b, offer.opp.fullName, '${b.record}・${offer.opp.regionLabel}', true),
      ]),
    ]);
  }
}

String rivalsName(int i) => const ['黒崎ボクシングジム', 'サンライズ・プロモーション', 'アイアン・クラウン'][i.clamp(0, 2)];

/// 片方の様子（数字は出さず、見て分かることだけ）
List<String> sideSigns(Corner x) {
  final out = <String>[];
  if (x.hp < 35) {
    out.add(tr('膝が揺れる', 'Legs wobbling'));
  } else if (x.hp < 60) {
    out.add(tr('効いている', 'Hurt'));
  }
  if (x.st < 40) out.add(tr('息が上がる', 'Gassed'));
  if (x.cut > 0) out.add(tr('出血', 'Bleeding'));
  if (x.swell > 40) out.add(tr('目が腫れる', 'Eye swelling'));
  if (out.isEmpty) out.add(tr('まだ元気', 'Fresh'));
  return out;
}

/// リングの枠：両者の様子と、決まったパンチを大きく（後でここに3Dを入れる）
class _Ring extends StatelessWidget {
  const _Ring({required this.bout, required this.offer, this.upTo});
  final Bout bout;
  final Offer offer;
  final int? upTo; // ここまでの実況だけを見る
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * 0.36;
    Call? big;
    for (final c in bout.calls.take(upTo ?? bout.calls.length).toList().reversed.take(6)) {
      if (c.big && c.side >= 0) {
        big = c;
        break;
      }
    }
    Widget side(int s) {
      final x = bout.c[s];
      final name = s == 0 ? x.f.shortName : offer.opp.fullName;
      return Expanded(
        child: Column(crossAxisAlignment: s == 0 ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
          Face(seed: s == 0 ? x.f.faceSeed : offer.opp.seed, art: s == 0 ? x.f.face : offer.opp.face, size: 52, hurt: x.hp < 50 || x.cut > 0),
          const SizedBox(height: 4),
          Text(name, style: ts(13, w: FontWeight.w700), overflow: TextOverflow.ellipsis),
          Text(sideSigns(x).join(tr('・', ' · ')), style: ts(11, c: x.hp < 50 || x.st < 40 ? C.warn : C.good), textAlign: s == 0 ? TextAlign.left : TextAlign.right),
          if (x.downs > 0) Text(tr('ダウン${x.downs}回', '${x.downs} knockdown${x.downs > 1 ? 's' : ''}'), style: ts(11, w: FontWeight.w700, c: C.red)),
        ]),
      );
    }

    return Container(
      height: h,
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A1E1D), Color(0xFF1B1416)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF5A2A26), width: 2),
      ),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [side(0), const SizedBox(width: 8), side(1)]),
        const Spacer(),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            big?.text ?? '',
            key: ValueKey(big),
            textAlign: TextAlign.center,
            style: ts(19, w: FontWeight.w800, c: big == null ? C.text : big.down ? C.gold : big.side == 0 ? const Color(0xFFFF8A80) : const Color(0xFFB9B9C2), h: 1.35),
          ),
        ),
        const Spacer(),
        _FlowBar(value: bout.flowBar, left: bout.c[0].f.shortName, right: bout.c[1].f.shortName),
        const SizedBox(height: 6),
        Text(tr('第${bout.round}ラウンド${offer.away ? '・敵地' : ''}', 'Round ${bout.round}${offer.away ? ' · away' : ''}'), style: ts(11, c: C.faint)),
      ]),
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({required this.items, required this.selected, required this.label, required this.onPick, this.multi});
  final List<T> items;
  final T? selected;
  final Set<T>? multi;
  final String Function(T) label;
  final void Function(T) onPick;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 6, runSpacing: 6, children: [
        for (final t in items)
          ChoiceChip(
            label: Text(label(t), style: ts(12, w: FontWeight.w700, c: (multi?.contains(t) ?? t == selected) ? Colors.white : C.text)),
            selected: multi?.contains(t) ?? t == selected,
            selectedColor: C.redDeep,
            backgroundColor: C.surface2,
            showCheckmark: false,
            side: const BorderSide(color: C.line),
            onSelected: (_) => onPick(t),
          ),
      ]);
}

/// 階級の名前（短い表示用）
String clsLabel(int cls) => weightClasses[cls].label;

/// 実況の1行：自分の選手は左に赤、相手は右に灰。流れ・解説・会場は形を変える
class _CallLine extends StatelessWidget {
  const _CallLine({required this.call, required this.names});
  final Call call;
  final List<String> names;

  static const _oppText = Color(0xFFB9B9C2);

  Widget _tag(int side) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: side == 0 ? C.redDeep : const Color(0xFF3B3B44), borderRadius: BorderRadius.circular(4)),
        child: Text(names[side], style: ts(11, w: FontWeight.w800, c: Colors.white)),
      );

  @override
  Widget build(BuildContext context) {
    final cl = call;
    final w = cl.big ? FontWeight.w700 : FontWeight.w400;
    Widget body;
    if (cl.down) {
      body = Center(child: Text(cl.text, textAlign: TextAlign.center, style: ts(16, w: FontWeight.w800, c: C.gold, h: 1.4)));
    } else {
      switch (cl.kind) {
        case CallKind.flow:
          body = Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
            decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(6), border: Border(left: BorderSide(color: cl.side == 1 ? const Color(0xFF6A6A74) : cl.side == 0 ? C.red : C.gold, width: 3))),
            child: Text(cl.text, style: ts(13, w: FontWeight.w700, c: C.gold, h: 1.4)),
          );
        case CallKind.pundit:
          body = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.mic_none, size: 15, color: Color(0xFFD9C38A))),
            const SizedBox(width: 6),
            Expanded(child: Text(cl.text, style: ts(13, c: const Color(0xFFD9C38A), h: 1.45))),
          ]);
        case CallKind.crowd:
          body = Center(child: Text(cl.text, textAlign: TextAlign.center, style: ts(cl.big ? 13 : 12, w: w, c: C.faint, h: 1.4)));
        case CallKind.ring:
          body = Center(child: Text(cl.text, textAlign: TextAlign.center, style: ts(12, w: FontWeight.w700, c: C.sub, h: 1.4)));
        case CallKind.play:
          if (cl.side < 0) {
            body = Center(child: Text(cl.text, textAlign: TextAlign.center, style: ts(12, c: C.sub, h: 1.4)));
          } else if (cl.side == 0) {
            body = Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.9,
                alignment: Alignment.centerLeft,
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _tag(0),
                  const SizedBox(width: 6),
                  Expanded(child: Text(cl.text, style: ts(cl.big ? 14 : 13, w: w, c: cl.big ? const Color(0xFFFF8A80) : C.text, h: 1.4))),
                ]),
              ),
            );
          } else {
            body = Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.9,
                alignment: Alignment.centerRight,
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(cl.text, textAlign: TextAlign.right, style: ts(cl.big ? 14 : 13, w: w, c: cl.big ? Colors.white : _oppText, h: 1.4))),
                  const SizedBox(width: 6),
                  _tag(1),
                ]),
              ),
            );
          }
      }
    }
    return Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: body);
  }
}

/// 流れの棒：真ん中から、優勢な側へ伸びる（左が自分）
class _FlowBar extends StatelessWidget {
  const _FlowBar({required this.value, required this.left, required this.right});
  final double value;
  final String left, right;
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(tr('流れ', 'Momentum'), style: ts(10, c: C.faint)),
        const SizedBox(height: 2),
        Row(children: [
          SizedBox(width: 56, child: Text(left, style: ts(11, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
          Expanded(
            child: LayoutBuilder(builder: (_, box) {
              final half = box.maxWidth / 2, len = value.abs() * half;
              return SizedBox(
                height: 8,
                child: Stack(children: [
                  Container(decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(4))),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 250),
                    left: value >= 0 ? half - len : half,
                    width: len,
                    top: 0,
                    bottom: 0,
                    child: Container(decoration: BoxDecoration(color: value >= 0 ? C.red : const Color(0xFF8A8A94), borderRadius: BorderRadius.circular(4))),
                  ),
                  Positioned(left: half - 1, width: 2, top: 0, bottom: 0, child: Container(color: C.faint)),
                ]),
              );
            }),
          ),
          SizedBox(width: 56, child: Text(right, textAlign: TextAlign.right, style: ts(11, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
        ]),
      ]);
}

/// ダウンの演出：画面が暗くなって揺れ、カウントを1つずつ読む
class _DownOverlay extends StatelessWidget {
  const _DownOverlay({required this.name, required this.mine, required this.count, required this.target});
  final String name;
  final bool mine;
  final int count, target;
  @override
  Widget build(BuildContext context) {
    final done = count >= target;
    final end = target == 10 ? tr('KO！', 'KO!') : target == 0 ? tr('試合終了', 'It\'s over') : tr('立ち上がった！', 'He\'s up!');
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(count),
        tween: Tween(begin: 1, end: 0),
        duration: const Duration(milliseconds: 300),
        builder: (_, v, child) => Transform.translate(offset: Offset(math.sin(v * math.pi * 6) * 10 * v, 0), child: child),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('ダウン！', 'DOWN!'), style: ts(30, w: FontWeight.w800, c: C.red)),
            const SizedBox(height: 6),
            Text(name, style: ts(18, w: FontWeight.w700, c: mine ? C.text : const Color(0xFFB9B9C2))),
            const SizedBox(height: 18),
            Text(count == 0 ? '' : '$count', style: ts(96, w: FontWeight.w800, c: C.gold, h: 1.0)),
            const SizedBox(height: 12),
            AnimatedOpacity(opacity: done ? 1 : 0, duration: const Duration(milliseconds: 200), child: Text(end, style: ts(26, w: FontWeight.w800, c: target == 8 ? C.good : C.red))),
          ]),
        ),
      ),
    );
  }
}
