import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../logic/rookie_engine.dart';
import '../models/attributes.dart';
import '../models/player.dart';
import '../models/rookie_plan.dart';
import '../monetization/monetization_controller.dart';
import '../monetization/purchase_service.dart';
import '../services/feedback_service.dart';
import '../state/game_state.dart';
import '../theme/semantic_colors.dart';
import '../widgets/fm_panel.dart';

/// 作りかけの若手。画面を閉じても、アプリを閉じるまでは残す。
RookiePlan? _draft;

/// 若手を作る画面への入口。ユースの画面と新人の加入の画面に置くだけで、
/// こちらからは勧めない。チケットを扱わない環境(Web 版)では出さない。
class RookieEntry extends StatelessWidget {
  const RookieEntry({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.watch<MonetizationController>().ticketStore == null) {
      return const SizedBox.shrink();
    }
    final waiting = context.watch<GameState>().waitingRookies;
    final names = waiting.map((r) => r.name.trim());
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        key: const ValueKey('rookie-open'),
        icon: const Icon(Icons.person_add_alt, size: 18),
        label: Text(waiting.isEmpty
            ? Tr.pick('自分で若手を作る', 'Create your own youngster')
            : Tr.pick('次の加入で来る: ${names.join('、')}(直す)',
                'Joining next intake: ${names.join(', ')} (edit)')),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RookieScreen()),
        ),
      ),
    );
  }
}

/// 若手を作る画面(新人選手チケット)。作るだけならチケットは要らない。
/// 要るのは「この子を迎える」を押したときだけ。
class RookieScreen extends StatefulWidget {
  const RookieScreen({super.key});

  @override
  State<RookieScreen> createState() => _RookieScreenState();
}

class _RookieScreenState extends State<RookieScreen> {
  late final GameState _game = context.read<GameState>();
  late final MonetizationController _money =
      context.read<MonetizationController>();

  /// もう迎える子が決まっていれば、その子の作り直し(チケットは使わない)。
  late final bool _edit = _game.waitingRookies.isNotEmpty;
  late final RookiePlan _plan =
      _edit ? _game.waitingRookies.first.copy() : _draft ??= RookiePlan();
  late final _name = TextEditingController(text: _plan.name);
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // 前に使いかけで落ちた1枚があれば、残りの枚数を正しくしてから見せる。
    _money.tickets?.settle(_game.isRookieSaved).catchError((_) {});
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _set(VoidCallback f) => setState(() {
        f();
        _error = null;
      });

