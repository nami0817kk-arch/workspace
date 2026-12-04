import 'package:flutter_test/flutter_test.dart';
import 'package:ranse/engine/dex_hints.dart';
import 'package:ranse/engine/ending.dart';

/// 図鑑の手がかり（2026-12-04、12月の版）。
void main() {
  test('どの最期にも届き方の一行があり、余りがない', () {
    final ids = {for (final d in kHandEndings) d.id};
    final missing = ids.where((id) => !kEndingHints.containsKey(id)).toList();
    final extra = kEndingHints.keys.where((id) => !ids.contains(id)).toList();
    expect(missing, isEmpty, reason: '手がかりの無い最期: $missing');
    expect(extra, isEmpty, reason: '最期の無い手がかり: $extra');
  });

  test('一行は数字も差し込み記号も持たず、称号をそのまま写さない', () {
    final digit = RegExp('[0-9０-９]');
    for (final d in kHandEndings) {
      final h = kEndingHints[d.id]!;
      expect(h.trim(), isNotEmpty, reason: d.id);
      expect(digit.hasMatch(h), isFalse, reason: '${d.id}: $h');
      expect(h.contains('{'), isFalse, reason: '${d.id}: $h');
      expect(h.contains(d.title), isFalse, reason: '${d.id}: $h');
      expect(h.runes.length, inInclusiveRange(8, 60), reason: '${d.id}: $h');
    }
  });

  test('集めるほど開く三段', () {
    expect(hintStage(0, 80), 0);
    expect(hintStage(1, 80), 1);
    expect(hintStage(19, 80), 1);
    expect(hintStage(20, 80), 2);
    expect(hintStage(39, 80), 2);
    expect(hintStage(40, 80), 3);
    expect(hintStage(80, 80), 3);
    // 本数が四で割り切れない道（41本）
    expect(hintStage(10, 41), 1);
    expect(hintStage(11, 41), 2);
    expect(hintStage(20, 41), 2);
    expect(hintStage(21, 41), 3);
    expect(toNextStage(0, 80), 1);
    expect(toNextStage(5, 80), 15);
    expect(toNextStage(25, 80), 15);
    expect(toNextStage(40, 80), isNull);
    expect(toNextStage(10, 41), 1);
  });

  test('称号は前半だけ見せ、長さは変えない', () {
    const t = '寺の鐘を聞きながら逝った槍の名手';
    final m = maskTitle(t);
    expect(m.runes.length, t.runes.length);
    expect(m, startsWith('寺の鐘を'));
    expect(m, endsWith('〇〇'));
    expect(m, isNot(contains('名手')));
    for (final d in kHandEndings) {
      final m = maskTitle(d.title);
      expect(m, isNot(d.title), reason: d.id);
      expect(m.runes.length, d.title.runes.length);
    }
  });

  test('死に方の手がかり', () {
    for (final d in kHandEndings) {
      final s = deathHint(d);
      expect(s, endsWith('最期'));
      expect(s, isNot(contains('null')));
    }
  });

  test('共有の文に App Store のリンクが入る', () {
    final s = dexShareText(
      title: '畦で眠った百姓',
      tierName: '幻の最期',
      name: '太郎',
      age: 61,
      total: '3 ／ 1123',
    );
    expect(s, contains(kStoreUrl));
    expect(s, contains('― 幻の最期 ―'));
    final c = dexShareText(
      title: '畦で眠った百姓',
      tierName: 'よくある最期',
      name: '太郎',
      age: 61,
      total: '3 ／ 1123',
    );
    expect(c, isNot(contains('―')));
  });
}
