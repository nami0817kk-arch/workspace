import 'dart:collection';
import 'dart:math';

import '../text.dart';
import 'data.dart';
import 'scenes.dart';
import 'tournament.dart';

part 'pro.dart';

/// 試合の負けから出る課題。3回向き合うと乗り越える。
class Issue {
  Issue(this.ability, [this.progress = 0]);
  static const goal = 3;
  final Ability ability;
  int progress;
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

/// 今月の過ごし方。キャディは高校2年から。
enum Spend {
  rest,
  rival,
  coach,
  father,
  work,
  caddie,
  partner;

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

/// 特性がいっぱいのとき、手放すものを選ぶ場面。続けて2つ来ることがあるので、選択肢は見せるときの持ち物から作る。
class _DropBeat extends Beat {
  _DropBeat(this.hero, this.trait, String lead)
      : super(traitGot(trait.label), '$lead${traitFull(trait.note)}', 'dawn', onPick: (i) {
          if (i < hero.traits.length && !hero.traits.contains(trait)) hero.traits[i] = trait;
        });
  final Hero hero;
  final Trait trait;

  @override
  List<String> get options => [for (final o in hero.traits) dropTrait(o.label), dropTrait(trait.label)];
}

/// 出た大会の記録。[rival] は、そのとき追っていた相手。
class Record {
  Record(this.event, this.month, this.rank, this.score, this.rival, this.rivalRank);
  final Event event;
  final int month, rank, score, rival, rivalRank;
  int get age => 15 + month ~/ 12;
  bool get passed => event.pass > 0 && rank <= event.pass;
}

/// 高校を出たあとの道。
enum Road { student, trainee, worker }

enum Ending { pro, teacher }

/// 10歳から引退まで。プロになったあとは pro.dart。
/// 画面は、[beats] → [tournament] → 月の選択、の順に見せる。
class Career {
  Career(this.hero, {Random? random}) : _rng = random ?? Random() {
    for (final a in Ability.values) {
      hero.grow(a, hero.home == Home.range ? -3 : -4);
    }
    start = [...hero.abilities];
    money = const [60, 30, 20][hero.home.index];
    for (var i = 0; i < _childGrow.length; i++) {
      final (title, text, picks) = childTexts[i];
      beats.add(Beat(title, i == 1 ? (hero.legacy == null ? childHome[hero.home.index] : childHomeOf[hero.legacy!.kind]) : text, const ['child', 'home', 'bench', 'dawn', 'walk'][i], options: [
        for (final (k, p) in picks.indexed) '$p\n${_childGrow[i][k].map((a) => a.label).join(separator)}',
      ], onPick: (k) {
        for (final a in _childGrow[i][k]) {
          hero.grow(a, 4);
        }
        if (i == 4) friendship[0] += k == 0 ? 1 : -1;
      }));
    }
    beats.add(Beat(openingTitle, openingText, 'spring'));
    if (hero.legacy case final l?) {
      final dream = dreams[l.dream];
      beats
        ..add(Beat(legacyTitle, '${legacyTexts[l.kind]}${l.dream == 3 ? legacyRivalFull(dream) : legacyRival(dream)}', 'walk'))
        ..add(Beat(eraTitle, eraTexts[hero.era], const ['spring', 'summer', 'autumn'][hero.era]));
    }
    _budget();
  }

  static const maxIssues = 2, maxPrep = 3, bondToTeach = 4, trainMonths = 2, talentNeed = 4, remodelMonths = 6;

  static const _childGrow = [
    [[Ability.driveDistance, Ability.wood], [Ability.driveAccuracy, Ability.midIron], [Ability.longPutt, Ability.shortPutt]],
    [[Ability.wedge, Ability.bunker], [Ability.longIron, Ability.shortIron]],
    [[Ability.mental, Ability.shortPutt], [Ability.rough, Ability.wedge]],
    [[Ability.midIron, Ability.shortIron], [Ability.driveDistance, Ability.mental]],
    [[Ability.mental, Ability.longPutt], [Ability.longIron, Ability.driveAccuracy]],
  ];

