part of 'career.dart';

/// 一度きりの場面の番号。途中保存に使うので変えない。
enum _Scene {
  meet, meetAgain, propose, proposeAgain, drift, quarrel, childAsk, birth, childFive, childTen, ad, back, remodel, offer, pupil, fatherOld, fatherGone, //
  rival0, rival1, rival2, rival3, rival4, rival5, rival6, rival7, adAgain,
}

/// プロになってからの一生。ツアー・お金・家族・衰え・引退。
extension ProLife on Career {
  static const _slots = [2, 4, 6, 9, 10];
  static const keepRank = 60, upRank = 12, finalRank = 30, majorRank = 8, cut = 22;
  static const _rustFrom = 72;
  static const _lowerMonths = {1: 0, 3: 1, 5: 2, 7: 3};
  static const _mainMonths = [
    {0: 4, 2: 5, 4: 6, 5: 7, 6: 8, 7: 9, 3: 10, 11: 11},
    {0: 4, 1: 5, 2: 6, 4: 7, 5: 8, 6: 9, 7: 10, 3: 11, 11: 12},
  ];
  static const _short = [Ability.wedge, Ability.bunker, Ability.rough, Ability.longPutt, Ability.shortPutt];

  bool get pro => proYear >= 0;
  bool _did(_Scene s) => done.contains(s.index);
  bool get fatherGone => _did(_Scene.fatherGone);
  bool get hasChild => childYear >= 0;
  int get childAge => hasChild ? year - childYear : -1;

  Iterable<Record> _won(EventTier tier) => records.where((r) => r.event.tier == tier && r.rank == 1);
  int get wins => _won(EventTier.main).length;
  int get majors => _won(EventTier.major).length;
  int? get bestMajor =>
      records.where((r) => r.event.tier == EventTier.major).map((r) => r.rank).fold<int?>(null, (a, b) => a == null || b < a ? b : a);

  /// いまもツアーにいるライバル。
  List<int> get _active => [
        0,
        if (!_did(_Scene.rival7) && (!_did(_Scene.rival2) || _did(_Scene.rival5))) 1,
        if (!_did(_Scene.rival4)) 2,
      ];

  Event? _proEventAt(int at) {
    if (at ~/ 12 < proYear) return null;
    final base = hero.female ? 30 : 18, m = at % 12;
    if (!onMain) {
      final i = _lowerMonths[m];
      return i == null ? null : events[base + i];
    }
    final i = _mainMonths[hero.female ? 1 : 0][m];
    if (i == null) return null;
    final e = events[base + i];
    if (e.tier == EventTier.major && !invited) return null;
    if (m == 7 && at ~/ 12 == year && moneyRank > finalRank) return null;
    return e;
  }

  static const _share = [100, 50, 33, 24, 19, 16, 14, 12, 11, 10, 9, 8, 7, 6.5, 6, 5.5, 5, 4.5, 4, 3.5, 3, 2.5];

  /// 賞金（万円）。
  int prizeOf(Event e, int rank) => rank > cut ? 0 : (e.purse * _share[rank - 1] / 100).round();

  String prizeLine(Event e, int rank) {
    final n = prizeOf(e, rank);
    return n == 0 ? missedCut : prizeText(n);
  }

  /// 今年の賞金から決まる順位。女子は賞金が小さいぶん、線も低い。
  int get moneyRank {
    final p = prize / (hero.female ? Event.womenRate : 1);
    final line = onMain ? const [(1, 9000), (8, 4200), (30, 1500), (60, 700), (110, 0)] : const [(1, 480), (12, 200), (40, 60), (90, 0)];
    if (p >= line.first.$2) return 1;
    for (var i = 1; i < line.length; i++) {
      final (r0, p0) = line[i - 1];
      final (r1, p1) = line[i];
      if (p >= p1) return (r1 - (r1 - r0) * (p - p1) / (p0 - p1)).round();
    }
    return line.last.$1;
  }

  /// 支えてくれる人と、帰る家。試合の日の調子に入る。
  double get _boost => min(support, 5) * .4 + (house ? .8 : 0);

  // ---- ひと月 ----

