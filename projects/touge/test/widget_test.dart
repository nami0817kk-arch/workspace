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
    final src = ['index.html', 'ui.js', 'race.js', 'core.js', 'races.js', 'skills.js', 'story.js', 'folk.js', 'sound.js', 'way.js'].map((f) => File('assets/game/$f').readAsStringSync()).join();
    expect(src, isNot(contains('https://')));
    const team = ['ace', 'iguchi', 'hayase', 'togawa', 'kusunoki', 'asahina', 'kijima', 'ashida'];
    final used = RegExp(r'(?:src="|url\()([\w.]+\.(?:js|jpg|webp))').allMatches(src).map((m) => m[1]!).toSet()
      ..addAll([for (var i = 1; i <= 24; i++) 'n$i', ...team].expand((f) => ['$f.jpg', 'cut_$f.webp', 'ride_$f.webp', 'up_$f.webp', 'low_$f.webp', 'out_$f.webp']))
      ..addAll([for (var i = 1; i <= 24; i++) 'n$i', ...team].expand((f) => ['cut_${f}_smile.webp', 'cut_${f}_sad.webp', 'cut_${f}_fire.webp']))
      ..addAll(['mori', 'coach', 'agent', 'mizuno'].map((f) => 'cut_$f.webp'))
      ..addAll(['paddy', 'paddy_a', 'river', 'alps', 'town', 'crowd0', 'crowd1', 'grass', 'cedar0', 'cedar1', 'bush', 'oak', 'oak_a', 'oak_s', ...[0, 1, 2, 3, 4, 5].expand((i) => ['foe${i}u', 'foe${i}l', 'foe${i}u_m', 'foe${i}l_m'])].map((f) => 'w_$f.webp'))
      ..addAll(['rival.jpg', 'me_calm_p.webp', ...['seo', 'kai', 'toba', 'izumi', 'kamishiro', 'oba', 'miyoshi', 'shirai'].map((f) => 'foe_$f.jpg')])
      ..addAll(['room', 'school', 'pass', 'camp', 'spring', 'autumn', 'winter'].map((f) => 'bg_$f.jpg'));
    expect(used, containsAll(['core.js', 'scene.js', 'ui.js']));
    for (final f in used) {
      expect((await rootBundle.load('assets/game/$f')).lengthInBytes, greaterThan(0), reason: f);
    }
    expect((await rootBundle.load(gameAsset)).lengthInBytes, greaterThan(0));
  });
}
