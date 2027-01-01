import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide Step, Text;
import 'package:webview_flutter/webview_flutter.dart' show WebViewPlatform;

import 'ability.dart';
import 'book.dart';
import 'career.dart';
import 'deal.dart';
import 'flair.dart';
import 'game/gear.dart';
import 'game/life.dart';
import 'game/peer.dart';
import 'game/tour.dart';
import 'grew.dart';
import 'match_screen.dart';
import 'name.dart';
import 'save.dart';
import 'schedule.dart';
import 'shop.dart';
import 'spend.dart';
import 'text.dart';
import 'theme.dart';
import 'waza.dart';
import 'wrap.dart';

/// 人生の画面。ホーム（大会までの月）→ 大会の月 → 最後の3ホール → 大会のあと → ホーム。下の5つの札は、試合の外ならいつでも開ける。
class LifeScreen extends StatefulWidget {
  const LifeScreen(this.life, {super.key, this.beat = 0, this.tab = 0, this.pick});
  final Life life;

  /// 会話の何番目から見せるか（画面の絵を撮るとき用）。
  final int beat;

  /// はじめに開く札と、選びかけの過ごし方（画面の絵を撮るとき用）。
  final int tab;
  final Act? pick;

  @override
  State<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends State<LifeScreen> {
  Life get life => widget.life;

  /// 会話の何番目か。次の場面へ進むと、はじめに戻る。
  late int _beat = widget.beat;

  /// 開いている札。[tabTexts] の番号。
  late int _tab = widget.tab;

  /// ホームで選びかけの過ごし方。練習は分野を、技は1つを、このあと選ぶ。
  late Act? _pick = widget.pick;

  /// 大会の回り方。選ばなければ、キャディのすすめ。
  Power? _plan;

  /// 画面が入れ替わる間は受け取らない（続けて押すと、次の画面の選択肢を、読まないまま選んでしまう）。
  Timer? _wait;
  void _hold() => _wait = Timer(const Duration(milliseconds: 350), () {});

  /// 大会の前の2枚（大会の月と、最後の3ホールの前の順位表）にいるあいだに、試合のページを裏で開いておく。
  Timer? _warm;
  void _warmUp() {
    _warm?.cancel();
    _warm = null;
    if (life.step != Step.home && life.step != Step.board) return MatchScreen.cool();
    if (WebViewPlatform.instance != null) _warm = Timer(const Duration(milliseconds: 600), () => MatchScreen.warm(life)); // 画面が入れ替わる動きが終わってから
  }

  @override
  void initState() {
    super.initState();
    _warmUp();
  }

  Object get _key => (life.year, life.age, life.leg, life.slot, life.step, life.past, life.told);

  void _do(VoidCallback act) {
    if (_wait?.isActive ?? false) return;
    final before = _key;
    setState(() {
      act();
      _beat = 0;
      _pick = null;
      if (life.step != Step.home) _plan = null;
    });
    if (_key != before) _hold();
    _warmUp();
    Save.update(life);
  }

  /// 会話を [to] まで進める。最後の1つでは、押すものが選択肢に替わる。
  void _tell(int to, bool last) {
    setState(() => _beat = to);
    if (last) _hold();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _warm?.cancel();
    MatchScreen.cool();
    super.dispose();
  }

  Future<void> _play() async {
    _warm?.cancel();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(life)));
    if (!mounted) return;
    setState(() {});
    _warmUp();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          StatusBar(
            [
              ageLabel(life.age),
              if (life.step == Step.month || life.step == Step.daily) monthLabel(life.months[life.slot]) else if (!const [Step.end, Step.tale, Step.draft].contains(life.step)) ...[monthLabel(cupMonthOf(life)), cupName(life)],
              if (life.step == Step.month || life.step == Step.daily) life.tour && life.places.isNotEmpty ? '$rankHeading ${rankLabel(life.money)}' : life.tour ? tierNames[life.tier] : schoolLabel(life.age),
              if (life.step == Step.month || life.step == Step.daily) yen(life.cash),
              if (const [Step.end, Step.tale, Step.draft].contains(life.step)) life.name,
            ],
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
                key: ValueKey((_key, _tab, _pick)),
                child: _tabbed && _tab > 0 ? _views[_tab - 1]() : switch (life.step) {
                  Step.month => _month(),
                  Step.daily => _daily(),
                  Step.home => _home(),
                  Step.board => _board(),
                  Step.result => _result(),
                  Step.tale => _tale(),
                  Step.end => _end(),
                  Step.draft => _draft(),
                },
              ),
            ),
          ),
          if (_tabbed) _tabs(),
        ]),
      );

  /// 札を出す所。会話と、順位表のあいだは出さない。
  bool get _tabbed => const [Step.month, Step.daily, Step.home, Step.result].contains(life.step);
  late final _views = <Widget Function()>[() => AbilityView(life, kit: _kit()), () => ShopView(life, changed: () => setState(() {})), () => ScheduleView(life, changed: _replan), () => CareerView(life)];

  Widget _tabs() => DecoratedBox(
        decoration: const BoxDecoration(color: card, border: Border(top: BorderSide(color: line))),
        child: SafeArea(
          top: false,
          child: Row(children: [
            for (final (i, t) in tabTexts.indexed)
              if (i != 2 || life.opens(Guide.shop))
              Expanded(
                child: Semantics(
                  selected: i == _tab,
                  child: InkWell(
                    onTap: () => _open(tab: i),
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(border: Border(top: BorderSide(width: 3, color: i == _tab ? turf : Colors.transparent))),
                      child: Text(t, style: bold(15, i == _tab ? turf : sub)),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );

  /// 上に絵と文、下に押すもの。空いた分は絵が広がる。文が入りきらない端末では、上だけが動く。
  Widget _page(String art, List<Widget> body, List<Widget> actions, {double height = .32, Widget? over}) => LayoutBuilder(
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
                      if (over != null) Positioned(right: 14, bottom: 0, child: over),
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
            bottom: !_tabbed,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, _tabbed ? 10 : 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: actions),
            ),
          ),
        ]),
      );

  /// 会話。1つずつ、話す人の顔と一緒に出す。[last] は、最後まで読んだあとに押すもの。
  Widget _talk(String art, String head, String text, List<Widget> last) {
    final beats = beatsOf(text), i = min(_beat, beats.length - 1);
    final (who, line) = beats[i];
    return _page(art, height: .2, [
      Text(head, style: title(24)),
      const Rule(),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: ConstrainedBox(
          key: ValueKey(i),
          constraints: const BoxConstraints(minHeight: 146),
          child: who == null
              ? Align(alignment: Alignment.topLeft, child: Text(line, style: const TextStyle(fontSize: 17, color: ink, height: 1.6)))
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset(artPath(artOf(faceOf(who, life), life.female)), width: 112, height: 112, excludeFromSemantics: true)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(who == faces.keys.first ? life.given : who, style: bold(14, turf)),
                      const SizedBox(height: 2),
                      Text(line, style: bold(19)),
                    ]),
                  ),
                ]),
        ),
      ),
    ], [
      if (i == beats.length - 1)
        ...last
      else
        Row(spacing: 8, children: [
          TextButton(onPressed: () => _tell(beats.length - 1, true), child: Text(skipLabel, style: bold(15, turf))),
          Expanded(child: FilledButton(onPressed: () => _tell(_beat + 1, i == beats.length - 2), child: const Text(continueLabel))),
        ]),
    ]);
  }

  Widget _tale() {
    final (head, art, text) = taleOf(life)!;
    return _talk(art, head, text, [FilledButton(onPressed: () => _do(life.leaveTale), child: const Text(continueLabel))]);
  }

  /// 日程を替えた。
  void _replan() {
    setState(() {});
    Save.update(life);
  }

  /// 年の初め。戦う場所と、出る大会を決める。
  Widget _draft() => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 8), children: [
            Text(draftTitle(life.age), style: title(28)),
            const Rule(),
            Text(draftNews(life), style: bold(15)),
            Text('$worldHeading ${worldLabel(life.worldRank)}', style: bold(14, navy)),
            ..._digest(),
            const SizedBox(height: 8),
            if (life.tiersOpen.length > 1) ...[
              Text(tierHeading, style: bold(16)),
              const SizedBox(height: 4),
              Row(spacing: 8, children: [
                for (final t in life.tiersOpen)
                  Expanded(
                    child: Panel(
                      selected: t == life.tier,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                      onTap: () {
                        life.setTier(t);
                        _replan();
                      },
                      child: Center(child: Text(tierNames[t], style: bold(16, navy))),
                    ),
                  ),
              ]),
              const SizedBox(height: 4),
            ],
            Text('${tierNames[life.tier]}：${tierNotes[life.tier]}', style: small.copyWith(color: ink)),
            const Text(draftHow, style: small),
            const SizedBox(height: 8),
            PlanList(life, changed: _replan),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
              PlanLoad(life),
              Row(children: [
                TextButton(
                  onPressed: () {
                    life.setTier(life.tier);
                    _replan();
                  },
                  child: Text(draftAuto, style: bold(15, turf)),
                ),
                Expanded(child: FilledButton(onPressed: () => _do(life.depart), child: const Text(draftGo))),
              ]),
            ]),
          ),
        ),
      ]);

  /// 任せて終わった大会の成績。
  List<Widget> _digest() => [
        if (life.digest.isNotEmpty) ...[
          const Text(digestHeading, style: small),
          for (final r in [for (final i in life.digest) life.results[i]])
            Row(children: [
              Expanded(child: Text(cupNameOf(life, 0, r), style: bold(13))),
              Text(r[0] == missedCut ? missedHeadline : placeLabel(Life.placeOf(r)), style: bold(13, Life.wonOf(r) ? gold : ink)),
              SizedBox(width: 92, child: Text(yen(life.prizeOf(r)), textAlign: TextAlign.right, style: small)),
            ]),
          const SizedBox(height: 4),
        ],
      ];

  Widget _tired() => Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$tiredHeading ', style: small),
        for (var i = 0; i < Life.tiredMax; i++) Icon(i < life.tired ? Icons.circle : Icons.circle_outlined, size: 14, color: i < life.tired ? clay : sub),
      ]);

  /// ホーム。次の大会までの月ごとに、過ごし方を1つ選ぶ。
  Widget _month() => _pick == Act.trust ? _trust() : _hub();

  Widget _hub() {
    // これから出る大会。任せた大会は、先に終わっていく
    final ahead = life.tour ? life.ahead : life.leg, c = life.tour ? life.cupAt(ahead) : null, foe = c?.foe ?? life.foe;
    final (won, lost) = life.duel(foe);
    final tiny = MediaQuery.sizeOf(context).height < 600;
    final slim = _short && (life.talks.isNotEmpty || life.guide != null); // 案内があるあいだは札を1行にして、次の大会を隠さない
    return _page('home', height: _short ? .2 : .26, over: GestureDetector(onTap: () => _open(tab: 1), child: Hexagon(life, size: _short ? 118 : 148)), [
      Panel(
        onTap: () => setState(() => _tab = 3),
        padding: const EdgeInsets.fromLTRB(14, 7, 10, 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$nextCupHeading　${cupIn(c == null ? cupMonthOf(life) : legMonth(life, ahead))}${c == null ? '' : '　${planTags[life.plans.elementAtOrNull(ahead) ?? self]}'}', style: small),
              Text(c == null ? cupName(life) : cupTitle(life, c), style: title(20)),
              Text('${placeNames[c?.course ?? life.course]}・${skyLabel(c?.sky ?? life.sky)}', style: bold(13, turf)),
              Text('$foeHeading ${foe == 0 ? life.foeName : foeNames[foe]}（${duelLabel(won, lost)}）', style: small.copyWith(color: ink)),
            ]),
          ),
          Portrait(_faceOf(foe), size: 54),
        ]),
      ),
      const SizedBox(height: 7),
      Row(spacing: 6, children: [
        for (final (i, m) in [...life.months, c == null ? cupMonthOf(life) : legMonth(life, ahead)].indexed)
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 3),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: i == life.slot ? turf : i < life.slot ? leaf : card, borderRadius: BorderRadius.circular(9), border: Border.all(color: i == life.slot ? turf : i == life.months.length ? gold : line)),
              child: Text(i == life.months.length ? cupIn(m) + cupMark : monthLabel(m), style: bold(13, i == life.slot ? Colors.white : i == life.months.length ? gold : sub)),
            ),
          ),
      ]),
      const SizedBox(height: 7),
      ..._digest(),
      if (life.guide case final g? when tiny) _guide(g),
      if (life.deal != null) DealPanel(life, changed: () {}),
      if (life.pts >= 20) PointsPanel(life, changed: () => setState(() {})),
      if (life.pts < 20 || life.did != null) ..._did(),
      if (life.hurt) Text(hurtText, style: bold(14, clay)),
    ], [
      // 来ている話は、背の低い画面でも隠れない所に出す
      if (life.talks.isNotEmpty) DealPanel(life, changed: () => setState(() {})),
      if (life.guide case final g? when !tiny) _guide(g),
      Row(children: [Expanded(child: Text(monthAsk(life.months[life.slot]), style: bold(17))), _tired()]),
      if (life.spent) Text(tiredFull, style: bold(13, clay)),
      for (final a in Act.values)
        // 打ち始めた月は、その練習を終えるまで、ほかのことはできない
        if (a == Act.train || life.range == null && (a != Act.meet || life.asks.isNotEmpty))
          Panel(
            padding: const EdgeInsets.fromLTRB(14, 7, 8, 8),
            onTap: a == Act.meet ? () => _do(life.meet) : () => _open(pick: a),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a == Act.meet ? actMeet(life) : life.range != null ? rangeGo : actTexts[a.index].$1, style: bold(17, navy)),
                  if (!slim) Text(a == Act.meet ? actMeetNote : life.range != null ? rangeLeft : actTexts[a.index].$2, style: small),
                ]),
              ),
              Text(actCosts[a.index], style: bold(13, turf)),
              const Icon(Icons.chevron_right, color: turf),
            ]),
          ),
    ]);
  }

  /// 下の札か、月の過ごし方を開く。案内を押さずに自分で開いた人にも、その案内は済みにする。
  void _open({int? tab, Act? pick}) {
    final g = switch ((tab, pick)) { (1, _) => Guide.flair, (2, _) => Guide.shop, (_, Act.train) => Guide.points, _ => null };
    setState(() {
      _tab = tab ?? _tab;
      if (pick != Act.train) _pick = pick ?? _pick;
      if (g != null && life.opens(g)) life.guided.add(g);
    });
    if (g != null) Save.update(life);
    if (pick == Act.train) _range();
  }

  /// 練習場へ。終えると、月が進んでいる。
  Future<void> _range() async {
    final had = [...life.skills], done = await Navigator.of(context).push(MaterialPageRoute<bool>(builder: (_) => MatchScreen(life, drill: 'near', lesson: true)));
    if (!mounted) return;
    setState(() {});
    if (done == true) await _grew(had);
    if (!mounted) return;
    _hold();
    _warmUp();
  }

  /// 開いたばかりのものへの案内。押すと、その場所が開く。
  Widget _guide(Guide g) => Panel(
        selected: true,
        padding: const EdgeInsets.fromLTRB(14, 7, 8, 8),
        onTap: () {
          switch (g) {
            case Guide.points: _open(pick: Act.train);
            case Guide.shop: _open(tab: 2);
            case Guide.flair: _open(tab: 1);
          }
        },
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(guideTexts[g.index].$1, style: bold(15, navy)),
              // 背の低い画面で、ほかの札もあるときは、上の札が切れないように見出しだけにする
              if (!_short || life.pts < 20 && life.digest.isEmpty && life.deal == null) Text(guideTexts[g.index].$2, style: small),
            ]),
          ),
          const Icon(Icons.chevron_right, color: turf),
        ]),
      );

  /// 前の月にしたことと、伸びたもの。はじめの月は、近ごろの知らせ。
  List<Widget> _did() => [
        if (life.did == null) Text(newsOf(life), style: small.copyWith(color: ink)) else ...[
          Text(didText(life), style: bold(14, gold)),
          if (partsGrew(life) case final t when t.isNotEmpty) Items(t, bold(13, turf)),
          if (life.topUp case final p?) Text(effectGrew(life, p), style: small),
          for (final a in Area.values) if (RankUp.of(life, a)) RankUp(life, a),
          for (final (p, c) in life.reached) Learned(p, c),
          for (final id in life.freshFlair) FlairUp(life, id),
        ],
        const SizedBox(height: 6),
      ];

  Widget _back() => TextButton(onPressed: () => setState(() => _pick = null), child: Text(backLabel, style: bold(15, turf)));

  /// 練習で伸びた能力。このあとすぐ大会へ進むことがあるので、先に見せる。
  Future<void> _grew(List<int> had) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: paper,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
              Text(practiceDone, style: title(24)),
              ...wokeCards(life, life.woke),
              if (life.fresh case final id?) Text(wazaLearned(wazaTexts[id]!.$1, life.waza[id] == 2), style: bold(16, gold)),
              if (grewFrom(life, had) case final t when t.isNotEmpty) Items(t, bold(16, turf)) else const Text(practiceSlow),
              Text('$capHeading　${capLeft(life.room)}', style: small),
              FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(continueLabel)),
            ]),
          ),
        ),
      );

  void _entrust(Area a) {
    final had = [...life.skills];
    _do(() => life.entrust(a));
    _grew(had);
  }

  /// 任せる練習の、分野を1つ。
  Widget _trust() => _page('studio', height: _short ? .1 : .26, [
        Text(trustTitle, style: title(24)),
        const Rule(),
        const Text(trustHow),
        Text('$capHeading　${capLeft(life.room)}', style: bold(13, life.room > 0 ? turf : clay)),
      ], [
        for (final row in [Area.values.take(3), Area.values.skip(3)])
          Row(spacing: 8, children: [
            for (final a in row)
              Expanded(
                child: Panel(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  onTap: () => _entrust(a),
                  child: Column(spacing: 5, children: [Text(areaTexts[a.index], style: bold(15, navy)), GradeBadge(gradeMarks[Life.gradeOf(life.areaOf(a))], Life.gradeOf(life.areaOf(a)), size: 24)]),
                ),
              ),
          ]),
        _back(),
      ]);

  /// 出かけた先の出来事。どの能力が伸びたかは、選んだあとに見せる。
  Widget _daily() {
    final d = life.daily, told = life.told;
    final head = [
      Text(dailyHeading, style: bold(14, turf)),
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
      Items(partsGrew(life), bold(16, gold)),
      if (life.topUp case final p?) Text(effectGrew(life, p), style: small),
    ], [
      FilledButton(onPressed: () => _do(life.leaveDaily), child: const Text(continueLabel)),
    ]);
  }

  /// 持ち物の札。押すと、クラブ・必殺技・技を替えられる。
  Widget _kit() => Panel(
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KitScreen(life)));
          if (mounted) setState(() {});
        },
        padding: const EdgeInsets.fromLTRB(14, 8, 10, 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(kitTitle, style: bold(15, navy))), Text(carryOpen, style: bold(14, turf)), const Icon(Icons.chevron_right, size: 20, color: turf)]),
          for (final (head, names) in [
            (kitClubs, [for (final id in life.use) if (gearOf(id).price > 0) '${life.gearName(id)} ${masteryLabel(life.levelOf(id))}']),
            (flairTitle, [for (final id in life.flair) flairName(id, life.flairLv(id))]),
            (kitUlt, [if (life.ult case final u?) ultTexts[u.index].$1]),
            (kitArts, [for (final w in life.carry) wazaTexts[w]!.$1]),
          ])
            if (names.isNotEmpty)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 52, child: Text(head, style: small)),
                Expanded(child: Items(names, bold(13))),
              ]),
        ]),
      );
  bool get _packed => life.have.length > kitSlots || life.ult != null || life.waza.isNotEmpty || life.flair.isNotEmpty;

  /// 相手の顔。2代目からの親と、引退の年の氷室は、年を重ねた絵。
  String get _foeArt => _faceOf(life.foe);
  String _faceOf(int foe) => foe == 0 && life.gen > 1 ? (life.mother ? 'elder_f' : 'elder') : foe == rivalFoe && life.age > 42 && !life.female ? 'rival_old' : artOf(foeArts[foe], life.female);

  /// 背の低い iPhone（SE など）。絵を低くして、文を見せる。
  bool get _short => MediaQuery.sizeOf(context).height < 740;

  /// 大会の月。相手・持ち物・回り方・出るかを、この1枚で決める。
  Widget _home() {
    final foe = life.foe, plan = _plan ?? (life.direct ? Power.pow : life.advice);
    final (won, lost) = life.duel(foe);
    return _page(placeArts[life.course], height: _short ? .08 : .14, [
      Text(cupName(life), style: title(24)),
      Items('${placeNames[life.course]}・${skyLabel(life.sky)}${life.year > 0 ? '　${cupLength(life.dayCount)}' : ''}'.split('　'), bold(13, turf)),
      Text(cupNote(life), style: bold(14)),
      if (!life.isStory) Text(cupStake(life), style: bold(13, gold)),
      const Rule(),
      ..._digest(),
      BookLine(life),
      if (life.did != null) ..._did(),
      if (life.rested && life.card.isEmpty) Text(restedText, style: bold(13, turf)),
      if (life.isStory && life.year > 10 && !life.seat && life.card.isEmpty) Text(noSeatText, style: bold(13, clay)),
      if (life.tiring && life.card.isEmpty) Text(tiringText(life.tired), style: bold(13, life.tired >= Life.tiredMax ? clay : turf)),
      if (life.hurt) Text(hurtText, style: bold(13, clay)),
      const SizedBox(height: 4),
      Panel(
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
        child: Row(children: [
          Portrait(_foeArt, size: 54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(text: '${life.foeName}　', style: bold(16), children: [TextSpan(text: duelLabel(won, lost), style: small)])),
              Text(weakText(life), style: bold(13, turf)),
              if (foeFormText(life) case final t when t.isNotEmpty) Text(t, style: bold(13, life.foeForm > 0 ? clay : turf)) else if (life.mended > 0) Text(mendText, style: bold(13, clay)) else if (life.counter != null) Text(counterTexts[life.style!.index], style: bold(13, clay)) else if (life.heat > 1) Text(foeHot, style: bold(13, clay)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 7),
      if (life.deal != null) DealPanel(life, changed: () {}),
      if (_packed) _kit(),
      if (!life.direct) ...[
        const SizedBox(height: 9),
        Text(planTitle, style: bold(16)),
        // 遊び方の説明は、はじめの2回だけ
        if (life.gen == 1 && life.results.length < 3) const Text(planText, style: small),
        const SizedBox(height: 5),
        Row(spacing: 7, children: [
          for (final p in Power.values)
            Expanded(
              child: Panel(
                selected: p == plan,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                onTap: () => setState(() => _plan = p),
                child: Column(children: [
                  FittedBox(fit: BoxFit.scaleDown, child: Text(planShort[p.index], style: bold(15, navy))),
                  Text(life.suit == p ? planFits : life.style == p ? planStyle : gradeMarks[Life.gradeOf(life.score(p))], style: bold(12, life.suit == p || life.style == p ? gold : sub)),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 5),
        Text('${planTexts[plan.index].$1}。${planTexts[plan.index].$2}', style: small.copyWith(color: ink)),
        Text(adviceText(life), style: bold(14, turf)),
        if (taskTexts[life.task] case final t?) Text('$taskHeading　$t', style: bold(13, gold)),
      ],
    ], [
      FilledButton(onPressed: life.direct ? _play : () => _do(() => life.go(plan)), child: Text(life.midway ? resumeCup(life.card.length) : life.tour ? goSelf : goCup)),
      // プロの大会は、任せることも、出ないこともできる（節目の大会は、出る）
      if (life.tour && life.card.isEmpty)
        Row(spacing: 8, children: [
          if (!life.isStory) Expanded(child: OutlinedButton(onPressed: () => _do(life.skip), child: _way(passLabel, passNote))),
          Expanded(
            child: OutlinedButton(
              onPressed: () => _do(() {
                life.auto();
                Save.keep(() => Save.records.cup(life, null));
              }),
              child: _way(autoLabel, autoNote),
            ),
          ),
        ]),
    ]);
  }

  Widget _way(String name, String note) => Column(mainAxisSize: MainAxisSize.min, children: [Text(name, style: bold(15, turf)), Text(note, style: small.copyWith(height: 1.2))]);

  /// 最後の3ホールの前の順位表。上の人と、自分のまわりだけ。
  Widget _board() {
    final all = life.board, me = life.start[0], place = life.rankIn(all, 0), cut = life.cut, at = all.indexWhere((e) => e.$1 == 0);
    final show = [for (final (k, e) in all.indexed) if (k < (cut == null ? 6 : 2) || (k - at).abs() < 2 || e.$1 == 1) e];
    return _page(placeArts[life.course], height: .16, [
      Text('${cupName(life)}　${boardTitle(life)}', style: bold(15, turf)),
      Text(totalLabel(me), style: title(32)),
      const Rule(),
      Text(cut == null ? gapText(place, me, all.firstWhere((e) => e.$1 != 0).$2) : cutText(me, cut), style: bold(17, cut == null ? ink : clay)),
      const SizedBox(height: 10),
      Row(children: [
        for (final (d, n) in life.rounds[0].indexed)
          Expanded(
            child: Column(children: [
              Text(dayHeads[d], style: small),
              Text(scoreOf(n), style: bold(20)),
            ]),
          ),
      ]),
      const Text(untilHole, style: small, textAlign: TextAlign.right),
      const SizedBox(height: 8),
      Panel(
        child: Column(children: [
          for (final (i, n) in show) _line(i, n, life.rankIn(all, i)),
        ]),
      ),
    ], [
      FilledButton(onPressed: _play, child: Text(life.midway ? resumeCup(life.card.length) : cut == null ? goLast : goCutHoles)),
    ]);
  }

  /// 順位表の1行。
  Widget _line(int i, int n, int? rank) => ColoredBox(
        color: i == 0 ? leaf : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
          child: Row(children: [
            SizedBox(width: 52, child: Text(rank == null ? '' : placeLabel(rank), style: small)),
            Expanded(child: Text(i == 0 ? youLabel : i == 1 ? life.foeName : life.rivals[i - 2], style: bold(16, i == 1 ? clay : ink))),
            Text(scoreOf(n), style: bold(17)),
          ]),
        ),
      );

  /// 大会を終えたあとの順位表。上の3人と、自分のまわりと、相手。
  Widget _finals() {
    final all = life.finals, at = all.indexWhere((e) => e.$1 == 0);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text(finalsHeading, style: small),
        for (final (k, (i, n, rank)) in all.indexed)
          if (k < 3 || (k - at).abs() < 2 || i == 1) _line(i, n, rank),
      ]),
    );
  }

  /// この大会の賞金と、賞金の順位がどう動いたか。
  Widget _money() {
    final now = life.money, was = life.moneyWas, won = life.prizeOf(life.results.last);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(prizeHeading, style: bold(15))),
          TweenAnimationBuilder(tween: Tween<double>(begin: 0, end: won.toDouble()), duration: const Duration(milliseconds: 900), builder: (_, v, _) => Text(yen(v.round()), style: bold(20, won > 0 ? gold : sub))),
        ]),
        Align(
          alignment: Alignment.centerRight,
          child: Text([if (Life.netOf(won) < won) netText(Life.netOf(won)), earnedText(life.earned)].join('\n'), textAlign: TextAlign.right, style: small),
        ),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Text(rankHeading, style: bold(15))),
          if (was != now) ...[Text(rankLabel(was), style: bold(16, sub)), const Icon(Icons.arrow_right_alt, color: gold)],
          Text(rankLabel(now), style: bold(20, now <= life.seatLine ? turf : clay)),
        ]),
        const SizedBox(height: 6),
        TweenAnimationBuilder(
          tween: Tween<double>(begin: was.toDouble(), end: now.toDouble()),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeInOut,
          builder: (context, v, _) => CustomPaint(size: const Size(double.infinity, 40), painter: _RankLine(v, life.seatLine, DefaultTextStyle.of(context).style)),
        ),
        if (!life.finale) Text(moneyText(life), style: small),
        const SizedBox(height: 4),
        Row(children: [Expanded(child: Text(worldHeading, style: bold(15))), Text(worldLabel(life.worldRank), style: bold(20, navy))]),
        if (life.tier == 1) Text(peersLine(life.peersIn(life.age)), style: small.copyWith(color: ink)),
      ]),
    );
  }

  Widget _result() {
    final r = life.results.last, champion = Life.championOf(r), won = champion == 0, y = life.now, after = afterOf(life, champion);
    return _page(!life.isStory ? placeArts[life.course] : won ? y.after.$1 : y.after.$2, height: .14, [
      Row(children: [
        if (won || Life.placeOf(r) == 2) ...[
          Image.asset(artPath(won ? 'cup_gold' : 'cup_silver'), height: 76, excludeFromSemantics: true),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(cupName(life), style: bold(16, turf)),
            Text(won ? wonHeadline(life.year) : y.field == null ? lostHeadline : r[0] == missedCut ? missedHeadline : placeLabel(Life.placeOf(r)), style: title(36, won ? gold : ink)),
          ]),
        ),
      ]),
      const Rule(),
      if (life.finals.isEmpty) Text(life.start.isEmpty ? scoreLine(r[0], r[1], life.foeName) : totalLine(r[0], r[1], life.foeName), style: bold(17)),
      if (champion > 1) Text(championLabel(life.rivals[champion - 2]), style: small),
      const SizedBox(height: 8),
      Text(after),
      const SizedBox(height: 10),
      if (life.finals.isNotEmpty) ...[_finals(), const SizedBox(height: 8)],
      if (life.tour) ...[_money(), const SizedBox(height: 8)],
      if (life.paid > 0) ...[Panel(selected: true, child: Text(dealPaid(life.paid), style: bold(16, gold))), const SizedBox(height: 8)],
      if (life.earnedPts > 0) ...[
        Panel(child: Row(children: [Expanded(child: Text(cupPtsHeading, style: bold(15))), Text(ptsText(life.earnedPts), style: bold(20, gold))])),
        const SizedBox(height: 8),
        if (life.pts > 0) ...[PointsPanel(life, changed: () => setState(() {})), const SizedBox(height: 8)],
      ],
      GrewPanel(life),
      const SizedBox(height: 8),
      if (Life.autoOf(r)) const Text(autoDone, style: small) else _review(),
    ], [
      FilledButton(onPressed: () => _do(life.leaveResult), child: Text(life.finale || Life.wonOf(r) ? continueLabel : goHome)),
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
              if (i == 0) cell(playedHoles(life)[k], small) else cell(c[i - 1], bold(15, c[i - 1] < c[2 - i] ? gold : ink)),
          ]),
        const SizedBox(height: 6),
        Text(turnText(life), style: bold(14)),
        Text(slipText(life.slips), style: small),
        if (life.miss case final d? when d < 5) Text(missText(life, d), style: small),
        if (!life.finale) Text('$taskNextHeading　${taskTexts[life.task]}', style: bold(15, gold)),
      ]),
    );
  }

  Widget _end() {
    final (won, lost) = life.duel(rivalFoe);
    final wins = life.results.where(Life.wonOf).length;
    return _page('heir', [
      Text(endTitle, style: title(28)),
      const Rule(),
      Text(titleOf(life), style: title(24, gold)),
      const SizedBox(height: 8),
      Text(say(endText(wins, won, lost), life)),
      const SizedBox(height: 12),
      for (final t in [endWins(wins, life.results.length), endRival(won, lost), endPerfect(life.perfect, life.shots), if (life.seasons.isNotEmpty) endTour(life.results.where((r) => r.length > 6 && r[6] > 19 && Life.wonOf(r)).length, [life.worldRank, for (final s in life.seasons) if (s.world > 0) s.world].reduce(min)), if (life.majorWins.values.any((n) => n > 0)) endMajors(life.majorWins.values.fold(0, (a, n) => a + n), life.majorWins.values.where((n) => n > 0).length)]) Text(t, style: bold(16)),
      const SizedBox(height: 14),
      Text(careerHeading, style: title(20)),
      const Rule(),
      ...careerRows(life),
      if (life.gen > 1) ...[const SizedBox(height: 14), FamilyLines(life)],
    ], [
      FilledButton(onPressed: () => _next(NameScreen(parent: life)), child: const Text(endHeir)),
      TextButton(onPressed: () => _next(const NameScreen()), child: Text(endAgain, style: bold(15, turf))),
    ]);
  }

  /// 新しい人生では、名前を決めるまで、この人生が残っている。
  void _next(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

/// 賞金の順位を、左（下の順位）から右（1位）への1本の線で。来年の権利が残る順位に印。
class _RankLine extends CustomPainter {
  _RankLine(this.at, this.line, this.font);
  final double at;
  final int line;
  final TextStyle font;

  @override
  void paint(Canvas c, Size s) {
    double x(num rank) => 8 + (s.width - 16) * (1 - (rank.clamp(1, 100) - 1) / 99);
    void bar(double to, Color color) => c.drawRRect(RRect.fromLTRBR(8, 6, to, 14, const Radius.circular(4)), Paint()..color = color);
    bar(s.width - 8, const Color(0xffe9e2cd));
    bar(max(16, x(at)), at <= line ? turf : clay);
    for (final n in [line]) {
      c.drawLine(Offset(x(n), 2), Offset(x(n), 18), Paint()..color = ink..strokeWidth = 2);
      final t = TextPainter(text: TextSpan(text: rankLabel(n), style: font.merge(small)), textDirection: TextDirection.ltr)..layout();
      t.paint(c, Offset(x(n) - t.width / 2, 20));
    }
    c
      ..drawCircle(Offset(x(at), 10), 8, Paint()..color = Colors.white)
      ..drawCircle(Offset(x(at), 10), 6, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(_RankLine o) => o.at != at;
}