  /// 練習と過ごし方を、1枚の場面にまとめる。
  void _proMonth(Practice p, Spend s) {
    _practice(p);
    final plain = beats.last.options.isEmpty ? beats.removeLast() : null;
    final n = bond[s] = bond[s]! + 1;
    var (title, art, gain) = (spendLabel(s), season, '');
    final String text;
    switch (s) {
      case Spend.rest:
        fatigue = max(0, fatigue - 4);
        text = nth(restTexts, n);
        gain = restedText;
      case Spend.work:
        money += wage;
        fatigue++;
        text = nth(proWorkTexts, n);
        art = 'work';
        gain = earnedText(wage);
      case Spend.rival:
        text = nth(proRivalTexts[rival], n);
        title = rivalNames[rival];
        art = Career._rivalArt(rival);
        gain = _grew(Ability.mental, 1);
      case Spend.coach:
        title = coachName;
        text = nth(proCoachTexts, n);
        art = 'lesson';
        gain = _grew(_weakest(), 1);
      case Spend.father:
        fatigue = max(0, fatigue - 2);
        title = fatherName;
        text = nth(proFatherTexts, n);
        art = 'home';
        gain = restedText;
      case Spend.caddie:
        fatigue = max(0, fatigue - 1);
        text = nth([...caddieTexts[caddie!.index], ...proCaddieExtra], n);
        art = 'caddie';
        gain = caddieGain;
      case Spend.partner:
        fatigue = max(0, fatigue - 3);
        lonely = 0;
        if (n % 4 == 0) support++;
        title = partnerNames[partner];
        text = childAge >= 3 ? nth(familyTexts, ++familyDays) : nth(partnerTexts[partner], n);
        art = hasChild ? 'family' : season;
        gain = restedText;
    }
    beats.add(Beat(title, [if (plain != null && p is! TrainAbility) plain.text, text].join('\n\n'), art,
        gains: [...?plain?.gains, if (gain.isNotEmpty) gain]));
    if (n == Career.bondToTeach && s == Spend.coach) offer(Trait.coachRhythm);
    if (n == Career.bondToTeach && s == Spend.father) offer(Trait.fatherLine);
  }

  Ability _weakest() => demandsOf(next.$1).reduce((a, b) => hero[a] <= hero[b] ? a : b);

  /// 伸びた分の文。もう伸びないときは空。
  String _grew(Ability a, int by) {
    final n = hero.grow(a, by);
    return n > 0 ? grewText(a.label, n) : '';
  }

  /// 次の大会の月の手前まで、同じ過ごし方を続ける。場面が来たり、疲れたりしたら止まる。
  void playUntilEvent(Practice practice, Spend spend) {
    final before = [...hero.abilities];
    var p = practice, n = 0;
    Beat? last;
    while (true) {
      playMonth(p, spend);
      if (beats.length != 1 || beats.first.options.isNotEmpty) break;
      n++;
      last = beats.removeFirst();
      if (eventAt(month) != null || fatigue >= 4) break;
      if (p is! FaceIssue || !issues.contains(p.issue)) p = TrainAbility(_weakest());
    }
    if (last == null) return;
    final grown = [for (final a in Ability.values) if (hero[a] > before[a.index]) a]
      ..sort((a, b) => (hero[b] - before[b.index]).compareTo(hero[a] - before[a.index]));
    beats.addFirst(Beat(n > 1 ? calmDays : last.title, n > 1 ? '${monthsPassed(n)}\n\n${last.text}' : last.text, last.art,
        gains: [for (final a in grown.take(4)) grewText(a.label, hero[a] - before[a.index])]));
  }

  // ---- 大会 ----

