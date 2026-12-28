import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../gm/career.dart';
import '../../gm/player.dart';
import '../../gm/rookie.dart';
import '../../l10n/lang.dart';
import '../../monetization/monetization.dart';
import '../../monetization/purchase_service.dart';
import '../gm_controller.dart';
import 'gm_table.dart';
import 'player_face.dart';
import 'style.dart';

/// 新人選手を作る画面(新人選手チケット)。作るだけならチケットは要らない。要るのは「この選手をドラフトに出す」を押したときだけ。
/// 決まりは gm/rookie.dart と career.dart の rookieNext、チケットの増減は gm_controller.dart の sendRookie。
/// 入口はドラフトの画面と選手一覧(チーム)のボタンだけで、こちらからは勧めない。
void openRookie(BuildContext context, GmController c) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RookieScreen(c: c)));

class RookieScreen extends StatefulWidget {
  const RookieScreen({super.key, required this.c});
  final GmController c;

  @override
  State<RookieScreen> createState() => _RookieScreenState();
}

class _RookieScreenState extends State<RookieScreen> {
  GmController get c => widget.c;
  Monetization get money => c.money!;

  /// もう出してあれば、その選手の作り直し(チケットは使わない)。
  late final bool edit = c.career!.rookieNext != null;
  late final RookiePlan r = edit ? c.career!.rookieNext!.copy() : c.rookieDraft ??= RookiePlan(face: 0, tone: faceTypes.first.tones.first);
  late final _name = TextEditingController(text: r.name);
  late final _jersey = TextEditingController(text: '${r.jersey}');
  String? _err;
  String? _traitErr;

  @override
  void dispose() {
    _name.dispose();
    _jersey.dispose();
    super.dispose();
  }

  void _set(VoidCallback f) => setState(() {
        f();
        _err = null;
        _traitErr = null;
      });

