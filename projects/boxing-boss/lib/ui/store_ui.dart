import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../game/lang.dart';
import '../store/monetization.dart';
import '../store/purchase_service.dart';
import 'theme.dart';

/// 公開サイトの案内（設定に置く）
const privacyUrl = 'https://boxing-boss.pages.dev/privacy.html';
const termsUrl = 'https://boxing-boss.pages.dev/terms.html';
const supportUrl = 'https://boxing-boss.pages.dev/support.html';

/// 設定の「広告を消す」「購入を復元」。勧める案内は出さない（買うのはここからだけ）
class AdFreeSection extends StatefulWidget {
  const AdFreeSection({super.key, required this.m});
  final Monetization m;
  @override
  State<AdFreeSection> createState() => _AdFreeSectionState();
}

class _AdFreeSectionState extends State<AdFreeSection> {
  bool busy = false;
  bool canBuy = false;
  String? price;
  String? message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ok = await widget.m.canBuy;
    final p = ok ? await widget.m.price : null;
    if (!mounted) return;
    setState(() {
      canBuy = ok;
      price = p;
    });
  }

  Future<void> _run(Future<PurchaseOutcome> Function() f, {required bool restore}) async {
    setState(() {
      busy = true;
      message = null;
    });
    final r = await f();
    if (!mounted) return; // 受け取りは Monetization 側で済んでいる。ここは表示だけ
    setState(() {
      busy = false;
      message = switch (r) {
        PurchaseOutcome.purchased => tr('広告を消した', 'Ads removed'),
        PurchaseOutcome.canceled => null,
        PurchaseOutcome.pending => tr('承認を待っている。承認されたら広告が消える', 'Waiting for approval. Ads are removed once it is approved'),
        PurchaseOutcome.notSaved => tr('支払いは済んだが、端末に保存できなかった。次にアプリを開いたときに届く', 'Payment went through but could not be saved. It will arrive next time you open the app'),
        PurchaseOutcome.unavailable => restore ? tr('戻せる購入が見つからなかった', 'No purchase to restore was found') : tr('ストアにつながらなかった。時間をおいて、もう一度', 'Could not reach the store. Please try again later'),
        PurchaseOutcome.failed => tr('ストアにつながらなかった。時間をおいて、もう一度', 'Could not reach the store. Please try again later'),
      };
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.m,
        builder: (context, _) {
          final free = widget.m.adFree;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ListTile(
              title: Text(free ? tr('広告を消してある', 'Ads removed') : tr('広告を消す（${price == null ? '—' : displayPrice(price!)}）', 'Remove ads (${price == null ? '—' : displayPrice(price!)})'),
                  style: ts(14, w: free ? FontWeight.w700 : FontWeight.w400, c: free ? C.gold : C.text)),
              subtitle: Text(
                  free
                      ? tr('全画面の広告は出ない', 'No full-screen ads')
                      : tr('全画面の広告（3か月に1度ほど）が出なくなる。買い切り。スカウトチケットは変わらない', 'Removes the full-screen ads (about once every 3 months). One-time purchase. Scout tickets are unchanged'),
                  style: ts(11, c: C.faint, h: 1.4)),
              enabled: !free && canBuy && price != null && !busy,
              onTap: () => _run(widget.m.buy, restore: false),
            ),
            ListTile(
              title: Text(tr('購入を復元', 'Restore purchases'), style: ts(14)),
              enabled: !busy,
              onTap: () => _run(widget.m.restore, restore: true),
            ),
            if (message != null) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text(message!, style: ts(12, w: FontWeight.w700, c: C.gold))),
          ]);
        },
      );
}

/// プライバシーポリシー・利用規約・サポート（不適切な広告の報告も）
class InfoLinks extends StatelessWidget {
  const InfoLinks({super.key});

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        ListTile(title: Text(tr('プライバシーポリシー', 'Privacy policy'), style: ts(14)), trailing: const Icon(Icons.open_in_new, size: 18, color: C.sub), onTap: () => _open(privacyUrl)),
        ListTile(title: Text(tr('利用規約', 'Terms of use'), style: ts(14)), trailing: const Icon(Icons.open_in_new, size: 18, color: C.sub), onTap: () => _open(termsUrl)),
        ListTile(
          title: Text(tr('サポート・不適切な広告の報告', 'Support / report an inappropriate ad'), style: ts(14)),
          trailing: const Icon(Icons.open_in_new, size: 18, color: C.sub),
          onTap: () => _open(supportUrl),
        ),
      ]);
}
