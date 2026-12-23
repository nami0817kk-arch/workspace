import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/career.dart';
import 'game/data.dart';

/// 途中の人生を端末に置いておく。月の初めごとに書き、終わったら消して、次の世代へ渡すものだけを残す。
class Save {
  static const _key = 'life', _legacyKey = 'legacy';
  static SharedPreferences? _prefs;

  /// 題名の画面が「続きから」を出すのに見張る。
  static final life = ValueNotifier<String?>(null), legacy = ValueNotifier<String?>(null);

  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    life.value = _prefs!.getString(_key);
    legacy.value = _prefs!.getString(_legacyKey);
  }

  /// 場面や大会の途中では書かない（前の月の分を残す）。
  static void update(Career c) {
    if (c.beats.isNotEmpty || c.tournament != null) return;
    // 先に次の世代の分を書く。途中で閉じられても、どちらかは残る
    if (c.over) _put(legacy, _legacyKey, jsonEncode(c.legacy.toJson()));
    _put(life, _key, c.over ? null : jsonEncode(c.toJson()));
  }

  static void _put(ValueNotifier<String?> at, String key, String? json) {
    at.value = json;
    final done = json == null ? _prefs?.remove(key) : _prefs?.setString(key, json);
    done?.catchError((Object e) {
      debugPrint('save: $e');
      return false;
    });
  }

  /// 代々の記録を消して、新しい家で始める。
  static void forget() => _put(legacy, _legacyKey, null);

  /// 壊れていて読めないときは null。始めからになる。
  static Career? read() => _read(life.value, Career.fromJson);
  static Legacy? readLegacy() => _read(legacy.value, Legacy.fromJson);

  static T? _read<T>(String? json, T Function(Map<String, dynamic>) make) {
    if (json == null) return null;
    try {
      return make(jsonDecode(json) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('save: $e');
      return null;
    }
  }
}
