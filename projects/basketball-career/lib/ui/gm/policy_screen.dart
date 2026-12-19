import 'package:flutter/material.dart';

import '../../gm/player.dart';
import '../../gm/league.dart';
import '../../l10n/lang.dart';
import '../../gm/policy.dart';
import '../gm_controller.dart';
import '../layout.dart';
import 'common.dart';
import 'style.dart';

/// チームの方針。5つの軸を3択で決める。選手の持ち味に合う方針は、強さに最大 +1.5 まで足される。
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key, required this.c});
  final GmController c;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final car = c.career!;
          final me = car.me;
          final hc = me.coachOf(Staff.coach);
          final fav = hc == null ? null : coachFavorite(hc);
          final top = [...me.healthy]..sort((a, b) => b.ovr.compareTo(a.ovr));
          return Scaffold(
            appBar: AppBar(title: Text(tr('チームの方針', 'Team philosophy'))),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: contentMaxWidth(context, phone: 620)),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                            tr(
                              '方針が選手の持ち味に合うほど、チームが強くなる(最大 +1.5)。合わない方針は逆に下げる。「ふつう」は何も変えない。'
                                  'ヘッドコーチの得意と同じ選択は、少し上乗せされる。\n今の上乗せ: ${me.policyEffect >= 0 ? '+' : ''}${me.policyEffect.toStringAsFixed(2)}',
                              'The better a philosophy fits your players, the stronger the team (up to +1.5). A poor fit lowers it. "Normal" changes nothing. '
                                  'Matching the head coach\'s specialty adds a little.\nCurrent bonus: ${me.policyEffect >= 0 ? '+' : ''}${me.policyEffect.toStringAsFixed(2)}',
                            ),
                            style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.5)),
                      ),
                      for (final axis in PolicyAxis.values) ...[
                        SectionTitle(axis.label),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Wrap(spacing: 8, children: [
                                for (var i = 0; i < 3; i++)
                                  ChoiceChip(
                                    label: Text(axis.options[i] + (fav != null && fav[axis.index] == i ? tr('(HCの得意)', ' (HC specialty)') : '')),
                                    selected: me.policy[axis.index] == i,
                                    onSelected: c.busy ? null : (_) => c.setPolicy(axis.index, i),
                                  ),
                              ]),
                              const SizedBox(height: 6),
                              Text(_note(axis, me.policy[axis.index], top),
                                  style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.4)),
                            ]),
                          ),
                        ),
                      ],
                      SectionTitle(tr('選手の合い方', 'Player fit')),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(tr('◎ 合う ○ ふつう △ 合わない(「ふつう」以外を選んだ軸で見る)。', '◎ good fit  ○ neutral  △ poor fit (judged on the axes where you chose something other than Normal)'), style: const TextStyle(fontSize: 12, color: GmColors.sub)),
                      ),
                      for (final p in me.order)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(children: [
                            SizedBox(width: 28, child: Text(fitMark(p, me.policy), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                            Expanded(child: Text(tr('${p.name}(${p.pos.label}・OVR ${shown(p.ovr)})', '${p.name} (${p.pos.label}, OVR ${shown(p.ovr)})'), maxLines: 1, overflow: TextOverflow.ellipsis)),
                          ]),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );

  String _note(PolicyAxis axis, int choice, List top) {
    if (choice == 1) return tr('ふつう。強さは変わらない。', 'Normal. Strength is unchanged.');
    final fit = teamAxisFit(List.from(top), axis, choice);
    final word = fit >= 0.25
        ? tr('今のメンバーによく合う', 'Fits the current roster well')
        : fit <= -0.25
            ? tr('今のメンバーには合わない', 'Poor fit for the current roster')
            : tr('今のメンバーには、そこそこ', 'Fits the current roster okay');
    return tr('$word(${fit >= 0 ? '+' : ''}${(fit * 0.3).toStringAsFixed(2)})。', '$word (${fit >= 0 ? '+' : ''}${(fit * 0.3).toStringAsFixed(2)}).');
  }
}
