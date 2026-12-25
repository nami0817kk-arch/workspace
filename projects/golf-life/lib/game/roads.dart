part of 'career.dart';

/// 人生の章が変わる分かれ道の種類。18歳・勝てない年・初勝利・大けが・家族。途中保存に使うので並びを変えない。
enum Cross { start, wall, peak, body, home }

/// 分かれ道で選んだ道。[years] 年たつと、うまくいったかが分かる（0 は、選んだときに決まる）。
/// 途中保存に使うので並びを変えない。文は [wayTexts] と同じ順。
enum Way {
  trainee(0), college(0), worker(0), //
  dive(2, boost: .8), grow(2, absent: 1), campus(3, boost: -.6),
  rebuild(2), lastYear(1, boost: 2.5), leave(0), amateur(0), again(0), teach(0),
  overseas(3, boost: .4), guard(3, boost: .8), near(3, absent: 2, boost: .4),
  surgery(1), endure(0),
  less(2, absent: 2), together(2, boost: .8), choose(2, absent: 3, boost: 1);

  const Way(this.years, {this.absent = 0, this.boost = 0});

  /// 続く年数と、季節ごとに減る試合と、試合の日の調子への足し引き。
  final int years, absent;
  final double boost;
  String get label => wayTexts[index].$1;
  String get option => '$label\n$stanceGood：${wayTexts[index].$2}\n$stanceBad：${wayTexts[index].$3}';
}

/// プロになる前・離れたあとの1年と、分かれ道・教え子・見通し。
extension Roads on Career {
  static const maxCross = 5, collegeYears = 4;

  /// いまツアーで戦っているか。
  bool get touring => road == Road.tour;

  /// 季節ごとに過ごすか。高校のあいだだけ、月ごと。
  bool get seasonal => road != Road.student;
  int get roadYears => season - roadSince + 1;
  bool get firstPassed => records.any((r) => r.event == firstTest && r.passed);
  Event get _open => events[hero.female ? 39 : 26];

  // ---- 見通しと、理由 ----

  /// 届くかどうかの、本当の所。0が届く、1が見込みはある、2がまだ遠い。線は、一生を何百回も回して合わせた。
  int get _truth {
    final e = touring ? events[(onMain ? 45 : 44) + (hero.female ? 2 : 0)] : finalTest;
    final edge = e.fit(hero) + (touring ? _boost : 0) - e.field;
    final (sure, some) = !touring ? (0, -5) : onMain ? (-15, -19) : (-10.5, -14.5);
    return edge > sure ? 0 : edge > some ? 1 : 2;
  }

  /// 年の初めに、2人が見通しを言う。長い付き合いの人ほど当たる。父は、少し甘い。
  void _forecast() {
    final truth = _truth;
    int say(int bond, int lean) => _rng.nextDouble() < min(.92, .5 + bond * .05) ? truth : (truth + lean).clamp(0, 2);
    outlook
      ..clear()
      ..addAll([say(bond[touring ? Spend.caddie : Spend.coach]!, _rng.nextBool() ? 1 : -1), if (!fatherGone) say(bond[Spend.father]!, -1)]);
  }

  /// 見通しを言う人の顔と言葉。
  List<(String, String)> get outlookLines => [
        for (final (i, k) in outlook.indexed)
          i == 0 ? (touring ? caddie?.art ?? 'coach' : 'coach', outlookTexts[touring ? (onMain ? 2 : 1) : 0][k]) : ('father', outlookFather[k]),
      ];

  String get outlookText => [for (final (i, x) in outlookLines.indexed) outlookSays(i == 1 ? fatherName : touring ? caddie?.name ?? coachName : coachName, x.$2)].join('\n\n');

  /// 季節の1枚の文。年ごとに替わる。
  String _told(Stance s) => stanceAfter[s.name]![season % stanceAfter[s.name]!.length];