  /// 初めての舞台は全部、優勝争いは年に1回だけ最終日を、自分で選ぶ。ほかは結果だけ。
  void _startPro(Event e) {
    final t = tournament!;
    bool first(EventTier tier) => !records.any((r) => r.event.tier == tier);
    final debut = !records.any((r) => r.event.tier != EventTier.amateur)
        ? (debutTitle, debutText)
        : e.tier != EventTier.lower && first(e.tier)
            ? (e.tier == EventTier.main ? (mainDebutTitle, mainDebutText) : (majorTitle, majorText))
            : null;
    if (debut != null) {
      beats.add(Beat(debut.$1, '${debut.$2}\n\n${e.name}。${e.note}', e.art));
      return;
    }
    t.playFirstDay();
    if (t.gap <= 1 && contendedYear != year) {
      contendedYear = year;
      t.decisions.clear();
      beats.add(Beat(contentionTitle(t.gap),
          '${e.name}。${e.note}\n\n${e.tier == EventTier.major ? '$majorAgain\n\n' : ''}$contentionText', e.art));
      return;
    }
    t.playOut();
    finishTournament(auto: true);
  }

  void _proResult(Tournament t, Record r, bool auto) {
    final e = r.event, won = r.rank == 1, man = prizeOf(e, r.rank);
    final firstWin = won && _won(e.tier).length == 1;
    prize += man;
    earned += man;
    money += man;
    _fame(switch (e.tier) {
      EventTier.major => won ? 30 : r.rank <= 5 ? 8 : 1,
      EventTier.main => won ? 12 : r.rank <= 5 ? 3 : 0,
      _ => won ? 3 : 0,
    });
    final issue = _findIssue(t);
    if (auto) {
      beats.add(Beat(briefTitle(e.name, r.rank), proBrief(r.rank, cut, rivalShort[r.rival], r.rivalRank, records.length),
          won ? 'win' : r.rank > cut ? 'bench' : e.art, gains: [
        man == 0 ? missedCut : prizeText(man),
        moneyRankText(moneyRank),
        if (issue != null) newIssueTitle(issue.ability.label),
      ]));
    } else {
      _learnFrom(t);
      if (issue != null) beats.add(Beat(newIssueTitle(issue.ability.label), newIssueText, 'bench'));
    }
    if (firstWin) {
      beats.add(switch (e.tier) {
        EventTier.major => Beat(majorWinTitle, majorWinText, 'win'),
        EventTier.main => Beat(firstWinTitle, fatherGone ? firstWinAlone : firstWinText, fatherGone ? 'bench' : 'pass'),
        _ => Beat(e.name, loweredWin, 'win'),
      });
    }
    _checkDream();
    prep = 0;
    _nextMonth();
  }

  void _checkDream() {
    final l = hero.legacy;
    if (l == null || dreamt || !dreamCame(l)) return;
    dreamt = true;
    beats.add(Beat(dreamDoneTitle, fatherGone ? dreamDoneAlone : dreamDoneText, fatherGone ? 'spring' : 'home'));
  }

  bool dreamCame(Legacy l) =>
      switch (l.dream) { 0 => pro, 1 => wins > 0, 2 => majors > 0, _ => wins + majors > l.wins + l.majors };

  void _fame(int by) => fame = (fame + by).clamp(0, 100);

  // ---- 1年 ----

  void _proNews() {
    final m = month % 12;
    if (partner >= 0) lonely++;
    if (m == 8 && year >= proYear) _seasonEnd();
    if (m == 0) {
      _spring();
    } else if (_slots.contains(m)) {
      _scene();
    }
  }

  void _seasonEnd() {
    final rank = moneyRank;
    final won = records.where((r) => r.event.tier != EventTier.amateur && r.month ~/ 12 == year && r.rank == 1).length;
    final up = !onMain && rank <= upRank, down = onMain && rank > keepRank;
    invited = onMain && !down && (rank <= majorRank || fame >= 75);
    final fate = !onMain
        ? (up ? fateUp : fateStayLower)
        : down
            ? fateDown
            : rank == 1
                ? fateTop
                : invited
                    ? fateMajor
                    : fateKeep[year % fateKeep.length];
    beats.add(Beat(seasonTitle(age), seasonText(rank, won, fate), up || rank == 1 ? 'pass' : down || !onMain ? 'bench' : 'autumn'));
    onMain = up || onMain && !down;
    prize = 0;
    _fame(-8);
  }

  /// 若いうちに飛距離から、だんだんアイアン、最後に小技が落ちる。女子は2年早い。
  int get _oldYears => age - (hero.female ? 29 : 31);

