// 試合の山場(clutch.dart)の回数と勝ちやすさを数える。
//   dart run tool/clutch_audit.dart 600
// 遊び方は「おまかせ(手がかりを読まない)」「手がかりを信じる」「でたらめ」の3つ。
// ignore_for_file: avoid_print
import 'dart:math';

import 'package:baseball_manager/game/career.dart';
import 'package:baseball_manager/game/clutch.dart';
import 'package:baseball_manager/game/game.dart';
import 'package:baseball_manager/game/life.dart';
import 'package:baseball_manager/game/path.dart';
import 'package:baseball_manager/game/player.dart';

void main(List<String> args) {
  final n = args.isEmpty ? 300 : int.parse(args.first);
  for (final role in [Role.batter, Role.pitcher]) {
    for (final how in ['おまかせ', '手がかり', 'でたらめ']) {
      final scenes = <String, List<int>>{};
      final kinds = <String, int>{};
      final perLife = <int>[], perPro = <int>[], finals = <int>[];
      var picks = 0, second = 0, stars = 0, success = 0, wins = 0, total = 0;
      for (var s = 0; s < n; s++) {
        final g = Game.newGame(name: 't', role: role, rng: Random(s));
        final r = Random(s + 7);
        var life = 0, amateur = 0;
        while (g.phase != Phase.retired) {
          g.autoSpend();
          final c = g.pendingClutch;
          if (c != null) {
            final p = g.pendingEvent!.choices.length;
            if (c.step == 0) {
              life++;
              if (g.stage != Stage.pro) amateur++;
              kinds.update(c.kind.name, (v) => v + 1, ifAbsent: () => 1);
            } else {
              second++;
            }
            picks++;
            if (p == 4) stars++;
            if (how == 'おまかせ') {
              g.resolveEvent(c.autoMove(g.player));
            } else if (how == 'でたらめ') {
              g.resolveEvent(r.nextInt(p));
            } else {
              g.resolveEvent(p == 4
                  ? 3
                  : (c.hint[c.step] == Pitch.breaking) == c.asPitcher
                      ? 0
                      : 1);
            }
            final res = g.lastClutch!;
            if (res.settled) {
              total++;
              if (res.win!) wins++;
              if (res.success) success++;
              final e = scenes.putIfAbsent(c.scene.name, () => [0, 0, 0]);
              e[0]++;
              if (res.win!) e[1]++;
              if (res.success) e[2]++;
            }
            continue;
          }
          switch (g.phase) {
            case Phase.term:
              if (g.stage == Stage.pro && g.player.age >= 36) {
                g.retire();
              } else {
                final tired = g.condition.fatigue >= 60;
                g.choose(tired ? Plan.rest : Plan.train,
                    mainAbilitiesOf(role)[g.turnCount % 4]);
              }
            case Phase.event:
              g.resolveEvent(0);
            case Phase.pathChoice:
              g.chooseRoute(Course.university);
            case Phase.retired:
              break;
          }
        }
        perLife.add(life);
        if (g.ending!.madePro) perPro.add(life);
        finals.add(amateur);
      }
      String pct(num a, num b) => '${(100 * a / b).toStringAsFixed(1)}%';
      double mean(List<int> x) => x.reduce((a, b) => a + b) / x.length;
      print('${role.name} $how: 一生 ${mean(perLife).toStringAsFixed(1)}回'
          '(プロになった人 ${mean(perPro).toStringAsFixed(1)}回・アマで ${mean(finals).toStringAsFixed(1)}回) '
          '成功 ${pct(success, total)} 勝ち ${pct(wins, total)} '
          '2回目へ ${pct(second, total)} ★の手 ${pct(stars, picks)}');
      print(
          '   ${scenes.entries.map((e) => '${e.key} ${pct(e.value[0], total)}(勝ち${pct(e.value[1], e.value[0])}・成功${pct(e.value[2], e.value[0])})').join('  ')}');
      print('   $kinds');
    }
  }
}