  /// 届かなかった理由を1つと、次にすること。
  String _why(Tournament t) {
    final missed = [for (final d in t.decisions) if (!d.succeeded) d.choice.option.ability];
    if (t.gap <= 1 || t.me.skill - t.event.field - t.rise > -7) return whyLuck;
    if (fatigue >= 6) return whyTired;
    final a = (missed.isEmpty ? demandsOf(t.event) : missed).reduce((x, y) => hero[x] <= hero[y] ? x : y);
    final again = lastWhy == a.index;
    lastWhy = a.index;
    if (issues.length < Career.maxIssues && issues.every((i) => i.ability != a)) issues.add(Issue(a));
    return missed.isEmpty ? whyShort(a.label, again) : whyMissed(a.label, missed.where((x) => x == a).length, again);
  }

  /// シーズンが思うようにいかなかった理由。
  String _whySeason(int over) {
    if (rows.any((r) => r[1] == 0)) return whyAbsent;
    if (slumping || aching) return whyPit;
    if (over <= 4) return whyLuck;
    if (fatigue >= 7) return whyTired;
    final a = Ability.values.reduce((x, y) => hero[x] <= hero[y] ? x : y), again = lastWhy == a.index;
    lastWhy = a.index;
    return whyShort(a.label, again);
  }

  // ---- 分かれ道 ----

  Way? get way => wayEnds >= season && ways.isNotEmpty ? Way.values[ways.last[1]] : null;
  double get _wayBoost => way?.boost ?? 0;
  bool _had(Cross k) => ways.any((w) => w[0] == k.index);

  List<Way> _optionsFor(Cross k) => switch (k) {
        Cross.start => touring ? const [Way.dive, Way.grow, Way.campus] : const [Way.trainee, Way.worker, Way.college],
        Cross.wall => touring ? const [Way.rebuild, Way.lastYear, Way.leave] : [if (!pro) noTest ? Way.again : Way.amateur, Way.rebuild, Way.teach],
        Cross.peak => const [Way.overseas, Way.guard, Way.near],
        Cross.body => const [Way.surgery, Way.endure, Way.teach],
        Cross.home => const [Way.less, Way.together, Way.choose],
      };

  void _cross(Cross k, {bool byAge = false, String lead = ''}) {
    final list = _optionsFor(k), at = season;
    final text = byAge ? crossByAge(age) : crossTexts[k == Cross.start && touring ? 5 : k == Cross.wall && !touring ? 6 : k.index];
    // 分かれ道の前には、2人の見立てを聞ける
    if (k == Cross.start || k == Cross.wall) {
      _forecast();
      beats.add(Beat(outlookTitle, outlookText, touring ? 'walk' : 'lesson'));
    }
    beats.add(Beat(crossTitle, '$lead$text', const ['grad', 'bench', 'dawn', 'bench', 'family'][k.index], big: true, options: [
      for (final w in list) w.option,
    ], onPick: (i) => _take(k, list[i], at)));
  }

  /// 条件の合う分かれ道があれば、年の初めに出す。
  bool _crossroads() {
    if (road == Road.teacher || road == Road.college || ways.length >= maxCross) return false;
    final since = season - (ways.isEmpty ? 3 : ways.last[2]);
    if (touring && wins > 0 && !_had(Cross.peak)) {
      _cross(Cross.peak);
      return true;
    }
    if (since < 3) return false;
    if (!_had(Cross.home) && (hasChild || _did(_Scene.fatherOld))) {
      _cross(Cross.home);
      return true;
    }
    final past = [for (final x in history.reversed.take(4)) x[5]];
    if (since >= 4 && past.length == 4 && past.every((w) => w == 0)) {
      _cross(Cross.wall);
      return true;
    }
    if (since < 8) return false;
    _cross(touring && wins > 0 ? Cross.peak : Cross.wall, byAge: true);
    return true;
  }

