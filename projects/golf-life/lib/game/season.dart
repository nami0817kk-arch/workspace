part of 'career.dart';

/// プロの1年は、12月から始まる4つの季節。
enum Quarter { off, early, middle, late }

/// 季節ごとの決断。文は [stanceTexts] と同じ順。途中保存に使うので並びを変えない。
enum Stance {
  weak(0, 3), polish(0, 2), remodel(0, 3), ease(0, 1, near: true), //
  many(10, 4, drill: 1, prep: 0), steady(7, 1), few(4, -1, drill: 3, prep: 2),
  abroad(6, 4), home(8, 2), train(4, 1, drill: 6, prep: 2), family(3, -4, drill: 1, prep: 2, near: true),
  push(9, 4, drill: 1, prep: 0), hold(6, 1), rest(3, -4, prep: 2, near: true),
  // そのときの体調・順位・家族・人との仲で現れる手
  mind(0, 1, mental: 7), body(0, -1, drill: 3), rivalCamp(0, 3, drill: 7), south(0, 1, drill: 8, pay: -300), lesson(0, 2, drill: 1, pay: 200), homeWinter(0, -1, near: true),
  guest(7, 2, drill: 1), scout(5, 0, prep: 3),
  chase(8, 3, drill: 1, mental: 4), kid(5, -2, near: true, prep: 2), fatherRound(5, -1, near: true),
  allIn(4, 1, prep: 3), crown(9, 4, drill: 1), young(6, 1, drill: 1, mental: 4),
  // ツアーの外の1年
  tutor(0, 1, drill: 8, pay: -45), night(0, 2, drill: 1, pay: 60), morning(0, 3, drill: 5), mates(0, 1, drill: 4, mental: 2),
  cup(0, 2, drill: 3), job(0, 0, drill: 1, pay: 40), study(0, -1, pay: 15, near: true), bag(0, 1, pay: 20, mental: 2),
  amateur(0, 3, drill: 2, prep: 2), openTry(0, 3, drill: 1), camp(0, 2, drill: 6),
  test(0, 3, drill: 2, prep: 2), wait(0, -1, drill: 5),
  // 教える道
  tBase(0, 0), tFree(0, 0), tTough(0, 0), tListen(0, 0),
  // ツアーを離れたプロの、秋
  back(0, 3, drill: 2, prep: 2);

  const Stance(this.weeks, this.tire, {this.drill = 2, this.prep = 1, this.pay = 0, this.mental = 0, this.near = false});

  /// 出る試合の数と、増える疲れ。
  final int weeks, tire;

  /// 練習の量・大会への備え・お金の出入り・心の伸び。[near] は、家族のそばにいる手。
  final int drill, prep, pay, mental;
  final bool near;

  /// いつもは出ない、今だけの手か。
  bool get rare => index >= mind.index && index <= young.index;
  String get label => stanceTexts[index].$1;
  String get gain => stanceTexts[index].$2;
  String get cost => stanceTexts[index].$3;
}

/// どん底の種類。途中保存に使うので並びを変えない。
enum Pit { slump, hurt, fall }

/// 一代記に残る名場面。途中保存に使うので並びを変えない。文は [highTexts] と同じ順。
enum High {
  rematch('walk', 3), national('win', 5), pass('pass', 6), firstWin('win', 7), openWin('crowd', 8), abroad('links', 10), //
  rebirth('dawn', 9), duel('walk', 7), homework('home', 10), family('family', 2), //
  lowerWin('win', 5), amateur('win', 8), open('crowd', 7), pupilWin('heir', 5), pupilPro('heir', 8);

  const High(this.art, this.weight);
  final String art;
  final int weight;
}

/// プロの1年。4つの決断と、毎週の試合と、人生の波。
extension Seasons on Career {
  static const keepRank = 60, upRank = 12, finalRank = 30, majorRank = 8, cut = 22, maxFights = 2;
  static const weeklyIds = {44, 45, 46, 47};
  static const _named = [
    [[22, 23], [24], [25, 26, 27]],
    [[34, 35], [36, 37], [38, 39, 40]],
  ];
  static const _lower = [[0, 1], [2], [3]];

  Quarter get quarter => Quarter.values[(month + 4) % 12 ~/ 3];
  int get season => (month + 4) ~/ 12;
  int get proNo => season - proYear + 1;
  bool get slumping => slump > 0;
  bool get aching => hurt > 0;