  static const _swing = [Ability.driveDistance, Ability.driveAccuracy, Ability.wood, Ability.longIron, Ability.midIron, Ability.shortIron];

  final Hero hero;
  final Random _rng;
  late final List<int> start;

  /// 0が高校1年の4月。12で1年。
  int month = 0;
  int fatigue = 0, prep = 0;

  /// 使えるお金（万円）。
  int money = 0;

  /// 専属の先生を頼んだ年。
  int tutorYear = -1;

  /// 打ち方の作り直しが終わる月。していなければ -1。
  int remodelEnds = -1;
  Road road = Road.student;
  Ending? ending;
  Caddie? caddie;
  final List<Issue> issues = [];
  final Map<Trait, int> training = {};
  final Map<Spend, int> bond = {for (final s in Spend.values) s: 0};

  /// 3人のライバルとの仲。正なら友、負なら宿敵へ寄る。
  final List<int> friendship = [0, 0, 0];

  /// 先にプロになったライバル。
  final Set<int> turnedPro = {};
  bool rivalHurt = false, qualified = false;
  final List<Record> records = [];
  final Queue<Beat> beats = Queue();
  Tournament? tournament;

  /// いちばんきびしい所で決めた一打の説明と、その成功しやすさ。
  String bestShot = '';
  double bestPercent = 100;
  final Map<Trait, int> _deeds = {};
  int _talentHits = 0;

  /// プロの最初のシーズンの年。プロでなければ -1。
  int _proYear = -1;
  int get proYear => _proYear;

  /// プロになったら、絵も大人の姿に替わる。
  set proYear(int v) => hero.grown = (_proYear = v) >= 0;

  /// 国内ツアーにいるか。違えば下部。
  bool onMain = false;

  /// 海外の大会に出られるか。もう一度だけのプロテストか。家を建てたか。親の夢を果たしたか。
  bool invited = false, lastTry = false, house = false, dreamt = false;

  /// 今年の賞金、これまでの賞金（万円）、名声（0〜100）、支え。
  int prize = 0, earned = 0, fame = 0, support = 0;

  /// 相手（[partnerNames]、いなければ -1）と、会っていない月の数。
  int partner = -1, lonely = 0, familyDays = 0;
  bool married = false;

  /// 子が生まれた年。-1 はいない、-2 はもうすぐ。
  int childYear = -1;

  /// 試合より家族を選んだ回数と、優勝争いを自分で戦った最後の年。
  int familyFirst = 0, contendedYear = -1;

  /// 見終えた場面と、休む大会の月。
  final Set<int> done = {}, skips = {};

  bool get over => ending != null;
  int get year => month ~/ 12;
  int get age => 15 + year;
  int get calendarMonth => (month + 3) % 12 + 1;
  /// 顔の絵。氷室だけは、年を取った顔がある。
  String face(String name) => name == rivalArts[0] && !hero.female && age >= 42 ? 'rival_old' : hero.art(name);

  String get season =>
      const ['spring', 'spring', 'summer', 'summer', 'summer', 'autumn', 'autumn', 'autumn', 'winter', 'winter', 'winter', 'spring'][month % 12];
  String get gradeLabel => pro ? proLabel(onMain, max(1, year - proYear + 1), age) : road == Road.student ? schoolYear(year + 1) : roadYear(road.index - 1, year - 2, age);

  /// いま追っている相手。先にプロになった人は抜ける。
  int get rival => pro ? _active[year % _active.length] : [0, 1, 2].firstWhere((i) => !turnedPro.contains(i), orElse: () => 2);

  /// 全国の舞台にいる、もう1人。
  int? get secondRival => pro ? (_active.length > 1 ? _active[(year + 1) % _active.length] : null) : year == 0 ? null : [1, 2].where((i) => i != rival && !turnedPro.contains(i) && (i == 1 || year > 2)).firstOrNull;

