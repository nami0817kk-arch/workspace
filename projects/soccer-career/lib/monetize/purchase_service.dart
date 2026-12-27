import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// 買えるもの。
///
/// 売るのは**広告を消すこと**と、**天才チケット**（消耗型。2026-12-27、
/// ユーザーの判断）だけ。チケットで決められるのは、始める選手の才能と特性。
/// **始めたあとの選手を強くするもの（能力・金・出場機会）は売らない。**
///
/// 消耗型は復元できないので、取りこぼすと払った額がそのまま消える。
/// 取引の番号ごとに1度だけ、保存できてから完了を返す（[OnTicket]）。
enum Product {
  /// 広告を消す。買い切り・非消費型。
  noAds('soccer_career_no_ads'),

  /// 天才チケット。300円・800円。
  ticket1('soccer_career_genius_ticket_1', tickets: 1),
  ticket3('soccer_career_genius_ticket_3', tickets: 3);

  const Product(this.id, {this.tickets = 0});

  final String id;

  /// 1回で増えるチケットの枚数。0 ならチケットではない。
  final int tickets;

  bool get consumable => tickets > 0;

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
  /// 成立した、または過去の購入が復元された。
  purchased,

  /// 利用者が自分で取りやめた。**失敗ではない**ので、そう見せない。
  canceled,

  /// 家族の承認待ち（Ask to Buy）。**取りやめではない。**
  /// 承認されたら改めてストアから届くので、そのとき [PurchaseService] の
  /// `onDelivered` が呼ばれる。ここで「取りやめました」と出すと、
  /// 待っている利用者に嘘を伝えることになる。
  pending,

  /// ストアに繋がらない、商品が見つからない。
  unavailable,

  /// 復元を問い合わせたが、戻せる購入が1つも無かった。
  ///
  /// **「ストアに繋がらない」と混ぜない。** StoreKit 2 は復元の対象が無いと
  /// 空のリストを1回流すだけなので、以前は20秒待ってから
  /// 「ストアに繋がりませんでした」と出していた——買っていない人が
  /// 押すと、壊れているように見える。
  nothingToRestore,

  /// 支払いは済んだが、端末に保存できなかった（チケットだけ）。完了を
  /// 返していないので、次に開いたときに届き直す。
  notSaved,

  /// ストアから失敗が返った。
  failed,
}

/// チケットの購入（と返金）を受け取る。**保存が終わってから戻る。**
/// 新しく受け取ったら true、受け取り済みの取引なら false。
/// 受け取れなければ投げる（完了を返さず、次に開いたときに届き直す）。
typedef OnTicket =
    Future<bool> Function(
      Product product,
      String? purchaseId, {
      required bool revoked,
    });

/// 課金の窓口。
abstract class PurchaseService {
  /// ストアの通知を受け取り始める。
  ///
  /// **[onDelivered] は必須。** 買ったものが届いたら、待っているかどうかに
  /// 関係なくこれを呼ぶ。ストアの通知は購入を始めた瞬間に返ってくるとは
  /// 限らない——アプリを落としている間に決済が通る、家族の承認を待つ、
  /// 5分の上限で待つのをやめた後に届く、別の端末で買ったものが起動時に
  /// 流れてくる。`await` している側だけに返していた頃、**これらは全部
  /// 「払ったのに何も起きない」**になっていた（`復元` を押すまで戻らない）。
  ///
  /// **引数にしてあるのは、渡し忘れと順番間違いを構造的に消すため。**
  /// 別の setter にしていた頃は、通知を受け取り始めたあとに設定することも、
  /// 設定しないまま始めることもできた。消耗型の商品は復元できないので、
  /// 取りこぼすと払った額がそのまま消える。
  /// [onRevoked] は返金・取り消しのとき。**非消耗型（広告を消す）が
  /// 返金されると、StoreKit は取り消し済みの取引を「購入」として流してくる。**
  /// 見分けないと、返金されたのに広告が消えたままになる。
  ///
  /// どちらも `Future` を返す。**受け取りが終わるまで完了通知
  /// （`completePurchase`）を返さない**ため——返すとストアは二度と
  /// 送ってこないので、保存の途中でアプリが落ちると払った額がそのまま消える。
  ///
  /// [onTicket] は消耗型（天才チケット）の購入と返金。こちらだけ取引の番号を渡す。
  Future<void> initialize({
    required Future<void> Function(Product product) onDelivered,
    required Future<void> Function(Product product) onRevoked,
    required OnTicket onTicket,
  });