  void _take(Cross k, Way w, int at) {
    ways.add([k.index, w.index, at, w.years == 0 ? 2 : -1]);
    wayEnds = w.years == 0 ? -1 : season + w.years - 1;
    var after = wayTexts[w.index].$4;
    switch (w) {
      case Way.trainee || Way.worker || Way.college:
        _setRoad(Road.values.byName(w.name));
        if (w == Way.trainee) _growAll(1);
        _forecast();
      case Way.leave:
        _setRoad(Road.worker);
        noTest = false;
        _forecast();
      case Way.amateur || Way.again:
        noTest = w == Way.amateur;
      case Way.teach:
        _after(w.label, after, 'lesson');
        _toTeach();
        return;
      case Way.rebuild:
        for (final a in Career._swing) {
          hero.grow(a, -3);
        }
      case Way.overseas:
        invited = true;
        money = max(0, money - 300);
      case Way.near || Way.less:
        familyFirst++;
        support += 2;
      case Way.surgery:
        layoff = 4;
        hurt = fatigue = 0;
      case Way.endure:
        hurt = 4;
      case Way.together:
        money = max(0, money - 200);
        support++;
      case Way.campus:
        support++;
      case Way.lastYear || Way.dive || Way.grow || Way.guard || Way.choose:
        break;
    }
    if (w == Way.surgery) _layOff();
    _after(w.label, after, const {Way.surgery: 'spring', Way.overseas: 'links', Way.near: 'home', Way.less: 'home', Way.together: 'family', Way.worker: 'work', Way.leave: 'work'}[w] ?? 'dawn');
  }

  void _setRoad(Road r) {
    road = r;
    roadSince = season;
    onMain = invited = false;
    slump = hurt = layoff = absent = fights = pace = prize = 0;
    rows.clear();
    trend.clear();
  }

  /// 選んだ道が、うまくいったか。年の終わりに、期限の来た道だけ。[kept] は、その年の線に届いたか。
  void _judgeWay({required bool kept}) {
    if (ways.isEmpty || ways.last[3] != -1 || season <= wayEnds) return;
    final w = Way.values[ways.last[1]], calm = (hero[Ability.mental] - 65) * .01;
    final ok = w == Way.lastYear
        ? kept
        : _rng.nextDouble() <
            .5 +
                switch (w) {
                  Way.dive || Way.rebuild || Way.overseas => calm,
                  Way.grow || Way.guard || Way.choose => (4 - fatigue) * .05,
                  Way.surgery => (33 - age) * .02,
                  _ => min(support, 6) * .04 - .1,
                };
    ways.last[3] = ok ? 1 : 0;
    final (_, _, _, _, good, bad) = wayTexts[w.index];
    if (ok) vessel += w == Way.rebuild ? 10 : 6;
    beats.add(Beat(w.label, ok ? good : bad, ok ? 'dawn' : 'bench', big: true));
    switch (w) {
      case Way.lastYear when !ok:
        // 自分との約束を守る
        _setRoad(Road.worker);
        _forecast();
      case Way.rebuild || Way.grow || Way.surgery:
        for (final a in Career._swing) {
          hero.grow(a, ok ? (w == Way.rebuild ? 7 : 3) : (w == Way.surgery ? -3 : 0));
        }
      case Way.less || Way.near || Way.together || Way.campus:
        support += ok ? 2 : -1;
      case _:
        hero.grow(Ability.mental, ok ? 6 : -3);
        if (ok) _growAll(1);
    }
  }

  // ---- ツアーの外の1年 ----

