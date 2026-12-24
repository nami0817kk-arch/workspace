import 'package:flutter/material.dart' hide Hero;

import 'family.dart';
import 'game/career.dart';
import 'game/data.dart';
import 'room.dart';
import 'text.dart';
import 'theme.dart';

/// 帯の右はし。選手・人・記録を見る。
class SelfButton extends StatelessWidget {
  const SelfButton(this.career, {super.key});
  final Career career;

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12)),
        onPressed: () => showSelf(context, career),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Portrait(career.hero.art('hero'), size: 30), const SizedBox(width: 6), Text(myself, style: bold(13, Colors.white))]),
      );
}

/// 選手・人・記録の3つ。
void showSelf(BuildContext context, Career c) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheet) => FractionallySizedBox(
        heightFactor: .96,
        child: DefaultTabController(
          length: selfTabs.length,
          child: Column(children: [
            TabBar(
              labelStyle: title(17),
              labelColor: turf,
              unselectedLabelColor: sub,
              indicatorColor: turf,
              tabs: [for (final t in selfTabs) Tab(text: t)],
            ),
            Expanded(
              child: TabBarView(children: [
                _Player(c),
                _page(_people(c)),
                _page([
                  TraitLine(yen(c.money), c.seasonal ? '' : c.hero.home.label, head: moneyHeading),
                  ...recordRows(c),
                  ...deedRows(c),
                  ...wayRows(c),
                  heading(familyTreeHeading),
                  FamilyTree([...?c.hero.legacy?.tree, _now(c)], here: true),
                ]),
              ]),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                child: FilledButton(onPressed: () => Navigator.of(sheet).pop(), child: const Text(closeLabel)),
              ),
            ),
          ]),
        ),
      ),
    );

Widget _page(List<Widget> children) => ListView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 12), children: children);
Widget heading(String text) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 6), child: Text(text, style: title(18)));

/// いま歩いている人の、家系図の1行。
List<Object> _now(Career c) => [c.hero.family, c.hero.given, c.hero.female ? 1 : 0, c.hero.legacy == null ? 0 : c.hero.elder == 2 ? 2 : 1, -1, c.hero.kind, -1];

/// 打てる球が、どのクラブのものか。
const _shots = {Trait.fullSwing: Club.driver, Trait.lowShot: Club.iron, Trait.highStop: Club.wedge, Trait.bumpRun: Club.wedge, Trait.linePutt: Club.putter};

class _Player extends StatefulWidget {
  const _Player(this.career);
  final Career career;

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  Club? _open;

  @override
  Widget build(BuildContext context) {
    final c = widget.career, h = c.hero;
    return _page([
      Row(children: [
        Image.asset(artPath(h.female ? 'back_f' : 'back_m'), height: 200, excludeFromSemantics: true),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(h.kindName, style: title(16, turf)),
            Text(h.fullName, style: bold(23)),
            Text([ageLabel(c.age), heightLabel(h.height(c.age)), h.build.label].join('　'), style: bold(14)),
            const SizedBox(height: 6),
            for (final (k, v, note) in [(shapeHeading, h.shape.label, h.shape.note), (natureHeading, h.nature.label, h.nature.note)]) ...[
              Text.rich(TextSpan(children: [TextSpan(text: '$k　', style: bold(13, turf)), TextSpan(text: v, style: bold(15))])),
              Text(note, style: small.copyWith(fontSize: 12)),
            ],
          ]),
        ),
      ]),
      heading(traitsHeading),
      if (h.traits.isEmpty) const Text(noTraits, style: small),
      for (final t in h.traits) TraitLine(h.say(t.label), h.say(t.note)),
      heading(clubsHeading),
      const Text(clubsNote, style: small),
      const SizedBox(height: 6),
      for (final x in Club.values) Padding(padding: const EdgeInsets.only(bottom: 8), child: _club(x)),
    ]);
  }

  Widget _club(Club x) {
    final c = widget.career, h = c.hero, open = x == _open, grade = gradeOf(h.club(x), c.stage);
    return Panel(
      selected: open,
      onTap: () => setState(() => _open = open ? null : x),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          SizedBox(width: 44, child: Image.asset(artPath('club_${x.name}'), height: 38, excludeFromSemantics: true)),
          const SizedBox(width: 10),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(x.label, style: title(18)))),
          Text(gradeNames[grade], style: small),
          const SizedBox(width: 8),
          GradeMark(grade, size: 24),
          Icon(open ? Icons.expand_less : Icons.expand_more, color: sub),
        ]),
        if (open) ...[
          Text(x.note, style: small),
          const SizedBox(height: 4),
          for (final a in x.abilities)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(width: 146, child: Text(a.label, style: const TextStyle(fontSize: 14, height: 1.3))),
                Expanded(child: Meter(h[a])),
                const SizedBox(width: 8),
                GradeMark(gradeOf(h[a], c.stage), size: 16),
              ]),
            ),
          for (final t in _shots.keys.where((t) => _shots[t] == x))
            if (h.known.contains(t))
              TraitLine(t.label, t.note)
            else if (c.training[t] case final n?)
              TraitLine(t.label, trainProgress(n, Career.trainMonths)),
        ],
      ]),
    );
  }
}

