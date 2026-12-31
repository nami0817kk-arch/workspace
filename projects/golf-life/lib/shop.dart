import 'package:flutter/material.dart' hide Text;

import 'game/gear.dart';
import 'game/life.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 物の1行。絵・名前・熟練度・説明。店と持ち物と、子にゆずる画面で使う。
class GearLine extends StatelessWidget {
  const GearLine(this.life, this.id, {super.key, this.end});
  final Life life;
  final String id;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final g = gearOf(id), own = life.have.contains(id), tool = g.slot == toolSlot, lv = life.levelOf(id);
    return Row(children: [
      Mark(markOf(g.slot), size: 38),
      const SizedBox(width: 11),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(life.gearName(id), style: bold(16, navy)),
            if (life.nicks.containsKey(id)) Text(g.name, style: small),
            if (own && !tool) Tag(masteryLabel(lv), lv >= masteryMax ? gold : turf),
          ]),
          Text(gearNote(g), style: small),
          if (g.up.isNotEmpty) Text(masteryTop(gearTexts[id]!.$3), style: small.copyWith(fontSize: 12, color: lv >= masteryMax ? gold : turf)),
          if (own && !tool && g.price > 0) Text(masteryNext(shotsLeft(g, life.used[id] ?? 0)), style: small.copyWith(fontSize: 12)),
          if (life.feats[id] case final f? when own) Text(gearFeat(g, f), style: bold(12.5, turf)),
          if (life.owners[id] case final o? when own) Text(gearOwners(o), style: small.copyWith(fontSize: 12)),
        ]),
      ),
      ?end,
    ]);
  }
}

/// 「店」の札。賞金で、クラブ・ボール・身につける物・練習道具を買う。コーチと体のケアもここ。
class ShopView extends StatefulWidget {
  const ShopView(this.life, {super.key, required this.changed, this.shelf = 0});
  final Life life;
  final VoidCallback changed;

  /// はじめに開く棚。[slotLabels] の番号で、その次がコーチと体。
  final int shelf;

  @override
  State<ShopView> createState() => _ShopViewState();
}

class _ShopViewState extends State<ShopView> {
  Life get life => widget.life;
  late int _shelf = widget.shelf;
  int? _tier;

  void _do(VoidCallback act) {
    setState(act);
    Save.update(life);
    widget.changed();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        // 所持金と棚の札は、流しても見えたまま
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: Text(shopTitle, style: title(24))),
              Text('$cashHeading　', style: small),
              Text(yen(life.cash), style: bold(20, gold)),
            ]),
            const SizedBox(height: 6),
            for (var row = 0; row < 3; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(spacing: 5, children: [
                  for (final (i, t) in [...slotLabels, shopCoach].indexed)
                    if (i ~/ 3 == row)
                      Expanded(
                        child: Panel(
                          selected: i == _shelf,
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          onTap: () => setState(() => _shelf = i),
                          child: Center(child: FittedBox(child: Text(t, style: bold(13.5, navy)))),
                        ),
                      ),
                ]),
              ),
          ]),
        ),
        Expanded(
          child: ListView(key: ValueKey(_shelf), padding: const EdgeInsets.fromLTRB(16, 2, 16, 16), children: [
            if (!life.tour) const Text(allowanceText, style: small),
            if (_shelf < slotLabels.length) ..._goods() else ..._people(),
          ]),
        ),
      ]);

  List<Widget> _goods() => [
        if (_shelf < toolSlot) const Text(masteryHow, style: small),
        const SizedBox(height: 6),
        for (final g in gears)
          if (g.slot == _shelf) Padding(padding: const EdgeInsets.only(bottom: 8), child: _item(g)),
      ];

  Widget _item(Gear g) {
    final own = life.have.contains(g.id), using = g.slot < kitSlots && life.use[g.slot] == g.id;
    return Panel(
      selected: using,
      padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
      child: GearLine(
        life,
        g.id,
        end: own && (using || g.slot == toolSlot)
            ? Text(using ? usingLabel : ownedLabel, style: bold(12, turf))
            : own
                ? OutlinedButton(onPressed: () => _do(() => life.equip(g.id)), child: Text(useLabel, style: bold(14, turf)))
                : _price(life.costFor(g), () => life.buy(g.id), '${g.name} $buyLabel'),
      ),
    );
  }

  /// 値段と、買うボタン。足りなければ、あといくらか。
  Widget _price(int man, VoidCallback act, String label, [String button = buyLabel]) {
    final short = man - life.cash;
    return SizedBox(
      width: 92,
      child: Column(children: [
        FittedBox(child: Text(yen(man), style: bold(14, short > 0 ? sub : ink))),
        if (short > 0)
          FittedBox(child: Text(cashLeft(short), style: small.copyWith(fontSize: 12)))
        else
          Semantics(
            label: label,
            child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(76, 38), padding: EdgeInsets.zero), onPressed: () => _do(act), child: Text(button, style: bold(15, Colors.white))),
          ),
      ]),
    );
  }

  List<Widget> _people() => [
        Panel(
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(careTitle, style: bold(16, navy)),
                const Text(careNote, style: small),
              ]),
            ),
            if (life.careAt == life.age) Text(careDone, style: bold(12, turf)) else if (life.tired == 0) Text(careFresh, style: bold(12, turf)) else _price(carePrice, life.care, careTitle, careLabel),
          ]),
        ),
        const SizedBox(height: 14),
        Text(coachHeading, style: title(20)),
        const Rule(),
        const Text(coachHow, style: small),
        const SizedBox(height: 6),
        if (life.coach case (final a, final t))
          Panel(selected: true, child: Text(coachNow(a, t), style: bold(15)))
        else
          for (final (i, c) in coaches.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                selected: _tier == i,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(coachNames[i], style: bold(16, navy)),
                        Text(coachNote(i), style: small),
                      ]),
                    ),
                    _tier == i ? Text(yen(c.$1), style: bold(14)) : _price(c.$1, () => _tier = i, coachNames[i], hireLabel),
                  ]),
                  if (_tier == i) ...[
                    const SizedBox(height: 6),
                    Text(coachPick, style: bold(14)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final a in Area.values)
                        Panel(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7), onTap: () => _do(() => life.hire(a, i)), child: Text(areaTexts[a.index], style: bold(14, navy))),
                    ]),
                  ],
                ]),
              ),
            ),
      ];
}
