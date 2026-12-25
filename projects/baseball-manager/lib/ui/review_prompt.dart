import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 評価のお願い(2026-12-25 ユーザー決定)。中学以降の優勝・ドラフト指名・タイトル・日本一のあと、
/// ひとりの選手につき1度、端末で合わせて2度まで。
///
/// 出すのは iPhone 標準の画面で、実際に出るかは OS が決める(年3回まで)。出なくても1度と数える。
class ReviewPrompt {
  ReviewPrompt(this._prefs, {Future<void> Function()? request})
      : _request = request ?? _storeRequest;

  static const maxAsks = 2;
  static const askedKey = 'baseball_manager_review_asked_v1';

  final SharedPreferences _prefs;
  final Future<void> Function() _request;

  List<String> get _asked => _prefs.getStringList(askedKey) ?? const [];

  /// この選手(`Game.teamSeed`)で、まだ頼めるか。
  bool canAsk(int player) =>
      _asked.length < maxAsks && !_asked.contains('$player');

  Future<void> ask(int player) async {
    if (!canAsk(player)) return;
    try {
      // 頼む前に記録する(何度も出さない)
      await _prefs.setStringList(askedKey, [..._asked, '$player']);
      await _request();
    } catch (_) {} // 出せなくても遊びは止めない
  }

  static Future<void> _storeRequest() async {
    if (kIsWeb) return;
    final r = InAppReview.instance;
    if (await r.isAvailable()) await r.requestReview();
  }
}