  /// ストアが使えるか。使えなければ購入の導線を出さない。
  Future<bool> isAvailable();

  /// 表示用の価格（「¥400」など）。取得できなければ null。
  Future<String?> priceOf(Product product);

  Future<PurchaseOutcome> buy(Product product);

  /// 機種変更・再インストール後に購入済みの状態を戻す。
  /// **iOS は復元の導線を出すことが審査の要件**になっている。
  Future<PurchaseOutcome> restore();

  void dispose();
}

/// 課金を扱わない実装。Web 版・テストで使う。
class NoPurchaseService implements PurchaseService {
  @override
  Future<void> initialize({
    required Future<void> Function(Product product) onDelivered,
    required Future<void> Function(Product product) onRevoked,
    required OnTicket onTicket,
  }) async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<String?> priceOf(Product product) async => null;

  @override
  Future<PurchaseOutcome> buy(Product product) async =>
      PurchaseOutcome.unavailable;

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;

  @override
  void dispose() {}
}

/// ストアの課金基盤を使う実装。
class StorePurchaseService implements PurchaseService {
  /// [iap] と待ち時間はテストで差し替えるためのもの。
  StorePurchaseService({
    InAppPurchase? iap,
    this.restoreGrace = const Duration(seconds: 3),
    this.restoreLimit = const Duration(seconds: 20),
  }) : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;

  /// 復元の呼び出しが終わってから、届くのを待つ時間。
  ///
  /// 復元できる購入があれば、呼び出しが終わる頃にはストリームに流れている。
  /// **何も来なければ「対象なし」**で、20秒待たせない。
  final Duration restoreGrace;

  /// 復元の呼び出しそのものの上限。ここを越えたら「繋がらない」。
  /// 届き始めた購入の受け取り（保存）を待つ上限も兼ねる。
  final Duration restoreLimit;

  /// 待っている商品の通知が、ストリームに届き始めたか。
  /// 受け取り（保存）の途中で待ち時間が切れても「対象なし」と言わないため。
  bool _arrived = false;

  /// 届いたものの渡し先。`initialize` で必ず受け取る。
  Future<void> Function(Product product)? _onDelivered;

  /// 返金・取り消しの渡し先。
  Future<void> Function(Product product)? _onRevoked;

  /// 返金・取り消し済みの取引か。
  ///
  /// StoreKit 2 のプラグインは**取り消された取引も「購入」として流してくる**。
  /// 取引の JSON の `revocationDate` で見分ける。
  static bool isRevoked(PurchaseDetails purchase) =>
      _revokedJson(purchase.verificationData.localVerificationData);

  static bool _revokedJson(String? json) {
    if (json == null || json.isEmpty) return false;
    try {
      final decoded = jsonDecode(json);
      return decoded is Map && decoded['revocationDate'] != null;
    } catch (_) {
      return false;
    }
  }

  /// チケットの渡し先。
  OnTicket? _onTicket;

  /// チケットの購入を待つ受け皿（商品ごと）。重ねて押されたら同じものを返す。
  /// 「広告を消す」と復元の [_pending] とは混ぜない。
  final Map<Product, Completer<PurchaseOutcome>> _buyingTicket = {};

  /// チケットの受け取りは1件ずつ。同じ取引が続けて届いたとき、1件目の保存が
  /// 終わる前に2件目が「受け取り済み」として完了を返さないようにする。
  Future<void> _ticketQueue = Future.value();

  StreamSubscription<List<PurchaseDetails>>? _subscription;

  /// 購入・復元の完了を待つ受け皿。結果はストリームで非同期に返ってくるので、
  /// 呼ぶ側が await できる形に変換している。
  Completer<PurchaseOutcome>? _pending;

  /// いま待っている商品ID。**待っていないものを取り違えないため**に持つ。
  String? _pendingId;

  final Map<String, ProductDetails> _products = {};
  bool _queried = false;

