import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/drill.dart';
import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/game/tactic.dart';

import 'readers.dart';
export 'readers.dart';

/// 練習が null なら、コーチの組み方（[Season.coachMenu]）。
typedef Plan = (Practice?, Event?, Effort) Function(Season);

/// コーチの組み方で予定を決める。
void coached(Season s, Event? e, [Effort f = Effort.normal]) {
  if (s.feat == null) s.aimFeat(s.noaRead ?? s.wishes.where(s.canFeat).firstOrNull);
  final goal = s.junior || e == null ? null : s.fairOf(e), sides = goal == null ? <Fair>[] : s.draft(s.slot, main: e, effort: f).where((x) => x != goal).toList();
  var menu = s.coachMenu(s.framesFor(e, [...sides, ?goal]));
  if (clever) menu = matched(s, menu);
  // 休み・特訓・噛み合う組には触らず、空いた枠だけ替える
  for (var i = 0, left = goal == null ? 0 : studies; i < menu.length && left > 0; i++) {
    final pair = i ~/ 2 * 2;
    if (menu[i].chosen || menu[i].tire < 0 || pair + 1 < menu.length && Combo.of(menu[pair], menu[pair + 1]) != null || s.flaw != null && menu[i].trains(s.flaw!)) continue;
    menu = [...menu]..[i] = Drill.study;
    left--;
  }
  s.plan(Practice.forehand, e, sides: goal == null ? null : sides, menu: menu);
}

/// 次に決める組み方を、噛み合う組み合わせに直すか。[careful] が立てる。
bool clever = false;

/// 毎回、対策練習に替える枠の数。
int studies = 0;

/// コーチの案を、疲れを増やさずに、噛み合う組み合わせへ差し替える。
List<Drill> matched(Season s, List<Drill> menu) {
  double worth(List<Drill> m) {
    final got = s.forecast(m).$1;
    return [for (final p in Pts.values) log(s.stock[p.index] + got[p.index] + 12)].reduce((a, b) => a + b);
  }

  final most = s.tireOf(menu) + 1;
  for (var i = 0; i + 1 < menu.length; i += 2) {
    if ({menu[i], menu[i + 1]}.any((d) => d == Drill.special || d.base == s.close?.$1) || s.flaw != null && (menu[i].trains(s.flaw!) || menu[i + 1].trains(s.flaw!))) continue;
    for (final c in Combo.values) {
      final next = [...menu]..setRange(i, i + 2, [c.first, c.then]);
      if ((s.flaw == null || s.themeOf(next) == Practice.flaw || s.themeOf(menu) != Practice.flaw) && s.tireOf(next) <= most && !tooHard(next) && worth(next) > worth(menu)) menu = next;
    }
  }
  return menu;
}

/// オフを過ごす。[want] があれば、札に出ている限りそれを選ぶ。
void winter(Season s, int seed, [Off? want]) {
  if (s.resting) s.spend(s.offers.contains(want) ? want! : s.offers[(seed + s.year) % 3]);
  if (s.talk case final t?) s.reply(t.replies.first);
}

/// 自分で戦った試合の数を返す。
int playYear(Season s, Plan plan, Reader pick, {bool say = true, Care care = Care.guard}) {
  var matches = 0, guard = 0;
  while (!s.finished) {
    expect(guard++ < 300, isTrue, reason: '1年が終わらない');
    s.cards.clear();
    if (s.run != null) {
      if (s.run!.over) {
        s.leave();
      } else {
        final m = s.newMatch();
        playBy(m, pick);
        matches++;
        s.play(m);
      }
    } else if (s.story != null) {
      s.answer(say);
    } else if (s.talk case final t?) {
      s.reply(t.replies[s.slot % t.replies.length]);
    } else if (s.seeking) {
      s.hire(Coach.values.lastWhere(s.partners.contains));
    } else if (s.out > 0) {
      s.plan(Practice.rest, null);
    } else if (s.needsCare) {
      s.decideCare(care);
    } else {
      clever = false;
      studies = 0;
      final (p, e, f) = plan(s);
      if (p == null) {
        coached(s, e, f);
      } else {
        s.plan(p == Practice.prepare && e == null ? Practice.running : p, e, effort: f);
      }
      s.autoSpend();
    }
    expect(s.money, greaterThanOrEqualTo(0));
    expect(s.fatigue, inInclusiveRange(0, 100));
    expect(s.form, inInclusiveRange(-2, 2));
  }
  return matches;
}

Iterable<Event> open(Season s) => s.stops.where((e) => s.canPay(e) && s.canEnter(e));

Event? pickEvent(Season s) {
  final fit = open(s).where((e) => s.money - e.cost > 700).toList()
    ..sort((a, b) {
      int v(Event e) =>
          s.style.on(e.surface) + (e.trait?.on(s.style) ?? 0) + (e.trait == Trait.home ? 3 : 0) + e.tier.index * 10 - (s.inMain(e) ? 0 : 13);
      return v(b) - v(a);
    });
  return fit.firstOrNull;
}

/// 練習はコーチの案を、噛み合う組み合わせに直す。1年目は合間の大会を1つ多くして点をかせぐ。
(Practice?, Event?, Effort) careful(Season s) {
  clever = true;
  // 育ちきるまでは、対策よりポイント
  studies = s.year > 3 ? 2 : 0;
  return (null, pickEvent(s), paceOf(s));
}

