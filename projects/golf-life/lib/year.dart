import 'package:flutter/material.dart' hide Hero;

import 'game/career.dart';
import 'game/data.dart';
import 'end.dart';
import 'name.dart';
import 'play.dart';
import 'room.dart';
import 'save.dart';
import 'self.dart';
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

  /// 前に部屋を見たときの力。戻ってきたとき、伸びた所を見せる。
  List<double>? _was;

  /// 小さな出来事。止めずに、次の部屋の吹き出しで見せる。
  final List<News> _news = [];
  String _intro = '';

  @override
  void initState() {
    super.initState();
    _settle();
  }

  /// 大きな場面と選ぶ場面のほかは、画面を止めない。大会の直前の1つは、朝の作戦の上に出す。
  void _settle() {
    while (c.beats.isNotEmpty && !c.over) {
      final b = c.beats.first;
      if (b.stops) return;
      if (c.tournament case final t? when c.beats.length == 1) {
        if (!t.needsPlan) return;
        _intro = b.text;
      } else {
        final face = BeatView._faces[b.title];
        _news.add((face: face == null ? null : c.face(face), title: b.title, text: b.text, gains: b.gains));
      }
      c.advance();
    }
  }

  void _go(VoidCallback f) {
    setState(() {
      f();
      _settle();
    });
    Save.update(c);
  }

  /// 分かれ道だけは、確かめてから進む。
  Future<void> _pick(Beat b, int? i) async {
    if (b.title == crossTitle && i != null) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: paper,
          content: Text(c.hero.say(b.options[i]), style: bold(16)),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialog).pop(false), child: const Text(cancelLabel)),
            TextButton(onPressed: () => Navigator.of(dialog).pop(true), child: const Text(crossYes)),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    _go(() => c.advance(i));
  }

  /// 部屋を出る。
  void _leave(VoidCallback f) {
    _was = [for (final x in Club.values) c.hero.club(x)];
    _news.clear();
    _intro = '';
    _go(f);
  }

  @override
  Widget build(BuildContext context) {
    final Widget view;
    if (c.hero.given.isEmpty && !c.over) {
      view = NameView(
        c.hero,
        old: c.month > 0,
        onDone: (family, given) => _go(() => c.hero
          ..family = family
          ..given = given),
      );
    } else if (c.beats.isNotEmpty) {
      final b = c.beats.first;
      view = BeatView(b, c, key: ObjectKey(b), onNext: (i) => _pick(b, i));
    } else if (c.tournament != null) {
      final t = c.tournament!;
      view = PlayView(t, key: ObjectKey(c.tournament), intro: _intro, onDone: () => _go(c.finishTournament), prize: c.touring ? (rank) => c.prizeLine(t.event, rank) : null);
    } else if (c.over) {
      view = YearEnd(c, key: const ValueKey('end'));
    } else if (c.seasonal) {
      view = SeasonView(c, key: ValueKey(c.month), was: _was, news: _news, onGo: (s) => _leave(() => c.decide(s)), onRetire: () => _go(c.retire));
    } else {
      view = MonthView(c, key: ValueKey(c.month), was: _was, news: _news, onGo: (p, s) => _leave(() => c.playMonth(p, s)));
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

String practiceName(Practice p) => switch (p) {
      TrainAbility(:final ability) => ability.label,
      FaceIssue(:final issue) => issue.ability.label,
      LearnTrait(:final trait) => trait.label,
    };

/// 月の初め。おすすめ3つから選ぶとそのまま進む。自分で組み合わせることもできる。
class MonthView extends StatefulWidget {
  const MonthView(this.career, {super.key, this.was, this.news = const [], required this.onGo});
  final Career career;
  final List<double>? was;
  final List<News> news;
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

  @override
  Widget build(BuildContext context) {
    final (event, left) = c.next;
    final ready = _practice != null && _spend != null;
    return RoomPage(
      c,
      bar: ['${ageLabel(c.age)} ${monthLabel(c.calendarMonth)}', c.gradeLabel],
      news: _all ? const [] : widget.news,
      was: widget.was,
      footer: !_all
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 20, 14),
                child: Row(children: [
                  TextButton(onPressed: () => setState(() => _all = false), child: Text(cancelLabel, style: bold(15, turf))),
                  Expanded(child: FilledButton(onPressed: ready ? () => widget.onGo(_practice!, _spend!) : null, child: Text(ready ? goMonth : pickBoth))),
                ]),
              ),
            ),
      body: [
        NameLine(c, end: Tag(fatigueLabel(c.fatigue), c.fatigue >= 4 ? clay : turf)),
        const SizedBox(height: 6),
        ClubRow(c, lit: {for (final a in c.demandsOf(event)) Club.of(a)}, was: widget.was, onTap: () => showSelf(context, c)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: Text(event.name, style: title(16))),
          Text(prepLabel, style: bold(12.5, turf)),
          const SizedBox(width: 4),
          Semantics(label: '${c.prep}/${Career.maxPrep}', child: Dots(c.prep, Career.maxPrep)),
          const SizedBox(width: 8),
          Tag(monthsLeft(left), left == 0 ? clay : navy),
        ]),
        const SizedBox(height: 4),
        if (_all) ..._choices() else ..._suggested(),
      ],
    );
  }

  List<Widget> _suggested() => [
        Row(children: [
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(suggestHeading, style: title(18)))),
          _more(suggestOther, () => setState(() => _all = true)),
        ]),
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
                    Text('${suggestTags[tag]}　${s.note}', maxLines: 1, overflow: TextOverflow.ellipsis, style: bold(12, turf)),
                    Text(h.say(suggestWith(practiceName(p), c.spendLabel(s))), style: bold(15.5)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: turf),
              ]),
            ),
          ),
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
        Expanded(child: _more(moreAbilities, () => _pick([for (final x in Club.values) (x, [for (final a in x.abilities) TrainAbility(a)])]))),
        if (c.learnable.isNotEmpty) Expanded(child: _more(moreTraits, () => _pick([(null, [for (final t in c.learnable) LearnTrait(t)])]))),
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
        body = Row(children: [Expanded(child: Meter(c.hero[ability])), const SizedBox(width: 6), PowerMark(c.hero[ability], size: 13)]);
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

  /// クラブごとにまとめて並べ、中から1つ選ぶ。
  Future<void> _pick(List<(Club?, List<Practice>)> groups) async {
    final p = await showModalBottomSheet<Practice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .82),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (club, list) in groups) ...[
              if (club != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    Image.asset(artPath('club_${club.name}'), height: 28, excludeFromSemantics: true),
                    const SizedBox(width: 8),
                    Text(club.label, style: title(17)),
                    const SizedBox(width: 8),
                    PowerMark(h.club(club)),
                  ]),
                ),
              _grid([for (final p in list) _tile(p, onTap: () => Navigator.of(sheet).pop(p))]),
            ],
          ]),
        ),
      ),
    );
    if (p != null && mounted) setState(() => _practice = p);
  }
}
