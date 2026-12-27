import 'package:flutter/material.dart';

import '../l10n/lang.dart';
import '../monetize/monetization.dart';
import '../monetize/purchase_service.dart';

/// 天才チケットを買うシート。買えたら閉じて true を返す。
/// 「この選手で始める」を押してチケットが無いときだけ出す（勝手に出さない）。
Future<bool> showTicketShop(BuildContext context, Monetization money) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TicketShop(money),
    ) ??
    false;

class _TicketShop extends StatefulWidget {
  const _TicketShop(this.money);

  final Monetization money;

  @override
  State<_TicketShop> createState() => _TicketShopState();
}

class _TicketShopState extends State<_TicketShop> {
  static final _packs = Product.values.where((p) => p.tickets > 0);

  bool _loading = true;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await widget.money.refreshPrices();
    } catch (_) {
      // 値段が無いままなら、下で「つながらない」と出す。
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _buy(Product product) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final outcome = await widget.money.buy(product);
    if (!mounted) return;
    // 後ろの画面を閉じないよう、このシートがいちばん上のときだけ閉じる。
    if (outcome == PurchaseOutcome.purchased &&
        (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _message = switch (outcome) {
        PurchaseOutcome.purchased || PurchaseOutcome.canceled => null,
        PurchaseOutcome.pending => tr('承認を待っています。承認されるとチケットが届きます。', 'Waiting for approval. Your tickets arrive once it is approved.'),
        PurchaseOutcome.notSaved => tr('支払いは済みましたが、端末に保存できませんでした。次にアプリを開いたときに届きます。', 'Your payment went through, but the tickets could not be saved on this device. They will arrive the next time you open the app.'),
        PurchaseOutcome.unavailable ||
        PurchaseOutcome.nothingToRestore => tr('今は購入できません。しばらくしてからもう一度どうぞ。', 'This is not available right now. Please try again later.'),
        PurchaseOutcome.failed => tr('購入できませんでした。もう一度どうぞ。', 'The purchase did not go through. Please try again.'),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warn = TextStyle(color: theme.colorScheme.error);
    final prices = widget.money.prices;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('天才チケット', 'Genius Ticket'), style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(tr('1枚で、才能と特性を決めた選手を1人始められます。始めたあとの進み方は、ふつうの選手と同じです。', 'One ticket starts one player whose potential and traits you choose. After that, the career plays out like any other.')),
            const SizedBox(height: 14),
            for (final pack in _packs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton(
                  key: Key('buy-${pack.id}'),
                  onPressed: _busy || prices[pack] == null
                      ? null
                      : () => _buy(pack),
                  child: Text(
                    tr('${pack.tickets}枚  ${prices[pack] ?? '―'}', '${plural(pack.tickets, 'ticket')}  ${prices[pack] ?? '―'}'),
                  ),
                ),
              ),
            if (!_loading && !_packs.any(prices.containsKey))
              Text(tr('今はストアにつながりません。しばらくしてから開き直してください。', 'Could not reach the store. Please open this again later.'), style: warn),
            if (_message != null)
              Text(_message!, key: const Key('ticket-message'), style: warn),
            const SizedBox(height: 6),
            Text(
              tr('チケットは使うとなくなります。残りの枚数はこの端末に保存され、アプリを消すと戻せません（「購入を復元」の対象外です）。', 'A ticket is used up when you start the player. Unused tickets are kept on this device only: deleting the app loses them, and Restore purchase cannot bring them back.'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