  void _spring() {
    if (month == 36) beats.add(Beat(graduationTitle, proGraduationText, 'grad'));
    if (year == proYear) return;
    // 高い力ほど、保つのがむずかしい。経験を積むと、落ちにくくなる
    final hold = age < 25 ? 2.3 : age < 29 ? 3 : 4;
    for (final a in Ability.values) {
      hero.grow(a, -max(0, (hero[a] - _rustFrom) / hold).round());
    }
    final k = _oldYears;
    if (k >= 0) {
      hero.grow(Ability.driveDistance, -1 - k ~/ 4);
      if (k >= 4) {
        for (final a in Career._swing.skip(1)) {
          hero.grow(a, -1 - (k - 4) ~/ 4);
        }
      }
      if (k >= 12) {
        for (final a in _short) {
          hero.grow(a, -1 - (k - 12) ~/ 5);
        }
      }
    }
    if (age >= 50) {
      _farewell();
      return;
    }
    final text = springTexts[(age >= 42 ? const [9, 11, 2, 10, 6, 7] : k >= 0 ? const [8, 10, 5, 1, 11, 7] : const [0, 1, 4, 2, 3, 5, 6, 7])[year % (k >= 0 ? 6 : 8)]];
    beats.add(Beat(springTitle(age), text, 'spring',
        gains: [if (k >= 0) agingText],
        options: age < 33 ? const [] : const [goOn, retireOption],
        onPick: (i) => i == 0 ? _proBudget() : _farewell()));
    if (age < 33) _proBudget();
  }

  int get _yearCost => (onMain ? 400 : 200) + (married ? 50 : 0) + (hasChild ? 50 : 0);

  void _proBudget() {
    final cost = _yearCost;
    if (money < cost) {
      beats.add(Beat(brokeTitle, brokeText, 'bench', options: brokeOptions, onPick: (k) {
        money = max(0, money + const [100, 300][k] - cost);
        if (k == 0) {
          fatigue += 3;
        } else {
          _fame(5);
          hero.grow(Ability.mental, -3);
        }
        _after(brokeTitle, brokeAfter[k], k == 0 ? 'lesson' : 'home');
      }));
      return;
    }
    money -= cost;
    final costs = [for (final n in const [100, 250, 80]) onMain ? n * 3 : n, 3000, 0];
    final plans = [for (var i = 0; i < 5; i++) if (costs[i] <= money && !(i == 3 && house)) i];
    beats.add(Beat(proBudgetTitle, proBudgetText(cost, money), 'home', options: [
      for (final i in plans) budgetOption(proBudgetTexts[i].$1, costs[i], proBudgetTexts[i].$2),
    ], onPick: (k) {
      final i = plans[k];
      money -= costs[i];
      switch (i) {
        case 0:
          tutorYear = year;
        case 1:
          _growAll(1);
          hero.grow(Ability.mental, 3);
        case 2:
          for (final a in Career._swing) {
            hero.grow(a, 1);
          }
        case 3:
          house = true;
      }
    }));
  }

  // ---- 人との場面。決まった月に、条件の合うものを1つだけ ----

  /// 次の大会を休む。
  void _skipNext() => skips.add(month + next.$2);

  /// 選んだあとの文を、すぐ次に見せる。
  void _after(String title, String text, String art) => beats.addFirst(Beat(title, text, art));

