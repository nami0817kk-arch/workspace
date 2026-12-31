import 'package:flutter/material.dart';

import 'game/gear.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'ui.dart';

/// 装備の画面。ラケット・ガット・シューズを賞金で買い、付け替える。服とラケットの色もここ。
class GearView extends StatelessWidget {
  const GearView(this.s, {super.key, required this.change, required this.onBack, required this.usd});
  final Season s;
  final void Function(VoidCallback) change;
  final VoidCallback onBack;
  final String Function(int) usd;

  bool _using(Gear g) => g.on == null ? s.using[g.slot] == g : s.gear.containsKey(g);
  String _gains(Gear g, int level) => [for (final f in g.facets) whole('${f.label} +${level * Gear.step}')].join(tr('・', ' · '));

  @override
  Widget build(BuildContext context) => board(
        key: const ValueKey('gear'),
        title: tr('装備', 'Gear'),
        onBack: onBack,
        stick: Pair(tr('お金', 'Money'), usd(s.money)),
        bottom: [NextButton(tr('本拠地へ戻る', 'Back home'), onBack)],
        children: [
          for (final slot in Slot.values) ...[
            Head('${slot.label}', slot == Slot.shoes ? tr('持っていれば、合うコートで履く', 'Worn on the matching surface') : tr('使えるのは1つ', 'Use one at a time')),
            for (final g in Gear.values)
              if (g.slot == slot) _row(context, g),
          ],
          Head(tr('服', 'Shirt'), tr('見た目だけ・無料', 'Looks only, free')),
          for (final t in Shirt.values) _look('shirt_${t.name}', '${t.label}', '${t.how}', t.color, t == s.shirt, t.openTo(s), () => s.shirt = t),
          Head(tr('ラケットの色', 'Racket color'), tr('見た目だけ・無料', 'Looks only, free')),
          for (final f in Frame.values) _look('frame_${f.name}', '${f.label}', '${f.how}', f.color, f == s.frame, f.openTo(s), () => s.frame = f),
          if (s.ritual == null) ...[
            Head(tr('サーブ前のしぐさ', 'Pre-serve ritual'), tr('一生変わらない', 'For life')),
            for (final r in Ritual.values) Item('${r.label}', onTap: () => change(() => s.ritual = r)),
          ],
        ],
      );

  Widget _row(BuildContext context, Gear g) {
    final level = s.gear[g] ?? 0, cost = s.gearCost(g), on = _using(g);
    return Item(
      '${g.label}',
      key: ValueKey('gear_${g.name}'),
      strong: true,
      now: on,
      note: _gains(g, level == 0 ? 1 : level),
      onTap: () => _open(context, g),
      tail: [
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (level > 0) Text(on ? tr('${Gear.gradeOf(level)}・使用中', '${Gear.gradeOf(level)}, in use') : '${Gear.gradeOf(level)}', style: thick(12, on ? blueColor : inkColor)),
          Text(cost == null ? tr('最上段', 'Top grade') : level > 0 ? tr('次 ${usd(cost)}', 'Next ${usd(cost)}') : usd(cost), style: TextStyle(fontSize: 12, color: cost != null && cost <= s.money ? blueColor : subColor)),
        ]),
        const Icon(Icons.chevron_right, size: 18, color: subColor),
      ],
    );
  }

  void _open(BuildContext context, Gear g) {
    final level = s.gear[g] ?? 0, cost = s.gearCost(g);
    void done(BuildContext context, VoidCallback f) {
      Navigator.pop(context);
      change(f);
    }

    sheet(
        context,
        '${g.label}',
        (context) => [
              for (var i = 1; i <= Gear.most; i++)
                Item('${Gear.gradeOf(i)}', note: _gains(g, i), now: i == level, tail: [Text(i <= level ? tr('持っている', 'Owned') : usd(g.slot.costs[i - 1]), style: thick(12, i <= level ? blueColor : inkColor))]),
              Head(tr('いつ効くか', 'When it helps')),
              for (final f in g.facets) Pair('${f.label} ${s.facet(f)}', '${f.when}'),
              if (g.on case final c?) Pair(tr('履くコート', 'Surface'), '${c.label}'),
              const SizedBox(height: 10),
              if (level > 0 && !_using(g)) ...[
                Flat(tr('これを使う', 'Use this'), () => done(context, () => s.equip(g)), key: const ValueKey('gear_use')),
                const SizedBox(height: 8),
              ],
              if (cost != null) ...[
                if (cost > s.money)
                  Text(tr('あと${usd(cost - s.money)}足りない', '${usd(cost - s.money)} short'), style: thick(12, subColor))
                else if (s.tight(cost))
                  Text(tr('買うと残り${usd(s.money - cost)}。次の遠征が心細くなる', 'Leaves ${usd(s.money - cost)}. The next trip will be tight'), style: thick(12, redColor)),
                const SizedBox(height: 6),
                NextButton(tr('${Gear.gradeOf(level + 1)}を${usd(cost)}で買う', 'Buy the ${Gear.gradeOf(level + 1).en.toLowerCase()} grade for ${usd(cost)}'), cost > s.money ? null : () => done(context, () => s.buyGear(g)), key: const ValueKey('gear_buy')),
              ],
            ]);
  }

  Widget _look(String key, String title, String how, int color, bool on, bool open, VoidCallback set) => Item(
        title,
        key: ValueKey(key),
        note: on || open ? null : how,
        now: on,
        onTap: open && !on ? () => change(set) : null,
        tail: [
          if (on) Text(tr('使用中', 'In use'), style: thick(12, blueColor)) else if (!open) const Icon(Icons.lock_outline, size: 16, color: subColor),
          const SizedBox(width: 8),
          Container(width: 22, height: 22, decoration: BoxDecoration(color: Color(0xff000000 | color), border: Border.all(color: subColor))),
        ],
      );
}
