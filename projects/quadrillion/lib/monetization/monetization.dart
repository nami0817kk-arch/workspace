import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_service.dart';
import 'purchase_service.dart';
import 'tickets.dart';

/// 動画と引き換えの助けを渡してよいかの答え。
enum RewardGate {
  /// 渡してよい（動画を最後まで見た）。
  granted,

  /// 動画を途中で閉じた。渡さない。
  declined,

  /// 動画を読み込めていない（通信なし・在庫切れ）。**タダでは渡さない**。
  unavailable,

  /// 動画はあったが表示に失敗した。**タダでは渡さない**。
  showFailed,

  /// 今日の回数を使い切った。
  limit,
}

/// クアドリリオンゲームの広告と課金の決まり（2026-11-30 ユーザー決定）。
///
/// - 全画面広告: ゲームの中の最初の6か月は出さない。7か月目から、3か月ごと（四半期の決算＝経営会議の月）に1回。
///   「まとめて進める」で何か月も進めたときも、その報告のあとに1回だけ。出すのは月の報告の「続ける」を押したとき。
///   在庫が無い・読み込みに失敗した・期限切れなら出さずに進む（遊びを止めない。出せなかった回は次へ持ち越さない）。
///   動画を見た直後（[rewardedCooldown]）は重ねない。「広告を消す」を買った人には出さない。
/// - 動画（リワード）: 見終えると社長の時間が今月だけ +20時間（1か月に1回・1日に [rewardsPerDay] 回まで）。
///   **「広告を消す」を買った人も、自分で選んで見られる**（全画面広告だけが消える商品なので。タダでは渡さない）。
/// - 買い切り（非消耗型）は2つ: 広告を消す 600円・セーブを増やす 400円（セーブの枠 1→3）。
/// - 消耗型は「右腕の紹介状」1枚 300円・3枚 800円（1.4.0。2026-12-27 ユーザー決定）。1枚で、自分で決めた右腕を1人迎える。
///   お金・時間を直接増やす形や、運で中身が変わる形では売らない。残りの枚数は [tickets]。
///   手に入れる入口は、ストアからの通知（onDelivered）だけ（docs/app-pitfalls.md 1番）。
class Monetization extends ChangeNotifier {
  Monetization(this._prefs, {AdService? ads, PurchaseService? store})
      : ads = ads ?? NoOpAdService(),
        store = store ?? NoOpPurchaseService(),
        tickets = Tickets(_prefs, key: ticketKey) {
    tickets.addListener(notifyListeners);
  }

  /// 全画面広告を出さない、はじめの月数（turn が 0〜5 の6か月。7か月目＝turn 6 から出る）
  static const freeMonths = 6;

  /// 全画面広告の間隔（月）。四半期の決算（経営会議）の月に合わせる
  static const everyMonths = 3;

  /// 動画1本で足す社長の時間
  static const rewardHours = 20.0;

  /// 動画の助けを受け取れる、1日の回数
  static const rewardsPerDay = 3;

  /// 動画を見たあと、全画面広告を重ねない間
  static const rewardedCooldown = Duration(minutes: 2);

  /// 全画面広告を、在庫が届くまで待つ上限（続けるを押してから）
  static const interstitialWait = Duration(seconds: 2);

  static const ticketKey = 'armTickets';

  /// 右腕の紹介状の残り
  final Tickets tickets;

  static const adFreeKey = 'adFree';
  static String ownKey(String id) => 'own:$id';
  static const rewardDayKey = 'rewardDay', rewardCountKey = 'rewardCount', shownKey = 'interstitialsShown';

  final SharedPreferences _prefs;
  final AdService ads;
  final PurchaseService store;

  /// 時刻の取り方（テストで差し替える）
  DateTime Function() clock = DateTime.now;

  // ===== 持っているもの =====
  bool get adFree => _prefs.getBool(adFreeKey) ?? false;

  /// セーブを増やすを持っているか
  bool get moreSlots => _prefs.getBool(ownKey(PurchaseService.saveSlotsId)) ?? false;

  bool owns(String id) => id == PurchaseService.removeAdsId ? adFree : (_prefs.getBool(ownKey(id)) ?? false);

  /// 使えるセーブの枠の数（無課金は1つ、セーブを増やすで3つ）
  int get slotLimit => moreSlots ? 3 : 1;

  /// その枠を使えるか（読み込み・新しく始める）。鍵のかかった枠のセーブは消さずに残す
  bool slotOpen(int slot) => slot >= 1 && slot <= slotLimit;

