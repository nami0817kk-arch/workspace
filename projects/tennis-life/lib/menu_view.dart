import 'dart:math';

import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/pupil.dart';
import 'game/season.dart';
import 'game/tactic.dart';
import 'l10n.dart';
import 'ui.dart';

/// ポイントの並び（力8・技3）。0 は出さない。
String pointLine(List<num> v) => [for (final p in Pts.values) if (v[p.index].round() case final n when n > 0) '${p.label}$n'].join(tr('・', ' · '));
String costLine(Map<Pts, int> cost) => [for (final e in cost.entries) if (e.value > 0) '${e.key.label}${tr('', ' ')}${e.value}'].join(tr('・', ' · '));

/// ある枠数に合わせた組み方。足りない分は [coach] で埋め、できない特訓は練習試合に替える。
List<Drill> refit(Season s, List<Drill> menu, List<Drill> coach) => [
      for (var i = 0; i < coach.length; i++)
        switch (i < menu.length ? menu[i] : coach[i]) { Drill.special when s.feat == null || !s.canFeat(s.feat!) => Drill.sparring, Drill.study when !s.canStudy => Drill.film, final d => d },
    ];

/// ポイント6種の、集め方と使い道。
void openPoints(BuildContext context, Season s) => sheet(context, tr('ポイントの集め方と使い道', 'How points work'), (context) => [
      for (final p in Pts.values) ...[
        Head('${p.label}${tr('　', '  ')}${s.stock[p.index]}'),
        Item(tr('ためる：${[for (final d in Drill.values) if (d != Drill.special && (d.points[p] ?? 0) >= 5) d.label].join('・')}', 'Earn: ${[for (final d in Drill.values) if (d != Drill.special && (d.points[p] ?? 0) >= 5) d.label].join(', ')}')),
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

/// 練習の画面。始めはコーチの案の表で、「自分で組む」で、週の午前と午後に1つずつ置く。
class MenuView extends StatefulWidget {
  const MenuView(this.s, {super.key, required this.menu, required this.coach, required this.weeks, required this.picks, required this.notes, required this.onMenu, required this.change, required this.onPlan, required this.onDone, required this.onBack});
  final Season s;

  /// いまの組み方と、コーチの組み方。長さは同じ。
  final List<Drill> menu, coach;
  final List<Week> weeks;

  /// この回の予定。最後の1つが、自分で戦う大会。
  final List<Fair> picks;

  /// 組み方の下に出す知らせ。true なら良い知らせ。
  final List<(String, bool)> notes;

  /// null ならコーチの案に戻す。
  final void Function(List<Drill>?) onMenu;
  final void Function(VoidCallback) change;
  final VoidCallback onPlan, onDone, onBack;

  @override
  State<MenuView> createState() => _MenuViewState();
}

class _MenuViewState extends State<MenuView> {
  bool _own = false;
  Season get s => widget.s;
  List<Drill> get menu => widget.menu;
  int get _sides => widget.picks.isEmpty ? 0 : widget.picks.length - 1;

  static String _toil(Drill d) => d.tire < 0
      ? tr('抜ける', 'recover')
      : d.tire == 0
          ? tr('なし', 'none')
          : d.hard
              ? tr('きつい', 'hard')
              : tr('ふつう', 'medium');

  static List<num> _points(Drill d, [int times = 1]) => [for (final p in Pts.values) (d.points[p] ?? 0) * Season.drillRate * times];

  Event? get _main => widget.picks.lastOrNull?.event;

  /// 備える組み立てを選ぶ。当たりそうな相手を添える。
  void _study() {
    final e = _main;
    if (e == null) return;
    final path = [for (final (i, p) in s.preview(e)) (i, p, p.on(e.surface, e.title, 0).usual)], first = path.first.$1;
    String when(int i) => i == first ? tr('初戦', 'first match') : tr('${i - first + 1}試合目', 'match ${i - first + 1}');
    sheet(context, tr('どの組み立てに備える？', 'Prepare for which game plan?'), (context) => [
          Item(tr('${e.title}で、勝ち進むと当たりそうな相手の、ふだんの組み立て', 'The usual plans of those you may meet at the ${e.title}')),
          for (final c in Scheme.values)
            Item('${c.label}',
                key: ValueKey('study_${c.name}'),
                strong: true,
                now: c == s.studyOf(e),
                note: path.any((x) => x.$3 == c) ? [for (final (i, p, u) in path) if (u == c) '${when(i)} ${p.name}'].join(tr('・', ' · ')) : tr('当たりそうな人はいない', 'nobody on your path'),
                onTap: () {
                  Navigator.pop(context);
                  widget.change(() => s.studyOn = c);
                }),
        ]);
  }

  String _name(Drill d) => d == Drill.special ? tr('特訓「${s.feat!.arts[s.stageOf(s.feat!)]}」', 'Special: ${s.feat!.arts[s.stageOf(s.feat!)]}') : '${d.label}';

  /// 噛み合う相手。
  Iterable<Combo> _fits(Drill d) => Combo.values.where((c) => c.first == d || c.then == d);

  void _about(Drill d) => sheet(context, _name(d), (context) => [
        Pair(tr('1枠で入るポイント', 'Points per session'), d.points.isEmpty ? tr('なし', 'none') : pointLine(_points(d))),
        Pair(tr('疲れ', 'Fatigue'), _toil(d)),
        if (d.base.abilities.isNotEmpty) Pair(tr('鍛える能力', 'Trains'), [for (final a in d.base.abilities) '${a.label}'].join(tr('・', ', '))),
        if (d == Drill.home) Item(tr('母のごはんを食べて、よく眠る。疲れは完全休養ほど抜けないが、調子が沈んでいるときは戻る。', 'Your mother\'s cooking and a long sleep. It clears less fatigue than a full day off, but lifts you if your form is down.')),
        if (d == Drill.study) Item(tr('当たりそうな相手の組み立てを1つ選んで備える。相手がその形で来た試合で、点が取りやすくなり、早く読める。2枠なら、さらに効く。外れると効かない', 'Pick one game plan your likely opponents use. When someone plays it, you win more points and read it sooner. Two sessions work better. If nobody plays it, it does nothing')),
        if (d == Drill.special) Pair(tr('覚えるまで', 'To learn it'), tr('${s.featDone}／${s.featNeed(s.feat!)}枠', '${s.featDone}/${s.featNeed(s.feat!)}')),
        for (final c in _fits(d)) Pair(tr('噛み合う組（午前 → 午後）', 'Pairs well (AM, then PM)'), '${c.label}'),
        if (d.hard) Item(tr('きつい練習が3つ続くと、体を痛めやすい', 'Three hard sessions in a row and you may get hurt')),
        Item(tr('同じ練習は、3つ目から半分しか身につかない', 'From the third time, a repeated drill earns half')),
      ]);

  void _open(int at) => sheet(context, at.isOdd ? tr('午後の練習', 'Afternoon') : tr('午前の練習', 'Morning'), (context) {
        final before = at.isOdd ? menu[at - 1] : null, feat = s.feat;
        Widget row(Drill d) {
          final combo = before == null ? null : Combo.of(before, d);
          return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Item(
                _name(d),
                key: ValueKey('drill_${d.name}'),
                strong: true,
                now: d == menu[at],
                note: [
                  if (d.points.isNotEmpty) pointLine(_points(d)),
                  tr('疲れ ${_toil(d)}', 'fatigue: ${_toil(d)}'),
                  if (combo != null) tr('午前と噛み合う', 'fits the morning'),
                  if (s.flaw case final f? when d != Drill.special && d.trains(f)) tr('課題に効く', 'helps your flaw'),
                  if (d == Drill.study) tr('相手の組み立てに備える', 'for one opposing game plan'),
                  if (d == Drill.home) tr('沈んだ調子が戻る', 'lifts you out of a slump'),
                  if (d == Drill.special) tr('あと${s.featNeed(feat!) - s.featDone}枠', '${s.featNeed(feat) - s.featDone} to go'),
                ].join(tr('・', ' · ')),
                onTap: () {
                  Navigator.pop(context);
                  widget.onMenu([...menu]..[at] = d);
                  if (d == Drill.study) _study();
                },
              ),
            ),
            const SizedBox(width: 8),
            Flat(tr('くわしく', 'More'), () => _about(d)),
          ]);
        }

        return [
          if (feat != null && s.canFeat(feat)) ...[Head(tr('必殺技', 'Special')), row(Drill.special)],
          for (final p in Practice.values)
            if ([for (final d in Drill.values) if (d.base == p && d != Drill.special && (d != Drill.study || _main != null && s.canStudy)) d] case final of when of.isNotEmpty) ...[
              Head(p == Practice.prepare ? tr('頭を使う', 'Study') : '${p.label}'),
              for (final d in of) row(d),
            ],
        ];
      });

  void _books() => sheet(context, tr('保存した組み方', 'Saved plans'), (context) => [
        for (var i = 0; i < Season.booksMost; i++) ...[
          Head(tr('組み方${i + 1}', 'Plan ${i + 1}')),
          if (i < s.books.length) Item({for (final d in s.books[i]) '${d.label}'}.join(tr('・', ', '))) else Item(tr('まだ空いている', 'Empty')),
          const SizedBox(height: 6),
          Row(children: [
            if (i < s.books.length) ...[
              Expanded(
                child: Flat(tr('これを使う', 'Use it'), () {
                  Navigator.pop(context);
                  widget.onMenu([for (var k = 0; k < menu.length; k++) s.books[i][k % s.books[i].length]]);
                }, key: ValueKey('use$i')),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Flat(
                  tr('今の組み方を保存', 'Save this plan'),
                  i > s.books.length || menu.isEmpty
                      ? null
                      : () {
                          Navigator.pop(context);
                          widget.change(() => s.keepBook(i, menu));
                        },
                  key: ValueKey('book$i')),
            ),
          ]),
        ],
      ]);

  void _combos() => sheet(context, tr('噛み合う組み合わせ', 'Pairs that work'), (context) => [
        Text(tr('同じ週の午前と午後に、この順で置く。主なポイントが5割多く、疲れも半分。', 'Put them in the morning and afternoon of the same week, in this order: 50% more points and half the fatigue.'), style: smallOn(context)),
        for (final c in Combo.values) Pair('${c.label}', [for (final b in c.boosts) '${b.label}'].join(tr('・', ', '))),
      ]);

  Widget _cell(int at) {
    final d = menu[at], rest = d.base == Practice.rest;
    return Expanded(
      child: Semantics(
        button: true,
        label: at.isOdd ? tr('午後', 'Afternoon') : tr('午前', 'Morning'),
        child: Material(
          color: rest ? const Color(0xff1c2326) : slateColor,
          child: InkWell(
            key: ValueKey('frame$at'),
            onTap: () => _open(at),
            child: tone(true, Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Builder(builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(_name(d), style: thick(13)))),
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text([if (d.points.isNotEmpty) pointLine(_points(d)), _toil(d)].join(tr('・', ' · ')), style: smallOn(context)))),
              ])),
            )),
          ),
        ),
      ),
    );
  }

  /// 体・きつさ・噛み合い・知らせ。どちらの画面にも出す。
  List<Widget> _facts(List<Combo> combos) {
    final after = s.loadAfter(menu, _sides), hard = menu.where((d) => d.hard).length, rest = menu.where((d) => d.tire < 0).length;
    final again = [for (final (i, d) in menu.indexed) if (d != Drill.special && d.points.isNotEmpty && menu.take(i).where((x) => x == d).length > 1) d].length;
    final bad = _own ? warnColor : redColor, good = _own ? paleColor : blueColor;
    return [
      Pair(tr('大会の前の体', 'Body before the event'), '${s.load.label} → ${after.label}', color: after.index >= Load.heavy.index ? bad : null),
      Pair(tr('きつい練習／休養', 'Hard sessions / rest'), tr('$hard回／$rest回', '$hard / $rest')),
      if (tooHard(menu)) Item(tr('きつい練習が3つ続く。体を痛めやすい', 'Three hard sessions in a row. You may get hurt'), color: bad),
      Pair(tr('噛み合う組（＋の印）', 'Pairs that work (+)'), combos.isEmpty ? tr('なし', 'none') : tr('${combos.length}組・5割増し', '${combos.length}, 50% more')),
      if (again > 0) Item(tr('同じ練習の3つ目から半分になる枠：$again', 'Sessions at half value (third repeat on): $again'), color: bad),
      if (s.feat case final f?) Pair(tr('特訓「${f.arts[s.stageOf(f)]}」', 'Training ${f.arts[s.stageOf(f)]}'), tr('${s.featDone} → ${(s.featDone + menu.where((d) => d == Drill.special).length).clamp(0, s.featNeed(f))}／${s.featNeed(f)}枠', '${s.featDone} → ${(s.featDone + menu.where((d) => d == Drill.special).length).clamp(0, s.featNeed(f))} of ${s.featNeed(f)}')),
      if (menu.contains(Drill.study))
        if (_main case final e?) Pair(tr('対策（押すと変える）', 'Match prep (tap to change)'), tr('「${s.studyOf(e).label}」・${menu.where((d) => d == Drill.study).length}枠', '${s.studyOf(e).label}, ${menu.where((d) => d == Drill.study).length} session(s)'), onTap: _study),
      for (final (t, ok) in widget.notes) Item(t, color: ok ? good : bad),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final (raw, combos) = s.forecast(menu);
    final mine = !_same(menu, widget.coach), gain = [for (final v in raw) v.round()];
    if (_own) return _build(gain, combos);
    final count = <Drill, int>{};
    for (final d in menu) {
      count[d] = (count[d] ?? 0) + 1;
    }
    final rows = count.entries.toList()..sort((a, b) => b.value == a.value ? a.key.index - b.key.index : b.value - a.value);
    return board(
      key: ValueKey('menu${s.now}'),
      title: tr('練習', 'Practice'),
      onBack: widget.onBack,
      bottom: [
        Row(children: [
          Expanded(child: Flat(tr('自分で組む', 'Plan it yourself'), () => setState(() => _own = true), key: const ValueKey('own'), height: 46)),
          const SizedBox(width: 8),
          Expanded(child: NextButton(tr('これで行く', 'Go with this'), widget.onDone)),
        ]),
      ],
      children: [
        Head(mine ? tr('自分の組み方', 'Your plan') : s.coach == Coach.alone && !s.junior ? tr('基本の案', 'Basic plan') : tr('${s.nameOf(Who.coach)}の案', '${s.nameOf(Who.coach)}\'s plan'), s.junior ? tr('${menu.length}枠', '${menu.length} sessions') : tr('${menu.length}枠・合間の大会$_sidesつ', '${menu.length} sessions, $_sides extra ${_sides == 1 ? 'event' : 'events'}')),
        Item(tr('練習', 'Drill'), tail: [Cell(tr('回数', 'Times'), 34), Cell(tr('入るポイント', 'Points'), 104), Cell(tr('疲れ', 'Fatigue'), 44)]),
        for (final MapEntry(key: d, value: n) in rows)
          Item(_name(d), strong: true, onTap: () => _about(d), tail: [
            Cell('$n', 34),
            Cell(d.points.isEmpty ? '−' : pointLine(_points(d, n)), 104),
            Cell(_toil(d), 44, color: d.hard ? redColor : null),
          ]),
        if (menu.isEmpty) Item(tr('今回は、練習できる週が無い', 'No weeks to train this time')),
        Head(tr('ポイント', 'Points'), tr('いま → 練習のあと', 'now → after practice')),
        Numbers([for (final p in Pts.values) ('${p.label}', '${s.stock[p.index]}→${s.stock[p.index] + gain[p.index]}', '+${gain[p.index]}')], onTap: () => openPoints(context, s)),
        Head(tr('そのほか', 'Also')),
        ..._facts(combos),
        if (!s.junior) Item(tr('合間の大会を減らすと、練習の枠が増える', 'Fewer extra events means more practice'), onTap: widget.onPlan, tail: [Text(tr('予定へ', 'Plan'), style: thick(null, blueColor))]),
      ],
    );
  }

  static bool _same(List<Drill> a, List<Drill> b) => a.length == b.length && [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);

  Widget _build(List<int> gain, List<Combo> combos) {
    var at = 0;
    final main = widget.picks.lastOrNull;
    return board(
      key: ValueKey('build${s.now}'),
      dark: true,
      title: tr('自分で組む', 'Plan your practice'),
      onBack: () => setState(() => _own = false),
      bottom: [
        Numbers([for (final p in Pts.values) ('${p.label}', '+${gain[p.index]}', null)], onTap: () => openPoints(context, s)),
        NextButton(tr('この組み方で行く', 'Go with this plan'), widget.onDone),
      ],
      children: [
        Builder(builder: (context) => Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 3),
              child: Row(children: [
                const SizedBox(width: 40),
                Expanded(child: Text(tr('午前', 'Morning'), style: smallOn(context))),
                const SizedBox(width: 18),
                Expanded(child: Text(tr('午後', 'Afternoon'), style: smallOn(context))),
              ]),
            )),
        for (final (w, week) in widget.weeks.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: SizedBox(
              height: week == Week.rest || week == Week.train ? 44 : 30,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(width: 40, child: Align(alignment: Alignment.centerLeft, child: FittedBox(child: Text(tr('${w + 1}週', 'Wk ${w + 1}'), style: const TextStyle(fontSize: 12, color: dimText))))),
                if ((week == Week.rest || week == Week.train) && at + 1 < menu.length) ...[
                  _cell(at++),
                  SizedBox(width: 18, child: Combo.of(menu[at - 1], menu[at]) == null ? null : const Icon(Icons.add, size: 15, color: paleColor)),
                  _cell(at++),
                ] else
                  Expanded(
                    child: InkWell(
                      onTap: s.junior ? null : widget.onPlan,
                      child: Container(
                        decoration: BoxDecoration(border: Border.all(color: week == Week.event ? Colors.white : dimLine)),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.centerLeft,
                        child: Text(
                            switch (widget.picks.where((f) => f.at <= w && w < f.end).firstOrNull) {
                              final f? when f == main => tr('${f.event.title}（自分で戦う）', '${f.event.title} (you play)'),
                              final f? => tr('${f.event.title}（結果だけ）', '${f.event.title} (result only)'),
                              _ => '${week.label}',
                            },
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: week == Week.event ? thick(13) : const TextStyle(fontSize: 12.5)),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        const SizedBox(height: 4),
        ..._facts(combos),
        const SizedBox(height: 10),
        Row(spacing: 6, children: [
          Expanded(child: Flat(tr('コーチの案に戻す', 'Reset to coach\'s'), () => widget.onMenu(null))),
          Expanded(child: Flat(tr('保存した組み方', 'Saved plans'), _books, key: const ValueKey('books'))),
          Expanded(child: Flat(tr('噛み合う一覧', 'Good pairs'), _combos)),
        ]),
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
        width: 128,
        child: Flat(
            s.capped(f)
                ? tr('上限', 'Max')
                : s.lopsided(f)
                    ? tr('ほかを先に', 'Others first')
                    : tr('+1（${costLine(s.costToRaise(f))}）', '+1 (${costLine(s.costToRaise(f))})'),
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
                          TextSpan(text: '${i > 0 ? tr('・', ' · ') : ''}${f.label} '),
                          TextSpan(text: '${s.facet(f)}', style: TextStyle(fontWeight: FontWeight.w700, color: s.canRaise(f) ? blueColor : inkColor)),
                        ],
                      ]),
                      style: small),
                ]),
              ),
              const SizedBox(width: 8),
              Text('${s.abilities[a.index]}', style: digits(20)),
              SizedBox(width: 34, child: Text('/${s.capOf(a)}', style: small)),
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
              note: tr('年末の衰え：足と体力 −${_fade(Ability.footwork)}・サーブなど −${_fade(Ability.serve)}。1回で20%軽くなる', 'Year-end decline: feet and stamina −${_fade(Ability.footwork)}, serve and others −${_fade(Ability.serve)}. Each one eases it by 20%'),
              tail: [
                SizedBox(
                    width: 128,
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
                      width: 128,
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
      if (read) Text(tr('ノアに見切られている。決めるか、特訓2枠で磨き直す', 'Noa can read this one. Land it anyway, or rework it with 2 sessions'), style: thick(12, redColor)),
      if (has && stage < 2)
        Text(
            s.primed.contains(x)
                ? hits + 1 >= Shot.steps[stage]
                    ? tr('仕込み済み。次に決めれば、進化する', 'Ready. Land it once more and it evolves')
                    : tr('仕込み済み。あと${Shot.steps[stage] - hits}回決めると、進化する', 'Prepared. Land it ${Shot.steps[stage] - hits} more times to evolve')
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
            Flat(read ? tr('特訓2枠で磨き直す', 'Rework it (2 sessions)') : tr('特訓する（練習に4枠）', 'Train it (4 sessions)'), () => change(() => s.aimFeat(x)), key: ValueKey('feat_${x.name}')),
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
                  : tr('試合に持っていけるのは3つ。1試合に1回、大事な1点で出す。特訓を選ぶと、練習の枠に置けるようになる。', 'Take up to three into a match, one use per match on a big point. Pick one to train and it appears among your practice sessions.'),
              style: const TextStyle(fontSize: 12, color: subColor, height: 1.4)),
          Head(tr('覚えている技', 'Learned'), tr('段と、試合で決めた回数', 'stage and times landed')),
          if (s.signatures.isEmpty) Item(tr('まだ無い', 'None yet')),
          for (final x in s.signatures) ..._shot(x),
          Head(tr('これから覚える技', 'Still to learn'), tr('いま／必要', 'now / needed')),
          for (final x in s.wishes) ..._shot(x),
        ],
      );
}
