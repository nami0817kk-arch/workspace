import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/game.dart';

/// 星を頼む窓口（iOS の評価の画面）。出すかどうかは OS が決め、出たかはこちらに分からない。
class ReviewService {
  const ReviewService();

  Future<bool> isAvailable() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      return await InAppReview.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<void> request() async {
    try {
      await InAppReview.instance.requestReview();
    } catch (_) {
      // 出せなくても遊びは止めない
    }
  }
}

/// いつ星を頼むか（2026-12-25 ユーザー決定）。良い終わり方をした人生のあとに、アプリを通して1度だけ。
class ReviewPrompt {
  const ReviewPrompt([this.service = const ReviewService()]);
  final ReviewService service;

  static const kAsked = 'ranse.reviewAsked';

  /// 三十まで生き、天寿・城主より上・天下統一のどれかで終えた人生か。
  static bool goodEnd(Game g) {
    if (g.life == null || !g.finished || g.age < 30) return false;
    final l = g.l;
    return l.victory || l.deathKind == 'tenju' || l.maxRank >= 5;
  }

  /// 頼める人生なら頼む。頼んだら true（その回は全画面広告を出さない）。
  Future<bool> askIfEarned(Game g) async {
    if (!goodEnd(g)) return false;
    final p = await SharedPreferences.getInstance();
    if (p.getBool(kAsked) ?? false) return false;
    if (!await service.isAvailable()) return false;
    // 先に「頼んだ」ことにする（OS が出さなかった回も1回と数える）
    await p.setBool(kAsked, true);
    await service.request();
    return true;
  }
}