  Future<void> _go() async {
    FocusManager.instance.primaryFocus?.unfocus();
    // 出せないときは、買う前に理由を出す
    final problem = c.career!.rookieProblem(r, edit: edit);
    if (problem != null) return setState(() => _err = problem);
    if (!edit && money.tickets.count <= 0) {
      await showDialog<void>(context: context, builder: (_) => TicketShop(money: money));
      return;
    }
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = r.name.trim();
    final e = edit ? c.editRookie(r) : await c.sendRookie(r);
    if (e == null) {
      messenger.showSnackBar(SnackBar(content: Text(edit ? tr('$nameの内容を直した', 'Updated $name') : tr('$nameがドラフトに出る。必ずこのチームに入る', '$name is entering the draft and will join your team'))));
      if (mounted) nav.pop();
    } else if (mounted) {
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([c, money]),
        builder: (context, _) {
          final car = c.career;
          if (car == null) return const Scaffold();
          return Scaffold(
            appBar: AppBar(title: Text(edit ? tr('ドラフトに出る選手を直す', 'Edit your rookie') : tr('新人選手を作る', 'Create a rookie'))),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(width: 250, child: _summary(car)),
                  const SizedBox(width: 10),
                  Expanded(child: _choices(car)),
                ]),
              ),
            ),
          );
        },
      );

  /// 左: できあがりと、ドラフトに出すボタン。
  Widget _summary(Career car) {
    final p = r.toPlayer(0);
    final thisDraft = car.phase == Phase.draft && !car.prospects.any((x) => x.player.made != null);
    final name = r.name.trim();
    Widget line(String s, {Color color = GmColors.text}) => Text(s, style: TextStyle(fontSize: 12, height: 1.45, color: color));
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: GmColors.panel, borderRadius: BorderRadius.circular(8), border: Border.all(color: GmColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(children: [
            Row(children: [
              PlayerFace(p: p, team: car.mine, size: 72),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  fitText(name.isEmpty ? tr('(名前)', '(Name)') : name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  line('#${r.jersey} ${r.pos.short} ${r.height}cm', color: GmColors.sub),
                  line(tr('OVR ${shown(p.ovr)}・伸びしろ ${r.grade}', 'OVR ${shown(p.ovr)}, POT ${r.grade}'), color: GmColors.gold),
                ]),
              ),
            ]),
            const SizedBox(height: 6),
            line([r.role.label, r.growth.label, for (final t in r.traits) t.label].join(tr('・', ', '))),
            const SizedBox(height: 6),
            line(
              tr(
                '${thisDraft ? '今年' : '次'}のドラフトで、必ずこのチームに入る。ほかのチームは指名しない。'
                    '指名権があれば自分の番に1つ使って指名し、指名しないまま終わればドラフト外で入る。'
                    '入ったときの力は普通の新人と同じで、育つかどうかは出場時間やコーチしだい。',
                'He joins your team in ${thisDraft ? 'this' : 'the next'} draft, guaranteed. No other team can take him. '
                    'Use one of your picks on him, or he joins undrafted once the draft ends. '
                    'He starts as good as an ordinary rookie. Minutes and coaching decide how he grows.',
              ),
              color: GmColors.sub,
            ),
            if (!edit) ...[
              const SizedBox(height: 4),
              line(tr('1回のドラフトに1人まで。入団するまでは何度でも直せる。', 'One per draft. You can edit him until he joins.'), color: GmColors.sub),
            ],
          ]),
        ),
        if (_err != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Semantics(liveRegion: true, child: Text(_err!, key: const Key('rookie-err'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: GmColors.bad))),
          ),
        const SizedBox(height: 6),
        if (!edit)
          Text(tr('新人選手チケット: ${money.tickets.count}枚', 'Rookie Tickets: ${money.tickets.count}'), key: const Key('rookie-count'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: GmColors.sub)),
        const SizedBox(height: 4),
        FilledButton(
          key: const Key('rookie-go'),
          onPressed: c.busy ? null : _go,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(edit ? tr('直して保存(チケットは使わない)', 'Save changes (no ticket)') : tr('この選手をドラフトに出す(1枚)', 'Enter him in the draft (1 ticket)')),
          ),
        ),
      ]),
    );
  }

  Widget _head(String s, [String? note]) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: s, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: GmColors.ball)),
          if (note != null) TextSpan(text: '  $note', style: const TextStyle(fontSize: 11, color: GmColors.sub)),
        ])),
      );

  Widget _chip(String key, String label, bool on, VoidCallback onTap, {bool dim = false}) => ChoiceChip(
        key: Key(key),
        showCheckmark: false,
        label: Text(label, style: TextStyle(fontSize: 12.5, color: dim ? GmColors.sub.withValues(alpha: 0.6) : null)),
        selected: on,
        onSelected: (_) => onTap(),
      );

  Widget _wrap(List<Widget> l) => Wrap(spacing: 6, runSpacing: 2, children: l);

  Widget _note(String s, {Color color = GmColors.sub}) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(s, style: TextStyle(fontSize: 11.5, height: 1.4, color: color)),
      );

  /// 顔の部品を、付けた見本で選ぶ列。[make] はその部品にした選手。
  Widget _faces(String key, String label, List<int> values, int now, void Function(RookiePlan p, int v) put) {
    final team = c.career!.mine;
    return SizedBox(
      height: 58,
      child: ListView.separated(
        key: Key('rookie-$key'),
        scrollDirection: Axis.horizontal,
        itemCount: values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (_, i) {
          final v = values[i], x = r.copy();
          put(x, v);
          return Semantics(
            button: true,
            selected: v == now,
            label: '$label ${i + 1}',
            excludeSemantics: true,
            onTap: () => _set(() => put(r, v)),
            child: GestureDetector(
              key: Key('rookie-$key-$v'),
              onTap: () => _set(() => put(r, v)),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(width: 2.5, color: v == now ? GmColors.gold : Colors.transparent)),
                child: PlayerFace(p: x.toPlayer(0), team: team, size: 48),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 右: 決めること。
  Widget _choices(Career car) {
    final type = faceTypes[r.face];
    InputDecoration deco(String label) => InputDecoration(isDense: true, labelText: label, border: const OutlineInputBorder(), counterText: '');
    void tapOutside(PointerDownEvent _) => FocusManager.instance.primaryFocus?.unfocus();
    return ListView(
      key: const Key('rookie-choices'),
      padding: const EdgeInsets.only(right: 4, bottom: 16),
      children: [
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('rookie-name'),
              controller: _name,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onChanged: (v) => _set(() => r.name = v),
              onTapOutside: tapOutside,
              decoration: deco(tr('名前', 'Name')),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: TextField(
              key: const Key('rookie-jersey'),
              controller: _jersey,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              maxLength: 2,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) => _set(() => r.jersey = int.tryParse(v) ?? r.jersey),
              onTapOutside: tapOutside,
              decoration: deco(tr('背番号', 'Jersey #')),
            ),
          ),
        ]),
        _head(tr('ポジション', 'Position')),
        _wrap([
          for (final p in Pos.values)
            _chip('rookie-pos-${p.name}', isEn ? p.label : '${p.short} ${p.label}', r.pos == p, () => _set(() {
                  r.height += RookiePlan.baseHeight[p]! - RookiePlan.baseHeight[r.pos]!;
                  r.pos = p;
                  if (!RookiePlan.rolesFor(p).contains(r.role)) r.role = RookiePlan.rolesFor(p).first;
                })),
        ]),
        _head(tr('型', 'Archetype'), tr('ポジションごとに選べる型が違う', 'Choices depend on position')),
        _wrap([for (final x in RookiePlan.rolesFor(r.pos)) _chip('rookie-role-${x.name}', x.label, r.role == x, () => _set(() => r.role = x))]),
        _note(r.role.text),
        _head(tr('身長', 'Height'), '${r.height}cm'),
        Slider(
          key: const Key('rookie-height'),
          min: RookiePlan.minHeight(r.pos).toDouble(),
          max: RookiePlan.maxHeight(r.pos).toDouble(),
          divisions: RookiePlan.maxHeight(r.pos) - RookiePlan.minHeight(r.pos),
          value: r.height.toDouble(),
          label: '${r.height}cm',
          onChanged: (v) => _set(() => r.height = v.round()),
        ),
        _head(tr('顔', 'Face')),
        _faces('face', tr('顔', 'Face'), [for (var i = 0; i < faceTypes.length; i++) i], r.face, (p, v) {
          p.face = v;
          p.eyes = 0;
          if (!faceTypes[v].tones.contains(p.tone)) p.tone = faceTypes[v].tones.first;
        }),
        _head(tr('髪', 'Hair')),
        _faces('hair', tr('髪', 'Hair'), [for (var i = -1; i < faceHairCount; i++) i], r.hair, (p, v) => p.hair = v),
        if (type.tones.length > 1) ...[
          _head(tr('肌の色', 'Skin tone')),
          _faces('tone', tr('肌の色', 'Skin tone'), type.tones, r.tone, (p, v) => p.tone = v),
        ],
        if (type.eyes > 1) ...[
          _head(tr('目', 'Eyes')),
          _faces('eyes', tr('目', 'Eyes'), [for (var i = 0; i < type.eyes; i++) i], r.eyes, (p, v) => p.eyes = v),
        ],
        _head(tr('伸びしろの上限', 'Potential')),
        _wrap([for (final g in RookiePlan.grades) _chip('rookie-grade-$g', g, r.grade == g, () => _set(() => r.grade = g))]),
        _note(tr('伸びきると OVR ${shown(r.toPlayer(0).pot)} まで。そこまで届くとは限らない', 'Could reach OVR ${shown(r.toPlayer(0).pot)}, but he may not get there')),
        _head(tr('伸び方', 'Growth')),
        _wrap([for (final g in RookiePlan.growths) _chip('rookie-growth-${g.name}', g.label, r.growth == g, () => _set(() => r.growth = g))]),
        _note(r.growth.text),
        _head(tr('特性', 'Traits'), tr('${RookiePlan.maxTraits}つまで。なくてもよい', 'Up to ${RookiePlan.maxTraits}, or none')),
        _wrap([
          for (final t in RookiePlan.traitChoices)
            _chip('rookie-trait-${t.name}', t.label, r.traits.contains(t), dim: !r.traits.contains(t) && r.traitProblem(t) != null, () {
              final no = r.traits.contains(t) ? null : r.traitProblem(t);
              _set(() => no != null ? null : r.traits.contains(t) ? r.traits.remove(t) : r.traits.add(t));
              if (no != null) setState(() => _traitErr = no);
            }),
        ]),
        if (_traitErr != null) _note(_traitErr!, color: GmColors.bad),
        for (final t in r.traits) _note(tr('${t.label}: ${t.text}', '${t.label}: ${t.text}')),
      ],
    );
  }
}

