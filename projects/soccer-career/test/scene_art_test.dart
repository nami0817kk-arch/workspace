/// 場面の絵（2026-12-04）。全部の出来事に絵があり、絵の元が揃っていること。
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/life_events.dart';
import 'package:soccer_career/game/scenarios.dart';
import 'package:soccer_career/models/look.dart';
import 'package:soccer_career/ui/player_portrait.dart';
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
      'assets/art/play/',
      'assets/art/tab/',
      'assets/art/face/',
    ]) {
      expect(pubspec, contains('- $dir'), reason: dir);
    }
  });

  test('全部の局面に場面の絵があり、1つの局面は1つの絵にだけ入る', () {
    final ids = ScenarioPool.all.map((s) => s.id).toSet();
    final missing = [
      for (final id in ids)
        if (PlayArt.forScenario(id) == null) id,
    ];
    expect(missing, isEmpty, reason: '局面を足したら PlayArt._plays にも足す');
    final listed = PlayArt.scenarioIds.toList();
    expect(listed.length, listed.toSet().length, reason: '同じ局面を2つの絵に入れている');
    final unknown = listed.where((id) => !ids.contains(id)).toList();
    expect(unknown, isEmpty, reason: '無い局面の ID を書いている');
  });

  test('局面・タブ・似顔の絵がファイルと元の絵で揃っている', () {
    for (final p in PlayArt.plays) {
      expect(File('assets/art/play/$p.webp').existsSync(), isTrue, reason: p);
      expect(File('art_source/p_$p.jpg').existsSync(), isTrue, reason: p);
    }
    for (final t in TabArt.values) {
      expect(File(t.asset).existsSync(), isTrue, reason: t.name);
      expect(File('art_source/t_${t.name}.jpg').existsSync(), isTrue);
    }
    for (final h in HairStyle.values) {
      expect(
        File(PlayerPortrait.layerA(h)).existsSync(),
        isTrue,
        reason: h.name,
      );
      expect(
        File(PlayerPortrait.layerB(h)).existsSync(),
        isTrue,
        reason: h.name,
      );
      expect(File('art_source/h_${h.name}.jpg').existsSync(), isTrue);
    }
  });

  test('似顔の層の行列は、選んだチャンネルだけを透明度にする', () {
    const c = Color(0xFF336699);
    for (var ch = 0; ch < 3; ch++) {
      final m = PlayerPortrait.channelMatrix(ch, c);
      expect(m.sublist(15, 18), [
        for (var i = 0; i < 3; i++) i == ch ? 1.0 : 0.0,
      ]);
      expect(m[4], closeTo(0x33, 0.01));
      expect(m[14], closeTo(0x99, 0.01));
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