/// 顔と、今の仲。
List<Widget> _people(Career c) {
  final h = c.hero, ties = h.known.where((t) => t.source == TraitSource.people);
  String tie(Spend s) => tieLevels[switch (c.bond[s]!) { < 2 => 0, < 5 => 1, < 8 => 2, _ => 3 }];
  Widget row(String art, String name, String text, [String end = '']) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Portrait(art),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.say(name), style: bold(16)), Text(h.say(text), style: small)])),
          if (end.isNotEmpty) Text(end, style: bold(13.5, clay)),
        ]),
      );
  return [
    row(h.art('father'), fatherName, c.fatherGone ? tieGone : tie(Spend.father)),
    row(h.art('coach'), coachName, tie(Spend.coach)),
    if (c.caddie case final x?) row(h.art(x.art), x.name, tie(Spend.caddie)),
    if (c.partner >= 0) row(partnerArts[c.partner], partnerNames[c.partner], c.married ? tieMarried : tie(Spend.partner)),
    if (c.childAge >= 0) row(c.childYear.isEven ? 'girl' : 'boy', childLabel, childAgeText(c.childAge)),
    for (var i = 0; i < rivalNames.length; i++)
      if (i == 0 || c.friendship[i] != 0 || c.duels[i][0] + c.duels[i][1] > 0)
        row(c.face(rivalArts[i]), rivalNames[i], rivalTies[c.friendship[i] >= 2 ? 0 : c.friendship[i] <= -2 ? 2 : 1], c.duels[i][0] + c.duels[i][1] == 0 ? '' : duelStat(c.duels[i][0], c.duels[i][1])),
    if (ties.isNotEmpty) heading(knownHeadings[2]),
    for (final t in ties) TraitLine(h.say(t.label), h.say(t.note)),
  ];
}

/// 数字と、大きな大会の一覧。
List<Widget> recordRows(Career c) {
  final h = c.hero, passed = c.records.where((r) => r.event == finalTest && r.passed).firstOrNull;
  final big = [
    // 長く挑んでも並びすぎないように、大きな大会と優勝だけ
    for (final r in c.records)
      if (r.rank == 1 || r.event.pass > 0 || r.event.kind == EventKind.big || r.event.tier == EventTier.major) r,
  ];
  return [
    heading(statsHeading),
    for (final (k, v) in [
      if (c.over || passed != null) (statTest, passed == null ? neverPassed : passedAt(passed.age)),
      (h.say(statDuel), duelStat(c.duels[0][0], c.duels[0][1])),
      if (c.records.where((r) => r.event == amateurCup).map((r) => r.rank).fold<int?>(null, (a, b) => a == null || b < a ? b : a) case final n?) (statAmateur, place(n)),
      if (c.pupil.isNotEmpty) (statPupil, times(c.pupil[4])),
      if (c.pro) ...[
        (statYears, years(c.history.where((x) => x[1] != 2).length)),
        (statWins, times(c.wins)),
        if (c.majors > 0) (statMajors, times(c.majors)) else if (c.bestMajor case final n?) (statBest, place(n)),
        (statPrize, yen(c.earned)),
      ],
    ])
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [Expanded(child: Text(k, style: const TextStyle(fontSize: 14, height: 1.4))), Text(v, style: title(18, clay))]),
      ),
    if (big.isNotEmpty) heading(yearRecords),
    for (final r in big)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(recordLine(r.age, r.event.name), style: const TextStyle(fontSize: 14, height: 1.4))),
          const SizedBox(width: 8),
          Text(r.event.pass > 0 ? (r.passed ? passHeadline : failHeadline) : place(r.rank), style: bold(14, r.rank == 1 || r.passed ? clay : ink)),
        ]),
      ),
    if (c.bestShot.isNotEmpty) ...[heading(yearShot), Text(h.say(c.bestShot))],
  ];
}

/// 名場面と、まわりに知られた戦いぶり。
List<Widget> deedRows(Career c) {
  final h = c.hero, deeds = h.known.where((t) => t.source == TraitSource.deeds || t.isCore);
  return [
    if (c.highs.isNotEmpty) heading(highsHeading),
    for (final x in c.highs) _aged(15 + x[0] ~/ 12, Text(h.say(highTexts[x[1]].$1), style: bold(14))),
    if (deeds.isNotEmpty) heading(knownHeadings[0]),
    for (final t in deeds) TraitLine(h.say(t.label), t.isCore ? '' : h.say(t.note)),
  ];
}

/// 選んだ道。
List<Widget> wayRows(Career c) => [
      if (c.ways.isNotEmpty) heading(waysHeading),
      for (final w in c.ways)
        _aged(15 + w[2], Text(Way.values[w[1]].label, style: bold(14)), w[3] == 0 || w[3] == 1 ? Tag(wayMarks[w[3]], w[3] == 1 ? turf : navy) : null),
    ];

Widget _aged(int age, Widget child, [Widget? end]) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [SizedBox(width: 50, child: Text(ageLabel(age), style: bold(13, clay))), Expanded(child: child), ?end]),
    );

class TraitLine extends StatelessWidget {
  const TraitLine(this.name, this.note, {super.key, this.head});
  final String name, note;
  final String? head;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: head == null ? 30 : 48,
            child: head == null
                ? const Align(alignment: Alignment.topLeft, child: Icon(Icons.auto_awesome, size: 20, color: gold))
                : Text(head!, style: bold(14, turf)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: bold(15)), if (note.isNotEmpty) Text(note, style: small)]),
          ),
        ]),
      );
}
