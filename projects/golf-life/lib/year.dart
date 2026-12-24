import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'end.dart';
import 'play.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'season_view.dart';

/// 人生を通す画面。場面 → 大会 → 月の選択を、[Career] の状態に合わせて出し分ける。
class YearScreen extends StatefulWidget {
  const YearScreen(this.career, {super.key});
  final Career career;

  @override
  State<YearScreen> createState() => _YearScreenState();
}

class _YearScreenState extends State<YearScreen> {
  Career get c => widget.career;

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
      view = PlayView(t, key: ObjectKey(c.tournament), onDone: () => _go(c.finishTournament), prize: c.touring ? (rank) => c.prizeLine(t.event, rank) : null);
    } else if (c.over) {
      view = YearEnd(c, key: const ValueKey('end'));
    } else if (c.seasonal) {
      view = SeasonView(c, key: ValueKey(c.month), onGo: (s) => _go(() => c.decide(s)), onRetire: () => _go(c.retire));
    } else {
      view = MonthView(c, key: ValueKey(c.month), onGo: (p, s) => _go(() => c.playMonth(p, s)));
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
          if (beat.big) return _big(box);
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

  /// 人生の大きな場面。絵を大きく見せ、文は絵の下から重ねる。
  Widget _big(BoxConstraints box) {
    final h = career.hero;
    return Stack(children: [
      ArtHeader(h.art(beat.art), height: box.maxHeight * (beat.options.isEmpty ? .68 : .52)),
      Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: box.maxHeight * .72),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .16, 1], colors: [Color(0x00faf6ea), Color(0xf2faf6ea), paper]),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 44, 22, 14),
              child: SafeArea(
                top: false,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(h.say(beat.title), style: title(30)),
                  const SizedBox(height: 8),
                  Text(h.say(beat.text), style: const TextStyle(fontSize: 16.5, height: 1.7)),
                  for (final g in beat.gains) Padding(padding: const EdgeInsets.only(top: 6), child: Text(h.say(g), style: bold(15, gold))),
                  const SizedBox(height: 12),
                  if (beat.options.isEmpty) FilledButton(onPressed: () => onNext(null), child: const Text(continueLabel)),
                  for (final (i, o) in beat.options.indexed)
                    Padding(padding: const EdgeInsets.only(bottom: 8), child: Panel(onTap: () => onNext(i), child: Text(h.say(o), style: bold(16, navy)))),
                ]),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// 月の初め。おすすめ3つから選ぶとそのまま進む。自分で組み合わせることもできる。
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
  Hero get h => c.hero;

  bool _all = false;

  static Object _key(Practice p) =>
      switch (p) { TrainAbility(:final ability) => ability, FaceIssue(:final issue) => issue, LearnTrait(:final trait) => trait };

  bool _is(Practice p) => _practice != null && _key(_practice!) == _key(p);

  static String practiceName(Practice p) => switch (p) {
        TrainAbility(:final ability) => ability.label,
        FaceIssue(:final issue) => issue.ability.label,
        LearnTrait(:final trait) => trait.label,
      };

  @override
  Widget build(BuildContext context) {
    final (event, left) = c.next;
    final ready = _practice != null && _spend != null;
    return LayoutBuilder(
      builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        StatusBar([
          '${ageLabel(c.age)} ${monthLabel(c.calendarMonth)}', c.gradeLabel, fatigueLabel(c.fatigue), //
        ], end: SelfButton(c)),
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            ArtHeader(h.art(c.seasonArt), height: (box.maxHeight * (_all ? .16 : .3)).clamp(100, 340)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [Expanded(child: Text(event.name, style: title(21))), Tag(monthsLeft(left), left == 0 ? clay : navy)]),
                Text(event.note, style: small),
                const SizedBox(height: 4),
                Row(children: [
                  Text(prepLabel, style: bold(13, turf)),
                  const SizedBox(width: 6),
                  Semantics(label: '${c.prep}/${Career.maxPrep}', child: Dots(c.prep, Career.maxPrep)),
                ]),
                const SizedBox(height: 8),
                _goal(),
                const SizedBox(height: 14),
                if (_all) ..._choices() else ..._suggested(),
              ]),
            ),
          ]),
        ),
        if (_all)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: FilledButton(onPressed: ready ? () => widget.onGo(_practice!, _spend!) : null, child: Text(ready ? goMonth : pickBoth)),
            ),
          ),
      ]),
    );
  }

  /// 12歳の秋から続く目標。勝つまでは氷室、勝ったらプロ。
  Widget _goal() {
    final chase = c.duels[0][0] == 0 && !c.turnedPro.contains(0);
    return Row(children: [
      if (chase) Portrait(c.face(rivalArts[0]), size: 38) else const Icon(Icons.flag, color: clay, size: 26),
      const SizedBox(width: 8),
      Text('$goalHeading　', style: bold(13, turf)),
      Expanded(child: Text(h.say(chase ? goalRival : goalPro), style: bold(15))),
      Text(goalRecord(c.duels[0][0], c.duels[0][1]), style: small),
    ]);
  }

  List<Widget> _suggested() => [
        Text(suggestHeading, style: title(18)),
        const SizedBox(height: 6),
        for (final (p, s, tag) in c.suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              onTap: () => widget.onGo(p, s),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(children: [
                _face(s, 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(suggestTags[tag], style: bold(12.5, turf)),
                    Text(h.say(suggestWith(practiceName(p), c.spendLabel(s))), style: bold(15.5)),
                    Text(s.note, style: small.copyWith(fontSize: 12)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: turf),
              ]),
            ),
          ),
        Center(child: _more(suggestOther, () => setState(() => _all = true))),
      ];

  /// 自分で組み合わせる。
  List<Widget> _choices() {
    final shown = <Practice>[
      for (final a in c.demandsOf(c.next.$1)) TrainAbility(a),
      for (final i in c.issues) FaceIssue(i),
      for (final t in c.training.keys)
        if (!h.known.contains(t)) LearnTrait(t),
    ];
    // 別の一覧から選んだものも、ここに並べる
    if (_practice != null && !shown.any(_is)) shown.add(_practice!);
    return [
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
    ];
  }

  Widget _face(Spend s, double size) => switch (s) {
        Spend.rest => Portrait(h.art('hero'), size: size),
        Spend.rival => Portrait(c.face(rivalArts[c.rival]), size: size),
        Spend.coach => Portrait(h.art('coach'), size: size),
        Spend.father => Portrait(h.art('father'), size: size),
        Spend.partner => Portrait(partnerArts[c.partner], size: size),
        Spend.work => CircleAvatar(radius: size / 2, backgroundColor: leaf, child: const Icon(Icons.shopping_basket_outlined, color: turf)),
        Spend.caddie => Portrait(h.art(c.caddie!.art), size: size),
      };

  Widget _spendTile(Spend s) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
        selected: s == _spend,
        onTap: () => setState(() => _spend = s),
        child: Column(children: [
          _face(s, 46),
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

/// 帯の右はし。自分の力と、覚えた球を見る。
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

/// 自分の力・球筋・性格・芯。打てる球・人との関係・戦歴・お金もここ。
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
              TraitLine(yen(c.money), c.seasonal ? '' : h.home.label, head: moneyHeading),
              TraitLine(h.shape.label, h.shape.note, head: shapeHeading),
              TraitLine(h.nature.label, h.nature.note, head: natureHeading),
              const SizedBox(height: 12),
              Text(traitsHeading, style: title(17)),
              if (h.traits.isEmpty) const Text(noTraits, style: small),
              for (final t in h.traits) TraitLine(h.say(t.label), h.say(t.note)),
              for (final (head, of) in [
                (knownHeadings[1], (Trait t) => t.source == TraitSource.practice),
                (knownHeadings[2], (Trait t) => t.source == TraitSource.people),
                (knownHeadings[0], (Trait t) => t.source == TraitSource.deeds || t.isCore),
              ])
                if (h.known.any(of)) ...[
                  const SizedBox(height: 12),
                  Text(head, style: title(17)),
                  for (final t in h.known.where(of))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text.rich(TextSpan(children: [TextSpan(text: '${h.say(t.label)}　', style: bold(14)), if (!t.isCore) TextSpan(text: h.say(t.note), style: small)])),
                    ),
                ],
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
