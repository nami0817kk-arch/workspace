import 'dart:math';

import '../text.dart';
import 'data.dart';
import 'scenes.dart';

/// 成功しやすさ。数字ではなく3段階の言葉で見せる。
enum Odds {
  good,
  even,
  hard;

  String get label => oddsLabels[index];
  static Odds of(double percent) => percent >= 62
      ? good
      : percent >= 45
          ? even
          : hard;
}

/// 朝に決める、その日の作戦。
enum Plan {
  attack(1.3, 1.24),
  steady(1, 1),
  safe(.7, .72);

  const Plan(this.birdies, this.bogeys);
  final double birdies, bogeys;
  String get label => planTexts[index].$1;
  String get note => planTexts[index].$2;
}

/// その手の決め手か、怖い所。[power] の大きいものを1つずつ見せる。
typedef Mark = ({String text, bool good, double power});

class Choice {
  Choice(this.option, this.label, this.percent, this.marks);
  final Option option;
  final String label;
  final double percent;
  final List<Mark> marks;

  String _top(bool good) => marks.where((m) => m.good == good).reduce((a, b) => a.power >= b.power ? a : b).text;
  String get edge => _top(true);
  String get risk => _top(false);

  double get focused => min(95, percent + Tournament.focusPower);
  Odds odds({bool focus = false}) => Odds.of(focus ? focused : percent);
}

/// 前に同じ場面で打った一打。[ago] は何年前か、[pick] は選んだ手、[rival] はそのとき隣にいた相手。
typedef Past = ({int ago, bool ok, int pick, int rival});

class Moment {
  Moment(this.title, this.when, this.scene, this.choices, {this.rivalNote = '', this.lie = 0, this.advice, this.voice, this.past, this.memory = ''});
  final String title, when;
  final Scene scene;
  final List<Choice> choices;

  /// 同じ組のライバルが、このホールでどうしたか。
  final String rivalNote;

  /// 続きの打のとき、前の一打の良し悪し。
  final int lie;

  /// キャディがすすめる手の番号。いなければ null。ときどき外れる。
  final int? advice;

  /// 声をかけてくれる人との関係。
  final Trait? voice;

  /// 前の一打と、それを思い出す文。親が外した場面なら、文だけがある。
  final Past? past;
  final String memory;
}

class Decision {
  Decision(this.moment, this.choice, this.succeeded, {required this.focused, required this.wind, required this.gap, required this.day});
  final Moment moment;
  final Choice choice;
  final bool succeeded, focused;

  /// 選んだときの風・首位との差・日。
  final int wind, gap, day;

  static bool firstOf(Moment m) => m.scene.role == Role.first;
  bool get isFirst => firstOf(moment);

  /// パーとの差。続きの1打目では、まだ決まらない。
  int get delta => isFirst ? 0 : (succeeded ? choice.option.good : choice.option.bad);
  double get percent => focused ? choice.focused : choice.percent;

  /// 前に外した場面を、今度は決めたか。
  bool get overcame => succeeded && moment.past?.ok == false;
}

class Entrant {
  Entrant(this.name, this.skill, {this.isHero = false, this.isRival = false});
  final String name;
  final double skill;
  final bool isHero, isRival;

  /// パーとの差。[round] は今日の分、[last] はいちばん新しいホール。
  int total = 0, round = 0, last = 0;
}

enum Outcome { won, playoffLost, finished }

/// 2日間の大会1つ。朝に作戦を決め、勝負どころは3か所（初日1・最終日2）。
/// そのうち1〜2か所は、1打目の結果で次の打が変わる。選ぶのは合わせて4〜5回。
///
/// 止まる所は3つ：[needsPlan]（作戦待ち）、[moment]（勝負どころ）、[outcome]（終わり）。
class Tournament {
  Tournament(this.hero, this.event, {Random? random, this.prep = 0, this.fatigue = 0, double rivalForm = 0, this.rivalWho = 0, this.secondWho, this.caddie, this.caddieBond = 0, this.boost = 0, this.burden = 0, this.past = const {}, this.parentMisses = const {}}) : _rng = random ?? Random() {
    me = Entrant(hero.fullName, event.fit(hero), isHero: true);
    rival = Entrant(rivalNames[rivalWho], event == threeHoles ? me.skill + 1 : event.level + 1 + rivalForm, isRival: true);
    second = secondWho == null ? null : Entrant(rivalNames[secondWho!], event.level + 3, isRival: true);
    final names = [...fieldNames]..shuffle(_rng);
    entrants = [me, rival, ?second, if (event != threeHoles) for (final n in names) Entrant(n, event.field + _gauss() * 3)];
    _chains = [_rng.nextBool(), _rng.nextBool()];
    if (!_chains.contains(true)) _chains[_rng.nextInt(2)] = true;
    focus = event.mini ? 1 : maxFocus;
    _startDay();
  }

