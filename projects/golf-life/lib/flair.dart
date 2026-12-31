import 'package:flutter/material.dart' hide Text;

import 'game/flair.dart';
import 'game/life.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 持ち味の札。付けている2つと、めざしているもの。押すと、20個の一覧が開く。
class FlairPanel extends StatelessWidget {
  const FlairPanel(this.life, {super.key, required this.changed});
  final Life life;
  final VoidCallback changed;

  @override
  Widget build(BuildContext context) => Panel(
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FlairScreen(life)));
          changed();
        },
        padding: const EdgeInsets.fromLTRB(14, 9, 10, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(flairTitle, style: title(19, navy))), Text(flairOpen, style: bold(14, turf)), const Icon(Icons.chevron_right, size: 20, color: turf)]),
          for (final id in life.flair) ...[
            Text(flairName(id, life.flairLv(id)), style: bold(15, gold)),
            Text(flairTexts[id]!.$2, style: small),
          ],
          if (life.flair.isEmpty) const Text(flairNone, style: small),
          if (life.aim case final id?) Text(flairAim(life, flairOf(id)), style: bold(13, turf)),
        ]),
      );
}

/// 持ち味の一覧。身についたものは付け外し、まだのものは「めざす」。
class FlairScreen extends StatefulWidget {
  const FlairScreen(this.life, {super.key});
  final Life life;

  @override
  State<FlairScreen> createState() => _FlairScreenState();
}

class _FlairScreenState extends State<FlairScreen> {
  Life get life => widget.life;

  // 開いたときの並びのまま。押しても動かない。身についたものが先で、あとは近い順
  late final _all = () {
    int far(Flair f) => life.flairLv(f.id) > 0 ? life.flairLv(f.id) - 9999 : f.parts.fold(0, (a, p) => a + life.flairLack(f, p));
    return [...flairs]..sort((a, b) => far(a) - far(b));
  }();

  @override
  Widget build(BuildContext context) => PageFrame(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          StatusBar(const [flairTitle], end: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(backLabel, style: bold(15, Colors.white)))),
          Expanded(
            child: ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.paddingOf(context).bottom), children: [
              Text(flairHow, style: small),
              const SizedBox(height: 8),
              for (final f in _all) Padding(padding: const EdgeInsets.only(bottom: 8), child: _row(f)),
            ]),
          ),
        ]),
      );

  Widget _row(Flair f) {
    final lv = life.flairLv(f.id), on = life.flair.contains(f.id), aim = life.aim == f.id;
    return Panel(
      selected: on || aim,
      padding: const EdgeInsets.fromLTRB(12, 8, 10, 9),
      onTap: () {
        setState(() => life.setFlair(f.id));
        Save.update(life);
      },
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(flairName(f.id, lv), style: bold(16, lv > 0 ? gold : navy)),
            Text(flairTexts[f.id]!.$2, style: small.copyWith(color: ink)),
            Wrap(spacing: 10, children: [
              for (final p in f.parts) Text(flairPart(life, f, p), style: bold(12.5, life.flairLack(f, p) == 0 ? turf : sub)),
            ]),
          ]),
        ),
        const SizedBox(width: 8),
        Text(on ? flairOn : lv > 0 ? flairPut : aim ? flairAiming : flairWant, style: bold(13, on || aim ? turf : sub)),
      ]),
    );
  }
}

/// 持ち味が身についたか、極まったときの札。
class FlairUp extends StatelessWidget {
  const FlairUp(this.life, this.id, {super.key});
  final Life life;
  final String id;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(life.flairLv(id) > 1 ? flairMastered : flairGot, gold),
            Text(flairTexts[id]!.$1, style: title(26, navy)),
            Text(flairTexts[id]!.$2, style: bold(15)),
            if (!life.flair.contains(id)) const Text(flairSwap, style: small),
          ]),
        ),
      );
}
