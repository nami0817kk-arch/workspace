import 'package:flutter/material.dart';

import 'game/life.dart';
import 'save.dart';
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

/// 大会へ持っていく技を選ぶ。
class WazaScreen extends StatefulWidget {
  const WazaScreen(this.life, {super.key});
  final Life life;

  @override
  State<WazaScreen> createState() => _WazaScreenState();
}

class _WazaScreenState extends State<WazaScreen> {
  @override
  Widget build(BuildContext context) {
    final life = widget.life, left = Life.carryMax - life.carry.length;
    return PageFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 8), children: [
              Text(carryTitle, style: title(28)),
              const Rule(),
              const Text(carryText),
              Text(carryLeft(left), style: bold(15, left > 0 ? turf : clay)),
              const SizedBox(height: 10),
              for (final w in wazas)
                if (life.waza[w] case final n?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      selected: life.carry.contains(w),
                      onTap: () {
                        setState(() => life.toggle(w));
                        Save.update(life);
                      },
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
