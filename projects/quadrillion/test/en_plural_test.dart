// 英語の複数形と記号（1.2.0）。「1 stores」と出ていた・「·」が同梱のフォントに無く豆腐になっていた。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/l10n/l10n.dart';
import 'package:quadrillion/l10n/lang.dart';

void main() {
  setUp(() => L.lang = 'en');
  tearDown(() => L.lang = 'ja');

  test('数が1なら、直後の名詞は単数。2以上・0は複数のまま', () {
    expect(tr('{0}店', [1]), '1 store');
    expect(tr('{0}店', [2]), '2 stores');
    expect(tr('{0}店', [0]), '0 stores');
    expect(tr('工場を{0}か所', [1]), '1 factory');
    expect(tr('{0}人@@units', [1]), '1 person');
    expect(tr('約{0}か月（{1}年）', [1, 1]), 'about 1 month (1 year)');
  });

  test('日本語は変わらない', () {
    L.lang = 'ja';
    expect(tr('{0}店', [1]), '1店');
  });

  test('単数の表は、複数形の語だけ（動詞を入れて「1 i」のようにしない）', () {
    for (final e in oneOf.entries) {
      expect(e.key == e.value || e.key.length > e.value.length || e.key == 'people', isTrue, reason: e.key);
    }
  });

  test('英語の表に、同梱のフォントに無い「·」(U+00B7) を使わない', () {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      expect(f.readAsStringSync().contains('·'), isFalse, reason: f.path);
    }
  });
}
