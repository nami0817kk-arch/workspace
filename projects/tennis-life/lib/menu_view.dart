import 'dart:math';

import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/pupil.dart';
import 'game/season.dart';
import 'game/tactic.dart';
import 'l10n.dart';
import 'ui.dart';

/// ポイントの並び（力8・技3）。0 は出さない。
String pointLine(List<num> v) => [for (final p in Pts.values) if (v[p.index].round() case final n when n > 0) '${p.label}${tr('', ' ')}$n'].join(tr('・', ' · '));
String costLine(Map<Pts, int> cost) => [for (final e in cost.entries) if (e.value > 0) '${e.key.label}${tr('', ' ')}${e.value}'].join(tr('・', ' · '));

/// [p] がよく入る練習の、狙う能力。
List<String> _sources(Pts p) => [for (final a in Ability.values) if (Drill.values.any((d) => !d.chosen && d.trains(a) && (d.points[p] ?? 0) >= 5)) '${a.label}'];

/// ポイント6種の、集め方と使い道。
void openPoints(BuildContext context, Season s) => sheet(context, tr('ポイントの集め方と使い道', 'How points work'), (context) => [
      for (final p in Pts.values) ...[
        Head('${p.label}${tr('　', '  ')}${s.stock[p.index]}'),
        Item(tr('ためる：${_sources(p).join('・')}の練習', 'Earn: ${_sources(p).join(', ')} practice')),
        Item(tr('使う：${[for (final f in Facet.values) if (f.kinds.$1 == p) f.label].join('・')}', 'Spend: ${[for (final f in Facet.values) if (f.kinds.$1 == p) f.label].join(', ')}')),
      ],
      const SizedBox(height: 8),
      Text(tr('試合でも入る。格上・大きな大会・接戦ほど多く、負けても入る。', 'Matches earn points too: more against stronger rivals, at bigger events and in close matches, even when you lose.'), style: smallOn(context)),
    ]);

/// ためたポイント6種。
class Stock extends StatelessWidget {
  const Stock(this.s, {super.key});
  final Season s;

  @override
  Widget build(BuildContext context) => Numbers([for (final p in Pts.values) ('${p.label}', '${s.stock[p.index]}', null)], onTap: () => openPoints(context, s));
}

/// 練習の画面。何を伸ばすかを1つ選ぶだけ。中身の練習はコーチが組む。
class WorkView extends StatelessWidget {
  const WorkView(this.s, {super.key, required this.work, required this.picks, required this.frames, required this.notes, required this.onWork, required this.change, required this.onPlan, required this.onDone, required this.onBack});
  final Season s;
  final Work work;

  /// この回の予定。最後の1つが、自分で戦う大会。
  final List<Fair> picks;

  /// 練習を置ける枠の数（1週に2つ）。
  final int frames;

  /// 選んだ練習の知らせ。true なら良い知らせ。
  final List<(String, bool)> notes;
  final void Function(Work) onWork;
  final void Function(VoidCallback) change;
  final VoidCallback onPlan, onDone, onBack;

  Event? get _main => picks.lastOrNull?.event;

  /// 備える組み立てを選ぶ。当たりそうな相手を添える。
  void _study(BuildContext context) {
    final e = _main;
    if (e == null) return;
    final path = [for (final (i, p) in s.preview(e)) (i, p, p.on(e.surface, e.title, 0).usual)], first = path.firstOrNull?.$1 ?? 0;
    String when(int i) => i == first ? tr('初戦', 'first match') : tr('${i - first + 1}試合目', 'match ${i - first + 1}');
    sheet(context, tr('どの組み立てに備える？', 'Prepare for which game plan?'), (context) => [
          Item(tr('${e.title}で、勝ち進むと当たりそうな相手の、ふだんの組み立て。その形で来た相手から点が取りやすくなり、早く読める。外れると効かない', 'The usual plans of those you may meet at the ${e.title}. When someone plays the one you pick, you win more points and read it sooner. If nobody does, it does nothing')),
          for (final c in Scheme.values)
            Item('${c.label}',
                key: ValueKey('study_${c.name}'),
                strong: true,
                now: c == s.studyOf(e),
                note: path.any((x) => x.$3 == c) ? [for (final (i, p, u) in path) if (u == c) '${when(i)} ${p.name}'].join(tr('・', ' · ')) : tr('当たりそうな人はいない', 'nobody on your path'),
                onTap: () {
                  Navigator.pop(context);
                  change(() => s.studyOn = c);
                }),
        ]);
  }

