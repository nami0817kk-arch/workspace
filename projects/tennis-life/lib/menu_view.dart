import 'package:flutter/material.dart';

import 'calendar_view.dart';
import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'radar.dart';
import 'ui.dart';

const _light = Color(0xff8fe0ff), _warn = Color(0xffffa58c);

/// ポイントの並び（力8・技3）。0 は出さない。
String pointLine(List<num> v) => [for (final p in Pts.values) if (v[p.index].round() case final n when n > 0) '${p.label}$n'].join(tr('・', ' · '));
String costLine(Map<Pts, int> cost) => [for (final e in cost.entries) if (e.value > 0) '${e.key.label}${tr('', ' ')}${e.value}'].join(tr('・', ' · '));

/// ある枠数に合わせた組み方。足りない分は [coach] で埋め、できない特訓は練習試合に替える。
List<Drill> refit(Season s, List<Drill> menu, List<Drill> coach) => [
      for (var i = 0; i < coach.length; i++)
        switch (i < menu.length ? menu[i] : coach[i]) { Drill.special when s.feat == null || !s.canFeat(s.feat!) => Drill.sparring, final d => d },
    ];

/// 練習を組む画面。大会の無い週の、午前と午後に1つずつ置く。
class MenuView extends StatelessWidget {
  const MenuView(this.s, {super.key, required this.menu, required this.coach, required this.weeks, required this.sides, required this.mostSides, required this.notes, required this.onSides, required this.onMenu, required this.change, required this.onDone, required this.onBack});
  final Season s;

  /// いまの組み方と、コーチの組み方。長さは同じ。
  final List<Drill> menu, coach;
  final List<Week> weeks;

  /// 合間の大会の数と、入れられる数。
  final int sides, mostSides;

  /// 組み方の下に出す知らせ。true なら良い知らせ。
  final List<(String, bool)> notes;
  final void Function(int) onSides;

  /// null ならコーチの案に戻す。
  final void Function(List<Drill>?) onMenu;
  final void Function(VoidCallback) change;
  final VoidCallback onDone, onBack;

  static String _toil(Drill d) => d.tire < 0
      ? tr('疲れが抜ける', 'recover')
      : d.tire == 0
          ? tr('疲れない', 'no fatigue')
          : d.hard
              ? tr('きつい', 'hard')
              : tr('ふつう', 'medium');

  static List<num> _points(Drill d) => [for (final p in Pts.values) (d.points[p] ?? 0) * Season.drillRate];

