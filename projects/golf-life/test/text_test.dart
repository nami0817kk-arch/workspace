import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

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
