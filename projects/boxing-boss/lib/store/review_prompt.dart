import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 評価のお願い（2026-12-25 ユーザー決定）：ジム通算 [minWins] 勝以上で試合に勝ち、結果を閉じたあと、端末で1度だけ。
///
/// 出すのは iPhone 標準の画面で、実際に出るかは OS が決める（年3回まで）。出なくても1度と数える。
/// 全画面広告は試合のあった週には出ないので（Monetization）、広告の直後には重ならない。
class ReviewPrompt {
  ReviewPrompt(this._prefs, {Future<void> Function()? request}) : _request = request ?? _storeRequest;

  static const minWins = 10;
  static const askedKey = 'reviewAsked';

  final SharedPreferences _prefs;
  final Future<void> Function() _request;

  /// 勝った試合の結果を閉じたときに呼ぶ
  Future<void> afterWin(int totalWins) async {
    if (totalWins < minWins || (_prefs.getBool(askedKey) ?? false)) return;
    try {
      await _prefs.setBool(askedKey, true); // 頼む前に記録する（何度も出さない）
      await _request();
    } catch (_) {} // 出せなくても遊びは止めない
  }

  static Future<void> _storeRequest() async {
    if (kIsWeb) return;
    final r = InAppReview.instance;
    if (await r.isAvailable()) await r.requestReview();
  }
}
