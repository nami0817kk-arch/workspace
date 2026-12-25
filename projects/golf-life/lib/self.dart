import 'package:flutter/material.dart' hide Hero;

import 'family.dart';
import 'game/career.dart';
import 'game/data.dart';
import 'room.dart';
import 'season_view.dart';
import 'text.dart';
import 'theme.dart';

const _tabIcons = [Icons.sports_golf, Icons.people_alt_outlined, Icons.menu_book_outlined];

/// 部屋のいちばん下に、いつも置く。選手・人・記録を1回で開く。
class SelfBar extends StatelessWidget {
  const SelfBar(this.career, {super.key});
  final Career career;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(color: card, border: Border(top: BorderSide(color: line))),
        child: SafeArea(
          top: false,
          child: Row(children: [
            for (final (i, t) in selfTabs.indexed)
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 52), padding: EdgeInsets.zero, shape: const RoundedRectangleBorder()),
                  onPressed: () => showSelf(context, career, i),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(_tabIcons[i], size: 22, color: turf), Text(t, style: bold(12, turf))]),
                ),
              ),
          ]),
        ),
      );
}

/// 選手・人・記録の3つ。切り替えと閉じるは、親指の届く下に置く。
void showSelf(BuildContext context, Career c, [int tab = 0]) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheet) => FractionallySizedBox(
        heightFactor: .96,
        child: DefaultTabController(
          length: selfTabs.length,
          initialIndex: tab,
          child: Column(children: [
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(children: [
                _page(_player(c)),
                _page(_people(c)),
                _page([
                  if (c.seasonal && c.road != Road.teacher) SeasonBook(c),
                  TraitLine(yen(c.money), c.seasonal ? '' : c.hero.home.label, head: moneyHeading),
                  ...recordRows(c),
                  ...deedRows(c),
                  ...wayRows(c),
                  heading(familyTreeHeading),
                  FamilyTree([...?c.hero.legacy?.tree, _now(c)], here: true),
                ]),
              ]),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(color: card, border: Border(top: BorderSide(color: line))),
              child: SafeArea(
                top: false,
                child: Row(children: [
                  Expanded(
                    child: TabBar(
                      dividerHeight: 0,
                      labelPadding: EdgeInsets.zero,
                      labelStyle: bold(12),
                      labelColor: turf,
                      unselectedLabelColor: sub,
                      indicatorColor: turf,
                      tabs: [for (final (i, t) in selfTabs.indexed) Tab(height: 52, icon: Icon(_tabIcons[i], size: 22), iconMargin: EdgeInsets.zero, text: t)],
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(92, 52)),
                    onPressed: () => Navigator.of(sheet).pop(),
                    child: Text(closeLabel, style: title(16, clay)),
                  ),
                ]),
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

/// 体と芯と、5つの力。細かい力まで、開かずに見える。
List<Widget> _player(Career c) {
  final h = c.hero;
  return [
    Row(children: [
      Image.asset(artPath(h.female ? 'back_f' : 'back_m'), height: 150, excludeFromSemantics: true),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(h.kindName, style: title(15, turf)),
          Text(h.fullName, style: bold(21)),
          Text([ageLabel(c.age), heightLabel(h.height(c.age)), h.build.label].join('　'), style: bold(13.5)),
          const SizedBox(height: 4),
          for (final (k, v, note) in [(shapeHeading, h.shape.label, h.shape.note), (natureHeading, h.nature.label, h.nature.note)]) ...[
            Text.rich(TextSpan(children: [TextSpan(text: '$k　', style: bold(12.5, turf)), TextSpan(text: v, style: bold(14))])),
            Text(note, style: small.copyWith(fontSize: 12, height: 1.3)),
          ],
        ]),
      ),
    ]),
    const SizedBox(height: 8),
    for (final x in Club.values) Padding(padding: const EdgeInsets.only(bottom: 6), child: _club(c, x)),
    Text(clubsNote, style: small.copyWith(fontSize: 12)),
    heading(traitsHeading),
    if (h.traits.isEmpty) const Text(noTraits, style: small),
    for (final t in h.traits) TraitLine(h.say(t.label), h.say(t.note)),
  ];
}

Widget _club(Career c, Club x) {
  final h = c.hero;
  return Panel(
    padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
    child: Row(children: [
      SizedBox(
        width: 76,
        child: Column(children: [
          Image.asset(artPath('club_${x.name}'), height: 30, excludeFromSemantics: true),
          FittedBox(child: Text(x.label, style: bold(13))),
          PowerMark(h.club(x)),
        ]),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(children: [
          for (final a in x.abilities)
            Row(children: [
              SizedBox(width: 112, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(a.label, style: const TextStyle(fontSize: 13, height: 1.5)))),
              const SizedBox(width: 6),
              // 幅の狭い端末では、棒がつぶれて点になる
              Expanded(child: LayoutBuilder(builder: (_, room) => room.maxWidth < 40 ? const SizedBox() : Meter(h[a]))),
              const SizedBox(width: 8),
              SizedBox(width: 42, child: Align(alignment: Alignment.centerRight, child: PowerMark(h[a], size: 14))),
            ]),
          for (final t in _shots.keys.where((t) => _shots[t] == x))
            if (h.known.contains(t)) TraitLine(t.label, t.note) else if (c.training[t] case final n?) TraitLine(t.label, trainProgress(n, Career.trainMonths)),
        ]),
      ),
    ]),
  );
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
