import 'package:flutter/services.dart';

/// 記録映像を動画に書き出す窓口。中身は iPhone の標準機能
/// （`ios/Runner/AppDelegate.swift` の FilmWriter、AVAssetWriter）。
///
/// **iPhone 以外では答える相手が居ない**ので [start] が投げる。呼ぶ側は
/// 投げられたら画像を送る。
class FilmWriter {
  const FilmWriter();

  static const _channel = MethodChannel('soccer_career/film');

  Future<void> start({
    required int width,
    required int height,
    required int fps,
  }) => _channel.invokeMethod<void>('start', {
    'width': width,
    'height': height,
    'fps': fps,
  });

  /// 1枚足す。[rgba] は幅 × 高さ × 4 バイト。
  Future<void> add(Uint8List rgba) =>
      _channel.invokeMethod<void>('frame', rgba);

  /// 書き終えて、置いた場所を返す。
  Future<String> finish() async =>
      (await _channel.invokeMethod<String>('finish'))!;

  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}
