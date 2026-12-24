import '../text.dart';
import 'data.dart';

typedef Pt = (double, double);

enum Ground { green, water, sand, trees, rough }

/// 図に置く地形。だ円の中心と半径。
class Patch {
  const Patch(this.ground, this.x, this.y, this.rx, this.ry);
  final Ground ground;
  final double x, y, rx, ry;
}

/// 球の高さ。球筋と特性が効く所を決める。
enum Shot { normal, low, high, roll }

/// 攻め方の1つ。
class Option {
  const Option(this.ability, this.base, this.good, this.bad, this.to, this.miss, {this.wind = 0, this.shot = Shot.normal});
  final Ability ability;

  /// 成功しやすさへの足し引き。
  final int base;

  /// 成功・失敗したときの、パーとの差。
  final int good, bad;

  /// 成功・失敗したときに球が止まる所。
  final Pt to, miss;

  /// 風が1段強くなるごとに下がる量。
  final int wind;
  final Shot shot;
}

enum Phase { tee, approach, around, putt }

/// 続きの打での役目。1打目の結果しだいで、次に出る場面が変わる。
enum Role { single, first, chance, normal, trouble }

/// 勝負どころの場面。図は横100・縦120で、下が手前。
class Scene {
  const Scene(this.id, this.phase, this.ball, this.pin, this.fairway, this.patches, this.options, {this.role = Role.single});
  final String id;
  final Phase phase;
  final Pt ball, pin;

  /// フェアウェイの真ん中の線。パットの場面は空。
  final List<Pt> fairway;
  final List<Patch> patches;
  final List<Option> options;
  final Role role;

  /// その地点の地形。どれにも掛からなければ null。
  Ground? groundAt(Pt p) => patches
      .where((x) => x.ground != Ground.green && (p.$1 - x.x) * (p.$1 - x.x) / (x.rx * x.rx) + (p.$2 - x.y) * (p.$2 - x.y) / (x.ry * x.ry) <= 1.3)
      .firstOrNull
      ?.ground;

  String get text => sceneTexts[id]!.$1;
  String optionText(int i) => sceneTexts[id]!.$2[i];
}

