import 'dart:math' as math;

import 'lang.dart';
import 'rng.dart';

/// 能力の4つのまとまり（攻め・守り・体・頭と心）
enum StatGroup {
  attack('攻め', 'Offense'),
  defense('守り', 'Defense'),
  body('体', 'Physical'),
  mind('頭と心', 'Mind');

  const StatGroup(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

enum Stance {
  orthodox('オーソドックス', 'Orthodox'),
  southpaw('サウスポー', 'Southpaw');

  const Stance(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 能力の天井（中身の目盛り。画面では5倍して1〜125で見せる）
const double statMax = 25.0;

/// 画面に出す数字（中身×5の整数。1〜125）
int shown(double v) => (v * 5).round().clamp(1, 125);

/// 能力20個（中身は1〜25、画面では1〜125）。保存は名前なので、新しい能力は後ろに足す
enum Stat {
  jab(StatGroup.attack),
  cross(StatGroup.attack),
  hook(StatGroup.attack),
  upper(StatGroup.attack),
  body(StatGroup.attack),
  power(StatGroup.attack),
  speed(StatGroup.attack),
  guardFace(StatGroup.defense),
  guardBody(StatGroup.defense),
  slip(StatGroup.defense),
  foot(StatGroup.defense),
  stamina(StatGroup.body),
  chin(StatGroup.body),
  read(StatGroup.mind),
  heart(StatGroup.mind),
  combo(StatGroup.attack), // コンビネーション
  recovery(StatGroup.body), // 回復力
  strength(StatGroup.body), // 体の強さ
  ring(StatGroup.mind), // リングの支配
  focus(StatGroup.mind); // 集中力

  const Stat(this.group);
  final StatGroup group;

  /// 構えでジャブ・ストレートの手が左右入れ替わる
  String label([Stance stance = Stance.orthodox]) {
    final south = stance == Stance.southpaw;
    switch (this) {
      case Stat.jab:
        return south ? tr('右ジャブ', 'Jab (R)') : tr('左ジャブ', 'Jab (L)');
      case Stat.cross:
        return tr('ストレート', 'Straight');
      case Stat.hook:
        return tr('フック', 'Hook');
      case Stat.upper:
        return tr('アッパー', 'Uppercut');
      case Stat.body:
        return tr('ボディ打ち', 'Body Shots');
      case Stat.power:
        return tr('パンチ力', 'Power');
      case Stat.speed:
        return tr('速さ', 'Hand Speed');
      case Stat.guardFace:
        return tr('顔のガード', 'Head Guard');
      case Stat.guardBody:
        return tr('ボディのガード', 'Body Guard');
      case Stat.slip:
        return tr('よける', 'Slipping');
      case Stat.foot:
        return tr('足', 'Footwork');
      case Stat.stamina:
        return tr('スタミナ', 'Stamina');
      case Stat.chin:
        return tr('打たれ強さ', 'Chin');
      case Stat.read:
        return tr('読み', 'Ring IQ');
      case Stat.heart:
        return tr('ハート', 'Heart');
      case Stat.combo:
        return tr('コンビネーション', 'Combinations');
      case Stat.recovery:
        return tr('回復力', 'Recovery');
      case Stat.strength:
        return tr('体の強さ', 'Strength');
      case Stat.ring:
        return tr('リングの支配', 'Ring Control');
      case Stat.focus:
        return tr('集中力', 'Focus');
    }
  }
}

/// 階級（日本ボクシングコミッションの17階級。上限の体重 kg）
class WeightClass {
  const WeightClass(this.ja, this.en, this.limit);
  final String ja, en;
  final double limit;
  String get label => tr(ja, en);
}

const weightClasses = <WeightClass>[
  WeightClass('ミニマム級', 'Minimumweight', 47.6),
  WeightClass('ライトフライ級', 'Light Flyweight', 48.9),
  WeightClass('フライ級', 'Flyweight', 50.8),
  WeightClass('スーパーフライ級', 'Super Flyweight', 52.1),
  WeightClass('バンタム級', 'Bantamweight', 53.5),
  WeightClass('スーパーバンタム級', 'Super Bantamweight', 55.3),
  WeightClass('フェザー級', 'Featherweight', 57.1),
  WeightClass('スーパーフェザー級', 'Super Featherweight', 58.9),
  WeightClass('ライト級', 'Lightweight', 61.2),
  WeightClass('スーパーライト級', 'Super Lightweight', 63.5),
  WeightClass('ウェルター級', 'Welterweight', 66.6),
  WeightClass('スーパーウェルター級', 'Super Welterweight', 69.8),
  WeightClass('ミドル級', 'Middleweight', 72.5),
  WeightClass('スーパーミドル級', 'Super Middleweight', 76.2),
  WeightClass('ライトヘビー級', 'Light Heavyweight', 79.3),
  WeightClass('クルーザー級', 'Cruiserweight', 90.7),
  WeightClass('ヘビー級', 'Heavyweight', 999),
];

/// 普段の体重から、無理なく落とせる階級＝適正の階級（普段より7%ほど軽い上限の中で一番軽い所）。
/// 計量は試合の前日なので、普段から5〜10%落として計量を通り、当日までに戻すのが普通
int naturalClassFor(double walkKg) {
  for (var i = 0; i < weightClasses.length; i++) {
    if (walkKg * 0.93 <= weightClasses[i].limit) return i;
  }
  return weightClasses.length - 1;
}

/// 選べる階級の幅：下は適正の2つ下まで（1割を超える、きつい減量になる）、上は3つ上まで（減量はいらないが体が小さい）
/// （2026-12-02 ユーザーと決めた）
(int, int) classRangeFor(double walkKg) {
  final n = naturalClassFor(walkKg);
  return (math.max(0, n - 2), math.min(weightClasses.length - 1, n + 3));
}

/// 身長（cm）：普段の体重から。日本・世界のプロのだいたいの平均に合わせる
/// （ミニマム級158前後・バンタム級165前後・フェザー級168前後・ライト級172前後・ミドル級183前後・重い階級は190前後で頭打ち）
double heightFor(double walkKg, Rng r) {
  final x = walkKg * 0.93 - 47.6; // 計量の体重に直して、ミニマム級の上限からの差
  final base = 158.5 + math.min(x, 25) * 0.95 + math.max(0, x - 25) * 0.35;
  return (base + r.gauss() * 4.5).clamp(150.0, 203.0).roundToDouble();
}

/// リーチ（cm）：ボクサーはふつう身長より少し長い（平均で＋3cm）。極端に短い選手は出さない
double reachFor(double heightCm, Rng r, {bool outBoxer = false}) =>
    (heightCm + 3 + r.gauss() * 3.5 + (outBoxer ? 2 : 0)).clamp(heightCm - 4, heightCm + 12).roundToDouble();