  static const days = 2;
  int get lastDay => event.mini ? 1 : days;
  int get holes => event.mini ? 3 : 18;
  int get maxFocus => hero.has(Trait.focusSense) ? 4 : 3;

  /// 集中力を使うと、成功しやすさがおよそ1段上がる。
  static const focusPower = 17.0;

  /// 縮めにいく手すべてに掛かる重し。いつも攻めるのが得にならないように置く。
  static const _boldCost = 7;

  final Hero hero;
  final Event event;

  /// 備え（0〜3）と疲れ。その日の調子に入る。
  final int prep, fatigue;

  /// 相手の番号（[rivalNames]）と、全国の舞台にいるもう1人。
  final int rivalWho;
  final int? secondWho;
  final Caddie? caddie;
  final int caddieBond;

  /// 家族や家の支え。毎日の調子に足す。
  final double boost;

  /// 名選手の子が背負う、よけいな重圧。
  final double burden;

  /// 前に打った場面と、親が外した場面（場面の名前と、親の年）。
  final Map<String, Past> past;
  final Map<String, int> parentMisses;
  final Random _rng;
  late final Entrant me, rival;
  late final Entrant? second;
  late final List<Entrant> entrants;
  late final List<bool> _chains;

  int day = 1, hole = 0;
  int wind = 0;
  double form = 0;
  late int focus;
  Plan? plan;
  Moment? moment;
  Outcome? outcome;
  final List<Decision> decisions = [];
  String call = eventStart;

  late int _momentHole;
  int _spot = 0;
  bool _playoff = false;
  final Set<Scene> _seen = {};

  bool get needsPlan => plan == null && outcome == null;
  bool get stopped => needsPlan || moment != null || outcome != null;

  List<Entrant> get standings => [...entrants]..sort((a, b) {
      final s = a.total.compareTo(b.total);
      return s != 0 ? s : (a.isHero ? 0 : 1).compareTo(b.isHero ? 0 : 1);
    });

  int rankOf(Entrant e) => entrants.where((o) => o.total < e.total).length + 1;
  bool tied(Entrant e) => entrants.any((o) => o != e && o.total == e.total);

  /// 最後の順位。プレーオフで勝てば1位、負ければ2位。
  int get finalRank => switch (outcome) { Outcome.won => 1, Outcome.playoffLost => 2, _ => rankOf(me) };

  /// ほかの選手の先頭との差。負なら自分がリードしている。プロテストでは、合格ラインとの差で、0以下なら受かる。
  int get gap {
    final others = [for (final e in entrants) if (!e.isHero) e.total]..sort();
    return me.total - others[max(0, event.pass - 1)];
  }

  bool get isTest => event.pass > 0;

  double _gauss() => sqrt(-2 * log(1 - _rng.nextDouble())) * cos(2 * pi * _rng.nextDouble());

  void _startDay() {
    hole = 0;
    plan = event.mini ? Plan.steady : null;
    wind = (event.wind + (hero.era == 2 ? 1 : 0) + _rng.nextInt(3) - 1).clamp(0, 3);
    form = (_gauss() * 2.5 + boost + prep * 1.6 - max(0, fatigue - 3) * 2).clamp(-7, 8).toDouble();
    if (hero.known.contains(Trait.coachRhythm)) form = max(form, 0);
    for (final e in entrants) {
      e.round = 0;
    }
    _momentHole = event.mini ? 2 : day == 1 ? 5 + _rng.nextInt(9) : 4 + _rng.nextInt(5);
  }

  void choosePlan(Plan p) {
    if (!needsPlan) throw StateError('the plan is already set');
    plan = p;
  }

