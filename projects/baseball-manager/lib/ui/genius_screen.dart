import 'dart:math';

import 'package:flutter/material.dart';

import '../game/marks.dart' show randomNameOf;
import '../game/genius.dart';
import '../game/high_start.dart';
import '../game/player.dart';
import '../game/skills.dart';
import '../game/talent.dart';
import '../game/traits.dart';
import 'controller.dart';
import 'game_screen.dart' show contentMaxWidth;
import 'history.dart';
import 'home_screen.dart' show HeirSelect, StartPicker;
import 'labels.dart';
import 'ticket_shop.dart';

/// 天才チケットの画面: 生まれ持ったものを全部自分で決めて始める(2026-12-27 ユーザー決定)。
/// チケットが無くても最後まで作れて、「この選手で始める」で初めて1枚要る。
class GeniusScreen extends StatefulWidget {
  const GeniusScreen(
      {super.key,
      required this.controller,
      this.name = '',
      this.role = Role.batter,
      this.heir,
      this.high});
  final GameController controller;

  // はじめの画面で入れてあったもの
  final String name;
  final Role role;
  final HistoryEntry? heir;
  final HighStart? high;

  static Future<void> open(BuildContext context, GameController controller,
          {String name = '',
          Role role = Role.batter,
          HistoryEntry? heir,
          HighStart? high}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => GeniusScreen(
              controller: controller,
              name: name,
              role: role,
              heir: heir,
              high: high)));

  @override
  State<GeniusScreen> createState() => _GeniusScreenState();
}

class _GeniusScreenState extends State<GeniusScreen> {
  late final name = TextEditingController(
      text: widget.name.trim().isEmpty ? randomNameOf(Random()) : widget.name);
  late Role role = widget.role;
  late HistoryEntry? heir = widget.heir;
  late HighStart? high = widget.high;
  var birth = const GeniusBirth();
  bool _busy = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _set(GeniusBirth b) => setState(() => birth = b);

