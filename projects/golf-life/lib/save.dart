import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/career.dart';

/// 途中の人生を端末に置いておく。月の初めごとに書き、終わったら消す。
class Save {
  static const _key = 'life';
  static SharedPreferences? _prefs;

  /// 題名の画面が「続きから」を出すのに見張る。
  static final life = ValueNotifier<String?>(null);

  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    life.value = _prefs!.getString(_key);
  }

  /// 場面や大会の途中では書かない（前の月の分を残す）。
  static void update(Career c) {
    if (c.beats.isNotEmpty || c.tournament != null) return;
    final json = life.value = c.over ? null : jsonEncode(c.toJson());
    final done = json == null ? _prefs?.remove(_key) : _prefs?.setString(_key, json);
    done?.catchError((Object e) {
      debugPrint('save: $e');
      return false;
    });
  }

  /// 壊れていて読めないときは null。始めからになる。
  static Career? read() {
    final json = life.value;
    if (json == null) return null;
    try {
      return Career.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('save: $e');
      return null;
    }
  }
}
