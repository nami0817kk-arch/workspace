// 難しさを測るための、大会の設定を作る。本物の Life を最後まで歩かせて、試合に渡す中身をそのまま並べる。
// dart run tool/golf/cups.dart 人生の数 [代] [girl] > build/cups.json のあと、node tool/golf/measure.js
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:golf_life/game/gear.dart';
import 'package:golf_life/game/life.dart';
import 'package:golf_life/game/tour.dart';

import 'range.dart';

/// 店での買い方。練習道具と、いま使っている物より高いクラブを、安い順に買う。余ったお金でコーチを呼ぶ。
void shop(Life l) {
  for (final g in [...gears]..sort((a, b) => a.price - b.price)) {
    if (l.have.contains(g.id) || g.price > l.cash) continue;
    // 使いこんだ物は、値段が3倍より高くならないと替えない
    if (g.slot == toolSlot || g.price > 3 * gearOf(l.use[g.slot]).price) l.buy(g.id);
  }
  for (final t in const [2, 1, 0]) {
    if (l.coach == null && l.cash > coaches[t].$1 * 2) l.hire(l.pride, t);
  }
  if (l.tired > 1) l.care();
}

void main(List<String> args) {
  final lives = int.parse(args.first), rng = Random(7), out = <String, List<Object?>>{}, sums = <String, List<double>>{};
  // 腕ごとの、優勝の割合と、優勝を逃したときに5位までに入る割合（measure.js で測った値）。力の伸び・クラブ・相手の備えが、これで変わる
  for (final (who, wins, tops) in [('good', .5, .75), ('usual', .37, .65), ('new', .2, .5)]) {
    for (var n = 0; n < lives; n++) {
      final k = n % 3, l = Life(family: 'a', given: 'b', female: args.length > 2, gifts: drawTraits(Random(n + 999)), random: Random(n));
      if (args.length > 1) l.gen = int.parse(args[1]);
      var turn = n;
      while (l.step != Step.end) {
        switch (l.step) {
          case Step.month:
            // 得意にしたい分野と、ほかの分野を交互に練習する。疲れが2つたまったら3球でやめ、いっぱいなら任せる。6か月に1度は出かける
            turn++;
            shop(l);
            final a = turn.isEven ? const [[Area.far], [Area.straight, Area.putt], [Area.short]][k][turn ~/ 2 % (k == 1 ? 2 : 1)] : Area.values[turn ~/ 2 % 6];
            l.spend(l.suggest(l.pts, a));
            if (l.spent) {
              l.entrust(a);
            } else if (turn % 6 == 3 && l.asks.isNotEmpty) {
              l.meet();
            } else {
              // 技は、5か月に1度ほどひらめく
              final left = [for (final w in wazas) if ((l.waza[w] ?? 0) < 2) w];
              practiceAs(l, rng, who, a, more: l.tired > 1 ? 0 : 2, art: turn % 5 == 0 && left.isNotEmpty ? left[rng.nextInt(left.length)] : null);
            }
          case Step.daily:
            l
              ..answer(l.daily.choices.indexWhere((c) => c.power.index == k))
              ..leaveDaily();
          case Step.tale:
            l.leaveTale();
          case Step.home when l.year > 0:
            l.go(l.advice);
          case Step.home || Step.board:
            // 物語の大会は歳ごと、ほかは格と10歳きざみごとに測る。1つの組は200まで
            final key = l.isStory ? '$who ${l.year} ${l.age}' : '$who ${l.kind.name} ${l.age ~/ 10}0-${l.kind.name}';
            if ((out[key]?.length ?? 0) < 200) (out[key] ??= []).add({...l.match(), 'par': l.start.isEmpty ? null : l.start, 'pts': l.grown, 'areas': [for (final a in Area.values) l.areaOf(a)], 'seat': l.seat, 'lately': l.seasons.isEmpty ? null : l.seasons.last.rank});
            // 世界では、勝つ割合が落ちる
            final won = rng.nextDouble() < wins * (l.tour && l.kind.hard > 1.5 ? .7 : 1), place = won ? 1 : rng.nextDouble() < tops ? 2 + rng.nextInt(4) : 6 + rng.nextInt(20);
            l
              ..hole({'card': [[4, 4], [4, 4], [won ? 3 : 5, 4]], 'sum': won ? [-30, 0] : [0, -1], 'marks': const <String, dynamic>{}, 'n': 12, 'perf': 2, 'water': rng.nextInt(2), 'putt': 3, 'used': [2, turn.isEven ? 1 : 2, turn.isEven ? 3 : 2, 2, 4], 'gauge': 0, 'day': [for (var p = 0; p < 3; p++) p == k ? 3 : 1], 'field': const []})
              ..finish(place, won ? 0 : 2);
          case Step.result:
            l.leaveResult();
          case Step.draft:
            if (l.tiersOpen.contains(2)) l.setTier(2);
            l.depart();
          case Step.end:
        }
      }
      for (final from in const [20, 23, 28, 33, 39]) {
        // 年の割合（下部・国内・世界）、世界50位以内の年
        final s = [for (final x in l.seasons) if (x.age >= from && x.age < const {20: 23, 23: 27, 28: 33, 33: 39, 39: 46}[from]!) x], add = sums['$who $from歳から 下部・国内・世界・50位以内（％） 賞金の順位・世界の順位・世界で70位より下（％）'] ??= List.filled(7, 0);
        add[6] += 100 * s.where((x) => x.tier == 2 && x.rank > 70).length / s.length / lives;
        for (final (i, x) in [for (var t = 0; t < 3; t++) s.where((x) => x.tier == t).length, s.where((x) => x.world <= 50).length].indexed) {
          add[i] += 100 * x / s.length / lives;
        }
        add[5] += s.fold(0, (a, x) => a + x.world) / s.length / lives;
        add[4] += s.fold(0, (a, x) => a + x.rank) / s.length / lives;
      }
      for (final kind in Kind.values) {
        final rs = [for (final r in l.results) if (r.length > 10 && r[9] == 1 && r[10] == kind.index) r], add = sums['$who 任せた${kind.name} 回数・優勝・5位まで・予選落ち（1人生）'] ??= List.filled(4, 0);
        for (final (i, x) in [rs.length, rs.where(Life.wonOf).length, rs.where((r) => Life.placeOf(r) < 6).length, rs.where((r) => r[0] == missedCut).length].indexed) {
          add[i] += x / lives;
        }
      }
    }
  }
  stdout.write(jsonEncode(out));
  // 舞台の上がり方と、任せた大会の成績
  for (final MapEntry(key: k, value: v) in sums.entries) {
    stderr.writeln('$k ${v.map((x) => x.toStringAsFixed(1)).join(' ')}');
  }
}
