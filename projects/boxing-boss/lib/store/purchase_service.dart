import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// 買えるもの：スカウトチケット（消耗型）だけ。
///
/// 中身は「名伯楽の紹介」に1回行ける券。行けば必ず★5の子が1人来て、必ず入門する
/// （運で中身が変わる有料の品＝ガチャにしない。2026-12-02 ユーザーと決めた）。
/// 製品IDは App Store Connect に作るものと1文字も違えない。
enum Product {
  ticket1('boxing_boss_scout_ticket_1', 1),
  ticket3('boxing_boss_scout_ticket_3', 3),
  ticket10('boxing_boss_scout_ticket_10', 10);

  const Product(this.id, this.tickets);

  final String id;

  /// 1回買うと増える枚数
  final int tickets;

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
  void dispose() {}
}

/// ストアの課金基盤を使う実装（サッカーのアプリの窓口を、消耗型だけに絞って写したもの）。
class StorePurchaseService implements PurchaseService {
  StorePurchaseService({InAppPurchase? iap}) : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;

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
      onError: (_) => _complete(PurchaseOutcome.failed),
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
      // autoConsume は Android だけの話。iOS の消耗型は完了通知で消費される
      final started = await _iap.buyConsumable(purchaseParam: PurchaseParam(productDetails: details));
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
        return PurchaseOutcome.canceled;
      });
    } catch (_) {
      _pending = null;
      _pendingId = null;
      return PurchaseOutcome.failed;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}

PurchaseService createPurchaseService() => kIsWeb ? NoPurchaseService() : StorePurchaseService();