  /// いまの体調・順位・家族・人との仲で選べる3つ。要になる手を1つ、今だけの手を2つまで、残りはいつもの手。
  List<Stance> get stances {
    if (road == Road.teacher) {
      const all = [Stance.tBase, Stance.tFree, Stance.tTough, Stance.tListen];
      return [for (var i = 0; i < 3; i++) all[(season + quarter.index + i) % 4]];
    }
    final tired = fatigue >= 5, near = moneyRank - lineRank;
    final (List<Stance> usual, List<(Stance, bool)> rare) = touring
        ? switch (quarter) {
            Quarter.off => (
                [if (tired) Stance.ease, season.isEven ? Stance.weak : Stance.polish, season.isEven ? Stance.polish : Stance.weak, Stance.ease],
                [
                  (Stance.remodel, !slumping && age >= 21 && age < 40 && season - remodelSeason >= 5),
                  (Stance.mind, slumping || lastWhy == Ability.mental.index || hero[Ability.mental] < 60),
                  (Stance.body, hurts > 0 || age >= 33),
                  (Stance.rivalCamp, friendship[0] >= 2 && age < 42),
                  (Stance.south, money >= 1500),
                  (Stance.lesson, money < 400),
                  (Stance.homeWinter, partner >= 0),
                ]
              ),
            Quarter.early => (
                [tired ? Stance.few : Stance.steady, Stance.many, Stance.few, Stance.steady],
                [(Stance.guest, fame >= 25), (Stance.scout, bond[Spend.caddie]! >= 8)],
              ),
            Quarter.middle => (
                [invited ? Stance.abroad : Stance.home, if (tired) Stance.family, Stance.train, Stance.home, Stance.family],
                [(Stance.chase, friendship[0] <= -2 || settled), (Stance.kid, childAge >= 3), (Stance.fatherRound, !fatherGone && age >= 26)],
              ),
            Quarter.late => (
                [near.abs() <= 12 ? Stance.push : Stance.hold, Stance.rest, Stance.hold, Stance.push],
                [(Stance.allIn, near.abs() <= 25), (Stance.crown, onMain && moneyRank <= 15), (Stance.young, age >= 35)],
              ),
          }
        : switch (quarter) {
            Quarter.off => (
                [if (tired) Stance.ease, Stance.weak, Stance.polish, Stance.ease],
                [
                  (Stance.tutor, money >= 60),
                  (Stance.night, road == Road.worker),
                  (Stance.morning, road == Road.trainee),
                  (Stance.mates, road == Road.college),
                  (Stance.homeWinter, partner >= 0),
                ]
              ),
            Quarter.early => (
                [Stance.cup, Stance.camp, const {Road.worker: Stance.job, Road.college: Stance.study}[road] ?? Stance.bag],
                [(Stance.morning, road == Road.worker && !tired)],
              ),
            Quarter.middle => (
                [pro ? Stance.openTry : Stance.amateur, Stance.camp, const {Road.worker: Stance.job, Road.college: Stance.study}[road] ?? Stance.bag],
                [(Stance.openTry, _open.fit(hero) >= 74), (Stance.family, partner >= 0)],
              ),
            Quarter.late when pro => (const [Stance.back, Stance.cup, Stance.camp], const <(Stance, bool)>[]),
            Quarter.late => ([if (!noTest) Stance.test, Stance.cup, Stance.wait, if (noTest) Stance.job], const <(Stance, bool)>[]),
          };
    final now = [for (final (s, on) in rare) if (on) s], picked = <Stance>{usual.first};
    for (var i = 0; i < min(2, now.length); i++) {
      picked.add(now[(season + i) % now.length]);
    }
    return {...picked, ...usual}.take(3).toList();
  }

  bool get canRetire => seasonal && road != Road.teacher && !over && quarter == Quarter.off && age >= 33;

  /// プロなら人生を締めくくり、そうでなければ教える道へ移る。
  void retire() => touring ? _farewell() : _toTeach();

  /// 今の賞金の順位。季節の途中では、その時点までの線と比べる。女子は賞金が小さいぶん、線も低い。
  int get moneyRank {
    final p = prize / (hero.female ? Event.womenRate : 1) / max(.05, pace / 100);
    final line = onMain ? const [(1, 15000), (8, 6500), (30, 2600), (60, 1150), (110, 0)] : const [(1, 900), (12, 330), (40, 90), (90, 0)];
    if (p >= line.first.$2) return 1;
    for (var i = 1; i < line.length; i++) {
      final (r0, p0) = line[i - 1];
      final (r1, p1) = line[i];
      if (p >= p1) return (r1 - (r1 - r0) * (p - p1) / (p0 - p1)).round();
    }
    return line.last.$1;
  }

