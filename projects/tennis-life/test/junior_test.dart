// 12歳から18歳までを何百回も自動で回して、子どもの頃の釣り合いを確かめる。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';

import 'season_test.dart' show Plan, playYear, best, careful, growth, pickEvent;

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

Season child(int seed) => Season.child(someone(seed), childOf(Spark.values[seed % 3], Hand.values[seed ~/ 3 % 3], Surface.values[seed ~/ 9 % 3]), random: Random(seed));

/// 学校を忘れず、伸びている間は軽く。遠い大会は母に頼む。
(Practice, Event?, Effort) wise(Season s) {
  final effort = s.growing || s.fatigue > 30 || s.grade < 45 ? Effort.light : s.fatigue < 16 && s.grade > 55 ? Effort.hard : Effort.normal;
  return (s.fatigue > 45 ? Practice.rest : s.flaw != null ? Practice.flaw : growth(s), s.grade < 36 ? null : pickEvent(s), effort);
}

final plans = <String, Plan>{
  '考えて選ぶ': wise,
  '追い込むだけ': (s) => (s.flaw != null ? Practice.flaw : growth(s), pickEvent(s), Effort.hard),
  '休むだけ': (s) => (Practice.rest, pickEvent(s), Effort.normal),
  '軽くだけ': (s) => (careful(s).$1, pickEvent(s), Effort.light),
  '近くだけ': (s) => (wise(s).$1, s.stops.where((e) => !e.far && s.canEnter(e)).lastOrNull, wise(s).$3),
};

/// 14歳の終わりまで。1年が終わるたびに [yearly]。
Season grow(int seed, Plan plan, {bool ask = true, void Function(Season, int hands)? yearly}) {
  final s = child(seed);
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
    if (s.leavingHome) return s;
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

  test('18歳への橋渡しで、強さは今までの新人とそろい、思い出は残る', () {
    final ranks = <int>[];
    for (var i = 0; i < 240; i++) {
      final s = grow(i, wise);
      final past = s.met[Roster.rivalId], photos = s.album.length, wins = s.lifeRival;
      expect(photos, 9);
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
    for (var i = 0; i < 40; i++) {
      final s = child(i);
      for (var step = 0; step < i; step++) {
        s.cards.clear();
        if (s.finished) {
          s.toShow = 0;
          if (s.talk case final t?) s.reply(t.replies.last);
          if (s.leavingHome) break;
          s.nextYear();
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
