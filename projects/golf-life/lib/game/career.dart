import 'dart:collection';
import 'dart:math';

import '../text.dart';
import 'data.dart';
import 'scenes.dart';
import 'tournament.dart';

part 'pro.dart';
part 'roads.dart';
part 'season.dart';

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
  Beat(this.title, this.text, this.art, {this.gains = const [], this.options = const [], this.onPick, this.big = false});
  final String title, text, art;
  final List<String> gains;
  final List<String> options;
  final void Function(int)? onPick;

  /// 人生の大きな場面。絵を画面いっぱいに見せる。
  final bool big;

  /// 1枚で見せて、押すまで待つか。ほかは部屋の吹き出しに出る。
  bool get stops => big || options.isNotEmpty;
}

/// 人生を変えた経験を、芯にするかを選ぶ場面。続けて2つ来ることがあるので、入れ替わるものは見せるときに決める。
class _CoreBeat extends Beat {
  _CoreBeat(this.hero, this.trait, String lead)
      : super(coreTitle(trait.label), '$lead\n\n${coreAsk(trait.note)}', 'dawn', big: true, onPick: (i) => i == 0 ? hero.carry(trait) : hero.known.add(trait));
  final Hero hero;
  final Trait trait;

  @override
  List<String> get options => [coreYes(hero.lived.length >= Hero.maxLife ? hero.lived.first.label : ''), coreNo];
}

/// 出た大会の記録。[rival] は、そのとき追っていた相手。
class Record {
  Record(this.event, this.month, this.rank, this.score, this.rival, this.rivalRank);
  final Event event;
  final int month, rank, score, rival, rivalRank;
  int get age => 15 + month ~/ 12;
  bool get passed => event.pass > 0 && rank <= event.pass;
}

/// いま歩いている道。途中保存に使うので並びを変えない。
enum Road { student, trainee, worker, college, teacher, tour }

enum Ending { pro, teacher }

/// 10歳から引退まで。プロになったあとは season.dart（1年の回し方）と pro.dart（人との場面・引退）。
/// 画面は、[beats] → [tournament] → 月か季節の選択、の順に見せる。
class Career {
  Career(this.hero, {Random? random}) : _rng = random ?? Random() {
    for (final a in Ability.values) {
      hero.grow(a, hero.home == Home.range ? -3 : -4);
    }
    hero.applyBody();
    start = [...hero.abilities];
    vessel = (vesselBase + 8 * sqrt(-2 * log(1 - _rng.nextDouble())) * cos(2 * pi * _rng.nextDouble())).round().clamp(25, 84);
    money = const [60, 30, 20][hero.home.index];
    if (hero.legacy case final l?) {
      // 能力は継がない。親の残したお金と、人のつながりから始まる
      money += min(80, l.money ~/ 40);
      bond[Spend.coach] = bond[Spend.caddie] = min(hero.gen, 2);
      // 2代目からは、親とのやり取りで始まる
      beats
        ..add(_childhood(heirFirstTitle, '${childHomeOf[l.kind]}\n\n$heirFirstText', 'child', childTexts[0], _childGrow[0]))
        ..add(Beat(kidsTitle, heirKids, 'walk'));
      _afterKids();
    } else {
      for (final a in _childGrow[0][hero.type]) {
        hero.grow(a, 5);
      }
      beats.add(Beat(kidsTitle, '${childHome[hero.home.index]}\n\n$kidsIntro', 'home'));
      tournament = Tournament(hero, kidsCup, random: Random(_rng.nextInt(1 << 31)));
    }
  }

  Beat _childhood(String title, String text, String art, List<String> picks, List<List<Ability>> grow, {bool big = false}) => Beat(title, text, art, big: big, options: [
        for (final (k, p) in picks.indexed) '$p\n${grow[k].map((a) => a.label).join(separator)}',
      ], onPick: (k) {
        for (final a in grow[k]) {
          hero.grow(a, 5);
        }
      });