  /// 来年もいまの場所にいる（下部なら上がる）ための線。
  int get lineRank => lineRankFor(onMain);

  // ---- 決断 ----

  void decide(Stance s) {
    if (!seasonal || over || beats.isNotEmpty || tournament != null) throw StateError('the season is not ready');
    // がっしりした体は、詰めこむと疲れやすい
    fatigue = (fatigue + s.tire + (hero.build == Build.solid && s.tire >= 4 ? 1 : 0)).clamp(0, 10);
    prep = s.prep;
    _before = [...hero.abilities];
    if (road == Road.teacher) {
      _coach(s);
      return;
    }
    _people(s);
    money = max(0, money + s.pay);
    hero.grow(Ability.mental, s.mental);
    if (quarter == Quarter.off) {
      _winter(s);
      return;
    }
    _drill(s.drill);
    if (s == Stance.guest) {
      money += fame * 6;
      _fame(5);
    }
    if (!touring) {
      _roadSeason(s);
      return;
    }
    _row = [quarter.index, 0, 0, 0, 0, s.index];
    _earnedNow = 0;
    _queue
      ..clear()
      ..addAll(_weeks(s));
    _planned = _queue.length;
    _playWeeks();
  }

  /// 弱い所を選びながら練習する。
  void _drill(int n) {
    for (var i = 0; i < n; i++) {
      final some = [for (var k = 0; k < 4; k++) Ability.values[_rng.nextInt(12)]];
      final a = some.reduce((a, b) => hero[a] <= hero[b] ? a : b);
      hero.grow(a, gainFor(a));
    }
  }

  void _people(Stance s) {
    bond[Spend.caddie] = bond[Spend.caddie]! + 1;
    if (partner >= 0) bond[Spend.partner] = bond[Spend.partner]! + 1;
    if (s == Stance.weak || s == Stance.remodel) _know(Spend.coach, Trait.coachRhythm);
    if (s == Stance.rivalCamp) friendship[0]++;
    if (s.near) {
      lonely = 0;
      if (partner >= 0) support++;
      if (!fatherGone) _know(Spend.father, Trait.fatherLine);
    } else {
      // 旅に出ない暮らしなら、会える日は多い
      lonely += touring ? 3 : 1;
    }
  }

  void _know(Spend who, Trait t) {
    final n = bond[who] = bond[who]! + 1;
    if (n >= Career.bondToTeach) learn(t);
  }

  void _winter(Stance s) {
    switch (s) {
      case Stance.weak:
        for (final i in issues) {
          hero.grow(i.ability, 5);
        }
        _drill(issues.isEmpty ? 6 : 4);
        issues.clear();
      case Stance.polish:
        for (final a in hero.best) {
          hero.grow(a, gainFor(a) + 1);
        }
        _drill(3);
        hero.grow(Ability.mental, 3);
      case Stance.remodel:
        remodelSeason = season;
        for (final a in Career._swing) {
          hero.grow(a, -2);
        }
      case Stance.body:
        hero.grow(Ability.driveDistance, 4);
        _drill(s.drill);
      case _:
        _drill(s.drill);
    }
    // 冬のあいだに、体は休まる
    fatigue = max(0, fatigue - (s == Stance.ease ? 8 : 6));
    beats.add(Beat(s.label, s.index < 4 ? nth(winterTexts[s.index], touring ? proNo : roadYears) : _told(s), s.near ? 'home' : const {Stance.weak: 'lesson', Stance.remodel: 'lesson', Stance.tutor: 'lesson', Stance.night: 'work', Stance.rivalCamp: 'walk', Stance.south: 'sea'}[s] ?? 'winter',
        gains: [if (s.pay > 0) earnedText(s.pay), ..._grownText()]));
    _nextQuarter();
  }

  List<String> _grownText() {
    final up = [for (final a in Ability.values) if (hero[a] > _before[a.index]) a]
      ..sort((a, b) => (hero[b] - _before[b.index]).compareTo(hero[a] - _before[a.index]));
    return [for (final a in up.take(2)) grewText(a.label, hero[a] - _before[a.index])];
  }

  // ---- 毎週の試合 ----

  static bool _isFinal(Event e) => e.id == 27 || e.id == 40;

