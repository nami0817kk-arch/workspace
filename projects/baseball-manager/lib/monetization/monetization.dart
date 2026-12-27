import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_service.dart';
import 'purchase_service.dart';
import 'tickets.dart';

/// 疲れを取る動画を見たときの答え。
enum RecoveryGate {
  /// 取ってよい（広告を消した人・動画を見終えた）。
  granted,

  /// 動画を途中で閉じた。
  declined,

  /// 動画を読み込めていない（通信なし・在庫切れ）。**タダでは取らせない**。
  unavailable,

  /// 動画はあったが表示に失敗した。**タダでは取らせない**。
  showFailed,
}

/// 広告と「広告を消す」の決まり（無料＋広告＋広告を消す 370円。護送ボートと同じ。2026-10-21）。
///
/// - 全画面広告: 年が変わる節目で、4年に1回。13歳になるまで（少年野球のあいだ）と、広告を消した人には出さない。
///   選択の途中には出さない（年を進めた直後に、少し置いてから出す）。
/// - 動画広告: 疲れがたまった年に1度、見ると疲れが大きく抜ける（任意）。読み込めていないときは出さない。
/// - 広告を消す: 全画面広告が出なくなり、動画の特典も動画なしで使える。
/// - 継承ブースト(2026-10-25): 買い切り。効き目は `legacyBoost` を見る側で。育成サポート・からだ守りは 2026-10-31 に不要と決めて外した。
/// - 天才チケット(2026-12-27): 消耗型。残り枚数は [tickets]。広告や継承ポイントには何も効かない。
class Monetization extends ChangeNotifier {
  Monetization(this._prefs, {AdService? ads, PurchaseService? store})
      : ads = ads ?? NoOpAdService(),
        store = store ?? NoOpPurchaseService() {
    tickets.addListener(notifyListeners);
  }

  /// 全画面広告を出す間隔（年）。
  static const interstitialEvery = 4;

  /// 全画面広告を出さない年齢（これ未満は少年野球のあいだ）。
  static const interstitialFromAge = 13;

  final SharedPreferences _prefs;
  final AdService ads;
  final PurchaseService store;

  /// 天才チケットの残り。セーブではなく端末に置く(選手を始め直しても、データを消しても残る)。
  late final tickets = Tickets(_prefs, key: 'baseball_genius_ticket_v1');

  /// 天才チケットの入口を出すか(課金の無い Web 版では出さない)。
  bool get sellsTickets => store is! NoOpPurchaseService;

  static const _adFreeKey = 'baseball_adFree';
  static const _yearsKey = 'baseball_yearsSinceAd';

  bool get adFree => _prefs.getBool(_adFreeKey) ?? false;

  static String _ownKey(String id) => 'baseball_owned_$id';

  /// その商品を持っているか(広告を消す は `adFree`)。
  bool owns(String id) => id == PurchaseService.removeAdsId
      ? adFree
      : (_prefs.getBool(_ownKey(id)) ?? false);

  /// 継承ブースト: 引退のたびの継承ポイントが2倍。
  bool get legacyBoost => owns(PurchaseService.legacyBoostId);

  Future<void> _setOwned(String id, bool v) async {
    if (id == PurchaseService.removeAdsId) {
      v ? await _setAdFree() : await _clearAdFree();
      return;
    }
    if (owns(id) == v) return;
    await _prefs.setBool(_ownKey(id), v);
    notifyListeners();
  }

  Future<void> start() async {
    store.onDelivered = (id) async {
      if (!PurchaseService.allIds.contains(id)) return;
      _deliveries++;
      await _setOwned(id, true);
    };
    store.onRevoked = (id) async {
      if (!PurchaseService.allIds.contains(id)) return;
      // 家族から共有された分や買い直した分など、ほかに有効な取引が残っていれば戻さない
      final seen = _deliveries;
      if (await store.hasEntitlement(id) == true || seen != _deliveries) return;
      await _setOwned(id, false);
    };
    store.onTicket = (id, purchaseId, {required revoked}) async {
      final n = PurchaseService.ticketPacks[id]!;
      if (!revoked) return tickets.grant(n, purchaseId);
      await tickets.revoke(n, purchaseId);
      return false;
    };
    try {
      await store.initialize();
    } catch (_) {
      // ストアの準備に失敗しても、広告は準備する
    }
    // 購入記録との照合を先に済ませる（再インストール後に買った人の端末で広告の準備をしない）
    try {
      await _reconcile().timeout(const Duration(seconds: 3));
    } catch (_) {}
    if (!adFree) {
      try {
        await ads.initialize();
      } catch (_) {}
    }
  }

  /// 届いた購入の数。照合の最中に購入が届いたら、古い記録での判定を捨てるために使う。
  int _deliveries = 0;

  /// 端末の購入記録と照らし合わせる。閉じている間に返金された分を戻し、
  /// 再インストール後は「購入を復元」を押さなくても広告なしに戻す。記録が読めなければ何もしない。
  Future<void> _reconcile() async {
    final seen = _deliveries;
    for (final id in PurchaseService.allIds) {
      final e = await store.hasEntitlement(id);
      if (e == true && !owns(id)) await _setOwned(id, true);
      if (e == false && owns(id) && seen == _deliveries) {
        await _setOwned(id, false);
      }
    }
  }

