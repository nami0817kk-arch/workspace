// ignore_for_file: avoid_print
// 異名・顔なじみ・記者の本。どれも成し遂げたことだけで決まり、どんな人生にも1冊できることを見張る。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';

import 'career_test.dart' show live;
import 'season_test.dart' show careful, ways;

void main() {
  late final lives = [
    for (var i = 0; i < 160; i++) live(i, careful).s,
    for (var i = 0; i < 60; i++) live(i + 500, ways['休むだけ']!.$1).s,
  ];

  test('異名が散らばる', () {
    final last = <String, int>{}, all = <String, int>{}, steps = <int, int>{}, ages = <int>[];
    for (final s in lives) {
      final n = s.fame.nicks;
      last[n.lastOrNull?.name ?? '-'] = (last[n.lastOrNull?.name ?? '-'] ?? 0) + 1;
      steps[n.length] = (steps[n.length] ?? 0) + 1;
      for (final d in n) {
        ages.add(s.fame.feats[d]!.age);
      }
      for (final d in s.fame.feats.keys) {
        all[d.name] = (all[d.name] ?? 0) + 1;
      }
      expect({for (final d in n) s.fame.feats[d]!.at}.length, n.length, reason: '1日に付く名は1つだけ');
      expect(s.timeline.where((t) => t.$2.ja.endsWith('呼ばれ始めた')).length, n.length);
      // 小さい名から大きい名へだけ変わる
      expect([for (final d in n) d.weight], [...{for (final d in n) d.weight}]..sort());
    }
    print('最後の異名 $last\n成し遂げた $all\n異名の数 $steps\n付いた年齢の真ん中 ${(ages..sort())[ages.length ~/ 2]}');
    expect(last.values.reduce((a, b) => a > b ? a : b), lessThan(lives.length * .35), reason: '同じ異名ばかり');
    expect(last.length, greaterThan(9));
  });

  test('顔なじみに何度も当たる', () {
    final met = <int, int>{}, times = <int>[];
    for (final s in lives.take(160)) {
      final faces = [for (final f in Face.values) if (s.met[f.id] case (final w, final l)) w + l];
      met[faces.length] = (met[faces.length] ?? 0) + 1;
      times.addAll(faces);
    }
    print('会った人数 $met\n1人と当たる回数の真ん中 ${(times..sort())[times.length ~/ 2]}（最大 ${times.last}）');
    expect([for (final MapEntry(:key, :value) in met.entries) if (key >= 4) value].fold(0, (a, b) => a + b), greaterThan(130));
  });

  test('どの人生にも本ができ、印が残らず、別の人生で読んでも変わらない', () {
    for (final s in lives) {
      final book = Book.of(s), text = jsonEncode(book);
      expect(book.leaves.length, inInclusiveRange(3, 5));
      expect(RegExp(r'\{\w+\}').allMatches(text), isEmpty, reason: text);
      for (final l in book.leaves) {
        for (final (_, t) in l.lines) {
          expect([t.ja, t.en], everyElement(isNot('')), reason: '${l.title}');
        }
      }
    }
    final l = Legend.fromJson(jsonDecode(jsonEncode(Legend.of(lives.first, after: After.coach, shot: Shot.values.first))) as Map<String, dynamic>);
    final text = jsonEncode(l.book), page = l.book!.leaves[l.book!.leaves.length - 2].lines.last.$2.plain;
    generation = 2;
    addTearDown(() => generation = 1);
    expect(l.book!.leaves[l.book!.leaves.length - 2].lines.last.$2.plain, page);
    expect(jsonEncode(l.book), text);
  });

  test('保存しても変わらない', () {
    for (final s in lives.take(20)) {
      final json = jsonEncode(s.fame);
      expect(jsonEncode(Fame.fromJson(jsonDecode(json) as Map<String, dynamic>)), json);
    }
  });

  test('名前は代と男女で替わる', () {
    addTearDown(() => (herTour = false, generation = 1));
    final seen = <String>{};
    for (final her in [false, true]) {
      for (var g = 1; g <= 3; g++) {
        herTour = her;
        generation = g;
        seen.addAll([for (final f in Face.values) '${f.full}']);
      }
    }
    expect(seen.length, 48);
  });
}