  List<Event> _weeks(Stance s) {
    final w = hero.female ? 1 : 0, q = quarter.index - 1;
    final week = events[(onMain ? 45 : 44) + w * 2];
    final named = [
      for (final i in onMain ? _named[w][q] : [for (final x in _lower[q]) (w == 1 ? 30 : 18) + x]) events[i],
      if (s == Stance.abroad) ...[events[w == 1 ? 41 : 28], events[w == 1 ? 42 : 29]],
      // 名選手の子には、下部のうちから国内の招待が1つ届く
      if (!onMain && q == 1 && hero.legacy?.kind == 0 && proNo <= 2) events[w == 1 ? 35 : 23],
    ];
    // 絞る季節は、名のある大会を1つ見送る
    if (named.length > 1 && s.weeks <= 4) named.remove(named.where((e) => !e.grand && !_isFinal(e)).firstOrNull);
    final n = max(named.length + 1, (onMain ? s.weeks : (s.weeks * .6).round()) - absent - (way?.absent ?? 0));
    absent = 0;
    final list = List.filled(n - named.length, week, growable: true);
    for (final (i, e) in named.indexed) {
      // 秋は、大きな大会のあとに、出場権の決まる1試合と最終戦が来る
      list.insert(q < 2 ? min(list.length, 1 + i * 2) : _isFinal(e) ? list.length : list.length - 1, e);
    }
    return list;
  }

  Tournament _enter(Event e, {int? who}) => Tournament(
        hero,
        e,
        random: Random(_rng.nextInt(1 << 31)),
        prep: prep,
        fatigue: fatigue,
        rivalWho: who ?? rival,
        secondWho: who == null ? secondRival : null,
        caddie: caddie,
        caddieBond: bond[Spend.caddie]!,
        boost: _boost + _roots(e),
        rise: e.pass > 0 ? Event.adultRise : e.tier == EventTier.amateur ? Event.amateurRise : 0,
        burden: _burden,
        past: _past,
        parentMisses: _parentMisses,
      );

  /// 支えてくれる人と、帰る家。試合の日の調子に入る。不調とけがは、ここから引く。
  double get _boost => _wayBoost + min(support, 5) * .4 + (house ? .8 : 0) - (slumping ? 7 : 0) - (aching ? 4 : 0);

  /// 名選手の子は、何かを勝つまで比べられる。そうでない親なら、少し気楽。
  double get _burden => switch (hero.legacy?.kind) { null => 0, 0 => wins + majors == 0 ? 3 : 0, _ => -.5 };

  /// 親子の宿題。親の勝てなかった大会。
  Event? get homework => hero.legacy?.homework(female: hero.female);

  void _playWeeks() {
    while (_queue.isNotEmpty) {
      final e = _queue.removeFirst(), q = quarter.index;
      if (_isFinal(e) && moneyRank > finalRank) continue;
      final last = q == 3 && _queue.where((x) => !_isFinal(x)).isEmpty && !_isFinal(e);
      final settle = !settled && duels[0][0] + duels[0][1] >= 8 && age >= 29 && e.tier == EventTier.main && !slumping;
      final t = _enter(e, who: settle ? 0 : null);
      final intro = _stage(t, last: last, settle: settle);
      pace = ((q - 1 + (_planned - _queue.length) / _planned) / 3 * 100).round();
      if (intro != null) {
        fights++;
        _dawn = t.day == Tournament.days ? t.gap : 99;
        t.decisions.clear();
        tournament = t;
        beats.add(intro);
        return;
      }
      t.playOut();
      _book(Record(e, month, t.finalRank, t.me.total, t.rivalWho, t.rankOf(t.rival)));
      if (e.grand) _findIssue(t);
    }
    _closeQuarter();
  }

