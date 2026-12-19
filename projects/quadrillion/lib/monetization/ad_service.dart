import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// 動画広告（社長の時間と引き換え）を出した結果。
enum RewardResult {
  /// 最後まで見た。特典を渡してよい。
  earned,

  /// 途中で閉じた。
  closedEarly,

  /// 出せなかった（読み込めていない・期限切れ）。
  unavailable,

  /// 読み込めていたのに表示に失敗した（iPad の分割画面・小さいウィンドウなど）。
  showFailed,
}

/// 広告の読み込みと表示（basketball-career の ad_service.dart を写し、全画面広告は「出しそうなときだけ読む」
/// hikari7 の形を足したもの。2026-11-30）。
///
/// 2種類ある。社長の時間と引き換えに見る動画（リワード）と、四半期の決算のあとに出る全画面広告。
/// 全画面広告は3か月に1回しか出ないので、**起動時には読まない**（[prepareInterstitial] を呼ばれたときだけ読む。
/// docs/app-pitfalls.md 3番「出るまでが長い広告は、起動時に先読みしない」）。
/// 広告SDKは iOS でしか動かないので、Web版・テストでは何もしない実装を使う。
abstract class AdService {
  Future<void> initialize();

  /// 表示できる動画広告が手元にあるか。
  bool get isRewardedAdReady;

  /// 表示できる全画面広告が手元にあるか。
  bool get isInterstitialReady;

  /// 動画広告が読み込み中なら、届くまで最大 [max] 待つ。手元に出せる動画があれば true。
  Future<bool> waitForRewarded(Duration max);

  /// アプリが前面に戻った。頼まれている全画面広告だけ、手元に無ければ読み直す（動画は読まない）。
  void ensureLoaded();

  /// 動画のボタンが画面に出た。手元に無ければ読み始める（**起動時には読まない**。1.2.0）。
  void prepareRewarded();

  /// 動画を見せる。閉じられるまで待つ。
  Future<RewardResult> showRewardedAd();

  /// 全画面広告を読み込み始める。**出しそうなときだけ呼ぶ**。
  void prepareInterstitial();

  /// 全画面広告が読み込み中なら、届くまで最大 [max] 待つ。手元に出せる広告があれば true。
  Future<bool> waitForInterstitial(Duration max);

  /// 全画面広告を出し、閉じられるまで待つ。出せたら true。
  /// 在庫が無ければ何もせず false で戻る（進行を止めない）。
  Future<bool> showInterstitialAd();

  /// 全画面広告だけをやめる（「広告を消す」を買った。動画は自分で選んで見られるまま）。
  void dropInterstitial();

  void dispose();
}

/// 広告を扱わない実装。Web版・テストで使う。
class NoOpAdService implements AdService {
  @override
  Future<void> initialize() async {}

  @override
  bool get isRewardedAdReady => false;

  @override
  bool get isInterstitialReady => false;

  @override
  Future<bool> waitForRewarded(Duration max) async => false;

  @override
  void ensureLoaded() {}

  @override
  void prepareRewarded() {}

  @override
  Future<RewardResult> showRewardedAd() async => RewardResult.unavailable;

  @override
  void prepareInterstitial() {}

  @override
  Future<bool> waitForInterstitial(Duration max) async => false;

  @override
  Future<bool> showInterstitialAd() async => false;

  @override
  void dropInterstitial() {}

  @override
  void dispose() {}
}

/// AdMob を使う実装。
///
/// 広告ユニットIDは --dart-define で渡す。既定値は Google が公開している**テスト用ID**。
/// 本物のIDを渡し忘れたまま配信しても、本物の広告が出ず規約違反にならないようにするため。
class AdMobAdService implements AdService {
  /// [rewardedLoader] / [interstitialLoader] はテスト用（SDK の代わりに読み込みを数え、結果を後から返す）。
  AdMobAdService({
    @visibleForTesting AdLoader<RewardedAd>? rewardedLoader,
    @visibleForTesting AdLoader<InterstitialAd>? interstitialLoader,
  })  : _startRewarded = rewardedLoader ?? _sdkRewarded,
        _startInterstitial = interstitialLoader ?? _sdkInterstitial,
        _fake = rewardedLoader != null || interstitialLoader != null;

  final AdLoader<RewardedAd> _startRewarded;
  final AdLoader<InterstitialAd> _startInterstitial;
  final bool _fake;

