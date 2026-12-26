import 'package:flutter/material.dart' hide Step;

import 'game/life.dart';
import 'grew.dart';
import 'match_screen.dart';
import 'name.dart';
import 'save.dart';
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
            [ageLabel(life.age), schoolLabel(life.age), life.name],
            end: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(backLabel, style: bold(15, Colors.white))),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(
                key: ValueKey((life.year, life.step)),
                child: switch (life.step) {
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

  /// 上に絵と文、下に押すもの。文が入りきらない端末では、上だけが動く。
  Widget _page(String art, List<Widget> body, List<Widget> actions, {double height = .32}) => LayoutBuilder(
        builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ListView(padding: EdgeInsets.zero, children: [
              ArtHeader(artOf(art, life.female), height: (box.maxHeight * height).clamp(80, 380)),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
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

  Widget _scene() {
    final s = scenes[life.year];
    return _page(life.now.art, [
      Text(s.title, style: title(26)),
      const SizedBox(height: 6),
      Text(say(s.text, life.female)),
    ], [
      for (final (i, c) in s.choices.indexed)
        Panel(
          onTap: () => _do(() => life.choose(i)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(say(c.say, life.female), style: bold(16, navy)),
            Text(powerUp(powerTexts[c.power.index].$1), style: small),
          ]),
        ),
    ]);
  }

  Widget _powers() => Row(children: [
        for (final p in Power.values) ...[
          if (p.index > 0) const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(powerTexts[p.index].$1, style: small)),
                Text('${gradeMarks[Life.gradeOf(life.score(p))]} ${life.score(p)}', style: bold(16)),
              ]),
              const SizedBox(height: 3),
              Meter(life.score(p)),
            ]),
          ),
        ],
      ]);

  Widget _home() {
    final foe = life.now.foe;
    final (won, lost) = life.duel(foe);
    return _page(placeArts[life.now.holes.first ~/ 3], height: life.grew != null && Learned.at(life.grown[life.grew!.index]) ? .1 : .24, [
      Text(cupNames[life.year], style: title(24)),
      Text('${placeNames[life.now.holes.first ~/ 3]}　${skyLabel(life.now.sky)}', style: bold(14, turf)),
      const SizedBox(height: 4),
      Text(say(scenes[life.year].choices[life.said].after, life.female)),
      const SizedBox(height: 10),
      Row(children: [
        Portrait(artOf(foeArts[foe], life.female)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$foeHeading　${foeNames[foe]}', style: bold(17)),
            Text(duelLabel(won, lost), style: small),
          ]),
        ),
      ]),
      const SizedBox(height: 10),
      if (life.grew case final p?) ...[Learned(p, life.grown[p.index]), GrewLine(life, p), const SizedBox(height: 8)],
      _powers(),
      const SizedBox(height: 4),
      if (life.grew != Power.pow) Text(driveLabel(life.drive), style: small),
    ], [
      if (life.have.length > 3) const Text(clubsHint, style: small),
      for (var slot = 0; slot < 3; slot++) _club(slot),
      if (life.ult case final u?) _ult(u),
      FilledButton(onPressed: _play, child: Text(life.card.isEmpty ? goCup : resumeCup(life.card.length))),
    ]);
  }

  Widget _club(int slot) {
    final g = gearOf(life.use[slot]), more = life.have.where((id) => gearOf(id).slot == slot).length > 1;
    return _pick(g.name, g.note, more ? () => life.swap(slot) : null);
  }

  Widget _ult(Power u) => _pick(ultLabel(ultTexts[u.index].$1), ultHow, Power.values.where(life.knows).length > 1 ? life.swapUlt : null);

  Widget _pick(String name, String note, VoidCallback? swap) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        onTap: swap == null ? null : () => _do(swap),
        child: Row(children: [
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
    final r = life.results.last, champion = Life.championOf(r), won = champion == 0, y = life.now, after = cupAfter[life.year];
    return _page(won ? y.after.$1 : y.after.$2, height: .42, [
      Text(cupNames[life.year], style: small),
      Text(won ? wonHeadline(life.year) : y.field == null ? lostHeadline : placeLabel(Life.placeOf(r)), style: title(34, won ? gold : ink)),
      Text(scoreLine(r[0], r[1], foeNames[y.foe]), style: bold(16)),
      if (champion > 1) Text(championLabel(rivalsOf(life.year)[champion - 2]), style: small),
      const SizedBox(height: 10),
      Text(say(won ? after.$1 : champion == 1 ? after.$2 : cupOther[life.year], life.female)),
    ], [
      FilledButton(onPressed: () => _do(life.leaveResult), child: const Text(continueLabel)),
    ]);
  }

  Widget _gift() => _page('studio', [
        Text(giftTitle, style: title(26)),
        const Text(giftText),
      ], [
        for (final id in life.gifts)
          Panel(
            onTap: () => _do(() => life.take(id)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tag(slotLabels[gearOf(id).slot], turf),
              const SizedBox(height: 4),
              Text(gearOf(id).name, style: bold(18, navy)),
              Text(gearOf(id).note, style: small),
            ]),
          ),
      ]);

  Widget _grow() {
    final p = life.grew!;
    return _page('spring', height: .2, [
      Text(growTitle(powerTexts[p.index].$1), style: title(28, gold)),
      const SizedBox(height: 6),
      GrewView(life, p),
      const SizedBox(height: 8),
      GrewLine(life, p),
      Learned(p, life.grown[p.index]),
      const SizedBox(height: 10),
      const Text(growText, style: small),
      for (final q in Power.values)
        Row(children: [
          Expanded(child: Text(dayTexts[q.index], style: q == p ? bold(16) : small)),
          Text(times(life.day[q.index]), style: q == p ? bold(16) : small),
        ]),
    ], [
      FilledButton(onPressed: () => _do(life.leaveGrow), child: const Text(continueLabel)),
    ]);
  }

  Widget _end() {
    final (won, lost) = life.duel(rivalFoe);
    return _page('grad', [
      Text(endTitle, style: title(28)),
      const SizedBox(height: 6),
      Text(endText(life.results.where(Life.wonOf).length, won, lost)),
      const SizedBox(height: 12),
      for (final t in [endWins(life.results.where(Life.wonOf).length, life.results.length), endRival(won, lost), endPerfect(life.perfect, life.shots)])
        Text(t, style: bold(16)),
      const SizedBox(height: 10),
      const Text(endNext, style: small),
    ], [
      FilledButton(
        onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const NameScreen())),
        child: const Text(endAgain),
      ),
    ]);
  }
}
