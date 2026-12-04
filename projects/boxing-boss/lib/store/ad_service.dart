import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// 全画面広告（インタースティシャル）の読み込みと表示。
///
/// projects/basketball-career の ad_service.dart を写し、動画広告（リワード）を削ったもの。
/// 読み直し・期限切れ（55分）・表示失敗の扱いはそのまま（docs/app-pitfalls.md の3番・9番）。
/// 広告SDKは iOS でしか動かないので、Web版・テストでは何もしない実装を使う。
abstract class AdService {
  /// SDK の準備（全年齢向けの設定）。**広告は読み込まない**（13週に1度しか出さないので、出す少し前に [ensureLoaded] で読む）
  Future<void> initialize();

  /// 表示できる全画面広告が手元にあるか（期限切れは「無い」）。
  bool get isInterstitialReady;

  /// 手元に無ければ読み込みを始める。
  void ensureLoaded();

  /// 全画面広告を出し、閉じられるまで待つ。出せたら true。
  /// 在庫が無ければ何もせず false で戻る（進行を止めない）。
  Future<bool> showInterstitialAd();

  void dispose();
}

/// 広告を扱わない実装。Web版・テストで使う。
class NoOpAdService implements AdService {
  @override
  Future<void> initialize() async {}

  @override
  bool get isInterstitialReady => false;

  @override
  void ensureLoaded() {}

  @override
  Future<bool> showInterstitialAd() async => false;

  @override
  void dispose() {}
}

