import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ranse/engine/birth.dart';
import 'package:ranse/engine/focus_grows.dart';
import 'package:ranse/engine/game.dart';
import 'package:ranse/engine/rng.dart';

/// 今年の重点の「伸びる能力」の札（`FocusDef.grows`）と、結果の一行（1.2.0）。
/// ストアのレビュー「どの行動でどの能力が上がるのか分かりにくい」に応えたもの。
final _digits = RegExp('[0-9０-９%％+＋]');

/// 札の語が、その年の `perYear` では動かない重点（岐路やのちの年で効く）。上がったかは見ない。
const _later = {'conquer', 'mj_choryaku', 'mu_kake', 'yojo'};

/// 見落とすと困る語（武・知・政・魅・運・銭・縁）。たいてい上がるのに札に無ければ落とす。
const _core = ['武', '知', '政', '魅', '運', '銭', '縁'];

class _Seen {
  /// 重点（tag と札の並び）→ 選んだ数。
  final picks = <String, int>{};

  /// 重点 → 語 → 上がった数。
  final grew = <String, Map<String, int>>{};
}

void _life(int seed, _Seen out) {
  final rng = Rng(seed);
  final g = Game(rng: rng);
  g.start(rollBirth(rng));
  final r = Rng(seed + 31);
  var n = 0;
  while (!g.finished && n++ < 4000) {
    final p = g.prompt!;
    final i = r.range(0, p.choices.length - 1);
    if (p.title != 'この年の心がけ') {
      for (final c in p.choices) {
        expect(c.grows, isEmpty, reason: '岐路の手に札: ${c.label}');
      }
      g.choose(i);
      continue;
    }
    for (final c in p.choices) {
      // 札はすべての重点に付く（謀反の支度だけは上がるものがない）。
      if (c.label != '謀反の支度をする') {
        expect(c.grows, isNotEmpty, reason: '札の無い重点: ${c.label}');
      }
      expect(c.grows.length, lessThanOrEqualTo(3), reason: c.label);
      expect(c.grows.toSet().length, c.grows.length, reason: c.label);
      for (final t in c.grows) {
        expect(
          kGrowWords.containsKey(t),
          isTrue,
          reason: '決めた語にない札「$t」: ${c.label}',
        );
        expect(_digits.hasMatch(t), isFalse, reason: t);
      }
    }
    final c = p.choices[i];
    final focus0 = Map.of(g.l.focus);
    final top = g.l.log.isEmpty ? null : g.l.log.first;
    g.choose(i);
    final tag = g.l.focus.keys.firstWhere((k) => g.l.focus[k] != focus0[k]);
    final key = '$tag|${c.grows.join(',')}';
    out.picks[key] = (out.picks[key] ?? 0) + 1;
    final m = out.grew.putIfAbsent(key, () => {});
    for (final t in g.lastGrown) {
      m[t] = (m[t] ?? 0) + 1;
    }
    // 結果の一行: その年に伸びたものを言葉で（数字なし）。
    final fresh = g.l.log.takeWhile((e) => !identical(e, top));
    final line = fresh.lastWhere((e) => e.txt.startsWith('今年は${c.label}。')).txt;
    expect(line, '今年は${c.label}。${grownLine(g.lastGrown, c.grows)}');
    expect(_digits.hasMatch(line), isFalse, reason: line);
    for (final t in g.lastGrown) {
      if (viaIsAbility(t)) expect(line, contains(t), reason: line);
    }
  }
  expect(g.finished, isTrue);
}

void main() {
  test('結果の一行の言い方', () {
    expect(grownLine(['知'], ['知']), '知が伸びた。');
    expect(grownLine(['武', '知', '銭'], ['武']), '武と知が伸び、銭が増えた。');
    expect(grownLine(['縁', '覚え'], ['縁']), '縁が広がり、覚えがめでたくなった。');
    // 体と心は、札にあるときだけ言う。
    expect(grownLine(['体', '心'], ['知']), '');
    expect(grownLine(['体', '心'], ['体', '心']), '体が休まり、心が和んだ。');
    expect(grownLine([], ['知']), '');
  });

  test('重点を作る場所のすべてに、表の札がある', () {
    final tags = <String>{};
    for (final f in Directory('lib/engine').listSync().whereType<File>()) {
      for (final m in RegExp(
        r"FocusDef\(\s*'(\w+)'",
      ).allMatches(f.readAsStringSync())) {
        tags.add(m.group(1)!);
      }
    }
    expect(tags.length, greaterThan(60));
    for (final t in tags) {
      if (kFocusNoGrows.contains(t)) continue;
      expect(kFocusGrows[t], isNotNull, reason: '表に無い重点: $t');
    }
    for (final e in kFocusGrows.entries) {
      expect(e.value, isNotEmpty, reason: e.key);
      expect(e.value.length, lessThanOrEqualTo(3), reason: e.key);
      for (final t in e.value) {
        expect(kGrowWords.containsKey(t), isTrue, reason: '${e.key}: $t');
      }
    }
  });

  test('札は、その重点で実際に上がるものと食い違わない', () {
    final seen = _Seen();
    for (var s = 0; s < 500; s++) {
      _life(9100 + s, seen);
    }
    var checked = 0;
    for (final e in seen.picks.entries) {
      if (e.value < 20) continue;
      checked++;
      final tag = e.key.split('|').first;
      final grows = e.key
          .split('|')
          .last
          .split(',')
          .where((t) => t.isNotEmpty)
          .toList();
      final m = seen.grew[e.key]!;
      // 札の語は、選んだ年に上がることがある。
      if (!_later.contains(tag)) {
        for (final t in grows) {
          expect(
            m[t] ?? 0,
            greaterThan(0),
            reason: '$tag の札「$t」が一度も上がらない（${e.value}回）',
          );
        }
      }
      // たいてい上がる能力・銭・縁は、札に出す。
      for (final t in _core) {
        final rate = (m[t] ?? 0) / e.value;
        if (rate >= .6) {
          expect(
            grows,
            contains(t),
            reason: '$tag は「$t」が${(rate * 100).round()}%の年に上がるのに札に無い',
          );
        }
      }
    }
    expect(checked, greaterThan(25), reason: '確かめた重点が少ない');
  });
}