  /// 届いた購入の数。照合の最中に購入が届いたら、古い記録での判定を捨てるために使う
  int _deliveries = 0;

  /// 広告の SDK を始めたか（「広告を消す」を買った人は、動画のボタンを押すまで始めない）
  bool _adsStarted = false;

  /// [ticketSaved] は、使いかけの紹介状の印がセーブに残っているか。使っている途中で落ちた1枚を、購読より先に片付ける
  Future<void> start({Future<bool> Function(String token)? ticketSaved}) async {
    if (ticketSaved != null) await tickets.settle(ticketSaved);
    store.onTicket = (n, id, {required revoked}) async {
      if (!revoked) return tickets.grant(n, id);
      await tickets.revoke(n, id);
      return true;
    };
    store.onDelivered = (id) async {
      if (!PurchaseService.allIds.contains(id)) return;
      _deliveries++;
      await _setOwn(id, true);
    };
    store.onRevoked = (id) async {
      if (!PurchaseService.allIds.contains(id)) return;
      // 家族から共有された分や買い直した分など、ほかに有効な取引が残っていれば戻さない
      final seen = _deliveries;
      if (await store.hasEntitlement(id) == true || seen != _deliveries) return;
      await _setOwn(id, false);
    };
    try {
      await store.initialize();
    } catch (_) {
      // ストアの準備に失敗しても、広告は準備する
    }
    // 購入記録との照合を先に済ませる（再インストール後は「購入を復元」を押さなくても戻る）
    try {
      await _reconcile().timeout(const Duration(seconds: 3));
    } catch (_) {}
    if (!adFree) await _startAds();
  }

  Future<void> _startAds() async {
    if (_adsStarted) return;
    _adsStarted = true;
    try {
      await ads.initialize();
    } catch (_) {}
  }

  /// 端末の購入記録と照らし合わせる。閉じている間に返金された分を戻し、再インストール後は自動で戻す。
  /// 記録が読めなければ（null）何もしない
  Future<void> _reconcile() async {
    final seen = _deliveries;
    for (final id in PurchaseService.allIds) {
      final e = await store.hasEntitlement(id);
      if (e == true && !owns(id)) await _setOwn(id, true);
      if (e == false && owns(id) && seen == _deliveries) await _setOwn(id, false);
    }
  }

  Future<void> _setOwn(String id, bool v) async {
    if (owns(id) == v) return;
    if (id == PurchaseService.removeAdsId) {
      await _prefs.setBool(adFreeKey, v);
      if (v) {
        // 読み込み済みの全画面広告と、頼んでいた読み込みをやめる。動画は残す
        _due = false;
        ads.dropInterstitial();
      } else {
        // 返金された。全画面広告を戻す（次の四半期から）
        await _startAds();
      }
    } else {
      await _prefs.setBool(ownKey(id), v);
    }
    notifyListeners();
  }

  /// アプリが前面に戻ったときに呼ぶ。番の全画面広告が期限切れなら読み直す
  void refreshAds() {
    if (_adsStarted) ads.ensureLoaded();
  }

  /// 動画のボタンが画面に出たときに呼ぶ。手元に無ければ読み始める（起動時には読まない。1.2.0）。
  /// 「広告を消す」を買った人は、ボタンを押すまで SDK を始めない
  void prepareReward() {
    if (_adsStarted && rewardsLeftToday > 0) ads.prepareRewarded();
  }

  // ===== 全画面広告 =====
  /// その月（turn。はじめの月が 0）が全画面広告の月か。7か月目（turn 6）から3か月ごと
  static bool isAdMonth(int turn) => turn >= freeMonths && turn % everyMonths == 0;

  /// [from] から [to] へ進めるあいだに、全画面広告の月を通ったか（まとめて進めても1回に数える）
  static bool crossesAdMonth(int from, int to) {
    for (var t = from + 1; t <= to; t++) {
      if (isAdMonth(t)) return true;
    }
    return false;
  }

  /// 次の「続ける」で全画面広告を出す番か（アプリの中だけ。落とされたら持ち越さない）
  bool _due = false;
  bool get interstitialDue => _due && !adFree;

  /// 月を進めたあとに呼ぶ（進める前と後の turn）。広告の月を通ったら番にし、読み込みを始める（報告を読んでいる間に届く）。
  /// **番が決まってから読む**。1.1.0 は番の前の月から読んでいて、その月でやめた人・番の月に出せなかった人の分が無駄になっていた
  void afterAdvance(int from, int to) {
    if (adFree || to <= from) return;
    if (crossesAdMonth(from, to)) _due = true;
    if (_due) ads.prepareInterstitial();
  }

