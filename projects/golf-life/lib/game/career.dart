import 'dart:collection';
import 'dart:math';

import '../text.dart';
import 'data.dart';
import 'scenes.dart';
import 'tournament.dart';

/// 試合の負けから出る課題。3回向き合うと乗り越える。
class Issue {
  Issue(this.ability);
  static const goal = 3;
  final Ability ability;
  int progress = 0;
}

/// 今月の練習。能力・課題・特性のどれか1つ。
sealed class Practice {
  const Practice();
}

class TrainAbility extends Practice {
  const TrainAbility(this.ability);
  final Ability ability;
}

class FaceIssue extends Practice {
  const FaceIssue(this.issue);
  final Issue issue;
}

class LearnTrait extends Practice {
  const LearnTrait(this.trait);
  final Trait trait;
}

/// 今月の過ごし方。
enum Spend {
  rest,
  rival,
  coach,
  father;

  String get label => spendTexts[index].$1;
  String get note => spendTexts[index].$2;
}

/// 1枚の場面。文を読んで進むか、[options] から選ぶ。
class Beat {
  Beat(this.title, this.text, this.art, {this.gains = const [], this.options = const [], this.onPick});
  final String title, text, art;
  final List<String> gains;
  final List<String> options;
  final void Function(int)? onPick;
}

/// 出た大会の記録。
class Record {
  Record(this.event, this.month, this.rank, this.score, this.rivalRank);
  final Event event;
  final int month, rank, score, rivalRank;
}

/// 高校1年の4月から3月まで。画面は、[beats] → [tournament] → 月の選択、の順に見せる。
class Career {
  Career(this.hero, {Random? random}) : _rng = random ?? Random() {
    start = [...hero.abilities];
    beats.add(Beat(openingTitle, openingText(hero.name), 'spring'));
  }

  static const months = 12;
  static const maxIssues = 2, maxPrep = 3, bondToTeach = 4, trainMonths = 2;

  final Hero hero;
  final Random _rng;
  late final List<int> start;

  /// 0が4月、11が3月。
  int month = 0;
  int fatigue = 0, prep = 0;
  final List<Issue> issues = [];
  final Map<Trait, int> training = {};
  final Map<Spend, int> bond = {for (final s in Spend.values) s: 0};

  /// 正なら友、負なら宿敵へ寄る。
  int friendship = 0;
  bool rivalHurt = false, qualified = false, over = false;
  final List<Record> records = [];
  final Queue<Beat> beats = Queue();
  Tournament? tournament;

  /// いちばんきびしい所で決めた一打。
  Decision? bestShot;
  String bestShotEvent = '';
  final Map<Trait, int> _deeds = {};
  Issue? overcame;

  int get calendarMonth => (month + 3) % 12 + 1;
  String get season => const ['spring', 'spring', 'summer', 'summer', 'summer', 'autumn', 'autumn', 'autumn', 'winter', 'winter', 'winter', 'spring'][month];

  Event? eventIn(int m) => switch (m) {
        1 => springMeet,
        3 => summerCup,
        5 => autumnCup,
        7 => qualifier,
        11 => qualified ? nationalCup : prefectureCup,
        _ => null,
      };

  /// 次の大会と、あと何か月か。
  (Event, int) get next {
    for (var m = month;; m++) {
      final e = eventIn(m);
      if (e != null) return (e, m - month);
    }
  }

  List<Trait> get learnable => [
        for (final t in Trait.values)
          if (t.source == TraitSource.practice && !hero.traits.contains(t)) t,
      ];

  int gainFor(Ability a) => max(1, (hero[a] < 48 ? 5 : hero[a] < 58 ? 4 : 3) - (fatigue >= 5 ? 2 : 0) + (month == 4 ? 2 : 0));

  /// 1か月を過ごす。結果は [beats] に入り、大会があれば続けて始まる。
  void playMonth(Practice practice, Spend spend) {
    if (over || beats.isNotEmpty || tournament != null) throw StateError('the month is not ready');
    _practice(practice);
    _spend(spend);
    if (month == 9) _rivalInjury();
    // 体の成長。3か月ごとに全部が少し伸びる
    if (month % 3 == 2) {
      for (final a in Ability.values) {
        hero.grow(a, 1);
      }
    }
    final e = eventIn(month);
    if (e == null) {
      month++;
      return;
    }
    beats.add(Beat(e.name, eventIntro(e.note, prep, month == 11, qualified), e.art));
    tournament = Tournament(hero, e, random: Random(_rng.nextInt(1 << 31)), prep: prep, fatigue: fatigue, rivalForm: month / 3 - (rivalHurt && month == 11 ? 3 : 0));
    if (e.kind == EventKind.brief) {
      tournament!.playOut();
      finishTournament();
    }
  }

