import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/life.dart';

/// 途中の人生を端末に置いておく。1つ進むごとに書く。
class Save {
  /// 0.8 までの「数字を選ぶ」版の人生（'life'・'legacy'）とは形が違うので、別の名前にしてある。
  static const _key = 'life3d';
  static SharedPreferences? _prefs;

  /// 題名の画面が「続きから」を出すのに見張る。
  static final life = ValueNotifier<String?>(null);

  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    life.value = _prefs!.getString(_key);
  }

  static void update(Life l) {
    life.value = jsonEncode(l.toJson());
    _prefs?.setString(_key, life.value!).catchError((Object e) {
      debugPrint('save: $e');
      return false;
    });
  }

  /// 壊れていて読めないときは null。始めからになる。
  static Life? read() {
    if (life.value == null) return null;
    try {
      return Life.fromJson(jsonDecode(life.value!) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('save: $e');
      return null;
    }
  }
}
