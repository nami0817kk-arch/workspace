import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_service.dart';
import 'purchase_service.dart';
import 'tickets.dart';

/// 広告と課金の状態を持ち、いつ広告を出すかを決める。
///
/// **セーブデータではなく端末側（SharedPreferences）に置く。** 購入は
/// ストアのアカウントに紐づくもので、どのキャリアを遊んでいるかとは
/// 関係がない。引き継ぎコードにも載せない（他人の端末へ購入が移ってしまう）。
class Monetization extends ChangeNotifier {
  Monetization({AdService? ads, PurchaseService? purchases, this.ticketSaved})
    : _ads = ads ?? createAdService(),
      _purchases = purchases ?? createPurchaseService();

  static const String _noAdsKey = 'monetize.noAds';
  static const String _ticketKey = 'monetize.geniusTicket';

  /// 使いかけのチケットの印が、選手のセーブに書いてあるか。開いたときに読む。
  final Future<bool> Function(String token)? ticketSaved;

  /// 天才チケットの残り。セーブではなく端末に置く。
  /// 売っていない環境（ブラウザ版・テスト）と、準備ができるまでは null。
  Tickets? tickets;

  /// **何シーズン終えたら広告を出し始めるか。**
  ///
  /// 前は `freeSeasons = 3`（＝最初の2回の季末が無料）だったが、
  /// **広告が出る場所は季末しか無く、1キャリアは 18.6季**なので、
  /// 無料にするぶんがそのまま上限を削る。1 にして「1季目の終わりから」
  /// にした（2026-09-26、ユーザーの判断「少し上げる」）。
  ///
  /// 数え方は `seasonsPlayed >= adsFromSeason`。1季目を終えた時点で
  /// `seasonsPlayed == 1` なので、**1 なら1季目の終わりから出る**。
  static const int adsFromSeason = 1;

  /// 広告と広告のあいだに必ず空ける時間。
  ///
  /// シーズンは自動で飛ばせるので、間隔を置かないと連続で出る。
  /// **ここは遊ぶ側を守るための線**で、飛ばして遊ぶ人にだけ効く
  /// （1シーズンを手で進めれば数十分かかるので、普通は当たらない）。
  static const Duration adInterval = Duration(minutes: 3);

  final AdService _ads;
  final PurchaseService _purchases;

  bool initialized = false;

  /// 広告を消す買い切りを持っているか。
  bool noAds = false;

  /// ストアが使えるか。使えない環境では購入の導線を出さない。
  bool storeAvailable = false;

  /// 表示用の価格。取れていなければ null。
  final Map<Product, String> prices = {};

  DateTime? _lastAd;

  /// 広告ユニットIDがテスト用のままか。設定画面に注意を出すために見る。
  bool get usingTestAdUnit => !kIsWeb && AdMobAdService.isUsingTestUnitId;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    noAds = prefs.getBool(_noAdsKey) ?? false;
    if (_purchases is! NoPurchaseService) {
      final box = Tickets(prefs, key: _ticketKey);
      // 使う途中で落ちた1枚を、選手を始められるようになる前に片付ける。
      final saved = ticketSaved;
      if (saved != null) {
        try {
          await box.settle(saved);
        } catch (_) {
          // 片付けは、次に使うときか次に開いたときにもう一度行う。
        }
      }
      tickets = box..addListener(notifyListeners);
      notifyListeners();
    }

    if (!noAds) await _ads.initialize();
    // **受け取るのはここ1か所（`_grant`）。** 買った瞬間に `buy()` の側で
    // 渡していた頃、アプリを落としている間に決済が通った購入は誰も
    // 受け取らなかった。`initialize` の引数にしてあるので、渡し忘れると
    // コンパイルが通らない。
    await _purchases.initialize(
      onDelivered: _grant,
      onRevoked: _revoke,
      onTicket: _ticket,
    );
    await refreshPrices();
    initialized = true;
    notifyListeners();
  }

  /// 値段を取り直す。圏外で開いたときのために、買う画面からも呼ぶ。
  Future<void> refreshPrices() async {
    storeAvailable = await _purchases.isAvailable();
    if (storeAvailable) {
      for (final product in Product.values) {
        final price = await _purchases.priceOf(product);
        // 同梱フォントに半角の「¥」（U+00A5）が無い（docs/app-pitfalls.md 6番）。
        if (price != null) {
          prices[product] = price.replaceAll('\u00A5', '\uFFE5');
        }
      }
    }
    notifyListeners();
  }

  /// チケットの購入と返金を受け取る。枚数を動かすのはここだけ。
  Future<bool> _ticket(
    Product product,
    String? purchaseId, {
    required bool revoked,
  }) async {
    final box = tickets!;
    if (!revoked) return box.grant(product.tickets, purchaseId);
    await box.revoke(product.tickets, purchaseId);
    return false;
  }

  /// いま広告を出してよいか。**判定と表示が同じここを読む。**
  ///
  /// 純粋な関数にしてあるのはテストのため。時計を渡せないと、
  /// 「4分あいているか」を確かめる方法が無くなる。
  bool shouldShowSeasonAd({required int seasonsPlayed, DateTime? now}) {
    if (noAds) return false;
    if (seasonsPlayed < adsFromSeason) return false;
    final last = _lastAd;
    if (last == null) return true;
    return (now ?? DateTime.now()).difference(last) >= adInterval;
  }

  /// シーズンの切れ目に出す全画面広告。閉じられるまで待つ。
  ///
  /// 在庫が無ければ [AdService] 側が何もせずに戻るので、広告のせいで
  /// シーズンが進まなくなることはない。
  ///
  /// **実際に出せたら true。** 呼ぶ側がこれを見て、広告を閉じた直後に
  /// 星を頼まないようにしている（`ReviewPrompt`）。
  Future<bool> showSeasonAd({
    required int seasonsPlayed,
    DateTime? now,
  }) async {
    if (!shouldShowSeasonAd(seasonsPlayed: seasonsPlayed, now: now)) {
      return false;
    }
    final at = now ?? DateTime.now();
    // **出せた回だけ間隔を数える。** 前は出す前に記録していたので、
    // 在庫が無くて何も起きなかった回まで「出した」ことになり、
    // **見せていないのに次の機会が潰れていた**（広告の在庫は毎回あるとは
    // 限らないので、そのぶんそのまま収入が消える）。
    // 遊ぶ側から見ても、出ていないものを数える理由は無い。
    if (!await _ads.showInterstitial()) return false;
    _lastAd = at;
    return true;
  }

  /// 買う。**受け取るのは [_grant] のほう**なので、ここでは結果を返すだけ。
  Future<PurchaseOutcome> buy(Product product) => _purchases.buy(product);

  Future<PurchaseOutcome> restore() => _purchases.restore();

  /// 届いたものを受け取る。ストアから流れてきたぶんも、買った直後のぶんも、
  /// 復元したぶんも、全部ここを通る。
  Future<void> _grant(Product product) async {
    if (product != Product.noAds) return;
    if (noAds) return;
    noAds = true;
    // もう出さないので、読み込み済みの広告も手放す。
    _ads.dispose();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_noAdsKey, true);
    notifyListeners();
  }

  /// 返金・取り消しで戻す。**買った状態のまま残さない。**
  Future<void> _revoke(Product product) async {
    if (product != Product.noAds) return;
    if (!noAds) return;
    noAds = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_noAdsKey, false);
    // 買った時点で手放しているので、広告を出せるように初期化し直す。
    await _ads.initialize();
    notifyListeners();
  }

  @override
  void dispose() {
    _ads.dispose();
    _purchases.dispose();
    super.dispose();
  }
}
