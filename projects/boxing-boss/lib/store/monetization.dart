import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_service.dart';
import 'purchase_service.dart';
import 'tickets.dart';

/// 全画面広告と「広告を消す」の決まり（2026-12-04 ユーザー承認）。
///
/// - 全画面広告は「次の週へ」を押したとき、ゲーム内で [every] 週（3か月）に1回。前に出してから実時間で [minGap] はあける。
///   ゲームを始めて最初の [graceWeeks] 週（1年）は出さない。その週に自分の選手の試合があった進め方では出さず、次の機会に回す
///   （試合の結果のすぐ後に広告を挟まない）。出せなければ進行を止めない。最後に出した週と時刻は端末に残す。
/// - 動画広告（リワード）とバナーは置かない。
/// - 広告を消す（370円・買い切り）を買った人は全画面広告が出ないだけ。スカウトチケットの効き目は何も変わらない。
/// - 「広告を消す」を勧める案内・ポップアップは出さない。買うのはジムの設定（歯車）から。
class Monetization extends ChangeNotifier {
  Monetization(this._prefs, {required this.tickets, AdService? ads}) : ads = ads ?? NoOpAdService();

  /// 何週ごとに出すか（13週＝3か月）
  static const every = 13;

  /// 始めてから出さない週（最初の1年）
  static const graceWeeks = 52;

  /// 前に出してから実時間であける間
  static const minGap = Duration(minutes: 3);

  /// 出す番の何週前から広告を読み込んでおくか（押した時に在庫が無くて見送り、を減らす）
  static const preloadWeeks = 2;

  static const adFreeKey = 'adFree';
  static const lastWeekKey = 'adLastWeek';
  static const lastAtKey = 'adLastAt';
  static const shownKey = 'interstitialsShown';

  final SharedPreferences _prefs;
  final AdService ads;

  /// ストアの窓口はチケットと同じもの（通知を聞くのは1か所）
  final Tickets tickets;
  PurchaseService get _store => tickets.store;

  /// 時刻の取り方（テストで差し替える）
  DateTime Function() clock = DateTime.now;

  bool get adFree => _prefs.getBool(adFreeKey) ?? false;

  /// これまでに出した全画面広告の数（端末に残る）
  int get interstitialsShown => _prefs.getInt(shownKey) ?? 0;

  /// 届いた「広告を消す」の数。照合の最中に購入が届いたら、古い記録での判定を捨てるために使う
  int _deliveries = 0;

  /// ストアにつなぎ、購入記録と照らし合わせてから、広告を消していなければ広告の準備をする。
  /// チケットの受け取り口に「広告を消す」の渡し先を入れてから、チケットを始める（起動時に残っていた購入も取りこぼさない）
  Future<void> start() async {
    tickets.onRemoveAds = () async {
      _deliveries++;
      await _setAdFree();
    };
    tickets.onRemoveAdsRevoked = () async {
      // 家族から共有された分や買い直した分など、ほかに有効な取引が残っていれば広告は戻さない
      final seen = _deliveries;
      if (await _store.hasEntitlement() == true || seen != _deliveries) return;
      await _clearAdFree();
    };
    try {
      // 値段の問い合わせが長引いても広告の準備を待たせない（チケットの準備は裏で続く。通知の購読は最初に済んでいる）
      await tickets.initialize().timeout(const Duration(seconds: 5));
    } catch (_) {
      // ストアの準備に失敗しても、広告は準備する
    }
    // 再インストール後は「購入を復元」を押さなくても広告なしに戻す。閉じている間の返金はここで戻す
    try {
      await _reconcile().timeout(const Duration(seconds: 3));
    } catch (_) {}
    if (!adFree) await _startAds();
  }

  /// 広告の準備が済んでいるか（二重に準備しない。広告を消したら止めて、返金で戻したらもう一度）
  bool _adsStarted = false;

  Future<void> _startAds() async {
    if (_adsStarted) return;
    _adsStarted = true;
    try {
      await ads.initialize();
    } catch (_) {}
  }

  Future<void> _reconcile() async {
    final seen = _deliveries;
    final e = await _store.hasEntitlement();
    if (e == true && !adFree) await _setAdFree();
    if (e == false && adFree && seen == _deliveries) await _clearAdFree();
  }

