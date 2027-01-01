import 'package:flutter/material.dart';

import 'game/ball.dart';
import 'game/data.dart';
import 'game/draw.dart';
import 'game/season.dart';
import 'game/tactic.dart';
import 'l10n.dart';
import 'tally_view.dart';
import 'ui.dart';

String get _dot => tr('・', ' · ');
String _no(int rank) => tr('$rank位', 'No. $rank');

/// 上がれば＋、下がれば−。
(String, Color?) _move(int? before, int? rank) => before == null || rank == null || before == rank
    ? ('', null)
    : before > rank
        ? ('+${before - rank}', blueColor)
        : ('−${rank - before}', redColor);

Say _phase(int age) => age < 22
    ? const Say('まだ伸びる年ごろ', 'Still growing')
    : age < 25
        ? const Say('毎年強くなる時期', 'Stronger every year')
        : age <= 29
            ? const Say('いちばん強い時期', 'In the prime years')
            : age <= 32
                ? const Say('少しずつ衰える時期', 'Slowly past the peak')
                : const Say('引退が近い時期', 'Close to retirement');

/// 世界の選手名鑑。
class WorldView extends StatefulWidget {
  const WorldView(this.s, {super.key, required this.onBack});
  final Season s;
  final VoidCallback onBack;

  @override
  State<WorldView> createState() => _WorldViewState();
}

class _WorldViewState extends State<WorldView> {
  bool _met = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.s, all = s.standings, met = [for (final e in all) if (e.pro != null && s.met.containsKey(e.pro!.id)) e], list = _met ? met : all;
    return board(
      key: ValueKey('world$_met'),
      title: tr('世界の選手', 'World players'),
      onBack: widget.onBack,
      stick: Row(spacing: 6, children: [
        Expanded(child: Flat(s.junior ? tr('同い年の選手', 'Players your age') : tr('世界の順位', 'World ranking'), () => setState(() => _met = false), on: !_met, key: const ValueKey('world_all'))),
        Expanded(child: Flat(tr('戦った相手（${met.length}）', 'Faced (${met.length})'), () => setState(() => _met = true), on: _met, key: const ValueKey('world_met'))),
      ]),
      bottom: [NextButton(tr('本拠地へ戻る', 'Back home'), widget.onBack)],
      children: [
        Head(tr('押すと、くわしく', 'Tap for details'), tr('去年との差・対戦', 'change from last year, record')),
        if (list.isEmpty) Item(tr('まだ、だれとも戦っていない', 'You have not faced anyone yet')),
        for (final e in list)
          if (e.pro case final p?)
            Item([if (e.rank != null) '${e.rank}', '${p.name}'].join(tr('　', '  ')),
                key: ValueKey('pro${p.id}'),
                strong: Face.of(p.id) != null || p.id == Roster.starId,
                note: [tr('${p.age}歳', '${p.age}'), '${p.style.label}', '${_as(p).usual.label}'].join(_dot),
                onTap: () => openPro(context, s, p),
                tail: [
                  if (_move(e.before, e.rank) case (final t, final c)) Cell(t, 34, color: c),
                  Cell(switch (s.met[p.id]) { (final w, final l) => tr('$w勝$l敗', '$w-$l'), _ => '-' }, 56),
                  const Icon(Icons.chevron_right, size: 18, color: subColor),
                ])
          else
            Item([if (e.rank != null) '${e.rank}', '${s.hero.name}'].join(tr('　', '  ')), strong: true, now: true, note: [tr('${s.age}歳', '${s.age}'), '${s.style.label}'].join(_dot), tail: [
              if (_move(e.before, e.rank) case (final t, final c)) Cell(t, 34, color: c),
              Cell(tr('通算${s.wins}勝${s.losses}敗', '${s.wins}-${s.losses}'), 92),
              const SizedBox(width: 18),
            ]),
      ],
    );
  }
}

Opponent _as(Pro p, [Surface on = Surface.hard]) => p.on(on, const Say('', ''), 0);

