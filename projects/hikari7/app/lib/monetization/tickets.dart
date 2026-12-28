import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 消耗型のチケットの残り枚数。どのアプリでも同じ（画面にも遊びの中身にも寄りかからない）。
/// サカマネの lib/monetization/tickets.dart を写したもの。
///
/// - 枚数・受け取り済みの取引の番号・使いかけの印を**1つの鍵にまとめて1回で書く**。途中で落ちても食い違わない。
/// - 使うときは [use] → 使った先（セーブデータなど）に印を保存 → [settle]。印を保存する前に落ちたら、次に開いたときの [settle] が1枚戻す。
/// - 消耗型なので、アプリを消して入れ直すと残りは戻らない（買う画面に書くこと）。
class Tickets extends ChangeNotifier {
  Tickets(this._prefs, {required this.key}) {
    try {
      final j = jsonDecode(_prefs.getString(key) ?? '{}') as Map;
      _count = j['n'] as int? ?? 0;
      _seen.addAll((j['g'] as List? ?? const []).cast<String>());
      _using = j['u'] as String?;
    } catch (_) {
      // 読めない保存は0枚から（買ったばかりのものは、完了通知を返していなければ届き直す）
    }
  }

  final SharedPreferences _prefs;
  final String key;

  /// 覚えておく取引の番号の数。
  static const _seenMax = 300;

  int _count = 0;

  /// 片付いた取引（受け取った番号と、返金された番号 `r:<番号>`）。二度届いても二重に数えない。
  final List<String> _seen = [];

  /// 使いかけの印。使った先に保存されたかをまだ確かめていない1枚。
  String? _using;

  int get count => _count;

  Future<void> _write() async {
    final ok = await _prefs.setString(
      key,
      jsonEncode({'n': _count, 'g': _seen, if (_using != null) 'u': _using}),
    );
    if (!ok) throw StateError('$key not saved');
  }

  void _remember(String id) {
    _seen.add(id);
    if (_seen.length > _seenMax) _seen.removeAt(0);
  }

  /// 買ったものを受け取る。保存が終わってから戻る。受け取り済み・返金済みの取引なら何もせず false。
  /// 保存できなければ元に戻して投げる（呼ぶ側は完了通知を返さず、次に開いたときに届き直させる）。
  Future<bool> grant(int n, String? purchaseId) async {
    if (purchaseId != null &&
        (_seen.contains(purchaseId) || _seen.contains('r:$purchaseId'))) {
      return false;
    }
    _count += n;
    if (purchaseId != null) _remember(purchaseId);
    try {
      await _write();
    } catch (_) {
      _count = math.max(0, _count - n);
      if (purchaseId != null) _seen.remove(purchaseId);
      rethrow;
    }
    notifyListeners();
    return true;
  }

  /// 返金。使い終わったぶんは取り返せないので、残りから引けるだけ引く。同じ返金が二度届いても一度だけ。
  /// 受け取っていない取引の返金では引かない。
  Future<void> revoke(int n, String? purchaseId) async {
    if (purchaseId != null && _seen.contains('r:$purchaseId')) return;
    final before = _count;
    if (purchaseId == null || _seen.contains(purchaseId)) {
      _count = math.max(0, _count - n);
    }
    final taken = before - _count;
    if (purchaseId != null) _remember('r:$purchaseId');
    try {
      await _write();
    } catch (_) {
      _count += taken;
      if (purchaseId != null) _seen.remove('r:$purchaseId');
      rethrow;
    }
    notifyListeners();
  }

  /// 1枚使い、使った先に残す印を返す。残りが無い・前の1枚がまだ片付いていないときは null。
  /// 保存できなければ減らさずに投げる。
  Future<String?> use() async {
    if (_count <= 0 || _using != null) return null;
    final token = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    _count--;
    _using = token;
    try {
      await _write();
    } catch (_) {
      _count++;
      _using = null;
      rethrow;
    }
    notifyListeners();
    return token;
  }

  /// 使いかけの1枚を片付ける。[saved] は、使った先にその印が保存されているか。
  /// 保存されていれば使ったことにし、されていなければ1枚戻す。使った直後と、開いたときに呼ぶ。
  Future<void> settle(Future<bool> Function(String token) saved) async {
    final token = _using;
    if (token == null) return;
    final ok = await saved(token);
    if (_using != token) return;
    _using = null;
    if (!ok) _count++;
    try {
      await _write();
    } catch (_) {
      // 次に開いたときに、もう一度片付ける
      _using = token;
      if (!ok) _count--;
      return;
    }
    notifyListeners();
  }
}
