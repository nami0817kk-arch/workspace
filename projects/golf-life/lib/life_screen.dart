import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide Step;

import 'ability.dart';
import 'game/life.dart';
import 'grew.dart';
import 'match_screen.dart';
import 'name.dart';
import 'save.dart';
import 'schedule.dart';
import 'shelf_screen.dart';
import 'text.dart';
import 'theme.dart';
import 'waza.dart';

/// 1年ずつ進む画面。場面 → 大会の前 → 結果 → クラブ → 力。
class LifeScreen extends StatefulWidget {
  const LifeScreen(this.life, {super.key, this.beat = 0});
  final Life life;

  /// 会話の何番目から見せるか（画面の絵を撮るとき用）。
  final int beat;

  @override
  State<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends State<LifeScreen> {
  Life get life => widget.life;

  /// 会話の何番目か。次の場面へ進むと、はじめに戻る。
  late int _beat = widget.beat;

  /// 画面が入れ替わる間は受け取らない（続けて押すと、次の画面の選択肢を、読まないまま選んでしまう）。
  Timer? _wait;
  void _hold() => _wait = Timer(const Duration(milliseconds: 350), () {});

  Object get _key => (life.year, life.age, life.leg, life.step, life.asked, life.told);

  void _do(VoidCallback act) {
    if (_wait?.isActive ?? false) return;
    final before = _key, was = life.step;
    setState(() {
      act();
      _beat = 0;
    });
    if (_key != before) _hold();
    Save.update(life);
    // プロの年は、体の過ごし方を決める前に、1年の予定を見せる
    if (life.tour && life.step == Step.care && was != Step.care) _next(ScheduleScreen(life));
  }

  /// 会話を [to] まで進める。最後の1つでは、押すものが選択肢に替わる。
  void _tell(int to, bool last) {
    setState(() => _beat = to);
    if (last) _hold();
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  Future<void> _play() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(life)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          StatusBar(
            // 大会の画面では、いつの何の大会かをずっと出す。間の場面は大会より前の話なので、歳と月を出さない
            switch (life.step) {
              Step.season || Step.between => [schoolLabel(life.age), life.name],
              Step.daily || Step.care || Step.train => [schoolLabel(life.age), cupNext(life)],
              Step.end => [ageLabel(life.age), life.name],
              _ => [ageLabel(life.age), monthLabel(cupMonthOf(life)), cupName(life)],
            },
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
                key: ValueKey(_key),
                child: switch (life.step) {
                  Step.season => _season(),
                  Step.between => _between(),
                  Step.daily => _daily(),
                  Step.care => _care(),
                  Step.train => _train(),
                  Step.scene => _scene(),
                  Step.home => _home(),
                  Step.plan => _plan(),
                  Step.board => _board(),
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

  /// 会話。1つずつ、話す人の顔と一緒に出す。[last] は、最後まで読んだあとに押すもの。
  Widget _talk(String art, String head, String text, List<Widget> last, {int from = 0}) {
    final beats = beatsOf(text), i = min(_beat - from, beats.length - 1);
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
          TextButton(onPressed: () => _tell(from + beats.length - 1, true), child: Text(skipLabel, style: bold(15, turf))),
          Expanded(child: FilledButton(onPressed: () => _tell(_beat + 1, i == beats.length - 2), child: const Text(continueLabel))),
        ]),
    ]);
  }

