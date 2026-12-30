// 18歳から引退までを何百周も自動で回して、一生の釣り合いを確かめる。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';

import 'junior_test.dart' show follow, onTheWay;
import 'season_test.dart' show Plan, winter, playYear, best, ways, careful, growth, pickEvent;

/// 引退するまで。[until] 歳の年末で、選べるならやめる。
({Season s, List<int> hands}) live(int seed, Plan plan, {int until = 99, Care care = Care.guard, void Function(Season)? yearly, Off? off}) {
  return _live(Season(heroes[seed % 4], coach: Coach.values[(seed ~/ 4) % 4], random: Random(seed)), seed, plan, until, care, yearly, off);
}

/// 12歳から。[elder] の次の人生。
Season whole(int seed, Legend? elder) {
  final s = follow(seed, onTheWay, seed.isEven ? Way.school : Way.academy, elder: elder);
  s.turnPro(s.partners.first == Coach.elder ? Coach.elder : Coach.values[(seed ~/ 4) % 4], Goal.top300);
  return _live(s, seed, careful, 99, Care.guard, null).s;
}

({Season s, List<int> hands}) _live(Season s, int seed, Plan plan, int until, Care care, void Function(Season)? yearly, [Off? off]) {
  final hands = <int>[];
  while (true) {
    hands.add(playYear(s, plan, best, care: care));
    yearly?.call(s);
    s.toShow = 0;
    if (s.choosing) s.choose(seed % 4 == 0 ? null : s.dear[seed % s.dear.length]);
    if (s.talk case final t?) s.reply(t.replies.first);
    if (s.mustDecide) s.decide(s.age >= until ? Road.stop : s.canGoOn ? Road.go : s.canLast ? Road.last : Road.stop);
    winter(s, seed, off);
    s.settle(Aim.values[(seed + s.year) % 4], s.left.contains(s.coach) ? Coach.alone : s.coach);
    if (s.sendoff == 1) s.endSendoff(s.sendoffMatch()..playOut());
    if (s.ending != null) return (s: s, hands: hands);
    s.nextYear();
  }
}

int mid(List<int> v) => (v..sort())[v.length ~/ 2];

/// 大会を休みがちで、体が重いうちは休む。
(Practice, Event?, Effort) gentle(Season s) =>
    (s.fatigue > 30 ? Practice.rest : s.flaw != null ? Practice.flaw : growth(s), s.fatigue > 50 ? null : pickEvent(s), Effort.normal);

/// 過ごし方を、練習の画面に出る一言（`Season.paceTip`）のとおりに選ぶ。
(Practice, Event?, Effort) advised(Season s) {
  final p = careful(s).$1;
  return (p, pickEvent(s), s.paceTip(p)?.$1 ?? Effort.normal);
}