  /// 自分で戦う大会なら、その前の場面を返す。
  Beat? _stage(Tournament t, {required bool last, required bool settle}) {
    final e = t.event;
    final mine = records.where((r) => r.month >= proYear * 12 - 4);
    bool first(EventTier tier) => !mine.any((r) => r.event.tier == tier);
    if (mine.isEmpty) return Beat(debutTitle, '$debutText\n\n${e.name}。${e.note}', e.art, big: true);
    if (e.tier != EventTier.lower && first(e.tier)) {
      final (a, b) = e.tier == EventTier.main ? (mainDebutTitle, mainDebutText) : (majorTitle, majorText);
      return Beat(a, '$b\n\n${e.name}。${e.note}', e.art, big: true);
    }
    t.playFirstDay();
    if (fights >= maxFights) return null;
    // 出場権のかかった1試合は、不調の年でも来る
    final near = moneyRank - lineRank;
    if (last && near >= -(onMain ? 12 : 6) && near <= (onMain ? 30 : 16)) {
      return Beat(cardTitle, cardText(moneyRank, lineRank, onMain), 'dawn', big: true);
    }
    if (slumping) return null;
    final from = contentionTitle(t.gap);
    if (e == homework && !dreamt && t.gap <= 4) {
      return Beat(homeworkTitle, '${homeworkEve(e.name, hero.legacy!.lost)}\n\n$from。', fatherGone ? 'dawn' : 'home', big: true);
    }
    if (pit != null && !aching && e.tier == EventTier.main && t.gap <= 2) return Beat(riseEveTitle, '${e.name}。$from。\n\n$riseEveText', 'dawn', big: true);
    if (settle && t.gap <= 2) {
      settled = true;
      t.rival.total = t.me.total;
      return Beat(duelTitle, duelEve(duels[0][0], duels[0][1]), 'walk', big: true);
    }
    if (season - contendedYear >= (onMain ? 2 : 3) && t.gap <= 1 || stagedYear != season && e.grand && t.gap <= 3) {
      e.grand ? stagedYear = season : contendedYear = season;
      return Beat(from, '${e.name}。${e.note}\n\n${e.tier == EventTier.major ? '$majorAgain\n\n' : ''}$contentionText', e.art, big: e.grand);
    }
    return null;
  }

  static const _share = [100, 50, 33, 24, 19, 16, 14, 12, 11, 10, 9, 8, 7, 6.5, 6, 5.5, 5, 4.5, 4, 3.5, 3, 2.5];

  /// 賞金（万円）。
  int prizeOf(Event e, int rank) => rank > cut ? 0 : (e.purse * _share[rank - 1] / 100).round();

  String prizeLine(Event e, int rank) {
    final n = prizeOf(e, rank);
    return n == 0 ? missedCut : prizeText(n);
  }

  /// 1試合を帳面に付ける。名前を残すのは、優勝・大きな大会・初舞台・自分で戦った大会だけ。
  void _book(Record r, {bool mine = false}) {
    final e = r.event, won = r.rank == 1, man = prizeOf(e, r.rank), firstWin = won && _won(e.tier).isEmpty;
    prize += man;
    earned += man;
    money += man;
    _earnedNow += man;
    _row[1]++;
    if (r.rank <= cut) _row[2]++;
    if (_row[3] == 0 || r.rank < _row[3]) _row[3] = r.rank;
    if (won) _row[4]++;
    trend.add(moneyRank);
    if (mine || won || e.grand) records.add(r);
    _fame(switch (e.tier) {
      EventTier.major => won ? 30 : r.rank <= 5 ? 8 : 1,
      EventTier.main => won ? 12 : r.rank <= 5 ? 3 : 0,
      _ => won ? 3 : 0,
    });
    if (won && e.tier == EventTier.lower) _high(High.lowerWin);
    if (won && e.tier == EventTier.major) _high(High.abroad);
    if (won && e.tier == EventTier.main && e.grand) _high(High.openWin);
    if (firstWin) {
      if (e.tier == EventTier.main) _high(High.firstWin);
      beats.add(switch (e.tier) {
        EventTier.major => Beat(majorWinTitle, majorWinText, 'win', big: true),
        EventTier.main => Beat(firstWinTitle, fatherGone ? firstWinAlone : '$firstWinText${_parentSays(parentWin)}', fatherGone ? 'bench' : 'pass', big: true),
        _ => Beat(e.name, loweredWin, 'win', big: true),
      });
    }
    if (won && e.grand) _core(Trait.bigWin, bigWinLead);
    _checkDream();
    // 不調とけがを越えて、上位に戻ったら復活
    if (pit != null && !slumping && !aching && (e.tier == EventTier.main && r.rank <= 7 || e.tier == EventTier.major && r.rank <= 10 || e.tier == EventTier.lower && pit != Pit.fall && won)) _rise(won);
  }

  /// 自分で戦った大会のあと。
  void _proResult(Tournament t, Record r) {
    _book(r, mine: true);
    _learnFrom(t);
    final issue = _findIssue(t);
    if (issue != null) beats.add(Beat(newIssueTitle(issue.ability.label), newIssueText, 'bench'));
    if (settled && !duelTold) {
      duelTold = true;
      final won = r.rank < r.rivalRank;
      beats.add(Beat(duelTitle, duelResult(won, duels[0][0], duels[0][1], friendship[0] >= 0), won ? 'pass' : 'walk', big: true));
      _high(High.duel);
      _core(Trait.duel, duelLead);
    }
    // 首位で迎えた最終日に大きく崩れると、そのまま迷い込むことがある
    if (_dawn <= 0 && r.rank >= 4 && waves.length < 2 && !slumping && _rng.nextDouble() < .35) _slumpFrom(1);
    prep = 0;
    _playWeeks();
  }