  int _holeScore(double skill, [Plan p = Plan.steady]) {
    final x = (skill - event.level) / 10, r = _rng.nextDouble();
    final eagle = (.004 + .002 * x).clamp(0, .02) * p.birdies, birdie = eagle + (.165 + .045 * x).clamp(.05, .4) * p.birdies;
    final doubles = (.018 - .008 * x).clamp(.002, .06) * p.bogeys, bogey = doubles + (.165 - .045 * x).clamp(.03, .4) * p.bogeys;
    if (r < eagle) return -2;
    if (r < birdie) return -1;
    if (r > 1 - doubles) return 2;
    if (r > 1 - bogey) return 1;
    return 0;
  }

  void _add(Entrant e, int delta) {
    e.total += delta;
    e.round += delta;
    e.last = delta;
  }

  void _othersPlay() {
    for (final e in entrants) {
      if (!e.isHero) _add(e, _holeScore(e.skill));
    }
  }

  /// 最大3ホール進む。勝負どころで止まる。
  void step() {
    if (stopped) return;
    if (hole == holes) {
      // 前の日の結果を見せ終えたので、次の日の朝へ
      day++;
      call = dayStart(gap, isTest);
      _startDay();
      return;
    }
    final before = me.round;
    for (var i = 0; i < 3; i++) {
      final next = hole + 1;
      _othersPlay();
      if (next == _momentHole) {
        moment = _regularMoment(next);
        return;
      }
      _add(me, _holeScore(me.skill + form, plan!));
      hole = next;
      if (hole == holes) break;
    }
    call = _callFor(me.round - before);
    if (hole == holes) _endDay();
  }

  Moment _regularMoment(int hole) {
    final last = day == lastDay && hole == holes;
    final (title, pressure) = event.mini
        ? (last ? titleKidsLast : event == kidsCup ? titleKids : titleThree, last ? 4.0 : 1.0)
        : day == 1
        ? (titleDay1, 2.0)
        : last
            ? (gap.abs() <= 2 ? titleLastHole(isTest ? -gap : -gap - 1, isTest) : titleFinal(gap, isTest), 9.0)
            : (titleFinal(gap, isTest), gap <= 1 ? 7.0 : gap <= 4 ? 4.0 : 2.0);
    final chain = !event.mini && _spot < 2 && _chains[_spot];
    return _make(title, event.mini ? holeLabel(hole) : dayLabel(day, hole), pressure, chain ? {Role.first} : {Role.single, Role.normal}, need: last && gap <= 2 && !event.mini ? min(-gap, 0) : 0);
  }

  double _pressure = 0;

  /// [need] は並ぶのに要る、パーとの差。届く選択肢のある場面だけを出す。
  Moment _make(String title, String when, double pressure, Set<Role> roles, {int need = 0, int lie = 0}) {
    _pressure = pressure;
    final all = scenes.where((s) => roles.contains(s.role) && s.options.any((o) => o.good <= need)).toList();
    final fresh = all.where((s) => !_seen.contains(s)).toList();
    // 続けて同じ種類の場面にしない
    final last = decisions.isEmpty ? null : decisions.last.moment.scene.phase;
    var pool = fresh.where((s) => s.phase != last).toList();
    if (pool.isEmpty) pool = fresh.isNotEmpty ? fresh : all;
    final scene = pool[_rng.nextInt(pool.length)];
    _seen.add(scene);
    final close = day == lastDay && (rival.total - me.total).abs() <= 4 && !_playoff;
    final was = past[scene.id], parent = was == null ? parentMisses[scene.id] : null;
    // 氷室は、前にここで選んだ手を覚えている
    final read = was != null && rivalWho == 0 && was.rival == 0 && day == lastDay ? was.pick : -1;
    final shade = was == null ? (parent == null ? 0 : 4) : was.ok ? 5 : -6;
    final choices = [for (final (i, o) in scene.options.indexed) _choice(scene, o, scene.optionText(i), max(0, pressure + burden), lie + shade, read: i == read)];
    return Moment(title, when, scene, choices,
        rivalNote: close && lie == 0 && scene.role != Role.trouble ? rivalHole(rivalShort[rivalWho], rival.last) : '', lie: lie, advice: _advise(scene, choices), voice: _voice(scene),
        past: was, memory: was != null ? memoryText(was.ok, was.ago) : parent != null ? parentMissText(parent) : '');
  }

  /// この場面で力をくれる人。
  Trait? _voice(Scene s) => hero.known.where((t) => t.source == TraitSource.people && s.options.any((o) => applies(t, s, o))).firstOrNull;