  Event? eventAt(int at) {
    if (skips.contains(at)) return null;
    if (pro) return _proEventAt(at);
    final m = at % 12;
    return switch (at ~/ 12) {
      0 => switch (m) { 1 => springMeet, 3 => summerCup, 5 => autumnCup, 7 => qualifier, 11 => qualified ? nationalCup : prefectureCup, _ => null },
      1 => switch (m) { 1 => springMeet2, 3 => highCup, 5 => autumnCup2, 7 => qualifier2, 11 => qualified ? nationalCup2 : prefectureCup2, _ => null },
      final y => switch (m) { 1 => y == 2 ? springMeet3 : monthlyCup, 3 => y == 2 ? highCup2 : districtOpen, 5 => firstTest, 7 => finalTest, _ => null },
    };
  }

  /// 次の大会と、あと何か月か。
  (Event, int) get next {
    for (var m = month;; m++) {
      final e = eventAt(m);
      if (e != null) return (e, m - month);
    }
  }

  List<Spend> get spends => [
        for (final s in Spend.values)
          if (switch (s) { Spend.caddie => caddie != null, Spend.partner => partner >= 0, Spend.father => !fatherGone, _ => true }) s,
      ];

  /// そのコースで効く力。時代で増える。
  List<Ability> demandsOf(Event e) => e.demandsFor(hero);

  String spendLabel(Spend s) => switch (s) {
        Spend.rival => playWith(rivalShort[rival]),
        Spend.caddie => caddie!.name,
        Spend.partner => hasChild ? familySpend : partnerNames[partner],
        _ => spendTexts[s.index].$1,
      };

  List<Trait> get learnable => [
        for (final t in Trait.values)
          if (t.source == TraitSource.practice && !hero.traits.contains(t)) t,
      ];

  int gainFor(Ability a) {
    final v = hero[a], base = v < 48 ? 5 : v < 58 ? 4 : v < 70 ? 3 : v < 80 ? 2 : 1;
    return max(
        1,
        base -
            (fatigue >= 5 ? 2 : 0) +
            (_camp(month) ? 2 : 0) +
            (tutorYear == year ? 1 : 0) +
            (!pro && road == Road.trainee ? 1 : 0));
  }

  bool _camp(int m) => m % 12 == 4 && m < 36;

  int get wage => pro ? 30 + fame : (hero.home == Home.range ? 9 : 6) + (road == Road.worker ? 6 : 0);

  /// 1か月を過ごす。結果は [beats] に入り、大会があれば続けて始まる。
  void playMonth(Practice practice, Spend spend) {
    if (over || beats.isNotEmpty || tournament != null) throw StateError('the month is not ready');
    if (pro) {
      _proMonth(practice, spend);
    } else {
      _practice(practice);
      _spend(spend);
    }
    if (month == 9) _rivalInjury();
    // 体の成長。19歳まで、3か月ごとに全部が少し伸びる
    if (month % 3 == 2 && age < 20) _growAll(1);
    final e = eventAt(month);
    if (e == null) {
      _nextMonth();
      return;
    }
    if (e == firstTest) _testFee();
    if (!pro) beats.add(Beat(e.name, eventIntro(e.note, prep, _eve(e)), e.art));
    tournament = Tournament(
      hero,
      e,
      random: Random(_rng.nextInt(1 << 31)),
      prep: prep,
      fatigue: fatigue,
      rivalWho: rival,
      rivalForm: pro ? 0 : month % 12 / 3 - (rivalHurt && month == 11 ? 3 : 0),
      secondWho: secondRival,
      caddie: caddie,
      caddieBond: bond[Spend.caddie]!,
      boost: pro ? _boost : 0,
    );
    if (pro) {
      _startPro(e);
      return;
    }
    if (e.kind == EventKind.brief) {
      tournament!.playOut();
      finishTournament(auto: true);
    }
  }

  String _eve(Event e) => e == finalTest
      ? eveFinal
      : month == 11
          ? (qualified ? eveNational : evePrefecture)
          : '';

  void _growAll(int by) {
    for (final a in Ability.values) {
      hero.grow(a, by);
    }
  }