const scenes = [
  Scene('lakeCarry', Phase.approach, (34, 108), (46, 20), [(34, 122), (36, 100), (72, 78), (78, 58), (50, 24)], [
    Patch(Ground.green, 48, 22, 17, 11),
    Patch(Ground.water, 40, 50, 24, 13),
    Patch(Ground.sand, 24, 22, 6, 7),
    Patch(Ground.trees, 10, 60, 9, 26),
  ], [
    Option(Ability.longIron, 14, -1, 2, (46, 22), (42, 48), wind: 5, shot: Shot.high),
    Option(Ability.longIron, 5, -1, 1, (62, 24), (58, 44), wind: 3),
    Option(Ability.midIron, 24, 0, 1, (75, 66), (90, 60), wind: 1),
  ], role: Role.normal),
  Scene('dogleg', Phase.tee, (74, 110), (20, 18), [(74, 122), (74, 74), (62, 46), (22, 20)], [
    Patch(Ground.green, 20, 18, 13, 9),
    Patch(Ground.trees, 42, 78, 18, 17),
    Patch(Ground.trees, 94, 60, 8, 34),
    Patch(Ground.sand, 78, 40, 8, 5),
  ], [
    Option(Ability.driveDistance, 14, -1, 2, (36, 32), (44, 76), wind: 4),
    Option(Ability.driveAccuracy, 7, -1, 1, (61, 50), (78, 40), wind: 2),
    Option(Ability.wood, 25, 0, 1, (73, 66), (90, 62), wind: 1),
  ], role: Role.first),
  Scene('narrowTee', Phase.tee, (50, 110), (52, 14), [(50, 122), (48, 80), (54, 46), (52, 14)], [
    Patch(Ground.green, 52, 14, 14, 9),
    Patch(Ground.trees, 16, 66, 15, 42),
    Patch(Ground.trees, 87, 62, 13, 44),
  ], [
    Option(Ability.driveDistance, 14, -1, 2, (53, 36), (84, 48), wind: 4),
    Option(Ability.driveAccuracy, 5, -1, 1, (52, 52), (27, 56), wind: 2),
    Option(Ability.wood, 23, 0, 1, (49, 70), (72, 70), wind: 1),
  ], role: Role.first),
  Scene('pondPar3', Phase.approach, (50, 110), (38, 30), [(50, 122), (50, 104)], [
    Patch(Ground.water, 50, 46, 44, 40),
    Patch(Ground.green, 52, 32, 24, 14),
    Patch(Ground.sand, 80, 22, 6, 5),
  ], [
    Option(Ability.midIron, 8, -1, 2, (39, 32), (24, 44), wind: 5, shot: Shot.high),
    Option(Ability.midIron, 25, 0, 1, (54, 34), (58, 58), wind: 4),
    Option(Ability.longIron, 26, 0, 1, (66, 26), (80, 22), wind: 2),
  ]),
  Scene('reachPar5', Phase.approach, (44, 112), (56, 16), [(44, 124), (40, 84), (52, 50), (56, 16)], [
    Patch(Ground.green, 56, 16, 14, 9),
    Patch(Ground.sand, 38, 26, 7, 6),
    Patch(Ground.sand, 75, 28, 7, 6),
    Patch(Ground.water, 82, 62, 13, 20),
  ], [
    Option(Ability.wood, -4, -2, 1, (55, 18), (75, 30), wind: 5),
    Option(Ability.longIron, 7, -1, 1, (50, 30), (38, 26), wind: 3),
    Option(Ability.shortIron, 27, 0, 1, (51, 54), (68, 62), wind: 1),
  ]),
  Scene('deepRough', Phase.approach, (18, 104), (62, 22), [(48, 122), (56, 80), (62, 22)], [
    Patch(Ground.green, 62, 22, 16, 10),
    Patch(Ground.rough, 18, 100, 17, 17),
    Patch(Ground.sand, 44, 34, 8, 6),
    Patch(Ground.trees, 90, 48, 9, 26),
  ], [
    Option(Ability.rough, 5, -1, 2, (61, 24), (44, 35), wind: 2),
    Option(Ability.rough, 19, 0, 1, (59, 42), (34, 66), wind: 1, shot: Shot.roll),
    Option(Ability.wedge, 28, 0, 1, (55, 78), (30, 84)),
  ], role: Role.trouble),
  Scene('buriedBunker', Phase.around, (28, 84), (46, 46), [(88, 122), (80, 92)], [
    Patch(Ground.green, 58, 44, 32, 26),
    Patch(Ground.sand, 26, 82, 17, 13),
    Patch(Ground.rough, 14, 40, 10, 20),
  ], [
    Option(Ability.bunker, 5, -1, 1, (48, 48), (30, 78)),
    Option(Ability.bunker, 22, 0, 1, (70, 44), (84, 26)),
    Option(Ability.wedge, 26, 0, 1, (62, 86), (50, 92)),
  ]),
  Scene('lobOverBunker', Phase.around, (46, 104), (44, 50), [(56, 122), (72, 96), (76, 74)], [
    Patch(Ground.green, 54, 38, 34, 23),
    Patch(Ground.sand, 42, 72, 20, 10),
  ], [
    Option(Ability.wedge, 5, -1, 1, (45, 48), (42, 72), shot: Shot.high),
    Option(Ability.shortIron, 2, -1, 1, (58, 46), (74, 30), shot: Shot.roll),
    Option(Ability.longPutt, 24, 0, 1, (72, 58), (76, 84)),
  ]),
  Scene('shortPutt', Phase.putt, (50, 92), (50, 40), [], [
    Patch(Ground.green, 50, 60, 46, 56),
  ], [
    Option(Ability.shortPutt, 22, -1, 1, (50, 40), (56, 14)),
    Option(Ability.shortPutt, 2, -1, 0, (50, 40), (60, 36)),
  ]),
  Scene('longPutt', Phase.putt, (28, 106), (66, 22), [], [
    Patch(Ground.green, 50, 62, 46, 58),
  ], [
    Option(Ability.longPutt, -9, -1, 1, (66, 22), (84, 10)),
    Option(Ability.longPutt, 27, 0, 1, (62, 28), (48, 56)),
  ]),
  Scene('slopePutt', Phase.putt, (72, 96), (36, 32), [], [
    Patch(Ground.green, 50, 62, 46, 58),
  ], [
    Option(Ability.shortPutt, 3, -1, 1, (36, 32), (18, 8)),
    Option(Ability.longPutt, 30, 0, 1, (42, 38), (58, 52)),
  ]),
  Scene('treeTrouble', Phase.approach, (16, 98), (66, 18), [(60, 122), (64, 80), (66, 18)], [
    Patch(Ground.green, 66, 18, 15, 10),
    Patch(Ground.trees, 14, 74, 13, 12),
    Patch(Ground.trees, 38, 88, 7, 9),
    Patch(Ground.trees, 34, 56, 8, 11),
    Patch(Ground.sand, 48, 26, 6, 6),
  ], [
    Option(Ability.longIron, 7, -1, 2, (64, 21), (36, 62), wind: 1, shot: Shot.low),
    Option(Ability.wedge, 10, -1, 2, (62, 26), (15, 72), wind: 3, shot: Shot.high),
    Option(Ability.shortIron, 27, 0, 1, (63, 100), (40, 92)),
  ], role: Role.trouble),
  Scene('headwind', Phase.approach, (52, 110), (48, 20), [(52, 122), (54, 70), (48, 20)], [
    Patch(Ground.green, 48, 20, 17, 11),
    Patch(Ground.sand, 28, 38, 9, 6),
    Patch(Ground.sand, 70, 36, 8, 6),
    Patch(Ground.rough, 14, 80, 11, 28),
  ], [
    Option(Ability.midIron, 6, -1, 1, (48, 22), (70, 36), wind: 3, shot: Shot.low),
    Option(Ability.shortIron, 18, -1, 2, (44, 17), (29, 39), wind: 8, shot: Shot.high),
    Option(Ability.longIron, 26, 0, 1, (50, 42), (30, 52), wind: 1, shot: Shot.roll),
  ], role: Role.normal),
  Scene('divot', Phase.approach, (48, 108), (58, 22), [(48, 122), (46, 74), (54, 22)], [
    Patch(Ground.green, 54, 24, 19, 12),
    Patch(Ground.sand, 76, 36, 8, 8),
    Patch(Ground.water, 20, 34, 13, 14),
  ], [
    Option(Ability.shortIron, 6, -1, 1, (58, 24), (76, 37), wind: 3),
    Option(Ability.midIron, 22, 0, 1, (50, 27), (34, 44), wind: 1, shot: Shot.low),
    Option(Ability.wedge, 25, 0, 1, (48, 46), (62, 60), wind: 1),
  ], role: Role.normal),
  Scene('shortPar4', Phase.tee, (30, 112), (64, 20), [(30, 124), (34, 84), (56, 54), (64, 20)], [
    Patch(Ground.green, 64, 20, 15, 10),
    Patch(Ground.sand, 48, 34, 8, 7),
    Patch(Ground.sand, 74, 42, 7, 6),
    Patch(Ground.trees, 88, 80, 12, 24),
    Patch(Ground.trees, 10, 56, 9, 24),
  ], [
    Option(Ability.driveDistance, -4, -2, 1, (62, 22), (48, 35), wind: 5),
    Option(Ability.driveAccuracy, 5, -1, 1, (56, 52), (74, 42), wind: 2),
    Option(Ability.longIron, 27, 0, 1, (38, 78), (16, 72), wind: 1),
  ]),
  Scene('pondTee', Phase.tee, (50, 112), (46, 16), [(50, 124), (64, 84), (62, 50), (46, 16)], [
    Patch(Ground.green, 46, 16, 14, 9),
    Patch(Ground.water, 27, 62, 19, 22),
    Patch(Ground.sand, 80, 50, 7, 8),
    Patch(Ground.trees, 92, 92, 8, 20),
  ], [
    Option(Ability.driveDistance, 14, -1, 2, (56, 38), (35, 54), wind: 4),
    Option(Ability.driveAccuracy, 7, -1, 1, (63, 57), (79, 50), wind: 2),
    Option(Ability.wood, 24, 0, 1, (62, 80), (84, 84), wind: 1),
  ], role: Role.first),
  Scene('windTee', Phase.tee, (36, 112), (70, 18), [(36, 124), (38, 84), (54, 52), (70, 18)], [
    Patch(Ground.green, 70, 18, 14, 9),
    Patch(Ground.rough, 14, 62, 11, 30),
    Patch(Ground.rough, 86, 70, 12, 26),
    Patch(Ground.sand, 42, 38, 7, 6),
  ], [
    Option(Ability.driveDistance, 18, -1, 2, (59, 42), (85, 60), wind: 7),
    Option(Ability.longIron, 7, -1, 1, (47, 62), (17, 60), wind: 1, shot: Shot.low),
    Option(Ability.wood, 25, 0, 1, (39, 82), (18, 80), wind: 2),
  ], role: Role.first),
  Scene('wedgeChance', Phase.approach, (50, 106), (54, 30), [(50, 124), (50, 84), (52, 30)], [
    Patch(Ground.green, 52, 32, 24, 15),
    Patch(Ground.sand, 26, 46, 9, 7),
    Patch(Ground.sand, 80, 46, 7, 6),
  ], [
    Option(Ability.wedge, 12, -1, 1, (54, 31), (28, 46), wind: 2, shot: Shot.high),
    Option(Ability.shortIron, 10, -1, 1, (48, 34), (70, 22), wind: 1, shot: Shot.roll),
    Option(Ability.wedge, 36, 0, 1, (52, 40), (54, 62)),
  ], role: Role.chance),
  Scene('flagChance', Phase.approach, (62, 108), (42, 26), [(62, 124), (62, 84), (46, 28)], [
    Patch(Ground.green, 46, 28, 22, 14),
    Patch(Ground.water, 84, 48, 12, 16),
    Patch(Ground.sand, 22, 42, 8, 6),
  ], [
    Option(Ability.shortIron, 14, -1, 1, (42, 28), (22, 42), wind: 3, shot: Shot.high),
    Option(Ability.midIron, 11, -1, 1, (48, 30), (72, 42), wind: 1, shot: Shot.low),
    Option(Ability.shortIron, 36, 0, 1, (50, 38), (56, 60), wind: 1),
  ], role: Role.chance),
  Scene('cliffTee', Phase.tee, (50, 112), (58, 16), [(50, 124), (54, 80), (54, 48), (58, 16)], [
    Patch(Ground.green, 58, 16, 14, 9),
    Patch(Ground.water, 16, 60, 17, 44),
    Patch(Ground.rough, 88, 58, 11, 34),
  ], [
    Option(Ability.driveDistance, 14, -1, 2, (55, 36), (28, 50), wind: 4),
    Option(Ability.driveAccuracy, 6, -1, 1, (54, 54), (84, 56), wind: 2),
    Option(Ability.wood, 24, 0, 1, (53, 76), (30, 78), wind: 1),
  ], role: Role.first),
  Scene('hillTee', Phase.tee, (40, 112), (44, 16), [(40, 124), (40, 82), (42, 48), (44, 16)], [
    Patch(Ground.green, 44, 16, 14, 9),
    Patch(Ground.sand, 68, 40, 9, 8),
    Patch(Ground.rough, 14, 60, 11, 30),
    Patch(Ground.trees, 92, 84, 8, 26),
  ], [
    Option(Ability.driveDistance, 14, -1, 2, (43, 36), (67, 41), wind: 3),
    Option(Ability.longIron, 7, -1, 1, (41, 60), (16, 58), wind: 1, shot: Shot.low),
    Option(Ability.wood, 24, 0, 1, (41, 78), (64, 82), wind: 1),
  ], role: Role.first),
  Scene('sideHill', Phase.approach, (54, 108), (40, 22), [(60, 122), (54, 78), (42, 22)], [
    Patch(Ground.green, 42, 24, 18, 12),
    Patch(Ground.sand, 18, 34, 8, 7),
    Patch(Ground.water, 78, 40, 13, 18),
  ], [
    Option(Ability.midIron, 6, -1, 1, (40, 24), (19, 34), wind: 2),
    Option(Ability.shortIron, 9, -1, 1, (46, 21), (72, 32), wind: 4, shot: Shot.high),
    Option(Ability.longIron, 26, 0, 1, (46, 44), (66, 62), wind: 1, shot: Shot.roll),
  ], role: Role.normal),
  Scene('backPin', Phase.approach, (46, 110), (52, 16), [(46, 124), (50, 76), (52, 34)], [
    Patch(Ground.green, 52, 26, 17, 18),
    Patch(Ground.trees, 52, 3, 26, 5),
    Patch(Ground.sand, 28, 34, 7, 8),
  ], [
    Option(Ability.midIron, 12, -1, 2, (52, 15), (54, 4), wind: 3),
    Option(Ability.shortIron, 8, -1, 1, (50, 24), (29, 34), wind: 3, shot: Shot.high),
    Option(Ability.wedge, 25, 0, 1, (51, 42), (66, 54), wind: 1),
  ], role: Role.normal),
  Scene('riverSide', Phase.approach, (78, 100), (40, 24), [(52, 122), (52, 80), (42, 26)], [
    Patch(Ground.green, 42, 24, 17, 11),
    Patch(Ground.water, 95, 92, 11, 34),
    Patch(Ground.water, 62, 52, 14, 8),
    Patch(Ground.rough, 80, 100, 9, 12),
  ], [
    Option(Ability.rough, 6, -1, 2, (42, 26), (62, 52), wind: 2),
    Option(Ability.shortIron, 20, 0, 1, (42, 46), (22, 60), wind: 1, shot: Shot.low),
    Option(Ability.wedge, 28, 0, 1, (53, 84), (70, 88)),
  ], role: Role.trouble),
  Scene('oneFoot', Phase.approach, (24, 96), (60, 22), [(54, 122), (56, 78), (60, 24)], [
    Patch(Ground.green, 58, 24, 18, 12),
    Patch(Ground.sand, 20, 98, 12, 10),
    Patch(Ground.sand, 38, 36, 8, 7),
    Patch(Ground.trees, 90, 60, 9, 28),
  ], [
    Option(Ability.bunker, 5, -1, 2, (59, 24), (39, 37), wind: 1),
    Option(Ability.midIron, 19, 0, 1, (56, 46), (82, 58), wind: 1, shot: Shot.roll),
    Option(Ability.wedge, 28, 0, 1, (54, 82), (34, 82)),
  ], role: Role.trouble),
  Scene('tailwindChance', Phase.approach, (44, 106), (50, 28), [(44, 124), (46, 80), (50, 30)], [
    Patch(Ground.green, 50, 30, 23, 15),
    Patch(Ground.sand, 80, 38, 8, 7),
    Patch(Ground.rough, 18, 36, 9, 14),
  ], [
    Option(Ability.wedge, 13, -1, 1, (50, 29), (78, 38), wind: 3, shot: Shot.high),
    Option(Ability.midIron, 11, -1, 1, (46, 34), (20, 36), wind: 1, shot: Shot.roll),
    Option(Ability.wedge, 36, 0, 1, (48, 40), (50, 62), wind: 1),
  ], role: Role.chance),
  Scene('fringe', Phase.putt, (24, 98), (62, 38), [], [
    Patch(Ground.green, 56, 56, 42, 50),
  ], [
    Option(Ability.wedge, 5, -1, 1, (62, 38), (82, 18), shot: Shot.roll),
    Option(Ability.longPutt, 0, -1, 1, (62, 38), (80, 26)),
    Option(Ability.longPutt, 29, 0, 1, (57, 45), (44, 70)),
  ]),
  Scene('doubleBreak', Phase.putt, (32, 100), (60, 30), [], [
    Patch(Ground.green, 50, 62, 46, 58),
  ], [
    Option(Ability.shortPutt, 6, -1, 1, (60, 30), (80, 14)),
    Option(Ability.longPutt, 28, 0, 1, (56, 38), (40, 60)),
  ]),
  Scene('cliffPar3', Phase.approach, (50, 112), (60, 32), [(50, 124), (50, 108)], [
    Patch(Ground.green, 54, 34, 23, 14),
    Patch(Ground.water, 88, 54, 14, 44),
    Patch(Ground.sand, 26, 40, 7, 7),
  ], [
    Option(Ability.longIron, 10, -1, 2, (60, 33), (82, 42), wind: 5, shot: Shot.high),
    Option(Ability.midIron, 25, 0, 1, (48, 36), (27, 41), wind: 3),
    Option(Ability.wood, 26, 0, 1, (52, 28), (54, 10), wind: 2, shot: Shot.low),
  ]),
  Scene('splitPar5', Phase.approach, (56, 112), (44, 16), [(56, 124), (66, 84), (58, 50), (44, 16)], [
    Patch(Ground.green, 44, 16, 14, 9),
    Patch(Ground.water, 30, 60, 13, 26),
    Patch(Ground.sand, 64, 26, 8, 7),
  ], [
    Option(Ability.wood, -4, -2, 1, (45, 18), (34, 40), wind: 4),
    Option(Ability.longIron, 7, -1, 1, (52, 32), (66, 27), wind: 2),
    Option(Ability.shortIron, 27, 0, 1, (62, 56), (84, 62), wind: 1),
  ]),
];
