import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/text.dart';
import 'package:golf_life/theme.dart';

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
    for (final k in [...girlWords.keys, ...heirWords.keys, ...motherWords.keys]) {
      // 表の中のほかにも、1か所はある
      expect(k.replaceAll('\n', r'\n').allMatches(all).length, greaterThan(1), reason: k);
    }
  });

  test('年ごとの文と絵がそろっている', () {
    expect([scenes.length, cupNames.length, cupAfter.length, cupOther.length, foeTalks.length, memories.length], everyElement(years.length));
    for (final (i, y) in years.indexed) {
      expect(foeTalks[i].keys, ['good', 'bad', 'own', 'oops', 'last']);
      expect(memories[i].length, 3);
      expect(skyTexts.keys, contains(y.sky));
      final all = [foeNames[y.foe], ...rivalsOf(i)];
      expect(all.toSet().length, all.length, reason: '$all');
    }
    expect(foeArts.length, foeNames.length);
    expect(gearTexts.keys.toSet(), {for (final g in gears) g.id});
    for (final s in scenes) {
      expect({for (final c in s.choices) c.power}, Power.values.toSet(), reason: s.title);
    }
    final arts = {...foeArts, 'garden', 'sea', 'woods', 'studio', 'spring', 'grad', 'child', 'title', 'heir', 'elder', 'spring_m', 'rival_old', 'pass', 'farewell', for (final y in years) ...[y.art, y.after.$1, y.after.$2]};
    for (final a in arts) {
      for (final f in [false, true]) {
        expect(File(artPath(artOf(a, f))).existsSync(), isTrue, reason: artOf(a, f));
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
