import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/fighter.dart';
import '../game/game.dart';
import '../game/lang.dart';

/// 画面とゲームの間に立つ。変えたら保存して画面に知らせる
class GameController extends ChangeNotifier {
  GameController(this.game);
  Game game;

  static const _key = 'save_v1';
  static const _langKey = 'lang';

  static Future<GameController> load() async {
    Game? g;
    try {
      final p = await SharedPreferences.getInstance();
      final l = p.getString(_langKey);
      // 初めては端末の言語で決める（日本語以外は英語）
      Lang.ja = l != null ? l == 'ja' : PlatformDispatcher.instance.locale.languageCode == 'ja';
      final s = p.getString(_key);
      if (s != null) g = Game.fromJson(jsonDecode(s) as Map<String, dynamic>);
      // 顔の絵が入る前の保存には、絵を割り当てる
      if (g != null) {
        for (final f in [...g.fighters, ...g.prospects.map((p) => p.fighter)]) {
          if (f.face < 0) g.assignFace(f);
        }
      }
    } catch (_) {
      g = null; // 壊れた保存は読まない
    }
    return GameController(g ?? Game.newGame(DateTime.now().millisecondsSinceEpoch & 0x7fffffff));
  }

  Future<void> save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode(game.toJson()));
      await p.setString(_langKey, Lang.ja ? 'ja' : 'en');
    } catch (_) {}
  }

  void _changed() {
    notifyListeners();
    save();
  }

  WeekReport nextWeek() {
    final r = game.nextWeek();
    _changed();
    return r;
  }

  void acceptProspect(Prospect p) {
    game.acceptProspect(p);
    _changed();
  }

  void declineProspect(Prospect p) {
    game.declineProspect(p);
    _changed();
  }

  void setMenu(Fighter f, int day, Train t) {
    game.setMenu(f, day, t);
    _changed();
  }

  void setAllMenu(Fighter f, List<Train> menu) {
    for (var i = 0; i < 6; i++) {
      game.setMenu(f, i, menu[i]);
    }
    _changed();
  }

  void toggleLang() {
    Lang.ja = !Lang.ja;
    _changed();
  }

  void restart() {
    game = Game.newGame(DateTime.now().millisecondsSinceEpoch & 0x7fffffff);
    _changed();
  }
}
