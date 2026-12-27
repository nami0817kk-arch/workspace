import 'package:flutter/material.dart';

import '../monetization/monetization.dart';
import '../monetization/purchase_service.dart';

/// 天才チケットを買うシート。買えたら閉じて true を返す。
/// 「この選手で始める」を押してチケットが無いときだけ出す(勝手に出さない)。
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
  final _prices = <String, String>{};
  bool _loading = true, _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final id in PurchaseService.ticketPacks.keys) {
      final p = await widget.money.priceOf(id);
      if (p != null) _prices[id] = p;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _buy(String id) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    PurchaseOutcome r;
    try {
      r = await widget.money.buyItem(id);
    } catch (_) {
      r = PurchaseOutcome.failed;
    }
    if (!mounted) return;
    // 後ろのシートや画面を閉じないよう、このシートがいちばん上のときだけ閉じる
    if (r == PurchaseOutcome.purchased &&
        (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _message = switch (r) {
        PurchaseOutcome.purchased || PurchaseOutcome.canceled => null,
        PurchaseOutcome.pending => '保護者の承認を待っています。承認されるとチケットが届きます。',
        PurchaseOutcome.notSaved =>
          '支払いは済みましたが、端末に保存できませんでした。次にアプリを開いたときに届きます。',
        PurchaseOutcome.unavailable => '今は購入できません。しばらくしてからもう一度どうぞ。',
        PurchaseOutcome.failed => '購入できませんでした。もう一度どうぞ。',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final warn = TextStyle(color: Theme.of(context).colorScheme.error);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('天才チケット', style: t.titleLarge),
            const SizedBox(height: 6),
            const Text('1枚で、生まれ持ったものを決めた選手を1人始められます。'
                '始めたあとの進み方は、ふつうの選手と同じです。'),
            const SizedBox(height: 14),
            for (final e in PurchaseService.ticketPacks.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton(
                  key: Key('buy-${e.key}'),
                  onPressed: _busy || _prices[e.key] == null
                      ? null
                      : () => _buy(e.key),
                  child: Text('${e.value}枚  ${_prices[e.key] ?? '―'}'),
                ),
              ),
            if (!_loading && _prices.isEmpty)
              Text('今はストアにつながりません。しばらくしてから開き直してください。', style: warn),
            if (_message != null)
              Text(_message!, key: const Key('ticket-message'), style: warn),
            const SizedBox(height: 6),
            Text(
                'チケットは使うとなくなります。残りの枚数はこの端末に保存され、'
                'アプリを消すと戻せません(「購入を復元」の対象外です)。',
                style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}