  Future<void> _setAdFree() async {
    // 読み込み済みの広告と、読み直しの予約を止める
    if (!adFree) {
      ads.dispose();
      _adsStarted = false;
    }
    if (!await _prefs.setBool(adFreeKey, true)) throw StateError('adFree not saved');
    notifyListeners();
  }

  /// 返金されたら広告を戻す。戻してすぐの「次の週へ」で出ないよう、時刻だけ今にする
  Future<void> _clearAdFree() async {
    if (!adFree) return;
    await _prefs.setBool(adFreeKey, false);
    await _prefs.setInt(lastAtKey, clock().millisecondsSinceEpoch);
    notifyListeners();
    await _startAds();
  }

  /// その週（[week]）に全画面広告を出す番か。[foughtThisWeek] は、その週に自分の選手の試合があったか
  bool dueAt(int week, {bool foughtThisWeek = false}) {
    if (adFree || foughtThisWeek || week < graceWeeks) return false;
    final lw = _prefs.getInt(lastWeekKey);
    // 新しく始め直して週が戻ったときは、前の記録を見ない
    if (lw != null && lw <= week && week - lw < every) return false;
    final la = _prefs.getInt(lastAtKey);
    if (la != null) {
      final since = clock().difference(DateTime.fromMillisecondsSinceEpoch(la));
      if (!since.isNegative && since < minGap) return false;
    }
    return true;
  }

  /// 次に出す番の週（読み込みを始める目安）
  int nextDueWeek(int week) {
    final lw = _prefs.getInt(lastWeekKey);
    final byGap = lw != null && lw <= week ? lw + every : graceWeeks;
    return byGap < graceWeeks ? graceWeeks : byGap;
  }

  /// 「次の週へ」で週を進める直前に呼ぶ。番なら全画面広告を出し、閉じるまで待つ。出したら true。
  /// 在庫が無い・裏に回っている・出せなかったときは記録を変えず、次の「次の週へ」に回す（進行は止めない）
  Future<bool> beforeNextWeek(int week, {required bool foughtThisWeek}) async {
    if (!dueAt(week, foughtThisWeek: foughtThisWeek)) {
      _preload(week);
      return false;
    }
    if (!_foreground) return false;
    if (!ads.isInterstitialReady) {
      // 押してから待たせない。読み始めて、次の「次の週へ」で出す
      ads.ensureLoaded();
      return false;
    }
    // 出す前に記録する（広告の途中でアプリを落とされても、次の操作で続けて出ないように）
    final prevWeek = _prefs.getInt(lastWeekKey), prevAt = _prefs.getInt(lastAtKey);
    await _prefs.setInt(lastWeekKey, week);
    await _prefs.setInt(lastAtKey, clock().millisecondsSinceEpoch);
    var shown = false;
    try {
      shown = await ads.showInterstitialAd();
    } catch (_) {}
    if (shown) {
      await _prefs.setInt(shownKey, interstitialsShown + 1);
    } else {
      prevWeek == null ? await _prefs.remove(lastWeekKey) : await _prefs.setInt(lastWeekKey, prevWeek);
      prevAt == null ? await _prefs.remove(lastAtKey) : await _prefs.setInt(lastAtKey, prevAt);
    }
    return shown;
  }

  /// 出す番が近ければ読み込んでおく
  void _preload(int week) {
    if (adFree || ads.isInterstitialReady) return;
    if (nextDueWeek(week) - week <= preloadWeeks) ads.ensureLoaded();
  }

  /// アプリが前面にあるか（分からないときは前面とみなす）
  bool get _foreground {
    try {
      return (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) == AppLifecycleState.resumed;
    } catch (_) {
      return true; // 画面の仕組みが無い所（単体テスト）
    }
  }

  Future<String?> get price => _store.priceOf(Product.removeAds);
  Future<bool> get canBuy async => !adFree && await _store.isAvailable();

  /// 買う。広告を消すのは届いたとき（Tickets → onRemoveAds）。ここでは結果を返すだけ
  Future<PurchaseOutcome> buy() => _store.buy(Product.removeAds);

  /// 購入を復元。届いた分は onRemoveAds で広告なしになる
  Future<PurchaseOutcome> restore() => _store.restore();
}

/// 値段の表示用。同梱フォント（NotoSansJP）には半角の「¥」が無いので、全角の「￥」にそろえる
String displayPrice(String price) => price.replaceAll('¥', '￥');