/// 足りないポイントの練習だけを続ける。
Practice growth(Season s) => const [Practice.serve, Practice.running, Practice.running, Practice.net, Practice.forehand, Practice.sparring][s.stock.indexOf(s.stock.reduce(min))];

Effort paceOf(Season s) => s.junior
    ? s.fatigue > 30 ? Effort.light : Effort.normal
    : s.year == 0 ? (s.fatigue < 24 ? Effort.light : Effort.normal) : Effort.normal;

(Practice, Event?, Effort) always(Season s, Practice p, [Effort e = Effort.normal]) => (p, pickEvent(s), e);

final ways = <String, (Plan, Reader)>{
  '考えて選ぶ': (careful, best),
  '作戦だけ適当': (careful, loose),
  '休むだけ': ((s) => always(s, Practice.rest), best),
  '備えるだけ': ((s) => always(s, Practice.prepare), best),
  '課題を無視': ((s) => (s.fatigue > 45 ? Practice.rest : growth(s), pickEvent(s), Effort.normal), best),
  '課題を直すだけ': ((s) => (s.flaw != null ? Practice.flaw : Practice.rest, pickEvent(s), Effort.normal), best),
  '試合に出るだけ': ((s) => (s.flaw != null ? Practice.flaw : growth(s), pickEvent(s), Effort.light), best),
  'ふつうだけ': ((s) => (null, pickEvent(s), Effort.normal), best),
  '鍛えるだけ': ((s) => (s.flaw != null ? Practice.flaw : growth(s), pickEvent(s), Effort.hard), best),
};