  /// 長く組むほど、よく当たる。
  int? _advise(Scene s, List<Choice> choices) {
    if (caddie == null) return null;
    if (_rng.nextDouble() > min(.95, .55 + caddieBond * .08)) return _rng.nextInt(choices.length);
    final first = s.role == Role.first;
    return choices.indexOf(choices.reduce((a, b) => expected(a, first: first) <= expected(b, first: first) ? a : b));
  }

  /// 隠れた素質が効く手か。
  static bool talentFits(Talent t, Scene s, Option o, {required int wind, required int day, required int gap, bool focused = false}) => switch (t) {
        Talent.wind => wind >= 2 && o.wind >= 2,
        Talent.clutch => day == days && o.good < 0,
        Talent.touch => s.phase == Phase.putt,
        Talent.power => o.ability == Ability.driveDistance,
        Talent.narrow => o.ability == Ability.driveAccuracy || o.ability == Ability.wood,
        Talent.pin => Club.iron.abilities.contains(o.ability) && o.good < 0,
        Talent.sand => o.ability == Ability.bunker || s.id == 'buriedBunker' || s.groundAt(o.miss) == Ground.sand,
        Talent.grass => o.ability == Ability.rough || s.role == Role.trouble,
        Talent.focus => focused,
        Talent.chased => day == days && gap <= 0,
      };
  bool _gifted(Talent t, Scene s, Option o) => talentFits(t, s, o, wind: wind, day: day, gap: gap);

  Choice _choice(Scene s, Option o, String label, double pressure, int lie, {bool read = false}) {
    final marks = <Mark>[];
    final p = percentOf(s, o, pressure, marks: marks) + lie - (read ? 7 : 0);
    if (read) marks.add((text: markRead, good: false, power: 12));
    // 何も特別なことがなくても、決め手と怖い所を1つずつ言えるようにする
    final skill = hero[o.ability] - event.level;
    marks
      ..add((text: abilityEdge(o.ability.label, skill >= 4), good: true, power: skill >= 4 ? min(skill * 1.0, 8) : 1))
      ..add((text: o.good < 0 ? edgeBold : edgeSafe, good: true, power: 2))
      ..add((text: missText(s.groundAt(o.miss)?.index, s.phase == Phase.putt, o.bad), good: false, power: 4));
    if (skill <= -4) marks.add((text: abilityRisk(o.ability.label), good: false, power: min(-skill * .8, 8)));
    if (o.wind * wind >= 6) marks.add((text: riskWind, good: false, power: o.wind * wind * 1.0));
    return Choice(o, label, p.clamp(8, 92).toDouble(), marks);
  }

  /// 特性が、この場面のこの手に効くか。
  bool applies(Trait t, Scene s, Option o) {
    final finalDay = day == lastDay, long = s.phase == Phase.tee || s.phase == Phase.approach;
    return switch (t) {
      Trait.windproof => long && wind >= 2 && o.wind >= 2,
      Trait.comeback => finalDay && gap > 0 && o.good < 0,
      Trait.holdLead => finalDay && gap <= 0,
      Trait.recovery => s.role == Role.trouble || s.id == 'buriedBunker',
      Trait.fullSwing => o.ability == Ability.driveDistance,
      Trait.lowShot => o.shot == Shot.low,
      Trait.highStop => o.shot == Shot.high,
      Trait.bumpRun => o.shot == Shot.roll,
      Trait.linePutt => o.ability == Ability.shortPutt,
      Trait.coachRhythm => false, // 調子に効くので、手には出さない
      Trait.fatherLine => o.ability == Ability.longPutt,
      Trait.rivalFire => rival.total <= me.total && o.good < 0,
      Trait.easyWalk => finalDay && o.good < 0,
      Trait.windSense => _gifted(Talent.wind, s, o),
      Trait.iceHeart => _gifted(Talent.clutch, s, o),
      Trait.quietHand => _gifted(Talent.touch, s, o),
      Trait.powerSense => _gifted(Talent.power, s, o),
      Trait.narrowSense => _gifted(Talent.narrow, s, o),
      Trait.pinSense => _gifted(Talent.pin, s, o),
      Trait.sandSense => _gifted(Talent.sand, s, o),
      Trait.grassSense => _gifted(Talent.grass, s, o),
      Trait.focusSense => false, // 集中力の数に効く
      Trait.chasedSense => _gifted(Talent.chased, s, o),
      Trait.bigWin => finalDay && event.grand && o.good < 0,
      Trait.bigFall => finalDay && gap <= 0,
      Trait.rebirth => finalDay && gap > 0,
      Trait.duel => finalDay && (rival.total - me.total).abs() <= 3 && o.good < 0,
      Trait.healed => s.role == Role.trouble,
    };
  }