  Future<void> _start() async {
    final c = widget.controller;
    final money = c.money!;
    final m = ScaffoldMessenger.of(context);
    void say(String s) => m
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s)));
    if (money.tickets.count <= 0) {
      if (await showTicketShop(context, money)) {
        say('天才チケットが届きました(残り${money.tickets.count}枚)。');
      }
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('この選手で始めますか?'),
        content: const Text('天才チケットを1枚使います。始めたあとは、チケットは戻りません。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('まだ選ぶ')),
          FilledButton(
              key: const Key('genius-confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('始める')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    final route = ModalRoute.of(context);
    setState(() => _busy = true);
    final started = await c.startGenius(name.text, role, birth,
        parent: heir?.snapshot, high: high);
    if (!mounted) return;
    if (started) {
      // 始まった直後の知らせが上に重なっていても、この画面だけを外す
      if (route != null) nav.removeRoute(route);
      return;
    }
    setState(() => _busy = false);
    say('始められませんでした。チケットは減っていません。もう一度どうぞ。');
  }

  Future<void> _addTrait() async {
    final t = await showModalBottomSheet<Trait>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .8,
        maxChildSize: .95,
        builder: (ctx, scroll) => ListView(controller: scroll, children: [
          for (final (title, test) in <(String, bool Function(Trait))>[
            ('レア特性', (t) => t.rare),
            ('良い特性', (t) => t.positive && !t.rare),
            ('くせのある特性', (t) => !t.positive),
          ]) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(title, style: Theme.of(ctx).textTheme.titleSmall),
            ),
            for (final t in Trait.values)
              if (test(t) && !birth.traits.contains(t))
                ListTile(
                  key: Key('genius-pick-${t.name}'),
                  dense: true,
                  enabled: birth.traitBlock(t) == null,
                  leading: Icon(t.rare ? Icons.stars : Icons.auto_awesome,
                      color: traitIconColor(t)),
                  title: Text(t.label),
                  subtitle: Text(birth.traitBlock(t) ?? t.description),
                  onTap: () => Navigator.pop(ctx, t),
                ),
          ],
        ]),
      ),
    );
    if (t != null && mounted) {
      _set(birth.copyWith(traits: {...birth.traits, t}));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.controller.money!,
      builder: (context, _) => PopScope(canPop: !_busy, child: _page(context)));

  Widget _page(BuildContext context) {
    final c = widget.controller;
    final small = Theme.of(context).textTheme.bodySmall;
    final left = c.money!.tickets.count;
    final weak = birth.weaknessesFor(role);
    return Scaffold(
      appBar: AppBar(title: const Text('選手を自分で作る'), actions: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text('チケット $left枚', key: const Key('genius-count')),
          ),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: contentMaxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('genius-start'),
                    onPressed: _busy ? null : _start,
                    child: const Text('この選手で始める'),
                  ),
                ),
                const SizedBox(height: 4),
                Text('始めるときに、天才チケットを1枚使います。', style: small),
              ]),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: contentMaxWidth),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            const Text('生まれ持ったものを、全部自分で決められます。作るだけならチケットは要りません。'),
            const SizedBox(height: 16),
            TextField(
              key: const Key('genius-name'),
              controller: name,
              maxLength: 10,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              decoration: const InputDecoration(
                  labelText: '選手の名前', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            SegmentedButton<Role>(
              segments: const [
                ButtonSegment(value: Role.batter, label: Text('打者')),
                ButtonSegment(value: Role.pitcher, label: Text('投手')),
              ],
              selected: {role},
              onSelectionChanged: (s) => setState(() => role = s.first),
            ),
            const SizedBox(height: 16),
            _section('才能', [
              _StarRow(
                key: const Key('genius-talent'),
                label: '全体の才能',
                value: birth.stars,
                onChanged: (v) => _set(birth.copyWith(stars: v)),
              ),
              Text('★が多いほど、能力が伸びやすくなります。', style: small),
            ]),
            _section('能力ごとの得意・苦手', [
              for (final a in abilitiesOf(role))
                _StarRow(
                  key: Key('genius-gift-${a.name}'),
                  label: abilityLabel(a),
                  value: giftStarCount(birth.gift(a)),
                  onChanged: (v) =>
                      _set(birth.copyWith(gifts: {...birth.gifts, a: v - 3})),
                ),
              Text('★3がふつう。★が多いほど、上げるのに要る経験点が少なくて済みます。', style: small),
            ]),
            _section('特性(${birth.traits.length}/${GeniusBirth.traitLimit})', [
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final t in birth.traits)
                  InputChip(
                    key: Key('genius-trait-${t.name}'),
                    avatar: Icon(t.rare ? Icons.stars : Icons.auto_awesome,
                        size: 16, color: traitIconColor(t)),
                    label: Text(t.label),
                    tooltip: t.description,
                    deleteButtonTooltipMessage: '外す',
                    onDeleted: () => _set(
                        birth.copyWith(traits: {...birth.traits}..remove(t))),
                  ),
                if (birth.traits.length < GeniusBirth.traitLimit)
                  ActionChip(
                    key: const Key('genius-add-trait'),
                    avatar: const Icon(Icons.add, size: 18),
                    label: const Text('特性を選ぶ'),
                    onPressed: _addTrait,
                  ),
              ]),
              for (final t in birth.traits)
                Text('${t.label}: ${t.description}', style: small),
              Text('${GeniusBirth.traitLimit}つまで。レア特性も選べます。', style: small),
            ]),
            _section('弱点(${weak.isEmpty ? 'なし' : '${weak.length}つ'})', [
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final k in weaknessesFor(role))
                  FilterChip(
                    key: Key('genius-weak-${k.name}'),
                    label: Text(k.label),
                    tooltip: effectText(k),
                    selected: weak.contains(k),
                    onSelected: weak.contains(k) ||
                            weak.length < GeniusBirth.weaknessLimit
                        ? (on) => _set(birth.copyWith(
                            weaknesses:
                                on ? {...weak, k} : ({...weak}..remove(k))))
                        : null,
                  ),
              ]),
              Text('選ばなければ、弱点なしで生まれます。付けるなら${GeniusBirth.weaknessLimit}つまで。',
                  style: small),
            ]),
            StartPicker(
                role: role,
                high: high,
                onChanged: (h) => setState(() => high = h)),
            if (high != null) ...[
              const SizedBox(height: 4),
              Text('中学までの歩みで、特性や才能が増えていることがあります。', style: small),
            ],
            if (heirCandidatesOf(c.history).isNotEmpty) ...[
              const SizedBox(height: 16),
              HeirSelect(
                  history: c.history,
                  value: heir,
                  onChanged: (v) => setState(() => heir = v)),
              const SizedBox(height: 4),
              Text('親の子として生まれます。才能・得意・特性は、上で決めたものになります。', style: small),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                ...children,
              ],
            ),
          ),
        ),
      );
}

/// 名前と、押して決める星5つ。
class _StarRow extends StatelessWidget {
  const _StarRow(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged});
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label)),
        ),
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: '$label ★$i',
            isSelected: i <= value,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 36, height: 40),
            style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            icon: Icon(i <= value ? Icons.star : Icons.star_border,
                color: const Color(0xFFF9A825)),
            onPressed: () => onChanged(i),
          ),
      ]);
}
