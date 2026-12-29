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
    for (final k in [...girlWords.keys, ...motherWords.keys]) {
      // 表の中のほかにも、1か所はある
      expect(k.replaceAll('\n', r'\n').allMatches(all).length, greaterThan(1), reason: k);
    }
  });

  test('年ごとの文と絵がそろっている', () {
    expect(cupNames.length, years.length);
    for (final m in [scenes, cupAfter, cupOther, foeTalks, memories]) {
      expect(m.keys, route);
    }
    expect([...between.keys, ...heirBetween.keys], [...route.skip(1), ...route.where((y) => y > 0 && y < 14)]);
    for (final (i, y) in years.indexed.where((e) => route.contains(e.$1))) {
      expect(foeTalks[i]!.keys, ['good', 'bad', 'own', 'oops', 'last']);
      expect(memories[i]!.length, 3);
      expect(skyTexts.keys, contains(y.sky));
      final all = [foeNames[y.foe], ...rivalsOf(i)];
      expect(all.toSet().length, all.length, reason: '$all');
    }
    expect(foeArts.length, foeNames.length);
    // 100人の名前は、足りていて、だれとも重ならない。同じ名字の主人公のときは1つ減る
    expect(crowdNames.toSet(), hasLength(crowdNames.length));
    expect(crowdNames.length, greaterThan(crowd - 6));
    expect({...crowdNames}.intersection({...foeNames, ...rivalNames, ...kidNames, '沢田', '大西', '倉田'}), isEmpty);
    expect([courseTexts.length, suits.length], [placeNames.length, placeNames.length]);
    expect(gearTexts.keys.toSet(), {for (final g in gears) g.id});
    expect(traitTexts.keys, [for (final t in traits) t.id]);
    for (final stage in [0, 1, 2]) {
      // 1つの人生で要る数より多い
      // 第2章の年は2つずつ、ほかは3つずつ
      expect(dailies.where((d) => d.$1 == stage).length, greaterThanOrEqualTo(route.skip(1).where((y) => stageOf(y) == stage).fold<int>(0, (a, y) => a + (stage == 1 ? 2 : 3))));
    }
    for (final MapEntry(:key, :value) in sequels.entries) {
      expect(dailies[value].$1, lessThan(dailies[key].$1));
    }
    // 2代目からの分は、時期ごとに、その時期の年の数だけある。末尾に足しても、番号はずれない
    for (final stage in [0, 1, 2]) {
      expect(heirDailies.where((i) => dailies[i].$1 == stage).length, greaterThanOrEqualTo(route.where((y) => y > 0 && y < 14 && stageOf(y) == stage).length));
    }
    expect([dailies[heirDailies.first].$3.title, dailies[heirDailies.last].$3.title], ['サインの列', 'はじめての質問']);
    expect(taskTexts.keys, tasks.keys);
    expect(wazaTexts.keys, wazas);
    expect(careTexts, hasLength(Care.values.length));
    expect(foeLevels.keys, route);
    for (final s in [...scenes.values, ...heirScenes.values, for (final d in dailies) d.$3]) {
      expect({for (final c in s.choices) c.power}, Power.values.toSet(), reason: s.title);
      // 見出しは、親が母でも言い換えない
      expect(s.title, isNot(contains('父')));
    }
    final arts = {...foeArts, ...faces.values, 'daichi_old', 'garden', 'sea', 'woods', 'studio', 'spring', 'grad', 'child', 'title', 'heir', 'elder', 'rival_old', 'pass', 'farewell', for (final y in years) ...[y.art, y.after.$1, y.after.$2], for (final b in [...between.values, ...heirBetween.values]) b.$2, for (final d in dailies) d.$2};
    for (final a in arts) {
      for (final f in [false, true]) {
        expect(File(artPath(artOf(a, f))).existsSync(), isTrue, reason: artOf(a, f));
      }
    }
  });

  test('前の勝ち負けと選んだことが、あとの年の文に返ってくる。親が母でも、父と出ない', () {
    Life walk(int gen, bool mother, bool won, int said, void Function(Life) see) {
      final l = Life(family: '高橋', given: '光', female: mother)
        ..gen = gen
        ..mother = mother;
      if (gen > 1) l.elders.add((name: '高橋 誠', wins: 3, cups: 9, won: won ? 3 : 1, lost: won ? 1 : 3, title: null));
      while (l.step != Step.end) {
        see(l);
        if (l.step == Step.between) l.leaveBetween();
        while (l.step == Step.daily) {
          see(l);
          l.answer(said);
          l.leaveDaily();
        }
        l.choose(said);
        see(l);
        l.hole({'card': [[3, 4], [4, 4], [won ? 4 : 6, 4]], 'marks': const <String, dynamic>{}, 'n': 11, 'perf': 2, 'gauge': 0, 'day': const [2, 0, 0], 'field': const []});
        l.finish(won ? 1 : 2, won ? 0 : 1);
        see(l);
        l.leaveResult();
        if (l.step == Step.gift) l.take(l.gifts.first);
        if (l.step == Step.grow) l.leaveGrow();
        if (l.step == Step.season) l.leaveSeason();
      }
      return l;
    }

    final told = <(int, int, bool, int), String>{};
    for (final gen in [1, 2]) {
      for (final mother in [false, if (gen > 1) true]) {
        for (final won in [true, false]) {
          for (final said in [0, 1, 2]) {
            walk(gen, mother, won, said, (l) {
              final all = [sceneText(l), if (l.step == Step.between) betweenOf(l)!.$3, if (l.step == Step.daily) dailyText(l), if (l.step == Step.home) ...[say(l.scene.choices[said].after, l), memoryOf(l)], if (l.step == Step.result) for (final c in [0, 1, 2]) afterOf(l, c)];
              for (final t in all.where((t) => t.isNotEmpty)) {
                expect(t, isNot(contains('{}')));
                if (mother) expect(t, isNot(contains('父')), reason: t);
                for (final (who, line) in beatsOf(t)) {
                  expect(line, isNotEmpty, reason: t);
                  if (isTalk(t)) expect(line.length, lessThan(90), reason: line);
                  if (who != null) expect(faceOf(who, l), who == '父' && gen > 1 ? (l.year == 13 ? 'daichi_old' : 'elder') : faces[who]);
                }
              }
              if (!mother) told[(gen, l.year, won, said)] = sceneText(l) + (betweenOf(l)?.$3 ?? '');
            });
          }
        }
      }
    }
    for (final gen in [1, 2]) {
      expect(told[(gen, 7, true, 0)], isNot(told[(gen, 7, false, 0)]));
      expect(told[(gen, 8, true, 0)], isNot(told[(gen, 8, false, 0)]));
      expect(told[(gen, 10, true, 0)], isNot(told[(gen, 10, false, 0)]));
      expect({for (final s in [0, 1, 2]) told[(gen, 11, true, s)]}, hasLength(3));
    }
    expect(told[(1, 12, true, 0)], isNot(told[(1, 12, false, 0)]));
    expect(told[(2, 6, true, 0)], isNot(told[(2, 6, false, 0)]));
    // 1代目と同じ話は、2代目には出ない
    for (final y in route.where((y) => y < 14)) {
      expect(told[(2, y, true, 0)], isNot(told[(1, y, true, 0)]));
    }
  });

  test('物語は、どの代も、どの道すじでも会話で進み、名前の書きまちがいが無い', () {
    final names = RegExp(r'^([^「」、。\n]{1,6})：');
    for (final m in [...cupTales.values, ...heirTales.values, for (final y in route) ...[scenes[y]!.text, cupAfter[y]!.$1 + (cupTales[y] ?? ''), cupAfter[y]!.$2 + (cupTales[y] ?? ''), if (y > 0) ...[cupOther[y]! + (cupTales[y] ?? ''), between[y]!.$3(Life(family: 'a', given: 'b', female: false))]],
      for (final b in heirBetween.values) b.$3(Life(family: 'a', given: 'b', female: false)..gen = 2), for (final s in heirScenes.values) s.text.replaceAll('{}', '氷室：a'), for (final (a, b, c) in heirAfter.values) ...[a, b, if (c.isNotEmpty) c]]) {
      expect(isTalk(m), isTrue, reason: m);
      for (final p in m.split('\n')) {
        if (names.firstMatch(p) case final n?) expect(faces.keys, contains(n[1]), reason: p);
      }
      // 1つずつが、短い
      for (final (_, line) in beatsOf(m)) {
        expect(line.length, lessThan(90), reason: line);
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