/// 1人のページ。[more] は、その人だけの話（ノア）。
Future<void> openPro(BuildContext context, Season s, Pro p, {List<Widget> more = const []}) => sheet(context, '${p.name}', (context) {
      final o = _as(p), rank = s.standings.where((e) => e.pro?.id == p.id).firstOrNull, met = s.met[p.id], known = s.known[p.id] ?? const <Habit>{}, note = s.notes[p.id], art = s.artOf(o);
      Scheme on(Facet f) => Scheme.values[Facet.tested.indexOf(f) ~/ 2];
      final hidden = tr('戦うと分かる', 'Play them to find out');
      return [
        if (rank?.rank case final r?) Pair(tr('世界の順位', 'World ranking'), [_no(r), if (rank!.before case final b?) tr('去年 ${_no(b)}', 'last year ${_no(b)}')].join(_dot)),
        Pair(tr('年齢', 'Age'), [tr('${p.age}歳', '${p.age}'), '${_phase(p.age)}'].join(_dot)),
        Pair(tr('対戦', 'Head-to-head'), met == null ? tr('まだ無い', 'None yet') : tr('${met.$1}勝${met.$2}敗', '${met.$1}-${met.$2}')),
        ...more,
        Head(tr('戦い方', 'How they play')),
        Pair(tr('型', 'Style'), '${p.style.label}'),
        Pair(tr('ふだんの組み立て', 'Usual game plan'), '${o.usual.label}'),
        Pair(tr('それに勝つ手', 'What beats it'), [for (final x in o.usual.beaters) s.knows(x) ? '${x.label}' : tr('${x.label}（まだ）', '${x.label} (not yet)')].join(_dot), color: blueColor),
        Pair(tr('弱い所', 'Weak spot'), tr('${o.soft.label}（「${on(o.soft).label}」が通る）', '${o.soft.label} (${on(o.soft).label} gets through)')),
        Pair(tr('強い所', 'Strong spot'), tr('${o.strong.label}（「${on(o.strong).label}」は通りにくい）', '${o.strong.label} (${on(o.strong).label} is harder)')),
        Pair(tr('弱い側', 'Weak side'), note != null || known.contains(Habit.shallowBack) ? '${o.weak.label}' : hidden),
        if (!s.junior) Pair(tr('得意・苦手な場面', 'Good and bad moments'), [for (final k in o.knacks) '${k.label}'].join(_dot)),
        for (final h in p.habits) Pair(tr('癖', 'Habit'), known.contains(h) ? '${h.label}' : hidden),
        if (known.isNotEmpty) for (final h in p.habits) if (known.contains(h)) Item('${cureOf(h)}'),
        if (!s.junior)
          Pair(tr('必殺技', 'Special'), art == null ? tr('持っていない', 'None') : s.seenArts.contains(p.id) ? '${art.$1.arts[art.$2]}' : tr('持っている（まだ見ていない）', 'Has one, not seen yet')),
        if (note case (final x, final n, final w)?) Item(tr('前は「${x.label}」がいちばん効いた（$n本中$w点）', 'Last time ${x.label} worked best ($w of $n)')),
        Pair(tr('通る練習', 'What to work on'), [for (final a in o.opening.uses) '${a.label}'].join(_dot), color: blueColor),
        Head(tr('能力くらべ', 'Abilities compared'), tr('あなた／相手', 'you / them')),
        if (met == null)
          Item(tr('戦うと、数字が分かる', 'Play them to see the numbers'))
        else ...[
          Item(tr('総合', 'Overall'), strong: true, note: o.player.nerve >= .5 ? tr('相手は、能力の平均に場数の${o.player.nerve.round()}を足した力', 'Theirs adds ${o.player.nerve.round()} for big-match experience') : null, tail: [
            Cell('${s.hero.overall.round()}', 34, strong: s.hero.overall >= o.player.overall),
            Cell('${o.player.overall.round()}', 34, strong: o.player.overall > s.hero.overall),
          ]),
          if (!s.junior)
            Item(tr('スキルと必殺技', 'Skills and specials'), strong: true, note: tr('総合に足される分。磨くほど増える', 'Added to overall. Grows as you train them'), tail: [
              Cell('+${s.polish.round()}', 34, strong: s.polish >= o.polish),
              Cell('+${o.polish.round()}', 34, strong: o.polish > s.polish),
            ]),
          for (final a in Ability.values)
            if ((s.abilities[a.index], o.player[a]) case (final mine, final theirs))
              Item('${a.label}', tail: [
                Cell('$mine', 34, strong: mine >= theirs, color: mine > theirs ? blueColor : null),
                Cell('$theirs', 34, strong: theirs > mine, color: theirs > mine ? redColor : null),
              ]),
          Head(tr('球の速さと回転', 'Ball speed and spin'), tr('あなた／相手', 'you / them')),
          ...ballRows(Arm(s.hero, tall: s.me.tall), foe: Arm.of(o)),
        ],
      ];
    });