  void _practice(Practice p) {
    switch (p) {
      case TrainAbility(:final ability):
        final by = gainFor(ability);
        hero.grow(ability, by);
        final ready = next.$1.demands.contains(ability) && prep < maxPrep;
        if (ready) prep++;
        beats.add(Beat(practiceTitle(ability.label), practiceText(ability.index), season,
            gains: [grewText(ability.label, by), if (ready) prepText, if (fatigue >= 5) tiredText]));
      case FaceIssue(:final issue):
        issue.progress++;
        hero.grow(issue.ability, 2);
        if (issue.progress >= Issue.goal) {
          _overcome(issue);
        } else {
          beats.add(Beat(issueTitle(issue.ability.label), issueSteps[issue.progress - 1], 'dawn', gains: [grewText(issue.ability.label, 2)]));
        }
      case LearnTrait(:final trait):
        final n = training[trait] = (training[trait] ?? 0) + 1;
        if (n >= trainMonths) {
          beats.add(Beat(trait.label, traitLearned(trait.label), 'dawn'));
          offer(trait);
        } else {
          beats.add(Beat(trait.label, traitHalf(trait.label), 'dawn'));
        }
    }
    fatigue++;
  }

  void _overcome(Issue issue) {
    issues.remove(issue);
    final t = Trait.forAbility(issue.ability), has = hero.traits.contains(t);
    beats.add(Beat(overcameTitle, overcameText(issue.ability.label), 'dawn',
        options: [overcameGrow(issue.ability.label), if (!has) overcameTrait(t.label, t.note)], onPick: (i) {
      if (i == 0) {
        hero.grow(issue.ability, 7);
      } else {
        offer(t, now: true);
      }
    }));
  }

  void _spend(Spend s) {
    final n = bond[s] = bond[s]! + 1;
    switch (s) {
      case Spend.rest:
        fatigue = max(0, fatigue - 4);
        final text = restTexts[(n - 1) % restTexts.length], b = beats.lastOrNull;
        if (b == null || b.options.isNotEmpty) {
          beats.add(Beat(s.label, text, season, gains: [restedText]));
        } else {
          // 同じ絵を続けて見せないように、練習の場面にまとめる
          beats
            ..removeLast()
            ..add(Beat(b.title, '${b.text}\n\n$text', b.art, gains: [...b.gains.where((g) => g != tiredText), restedText], onPick: b.onPick));
        }
      case Spend.rival:
        hero.grow(Ability.mental, 2);
        final (text, warm, rough) = rivalTexts[min(n, rivalTexts.length) - 1];
        beats.add(Beat(rivalName, text, 'walk',
            gains: [grewText(Ability.mental.label, 2)], options: [warm, rough], onPick: (k) => friendship += k == 0 ? 1 : -1));
        if (n == bondToTeach) {
          // 直前の答えで友か宿敵かが決まるので、選び終えてから渡す
          beats.add(Beat(rivalName, rivalTeach, 'walk', options: [rivalTeachAsk], onPick: (_) => offer(friendship >= 0 ? Trait.easyWalk : Trait.rivalFire, now: true)));
        }
      case Spend.coach:
        final weak = next.$1.demands.reduce((a, b) => hero[a] <= hero[b] ? a : b);
        hero.grow(weak, 2);
        beats.add(Beat(coachName, coachTexts[min(n, coachTexts.length) - 1], 'lesson', gains: [grewText(weak.label, 2)]));
        if (n == bondToTeach) offer(Trait.coachRhythm);
      case Spend.father:
        fatigue = max(0, fatigue - 2);
        beats.add(Beat(fatherName, fatherTexts[min(n, fatherTexts.length) - 1], 'home', gains: [restedText]));
        if (n == bondToTeach) offer(Trait.fatherLine);
    }
  }

