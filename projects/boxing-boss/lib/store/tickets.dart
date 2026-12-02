import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'purchase_service.dart';

/// スカウトチケットの残り枚数と、買う窓口。
///
/// **枚数はセーブデータではなく端末（SharedPreferences）に置く。** 買ったものはストアの
/// アカウントに紐づくもので、どのゲームを遊んでいるかとは関係がない。新しく始め直しても消えない。
/// ただし消耗型なので、アプリを消して入れ直すと戻らない（Apple の決まり。ストアの説明に書く）。
class Tickets extends ChangeNotifier {
  Tickets({PurchaseService? purchases}) : _purchases = purchases ?? createPurchaseService();

  /// ストアに繋がない（テスト・起動直後の既定）
  Tickets.offline() : _purchases = NoPurchaseService();

  static const key = 'scout_tickets';

  final PurchaseService _purchases;

  /// 残り枚数
  int count = 0;

  bool initialized = false;

  /// ストアが使えるか。使えない環境では買う導線を出さない
  bool storeAvailable = false;

  /// 表示用の価格。取れていなければ無い
  final Map<Product, String> prices = {};

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      count = prefs.getInt(key) ?? 0;
    } catch (_) {}
    // 受け取るのはここ1か所（_grant）。起動時に残っていた購入もここへ流れてくる
    await _purchases.initialize(onDelivered: _grant, onRevoked: _revoke);
    storeAvailable = await _purchases.isAvailable();
    if (storeAvailable) {
      for (final p in Product.values) {
        final price = await _purchases.priceOf(p);
        if (price != null) prices[p] = price;
      }
    }
    initialized = true;
    notifyListeners();
  }

  /// 買う。**増やすのは [_grant] のほう**なので、ここでは結果を返すだけ
  Future<PurchaseOutcome> buy(Product p) => _purchases.buy(p);

  /// 届いたものを受け取る。保存が終わってから戻る（終わる前に完了通知を返さないため）
  Future<void> _grant(Product p) async {
    count += p.tickets;
    await _store();
    notifyListeners();
  }

  /// 返金・取り消し。使い終わったぶんは取り返せないので、残りから引けるだけ引く
  Future<void> _revoke(Product p) async {
    count = math.max(0, count - p.tickets);
    await _store();
    notifyListeners();
  }

  /// 1枚使う。無ければ false
  Future<bool> spend() async {
    if (count <= 0) return false;
    count--;
    await _store();
    notifyListeners();
    return true;
  }

  Future<void> _store() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, count);
  }

  @override
  void dispose() {
    _purchases.dispose();
    super.dispose();
  }
}
