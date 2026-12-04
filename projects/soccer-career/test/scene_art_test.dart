/// 場面の絵（2026-12-04）。全部の出来事に絵があり、絵の元が揃っていること。
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/life_events.dart';
import 'package:soccer_career/ui/scene_art.dart';

void main() {
  test('全部の出来事に場面の絵がある', () {
    final missing = [
      for (final e in LifeEvents.catalogue)
        if (SceneArt.forEvent(e.id) == null) e.id,
    ];
    expect(
      missing,
      isEmpty,
      reason: '出来事を足したら SceneArt._scenes と README の表にも足す',
    );
  });

  test('場面の絵と節目の絵がファイルとして揃っている', () {
    final paths = [
      for (final s in SceneArt.scenes) 'assets/art/scene/$s.webp',
      for (final m in Moment.values) m.asset,
      SceneArt.ground,
    ];
    for (final p in paths) {
      expect(File(p).existsSync(), isTrue, reason: p);
    }
  });

  test('絵の元（art_source）から作り直せる', () {
    // 変換の道具が名前を決め打ちしているので、元の絵が欠けると作れない。
    for (final s in SceneArt.scenes) {
      expect(File('art_source/$s.jpg').existsSync(), isTrue, reason: s);
    }
    for (final m in Moment.values) {
      expect(
        File('art_source/m_${m.name}.jpg').existsSync(),
        isTrue,
        reason: m.name,
      );
    }
  });

  test('pubspec に絵の置き場が登録されている', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final dir in [
      'assets/art/',
      'assets/art/scene/',
      'assets/art/moment/',
    ]) {
      expect(pubspec, contains('- $dir'), reason: dir);
    }
  });

  test('暗い画面では線を暗く、紙を明るめのクラブの色にする', () {
    const club = Color(0xFF14345C);
    final light = inkColors(club, Brightness.light);
    final dark = inkColors(club, Brightness.dark);
    expect(light.ink, club);
    // 線と紙の明るさの差が、どちらの画面でも十分にある（絵が読める）。
    double contrast(Color a, Color b) =>
        (a.computeLuminance() - b.computeLuminance()).abs();
    expect(contrast(light.ink, light.paper), greaterThan(0.6));
    expect(contrast(dark.ink, dark.paper), greaterThan(0.12));
    // 暗い画面では線のほうが暗い（ネガにしない）。
    expect(
      dark.ink.computeLuminance(),
      lessThan(dark.paper.computeLuminance()),
    );
  });
}
