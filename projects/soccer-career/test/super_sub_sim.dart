// ignore_for_file: avoid_print
/// **役割の打診を受けたら・断ったら、晩年がどう変わるか**（2026-12-04）。
///
/// 自動進行は打診に答えないので、`balance_sim` には効きが出ない。
/// 打診が来たらいつも受ける・いつも断る・答えない、の3つで回し、
/// 29歳以降の出場・ゴール・評価・移籍・引退の歳を並べる。手動実行。
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/season.dart';

import 'support/career_sim.dart';

void main() {
  test('super-sub', () async {
    const n = int.fromEnvironment('N', defaultValue: 24);
    print('答え方       打診の来た季  29歳以降 出場/季  途中/季  ゴール/季  評価   移籍/人  引退');
    for (final position in [Position.st, Position.cm]) {
      for (final (name, answer) in [
        ('答えない', null),
        ('受ける', true),
        ('断る', false),
      ]) {
        var offers = 0;
        var lateSeasons = 0;
        var apps = 0;
        var subs = 0;
        var goals = 0;
        var ratingSum = 0.0;
        var rated = 0;
        var moves = 0;
        var retire = 0;
        for (var seed = 0; seed < n; seed++) {
          var lastClub = '';
          final career = await runCareer(
            Playstyle(
              name: name,
              position: position,
              startAge: 18,
              sim: SimStyle.balanced,
              agent: Agent.pool.first,
            ),
            seed,
            onWeekState: (c) {
              final s = c.state!;
              if (s.superSubOffered && answer != null) {
                c.answerSuperSub(accept: answer);
              }
            },
            onSeason: (state, stats, c) {
              if (state.superSubOfferYear == state.year) offers++;
              if (state.player.age >= 29) {
                lateSeasons++;
                apps += stats.appearances;
                subs += state.leagueResults
                    .where((r) => r.appearance == Appearance.sub)
                    .length;
                goals += stats.goals;
                if (stats.appearances > 0) {
                  ratingSum += stats.averageRating;
                  rated++;
                }
                if (lastClub.isNotEmpty && lastClub != state.club.id) moves++;
              }
              lastClub = state.club.id;
            },
          );
          retire += career.retireAge;
        }
        String f(num v) => v.toStringAsFixed(1);
        print(
          '${position.name.toUpperCase()} ${name.padRight(6)} '
          '${offers.toString().padLeft(6)}  '
          '${f(apps / lateSeasons).padLeft(10)}  ${f(subs / lateSeasons).padLeft(6)}  '
          '${(goals / lateSeasons).toStringAsFixed(2).padLeft(8)}  '
          '${(ratingSum / rated).toStringAsFixed(2)}  '
          '${f(moves / n).padLeft(6)}  ${f(retire / n)}',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
