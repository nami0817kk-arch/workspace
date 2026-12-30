import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/draw.dart';
import 'package:tennis_life/game/season.dart';

import 'season_test.dart' show careful, best, playYear, winter;

void main() {
  test('世界の順位は、重ならずに上から並び、去年の順位も出る', () {
    for (var seed = 0; seed < 12; seed++) {
      final s = Season(heroes[seed % 4], random: Random(seed));
      for (var y = 0; y < 3; y++) {
        final all = s.standings, others = [for (final e in all) if (e.pro != null && e.pro!.id != Roster.rivalId) e.rank!];
        expect(others.toSet().length, others.length);
        expect(others.contains(s.rank), isFalse);
        expect([for (final e in all) if (e.pro == null) e.rank], [s.rank]);
        expect({for (final e in all) e.pro?.id}.length, all.length);
        for (final e in all) {
          if (e.pro case final p?) expect(s.proOf(p.id)?.name.ja, p.name.ja);
        }
        if (y > 0) expect(all.where((e) => e.before != null).length, greaterThan(20));
        playYear(s, careful, best);
        s.toShow = 0;
        if (s.talk case final t?) s.reply(t.replies.first);
        winter(s, seed);
        s
          ..settle(Aim.values[seed % 4], s.coach)
          ..nextYear();
      }
    }
  });

  test('勝ち上がり表は、進んでも書き換わらず、見えていた相手と本当に当たる', () {
    var upsets = 0, titles = 0, draws = 0;
      for (var seed = 0; seed < 160; seed++) {
      final s = Season(heroes[seed % 4], random: Random(seed));
      // いろいろな段の大会に出るため、点を先に持たせる
      final rich = const [0, 700, 1600, 5200][seed % 4];
      if (rich > 0) s.results = [for (var i = 0; i < 5; i++) (-9 + i, rich)];
      // 深くまで進む回も作る
      for (var i = 0; i < 8; i++) {
        s.abilities[i] = const [70, 88, 99][seed % 3];
      }
      s
        ..money = 900000
        ..slot = seed % 8 == 7 && rich == 5200 ? 8 : s.slot
        ..talk = null
        ..story = null
        ..tv = null;
      final e = s.stops.where((e) => s.canEnter(e) && !e.tier.team).last;
      s.plan(Practice.serve, e, mine: true);
      final path = [for (final p in s.pathOf(s.run!)) p.id];
      Draw? before;
      while (true) {
        final r = s.run!, d = Draw.of(s)!;
        draws++;
        expect([for (final p in s.pathOf(r)) p.id], path, reason: '先の相手は、進んでも替わらない');
        if (!r.over) expect(s.opponent.id, path[r.round]);
        final loaded = Season.fromJson(s.toJson());
        expect([for (final x in Draw.of(loaded)!.seats) x.who?.id], [for (final x in d.seats) x.who?.id]);
        if (d.seats.isEmpty) {
          expect(d.group.fold(0, (a, g) => a + g.$2), d.group.fold(0, (a, g) => a + g.$3));
          expect({for (final g in d.group) g.$1?.id, for (final p in d.others) p.id}.length, 8);
        } else {
          final ids = [for (final x in d.seats) x.who?.id, for (final x in d.seats) if (x.was != null) x.was!.id];
          expect(ids.toSet().length, ids.length, reason: '同じ人は2度出ない');
          if (before != null && before.seats.isNotEmpty) {
            for (var i = 1; i < 8; i++) {
              expect(d.seats[i].who!.id, before.seats[i].who!.id);
            }
            for (var i = 0; i < 4; i++) {
              if (before.quarter[i] != null) expect(d.quarter[i], before.quarter[i]);
            }
            for (var i = 0; i < 2; i++) {
              if (before.semi[i] != null) expect(d.semi[i], before.semi[i]);
            }
          }
          if (r.over) {
            expect(d.winner, isNotNull);
            expect(d.seats[d.winner!].who == null, r.champion);
            final lost = r.played.last;
            // 8強から先で負けたら、倒した人がその先に残っている
            if (!r.champion && d.seats[0].who == null) {
              final i = r.round - r.qualifiers - d.first, up = i == 0 ? d.quarter[0]! : i == 1 ? d.semi[0]! : d.winner!;
              expect(d.seats[up].who!.id, lost.foeId);
            }
            upsets += d.upsets.length;
            if (r.champion) titles++;
          }
        }
        before = d;
        if (r.over) break;
        s.play(s.newMatch()..playOut());
      }
    }
    // ignore: avoid_print
    print('表 $draws 回、波乱 $upsets、優勝 $titles');
    expect(min(upsets, titles), greaterThan(20));
  });
}
