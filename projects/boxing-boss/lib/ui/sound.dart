import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// 効果音と BGM（素材は assets/sound。すべて CC0）。設定で切れる
class Sound {
  static bool on = true;
  static final AudioPlayer _bgm = _make();
  static final AudioPlayer _crowd = _make();
  static String? _bgmName;
  static int _rr = 0;

  /// テストの中では鳴らさない（音の道具がない）
  static bool get _silent => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static AudioPlayer _make() => AudioPlayer();

  /// 効果音を1回鳴らす
  static Future<void> sfx(String name, {double volume = 0.9}) async {
    if (!on || _silent) return;
    try {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.release);
      await p.play(AssetSource('sound/$name.m4a'), volume: volume);
    } catch (_) {}
  }

  /// パンチ（軽い・重いを交互の素材で）
  static void punch({bool heavy = false}) => sfx(heavy ? ((_rr++).isEven ? 'heavy1' : 'heavy2') : ((_rr++).isEven ? 'punch1' : 'punch2'), volume: heavy ? 1.0 : 0.7);

  /// BGM を切り替える（null で止める）
  static Future<void> bgm(String? name, {double volume = 0.35}) async {
    if (_silent) return;
    try {
      if (!on || name == null) {
        _bgmName = null;
        await _bgm.stop();
        return;
      }
      if (_bgmName == name) return;
      _bgmName = name;
      await _bgm.setReleaseMode(ReleaseMode.loop);
      await _bgm.play(AssetSource('sound/$name.m4a'), volume: volume);
    } catch (_) {}
  }

  /// 試合の歓声（ずっと小さく流す）
  static Future<void> crowd(bool play) async {
    if (_silent) return;
    try {
      if (!on || !play) {
        await _crowd.stop();
        return;
      }
      await _crowd.setReleaseMode(ReleaseMode.loop);
      await _crowd.play(AssetSource('sound/crowd.m4a'), volume: 0.25);
    } catch (_) {}
  }

  /// 山場で歓声を大きくし、少しして戻す
  static Future<void> surge() async {
    if (!on || _silent) return;
    try {
      await _crowd.setVolume(0.7);
      Future.delayed(const Duration(milliseconds: 2600), () async {
        try {
          await _crowd.setVolume(0.25);
        } catch (_) {}
      });
    } catch (_) {}
  }

  /// 音を入れる・切る
  static Future<void> setOn(bool v, {String? resume}) async {
    on = v;
    if (!v) {
      await bgm(null);
      await crowd(false);
    } else if (resume != null) {
      await bgm(resume);
    }
  }
}
