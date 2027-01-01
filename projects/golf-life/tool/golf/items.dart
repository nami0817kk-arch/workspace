// 店の物・持ち味・特性を、1つずつ付けた試合の設定を作る。dart run tool/golf/items.dart > build/items.json のあと、node tool/golf/items.js
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:golf_life/game/flair.dart';
import 'package:golf_life/game/gear.dart';
import 'package:golf_life/game/life.dart';

void main() {
  // どの能力も同じ30歳前後の人が、7年ぶん28の大会に出る
  List<Object?> cups(void Function(Life l) put, int skill) => [
        for (var n = 0; n < 28; n++)
          (Life(family: 'a', given: 'b', female: false, gifts: [traits.first], random: Random(1))
                ..year = 12
                ..old = 26 + n ~/ 4
                ..leg = n % 4
                ..skills.setAll(0, List.filled(Part.values.length, skill))
                ..flair = []
                ..step = Step.home
                ..cash = 1 << 30)
              .also(put)
              .match(),
      ];
  stdout.write(jsonEncode({
    for (final skill in const [22, 40]) ...{
      '$skill なし': cups((_) {}, skill),
      for (final g in gears)
        if (g.price > 0 && g.slot < kitSlots)
          for (final lv in const [1, 5]) '$skill ${g.id} $lv': cups((l) => l..buy(g.id)..used[g.id] = lv > 1 ? 999 : 0, skill),
    },
    // 持ち味は、能力が34のとき半分、52で全部。能力そのものの差が混じらないよう、比べる相手も同じ能力にする
    for (final skill in flairAt) ...{
      '$skill なし': cups((_) {}, skill),
      for (final t in traits)
        if (t.awakeTouch > 0 || t.awake.any((m) => m.isNotEmpty) || t.awakeWorn.keys.any((k) => !const {'dose', 'play', 'craft', 'shop', 'cups'}.contains(k)))
          for (final awake in [false, true]) '$skill 特性${t.id} ${awake ? 2 : 1}': cups((l) => l..gifts = [t]..xp[t.id] = awake ? Life.wakeAt : 0..gauge = t.id == 'stage' ? (awake ? 2 : 1) : 0, skill),
      for (final f in flairs) '$skill 味${f.id} ${flairAt.indexOf(skill) + 1}': cups((l) => l.flair = [f.id], skill),
    },
  }));
}

extension on Life {
  Life also(void Function(Life l) f) {
    f(this);
    return this;
  }
}