  /// 研修生・大学・働きながらの、春から秋。
  void _roadSeason(Stance s) {
    beats.add(Beat(quarterTitle(quarter.index, age), _told(s), road == Road.worker && s.pay > 0 ? 'work' : quarterArt, gains: [if (s.pay > 0) earnedText(s.pay), ..._grownText()]));
    final e = switch (s) {
      Stance.cup => road == Road.college ? collegeCup : road == Road.worker ? cityCup : monthlyCup,
      Stance.amateur => amateurCup,
      Stance.openTry => _open,
      // 一次に受かっていれば、次の年からは最終だけ
      Stance.test => firstPassed ? finalTest : firstTest,
      Stance.back => tourTrial,
      _ => null,
    };
    if (e == null) {
      _nextQuarter();
      return;
    }
    if (e.pass > 0) _testFee();
    final t = _enter(e);
    // 何度目かのテストは、線に手が届く年だけ、最終日を自分で戦う
    if (e.kind == EventKind.big && e.pass > 0) {
      t.playFirstDay();
      if (t.gap <= 3) {
        t.decisions.clear();
        tournament = t;
        beats.add(Beat(e.name, '${eventIntro(e.note, prep, e == finalTest ? eveFinal : '')}\n\n${lineLabel(t.gap)}。', e.art, big: true));
        return;
      }
    }
    if (e == amateurCup || e == _open) {
      t.playFirstDay();
      final firstTime = !records.any((r) => r.event == e);
      if (t.gap <= (e == amateurCup ? 3 : 5) || firstTime && e == _open) {
        t.decisions.clear();
        tournament = t;
        beats.add(Beat(e == amateurCup ? amateurEveTitle : openEveTitle, '${e == amateurCup ? amateurEve : openEve}\n\n${contentionTitle(t.gap)}。', e.art, big: true));
        return;
      }
    }
    t.playOut();
    tournament = t;
    finishTournament(auto: true);
  }

  /// 最終テスト。一次を通ったあとと、教え子に背中を押された年に受ける。
  void _sitFinal() {
    beats.add(Beat(finalTest.name, eventIntro(finalTest.note, prep, eveFinal), finalTest.art));
    tournament = _enter(finalTest);
  }

  void _closeRoadYear() {
    final mine = [for (final r in records) if ((r.month + 4) ~/ 12 == season - 1 && r.month >= 32) r];
    final best = mine.fold(0, (a, r) => a == 0 || r.rank < a ? r.rank : a), won = mine.where((r) => r.rank == 1).length;
    history.add([season - 1, 2, mine.length, 0, best, won, best == 0 ? 40 : best]);
    _age();
    _judgeWay(kept: true);
    money += const {Road.trainee: 15, Road.worker: 50, Road.college: 15}[road]! + const [30, 10, 0][hero.home.index];
    // 自分が受けないあいだにも、ライバルは先へ行く
    for (final i in [0, 1]) {
      if (!turnedPro.contains(i) && _rng.nextDouble() < .4) turnedPro.add(i);
    }
    if (age >= 50) {
      _endTeacher();
      return;
    }
    if (road == Road.college && roadYears > collegeYears) {
      vessel += 6;
      beats.add(Beat(collegeEndTitle, collegeEndText, 'grad', options: [
        for (final w in const [Way.trainee, Way.worker]) w.option,
      ], onPick: (k) => _take(Cross.start, const [Way.trainee, Way.worker][k], season)));
      return;
    }
    _forecast();
  }

  // ---- 教える道 ----

  /// 教え子［名前と気質・年・腕前（0〜100）・信頼・勝ち］。いなければ空。
  String get pupilName => pupilNames[pupil[0]];

  void _toTeach() {
    _setRoad(Road.teacher);
    noTest = true;
    wayEnds = -1;
    pit = null;
    fatigue = 0;
    // 教える1年は、冬と夏の2回だけ
    if (quarter == Quarter.early || quarter == Quarter.late) month += 3;
    if (age > 46) {
      _endTeacher();
      return;
    }
    final k = _rng.nextInt(pupilNames.length);
    pupil
      ..clear()
      ..addAll([k, 18 - min(8, 50 - age), 34 + _rng.nextInt(8), 1, 0]);
    beats.add(Beat(pupilMeetTitle, '${pro ? teacherTextPro : teacherText}\n\n${pupilMeet[k]}', 'heir', big: true));
  }

