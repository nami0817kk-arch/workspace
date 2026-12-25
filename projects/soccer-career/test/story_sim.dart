// ignore_for_file: avoid_print
/// 始まりの物語で得をしていないか、同期の20年が毎回違うかを測る。手動実行。
///
/// `flutter test test/story_sim.dart --dart-define=N=16`
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/entourage.dart';
import 'package:soccer_career/models/highlight.dart';
import 'package:soccer_career/models/origin.dart';
import 'package:soccer_career/models/season.dart';

import 'support/career_sim.dart';

void main() {
  test('origins', () async {
    const n = int.fromEnvironment('N', defaultValue: 16);
    print('始まり       1年目出場/評価/総合力   ピーク  評価  代表  優勝  ゴール  目標達成(歳)');
    final ties = <RivalTie, int>{};
    final kinds = <HighlightKind, int>{};
    final beats = <RivalBeat, int>{};
    var games = 0, firstDuel = 0.0, met = 0, retiredFirst = 0, total = 0;
    var peakGap = 0.0;
    var offered = 0;
    final peaks = <int>[];
    for (final origin in <Origin?>[null, ...Origin.values]) {
      var apps = 0.0, r1 = 0.0, o1 = 0.0, peak = 0.0, rating = 0.0;
      var caps = 0.0, goals = 0.0, goalAge = 0.0;
      var titles = 0, reached = 0, count = 0;
      for (final position in [Position.st, Position.cm, Position.cb]) {
        for (var seed = 0; seed < n; seed++) {
          late CareerState last;
          var hit = false, dueled = false, first = true, called = false;
          final c = await runCareer(
            Playstyle(
              name: position.name,
              position: position,
              startAge: 18,
              sim: SimStyle.balanced,
              agent: Agent.pool.first,
            ),
            seed,
            origin: origin,
            onSeason: (state, stats, controller) {
              last = state;
              if (first) {
                apps += stats.appearances;
                r1 += stats.averageRating;
                o1 += state.player.overall;
                first = false;
              }
              if (state.leaguePosition == 1 && state.club.tier == 1) titles++;
              if (state.originGoalMet && !hit) {
                hit = true;
                reached++;
                goalAge += state.player.age;
              }
              final mate = state.rival!;
              if (state.player.age >= 30 &&
                  state.player.age <= 32 &&
                  !called &&
                  !mate.retired &&
                  mate.clubId != state.club.id &&
                  controller.offers.any((o) => o.club.id == mate.clubId)) {
                called = true;
                offered++;
              }
              if (state.rival!.games > 0 && !dueled) {
                dueled = true;
                met++;
                firstDuel += state.player.age;
              }
            },
          );
          peak += c.peakOverall;
          rating += c.averageRating;
          caps += c.caps;
          goals += c.goals;
          count++;
          total++;
          final r = last.rival!;
          games += r.games;
          peaks.add(r.peak);
          peakGap += c.peakOverall - r.peak;
          if (r.retired) retiredFirst++;
          ties[r.tie] = (ties[r.tie] ?? 0) + 1;
          for (final b in r.met) {
            beats[b] = (beats[b] ?? 0) + 1;
          }
          for (final h in Highlight.pick(last.highlights)) {
            kinds[h.kind] = (kinds[h.kind] ?? 0) + 1;
          }
        }
      }
      String f(double v, [int d = 1]) => (v / count).toStringAsFixed(d);
      print(
        '${(origin?.name ?? '(なし)').padRight(11)} ${f(apps)} / ${f(r1, 2)} / ${f(o1)}   '
        '${f(peak)}  ${f(rating, 2)}  ${f(caps)}  ${f(titles.toDouble(), 2)}  ${f(goals)}  '
        '${(100 * reached / count).toStringAsFixed(0)}%'
        '${reached == 0 ? '' : ' (${(goalAge / reached).toStringAsFixed(1)})'}',
      );
    }
    peaks.sort();
    print('同期: 直接対決 ${(games / total).toStringAsFixed(1)}回、'
        '当たった ${(100 * met / total).toStringAsFixed(0)}%'
        '（初めては ${(firstDuel / met).toStringAsFixed(1)}歳）、'
        '先に引退 ${(100 * retiredFirst / total).toStringAsFixed(0)}%');
    print('  ピーク 下位1割${peaks[peaks.length ~/ 10]} 中央${peaks[peaks.length ~/ 2]} '
        '上位1割${peaks[peaks.length * 9 ~/ 10]}、自分との差 ${(peakGap / total).toStringAsFixed(1)}');
    print('  同期のクラブから話が来た ${(100 * offered / total).toStringAsFixed(0)}%');
    print('  関係 $ties');
    print('  節目 $beats（$total キャリア）');
    print('名場面 $kinds');
  }, timeout: Timeout.none);
}