  void _scene() {
    final soon = next.$2 <= 1, single = partner < 0;
    final all = <_Scene, bool>{
      _Scene.birth: childYear == -2 && soon,
      _Scene.drift: !single && !married && lonely >= 14,
      _Scene.quarrel: married && lonely >= 16 && soon,
      _Scene.fatherGone: _did(_Scene.fatherOld) && age >= 42,
      _Scene.fatherOld: age >= 40 && soon,
      _Scene.meet: age >= 22 && age < 40 && single && !_did(_Scene.meetAgain),
      _Scene.propose: !single && !married && age >= 24 && bond[Spend.partner]! >= 4,
      _Scene.proposeAgain: !single && !married && age >= 28 && _did(_Scene.propose),
      _Scene.childAsk: married && age >= 26 && age < 42,
      _Scene.childFive: childAge >= 5 && childAge < 9,
      _Scene.childTen: childAge >= 10,
      _Scene.rival0: year > proYear && age < 30,
      _Scene.rival1: year > proYear + 2 && age < 33,
      _Scene.rival2: age >= 27 && age < 31,
      _Scene.rival5: age >= 30 && _did(_Scene.rival2),
      _Scene.remodel: age >= 26 && age < 32 && onMain && remodelEnds < 0,
      _Scene.offer: wins > 0 && bond[Spend.caddie]! >= 5,
      _Scene.ad: fame >= 25,
      _Scene.rival3: age >= 31 && age < 36,
      _Scene.meetAgain: age >= 28 && age < 42 && single && _did(_Scene.meet),
      _Scene.back: age >= 34,
      _Scene.rival4: age >= 35 && age < 42,
      _Scene.adAgain: fame >= 60 && _did(_Scene.ad) && age >= 30,
      _Scene.pupil: age >= 38,
      _Scene.rival7: age >= 41 && _did(_Scene.rival5),
      _Scene.rival6: age >= 43,
    };
    final s = all.entries.where((e) => e.value && !_did(e.key)).firstOrNull?.key;
    if (s == null) return;
    done.add(s.index);
    final who = single ? '' : partnerNames[partner];
    void ask(String title, String text, String art, List<String> options, void Function(int) onPick) =>
        beats.add(Beat(title, text, art, options: options, onPick: onPick));
    switch (s) {
      case _Scene.meet || _Scene.meetAgain:
        ask(meetTitle, s == _Scene.meet ? meetText : meetAgain, season, meetOptions, (k) {
          if (k == 2) return;
          partner = k;
          lonely = 0;
          bond[Spend.partner] = 0;
        });
      case _Scene.propose || _Scene.proposeAgain:
        ask(proposeTitle, proposeText(who), season, proposeOptions, (k) {
          if (k == 1) return;
          married = true;
          support += 2;
          lonely = 0;
          _after(who, marriedText(who), 'spring');
        });
      case _Scene.drift:
        beats.add(Beat(driftTitle, driftText(who), 'bench'));
        partner = -1;
      case _Scene.quarrel:
        ask(quarrelTitle, quarrelText(who), 'home', quarrelOptions, (k) {
          lonely = 0;
          if (k == 0) {
            _skipNext();
            familyFirst++;
          }
          support += k == 0 ? 2 : -2;
          _after(quarrelTitle, quarrelAfter[k], k == 0 ? 'walk' : 'home');
        });
      case _Scene.childAsk:
        ask(childTitle, childAsk(who), 'home', childOptions, (k) => childYear = k == 0 ? -2 : -1);
      case _Scene.birth:
        childYear = year;
        ask(birthTitle, birthText, 'bench', birthOptions, (k) {
          if (k == 0) {
            _skipNext();
            familyFirst++;
          }
          support += k == 0 ? 3 : 1;
          _after(birthTitle, birthAfter[k], k == 0 ? 'spring' : 'dawn');
        });
      case _Scene.childFive:
        beats.add(Beat(childFiveTitle, childFiveText, 'family'));
      case _Scene.childTen:
        support++;
        beats.add(Beat(childTenTitle, childTenText, 'heir'));
      case _Scene.ad || _Scene.adAgain:
        final man = fame * 12;
        ask(adTitle, adText, 'dawn', [adYes(man), adNo], (k) {
          if (k == 0) {
            money += man;
            fatigue += 3;
            _fame(10);
          } else {
            hero.grow(Ability.mental, 4);
          }
          _after(adTitle, adAfter[k], k == 0 ? 'bench' : 'dawn');
        });
      case _Scene.back:
        ask(backTitle, backText, 'bench', backOptions, (k) {
          if (k == 0) {
            skips.addAll([month, month + 1, month + 2]);
          } else {
            for (final a in Career._swing) {
              hero.grow(a, -3);
            }
          }
          _after(backTitle, backAfter[k], k == 0 ? 'spring' : 'dawn');
        });
      case _Scene.remodel:
        _askRemodel(proRemodelText);
      case _Scene.offer:
        final now = caddie!, other = Caddie.values[1 - now.index];
        ask(offerTitle, offerText(now.name), 'caddie', [offerStay(now.name), offerGo(other.name)], (k) {
          if (k == 0) {
            bond[Spend.caddie] = bond[Spend.caddie]! + 3;
          } else {
            caddie = other;
            bond[Spend.caddie] = 1;
            hero.grow(Ability.mental, 5);
          }
          _after(now.name, k == 0 ? offerAfterStay(now.name) : offerAfterGo(now.name, other.name), 'caddie');
        });
      case _Scene.pupil:
        ask(pupilTitle, pupilText, 'spring', pupilOptions, (k) {
          hero.grow(Ability.mental, 2);
          _after(pupilTitle, pupilAfter[k], 'lesson');
        });
      case _Scene.fatherOld:
        ask(fatherOldTitle, fatherOldText, 'home', fatherOldOptions, (k) {
          if (k == 0) {
            _skipNext();
            familyFirst++;
            support += 2;
          } else {
            hero.grow(Ability.mental, 4);
          }
          _after(fatherName, fatherOldAfter[k], 'home');
        });
      case _Scene.fatherGone:
        beats.add(Beat(fatherGoneTitle, fatherGoneText, 'spring', gains: [fatherGoneGain]));
        support++;
      case _:
        final i = s.index - _Scene.rival0.index, life = rivalLife[i], who = const [0, 2, 1, 0, 2, 1, 0, 1][i];
        ask(rivalNames[who], life.$1, Career._rivalArt(who), [life.$2, life.$3], (k) => friendship[who] += k == 0 ? 1 : -1);
    }
  }