  void _coach(Stance s) {
    final (skill, trust) = switch (s) { Stance.tBase => (6, 0), Stance.tFree => (4, 1), Stance.tTough => (8, -1), _ => (2, 2) };
    // 気質に合う教え方は、よく伸びる。うつむく子は話を、負けん気の子は厳しさを、考える子は自由を欲しがる
    final fits = s == const [Stance.tListen, Stance.tTough, Stance.tFree][pupil[0]];
    pupil
      ..[2] = (pupil[2] + skill + (fits ? 4 : 0) + min<int>(3, support ~/ 3)).clamp(0, 100)
      ..[3] = (pupil[3] + trust + (fits ? 1 : 0)).clamp(0, 6);
    beats.add(Beat(s.label, '${_told(s)}${fits ? '\n\n$pupilFits' : ''}', 'lesson', gains: [pupilGrew(pupilName, fits)]));
    if (quarter == Quarter.middle) {
      _pupilMatch();
      if (lastTry) {
        prep = 2;
        _sitFinal();
        return;
      }
    }
    _nextQuarter();
  }

  /// 教え子の試合。助言を1つ選んで、見守る。[test] はプロテスト。
  void _pupilMatch({bool test = false}) {
    final scene = _rng.nextInt(3), who = pupilName;
    beats.add(Beat(test ? pupilTestTitle(who) : pupilMatchTitle(who, pupil[1]), '${test ? pupilTestText : pupilMatchText[pupil[1] % pupilMatchText.length]}\n\n${pupilScenes[scene]}', test ? 'test' : 'crowd', big: test, options: pupilAdvice, onPick: (k) {
      // 場面に合う助言と、気質に合う助言。どちらも外すと、言葉が重荷になる
      final fit = (k == scene ? 1 : 0) + (k == const [1, 0, 2][pupil[0]] ? 1 : 0);
      final ok = _rng.nextDouble() * 100 < pupil[2] * (test ? .55 : .5) + pupil[3] * 4 + const [-14, 6, 18][fit];
      if (ok) {
        pupil[4]++;
        _high(test ? High.pupilPro : High.pupilWin);
      }
      pupil[3] = (pupil[3] + (fit > 0 ? 1 : 0)).clamp(0, 6);
      pupil[2] = (pupil[2] + (ok ? 4 : 2)).clamp(0, 100);
      _after(who, test ? (ok ? pupilPassed : pupilFailed) : '${pupilHeard[fit]}\n\n${ok ? pupilWon : pupilLost}', ok ? 'win' : 'heir');
      if (test) _endTeacher();
    }));
  }

  void _closeTeachYear() {
    _age();
    money += 60;
    pupil[1]++;
    // 教え子のプロテストを見届けたら、この人生も終わる
    if (pupil[1] >= 18 || age >= 50) _pupilMatch(test: true);
  }

  void _endTeacher() {
    ending = pro ? Ending.pro : Ending.teacher;
    beats.add(Beat(teacherEndTitle, pupil.isEmpty ? workerEndText : pro ? teacherEndPro : teacherEndText, pupil.isEmpty ? 'dawn' : 'lesson', big: true));
  }

  // ---- 氷室との、3ホール ----

  /// 大きな舞台で並べなかった2人の決着。友でも宿敵でも、つながりの濃い2人にだけ来る。
  void _callThree() {
    settled = true;
    beats.add(Beat(threeTitle, threeText(duels[0][0], duels[0][1]), 'walk', big: true));
    tournament = _enter(threeHoles, who: 0);
  }

  void _afterThree(Tournament t) {
    final won = t.outcome == Outcome.won;
    duels[0][won ? 0 : 1]++;
    duelTold = true;
    beats.add(Beat(duelTitle, duelResult(won, duels[0][0], duels[0][1], friendship[0] >= 0), won ? 'pass' : 'walk', big: true));
    _high(High.duel);
    _core(Trait.duel, duelLead);
  }
}
