import 'package:flutter/material.dart';

import '../app/controller.dart';
import '../monetization/products.dart';
import '../monetization/purchase_service.dart';
import 'theme.dart';

/// 札を買うシート。買えたら閉じて true を返す。
Future<bool> showTicketShop(BuildContext context, AppController c) async =>
    await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Pal.bg,
      isScrollControlled: true,
      builder: (_) => TicketShop(c),
    ) ??
    false;

class TicketShop extends StatefulWidget {
  const TicketShop(this.c, {super.key});
  final AppController c;

  @override
  State<TicketShop> createState() => _TicketShopState();
}

class _TicketShopState extends State<TicketShop> {
  final _prices = <Product, String>{};
  bool _loading = true, _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final p in Product.packs) {
      final v = await widget.c.priceOf(p);
      // 書体に半角の円記号が無い端末があるので、全角で出す
      if (v != null) _prices[p] = v.replaceAll('¥', '￥');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _buy(Product p) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final r = await widget.c.buy(p);
    if (!mounted) return;
    if (r == PurchaseOutcome.purchased) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _message = switch (r) {
        PurchaseOutcome.purchased || PurchaseOutcome.canceled => null,
        PurchaseOutcome.pending => '承認を待っている。承認されると、札が届く。',
        PurchaseOutcome.notSaved => '支払いは済んだが、端末に保存できなかった。次に開いたときに届く。',
        PurchaseOutcome.unavailable => 'いまは購入できない。時間をおいて、もう一度試してほしい。',
        PurchaseOutcome.failed => 'うまくいかなかった。少し置いて、もう一度試してほしい。',
      };
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '生まれ選びの札',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            '一枚で、選んだ生まれの人生を一つ始められる。十五の元服までは必ず育つ。能力と、その後の人生は運のまま。',
            style: TextStyle(fontSize: 13.5, height: 1.6),
          ),
          const SizedBox(height: 14),
          for (final p in Product.packs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${p.tickets}枚',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: _busy || _prices[p] == null
                        ? null
                        : () => _buy(p),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(128, 46),
                    ),
                    child: Text(
                      _prices[p] ?? '—',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (!_loading && _prices.isEmpty)
            const Text(
              'いまはストアにつながらない。時間をおいて、開き直してほしい。',
              style: TextStyle(color: Pal.bad, fontSize: 13, height: 1.5),
            ),
          if (_message != null)
            Text(
              _message!,
              style: const TextStyle(color: Pal.bad, fontSize: 13, height: 1.5),
            ),
          const SizedBox(height: 6),
          const Text(
            '札は使うとなくなる。アプリを消して入れ直すと、残りの札は戻らない。',
            style: TextStyle(color: Pal.muted, fontSize: 12, height: 1.6),
          ),
        ],
      ),
    ),
  );
}
