import 'package:flutter/material.dart' hide Step;

import 'game/life.dart';
import 'grew.dart';
import 'match_screen.dart';
import 'name.dart';
import 'save.dart';
import 'shelf_screen.dart';
import 'text.dart';
import 'theme.dart';

/// 1年ずつ進む画面。場面 → 大会の前 → 結果 → クラブ → 力。
class LifeScreen extends StatefulWidget {
  const LifeScreen(this.life, {super.key});
  final Life life;

  @override
  State<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends State<LifeScreen> {
  Life get life => widget.life;

  void _do(VoidCallback act) {
    setState(act);
    Save.update(life);
  }

  Future<void> _play() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(life)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          StatusBar(
            // 間の場面は大会より前の話なので、歳と月を出さない
            [if (life.step != Step.between && life.step != Step.daily) ...[ageLabel(life.age), monthLabel(cupMonth(life.year, life.female))], schoolLabel(life.age), life.name],
            walked: life.walked,
            end: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(backLabel, style: bold(15, Colors.white))),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              transitionBuilder: (child, t) => FadeTransition(
                opacity: t,
                child: SlideTransition(position: Tween(begin: const Offset(0, .025), end: Offset.zero).animate(CurvedAnimation(parent: t, curve: Curves.easeOut)), child: child),
              ),
              child: KeyedSubtree(
                key: ValueKey((life.year, life.step, life.asked, life.told)),
                child: switch (life.step) {
                  Step.between => _between(),
                  Step.daily => _daily(),
                  Step.scene => _scene(),
                  Step.home => _home(),
                  Step.result => _result(),
                  Step.gift => _gift(),
                  Step.grow => _grow(),
                  Step.end => _end(),
                },
              ),
            ),
          ),
        ]),
      );

  /// 上に絵と文、下に押すもの。空いた分は絵が広がる。文が入りきらない端末では、上だけが動く。
  Widget _page(String art, List<Widget> body, List<Widget> actions, {double height = .32}) => LayoutBuilder(
        builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: CustomScrollView(slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: Stack(children: [
                      SizedBox(height: (box.maxHeight * height).clamp(80, 380)), // 絵の高さは、少なくともこれだけ
                      Positioned.fill(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(constraints: BoxConstraints(maxHeight: box.maxWidth * 1.4), child: ArtHeader(artOf(art, life.female))),
                        ),
                      ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
                  ),
                ]),
              ),
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: actions),
            ),
          ),
        ]),
      );

  Widget _between() {
    final (head, art, text) = betweenOf(life)!;
    return _page(art, [
      Text(head, style: title(28)),
      const Rule(),
      Text(text),
    ], [
      FilledButton(onPressed: () => _do(life.leaveBetween), child: const Text(continueLabel)),
    ]);
  }

  /// 日々の出来事。どの力に効いたかは、選んだあとに見せる。
  Widget _daily() {
    final d = life.daily, told = life.told;
    final head = [
      Text('$dailyHeading　${dailyCount(life.asked + 1, life.asks.length)}', style: bold(14, turf)),
      Text(d.title, style: title(28)),
      const Rule(),
    ];
    final art = dailies[life.asks[life.asked]].$2;
    if (told == null) {
      return _page(art, [...head, Text(dailyText(life))], [
        for (final (i, c) in d.choices.indexed)
          Panel(
            onTap: () => _do(() => life.answer(i)),
            child: Row(children: [
              Expanded(child: Text(say(c.say, life), style: bold(16, navy))),
              const Icon(Icons.chevron_right, color: turf),
            ]),
          ),
      ]);
    }
    final c = d.choices[told];
    return _page(art, [
      ...head,
      Text(say(c.after, life)),
      const SizedBox(height: 14),
      Text(easeUp(powerTexts[c.power.index].$1), style: bold(17, gold)),
      const SizedBox(height: 8),
      _eases(),
    ], [
      FilledButton(onPressed: () => _do(life.leaveDaily), child: const Text(continueLabel)),
    ]);
  }

  /// 3つの力の伸びやすさと、いまの選手の型。
  Widget _eases() => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$easeHeading　${_style()}', style: small),
          const SizedBox(height: 4),
          Row(children: [
            for (final p in Power.values) Expanded(child: Text('${powerTexts[p.index].$1} ${easeMarks[life.easeOf(p)]}', style: bold(17, life.easeOf(p) == 0 ? gold : ink))),
          ]),
        ]),
      );

  String _style() => styleTexts[life.style?.index ?? 3];

  Widget _scene() {
    final s = life.scene;
    return _page(life.now.art, [
      Text(s.title, style: title(28)),
      const Rule(),
      Text(sceneText(life)),
    ], [
      for (final (i, c) in s.choices.indexed)
        Panel(
          onTap: () => _do(() => life.choose(i)),
          child: Row(children: [
            Mark(c.power.index),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(say(c.say, life), style: bold(16, navy)),
                Text((life.grown[c.power.index] < Life.top ? powerUp : powerFull)(powerTexts[c.power.index].$1), style: small),
              ]),
            ),
            const Icon(Icons.chevron_right, color: turf),
          ]),
        ),
    ]);
  }

  Widget _powers() => Panel(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text([_style(), if (life.trait != null) traitLine(traitName(life))].join('　'), style: bold(14, turf)),
        const SizedBox(height: 6),
        Row(children: [
        for (final p in Power.values) ...[
          if (p.index > 0) const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(powerTexts[p.index].$1, style: small)),
                GradeBadge(gradeMarks[Life.gradeOf(life.score(p))], Life.gradeOf(life.score(p)), size: 20),
                const SizedBox(width: 5),
                Text('${life.score(p)}', style: bold(17)),
              ]),
              const SizedBox(height: 5),
              Meter(life.score(p)),
              const SizedBox(height: 4),
              Text('${life.foeName} ${life.foeScores[p.index]}', style: small.copyWith(height: 1.2)),
              const SizedBox(height: 2),
              Meter(life.foeScores[p.index], color: clay),
            ]),
          ),
        ],
        ]),
        ]),
      );

  /// 相手の顔。2代目からの親と、引退の年の氷室は、年を重ねた絵。
  String get _foeArt => life.now.foe == 0 && life.gen > 1 ? (life.mother ? 'elder_f' : 'elder') : life.year == years.length - 1 && !life.female ? 'rival_old' : artOf(foeArts[life.now.foe], life.female);

  Widget _home() {
    final foe = life.now.foe;
    final (won, lost) = life.duel(foe);
    return _page(placeArts[life.now.holes.first ~/ 3], height: life.ult != null || (life.grew != null && Learned.of(life, life.grew!).isNotEmpty) ? .1 : .17, [
      Text(cupNames[life.year], style: title(24)),
      Text('${placeNames[life.now.holes.first ~/ 3]}　${skyLabel(life.now.sky)}', style: bold(14, turf)),
      const Rule(),
      _calendar(),
      const SizedBox(height: 10),
      Text(say(life.scene.choices[life.said].after, life)),
      if (taskTexts[life.task] case final t?) Text('$taskHeading　$t', style: bold(15, gold)),
      const SizedBox(height: 10),
      Row(children: [
        Portrait(_foeArt, size: 62),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(text: '$foeHeading　${life.foeName}　', style: bold(17), children: [TextSpan(text: duelLabel(won, lost), style: small)])),
            if (life.counter != null) Text(counterTexts[life.style!.index], style: bold(13, clay)) else if (life.heat > 1) Text(foeHot, style: bold(13, clay)),
          ]),
        ),
      ]),
      const SizedBox(height: 10),
      if (life.grew case final p?) ...[for (final c in Learned.of(life, p)) Learned(p, c), GrewLine(life, p, brief: life.ult != null), const SizedBox(height: 8)],
      _powers(),
      const SizedBox(height: 4),
      if (life.grew != Power.pow && life.ult == null) Text(driveLabel(life.drive), style: small),
    ], [
      if (life.have.length > 3 && life.ult == null) const Text(clubsHint, style: small),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [for (var slot = 0; slot < 3; slot++) Expanded(child: _club(slot))]),
      ),
      if (life.ult case final u?) _ult(u),
      Row(spacing: 8, children: [
        TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PracticeScreen(life))),
          child: Text(practiceLabel, style: bold(15, turf)),
        ),
        Expanded(child: FilledButton(onPressed: _play, child: Text(life.card.isEmpty ? goCup : resumeCup(life.card.length)))),
      ]),
    ]);
  }

  /// 1年の大会の並び。今の大会だけ、色が付く。
  Widget _calendar() => Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
        for (final (month, name, year) in calendarOf(life.year, life.female))
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(color: year == life.year ? turf : card, borderRadius: BorderRadius.circular(9), border: Border.all(color: year == life.year ? turf : line)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(children: [
                    Text(monthLabel(month), style: bold(13, year == life.year ? Colors.white : sub)),
                    Text(name, style: small.copyWith(fontSize: 12, color: year == life.year ? Colors.white : sub)),
                  ]),
                ),
              ),
            ),
          ),
      ]);

  Widget _club(int slot) {
    final g = gearOf(life.use[slot]), more = life.have.where((id) => gearOf(id).slot == slot).length > 1;
    return Panel(
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
      onTap: more ? () => _do(() => life.swap(slot)) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Mark(slot + 3, size: 34), const Spacer(), if (more) const Icon(Icons.swap_horiz, color: turf)]),
        const SizedBox(height: 5),
        Text(g.name, style: bold(13)),
        Text(g.note, style: small.copyWith(height: 1.3)),
      ]),
    );
  }

  Widget _ult(Power u) => _pick(ultLabel(ultTexts[u.index].$1), ultHow, Power.values.where(life.knows).length > 1 ? life.swapUlt : null);

  Widget _pick(String name, String note, VoidCallback? swap) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        onTap: swap == null ? null : () => _do(swap),
        child: Row(children: [
          const Mark(6, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: bold(15)),
              Text(note, style: small),
            ]),
          ),
          if (swap != null) const Icon(Icons.swap_horiz, color: turf),
        ]),
      );

  Widget _result() {
    final r = life.results.last, champion = Life.championOf(r), won = champion == 0, y = life.now;
    return _page(won ? y.after.$1 : y.after.$2, height: .2, [
      Row(children: [
        if (won || Life.placeOf(r) == 2) ...[
          Image.asset(artPath(won ? 'cup_gold' : 'cup_silver'), height: 76, excludeFromSemantics: true),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(cupNames[life.year], style: small),
            Text(won ? wonHeadline(life.year) : y.field == null ? lostHeadline : placeLabel(Life.placeOf(r)), style: title(36, won ? gold : ink)),
          ]),
        ),
      ]),
      const Rule(),
      Text(scoreLine(r[0], r[1], life.foeName), style: bold(17)),
      if (champion > 1) Text(championLabel(life.rivals[champion - 2]), style: small),
      const SizedBox(height: 8),
      Text(afterOf(life, champion)),
      const SizedBox(height: 10),
      _review(),
    ], [
      FilledButton(onPressed: () => _do(life.leaveResult), child: const Text(continueLabel)),
    ]);
  }

  /// ホールごとの打数と、差がついた所。最後に、次の課題。
  Widget _review() {
    final holes = life.played;
    Widget cell(Object v, [TextStyle? style]) => SizedBox(width: 40, child: Text('$v', textAlign: TextAlign.center, style: style ?? bold(15)));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, name) in ['', youLabel, life.foeName].indexed)
          Row(children: [
            Expanded(child: Text(name, style: small)),
            for (final (k, c) in holes.take(4).indexed)
              if (i == 0) cell(playedHoles[k], small) else cell(c[i - 1], bold(15, c[i - 1] < c[2 - i] ? gold : ink)),
          ]),
        const SizedBox(height: 6),
        Text(turnText(life.turning), style: bold(14)),
        Text(slipText(life.slips), style: small),
        if (life.miss case final d? when d < 5) Text(missText(life.missAt, d), style: small),
        if (life.next != null) Text('$taskNextHeading　${taskTexts[life.task]}', style: bold(15, gold)),
      ]),
    );
  }

  Widget _gift() => _page('studio', [
        Text(giftTitle, style: title(28)),
        const Rule(),
        const Text(giftText),
      ], [
        for (final id in life.gifts)
          Panel(
            onTap: () => _do(() => life.take(id)),
            child: Row(children: [
              Mark(gearOf(id).slot + 3, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Tag(slotLabels[gearOf(id).slot], turf),
                  const SizedBox(height: 4),
                  Text(gearOf(id).name, style: title(20, navy)),
                  Text(gearOf(id).note, style: small),
                ]),
              ),
            ]),
          ),
      ]);

  Widget _grow() {
    final p = life.grew!;
    final full = Power.values.any((q) => q != p && life.ups[q.index] == 0 && life.grown[q.index] >= Life.top);
    return _page('spring', height: .2, [
      Text(growTitle(powerTexts[p.index].$1), style: title(28, gold)),
      const Rule(),
      if (life.stir == 2)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(wakeHeading, gold),
            Text(traitName(life), style: title(30, navy)),
            Text(traitTexts[life.trait!.id]!.$5, style: bold(15)),
          ]),
        )
      else
        GrewView(life, p),
      const SizedBox(height: 8),
      if (life.met case final t?) Text(taskMet(powerTexts[tasks[t]!.index].$1), style: bold(15, gold)),
      if (life.stir == 1) Text(wakeNear(traitTexts[life.trait!.id]!.$3, Life.wakeAt - life.xp), style: bold(13, turf)),
      if (life.met != null || life.stir > 0) const SizedBox(height: 8),
      GrewLine(life, p),
      Text(growUntil(years[life.next!].age, cupMonth(life.next!, life.female)), style: small),
      const SizedBox(height: 8),
      for (final q in Power.values)
        if (q != p && life.ups[q.index] > 0) Padding(padding: const EdgeInsets.only(bottom: 6), child: GrewLine(life, q)),
      for (final q in Power.values)
        for (final c in Learned.of(life, q)) Learned(q, c),
      const Text(growEase, style: small),
      const SizedBox(height: 10),
      Text(full ? growRest : growText, style: small),
      for (final q in Power.values)
        Row(children: [
          Padding(padding: const EdgeInsets.only(top: 3, bottom: 3, right: 10), child: Opacity(opacity: q == p ? 1 : .45, child: Mark(q.index, size: 24))),
          Expanded(child: Text(dayTexts[q.index], style: q == p ? bold(16) : small)),
          Text(times(life.day[q.index]), style: q == p ? bold(16) : small),
        ]),
    ], [
      FilledButton(onPressed: () => _do(life.leaveGrow), child: const Text(continueLabel)),
    ]);
  }

  Widget _end() {
    final (won, lost) = life.duel(rivalFoe);
    final wins = life.results.where(Life.wonOf).length;
    return _page('heir', [
      Text(endTitle, style: title(28)),
      const Rule(),
      Text(titleOf(life), style: title(24, gold)),
      const SizedBox(height: 8),
      Text(say(endText(wins, won, lost, life.saidAt(0)), life)),
      const SizedBox(height: 12),
      for (final t in [endWins(wins, life.results.length), endRival(won, lost), endPerfect(life.perfect, life.shots)]) Text(t, style: bold(16)),
      const SizedBox(height: 14),
      Text(careerHeading, style: title(20)),
      const Rule(),
      for (final (i, r) in life.results.indexed)
        Row(children: [
          SizedBox(width: 52, child: Text(ageLabel(years[Life.yearOf(i, r)].age), style: small)),
          Expanded(child: Text(cupNames[Life.yearOf(i, r)], style: bold(14))),
          Text(Life.wonOf(r) ? wonHeadline(Life.yearOf(i, r)) : years[Life.yearOf(i, r)].field == null ? lostHeadline : placeLabel(Life.placeOf(r)), style: bold(14, Life.wonOf(r) ? gold : ink)),
        ]),
      if (life.gen > 1) ...[const SizedBox(height: 14), FamilyLines(life)],
    ], [
      FilledButton(onPressed: () => _next(NameScreen(parent: life)), child: const Text(endHeir)),
      TextButton(onPressed: () => _next(const NameScreen()), child: Text(endAgain, style: bold(15, turf))),
    ]);
  }

  /// 名前を決めるまでは、この人生が残っている。
  void _next(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}
