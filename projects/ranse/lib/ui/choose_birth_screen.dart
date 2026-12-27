import 'package:flutter/material.dart';

import '../app/controller.dart';
import '../engine/birth.dart';
import '../engine/data.dart';
import '../engine/rng.dart';
import 'theme.dart';
import 'ticket_shop.dart';
import 'widgets.dart';

/// 生まれを選ぶ画面（生まれ選びの札、2026-12-27 ユーザー決定）。
/// 札が無くても全部選べて、できあがりまで見られる。「この生まれで始める」で初めて札が一枚要る。
class ChooseBirthScreen extends StatelessWidget {
  const ChooseBirthScreen(this.c, {super.key});
  final AppController c;

  void _set(
    BuildContext context, {
    String? clsId,
    String? region,
    String? faction,
    int? startYear,
    bool? female,
    int? order,
    List<String>? traitIds,
  }) {
    final s = c.chosenSpec;
    final before = c.chosen!.traits;
    c.choose(
      BirthSpec(
        chosen: true,
        clsId: clsId ?? s.clsId,
        region: region ?? s.region,
        // 国を替えたら、家はその国の先頭の家から
        faction: region != null
            ? kRegions.firstWhere((r) => r.n == region).f.first
            : faction ?? s.faction,
        startYear: startYear ?? s.startYear,
        female: female ?? s.female,
        order: order ?? s.order,
        traitIds: traitIds ?? [for (final t in before) t.id],
      ),
    );
    if (traitIds != null) return;
    final lost = before.where((t) => !c.chosen!.traits.contains(t));
    if (lost.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('「${lost.map((t) => t.name).join('」「')}」は、この生まれには付かないので外した。'),
        ),
      );
    }
  }

  Future<void> _begin(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (c.fuda <= 0) {
      if (await showTicketShop(context, c)) {
        messenger.showSnackBar(
          SnackBar(content: Text('札が届いた。いま${c.fuda}枚。')),
        );
      }
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Pal.panel,
        content: Text(
          '札を一枚使い、${c.chosen!.name}として生まれる。\n始めたあとは、札は戻らない。',
          style: const TextStyle(height: 1.7),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('まだ選ぶ'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('始める'),
          ),
        ],
      ),
    );
    if (ok != true || c.screen != AppScreen.choose) return;
    if (!await c.beginChosen()) {
      messenger.showSnackBar(
        const SnackBar(content: Text('始められなかった。札は減っていない。もう一度試してほしい。')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = c.chosen!;
    final s = b.stats;
    final rk = b.female ? kRanksF : kRanksM;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => c.closeChoose(),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Pal.panel,
          leading: IconButton(
            tooltip: '戻る',
            icon: const Icon(Icons.arrow_back),
            onPressed: c.closeChoose,
          ),
          title: const Text('生まれを選ぶ', style: TextStyle(fontSize: 17)),
          actions: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  '札　${c.fuda}枚',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Pal.gold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              Panel(
                title: '選ぶ',
                child: Column(
                  children: [
                    _row(
                      '身分',
                      _drop<String>(
                        b.cls.id,
                        {for (final x in kClasses) x.id: x.name},
                        (v) => _set(context, clsId: v),
                      ),
                    ),
                    _row(
                      '国',
                      _drop<String>(
                        b.region.n,
                        {for (final x in kRegions) x.n: x.n},
                        (v) => _set(context, region: v),
                      ),
                    ),
                    _row(
                      '仕える家',
                      b.region.f.length == 1
                          ? Text('${b.faction}家')
                          : _drop<String>(
                              b.faction,
                              {for (final f in b.region.f) f: '$f家'},
                              (v) => _set(context, faction: v),
                            ),
                    ),
                    _row(
                      '性別',
                      _drop<bool>(
                        b.female,
                        const {false: '男', true: '女'},
                        (v) => _set(context, female: v),
                      ),
                    ),
                    _row(
                      '生まれ順',
                      _drop<int>(
                        b.order,
                        {for (final o in const [1, 2, 3]) o: ordLabel(b.female, o)},
                        (v) => _set(context, order: v),
                      ),
                    ),
                    _row(
                      '生まれ年',
                      _drop<int>(
                        b.startYear,
                        {
                          for (var y = 1525; y <= 1568; y++)
                            y: '$y年（${gengo(y)}）',
                        },
                        (v) => _set(context, startYear: v),
                      ),
                    ),
                    _row(
                      '特性',
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final t in b.traits)
                            InputChip(
                              label: Text(t.name),
                              deleteButtonTooltipMessage: '外す',
                              onDeleted: () => _set(
                                context,
                                traitIds: [
                                  for (final x in b.traits)
                                    if (x != t) x.id,
                                ],
                              ),
                            ),
                          if (b.traits.length < kMaxTraits)
                            ActionChip(
                              avatar: const Icon(Icons.add, size: 18),
                              label: const Text('特性を選ぶ'),
                              onPressed: () => _addTrait(context),
                            ),
                        ],
                      ),
                    ),
                    const Text(
                      '特性は三つまで。幻の特性も選べる。',
                      style: TextStyle(color: Pal.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Panel(
                title: 'できあがり',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${b.startYear}年、${b.region.n}国の${b.label}に${ordLabel(b.female, b.order)}として生まれる。'
                      '${b.birthRank >= 1 ? '十五で「${rk[b.birthRank]}」の身分を得る。' : '十五の時点で身分はない。'}',
                      style: const TextStyle(fontSize: 13.5, height: 1.6),
                    ),
                    const SizedBox(height: 10),
                    Gauge('武', s.bu.toDouble(), labelWidth: 36),
                    Gauge('知', s.chi.toDouble(), labelWidth: 36),
                    Gauge('政', s.sei.toDouble(), labelWidth: 36),
                    Gauge('魅', s.mi.toDouble(), labelWidth: 36),
                    Gauge('運', s.un.toDouble(), labelWidth: 36),
                    const SizedBox(height: 8),
                    TraitList(b.traits),
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton.icon(
                        onPressed: c.rerollChosen,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('能力を引き直す（札は要らない）'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              BigButton('この生まれで始める', () => _begin(context)),
              const SizedBox(height: 10),
              const Text(
                '始めるときに、札を一枚使う。十五の元服までは必ず育つ。\nその後の人生と結末は、運と、あなたの選択しだい。',
                textAlign: TextAlign.center,
                style: TextStyle(color: Pal.muted, fontSize: 12.5, height: 1.7),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addTrait(BuildContext context) async {
    final b = c.chosen!;
    final have = b.traits;
    String? why(Trait t) {
      if (!t.fits(b.cls, b.female)) return 'この身分・性別には付かない';
      final x = have.where((o) => traitsClash(o.id, t.id)).firstOrNull;
      return x == null ? null : '「${x.name}」とは一緒に持てない';
    }

    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Pal.bg,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .8,
        maxChildSize: .95,
        builder: (context, scroll) => ListView(
          controller: scroll,
          children: [
            for (final tier in TraitTier.values.reversed) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  tier.label,
                  style: const TextStyle(
                    color: Pal.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final t in kTraits)
                if (t.tier == tier && !have.contains(t))
                  ListTile(
                    dense: true,
                    enabled: why(t) == null,
                    title: Text(t.name, style: const TextStyle(fontSize: 15)),
                    subtitle: Text(
                      why(t) ?? t.desc,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    onTap: () => Navigator.of(context).pop(t.id),
                  ),
            ],
          ],
        ),
      ),
    );
    if (id != null && context.mounted) {
      _set(context, traitIds: [for (final t in have) t.id, id]);
    }
  }

  Widget _row(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        SizedBox(
          width: 76,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Expanded(child: child),
      ],
    ),
  );

  Widget _drop<T>(T value, Map<T, String> items, ValueChanged<T?> onChanged) =>
      DropdownButton<T>(
        value: value,
        isExpanded: true,
        dropdownColor: Pal.panel,
        items: [
          for (final e in items.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: onChanged,
      );
}