void main() {
  final kinds = <String, (Plan, Care)>{
    '考えて選ぶ': (careful, Care.guard),
    '画面のすすめどおり': (advised, Care.guard),
    '体を大事に': (gentle, Care.rest),
    '無理ばかり': (ways['試合に出るだけ']!.$1, Care.play),
    '試合に出るだけ': (ways['試合に出るだけ']!.$1, Care.guard),
    'ふつうだけ': (ways['ふつうだけ']!.$1, Care.guard),
    '鍛えるだけ': (ways['鍛えるだけ']!.$1, Care.guard),
    '休むだけ': (ways['休むだけ']!.$1, Care.guard),
    '課題を無視': (ways['課題を無視']!.$1, Care.guard),
  };

  test('一生の数字', () {
    final peak = <String, double>{}, end = <String, int>{}, titles = <String, double>{};
    late List<double> hands;
    for (final MapEntry(:key, value: (plan, care)) in kinds.entries) {
      final n = key == '考えて選ぶ' || key == 'ふつうだけ' ? 300 : 120;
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
      // 真ん中の1人では差が出ないので、全員の最高位を倍率でならす
      peak[key] = exp(avg((s) => log(s.bestRank)));
      titles[key] = avg((s) => s.titles);
      end[key] = mid([for (final l in lives) l.s.age]);
      final top = [for (final l in lives) l.s.bestRank]..sort();
      // ignore: avoid_print
      print('$key: 最高位 ${peak[key]!.toStringAsFixed(2)} ${top[n ~/ 10]}/${top[n ~/ 2]}/${top[n * 9 ~/ 10]} 引退 ${end[key]}歳 終わり方 '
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
      final beat = avg((s) => s.rivalWins) / avg((s) => s.rivalWins + s.rivalLosses);
      expect(beat, inInclusiveRange(.5, .72), reason: 'ノアは、最後まで競り合う相手');
      expect(top[n ~/ 2], inInclusiveRange(2, 15), reason: '考えて選べば、世界の上位には届く');
      expect(lives.where((l) => l.s.bestRank == 1).length / n, inInclusiveRange(.07, .28), reason: '世界1位は、うまく読んでも5〜10人に1人');
      expect(hands.take(12), everyElement(inInclusiveRange(3.5, 10)), reason: '自分で戦うのは、年に5つほど');
    }
    for (final other in ['休むだけ', '課題を無視', '無理ばかり', '試合に出るだけ', 'ふつうだけ', '鍛えるだけ']) {
      // 上位では最高位がほとんど1〜3位にそろい、数人ぶんの偶然で入れ替わる。優勝の数でも比べる
      expect(peak['考えて選ぶ'], lessThan(peak[other]! * 1.04), reason: '「$other」が一番良い手になっている');
      if (other == 'ふつうだけ') expect(titles['考えて選ぶ'], greaterThan(titles[other]!), reason: '「$other」のほうが優勝できる');
    }
    expect(peak['考えて選ぶ']!, lessThan(peak['ふつうだけ']! * .93), reason: '過ごし方を選んでも、選ばないのと変わらない');
    expect(titles['画面のすすめどおり']!, greaterThan(titles['ふつうだけ']! * 1.15), reason: 'すすめに従っても、選ばないのと変わらない');
    expect(end['体を大事に']!, greaterThan(end['考えて選ぶ']!));
    expect(end['考えて選ぶ']!, greaterThanOrEqualTo(end['無理ばかり']!));
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('本と特訓の旅を毎年買っても、買わない人生より強くなりすぎない', () {
    const n = 160;
    String row(List<Season> v) => '1位 ${v.where((s) => s.bestRank == 1).length * 100 ~/ n}% 最高位 ${mid([for (final s in v) s.bestRank])} 決め技 ${v.map((s) => s.signatures.length).reduce((a, b) => a + b) / n}';
    var trips = 0;
    double rate(List<Season> v) => v.map((s) => s.wins / (s.wins + s.losses)).reduce((a, b) => a + b) / n;
    final plain = [for (var i = 0; i < n; i++) live(i, careful).s];
    final rich = [
      for (var i = 0; i < n; i++)
        live(i, careful, yearly: (s) {
          for (final a in Ability.values) {
            final other = s.choicesOf(a).where((k) => k != s.nextOf(a)).firstOrNull;
            if (other != null && s.money > Season.bookCost(other) + 5000) s.study(other);
          }
          final a = Ability.values.where(s.canQuest).firstOrNull;
          if (a == null || s.money < Season.questCost + 5000) return;
          s.journey(a);
          trips++;
        }).s,
    ];
    // ignore: avoid_print
    print('買わない ${row(plain)} 勝率 ${rate(plain).toStringAsFixed(3)} / 毎年買う ${row(rich)} 勝率 ${rate(rich).toStringAsFixed(3)} 旅 ${trips / n}');
    expect(trips / n, greaterThan(.7));
    expect(rate(rich) - rate(plain), lessThan(.03));
    expect((rich.where((s) => s.bestRank == 1).length - plain.where((s) => s.bestRank == 1).length) / n, lessThan(.12));
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('何代続けても強くなりすぎず、前の主人公との場面が全部出る', () {
    const n = 60;
    final told = <String>{}, peaks = <int>[];
    var elders = <Legend?>[for (var i = 0; i < n; i++) null];
    for (var g = 1; g <= 4; g++) {
      final lives = [for (var i = 0; i < n; i++) whole(i + g * 1000, elders[i])];
      for (final (i, s) in lives.indexed) {
        expect(s.generation, g);
        expect(heirlooms(s), isNotEmpty);
        final text = jsonEncode(s.toJson());
        expect(jsonEncode(Season.fromJson(jsonDecode(text) as Map<String, dynamic>).toJson()), text);
        told.addAll(s.told);
        // 道は順に。選べない道のときは、コーチになる
        final want = After.values[(i + g) % 4];
        final l = Legend.of(s, after: want.openTo(s) || g < 3 ? want : After.coach, shot: heirlooms(s).first, kin: Kin.values[i % 2]);
        expect(jsonEncode(Legend.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>).toJson()), jsonEncode(l.toJson()));
        elders[i] = l;
      }
      double pct(bool Function(Season) f) => lives.where(f).length * 100 / n;
      final top = [for (final s in lives) s.bestRank]..sort();
      peaks.add(top[n ~/ 2]);
      // ignore: avoid_print
      print('$g代目: 最高位 ${top[n ~/ 10]}/${top[n ~/ 2]}/${top[n * 9 ~/ 10]} 1位 ${pct((s) => s.bestRank == 1).round()}% 優勝 ${(lives.map((s) => s.titles).reduce((a, b) => a + b) / n).toStringAsFixed(1)} '
          '親を超えた ${pct((s) => s.firsts.contains(First.beyond)).round()}% 引退試合 ${pct((s) => s.sendoff == 2).round()}%（勝ち ${pct((s) => s.sendoffWon).round()}%） 場面 ${(lives.map((s) => s.told.length).reduce((a, b) => a + b) / n).toStringAsFixed(1)} 残高 ${lives.map((s) => s.money).reduce((a, b) => a + b) ~/ n}');
    }
    expect({for (final t in heirs) t.id}.difference(told), isEmpty, reason: '一度も出ない場面');

    expect(peaks.last, greaterThanOrEqualTo(2), reason: '代を重ねると、誰でも1位になってしまう');
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('発表した最後の1年は、ノアとの対戦と4人の話が必ず入り、引退試合で終わる', () {
    final told = <String>{};
    var alive = 0, met = 0, foes = 0;
    for (var i = 0; i < 80; i++) {
      final s = Season(heroes[i % 4], coach: Coach.values[i % 4], random: Random(i));
      var hurt = false;
      while (s.ending == null) {
        playYear(s, (s) {
          // 体を大事にする人は、ノアが去ったあとまで続けられる
          final (p, e, f) = (i % 3 == 0 ? gentle : careful)(s);
          if (!s.farewell) return (p, e, f);
          hurt |= s.pain != null;
          return (p, s.noaAt ?? e, f);
        }, best);
        s.toShow = 0;
        if (s.talk case final t?) s.reply(t.replies.first);
        if (s.mustDecide) s.decide(s.canLast && s.age >= (i % 3 == 0 ? 36 : 30 + i % 4) ? Road.last : s.canGoOn ? Road.go : Road.stop);
        winter(s, i);
        s.settle(Aim.wall, s.left.contains(s.coach) ? Coach.alone : s.coach);
        if (s.ending == null) s.nextYear();
      }
      told.addAll(s.told);
      expect(s.sendoff, s.ending == End.last ? 1 : 0);
      if (s.ending != End.last) continue;
      final foe = s.sendoffFoe;
      expect((foe.player.overall - s.hero.overall).abs(), lessThan(6));
      expect(foe.id == Roster.starId, s.noaPlays);
      foes |= s.noaPlays ? 1 : 2;
      final before = (s.wins, s.losses, s.rank);
      s.endSendoff(s.sendoffMatch()..playOut());
      expect((s.wins, s.losses, s.rank), before);
      expect(s.album.last.kind, Snap.sendoff);
      expect(lifeAlbum(s.album).last.kind, Snap.sendoff);
      if (s.noaPlays && !hurt) {
        alive++;
        if (s.firsts.contains(First.lastRival)) met++;
      }
    }
    // ignore: avoid_print
    print('最後の1年: ノアが現役 $alive 最後の対戦 $met 相手 $foes');
    expect(alive, greaterThan(5));
    expect(foes, 3, reason: 'ノアが現役の年と、去ったあとの年の両方を通る');
    expect(met, alive);
    expect({for (final t in lasts) if (t.coach != Coach.elder) t.id}.difference(told), isEmpty, reason: '一度も出ない場面');
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('受け継ぐもの：道ごとに始まり方が変わる', () {
    final old = _live(Season(heroes.first, random: Random(8)), 8, careful, 99, Care.guard, null).s;
    Season next(After a) => Season.teen(old.me, childOf(Spark.racket, Hand.right, Surface.clay), elder: Legend.of(old, after: a, shot: heirlooms(old).first, kin: Kin.child), random: Random(1));
    final plain = Season.teen(old.me, childOf(Spark.racket, Hand.right, Surface.clay), random: Random(1));
    int gifts(Season s) => s.talents.map((t) => t.index).reduce((a, b) => a + b);
    for (final a in After.values) {
      final s = next(a);
      expect(s.signatures, contains(heirlooms(old).first));
      expect(gifts(s) - gifts(plain), a == After.away ? 0 : inInclusiveRange(0, 1));
      expect(s.canScholar, a == After.academy || s.rank <= Season.scholarRank);
      expect(s.craft.keys.where(s.knows).length - plain.craft.keys.where(plain.knows).length, a == After.away ? 1 : 0);
      expect((s..take(Way.academy)).court, a == After.academy ? 3 : 4);
      expect(s.partners.contains(Coach.elder), a == After.coach);
    }
  });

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
      winter(s, 0);
      s.settle(Aim.wall, s.left.contains(s.coach) ? Coach.alone : s.coach);
      s.nextYear();
      expect(s.history.length, s.year);
    }
    expect(s.age, lessThanOrEqualTo(31));
    expect(s.album.length, 3 * s.history.length + s.offs.length);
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

final slams = {for (final (_, e) in calendar) if (e[2].tier == Tier.slam) e[2].title.ja};
