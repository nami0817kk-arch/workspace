import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'funds_pack.dart';

/// 購入の結果。
enum PurchaseOutcome {
  /// 購入が成立した、または過去の購入が復元された。
  purchased,

  /// 利用者が自分で取りやめた。エラー扱いにしない。
  canceled,

  /// ストアに繋がらない、商品が見つからないなど。
  unavailable,

  /// ストアから失敗が返った。
  failed,

  /// 保護者の承認待ち、または結果がまだ届かない(チケットだけ)。後から届く。
  pending,

  /// 支払いは済んだが、端末に保存できなかった(チケットだけ)。完了を返して
  /// いないので、次に開いたときに届き直す。
  notSaved,
}

/// 新人選手チケットの購入(と返金)を受け取る。**保存が終わってから戻る。**
/// 新しく受け取ったら true、受け取り済みの取引なら false。受け取れなければ
/// 投げる(完了を返さず、次に開いたときに届き直す)。
typedef OnTicket = Future<bool> Function(int count, String? purchaseId,
    {required bool revoked});

/// 新人選手チケット(消耗型。2026-12-27 ユーザー決定)の窓口。
/// 作りはバスケGMの purchase_service.dart と同じ。
abstract interface class TicketStore {
  /// 商品IDと枚数。1枚300円・3枚800円。ストア側の登録と一致させること。
  static const ticketPacks = {
    'soccer_manager_rookie_ticket_1': 1,
    'soccer_manager_rookie_ticket_3': 3,
  };

  /// チケットの渡し先。
  set onTicket(OnTicket? callback);

  /// 表示用の価格。取得できなければ null。
  Future<String?> ticketPrice(String productId);

  Future<PurchaseOutcome> buyTicket(String productId);
}

/// 課金の窓口。
///
/// 売っているのは「広告を消す」(買い切り)と、新人選手チケット
/// ([TicketStore]。消耗型)。
/// 資金パック([FundsPack])は売るのをやめたが、前に買って受け取り損ねた
/// ぶんがストアから届くことがあるので、受け取りの口は残してある。
abstract class PurchaseService {
  /// 商品IDはストア側の登録と一致させること。前の版で「サポーター」として
  /// 売っていた商品を、名前を「広告を消す」に変えてそのまま使っている
  /// (商品IDは変えられない。前に買った人もそのまま広告が消える)。
  static const String supporterProductId = 'soccer_manager_supporter';

  /// 扱う商品のすべて。ストアからの通知はIDでしか届かないため、
  /// 知らないIDを取り違えないようここで突き合わせる。
  static Set<String> get allProductIds =>
      {
        supporterProductId,
        ...FundsPack.productIds,
        ...TicketStore.ticketPacks.keys,
      };

  /// **買ったものが届いたら、待っているかどうかに関係なく呼ぶ。**
  ///
  /// ストアの通知は、購入を始めた瞬間に返ってくるとは限らない。
  /// アプリを落としている間に決済が通る／家族の承認(Ask to Buy)が後から
  /// 下りる／こちらが待つのをやめた後に届く／別の端末で買ったぶんが起動時に
  /// 流れてくる。結果を await している側だけに返していたため、これらは
  /// 全部「払ったのに何も起きない」になっていた。しかも完了通知だけは
  /// 返していたので、ストアは二度と送ってこない。
  ///
  /// 受け取りが終わるまで完了通知は返さない。途中で失敗したら、次の起動で
  /// ストアがもう一度送ってくる。
  /// [purchaseId] はストアが付ける取引の識別子。**同じ取引が二度届くことが
  /// ある**ので、受け取る側はこれで重複を弾く。完了通知(`completePurchase`)は
  /// 投げっぱなしで送るため、それが届かないと次の起動でまた同じものが来る。
  set onDelivered(
      Future<void> Function(String productId, String? purchaseId)? callback);

  Future<void> initialize();

  /// ストアが使えるか。使えなければ購入ボタンを出さない。
  Future<bool> isAvailable();

  /// 表示用の価格 (「¥480」など)。取得できなければ null。
  Future<String?> priceLabel();

  /// 資金パックの表示用の価格。取得できなければ null。
  Future<String?> priceLabelFor(FundsPack pack);

  Future<PurchaseOutcome> buySupporter();

  /// 資金パックを買う。消費型なので何度でも買える。
  Future<PurchaseOutcome> buyFundsPack(FundsPack pack);

  /// 機種変更・再インストール後に購入済み状態を戻す。
  /// iOS は復元導線の提供が審査要件になっている。
  Future<PurchaseOutcome> restorePurchases();

  void dispose();
}

/// 課金を扱わない実装。Web版・テストで使う。
class NoOpPurchaseService implements PurchaseService {
  @override
  set onDelivered(
      Future<void> Function(String productId, String? purchaseId)? callback) {}

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<String?> priceLabel() async => null;

