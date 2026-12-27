import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/life.dart';
import 'game/records.dart';

/// 途中の人生を端末に置いておく。1つ進むごとに書く。
class Save {
  /// 0.8 までの「数字を選ぶ」版の人生（'life'・'legacy'）とは形が違うので、別の名前にしてある。
  static const _key = 'life3d';
  static SharedPreferences? _prefs;

  /// 題名の画面が「続きから」を出すのに見張る。
  static final life = ValueNotifier<String?>(null);

  /// 音を鳴らさない。題名の画面と、立体の試合の中のボタンで替わる。
  static final quiet = ValueNotifier(false);

  /// 自己ベストと、取ったカップ。新しい人生を始めても消えない。
  static var records = Records();

  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    life.value = _prefs!.getString(_key);
    records = Records();
    try {
      if (_prefs!.getString('records') case final kept?) {
        records = Records.fromJson(jsonDecode(kept) as Map<String, dynamic>);
      } else if (read() case final l?) {
        records.past(l); // 記録ができる前に取ったカップ
      }
    } catch (e) {
      debugPrint('save: $e');
    }
    quiet.value = _prefs!.getBool('quiet') ?? false;
  }

  static void setQuiet(bool on) {
    quiet.value = on;
    _prefs?.setBool('quiet', on).catchError((Object e) {
      debugPrint('save: $e');
      return false;
    });
  }

  static void keep(VoidCallback change) {
    change();
    _prefs?.setString('records', jsonEncode(records.toJson())).catchError((Object e) {
      debugPrint('save: $e');
      return false;
    });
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