  String get quarterArt => const ['winter', 'spring', 'summer', 'autumn'][quarter.index];

  void _closeQuarter() {
    pace = quarter.index * 100 ~/ 3;
    rows.add([..._row, moneyRank]);
    final starts = _row[1], cuts = _row[2], best = _row[3], won = _row[4];
    beats.add(Beat(quarterTitle(quarter.index, age), quarterText(starts, cuts, best, won, season),
        won > 0 ? 'win' : best > 0 && best <= 5 ? 'crowd' : cuts * 3 < starts ? 'bench' : quarterArt,
        gains: [prizeText(_earnedNow), moneyRankText(moneyRank), ..._grownText()]));
    _aftermath();
    _nextQuarter();
  }

  // ---- 人生の波 ----

  void _aftermath() {
    if (slumping && --slump == 0) _slumpEnds();
    if (aching) {
      hurt--;
      if (_rng.nextDouble() < .22) {
        hurt = 0;
        layoff = 2;
        for (final a in Career._swing) {
          hero.grow(a, -3);
        }
        beats.add(Beat(hurtTitle, hurtWorse, 'bench', big: true));
      } else if (hurt == 0) {
        beats.add(Beat(hurtTitle, hurtEased, 'dawn'));
      }
      return;
    }
    // 出すぎた体には、いつか無理がくる
    final risk = ((fatigue - 6) * .09 + max(0, age - 33) * .004) * const [.6, 1, 1][hero.build.index];
    if (waves.length < 2 && fatigue >= 7 && _rng.nextDouble() < risk) {
      hurts++;
      _fallInto(Pit.hurt);
      _cross(Cross.body, lead: '$hurtText\n\n');
    }
  }

  void _fallInto(Pit p) {
    // 1人の人生に、どん底は2回まで
    if (pit != null || waves.length >= 2) return;
    pit = p;
    waves.add([p.index, month, -1, 0]);
  }

  /// [cause] 0 が打ち方の作り直し、1 が大舞台の大崩れ。
  void _slumpFrom(int cause) {
    slumps++;
    slumpCause = cause;
    slump = 1;
    _fallInto(Pit.slump);
    beats.add(Beat(slumpTitle, '${slumpTexts[cause]}${_parentSays(parentPit)}', 'bench', big: true, options: slumpOptions[cause], onPick: (k) {
      // 戻す道は早く、貫く道は長い
      slumpHeld = k == 1;
      slump = k == 0 ? 2 : 4 + _rng.nextInt(3);
      _after(slumpTitle, slumpAfter[cause][k], k == 0 ? 'spring' : 'dawn');
    }));
    if (cause == 1) _core(Trait.bigFall, bigFallLead);
  }

  void _slumpEnds() {
    if (slumpHeld && _rng.nextDouble() < .7) {
      if (slumpCause == 0) {
        for (final a in Career._swing) {
          hero.grow(a, 6);
        }
      } else {
        hero.grow(Ability.mental, 10);
        _drill(4);
      }
      beats.add(Beat(slumpEndTitle, slumpHeldText, 'dawn', big: true, gains: [slumpHeldGain[slumpCause]]));
      return;
    }
    // 貫いても、すぐには抜けられないことがある
    final more = slumpHeld;
    slumpHeld = false;
    if (more) slump = 2;
    beats.add(Beat(more ? slumpTitle : slumpEndTitle, more ? slumpMore : slumpBackText, more ? 'bench' : 'spring'));
  }

  void _rise(bool won) {
    final kind = pit!;
    pit = null;
    waves.last
      ..[2] = month
      ..[3] = won ? 1 : 0;
    _high(High.rebirth);
    beats.add(Beat(won ? riseWonTitle : riseTitle, '${(won ? riseWonTexts : riseTexts)[kind.index]}\n\n${riseYears((month - waves.last[1]) ~/ 12)}', won ? 'pass' : 'dawn', big: true));
    kind == Pit.hurt ? _core(Trait.healed, healedLead) : _core(Trait.rebirth, rebirthLead);
  }