  @override
  Future<String?> priceLabelFor(FundsPack pack) async => null;

  @override
  Future<PurchaseOutcome> buySupporter() async => PurchaseOutcome.unavailable;

  @override
  Future<PurchaseOutcome> buyFundsPack(FundsPack pack) async =>
      PurchaseOutcome.unavailable;

  @override
  Future<PurchaseOutcome> restorePurchases() async =>
      PurchaseOutcome.unavailable;

  @override
  void dispose() {}
}

/// ストアの課金基盤を使う実装。
class StorePurchaseService implements PurchaseService, TicketStore {
  @override
  set onDelivered(
          Future<void> Function(String productId, String? purchaseId)?
              callback) =>
      _onDelivered = callback;

  Future<void> Function(String productId, String? purchaseId)? _onDelivered;

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  /// 購入・復元の完了を待つための受け皿。
  /// 課金の結果はストリームで非同期に返ってくるため、
  /// 呼び出し側が await できる形に変換している。
  Completer<PurchaseOutcome>? _pending;

  /// いま待っている商品ID。復元では複数の通知が流れてくるため null にする。
  String? _pendingProductId;

  /// 商品IDごとの明細(取れたもの)。
  final Map<String, ProductDetails> _products = {};

  OnTicket? _onTicket;

  @override
  set onTicket(OnTicket? callback) => _onTicket = callback;

  /// いま待っているチケットの購入(商品ごと)。重ねて押されたら同じものを返す。
  final Map<String, Completer<PurchaseOutcome>> _buyingTickets = {};

  /// チケットの受け取りは1件ずつ。同じ取引が続けて届いたとき、1件目の保存が
  /// 終わる前に2件目が「受け取り済み」として完了を返さないように。
  Future<void> _ticketQueue = Future.value();

  @override
  Future<void> initialize() async {
    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (_) {
        _complete(PurchaseOutcome.failed);
        for (final id in [..._buyingTickets.keys]) {
          _finishTicket(id, PurchaseOutcome.failed);
        }
      },
    );
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      // 知らない商品IDは触らない。取り違えて別の特典を渡さないため。
      if (!PurchaseService.allProductIds.contains(purchase.productID)) continue;
      final tickets = TicketStore.ticketPacks[purchase.productID];
      if (tickets != null) {
        await (_ticketQueue =
            _ticketQueue.then((_) => _onTicketUpdate(tickets, purchase)));
        continue;
      }
      if (purchase.status == PurchaseStatus.pending) continue;