  /// 重圧は、攻めるほど重く、心が強いほど軽い。性格でも変わる。
  double percentOf(Scene s, Option o, double pressure, {List<Mark>? marks}) {
    final nerve = min(1, .1 + .3 * (o.bad - o.good));
    final strain = switch (hero.nature) {
      Nature.fighter => gap > 0 ? .3 : 1.3,
      Nature.calm => .6,
      Nature.thinker => 1.3,
      _ => 1.0,
    };
    final breeze = hero.nature == Nature.thinker ? .5 : 1.0;
    var p = 50 + (hero[o.ability] - event.level) * 1.5 + o.base - (o.good < 0 ? _boldCost : 0) + form - o.wind * wind * breeze - pressure * strain * nerve * (100 - hero[Ability.mental]) / 50;

    final last = decisions.lastOrNull, bold = o.good < 0;
    final mood = switch (hero.nature) {
      Nature.calm => last?.succeeded == true && bold ? -4.0 : 0.0,
      Nature.sunny => last?.succeeded == false ? 7.0 : last != null && last.choice.option.good >= 0 && !bold ? -4.0 : 0.0,
      Nature.bold => bold ? 4.0 : -4.0,
      Nature.careful => bold ? -4.0 : 4.0,
      Nature.moody => form > 2 ? 5.0 : form < -2 ? -5.0 : 0.0,
      Nature.stubborn => last == null ? 0.0 : (last.choice.option.good < 0) == bold ? 5.0 : -4.0,
      _ => 0.0,
    };
    p += mood;
    if (mood != 0) marks?.add((text: natureMark(hero.nature.label, mood > 0), good: mood > 0, power: mood.abs()));
    p += switch (plan) { Plan.attack => o.good < 0 ? 3 : -3, Plan.safe => o.good < 0 ? -3 : 3, _ => 0 };

    if (s.phase != Phase.putt) {
      final side = missSide(o), bend = switch (hero.shape) { Shape.fade => 1, Shape.draw => -1, _ => 0 };
      if (side != 0 && bend != 0 && s.phase != Phase.around) {
        p += side == bend ? -9 : 9;
        marks?.add((text: side == bend ? markBendBad : markBendGood, good: side != bend, power: 9));
      }
      final own = switch (hero.shape) { Shape.low => Shot.low, Shape.high => Shot.high, _ => null };
      if (own != null && (o.shot == Shot.low || o.shot == Shot.high)) {
        p += o.shot == own ? 7 : -7;
        marks?.add((text: shotMark(o.shot == Shot.low, o.shot == own), good: o.shot == own, power: 7));
      }
      // 高い球は、風にいちばん流される。まっすぐな球は、どこでも少しだけ困らない
      if (hero.shape == Shape.high && wind >= 2 && o.wind >= 2 && o.shot != Shot.high) p -= 4;
      if (hero.shape == Shape.straight && side != 0 && s.phase != Phase.around) p += 2;
    }
    for (final t in hero.powers) {
      if (!applies(t, s, o)) continue;
      p += t.source.power;
      marks?.add((text: t.label, good: true, power: t.source.power + 1));
    }
    // 隠れた素質は、効いていても画面に出さない。特性になったあとは、そちらで数える
    if (!hero.traits.contains(Trait.ofTalent(hero.talent)) && _gifted(hero.talent, s, o)) p += 5;
    final help = switch (caddie) {
      Caddie.wind => wind >= 1 && o.wind >= 2,
      Caddie.green => s.phase == Phase.putt,
      null => false,
    };
    if (help) {
      p += 5;
      marks?.add((text: caddieMark(caddie!.name), good: true, power: 5));
    }
    return p;
  }