  @override
  Future<void> initialize({
    required Future<void> Function(Product product) onDelivered,
    required Future<void> Function(Product product) onRevoked,
    required OnTicket onTicket,
  }) async {
    // **渡し先を先に持つ。** 起動時に残っていた購入は、購読した直後に
    // 流れてくる。先に持っていないと、そのぶんが落ちる。
    _onDelivered = onDelivered;
    _onRevoked = onRevoked;
    _onTicket = onTicket;
    _subscription = _iap.purchaseStream.listen(
      _onUpdate,
      onError: (_) {
        _complete(PurchaseOutcome.failed);
        for (final product in [..._buyingTicket.keys]) {
          _finishTicket(product, PurchaseOutcome.failed);
        }
      },
    );
  }

  Future<void> _onUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      // 知らない商品IDは触らない。取り違えて別のものを渡さないため。
      final product = Product.byId(purchase.productID);
      if (product == null) continue;
      if (product.consumable) {
        await (_ticketQueue = _ticketQueue.then(
          (_) => _onTicketUpdate(product, purchase),
        ));
        continue;
      }
      if (_pending != null &&
          (_pendingId == null || purchase.productID == _pendingId)) {
        _arrived = true;
      }

      // 家族の承認待ち（Ask to Buy）。**取りやめではない。**
      // 承認されたら改めて届くので、ここでは待っている側にそう伝えるだけ。
      if (purchase.status == PurchaseStatus.pending) {
        if (_pendingId == null || purchase.productID == _pendingId) {
          _complete(PurchaseOutcome.pending);
        }
        continue;
      }

      final delivered =
          purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored;

      // 返金された取引。**「購入」として流れてくる**ので、渡す前に見分ける。
      if (delivered && isRevoked(purchase)) {
        try {
          await _onRevoked?.call(product);
          if (purchase.pendingCompletePurchase) {
            unawaited(_iap.completePurchase(purchase));
          }
        } catch (_) {
          // 戻せなかったら完了させない。次の起動でもう一度届く。
        }
        continue;
      }

      // **渡すほうは、待っているかどうかを見ない。** ここを
      // `await` している側だけに返していたので、アプリを落としている間に
      // 決済が通った購入は受け取り手が居ないまま完了通知だけ返され、
      // **払ったのに何も起きない**状態になっていた。
      //
      // **`await` するのは、保存が終わる前に完了通知を返さないため。**
      // 返すとストアは二度と送ってこないので、保存の途中で落ちると
      // 払った額がそのまま消える。
      var received = true;
      if (delivered) {
        try {
          await _onDelivered?.call(product);
        } catch (_) {
          received = false;
        }
      }

