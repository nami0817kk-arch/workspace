// 本物の読み込みの決まり(AdMobAdService)を、SDK の代わりの読み込みで数える(1.2.0)。
//
// 1.1.0 は AdMob の表示率(表示÷リクエスト)がほかのアプリより大きく低かった。原因は「出さない広告を読んでいた」こと:
// 起動時に動画と全画面広告を読み、55分ごとに捨てて読み直し、失敗すると数分おきに読み直し続けていた。
// ここでは「求められたときだけ読む・自分からは読み直さない」を、結果が後から届く偽の読み込みで確かめる。

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:quadrillion/monetization/ad_service.dart';

class _Rw implements RewardedAd {
  @override
  FullScreenContentCallback<RewardedAd>? fullScreenContentCallback;
  @override
  Future<void> dispose() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _It implements InterstitialAd {
  @override
  FullScreenContentCallback<InterstitialAd>? fullScreenContentCallback;
  @override
  Future<void> dispose() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 読み込みを頼まれた回数を数え、結果は [succeed] / [fail] を呼ぶまで返さない(本物と同じく後から届く)
class _Loader<T> {
  int requests = 0;
  final _pending = <(void Function(T), void Function(LoadAdError))>[];

  Future<void> call(void Function(T) onLoaded, void Function(LoadAdError) onFailed) async {
    requests++;
    _pending.add((onLoaded, onFailed));
  }

  void succeed(T ad) => _pending.removeAt(0).$1(ad);
  void fail() => _pending.removeAt(0).$2(LoadAdError(3, 'test', 'no fill', null));
}

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _Loader<RewardedAd> rw;
  late _Loader<InterstitialAd> it;
  late AdMobAdService ads;

  setUp(() async {
    rw = _Loader<RewardedAd>();
    it = _Loader<InterstitialAd>();
    ads = AdMobAdService(rewardedLoader: rw.call, interstitialLoader: it.call);
    await ads.initialize();
  });

  test('起動しただけでは、動画も全画面広告も読まない', () {
    expect(rw.requests, 0);
    expect(it.requests, 0);
    ads.ensureLoaded(); // アプリに戻った
    expect(rw.requests, 0, reason: '戻るたびに動画を読んでいる');
    expect(it.requests, 0, reason: '番でないのに全画面広告を読んでいる');
  });

  test('動画: ボタンが何度描かれても、読むのは1回。届いたら読まない', () {
    ads.prepareRewarded();
    ads.prepareRewarded();
    ads.prepareRewarded();
    expect(rw.requests, 1);
    rw.succeed(_Rw());
    expect(ads.isRewardedAdReady, isTrue);
    ads.prepareRewarded();
    expect(rw.requests, 1);
  });

  test('動画: 失敗の直後は、描き直しでは読み直さない。ボタンを押したら読む', () async {
    ads.prepareRewarded();
    rw.fail();
    await settle();
    ads.prepareRewarded();
    ads.prepareRewarded();
    expect(rw.requests, 1, reason: '在庫切れのたびに叩き直している');
    final waiting = ads.waitForRewarded(const Duration(seconds: 5));
    await settle();
    expect(rw.requests, 2, reason: '利用者が押したのに読まない');
    rw.succeed(_Rw());
    expect(await waiting, isTrue);
  });

  test('動画: 見終えても次の1本は読まない(1か月に1回なので)', () async {
    ads.prepareRewarded();
    rw.succeed(_Rw());
    final r = ads.showRewardedAd();
    await settle();
    // 偽の広告の show は noSuchMethod で落ちる → 表示の失敗として返る。ここで見たいのは読み込みの数だけ
    await r;
    expect(rw.requests, 1);
  });

  test('全画面広告: 番が来たら1回読み、待っている間に届けば出せる', () async {
    ads.prepareInterstitial();
    ads.prepareInterstitial();
    ads.ensureLoaded();
    expect(it.requests, 1);
    final waiting = ads.waitForInterstitial(const Duration(seconds: 2));
    await settle();
    it.succeed(_It());
    expect(await waiting, isTrue);
  });

  test('全画面広告: 失敗しても自分からは読み直さない。「続ける」で待つときに1回だけ読み直す', () async {
    ads.prepareInterstitial();
    it.fail();
    await settle();
    ads.ensureLoaded();
    expect(it.requests, 1, reason: '失敗の直後に戻っただけで読み直している');
    final waiting = ads.waitForInterstitial(const Duration(seconds: 2));
    await settle();
    expect(it.requests, 2);
    it.succeed(_It());
    expect(await waiting, isTrue);
  });

  test('全画面広告: 番が過ぎたら(dropInterstitial)、戻っても読まない', () async {
    ads.prepareInterstitial();
    it.succeed(_It());
    ads.dropInterstitial();
    expect(ads.isInterstitialReady, isFalse);
    ads.ensureLoaded();
    expect(it.requests, 1);
  });
}
