// 広告と課金の偽物（1.1.0+43）。test/monetization_test.dart と test/shop_screens_test.dart が使う。
// どちらも本物と同じく、結果は後から届く形にしてある（docs/app-pitfalls.md 1番・2番・9番）。
import 'dart:async';

import 'package:quadrillion/monetization/ad_service.dart';
import 'package:quadrillion/monetization/purchase_service.dart';

/// 偽の広告。出した数を数える。動画は [hold] を入れると、それが終わるまで閉じない（本物と同じく後から結果が来る）
class FakeAds implements AdService {
  bool rewardedReady = true, interstitialReady = true;
  RewardResult rewardResult = RewardResult.earned;
  Completer<void>? hold;
  int initializes = 0, rewardeds = 0, interstitials = 0, prepares = 0, drops = 0, reloads = 0, rewardPrepares = 0;
  Duration? waitedInterstitial;
  bool waitResult = false;

  @override
  Future<void> initialize() async => initializes++;
  @override
  bool get isRewardedAdReady => rewardedReady;
  @override
  bool get isInterstitialReady => interstitialReady;
  @override
  Future<bool> waitForRewarded(Duration max) async => rewardedReady;
  @override
  void ensureLoaded() => reloads++;
  @override
  void prepareRewarded() => rewardPrepares++;
  @override
  Future<RewardResult> showRewardedAd() async {
    if (!rewardedReady) return RewardResult.unavailable;
    rewardeds++;
    final h = hold;
    if (h != null) await h.future;
    return rewardResult;
  }

  @override
  void prepareInterstitial() => prepares++;
  @override
  Future<bool> waitForInterstitial(Duration max) async {
    waitedInterstitial = max;
    if (waitResult) interstitialReady = true;
    return interstitialReady;
  }

  @override
  Future<bool> showInterstitialAd() async {
    if (!interstitialReady) return false;
    interstitials++;
    return true;
  }

  @override
  void dropInterstitial() => drops++;
  @override
  void dispose() {}
}

/// 偽のストア。「買う」は [answer] を返すまで戻らない。成立するときは、本物と同じく通知（onDelivered）が先に届く
class FakeStore implements PurchaseService {
  bool available = true;
  Map<String, String?> prices = {PurchaseService.removeAdsId: '¥600', PurchaseService.saveSlotsId: '¥400', 'com.namiki.quadrillion.rightarm1': '¥300', 'com.namiki.quadrillion.rightarm3': '¥800'};
  final Map<String, Completer<PurchaseOutcome>> waiting = {};
  final List<String> buys = [];
  Future<void> Function(String)? delivered, revoked;
  OnTicket? ticket;
  int _tx = 0;

  /// 端末の購入記録（null=読めない）
  Map<String, bool?> entitlement = {};
  List<String> restorable = [];

  @override
  set onDelivered(Future<void> Function(String productId)? cb) => delivered = cb;
  @override
  set onRevoked(Future<void> Function(String productId)? cb) => revoked = cb;
  @override
  set onTicket(OnTicket? cb) => ticket = cb;
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<String?> priceLabel(String id) async => prices[id];
  @override
  Future<PurchaseOutcome> buy(String id) {
    buys.add(id);
    return (waiting[id] = Completer<PurchaseOutcome>()).future;
  }

  /// 買う操作の結果を後から返す（成立なら先に通知で届ける）
  Future<void> answer(String id, PurchaseOutcome r) async {
    final n = PurchaseService.ticketPacks[id];
    if (r == PurchaseOutcome.purchased) await (n != null ? ticket?.call(n, 'tx${_tx++}', revoked: false) : delivered?.call(id));
    waiting.remove(id)?.complete(r);
  }

  /// 待っている人がいなくても届く（家族の承認・別の端末・起動時の再送）
  Future<void> deliver(String id) async => delivered?.call(id);

  @override
  Future<PurchaseOutcome> restore() async {
    for (final id in restorable) {
      await delivered?.call(id);
    }
    return restorable.isEmpty ? PurchaseOutcome.unavailable : PurchaseOutcome.purchased;
  }

  @override
  Future<bool?> hasEntitlement(String id) async => entitlement[id];
  @override
  void dispose() {}
}