  Future<void> _go() async {
    FocusManager.instance.primaryFocus?.unfocus();
    FeedbackService.tap();
    // 迎えられないときは、買う前に理由を出す。
    final problem = _plan.nameProblem;
    if (problem != null) return setState(() => _error = problem);
    final tickets = _money.tickets;
    if (!_edit && (tickets?.count ?? 0) <= 0) {
      await showDialog<void>(
          context: context, builder: (_) => const TicketShop());
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = _plan.name.trim();
    setState(() => _busy = true);
    final result = _edit
        ? (await _game.editRookie(_plan)
            ? RookieResult.ok
            : RookieResult.notSaved)
        : await _game.sendRookie(_plan, tickets!);
    if (result == RookieResult.ok) {
      if (!_edit) _draft = null;
      messenger.showSnackBar(SnackBar(
          content: Text(_edit
              ? Tr.pick('$nameの内容を直しました', '$name has been updated')
              : Tr.pick('$nameが、次の新人の加入でユースに入ります',
                  '$name will join your academy at the next youth intake'))));
      if (mounted) navigator.pop();
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = switch (result) {
        RookieResult.full => Tr.pick('次の加入に入れる子はもう決まっています(1年に1人)',
            'You already have someone joining at the next intake (one a year)'),
        RookieResult.noTicket =>
          Tr.pick('チケットがありません', 'You have no tickets'),
        _ => Tr.pick('端末に保存できませんでした。空き容量を確かめて、もう一度お試しください',
            'It could not be saved. Check the free space on your device and try again'),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<MonetizationController>();
    return Scaffold(
      // 名前の欄は画面の上にあるので、キーボードが出ても縮めない。
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(_edit
            ? Tr.pick('迎える若手を直す', 'Edit your youngster')
            : Tr.pick('自分で若手を作る', 'Create your own youngster')),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 270, child: _summary(context)),
              const SizedBox(width: 12),
              Expanded(child: _choices(context)),
            ],
          ),
        ),
      ),
    );
  }

  /// 左: できあがりと、迎えるボタン。
  Widget _summary(BuildContext context) {
    final subtle =
        TextStyle(fontSize: 12, color: SemanticColors.subtleText(context));
    final name = _plan.name.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              FmPanel(
                title: name.isEmpty ? Tr.pick('(名前)', '(Name)') : name,
                child: Column(
                  children: [
                    FmRow(
                        label: Tr.pick('年齢・位置', 'Age, position'),
                        value: Tr.pick(
                            '${RookiePlan.age}歳・${_plan.position.label}',
                            '${RookiePlan.age}, ${_plan.position.label}')),
                    FmRow(
                        label: Tr.pick('利き足・身長', 'Foot, height'),
                        value: '${_plan.footLabel} / ${_plan.height}cm'),
                    FmRow(
                        label: Tr.pick('得意', 'Strength'),
                        value: _plan.strength.label),
                    FmRow(
                        label: Tr.pick('伸びしろ', 'Potential'),
                        value: '${_plan.potential}'),
                    FmRow(
                        label: Tr.pick('性格', 'Personality'),
                        value: _plan.personality.label),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                Tr.pick(
                    '次の新人の加入(シーズンの切り替え)で、必ずユースに入ります。'
                        '手放すと決めない限り、出ていきません。'
                        '力は同じ年の新人でいちばん良い子と同じで、即戦力ではありません。',
                    'He is guaranteed to join your academy when the next season starts, and stays unless you let him go. '
                        "He starts level with the best of that year's intake, so he is not ready for the first team."),
                style: subtle,
              ),
              const SizedBox(height: 6),
              Text(
                Tr.pick(
                    '迎えられるのは1年に1人。ユースの枠がいっぱいでも入り、加入するまでは何度でも直せます。'
                        '年俸は普通の選手と同じ。試合に出すかは監督が決めます。',
                    'One youngster a year, even if your academy is full. You can edit him until he joins. '
                        "His wages are the same as anyone else's, and your manager decides if he plays."),
                style: subtle,
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                key: const ValueKey('rookie-error'),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: SemanticColors.negative(context)),
              ),
            ),
          ),
        if (!_edit)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              Tr.pick('新人選手チケット: ${_money.tickets?.count ?? 0}枚',
                  'Rookie Tickets: ${_money.tickets?.count ?? 0}'),
              key: const ValueKey('rookie-count'),
              textAlign: TextAlign.center,
              style: subtle,
            ),
          ),
        FilledButton(
          key: const ValueKey('rookie-go'),
          onPressed: _busy ? null : _go,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(_edit
                ? Tr.pick('直して保存(チケットは使わない)', 'Save changes (no ticket)')
                : Tr.pick('この子を迎える(1枚)', 'Bring him in (1 ticket)')),
          ),
        ),
      ],
    );
  }

  Widget _head(String text) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(text,
            style: TextStyle(
                fontSize: 12, color: SemanticColors.subtleText(context))),
      );

  Widget _chips<T>(
    String key,
    Map<T, String> labels,
    bool Function(T) selected,
    void Function(T) onTap, {
    bool Function(T)? enabled,
  }) =>
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final MapEntry(key: v, value: label) in labels.entries)
            ChoiceChip(
              key: ValueKey('rookie-$key-${v is Enum ? v.name : v}'),
              showCheckmark: false,
              label: Text(label),
              selected: selected(v),
              onSelected:
                  enabled?.call(v) ?? true ? (_) => _set(() => onTap(v)) : null,
            ),
        ],
      );

  /// 右: 決めること。
  Widget _choices(BuildContext context) {
    final traits = RookieEngine.traitChoices(_plan.position);
    final better = _plan.strength.keys.map(AttributeKeys.labelOf);
    return ListView(
      key: const ValueKey('rookie-choices'),
      padding: const EdgeInsets.only(right: 4, bottom: 16),
      children: [
        const SizedBox(height: 6),
        TextField(
          key: const ValueKey('rookie-name'),
          controller: _name,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onChanged: (v) => _set(() => _plan.name = v),
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          decoration: InputDecoration(
            isDense: true,
            border: const OutlineInputBorder(),
            labelText: Tr.pick('名前', 'Name'),
          ),
        ),
        _head(Tr.pick('ポジション', 'Position')),
        _chips('pos', {for (final p in Position.values) p: p.label},
            (p) => _plan.position == p, (p) {
          _plan.position = p;
          final strengths = RookieStrength.choicesFor(p);
          if (!strengths.contains(_plan.strength)) {
            _plan.strength = strengths.first;
          }
          final ok = RookieEngine.traitChoices(p);
          _plan.traits.removeWhere((t) => !ok.contains(t));
        }),
        _head(Tr.pick('利き足', 'Preferred foot')),
        _chips(
            'left',
            {
              false: Tr.pick('右足', 'Right'),
              true: Tr.pick('左足', 'Left'),
            },
            (left) => _plan.leftFooted == left,
            (left) => _plan.leftFooted = left),
        _note(switch (_plan.onNaturalSide) {
          true => Tr.pick('利き足と同じ側のサイド: クロスが少しうまい',
              'Playing on his natural side: slightly better crossing'),
          false => Tr.pick('利き足と逆のサイド: 中に入って打つシュートが少しうまい',
              'Playing on the opposite side: slightly better shooting when he cuts in'),
          null => Tr.pick('サイドの位置では、利き足で得意なことが少し変わる',
              'In wide positions, his foot slightly changes what he is good at'),
        }),
        _head(Tr.pick('身長 ${_plan.height}cm', 'Height ${_plan.height}cm')),
        Slider(
          key: const ValueKey('rookie-height'),
          min: RookiePlan.minHeight.toDouble(),
          max: RookiePlan.maxHeight.toDouble(),
          divisions: RookiePlan.maxHeight - RookiePlan.minHeight,
          value: _plan.height.toDouble(),
          label: '${_plan.height}cm',
          onChanged: (v) => _set(() => _plan.height = v.round()),
        ),
        _note(Tr.pick('高いほど空中戦と当たりに強く、低いほど動きが軽い',
            'Taller is stronger in the air and in duels. Shorter is quicker and more agile')),
        _head(Tr.pick('得意', 'Strength')),
        _chips(
            'strength',
            {
              for (final s in RookieStrength.choicesFor(_plan.position))
                s: s.label
            },
            (s) => _plan.strength == s,
            (s) => _plan.strength = s),
        _note(Tr.pick('高くなる能力: ${better.join('・')}',
            'Better at: ${better.join(', ')}')),
        _head(Tr.pick('伸びしろ(潜在能力)', 'Potential')),
        _chips(
            'potential',
            {
              for (final v in RookiePlan.potentials)
                v: RookiePlan.potentialLabel(v)
            },
            (v) => _plan.potential == v,
            (v) => _plan.potential = v),
        _note(Tr.pick('育ちきったときの上限。そこまで届くかは、出番と練習しだい',
            'The most he can become. Playing time and training decide how close he gets')),
        _head(Tr.pick('性格', 'Personality')),
        _chips(
            'personality',
            {for (final c in PlayerPersonality.values) c: c.label},
            (c) => _plan.personality == c,
            (c) => _plan.personality = c),
        _note(_plan.personality.description),
        _head(Tr.pick('特徴 ${_plan.traits.length}/${RookiePlan.maxTraits}',
            'Traits ${_plan.traits.length}/${RookiePlan.maxTraits}')),
        for (final t in _plan.traits) _note('${t.label}: ${t.description}'),
        for (final category in PlayerTraitCategory.values) ...[
          _note(category.label),
          _chips(
            'trait',
            {
              for (final t in traits)
                if (t.category == category) t: t.label
            },
            _plan.traits.contains,
            (t) => _plan.traits.contains(t)
                ? _plan.traits.remove(t)
                : _plan.traits.add(t),
            enabled: (t) =>
                _plan.traits.contains(t) ||
                _plan.traits.length < RookiePlan.maxTraits,
          ),
        ],
      ],
    );
  }
}

