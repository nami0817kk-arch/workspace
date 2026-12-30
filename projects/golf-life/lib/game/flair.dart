import 'dart:math';

import 'gear.dart';
import 'life.dart';

/// 持ち味。[parts] の3つの能力が、そろって [flairAt] に届くと身につく。名前と説明は text.dart の flairTexts。
/// [mods] は極まったときの効き目（名前は gear.dart）。身についたばかりは、その半分。[slots] は、クラブごとの効き目が付く枠。
class Flair {
  const Flair(this.id, this.parts, this.mods, [this.slots = const {0, 1, 2, 3, 4}]);
  final String id;
  final List<Part> parts;
  final Map<String, double> mods;
  final Set<int> slots;
}

/// 身につく値と、極まる値（画面の 70・88）。選べる数。
const flairAt = [34, 52], flairMax = 2;

const flairs = [
  Flair('far', [Part.driver, Part.wood, Part.stamina], {'d': 1.07}, {0, 1}),
  Flair('second', [Part.wood, Part.hybrid, Part.long], {'d': 1.04, 'tight': 1.4, 'wild': .5}, {1}),
  Flair('iron', [Part.iron, Part.short, Part.pin], {'wild': .55, 'tight': 1.15}, {2}),
  Flair('high', [Part.high, Part.stop, Part.near], {'loft': 2, 'bite': 1.4, 'wild': .7}, {2}),
  Flair('fair', [Part.tee, Part.miss, Part.slope], {'wild': .45, 'tight': 1.2}, {0}),
  Flair('bend', [Part.curve, Part.miss, Part.woods], {'side': 1.6, 'wild': .6}, {0, 1, 2}),
  Flair('wedge', [Part.wedge, Part.near, Part.short], {'tight': 1.3, 'wild': .55}, {3}),
  Flair('escape', [Part.sand, Part.rough, Part.woods], {'tough': .6, 'sand': .25}),
  Flair('chip', [Part.chip, Part.lob, Part.rough], {'near': .45}),
  Flair('spin', [Part.stop, Part.lob, Part.wedge], {'back': .2, 'bite': 1.4, 'wild': .65}, {2, 3}),
  Flair('last', [Part.tap, Part.nerve, Part.pace], {'tap': 1.5, 'clutch': 1.25}),
  Flair('lag', [Part.lag, Part.pace, Part.mid], {'lag': 1.5, 'pace': .6}),
  Flair('read', [Part.read, Part.grade, Part.mid], {'read': .35, 'grade': 1.2}),
  Flair('wind', [Part.wind, Part.hybrid, Part.iron], {'wind': .5, 'wild': .92}, {0, 1, 2, 3}),
  Flair('storm', [Part.wet, Part.cold, Part.wind], {'wet': 1.2, 'cold': 1.2}),
  Flair('chase', [Part.chase, Part.rally, Part.driver], {'chase': 1.3, 'rally': 1.3}),
  Flair('hold', [Part.hold, Part.tee, Part.nerve], {'hold': 1.35, 'clutch': 1.15}),
  Flair('trip', [Part.strange, Part.stamina, Part.slope], {'cups': 1, 'strange': .75}),
  Flair('show', [Part.nerve, Part.curve, Part.rally], {'gauge': 1, 'clutch': 1.25}),
  Flair('tough', [Part.tough, Part.stamina, Part.cold], {'tight': 1.12, 'wild': .85}),
];
Flair flairOf(String id) => flairs.firstWhere((f) => f.id == id);

/// 能力が [skills] のときの段（0 まだ・1 身についた・2 極まった）。
int flairLevel(Flair f, List<int> skills) {
  final low = f.parts.map((p) => skills[p.index]).reduce(min);
  return flairAt.where((n) => low >= n).length;
}

Map<String, double> flairMods(Flair f, int lv) => {
      for (final MapEntry(:key, :value) in f.mods.entries)
        // 数で効くもの（大会の数・必殺技のたまり）は、半分にできない
        key: lv > 1 || key == 'cups' || key == 'gauge' ? value : addMods.contains(key) ? value / 2 : 1 + (value - 1) / 2,
    };
