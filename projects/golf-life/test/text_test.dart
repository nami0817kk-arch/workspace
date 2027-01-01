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
    expect({...crowdNames}.intersection({...foeNames, ...rivalNames, kidName, '沢田'}), isEmpty);
    expect([courseTexts.length, suits.length], [placeNames.length, placeNames.length]);
    expect(gearTexts.keys.toSet(), {for (final g in gears) g.id});
    expect(traitTexts.keys, [for (final t in traits) t.id]);
    expect([guestTexts.length, guestNames.length], [Guest.values.length, Guest.values.length]);
    expect(taskTexts.keys, tasks.keys);
    expect(wazaTexts.keys, wazas);
    expect(foeLevels.keys, route);
    final arts = {...foeArts, 'riku', ...faces.values, for (final g in Guest.values) guestArt(g), 'garden', 'sea', 'woods', 'studio', 'spring', 'grad', 'child', 'title', 'heir', 'rival_old', 'pass', 'farewell', 'home', 'inn', 'family', 'snow', 'bench', 'campus', for (final y in years) ...[y.art, y.after.$1, y.after.$2]};
    for (final a in arts) {
      expect(File(artPath(a)).existsSync(), isTrue, reason: a);
    }
  });

  test('節目の会話は8回。短くて、名前の書きまちがいが無い', () {
    final names = RegExp(r'^([^「」、。\n]{1,6})：'), l = Life(family: '高橋', given: '光');
    var count = 0;
    for (final y in route) {
      for (final past in [false, true]) {
        l
          ..year = y
          ..past = past;
        final tale = taleOf(l);
        if (tale == null) continue;
        count++;
        final (head, art, text) = tale;
        expect(File(artPath(art)).existsSync(), isTrue, reason: art);
        final beats = beatsOf(text);
        expect(beats.length, inInclusiveRange(3, 7), reason: head);
        expect(beats.any((b) => b.$1 != null), isTrue);
        for (final (_, line) in beats) {
          expect(line.length, lessThan(90), reason: line);
          for (final p in line.split('\n')) {
            expect(names.hasMatch(p), isFalse, reason: p);
          }
        }
      }
      for (final c in [0, 1, 2]) {
        expect(afterOf(l, c), isNotEmpty);
      }
    }
    expect(count, 8);
  });

  test('来る人の文は、2回目から変わる', () {
    final l = Life(family: 'a', given: 'b')
      ..year = 11
      ..help = Area.putt;
    for (final g in Guest.values) {
      l
        ..guest = g
        ..visits.clear();
      final first = guestSays(l, g);
      l.visits[l.visitOf(g)] = 1;
      expect(guestSays(l, g), isNot(first));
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