/// チケットを買う小窓。「この子を迎える」を押してチケットが無いときだけ開く。
class TicketShop extends StatefulWidget {
  const TicketShop({super.key});

  @override
  State<TicketShop> createState() => _TicketShopState();
}

class _TicketShopState extends State<TicketShop> {
  late final TicketStore _store =
      context.read<MonetizationController>().ticketStore!;
  final _prices = <String, String>{};
  bool _loading = true;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final id in TicketStore.ticketPacks.keys) {
      final price = await _store.ticketPrice(id);
      if (price != null) {
        _prices[id] = MonetizationController.displayPrice(price);
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _buy(String id) async {
    FeedbackService.tap();
    setState(() {
      _busy = true;
      _message = null;
    });
    final outcome = await _store.buyTicket(id);
    // 待っている間に閉じていたら何もしない(チケットは通知で届いている)。
    if (!mounted) return;
    if (outcome == PurchaseOutcome.purchased) {
      return Navigator.of(context).pop();
    }
    setState(() {
      _busy = false;
      _message = switch (outcome) {
        PurchaseOutcome.pending => Tr.pick('承認待ちです。承認されるとチケットが届きます。',
            'Waiting for approval. Your tickets arrive once it is approved.'),
        PurchaseOutcome.notSaved => Tr.pick(
            '端末に保存できませんでした。空き容量を確かめて、アプリを開き直すとチケットが届きます。',
            'It could not be saved on this device. Free up some space and reopen the app to receive your tickets.'),
        PurchaseOutcome.unavailable =>
          Tr.pick('購入できませんでした。', 'The purchase could not be completed.'),
        PurchaseOutcome.failed => Tr.pick('購入に失敗しました。時間をおいてお試しください。',
            'The purchase did not go through. Please try again later.'),
        PurchaseOutcome.canceled || PurchaseOutcome.purchased => null,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final subtle =
        TextStyle(fontSize: 12, color: SemanticColors.subtleText(context));
    return AlertDialog(
      key: const ValueKey('ticket-shop'),
      // 横画面は低い。残りを引き継げないことまで、送らずに読めるように。
      insetPadding: const EdgeInsets.all(12),
      titlePadding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      title: Text(Tr.pick('新人選手チケット', 'Rookie Ticket')),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(Tr.pick('1枚で、自分で作った若手を1人、次の新人の加入でユースに迎えられます。',
                  'One ticket brings one youngster you created into your academy at the next youth intake.')),
              const SizedBox(height: 10),
              Row(
                spacing: 8,
                children: [
                  for (final MapEntry(key: id, value: count)
                      in TicketStore.ticketPacks.entries)
                    Expanded(
                      child: FilledButton(
                        key: ValueKey('buy-$id'),
                        onPressed: _busy || _prices[id] == null
                            ? null
                            : () => _buy(id),
                        child: Text(Tr.pick('$count枚  ${_prices[id] ?? '-'}',
                            '${Tr.plural(count, 'ticket')}  ${_prices[id] ?? '-'}')),
                      ),
                    ),
                ],
              ),
              if (!_loading && _prices.isEmpty)
                Text(
                    Tr.pick('いまは購入できません(ストアにつながりません)。',
                        'Purchases are unavailable right now (the store cannot be reached).'),
                    style: TextStyle(color: SemanticColors.negative(context))),
              if (_message != null)
                Text(_message!,
                    key: const ValueKey('ticket-message'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                Tr.pick(
                    'チケットは「この子を迎える」で1枚なくなります。残りの枚数はこの端末だけに保存され、'
                        'アプリを消したり機種を変えたりすると戻せません(「購入を復元」の対象外)。'
                        '迎えた子はそのセーブの中にいて、別のクラブに移ってもついてきます。'
                        'セーブを消すと一緒に消えます。',
                    'A ticket is used up when you bring a youngster in. Unused tickets are kept on this device only: '
                        'deleting the app or changing devices loses them, and Restore purchase cannot bring them back. '
                        'He belongs to that save and follows you if you take over another club. '
                        'Deleting the save deletes him too.'),
                style: subtle,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(Tr.pick('閉じる', 'Close')),
        ),
      ],
    );
  }
}
