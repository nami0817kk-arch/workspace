import 'dart:async';

import 'package:flutter/material.dart';

import '../game/bout.dart';
import '../game/career.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import '../game/stats.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';

/// 試合へ：見る（実況と合間の指示）か、結果だけ
Future<void> openBout(BuildContext context, GameController ctl, Offer o) async {
  final watch = await showModalBottomSheet<bool>(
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
    if (context.mounted) showResult(context, r);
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

void showResult(BuildContext context, FightRec r) {
  final win = r.result == 1, draw = r.result == 0;
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.surface,
      title: Text(win ? tr('勝利！', 'Victory!') : draw ? tr('引き分け', 'Draw') : tr('敗戦', 'Defeat'), style: ts(22, w: FontWeight.w700, c: win ? C.gold : draw ? C.text : C.red)),
      content: Text(
        '${r.name}　${tr('対', 'vs')}　${r.opp}\n${r.method.label}${r.method == Method.decision || r.method == Method.draw ? '' : tr('（${r.round}R）', ' (R${r.round})')}${r.title != null && win ? '\n${tr('${r.title!.ja}王座', '${r.title!.en} title')}' : ''}',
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

class _BoutScreenState extends State<BoutScreen> {
  late final Bout bout = widget.existing ?? widget.ctl.game.makeBout(widget.offer);
  Timer? timer;
  int speed = 2; // 1秒に何場面（×1 で1ラウンド約30秒）
  bool started = false, corner = false;
  Tactic tactic = Tactic.jab;
  Target target = Target.mix;
  final Set<Care> care = {};
  Word? word;

  @override
  void initState() {
    super.initState();
    // 途中から入ったとき：合間ならそのまま指示、ラウンド中なら続きから
    if (widget.existing != null) {
      started = true;
      tactic = bout.c[0].tactic;
      target = bout.c[0].target;
      if (bout.betweenRounds) {
        corner = true;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _run());
      }
    }
  }
  FightRec? done;
  final scroll = ScrollController();

  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    super.dispose();
  }

  void _run() {
    timer?.cancel();
    timer = Timer.periodic(Duration(milliseconds: (1000 / speed).round()), (_) => _tick());
  }

  void _tick() {
    if (bout.over) {
      timer?.cancel();
      _finish();
      return;
    }
    bout.step();
    if (bout.betweenRounds) {
      timer?.cancel();
      corner = true;
      tactic = bout.c[0].tactic;
      target = bout.c[0].target;
      care.clear();
      word = null;
    }
    if (bout.over) {
      timer?.cancel();
      _finish();
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
  }

  void _finish() {
    if (done != null) return;
    done = widget.ctl.finishBout(widget.offer, bout);
    setState(() {});
  }

  void _start() {
    bout.setCorner(tactic, target, const []);
    started = true;
    _run();
    setState(() {});
  }

  void _nextRound() {
    bout.setCorner(tactic, target, care.toList(), word: word);
    corner = false;
    _run();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !started || done != null,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: C.bg,
          automaticallyImplyLeading: !started || done != null,
          title: Text(started ? tr('第${bout.round}ラウンド／${bout.rounds}R', 'Round ${bout.round} of ${bout.rounds}') : tr('試合前', 'Pre-fight'), style: ts(16, w: FontWeight.w700)),
          actions: [
            if (started && done == null)
              TextButton(
                onPressed: () => setState(() {
                  speed = speed == 1 ? 2 : speed == 2 ? 4 : 1;
                  if (!corner) _run();
                }),
                child: Text('×$speed', style: ts(14, w: FontWeight.w700, c: C.sub)),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(children: [
            _Tape(bout: bout, offer: widget.offer),
            if (started) _MySigns(bout: bout),
            Expanded(
              child: !started
                  ? _PreFight(bout: bout, tactic: tactic, target: target, onTactic: (t) => setState(() => tactic = t), onTarget: (t) => setState(() => target = t))
                  : ListView.builder(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      itemCount: bout.calls.length,
                      itemBuilder: (_, i) {
                        final cl = bout.calls[i];
                        final color = cl.down ? C.gold : cl.side == 0 ? C.text : cl.side == 1 ? const Color(0xFFE59A93) : C.sub;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text(cl.text, style: ts(cl.big ? 15 : 13, w: cl.big ? FontWeight.w700 : FontWeight.w400, c: color, h: 1.4)),
                        );
                      },
                    ),
            ),
            if (!started)
              _Bottom(child: FilledButton(onPressed: _start, style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 52)), child: Text(tr('ゴング', 'Ring the bell'), style: ts(16, w: FontWeight.w700))))
            else if (done != null)
              _Bottom(
                child: Column(children: [
                  Text(done!.result == 1 ? tr('勝利！', 'Victory!') : done!.result == 0 ? tr('引き分け', 'Draw') : tr('敗戦', 'Defeat'),
                      style: ts(24, w: FontWeight.w700, c: done!.result == 1 ? C.gold : done!.result == 0 ? C.text : C.red)),
                  Text('${done!.method.label}${done!.method == Method.decision || done!.method == Method.draw ? '' : tr('（${done!.round}R）', ' (R${done!.round})')}　${tr('ジムの取り分', 'Gym share')} ${yen((widget.offer.purse * gymCut).round())}',
                      style: ts(13, c: C.sub)),
                  if (bout.result!.method == Method.decision || bout.result!.method == Method.techDecision || bout.result!.method == Method.draw)
                    Text(bout.result!.cards.map((c) => '${c[0]}-${c[1]}').join(' / '), style: ts(13, c: C.sub)),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(double.infinity, 50)),
                    child: Text(tr('ジムへ戻る', 'Back to the gym'), style: ts(15, w: FontWeight.w700)),
                  ),
                ]),
              )
            else if (corner)
              _CornerPanel(
                bout: bout,
                tactic: tactic,
                target: target,
                care: care,
                word: word,
                onWord: (w) => setState(() => word = word == w ? null : w),
                onTactic: (t) => setState(() => tactic = t),
                onTarget: (t) => setState(() => target = t),
                onCare: (k) => setState(() {
                  if (!care.remove(k) && care.length < 2) care.add(k);
                }),
                onGo: _nextRound,
                onTowel: () => setState(() {
                  bout.towel();
                  _finish();
                }),
              )
            else
              _Bottom(
                child: Row(children: [
                  for (final s in Shout.values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: OutlinedButton(
                          onPressed: bout.shoutsLeft > 0 ? () => setState(() => bout.shout(s)) : null,
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), side: const BorderSide(color: C.line), padding: const EdgeInsets.symmetric(horizontal: 4)),
                          child: Text(s.label, style: ts(12, w: FontWeight.w700, c: bout.shoutsLeft > 0 ? C.text : C.faint), textAlign: TextAlign.center),
                        ),
                      ),
                    ),
                  Text('${bout.shoutsLeft}', style: ts(14, w: FontWeight.w700, c: C.sub)),
                ]),
              ),
            if (started && done == null && !corner) LinearProgressIndicator(value: bout.moment / Bout.momentsPerRound, minHeight: 3, color: C.red, backgroundColor: C.line),
          ]),
        ),
      ),
    );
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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A1E1D), C.bg])),
      child: Column(children: [
        if (offer.title != null)
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Chip2(tr('${offer.title!.ja}タイトルマッチ', '${offer.title!.en} title fight'), color: C.gold, fg: const Color(0xFF241A06))),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          side(a, a.fullName, a.record, false),
          Padding(padding: const EdgeInsets.only(top: 18), child: Text('VS', style: ts(20, w: FontWeight.w700, c: C.red))),
          side(b, offer.opp.fullName, '${b.record}・${offer.opp.regionLabel}', true),
        ]),
        if (offer.opp.rival >= 0)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr('宿敵 ${rivalsName(offer.opp.rival)} の選手', 'Fighter from rival ${rivalsName(offer.opp.rival)}'), style: ts(12, w: FontWeight.w700, c: C.red))),
      ]),
    );
  }
}