  Widget _between() {
    final (head, art, text) = betweenOf(life)!;
    if (isTalk(text)) return _talk(art, head, text, [FilledButton(onPressed: () => _do(life.leaveBetween), child: const Text(continueLabel))]);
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

  /// 体の過ごし方。疲れと、けがのおそれは、押す前に見せる。
  Widget _care() {
    final yards = life.drive, young = (yards / (1 - life.faded)).round(), full = life.tired >= Life.tiredMax;
    return _page('garden', height: _short ? .1 : .32, [
      Text(careTitle, style: title(28)),
      const Rule(),
      Row(children: [
        Text('$tiredHeading　', style: bold(16)),
        for (var i = 0; i < Life.tiredMax; i++) Padding(padding: const EdgeInsets.only(right: 4), child: Icon(i < life.tired ? Icons.circle : Icons.circle_outlined, size: 18, color: i < life.tired ? clay : sub)),
      ]),
      if (full) Text(tiredFull, style: bold(15, clay)),
      const SizedBox(height: 8),
      Text(careAge(life.age)),
      if (life.faded > 0) Text(careFaded(young - yards), style: bold(15, clay)),
      if (life.sage > 0) Text(careSage((Life.sageRead * life.sage * 100).round(), (Life.sageNear * life.sage * 100).round()), style: bold(15, turf)),
    ], [
      for (final (i, (name, note, cost)) in careTexts.indexed)
        Panel(
          onTap: () => _do(() => life.takeCare(Care.values[i])),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: bold(17, navy)),
                Text(note, style: small),
                if (i == 0 && life.age > 18) const Text(careLater, style: small),
                Text(i == 0 && full ? pushHurts : cost, style: bold(13, i == 0 ? clay : turf)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: turf),
          ]),
        ),
    ]);
  }

  /// 今年みがく技を、3つから1つ。
  Widget _train() => _page('studio', height: _short ? .1 : .32, [
        Text(trainTitle, style: title(28)),
        const Rule(),
        Text(life.care == Care.tune ? trainFast : trainText),
      ], [
        for (final w in life.offers)
          Panel(
            onTap: () => _do(() => life.learn(w)),
            child: Row(children: [
              Expanded(child: WazaLine(w, life.waza.containsKey(w) || life.care == Care.tune ? 2 : 1, tag: life.waza.containsKey(w) ? wazaMore : wazaNew)),
              const Icon(Icons.chevron_right, color: turf),
            ]),
          ),
      ]);

  /// 持っていく技。押すと、入れ替える画面へ。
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
            (kitClubs, [for (final id in life.use) if (life.have.length > 3) gearOf(id).name]),
            (kitUlt, [if (life.ult case final u?) ultTexts[u.index].$1]),
            (kitArts, [for (final w in life.carry) wazaTexts[w]!.$1]),
          ])
            if (names.isNotEmpty)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 52, child: Text(head, style: small)),
                Expanded(child: Text(names.join(separator), style: bold(13))),
              ]),
        ]),
      );
  bool get _packed => life.have.length > 3 || life.ult != null || life.waza.isNotEmpty;

  /// 練習場と、能力の画面への入口。
  Widget _links() => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final (label, screen) in [(practiceLabel, PracticeScreen(life)), (abilityOpen, AbilityScreen(life))])
          TextButton(
            onPressed: () => _next(screen),
            child: Row(mainAxisSize: MainAxisSize.min, children: [Text(label, style: bold(14, turf)), const Icon(Icons.chevron_right, size: 18, color: turf)]),
          ),
      ]);

  String _style() => styleTexts[life.style?.index ?? 3];

  Widget _scene() {
    final s = life.scene, text = sceneText(life);
    final choices = [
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
    ];
    if (isTalk(text)) return _talk(life.now.art, s.title, text, choices);
    return _page(life.now.art, [
      Text(s.title, style: title(28)),
      const Rule(),
      Text(text),
    ], choices);
  }

  /// 相手の顔。2代目からの親と、引退の年の氷室は、年を重ねた絵。
  String get _foeArt => life.foe == 0 && life.gen > 1 ? (life.mother ? 'elder_f' : 'elder') : life.foe == rivalFoe && life.age > 42 && !life.female ? 'rival_old' : artOf(foeArts[life.foe], life.female);

  /// 背の低い iPhone（SE など）。絵を低くして、文を見せる。
  bool get _short => MediaQuery.sizeOf(context).height < 740;

  Widget _home() {
    final foe = life.foe;
    final (won, lost) = life.duel(foe);
    return _page(placeArts[life.course], height: _short ? .1 : .2, [
      Text(cupName(life), style: title(24)),
      Text(cupNote(life), style: bold(15)),
      Text('${placeNames[life.course]}　${skyLabel(life.sky)}', style: bold(14, turf)),
      if (life.year > 0) Text(cupLength(life.dayCount), style: bold(14, turf)),
      const Rule(),
      _calendar(),
      const SizedBox(height: 4),
      if (life.isStory) Text(say(life.scene.choices[life.said].after, life)) else Text(cupStake(life), style: bold(14, gold)),
      if (life.year > 10 && !life.seat && life.card.isEmpty) Text(noSeatText, style: bold(13, clay)),
      if (life.tiring && life.card.isEmpty) Text(tiringText(life.tired), style: bold(14, life.tired >= Life.tiredMax ? clay : turf)),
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
      if (life.grew case final p?) ...[for (final c in Learned.of(life, p)) Learned(p, c), GrewLine(life, p)],
      _links(),
      // 親子の勝負には、作戦の画面が無い
      if (life.direct && _packed) _kit(),
    ], [
      FilledButton(onPressed: life.direct ? _play : () => _do(life.leaveHome), child: Text(life.card.isNotEmpty ? resumeCup(life.card.length) : life.tour ? goSelf : goCup)),
      // プロの大会は、任せることも、出ないこともできる（物語の大会は、出る）
      if (life.tour && life.card.isEmpty)
        Row(spacing: 8, children: [
          if (!life.isStory) Expanded(child: OutlinedButton(onPressed: () => _do(life.skip), child: _way(passLabel, passNote))),
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                _do(life.auto);
                Save.keep(() => Save.records.cup(life, null));
              },
              child: _way(autoLabel, autoNote),
            ),
          ),
        ]),
    ]);
  }

  Widget _way(String name, String note) => Column(mainAxisSize: MainAxisSize.min, children: [Text(name, style: bold(15, turf)), Text(note, style: small.copyWith(height: 1.2))]);

  /// 大会の作戦。力の数字と、コースとの相性を見て選ぶ。キャディのすすめが当たるかは、組んだ年の長さで変わる。
  Widget _plan() => _page(placeArts[life.course], height: .1, [
        Text('${cupName(life)}　${placeNames[life.course]}', style: bold(15, turf)),
        Text(planTitle, style: title(28)),
        const Rule(),
        Text(courseTexts[life.course], style: bold(17)),
        const SizedBox(height: 6),
        // 遊び方の説明は、はじめの2回だけ
        if (life.gen == 1 && life.results.length < 3) const Text(planText),
        if (life.hurt) Text(hurtText, style: bold(14, clay)),
        const SizedBox(height: 10),
        Text(adviceText(life), style: bold(16, turf)),
        Text(caddieNote(life), style: small),
        if (taskTexts[life.task] case final t?) Padding(padding: const EdgeInsets.only(top: 8), child: Text('$taskHeading　$t', style: bold(15, gold))),
        if (life.fresh case final w?) Text(wazaLearned(wazaTexts[w]!.$1, life.waza[w] == 2), style: bold(13, gold)),
      ], [
        if (_packed) _kit(),
        for (final p in Power.values)
          Panel(
            onTap: () => _do(() => life.go(p)),
            child: Row(children: [
              Mark(p.index),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(planTexts[p.index].$1, style: bold(17, navy)),
                  Text(planTexts[p.index].$2, style: small),
                  Text([planSkill(powerTexts[p.index].$1, life.score(p)), if (life.suit == p) planSuits, if (life.style == p) planStyle].join('　'), style: bold(13, life.suit == p || life.style == p ? gold : turf)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: turf),
            ]),
          ),
      ]);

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
      FilledButton(onPressed: _play, child: Text(life.card.isNotEmpty ? resumeCup(life.card.length) : cut == null ? goLast : goCutHoles)),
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
        Align(alignment: Alignment.centerRight, child: Text(earnedText(life.earned), style: small)),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Text(rankHeading, style: bold(15))),
          if (was != now) ...[Text(rankLabel(was), style: bold(16, sub)), const Icon(Icons.arrow_right_alt, color: gold)],
          Text(rankLabel(now), style: bold(20, now <= Life.seatRank ? turf : clay)),
        ]),
        const SizedBox(height: 6),
        TweenAnimationBuilder(
          tween: Tween<double>(begin: was.toDouble(), end: now.toDouble()),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeInOut,
          builder: (context, v, _) => CustomPaint(size: const Size(double.infinity, 40), painter: _RankLine(v, DefaultTextStyle.of(context).style)),
        ),
        if (!life.finale) Text(moneyText(now), style: small),
      ]),
    );
  }

  /// 間の年の、プロの1年ごとの成績。
  Widget _season() {
    final all = life.lately;
    Widget cell(String t, TextStyle s) => Expanded(child: Text(t, textAlign: TextAlign.center, style: s));
    return _page('campus', height: .2, [
      Text(seasonSpan(all.first.age, all.last.age), style: bold(15, turf)),
      Text(seasonTitle, style: title(28)),
      const Rule(),
      Panel(
        child: Column(children: [
          Row(children: [for (final h in seasonHeads) cell(h, small)]),
          for (final s in all) ...[
            const SizedBox(height: 4),
            Row(children: [
              cell(ageLabel(s.age), bold(15)),
              cell('${s.cups}', bold(15)),
              cell('${s.wins}', bold(15, s.wins > 0 ? gold : ink)),
              cell(rankLabel(s.best), bold(15)),
              cell(rankLabel(s.rank), bold(15, s.rank > Life.seatRank ? clay : ink)),
            ]),
            if (!s.seat) const Align(alignment: Alignment.centerRight, child: Text(seasonNoSeat, style: small)),
          ],
        ]),
      ),
      const SizedBox(height: 10),
      Text(seasonNow(life.seat), style: bold(16, life.seat ? gold : clay)),
      const Text(seasonHow, style: small),
    ], [
      FilledButton(onPressed: () => _do(life.leaveSeason), child: const Text(continueLabel)),
    ]);
  }

  /// 1年の大会の並び。今の大会だけ、色が付く。
  Widget _calendar() => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _next(ScheduleScreen(life)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          _months(),
          Padding(padding: const EdgeInsets.only(top: 3), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(scheduleOpen, style: bold(13, turf)), const Icon(Icons.chevron_right, size: 18, color: turf)])),
        ]),
      );
  Widget _months() => Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
        for (final (month, name, now, done) in calendarFor(life))
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(color: now ? turf : card, borderRadius: BorderRadius.circular(9), border: Border.all(color: now ? turf : line)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(children: [
                    Text([monthLabel(month), ?done].join(' '), style: bold(13, now ? Colors.white : done == null ? sub : gold)),
                    Text(name, style: small.copyWith(fontSize: 12, color: now ? Colors.white : sub)),
                  ]),
                ),
              ),
            ),
          ),
      ]);

  Widget _result() {
    final r = life.results.last, champion = Life.championOf(r), won = champion == 0, y = life.now, after = afterOf(life, champion), talk = isTalk(after);
    final leave = FilledButton(onPressed: () => _do(life.leaveResult), child: const Text(continueLabel));
    // 成績を見てから、会話へ
    if (talk && _beat > 0) return _talk(life.finale ? 'snow' : y.art, cupName(life), after, [leave], from: 1);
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
      if (!talk) ...[Text(after), const SizedBox(height: 10)],
      if (life.finals.isNotEmpty) ...[_finals(), const SizedBox(height: 8)],
      if (life.tour) ...[_money(), const SizedBox(height: 8)],
      if (Life.autoOf(r)) const Text(autoDone, style: small) else _review(),
    ], [
      talk ? FilledButton(onPressed: () => setState(() => _beat = 1), child: const Text(continueLabel)) : leave,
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
      else ...[
        for (final q in Power.values) if (RankUp.of(life, q)) RankUp(life, q),
        GrewView(life, p),
      ],
      const SizedBox(height: 8),
      if (life.pushUp > 0) Text(pushedText, style: bold(15, turf)),
      if (life.met case final t?) Text(taskMet(powerTexts[tasks[t]!.index].$1), style: bold(15, gold)),
      if (life.stir == 1) Text(wakeNear(traitTexts[life.trait!.id]!.$3, Life.wakeAt - life.xp), style: bold(13, turf)),
      if (life.met != null || life.stir > 0) const SizedBox(height: 8),
      GrewLine(life, p),
      Text(life.tour ? growOn : growUntil(years[life.next!].age, cupMonth(life.next!, life.female)), style: small),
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
      for (final t in [endWins(wins, life.results.length), endRival(won, lost), endPerfect(life.perfect, life.shots), if (life.seasons.isNotEmpty) endTour(life.seasons.fold(0, (a, s) => a + s.wins), life.seasons.map((s) => s.rank).reduce((a, b) => a < b ? a : b))]) Text(t, style: bold(16)),
      const SizedBox(height: 14),
      Text(careerHeading, style: title(20)),
      const Rule(),
      // 物語の無い大会は、優勝だけを並べる
      for (final (i, r) in life.results.indexed)
        if (r.length < 8 || r[7] == 0 || Life.wonOf(r))
        Row(children: [
          SizedBox(width: 52, child: Text(ageLabel(cupAgeOf(i, r)), style: small)),
          Expanded(child: Text(cupNameOf(life, i, r), style: bold(14))),
          Text(Life.wonOf(r) ? wonHeadline(Life.yearOf(i, r)) : years[Life.yearOf(i, r)].field == null ? lostHeadline : r[0] == missedCut ? missedHeadline : placeLabel(Life.placeOf(r)), style: bold(14, Life.wonOf(r) ? gold : ink)),
        ]),
      if (life.gen > 1) ...[const SizedBox(height: 14), FamilyLines(life)],
    ], [
      FilledButton(onPressed: () => _next(NameScreen(parent: life)), child: const Text(endHeir)),
      TextButton(onPressed: () => _next(const NameScreen()), child: Text(endAgain, style: bold(15, turf))),
    ]);
  }

  /// 新しい人生では、名前を決めるまで、この人生が残っている。
  void _next(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

/// 賞金の順位を、左（下の順位）から右（1位）への1本の線で。50位と30位に印。
class _RankLine extends CustomPainter {
  _RankLine(this.at, this.font);
  final double at;
  final TextStyle font;

  @override
  void paint(Canvas c, Size s) {
    double x(num rank) => 8 + (s.width - 16) * (1 - (rank.clamp(1, 100) - 1) / 99);
    void bar(double to, Color color) => c.drawRRect(RRect.fromLTRBR(8, 6, to, 14, const Radius.circular(4)), Paint()..color = color);
    bar(s.width - 8, const Color(0xffe9e2cd));
    bar(max(16, x(at)), at <= Life.seatRank ? turf : clay);
    for (final n in const [Life.seatRank, Life.finalRank]) {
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
