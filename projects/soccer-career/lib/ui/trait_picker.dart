import 'package:flutter/material.dart';

import '../l10n/lang.dart';
import '../models/attributes.dart';
import '../models/traits.dart';
import 'trait_row.dart';

/// 天才チケットで特性を1つ選ぶシート。足せないものは理由を書いて押せなくする。
Future<Trait?> showTraitPicker(
  BuildContext context, {
  required Position position,
  required List<Trait> picked,
}) => showModalBottomSheet<Trait>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final theme = Theme.of(context);
    final all = [
      for (final t in Trait.values)
        if (t.fitsPosition(position) && !picked.contains(t)) t,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          for (final (label, group) in [
            (tr('稀な特性', 'Rare traits'), all.where((t) => t.rare && !t.flaw)),
            (tr('長所', 'Strengths'), all.where((t) => !t.rare && !t.flaw)),
            (tr('欠点', 'Flaws'), all.where((t) => t.flaw)),
          ]) ...[
            const SizedBox(height: 12),
            Text(label, style: theme.textTheme.titleSmall),
            for (final trait in group)
              _Choice(trait: trait, block: trait.ticketBlock(picked)),
          ],
        ],
      ),
    );
  },
);

class _Choice extends StatelessWidget {
  const _Choice({required this.trait, required this.block});

  final Trait trait;

  /// 足せない理由。足せるなら null。
  final String? block;

  @override
  Widget build(BuildContext context) => InkWell(
    key: Key('pick-${trait.name}'),
    onTap: block == null ? () => Navigator.of(context).pop(trait) : null,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Opacity(
            opacity: block == null ? 1 : 0.45,
            child: TraitRow(trait: trait),
          ),
          if (block != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                block!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
