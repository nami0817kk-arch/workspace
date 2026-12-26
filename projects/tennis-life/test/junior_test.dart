// 12歳から18歳までを何百回も自動で回して、子どもの頃の釣り合いを確かめる。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';

import 'season_test.dart' show Plan, winter, playYear, best, careful, growth, pickEvent;

Me someone(int seed) => Me(
      family: const Say('高瀬', 'Takase'),
      given: const Say('蓮', 'Ren'),
      woman: seed.isOdd,
      nation: Nation.values[seed % 10],
      lefty: seed % 5 == 0,
      likes: Surface.values[seed % 3],
      tall: 174 + seed % 19,
      spurt: 12.5 + seed % 18 / 10,
    );

Season child(int seed, [Legend? elder]) => Season.child(someone(seed), childOf(Spark.values[seed % 3], Hand.values[seed ~/ 3 % 3], Surface.values[seed ~/ 9 % 3]), elder: elder, random: Random(seed));

/// 学校を忘れず、伸びている間は軽く。遠い大会は母に頼む。
(Practice, Event?, Effort) wise(Season s) {
  final effort = s.growing || s.fatigue > 30 || s.schooled && s.grade < 45 ? Effort.light : s.fatigue < 16 && (!s.schooled || s.grade > 55) ? Effort.hard : Effort.normal;
  return (s.fatigue > 45 ? Practice.rest : s.flaw != null ? Practice.flaw : growth(s), s.schooled && s.grade < 36 ? null : pickEvent(s), effort);
}

/// 15〜17歳。高校ではノアのいる大会を逃さず、アカデミーでは1回おきに入れ替え戦へ出る。
(Practice, Event?, Effort) onTheWay(Season s) {
  final (p, e, effort) = wise(s);
  final ladder = s.way == Way.academy && s.court > 1 && s.slot.isEven;
  return (p, e == null ? null : ladder ? s.stops.first : s.way == Way.school ? s.noaAt ?? e : e, effort);
}

final plans = <String, Plan>{
  '考えて選ぶ': wise,
  '追い込むだけ': (s) => (s.flaw != null ? Practice.flaw : growth(s), pickEvent(s), Effort.hard),
  '休むだけ': (s) => (Practice.rest, pickEvent(s), Effort.normal),
  '軽くだけ': (s) => (careful(s).$1, pickEvent(s), Effort.light),
  '近くだけ': (s) => (wise(s).$1, s.stops.where((e) => !e.far && s.canEnter(e)).lastOrNull, wise(s).$3),
};

/// 14歳の終わりまで。1年が終わるたびに [yearly]。
Season grow(int seed, Plan plan, {bool ask = true, void Function(Season, int hands)? yearly, Legend? elder}) => _live(child(seed, elder), plan, ask, yearly);

/// 15歳で道を選んで、17歳の終わりまで。行けない人は、行ける成績にしてから選ぶ。
Season follow(int seed, Plan plan, Way way, {void Function(Season, int hands)? yearly, Legend? elder}) {
  final s = grow(seed, plan == onTheWay ? wise : plan, elder: elder);
  if (way == Way.academy && !s.canAcademy) s.grade = 50;
  return _live(s..take(way), plan, false, yearly);
}

Season _live(Season s, Plan plan, bool ask, void Function(Season, int hands)? yearly) {
  while (true) {
    final hands = playYear(s, (s) {
      if (ask && s.stops.any(s.mustAsk)) {
        s.askMother();
        s.reply(s.talk!.replies.first);
      }
      return plan(s);
    }, best);
    yearly?.call(s, hands);
    s.toShow = 0;
    if (s.talk case final t?) s.reply(t.replies.first);
    if (s.leavingHome || s.atFork) return s;
    s.nextYear();
  }
}