  Decision choose(Choice c, {bool withFocus = false}) {
    final m = moment;
    if (m == null || !m.choices.contains(c)) throw StateError('not an available choice');
    if (withFocus && focus == 0) throw StateError('no focus left');
    if (withFocus) focus--;
    final ok = _rng.nextDouble() * 100 < (withFocus ? c.focused : c.percent);
    final d = Decision(m, c, ok, focused: withFocus, wind: wind, gap: gap, day: day);
    decisions.add(d);
    moment = null;
    if (d.isFirst) {
      final (role, lie) = nextLie(c.option, ok);
      moment = _make(titleSecond, m.when, _pressure, {role}, lie: lie);
      call = '';
      return d;
    }
    if (_playoff) {
      _finishPlayoff(d.delta);
      return d;
    }
    // 良い一打が出ると、集中力が1つ戻ることがある
    if (d.delta < 0 && focus < maxFocus && _rng.nextDouble() < (hero.talent == Talent.focus ? .6 : .35)) focus++;
    _add(me, d.delta);
    hole++;
    _spot++;
    call = '';
    if (hole == holes) {
      _endDay();
    } else if (event.mini) {
      _momentHole = holes;
    } else if (_spot == 2) {
      // 競っていれば最終ホールまで取っておく。離れていれば途中で最後の勝負どころが来る
      _momentHole = gap.abs() <= 3 ? 18 : 12 + _rng.nextInt(4);
    }
    return d;
  }

  /// 1打目の結果から、次の場面の種類と、成功しやすさへの足し引き。
  static (Role, int) nextLie(Option o, bool ok) => ok
      ? (o.good < 0 ? (Role.chance, o.bad == 2 ? 12 : 4) : (Role.normal, 2))
      : (Role.trouble, o.bad == 2 ? -8 : 0);

  void _endDay() {
    if (event == kidsCup) {
      // 初めての大会は、優勝した氷室に、ちょうど1打届かない
      for (final e in entrants) {
        if (!e.isHero) e.total = max(e.total, me.total);
      }
      rival.total = me.total - 1;
      call = '';
      outcome = Outcome.finished;
      return;
    }
    if (day < lastDay) {
      call = dayEnd(day, me.round);
    } else if (gap == 0 && !isTest) {
      _playoff = true;
      call = playoffStart;
      moment = _make(titlePlayoff, playoffLabel, 10, {Role.single, Role.normal});
    } else {
      call = dayEnd(day, me.round);
      outcome = gap < 0 && !isTest ? Outcome.won : Outcome.finished;
    }
  }

  void _finishPlayoff(int mine) {
    final others = entrants.where((e) => !e.isHero && e.total == me.total).toList();
    var score = mine;
    while (true) {
      final best = others.map((e) => _holeScore(e.skill)).reduce(min);
      if (score != best) {
        outcome = score < best ? Outcome.won : Outcome.playoffLost;
        return;
      }
      score = _holeScore(me.skill + form);
    }
  }

  String _callFor(int change) {
    final pool = change <= -2
        ? callsGreat
        : change == -1
            ? callsGood
            : change == 0
                ? callsEven
                : change == 1
                    ? callsBad
                    : callsAwful;
    return pool[_rng.nextInt(pool.length)];
  }

  /// その手を選んだときに、平均して何打失うか（小さいほど得）。結果だけの大会と、数字の点検に使う。
  static double expected(Choice c, {bool first = false}) {
    final o = c.option;
    double value(bool ok) {
      if (!first) return (ok ? o.good : o.bad).toDouble();
      return switch (nextLie(o, ok)) {
        (Role.chance, > 6) => -.45,
        (Role.chance, _) => -.3,
        (Role.trouble, < 0) => .55,
        (Role.trouble, _) => .4,
        _ => 0,
      };
    }

    return (c.percent * value(true) + (100 - c.percent) * value(false)) / 100;
  }

  /// 初日だけ、まずまずの選び方で進める。最終日の朝で止まる。
  void playFirstDay() => _autoWhile(() => day < days || !needsPlan);

  /// 結果だけの大会。まずまずの選び方で最後まで進める。
  void playOut() => _autoWhile(() => outcome == null);

  void _autoWhile(bool Function() on) {
    while (on()) {
      final m = moment;
      if (needsPlan) {
        choosePlan(Plan.steady);
      } else if (m != null) {
        final first = m.scene.role == Role.first;
        choose(_rng.nextDouble() < .6
            ? m.choices.reduce((a, b) => expected(a, first: first) <= expected(b, first: first) ? a : b)
            : m.choices[_rng.nextInt(m.choices.length)]);
      } else {
        step();
      }
    }
  }
}
