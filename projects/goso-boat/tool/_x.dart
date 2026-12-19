// ignore_for_file: avoid_print
import 'dart:math';
import 'package:goso_boat/engine/puzzle.dart';
import 'package:goso_boat/engine/rules.dart';
void main(List<String> a) {
  final nr = Role.values.byName(a[0]);
  final res = <String>[];
  for (final island in [false, true])
  for (var p = 0; p <= 4; p++) for (var k = 0; k <= 1; k++) for (var d = 0; d <= 2; d++)
  for (var c = 0; c <= 5; c++) for (var bo = 0; bo <= 1; bo++) for (var x = 1; x <= 3; x++)
  for (var cap = 2; cap <= 3; cap++) {
    final cast = {Role.police: p, Role.chief: k, Role.dog: d, Role.prisoner: c, Role.boss: bo, nr: x};
    final ppl = cast.entries.fold(0, (s, e) => s + e.value);
    if (ppl > 9) continue;
    final a1 = analyze(Board.start(cast), capacity: cap, island: island);
    if (a1.par == null || a1.par! < 5) continue;
    // 同じ面から新役を警官に置き換えたときと比べる（新役がどれだけ効いているか）
    res.add('${a1.par.toString().padLeft(2)} ${(log(a1.reachable)/ln2).toStringAsFixed(1)} sol${a1.optimalCount} cap$cap ${island?'I':' '} ${cast.entries.where((e)=>e.value>0).map((e)=>'${e.key.label}${e.value}').join(' ')}');
  }
  res.sort();
  print('${a[0]}: ${res.length} 解ける面');
  for (final r in res.reversed.take(12)) print(r);
}