  Future<void> _clearAdFree() async {
    if (!adFree) return;
    await _prefs.setBool(_adFreeKey, false);
    // 戻ってすぐの年替わりで全画面広告が出ないよう、数えは始めから
    await _prefs.setInt(_yearsKey, 0);
    notifyListeners();
    try {
      await ads.initialize();
    } catch (_) {}
  }

  /// アプリが前面に戻ったときに呼ぶ。期限切れの広告を読み直す。
  void refreshAds() {
    if (!adFree) ads.ensureLoaded();
  }

  Future<void> _setAdFree() async {
    // 読み込み済みの広告と、電波が無いときの読み直しを止める
    if (!adFree) ads.dispose();
    await _prefs.setBool(_adFreeKey, true);
    notifyListeners();
  }

  /// 年が変わって [age] 歳になった。出す番なら全画面広告を出し、閉じるまで待つ。出したら true。
  ///
  /// 出せなかった（在庫なし・アプリが裏）ときは数え直さず、次の年にもう一度試す。
  Future<bool> afterYear(int age) async {
    if (adFree || age < interstitialFromAge) return false;
    final n = (_prefs.getInt(_yearsKey) ?? 0) + 1;
    if (n < interstitialEvery) {
      await _prefs.setInt(_yearsKey, n);
      return false;
    }
    if (!_foreground || !ads.isInterstitialReady) {
      // 次の年に出せるよう、いまのうちに読んでおく
      ads.ensureLoaded();
      await _prefs.setInt(_yearsKey, n);
      return false;
    }
    // 出す前に数え直しておく（広告の途中で終了されても、続けて出ないように）
    await _prefs.setInt(_yearsKey, 0);
    final shown = await ads.showInterstitialAd();
    if (!shown) await _prefs.setInt(_yearsKey, n);
    return shown;
  }

  /// 疲れを取る特典の前に呼ぶ。広告を消した人はそのまま、それ以外は動画を1本見てもらう。
  Future<RecoveryGate> beforeRecovery({void Function()? onWaiting}) async {
    if (adFree) return RecoveryGate.granted;
    if (!ads.isRewardedAdReady) {
      ads.ensureLoaded();
      onWaiting?.call();
      if (!await ads.waitForRewarded(const Duration(seconds: 6))) {
        return adFree ? RecoveryGate.granted : RecoveryGate.unavailable;
      }
    }
    // 待っている間にアプリを裏へ回したなら出さない
    if (!_foreground) return RecoveryGate.unavailable;
    final r = await ads.showRewardedAd();
    // 動画を見ている間に「広告を消す」が届いた（家族の承認など）なら、そのまま渡す
    if (adFree) return RecoveryGate.granted;
    return switch (r) {
      RewardResult.earned => RecoveryGate.granted,
      RewardResult.closedEarly => RecoveryGate.declined,
      RewardResult.unavailable => RecoveryGate.unavailable,
      RewardResult.showFailed => RecoveryGate.showFailed,
    };
  }

  bool get _foreground {
    try {
      return (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) == AppLifecycleState.resumed;
    } catch (_) {
      return true; // 画面の仕組みが無い所（単体テスト）
    }
  }

  /// 動画のボタンに「動画」の印を付けるか（広告を消した人以外は、いつも動画が要る）。
  bool get needsAd => !adFree;

  Future<bool> get canBuy async => !adFree && await store.isAvailable();
  Future<String?> get price => priceOf(PurchaseService.removeAdsId);

  /// ストアに繋がるか(購入の項目を出すか)。
  Future<bool> get storeAvailable => store.isAvailable();
  Future<String?> priceOf(String id) async =>
      displayPrice(await store.priceLabel(id));

  /// 広告を消す を買う(前からの呼び名)。
  Future<PurchaseOutcome> buy() => buyItem(PurchaseService.removeAdsId);

  /// 商品を買う。届いた時点で onDelivered が特典を付けているが、念のためここでも立てる。
  Future<PurchaseOutcome> buyItem(String id) async {
    final r = await store.buy(id);
    // チケットの枚数を増やすのは、取引の番号が分かる onTicket だけ
    if (r == PurchaseOutcome.purchased && PurchaseService.allIds.contains(id)) {
      await _setOwned(id, true);
    }
    return r;
  }

  /// 全部の商品を復元する(届いたぶんは onDelivered で付く)。
  Future<PurchaseOutcome> restore() => store.restore();
}

/// ストアの価格を、同梱フォント(NotoSansJP)にある字で出す。
/// App Store は日本の価格を半角の「¥」(U+00A5)で返すが、同梱フォントには無い(全角の「￥」はある)。
/// 端末のフォントが補う見込みでも当て推量にしない(docs/app-pitfalls.md 6番。2026-11-03)。
String? displayPrice(String? p) => p?.replaceAll('\u00A5', '\uFFE5');