  static Future<void> _sdkRewarded(void Function(RewardedAd) onLoaded, void Function(LoadAdError) onFailed) =>
      RewardedAd.load(
        adUnitId: _rewardedUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: onLoaded, onAdFailedToLoad: onFailed),
      );

  static Future<void> _sdkInterstitial(void Function(InterstitialAd) onLoaded, void Function(LoadAdError) onFailed) =>
      InterstitialAd.load(
        adUnitId: _interstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(onAdLoaded: onLoaded, onAdFailedToLoad: onFailed),
      );

  static const _rewardedUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_IOS',
    defaultValue: 'ca-app-pub-3940256099942544/1712485313',
  );
  static const _interstitialUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_IOS',
    defaultValue: 'ca-app-pub-3940256099942544/4411468910',
  );

  static const _testUnitIdPrefix = 'ca-app-pub-3940256099942544';

  /// 読み込んだ広告は約1時間で出せなくなる（AdMob の仕様）。少し手前で捨てて読み直す。
  static const _maxAge = Duration(minutes: 55);

  /// 読み込みに失敗したら、この間は自分からは読み直さない（在庫切れが続いても叩きすぎない）。
  /// 利用者が広告を求めた（動画のボタンを押した・全画面広告の番が来た）ときは待たずに読む。
  static const _retryAfter = Duration(seconds: 30);
  static const _maxRetry = Duration(minutes: 4);

  /// 表示が終わったことが伝わってこない場合の上限（固まらないように）。
  static const _showTimeout = Duration(minutes: 3);

  /// 既定のテスト用IDのままか（リリースの CI で本物に替わっているかを確かめる）。
  static bool get isUsingTestUnitId =>
      _rewardedUnitId.startsWith(_testUnitIdPrefix) || _interstitialUnitId.startsWith(_testUnitIdPrefix);

  /// 読み込み中のまま返事が来ないときの上限（これを過ぎたら読み直してよい）。
  static const _loadTimeout = Duration(minutes: 1);

  /// 動画を閉じた通知が、報酬の通知より先に届いたときに待つ時間。
  static const _rewardGrace = Duration(milliseconds: 500);

  bool _disposed = false;

  /// 全年齢向けの設定と SDK の準備が済んだか。済むまでは読み込まない（設定の掛かっていない広告を読まないため）。
  bool _initialized = false;
  final _ready = Completer<void>();

  final _rewardedSlot = _Slot<RewardedAd>();
  final _interstitialSlot = _Slot<InterstitialAd>();

  /// 全画面広告を頼まれているか（「次で出しそう」と言われてから、出し終えるまで）。
  bool _wantInterstitial = false;

  @override
  void prepareInterstitial() {
    _wantInterstitial = true;
    _loadInterstitial(force: true);
  }

  @override
  void prepareRewarded() => _loadRewarded();

  @override
  Future<bool> waitForInterstitial(Duration max) async {
    if (_interstitialSlot.ready) return true;
    _loadInterstitial(force: true); // 期限切れ・失敗のあとなら、ここで読み直す
    if (_interstitialSlot.ready) return true;
    // 読み込みは InterstitialAd.load を await しても待てない（返るのは頼み終えた時点。app-pitfalls 3番）。
    // 届いた・失敗した知らせ（onAdLoaded / onAdFailedToLoad → notify）を Completer で待つ
    if (!_initialized || _interstitialSlot.loadingSince == null) return false;
    try {
      await _interstitialSlot.changed().timeout(max);
    } on TimeoutException {
      // 間に合わなかった
    }
    return _interstitialSlot.ready;
  }

  @override
  void dropInterstitial() {
    // 番が過ぎた・広告を消した。持っている分も捨て、次に頼まれるまで読まない
    _wantInterstitial = false;
    _interstitialSlot.clear();
    _interstitialSlot.notify();
  }

  @override
  Future<void> initialize() async {
    // 広告を消した後に返金されたときは、もう一度ここから始める
    _disposed = false;
    // 広告の中身は全年齢向け（G）まで。4+ のアプリに合わない広告を出さない（Apple 2.5.18）
    if (!_fake) {
      try {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
        );
        await MobileAds.instance.initialize();
      } catch (_) {
        // 準備が失敗しても読み込みは試す（止めたままだと、その起動の間ヒントが一切出せなくなる）
      }
    }
    _initialized = true;
    if (!_ready.isCompleted) _ready.complete();
    // 起動時にはどちらも読まない（1.2.0）。動画はボタンが出たとき、全画面広告は番が来たときに読む。
    // 起動時に読んで55分ごとに読み直していた 1.1.0 は、出さない広告のリクエストばかりが積み上がっていた
  }

  void _loadRewarded({bool force = false}) => _load(_rewardedSlot, _startRewarded, force: force);

  /// 頼まれているときだけ読む
  void _loadInterstitial({bool force = false}) {
    if (_wantInterstitial) _load(_interstitialSlot, _startInterstitial, force: force);
  }

  /// 1枠ぶんの読み込み。**自分からは読み直さない**（期限切れ・失敗のあとは、次に求められたときに読む）。
  /// 失敗のあとしばらくは、[force]（利用者が求めた）でなければ読まない。
  void _load<T extends AdWithoutView>(_Slot<T> slot, AdLoader<T> start, {bool force = false}) {
    if (_disposed || !_initialized || slot.ready) return;
    // 読み込み中でも、返事が来ないまま長く経っていれば読み直す
    if (slot.loadingSince != null && DateTime.now().difference(slot.loadingSince!) < _loadTimeout) return;
    if (!force && slot.retryAt != null && DateTime.now().isBefore(slot.retryAt!)) return;
    slot.clear();
    final token = Object();
    slot.loadingToken = token;
    slot.loadingSince = DateTime.now();
    void failed() {
      if (_disposed || !identical(slot.loadingToken, token)) return;
      slot.loadingToken = null;
      slot.loadingSince = null;
      slot.notify();
      // 在庫切れ・通信断は珍しくない。失敗が続くほど、自分から読み直さない間を伸ばす（30秒→1分→2分→4分で止める）
      final wait = _retryAfter * (1 << slot.failures.clamp(0, 3));
      slot.failures++;
      slot.retryAt = DateTime.now().add(wait > _maxRetry ? _maxRetry : wait);
    }

    try {
      start((ad) {
        if (_disposed || !identical(slot.loadingToken, token)) {
          ad.dispose();
          return;
        }
        slot.loadingToken = null;
        slot.loadingSince = null;
        slot.ad = ad;
        slot.loadedAt = DateTime.now();
        slot.failures = 0;
        slot.retryAt = null;
        slot.notify();
        // 期限が切れたら出さない（ready が経過時間で見る）。読み直すのは次に求められたとき
      }, (_) => failed()).catchError((_) => failed());
    } catch (_) {
      failed();
    }
  }

  @override
  bool get isRewardedAdReady => _rewardedSlot.ready;

  @override
  bool get isInterstitialReady => _interstitialSlot.ready;

  @override
  Future<bool> waitForRewarded(Duration max) async {
    if (_rewardedSlot.ready) return true;
    final until = DateTime.now().add(max);
    try {
      // 起動直後で SDK の準備がまだなら、それも待つ
      if (!_initialized) await _ready.future.timeout(max);
      _loadRewarded(force: true); // ボタンを押した。失敗の直後でも読む
      if (_rewardedSlot.ready) return true;
      if (_rewardedSlot.loadingSince == null) return false;
      final left = until.difference(DateTime.now());
      if (left > Duration.zero) await _rewardedSlot.changed().timeout(left);
    } on TimeoutException {
      // 間に合わなかった
    }
    return _rewardedSlot.ready;
  }

  @override
  void ensureLoaded() => _loadInterstitial(); // 頼まれているときだけ。動画はボタンが出たときに読む

  /// 全画面の広告を出して、閉じられるまで待つ。出せなければ false。
  ///
  /// [keepAfterDismiss] が true なら、閉じた通知では広告を捨てない（呼んだ側が後で捨てる）。
  /// 捨てた広告の通知はプラグインが握りつぶすので、閉じた後に届く報酬の通知を受けるにはこれが要る。
  static Future<bool> _present(
    AdWithoutView ad,
    void Function(FullScreenContentCallback<AdWithoutView>) setCallback,
    Future<void> Function() show, {
    bool keepAfterDismiss = false,
    Duration showTimeout = _showTimeout,
  }) async {
    final closed = Completer<bool>();
    final started = Completer<void>();
    setCallback(
      FullScreenContentCallback(
        onAdShowedFullScreenContent: (_) {
          if (!started.isCompleted) started.complete();
        },
        onAdDismissedFullScreenContent: (a) {
          if (!keepAfterDismiss) a.dispose();
          if (!started.isCompleted) started.complete();
          if (!closed.isCompleted) closed.complete(true);
        },
        onAdFailedToShowFullScreenContent: (a, _) {
          a.dispose();
          if (!closed.isCompleted) closed.complete(false);
        },
      ),
    );
    try {
      await show();
    } catch (_) {
      ad.dispose();
      return false;
    }
    // 表示が始まらないまま返事が無いときだけ打ち切る。始まった後は、広告から App Store へ
    // 行って長く戻らなくても、閉じられるまで待つ（途中で打ち切ると、見終えた報酬を取りこぼす）
    final began = await Future.any([
      started.future.then((_) => true),
      closed.future.then((_) => true),
      Future.delayed(showTimeout, () => false),
    ]);
    if (!began) {
      ad.dispose();
      return false;
    }
    return closed.future;
  }

  @override
  Future<RewardResult> showRewardedAd() async {
    final ad = _rewardedSlot.take();
    if (ad == null) return RewardResult.unavailable;
    // 次の1本は読まない（動画は1か月に1回まで。次はボタンがまた出たときに読む）
    return presentRewarded(ad);
  }

  /// 動画を出して、閉じられるまで待つ。**`show` は表示を頼んだ時点で返り、報酬と閉じる通知は後から届く**
  /// （google_mobile_ads の仕様。`await ad.show()` の直後に報酬を見ると必ず空。app-pitfalls #9）。
  @visibleForTesting
  static Future<RewardResult> presentRewarded(
    RewardedAd ad, {
    Duration rewardGrace = _rewardGrace,
    Duration showTimeout = _showTimeout,
  }) async {
    var earned = false;
    final shown = await _present(
      ad,
      (cb) => ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
        onAdShowedFullScreenContent: cb.onAdShowedFullScreenContent,
        onAdDismissedFullScreenContent: cb.onAdDismissedFullScreenContent,
        onAdFailedToShowFullScreenContent: cb.onAdFailedToShowFullScreenContent,
      ),
      () => ad.show(onUserEarnedReward: (_, _) => earned = true),
      keepAfterDismiss: true,
      showTimeout: showTimeout,
    );
    // 閉じた通知が報酬の通知より先に届くことがあるので、少しだけ待ってから捨てる
    if (shown && !earned) await Future<void>.delayed(rewardGrace);
    ad.dispose(); // 2回目の dispose はプラグイン側で何もしない
    if (earned) return RewardResult.earned;
    return shown ? RewardResult.closedEarly : RewardResult.showFailed;
  }

  @override
  Future<bool> showInterstitialAd() async {
    final ad = _interstitialSlot.take();
    if (ad == null) return false;
    // 出したら、次に頼まれるまで読み込まない（次は3か月先）
    _wantInterstitial = false;
    // 閉じられるまで待たないと、広告の裏で次の出来事が始まってしまう
    return presentInterstitial(ad);
  }

  /// 全画面広告を出して、閉じられるまで待つ。出せたら true。
  @visibleForTesting
  static Future<bool> presentInterstitial(InterstitialAd ad, {Duration showTimeout = _showTimeout}) => _present(
        ad,
        (cb) => ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
          onAdShowedFullScreenContent: cb.onAdShowedFullScreenContent,
          onAdDismissedFullScreenContent: cb.onAdDismissedFullScreenContent,
          onAdFailedToShowFullScreenContent: cb.onAdFailedToShowFullScreenContent,
        ),
        () => ad.show(),
        showTimeout: showTimeout,
      );

  @override
  void dispose() {
    _disposed = true;
    _rewardedSlot.clear();
    _interstitialSlot.clear();
    // 動画を待っている人がいれば起こす（広告を消した直後に6秒待たせない）
    _rewardedSlot.notify();
  }
}

