import 'dart:math';

import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'main.dart';
import 'play.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';

/// 人生を通す画面。場面 → 大会 → 月の選択を、[Career] の状態に合わせて出し分ける。
class YearScreen extends StatefulWidget {
  const YearScreen(this.career, {super.key});
  final Career career;

  @override
  State<YearScreen> createState() => _YearScreenState();
}

class _YearScreenState extends State<YearScreen> {
  Career get c => widget.career;

  /// プロになると月が長く続くので、前の月に選んだものを選んだままにしておく。
  (Practice, Spend)? _last;

  void _go(VoidCallback f) {
    setState(f);
    Save.update(c);
  }

  @override
  Widget build(BuildContext context) {
    final Widget view;
    if (c.beats.isNotEmpty) {
      final b = c.beats.first;
      view = BeatView(b, c, key: ObjectKey(b), onNext: (i) => _go(() => c.advance(i)));
    } else if (c.tournament != null) {
      final t = c.tournament!;
      view = PlayView(t, key: ObjectKey(c.tournament), onDone: () => _go(c.finishTournament), prize: c.pro ? (rank) => c.prizeLine(t.event, rank) : null);
    } else if (c.over) {
      view = YearEnd(c, key: const ValueKey('end'));
    } else {
      view = MonthView(c, key: ValueKey(c.month), last: c.pro ? _last : null, onGo: (p, s, {skip = false}) {
        _last = (p, s);
        _go(() => skip ? c.playUntilEvent(p, s) : c.playMonth(p, s));
      });
    }
    return PopScope(
      // 月の初めなら保存してあるので、題名へ戻れる
      canPop: c.tournament == null && c.beats.isEmpty,
      child: PageFrame(
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 260),
          // 消えていく画面のボタンを、二度押しさせない
          layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [for (final p in previous) IgnorePointer(child: p), ?current]),
          child: view,
        ),
      ),
    );
  }
}

/// 絵と文の1場面。
class BeatView extends StatelessWidget {
  const BeatView(this.beat, this.career, {super.key, required this.onNext});
  final Beat beat;
  final Career career;
  final void Function(int?) onNext;

  /// 題が人の名前なら、その人の顔を添える。
  static final _faces = {
    for (final (i, n) in rivalNames.indexed) n: rivalArts[i],
    for (final c in Caddie.values) c.name: c.art,
    coachName: 'coach',
    fatherName: 'father',
    for (final (i, n) in partnerNames.indexed) n: partnerArts[i],
  };

  @override
  Widget build(BuildContext context) {
    final h = career.hero;
    return LayoutBuilder(
        builder: (_, box) {
          final options = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, o) in beat.options.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Panel(onTap: () => onNext(i), child: Text(h.say(o), style: bold(16, navy))),
              ),
          ]);
          // 背の低い画面で選択肢を下に留めると、文が隠れて読み落とす。文の続きに置く
          final inline = beat.options.isNotEmpty && box.maxHeight < 700;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ListView(padding: EdgeInsets.zero, children: [
              ArtHeader(h.art(beat.art), height: beat.options.isEmpty ? (box.maxHeight * .46).clamp(200, 520) : (box.maxHeight * .32).clamp(120, 480)),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    if (_faces[beat.title] case final face?) ...[Portrait(career.face(face)), const SizedBox(width: 12)],
                    Expanded(child: Text(h.say(beat.title), style: title(25))),
                  ]),
                  const SizedBox(height: 8),
                  Text(h.say(beat.text), style: const TextStyle(fontSize: 16.5, height: 1.75)),
                  if (beat.gains.isNotEmpty) const SizedBox(height: 14),
                  for (final g in beat.gains)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.eco, size: 17, color: gold)),
                        const SizedBox(width: 6),
                        Expanded(child: Text(h.say(g), style: bold(15, gold))),
                      ]),
                    ),
                  if (inline) SafeArea(top: false, child: options),
                ]),
              ),
            ]),
          ),
          if (!inline) SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * .5),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: beat.options.isEmpty
                    ? FilledButton(onPressed: () => onNext(null), child: const Text(continueLabel))
                    : options,
              ),
            ),
          ),
        ]);
        },
      );
  }
}

/// 月の初め。練習1つと過ごし方1つを選ぶ。
class MonthView extends StatefulWidget {
  const MonthView(this.career, {super.key, required this.onGo, this.last});
  final Career career;
  final void Function(Practice, Spend, {bool skip}) onGo;
  final (Practice, Spend)? last;

