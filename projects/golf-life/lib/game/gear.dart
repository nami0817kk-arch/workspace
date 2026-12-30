import 'dart:math';

import '../text.dart';
import 'life.dart';

/// 店で買う物。名前と説明は text.dart の gearTexts。[mods] は試合での効き目、[up] は熟練度5で付く、その品だけの効き目。
///
/// 効き目の名前：d 飛ぶ割合、tight 輪の合う間、wild 散らばり、wind 風に流される割合、side 曲げ、back 逆回転、bite 落ちてからの止まりやすさ、loft 上がる角度、
/// tough 深い芝や砂で損をしない割合（ここまではクラブごと）、sand 砂で失わない割合、near 寄せの散らばり、tap・lag 短い・長いパットの輪、pace 強さのずれ、
/// read 道筋の見える割合、grade 上り下りの輪、wet・cold ぬれた日・雪と朝夕の輪、lean 坂で曲がる割合、cups 疲れずに出られる大会の数。
/// 持ち味（flair.dart）だけが使うもの：clutch・rally・chase・hold 最後のホール・落としたあと・追うとき・首位のときの輪、strange 初めてのコースの散らばり、gauge はじめからたまっている必殺技。last は、相棒の最後のホールの輪。
class Gear {
  const Gear(this.id, this.slot, this.price, this.mods, [this.up = const {}, this.parts = const []]);
  final String id;

  /// 持ち物の枠（text.dart の slotLabels）。0 ドライバー、1 長いクラブ、2 アイアン、3 ウェッジ、4 パター、5 ボール、6 手袋と靴、7 練習道具（枠は無く、買えばずっと効く）。
  final int slot;

  /// 値段（万円）。
  final int price;
  final Map<String, double> mods, up;

  /// 練習道具で、少ない点で上がるようになる能力。
  final List<Part> parts;
  String get name => gearTexts[id]!.$1;
  String get note => gearTexts[id]!.$2;
}

/// 使う枠の数と、練習道具の番号。
const kitSlots = 7, toolSlot = 7;

const gears = [
  // はじめから持っている物
  Gear('d0', 0, 0, {}),
  Gear('w0', 1, 0, {}),
  Gear('i0', 2, 0, {}),
  Gear('g0', 3, 0, {}),
  Gear('p0', 4, 0, {}),
  Gear('b0', 5, 0, {}),
  Gear('s0', 6, 0, {}),
  // ドライバー
  Gear('d2', 0, 12, {'d': .97, 'tight': 1.25}, {'wild': .85}),
  Gear('d4', 0, 60, {'loft': 2, 'bite': 1.3, 'd': .98}, {'d': 1.03}),
  Gear('d3', 0, 180, {'d': 1.02, 'wind': .45, 'tight': .93}, {'wind': .3}),
  Gear('d1', 0, 400, {'d': 1.08, 'tight': .8}, {'tight': 1.1}),
  Gear('d5', 0, 900, {'d': 1.04, 'loft': -2, 'wind': .8, 'wild': 1.2}, {'wild': .85}),
  Gear('d6', 0, 3000, {'d': 1.05, 'wild': .8, 'tight': .92}, {'d': 1.02}),
  // 長いクラブ
  Gear('w1', 1, 10, {'tight': 1.2, 'd': .97}, {'wild': .85}),
  Gear('w2', 1, 80, {'loft': 3, 'bite': 1.2, 'd': .97}, {'bite': 1.3}),
  Gear('w3', 1, 220, {'tough': .55, 'tight': .95}, {'tight': 1.12}),
  Gear('w4', 1, 500, {'d': 1.07, 'tight': .85}, {'tight': 1.1}),
  Gear('w5', 1, 1800, {'wild': .75, 'wind': .7, 'd': .98}, {'d': 1.04}),
  // アイアン
  Gear('i4', 2, 15, {'tight': 1.2, 'back': -.2}, {'wild': .85}),
  Gear('i2', 2, 90, {'tough': .7, 'side': .7}, {'tight': 1.1}),
  Gear('i3', 2, 160, {'side': 1.9, 'wild': 1.12}, {'wild': .8}),
  Gear('i1', 2, 450, {'back': .3, 'd': .98, 'bite': 1.25}, {'wild': .8}),
  Gear('i5', 2, 1000, {'wild': .72, 'tight': .9}, {'tight': 1.1}),
  Gear('i6', 2, 2800, {'d': 1.05, 'wild': .7, 'back': -.05, 'tight': 1.08}, {'bite': 1.2}),
  // ウェッジ
  Gear('g1', 3, 10, {'sand': .25, 'near': 1.08}, {'near': .85}),
  Gear('g3', 3, 70, {'near': .8, 'loft': -3}, {'near': .85}),
  Gear('g4', 3, 200, {'tough': .55, 'back': -.15}, {'tight': 1.1}),
  Gear('g2', 3, 480, {'loft': 4, 'bite': 1.4, 'tight': .95, 'near': .85}, {'tight': 1.12}),
  Gear('g5', 3, 1500, {'back': .4, 'near': .65, 'sand': -.08}, {'near': .85}),
  // パター
  Gear('p3', 4, 12, {'tap': 1.35, 'lag': .85}, {'pace': .8}),
  Gear('p4', 4, 75, {'lag': 1.4, 'tap': .88}, {'pace': .8}),
  Gear('p5', 4, 170, {'grade': 1.35, 'tight': .96}, {'read': .15}),
  Gear('p2', 4, 380, {'read': .4, 'pace': 1.25}, {'read': .3}),
  Gear('p1', 4, 800, {'tight': 1.5, 'pace': 1.12}, {'pace': .75}),
  Gear('p6', 4, 2500, {'tight': 1.2, 'read': .22, 'pace': .75}, {'grade': 1.2}),
  // ボール
  Gear('b3', 5, 5, {'wet': 1.12, 'd': .985}, {'bite': 1.12}),
  Gear('b2', 5, 50, {'bite': 1.3, 'd': .98}, {'back': .1}),
  Gear('b4', 5, 150, {'wind': .75, 'bite': .92}, {'wild': .92}),
  Gear('b1', 5, 350, {'d': 1.03, 'bite': .8}, {'d': 1.01}),
  Gear('b5', 5, 2000, {'d': 1.015, 'bite': 1.15, 'wind': 1.1}, {'tight': 1.05}),
  // 手袋と靴
  Gear('s1', 6, 6, {'wet': 1.15}, {'tight': 1.04}),
  Gear('s2', 6, 60, {'lean': .65}, {'wild': .93}),
  Gear('s3', 6, 300, {'tight': 1.07, 'wet': .95}, {'wet': 1.12}),
  Gear('s4', 6, 1200, {'cups': 1}, {'tight': 1.05}),
  // 練習道具
  Gear('t1', toolSlot, 6, {}, {}, [Part.tap, Part.mid, Part.lag]),
  Gear('t2', toolSlot, 12, {}, {}, [Part.chip, Part.lob, Part.stop]),
  Gear('t3', toolSlot, 40, {}, {}, [Part.driver, Part.wood, Part.hybrid]),
  Gear('t4', toolSlot, 150, {}, {}, [Part.sand, Part.rough, Part.woods]),
  Gear('t5', toolSlot, 300, {}, {}, [Part.tee, Part.long, Part.pin, Part.near]),
];
Gear gearOf(String id) => gears.firstWhere((g) => g.id == id);

