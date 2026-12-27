import 'package:flutter/material.dart';

import '../game/game.dart';
import '../monetization/links.dart';
import '../monetization/monetization.dart';
import '../monetization/purchase_service.dart';
import 'controller.dart';
import 'widgets.dart';

/// 広告と課金の画面（1.1.0+43）：購入の小窓・設定の項目・動画で社長の時間・報告のあとの全画面広告。
/// 決まりは lib/monetization/monetization.dart。画面の側は、結果を出すだけで、手に入れる処理を持たない
/// （購入はストアの通知 onDelivered だけが渡す。docs/app-pitfalls.md 1番）。

/// 商品の名前と説明
String shopName(String id) => PurchaseService.ticketPacks.containsKey(id)
    ? tr('右腕の紹介状')
    : id == PurchaseService.removeAdsId
        ? tr('広告を消す')
        : tr('セーブを増やす');

String shopDesc(String id) => id == PurchaseService.removeAdsId
    ? tr('3か月ごとの全画面広告が出なくなります。動画を見て社長の時間をもらう助けは、そのまま自分で選んで見られます。')
    : tr('セーブの枠が1つから3つになります。枠2・枠3に残っているセーブも、続きから遊べるようになります。');

/// 購入の結果の知らせ（取りやめは null＝何も出さない）
String? buyMessage(String id, PurchaseOutcome r) => switch (r) {
      PurchaseOutcome.purchased => tr('「{0}」を購入しました。ありがとうございます！', [shopName(id)]),
      PurchaseOutcome.pending => tr('購入の手続きが保留中です（保護者の承認待ちなど）。完了すると自動で使えるようになります'),
      PurchaseOutcome.canceled => null,
      PurchaseOutcome.notSaved => tr('支払いは済みましたが、端末に保存できませんでした。次にアプリを開いたときに届きます'),
      PurchaseOutcome.unavailable => tr('ストアに接続できませんでした。少しして、もう一度お試しください'),
      PurchaseOutcome.failed => tr('購入できませんでした。支払いが済んでいれば、少しして自動で使えるようになります'),
    };

String restoreMessage(PurchaseOutcome r) => switch (r) {
      PurchaseOutcome.purchased => tr('購入を復元しました'),
      PurchaseOutcome.unavailable => tr('復元できる購入が見つかりませんでした（購入したときと同じ Apple アカウントか確かめてください）'),
      PurchaseOutcome.pending => tr('購入の手続きが保留中です（保護者の承認待ちなど）。完了すると自動で使えるようになります'),
      _ => tr('復元できませんでした。通信を確かめて、もう一度お試しください'),
    };

/// 知らせの小窓（OK で閉じる。ゲームの記録には残さない）
void shopNotice(GameController ctl, String msg, {VoidCallback? then}) =>
    ctl.showSheet((_) => ToastBody(key: const ValueKey('shop-notice'), msg: msg, onOk: then ?? ctl.closeSheet));

/// 購入の小窓を開く。[why] は開いた理由（鍵のかかったセーブから開いたときなど）
void openShop(GameController ctl, {String? why, VoidCallback? back}) {
  if (ctl.money == null) return;
  ctl.showSheet((_) => ShopBody(ctl: ctl, why: why, back: back));
}

/// 購入の小窓の中身。値段はストアから取った表示をそのまま出す（取れなければ買うボタンを押せない）
class ShopBody extends StatefulWidget {
  final GameController ctl;
  final String? why;
  final VoidCallback? back;
  const ShopBody({super.key, required this.ctl, this.why, this.back});

  @override
  State<ShopBody> createState() => ShopBodyState();
}

class ShopBodyState extends State<ShopBody> {
  Monetization get m => widget.ctl.money!;
  bool? _available;
  final Map<String, String?> _price = {};
  final Set<String> _busy = {};
  bool _restoring = false;

