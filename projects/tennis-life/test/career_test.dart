// 18歳から引退までを何百周も自動で回して、一生の釣り合いを確かめる。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';

import 'season_test.dart' show Plan, playYear, best, ways, careful, growth, pickEvent;

/// 引退するまで。[until] 歳の年末で、選べるならやめる。
({Season s, List<int> hands}) live(int seed, Plan plan, {int until = 99, Care care = Care.guard, void Function(Season)? yearly}) {
  final s = Season(heroes[seed % 4], coach: Coach.values[(seed ~/ 4) % 4], random: Random(seed)), hands = <int>[];
  while (true) {
    hands.add(playYear(s, plan, best, care: care));
    yearly?.call(s);
    s.toShow = 0;
    if (s.talk case final t?) s.reply(t.replies.first);
    if (s.mustDecide) s.decide(s.age >= until ? Road.stop : s.canGoOn ? Road.go : s.canLast ? Road.last : Road.stop);
    s.settle(Aim.values[(seed + s.year) % 4], s.left.contains(s.coach) ? Coach.alone : s.coach);
    if (s.ending != null) return (s: s, hands: hands);
    s.nextYear();
  }
}

int mid(List<int> v) => (v..sort())[v.length ~/ 2];

/// 大会を休みがちで、体が重いうちは休む。
(Practice, Event?, Effort) gentle(Season s) =>
    (s.fatigue > 30 ? Practice.rest : s.flaw != null ? Practice.flaw : growth(s), s.fatigue > 50 ? null : pickEvent(s), Effort.light);