  /// 引退した親の、ひとこと。教えに従ってきたかで変わる。
  String _parentSays(List<String> words) => hero.legacy == null || fatherGone ? '' : '\n\n${words[accord >= 0 ? 0 : 1]}';

  void _high(High h) {
    if (!highs.any((x) => x[1] == h.index)) highs.add([month, h.index]);
  }

  // ---- 季節の変わり目 ----

  void _nextQuarter() {
    // 同じ道が長くなったら、春は飛ばして年3回に。くり返しで間延びさせない
    final long = (road == Road.trainee || road == Road.worker) && quarter == Quarter.off && roadYears >= 3 && layoff == 0;
    month += road == Road.teacher || long ? 6 : 3;
    if (quarter == Quarter.off) {
      touring ? _closeSeason() : road == Road.teacher ? _closeTeachYear() : _closeRoadYear();
      if (over) return;
    }
    if (layoff > 0) {
      _layOff();
      return;
    }
    if (month == 35) beats.add(Beat(graduationTitle, touring ? proGraduationText : graduationText, 'grad', big: true));
    if (quarter == Quarter.early && remodelSeason == season) {
      // 作り直した打ち方は、春の芝で試される
      if (waves.length < 2 && _rng.nextDouble() < (slumps == 0 ? .45 : .25)) {
        _slumpFrom(0);
      } else {
        for (final a in Career._swing) {
          hero.grow(a, 5);
        }
        beats.add(Beat(remodelTitle, remodelDone, 'dawn', gains: [remodelGain]));
      }
      return;
    }
    // 場面の途中で道が変わることがあるので、分かれ道の年は、ほかの場面を重ねない
    if (quarter == Quarter.off && beats.every((b) => b.options.isEmpty) && _crossroads()) return;
    if (beats.length < 4 && beats.every((b) => b.options.isEmpty)) _scene();
  }

  /// いまの季節を、休んで過ごす。
  void _layOff() {
    layoff--;
    fatigue = max(0, fatigue - 4);
    if (quarter != Quarter.off) {
      pace = quarter.index * 100 ~/ 3;
      rows.add([quarter.index, 0, 0, 0, 0, -1, moneyRank]);
      trend.add(moneyRank);
    }
    // 長く休む年は、始めと終わりだけを見せる
    if (layoff == 0 || layoff == 3) beats.add(Beat(layoffTitle, layoffTexts[layoff > 0 ? 0 : 1], layoff > 0 ? quarterArt : 'dawn'));
    _nextQuarter();
  }

  void _closeSeason() {
    pace = 100;
    final rank = moneyRank, main = onMain;
    int sum(int i) => rows.fold(0, (a, x) => a + x[i]);
    final best = rows.map((x) => x[3]).where((n) => n > 0).fold(0, (a, b) => a == 0 || b < a ? b : a), won = sum(4);
    history.add([season - 1, main ? 1 : 0, sum(1), sum(2), best, won, rank]);
    final up = !main && rank <= upRank, down = main && rank > keepRank;
    invited = main && !down && (rank <= majorRank || fame >= 75);
    final fate = !main
        ? (up ? fateUp : fateStayLower)
        : down
            ? fateDown
            : rank == 1
                ? fateTop
                : invited
                    ? fateMajor
                    : fateKeep[season % fateKeep.length];
    onMain = up || main && !down;
    if (way == Way.overseas && onMain) invited = true;
    final why = !up && (down || !main) ? '\n\n${_whySeason(rank - lineRankFor(main))}' : '';
    final aging = _age();
    final autumn = beats.lastOrNull;
    if (!up && !down && rank > 1 && autumn != null && autumn.title == quarterTitle(3, age)) {
      // 何も変わらない年は、秋の結果と1枚にまとめる
      beats
        ..removeLast()
        ..add(Beat(seasonTitle(age), '${autumn.text}\n\n${seasonText(rank, won, '$fate$why')}', autumn.art, gains: [autumn.gains.first, if (aging) agingText]));
    } else {
      beats.add(Beat(seasonTitle(age), seasonText(rank, won, '$fate$why'), up || rank == 1 ? 'pass' : down || !main ? 'bench' : 'autumn', big: down || up, gains: [if (aging) agingText]));
    }
    // 2年以上いた国内から落ちるのは、どん底の1つ
    if (down && history.where((x) => x[1] == 1).length >= 2) _fallInto(Pit.fall);
    if (up && pit == Pit.fall) _rise(false);
    prize = pace = fights = 0;
    rows.clear();
    trend.clear();
    _fame(-8);
    _judgeWay(kept: up || main && !down || won > 0);
    if (!touring) return;
    if (age >= 50) {
      _farewell();
      return;
    }
    _living();
    _forecast();
  }