  /// 値段を取り終えたか（テストと掲載画像の生成器が、読み込み中のまま撮らないために見る）
  bool get loaded => _available != null && (_available == false || PurchaseService.allIds.every(_price.containsKey));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    bool ok;
    try {
      ok = await m.storeAvailable;
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _available = ok);
    if (!ok) return;
    // 値段は1つずつ取る（1つの失敗で、もう片方まで消さない）
    for (final id in PurchaseService.allIds) {
      String? p;
      try {
        p = await m.priceOf(id);
      } catch (_) {}
      if (!mounted) return;
      setState(() => _price[id] = p);
    }
  }

  Future<void> _buy(String id) async {
    if (_busy.contains(id)) return;
    setState(() => _busy.add(id));
    final ctl = widget.ctl;
    final r = await m.buy(id);
    // 結果の知らせは画面が残っているかに関係なく出す（手に入れる処理は onDelivered が済ませている）
    if (mounted) setState(() => _busy.remove(id));
    final msg = buyMessage(id, r);
    if (msg != null) shopNotice(ctl, msg, then: widget.back);
  }

  Future<void> _restore() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    await restorePurchases(widget.ctl, then: widget.back);
    if (mounted) setState(() => _restoring = false);
  }

  Widget _item(String id) {
    final owned = m.owns(id);
    final price = _price[id];
    final loading = _available == null || (_available == true && !_price.containsKey(id));
    final Widget action;
    if (owned) {
      action = Tag(tr('購入済み'), key: ValueKey('shop-owned-$id'), kind: TagKind.good);
    } else if (loading) {
      action = Muted(tr('値段を確かめています…'), size: 12);
    } else if (_available == false || price == null) {
      action = Muted(tr('いまは購入できません（ストアに接続できません）'), size: 12);
    } else {
      action = Btn(tr('{0}で買う', [price]), () => _buy(id), key: ValueKey('shop-buy-$id'), primary: true, small: true, enabled: !_busy.contains(id));
    }
    return Panel(
      key: ValueKey('shop-item-$id'),
      border: owned ? Pal.up : Pal.line,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(id == PurchaseService.removeAdsId ? Icons.block : Icons.save_outlined, size: 18, color: Pal.goldtx),
          const SizedBox(width: 6),
          Expanded(child: Text(shopName(id), style: ts(size: 15, bold: true))),
        ]),
        const SizedBox(height: 4),
        Text(shopDesc(id), style: ts(size: 12.5, color: Pal.mute, height: 1.45)),
        const SizedBox(height: 6),
        Align(alignment: Alignment.centerRight, child: action),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Column(key: const ValueKey('shop'), crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('購入'), top: true),
        // 鍵の理由は、まだ「セーブを増やす」を持っていないときだけ（買ったら消す）
        if (widget.why != null && !m.moreSlots)
          Container(
            key: const ValueKey('shop-why'),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: boxDeco(color: Pal.goldBg, border: Pal.gold),
            child: Text(widget.why!, style: ts(size: 13, bold: true, color: Pal.goldtx)),
          ),
        // 横に広い画面（iPhone の横・iPad）では2つを横に並べて、閉じる・復元まで1画面に収める
        LayoutBuilder(
            builder: (context, c) => c.maxWidth >= 560
                ? IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final (i, id) in PurchaseService.allIds.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: _item(id)),
                    ],
                  ]))
                : Column(mainAxisSize: MainAxisSize.min, children: [for (final id in PurchaseService.allIds) _item(id)])),
        Padding(padding: const EdgeInsets.only(top: 4), child: Muted(tr('どちらも買い切りです（毎月の支払いはありません）。値段は App Store の表示です。'), size: 12)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Btn(tr('閉じる'), widget.back ?? widget.ctl.closeSheet, key: const ValueKey('shop-close')),
          Btn(tr('購入を復元'), _restore, key: const ValueKey('shop-restore'), enabled: !_restoring),
        ]),
      ]);
}

/// 購入を復元する（設定と購入の小窓から）。結果を知らせる
Future<PurchaseOutcome> restorePurchases(GameController ctl, {VoidCallback? then}) async {
  final m = ctl.money;
  if (m == null) return PurchaseOutcome.unavailable;
  final r = await m.restore();
  shopNotice(ctl, restoreMessage(r), then: then);
  return r;
}

/// 公開ページを外のブラウザで開く。開けなければ知らせる
Future<void> openLink(GameController ctl, Uri url) async {
  if (!await Links.open(url)) shopNotice(ctl, tr('ページを開けませんでした（{0}）', [url.toString()]));
}

/// 設定の小窓に並べる項目：購入・購入を復元（課金があるときだけ）、プライバシーポリシー・サポート・利用規約（いつも）
/// [back] は購入の小窓を閉じたときに戻る先（設定の小窓）
List<Widget> settingsShopItems(GameController ctl, {VoidCallback? back}) {
  final m = ctl.money;
  return [
    if (m != null) ...[
      ChoiceBtn(tr('購入（広告を消す・セーブを増やす）'), () => openShop(ctl, back: back),
          key: const ValueKey('settings-shop'),
          subs: [
            '${tr('{0}：{1}', [shopName(PurchaseService.removeAdsId), m.adFree ? tr('購入済み') : tr('未購入')])}'
                '${tr('・')}${tr('{0}：{1}', [shopName(PurchaseService.saveSlotsId), m.moreSlots ? tr('購入済み') : tr('未購入')])}'
          ]),
      ChoiceBtn(tr('購入を復元'), () => restorePurchases(ctl), key: const ValueKey('settings-restore'), subs: [tr('機種変更・入れ直しのあとに、買ったものを戻す')]),
    ],
    ChoiceBtn(tr('プライバシーポリシー'), () => openLink(ctl, Links.privacy), key: const ValueKey('settings-privacy'), subs: [tr('広告（AdMob）が集める情報など')]),
    ChoiceBtn(tr('サポート・お問い合わせ'), () => openLink(ctl, Links.support),
        key: const ValueKey('settings-support'), subs: [tr('不具合のご連絡・不適切な広告の報告')]),
    ChoiceBtn(tr('利用規約'), () => openLink(ctl, Links.terms), key: const ValueKey('settings-terms')),
  ];
}