  void _open(BuildContext context, int at) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: paperColor,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(),
        builder: (context) {
          final before = at.isOdd ? menu[at - 1] : null, feat = s.feat;
          Widget row(Drill d) {
            final combo = before == null ? null : Combo.of(before, d);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Tile(
                key: ValueKey('drill_${d.name}'),
                title: d == Drill.special ? tr('特訓「${feat!.arts[s.stageOf(feat)]}」', 'Special: ${feat.arts[s.stageOf(feat)]}') : '${d.label}',
                note: [
                  if (d == Drill.special) tr('あと${s.featNeed(feat!) - s.featDone}枠', '${s.featNeed(feat) - s.featDone} to go'),
                  if (d.points.isNotEmpty) pointLine(_points(d)),
                  _toil(d),
                  if (combo != null) tr('午前と噛み合う', 'fits the morning'),
                  if (s.flaw case final f? when d != Drill.special && d.trains(f)) tr('課題に効く', 'helps your flaw'),
                ].join(tr('・', ' · ')),
                selected: d == menu[at],
                onTap: () {
                  Navigator.pop(context);
                  onMenu([...menu]..[at] = d);
                },
              ),
            );
          }

          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .82),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                  Text(at.isOdd ? tr('午後の練習', 'Afternoon') : tr('午前の練習', 'Morning'), style: bold(20)),
                  const SizedBox(height: 8),
                  if (feat != null && s.canFeat(feat)) row(Drill.special),
                  for (final p in Practice.values)
                    if ([for (final d in Drill.values) if (d.base == p && d != Drill.special) d] case final of when of.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: Text(p == Practice.prepare ? tr('頭を使う', 'Study') : '${p.label}', style: bold(14, subColor)),
                      ),
                      for (final d in of) row(d),
                    ],
                ]),
              ),
            ),
          );
        },
      );

  Widget _cell(BuildContext context, int at) {
    final d = menu[at], rest = d.base == Practice.rest;
    return Expanded(
      child: Semantics(
        button: true,
        label: at.isOdd ? tr('午後', 'Afternoon') : tr('午前', 'Morning'),
        child: Material(
          color: rest ? const Color(0x14ffffff) : const Color(0xff1c5585),
          child: InkWell(
            key: ValueKey('frame$at'),
            onTap: () => _open(context, at),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text(d == Drill.special ? tr('特訓「${s.feat!.arts[s.stageOf(s.feat!)]}」', '${s.feat!.arts[s.stageOf(s.feat!)]}') : '${d.label}', style: bold(15, Colors.white).copyWith(height: 1.25))),
                FittedBox(fit: BoxFit.scaleDown, child: Text(d.points.isEmpty ? _toil(d) : pointLine(_points(d)), style: const TextStyle(fontSize: 12, height: 1.3, color: Color(0xffc9d6e4)))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, VoidCallback? onTap, {bool on = false, Key? key}) => Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? Colors.white : const Color(0x24ffffff),
          child: InkWell(
            key: key,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: bold(14, on ? inkColor : onTap == null ? const Color(0x80ffffff) : Colors.white))),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final (raw, combos) = s.forecast(menu);
    final after = s.loadAfter(menu, sides);
    var at = 0;
    const small = TextStyle(fontSize: 14, height: 1.45);
    return poster(
      key: ValueKey('menu${s.now}'),
      back: [landTop('cal_home', .34)],
      top: Row(children: [
        RoundBack(onBack),
        const SizedBox(width: 10),
        Expanded(child: Text(tr('練習を組む', 'Plan your practice'), style: bold(22, Colors.white).copyWith(shadows: inkShadow))),
      ]),
      fixed: NextButton(tr('この組み方に決める', 'Go with this plan'), onDone),
      bottom: [
        for (final (w, week) in weeks.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SizedBox(
              height: week == Week.rest || week == Week.train ? 50 : 34,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(width: 46, child: Center(child: FittedBox(child: Text(tr('${w + 1}週目', 'Wk ${w + 1}'), style: bold(13, Colors.white))))),
                if ((week == Week.rest || week == Week.train) && at + 1 < menu.length) ...[
                  _cell(context, at++),
                  SizedBox(width: 18, child: Combo.of(menu[at - 1], menu[at]) == null ? null : const Icon(Icons.link, size: 18, color: _light)),
                  _cell(context, at++),
                ] else
                  Expanded(
                    child: Container(
                      color: week == Week.event ? Colors.white : const Color(0xff9fdcff),
                      alignment: Alignment.center,
                      child: Text('${week.label}', style: bold(14)),
                    ),
                  ),
              ]),
            ),
          ),
        const SizedBox(height: 4),
        Text(tr('もらえるポイント　${pointLine(raw)}', 'You will earn  ${pointLine(raw)}'), style: bold(15, Colors.white)),
        for (final c in combos.toSet()) Text(tr('噛み合う：${c.label}（${c.boosts.map((b) => b.label).join('と')}が5割多く、疲れも軽い）', '${c.label}: 50% more ${c.boosts.map((b) => b.label).join(' and ')}, less tiring'), style: small.copyWith(color: _light)),
        Text(tr('体は、いま「${s.load.label}」→ 大会の前「${after.label}」', 'Body: ${s.load.label} now, ${after.label} before the event'), style: small.copyWith(color: after.index >= Load.heavy.index ? _warn : null)),
        if (tooHard(menu)) Text(tr('きつい練習が3つ続く。体を痛めやすい', 'Three hard sessions in a row. You may get hurt'), style: small.copyWith(color: _warn)),
        if (Drill.values.any((d) => d != Drill.special && d.points.isNotEmpty && menu.where((x) => x == d).length > 2)) Text(tr('同じ練習は、3つ目から半分しか身につかない', 'The third time you repeat a drill, you get half'), style: small.copyWith(color: _warn)),
        for (final (t, good) in notes) Text(t, style: small.copyWith(color: good ? _light : _warn)),
        const SizedBox(height: 8),
        if (!s.junior && mostSides > 0) ...[
          Text(tr('合間の大会（減らすと、練習の枠が増える）', 'Extra events (fewer means more practice)'), style: small),
          const SizedBox(height: 4),
          Row(spacing: 6, children: [
            for (var n = 0; n <= mostSides; n++) Expanded(child: _chip(n == 0 ? tr('出ない', 'None') : tr('$nつ', '$n'), () => onSides(n), on: n == sides, key: ValueKey('sides$n'))),
          ]),
          const SizedBox(height: 8),
        ],
        Text(tr('とっておいた組み方', 'Saved plans'), style: small),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
          for (var i = 0; i < Season.booksMost; i++)
            Expanded(
              child: i < s.books.length
                  ? Column(children: [
                      _chip(tr('組み方${i + 1}を使う', 'Use plan ${i + 1}'), () => onMenu([for (var k = 0; k < menu.length; k++) s.books[i][k % s.books[i].length]]), key: ValueKey('book$i')),
                      TextButton(onPressed: menu.isEmpty ? null : () => change(() => s.keepBook(i, menu)), child: FittedBox(child: Text(tr('今ので上書き', 'Replace'), style: bold(12, Colors.white)))),
                    ])
                  : _chip(tr('＋ 保存', '+ Save'), i > s.books.length || menu.isEmpty ? null : () => change(() => s.keepBook(i, menu)), key: ValueKey('book$i')),
            ),
        ]),
        SideButton(tr('コーチの案に戻す', 'Back to the coach\'s plan'), () => onMenu(null), color: Colors.white),
      ],
    );
  }
}

