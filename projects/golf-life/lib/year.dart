import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'play.dart';
import 'text.dart';
import 'theme.dart';

/// 1年を通す画面。場面 → 大会 → 月の選択を、[Career] の状態に合わせて出し分ける。
class YearScreen extends StatefulWidget {
  const YearScreen(this.career, {super.key});
  final Career career;

  @override
  State<YearScreen> createState() => _YearScreenState();
}

class _YearScreenState extends State<YearScreen> {
  Career get c => widget.career;

  @override
  Widget build(BuildContext context) {
    final Widget view;
    if (c.beats.isNotEmpty) {
      final b = c.beats.first;
      view = BeatView(b, key: ObjectKey(b), onNext: (i) => setState(() => c.advance(i)));
    } else if (c.tournament != null) {
      view = PlayView(c.tournament!, key: ObjectKey(c.tournament), onDone: () => setState(c.finishTournament));
    } else if (c.over) {
      view = YearEnd(c, key: const ValueKey('end'));
    } else {
      view = MonthView(c, key: ValueKey(c.month), onGo: (p, s) => setState(() => c.playMonth(p, s)));
    }
    return PopScope(
      canPop: c.over && c.beats.isEmpty,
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
  const BeatView(this.beat, {super.key, required this.onNext});
  final Beat beat;
  final void Function(int?) onNext;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ListView(padding: EdgeInsets.zero, children: [
              ArtHeader(beat.art, height: (box.maxHeight * .46).clamp(200, 520)),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(beat.title, style: title(25)),
                  const SizedBox(height: 8),
                  Text(beat.text, style: const TextStyle(fontSize: 16.5, height: 1.75)),
                  if (beat.gains.isNotEmpty) const SizedBox(height: 14),
                  for (final g in beat.gains)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.eco, size: 17, color: gold)),
                        const SizedBox(width: 6),
                        Expanded(child: Text(g, style: bold(15, gold))),
                      ]),
                    ),
                ]),
              ),
            ]),
          ),
          SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * .5),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: beat.options.isEmpty
                    ? FilledButton(onPressed: () => onNext(null), child: const Text(continueLabel))
                    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (final (i, o) in beat.options.indexed)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Panel(onTap: () => onNext(i), child: Text(o, style: bold(16, navy))),
                          ),
                      ]),
              ),
            ),
          ),
        ]),
      );
}

/// 月の初め。練習1つと過ごし方1つを選ぶ。
class MonthView extends StatefulWidget {
  const MonthView(this.career, {super.key, required this.onGo});
  final Career career;
  final void Function(Practice, Spend) onGo;

  @override
  State<MonthView> createState() => _MonthViewState();
}

class _MonthViewState extends State<MonthView> {
  Practice? _practice;
  Spend? _spend;
  Career get c => widget.career;

  static Object _key(Practice p) =>
      switch (p) { TrainAbility(:final ability) => ability, FaceIssue(:final issue) => issue, LearnTrait(:final trait) => trait };

  bool _is(Practice p) => _practice != null && _key(_practice!) == _key(p);