  int lineRankFor(bool main) => main ? keepRank : upRank;

  /// 年ごとの衰え。若いうちは下がらない。衰えはじめていれば true。
  bool _age() {
    // 若いうちに飛距離から、だんだんアイアン、最後に小技が落ちる。女子は2年早い
    final k = age - (hero.female ? 28 : 30);
    if (k < 0) return false;
    hero.grow(Ability.driveDistance, -1 - k ~/ 4);
    if (k >= 4) {
      for (final a in Career._swing.skip(1)) {
        hero.grow(a, -1 - (k - 4) ~/ 4);
      }
    }
    if (k >= 12) {
      for (final a in const [Ability.wedge, Ability.bunker, Ability.rough, Ability.longPutt, Ability.shortPutt]) {
        hero.grow(a, -1 - (k - 12) ~/ 5);
      }
    }
    return true;
  }

  /// 1年を戦うお金と暮らし。足りなければ、頭を下げる。
  void _living() {
    final cost = (onMain ? 400 : 200) + (married ? 50 : 0) + (hasChild ? 50 : 0);
    if (money >= cost) {
      money -= cost;
      return;
    }
    // 毎年は頭を下げない。続けて足りない年は、黙って働いて埋める
    if (season - brokeYear < 4) {
      money = 0;
      fatigue = min(10, fatigue + 2);
      return;
    }
    brokeYear = season;
    beats.add(Beat(brokeTitle, brokeText, 'bench', options: brokeOptions, onPick: (k) {
      money = max(0, money + const [100, 300][k] - cost);
      if (k == 0) {
        fatigue = min(10, fatigue + 3);
      } else {
        _fame(5);
        hero.grow(Ability.mental, -3);
      }
      _after(brokeTitle, brokeAfter[k], k == 0 ? 'lesson' : 'home');
    }));
  }

  /// 一代記の山と谷。年齢と、0〜1の高さ。
  List<(double, double)> get lifeLine {
    final test = records.where((r) => r.event == finalTest && r.passed).firstOrNull;
    return [
      (10, .06),
      (12, .04),
      for (final r in records)
        if (r.month < 32)
          if (r.event.kind == EventKind.big && r.event != finalTest) (15 + r.month / 12, .12 + .2 * (1 - min(r.rank, 40) / 40)),
      if (test != null) (15 + test.month / 12, .42),
      for (final x in history) (15.5 + x[0], switch (x[1]) { 1 => .48 + .4 * (1 - min(x[6], 90) / 90) + min(x[5], 3) * .04, 2 => .14 + .16 * (1 - min(x[6], 40) / 40), _ => .24 + .16 * (1 - min(x[6], 90) / 90) }),
      // 教え子が勝つたびに、線はもう一度上がる
      if (pupil.isNotEmpty) ...[(16.0 + roadSince, .22), (min(age.toDouble(), 17.0 + roadSince + 8), .24 + min(pupil[4], 6) * .05)],
    ];
  }

  /// 一代記に飾る名場面。重い順に3つを、起きた順に並べる。
  List<List<int>> get bestHighs => ([...highs]..sort((a, b) => High.values[b[1]].weight.compareTo(High.values[a[1]].weight))).take(3).toList()
    ..sort((a, b) => a[0].compareTo(b[0]));

  /// この人をひとことで。番号は [lifeTitles]。
  int get lifeTitle {
    bool had(High h) => highs.any((x) => x[1] == h.index);
    if (!pro) return had(High.amateur) ? 7 : had(High.pupilPro) ? 8 : history.length >= 8 ? 9 : 6;
    if (had(High.rebirth)) return 0;
    if (majors > 0) return 1;
    if (had(High.homework)) return 2;
    return wins >= 5 ? 3 : wins > 0 ? 4 : history.any((x) => x[1] == 1) ? 5 : 10;
  }

  /// 帳面の下に出す、キャディのひとこと。
  String get caddieNote {
    final near = quarter == Quarter.late && (moneyRank - lineRank).abs() <= 15;
    final i = slumping
        ? 0
        : aching
            ? 1
            : fatigue >= 6
                ? 2
                : quarter == Quarter.middle && invited
                    ? 3
                    : near
                        ? 4
                        : pit != null
                            ? 5
                            : 6 + quarter.index;
    return caddieNotes[i][season % caddieNotes[i].length];
  }
}