  /// 次の月へ。月の初めの出来事を足す。
  void _nextMonth() {
    month++;
    if (month == remodelEnds) {
      for (final a in _swing) {
        hero.grow(a, 11);
      }
      remodelEnds = -1;
      beats.add(Beat(remodelTitle, remodelDone, 'dawn', gains: [remodelGain]));
    }
    if (pro) {
      _proNews();
      return;
    }
    if (_camp(month)) beats.add(Beat(campTitle, campTexts[year], 'summer'));
    switch (month) {
      case 12:
        qualified = false;
        beats.add(Beat(schoolYear(2), secondYearText, 'spring'));
        _budget();
        _meetCaddie();
      case 14:
        _rivalScene(amanoMeet, amanoMeetOptions);
      case 18:
        _rivalScene(amanoCall, amanoCallOptions);
      case 20:
        _askRemodel(remodelText);
      case 22:
        beats.add(Beat(fatherName, fatherIll, 'winter', options: fatherIllOptions, onPick: (k) {
          if (k == 0) {
            hero.grow(Ability.mental, 5);
            bond[Spend.father] = bond[Spend.father]! + 1;
            fatigue++;
          } else {
            hero.grow(demandsOf(next.$1).first, 4);
          }
          beats.addFirst(Beat(fatherName, fatherIllAfter[k], k == 0 ? 'home' : 'winter'));
        }));
      case 24:
        beats.add(Beat(schoolYear(3), thirdYearText, 'spring'));
        _budget();
    }
  }

  void _askRemodel(String text) => beats.add(Beat(remodelTitle, text, 'lesson', options: remodelOptions, onPick: (k) {
        if (k == 1) return;
        remodelEnds = month + remodelMonths;
        for (final a in _swing) {
          hero.grow(a, -6);
        }
      }));

  /// 並んで歩く絵に描かれているのは氷室だけ。ほかの2人は顔の絵で見せる。
  static String _rivalArt(int who) => who == 0 ? 'walk' : 'woods';

  void _rivalScene(String text, List<String> options) => beats.add(Beat(rivalNames[1], text, _rivalArt(1), options: options, onPick: (k) => friendship[1] += k == 0 ? 1 : -1));

  void _meetCaddie() => beats.add(Beat(caddieTitle, caddieText, 'caddie', options: [for (final c in Caddie.values) '${c.name}\n${c.note}'], onPick: (k) {
        caddie = Caddie.values[k];
        beats.addFirst(Beat(caddie!.name, caddieJoin[k], 'caddie'));
      }));

  /// 年の初めに、お金の使い道を1つ決める。
  void _budget() {
    // 高校1年は最初の持ち分がそのまま使える
    if (month > 0) money += const [50, 25, 10][hero.home.index] + switch (road) { Road.student => 0, Road.trainee => 5, Road.worker => 40 };
    final plans = [for (final (i, p) in budgetTexts.indexed) if (_budgetCost[i] <= money) (i, p)];
    beats.add(Beat(budgetTitle, budgetText(money), 'home', options: [
      for (final (i, p) in plans) budgetOption(p.$1, _budgetCost[i], p.$2),
    ], onPick: (k) {
      final i = plans[k].$1;
      money -= _budgetCost[i];
      switch (i) {
        case 0:
          tutorYear = year;
        case 1:
          _growAll(1);
          hero.grow(Ability.mental, 5);
        case 2:
          for (final a in _swing) {
            hero.grow(a, 2);
          }
      }
    }));
  }

  static const _budgetCost = [45, 30, 20, 0];
  static const testCost = 15;

  void _testFee() {
    final short = money < testCost;
    money = max(0, money - testCost);
    beats.add(Beat(testFeeTitle, short ? testFeeShort : testFeeText(testCost), short ? 'home' : 'dawn'));
  }

