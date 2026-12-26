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
    final src = ['index.html', 'ui.js', 'core.js', 'races.js', 'skills.js', 'story.js', 'sound.js'].map((f) => File('assets/game/$f').readAsStringSync()).join();
    expect(src, isNot(contains('https://')));
    const team = ['ace', 'iguchi', 'hayase', 'togawa', 'kusunoki', 'asahina', 'kijima', 'ashida'];
    final used = RegExp(r'(?:src="|url\()([\w.]+\.(?:js|jpg|webp))').allMatches(src).map((m) => m[1]!).toSet()
      ..addAll(team.expand((f) => ['$f.jpg', 'cut_$f.webp', 'ride_$f.webp']))
      ..addAll(['mori', 'coach', 'agent', 'mizuno', 'boss', 'soma'].map((f) => 'cut_$f.webp'))
      ..addAll(['rival.jpg', 'me_calm_p.webp'])
      ..addAll(['room', 'school', 'pass', 'camp', 'spring', 'autumn', 'winter', 'town', 'alps'].map((f) => 'bg_$f.jpg'));
    expect(used, containsAll(['core.js', 'scene.js', 'ui.js']));
    for (final f in used) {
      expect((await rootBundle.load('assets/game/$f')).lengthInBytes, greaterThan(0), reason: f);
    }
    expect((await rootBundle.load(gameAsset)).lengthInBytes, greaterThan(0));
  });
}
