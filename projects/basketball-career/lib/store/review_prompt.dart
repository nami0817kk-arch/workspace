import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 評価のお願い(2026-12-26 ユーザー決定): プレーオフの1回戦を突破した年の終わりに、端末で1度だけ。
///
/// 出すのは iPhone 標準の画面で、実際に出るかは OS が決める(年3回まで)。出なくても1度と数える。
/// 呼ぶ場面と、広告・実績の窓に重ねない決まりは GmController.askReview。
class ReviewPrompt {
  ReviewPrompt(this._prefs, {Future<void> Function()? request}) : _request = request ?? _storeRequest;

  /// 1回戦を突破した(Career.myResult は 1=1回戦敗退、2以上=突破、5=優勝)。
  static const minResult = 2;
  static const askedKey = 'reviewAsked';

  final SharedPreferences _prefs;
  final Future<void> Function() _request;

  Future<void> afterSeason(int result) async {
    if (result < minResult || (_prefs.getBool(askedKey) ?? false)) return;
    try {
      await _prefs.setBool(askedKey, true); // 頼む前に記録する(何度も出さない)
      await _request();
    } catch (_) {} // 出せなくても遊びは止めない
  }

  static Future<void> _storeRequest() async {
    if (kIsWeb) return;
    final r = InAppReview.instance;
    if (await r.isAvailable()) await r.requestReview();
  }
}