  @override
  State<MonthView> createState() => _MonthViewState();
}

class _MonthViewState extends State<MonthView> {
  Practice? _practice;
  Spend? _spend;
  Career get c => widget.career;
  Hero get h => c.hero;

  @override
  void initState() {
    super.initState();
    if (widget.last case (final p, final s)) {
      final can = switch (p) {
        TrainAbility(:final ability) => c.demandsOf(c.next.$1).contains(ability),
        FaceIssue(:final issue) => c.issues.contains(issue),
        LearnTrait(:final trait) => c.training.containsKey(trait),
      };
      if (can) _practice = p;
      if (c.spends.contains(s)) _spend = s;
    }
  }

  static Object _key(Practice p) =>
      switch (p) { TrainAbility(:final ability) => ability, FaceIssue(:final issue) => issue, LearnTrait(:final trait) => trait };

  bool _is(Practice p) => _practice != null && _key(_practice!) == _key(p);

  @override
  Widget build(BuildContext context) {
    final (event, left) = c.next;
    final shown = <Practice>[
      for (final a in c.demandsOf(event)) TrainAbility(a),
      for (final i in c.issues) FaceIssue(i),
      for (final t in c.training.keys)
        if (!c.hero.traits.contains(t)) LearnTrait(t),
    ];
    // 別の一覧から選んだものも、ここに並べる
    if (_practice != null && !shown.any(_is)) shown.add(_practice!);
    final ready = _practice != null && _spend != null;
    return LayoutBuilder(
      builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            ArtHeader(h.art(c.season), height: (box.maxHeight * .27).clamp(150, 300), child: _top()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(event.name, style: title(18))),
                      Tag(monthsLeft(left), left == 0 ? clay : navy),
                    ]),
                    Text(event.note, style: small),
                    const SizedBox(height: 4),
                    Row(children: [
                      Text(prepLabel, style: bold(13, turf)),
                      const SizedBox(width: 6),
                      Semantics(label: '${c.prep}/${Career.maxPrep}', child: Dots(c.prep, Career.maxPrep)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                Text(practiceHeading, style: title(17)),
                const SizedBox(height: 6),
                _grid([for (final p in shown) _tile(p)]),
                Row(children: [
                  Expanded(child: _more(moreAbilities, () => _pick([for (final a in Ability.values) TrainAbility(a)]))),
                  if (c.learnable.isNotEmpty) Expanded(child: _more(moreTraits, () => _pick([for (final t in c.learnable) LearnTrait(t)]))),
                ]),
                const SizedBox(height: 4),
                Text(spendHeading, style: title(17)),
                const SizedBox(height: 6),
                _grid([for (final s in c.spends) _spendTile(s)], columns: 3),
              ]),
            ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              FilledButton(
                onPressed: ready ? () => widget.onGo(_practice!, _spend!) : null,
                child: Text(ready ? goMonth : pickBoth),
              ),
              if (c.pro && left >= 2)
                TextButton(
                  onPressed: ready ? () => widget.onGo(_practice!, _spend!, skip: true) : null,
                  child: FittedBox(child: Text(sameUntilEvent, style: bold(14, ready ? turf : sub))),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _top() => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 12, 0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topLeft, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: card.withValues(alpha: .88), borderRadius: BorderRadius.circular(12)),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(monthLabel(c.calendarMonth), style: title(32).copyWith(height: 1.15)),
                Text(c.gradeLabel, style: bold(12.5, sub)),
                Text(fatigueLabel(c.fatigue), style: bold(12.5, c.fatigue >= 4 ? clay : sub)),
              ]),
            ))),
            const SizedBox(width: 8),
            TextButton(
              style: TextButton.styleFrom(
                backgroundColor: card.withValues(alpha: .88),
                foregroundColor: ink,
                padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
              ),
              onPressed: () => showSelf(context, c),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Portrait(h.art('hero'), size: 34),
                const SizedBox(width: 6),
                Text(myself, style: bold(13)),
              ]),
            ),
          ]),
        ),
      );

  Widget _spendTile(Spend s) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
        selected: s == _spend,
        onTap: () => setState(() => _spend = s),
        child: Column(children: [
          switch (s) {
            Spend.rest => Portrait(h.art('hero'), size: 46),
            Spend.rival => Portrait(c.face(rivalArts[c.rival]), size: 46),
            Spend.coach => Portrait(h.art('coach'), size: 46),
            Spend.father => Portrait(h.art('father'), size: 46),
            Spend.partner => Portrait(partnerArts[c.partner], size: 46),
            Spend.work => const CircleAvatar(radius: 23, backgroundColor: leaf, child: Icon(Icons.shopping_basket_outlined, color: turf)),
            Spend.caddie => Portrait(h.art(c.caddie!.art), size: 46),
          },
          const SizedBox(height: 4),
          FittedBox(child: Text(h.say(c.spendLabel(s)), style: bold(13.5))),
          Text(s.note, textAlign: TextAlign.center, style: small.copyWith(fontSize: 11, height: 1.25)),
        ]),
      );

  Widget _more(String text, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 6)),
        child: FittedBox(child: Row(children: [Text(text, style: bold(13.5, turf)), const Icon(Icons.chevron_right, size: 19, color: turf)])),
      );

  /// 段ごとに高さをそろえて並べる。
  static Widget _grid(List<Widget> tiles, {int columns = 2}) => Column(children: [
        for (var i = 0; i < tiles.length; i += columns)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var k = i; k < i + columns; k++) ...[
                  if (k > i) const SizedBox(width: 8),
                  Expanded(child: k < tiles.length ? tiles[k] : const SizedBox()),
                ],
              ]),
            ),
          ),
      ]);

  /// [onTap] を渡すのは一覧の中。特性の説明まで見せる。
  Widget _tile(Practice p, {VoidCallback? onTap}) {
    final String name, tag;
    final Color color;
    final Widget body;
    switch (p) {
      case TrainAbility(:final ability):
        (name, tag, color) = (ability.label, c.demandsOf(c.next.$1).contains(ability) ? prepTag : '', turf);
        body = Meter(c.hero[ability]);
      case FaceIssue(:final issue):
        (name, tag, color) = (issue.ability.label, issueTag, clay);
        body = Text(issueProgress(issue.progress, Issue.goal), style: small);
      case LearnTrait(:final trait):
        (name, tag, color) = (trait.label, traitTag, navy);
        final left = trainProgress(c.training[trait] ?? 0, Career.trainMonths);
        body = Text(onTap == null ? left : '${trait.note}\n$left', style: small);
    }
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      selected: _is(p),
      onTap: onTap ?? () => setState(() => _practice = p),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        if (tag.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Tag(tag, color)),
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(name, style: bold(14.5))),
        body,
      ]),
    );
  }

  Future<void> _pick(List<Practice> list) async {
    final p = await showModalBottomSheet<Practice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .82),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: _grid([for (final p in list) _tile(p, onTap: () => Navigator.of(sheet).pop(p))]),
        ),
      ),
    );
    if (p != null && mounted) setState(() => _practice = p);
  }
}

