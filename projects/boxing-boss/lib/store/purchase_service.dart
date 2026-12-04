import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

/// 買えるもの：スカウトチケット（消耗型）と「広告を消す」（非消耗型・370円）。
///
/// チケットの中身は「名伯楽の紹介」に1回行ける券。行けば必ず★5の子が1人来て、必ず入門する
/// （運で中身が変わる有料の品＝ガチャにしない。2026-12-02 ユーザーと決めた）。
/// 「広告を消す」は全画面広告が出なくなるだけ。チケットの効き目は何も変わらない（2026-12-04 ユーザー承認）。
/// 製品IDは App Store Connect に作るものと1文字も違えない。
enum Product {
  ticket1('boxing_boss_scout_ticket_1', 1),
  ticket3('boxing_boss_scout_ticket_3', 3),
  ticket10('boxing_boss_scout_ticket_10', 10),

  /// 広告を消す（非消耗型）。チケットは増えない
  removeAds('boxing_boss_remove_ads', 0);

  const Product(this.id, this.tickets);

  final String id;

  /// 1回買うと増える枚数（広告を消すは0）
  final int tickets;

  /// 買い切り（復元できる）か
  bool get nonConsumable => this == Product.removeAds;

  /// チケットの品（買う画面に並べるもの）
  static const ticketPacks = [ticket1, ticket3, ticket10];

  static Set<String> get ids => {for (final p in Product.values) p.id};