  void _rivalInjury() {
    beats.add(Beat(rivalName, injuryText, 'winter', options: injuryOptions, onPick: (k) {
      rivalHurt = k == 1;
      friendship += k == 0 ? 2 : 0;
      beats.addFirst(Beat(rivalName, injuryAfter[k], k == 0 ? 'walk' : 'winter'));
    }));
  }

  /// 特性を受け取る。6つ持っているときは、手放すものを選ぶ。
  /// [now] は、場面で選んだ直後に見せるとき。
  void offer(Trait t, {bool now = false}) {
    if (hero.traits.contains(t)) return;
    void show(Beat b) => now ? beats.addFirst(b) : beats.add(b);
    if (hero.traits.length < Hero.maxTraits) {
      hero.traits.add(t);
      show(Beat(traitGot(t.label), t.note, 'spring'));
      return;
    }
    show(Beat(traitGot(t.label), traitFull(t.note), 'spring', options: [for (final o in hero.traits) dropTrait(o.label), dropTrait(t.label)], onPick: (i) {
      if (i < hero.traits.length) hero.traits[i] = t;
    }));
  }

  /// 場面を1つ読み終える。
  void advance([int? pick]) {
    final b = beats.removeFirst();
    if (b.options.isNotEmpty) b.onPick!(pick!);
  }

  /// 大会が終わったあと。課題・経験の特性・記録をまとめて、次の月へ。
  void finishTournament() {
    final t = tournament!;
    if (t.outcome == null) throw StateError('the event is still going');
    tournament = null;
    final rank = t.finalRank, e = t.event;
    records.add(Record(e, month, rank, t.me.total, t.rankOf(t.rival)));
    if (e == qualifier) qualified = rank <= qualifyPlace;
    if (e.kind == EventKind.brief) {
      beats.add(Beat(briefTitle(e.name, rank), briefText(rank, t.rankOf(t.rival)), rank <= 3 ? 'win' : rank > 15 ? 'bench' : e.art,
          gains: [if (e == qualifier) qualified ? qualifiedText : notQualifiedText]));
    }

    // 使った力が少し伸びる
    final used = {for (final d in t.decisions) if (d.succeeded) d.choice.option.ability};
    for (final a in used) {
      hero.grow(a, 1);
    }
    for (final d in t.decisions) {
      if (!d.succeeded) continue;
      if (bestShot == null || d.percent < bestShot!.percent) {
        bestShot = d;
        bestShotEvent = e.name;
      }
      void deed(Trait x) => _deeds[x] = (_deeds[x] ?? 0) + 1;
      if (d.wind >= 2) deed(Trait.windproof);
      if (d.moment.scene.role == Role.trouble) deed(Trait.recovery);
      if (d.day == Tournament.days && d.gap > 0 && d.choice.option.good < 0) deed(Trait.comeback);
      if (d.day == Tournament.days && d.gap <= 0) deed(Trait.holdLead);
    }
    // 1つの大会で身につくのは1つまで
    for (final (x, need) in const [(Trait.holdLead, 3), (Trait.comeback, 4), (Trait.recovery, 4), (Trait.windproof, 5)]) {
      if ((_deeds[x] ?? 0) >= need && !hero.traits.contains(x)) {
        beats.add(Beat(deedTitle, deedTexts[x.index], 'dawn'));
        offer(x);
        break;
      }
    }

    prep = 0;
    fatigue++;
    if (month == months - 1) {
      over = true;
      return;
    }
    _findIssue(t);
    if (e == summerCup) beats.add(Beat(coachName, talentClues[hero.talent.index], 'lesson'));
    month++;
    if (month == 4) beats.add(Beat(campTitle, campText, 'summer'));
  }

  void _findIssue(Tournament t) {
    if (issues.length >= maxIssues) return;
    final missed = [for (final d in t.decisions) if (!d.succeeded) d.choice.option.ability];
    final pool = {...missed, if (missed.isEmpty) ...t.event.demands}.where((a) => issues.every((i) => i.ability != a)).toList();
    if (pool.isEmpty) return;
    final a = pool.reduce((x, y) => hero[x] <= hero[y] ? x : y);
    issues.add(Issue(a));
    beats.add(Beat(newIssueTitle(a.label), missed.isEmpty ? newIssueWeak : newIssueText, 'bench'));
  }
}

const qualifyPlace = 10;