/// ポイントを振って能力を上げる画面と、必殺技の画面。
class RaiseView extends StatefulWidget {
  const RaiseView(this.s, {super.key, required this.change, required this.onBack});
  final Season s;
  final void Function(VoidCallback) change;
  final VoidCallback onBack;

  @override
  State<RaiseView> createState() => _RaiseViewState();
}

class _RaiseViewState extends State<RaiseView> {
  Season get s => widget.s;
  bool _arts = false;
  Facet? _pick;

  /// コーチに任せて上がったもの。
  String? _done;

  static const _note = TextStyle(fontSize: 14, color: subColor, height: 1.45);

  Widget _tab(String name, bool arts) => Expanded(
        child: Semantics(
          button: true,
          selected: arts == _arts,
          child: Material(
            color: arts == _arts ? Colors.white : const Color(0x24ffffff),
            child: InkWell(
              onTap: () => setState(() => _arts = arts),
              child: SizedBox(height: 44, child: Center(child: Text(name, style: bold(15, arts == _arts ? inkColor : Colors.white)))),
            ),
          ),
        ),
      );

  Widget _head() => ColoredBox(
        color: deepColor,
        child: SafeArea(
          bottom: false,
          child: narrow(Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    RoundBack(widget.onBack),
                    const SizedBox(height: 6),
                    Text(tr('たまっているポイント', 'Your points'), style: bold(14, Colors.white)),
                    Wrap(spacing: 12, children: [
                      for (final p in Pts.values)
                        Text.rich(TextSpan(text: '${p.label} ', children: [TextSpan(text: '${s.stock[p.index]}', style: digits(24, Colors.white))]), style: const TextStyle(fontSize: 14, color: _light, height: 1.3)),
                    ]),
                  ]),
                ),
                Radar(s.abilities, [?_pick?.of], 7, size: 130),
              ]),
              const SizedBox(height: 8),
              Row(children: [_tab(tr('能力', 'Abilities'), false), _tab(tr('必殺技', 'Specials'), true)]),
            ]),
          )),
        ),
      );

  Widget _facet(Facet f) {
    final on = _pick == f, can = s.canRaise(f), full = s.capped(f);
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? Colors.white : Colors.transparent,
        shape: on ? const Border(left: BorderSide(color: sunColor, width: 6)) : const Border(bottom: BorderSide(color: lineColor)),
        child: InkWell(
          key: ValueKey('facet_${f.name}'),
          onTap: () => setState(() => _pick = f),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(children: [
                Expanded(child: Text('${f.label}', style: bold(15))),
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(full ? tr('上限', 'Max') : costLine(s.costToRaise(f)), style: TextStyle(fontSize: 13, color: can ? blueColor : subColor, fontWeight: can ? FontWeight.w900 : FontWeight.w400)))),
                SizedBox(width: 44, child: Text('${s.facet(f)}', textAlign: TextAlign.end, style: digits(24))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _abilities() => [
        if (_done case final t?) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: bold(15, blueColor))),
        for (final a in Ability.values) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Text('${a.label} ${s.abilities[a.index]}　${s.talentKnown(a) ? '${s.talents[a.index].label}' : tr('伸び ？', 'Growth ?')}', style: bold(17)),
          ),
          for (final f in Facet.inside(a)) _facet(f),
        ],
      ];

  Widget _shot(Shot x) {
    final has = s.signatures.contains(x), stage = s.stageOf(x), name = x.arts[stage], read = s.noaRead == x, feat = s.feat == x, on = s.carried.contains(x);
    final needs = [for (final (f, n) in x.needs) '${f.label} ${s.facet(f)}/$n'].join(tr('・', ' · ')), hits = s.mastery[x] ?? 0;
    final small = TextButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: const Color(0xffdcebf6), shape: const RoundedRectangleBorder());
    Widget act(String label, VoidCallback? f, {Key? key}) => TextButton(key: key, style: small, onPressed: f, child: Text(label, textAlign: TextAlign.center, style: bold(14, f == null ? subColor : inkColor)));
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$name', style: bold(20, has ? inkColor : subColor)),
        Text('${x.label}　${has ? [tr('1段目', 'Stage 1'), tr('2段目', 'Stage 2'), tr('極めた', 'Mastered')][stage] : tr('まだ覚えていない', 'Not learned yet')}', style: _note),
        Text(has ? tr('高いほど決まりやすい：$needs', 'Sharper with: $needs') : tr('覚える条件：$needs', 'To learn: $needs'), style: _note),
        if (read) Text(tr('ノアに見切られている', 'Noa can read this one'), style: bold(14, redColor)),
        if (has && stage < 2)
          Text(
              s.primed.contains(x)
                  ? hits + 1 >= Shot.steps[stage]
                      ? tr('仕込み済み。次に決めれば、進化する', 'Ready. Land it once more and it evolves')
                      : tr('仕込み済み。あと${Shot.steps[stage] - hits}回決めると、進化する', 'Prepared. Land it ${Shot.steps[stage] - hits} more times to evolve')
                  : tr('進化には、${Shot.steps[stage]}回決めること（今$hits回）とポイントが要る', 'To evolve: land it ${Shot.steps[stage]} times ($hits so far) and spend points'),
              style: _note),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 6, children: [
          if (has && !s.junior)
            act(on ? tr('試合に持っていく：はい', 'In matches: yes') : tr('試合に持っていく：いいえ', 'In matches: no'), (on ? s.carried.length < 2 : s.carried.length >= Season.carryMost) ? null : () => widget.change(() => s.carry(x, !on))),
          if (has && stage < 2 && !s.primed.contains(x))
            act(tr('次の技を仕込む（${costLine(s.evolveCost(x))}）', 'Prepare the next stage (${costLine(s.evolveCost(x))})'), s.canPrime(x) ? () => widget.change(() => s.prime(x)) : null, key: ValueKey('prime_${x.name}')),
          if (feat)
            act(tr('特訓中（${s.featDone}/${s.featNeed(x)}枠）・やめる', 'Training (${s.featDone}/${s.featNeed(x)}) · stop'), () => widget.change(() => s.aimFeat(null)))
          else if (!s.junior && (!has || read))
            act(
                s.canFeat(x)
                    ? read
                        ? tr('特訓2枠で磨き直す', 'Rework it (2 sessions)')
                        : tr('特訓する（練習に4枠）', 'Train it (4 sessions)')
                    : tr('条件の能力がそろうと、特訓できる', 'Raise the abilities above to train it'),
                s.canFeat(x) ? () => widget.change(() => s.aimFeat(x)) : null,
                key: ValueKey('feat_${x.name}')),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = _pick;
    return page(
      key: ValueKey('raise$_arts'),
      top: _head(),
      children: _arts
          ? [
              Text(s.junior ? tr('必殺技の特訓は、18歳から。', 'You can train specials from age 18.') : tr('試合に持っていけるのは3つまで。特訓を選ぶと、練習の枠に置けるようになる。', 'Take up to three into a match. Pick one to train and it appears among your practice sessions.'), style: _note),
              const SizedBox(height: 12),
              for (final x in [...s.signatures, ...s.wishes]) _shot(x),
            ]
          : _abilities(),
      bottom: _arts
          ? const []
          : [
              if (f != null) ...[
                Text(s.capped(f) ? '${f.label} ${s.facet(f)}' : '${f.label} ${s.facet(f)} → ${s.facet(f) + 1}', style: bold(17)),
                Text(
                    s.capped(f)
                        ? tr('才能の上限に届いている', 'You have reached the limit of your talent')
                        : s.lopsided(f)
                            ? tr('同じ「${f.of.label}」のほかの2つを、先に上げよう', 'Raise the other two under ${f.of.label} first')
                            : tr('効く場面：${f.when}', '${f.when}'),
                    style: _note),
                const SizedBox(height: 6),
                NextButton(
                    s.canRaise(f) || s.capped(f) || s.lopsided(f) ? tr('1つ上げる', 'Raise by 1') : tr('ポイントが足りない', 'Not enough points'),
                    s.canRaise(f)
                        ? () => widget.change(() {
                              s.raise(f);
                              _done = null;
                            })
                        : null),
              ],
              SideButton(
                  tr('コーチに任せて、全部振る', 'Let your coach spend them all'),
                  () => widget.change(() {
                        final up = s.autoSpend();
                        _pick = null;
                        _done = up.isEmpty ? tr('今は、振れるものが無い', 'Nothing to raise right now') : tr('上がった：${[for (final e in up.entries) '${e.key.label}+${e.value}'].join('・')}', 'Raised: ${[for (final e in up.entries) '${e.key.label} +${e.value}'].join(', ')}');
                      })),
            ],
    );
  }
}
