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

  /// 付与済みの取引の番号（purchaseID）。同じ取引が二度届いても二重に付与しない
  static const grantedKey = 'scout_ticket_granted';
  static const _grantedMax = 300;
  final List<String> _granted = [];

  final PurchaseService _purchases;

  /// ストアの窓口（広告を消すの購入・復元・照合も同じ窓口を使う。通知を聞くのは窓口の1か所だけ）
  PurchaseService get store => _purchases;

  /// 「広告を消す」が届いた・返金されたときの渡し先（`Monetization` が [initialize] の前に入れる）。
  /// 受け取りはここ（[_grant]・[_revoke]）の1か所に集め、広告を消すだけをこの先へ回す。
  /// 渡し先が無いまま届いたら受け取らない（完了通知を返さず、次の起動で届き直す）
  Future<void> Function()? onRemoveAds;
  Future<void> Function()? onRemoveAdsRevoked;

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
      _granted
        ..clear()
        ..addAll(prefs.getStringList(grantedKey) ?? const []);
    } catch (_) {}
    // 受け取るのはここ1か所（_grant）。起動時に残っていた購入もここへ流れてくる
    await _purchases.initialize(onDelivered: _grant, onRevoked: _revoke);
    await _loadStore();
    initialized = true;
    notifyListeners();
  }

  bool _loading = false;

  Future<void> _loadStore() async {
    if (_loading) return;
    _loading = true;
    try {
      if (!storeAvailable) storeAvailable = await _purchases.isAvailable();
      if (storeAvailable) {
        for (final p in Product.values) {
          if (prices[p] != null) continue;
          final price = await _purchases.priceOf(p);
          if (price != null) prices[p] = price;
        }
      }
    } finally {
      _loading = false;
    }
  }

  /// 買う画面を開いたとき：起動時に繋がらず値段が取れていなければ、取り直す
  Future<void> refreshStore() async {
    if (storeAvailable && Product.values.every((p) => prices[p] != null)) return;
    await _loadStore();
    notifyListeners();
  }

  /// 買う。**増やすのは [_grant] のほう**なので、ここでは結果を返すだけ
  Future<PurchaseOutcome> buy(Product p) => _purchases.buy(p);

  /// 届いたものを受け取る。保存が終わってから戻る（終わる前に完了通知を返さないため）。
  /// 付与済みの取引なら何もせず false。保存に失敗したら数を戻して投げる（完了通知を返さず、次の起動で届き直す）
  Future<bool> _grant(Product p, {String? purchaseId}) async {
    if (p == Product.removeAds) {
      final to = onRemoveAds;
      if (to == null) throw StateError('remove ads has no receiver');
      await to();
      return true;
    }
    if (purchaseId != null && _granted.contains(purchaseId)) return false;
    final before = count;
    count += p.tickets;
    if (purchaseId != null) _granted.add(purchaseId);
    if (_granted.length > _grantedMax) _granted.removeRange(0, _granted.length - _grantedMax);
    try {
      await _store();
    } catch (_) {
      count = before;
      if (purchaseId != null) _granted.remove(purchaseId);
      rethrow;
    }
    notifyListeners();
    return true;
  }

  /// 新しく始め直すときなどに、使ったのに受け取れなかったぶんを戻す
  Future<void> refund(int n) async {
    if (n <= 0) return;
    count += n;
    try {
      await _store();
    } catch (_) {}
    notifyListeners();
  }

  /// 返金・取り消し。使い終わったぶんは取り返せないので、残りから引けるだけ引く
  Future<void> _revoke(Product p) async {
    if (p == Product.removeAds) {
      final to = onRemoveAdsRevoked;
      if (to == null) throw StateError('remove ads has no receiver');
      await to();
      return;
    }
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

  /// 枚数を先に書く（番号だけ残って枚数が無い＝払ったのに無い、を避ける。逆なら届き直しで弾けないだけ）
  Future<void> _store() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setInt(key, count)) throw StateError('scout_tickets not saved');
    await prefs.setStringList(grantedKey, _granted);
  }

  @override
  void dispose() {
    _purchases.dispose();
    super.dispose();
  }
}
