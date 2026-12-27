import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import 'products.dart';

/// 購入の結果。
enum PurchaseOutcome {
  /// 購入が成立した、または過去の購入が復元された。
  purchased,

  /// 保護者の承認待ち（ファミリー共有の「承認と購入のリクエスト」）。承認されたら届く。
  pending,

  /// 利用者が自分で取りやめた。エラー扱いにしない。
  canceled,

  /// 支払いは済んだが、端末に保存できなかった。完了通知を返していないので、次に開いたときに届き直す。
  notSaved,

  /// ストアに繋がらない、商品が見つからない、復元する購入が無い。
  unavailable,

  /// ストアから失敗が返った。
  failed,
}

/// 届いた購入を受け取る。保存が終わってから戻る。新しく受け取ったら true、受け取り済みの取引なら false。
/// 受け取れなければ投げる（完了通知を返さず、次に開いたときに届き直す）。
typedef OnDelivered = Future<bool> Function(Product product, String? purchaseId);

/// 返金・取り消しを受け取る。
typedef OnRevoked = Future<void> Function(Product product, String? purchaseId);

/// 課金の窓口。売るものは `products.dart` だけが知っている。
/// goso-boat の purchase_service.dart に、boxing-boss の消耗型（チケット）の受け取り方を合わせたもの。
abstract class PurchaseService {
  /// **届いたら、待っているかどうかに関係なく呼ぶ。** ストアの通知は購入を始めた
  /// 瞬間に返るとは限らない（家族の承認・別の端末での購入・起動時の再送）。
  /// 消耗型は復元できないので、取りこぼすと払った額がそのまま消える。
  set onDelivered(OnDelivered? callback);

  /// 返金・取り消しされた購入が届いたら呼ぶ。
  set onRevoked(OnRevoked? callback);

  Future<void> initialize();
  Future<bool> isAvailable();

  /// 表示用の価格（「¥370」など）。取れなければ null。
  Future<String?> priceOf(Product product);

  Future<PurchaseOutcome> buy(Product product);

  /// 買い切りの品を、機種変更・再インストール後に戻す。iOS は復元の導線が審査要件。
  Future<PurchaseOutcome> restore();

  /// 端末の購入記録から見て、いま「広告を消す」の権利があるか。
  /// true=有効な取引がある、false=取引はあるが全部返金済み、null=分からない（記録が無い・読めない）。
  Future<bool?> hasEntitlement();

  void dispose();
}

/// 課金を扱わない実装。Web版・テストで使う。
class NoOpPurchaseService implements PurchaseService {
  @override
  set onDelivered(OnDelivered? callback) {}

  @override
  set onRevoked(OnRevoked? callback) {}

  @override
  Future<void> initialize() async {}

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

/// App Store の課金を使う実装。
class StorePurchaseService implements PurchaseService {
  /// [iap]・[removeAdsTransactions] はテストで差し替える。
  StorePurchaseService({
    InAppPurchase? iap,
    Future<List<String?>> Function()? removeAdsTransactions,
  }) : _iap = iap ?? InAppPurchase.instance,
       _removeAdsTransactions = removeAdsTransactions ?? _sk2RemoveAds;

  final InAppPurchase _iap;

  /// 端末にある「広告を消す」の取引（StoreKit 2 の jsonRepresentation）。
  final Future<List<String?>> Function() _removeAdsTransactions;

  static Future<List<String?>> _sk2RemoveAds() async => [
    for (final t in await SK2Transaction.transactions())
      if (t.productId == Product.removeAds.id) t.jsonRepresentation,
  ];

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  OnDelivered? _onDelivered;
  OnRevoked? _onRevoked;

  /// いま待っている購入と復元。重ねて押されたら同じものを返す（2度押しで結果が食い違わないように）。
  /// 別々に持つのは、復元の「対象なし」が購入の結果として返らないようにするため。
  Completer<PurchaseOutcome>? _buying;
  Completer<PurchaseOutcome>? _restoring;

  /// [_buying] で待っている品。違う品の通知を結果と取り違えないため。
  Product? _buyingProduct;
  final Map<String, ProductDetails> _products = {};

  @override
  set onDelivered(OnDelivered? callback) => _onDelivered = callback;

  @override
  set onRevoked(OnRevoked? callback) => _onRevoked = callback;

  /// 返金・取り消し済みの取引か。StoreKit 2 のプラグインは取り消された取引も「購入」として流してくるので、
  /// 取引の JSON（Transaction.jsonRepresentation）の revocationDate で見分ける。
  static bool isRevoked(PurchaseDetails p) => _revokedJson(p.verificationData.localVerificationData);

  @override
  Future<void> initialize() async {
    _subscription = _iap.purchaseStream.listen(
      _onUpdate,
      onError: (_) {
        _finish(_buying, PurchaseOutcome.failed);
        _finish(_restoring, PurchaseOutcome.failed);
      },
    );
  }