/// 広告を1本読み込み始める。結果は後から [onLoaded] / [onFailed] で届く（本物の SDK と同じ）。
typedef AdLoader<T> = Future<void> Function(void Function(T) onLoaded, void Function(LoadAdError) onFailed);

/// 読み込んだ広告1本と、その読み込みの状態。
class _Slot<T extends AdWithoutView> {
  T? ad;
  DateTime? loadedAt;

  /// 読み込み中の印（古い読み込みの返事を見分ける）と、始めた時刻。
  Object? loadingToken;
  DateTime? loadingSince;

  /// 失敗のあと、自分からは読み直さない期限。
  DateTime? retryAt;

  Completer<void>? _changed;

  /// 読み込みが終わる（成功・失敗）まで待つ。
  Future<void> changed() => (_changed ??= Completer<void>()).future;

  void notify() {
    final c = _changed;
    _changed = null;
    if (c != null && !c.isCompleted) c.complete();
  }

  /// 続けて読み込みに失敗した回数（読み直しの間隔を伸ばす）。
  int failures = 0;

  bool get ready => ad != null && loadedAt != null && DateTime.now().difference(loadedAt!) < AdMobAdService._maxAge;

  /// 出せる広告を取り出す（取り出したら枠は空になる）。期限切れなら捨てて null。
  T? take() {
    final a = ready ? ad : null;
    if (a != null) {
      ad = null;
      loadedAt = null;
    } else if (ad != null) {
      // 期限切れ。読み込み中の分は触らない
      ad!.dispose();
      ad = null;
      loadedAt = null;
    }
    return a;
  }

  void clear() {
    ad?.dispose();
    ad = null;
    loadedAt = null;
    loadingToken = null;
    loadingSince = null;
  }
}

/// この端末で使う実装を選ぶ。iOS 以外（Web版・テスト）では広告を出さない。
AdService createAdService() {
  if (kIsWeb) return NoOpAdService();
  try {
    if (Platform.isIOS) return AdMobAdService();
  } catch (_) {
    // テスト環境など Platform を参照できない場合
  }
  return NoOpAdService();
}
