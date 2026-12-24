part of 'career.dart';

/// 一度きりの場面の番号。途中保存に使うので変えない。
enum _Scene {
  meet, meetAgain, propose, proposeAgain, drift, quarrel, childAsk, birth, childFive, childTen, ad, back, remodel, offer, pupil, fatherOld, fatherGone, //
  rival0, rival1, rival2, rival3, rival4, rival5, rival6, rival7, adAgain, house,
  far0, far1, far2, back2, three, lastTest,
}

/// プロになってからの、人との場面・引退・次の代へ渡すもの。
extension ProLife on Career {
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

  Ability _weakest() => demandsOf(next.$1).reduce((a, b) => hero[a] <= hero[b] ? a : b);

  void _checkDream() {
    final l = hero.legacy;
    if (l == null || dreamt || !dreamCame(l)) return;
    dreamt = true;
    _high(High.homework);
    beats.add(Beat(dreamDoneTitle, fatherGone ? dreamDoneAlone : '$dreamDoneText${_parentSays(homeworkDone)}', fatherGone ? 'spring' : 'home', big: true));
  }

  /// 親の勝てなかった大会に、勝てたか。
  bool dreamCame(Legacy l) {
    final e = l.homework(female: hero.female);
    return e == finalTest ? pro : records.any((r) => r.event == e && r.rank == 1);
  }

  void _fame(int by) => fame = (fame + by).clamp(0, 100);

  // ---- 人との場面。季節の変わり目に、条件の合うものを1つだけ ----

  /// 次の季節の試合を、いくつか休む。
  void _skipNext() => absent = 3;

  /// 選んだあとの文を、すぐ次に見せる。
  void _after(String title, String text, String art) => beats.addFirst(Beat(title, text, art));

  void _scene() {
    final playing = quarter != Quarter.off, single = partner < 0;
    final all = <_Scene, bool>{
      _Scene.back2: !touring && road != Road.teacher && turnedPro.contains(2),
      _Scene.three: !settled && age >= 35 && !slumping && friendship[0].abs() >= 3 && quarter != Quarter.off,
      _Scene.birth: childYear == -2 && playing,
      _Scene.drift: !single && !married && lonely >= 14,
      _Scene.quarrel: married && lonely >= 16 && playing,
      _Scene.fatherGone: _did(_Scene.fatherOld) && age >= 42,
      _Scene.fatherOld: age >= 40 && playing,
      _Scene.meet: age >= 22 && age < 40 && single && !_did(_Scene.meetAgain),
      _Scene.propose: !single && !married && age >= 24 && bond[Spend.partner]! >= 4,
      _Scene.proposeAgain: !single && !married && age >= 28 && _did(_Scene.propose),
      _Scene.childAsk: married && age >= 26 && age < 42,
      _Scene.childFive: childAge >= 5 && childAge < 9,
      _Scene.childTen: childAge >= 10,
      _Scene.rival0: touring && season > proYear && age < 30,
      _Scene.rival1: touring && season > proYear + 2 && age < 33,
      _Scene.rival2: touring && age >= 27 && age < 31,
      _Scene.rival5: touring && age >= 30 && _did(_Scene.rival2),
      _Scene.offer: touring && wins > 0 && bond[Spend.caddie]! >= 5,
      _Scene.house: touring && !house && money >= 3600,
      _Scene.ad: touring && fame >= 25,
      _Scene.rival3: touring && age >= 31 && age < 36,
      _Scene.meetAgain: age >= 28 && age < 42 && single && _did(_Scene.meet),
      _Scene.rival4: touring && age >= 35 && age < 42,
      _Scene.adAgain: touring && fame >= 60 && _did(_Scene.ad) && age >= 30,
      _Scene.pupil: touring && age >= 38,
      _Scene.rival7: touring && age >= 41 && _did(_Scene.rival5),
      _Scene.rival6: touring && age >= 43,
      _Scene.far0: !touring && age >= 21 && turnedPro.contains(0),
      _Scene.far1: !touring && age >= 27 && turnedPro.contains(1),
      _Scene.far2: !touring && age >= 33 && turnedPro.contains(0),
      _Scene.lastTest: road == Road.teacher && !pro && age >= 28 && roadYears >= 3 && quarter == Quarter.off,
    };
    final s = all.entries.where((e) => e.value && !_did(e.key)).firstOrNull?.key;
    if (s == null) return;
    done.add(s.index);
    final who = single ? '' : partnerNames[partner];
    void ask(String title, String text, String art, List<String> options, void Function(int) onPick) =>
        beats.add(Beat(title, text, art, options: options, onPick: onPick));
    switch (s) {
      case _Scene.meet || _Scene.meetAgain:
        ask(meetTitle, s == _Scene.meet ? meetText : meetAgain, seasonArt, meetOptions, (k) {
          if (k == 2) return;
          partner = k;
          lonely = 0;
          bond[Spend.partner] = 0;
        });
      case _Scene.propose || _Scene.proposeAgain:
        ask(proposeTitle, proposeText(who), seasonArt, proposeOptions, (k) {
          if (k == 1) return;
          married = true;
          support += 2;
          lonely = 0;
          _after(who, marriedText(who), 'spring');
        });
      case _Scene.drift:
        beats.add(Beat(driftTitle, driftText(who, touring), 'bench', big: true));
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
        ask(childTitle, childAsk(who, touring), 'home', childOptions, (k) => childYear = k == 0 ? -2 : -1);
      case _Scene.birth:
        childYear = year;
        _high(High.family);
        ask(birthTitle, birthText, 'bench', birthOptions, (k) {
          if (k == 0) {
            _skipNext();
            familyFirst++;
          }
          support += k == 0 ? 3 : 1;
          _after(birthTitle, birthAfter[k], k == 0 ? 'spring' : 'dawn');
        });
      case _Scene.childFive:
        beats.add(Beat(childFiveTitle, childFiveText, 'family', big: true));
      case _Scene.childTen:
        support++;
        beats.add(Beat(childTenTitle, childTenText, 'heir', big: true));
      case _Scene.ad || _Scene.adAgain:
        final man = fame * 12;
        ask(adTitle, adText, 'dawn', [adYes(man), adNo], (k) {
          if (k == 0) {
            money += man;
            fatigue = min(10, fatigue + 3);
            _fame(10);
          } else {
            hero.grow(Ability.mental, 4);
          }
          _after(adTitle, adAfter[k], k == 0 ? 'bench' : 'dawn');
        });
      case _Scene.house:
        ask(houseTitle, houseText, 'home', houseOptions, (k) {
          if (k == 1) return;
          money -= 3000;
          house = true;
        });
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
        beats.add(Beat(fatherGoneTitle, fatherGoneText, 'spring', big: true, gains: [fatherGoneGain]));
        support++;
      case _Scene.far0 || _Scene.far1 || _Scene.far2:
        final i = s.index - _Scene.far0.index;
        beats.add(Beat(rivalNames[const [0, 1, 0][i]], farRival[i], 'home'));
      case _Scene.back2:
        turnedPro.remove(2);
        beats.add(Beat(rivalNames[2], kuroseBack, 'woods'));
      case _Scene.three:
        _callThree();
      case _Scene.lastTest:
        ask(lastTryTitle, lastTryText, 'dawn', lastTryOptions, (k) {
          lastTry = k == 0;
          if (lastTry) hero.grow(Ability.mental, 6);
          _after(lastTryTitle, k == 0 ? lastTryYes : lastTryNo, 'lesson');
        });
      case _Scene.remodel || _Scene.back:
        break; // 前の版の番号。今は季節の決断と、人生の波が受け持つ
      case _:
        final i = s.index - _Scene.rival0.index, life = rivalLife[i], who = const [0, 2, 1, 0, 2, 1, 0, 1][i];
        ask(rivalNames[who], life.$1, Career._rivalArt(who), [life.$2, life.$3], (k) => friendship[who] += k == 0 ? 1 : -1);
    }
  }