  @override
  Widget build(BuildContext context) {
    final (event, left) = c.next;
    final shown = <Practice>[
      for (final a in event.demands) TrainAbility(a),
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
            ArtHeader(c.season, height: (box.maxHeight * .27).clamp(150, 300), child: _top()),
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
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final s in Spend.values) Expanded(child: _spendTile(s))]),
                ),
              ]),
            ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: FilledButton(
              onPressed: ready ? () => widget.onGo(_practice!, _spend!) : null,
              child: Text(ready ? goMonth : pickBoth),
            ),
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: card.withValues(alpha: .88), borderRadius: BorderRadius.circular(12)),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(monthLabel(c.calendarMonth), style: title(32).copyWith(height: 1.15)),
                Text(gradeLabel, style: bold(12.5, sub)),
                Text(fatigueLabel(c.fatigue), style: bold(12.5, c.fatigue >= 4 ? clay : sub)),
              ]),
            ),
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(
                backgroundColor: card.withValues(alpha: .88),
                foregroundColor: ink,
                padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
              ),
              onPressed: () => showSelf(context, c.hero),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Portrait('hero', size: 34),
                const SizedBox(width: 6),
                Text(myself, style: bold(13)),
              ]),
            ),
          ]),
        ),
      );

  Widget _spendTile(Spend s) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Panel(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
          selected: s == _spend,
          onTap: () => setState(() => _spend = s),
          child: Column(children: [
            Portrait(const ['hero', 'rival', 'coach', 'father'][s.index], size: 50),
            const SizedBox(height: 4),
            FittedBox(child: Text(s.label, style: bold(13.5))),
            Text(s.note, textAlign: TextAlign.center, style: small.copyWith(fontSize: 11, height: 1.25)),
          ]),
        ),
      );

  Widget _more(String text, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 6)),
        child: FittedBox(child: Row(children: [Text(text, style: bold(13.5, turf)), const Icon(Icons.chevron_right, size: 19, color: turf)])),
      );

  /// 2列に並べる。同じ段は高さをそろえる。
  static Widget _grid(List<Widget> tiles) => Column(children: [
        for (var i = 0; i < tiles.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: tiles[i]),
                const SizedBox(width: 8),
                Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox()),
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
        (name, tag, color) = (ability.label, c.next.$1.demands.contains(ability) ? prepTag : '', turf);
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

/// 自分の力・球筋・性格・特性。
void showSelf(BuildContext context, Hero h) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .86),
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), children: [
              Row(children: [
                const Portrait('hero', size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.name, style: title(22)), Text(h.note, style: small)]),
                ),
              ]),
              const SizedBox(height: 6),
              TraitLine(h.shape.label, h.shape.note, head: shapeHeading),
              TraitLine(h.nature.label, h.nature.note, head: natureHeading),
              const SizedBox(height: 12),
              Text(traitsHeading, style: title(17)),
              if (h.traits.isEmpty) const Text(noTraits, style: small),
              for (final t in h.traits) TraitLine(t.label, t.note),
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
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: bold(15)), Text(note, style: small)]),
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

/// 1年のまとめ。
class YearEnd extends StatelessWidget {
  const YearEnd(this.career, {super.key});
  final Career career;

  static Widget _head(String text) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 5), child: Text(text, style: title(17)));

  @override
  Widget build(BuildContext context) {
    final c = career, best = c.bestShot;
    return LayoutBuilder(
      builder: (_, box) => ListView(padding: EdgeInsets.zero, children: [
        ArtHeader(c.records.last.rank == 1 ? 'win' : 'walk', height: (box.maxHeight * .4).clamp(200, 480)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(yearEndTitle, style: title(28)),
              _head(yearRecords),
              Panel(
                child: Column(children: [
                  for (final r in c.records)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text(recordLine((r.month + 3) % 12 + 1, r.event.name), style: const TextStyle(fontSize: 14, height: 1.4))),
                        const SizedBox(width: 8),
                        Text(recordRank(r.rank, r.rivalRank), style: bold(14, r.rank == 1 ? clay : ink)),
                      ]),
                    ),
                ]),
              ),
              if (best != null) ...[
                _head(yearShot),
                Panel(child: Text(bestShotText(c.bestShotEvent, best.moment.when, best.choice.label, best.choice.odds(focus: best.focused).label))),
              ],
              _head(yearTraits),
              if (c.hero.traits.isEmpty) const Text(noTraits, style: small),
              for (final t in c.hero.traits) TraitLine(t.label, t.note),
              _head(yearPeople),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Portrait('rival'),
                const SizedBox(width: 12),
                Expanded(child: Text(rivalEnding(c.friendship))),
              ]),
              _head(yearGrowth),
              AbilityBars(c.hero, start: c.start),
              const SizedBox(height: 18),
              const Text(talentEnding),
              const SizedBox(height: 18),
              FilledButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text(playAnother)),
            ]),
          ),
        ),
      ]),
    );
  }
}