/// 自分の力・球筋・性格・特性。お金と家もここ。
void showSelf(BuildContext context, Career c) {
  final h = c.hero;
  showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .86),
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), children: [
              Row(children: [
                Portrait(h.art('hero'), size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.name, style: title(22)), Text(h.note, style: small)]),
                ),
              ]),
              const SizedBox(height: 6),
              if (c.pro) TraitLine(recordText(c.wins, c.majors), recordNote(c.earned), head: recordHeading),
              TraitLine(yen(c.money), c.pro ? '' : h.home.label, head: moneyHeading),
              TraitLine(h.shape.label, h.shape.note, head: shapeHeading),
              TraitLine(h.nature.label, h.nature.note, head: natureHeading),
              const SizedBox(height: 12),
              Text(traitsHeading, style: title(17)),
              if (h.traits.isEmpty) const Text(noTraits, style: small),
              for (final t in h.traits) TraitLine(h.say(t.label), h.say(t.note)),
              const SizedBox(height: 12),
              Text(abilitiesHeading, style: title(17)),
              const SizedBox(height: 4),
              AbilityBars(h),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: FilledButton(onPressed: () => Navigator.of(sheet).pop(), child: const Text(closeLabel)),
          ),
        ]),
      ),
    );
}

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

class AbilityBars extends StatelessWidget {
  const AbilityBars(this.hero, {super.key, this.start});
  final Hero hero;
  final List<int>? start;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final a in Ability.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 146, child: Text(a.label, style: const TextStyle(fontSize: 14, height: 1.3))),
              Expanded(child: Meter(hero[a], from: start?[a.index])),
            ]),
          ),
      ]);
}

