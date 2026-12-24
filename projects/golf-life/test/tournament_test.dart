import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/game/data.dart';
import 'package:golf_life/game/scenes.dart';
import 'package:golf_life/game/tournament.dart';
import 'package:golf_life/text.dart';

typedef Pick = Choice Function(Tournament t);

Tournament play(int seed, Hero hero, Event event, Pick pick, {bool focus = true}) {
  final t = Tournament(hero, event, random: Random(seed), prep: 2);
  var guard = 0;
  while (t.outcome == null) {
    expect(guard++ < 200, isTrue, reason: '大会が終わらない');
    if (t.needsPlan) {
      t.choosePlan(Plan.steady);
    } else if (t.moment != null) {
      t.choose(pick(t), withFocus: focus && t.focus > 0 && t.day == t.lastDay);
    } else {
      t.step();
    }
  }
  return t;
}

Choice _min(Tournament t, num Function(Choice) f) => t.moment!.choices.reduce((a, b) => f(a) <= f(b) ? a : b);
double _value(Tournament t, Choice c) => Tournament.expected(c, first: t.moment!.scene.role == Role.first);

Choice wise(Tournament t) => _min(t, (c) => _value(t, c));

/// 状況を読む人。追うときは縮める手の中でいちばん得な手、リードしていれば損の少ない手。
Choice reader(Tournament t) =>
    t.gap < 0 ? wise(t) : (t.moment!.choices.where((c) => c.option.good < 0).toList()..sort((a, b) => _value(t, a).compareTo(_value(t, b)))).first;
Choice poor(Tournament t) => _min(t, (c) => -_value(t, c));
Choice safest(Tournament t) => _min(t, (c) => -c.percent);
Choice boldest(Tournament t) => _min(t, (c) => c.option.good * 10 - c.option.bad);

/// 全部の能力が [n] の選手。[level] に対して五分の力を作る。
Hero flat(int n, {Shape shape = Shape.low, Nature nature = Nature.sunny}) => Hero(0, List.filled(12, n), shape, nature, Talent.touch);

