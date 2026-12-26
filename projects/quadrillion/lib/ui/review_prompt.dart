import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/game.dart';

/// 評価のお願い（2026-12-26 ユーザー決定）：創業1年以上・時価総額1億円以上で、黒字だった月の報告を閉じたあと、端末で1度だけ。
///
/// 悪い知らせ・選ぶ出来事・全画面広告が出た報告では頼まず、次の良い月に回す（sheets.dart の showReport）。
/// 出すのは iPhone 標準の画面で、実際に出るかは OS が決める（年3回まで）。出なくても1度と数える。
class ReviewPrompt {
  ReviewPrompt(this._prefs, {Future<void> Function()? request}) : _request = request ?? _storeRequest;

  static const minMonths = 12;
  static const minCap = 1e8;
  static const askedKey = 'reviewAsked';

  final SharedPreferences _prefs;
  final Future<void> Function() _request;

  /// 評価を頼んでよい、良い月の報告か
  static bool goodMonth(Game s, List<LogEntry> news) =>
      s.over == null && s.turn >= minMonths && s.cap >= minCap && s.pre > 0 && !news.any((n) => n.t == 'bad');

  /// 良い月の報告を閉じたあとに呼ぶ
  Future<void> ask() async {
    if (_prefs.getBool(askedKey) ?? false) return;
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