/// 人生のまとめ。
class YearEnd extends StatelessWidget {
  const YearEnd(this.career, {super.key});
  final Career career;

  static Widget _head(String text) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 5), child: Text(text, style: title(17)));

  @override
  Widget build(BuildContext context) {
    final c = career, h = c.hero, pro = c.pro, l = h.legacy;
    final passed = c.records.where((r) => r.event == finalTest && r.passed).firstOrNull;
    final rivals = [for (var i = 0; i < rivalNames.length; i++) if (c.friendship[i] != 0 || c.records.any((r) => r.rival == i)) i];
    return LayoutBuilder(
      builder: (_, box) => ListView(padding: EdgeInsets.zero, children: [
        ArtHeader(h.art(pro ? 'farewell' : 'lesson'), height: (box.maxHeight * .4).clamp(200, 480)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(pro ? endRetired : endTeacherLife, style: title(28)),
              Text(endAgeLife(c.age)),
              _head(statsHeading),
              Panel(
                child: Column(children: [
                  for (final (k, v) in [
                    (statTest, passed == null ? neverPassed : passedAt(passed.age)),
                    if (pro) ...[
                      (statYears, years(c.year - c.proYear)),
                      (statWins, times(c.wins)),
                      if (c.majors > 0) (statMajors, times(c.majors)) else if (c.bestMajor case final n?) (statBest, place(n)),
                      (statPrize, yen(c.earned)),
                    ],
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [Expanded(child: Text(k, style: const TextStyle(fontSize: 14, height: 1.4))), Text(v, style: title(18, clay))]),
                    ),
                ]),
              ),
              if (l != null) ...[
                _head(dreamHeading),
                Panel(
                  child: Row(children: [
                    Expanded(child: Text(dreams[l.dream], style: bold(15))),
                    Tag(c.dreamCame(l) ? dreamDone : dreamLeft, c.dreamCame(l) ? clay : navy),
                  ]),
                ),
              ],
              _head(yearRecords),
              Panel(
                child: Column(children: [
                  // 長く挑んでも並びすぎないように、大きな大会と優勝だけ
                  for (final r in c.records)
                    if (r.rank == 1 || r.event.pass > 0 || r.event.kind == EventKind.big)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text(recordLine(r.age, r.event.name), style: const TextStyle(fontSize: 14, height: 1.4))),
                        const SizedBox(width: 8),
                        Text(r.event.pass > 0 ? (r.passed ? passHeadline : failHeadline) : recordRank(r.rank, rivalShort[r.rival], r.rivalRank),
                            style: bold(14, r.rank == 1 || r.passed ? clay : ink)),
                      ]),
                    ),
                ]),
              ),
              if (c.bestShot.isNotEmpty) ...[
                _head(yearShot),
                Panel(child: Text(c.bestShot)),
              ],
              _head(yearTraits),
              if (c.hero.traits.isEmpty) const Text(noTraits, style: small),
              for (final t in h.traits) TraitLine(h.say(t.label), h.say(t.note)),
              _head(yearPeople),
              for (final (face, text) in [
                if (c.married) (partnerArts[c.partner], partnerEnding(partnerNames[c.partner], c.hasChild)),
                if (c.caddie case final x? when pro) (h.art(x.art), caddieEnding(x.name)),
                for (final i in rivals) (c.face(rivalArts[i]), rivalEnding(rivalShort[i], c.friendship[i])),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Portrait(face),
                    const SizedBox(width: 12),
                    Expanded(child: Text(h.say(text))),
                  ]),
                ),
              _head(yearGrowth),
              AbilityBars(h, start: c.start),
              if (l != null) ...[
                _head(lineageHeading),
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final (i, x) in c.legacy.line.indexed) Text(lineageLine(i, x[0] == 1, x[1], x[2]), style: bold(14.5)),
                  ]),
                ),
              ],
              if (!c.hero.traits.contains(Trait.ofTalent(c.hero.talent))) ...[const SizedBox(height: 18), const Text(talentEnding)],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => HeroScreen(random: Random(), legacy: c.legacy))),
                child: const Text(passTheClub),
              ),
              const SizedBox(height: 4),
              const Text(passTheClubNote, textAlign: TextAlign.center, style: small),
              TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: Text(backToTitle, style: bold(15, turf))),
            ]),
          ),
        ),
      ]),
    );
  }
}
