import 'package:flutter/material.dart';

import 'game/life.dart';
import 'match_screen.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';

Widget _frame(BuildContext context, String name, String art, List<Widget> body) => PageFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        StatusBar([name], end: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(backLabel, style: bold(15, Colors.white)))),
        Expanded(
          child: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
            ArtHeader(art, height: 190),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
            ),
          ]),
        ),
      ]),
    );

/// 練習場。5球打って、旗までの残りの合計を競う。力もクラブも、今の人生のまま。
class PracticeScreen extends StatefulWidget {
  const PracticeScreen(this.life, {super.key});

  /// 人生がまだ無ければ null。16歳の力で打つ。
  final Life? life;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  Future<void> _hit(String kind) async {
    final life = widget.life ?? Life(family: familyNames.first, given: givenNames.first.first, female: false);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(life, drill: kind)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => _frame(context, practiceLabel, 'lesson', [
        Text(practiceLabel, style: title(28)),
        const Rule(),
        const Text(practiceText),
        const SizedBox(height: 14),
        for (final (i, MapEntry(key: kind, value: (name, note))) in drillTexts.entries.indexed) ...[
          Panel(
            onTap: () => _hit(kind),
            child: Row(children: [
              Mark(i + 1, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: title(20, navy)),
                  Text(note, style: small),
                  Text(drillBest(Save.records.drills[kind]), style: bold(14, gold)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: turf),
            ]),
          ),
          const SizedBox(height: 10),
        ],
      ]);
}

/// 自己ベストと、カップの棚。
class RecordScreen extends StatelessWidget {
  const RecordScreen({super.key});

  Widget _cup(int year) {
    final gold = Save.records.cups[year], who = gold ?? Save.records.silvers[year];
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        Opacity(opacity: who == null ? .16 : 1, child: Image.asset(artPath(gold == null ? 'cup_silver' : 'cup_gold'), height: 84, excludeFromSemantics: true)),
        const SizedBox(height: 6),
        Text(cupNames[year], style: bold(13.5), textAlign: TextAlign.center),
        Text(who == null ? notYet : cupsBy(who.last, who.length), style: small, textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _row(String name, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [Expanded(child: Text(name)), Text(value, style: bold(18, gold))]),
      );

  @override
  Widget build(BuildContext context) {
    final r = Save.records, life = Save.read();
    // 今は通らない年でも、前に取ったカップと回ったコースは出す
    final cups = {...route, ...r.cups.keys}.toList()..sort((a, b) => years[a].age - years[b].age);
    final courses = {for (final y in route) years[y].holes.first ~/ 3, ...r.courses.keys}.toList()..sort();
    return _frame(context, recordsLabel, 'studio', [
      Text(shelfHeading, style: title(28)),
      const Rule(),
      for (var i = 0; i < cups.length; i += 2) ...[
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _cup(cups[i])),
            Expanded(child: i + 1 < cups.length ? _cup(cups[i + 1]) : const SizedBox()),
          ]),
        ),
        // 棚の板
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xffc79a63), Color(0xff8a5f35)]),
            borderRadius: BorderRadius.all(Radius.circular(3)),
            boxShadow: [BoxShadow(color: Color(0x40402a10), blurRadius: 8, offset: Offset(0, 5))],
          ),
          child: SizedBox(height: 11),
        ),
      ],
      const SizedBox(height: 26),
      if (life != null && life.gen > 1) ...[FamilyLines(life), const SizedBox(height: 18)],
      Row(children: [Expanded(child: Text(titlesHeading, style: title(22))), Text(titlesCount(r.titles.length), style: bold(16, gold))]),
      const Rule(),
      if (r.titles.isEmpty) const Text(notYet) else Wrap(spacing: 8, runSpacing: 8, children: [for (final t in r.titles) Tag(t, navy)]),
      const SizedBox(height: 22),
      Text(bestHeading, style: title(22)),
      const Rule(),
      _row(bestTexts[0], r.drive == 0 ? notYet : yardsLabel(r.drive)),
      _row(bestTexts[1], switch (r.near) { null => notYet, 0 => directIn, final n => yardsLabel(n) }),
      const SizedBox(height: 20),
      Text(courseHeading, style: bold(16)),
      const Rule(),
      for (final c in courses)
        Row(children: [
          Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset(artPath(placeArts[c]), width: 72, height: 46, fit: BoxFit.cover, excludeFromSemantics: true))),
          const SizedBox(width: 12),
          Expanded(child: _row(placeNames[c], switch (r.courses[c]) { null => notYet, final o => overLabel(o) })),
        ]),
    ]);
  }
}