/// 動画のボタンを出す、ふつうに使える残りの時間（これを切ったら出す）
const adHoursBelow = 20;

/// 動画の連打を止める
bool _watching = false;

/// 「社長の時間が足りません」の知らせに付ける動画のボタン（1.3.0）。[msg] が別の文のとき・動画で足しても届かないとき・
/// 今月か今日の分をもう使ったときは null
Widget? adHoursForShort(GameController ctl, String msg) {
  final m = ctl.money, s = ctl.game;
  if (m == null || s == null || !s.canAdHours() || m.rewardsLeftToday <= 0 || msgKey(msg) != shortHoursMsg) return null;
  final need = num.tryParse('${msgArgs(msg).firstOrNull}');
  if (need == null || s.hLeft() + Monetization.rewardHours < need) return null;
  return adHoursRow(ctl);
}

/// 社長の行動の画面に出す「動画を見て 社長の時間 +20時間（今月だけ）」の行。
/// ふつうに使える残りが [adHoursBelow] 時間を切ったときだけ出す（1.3.0。いつも出していた 1.2.0 では、ほとんど見られなかった）
Widget adHoursRow(GameController ctl) {
  final m = ctl.money, s = ctl.game;
  if (m == null || s == null || s.over != null || s.down > 0 || s.hNormalLeft() >= adHoursBelow) return const SizedBox.shrink();
  final Widget body;
  if (s.adHourTurn == s.turn) {
    body = Muted(tr('今月は動画で社長の時間を +{0}時間 足しました', [Monetization.rewardHours.round()]), size: 12.5);
  } else if (m.rewardsLeftToday <= 0) {
    body = Muted(tr('動画で時間をもらえるのは1日{0}回までです。また明日どうぞ', [Monetization.rewardsPerDay]), size: 12.5);
  } else {
    m.prepareReward(); // ボタンが出たときだけ動画を読む（手元にあれば何もしない）
    body = Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Btn(tr('動画を見て 社長の時間 +{0}時間（今月だけ）', [Monetization.rewardHours.round()]), () => watchAdForHours(ctl),
          key: const ValueKey('ad-hours'), small: true),
      Muted(tr('今日はあと{0}回', [m.rewardsLeftToday]), size: 12),
    ]);
  }
  return Padding(key: const ValueKey('ad-hours-row'), padding: const EdgeInsets.only(top: 6, bottom: 4), child: body);
}

/// 動画を見てもらい、最後まで見たら社長の時間を今月だけ足す。
/// **画面が残っているか（mounted）を見ずに渡す**（見ている間に画面が替わっても取りこぼさない。app-pitfalls 2番）
Future<void> watchAdForHours(GameController ctl) async {
  final m = ctl.money, g = ctl.game;
  if (m == null || g == null || !g.canAdHours() || _watching) return;
  _watching = true;
  try {
    final r = await m.watchForReward(onWaiting: () => ctl.showSheet((_) => Padding(
          key: const ValueKey('ad-loading'),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(tr('動画を読み込んでいます…'), style: ts()),
        )));
    switch (r) {
      case RewardGate.granted:
        // 見ている間に別の会社へ替わることは無いが、念のため同じ会社のときだけ足す
        if (identical(ctl.game, g) && g.addAdHours(Monetization.rewardHours)) {
          ctl.save();
          shopNotice(ctl, tr('社長の時間が今月だけ +{0}時間 増えました', [Monetization.rewardHours.round()]));
        } else {
          ctl.closeSheet();
        }
      case RewardGate.declined:
        shopNotice(ctl, tr('動画を最後まで見ると、社長の時間が増えます'));
      case RewardGate.unavailable:
      case RewardGate.showFailed:
        shopNotice(ctl, tr('動画の準備ができていません。少し待ってから、もう一度お試しください'));
      case RewardGate.limit:
        shopNotice(ctl, tr('動画で時間をもらえるのは1日{0}回までです。また明日どうぞ', [Monetization.rewardsPerDay]));
    }
  } finally {
    _watching = false;
  }
}

/// 全画面広告の連打を止める
bool _adBusy = false;

/// 月の報告の「続ける」で呼ぶ。全画面広告の番なら出して、閉じてから [next] へ。番でなければその場で [next]
void afterReportAd(GameController ctl, VoidCallback next) {
  final m = ctl.money;
  if (_adBusy) return;
  if (m == null || !m.interstitialDue) {
    next();
    return;
  }
  _adBusy = true;
  m.showDueInterstitial().catchError((_) => false).whenComplete(() {
    _adBusy = false;
    next();
  });
}

/// 鍵のかかったセーブの枠から購入の小窓を開くときの理由
String slotLockWhy(int slot) => tr('枠{0}は「セーブを増やす」で使えるようになります。中のセーブは消えずに残っています', [slot]);

/// テスト用：連打止めを戻す
@visibleForTesting
void resetShopGuards() {
  _watching = false;
  _adBusy = false;
}