/// 熟練度の上限と、2〜5に上がるのに要る大会の数の目安。
const masteryMax = 5, _cups = [2, 5, 10, 18];

/// 1大会（3ホール）で、その枠の物をふつうに使う打数。
const _usual = [2.0, 1.5, 2.5, 2.0, 5.0, 13.0, 13.0];

/// [n] 打使った物の熟練度（1〜5）。
int masteryOf(Gear g, int n) => g.slot == toolSlot ? 1 : 1 + _cups.where((c) => n >= shotsFor(g, c)).length;
int shotsFor(Gear g, int cups) => (_usual[g.slot] * cups).ceil();

/// 次の熟練度まで、あと何打か。上限なら null。
int? shotsLeft(Gear g, int n) => switch (masteryOf(g, n)) { masteryMax => null, final v => shotsFor(g, _cups[v - 1]) - n };

/// 足して重ねる効き目（ほかは掛け算）と、小さいほど良い効き目。
const addMods = {'back', 'loft', 'tough', 'sand', 'read', 'cups', 'gauge'}, _lessMods = {'wind', 'wild', 'near', 'pace', 'lean'};

/// 熟練度 [lv] のときの効き目。長所は4段で3割増し、短所は8割減る。5で、その品だけの効き目が付く。
Map<String, double> modsAt(Gear g, int lv) {
  final m = <String, double>{};
  for (final MapEntry(:key, :value) in g.mods.entries) {
    final zero = addMods.contains(key) ? 0.0 : 1.0, by = value - zero;
    // 低く打ち出すのは、その品の狙いなので、短所とは見ない
    final good = key == 'loft' || (by > 0) != _lessMods.contains(key);
    m[key] = key == 'cups' ? value : zero + by * (good ? 1 + .3 * (lv - 1) / 4 : 1 - .2 * (lv - 1));
  }
  if (lv >= masteryMax) mixMods(m, g.up);
  return m;
}

/// [b] の効き目を [a] に重ねる。
void mixMods(Map<String, double> a, Map<String, double> b) {
  for (final MapEntry(:key, :value) in b.entries) {
    a[key] = addMods.contains(key) ? (a[key] ?? 0) + value : max(.05, (a[key] ?? 1) * value);
  }
}

/// 熟練度5のクラブに名前を付けると、相棒になる。最後のホールで、輪が合いやすい。
const buddyLast = 1.06;

/// コーチの段。1年の契約金（万円）と、担当の分野を上げる点の割合。
const coaches = [(200, .85), (800, .75), (2500, .65)];

/// 体のケア（1年に1度、疲れが1つ抜ける）の値段。
const carePrice = 30;