void main() {
  test('12〜14歳の数字', () {
    final level = <String, double>{};
    final checks = <void Function()>[];
    for (final MapEntry(key: name, value: plan) in plans.entries) {
      final log = <int, List<(int, int, int, double, int, int, double)>>{};
      final kids = [
        for (var i = 0; i < 360; i++)
          grow(i, plan, ask: name != '近くだけ', yearly: (s, h) => (log[s.age] ??= []).add((s.rank, s.wins - s.since[0], s.losses - s.since[1], s.hero.overall, s.titles - s.since[2], h, s.grade))),
      ];
      double avg(num Function(Season) f) => kids.map(f).fold(0.0, (a, b) => a + b) / kids.length;
      level[name] = avg((s) => s.hero.overall);
      // ignore: avoid_print
      print('$name: 合計 ${avg((s) => s.abilities.reduce((a, b) => a + b)).round()} ノア ${avg((s) => s.rivalWins).toStringAsFixed(1)}-${avg((s) => s.rivalLosses).toStringAsFixed(1)} '
          '優勝 ${avg((s) => s.titles).toStringAsFixed(1)} 全国 ${(avg((s) => s.firsts.contains(First.nation) ? 1 : 0) * 100).round()}% 許し ${(avg((s) => s.allowed ? 1 : 0) * 100).round()}% '
          '場面 ${avg((s) => s.told.length).toStringAsFixed(1)} 離脱 ${avg((s) => s.timeline.where((t) => t.$2.ja.contains('離脱')).length).toStringAsFixed(2)} できること ${avg((s) => s.skills.length).toStringAsFixed(1)} 決め技 ${avg((s) => s.signatures.length).toStringAsFixed(1)}');
      for (final MapEntry(key: age, value: v) in log.entries) {
        num m(num Function((int, int, int, double, int, int, double)) f) => v.map(f).reduce((a, b) => a + b) / v.length;
        final r = [for (final x in v) x.$1]..sort();
        // ignore: avoid_print
        print('  $age歳 順位 ${r[36]}/${r[180]}/${r[324]} ${m((x) => x.$2).toStringAsFixed(1)}勝${m((x) => x.$3).toStringAsFixed(1)}敗 力 ${m((x) => x.$4).toStringAsFixed(1)} 優勝 ${m((x) => x.$5).toStringAsFixed(2)} 自分 ${m((x) => x.$6).toStringAsFixed(1)} 成績 ${m((x) => x.$7).round()}');
        if (name == '考えて選ぶ') checks.add(() => expect(m((x) => x.$6), inInclusiveRange(2.5, 7), reason: '$age歳に自分で戦う試合'));
      }
      if (name != '考えて選ぶ') continue;
      final seen = {for (final s in kids) ...s.told};
      checks.addAll([
        () => expect({for (final t in childhood) t.id, 'ask_good', 'ask_pledge'}.difference(seen), isEmpty, reason: '一度も出ない場面'),
        () => expect(kids.every((s) => s.rivalLosses > 0 || s.rivalWins > 0), isTrue, reason: 'ノアに会わずに終わらない'),
        () => expect(kids.where((s) => s.titles > 0).length / 360, greaterThan(.7), reason: '子どもの頃に、カップを1つは取れる'),
      ]);
    }
    for (final c in checks) {
      c();
    }
    for (final other in ['追い込むだけ', '休むだけ']) {
      expect(level['考えて選ぶ'], greaterThan(level[other]!), reason: '「$other」が一番良い手になっている');
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('15〜17歳の2つの道の数字', () {
    final checks = <void Function()>[];
    final level = <(Way, String), double>{};
    for (final way in Way.values) {
      for (final name in ['考えて選ぶ', '追い込むだけ', '休むだけ']) {
        const n = 180;
        final log = <int, List<List<num>>>{};
        final all = [
          for (var i = 0; i < n; i++)
            follow(i, name == '考えて選ぶ' ? onTheWay : plans[name]!, way, yearly: (s, h) => (log[s.age] ??= []).add([s.rank, s.wins - s.since[0], s.losses - s.since[1], s.hero.overall, s.titles - s.since[2], h, s.court, s.form])),
        ];
        double avg(num Function(Season) f) => all.map(f).fold(0.0, (a, b) => a + b) / n;
        int pct(bool Function(Season) f) => (avg((s) => f(s) ? 1 : 0) * 100).round();
        final sums = [for (final s in all) s.abilities.reduce((a, b) => a + b)]..sort();
        level[(way, name)] = avg((s) => s.hero.overall);
        // ignore: avoid_print
        print('${way.name} $name: 合計 ${sums[18]}/${sums[90]}/${sums[162]} 夏の全国 ${pct((s) => s.firsts.contains(First.summer))}% 団体優勝 ${pct((s) => s.firsts.contains(First.crew))}% 第1 ${pct((s) => s.firsts.contains(First.center))}% '
            '4大ジュニア ${pct((s) => s.firsts.contains(First.slamJr))}% 仲間 ${avg((s) => s.bondOf(Who.trainer)).toStringAsFixed(1)} 奨学金 ${pct((s) => s.scholar)}% ノア ${avg((s) => s.rivalWins).toStringAsFixed(1)}-${avg((s) => s.rivalLosses).toStringAsFixed(1)} できること ${avg((s) => s.skills.length).toStringAsFixed(1)} 決め技 ${avg((s) => s.signatures.length).toStringAsFixed(1)}');
        for (final MapEntry(key: age, value: v) in log.entries.where((e) => e.key >= 15)) {
          String m(int k) => (v.map((x) => x[k]).reduce((a, b) => a + b) / v.length).toStringAsFixed(1);
          final r = [for (final x in v) x[0]]..sort();
          // ignore: avoid_print
          print('  $age歳 順位 ${r[18]}/${r[90]}/${r[162]} ${m(1)}勝${m(2)}敗 力 ${m(3)} 優勝 ${m(4)} 自分 ${m(5)} コート ${m(6)} 調子 ${m(7)}');
        }
        if (name != '考えて選ぶ') continue;
        final seen = {for (final s in all) ...s.told};
        checks.addAll([
          () => expect({for (final t in youth.where((t) => t.way == way)) t.id}.difference(seen), isEmpty, reason: '一度も出ない場面'),
          () => expect({for (final t in youth.where((t) => t.way != way)) t.id}.intersection(seen), isEmpty, reason: 'もう一方の道の場面が混じらない'),
          () => expect(sums[90], inInclusiveRange(470, 505), reason: '18歳にそろえる前から、だいたい新人の強さ'),
          if (way == Way.school) ...[
            () => expect(pct((s) => s.firsts.contains(First.summer)), inInclusiveRange(55, 97)),
            () => expect(pct((s) => s.firsts.contains(First.crew)), inInclusiveRange(8, 45)),
          ] else ...[
            () => expect(pct((s) => s.firsts.contains(First.center)), inInclusiveRange(25, 85)),
            () => expect(pct((s) => s.firsts.contains(First.slamJr)), greaterThan(50)),
          ],
        ]);
      }
    }
    for (final c in checks) {
      c();
    }
    for (final way in Way.values) {
      for (final other in ['追い込むだけ', '休むだけ']) {
        expect(level[(way, '考えて選ぶ')], greaterThan(level[(way, other)]!), reason: '${way.name}で「$other」が一番良い手になっている');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('道の違いは、25歳ごろには順位の差にならない', () {
    final ranks = <(Way, int), List<int>>{};
    for (final way in Way.values) {
      for (var i = 0; i < 120; i++) {
        final s = follow(i, onTheWay, way)..turnPro(Coach.values[i % 4], Goal.top300);
        while (true) {
          playYear(s, careful, best);
          (ranks[(way, s.age)] ??= []).add(s.rank);
          if (s.age == 25) break;
          s.toShow = 0;
          if (s.talk case final t?) s.reply(t.replies.first);
          winter(s, i);
          s
            ..settle(Aim.values[(i + s.year) % 4], s.left.contains(s.coach) ? Coach.alone : s.coach)
            ..nextYear();
        }
      }
    }
    int mid(Way w, int age) => (ranks[(w, age)]!..sort())[60];
    // ignore: avoid_print
    print([for (final w in Way.values) '${w.name} ${[for (var a = 18; a <= 25; a++) '$a歳 ${mid(w, a)}位'].join(' ')}'].join('\n'));
    final a = mid(Way.school, 25), b = mid(Way.academy, 25);
    expect(max(a, b) / min(a, b), lessThan(1.6));
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('アカデミーは、国内30位以内か良い成績のどちらかが要る。道の違いは保存しても残る', () {
    final s = grow(3, wise)..grade = 20;
    s.results = [];
    expect((s.atFork, s.canAcademy), (true, false));
    expect(() => s.take(Way.academy), throwsStateError);
    s.grade = 50;
    s.take(Way.academy);
    expect((s.age, s.scholar, s.court, s.stops.first.tier, s.ground), (15, false, 4, Tier.ladder, 5));
    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect((back.way, back.stops.last.title.ja), (Way.academy, s.stops.last.title.ja));
    final school = grow(3, wise)..take(Way.school);
    expect((school.stops[2].tier, school.months[1].$2.last.tier, school.canEnter(school.months[3].$2.last)), (Tier.junior, Tier.teamLocal, false));
  });

  test('団体戦は、負けても仲間2人が勝てば次へ進む', () {
    const event = Event(Tier.teamLocal, Surface.hard, 0, Say('予選', 'Round'), 'home');
    Played p(bool won, int mates) => Played(const Say('1回戦', 'Round 1'), const Say('相手', 'Foe'), 1, won, '6-4', auto: true, mates: mates);
    bool over(Played x) => Run(event, 1, qualifying: false, round: x.through ? 1 : 0, played: [x]).over;
    expect([over(p(true, 0)), over(p(true, 1)), over(p(false, 2)), over(p(false, 1))], [true, false, false, true]);
    expect(Played.fromJson(p(false, 2).toJson()).through, isTrue);
  });

  test('18歳への橋渡しで、強さは今までの新人とそろい、思い出は残る', () {
    final ranks = <int>[];
    for (var i = 0; i < 240; i++) {
      final s = follow(i, onTheWay, Way.values[i % 2]);
      final past = s.met[Roster.rivalId], photos = s.album.length, wins = s.lifeRival;
      expect(photos, 18);
      s.turnPro(Coach.values[i % 4], Goal.top300);
      expect((s.age, s.now, s.rank, s.money, s.junior, s.wins), (18, 0, Season.startRank, 6000, false, 0));
      expect(s.abilities.reduce((a, b) => a + b), inInclusiveRange(476, 500));
      expect(s.abilities, everyElement(inInclusiveRange(40, 82)));
      expect((s.met[Roster.rivalId], s.album.length, s.lifeRival), (past, photos, wins));
      expect(s.met.keys.where((id) => id >= Roster.kidId && id < Roster.kidId + 32), isEmpty);
      expect(s.timeline.where((t) => t.$1 < 0), isNotEmpty);
      playYear(s, careful, best);
      ranks.add(s.rank);
      expect(s.history.length, 1);
    }
    ranks.sort();
    // ignore: avoid_print
    print('12歳から育てた人の、プロ1年目の順位 ${ranks[24]}/${ranks[120]}/${ranks[216]}');
    expect(ranks[120], inInclusiveRange(220, 360));
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('学校をおろそかにすると大会を1つ休み、戻ると出られる。許しは破ると消える', () {
    final s = child(4)..talk = null;
    s
      ..results = [(s.now - 1, 160)]
      ..grade = 60;
    final far = s.stops.firstWhere((e) => e.tier == Tier.national);
    expect((s.canEnter(far), s.mustAsk(far)), (false, true));
    s.askMother();
    expect(s.talk!.id, 'ask_pledge');
    s.reply(s.talk!.replies.first);
    expect((s.canEnter(far), s.pledged), (true, true));
    s
      ..grade = 20
      ..plan(Practice.rest, null)
      ..grade = 20;
    s.plan(Practice.rest, null);
    s.story = Story.school;
    s.answer(true);
    expect((s.grounded, s.allowed, s.stops.any(s.canEnter)), (1, false, false));
    s
      ..talk = null
      ..plan(Practice.rest, null);
    expect(s.grounded, 0);
    expect(s.stops.any(s.canEnter), isTrue);
  });

  test('途中のどこで保存しても、同じ形で戻る', () {
    for (var i = 0; i < 90; i++) {
      final s = child(i);
      for (var step = 0; step < i; step++) {
        s.cards.clear();
        if (s.finished) {
          s.toShow = 0;
          if (s.talk case final t?) s.reply(t.replies.last);
          if (s.leavingHome) break;
          s.atFork ? s.take(s.canAcademy && i.isEven ? Way.academy : Way.school) : s.nextYear();
        } else if (s.run != null) {
          s.run!.over ? s.leave() : s.skip();
        } else if (s.story != null) {
          s.answer(step.isEven);
        } else if (s.talk case final t?) {
          s.reply(t.replies.last);
        } else if (s.needsCare) {
          s.decideCare(Care.guard);
        } else {
          s.plan(s.out > 0 ? Practice.rest : Practice.running, s.out > 0 ? null : pickEvent(s));
        }
      }
      final text = jsonEncode(s.toJson()), back = Season.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(jsonEncode(back.toJson()), text);
      if (s.run case final r? when !r.over) expect(back.opponent.id, s.opponent.id);
    }
  });

  test('3つの答えの組み合わせで、4つの型の全部に届く。背は大人の高さを越えない', () {
    final styles = {for (final a in Spark.values) for (final g in Surface.values) childOf(a, Hand.right, g).style};
    expect(styles, Style.values.toSet());
    final me = someone(3);
    for (var a = 12.0; a < 18; a += .1) {
      expect(me.heightAt(a), inInclusiveRange(me.tall * .84, me.tall));
      expect(me.heightAt(a + .1), greaterThanOrEqualTo(me.heightAt(a)));
    }
    herTour = true;
    addTearDown(() => herTour = false);
    expect('${Roster.rivalName} ${Roster.starName}', 'リア・ヴァルシュ イリアナ・ソーレ');
  });
}