/// AdMob を使う実装。
///
/// 広告ユニットIDは --dart-define `ADMOB_INTERSTITIAL_IOS` で渡す。既定値は Google が公開している**テスト用ID**。
/// 本物のIDを渡し忘れたまま配信しても、本物の広告が出ず規約違反にならないようにするため。
class AdMobAdService implements AdService {
  static const _interstitialUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_IOS',
    defaultValue: 'ca-app-pub-3940256099942544/4411468910',
  );

  static const _testUnitIdPrefix = 'ca-app-pub-3940256099942544';

  /// 読み込んだ広告は約1時間で出せなくなる（AdMob の仕様）。少し手前で捨てて読み直す。
  static const _maxAge = Duration(minutes: 55);

  /// 読み込みに失敗したら、この間隔を空けて読み直す（在庫切れ・電波なしが続いても叩きすぎない）。
  static const _retryAfter = Duration(seconds: 30);
  static const _maxRetry = Duration(minutes: 5);

  /// 表示が終わったことが伝わってこない場合の上限（固まらないように）。
  static const _showTimeout = Duration(minutes: 3);

  /// 既定のテスト用IDのままか（リリースの CI で本物に替わっているかを確かめる）。
  static bool get isUsingTestUnitId => _interstitialUnitId.startsWith(_testUnitIdPrefix);

  /// 読み込み中のまま返事が来ないときの上限（これを過ぎたら読み直してよい）。
  static const _loadTimeout = Duration(minutes: 1);

  bool _disposed = false;

  /// 全年齢向けの設定と SDK の準備が済んだか。済むまでは読み込まない（設定の掛かっていない広告を読まないため）。
  bool _initialized = false;

  /// 準備の前に読み込みを頼まれたか（準備が済んだら読む）
  bool _wantLoad = false;

  final _slot = _Slot<InterstitialAd>();

  @override
  Future<void> initialize() async {
    // 広告を消した後に返金されたときは、もう一度ここから始める
    _disposed = false;
    // 広告の中身は全年齢向け（G）まで。合わない広告を出さない（Apple 2.5.18）
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
      );
      await MobileAds.instance.initialize();
    } catch (_) {
      // 準備が失敗しても読み込みは試す
    }
    _initialized = true;
    if (_wantLoad) _loadInterstitial();
  }

  void _loadInterstitial() {
    if (_disposed || _slot.ready) return;
    if (!_initialized) {
      _wantLoad = true;
      return;
    }
    // 読み込み中でも、返事が来ないまま長く経っていれば読み直す
    if (_slot.loadingSince != null && DateTime.now().difference(_slot.loadingSince!) < _loadTimeout) return;
    _slot.clear();
    final token = Object();
    _slot.loadingToken = token;
    _slot.loadingSince = DateTime.now();
    void failed() {
      if (_disposed || !identical(_slot.loadingToken, token)) return;
      _slot.loadingToken = null;
      _slot.loadingSince = null;
      // 在庫切れ・通信断は珍しくない。失敗が続くほど間を空けて読み直す（30秒→1分→2分→4分で止める）
      final wait = _retryAfter * (1 << _slot.failures.clamp(0, 3));
      _slot.failures++;
      _slot.timer = Timer(wait > _maxRetry ? _maxRetry : wait, _loadInterstitial);
    }

    // 広告は onAdLoaded で後から届く（load の await は「頼み終えた」だけ。app-pitfalls 3番）
    try {
      InterstitialAd.load(
        adUnitId: _interstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (_disposed || !identical(_slot.loadingToken, token)) {
              ad.dispose();
              return;
            }
            _slot.loadingToken = null;
            _slot.loadingSince = null;
            _slot.ad = ad;
            _slot.loadedAt = DateTime.now();
            _slot.failures = 0;
            // 期限が切れる前に、次を読み込んでおく
            _slot.timer = Timer(_maxAge, () {
              _slot.loadedAt = null; // 端末の時計を戻されても、経過時間で必ず読み直す
              _loadInterstitial();
            });
          },
          onAdFailedToLoad: (_) => failed(),
        ),
      ).catchError((_) => failed());
    } catch (_) {
      failed();
    }
  }

  @override
  bool get isInterstitialReady => _slot.ready;

  @override
  void ensureLoaded() {
    // 出す番が近い。延びていた読み直しの間隔を戻してすぐ読む
    _slot.failures = 0;
    _loadInterstitial();
  }

  @override
  Future<bool> showInterstitialAd() async {
    final ad = _slot.take();
    if (ad == null) {
      _loadInterstitial();
      return false;
    }
    // 閉じられるまで待たないと、広告の裏で次の週が進んでしまう。
    // 次の広告は13週先なので、ここでは読まない（出す少し前に ensureLoaded で読む）
    return presentInterstitial(ad);
  }

  /// 全画面広告を出して、閉じられるまで待つ。出せたら true。
  ///
  /// **`show` は表示を頼んだ時点で返り、閉じた通知は後から届く**（google_mobile_ads の仕様。app-pitfalls 9番）。
  @visibleForTesting
  static Future<bool> presentInterstitial(InterstitialAd ad, {Duration showTimeout = _showTimeout}) async {
    final closed = Completer<bool>();
    final started = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (_) {
        if (!started.isCompleted) started.complete();
      },
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!started.isCompleted) started.complete();
        if (!closed.isCompleted) closed.complete(true);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!closed.isCompleted) closed.complete(false);
      },
    );
    try {
      await ad.show();
    } catch (_) {
      ad.dispose();
      return false;
    }
    // 表示が始まらないまま返事が無いときだけ打ち切る。始まった後は、閉じられるまで待つ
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
  void dispose() {
    _disposed = true;
    _wantLoad = false;
    _slot.clear();
  }
}

/// 読み込んだ広告1本と、その読み込みの状態。
class _Slot<T extends AdWithoutView> {
  T? ad;
  DateTime? loadedAt;

  /// 読み込み中の印（古い読み込みの返事を見分ける）と、始めた時刻。
  Object? loadingToken;
  DateTime? loadingSince;

  /// 読み直しの予約（失敗後の再試行、または期限切れの前の読み直し）。
  Timer? timer;

  /// 続けて読み込みに失敗した回数（読み直しの間隔を伸ばす）。
  int failures = 0;

  bool get ready => ad != null && loadedAt != null && DateTime.now().difference(loadedAt!) < AdMobAdService._maxAge;

  /// 出せる広告を取り出す（取り出したら枠は空になる）。期限切れなら捨てて null。
  T? take() {
    final a = ready ? ad : null;
    if (a != null) {
      ad = null;
      loadedAt = null;
      timer?.cancel();
    } else if (ad != null) {
      ad!.dispose();
      ad = null;
      loadedAt = null;
    }
    return a;
  }

  void clear() {
    timer?.cancel();
    timer = null;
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