      // 結果を `await` している側へ返すのは、待っている商品のときだけ。
      if (_pendingId == null || purchase.productID == _pendingId) {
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

      // 完了通知を返さないと、ストアが同じ購入を送り続ける。
      // **受け取れなかったぶんは返さない。** 次の起動でもう一度届く。
      if (received && purchase.pendingCompletePurchase) {
        unawaited(_iap.completePurchase(purchase));
      }
    }
  }

  /// チケットの通知。復元の結果には関わらない。投げない。
  Future<void> _onTicketUpdate(
    Product product,
    PurchaseDetails purchase,
  ) async {
    switch (purchase.status) {
      case PurchaseStatus.pending:
        return _finishTicket(product, PurchaseOutcome.pending);
      case PurchaseStatus.canceled:
        _finishTicket(product, PurchaseOutcome.canceled);
      case PurchaseStatus.error:
        _finishTicket(product, PurchaseOutcome.failed);
      case PurchaseStatus.purchased || PurchaseStatus.restored:
        final revoked = isRevoked(purchase);
        try {
          final fresh = await _onTicket!(
            product,
            purchase.purchaseID,
            revoked: revoked,
          );
          // 受け取り済みの取引の届き直しは、いま待っている買い物の結果にしない。
          if (fresh && !revoked) {
            _finishTicket(product, PurchaseOutcome.purchased);
          }
        } catch (_) {
          // 完了を返さない。次に開いたときにストアがもう一度送ってくる。
          if (!revoked) _finishTicket(product, PurchaseOutcome.notSaved);
          return;
        }
    }
    if (purchase.pendingCompletePurchase) {
      unawaited(_iap.completePurchase(purchase));
    }
  }

  void _finishTicket(Product product, PurchaseOutcome outcome) =>
      _buyingTicket.remove(product)?.complete(outcome);

  Future<PurchaseOutcome> _buyTicket(Product product) async {
    final running = _buyingTicket[product];
    if (running != null) return running.future;
    // 商品情報を取りに行く前に場所を取る（取得中の2度押しで2回買いに行かない）。
    final waiting = _buyingTicket[product] = Completer<PurchaseOutcome>();
    // 前の買い物の片付けで、次の買い物の受け皿を閉じない。
    void finish(PurchaseOutcome outcome) {
      if (!waiting.isCompleted) _finishTicket(product, outcome);
    }

    try {
      final details = await _load(product);
      // 取得しているあいだに届いた（起動時の再送・家族の承認）。
      if (waiting.isCompleted) return await waiting.future;
      if (details == null) {
        finish(PurchaseOutcome.unavailable);
      } else if (!await _iap.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: details),
      )) {
        finish(PurchaseOutcome.failed);
      }
      return await waiting.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () {
          // 取りやめと決めつけない。後から届けば枚数は増える。
          finish(PurchaseOutcome.pending);
          return PurchaseOutcome.pending;
        },
      );
    } catch (e) {
      // StoreKit が取りやめを例外で返すことがある。「失敗」と出さない。
      finish(
        '$e'.contains('userCancelled')
            ? PurchaseOutcome.canceled
            : PurchaseOutcome.failed,
      );
      return waiting.future;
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
      // まとめて1回だけ問い合わせる。買うたびに聞き直すと待たされる。
      final response = await _iap.queryProductDetails(Product.ids);
      for (final p in response.productDetails) {
        _products[p.id] = p;
      }
      // 圏外で空が返ったときは、次に聞かれたらもう一度取りに行く。
      _queried = _products.isNotEmpty;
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
    if (product.consumable) return _buyTicket(product);
    try {
      final details = await _load(product);
      if (details == null) return PurchaseOutcome.unavailable;

      final completer = Completer<PurchaseOutcome>();
      _pending = completer;
      _pendingId = product.id;
      final param = PurchaseParam(productDetails: details);
      final started = await _iap.buyNonConsumable(purchaseParam: param);
      if (!started) {
        _pending = null;
        _pendingId = null;
        return PurchaseOutcome.failed;
      }
      // ストアの画面から戻ってこない場合に永久に待たないよう上限を置く。
      return await completer.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => PurchaseOutcome.canceled,
      );
    } catch (_) {
      _pending = null;
      _pendingId = null;
      return PurchaseOutcome.failed;
    }
  }

  @override
  Future<PurchaseOutcome> restore() async {
    final completer = Completer<PurchaseOutcome>();
    void release() {
      if (identical(_pending, completer)) {
        _pending = null;
        _pendingId = null;
      }
    }

    try {
      _pending = completer;
      // **復元で戻るのは「広告を消す」だけ。** チケットは消耗型なので戻らない。
      _pendingId = Product.noAds.id;
      _arrived = false;
      await _iap.restorePurchases().timeout(restoreLimit);
    } on TimeoutException {
      release();
      return PurchaseOutcome.unavailable;
    } catch (_) {
      release();
      return PurchaseOutcome.failed;
    }

    // 呼び出しが終わった。戻せる購入があれば、もう流れているか、すぐ来る。
    // **履歴が無いと StoreKit 2 は空のリストを1回流すだけ**なので、
    // 短く待って何も来なければ「対象なし」で返す。
    final outcome = await completer.future.timeout(
      restoreGrace,
      onTimeout: () => PurchaseOutcome.nothingToRestore,
    );
    if (outcome != PurchaseOutcome.nothingToRestore || !_arrived) {
      release();
      return outcome;
    }
    // 届き始めてはいる（受け取りの保存を待っている）。対象なしとは言わない。
    final afterArrival = await completer.future.timeout(
      restoreLimit,
      onTimeout: () => PurchaseOutcome.failed,
    );
    release();
    return afterArrival;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}

PurchaseService createPurchaseService() =>
    kIsWeb ? NoPurchaseService() : StorePurchaseService();
