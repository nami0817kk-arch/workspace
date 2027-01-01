// 点の振り方。測る道具が使う。
import 'dart:io';

import 'package:golf_life/game/life.dart';

/// 点の何割を、伸ばしたい分野へ先に振るか（LOVE=0 なら、全部おまかせ。LOVE=100 なら、全部その分野）。残りは、おまかせ。
final _share = int.parse(Platform.environment['LOVE'] ?? '25');

/// [love] は伸ばしたい分野。[art] なら、先に技を1つ進める。
void spendAs(Life l, Area love, {bool art = false}) {
  final w = [for (final w in wazas) if ((l.waza[w] ?? 0) < Life.artCost.length) w], next = art && w.isNotEmpty ? w[l.age % w.length] : null;
  if (next != null && l.artPrice({next: 1}) < l.pts / 2) l.spend(List.filled(36, 0), {next: 1});
  l.spend(l.suggest(l.pts * _share ~/ 100, love));
  l.spend(l.suggest(l.pts));
}
