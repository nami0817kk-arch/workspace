import 'package:flutter/material.dart';

import '../game/gym.dart';
import '../game/lang.dart';
import '../game/scout.dart';
import '../store/purchase_service.dart';
import 'controller.dart';
import 'odds_ui.dart';
import 'scout_reveal.dart';
import 'theme.dart';

/// 英語の枚数（1のときだけ s を付けない）
String _tk(int n) => '$n ticket${n == 1 ? '' : 's'}';

/// ストアの値段の字。同梱の字体に半角の円記号が無いので、全角に置き換える（端末の字体に頼らない）
String _price(String? p) => p == null ? '—' : p.replaceAll('¥', '￥');

/// 名伯楽の紹介（スカウトチケット）。スカウト画面の行き先の上に置く
class MentorBox extends StatelessWidget {
  const MentorBox({super.key, required this.ctl});
  final GameController ctl;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ctl.tickets,
        builder: (context, _) {
          final t = ctl.tickets, g = ctl.game;
          final block = g.mentorBlock();
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            padding: const EdgeInsets.all(12),
            decoration: cardDeco(border: C.gold),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(Place.mentor.label, style: ts(15, w: FontWeight.w700, c: C.gold))),
                Text(tr('チケット 残り${t.count}枚', '${_tk(t.count)} left'), style: ts(13, w: FontWeight.w700)),
              ]),
              const SizedBox(height: 4),
              Text(Place.mentor.desc, style: ts(11, c: C.sub, h: 1.45)),
              // 確率は数字で出す（Apple 3.1.1）。怪物級の率は実測（mentorMonsterPct）
              Text(tr('★5 100%（うち怪物級 約$mentorMonsterPct%）・契約金 ${yen(ScoutWork.mentorBonus)}（ゲーム内のお金）', '5★ 100% (about $mentorMonsterPct% are monsters) · Bonus ${yen(ScoutWork.mentorBonus)} (in-game cash)'),
                  style: ts(10, w: FontWeight.w700, c: C.gold)),
              const OddsButton(),
              if (block != null && t.count > 0) Padding(padding: const EdgeInsets.only(top: 4), child: Text(block, style: ts(11, w: FontWeight.w700, c: C.warn))),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: t.count > 0 && block == null
                        ? () async {
                            final c = await ctl.useTicket();
                            if (c != null && context.mounted) showScoutReveal(context, [c]);
                          }
                        : null,
                    style: FilledButton.styleFrom(backgroundColor: C.redDeep, minimumSize: const Size(0, 40)),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('紹介してもらう（1枚）', 'Get a referral (1 ticket)'), style: ts(13, w: FontWeight.w700), maxLines: 1)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => showTicketShop(context, ctl),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.gold)),
                  child: Text(tr('チケットを買う', 'Buy tickets'), style: ts(13, w: FontWeight.w700, c: C.gold)),
                ),
              ]),
            ]),
          );
        },
      );
}

/// チケットを買う画面（シート）
Future<void> showTicketShop(BuildContext context, GameController ctl) => showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      isScrollControlled: true,
      builder: (_) => TicketShop(ctl: ctl),
    );

class TicketShop extends StatefulWidget {
  const TicketShop({super.key, required this.ctl});
  final GameController ctl;
  @override
  State<TicketShop> createState() => _TicketShopState();
}

class _TicketShopState extends State<TicketShop> {
  bool busy = false;
  String? message;

  @override
  void initState() {
    super.initState();
    // 起動時にオフラインで値段が取れていなければ、開いたときに取り直す
    widget.ctl.tickets.refreshStore();
  }

  Future<void> _buy(Product p) async {
    setState(() {
      busy = true;
      message = null;
    });
    final r = await widget.ctl.tickets.buy(p);
    if (!mounted) return;
    setState(() {
      busy = false;
      message = switch (r) {
        PurchaseOutcome.purchased => tr('${p.tickets}枚 届いた', '${_tk(p.tickets)} added'),
        PurchaseOutcome.canceled => null,
        PurchaseOutcome.pending => tr('承認を待っている。承認されたら、ここに届く', 'Waiting for approval. The tickets arrive once it is approved'),
        PurchaseOutcome.notSaved => tr('支払いは済んだが、端末に保存できなかった。次にアプリを開いたときに届く', 'Payment went through but could not be saved on this device. The tickets will arrive next time you open the app'),
        PurchaseOutcome.unavailable || PurchaseOutcome.failed => tr('ストアにつながらなかった。時間をおいて、もう一度', 'Could not reach the store. Please try again later'),
      };
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.ctl.tickets,
        builder: (context, _) {
          final t = widget.ctl.tickets;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('スカウトチケット', 'Scout tickets'), style: ts(17, w: FontWeight.w700)),
                Text(tr('1枚で「名伯楽の紹介」に1回。必ず★5の子が1人来て、必ず入門する。いま${t.count}枚', 'One ticket = one master trainer\'s referral. Always a 5★ kid who always signs. You have ${t.count}'),
                    style: ts(12, c: C.sub, h: 1.45)),
                const OddsButton(),
                const SizedBox(height: 4),
                for (final p in Product.ticketPacks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Expanded(child: Text(tr('${p.tickets}枚', _tk(p.tickets)), style: ts(15, w: FontWeight.w700))),
                      FilledButton(
                        onPressed: t.storeAvailable && !busy && t.prices[p] != null ? () => _buy(p) : null,
                        style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(110, 40)),
                        child: Text(_price(t.prices[p]), style: ts(14, w: FontWeight.w700)),
                      ),
                    ]),
                  ),
                if (!t.storeAvailable) Text(tr('ストアにつながっていない（いまは買えない）', 'Not connected to the store (you can\'t buy right now)'), style: ts(12, w: FontWeight.w700, c: C.warn)),
                if (message != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(message!, style: ts(12, w: FontWeight.w700, c: C.gold))),
                const SizedBox(height: 6),
                Text(tr('チケットは使うとなくなる。アプリを消して入れ直すと、残りの枚数は戻らない。', 'Tickets are used up when you use them. If you delete and reinstall the app, unused tickets are not restored.'),
                    style: ts(11, c: C.faint, h: 1.45)),
              ]),
            ),
          );
        },
      );
}