  /// 押すと何が起きるかを1行で。
  String _note(Work w) => switch (w) {
        Work.rest => tr('疲れがいちばん抜ける。ポイントはほとんど入らない', 'Clears the most fatigue. Hardly any points'),
        Work.home => tr('母のごはんで休む。沈んだ調子が戻る', 'Your mother\'s cooking. Lifts you out of a slump'),
        Work.study => _main == null ? tr('出る大会を決めると選べる', 'Choose an event first') : tr('「${s.studyOf(_main!).label}」に備える。当たると勝ちやすい', 'Prepare for ${s.studyOf(_main!).label}. Easier wins if they play it'),
        Work.special => s.feat == null || !s.canFeat(s.feat!)
            ? tr('能力の画面の「必殺技」で、覚える技を選ぶと始められる', 'Pick a special on the Raise screen first')
            : tr('「${s.feat!.arts[s.stageOf(s.feat!)]}」 の進み ${s.featDone}/${s.featNeed(s.feat!)}', '${s.feat!.arts[s.stageOf(s.feat!)]}: ${s.featDone}/${s.featNeed(s.feat!)} done'),
        _ => [for (final f in Facet.inside(w.ability!)) whole('${f.label} ${s.facet(f)}')].join(tr('・', ' · ')),
      };

  @override
  Widget build(BuildContext context) {
    final (tip, why) = s.advice(_main);
    final menu = s.menuFor(work, frames), gain = [for (final v in s.forecast(menu)) v.round()];
    final e = _main, path = e == null ? const [] : s.preview(e), hits = {if (e != null) for (final a in Ability.values) a: s.openTo(a, e)};
    final aimed = hits[work.ability] ?? const [];
    final after = s.loadAfter(menu, picks.isEmpty ? 0 : picks.length - 1);
    Widget row(Work w) {
      final able = s.canDo(w, _main), a = w.ability;
      return Item(
        '${w.label}',
        key: ValueKey('work_${w.name}'),
        strong: true,
        now: w == work,
        color: able ? null : subColor,
        note: _note(w),
        onTap: !able
            ? null
            : () {
                onWork(w);
                if (w == Work.study) _study(context);
              },
        tail: [
          if (hits[a]?.length case final n? when n > 0) Text(tr('$n人に通る', 'hits $n'), style: thick(12, blueColor)),
          if (w == tip) Text(tr('すすめ', 'Tip'), style: thick(12, blueColor)),
          if (a != null && a == s.flaw) Text(tr('課題', 'Flaw'), style: thick(12, redColor)),
          if (a != null) Cell('${s.abilities[a.index]}', 30),
        ],
      );
    }

    return board(
      key: ValueKey('menu${s.now}'),
      title: tr('練習', 'Practice'),
      onBack: onBack,
      bottom: [
        Numbers([for (final p in Pts.values) ('${p.label}', '+${gain[p.index]}', null)], onTap: () => openPoints(context, s)),
        Pair(tr('大会の前の体', 'Body before the event'), '${s.load.label} → ${after.label}', color: after.index >= Load.heavy.index ? redColor : null),
        NextButton(tr('「${work.label}」で行く', 'Confirm: ${work.label}'), onDone),
      ],
      children: [
        Head(tr('何を伸ばす？', 'What will you work on?'), tr('空いている週 ${frames ~/ 2}', 'free weeks: ${frames ~/ 2}')),
        Item(s.coach == Coach.alone ? tr('すすめは「${tip.label}」。$why', 'Suggested: ${tip.label}. $why') : tr('${s.nameOf(Who.coach)}のすすめは「${tip.label}」。$why', '${s.nameOf(Who.coach)} suggests: ${tip.label}. $why')),
        if (e != null)
          Item(tr('「◯人に通る」は、${e.title}で当たりそうな${path.length}人のうち、弱い所を突ける人数。その相手から、大会の間ずっと点が取りやすい',
              '"hits" is how many of your ${path.length} likely opponents at the ${e.title} it hurts. Points come easier against them all event')),
        for (final a in Ability.values) row(Work.of(a)),
        Head(tr('ほかの過ごし方', 'Or instead')),
        for (final w in const [Work.special, Work.study, Work.rest, Work.home]) row(w),
        if (notes.isNotEmpty || aimed.isNotEmpty) Head(tr('「${work.label}」を選ぶと', 'With ${work.label}')),
        if (aimed.isNotEmpty) Item(tr('弱い所を突ける：${[for (final (_, p) in aimed) p.name].join('・')}', 'Hits the weak spot of ${[for (final (_, p) in aimed) p.name].join(', ')}'), color: blueColor),
        for (final (t, ok) in notes) Item(t, color: ok ? blueColor : redColor),
        Item(tr('合間の大会を減らすと、空いている週が増える', 'Fewer extra events means more practice'), onTap: onPlan, tail: [Text(tr('予定へ', 'Plan'), style: thick(null, blueColor))]),
      ],
    );
  }
}