  Future<void> _onUpdate(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      final product = Product.byId(p.productID);
      if (product == null) continue;
      // 待っている買い物の結果か（別の品の届き直しを、いまの買い物の結果にしない）
      void bought(PurchaseOutcome o) {
        if (product == _buyingProduct) _finish(_buying, o);
      }

      void restored(PurchaseOutcome o) {
        if (!product.consumable) _finish(_restoring, o);
      }

      switch (p.status) {
        case PurchaseStatus.pending:
          // 保護者の承認待ち。待っている側には「承認待ち」と返し、承認されたら改めて届く
          bought(PurchaseOutcome.pending);
          continue;
        case PurchaseStatus.canceled:
          bought(PurchaseOutcome.canceled);
        case PurchaseStatus.error:
          bought(PurchaseOutcome.failed);
          restored(PurchaseOutcome.failed);
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          try {
            if (isRevoked(p)) {
              // 返金された。待っている購入・復元には何も返さない
              await _onRevoked?.call(product, p.purchaseID);
            } else {
              final take = _onDelivered;
              if (take == null) throw StateError('no receiver');
              final fresh = await take(product, p.purchaseID);
              // 受け取り済みの札の届き直しは、いま待っている買い物の結果にしない。買い切りは何度届いても「持っている」
              if (fresh || !product.consumable) bought(PurchaseOutcome.purchased);
              restored(PurchaseOutcome.purchased);
            }
          } catch (_) {
            // 受け取れなかったら完了通知を返さない。次に開いたときにストアがもう一度送ってくる
            if (!isRevoked(p)) {
              bought(PurchaseOutcome.notSaved);
              restored(PurchaseOutcome.notSaved);
            }
            continue;
          }
      }
      if (p.pendingCompletePurchase) unawaited(_iap.completePurchase(p));
    }
  }

  void _finish(Completer<PurchaseOutcome>? c, PurchaseOutcome o) {
    if (c == null || c.isCompleted) return;
    if (identical(c, _buying)) _buying = _buyingProduct = null;
    if (identical(c, _restoring)) _restoring = null;
    c.complete(o);
  }

  @override
  Future<bool> isAvailable() async {
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<ProductDetails?> _load(Product product) async {
    if (!_products.containsKey(product.id)) {
      // 取れなかったときは覚えない。次に聞かれたら取り直す（起動時に圏外でも、あとで値段が出る）
      final r = await _iap.queryProductDetails(Product.ids);
      for (final d in r.productDetails) {
        _products[d.id] = d;
      }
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
    final running = _buying;
    if (running != null) {
      return product == _buyingProduct ? running.future : PurchaseOutcome.unavailable;
    }
    // 商品情報を取りに行く前に場所を取る（取得中の2度押しで2回買いに行かないように）
    final c = _buying = Completer<PurchaseOutcome>();
    _buyingProduct = product;
    try {
      final details = await _load(product);
      if (c.isCompleted) return await c.future; // 取得中に購入が届いた（起動時の再送・家族の承認）
      if (details == null) {
        _finish(c, PurchaseOutcome.unavailable);
        return await c.future;
      }
      final param = PurchaseParam(productDetails: details);
      final started = product.consumable
          ? await _iap.buyConsumable(purchaseParam: param)
          : await _iap.buyNonConsumable(purchaseParam: param);
      if (!started) _finish(c, PurchaseOutcome.failed);
      // StoreKit 2 では購入の画面が閉じてから戻り、結果は通知で届く。
      // 通知が来ないまま待ち続けないための上限（届けば onDelivered で受け取る）
      return await c.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () {
          // 取りやめと決めつけない
          _finish(c, PurchaseOutcome.pending);
          return PurchaseOutcome.pending;
        },
      );
    } catch (e) {
      // StoreKit が取りやめを例外で返すことがある。自分でやめたのを「失敗」と出さない
      _finish(c, '$e'.contains('userCancelled') ? PurchaseOutcome.canceled : PurchaseOutcome.failed);
      return await c.future;
    }
  }

  @override
  Future<PurchaseOutcome> restore() async {
    final running = _restoring;
    if (running != null && !running.isCompleted) return running.future;
    final c = _restoring = Completer<PurchaseOutcome>();
    try {
      // StoreKit 2 の restorePurchases は、手元の購入の記録を通知に流してすぐ戻る。
      // 通知は少し遅れて届くので短く待ち、来なければ「対象なし」で確定する
      await _iap.restorePurchases();
      return await c.future.timeout(
        // 審査の担当が買った直後に試しても「見つからない」と出ないよう、少し長めに待つ
        const Duration(seconds: 5),
        onTimeout: () {
          _finish(c, PurchaseOutcome.unavailable);
          return PurchaseOutcome.unavailable;
        },
      );
    } catch (_) {
      // 確認できない購入が混じるとエラーで戻るが、確認できた分は通知で届く。少し待ってから失敗にする
      return await c.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          _finish(c, PurchaseOutcome.failed);
          return PurchaseOutcome.failed;
        },
      );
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

  static bool _revokedJson(String? json) {
    if (json == null || json.isEmpty) return false;
    try {
      final j = jsonDecode(json);
      return j is Map && j['revocationDate'] != null;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}

PurchaseService createPurchaseService() {
  if (kIsWeb) return NoOpPurchaseService();
  try {
    if (Platform.isIOS) return StorePurchaseService();
  } catch (_) {}
  return NoOpPurchaseService();
}
