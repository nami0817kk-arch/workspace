import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// 書体に入っている字。
Set<int> glyphs(String path) {
  final d = ByteData.sublistView(File(path).readAsBytesSync()), found = <int>{};
  for (var t = 0; t < d.getUint16(4); t++) {
    if (d.getUint32(12 + t * 16) != 0x636d6170) continue; // cmap
    final cmap = d.getUint32(12 + t * 16 + 8);
    for (var i = 0; i < d.getUint16(cmap + 2); i++) {
      final sub = cmap + d.getUint32(cmap + 4 + i * 8 + 4);
      if (d.getUint16(sub) != 4) continue;
      final segs = d.getUint16(sub + 6);
      for (var k = 0; k < segs; k += 2) {
        final end = d.getUint16(sub + 14 + k), start = d.getUint16(sub + 16 + segs + k);
        found.addAll([for (var c = start; c <= end; c++) c]);
      }
    }
  }
  return found;
}

void main() {
  test('書体に、画面の文の字が全部ある（無ければ tool/make_fonts.py を回す）', () {
    final used = <int>{
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        for (final line in f.readAsLinesSync()) ...line.split('//').first.runes.where((c) => c > 32),
    };
    for (final f in ['TennisText-Medium', 'TennisText-Black']) {
      final have = glyphs('assets/fonts/$f.ttf');
      expect(have.length, greaterThan(500));
      expect(String.fromCharCodes(used.difference(have)), isEmpty, reason: f);
    }
  });
}