/// ポイントを振って能力を上げる画面。
class RaiseView extends StatefulWidget {
  const RaiseView(this.s, {super.key, required this.change, required this.onBack, required this.onArts, required this.done, required this.onDone, this.open});
  final Season s;
  final void Function(VoidCallback) change;
  final VoidCallback onBack, onArts, onDone;

  /// 下のボタンの字。
  final String done;

  /// 始めから開いておく能力。
  final Ability? open;

  @override
  State<RaiseView> createState() => _RaiseViewState();
}

class _RaiseViewState extends State<RaiseView> {
  Season get s => widget.s;
  late Ability? _open = widget.open;

  /// 直前に上がったもの。
  String? _done;

  void _raise(Facet f) => widget.change(() {
        s.raise(f);
        _done = tr('${f.label}が ${s.facet(f)} になった', '${f.label} is now ${s.facet(f)}');
      });

  /// 必殺技の条件か、型の組み立てか、効く場面。
  String _why(Facet f) {
    for (final x in [?s.feat, ...s.wishes]) {
      if (x.needs.any((n) => n.$1 == f && s.facet(f) < n.$2)) return tr('「${x.arts.first}」を覚える条件', 'Needed to learn ${x.arts.first}');
    }
    for (final c in Scheme.first(s.style)) {
      if (c.facets.contains(f)) return tr('試合の手「${c.label}」に効く', 'Powers your ${c.label} game');
    }
    return '${f.when}';
  }

  void _about(Facet f) => sheet(context, '${f.label}${tr('　', '  ')}${s.facet(f)}', (context) => [
        Pair(tr('効く場面', 'When it matters'), '${f.when}'),
        Pair(tr('上限', 'Limit'), '${s.capOf(f.of)}'),
        Pair(tr('1つ上げるのに使う', 'Cost of +1'), s.capped(f) ? '−' : costLine(s.costToRaise(f))),
        Pair(tr('「${f.of.label}」の才能', 'Talent for ${f.of.label}'), s.talentKnown(f.of) ? '${s.talents[f.of.index].label}' : tr('まだわからない', 'Not known yet')),
        for (final c in Scheme.values.where((c) => c.facets.contains(f))) Pair(tr('効く試合の手', 'Match plan'), '${c.label}'),
        for (final x in Shot.values)
          for (final (g, n) in x.needs)
            if (g == f) Pair(tr('必殺技「${x.arts.first}」の条件', 'For ${x.arts.first}'), '${s.facet(f)}/$n'),
        if (s.lopsided(f)) Item(tr('同じ「${f.of.label}」のほかの2つを、先に上げよう', 'Raise the other two under ${f.of.label} first')),
      ]);