  static Product? byId(String id) {
    for (final p in Product.values) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// 購入を試みた結果。
enum PurchaseOutcome {
  /// 成立した。
  purchased,

  /// 利用者が自分で取りやめた。**失敗ではない**ので、そう見せない。
  canceled,

  /// 家族の承認待ち（Ask to Buy）。承認されたら改めて届き、そのとき `onDelivered` が呼ばれる。
  pending,

  /// 決済は通ったが、受け取り（端末への保存）に失敗した。完了通知を返していないので、次に開いたときに届き直す。
  notSaved,

  /// ストアに繋がらない、商品が見つからない。
  unavailable,

  /// ストアから失敗が返った。
  failed,
}

/// 課金の窓口。
abstract class PurchaseService {
  /// ストアの通知を受け取り始める。
  ///
  /// **[onDelivered] は必須。** 届いたものは、待っているかどうかに関係なくここへ渡す。
  /// アプリを落としている間に決済が通る・家族の承認の後に届く・待つのをやめた後に届く、
  /// のどれも「払ったのに何も起きない」にしないため（サッカーのアプリで踏んだ穴）。
  /// 消耗型は復元できないので、取りこぼすと払った額がそのまま消える。
  ///
  /// どちらも `Future` を返す。**受け取り（保存）が終わるまで完了通知を返さない**ため。
  /// 保存に失敗したら例外を投げる（完了通知を返さず、次の起動で届き直す）。
  ///
  /// [onDelivered] には取引の番号（purchaseID）も渡す。同じ取引が二度届いても二重に付与しないよう、
  /// 受け取る側が付与済みの番号を覚えて弾く。新しく付与したら true、付与済みで弾いたら false を返す。
  Future<void> initialize({
    required Future<bool> Function(Product product, {String? purchaseId}) onDelivered,
    required Future<void> Function(Product product) onRevoked,
  });

  /// ストアが使えるか。使えなければ買う導線を出さない。
  Future<bool> isAvailable();

  /// 表示用の価格（「¥300」など）。取得できなければ null。
  Future<String?> priceOf(Product product);

  Future<PurchaseOutcome> buy(Product product);

  /// 買い切りの品（広告を消す）を戻す。機種変更・入れ直しの後に。iOS は復元の導線が審査要件。
  /// 届いた分は [initialize] の onDelivered に流れる。戻すものが無ければ unavailable。
  Future<PurchaseOutcome> restore();

  /// 端末の購入記録から見て、いま「広告を消す」の権利があるか。
  /// true=有効な取引がある、false=取引はあるが全部返金済み、null=分からない（記録が無い・読めない）。
  Future<bool?> hasEntitlement();

  void dispose();
}

/// 課金を扱わない実装。テストと、ストアの無い環境で使う。
class NoPurchaseService implements PurchaseService {
  @override
  Future<void> initialize({
    required Future<bool> Function(Product product, {String? purchaseId}) onDelivered,
    required Future<void> Function(Product product) onRevoked,
  }) async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<String?> priceOf(Product product) async => null;

  @override
  Future<PurchaseOutcome> buy(Product product) async => PurchaseOutcome.unavailable;

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;

  @override
  Future<bool?> hasEntitlement() async => null;

  @override
  void dispose() {}
}

/// ストアの課金基盤を使う実装（サッカーのアプリの窓口を写し、バスケの「広告を消す」の復元と照合を足したもの）。
///
/// **ストアの通知（purchaseStream）を聞くのはここ1か所だけ。** チケットも広告を消すも同じ受け取り口に流す
/// （2か所で listen すると、片方が完了通知を返して、もう片方が取りこぼす）。
class StorePurchaseService implements PurchaseService {
  StorePurchaseService({InAppPurchase? iap, Future<List<String?>> Function()? removeAdsTransactions})
      : _iap = iap ?? InAppPurchase.instance,
        _removeAdsTransactions = removeAdsTransactions ?? _sk2RemoveAds;

  final InAppPurchase _iap;

  /// 端末にある「広告を消す」の取引（StoreKit 2 の jsonRepresentation）。テストで差し替える
  final Future<List<String?>> Function() _removeAdsTransactions;

  static Future<List<String?>> _sk2RemoveAds() async => [
        for (final t in await SK2Transaction.transactions())
          if (t.productId == Product.removeAds.id) t.jsonRepresentation,
      ];

  /// 復元を待つ受け皿（購入の受け皿とは別に持つ。復元の「対象なし」を購入の結果にしない）
  Completer<PurchaseOutcome>? _restoring;

  Future<bool> Function(Product product, {String? purchaseId})? _onDelivered;
  Future<void> Function(Product product)? _onRevoked;

  /// 返金・取り消し済みの取引か。StoreKit 2 のプラグインは取り消された取引も「購入」として流してくる。
  static bool isRevoked(PurchaseDetails purchase) => _revokedJson(purchase.verificationData.localVerificationData);

  static bool _revokedJson(String? json) {
    if (json == null || json.isEmpty) return false;
    try {
      final decoded = jsonDecode(json);
      return decoded is Map && decoded['revocationDate'] != null;
    } catch (_) {
      return false;
    }
  }

  StreamSubscription<List<PurchaseDetails>>? _subscription;

  /// 購入の完了を待つ受け皿。結果はストリームで非同期に返ってくるので await できる形にする。
  Completer<PurchaseOutcome>? _pending;

  /// いま待っている商品ID。待っていないものを取り違えないため。
  String? _pendingId;

  /// 買い物の結果を待っているか（検査用）
  @visibleForTesting
  bool get waiting => _pending != null || _pendingId != null;

  final Map<String, ProductDetails> _products = {};
  bool _queried = false;

  @override
  Future<void> initialize({
    required Future<bool> Function(Product product, {String? purchaseId}) onDelivered,
    required Future<void> Function(Product product) onRevoked,
  }) async {
    // 渡し先を先に持つ。起動時に残っていた購入は、購読した直後に流れてくる
    _onDelivered = onDelivered;
    _onRevoked = onRevoked;
    _subscription = _iap.purchaseStream.listen(
      _onUpdate,
      onError: (_) {
        _complete(PurchaseOutcome.failed);
        _finishRestore(PurchaseOutcome.failed);
      },
    );
  }

  Future<void> _onUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      final product = Product.byId(purchase.productID);
      if (product == null) continue;

      if (purchase.status == PurchaseStatus.pending) {
        if (_pendingId == null || purchase.productID == _pendingId) _complete(PurchaseOutcome.pending);
        continue;
      }
      if (purchase.status == PurchaseStatus.error && product.nonConsumable) _finishRestore(PurchaseOutcome.failed);

      final delivered = purchase.status == PurchaseStatus.purchased || purchase.status == PurchaseStatus.restored;

      if (delivered && isRevoked(purchase)) {
        try {
          await _onRevoked?.call(product);
          if (purchase.pendingCompletePurchase) unawaited(_iap.completePurchase(purchase));
        } catch (_) {
          // 戻せなかったら完了させない。次の起動でもう一度届く
        }
        continue;
      }

      // 渡すほうは、待っているかどうかを見ない。保存が終わるまで完了通知は返さない。
      // 同じ取引が二度届いたら、受け取る側が purchaseID で弾く（fresh が false）
      var received = true, fresh = true;
      if (delivered) {
        try {
          fresh = await _onDelivered?.call(product, purchaseId: purchase.purchaseID) ?? true;
        } catch (_) {
          received = false;
        }
        // 買い切りは何度届いても「持っている」。復元を待っていれば、それで済んだ
        if (product.nonConsumable && received) {
          fresh = true;
          _finishRestore(PurchaseOutcome.purchased);
        }
      }

      if (_pendingId == null || purchase.productID == _pendingId) {
        switch (purchase.status) {
          case PurchaseStatus.pending:
            break;
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            // 保存できなかったら「届いた」とは言わない。付与済みの取引の届き直しは、待っている買い物の結果にしない
            if (!received) {
              _complete(PurchaseOutcome.notSaved);
            } else if (fresh) {
              _complete(PurchaseOutcome.purchased);
            }
          case PurchaseStatus.canceled:
            _complete(PurchaseOutcome.canceled);
          case PurchaseStatus.error:
            _complete(PurchaseOutcome.failed);
        }
      }

      // 受け取れなかったぶんは完了させない。次の起動でもう一度届く
      if (received && purchase.pendingCompletePurchase) unawaited(_iap.completePurchase(purchase));
    }
  }

