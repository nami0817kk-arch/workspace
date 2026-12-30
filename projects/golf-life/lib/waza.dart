import 'package:flutter/material.dart';

import 'game/gear.dart';
import 'game/life.dart';
import 'save.dart';
import 'shop.dart';
import 'text.dart';
import 'theme.dart';

/// 技の1行。名前と、[level]（1 覚えた・2 極めた）のときの効き目。
class WazaLine extends StatelessWidget {
  const WazaLine(this.id, this.level, {super.key, this.tag});
  final String id;
  final int level;
  final String? tag;

  /// 種類。[wazas] の並びの、遠くへ4・寄せ3・パット3・心2。
  static int kindOf(String id) => switch (wazas.indexOf(id)) { < 4 => 0, < 7 => 1, < 10 => 2, _ => 3 };

  @override
  Widget build(BuildContext context) {
    final (name, one, two) = wazaTexts[id]!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(spacing: 6, children: [Tag(wazaKinds[kindOf(id)], turf), Tag(tag ?? (level > 1 ? wazaTwo : wazaOne), level > 1 ? gold : navy)]),
      const SizedBox(height: 3),
      Text(name, style: bold(17, navy)),
      Text(level > 1 ? two : one, style: small),
    ]);
  }
}

/// 大会への持ち物。クラブ・必殺技を替えて、持っていく技を選ぶ。
class KitScreen extends StatefulWidget {
  const KitScreen(this.life, {super.key});
  final Life life;

  @override
  State<KitScreen> createState() => _KitScreenState();
}

class _KitScreenState extends State<KitScreen> {
  void _do(VoidCallback act) {
    setState(act);
    Save.update(widget.life);
  }

  Widget _row(Widget line, VoidCallback? open) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onTap: open,
          child: Row(children: [Expanded(child: line), if (open != null) const Icon(Icons.swap_horiz, color: turf)]),
        ),
      );

  /// その枠の、持っている物から選ぶ。
  void _choose(int slot) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .75),
        builder: (sheet) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 18, 16, 28), children: [
          Text(slotLabels[slot], style: title(22)),
          const Rule(),
          for (final id in widget.life.have)
            if (gearOf(id).slot == slot)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  selected: widget.life.use[slot] == id,
                  onTap: () {
                    _do(() => widget.life.equip(id));
                    Navigator.of(sheet).pop();
                  },
                  child: GearLine(widget.life, id),
                ),
              ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final life = widget.life, left = Life.carryMax - life.carry.length;
    return PageFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 8), children: [
              Text(kitTitle, style: title(28)),
              const Rule(),
              Text(kitClubs, style: bold(17)),
              const Text(clubsHint, style: small),
              const SizedBox(height: 6),
              for (final (slot, id) in life.use.indexed)
                if (life.have.where((o) => gearOf(o).slot == slot).length > 1) _row(GearLine(life, id), () => _choose(slot)),
              if (life.ult case final u?) ...[
                const SizedBox(height: 8),
                Text(kitUlt, style: bold(17)),
                const Text(ultHow, style: small),
                const SizedBox(height: 6),
                _row(
                  Row(children: [
                    const Mark(6, size: 36),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ultTexts[u.index].$1, style: bold(16, navy)), Text(life.grown[u.index] >= Life.ultUpAt ? ultTexts[u.index].$3 : ultTexts[u.index].$2, style: small)])),
                  ]),
                  Power.values.where(life.knows).length > 1 ? () => _do(life.swapUlt) : null,
                ),
              ],
              if (life.waza.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(carryTitle, style: bold(17)),
                const Text(carryText, style: small),
                Text(carryLeft(left), style: bold(15, left > 0 ? turf : clay)),
                const SizedBox(height: 6),
              ],
              for (final w in wazas)
                if (life.waza[w] case final n?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      selected: life.carry.contains(w),
                      onTap: () => _do(() => life.toggle(w)),
                      child: Row(children: [
                        Expanded(child: WazaLine(w, n)),
                        Icon(life.carry.contains(w) ? Icons.check_circle : Icons.radio_button_unchecked, color: turf),
                      ]),
                    ),
                  ),
            ]),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(carryDone)),
          ),
        ),
      ]),
    );
  }
}