      // **渡すほうは、待っているかどうかを見ない。** ここを await して
      // いる側だけに返していたので、待ち手が居ないときに届いた購入は
      // 完了通知だけ返して捨てられていた(払ったのに何も起きない)。
      var received = true;
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        try {
          await _onDelivered?.call(purchase.productID, purchase.purchaseID);
        } catch (_) {
          received = false;
        }
      }

      // 結果を await している側へ返すのは、待っている商品のときだけ。
      if (_pendingProductId == null ||
          purchase.productID == _pendingProductId) {
        switch (purchase.status) {
          case PurchaseStatus.pending:
            break;
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            _complete(PurchaseOutcome.purchased);
          case PurchaseStatus.canceled:
            _complete(PurchaseOutcome.canceled);
          case PurchaseStatus.error:
            _complete(PurchaseOutcome.failed);
        }
      }

      // 完了通知を返さないと、ストアが同じ購入を送り続ける。裏を返すと、
      // 受け取れなかったぶんは返さないでおけば次の起動でまた届く。
      if (received && purchase.pendingCompletePurchase) {
        unawaited(_iap.completePurchase(purchase));
      }
    }
  }

  /// チケットの通知。投げない。
  Future<void> _onTicketUpdate(int count, PurchaseDetails p) async {
    void finish(PurchaseOutcome o) => _finishTicket(p.productID, o);
    switch (p.status) {
      case PurchaseStatus.pending:
        return finish(PurchaseOutcome.pending);
      case PurchaseStatus.canceled:
        finish(PurchaseOutcome.canceled);
      case PurchaseStatus.error:
        finish(PurchaseOutcome.failed);
      case PurchaseStatus.purchased || PurchaseStatus.restored:
        final revoked = _isRevoked(p);
        try {
          final fresh = await _onTicket!(count, p.purchaseID, revoked: revoked);
          // 受け取り済みの取引の届き直しは、いま待っている買い物の結果にしない。
          if (fresh && !revoked) finish(PurchaseOutcome.purchased);
        } catch (_) {
          // 完了を返さない。次に開いたときにストアがもう一度送ってくる。
          if (!revoked) finish(PurchaseOutcome.notSaved);
          return;
        }
    }
    if (p.pendingCompletePurchase) unawaited(_iap.completePurchase(p));
  }

  void _finishTicket(String productId, PurchaseOutcome o) {
    final c = _buyingTickets.remove(productId);
    if (c != null && !c.isCompleted) c.complete(o);
  }

  /// 返金・取り消し済みの取引か。StoreKit 2 のプラグインは取り消された取引も
  /// 「購入」として流してくるので、取引の JSON の revocationDate で見分ける。
  static bool _isRevoked(PurchaseDetails p) {
    try {
      final j = jsonDecode(p.verificationData.localVerificationData);
      return j is Map && j['revocationDate'] != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> ticketPrice(String productId) async {
    try {
      return (await _loadProduct(productId))?.price;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PurchaseOutcome> buyTicket(String productId) async {
    final running = _buyingTickets[productId];
    if (running != null) return running.future;
    // 商品情報を取りに行く前に場所を取る(取得中の2度押しで2回買わない)。
    final c = _buyingTickets[productId] = Completer<PurchaseOutcome>();
    void finish(PurchaseOutcome o) {
      if (identical(_buyingTickets[productId], c)) _finishTicket(productId, o);
    }

    try {
      final product = await _loadProduct(productId);
      if (c.isCompleted) return await c.future; // 取得中に届いた
      if (product == null) {
        finish(PurchaseOutcome.unavailable);
        return await c.future;
      }
      final started = await _iap.buyConsumable(
          purchaseParam: PurchaseParam(productDetails: product));
      if (!started) finish(PurchaseOutcome.failed);
      // 通知が来ないまま待ち続けないための上限。後から届けば渡る。
      return await c.future.timeout(const Duration(minutes: 5), onTimeout: () {
        finish(PurchaseOutcome.pending);
        return PurchaseOutcome.pending;
      });
    } catch (e) {
      // StoreKit が取りやめを例外で返すことがある。
      finish('$e'.contains('userCancelled')
          ? PurchaseOutcome.canceled
          : PurchaseOutcome.failed);
      return await c.future;
    }
  }

  void _complete(PurchaseOutcome outcome) {
    final pending = _pending;
    if (pending == null || pending.isCompleted) return;
    _pending = null;
    _pendingProductId = null;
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

  Future<ProductDetails?> _loadProduct(String productId) async {
    final cached = _products[productId];
    if (cached != null) return cached;
    // 商品はまとめて問い合わせる。取れなかった商品だけ、次に聞き直す。
    final response =
        await _iap.queryProductDetails(PurchaseService.allProductIds);
    for (final p in response.productDetails) {
      _products[p.id] = p;
    }
    return _products[productId];
  }

  @override
  Future<String?> priceLabel() async {
    try {
      return (await _loadProduct(PurchaseService.supporterProductId))?.price;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> priceLabelFor(FundsPack pack) async {
    try {
      return (await _loadProduct(pack.productId))?.price;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PurchaseOutcome> buyFundsPack(FundsPack pack) async =>
      _buy(pack.productId, consumable: true);

  @override
  Future<PurchaseOutcome> buySupporter() async =>
      _buy(PurchaseService.supporterProductId, consumable: false);

  /// 消費型と非消費型で呼ぶ API が違うだけで、待ち方は同じ。
  Future<PurchaseOutcome> _buy(String productId,
      {required bool consumable}) async {
    try {
      final product = await _loadProduct(productId);
      if (product == null) return PurchaseOutcome.unavailable;

      final completer = Completer<PurchaseOutcome>();
      _pending = completer;
      _pendingProductId = productId;
      final param = PurchaseParam(productDetails: product);
      final started = consumable
          ? await _iap.buyConsumable(purchaseParam: param)
          : await _iap.buyNonConsumable(purchaseParam: param);
      if (!started) {
        _pending = null;
        _pendingProductId = null;
        return PurchaseOutcome.failed;
      }
      // ストアの画面から戻ってこない場合に永久に待たないよう上限を置く。
      return await completer.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => PurchaseOutcome.canceled,
      );
    } catch (_) {
      _pending = null;
      _pendingProductId = null;
      return PurchaseOutcome.failed;
    }
  }

  @override
  Future<PurchaseOutcome> restorePurchases() async {
    try {
      final completer = Completer<PurchaseOutcome>();
      _pending = completer;
      // 復元で戻るのはサポーター(非消費型)だけ。ここを null にしておくと、
      // 残っていた資金パックの通知でサポーター扱いになりかねない。
      _pendingProductId = PurchaseService.supporterProductId;
      await _iap.restorePurchases();
      // 購入履歴が無い場合はストリームに何も流れてこないので、
      // 待ち続けずに「対象なし」で返す。
      return await completer.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () => PurchaseOutcome.unavailable,
      );
    } catch (_) {
      _pending = null;
      _pendingProductId = null;
      return PurchaseOutcome.failed;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}

PurchaseService createPurchaseService() =>
    kIsWeb ? NoOpPurchaseService() : StorePurchaseService();
