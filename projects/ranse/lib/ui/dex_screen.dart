import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/controller.dart';
import '../app/save.dart';
import '../engine/dex_hints.dart';
import '../engine/ending.dart';
import '../engine/endings_catalog.dart';
import '../engine/ways.dart';
import 'share.dart';
import 'theme.dart';
import 'widgets.dart';

/// 図鑑の鍵（`hand:<id>`）から手書きの最期を引く表。
final Map<String, EndingDef> _defByKey = {
  for (final d in kHandEndings) 'hand:${d.id}': d,
};

/// 最期の図鑑。見た最期を、歩んだ道ごとに並べて読み返せる。
/// まだ見ていない道は、席だけ見える。希少度ごとに、見た数と全体の数を出す。
class DexScreen extends StatelessWidget {
  const DexScreen(this.c, {super.key});
  final AppController c;

  @override
  Widget build(BuildContext context) {
    final byWay = <String, List<DexEntry>>{};
    for (final e in c.dexEntries.values) {
      byWay.putIfAbsent(e.way, () => []).add(e);
    }
    // 珍しいものを上に。同じ希少度の中では、見た順のまま。
    for (final l in byWay.values) {
      l.sort(
        (a, b) => (_defByKey[b.key]?.tier.index ?? -1).compareTo(
          _defByKey[a.key]?.tier.index ?? -1,
        ),
      );
    }
    final perWay = endingsPerWay();
    final seenWay = {
      for (final w in kWays.keys)
        w: kHandEndings
            .where((d) => d.way == w && c.dexEntries.containsKey('hand:${d.id}'))
            .length,
    };
    final complete = [
      for (final w in kWays.keys)
        if ((perWay[w] ?? 0) > 0 && seenWay[w] == perWay[w]) w,
    ];
    final seenTier = {for (final t in Tier.values) t: 0};
    final allTier = {for (final t in Tier.values) t: 0};
    for (final d in kHandEndings) {
      allTier[d.tier] = allTier[d.tier]! + 1;
      if (c.dexEntries.containsKey('hand:${d.id}')) {
        seenTier[d.tier] = seenTier[d.tier]! + 1;
      }
    }
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: c.toTitle,
                  icon: const Icon(Icons.arrow_back, color: Pal.ink),
                ),
                const Text(
                  '最期の図鑑',
                  style: TextStyle(fontSize: 20, letterSpacing: 4),
                ),
                const Spacer(),
                Text(
                  '見た最期 ${c.dexCount} ／ ${kHandEndings.length}',
                  style: const TextStyle(color: Pal.gold, fontSize: 14),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    for (final t in Tier.values.reversed)
                      Text(
                        '${_tierShort[t]} ${seenTier[t]} ／ ${allTier[t]}',
                        key: ValueKey('dex-tier-${t.name}'),
                        style: TextStyle(color: _tierColor(t), fontSize: 13),
                      ),
                    Text(
                      '極めた道 ${complete.length} ／ ${kWays.length}',
                      key: const ValueKey('dex-complete'),
                      style: const TextStyle(color: Pal.accent, fontSize: 13),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'その道の最期を見るほど、まだ見ていない最期の手がかりが開く。'
                    '一本見ると死に方、四分の一で称号の一部、半分で届き方。',
                    style: TextStyle(color: Pal.muted, fontSize: 12, height: 1.6),
                  ),
                ),
                if (c.dexEntries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'まだ一つの最期も見ていない。\n籤を引き、一つの生を生き切ると、その最期がここに記される。',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Pal.muted, height: 1.8),
                    ),
                  ),
                for (final w in kWays.keys) ...[
                  const SizedBox(height: 10),
                  Panel(
                    title:
                        '${kWays[w]!.$1}　${seenWay[w]} ／ ${perWay[w] ?? 0}${complete.contains(w) ? '　極' : ''}',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Seats(way: w, seen: c.dexEntries),
                        const SizedBox(height: 8),
                        if ((byWay[w] ?? []).isEmpty)
                          const Text(
                            '？？？　まだ見ていない',
                            style: TextStyle(color: Pal.muted),
                          )
                        else
                          for (final e in byWay[w]!)
                            _DexTile(e, total: '${c.dexCount} ／ ${kHandEndings.length}'),
                        _Unseen(way: w, seen: c.dexEntries, seenCount: seenWay[w]!, total: perWay[w] ?? 0),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// その道の最期の席を、小さな升で並べる。見た最期は希少度の色で埋まり、
/// 見ていない席は空のまま。幻の席だけは、見ていなくても金の縁で分かる（狙う目当てになる）。
class _Seats extends StatelessWidget {
  const _Seats({required this.way, required this.seen});
  final String way;
  final Map<String, DexEntry> seen;

  @override
  Widget build(BuildContext context) {
    final defs = kHandEndings.where((d) => d.way == way).toList()
      ..sort((a, b) => b.tier.index.compareTo(a.tier.index));
    return Wrap(
      key: ValueKey('dex-seats-$way'),
      spacing: 3,
      runSpacing: 3,
      children: [
        for (final d in defs)
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: seen.containsKey('hand:${d.id}')
                  ? _tierColor(d.tier)
                  : Pal.panel2,
              border: d.tier == Tier.phantom
                  ? Border.all(color: Pal.gold, width: 1)
                  : null,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }
}

const _tierShort = {
  Tier.common: 'よくある',
  Tier.uncommon: '珍しい',
  Tier.rare: '稀',
  Tier.phantom: '幻',
};

Color _tierColor(Tier t) => switch (t) {
  Tier.phantom => Pal.gold,
  Tier.rare => Pal.ink,
  _ => Pal.muted,
};

class _DexTile extends StatefulWidget {
  const _DexTile(this.e, {required this.total});
  final DexEntry e;

  /// 共有の文に入れる「見た最期 n ／ 全体」。
  final String total;

  @override
  State<_DexTile> createState() => _DexTileState();
}

class _DexTileState extends State<_DexTile> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  /// 図鑑から一つの最期を共有する（2026-12-04）。幻を引いた人が、あとからでも貼れるように。
  Future<void> _share(BuildContext button) async {
    if (_sharing) return;
    final e = widget.e;
    final tier = _defByKey[e.key]?.tier;
    final text = dexShareText(
      title: e.title,
      tierName: tier == null ? '' : kTierNames[tier]!,
      name: e.name,
      age: e.age,
      total: widget.total,
    );
    if (!canShare) {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('この最期を写した。SNS に貼り付けられる。')),
      );
      return;
    }
    setState(() => _sharing = true);
    final box = button.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    final png = await captureCard(_cardKey);
    await shareResult(text: text, image: png, origin: origin);
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final tier = _defByKey[e.key]?.tier;
    // 色付きの枠の中に置くので、押したときの波紋が見えるよう透明な Material で包む。
    return Material(
      type: MaterialType.transparency,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 10),
          iconColor: Pal.gold,
          collapsedIconColor: Pal.muted,
          title: Text(
            e.title,
            style: const TextStyle(color: Pal.gold, fontSize: 15, height: 1.4),
          ),
          subtitle: Text(
            '${tier == null ? '' : '${kTierNames[tier]}　'}${e.name}・${e.age}歳（${e.year}年）${e.count > 1 ? '　ほか${e.count - 1}回' : ''}',
            style: const TextStyle(color: Pal.muted, fontSize: 12),
          ),
          children: [
            // 画像にして送る範囲。
            RepaintBoundary(
              key: _cardKey,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                decoration: BoxDecoration(
                  color: Pal.panel,
                  border: Border.all(color: Pal.gold.withValues(alpha: .6)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    if (tier != null)
                      Text(
                        kTierNames[tier]!,
                        style: TextStyle(color: _tierColor(tier), fontSize: 12),
                      ),
                    Text(
                      e.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Pal.gold,
                        fontSize: 17,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(e.text, style: const TextStyle(fontSize: 14, height: 1.8)),
                    const ShareFooter(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Builder(
                builder: (button) => TextButton.icon(
                  onPressed: _sharing ? null : () => _share(button),
                  style: TextButton.styleFrom(foregroundColor: Pal.gold),
                  icon: const Icon(Icons.ios_share, size: 16),
                  label: const Text('この最期をシェア'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// まだ見ていない最期と、その手がかり。その道で見た数で、三段まで開く（`dex_hints.dart`）。
class _Unseen extends StatelessWidget {
  const _Unseen({
    required this.way,
    required this.seen,
    required this.seenCount,
    required this.total,
  });
  final String way;
  final Map<String, DexEntry> seen;
  final int seenCount, total;

  @override
  Widget build(BuildContext context) {
    final stage = hintStage(seenCount, total);
    final left = toNextStage(seenCount, total);
    final defs = kHandEndings
        .where((d) => d.way == way && !seen.containsKey('hand:${d.id}'))
        .toList()
      ..sort((a, b) => b.tier.index.compareTo(a.tier.index));
    if (defs.isEmpty) return const SizedBox.shrink();
    final note = left == null
        ? 'すべての手がかりが開いている。'
        : 'あと $left 本見ると、次の手がかりが開く。';
    if (stage == 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: const Text(
          'この道の最期を一本見ると、手がかりが開く。',
          style: TextStyle(color: Pal.muted, fontSize: 12),
        ),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: ValueKey('dex-unseen-$way'),
          tilePadding: EdgeInsets.zero,
          iconColor: Pal.gold,
          collapsedIconColor: Pal.muted,
          title: Text(
            'まだ見ていない最期の手がかり（${defs.length}）',
            style: const TextStyle(color: Pal.ink, fontSize: 14),
          ),
          subtitle: Text(note, style: const TextStyle(color: Pal.muted, fontSize: 12)),
          children: [
            for (final d in defs) _HintRow(d: d, stage: stage),
          ],
        ),
      ),
    );
  }
}

class _HintRow extends StatelessWidget {
  const _HintRow({required this.d, required this.stage});
  final EndingDef d;
  final int stage;

  @override
  Widget build(BuildContext context) {
    final hint = kEndingHints[d.id];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: Pal.panel2.withValues(alpha: .5),
        border: d.tier == Tier.phantom ? Border.all(color: Pal.gold) : null,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${kTierNames[d.tier]}　${deathHint(d)}',
            style: TextStyle(color: _tierColor(d.tier), fontSize: 12),
          ),
          if (stage >= 2)
            Text(
              maskTitle(d.title),
              style: const TextStyle(color: Pal.gold, fontSize: 14, height: 1.5),
            ),
          if (stage >= 3 && hint != null)
            Text(
              hint,
              style: const TextStyle(fontSize: 13, height: 1.6),
            ),
        ],
      ),
    );
  }
}