String rivalsName(int i) => const ['黒崎ボクシングジム', 'サンライズ・プロモーション', 'アイアン・クラウン'][i.clamp(0, 2)];

/// 自分の選手の様子（数字は出さず、見て分かることだけ）
class _MySigns extends StatelessWidget {
  const _MySigns({required this.bout});
  final Bout bout;
  @override
  Widget build(BuildContext context) {
    final me = bout.c[0];
    final bad = me.hp < 50 || me.st < 40 || me.cut > 0;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(8)),
      child: Text('${me.f.shortName}：${bout.mySigns().join('・')}', style: ts(12, w: FontWeight.w700, c: bad ? C.warn : C.good, h: 1.4)),
    );
  }
}

class _PreFight extends StatelessWidget {
  const _PreFight({required this.bout, required this.tactic, required this.target, required this.onTactic, required this.onTarget});
  final Bout bout;
  final Tactic tactic;
  final Target target;
  final void Function(Tactic) onTactic;
  final void Function(Target) onTarget;
  @override
  Widget build(BuildContext context) {
    final me = bout.c[0];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
      Text(tr('試合前の指示', 'Game plan'), style: ts(16, w: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(tr('相手のことは、戦いながら様子で読む。弱みを見抜くと作戦が当たる。', 'Read the opponent as the fight goes. Find his weakness and your plan lands.'), style: ts(12, c: C.sub, h: 1.5)),
      if (me.st < 95)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(tr('減量と疲れで、スタミナ${me.st.round()}から始まる', 'Weight cut and fatigue: starts at ${me.st.round()} stamina'), style: ts(12, c: C.warn)),
        ),
      const SizedBox(height: 12),
      Text(tr('動き方', 'Tactic'), style: ts(12, w: FontWeight.w700, c: C.sub)),
      const SizedBox(height: 6),
      _Choices<Tactic>(items: Tactic.values, selected: tactic, label: (t) => t.label, onPick: onTactic),
      const SizedBox(height: 12),
      Text(tr('狙う所', 'Target'), style: ts(12, w: FontWeight.w700, c: C.sub)),
      const SizedBox(height: 6),
      _Choices<Target>(items: Target.values, selected: target, label: (t) => t.label, onPick: onTarget),
    ]);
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

class _CornerPanel extends StatelessWidget {
  const _CornerPanel({required this.bout, required this.tactic, required this.target, required this.care, required this.word, required this.onWord, required this.onTactic, required this.onTarget, required this.onCare, required this.onGo, required this.onTowel});
  final Bout bout;
  final Tactic tactic;
  final Target target;
  final Set<Care> care;
  final Word? word;
  final void Function(Word) onWord;
  final void Function(Tactic) onTactic;
  final void Function(Target) onTarget;
  final void Function(Care) onCare;
  final VoidCallback onGo, onTowel;
  @override
  Widget build(BuildContext context) {
    final signs = <String>[for (var i = 0; i + 1 < bout.oppSigns.length; i += 2) tr(bout.oppSigns[i], bout.oppSigns[i + 1])];
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.55),
      decoration: const BoxDecoration(color: C.surface, border: Border(top: BorderSide(color: C.red, width: 2))),
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 10, 16, 12), children: [
        Text(tr('インターバル（第${bout.round - 1}R終了）', 'Between rounds (after R${bout.round - 1})'), style: ts(15, w: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(bout.scoreRead(), style: ts(13, w: FontWeight.w700, c: C.gold)),
        Text('${bout.c[0].f.shortName}：${bout.mySigns().join('・')}', style: ts(12, c: C.text, h: 1.4)),
        if (signs.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(tr('相手の様子：', 'Opponent: ') + signs.join('・'), style: ts(13, c: const Color(0xFFE59A93), h: 1.4)),
        ],
        if (bout.found.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(tr('見抜いたこと：', 'You know: ') + bout.found.map((w) => w.label).join('・'), style: ts(13, c: C.gold, h: 1.4))),
        const SizedBox(height: 10),
        _Choices<Tactic>(items: Tactic.values, selected: tactic, label: (t) => t.label, onPick: onTactic),
        const SizedBox(height: 6),
        _Choices<Target>(items: Target.values, selected: target, label: (t) => t.label, onPick: onTarget),
        const SizedBox(height: 6),
        Text(tr('手当て（2つまで）', 'Corner work (up to 2)'), style: ts(12, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 4),
        _Choices<Care>(items: Care.values, selected: null, multi: care, label: (k) => k.label, onPick: onCare),
        const SizedBox(height: 6),
        Text(tr('かける言葉（性格と信頼で効き目が変わる）', 'What to tell him (depends on his character and trust)'), style: ts(12, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 4),
        _Choices<Word>(items: Word.values, selected: word, label: (w) => w.label, onPick: onWord),
        const SizedBox(height: 10),
        Row(children: [
          OutlinedButton(
            onPressed: onTowel,
            style: OutlinedButton.styleFrom(minimumSize: const Size(96, 48), side: const BorderSide(color: C.red)),
            child: Text(tr('タオル', 'Towel'), style: ts(14, w: FontWeight.w700, c: C.red)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: onGo,
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 48)),
              child: Text(tr('第${bout.round}ラウンドへ', 'Round ${bout.round}'), style: ts(15, w: FontWeight.w700)),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// 階級の名前（短い表示用）
String clsLabel(int cls) => weightClasses[cls].label;
