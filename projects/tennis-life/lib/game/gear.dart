import '../l10n.dart';
import 'data.dart';

/// 装備の置き場所。
enum Slot {
  racket(Say('ラケット', 'Racket'), [8000, 250000, 4000000]),
  strings(Say('ガット', 'Strings'), [5000, 150000, 2500000]),
  shoes(Say('シューズ', 'Shoes'), [3000, 80000, 1200000]);

  const Slot(this.label, this.costs);
  final Say label;

  /// 1段目・2段目・3段目の値段。
  final List<int> costs;
}

/// 賞金で買う装備。試合の間だけ能力が上がる。勝敗の鍵は能力・スキル・必殺技で、装備は少しの助け。名前は保存に使うので変えない。
enum Gear {
  rapid(Slot.racket, Say('速攻のラケット', 'Power racket'), [Facet.servePace, Facet.forePower, Facet.backPower]),
  steady(Slot.racket, Say('安定のラケット', 'Control racket'), [Facet.serveSecond, Facet.foreSteady, Facet.backSteady]),
  touch(Slot.racket, Say('操作のラケット', 'Touch racket'), [Facet.servePlace, Facet.foreAngle, Facet.netVolley]),
  spring(Slot.strings, Say('弾きのガット', 'Lively strings'), [Facet.returnAttack, Facet.forePower, Facet.netSmash]),
  spin(Slot.strings, Say('回転のガット', 'Spin strings'), [Facet.serveSecond, Facet.foreAngle, Facet.backSlice]),
  soft(Slot.strings, Say('やわらかいガット', 'Soft strings'), [Facet.returnBlock, Facet.returnReact, Facet.bodyRecover]),
  clayShoes(Slot.shoes, Say('土のシューズ', 'Clay shoes'), [Facet.footReach, Facet.footBalance, Facet.bodyPower], Surface.clay),
  grassShoes(Slot.shoes, Say('芝のシューズ', 'Grass shoes'), [Facet.footSpeed, Facet.footReach, Facet.netApproach], Surface.grass),
  hardShoes(Slot.shoes, Say('ハードのシューズ', 'Hard-court shoes'), [Facet.footSpeed, Facet.footBalance, Facet.bodyPower], Surface.hard);

  const Gear(this.slot, this.label, this.facets, [this.on]);
  final Slot slot;
  final Say label;
  final List<Facet> facets;

  /// 履くコート。シューズだけ。
  final Surface? on;

  static const most = 3;

  /// その段で上がる能力。段の数だけ、[facets] の前から1ずつ上がる。
  List<Facet> at(int level) => facets.take(level).toList();
  static const _grades = [Say('入門', 'Entry'), Say('競技用', 'Tour'), Say('特注', 'Custom')];
  static Say gradeOf(int level) => _grades[level - 1];
}