  // ---- 終わりと、次の世代 ----

  void _farewell() {
    ending = Ending.pro;
    beats
      ..add(Beat(farewellTitle, farewellText(age), 'farewell', big: true))
      ..add(Beat(caddie!.name, farewellCaddie(caddie!.name), 'caddie'))
      ..add(Beat(rivalNames[0], farewellRival(rivalShort[0], friendship[0] >= 0, duels[0][0], duels[0][1]), 'walk'))
      ..add(Beat(afterTitle, afterText, 'dawn', options: afterOptions, onPick: (k) {
        final rank = 1 + _rng.nextInt(5) + (wins > 0 ? 0 : 3);
        beats.add(Beat(afterTitle, [afterSenior(rank), afterTeach, afterRest][k], const ['autumn', 'heir', 'spring'][k]));
      }));
  }

  /// あと一歩で勝てなかった、いちばん惜しい大きな大会。
  List<int> get _lost {
    final near = [
      for (final r in records)
        if (r.event.grand && r.event.tier != EventTier.amateur && r.rank <= 5 && !records.any((x) => x.event == r.event && x.rank == 1)) r
    ]..sort((a, b) => a.rank != b.rank ? a.rank.compareTo(b.rank) : b.event.purse.compareTo(a.event.purse));
    return near.isEmpty ? const [] : [near.first.event.id, near.first.rank, near.first.age];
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
        // 芯が無かった人は、覚えた打ち方を渡す
        traits: [for (final t in hero.traits.isNotEmpty ? hero.traits : hero.known.where((t) => t.source == TraitSource.practice)) t.index],
        lost: _lost,
        duel: duels[0],
        seen: (hero.legacy?.seen ?? 0) | (pro ? 1 : 0) | (history.any((x) => x[1] == 1) ? 2 : 0) | (bestMajor != null ? 4 : 0),
        misses: [
          for (final m in memories.entries)
            if (m.value[1] == 0) [m.key, m.value[4], 15 + m.value[0] ~/ 12]
        ],
        line: [...?hero.legacy?.line, [pro ? 1 : 0, wins, majors]],
        tall: hero.tall,
        tree: [...?hero.legacy?.tree, [hero.family, hero.given, hero.female ? 1 : 0, hero.legacy == null ? 0 : hero.elder == 2 ? 2 : 1, lifeTitle, hero.kind, _leftEvent]],
      );

  /// 次の代の宿題になる大会の番号。
  int get _leftEvent => pro ? (_lost.isNotEmpty ? _lost[0] : -1) : finalTest.id;
}