  /// 初めての大会で負けてから、高校に入るまで。
  void _afterKids() {
    duels[0][1]++;
    _growAll(1);
    beats
      ..add(_childhood(kidsLostTitle, hero.legacy == null ? kidsLostText : heirLostText(hero.legacy!.duel[0], hero.legacy!.duel[1]), 'walk', childTexts[1], _childGrow[1], big: true))
      ..add(_childhood(middleTitle, middleText, 'dawn', childTexts[2], _childGrow[2]))
      ..add(Beat(openingTitle, openingText, 'spring', big: true));
    if (hero.legacy case final l?) {
      beats.add(Beat(legacyTitle, '${legacyTexts[l.kind]}\n\n${homeworkText(homework!.name, l.lost)}', 'walk', big: true));
      if (hero.era > 0) beats.add(Beat(eraTitle, eraTexts[hero.era], const ['spring', 'summer', 'autumn'][hero.era]));
    }
    _budget();
  }

  static const maxIssues = 2, maxPrep = 3, bondToTeach = 4, trainMonths = 2, talentNeed = 4, remodelMonths = 6;

  static const _childGrow = [
    [[Ability.driveDistance, Ability.wood], [Ability.driveAccuracy, Ability.midIron], [Ability.wedge, Ability.shortPutt]],
    [[Ability.mental, Ability.shortPutt], [Ability.rough, Ability.wedge], [Ability.longIron, Ability.driveAccuracy]],
    [[Ability.midIron, Ability.shortIron], [Ability.driveDistance, Ability.mental], [Ability.bunker, Ability.longPutt]],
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
  Road _road = Road.student;
  Road get road => _road;
  set road(Road r) => hero.ripe = (_road = r) != Road.student;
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

  /// その一打の、場面の番号と選んだ手。前の版の保存には無い。
  List<int> bestScene = const [];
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

  // ---- プロの1年（season.dart） ----

  /// 賞金順位を比べる、1年の進み（0〜100）と、今年自分で戦った数。
  int pace = 0, fights = 0;

  /// 今年の季節ごとの成績［季節・試合・予選通過・最高・優勝・決断・賞金順位］と、試合ごとの賞金順位。
  final List<List<int>> rows = [];
  final List<int> trend = [];

  /// 年ごとの成績［年・国内か・試合・予選通過・最高・優勝・賞金順位］。
  final List<List<int>> history = [];

  /// 不調の残り・痛みの残り・休む季節・休んで減る試合。
  int slump = 0, hurt = 0, layoff = 0, absent = 0;
  int slumps = 0, hurts = 0, slumpCause = 0, remodelSeason = -9, stagedYear = -1;
  bool slumpHeld = false;

  /// いまのどん底と、これまでの波［種類・落ちた月・戻った月（-1 はまだ）・優勝で戻ったか］。
  Pit? pit;
  final List<List<int>> waves = [];

  /// 一代記の名場面［月・種類］。
  final List<List<int>> highs = [];

  /// ライバルごとの、勝ちと負け。
  final List<List<int>> duels = [[0, 0], [0, 0], [0, 0]];
  bool settled = false, duelTold = false;

  /// 親の教えに従ったか、自分を貫いたか。正なら従ってきた。
  int accord = 0;

  /// もう聞いた「芯にするか」。
  final Set<Trait> asked = {};

  /// 分かれ道の記録［種類・選んだ道・年・うまくいったか（-1 はまだ、2 は結果のない道）］と、いまの道の終わる年。
  final List<List<int>> ways = [];
  int wayEnds = -1;

  /// いまの道に入った年。プロテストを受けるのをやめたか。理由に挙げた力。
  int roadSince = 3, lastWhy = -1, brokeYear = -9;
  bool noTest = false;

  /// 器。人によって違い、選んだ道が実ると広がる。画面には出さず、見立てににじむ。
  int get vessel => hero.vessel;
  set vessel(int v) => hero.vessel = v;
  static const vesselBase = 41;

  /// 年の初めの見通し。0が届く、1が五分、2がまだ遠い。
  final List<int> outlook = [];

  /// 教え子［名前・年・腕前・信頼・勝ち］。
  final List<int> pupil = [];

  /// 自分で打った場面の記憶。場面の番号 → ［月・決めたか・選んだ手・隣の相手・大会］。
  final Map<int, List<int>> memories = {};
  final Queue<Event> _queue = Queue();
  List<int> _before = const [], _row = [0, 0, 0, 0, 0, 0];
  int _planned = 1, _earnedNow = 0, _dawn = 99;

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

  String get seasonArt =>
      const ['spring', 'spring', 'summer', 'summer', 'summer', 'autumn', 'autumn', 'autumn', 'winter', 'winter', 'winter', 'spring'][month % 12];
  String get gradeLabel => touring ? proLabel(onMain, proNo, age) : road == Road.student ? schoolYear(year + 1) : roadYear(road.index - 1, roadYears, age);

  /// いま追っている相手。先にプロになった人は抜ける。
  int get rival => touring ? _active[season % _active.length] : [0, 1, 2].firstWhere((i) => !turnedPro.contains(i), orElse: () => 2);

  /// 全国の舞台にいる、もう1人。
  int? get secondRival => touring ? (_active.length > 1 ? _active[(season + 1) % _active.length] : null) : year == 0 ? null : [1, 2].where((i) => i != rival && !turnedPro.contains(i) && (i == 1 || year > 2)).firstOrNull;

  Event? eventAt(int at) {
    if (skips.contains(at)) return null;
    final m = at % 12;
    return switch (at ~/ 12) {
      0 => switch (m) { 1 => springMeet, 3 => summerCup, 5 => autumnCup, 7 => qualifier, 11 => qualified ? nationalCup : prefectureCup, _ => null },
      1 => switch (m) { 1 => springMeet2, 3 => highCup, 5 => autumnCup2, 7 => qualifier2, 11 => qualified ? nationalCup2 : prefectureCup2, _ => null },
      _ => switch (m) { 1 => springMeet3, 3 => highCup2, 5 => firstTest, 7 => finalTest, _ => null },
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
          if (t.source == TraitSource.practice && !hero.known.contains(t)) t,
      ];

  /// 今月のおすすめ3つ。最後の数字は [suggestTags] の番号。
  List<(Practice, Spend, int)> get suggestions {
    // 課題と同じ練習、1つ目と同じ練習は並べない
    final issue = issues.firstOrNull?.ability;
    final demands = [for (final a in demandsOf(next.$1)) if (a != issue) a]..sort((a, b) => hero[a].compareTo(hero[b]));
    final weak = Ability.values.where((a) => a != issue && a != demands.first).reduce((a, b) => hero[a] <= hero[b] ? a : b), tired = fatigue >= 4;
    final ball = training.keys.firstOrNull ?? (learnable.isEmpty ? null : learnable[month ~/ 3 % learnable.length]);
    // まだ付き合いの浅い人から
    final people = [for (final s in spends) if (!const [Spend.rest, Spend.work, Spend.coach].contains(s)) s]
      ..sort((a, b) => (bond[a] ?? 0).compareTo(bond[b] ?? 0));
    return [
      (TrainAbility(demands.first), tired ? Spend.rest : Spend.coach, 0),
      issues.isNotEmpty
          ? (FaceIssue(issues.first), Spend.coach, 1)
          : ball != null
              ? (LearnTrait(ball), people.first, 2)
              : (TrainAbility(demands.last), Spend.work, 0),
      tired
          ? (TrainAbility(weak), Spend.rest, 3)
          : (TrainAbility(weak), issues.isEmpty && ball != null && people.length > 1 ? people[1] : people.first, 4),
    ];
  }

  int gainFor(Ability a) {
    final v = hero[a], base = v < 48 ? 5 : v < 58 ? 4 : v < 70 ? 3 : v < 80 ? 2 : 1;
    return max(
        1,
        base -
            (fatigue >= 5 ? 2 : 0) +
            (!pro && _camp(month) ? 2 : 0) +
            (tutorYear == year ? 1 : 0) +
            (!pro && road == Road.trainee ? 1 : 0));
  }

  bool _camp(int m) => m % 12 == 4 && m < 36;

  int get wage => (hero.home == Home.range ? 9 : 6) + (road == Road.worker ? 6 : 0);

  /// 1か月を過ごす。結果は [beats] に入り、大会があれば続けて始まる。
  void playMonth(Practice practice, Spend spend) {
    if (seasonal || over || beats.isNotEmpty || tournament != null) throw StateError('the month is not ready');
    _practice(practice);
    _spend(spend);
    if (month == 9) _rivalInjury();
    // 体の成長。19歳まで、3か月ごとに全部が少し伸びる
    if (month % 3 == 2 && age < 20) _growAll(1);
    final e = eventAt(month);
    if (e == null) {
      _nextMonth();
      return;
    }
    if (e == firstTest) _testFee();
    beats.add(Beat(e.name, eventIntro(e.note, prep, _eve(e)), e.art));
    tournament = Tournament(
      hero,
      e,
      random: Random(_rng.nextInt(1 << 31)),
      prep: prep,
      fatigue: fatigue,
      rivalWho: rival,
      rivalForm: month % 12 / 3 - (rivalHurt && month == 11 ? 3 : 0),
      secondWho: secondRival,
      caddie: caddie,
      caddieBond: bond[Spend.caddie]!,
      boost: _roots(e),
      burden: _burden,
      past: _past,
      parentMisses: _parentMisses,
    );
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

  /// 親や師匠と、その昔の仲間が力を貸してくれる。家の誰かが立った舞台なら、歩き方も聞いて知っている。3代目まで少しずつ効く。
  double _roots(Event e) => hero.legacy == null ? 0 : min(hero.gen, 2) * rootBoost * (hero.legacy!.knows(e) ? 1 : .6) * switch (e.tier) { EventTier.amateur => .4, EventTier.main => 1.4, _ => 1 };
  static const rootBoost = 1.0;

  Map<String, Past> get _past => {
        // 忘れたころに、思い出す
        for (final m in memories.entries) if (month - m.value[0] >= 12) scenes[m.key].id: (ago: (month - m.value[0]) ~/ 12, ok: m.value[1] == 1, pick: m.value[2], rival: m.value[3]),
      };
  Map<String, int> get _parentMisses => {for (final m in hero.legacy?.misses ?? const <List<int>>[]) if (m[0] < scenes.length) scenes[m[0]].id: m[2]};

  void _growAll(int by) {
    for (final a in Ability.values) {
      hero.grow(a, by);
    }
  }

  /// 次の月へ。月の初めの出来事を足す。
  void _nextMonth() {
    month++;
    // 合格の次の月は12月。ここからは季節ごとに進む
    if (seasonal) return;
    if (month == remodelEnds) {
      for (final a in _swing) {
        hero.grow(a, 11);
      }
      remodelEnds = -1;
      beats.add(Beat(remodelTitle, remodelDone, 'dawn', gains: [remodelGain]));
    }
    if (_camp(month)) beats.add(Beat(campTitle, campTexts[year], 'summer'));
    final talk = const [5, 16, 28].indexOf(month);
    if (hero.legacy != null && talk >= 0) _advice(talk);
    switch (month) {
      case 12:
        qualified = false;
        _taller();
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
        _forecast();
        _taller();
        beats
          ..add(Beat(schoolYear(3), thirdYearText, 'spring'))
          ..add(Beat(outlookTitle, outlookText, 'lesson'));
        _budget();
    }
  }

  /// 背が伸びた年は、遠くへ飛ぶ。そのかわり、前の感覚は少しずれる。
  void _taller() {
    final now = hero.height(age), by = now - hero.height(age - 1);
    if (by < 3) return;
    final far = hero.grow(Ability.driveDistance, by ~/ 2);
    hero.grow(Ability.driveAccuracy, -1);
    beats.add(Beat(tallerTitle, tallerText(by, now), 'spring', gains: [grewText(Ability.driveDistance.label, far)]));
  }

  /// 引退した親が、打ち方に口を出す。従うか、自分を貫くか。
  void _advice(int i) {
    final (text, follow, own) = adviceTexts[i];
    beats.add(Beat(fatherName, text, 'home', options: [follow, own], onPick: (k) {
      accord += k == 0 ? 1 : -1;
      if (k == 0) {
        hero.grow(_weakest(), 5);
      } else {
        hero.grow(hero.best.first, 3);
        hero.grow(Ability.mental, 3);
      }
      beats.addFirst(Beat(fatherName, adviceAfter[i][k], k == 0 ? 'home' : 'dawn'));
    }));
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
    if (month > 0) money += const [50, 25, 10][hero.home.index];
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
        beats.add(Beat(practiceTitle(ability.label), practiceText(ability.index, month), seasonArt,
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
          learn(trait, lead: '${traitLearned(trait.label)}\n\n');
        } else {
          beats.add(Beat(trait.label, traitHalf(trait.label), 'dawn'));
        }
    }
    fatigue++;
  }

  void _overcome(Issue issue) {
    issues.remove(issue);
    final t = Trait.forAbility(issue.ability), has = hero.has(t);
    beats.add(Beat(overcameTitle, overcameText(issue.ability.label), 'dawn',
        options: [overcameGrow(issue.ability.label), if (!has) overcameTrait(t.label, t.note)], onPick: (i) {
      if (i == 0) {
        hero.grow(issue.ability, 7);
      } else {
        learn(t, now: true);
      }
    }));
  }

  /// 同じ絵を続けて見せないように、できれば練習の場面にまとめる。
  void _append(String title, String text, String gain) {
    final b = beats.lastOrNull;
    if (b == null || b.options.isNotEmpty) {
      beats.add(Beat(title, text, seasonArt, gains: [gain]));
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
              options: [rivalTeachAsk], onPick: (_) => learn(friendship[who] >= 0 ? Trait.easyWalk : Trait.rivalFire, now: true)));
        }
      case Spend.coach:
        final weak = _weakest();
        hero.grow(weak, 2);
        beats.add(Beat(coachName, nth(hero.legacy == null ? coachTexts : caddieCoachTexts[hero.legacy!.caddie], n), 'lesson', gains: [grewText(weak.label, 2)]));
        if (n == bondToTeach) learn(Trait.coachRhythm);
      case Spend.father:
        fatigue = max(0, fatigue - 2);
        beats.add(Beat(fatherName, nth(hero.legacy == null ? fatherTexts : parentTexts[hero.legacy!.kind], n), 'home', gains: [restedText]));
        if (n == bondToTeach) learn(Trait.fatherLine);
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

  /// 打てる球・人との関係・戦歴が増える。[lead] は説明の前に置く文、[now] は場面で選んだ直後に見せるとき。
  void learn(Trait t, {bool now = false, String lead = ''}) {
    if (hero.has(t)) return;
    hero.known.add(t);
    final b = Beat(learnTitle(t.source.index, t.label), '$lead${t.note}', 'dawn');
    now ? beats.addFirst(b) : beats.add(b);
  }

  /// 人生を変えた経験。芯にするかを、一度だけ聞く。
  void _core(Trait t, String lead) {
    if (asked.add(t) && !hero.has(t)) beats.add(_CoreBeat(hero, t, lead));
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
    if (e == kidsCup) {
      _afterKids();
      return;
    }
    if (!auto) _remember(t);
    if (e == threeHoles) {
      _afterThree(t);
      return;
    }
    final above = rank < rivalRank;
    if (rank != rivalRank) duels[t.rivalWho][above ? 0 : 1]++;
    if (t.rivalWho == 0 && above) _high(High.rematch);
    if (touring) {
      _proResult(t, record);
      return;
    }
    records.add(record);
    if (e == qualifier || e == qualifier2) qualified = rank <= qualifyPlace;
    if (auto) {
      beats.add(Beat(e.pass > 0 ? testResult(e.name, record.passed, last: e != firstTest) : briefTitle(e.name, rank), 
          e.pass > 0 ? testText(record.passed, rivalShort[t.rivalWho], rivalRank, last: e != firstTest) : briefText(rank, rivalShort[t.rivalWho], rivalRank),
          e.pass > 0 ? (record.passed ? 'test' : 'bench') : rank <= 3 ? 'win' : rank > 15 ? 'bench' : e.art,
          big: e.pass > 0 || rank == 1,
          gains: [if (e == qualifier || e == qualifier2) qualified ? qualifiedText : notQualifiedText]));
    }

    // 12歳の秋に負けた相手に、初めて勝った日
    if (t.rivalWho == 0 && above && duels[0][0] == 1 && !t.isTest) beats.add(Beat(rematchTitle, rematchText, 'walk', big: true));
    _learnFrom(t);
    if (rank == 1 && e.grand) {
      _high(e == amateurCup ? High.amateur : High.national);
      _core(Trait.bigWin, bigWinLead);
    }
    if (e == _open && rank <= Seasons.cut && !highs.any((x) => x[1] == High.open.index)) {
      _high(High.open);
      beats.add(Beat(openEveTitle, openCutText(rank), 'crowd', big: true));
    }
    prep = 0;
    fatigue++;
    if (e.pass > 0) {
      _afterTest(t, record.passed);
      return;
    }
    final issue = _findIssue(t);
    if (issue != null && !(auto && seasonal)) {
      beats.add(Beat(newIssueTitle(issue.ability.label), t.decisions.any((d) => !d.succeeded) ? newIssueText : newIssueWeak, 'bench'));
    }
    if (seasonal) {
      _nextQuarter();
      return;
    }
    if (e == summerCup) beats.add(Beat(coachName, talentClues[hero.talent.index], 'lesson'));
    _nextMonth();
  }

  /// 自分で打った一打を、場面ごとに覚えておく。前に外した場面を決めたら、心が強くなる。
  void _remember(Tournament t) {
    for (final d in t.decisions) {
      if (d.overcame) hero.grow(Ability.mental, 3);
      memories[scenes.indexOf(d.moment.scene)] = [month, d.succeeded ? 1 : 0, d.moment.choices.indexOf(d.choice), t.rivalWho, t.event.id];
    }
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
        bestScene = [scenes.indexOf(d.moment.scene), d.moment.choices.indexOf(d.choice)];
      }
      void deed(Trait x) => _deeds[x] = (_deeds[x] ?? 0) + 1;
      if (d.wind >= 2) deed(Trait.windproof);
      if (d.moment.scene.role == Role.trouble) deed(Trait.recovery);
      if (d.day == Tournament.days && d.gap > 0 && d.choice.option.good < 0) deed(Trait.comeback);
      if (d.day == Tournament.days && d.gap <= 0) deed(Trait.holdLead);
      if (Tournament.talentFits(hero.talent, d.moment.scene, d.choice.option, wind: d.wind, day: d.day, gap: d.gap, focused: d.focused)) _talentHits++;
    }
    final own = Trait.ofTalent(hero.talent);
    if (_talentHits >= talentNeed && year > 0 && !hero.traits.contains(own)) {
      hero.carry(own);
      beats
        ..add(Beat(coachName, talentFound[hero.talent.index], 'lesson', big: true))
        ..add(Beat(coreTitle(own.label), own.note, 'dawn'));
      return;
    }
    // 1つの大会で付く評判は1つまで
    for (final (x, need) in const [(Trait.holdLead, 3), (Trait.comeback, 4), (Trait.recovery, 4), (Trait.windproof, 5)]) {
      if ((_deeds[x] ?? 0) >= need && !hero.has(x)) {
        learn(x, lead: '${deedTexts[x.index]}\n\n');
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
      seasonal ? _sitFinal() : _nextMonth();
      return;
    }
    // ライバルの合否。自分が一次で落ちた年は、見ていない所で決まる
    final seen = t.event == finalTest, back = t.event == tourTrial;
    final others = back ? <int, bool>{} : {t.rivalWho: seen ? t.rankOf(t.rival) <= finalTest.pass : _rng.nextDouble() < .5};
    if (t.second != null && !back) others[t.secondWho!] = seen ? t.rankOf(t.second!) <= finalTest.pass : _rng.nextDouble() < .6;
    final news = [for (final MapEntry(key: who, value: ok) in others.entries) rivalNews(rivalShort[who], ok)].join('\n');
    final was = road;
    if (passed) {
      beats.addAll(back
            ? [Beat(backTitle, proAgainText, 'pass', big: true)]
            : [
                Beat(proTitle, proText(news), 'pass', big: true),
                Beat(fatherName, fatherGone ? proAlone : proFather, fatherGone ? 'spring' : 'home'),
                Beat(caddie!.name, proCaddie[caddie!.index], 'caddie'),
                Beat(proStartTitle, proStartText, 'winter'),
              ]);
      // 次の12月から、プロの1年目
      do {
        month++;
      } while (month % 12 != 8);
      _setRoad(Road.tour);
      lastTry = false;
      proYear = season;
      _high(High.pass);
      if (age >= 20) _core(Trait.rebirth, latePassLead);
      _checkDream();
      if (was == Road.student) _cross(Cross.start);
      _forecast();
      return;
    }
    if (lastTry) {
      lastTry = false;
      beats.add(Beat(failedTitle, lastFail, 'lesson', big: true));
      _nextQuarter();
      return;
    }
    turnedPro.addAll([for (final MapEntry(key: who, value: ok) in others.entries) if (ok) who]);
    beats.add(Beat(failedTitle, [back ? backFailed : failedText(seen), _why(t), if (news.isNotEmpty) news, if (seen) firstKept].join('\n\n'), 'bench', big: true));
    if (was == Road.student) {
      month = 32;
      fatigue = 0;
      _cross(Cross.start);
    } else {
      _nextQuarter();
    }
  }

  // ---- 途中保存。月の初め（場面も大会も無いとき）だけ書き出せる ----

  static const saveVersion = 5;

  Map<String, Object?> toJson() {
    if (beats.isNotEmpty || tournament != null || over) throw StateError('cannot save here');
    return {
      'v': saveVersion,
      'hero': [hero.type, hero.shape.index, hero.nature.index, hero.talent.index, hero.home.index, hero.female ? 1 : 0, hero.elder],
      'legacy': hero.legacy?.toJson(),
      'name': [hero.family, hero.given],
      'body': [hero.tall, hero.late, hero.build.index],
      'abilities': hero.abilities,
      'traits': [for (final t in hero.traits) t.index],
      'known': [for (final t in hero.known) t.index],
      'asked': [for (final t in asked) t.index],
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
      'best': [bestShot, bestPercent, ...bestScene],
      'life': [proYear, prize, earned, fame, support, partner, lonely, familyDays, childYear, familyFirst, contendedYear],
      'yes': [onMain, invited, lastTry, house, dreamt, married],
      'done': [...done],
      'skips': [...skips.where((m) => m >= month)],
      'season': [
        pace, fights, slump, hurt, layoff, absent, slumps, hurts, slumpCause, remodelSeason, stagedYear, //
        slumpHeld ? 1 : 0, pit?.index ?? -1, settled ? 1 : 0, duelTold ? 1 : 0, accord,
      ],
      'log': rows,
      'trend': trend,
      'history': history,
      'waves': waves,
      'highs': highs,
      'duels': duels,
      'ways': ways,
      'road': [wayEnds, roadSince, lastWhy, noTest ? 1 : 0, brokeYear, vessel],
      'outlook': outlook,
      'pupil': pupil,
      'memories': [for (final m in memories.entries) [m.key, ...m.value]],
    };
  }

  /// 読めない形なら例外を出す。
  factory Career.fromJson(Map<String, dynamic> j, {Random? random}) {
    // 1 はプロになるまでの版、2 はプロの一生を月ごとに過ごした版、3 は高校のあとも月ごとに過ごした版、4 は名前と体の無い版。足りない項目は始めの値のまま
    if (!const [1, 2, 3, 4, saveVersion].contains(j['v'])) throw const FormatException('unknown save version');
    List<int> ints(Object? v) => (v as List).cast<int>().toList();
    final h = ints(j['hero']);
    final c = Career(Hero(h[0], List.filled(Ability.values.length, 50), Shape.values[h[1]], Nature.values[h[2]], Talent.values[h[3]], Home.values[h[4]]), random: random);
    c.hero.female = h.length > 5 && h[5] == 1;
    c.hero.elder = h.length > 6 ? h[6] : 0;
    if (j['legacy'] case final Map<String, dynamic> l) c.hero.legacy = Legacy.fromJson(l);
    if (j['name'] case final List x) {
      c.hero
        ..family = x[0] as String
        ..given = x[1] as String;
    }
    if (j['body'] == null) {
      c.hero.giveBody(c._rng);
    } else {
      final b = ints(j['body']);
      c.hero
        ..tall = b[0]
        ..late = b[1]
        ..build = Build.values[b[2]];
    }
    c.beats.clear();
    c.tournament = null;
    c.hero.abilities.setAll(0, ints(j['abilities']));
    for (final t in ints(j['traits']).map((i) => Trait.values[i])) {
      // 前の版の特性は、芯になるもののほかは「打てる球・関係・戦歴」へ移す
      t.isCore ? c.hero.traits.add(t) : c.hero.known.add(t);
    }
    c.hero.known.addAll(ints(j['known'] ?? const <int>[]).map((i) => Trait.values[i]));
    c.asked.addAll(ints(j['asked'] ?? const <int>[]).map((i) => Trait.values[i]));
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
      ..bestPercent = (best[1] as num).toDouble()
      ..bestScene = [for (final x in best.skip(2)) x as int];
    if (j['life'] == null) return c.._fromMonthly().._fromBefore();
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
    if (j['season'] == null) return c.._fromMonthly().._fromBefore();
    final s = ints(j['season']);
    c
      ..pace = s[0]
      ..fights = s[1]
      ..slump = s[2]
      ..hurt = s[3]
      ..layoff = s[4]
      ..absent = s[5]
      ..slumps = s[6]
      ..hurts = s[7]
      ..slumpCause = s[8]
      ..remodelSeason = s[9]
      ..stagedYear = s[10]
      ..slumpHeld = s[11] == 1
      ..pit = s[12] < 0 ? null : Pit.values[s[12]]
      ..settled = s[13] == 1
      ..duelTold = s[14] == 1
      ..accord = s[15]
      ..trend.addAll(ints(j['trend']));
    for (final (name, list) in [('log', c.rows), ('history', c.history), ('waves', c.waves), ('highs', c.highs)]) {
      list.addAll([for (final x in j[name] as List) ints(x)]);
    }
    for (final (i, x) in (j['duels'] as List).indexed) {
      c.duels[i].setAll(0, ints(x));
    }
    if (j['road'] == null) return c.._fromBefore();
    final r = ints(j['road']);
    c
      ..wayEnds = r[0]
      ..roadSince = r[1]
      ..lastWhy = r[2]
      ..noTest = r[3] == 1
      ..brokeYear = r[4]
      ..vessel = r[5]
      ..ways.addAll([for (final x in j['ways'] as List) ints(x)])
      ..outlook.addAll(ints(j['outlook']))
      ..pupil.addAll(ints(j['pupil']));
    for (final x in j['memories'] as List) {
      final m = ints(x);
      c.memories[RangeError.checkValueInInterval(m[0], 0, scenes.length - 1)] = m.sublist(1);
    }
    return c;
  }

  /// 高校のあとも月ごとに過ごしていた版から。季節の頭に合わせる。
  void _fromBefore() {
    if (pro) {
      road = Road.tour;
      roadSince = proYear;
    } else if (road != Road.student) {
      remodelEnds = -1;
      while (month % 3 != 2) {
        month--;
      }
      roadSince = min(3, season);
    } else {
      return;
    }
    lastTry = false;
    // 前の版で育てた力が、いきなりしぼまないように
    vessel = max(vesselBase, hero.abilities.reduce((a, b) => a + b) ~/ 12);
    skips.clear();
    // 18歳の分かれ道は、もう済んでいる
    ways.add([Cross.start.index, (pro ? Way.dive : Way.values.byName(road.name)).index, season, 2]);
    _forecast();
  }

  /// 月ごとに過ごしていた版の途中から、続きを始める。プロなら、季節の頭に合わせる。
  void _fromMonthly() {
    for (final r in records) {
      if (r.rank != r.rivalRank) duels[r.rival][r.rank < r.rivalRank ? 0 : 1]++;
    }
    if (duels[0][0] > 0) _high(High.rematch);
    if (!pro) return;
    remodelEnds = -1;
    while (month % 3 != 2) {
      month--;
    }
    skips.clear();
    fatigue = min(fatigue, 5);
    pace = quarter == Quarter.off ? 0 : (quarter.index - 1) * 100 ~/ 3;
    for (var s = proYear; s < season; s++) {
      final all = [for (final r in records) if ((r.month + 4) ~/ 12 == s && r.event.tier != EventTier.amateur) r];
      if (all.isEmpty) continue;
      final best = all.map((r) => r.rank).reduce(min), main = all.any((r) => r.event.tier == EventTier.main);
      history.add([s, main ? 1 : 0, all.length, all.where((r) => r.rank <= Seasons.cut).length, best, all.where((r) => r.rank == 1).length, min(90, best * 5)]);
    }
    _high(High.pass);
    if (wins > 0) _high(High.firstWin);
    if (majors > 0) _high(High.abroad);
  }
}

/// [n] 回目に見せる文。使い切ったら、終わりの3つを回す。
T nth<T>(List<T> list, int n) => n <= list.length ? list[n - 1] : list[list.length - 3 + (n - list.length - 1) % 3];

const qualifyPlace = 10;