void main() {
  final kinds = <String, (Plan, Care)>{
    '考えて選ぶ': (careful, Care.guard),
    '体を大事に': (gentle, Care.rest),
    '無理ばかり': (ways['追い込むだけ']!.$1, Care.play),
    '休むだけ': (ways['休むだけ']!.$1, Care.guard),
    '課題を無視': (ways['課題を無視']!.$1, Care.guard),
  };

  test('一生の数字', () {
    final peak = <String, int>{}, end = <String, int>{};
    late List<double> hands;
    for (final MapEntry(:key, value: (plan, care)) in kinds.entries) {
      final n = key == '考えて選ぶ' ? 300 : 120;
      final byAge = <int, List<int>>{}, level = <int, List<int>>{}, noa = <int, List<int>>{};
      final lives = [
        for (var i = 0; i < n; i++)
          live(i, plan, care: care, yearly: (s) {
            (byAge[s.age] ??= []).add(s.rank);
            (level[s.age] ??= []).add(s.hero.overall.round());
            (noa[s.age] ??= []).add(s.rivalRank);
          }),
      ];
      double avg(num Function(Season) f) => lives.map((l) => f(l.s)).fold(0.0, (a, b) => a + b) / n;
      peak[key] = mid([for (final l in lives) l.s.bestRank]);
      end[key] = mid([for (final l in lives) l.s.age]);
      final top = [for (final l in lives) l.s.bestRank]..sort();
      // ignore: avoid_print
      print('$key: 最高位 ${top[n ~/ 10]}/${top[n ~/ 2]}/${top[n * 9 ~/ 10]} 引退 ${end[key]}歳 終わり方 '
          '${{for (final e in End.values) e.name: lives.where((l) => l.s.ending == e).length}} 優勝 ${avg((s) => s.titles).toStringAsFixed(1)} '
          '4大大会の優勝 ${avg((s) => s.trophies.where((t) => slams.contains(t.ja)).length).toStringAsFixed(2)} '
          '1位 ${(avg((s) => s.bestRank == 1 ? 1 : 0) * 100).round()}% へたり ${avg((s) => s.wear).toStringAsFixed(1)} '
          '場面 ${avg((s) => s.told.length).toStringAsFixed(1)} 残高 ${avg((s) => s.money).round()} '
          '勝率 ${(avg((s) => s.wins / (s.wins + s.losses)) * 100).round()}% ノア ${avg((s) => s.rivalWins).toStringAsFixed(1)}-${avg((s) => s.rivalLosses).toStringAsFixed(1)}');
      // ignore: avoid_print
      print('  ${[for (final a in byAge.keys.where((a) => a.isEven)) '$a歳 ${mid(byAge[a]!)}位(力${mid(level[a]!)} ノア${mid(noa[a]!)})'].join(' ')}');
      if (key != '考えて選ぶ') continue;
      final laterIds = {for (final t in laters) t.id}, seen = {for (final l in lives) ...l.s.told};
      expect(laterIds.difference(seen), isEmpty, reason: '一度も出ない場面');
      hands = [for (var y = 0; y < 20; y++) [for (final l in lives) if (l.hands.length > y) l.hands[y]].fold(0, (a, b) => a + b) / max(1, lives.where((l) => l.hands.length > y).length)];
      // ignore: avoid_print
      print('  自分の試合 ${[for (final h in hands) h.toStringAsFixed(1)].join(' ')} 計 ${lives.map((l) => l.hands.fold(0, (a, b) => a + b)).fold(0, (a, b) => a + b) ~/ n}');
      expect(top[n ~/ 2], inInclusiveRange(2, 15), reason: '考えて選べば、世界の上位には届く');
      expect(lives.where((l) => l.s.bestRank == 1).length / n, inInclusiveRange(.1, .5), reason: '世界1位は、誰でもなれるものではない');
      expect(hands.take(12), everyElement(inInclusiveRange(3.5, 10)), reason: '自分で戦うのは、年に5つほど');
    }
    for (final other in ['休むだけ', '課題を無視', '無理ばかり']) {
      expect(peak['考えて選ぶ'], lessThan(peak[other]!), reason: '「$other」が一番良い手になっている');
    }
    expect(end['体を大事に']!, greaterThan(end['考えて選ぶ']!));
    expect(end['考えて選ぶ']!, greaterThanOrEqualTo(end['無理ばかり']!));
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('世界の選手は年を取って引退し、同じ年に同じ番号の人は2人いない', () {
    final r = Roster(5, Style.power);
    for (var y = 0; y < 23; y++) {
      final now = r.prosIn(y);
      expect({for (final p in now) p.id}.length, now.length);
      expect(now.map((p) => p.age), everyElement(inInclusiveRange(18, 37)));
      final levels = [for (final p in now) p.level]..sort();
      expect(levels.last, greaterThan(84), reason: '$y年目に強い選手がいない');
    }
    expect({for (final p in r.prosIn(0)) p.id}.intersection({for (final p in r.prosIn(20)) p.id}), isEmpty);
    expect(r.prosIn(9).any((p) => p.id == Roster.starId), isFalse);
    expect(r.prosIn(10).any((p) => p.id == Roster.starId), isTrue);
  });

  test('30歳より前は聞かれない。発表した次の年で必ず終わり、途中で保存しても同じ', () {
    final s = Season(heroes.first, random: Random(2));
    while (s.ending == null) {
      playYear(s, careful, best);
      s.toShow = 0;
      if (s.talk case final t?) s.reply(t.replies.first);
      if (s.age < 30) {
        expect(s.mustDecide, isFalse);
      } else if (s.mustDecide) {
        expect(s.nextYear, throwsStateError);
        s.decide(Road.last);
      }
      final text = jsonEncode(s.toJson());
      expect(jsonEncode(Season.fromJson(jsonDecode(text) as Map<String, dynamic>).toJson()), text);
      if (s.ending != null) break;
      s.settle(Aim.wall, s.left.contains(s.coach) ? Coach.alone : s.coach);
      s.nextYear();
      expect(s.history.length, s.year);
    }
    expect(s.age, lessThanOrEqualTo(31));
    expect(s.album.length, 3 * s.history.length);
    expect(lifeAlbum(s.album).length, 12);
  });

  test('全部自分で戦うを選ぶと、結果だけの試合が出ない', () {
    final s = Season(heroes.first, random: Random(3))..talk = null;
    s.plan(Practice.forehand, s.stops.first, mine: true);
    while (!s.run!.over) {
      s.play(s.newMatch()..playOut());
    }
    expect(s.run!.played.any((p) => p.auto), isFalse);
  });
}

final slams = {for (final (_, e) in calendar) if (e.last.tier == Tier.slam) e.last.title.ja};