  String _fade(Ability a) => s.fadeOf(a, s.age + 1, s.tended).toStringAsFixed(1);

  Widget _up(Facet f, String key) => SizedBox(
        width: 136,
        child: Flat(
            s.capped(f)
                ? tr('上限', 'Max')
                : s.lopsided(f)
                    ? tr('ほかを先に', 'Others first')
                    : tr('+1  ${costLine(s.costToRaise(f))}', '+1\n${costLine(s.costToRaise(f))}'),
            s.canRaise(f) ? () => _raise(f) : null,
            key: ValueKey('$key${f.name}')),
      );

  List<Widget> _ability(BuildContext context, Ability a) {
    final on = _open == a, small = smallOn(context);
    return [
      Semantics(
        button: true,
        expanded: on,
        child: InkWell(
          key: ValueKey('ab_${a.name}'),
          onTap: () => setState(() => _open = on ? null : a),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${a.label}', style: thick(13.5)),
                  Text.rich(
                      TextSpan(children: [
                        for (final (i, f) in Facet.inside(a).indexed) ...[
                          TextSpan(text: '${i > 0 ? tr('・', ' · ') : ''}${whole('${f.label} ')}'),
                          TextSpan(text: whole('${s.facet(f)}'), style: TextStyle(fontWeight: FontWeight.w700, color: s.canRaise(f) ? blueColor : inkColor)),
                        ],
                      ]),
                      style: small),
                ]),
              ),
              const SizedBox(width: 8),
              Text('${s.abilities[a.index]}', style: digits(20)),
              SizedBox(width: 34, child: Text('/${s.limitOf(a)}', style: small)),
              Icon(on ? Icons.remove : Icons.add, size: 18, color: subColor),
            ]),
          ),
        ),
      ),
      if (on)
        for (final f in Facet.inside(a))
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            child: Row(children: [
              Expanded(
                child: InkWell(
                  onTap: () => _about(f),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${f.label}${tr('　', '  ')}${s.facet(f)}', style: thick()),
                    Text('${f.when}', style: small),
                    Text(tr('くわしく', 'More'), style: small.copyWith(color: blueColor, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              _up(f, 'facet_'),
            ]),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tips = s.tips;
    return board(
      key: ValueKey('raise${s.now}'),
      title: tr('能力アップ', 'Raise abilities'),
      onBack: widget.onBack,
      stick: Stock(s),
      bottom: [
        Row(children: [
          Expanded(
            child: Flat(
                tr('コーチに任せる', 'Let your coach do it'),
                () => widget.change(() {
                      final up = s.autoSpend();
                      _done = up.isEmpty ? tr('今は、振れるものが無い', 'Nothing to raise right now') : tr('上がった：${[for (final e in up.entries) '${e.key.label}+${e.value}'].join('・')}', 'Raised: ${[for (final e in up.entries) '${e.key.label} +${e.value}'].join(', ')}');
                    }),
                key: const ValueKey('auto')),
          ),
          const SizedBox(width: 8),
          Expanded(child: Flat(tr('必殺技へ', 'Specials'), widget.onArts, key: const ValueKey('arts'))),
        ]),
        const SizedBox(height: 8),
        NextButton(widget.done, widget.onDone),
      ],
      children: [
        if (_done case final t?) Padding(padding: const EdgeInsets.only(top: 10), child: Text(t, style: thick(13, blueColor))),
        Head(tr('おすすめ', 'Suggested'), tips.isEmpty ? '' : tr('先に上げるとよい順', 'best first')),
        if (tips.isEmpty) Item(tr('いまのポイントで上げられるものは無い。練習と試合でたまる', 'Nothing to raise yet. Practice and matches earn points')),
        for (final f in tips) Item('${f.label}${tr('　', '  ')}${s.facet(f)}', strong: true, note: _why(f), tail: [_up(f, 'tip_')]),
        if (s.tending) ...[
          Head(tr('長く戦うために', 'To play longer')),
          Item(tr('体の手入れ（${s.tended}／${Season.tendMost}）', 'Body care (${s.tended}/${Season.tendMost})'),
              strong: true,
              note: tr('年末の衰え：足と体力 −${_fade(Ability.footwork)}${_fade(Ability.serve) == '0.0' ? '' : '・サーブなど −${_fade(Ability.serve)}'}。1回で20%軽くなる', 'Year-end decline: feet and stamina −${_fade(Ability.footwork)}${_fade(Ability.serve) == '0.0' ? '' : ', serve and others −${_fade(Ability.serve)}'}. Each one eases it by 20%'),
              tail: [
                SizedBox(
                    width: 136,
                    child: Flat(
                        s.tended == Season.tendMost ? tr('今年は十分', 'Done this year') : costLine(s.tendCost),
                        s.canTend
                            ? () => widget.change(() {
                                  s.tend();
                                  _done = tr('体を手入れした。今年の衰えが軽くなる', 'You looked after your body. This year will take less out of you');
                                })
                            : null,
                        key: const ValueKey('tend'))),
              ]),
          if (s.teaching)
            Item(tr('若手に教える', 'Teach a youngster'),
                strong: true,
                note: s.pupil == 0 ? tr('年に1度。強さは変わらない', 'Once a year. It does not change your strength') : s.pupilAt == s.year ? '${lessonsGiven[min(s.pupil, lessonsGiven.length) - 1].$1}' : tr('教え子のトマ・${s.pupil}回教えた', 'Your student Toma, taught ${s.pupil} time(s)'),
                tail: [
                  SizedBox(
                      width: 136,
                      child: Flat(s.pupilAt == s.year ? tr('また来年', 'Next year') : costLine(Season.teachCost), s.canTeach ? () => widget.change(s.teach) : null, key: const ValueKey('teach'))),
                ]),
        ],
        Head(tr('すべての能力', 'All abilities'), tr('いま／上限', 'now / limit')),
        for (final a in Ability.values) Builder(builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _ability(context, a))),
        const SizedBox(height: 8),
        Builder(builder: (context) => Text(tr('緑の数字は、いまのポイントで上げられるもの。', 'Green numbers can be raised with the points you have.'), style: smallOn(context))),
      ],
    );
  }
}

/// 必殺技の画面。
class ArtsView extends StatelessWidget {
  const ArtsView(this.s, {super.key, required this.change, required this.onBack});
  final Season s;
  final void Function(VoidCallback) change;
  final VoidCallback onBack;

  List<Widget> _shot(Shot x) {
    final has = s.signatures.contains(x), stage = s.stageOf(x), read = s.noaRead == x, feat = s.feat == x, on = s.carried.contains(x), hits = s.mastery[x] ?? 0;
    final lack = x.needs.fold(0, (n, e) => n + (e.$2 - s.facet(e.$1)).clamp(0, 99));
    final state = has
        ? [tr('1段目', 'Stage 1'), tr('2段目', 'Stage 2'), tr('極めた', 'Mastered')][stage]
        : feat
            ? tr('特訓中 ${s.featDone}／${s.featNeed(x)}', 'Training ${s.featDone}/${s.featNeed(x)}')
            : s.meets(x)
                ? tr('特訓できる', 'Ready to train')
                : tr('条件まであと$lack', '$lack short');
    return [
      Item('${x.arts[stage]}', strong: true, note: '${x.label}', tail: [
        Text(state, style: thick(12, has || feat || s.meets(x) ? blueColor : subColor)),
        if (has) Text(tr('$hits回', '$hits hits'), style: digits(15)),
      ]),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Wrap(spacing: 14, runSpacing: 2, children: [
          for (final (f, n) in x.needs)
            Text.rich(TextSpan(text: '${f.label} ', children: [TextSpan(text: '${s.facet(f)}/$n', style: thick(null, s.facet(f) >= n ? blueColor : redColor))]), style: const TextStyle(fontSize: 12)),
        ]),
      ),
      if (read) Text(tr('ノアに見切られている。決めるか、特訓で磨き直す', 'Noa can read this one. Land it anyway, or rework it in training'), style: thick(12, redColor)),
      if (has && stage < 2)
        Text(
            s.primed.contains(x)
                ? hits + 1 >= Shot.steps[stage]
                    ? tr('仕込み済み。次に決めれば、進化する', 'Ready. Land it once more and it evolves')
                    : tr('仕込み済み。あと${Shot.steps[stage] - hits}回決めると、進化する', 'Prepared. Land it ${Shot.steps[stage] - hits} more times to evolve')
                : hits >= Shot.steps[stage]
                ? tr('あとは、ポイントを払って仕込めば進化できる', 'Landed enough. Spend points to prepare the next stage')
                : tr('進化には、${Shot.steps[stage]}回決めること（今$hits回）とポイントが要る', 'To evolve: land it ${Shot.steps[stage]} times ($hits so far) and spend points'),
            style: const TextStyle(fontSize: 12, color: subColor, height: 1.4)),
      const SizedBox(height: 5),
      Wrap(spacing: 8, runSpacing: 6, children: [
        for (final b in [
          if (has && !s.junior)
            Flat(on ? tr('試合に持っていく：はい', 'In matches: yes') : tr('試合に持っていく：いいえ', 'In matches: no'), (on ? s.carried.length < 2 : s.carried.length >= Season.carryMost) ? null : () => change(() => s.carry(x, !on)), on: on),
          if (has && stage < 2 && !s.primed.contains(x))
            Flat(tr('次の技を仕込む（${costLine(s.evolveCost(x))}）', 'Prepare the next stage (${costLine(s.evolveCost(x))})'), s.canPrime(x) ? () => change(() => s.prime(x)) : null, key: ValueKey('prime_${x.name}')),
          if (has && stage == 2 && x.needs.isNotEmpty)
            Flat((s.honed[x] ?? 0) == Season.honeMost ? tr('磨ききった', 'Polished to the limit') : tr('さらに磨く ${s.honed[x] ?? 0}／${Season.honeMost}（${costLine(s.honeCost(x))}）', 'Polish further ${s.honed[x] ?? 0}/${Season.honeMost} (${costLine(s.honeCost(x))})'), s.canHone(x) ? () => change(() => s.hone(x)) : null, key: ValueKey('hone_${x.name}')),
          if (feat)
            Flat(tr('特訓をやめる', 'Stop training'), () => change(() => s.aimFeat(null)))
          else if (!s.junior && (!has || read) && s.canFeat(x))
            Flat(read ? tr('特訓で磨き直す', 'Rework it') : tr('この技を特訓する', 'Train this one'), () => change(() => s.aimFeat(x)), key: ValueKey('feat_${x.name}')),
        ])
          IntrinsicWidth(child: b),
      ]),
      const SizedBox(height: 8),
    ];
  }

  @override
  Widget build(BuildContext context) => board(
        key: const ValueKey('artsView'),
        title: tr('必殺技', 'Specials'),
        onBack: onBack,
        bottom: [NextButton(tr('能力アップへ戻る', 'Back to abilities'), onBack)],
        children: [
          const SizedBox(height: 10),
          Text(
              s.junior
                  ? tr('必殺技の特訓は、18歳から。', 'You can train specials from age 18.')
                  : tr('試合に持っていけるのは3つ。1試合に1回、大事な1点で出す。覚えたい技を選ぶと、練習で「必殺技の特訓」ができる。', 'Take up to three into a match, one use per match on a big point. Pick one to learn, then choose Special training in practice.'),
              style: const TextStyle(fontSize: 12, color: subColor, height: 1.4)),
          Head(tr('覚えている技', 'Learned'), tr('段と、試合で決めた回数', 'stage and times landed')),
          if (s.signatures.isEmpty) Item(tr('まだ無い', 'None yet')),
          for (final x in s.signatures) ..._shot(x),
          Head(tr('これから覚える技', 'Still to learn'), tr('いま／必要', 'now / needed')),
          for (final x in s.wishes) ..._shot(x),
        ],
      );
}
