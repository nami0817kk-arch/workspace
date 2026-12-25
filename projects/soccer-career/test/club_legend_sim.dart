// ignore_for_file: avoid_print
/// クラブの伝説（2.0）が、何季目に起きるか・銅像がどれだけ稀か。手動実行。
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/club_legend.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/club_bond.dart';
import 'package:soccer_career/models/season.dart';

import 'support/career_sim.dart';

void main() {
  test('club legend', () async {
    const n = 24;
    for (final stays in [true, false]) {
      for (final position in [Position.st, Position.cm, Position.cb]) {
        final at = <ClubMoment, List<int>>{};
        final close = <double>[];
        var home = 0;
        var statue = 0;
        for (var seed = 1; seed <= n; seed++) {
          final seen = <String>{};
          final career = await runCareer(
            Playstyle(
              name: 'x',
              position: position,
              startAge: 18,
              sim: SimStyle.balanced,
              agent: Agent.pool.first,
              staysPut: stays,
            ),
            seed,
            onSeason: (state, _, _) {
              final f = ClubLegend.footprint(state);
              for (final m in ClubLegend.bondOf(state).moments) {
                if (!seen.add('${state.club.id}${m.name}')) continue;
                (at[m] ??= []).add(f.seasons);
              }
              if (state.player.age == 34) close.add(ClubLegend.closeness(state));
            },
          );
          final kept = career.legend?.home;
          if (kept != null) home++;
          if (kept?.has(ClubMoment.statue) ?? false) statue++;
        }
        close.sort();
        print(
          '${stays ? '居続ける' : '移籍する'} ${position.name}: '
          '永久欠番 $home/$n 銅像 $statue/$n '
          '34歳の近さ ${close.isEmpty ? '-' : '${close.first.round()}〜${close[close.length ~/ 2].round()}〜${close.last.round()}'}',
        );
        for (final m in ClubMoment.values) {
          final l = (at[m] ?? [])..sort();
          if (l.isEmpty) continue;
          print('   ${m.label}: ${l.length}回 中央${l[l.length ~/ 2]}季目（${l.first}〜${l.last}）');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
