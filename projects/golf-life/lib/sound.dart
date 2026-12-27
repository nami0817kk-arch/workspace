import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

import 'save.dart';

/// 題名と、ふだんの1年に流れる曲。立体の試合の音は assets/golf/ の中で鳴らす。
///
/// iPhone の消音スイッチに従い、ほかのアプリの音は止めない。鳴らせなくても、遊べる。
class HomeTune with WidgetsBindingObserver {
  HomeTune._();
  static final _it = HomeTune._();
  AudioPlayer? _player;
  bool _match = false, _away = false;

  /// `respectSilence` だけで、ほかのアプリの音と混ざる。`mixWithOthers` を足すと iPhone では無効な組み合わせになり、曲が鳴らない。
  static final context = AudioContextConfig(respectSilence: true);

  static Future<void> start() async {
    WidgetsBinding.instance.addObserver(_it);
    Save.quiet.addListener(_it._apply);
    try {
      await AudioPlayer.global.setAudioContext(context.build());
      final p = AudioPlayer(playerId: 'home');
      await p.setReleaseMode(ReleaseMode.loop);
      await p.setVolume(.4);
      await p.setSource(AssetSource('audio/home.mp3'));
      _it._player = p;
      await _it._apply();
    } catch (e) {
      debugPrint('sound: $e');
    }
  }

  /// 立体の試合のあいだは止める。
  static void inMatch(bool on) {
    _it._match = on;
    unawaited(_it._apply());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _away = state != AppLifecycleState.resumed;
    unawaited(_apply());
  }

  Future<void> _apply() async {
    try {
      await (_match || _away || Save.quiet.value ? _player?.pause() : _player?.resume());
    } catch (e) {
      debugPrint('sound: $e');
    }
  }
}
