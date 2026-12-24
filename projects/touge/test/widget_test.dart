import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:touge/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // WebView はテスト環境で動かない。同梱もれと、端末の外への読み込み（圏外で壊れる）だけを止める。
  test('ゲームが使うファイルが全部アプリに入っていて、外から読み込まない', () async {
    // scene.js は束ねた three.js の注記に URL を含むので、読み込みの形だけを見る
    expect(File('assets/game/scene.js').readAsStringSync(), isNot(matches(RegExp(r'''(?:fetch|importScripts|import)\(['"`]https?:'''))));
    final src = ['index.html', 'ui.js', 'core.js', 'races.js', 'story.js', 'extra.js', 'road.js', 'sound.js'].map((f) => File('assets/game/$f').readAsStringSync()).join();
    expect(src, isNot(contains('https://')));
    final used = RegExp(r'(?:src="|url\()([\w.]+\.(?:js|jpg|webp))').allMatches(src).map((m) => m[1]!).toSet()
      ..addAll(['hayase', 'ace', 'mori', 'coach', 'rival', 'mizuno', 'mother', 'ogochi', 'kamishiro', 'asahina', 'kijima'].map((f) => '$f.jpg'))
      ..addAll(['hayase', 'ace', 'mori', 'coach', 'mizuno', 'mother', 'ogochi', 'kamishiro', 'asahina', 'kijima'].map((f) => 'cut_$f.webp'))
      ..addAll(['hero', 'stand', 'ace', 'hayase', 'asahina', 'kijima', 'rival', 'ogochi', 'kamishiro'].map((f) => 'ride_$f.webp'))
      ..addAll(['front', 'calm', 'joy', 'grit', 'sad'].map((f) => 'me_$f.webp'))
      ..addAll(['school', 'pass', 'camp', 'spring', 'autumn', 'winter'].map((f) => 'bg_$f.jpg'));
    expect(used, containsAll(['core.js', 'scene.js', 'ui.js']));
    for (final f in used) {
      expect((await rootBundle.load('assets/game/$f')).lengthInBytes, greaterThan(0), reason: f);
    }
    expect((await rootBundle.load(gameAsset)).lengthInBytes, greaterThan(0));
  });
}