/// チケットを買う小窓。「この選手をドラフトに出す」を押してチケットが無いときだけ開く。
class TicketShop extends StatefulWidget {
  const TicketShop({super.key, required this.money});
  final Monetization money;

  @override
  State<TicketShop> createState() => _TicketShopState();
}

class _TicketShopState extends State<TicketShop> {
  final _price = <String, String>{};
  bool _loading = true, _busy = false;
  String? _msg;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final id in PurchaseService.ticketPacks.keys) {
      final p = await widget.money.store.priceOf(id);
      if (p != null) _price[id] = displayPrice(p);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _buy(String id) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final r = await widget.money.store.buy(id);
    // 待っている間に閉じていたら何もしない(チケットは通知で届いている)
    if (!mounted) return;
    if (r == PurchaseOutcome.purchased) return Navigator.of(context).pop();
    setState(() {
      _busy = false;
      _msg = switch (r) {
        PurchaseOutcome.pending => tr('承認待ち。承認されるとチケットが届く。', 'Waiting for approval. Your tickets arrive once approved.'),
        PurchaseOutcome.notSaved => tr('端末に保存できなかった。空き容量を確かめて、アプリを開き直すとチケットが届く。', 'Could not save on this device. Free up some space and reopen the app to receive your tickets.'),
        PurchaseOutcome.unavailable => tr('購入できなかった。', 'The purchase could not be completed.'),
        PurchaseOutcome.failed => tr('購入に失敗した。あとでもう一度。', 'Purchase failed. Please try again later.'),
        PurchaseOutcome.canceled || PurchaseOutcome.purchased => null,
      };
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        key: const Key('ticket-shop'),
        title: Text(tr('新人選手チケット', 'Rookie Ticket')),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text(tr('1枚で、自分で作った新人を1人、ドラフトに出せる。必ず自分のチームに入る。', 'One ticket enters one rookie you created in the draft. He is guaranteed to join your team.'), style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 10),
              for (final e in PurchaseService.ticketPacks.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: FilledButton(
                    key: Key('buy-${e.key}'),
                    onPressed: _busy || _price[e.key] == null ? null : () => _buy(e.key),
                    child: Text(tr('${e.value}枚  ${_price[e.key] ?? '-'}', '${plural(e.value, 'ticket')}  ${_price[e.key] ?? '-'}')),
                  ),
                ),
              if (!_loading && _price.isEmpty) Text(tr('いまは購入できない(ストアにつながらない)。', 'Purchases are unavailable right now (cannot reach the store).'), style: const TextStyle(fontSize: 12, color: GmColors.bad)),
              if (_msg != null) Text(_msg!, key: const Key('ticket-msg'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: GmColors.gold)),
              const SizedBox(height: 4),
              Text(
                tr('チケットは、選手をドラフトに出すとなくなる。残りの枚数はこの端末だけに保存され、アプリを消したり機種を変えたりすると戻せない(「購入を復元」の対象外)。'
                    'まだ入団していない選手は、任期が終わっても次の任期のドラフトに出る。',
                    'A ticket is used up when you enter a player in the draft. Unused tickets are kept on this device only: deleting the app or changing devices loses them, and Restore purchase cannot bring them back. '
                    'If your term ends before he joins, he enters the draft in your next one.'),
                style: const TextStyle(fontSize: 11, color: GmColors.sub, height: 1.45),
              ),
            ]),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('閉じる', 'Close')))],
      );
}