void main() {
  test('大会は正しく終わり、選ぶのは4〜5回（プレーオフは別に1回）', () {
    for (final event in events) {
      for (var s = 0; s < 400; s++) {
        final t = play(s, flat(event.level), event, wise);
        if (event.mini) {
          expect((t.day, t.hole), (1, 3));
          expect(t.decisions.length, inInclusiveRange(2, 3));
          if (event != kidsCup) continue;
          expect(t.finalRank, greaterThan(1), reason: '初めての大会は、氷室に負ける');
          expect(t.me.total - t.rival.total, 1);
          continue;
        }
        expect((t.day, t.hole), (2, 18));
        final main = t.decisions.where((d) => d.moment.when != playoffLabel);
        expect(main.length, inInclusiveRange(4, 5));
        expect(main.where((d) => d.isFirst).length, inInclusiveRange(1, 2));
        expect(t.focus, inInclusiveRange(0, t.maxFocus));
        if (t.outcome == Outcome.won) expect(t.finalRank, 1);
        if (t.outcome == Outcome.finished && !t.isTest) expect(t.gap, greaterThan(0));
        // プロテストは、合格ラインとの差が0以下であることと、順位が枠の中であることが同じ
        if (t.isTest) {
          expect(t.outcome, Outcome.finished);
          expect(t.gap <= 0, t.finalRank <= event.pass);
        }
      }
    }
  });

  test('場面に合わせて選ぶ人がいちばん勝つ', () {
    var read = 0.0, good = 0.0;
    for (final event in [summerCup, nationalCup, prefectureCup]) {
      double wins(Pick p, {bool focus = true}) {
        var n = 0;
        for (var s = 0; s < 3000; s++) {
          final h = Hero.roll(Random(s))[s % 3];
          for (final a in Ability.values) {
            h.grow(a, event.level - 43); // 得意・不得意を残したまま、平均をコースに合わせる
          }
          if (play(s, h, event, p, focus: focus).outcome == Outcome.won) n++;
        }
        return n / 30;
      }

      final r = wins(reader), a = wins(wise), b = wins(poor), c = wins(safest), d = wins(boldest), e = wins(wise, focus: false);
      // ignore: avoid_print
      print('${event.name}: 状況を読む $r% / 得な手 $a% / 損な手 $b% / 安全 $c% / 攻め $d% / 集中なし $e%');
      expect(a, greaterThan(b * 1.4));
      expect(a, greaterThanOrEqualTo(c));
      expect(r, greaterThan(d * 1.08));
      read += r;
      good += a;
      expect(a, greaterThan(e));
      expect(a, inInclusiveRange(5, 40));
    }
    // 差は1ポイントほどで、1大会ずつではぶれる。3大会を合わせて比べる
    expect(read, greaterThan(good));
  });

  test('重圧・風・球筋・性格・特性が、決めたとおりに効く', () {
    Tournament make(Hero h) => Tournament(h, summerCup, random: Random(1))..form = 0;
    final scene = scenes.first, attack = scene.options.first;
    final t = make(flat(46));
    expect(t.percentOf(scene, attack, 10), lessThan(t.percentOf(scene, attack, 0)));
    t.wind = 0;
    final calm = t.percentOf(scene, attack, 0);
    t.wind = 3;
    expect(t.percentOf(scene, attack, 0), lessThan(calm));

    // 右へ外れやすい手は、右へ曲がる球に不利で、左へ曲がる球に有利
    for (final s in scenes.where((s) => s.phase == Phase.tee)) {
      for (final o in s.options.where((o) => missSide(o) != 0)) {
        double p(Shape shape) => (make(flat(46, shape: shape))..wind = 0).percentOf(s, o, 0);
        expect(p(Shape.fade) < p(Shape.draw), missSide(o) == 1, reason: s.id);
      }
    }
    for (final trait in Trait.values) {
      final h = flat(46)..traits.add(trait);
      final u = make(h)..wind = 3;
      u.day = 2;
      final base = make(flat(46))
        ..wind = 3
        ..day = 2;
      var hit = 0;
      for (final s in scenes) {
        for (final o in s.options) {
          if (!u.applies(trait, s, o)) continue;
          hit++;
          final marks = <Mark>[];
          expect(u.percentOf(s, o, 5, marks: marks), greaterThan(base.percentOf(s, o, 5)));
          expect(marks.map((m) => m.text), contains(trait.label));
        }
      }
      // 首位にいないと効かないもの、大舞台だけのもの、朝に効くものは、ここでは出ない
      if (!const [Trait.coachRhythm, Trait.comeback, Trait.rebirth, Trait.bigWin, Trait.focusSense].contains(trait)) expect(hit, greaterThan(0), reason: trait.name);
    }
  });

  test('場面と文の表がそろっている', () {
    for (final s in scenes) {
      final first = s.role == Role.first;
      // 能力が全部同じなら、どの場面でも攻める手と守る手の損得が近い（球筋の分は、平均でならす）
      double percent(Option o) =>
          [for (final x in Shape.values) (Tournament(flat(46, shape: x), summerCup, random: Random(1))..wind = 1..form = 0).percentOf(s, o, 3)].reduce((a, b) => a + b) / Shape.values.length;
      final e = [for (final o in s.options) Tournament.expected(Choice(o, '', percent(o).clamp(8, 92).toDouble(), const []), first: first)];
      expect(e.reduce(max) - e.reduce(min), lessThan(.6), reason: '${s.id} $e');
      expect(sceneTexts[s.id]!.$2.length, s.options.length, reason: s.id);
      expect(s.options.any((o) => o.good <= -1), isTrue, reason: '${s.id} に縮める手がない');
      for (final a in s.options) {
        expect(a.good, lessThan(a.bad));
        for (final b in s.options) {
          if (a == b || a.ability != b.ability) continue;
          expect(a.good >= b.good && a.bad >= b.bad && a.base <= b.base, isFalse, reason: '${s.id} に選ぶ意味のない手がある');
        }
      }
    }
    expect(sceneTexts.keys.toSet(), scenes.map((s) => s.id).toSet());
    expect(abilityLabels.length, Ability.values.length);
    expect(traitTexts.length, Trait.values.length);
    expect(eventTexts.length + proEventTexts.length, events.length);
    expect(scenes.any((s) => s.role == Role.single && s.options.any((o) => o.good == -2)), isTrue);
    for (final r in Role.values) {
      expect(scenes.where((s) => s.role == r).length, greaterThanOrEqualTo(2), reason: r.name);
    }
    for (final h in Hero.roll(Random(3))) {
      expect(h.abilities.reduce((a, b) => a + b), closeTo(516, 4));
    }
  });
}