/// 大会の勝ち上がり表。
Future<void> openDraw(BuildContext context, Season s) {
  final d = Draw.of(s);
  if (d == null) return Future.value();
  final ranks = {for (final e in s.standings) if (e.pro != null) e.pro!.id: e.rank};
  String name(Pro? p) => '${p?.name ?? s.hero.name}';
  String tag(Pro? p) => p == null ? (s.junior ? '${s.style.label}' : [_no(s.rank), '${s.style.label}'].join(_dot)) : ranks[p.id] == null ? '${_as(p).usual.label}' : [_no(ranks[p.id]!), '${_as(p).usual.label}'].join(_dot);
  void open(Pro? p) => p == null ? null : openPro(context, s, p);
  return sheet(context, '${s.run!.event.title}', (context) {
    if (d.seats.isEmpty) {
      return [
        Head(tr('あなたの組', 'Your group'), tr('2勝で準決勝へ', 'two wins reach the semifinal')),
        for (final (p, w, l) in d.group) Item(name(p), strong: p == null, now: p == null, note: tag(p), onTap: p == null ? null : () => open(p), tail: [Cell(tr('$w勝$l敗', '$w-$l'), 60, strong: true)]),
        Head(tr('もう1つの組', 'The other group')),
        for (final p in d.others) Item(name(p), note: tag(p), onTap: () => open(p)),
      ];
    }
    final n = d.rounds, waiting = d.stage < d.first;
    return [
      Head(tr('8強から先', 'From the last eight'), waiting ? tr('いまの勝ち残りからの見込み', 'as things stand') : d.winner != null ? tr('優勝 ${name(d.seats[d.winner!].who)}', 'Champion: ${name(d.seats[d.winner!].who)}') : ''),
      const SizedBox(height: 6),
      _Bracket(d, name, tag, open),
      if (waiting) ...[
        Head(tr('8強までの、あなたの相手', 'Your road to the last eight')),
        for (var i = d.stage; i < d.first; i++)
          Pair(
              tr('${i + 1}回戦', 'Round ${i + 1}'),
              i == d.stage && s.run!.round >= s.run!.qualifiers
                  ? name(d.climb[i].$1)
                  : ([d.climb[i].$1, d.climb[i].$2]..sort((a, b) => b.level.compareTo(a.level))).map(name).join(tr(' か ', ' or '))),
      ],
      if (d.upsets.isNotEmpty) Head(tr('波乱', 'Upsets')),
      for (final (p, r, by) in d.upsets) Item(tr('${name(p)}が${r + 1}回戦で敗れた', '${name(p)} went out in round ${r + 1}'), note: by == null ? null : tr('この山は${name(by)}が勝ち上がった', '${name(by)} came through instead')),
      if (d.stage < n) Item(tr('名前を押すと、その人のことが分かる', 'Tap a name to read about them')),
    ];
  });
}

/// 8人・4人・2人・優勝の列。
class _Bracket extends StatelessWidget {
  const _Bracket(this.d, this.name, this.tag, this.open);
  final Draw d;
  final String Function(Pro?) name, tag;
  final void Function(Pro?) open;
  static const _row = 38.0;

  @override
  Widget build(BuildContext context) {
    /// [known] が false なら、まだ決まっていない。
    Widget cell(double height, {bool known = true, Pro? who, bool lost = false, bool note = false}) {
      final me = known && who == null;
      return SizedBox(
        height: height,
        child: Center(
          child: InkWell(
            onTap: known && who != null ? () => open(who) : null,
            child: Container(
              height: _row - 4,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(color: me ? const Color(0xffe2ebe6) : Colors.white, border: Border.all(color: me ? blueColor : lineColor)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text(known ? name(who) : tr('まだ', 'TBD'), style: thick(12, lost || !known ? subColor : inkColor))),
                if (note && known) FittedBox(fit: BoxFit.scaleDown, child: Text(tag(who), style: const TextStyle(fontSize: 9.5, height: 1.2, color: subColor))),
              ]),
            ),
          ),
        ),
      );
    }

    Widget col(String title, int flex, List<Widget> cells) => Expanded(flex: flex, child: Column(children: [Text(title, style: const TextStyle(fontSize: 11, color: subColor)), ...cells]));
    Pro? at(int i) => d.seats[i].who;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
      col(tr('8強', 'Last 8'), 5, [for (final (i, s) in d.seats.indexed) cell(_row, who: d.shown(s), note: true, lost: d.quarter[i ~/ 2] != null && d.quarter[i ~/ 2] != i)]),
      col(tr('4強', 'Semis'), 4, [for (var i = 0; i < 4; i++) cell(_row * 2, known: d.quarter[i] != null, who: d.quarter[i] == null ? null : at(d.quarter[i]!), lost: d.semi[i ~/ 2] != null && d.semi[i ~/ 2] != d.quarter[i])]),
      col(tr('決勝', 'Final'), 4, [for (var i = 0; i < 2; i++) cell(_row * 4, known: d.semi[i] != null, who: d.semi[i] == null ? null : at(d.semi[i]!), lost: d.winner != null && d.winner != d.semi[i])]),
    ]);
  }
}
