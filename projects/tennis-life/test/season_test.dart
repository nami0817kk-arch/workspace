import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/season.dart';

typedef Plan = (Practice, Event?) Function(Season);

Choice best(Moment m) => m.choices.reduce((a, b) => a.percent >= b.percent ? a : b);

/// 自分で戦った試合の数を返す。
int playYear(Season s, Plan plan, Choice Function(Moment) pick) {
  var matches = 0, guard = 0;
  while (!s.finished) {
    expect(guard++ < 200, isTrue, reason: '1年が終わらない');
    if (s.injured && s.run == null) {
      s.plan(Practice.rest, null);
    } else if (s.run == null) {
      final (p, e) = plan(s);
      s.plan(p, e);
    } else if (s.run!.over) {
      s.leave();
    } else {
      final m = s.newMatch();
      while (m.winner == null) {
        m.moment == null ? m.playGame() : m.choose(pick(m.moment!));
      }
      matches++;
      s.play(m);
    }
    expect(s.money, greaterThanOrEqualTo(0));
    expect(s.fatigue, inInclusiveRange(0, 100));
  }
  return matches;
}

Iterable<Event> open(Season s) => s.events.where((e) => s.canPay(e) && s.canEnter(e));

/// 疲れたら休み、型に合う下部大会を選び、届けば大きな大会にも出る。
(Practice, Event?) careful(Season s) {
  final fit = open(s).where((e) => s.money - e.cost > 500).toList()
    ..sort((a, b) {
      int v(Event e) => s.style.on(e.surface) + (e.tier == Tier.challenger ? 0 : s.inMain(e) ? 20 : -3);
      return v(b) - v(a);
    });
  final p = s.fatigue > 35 ? Practice.rest : Practice.values[s.slot % 6];
  return (p, fit.firstOrNull);
}

/// 練習をせず、休んで試合だけ。
(Practice, Event?) lazy(Season s) => (Practice.rest, careful(s).$2);

/// 休まず、いつも一番大きな大会へ。
(Practice, Event?) reckless(Season s) => (Practice.running, open(s).lastOrNull);

void main() {
  test('1年の数字：選び方で順位が変わる', () {
    final median = <String, int>{};
    for (final (name, plan, pick) in [
      ('考えて選ぶ', careful, best),
      ('休むだけ', lazy, best),
      ('休まない', reckless, best),
      ('試合だけ適当', careful, (Moment m) => m.choices[m.decisionsHash % m.choices.length]),
    ]) {
      for (final hero in heroes) {
        final years = [
          for (var i = 0; i < 300; i++)
            () {
              final s = Season(hero, random: Random(i));
              return (s, playYear(s, plan, pick));
            }(),
        ];
        final ranks = [for (final (s, _) in years) s.rank]..sort();
        double avg(num Function(Season, int) f) => years.map((y) => f(y.$1, y.$2)).reduce((a, b) => a + b) / years.length;
        median['$name ${hero.style.name}'] = ranks[150];
        // ignore: avoid_print
        print('$name ${hero.style.label.ja}: 順位 ${ranks[30]}/${ranks[150]}/${ranks[270]} '
            '勝 ${avg((s, _) => s.wins).toStringAsFixed(1)} 敗 ${avg((s, _) => s.losses).toStringAsFixed(1)} '
            '優勝 ${avg((s, _) => s.titles).toStringAsFixed(2)} 残高 ${avg((s, _) => s.money).round()} '
            '能力 ${avg((s, _) => s.hero.overall).toStringAsFixed(1)} 自分の試合 ${avg((_, n) => n).toStringAsFixed(1)} '
            '疲労 ${avg((s, _) => s.fatigue).round()} 型が変わった ${years.where((y) => y.$1.style != hero.style).length}');
      }
    }
    for (final h in heroes) {
      final good = median['考えて選ぶ ${h.style.name}']!;
      expect(good, inInclusiveRange(80, 350));
      expect(good, lessThan(median['休まない ${h.style.name}']!));
      expect(good, lessThan(median['休むだけ ${h.style.name}']!));
      expect(good, lessThan(median['試合だけ適当 ${h.style.name}']!));
    }
  });

  test('お金が0でも仕事で立て直せる。出られない大会は選べない', () {
    final s = Season(heroes.first, random: Random(1))..money = 0;
    expect(s.events.any(s.canPay), isFalse);
    expect(() => s.plan(Practice.rest, s.events.first), throwsStateError);
    s.plan(Practice.rest, null);
    expect(s.money, Season.jobPay);
    expect(s.canPay(s.events.first), isTrue);
    s.money = 99999;
    expect(s.canEnter(calendar[0].$2.last), isFalse, reason: '始めの順位では4大大会に出られない');
  });

  test('けがをしたら次の月は休むだけ', () {
    final s = Season(heroes.first, random: Random(1))..injured = true;
    expect(() => s.plan(Practice.serve, null), throwsStateError);
    final before = s.money;
    s.plan(Practice.rest, null);
    expect(s.injured, isFalse);
    expect(s.money, before - Season.living);
  });

  test('保存して読み直しても、大会の途中でも同じ', () {
    for (var seed = 0; seed < 40; seed++) {
      final s = Season(heroes[seed % 4], random: Random(seed));
      for (var step = 0; step < seed && !s.finished; step++) {
        if (s.run == null) {
          s.injured ? s.plan(Practice.rest, null) : s.plan(Practice.serve, open(s).firstOrNull);
        } else {
          s.run!.over ? s.leave() : s.skip();
        }
      }
      final text = jsonEncode(s.toJson());
      final back = Season.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(jsonEncode(back.toJson()), text);
      if (s.run != null && !s.run!.over) {
        expect(back.run!.opponent.player.name.ja, s.run!.opponent.player.name.ja);
        expect(back.run!.opponent.player.abilities, s.run!.opponent.player.abilities);
      }
    }
  });

  test('順位は点が増えるほど上がり、始めは412位', () {
    expect(Season(heroes.first).rank, Season.startRank);
    for (var p = 1; p < 9000; p++) {
      expect(rankOf(p), lessThanOrEqualTo(rankOf(p - 1)));
    }
    expect(rankOf(9000), 1);
  });

  test('点と賞金の表は、勝つ数だけそろっている', () {
    for (final t in Tier.values) {
      expect(t.points.length, t.main.length + 1);
      expect(t.prizes.length, t.main.length + 1);
    }
    for (final (_, events) in calendar) {
      expect(events.length, 3);
      expect(events.first.cost, lessThan(events[1].cost));
    }
  });
}

extension on Moment {
  /// 場面ごとに決まる、適当な番号。
  int get decisionsHash => scene.text.ja.length + title.ja.length;
}