  void _practice(Practice p) {
    switch (p) {
      case TrainAbility(:final ability):
        final by = hero.grow(ability, gainFor(ability));
        final ready = demandsOf(next.$1).contains(ability) && prep < maxPrep;
        if (ready) prep++;
        beats.add(Beat(practiceTitle(ability.label), practiceText(ability.index, month), season,
            gains: [if (by > 0) grewText(ability.label, by), if (ready) prepText, if (fatigue >= 5) tiredText]));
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
          training.remove(trait);
          offer(trait, lead: '${traitLearned(trait.label)}\n\n');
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

  /// 同じ絵を続けて見せないように、できれば練習の場面にまとめる。
  void _append(String title, String text, String gain) {
    final b = beats.lastOrNull;
    if (b == null || b.options.isNotEmpty) {
      beats.add(Beat(title, text, season, gains: [gain]));
      return;
    }
    beats
      ..removeLast()
      ..add(Beat(b.title, '${b.text}\n\n$text', b.art, gains: [...b.gains.where((g) => g != tiredText), gain]));
  }

  void _spend(Spend s) {
    final n = bond[s] = bond[s]! + 1;
    switch (s) {
      case Spend.rest:
        fatigue = max(0, fatigue - 4);
        _append(spendLabel(s), nth(restTexts, n), restedText);
      case Spend.work:
        money += wage;
        fatigue++;
        beats.add(Beat(spendLabel(s), nth(workTexts, n), 'work', gains: [earnedText(wage)]));
      case Spend.rival:
        hero.grow(Ability.mental, 2);
        final who = rival;
        final (text, warm, rough) = who == 0 ? nth(rivalTexts, n) : nth(laterRivalTexts[who - 1], n);
        beats.add(Beat(rivalNames[who], text, _rivalArt(who),
            gains: [grewText(Ability.mental.label, 2)], options: [warm, rough], onPick: (k) => friendship[who] += k == 0 ? 1 : -1));
        if (n == bondToTeach) {
          // 直前の答えで友か宿敵かが決まるので、選び終えてから渡す
          beats.add(Beat(rivalNames[who], rivalTeach(rivalShort[who]), _rivalArt(who),
              options: [rivalTeachAsk], onPick: (_) => offer(friendship[who] >= 0 ? Trait.easyWalk : Trait.rivalFire, now: true)));
        }
      case Spend.coach:
        final weak = _weakest();
        hero.grow(weak, 2);
        beats.add(Beat(coachName, nth(hero.legacy == null ? coachTexts : caddieCoachTexts[hero.legacy!.caddie], n), 'lesson', gains: [grewText(weak.label, 2)]));
        if (n == bondToTeach) offer(Trait.coachRhythm);
      case Spend.father:
        fatigue = max(0, fatigue - 2);
        beats.add(Beat(fatherName, nth(hero.legacy == null ? fatherTexts : parentTexts[hero.legacy!.kind], n), 'home', gains: [restedText]));
        if (n == bondToTeach) offer(Trait.fatherLine);
      case Spend.caddie:
        fatigue = max(0, fatigue - 1);
        beats.add(Beat(caddie!.name, nth(caddieTexts[caddie!.index], n), 'caddie', gains: [caddieGain]));
      case Spend.partner:
        throw StateError('partner is for pros');
    }
  }

  void _rivalInjury() {
    beats.add(Beat(rivalNames[0], injuryText, 'winter', options: injuryOptions, onPick: (k) {
      rivalHurt = k == 1;
      friendship[0] += k == 0 ? 2 : 0;
      beats.addFirst(Beat(rivalNames[0], injuryAfter[k], k == 0 ? 'walk' : 'winter'));
    }));
  }

  /// 特性を受け取る。6つ持っているときは、手放すものを選ぶ。
  /// [lead] は、特性の説明の前に置く文。[now] は、場面で選んだ直後に見せるとき。
  void offer(Trait t, {bool now = false, String lead = ''}) {
    if (hero.traits.contains(t)) return;
    void show(Beat b) => now ? beats.addFirst(b) : beats.add(b);
    if (hero.traits.length < Hero.maxTraits) {
      hero.traits.add(t);
      show(Beat(traitGot(t.label), '$lead${t.note}', 'dawn'));
      return;
    }
    show(_DropBeat(hero, t, lead));
  }

  /// 場面を1つ読み終える。
  void advance([int? pick]) {
    final b = beats.removeFirst();
    if (b.options.isNotEmpty) b.onPick!(pick!);
  }

  /// 大会が終わったあと。課題・経験の特性・記録をまとめて、次の月へ。
  /// [auto] は、結果だけを見せる大会。
  void finishTournament({bool auto = false}) {
    final t = tournament!;
    if (t.outcome == null) throw StateError('the event is still going');
    tournament = null;
    final rank = t.finalRank, e = t.event, rivalRank = t.rankOf(t.rival);
    final record = Record(e, month, rank, t.me.total, t.rivalWho, rivalRank);
    records.add(record);
    if (e.tier != EventTier.amateur) {
      _proResult(t, record, auto);
      return;
    }
    if (e == qualifier || e == qualifier2) qualified = rank <= qualifyPlace;
    if (auto) {
      beats.add(Beat(e.pass > 0 ? testResult(e.name, record.passed) : briefTitle(e.name, rank), 
          e.pass > 0 ? testText(record.passed, rivalShort[t.rivalWho], rivalRank) : briefText(rank, rivalShort[t.rivalWho], rivalRank),
          e.pass > 0 ? (record.passed ? 'test' : 'bench') : rank <= 3 ? 'win' : rank > 15 ? 'bench' : e.art,
          gains: [if (e == qualifier || e == qualifier2) qualified ? qualifiedText : notQualifiedText]));
    }

    _learnFrom(t);
    prep = 0;
    fatigue++;
    if (e.pass > 0) {
      _afterTest(t, record.passed);
      return;
    }
    final issue = _findIssue(t);
    if (issue != null) {
      beats.add(Beat(newIssueTitle(issue.ability.label), t.decisions.any((d) => !d.succeeded) ? newIssueText : newIssueWeak, 'bench'));
    }
    if (e == summerCup) beats.add(Beat(coachName, talentClues[hero.talent.index], 'lesson'));
    _nextMonth();
  }

  /// 試合で使った力が少し伸び、経験から特性が身につく。
  void _learnFrom(Tournament t) {
    for (final a in {for (final d in t.decisions) if (d.succeeded) d.choice.option.ability}) {
      hero.grow(a, 1);
    }
    for (final d in t.decisions) {
      if (!d.succeeded) continue;
      if (d.percent < bestPercent) {
        bestPercent = d.percent;
        bestShot = bestShotText(t.event.name, d.moment.when, d.choice.label, d.choice.odds(focus: d.focused).label);
      }
      void deed(Trait x) => _deeds[x] = (_deeds[x] ?? 0) + 1;
      if (d.wind >= 2) deed(Trait.windproof);
      if (d.moment.scene.role == Role.trouble) deed(Trait.recovery);
      if (d.day == Tournament.days && d.gap > 0 && d.choice.option.good < 0) deed(Trait.comeback);
      if (d.day == Tournament.days && d.gap <= 0) deed(Trait.holdLead);
      if (Tournament.talentFits(hero.talent, d.moment.scene, d.choice.option, d.wind, d.day)) _talentHits++;
    }
    final own = Trait.ofTalent(hero.talent);
    if (_talentHits >= talentNeed && year > 0 && !hero.traits.contains(own)) {
      _talentHits = -999; // 手放したあとに、もう一度は渡さない
      beats.add(Beat(coachName, talentFound[hero.talent.index], 'lesson'));
      offer(own);
      return;
    }
    // 1つの大会で身につくのは1つまで。手放したものは、もう一度積まないと戻らない
    for (final (x, need) in const [(Trait.holdLead, 3), (Trait.comeback, 4), (Trait.recovery, 4), (Trait.windproof, 5)]) {
      if ((_deeds[x] ?? 0) >= need && !hero.traits.contains(x)) {
        _deeds[x] = -4;
        offer(x, lead: '${deedTexts[x.index]}\n\n');
        break;
      }
    }
  }

  Issue? _findIssue(Tournament t) {
    if (issues.length >= maxIssues) return null;
    final missed = [for (final d in t.decisions) if (!d.succeeded) d.choice.option.ability];
    final pool = {...missed, if (missed.isEmpty) ...demandsOf(t.event)}.where((a) => issues.every((i) => i.ability != a)).toList();
    if (pool.isEmpty) return null;
    final a = pool.reduce((x, y) => hero[x] <= hero[y] ? x : y);
    final issue = Issue(a);
    issues.add(issue);
    return issue;
  }

  void _afterTest(Tournament t, bool passed) {
    if (passed && t.event == firstTest) {
      _nextMonth();
      return;
    }
    // ライバルの合否。自分が一次で落ちた年は、見ていない所で決まる
    final seen = t.event == finalTest;
    final others = {t.rivalWho: seen ? t.rankOf(t.rival) <= finalTest.pass : _rng.nextDouble() < .5};
    if (t.second != null) others[t.secondWho!] = seen ? t.rankOf(t.second!) <= finalTest.pass : _rng.nextDouble() < .6;
    final news = [for (final MapEntry(key: who, value: ok) in others.entries) rivalNews(rivalShort[who], ok)].join('\n');
    if (passed) {
      beats
        ..add(Beat(proTitle, proText(news), 'pass'))
        ..add(Beat(fatherName, proFather, 'home'))
        ..add(Beat(caddie!.name, proCaddie[caddie!.index], 'caddie'))
        ..add(Beat(proStartTitle, proStartText, 'winter'));
      proYear = year + 1;
      _checkDream();
      _nextMonth();
      return;
    }
    if (lastTry) {
      beats.add(Beat(failedTitle, lastFail, 'lesson'));
      _endTeacher();
      return;
    }
    turnedPro.addAll([for (final MapEntry(key: who, value: ok) in others.entries) if (ok) who]);
    beats.add(Beat(failedTitle, '${failedText(seen)}\n\n$news', 'bench'));
    if (road == Road.student) {
      beats.add(Beat(graduationTitle, graduationText, 'grad', options: roadOptions, onPick: _chooseRoad));
    } else if (age >= 40) {
      beats.add(Beat(winterTitle, winterText(age + 1), 'winter', options: [roadOptions.last], onPick: (_) => _chooseRoad(2)));
    } else {
      beats.add(Beat(winterTitle, winterText(age + 1), 'winter', options: retryOptions(road.index - 1), onPick: (k) => _chooseRoad(k == 2 ? 2 : k == 0 ? road.index - 1 : 2 - road.index)));
    }
  }

  /// 0が研修生、1が働きながら、2が教える道。
  void _chooseRoad(int k) {
    if (k == 2) {
      _teach();
      return;
    }
    road = Road.values[k + 1];
    month = (year + 1) * 12 - 1;
    fatigue = 0;
    issues.clear();
    _growAll(2);
    beats.add(Beat(roadTitles[k], roadTexts[k], k == 0 ? 'dawn' : 'work'));
    _nextMonth();
    _budget();
  }

  // ---- 途中保存。月の初め（場面も大会も無いとき）だけ書き出せる ----

  static const saveVersion = 2;

  Map<String, Object?> toJson() {
    if (beats.isNotEmpty || tournament != null || over) throw StateError('cannot save here');
    return {
      'v': saveVersion,
      'hero': [hero.type, hero.shape.index, hero.nature.index, hero.talent.index, hero.home.index, hero.female ? 1 : 0, hero.elder],
      'legacy': hero.legacy?.toJson(),
      'abilities': hero.abilities,
      'traits': [for (final t in hero.traits) t.index],
      'start': start,
      'now': [month, fatigue, prep, money, tutorYear, remodelEnds, road.index, caddie?.index ?? -1, _talentHits],
      'issues': [for (final i in issues) [i.ability.index, i.progress]],
      'training': [for (final e in training.entries) [e.key.index, e.value]],
      'deeds': [for (final e in _deeds.entries) [e.key.index, e.value]],
      'bond': [for (final s in Spend.values) bond[s]],
      'friendship': friendship,
      'pro': [...turnedPro],
      'flags': [rivalHurt, qualified],
      'records': [for (final r in records) [r.event.id, r.month, r.rank, r.score, r.rival, r.rivalRank]],
      'best': [bestShot, bestPercent],
      'life': [proYear, prize, earned, fame, support, partner, lonely, familyDays, childYear, familyFirst, contendedYear],
      'yes': [onMain, invited, lastTry, house, dreamt, married],
      'done': [...done],
      'skips': [...skips.where((m) => m >= month)],
    };
  }

  /// 読めない形なら例外を出す。
  factory Career.fromJson(Map<String, dynamic> j, {Random? random}) {
    // 1 は、プロになるまでの版。足りない項目は始めの値のまま
    if (j['v'] != saveVersion && j['v'] != 1) throw const FormatException('unknown save version');
    List<int> ints(Object? v) => (v as List).cast<int>().toList();
    final h = ints(j['hero']);
    final c = Career(Hero(h[0], List.filled(Ability.values.length, 50), Shape.values[h[1]], Nature.values[h[2]], Talent.values[h[3]], Home.values[h[4]]), random: random);
    c.hero.female = h.length > 5 && h[5] == 1;
    c.hero.elder = h.length > 6 ? h[6] : 0;
    if (j['legacy'] case final Map<String, dynamic> l) c.hero.legacy = Legacy.fromJson(l);
    c.beats.clear();
    c.hero.abilities.setAll(0, ints(j['abilities']));
    c.hero.traits.addAll(ints(j['traits']).map((i) => Trait.values[i]));
    c.start.setAll(0, ints(j['start']));
    final now = ints(j['now']);
    c
      ..month = now[0]
      ..fatigue = now[1]
      ..prep = now[2]
      ..money = now[3]
      ..tutorYear = now[4]
      ..remodelEnds = now[5]
      ..road = Road.values[now[6]]
      ..caddie = now[7] < 0 ? null : Caddie.values[now[7]]
      .._talentHits = now[8];
    for (final x in j['issues'] as List) {
      c.issues.add(Issue(Ability.values[ints(x)[0]], ints(x)[1]));
    }
    for (final (name, map) in [('training', c.training), ('deeds', c._deeds)]) {
      for (final x in j[name] as List) {
        map[Trait.values[ints(x)[0]]] = ints(x)[1];
      }
    }
    for (final (i, n) in ints(j['bond']).indexed) {
      c.bond[Spend.values[i]] = n;
    }
    c.friendship.setAll(0, ints(j['friendship']));
    c.turnedPro.addAll(ints(j['pro']));
    final flags = (j['flags'] as List).cast<bool>();
    c
      ..rivalHurt = flags[0]
      ..qualified = flags[1];
    for (final x in j['records'] as List) {
      final r = ints(x);
      c.records.add(Record(events[r[0]], r[1], r[2], r[3], r[4], r[5]));
    }
    final best = j['best'] as List;
    c
      ..bestShot = best[0] as String
      ..bestPercent = (best[1] as num).toDouble();
    if (j['life'] == null) return c;
    final n = ints(j['life']), yes = (j['yes'] as List).cast<bool>();
    c
      ..proYear = n[0]
      ..prize = n[1]
      ..earned = n[2]
      ..fame = n[3]
      ..support = n[4]
      ..partner = n[5]
      ..lonely = n[6]
      ..familyDays = n[7]
      ..childYear = n[8]
      ..familyFirst = n[9]
      ..contendedYear = n[10]
      ..onMain = yes[0]
      ..invited = yes[1]
      ..lastTry = yes[2]
      ..house = yes[3]
      ..dreamt = yes[4]
      ..married = yes[5]
      ..done.addAll(ints(j['done']))
      ..skips.addAll(ints(j['skips']));
    return c;
  }
}

/// [n] 回目に見せる文。使い切ったら、終わりの3つを回す。
T nth<T>(List<T> list, int n) => n <= list.length ? list[n - 1] : list[list.length - 3 + (n - list.length - 1) % 3];

const qualifyPlace = 10;