  void _complete(PurchaseOutcome outcome) {
    final pending = _pending;
    if (pending == null || pending.isCompleted) return;
    _pending = null;
    _pendingId = null;
    pending.complete(outcome);
  }

  @override
  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<ProductDetails?> _load(Product product) async {
    final cached = _products[product.id];
    if (cached != null) return cached;
    if (!_queried) {
      final response = await _iap.queryProductDetails(Product.ids);
      for (final p in response.productDetails) {
        _products[p.id] = p;
      }
      // 繋がらずに取れなかったときは、次に聞かれたら取り直す（起動時にオフラインでも、後で値段が出る）
      _queried = response.error == null && response.productDetails.isNotEmpty;
    }
    return _products[product.id];
  }

  @override
  Future<String?> priceOf(Product product) async {
    try {
      return (await _load(product))?.price;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PurchaseOutcome> buy(Product product) async {
    try {
      final details = await _load(product);
      if (details == null) return PurchaseOutcome.unavailable;
      final completer = Completer<PurchaseOutcome>();
      _pending = completer;
      _pendingId = product.id;
      // autoConsume は Android だけの話。iOS の消耗型は完了通知で消費される。広告を消すは買い切り
      final param = PurchaseParam(productDetails: details);
      final started = product.nonConsumable ? await _iap.buyNonConsumable(purchaseParam: param) : await _iap.buyConsumable(purchaseParam: param);
      if (!started) {
        _pending = null;
        _pendingId = null;
        return PurchaseOutcome.failed;
      }
      // ストアの画面から戻ってこない場合に永久に待たない。待ち切ったら受け皿を片付ける
      // （後から届いた分は onDelivered で受け取るので、取りこぼさない）
      return await completer.future.timeout(const Duration(minutes: 5), onTimeout: () {
        if (identical(_pending, completer)) {
          _pending = null;
          _pendingId = null;
        }
        // 買い切りは取りやめと決めつけない（後から届けば onDelivered で広告は消える）
        return product.nonConsumable ? PurchaseOutcome.pending : PurchaseOutcome.canceled;
      });
    } catch (e) {
      _pending = null;
      _pendingId = null;
      // StoreKit が取りやめを例外で返すことがある。自分でやめたのを「失敗」と出さない
      return '$e'.contains('userCancelled') ? PurchaseOutcome.canceled : PurchaseOutcome.failed;
    }
  }

  void _finishRestore(PurchaseOutcome o) {
    final c = _restoring;
    if (c == null || c.isCompleted) return;
    _restoring = null;
    c.complete(o);
  }

  @override
  Future<PurchaseOutcome> restore() async {
    final running = _restoring;
    if (running != null && !running.isCompleted) return running.future;
    final c = _restoring = Completer<PurchaseOutcome>();
    try {
      // StoreKit 2 の restorePurchases は手元の購入の記録を通知に流してすぐ戻る。通知は少し遅れて届くので待ち、
      // 来なければ「対象なし」で確定する（審査の担当が買った直後に試しても見つかるよう、少し長めに）
      await _iap.restorePurchases();
      return await c.future.timeout(const Duration(seconds: 5), onTimeout: () {
        _finishRestore(PurchaseOutcome.unavailable);
        return PurchaseOutcome.unavailable;
      });
    } catch (_) {
      // 確認できない購入が混じるとエラーで戻るが、確認できた分は通知で届く。少し待ってから失敗にする
      return await c.future.timeout(const Duration(seconds: 2), onTimeout: () {
        _finishRestore(PurchaseOutcome.failed);
        return PurchaseOutcome.failed;
      });
    }
  }

  @override
  Future<bool?> hasEntitlement() async {
    try {
      final mine = await _removeAdsTransactions();
      if (mine.isEmpty) return null;
      return mine.any((j) => !_revokedJson(j));
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}

PurchaseService createPurchaseService() => kIsWeb ? NoPurchaseService() : StorePurchaseService();