  /// 月の報告の「続ける」で呼ぶ。番なら全画面広告を出し、閉じるまで待つ。出したら true。
  /// 在庫が無ければ少しだけ待ち、来なければ出さずに false（遊びを止めない）。
  Future<bool> showDueInterstitial() async {
    if (!_due) return false;
    _due = false;
    final shown = await _showDue();
    // 出せなかった番は持ち越さないので、頼んでいた読み込みもやめる（後から届いた広告を3か月抱えて期限切れにしない）
    if (!shown) ads.dropInterstitial();
    return shown;
  }

  Future<bool> _showDue() async {
    if (adFree || !_foreground) return false;
    final last = _lastRewardedAt;
    if (last != null && clock().difference(last) < rewardedCooldown) return false;
    if (!ads.isInterstitialReady && !await ads.waitForInterstitial(interstitialWait)) return false;
    if (adFree || !_foreground) return false;
    final shown = await ads.showInterstitialAd();
    if (shown) await _prefs.setInt(shownKey, interstitialsShown + 1);
    return shown;
  }

  /// これまでに出した全画面広告の数（端末に残る）
  int get interstitialsShown => _prefs.getInt(shownKey) ?? 0;

  // ===== 動画 =====
  DateTime? _lastRewardedAt;

  String _today() {
    final d = clock();
    return '${d.year}-${d.month}-${d.day}';
  }

  /// 今日、動画の助けを受け取った回数
  int get rewardsToday => _prefs.getString(rewardDayKey) == _today() ? (_prefs.getInt(rewardCountKey) ?? 0) : 0;

  int get rewardsLeftToday => (rewardsPerDay - rewardsToday).clamp(0, rewardsPerDay);

  /// 動画を1本見てもらう。最後まで見たら granted（回数を1つ使う）。
  /// **助けを渡すのは呼んだ側で、画面が残っているか（mounted）を見ずに渡すこと**（app-pitfalls 2番）
  Future<RewardGate> watchForReward({void Function()? onWaiting}) async {
    if (rewardsLeftToday <= 0) return RewardGate.limit;
    await _startAds();
    if (!ads.isRewardedAdReady) {
      // 読み込みに失敗したままにならないよう、ここで読み直しを始める
      ads.prepareRewarded();
      onWaiting?.call();
      if (!await ads.waitForRewarded(const Duration(seconds: 6))) return RewardGate.unavailable;
    }
    // 待っている間にアプリを裏へ回したなら出さない（戻った瞬間に広告を差し込まない）
    if (!_foreground) return RewardGate.unavailable;
    final r = await ads.showRewardedAd();
    if (r == RewardResult.earned || r == RewardResult.closedEarly) _lastRewardedAt = clock();
    switch (r) {
      case RewardResult.earned:
        final today = _today();
        final n = rewardsToday + 1;
        await _prefs.setString(rewardDayKey, today);
        await _prefs.setInt(rewardCountKey, n);
        notifyListeners();
        return RewardGate.granted;
      case RewardResult.closedEarly:
        return RewardGate.declined;
      case RewardResult.unavailable:
        return RewardGate.unavailable;
      case RewardResult.showFailed:
        return RewardGate.showFailed;
    }
  }

  /// アプリが前面にあるか（テストなどで分からないときは前面とみなす）
  bool get _foreground {
    try {
      return (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) == AppLifecycleState.resumed;
    } catch (_) {
      return true;
    }
  }

  // ===== 購入 =====
  Future<bool> get storeAvailable => store.isAvailable();

  /// 表示用の値段（ストアが返した文字のまま。「¥600」など）。取れなければ null
  Future<String?> priceOf(String id) => store.priceLabel(id);

  /// 買う。手に入れる処理は onDelivered（通知）だけが受け持つ。ここは結果を返すだけ
  /// （通知を受け取れなかった購入は完了させず、次の起動で届き直す。ここで渡すと二重の入口になる）
  Future<PurchaseOutcome> buy(String id) => store.buy(id);

  Future<PurchaseOutcome> restore() async {
    final r = await store.restore();
    // 何が戻ったかは通知（onDelivered）で受け取る。念のため端末の記録とも照らし合わせる
    try {
      await _reconcile().timeout(const Duration(seconds: 3));
    } catch (_) {}
    return r;
  }
}
