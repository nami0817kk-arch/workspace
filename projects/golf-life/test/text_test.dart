import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/text.dart';

void main() {
  test('画面の文は lib/text.dart だけにある', () {
    final ja = RegExp('[ぁ-んァ-ヶ一-龠]');
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('text.dart')) continue;
      for (final line in f.readAsLinesSync()) {
        expect(ja.hasMatch(line.split('//').first), isFalse, reason: '${f.path}: $line');
      }
    }
  });

  test('言い換えの元の文が、本当にある', () {
    final all = File('lib/text.dart').readAsStringSync();
    final body = all.substring(0, all.indexOf('const girlWords'));
    for (final k in {...girlWords, ...motherWords, ...masterWords, ...manCoachWords}.keys) {
      expect(body.contains(k.replaceAll('\n', r'\n')), isTrue, reason: k);
    }
  });

  test('世代・性別・隣に立つ人で、文と絵が変わる', () {
    Hero make({bool female = false, Legacy? l, bool pupil = false}) {
      final h = Hero(0, List.filled(12, 50), Shape.low, Nature.calm, Talent.wind)..female = female;
      if (l != null) h.inherit(l, pupil: pupil);
      return h;
    }

    Legacy parent({int gen = 0, bool female = false, int caddie = 0}) =>
        Legacy(gen: gen, female: female, kind: 1, wins: 0, majors: 0, caddie: caddie, money: 0, child: true, traits: const [], line: const []);
    expect(make().say('$fatherName・$coachName・${rivalNames[0]}'), '$fatherName・$coachName・${rivalNames[0]}');
    final girl = make(female: true, l: parent(female: true, caddie: 1));
    expect(girl.say('$fatherName・$coachName・${rivalNames[0]}・${caddieNames[0].$1}'), '母・大地コーチ・氷室 静・夏希');
    expect(girl.say(caddieCoachTexts[1][0]), contains('大地コーチ'), reason: 'コーチの名前が、新しいキャディの名前に化けない');
    expect((girl.era, girl.art('father'), girl.art('coach'), girl.art('hero')), (1, 'elder_f', 'daichi_old', 'hero_f'));
    final third = make(l: parent(gen: 1, caddie: 0), pupil: true);
    expect(third.say('お父さんと$coachName'), '師匠と夏希コーチ');
    expect(Legacy.fromJson(parent(gen: 4).toJson().cast<String, dynamic>()).gen, 4);
  });

  test('使う絵が全部ある', () {
    final files = {for (final f in Directory('assets/art').listSync()) f.uri.pathSegments.last};
    final names = {
      ...RegExp(r"'([a-z_]+)'").allMatches(File('lib/game/pro.dart').readAsStringSync() + File('lib/game/career.dart').readAsStringSync()).map((m) => m[1]!),
    }.difference({'v', 'hero', 'legacy', 'abilities', 'traits', 'start', 'now', 'issues', 'training', 'deeds', 'bond', 'friendship', 'pro', 'flags', 'records', 'best', 'life', 'yes', 'done', 'skips', 'known', 'asked', 'season', 'log', 'trend', 'history', 'waves', 'highs', 'duels', 'ways', 'road', 'outlook', 'memories', 'pupil', 'name', 'body'});
    for (final (female, grown) in [(false, false), (false, true), (true, true)]) {
      final h = Hero(0, List.filled(12, 50), Shape.low, Nature.calm, Talent.wind)
        ..female = female
        ..grown = grown;
      for (final n in {...names, for (final e in events) e.art, 'hero', 'father', 'coach', ...rivalArts, ...partnerArts}) {
        expect(files, contains('${h.art(n)}.webp'), reason: n);
      }
    }
  });

  test('見出しの書体に、画面の文の字が全部ある', () {
    final d = ByteData.sublistView(File('assets/fonts/ShipporiMinchoB1-ExtraBold.ttf').readAsBytesSync());
    final glyphs = <int>{};
    for (var t = 0; t < d.getUint16(4); t++) {
      if (d.getUint32(12 + t * 16) != 0x636d6170) continue; // cmap
      final cmap = d.getUint32(12 + t * 16 + 8);
      for (var i = 0; i < d.getUint16(cmap + 2); i++) {
        final sub = cmap + d.getUint32(cmap + 4 + i * 8 + 4);
        if (d.getUint16(sub) != 4) continue;
        final segs = d.getUint16(sub + 6);
        for (var k = 0; k < segs; k += 2) {
          final end = d.getUint16(sub + 14 + k), start = d.getUint16(sub + 16 + segs + k);
          glyphs.addAll([for (var c = start; c <= end; c++) c]);
        }
      }
    }
    expect(glyphs.length, greaterThan(1000));
    final used = File('lib/text.dart').readAsStringSync().runes.where((c) => c > 32).toSet();
    expect(String.fromCharCodes(used.difference(glyphs)), isEmpty);
  });
}
