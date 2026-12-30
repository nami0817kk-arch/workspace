import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/gear.dart';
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
    expect(foeTalks.keys, route);
    expect([areaTexts.length, partTexts.length, rankTexts.length, talentMarks.length], [Area.values.length, Part.values.length, Area.values.length, 3]);
    expect(rankTexts.every((t) => t.length == gradeMarks.length - 2), isTrue);
    for (final (i, y) in years.indexed.where((e) => route.contains(e.$1))) {
      expect(foeTalks[i]!.keys, ['good', 'bad', 'own', 'oops', 'last']);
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
      expect(dailies.where((d) => d.$1 == stage).length, greaterThan(8));
    }
    for (final MapEntry(:key, :value) in sequels.entries) {
      expect(dailies[value].$1, lessThan(dailies[key].$1));
    }
    expect([dailies[heirDailies.first].$3.title, dailies[heirDailies.last].$3.title], ['サインの列', 'はじめての質問']);
    expect(taskTexts.keys, tasks.keys);
    expect(wazaTexts.keys, wazas);
    expect([actTexts.length, actCosts.length], [Act.values.length, Act.values.length]);
    expect(foeLevels.keys, route);
    for (final s in [for (final d in dailies) d.$3]) {
      expect({for (final c in s.choices) c.power}, Power.values.toSet(), reason: s.title);
      // 見出しは、親が母でも言い換えない
      expect(s.title, isNot(contains('父')));
    }
    final arts = {...foeArts, ...faces.values, 'daichi_old', 'garden', 'sea', 'woods', 'studio', 'spring', 'grad', 'child', 'title', 'heir', 'elder', 'rival_old', 'pass', 'farewell', 'home', 'inn', 'family', 'snow', 'bench', 'campus', for (final y in years) ...[y.art, y.after.$1, y.after.$2], for (final d in dailies) d.$2};
    for (final a in arts) {
      for (final f in [false, true]) {
        expect(File(artPath(artOf(a, f))).existsSync(), isTrue, reason: artOf(a, f));
      }
    }
  });

  test('節目の会話は、1代目が8回、2代目からが6回。短くて、名前の書きまちがいが無い。親が母でも、父と出ない', () {
    final names = RegExp(r'^([^「」、。\n]{1,6})：');
    for (final (gen, mother) in [(1, false), (2, false), (2, true), (3, false)]) {
      for (final won in [0, 1, 2]) {
        final l = Life(family: '高橋', given: '光', female: mother)
          ..gen = gen
          ..mother = mother;
        if (gen > 1) l.elders.add((name: '高橋 誠', wins: 3, cups: 9, won: won, lost: 1, title: null));
        var count = 0;
        for (final y in l.path) {
          for (final past in [false, true]) {
            l
              ..year = y
              ..past = past;
            final tale = taleOf(l);
            if (tale == null) continue;
            count++;
            final (head, art, text) = tale;
            expect(File(artPath(artOf(art, l.female))).existsSync(), isTrue, reason: art);
            if (mother) expect(head + text, isNot(contains('父')), reason: text);
            expect(text, isNot(contains('{}')));
            final beats = beatsOf(text);
            expect(beats.length, inInclusiveRange(3, 7), reason: head);
            expect(beats.any((b) => b.$1 != null), isTrue);
            for (final (who, line) in beats) {
              expect(line.length, lessThan(90), reason: line);
              if (who != null) expect(File(artPath(artOf(faceOf(who, l), l.female))).existsSync(), isTrue);
              for (final p in line.split('\n')) {
                expect(names.hasMatch(p), isFalse, reason: p);
              }
            }
          }
          expect(memoryOf(l) ?? '', mother ? isNot(contains('父')) : anything);
          for (final c in [0, 1, 2]) {
            expect(afterOf(l, c), mother ? isNot(contains('父')) : isNotEmpty);
          }
        }
        expect(count, gen > 1 ? 6 : 8);
      }
    }
  });

  test('出かけた先の文は、前に選んだことで変わる。親が母でも、父と出ない', () {
    for (final mother in [false, true]) {
      for (final (i, d) in dailies.indexed) {
        final seen = <String>{};
        for (final said in [0, 1, 2]) {
          final l = Life(family: 'a', given: 'b', female: false)
            ..gen = 2
            ..mother = mother
            ..year = [6, 9, 11][d.$1]
            ..step = Step.daily
            ..asks = [i];
          if (sequels[i] case final b?) l.kept[b] = said;
          final all = [dailyText(l), actMeet(l), for (final c in d.$3.choices) ...[say(c.say, l), say(c.after, l)]];
          seen.add(all.first);
          for (final t in all) {
            expect(t, isNot(contains('{}')));
            if (mother) expect(t, isNot(contains('父')), reason: t);
          }
        }
        expect(seen, hasLength(sequels.containsKey(i) && d.$3.text.contains('{}') ? 3 : 1), reason: d.$3.title);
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