  // ---- 終わりと、次の世代 ----

  void _farewell() {
    ending = Ending.pro;
    beats
      ..add(Beat(farewellTitle, farewellText(age), 'farewell'))
      ..add(Beat(caddie!.name, farewellCaddie(caddie!.name), 'caddie'))
      ..add(Beat(rivalNames[0], farewellRival(rivalShort[0], friendship[0] >= 0), 'walk'))
      ..add(Beat(afterTitle, afterText, 'dawn', options: afterOptions, onPick: (k) {
        final rank = 1 + _rng.nextInt(5) + (wins > 0 ? 0 : 3);
        beats.add(Beat(afterTitle, [afterSenior(rank), afterTeach, afterRest][k], const ['autumn', 'heir', 'spring'][k]));
      }));
  }

  void _teach() {
    beats.add(Beat(teacherTitle, teacherText, 'lesson'));
    if (age >= 38) {
      _endTeacher();
      return;
    }
    month = 25 * 12;
    beats
      ..add(Beat(teacherYearsTitle, teacherYearsText, 'heir'))
      ..add(Beat(lastTryTitle, lastTryText, 'dawn', options: lastTryOptions, onPick: (k) {
        beats.add(Beat(lastTryTitle, k == 0 ? lastTryYes : lastTryNo, 'lesson'));
        if (k == 1) {
          _endTeacher();
          return;
        }
        lastTry = true;
        road = Road.worker;
        month += 6;
        fatigue = prep = 0;
        hero.grow(Ability.mental, 6);
      }));
  }

  void _endTeacher() {
    ending = Ending.teacher;
    month = max(month, 35 * 12);
    beats.add(Beat(teacherEndTitle, teacherEndText, 'lesson'));
  }

  Legacy get legacy => Legacy(
        gen: hero.gen,
        female: hero.female,
        kind: !pro
            ? 2
            : majors > 0
                ? 0
                : familyFirst >= 2
                    ? 3
                    : wins >= 8
                        ? 0
                        : 1,
        wins: wins,
        majors: majors,
        caddie: caddie?.index ?? 0,
        money: money,
        child: hasChild,
        traits: [for (final t in hero.traits) t.index],
        line: [...?hero.legacy?.line, [pro ? 1 : 0, wins, majors]],
      );
}
