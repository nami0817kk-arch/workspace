import 'package:flutter/material.dart' hide Text;

import 'game/deal.dart';
import 'game/gear.dart';
import 'game/life.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 契約の札。年の初めは来ている話、結んだあとは進み具合。どちらも無ければ何も出さない。
class DealPanel extends StatelessWidget {
  const DealPanel(this.life, {super.key, required this.changed});
  final Life life;
  final VoidCallback changed;

  @override
  Widget build(BuildContext context) {
    final d = life.deal;
    if (d == null && life.talks.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Panel(
        selected: d == null,
        padding: const EdgeInsets.fromLTRB(14, 7, 10, 8),
        onTap: d != null
            ? null
            : () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DealScreen(life)));
                changed();
              },
        child: d == null
            ? Row(children: [Expanded(child: Text(dealCome(life.talks.length), style: bold(14))), Text(dealSee, style: bold(14, turf)), const Icon(Icons.chevron_right, size: 20, color: turf)])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(dealNow(d, life.dealt), style: bold(14, life.dealt >= d.need ? gold : ink)),
                if (life.dealt < d.need) Text(life.dealOn ? dealWith(gearOf(d.gear)) : dealOff(gearOf(d.gear), life.have.contains(d.gear)), style: bold(12.5, life.dealOn ? turf : clay)),
              ]),
      ),
    );
  }
}

/// 年の初めに来た契約の話。1つ結ぶか、どちらも断る。
class DealScreen extends StatelessWidget {
  const DealScreen(this.life, {super.key});
  final Life life;

  void _done(BuildContext context, VoidCallback act) {
    act();
    Save.update(life);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 8), children: [
                Text(dealTitle, style: title(28)),
                const Rule(),
                const Text(dealHow),
                const SizedBox(height: 14),
                for (final d in life.talks) Padding(padding: const EdgeInsets.only(bottom: 12), child: _card(context, d)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: OutlinedButton(onPressed: () => _done(context, () => life.talks = []), child: Text(dealNo, style: bold(15, turf))),
            ),
          ]),
        ),
      );

  Widget _card(BuildContext context, Deal d) {
    final g = gearOf(d.gear), own = life.have.contains(g.id);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(makers[d.maker], style: bold(14, turf)),
        Text(dealGoal(d), style: title(20, navy)),
        const SizedBox(height: 4),
        Text(dealGear(g), style: bold(14)),
        Text(g.note, style: small),
        Text(own ? dealOwn : dealBuy(life.costFor(g)), style: bold(13, own ? turf : clay)),
        const SizedBox(height: 6),
        Text(dealPay(d), style: bold(14, gold)),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => _done(context, () => life.sign(d)), child: Text(dealYes(d))),
      ]),
    );
  }
}
