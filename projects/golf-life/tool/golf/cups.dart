// 難しさを測るための、大会の設定を作る。本物の Life を最後まで歩かせて、試合に渡す中身をそのまま並べる。
// dart run tool/golf/cups.dart 人生の数 [代] [girl] > build/cups.json のあと、node tool/golf/measure.js
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:golf_life/game/life.dart';

void main(List<String> args) {
  final lives = int.parse(args.first), rng = Random(7), out = <String, List<Object?>>{};
  // 腕ごとの、優勝の割合の見込み。力の伸び・クラブ・相手の備えが、これで変わる
  for (final (who, wins) in [('good', .4), ('usual', .2), ('new', .0)]) {
    for (var n = 0; n < lives; n++) {
      final k = n % 3, l = Life(family: 'a', given: 'b', female: args.length > 2, trait: traits[n % traits.length], random: Random(n));
      if (args.length > 1) l.gen = int.parse(args[1]);
      var turn = n;
      while (l.step != Step.end) {
        switch (l.step) {
          case Step.month:
            // 得意にしたい分野と、ほかの分野を交互に練習する。疲れが2つたまったら休み、3か月に1度は技をみがくか、出かける
            turn++;
            if (l.tired > 1) {
              l.rest();
            } else if (turn % 6 == 0 && l.offers.isNotEmpty) {
              l.learn(l.offers[rng.nextInt(l.offers.length)]);
            } else if (turn % 6 == 3 && l.asks.isNotEmpty) {
              l.meet();
            } else {
              l.train(turn.isEven ? const [[Area.far], [Area.straight, Area.putt], [Area.short]][k][turn ~/ 2 % (k == 1 ? 2 : 1)] : Area.values[turn ~/ 2 % 6]);
            }
          case Step.daily:
            l
              ..answer(l.daily.choices.indexWhere((c) => c.power.index == k))
              ..leaveDaily();
          case Step.tale:
            l.leaveTale();
          // 出るのは年に1つ。物語の年は物語の大会、ほかの年は春。測るのは、物語の大会と、その前の年の1つ
          case Step.home when !l.isStory && (l.places.isNotEmpty || l.age == l.now.age):
            l.skip();
          case Step.home when l.year > 0:
            l.go(l.advice);
          case Step.home || Step.board:
            if (l.isStory || l.age == l.now.age - 1) (out['$who ${l.year} ${l.age}'] ??= []).add({...l.match(), 'par': l.start.isEmpty ? null : l.start, 'pts': l.grown, 'areas': [for (final a in Area.values) l.areaOf(a)], 'seat': l.seat, 'lately': l.seasons.isEmpty ? null : l.seasons.last.rank});
            final won = rng.nextDouble() < wins;
            l
              ..hole({'card': [[4, 4], [4, 4], [won ? 3 : 5, 4]], 'sum': won ? [-30, 0] : [0, -1], 'marks': const <String, dynamic>{}, 'n': 12, 'perf': 2, 'water': rng.nextInt(2), 'putt': 3, 'gauge': 0, 'day': [for (var p = 0; p < 3; p++) p == k ? 3 : 1], 'field': const []})
              ..finish(won ? 1 : 4, won ? 0 : 2);
          case Step.result:
            l.leaveResult();
          case Step.gift:
            l.take(l.gifts.first);
          case Step.end:
        }
      }
    }
  }
  stdout.write(jsonEncode(out));
}