void main() {
  test('1年の数字：勝率は5割前後で、選び方で順位が変わる', () {
    final level = <String, double>{}, rate = <String, double>{};
    // 表を全部出してから確かめる
    final checks = <void Function()>[];
    for (final MapEntry(key: name, value: (plan, pick)) in ways.entries) {
      final years = [
        // 打ち方の差は小さいので、比べる2つは多めに回す
        for (var i = 0; i < (pick == best && name != '考えて選ぶ' ? 800 : 2400); i++)
          () {
            final s = Season(heroes[i % 4], coach: Coach.values[(i ~/ 4) % 4], goal: Goal.values[(i ~/ 16) % 4], random: Random(i));
            return (s, playYear(s, plan, pick));
          }(),
      ];
      final ranks = [for (final (s, _) in years) s.rank]..sort();
      double avg(num Function(Season, int) f) => years.map((y) => f(y.$1, y.$2)).fold(0.0, (a, b) => a + b) / years.length;
      double share(bool Function(Season) f) => years.where((y) => f(y.$1)).length / years.length;
      // 真ん中の1人の順位は、数人ぶんの偶然で入れ替わる。全員の順位を、倍率でならして比べる
      level[name] = exp(ranks.fold(0.0, (a, r) => a + log(r)) / ranks.length);
      final won = avg((s, _) => s.wins), lost = avg((s, _) => s.losses);
      rate[name] = won / (won + lost);
      // ignore: avoid_print
      print('$name: 順位 ${ranks[ranks.length ~/ 10]}/${ranks[ranks.length ~/ 2]}/${ranks[ranks.length * 9 ~/ 10]} 大会 ${avg((s, _) => s.events).toStringAsFixed(1)} '
          '${won.toStringAsFixed(1)}勝${lost.toStringAsFixed(1)}敗 勝率 ${(won / (won + lost) * 100).round()}% '
          '優勝 ${avg((s, _) => s.titles).toStringAsFixed(2)}（小 ${avg((s, _) => s.minorTitles).toStringAsFixed(2)}） '
          '残高 ${avg((s, _) => s.money).round()} 能力 ${avg((s, _) => s.hero.overall).toStringAsFixed(1)} '
          '自分の試合 ${avg((_, n) => n).toStringAsFixed(1)} 疲労 ${avg((s, _) => s.fatigue).round()} '
          'ライバル ${avg((s, _) => s.rivalWins).toStringAsFixed(1)}-${avg((s, _) => s.rivalLosses).toStringAsFixed(1)} 順位 ${avg((s, _) => s.rivalRank).round()} '
          '目標 ${(share((s) => s.goalMet) * 100).round()}% 離脱 ${avg((s, _) => s.timeline.where((t) => t.$2.ja.contains('離脱')).length).toStringAsFixed(2)} '
          '長期 ${avg((s, _) => s.timeline.where((t) => t.$2.ja.contains('大けが')).length).toStringAsFixed(2)} '
          '契約の話 ${(share((s) => s.offeredAt != Season.startRank) * 100).round()}% 決め技 ${avg((s, _) => s.signatures.length).toStringAsFixed(1)} できること ${avg((s, _) => s.skills.length).toStringAsFixed(1)}');
      if (name == '考えて選ぶ') {
        final events = avg((s, _) => s.events);
        checks.add(() {
          expect(won / (won + lost), inInclusiveRange(.45, .58), reason: '勝率5割前後');
          expect(events, inInclusiveRange(16, 23));
        });
        for (final h in Style.values) {
          final own = [for (final (s, _) in years) if (s.born == h) s.rank]..sort();
          // ignore: avoid_print
          print('  ${h.label.ja}: ${own[own.length ~/ 2]}位');
          checks.add(() => expect(own[own.length ~/ 2], inInclusiveRange(180, 390), reason: '${h.label.ja}だけ強すぎる・弱すぎる'));
        }
        for (final c in Coach.values.where((c) => c != Coach.elder)) {
          final own = [for (final (s, _) in years) if (s.coach == c) s.rank]..sort();
          // ignore: avoid_print
          print('  ${c.label.ja}: ${own[own.length ~/ 2]}位');
        }
        for (final g in Goal.values) {
          final own = [for (final (s, _) in years) if (s.goal == g) s];
          // ignore: avoid_print
          print('  目標 ${g.label.ja}: ${own.where((s) => s.goalMet).length * 100 ~/ own.length}%');
        }
      }
    }
    for (final c in checks) {
      c();
    }
    // ignore: avoid_print
    print('順位のならし ${level.map((k, v) => MapEntry(k, v.round()))}');
    // 打ち方の良し悪しは、1年目の順位では0.7%しか違わず、偶然に埋もれる（9600年で確かめた）。勝率で比べる
    expect(rate['考えて選ぶ'], greaterThan(rate['作戦だけ適当']!), reason: '打ち方を考えても勝てない');
    for (final other in ways.keys.where((k) => k != '考えて選ぶ' && k != '作戦だけ適当')) {
      // 800年ずつでは2%ほど偶然でぶれるので、その分は同じとみなす。一生での差は career_test が見る
      expect(level['考えて選ぶ'], lessThan(level[other]! * 1.02), reason: '「$other」が一番良い手になっている');
    }
  });

  test('人との場面：1年に5〜6回、同じ話は二度出ず、選び方で関係が変わる', () {
    final seen = <String, int>{};
    var count = 0, opened = 0, parted = 0, taught = 0, short = 0;
    for (var i = 0; i < 400; i++) {
      final s = Season(heroes[i % 4], coach: Coach.values[(i ~/ 4) % 4], random: Random(i));
      final way = ways.values.elementAt((i ~/ 16) % ways.length);
      playYear(s, way.$1, way.$2);
      for (final id in s.told) {
        seen[id] = (seen[id] ?? 0) + 1;
      }
      count += s.talkCount;
      if (s.talkCount < 4) short++;
      opened += s.open.length;
      parted += s.left.length + (s.newTrainer || s.trainerAway > 0 ? 1 : 0);
      taught += s.timeline.where((t) => t.$2.ja.contains('教わった')).length;
      expect(s.talkCount, lessThanOrEqualTo(s.talksAYear));
    }
    // ignore: avoid_print
    print('場面 ${count / 400}回、深まる ${opened / 400}、教わる ${taught / 400}、別れ ${parted / 400}、4回未満 $short 順位 $seen');
    expect(count / 400, inInclusiveRange(4.8, 6));
    expect({for (final t in talks) t.id}.difference(seen.keys.toSet()), isEmpty, reason: '一度も出ない場面');
    expect({for (final t in talks) t.id}.length, talks.length);
    expect([opened, parted, taught], everyElement(greaterThan(20)));
  });

  test('コーチと別れると、次の人を決めるまで進めず、同じ人は戻らない', () {
    final s = Season(heroes.first, coach: Coach.dante, random: Random(1))..talk = null;
    s.bonds[Who.coach.index] = -6;
    s.plan(Practice.rest, null);
    s.story = null;
    expect(s.talk!.id, 'dante_serious');
    s.reply(s.talk!.replies.last);
    expect((s.coach, s.seeking), (Coach.alone, true));
    expect(() => s.plan(Practice.rest, null), throwsStateError);
    expect(() => s.hire(Coach.dante), throwsStateError);
    s.hire(Coach.yuna);
    expect((s.coach, s.bondOf(Who.coach)), (Coach.yuna, 0));
    s.plan(Practice.rest, null);
  });

  test('お金が0でも仕事で立て直せる。出られない大会は選べない', () {
    final s = Season(heroes.first, random: Random(1))..money = 0;
    expect(s.stops.any(s.canPay), isFalse);
    expect(() => s.plan(Practice.rest, s.stops.first), throwsStateError);
    s.plan(Practice.rest, null);
    expect(s.money, Season.jobPay);
    s.money = 99999;
    expect(s.canEnter(peakOf(0)), isFalse, reason: '始めの順位では4大大会に出られない');
  });

  test('違和感は決めるまで進めず、休めば治る。離脱中は休むだけ', () {
    final s = Season(heroes.first, random: Random(1))..pain = Body.knee;
    expect(() => s.plan(Practice.serve, null), throwsStateError);
    s.decideCare(Care.rest);
    expect((s.pain, s.slot), (null, 1));
    s
      ..pain = Body.shoulder
      ..out = 2;
    expect(() => s.plan(Practice.serve, null), throwsStateError);
    s.plan(Practice.rest, null);
    expect((s.out, s.pain), (1, Body.shoulder));
    s.plan(Practice.rest, null);
    expect((s.out, s.pain), (0, null));
  });

  test('かばって出ると、その所を使う能力だけ下がる', () {
    final s = Season(heroes.first, random: Random(1))
      ..pain = Body.shoulder
      ..decideCare(Care.guard);
    s.plan(Practice.rest, s.stops.first);
    final m = s.newMatch();
    expect(m.hero[Ability.serve], s.abilities[Ability.serve.index] - 9);
    expect(m.hero[Ability.footwork], s.abilities[Ability.footwork.index]);
  });

  test('負けると課題が出て、取り組むと直って決め技を覚える', () {
    final s = Season(heroes.first, random: Random(3))
      ..flaw = Ability.backhand
      ..flawLeft = 5;
    final before = s.abilities[Ability.backhand.index];
    var times = 0;
    while (s.flaw != null) {
      s.plan(Practice.flaw, null);
      s.story = null;
      times++;
    }
    expect(times, inInclusiveRange(2, 5));
    expect(s.abilities[Ability.backhand.index], before + 7);
    expect(s.taught, contains(Shot.backFlash));
    expect(s.canFeat(Shot.backFlash), isTrue, reason: '越えた課題の技は、すぐ特訓できる');
    expect(() => s.plan(Practice.flaw, null), throwsStateError);
  });

  test('練習を重ねるとできることが増え、コーチで枝分かれする', () {
    Set<Skill> learn(Coach c) {
      final s = Season(heroes.first, coach: c, random: Random(1));
      while (s.skills.length < 2) {
        s.plan(Practice.forehand, null);
        s.story = null;
        s.slot = 0;
        s.fatigue = 0;
      }
      return s.skills;
    }

    expect(learn(Coach.dante), {Skill.forehandBold, Skill.forehandBold2});
    expect(learn(Coach.mira), {Skill.forehandClever, Skill.forehandClever2});
  });

  test('組み立ては2つから始まり、練習で覚えて得意になる。覚えていない手は試合で使えない', () {
    final s = Season.child(const Me(), heroes.first, random: Random(1))..talk = null;
    expect([for (final x in Scheme.values) if (s.knows(x)) x], Scheme.first(heroes.first.style));
    s.plan(Practice.running, null);
    final m = TennisMatch(heroes.first, Season(heroes.first).roster.rival(0).on(Surface.hard, const Say('', ''), 0), open: Scheme.first(Style.power));
    expect(() => m.sit(const Tactic(scheme: Scheme.net)), throwsStateError);
    m.sit(const Tactic(scheme: Scheme.grind));
    for (final x in Style.values) {
      expect({for (final y in Scheme.first(x)) ...y.beats}.length, 3);
    }

    final pro = Season(heroes.first, random: Random(1));
    expect(Scheme.values.every(pro.knows), isTrue);
    pro.craft[Scheme.net] = 0;
    var learned = 0, mastered = 0;
    for (var i = 0; i < 40 && !pro.polished(Scheme.net); i++) {
      while (pro.talk != null) {
        pro.reply(pro.talk!.replies.first);
      }
      if (pro.finished) break;
      if (pro.story != null || pro.needsCare || pro.out > 0 || pro.seeking) break;
      pro.fatigue = 0;
      pro.plan(Practice.net, null, effort: Effort.hard);
      if (pro.lesson?.scheme == Scheme.net) pro.lesson!.mastered ? mastered++ : learned++;
    }
    expect(learned, 1);
    expect(mastered, lessThanOrEqualTo(1));
    final old = pro.toJson()..remove('craft');
    expect(Scheme.values.every(Season.fromJson(old).knows), isTrue, reason: '前の保存では、全部使えるまま');
    expect(Season.fromJson(pro.toJson()).craft, pro.craft);
  });

  test('自分で戦った相手のことは手帳に残り、ノアは前の試合の手に備えてくる', () {
    final s = Season(heroes.first, random: Random(3));
    final fought = <TennisMatch>{};
    playYear(s, careful, (m) {
      fought.add(m);
      return best(m);
    });
    final before = fought.last;
    expect(s.notes[before.opponent.id], before.lesson);
    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.notes, s.notes);
    expect(back.noaSaw, s.noaSaw);

    var ready = 0;
    for (var i = 0; i < 300; i++) {
      final m = TennisMatch(heroes.first, s.roster.rival(0).on(Surface.hard, const Say('', ''), 0), random: Random(i), studied: Scheme.attack);
      if (Scheme.attack.beaters.contains(m.foePlan)) ready++;
      expect(m.tip, isNull);
      expect(Scheme.attack.beaters.every(m.advice!.beats.contains), isTrue, reason: '備えの裏をかく手が、必ず1つある');
    }
    expect(ready, greaterThan(210));
    final known = TennisMatch(heroes.first, before.opponent, coach: Coach.alone, note: before.lesson);
    expect((known.rumor, known.tip), (before.opponent.weak, before.opponent.usual));
    for (final x in Scheme.values) {
      expect(Scheme.values.where((y) => x.beaters.every(y.beats.contains)).length, 1);
    }
  });

  test('試合の途中で閉じても、最後に決めた所から同じ試合が続く', () {
    final s = Season(heroes.first, random: Random(3));
    var stopped = 0;
    playYear(s, careful, (m) {
      // 決めるたびに、保存から作り直した試合と見比べる
      if (m.moves.isNotEmpty) {
        final again = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).newMatch();
        expect(again.moves, m.moves);
        for (var p = again.drawPoint(); p != null; p = again.drawPoint()) {
          again.settle(p);
        }
        expect((again.scoreText, again.pointText, again.foePlan, again.bench), (m.scoreText, m.pointText, m.foePlan, m.bench));
        expect(again.fatigue, closeTo(m.fatigue, 1e-9));
        stopped++;
      }
      return best(m);
    });
    expect(stopped, greaterThan(10));
    expect(s.live, isNull);
  });

  test('練習のあとのひとことは、続けて同じにならない', () {
    for (final c in Coach.values) {
      for (final d in Day.values) {
        for (final p in Practice.values.where((p) => p != Practice.rest)) {
          final said = {for (var i = -6; i < 0; i++) wordOf(c, d, p, i).ja};
          expect(said.length, 3, reason: '${c.name} ${d.name} ${p.name}');
        }
      }
      for (final a in Ability.values) {
        expect({for (var i = 0; i < 5; i++) wordOf(c, Day.plain, Practice.flaw, i, a).ja}.length, 5);
      }
    }
  });

  test('課題を越えると、しばらく次の課題は付かない。練習の半分以上は自分で選べる', () {
    var flaws = 0, all = 0;
    for (var i = 0; i < 40; i++) {
      final s = Season(heroes[i % 4], coach: Coach.mira, goal: Goal.title, random: Random(i));
      Ability? before;
      int? fixed;
      playYear(s, (s) {
        if (before != null && s.flaw == null) fixed = s.now;
        if (s.flaw != null && before == null && fixed != null) expect(s.now - fixed!, greaterThanOrEqualTo(3));
        before = s.flaw;
        all++;
        if (s.lesson?.practice == Practice.flaw) flaws++;
        return careful(s);
      }, best);
    }
    // ignore: avoid_print
    print('練習のうち課題 $flaws / $all');
    expect(flaws / all, lessThan(.5));
  });

  test('もうすぐ覚える練習は、続けると本当に覚える', () {
    final s = Season(heroes.first, random: Random(1))..talk = null;
    expect(s.close, isNull);
    s.craft[Scheme.net] = 50;
    expect(s.close, (Practice.net, Scheme.net.label));
    for (var n = 0; n < 10 && !s.polished(Scheme.net); n++) {
      s
        ..plan(s.close!.$1, null)
        ..story = null
        ..talk = null
        ..slot = 0
        ..fatigue = 0;
    }
    expect(s.polished(Scheme.net), isTrue);
    expect(s.close?.$2, isNot(Scheme.net.label));
  });

  test('先生が手をすすめるのは、人生で最初に自分で戦う試合だけ', () {
    final s = Season.eve(const Me(), childOf(Spark.racket, Hand.right, Surface.hard), random: Random(1))..turnPro(Coach.alone, Goal.top300);
    final seen = <TennisMatch>{};
    playYear(s, careful, (m) {
      seen.add(m);
      return best(m);
    });
    expect([for (final m in seen) m.novice].indexed.every((e) => e.$2 == (e.$1 == 0)), isTrue);
    expect(seen.length, greaterThan(1));
  });

  test('勝てる手が無くて負けると、次に覚えたい手が残り、覚えると消える', () {
    var lost = 0;
    for (var i = 0; i < 60; i++) {
      final s = Season.eve(const Me(), childOf(Spark.values[i % 3], Hand.values[i ~/ 3 % 3], Surface.values[i % 3]), random: Random(i))..turnPro(Coach.alone, Goal.top300);
      TennisMatch? m;
      var seen = false;
      playYear(s, (s) {
        if (s.wanted case (final foe, final mine)?) {
          seen = true;
          expect(mine.beats, contains(foe));
          expect(foe.beaters.any(s.knows), isFalse);
          expect(Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).wanted, (foe, mine));
        }
        return careful(s);
      }, (x) => best(m = x));
      if (seen) lost++;
      expect(m!.missing == null || m!.winner == Side.foe, isTrue);
    }
    // ignore: avoid_print
    print('プロ1年目に、覚えたい手が出た人 $lost / 60');
    expect(lost, greaterThan(5));
  });

  test('ノアは負け続けるほど強くなって戻り、勝つと静まる。保存しても残る', () {
    final s = Season(heroes[0], random: Random(1))..noaFire = 4;
    expect(Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).noaFire, 4);
    expect(s.roster.rival(40, 4 * Season.firePower).level, s.roster.rival(40).level + 6);
    // 勝ち負けのどちらでも、決まりどおりに動く
    var met = 0;
    for (var i = 0; i < 40 && met < 12; i++) {
      final t = Season(heroes[i % 4], random: Random(i));
      var fire = 0, w = 0, l = 0;
      while (!t.finished) {
        t.cards.clear();
        if (t.run != null) {
          t.run!.over ? t.leave() : t.skip();
          if (t.rivalWins + t.rivalLosses == w + l + 1) {
            fire = t.rivalWins > w ? min(Season.fireMost, fire + 1) : fire ~/ 2;
            expect(t.noaFire, fire);
            met++;
          }
          (w, l) = (t.rivalWins, t.rivalLosses);
          fire = t.noaFire;
        } else if (t.story != null) {
          t.answer(true);
        } else if (t.talk case final k?) {
          t.reply(k.replies.first);
        } else if (t.needsCare) {
          t.decideCare(Care.guard);
        } else if (t.out > 0) {
          t.plan(Practice.rest, null);
        } else {
          t.plan(Practice.rest, pickEvent(t));
        }
      }
    }
    expect(met, greaterThan(5));
  });

  test('週の並び：過ごし方で合間の大会の数が変わり、過ぎた回は保存しても残る', () {
    for (var i = 0; i < calendar.length; i++) {
      for (final e in Effort.values) {
        for (final last in [Week.event, Week.work]) {
          for (final resting in [false, true]) {
            final s = Season(heroes.first, random: Random(2))..slot = i;
            final picks = last == Week.work ? <Fair>[] : resting ? [s.draft(i).last] : s.draft(i, effort: e);
            final w = s.weeksAt(i, practice: resting ? Practice.rest : null, picks: picks);
            expect(w.length, weeksIn[i]);
            expect(w.contains(Week.train), !resting);
            expect(w.where((x) => x == last).length, picks.isEmpty ? 1 : picks.last.weeks);
            expect(w.where((x) => x == Week.side).length, resting || last != Week.event ? 0 : sidesAt(i, e));
          }
        }
      }
    }
    expect(weeksIn.reduce((a, b) => a + b) + offWeeks, 52);
    for (final e in Effort.values) {
      final s = Season(heroes.first, random: Random(2));
      final plan = s.weeksAt(0, picks: s.draft(0, main: s.stops.first, effort: e)), before = s.events;
      s.plan(Practice.serve, s.stops.first, effort: e);
      expect(s.events - before - 1, sidesAt(0, e));
      expect(Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).laid[0]!.where((w) => w != Week.train), plan.where((w) => w != Week.train && w != Week.rest));
    }
  });

  test('予定：1週に1大会で、案は必ず組め、差し替えと保存ができる', () {
    Season back(Season s) => Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    for (final home in Surface.values) {
      for (var i = 0; i < calendar.length; i++) {
        final all = fairsAt(i, home);
        expect([for (final f in all.take(calendar[i].$2.length)) f.event.title.ja], [for (final e in calendar[i].$2) e.title.ja]);
        expect({for (final f in all) f.event.title.ja}.length, all.length, reason: '同じ名前の大会がある');
        for (final f in all) {
          expect(f.end, lessThanOrEqualTo(weeksIn[i]));
          if (f.event.tier == Tier.slam) expect(f.weeks, 2);
        }
      }
    }
    // 1000 は年に9つ
    expect([for (var i = 0; i < calendar.length; i++) ...fairsAt(i, Surface.hard)].where((f) => f.event.tier == Tier.t1000).length, 9);
    for (final points in [20, 200, 600, 1000, 1800, 4000, 9000]) {
      for (var i = 0; i < calendar.length; i++) {
        for (final e in Effort.values) {
          final s = Season(heroes.first, random: Random(points + i))
            ..slot = i
            ..results = [(i - 5, points)]
            ..money = 90000;
          for (final main in s.stops.where(s.canEnter)) {
            final picks = s.draft(i, main: main, effort: e);
            expect(picks.last.event, main);
            for (final (n, f) in picks.indexed) {
              if (n > 0) expect(f.at, greaterThanOrEqualTo(picks[n - 1].end));
            }
          }
          final main = s.advised(i);
          s.plan(Practice.serve, main, effort: e);
          if (main != null) expect(s.run!.event, main);
          expect(back(s).run?.event, s.run?.event);
        }
      }
    }
    // 毎週の下の段から選び直す。予選から出る大会を入れると、あとの大会は外れる
    final s = Season(heroes.first, random: Random(4))..slot = 1;
    Fair at(int week, Tier t) => s.fairs(1).firstWhere((f) => f.at == week && f.event.tier == t);
    final swap = at(0, Tier.futures), picks = s.pick(s.draft(1), swap);
    expect(picks.first, swap);
    final was = s.results;
    s.results = [(-1, 30)];
    expect(s.sideOpen(at(2, Tier.challenger).event), isFalse);
    expect(s.pick(picks, at(2, Tier.challenger)).last, at(2, Tier.challenger));
    s.results = was;
    s.plan(Practice.serve, picks.last.event, sides: picks.take(picks.length - 1).toList());
    expect(s.log.first.title.ja, swap.event.title.ja);
    while (!s.run!.over) {
      s.play(s.newMatch()..playOut());
    }
    s.leave();
    expect((s.log.length, back(s).log.length), (picks.length, picks.length));
    s.year++;
    expect(s.lastTime(swap.event)!.points, s.log.first.points);
  });

  test('噛み合わなかった練習に続けて取り組むと、必ず越えられる', () {
    final s = Season(heroes.first, random: Random(1))..stuck = Practice.serve;
    s.plan(Practice.serve, null);
    expect((s.lesson!.day, s.stuck), (Day.through, null));
    s
      ..story = null
      ..stuck = Practice.serve;
    s.plan(Practice.net, null);
    expect(s.lesson!.day, isNot(Day.through));
  });

  test('才能は必ず2つあり、始めの型で出やすさが変わる', () {
    var serve = 0, footwork = 0;
    for (var i = 0; i < 400; i++) {
      final s = Season(heroes.first, random: Random(i));
      expect(s.talents.where((t) => t == Talent.gift).length, 2);
      if (s.talents[Ability.serve.index] == Talent.gift) serve++;
      if (s.talents[Ability.footwork.index] == Talent.gift) footwork++;
    }
    expect(serve, greaterThan(footwork * 2));
  });

  test('同じ相手に何度も当たり、見抜いた癖を覚えている', () {
    var again = 0, met = 0;
    for (var i = 0; i < 100; i++) {
      final s = Season(heroes[i % 4], random: Random(i));
      playYear(s, careful, best);
      met += s.met.length;
      again += s.met.values.where((r) => r.$1 + r.$2 > 1).length;
    }
    // ignore: avoid_print
    print('1年に当たる人 ${met / 100}、2回以上 ${again / 100}');
    expect(again / 100, greaterThan(1.5));
  });

  test('町の思い出：初勝利・優勝・苦い負けが残り、次に来たときに効く', () {
    final kinds = {for (final m in Memory.values) m: 0};
    var back = 0, noa = 0;
    for (var i = 0; i < 300; i++) {
      final s = Season(heroes[i % 4], random: Random(i));
      playYear(s, (s) {
        for (final e in s.stops) {
          final why = s.reasonsFor(e);
          expect(why.length, inInclusiveRange(1, 2));
          if (e == s.noaAt) expect(why.first.ja, s.noaFire >= 2 ? 'ノアが、借りを返しに来る' : 'ノアが出る');
          if (s.marks[e.town] case final m?) {
            expect(why.map((w) => w.ja), contains(m.label(s.now).ja));
            back++;
          }
        }
        if (s.noaAt != null) noa++;
        return careful(s);
      }, best);
      for (final m in s.marks.values) {
        kinds[m.kind] = kinds[m.kind]! + 1;
      }
      expect(s.marks.values.where((m) => m.kind == Memory.title).length, lessThanOrEqualTo(s.titles));
      if (s.firsts.contains(First.win)) expect(s.marks.values.any((m) => m.loved), isTrue);
    }
    // ignore: avoid_print
    print('町の思い出 $kinds、思い出の町がまた出る ${back / 300}、ノアが出る回 ${noa / 300} 勝率');
    expect(kinds.values.every((n) => n > 0), isTrue);
    expect(back / 300, greaterThan(.5));
  });

  test('お金の使い道は、強さを変えず、景色と写真だけを変える', () {
    for (final buy in [Story.gift, Story.club, Story.kids, Story.own]) {
      final s = Season(heroes.first, random: Random(1))
        ..talk = null
        ..money = 40000
        ..story = buy;
      final before = [...s.abilities], fatigue = s.fatigue;
      s.answer(true);
      expect(s.money, 40000 - buy.cost);
      expect(s.abilities, before);
      expect(s.fatigue, fatigue);
      expect(s.moments.single.kind.name, buy.name);
      expect(s.base, switch (buy) { Story.club => 1, Story.own => 2, _ => 0 });
    }
  });

  test('年末は写真がちょうど3枚。テレビは年に2回まで。約束した人と回ると写真に残る', () {
    var trips = 0, most = 0;
    for (var seed = 0; seed < 200; seed++) {
      final s = Season(heroes[seed % 4], coach: Coach.mira, random: Random(seed))
        ..promises = {Who.coach}
        ..results = [(-1, seed.isEven ? 0 : 900)];
      final seen = <int>{};
      while (!s.finished) {
        if (s.tv case final t?) {
          expect(slamAt(t), isTrue);
          seen.add(t);
          s.tv = null;
        }
        if (s.run != null) {
          s.run!.over ? s.leave() : s.skip();
        } else if (s.story != null) {
          s.answer(true);
        } else if (s.talk case final t?) {
          s.reply(t.replies.first);
        } else if (s.seeking) {
          s.hire(Coach.values.firstWhere((c) => !s.left.contains(c)));
        } else if (s.out > 0) {
          s.plan(Practice.rest, null);
        } else if (s.needsCare) {
          s.decideCare(Care.rest);
        } else {
          final able = open(s), e = able.where((e) => s.coachCan(e) && s.canPay(e, coach: true)).firstOrNull;
          s.plan(Practice.serve, e ?? able.firstOrNull, withCoach: e != null);
        }
      }
      expect(seen.length, lessThanOrEqualTo(2));
      most = max(most, seen.length);
      expect(s.album.length, 3);
      expect({for (final p in s.album) p.kind}.length, 3);
      if (s.firsts.contains(First.journey)) {
        trips++;
        expect(s.promises, isNot(contains(Who.coach)));
      }
      winter(s, trips);
      s.settle(Aim.wall, Coach.values.firstWhere((c) => !s.left.contains(c)));
      final text = jsonEncode(s.toJson());
      expect(jsonEncode(Season.fromJson(jsonDecode(text) as Map<String, dynamic>).toJson()), text);
    }
    expect((most, trips > 0), (2, true));
  });

  test('保存して読み直しても、どの場面でも同じ', () {
    for (var seed = 0; seed < 80; seed++) {
      final s = Season(heroes[seed % 4], coach: Coach.values[seed % 4], goal: Goal.values[seed % 4], random: Random(seed));
      for (var step = 0; step < seed && !s.finished; step++) {
        if (s.run != null) {
          s.run!.over ? s.leave() : s.skip();
        } else if (s.story != null) {
          s.answer(true);
        } else if (s.talk case final t?) {
          s.reply(t.replies[seed % t.replies.length]);
        } else if (s.seeking) {
          s.hire(Coach.values.firstWhere((c) => !s.left.contains(c)));
        } else if (s.out > 0) {
          s.plan(Practice.rest, null);
        } else if (s.needsCare) {
          s.decideCare(Care.values[seed % 3]);
        } else {
          s.plan(Practice.serve, open(s).firstOrNull);
        }
      }
      final text = jsonEncode(s.toJson());
      final back = Season.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(jsonEncode(back.toJson()), text);
      expect(back.rank, s.rank);
      if (s.run != null && !s.run!.over) {
        expect(back.opponent.player.name.ja, s.opponent.player.name.ja);
        expect(back.opponent.player.abilities, s.opponent.player.abilities);
        expect(back.knownHabits, s.knownHabits);
      }
    }
  });

  test('順位は点が増えるほど上がり、始めは412位。壁までの点が合う', () {
    final s = Season(heroes.first);
    expect(s.rank, Season.startRank);
    for (var p = 1; p < 11000; p++) {
      expect(rankOf(p), lessThanOrEqualTo(rankOf(p - 1)));
    }
    expect(rankOf(11000), 1);
    final wall = Wall.next(s.rank)!, gap = wall.gap(s.points);
    expect(wall, Wall.challengerMain);
    expect(rankOf(s.points + gap), lessThanOrEqualTo(wall.rank));
    expect(rankOf(s.points + gap - 1), greaterThan(wall.rank));
  });

  test('点と賞金の表は、勝つ数だけそろっている', () {
    for (final t in Tier.values) {
      expect(t.points.length, t.main.length + 1);
      expect(t.prizes.length, t.main.length + 1);
    }
    for (final (_, events) in calendar) {
      expect([for (final e in events) e.tier].take(2), [Tier.futures, Tier.challenger]);
      expect(events[2].tier, anyOf(Tier.slam, Tier.t1000));
      expect([for (final e in events) e.tier].skip(3).take(2), [Tier.t250, Tier.t500]);
      expect(events.first.cost, lessThan(events[1].cost));
    }
    expect({for (final (_, e) in calendar) ...e.map((x) => x.title.ja)}.length, 46);
  });

  test('最終戦は、総当たりで1つ負けても続き、2勝で準決勝へ。点は上乗せされる', () {
    var through = 0, out = 0;
    for (var i = 0; i < 60; i++) {
      final s = Season(heroes.first, random: Random(i))
        ..talk = null
        ..slot = calendar.length - 1
        ..money = 99999
        ..results = [for (var k = 0; k < 8; k++) (k, 700)];
      for (final a in Ability.values) {
        s.abilities[a.index] = 88;
      }
      expect(s.finalEight, isTrue);
      final e = s.stops.last, before = s.points;
      expect((e.tier, s.inMain(e)), (Tier.finals, true));
      s.plan(Practice.rest, e);
      while (!s.run!.over) {
        s.skip();
      }
      final r = s.run!;
      if (r.played.length == 3) {
        out++;
        expect(r.groupWins, lessThan(2));
        expect('${r.outAt}', '総当たり');
      } else {
        through++;
        expect(r.groupWins, greaterThanOrEqualTo(2));
      }
      expect(s.points, before + r.points);
      expect(Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).points, s.points);
    }
    expect([through, out], everyElement(greaterThan(5)));
  });

  test('義務の大会を休むと0点の枠が1年残る。けがの前の順位ではシードも義務も付かない', () {
    final s = Season(heroes.first, random: Random(1))
      ..talk = null
      ..money = 99999
      ..results = [for (var k = -8; k < 10; k++) (k.clamp(-8, -1), 60)];
    final before = s.points;
    expect((s.rank <= 100, s.mustPlay(peakOf(0))), (true, true));
    s.plan(Practice.rest, null);
    expect(s.missed, [0]);
    expect(s.points, before - 60);
    final back = Season(heroes.first)
      ..protectedLeft = 4
      ..protectedRank = 20;
    expect((back.inMain(peakOf(0)), back.mustPlay(peakOf(0))), (true, false));
  });

  test('予選の最後で負けても、欠場があれば本戦へ繰り上がる', () {
    var lucky = 0, lost = 0;
    for (var i = 0; i < 400; i++) {
      final s = Season(heroes.first, random: Random(i))
        ..talk = null
        ..money = 99999
        ..results = [(-1, 270)];
      final e = s.stops.firstWhere((e) => e.tier == Tier.t250);
      expect((s.canEnter(e), s.inMain(e)), (true, false));
      s.plan(Practice.rest, e);
      while (!s.run!.over) {
        s.skip();
      }
      final r = s.run!;
      if (r.lucky) {
        lucky++;
        expect((r.played[1].won, r.played.length > 2, s.learned.contains(Rule.lucky)), (false, true, true));
      } else if (r.missedMain && r.played.length == 2) {
        lost++;
        expect(r.points, 7);
      }
    }
    expect(lucky, greaterThan(10));
    expect(lost, greaterThan(lucky));
  });

  test('癖はどれも、勝負どころの打ち方で突ける', () {
    final all = [
      for (final s in Scheme.values)
        for (final a in Target.values)
          for (final n in [0, 1, 2]) Tactic(scheme: s, aim: a, serve: n, ret: n),
    ];
    for (final h in Habit.values) {
      expect(all.where((t) => t.hits(h, serving: true) || t.hits(h, serving: false)).length, inInclusiveRange(1, all.length ~/ 2));
    }
  });
}
