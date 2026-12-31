import 'dart:math';

import '../l10n.dart';
import 'data.dart';
import 'drill.dart';
import 'fame.dart';
import 'heart.dart';
import 'house.dart';
import 'junior.dart';
import 'legacy.dart';
import 'menu.dart';
import 'match.dart';
import 'off.dart';
import 'people.dart';
import 'pupil.dart';
import 'tactic.dart';
import 'tally.dart';
import 'talk.dart';
import 'things.dart';
import 'tour.dart';
import 'fairs.dart';
import 'town.dart';
import 'weeks.dart';
import 'year.dart';

export 'fame.dart';
export 'heart.dart';
export 'house.dart';
export 'junior.dart';
export 'legacy.dart';
export 'menu.dart';
export 'off.dart';
export 'people.dart';
export 'talk.dart';
export 'things.dart';
export 'tour.dart';
export 'fairs.dart';
export 'town.dart';
export 'weeks.dart';
export 'year.dart';

/// 練習。1回に1つだけ選ぶ。
enum Practice {
  serve(Say('サーブ', 'Serve'), Style.power, 8, [Ability.serve]),
  forehand(Say('フォアハンド', 'Forehand'), Style.power, 8, [Ability.forehand]),
  backhand(Say('バックハンドと返球', 'Backhand and return'), Style.allRound, 8, [Ability.backhand, Ability.returning]),
  net(Say('ネットプレー', 'Net play'), Style.net, 8, [Ability.net]),
  running(Say('走り込み', 'Running'), Style.grinder, 12, [Ability.footwork, Ability.stamina]),
  sparring(Say('試合形式', 'Practice sets'), Style.allRound, 11, [Ability.mental, Ability.returning]),
  prepare(Say('次の大会に備える', 'Prepare for the event'), null, 6, []),
  flaw(Say('課題に取り組む', 'Work on the flaw'), null, 9, []),
  rest(Say('休む', 'Rest'), null, -25, []);

  const Practice(this.label, this.style, this.fatigue, this.abilities);
  final Say label;

  /// 重ねると近づく型。
  final Style? style;
  final int fatigue;

  /// 伸びる能力。2つあるときは前のほうがよく伸びる。
  final List<Ability> abilities;

  /// その組み立てを覚える練習。
  static Practice teaching(Scheme s) => values.lastWhere((p) => p.scheme == s);

  /// 練習の画面で選ぶときの名前。
  Say get aim => abilities.firstOrNull?.label ?? label;

  /// 重ねると、試合で使えるようになる組み立て。
  Scheme? get scheme => switch (this) {
        serve || forehand => Scheme.attack,
        backhand => Scheme.counter,
        net => Scheme.net,
        running => Scheme.grind,
        sparring => Scheme.mix,
        _ => null,
      };
}

/// 直前の練習の中身。見せたら消す。保存しない。
class Lesson {
  Lesson(this.practice, this.ability, this.day, this.word, [this.work]);
  final Practice practice;

  /// 画面で選んだ狙い。
  final Work? work;
  Say get label => work?.label ?? practice.label;

  /// 中心に鍛えた能力。備える練習では無い。
  final Ability? ability;
  final Day day;
  final Say word;

  /// できるようになったこと。
  final List<Say> learned = [];

  /// 試合で使えるようになった組み立て。[mastered] なら、得意になったもの。
  Scheme? scheme;
  bool mastered = false;

  /// この回の週の並び。
  List<Week> weeks = const [];

  /// たまったポイント（[Pts] の順）。
  List<int> points = const [0, 0, 0, 0, 0, 0];
}

/// 世界の順位の1行。[pro] が null なら自分。[before] は去年の順位。
class Standing {
  const Standing(this.pro, this.rank, this.before);
  final Pro? pro;
  final int? rank, before;
}

/// 終わった1試合。
class Played {
  Played(this.round, this.foe, this.foeId, this.won, this.score, {required this.auto, this.mates, this.got = const [], this.tally});
  Played.fromJson(Map<String, dynamic> j)
      : round = _say(j['round']),
        foe = _say(j['foe']),
        foeId = j['foeId'] as int,
        won = j['won'] as bool,
        score = j['score'] as String,
        auto = j['auto'] as bool,
        mates = j['mates'] as int?,
        got = [for (final v in j['got'] as List? ?? const []) v as int],
        tally = j['tally'] == null ? null : MatchStats.from(j['tally'] as List);
  final Say round, foe;
  final int foeId;
  final bool won, auto;
  final String score;

  /// この試合でもらったポイント（[Pts] の順）。前の保存では空。
  final List<int> got;

  /// 試合の数字。結果だけの試合では null。
  final MatchStats? tally;

  /// 団体戦で、仲間2人が取った数。
  final int? mates;

  /// 次へ進めるか。団体戦は、3試合のうち2つ取ればよい。
  bool get through => mates == null ? won : mates! + (won ? 1 : 0) >= 2;

  Map<String, dynamic> toJson() => {'round': _pair(round), 'foe': _pair(foe), 'foeId': foeId, 'won': won, 'score': score, 'auto': auto, 'mates': ?mates, if (got.isNotEmpty) 'got': got, 'tally': ?tally?.json};
}

Say _say(dynamic v) => Say((v as List)[0] as String, v[1] as String);
List<String> _pair(Say s) => [s.ja, s.en];

/// 出ている大会。
class Run {
  Run(this.event, this.seed,
      {required this.qualifying, this.rivalRound, this.coach = false, this.trainer = false, this.edge = 0, this.prep, this.focus, this.guard, this.mine = false, this.seeded = false, this.lucky = false, int? round, List<Played>? played})
      : played = played ?? [],
        round = round ?? (byeFor(event, seeded) ? 1 : 0);
  final Event event;

  /// 相手はこの数から決まる。開き直しても同じ相手になる。
  final int seed;
  final bool qualifying;

  /// ライバルと当たる試合。
  final int? rivalRound;

  /// 連れて来た人と、備えの効き目と、かばっている所。
  final bool coach, trainer;
  final double edge;

  /// 対策練習で備えた組み立てと、その枠の数。
  final (Scheme, int)? prep;

  /// この大会へ向けて伸ばした能力。
  final Ability? focus;
  final Body? guard;

  /// この大会は全部自分で戦う。
  final bool mine;

  /// シードが付いている。
  final bool seeded;

  /// 1000のシードは、1回戦を戦わずに2回戦から始まる。
  static bool byeFor(Event e, bool seeded) => e.tier == Tier.t1000 && seeded;

  /// 予選の最後で負けたが、欠場が出て本戦に入れた。
  bool lucky;

  /// 次の試合。予選から数える。
  int round;
  final List<Played> played;

  int get qualifiers => _qualifiers;
  int get _qualifiers => qualifying ? event.tier.qualifying.length : 0;
  int get rounds => _qualifiers + event.tier.main.length;
  int get mainWins => max(0, round - _qualifiers);
  bool get champion => round == rounds;

  /// 最終戦の総当たり。2勝すれば準決勝へ。
  bool get _group => event.tier == Tier.finals && played.length <= groupGames;
  static const groupGames = 3;
  int get groupWins => played.take(groupGames).where((p) => p.won).length;
  bool get over =>
      champion ||
      (_group
          ? played.length == groupGames && groupWins < 2
          : played.isNotEmpty && !played.last.through && !(lucky && played.length == _qualifiers));
  bool get missedMain => over && !champion && round < _qualifiers;
  bool get rivalNext => round == rivalRound;

  /// [r] 番目の試合。シードで1回戦を戦っていなければ、そのぶんずれる。繰り上がりのときは、負けた予選の試合。
  Played? playedAt(int r) {
    final i = r - (byeFor(event, seeded) ? 1 : 0);
    return i >= 0 && i < played.length ? played[i] : null;
  }

  int get _depth => event.tier == Tier.finals && mainWins <= groupGames ? groupWins : mainWins;

  /// 予選で勝った数の点は、4大大会と1000だけにある。
  int get points {
    final t = event.tier;
    final (through, last) = t.qualified;
    if (missedMain) return round == _qualifiers - 1 ? last : t == Tier.slam ? 8 * round : 0;
    if (t == Tier.finals) return groupWins * 200 + (mainWins > groupGames ? 400 : 0) + (champion ? 500 : 0);
    // 1回戦を免除されて初戦で負けると、1回戦で負けた人の点になる
    if (byeFor(event, seeded) && mainWins == 1) return t.points.first;
    return t.points[mainWins] + (!qualifying ? 0 : lucky ? last : through);
  }

  int get prize => missedMain ? event.tier.prizes.first ~/ 4 : event.tier.prizes[_depth];

  /// シードの無い人は、4人に1人が1回戦でシード選手に当たる。
  bool toughAt(int r) => !seeded && event.tier.seeds > 0 && r == _qualifiers && Random(seed).nextInt(4) == 0;
  bool get toughDraw => toughAt(round);
  int targetAt(int r) => toughAt(r) ? event.tier.main[3] : [...event.tier.qualifying.take(_qualifiers), ...event.tier.main][r];
  int get target => targetAt(round);

  /// 負けた所。
  Say get outAt => _group ? const Say('総当たり', 'Group stage') : roundName(round);

  Say roundName(int r) {
    if (r < _qualifiers) return Say('予選${r + 1}回戦', 'Qualifying round ${r + 1}');
    if (event.tier == Tier.finals && r < groupGames) return Say('総当たり${r + 1}試合目', 'Group match ${r + 1}');
    return switch (rounds - r) {
      1 => const Say('決勝', 'Final'),
      2 => const Say('準決勝', 'Semifinal'),
      3 => const Say('準々決勝', 'Quarterfinal'),
      _ => Say('${r - _qualifiers + 1}回戦', 'Round ${r - _qualifiers + 1}'),
    };
  }
}

class Gain {
  Gain(this.ability, this.amount);
  final Ability ability;
  final int amount;
}

/// 合間の大会のまとめ。[tier] はいちばん大きかった段。
class Gap {
  Gap(this.tier, this.events, this.wins, this.losses, this.titles, this.points);
  final Tier tier;
  final int events, wins, losses, titles, points;
}

/// 「初めて」の場面1つ。
class Chapter {
  Chapter(this.title, this.text, this.headline);
  final Say title, text, headline;
}

/// 用具メーカーとの約束。[until] の回までに [target] 位。
class Deal {
  Deal(this.target, this.until);
  final int target, until;
}

/// プロの一生。18歳から引退まで、1年ずつ進む。画面を持たない。
///
/// 毎回の流れは、[story] があれば [answer]、[pain] があれば [care] を決め、[plan] で練習と大会を選ぶ。
/// [run] が入ったら [play]／[skip] で試合を進め、終わったら [leave] で次の回へ。
/// [finished] になったら、30歳からは [decide] で続けるかを決め、[settle] で来年を決めて [nextYear] へ。
class Season {
  Season(Player hero, {this.coach = Coach.alone, this.goal = Goal.top300, this.me = const Me(), Random? random})
      : _rng = random ?? Random(),
        style = hero.style,
        born = hero.style,
        abilities = [...hero.abilities] {
    yearFrom = [...abilities];
    lean[hero.style] = 12;
    final to = const {Style.power: 0, Style.grinder: 1, Style.net: 2}[hero.style];
    if (to != null) tilt = [for (var i = 0; i < 24; i++) i % 3 == to ? 2 : -1];
    signatures = [Shot.specialOf(hero.style)];
    roster = Roster(_rng.nextInt(1 << 30), born);
    talents = _bornWith(hero.style);
  }

  /// [Season.eve] の土台。[child] は [childOf] で決まる。
  ///
  /// [elder] は前の主人公。決め技を1つと、離れた人でなければ伸びやすさを1段受け継ぐ。
  Season.child(this.me, Player child, {this.elder, Random? random})
      : _rng = random ?? Random(),
        coach = Coach.alone,
        goal = Goal.top300,
        style = child.style,
        born = child.style,
        abilities = [...child.abilities] {
    yearFrom = [...abilities];
    year = -6;
    lean[child.style] = 6;
    for (final s in Scheme.values) {
      craft[s] = Scheme.first(child.style).contains(s) ? schemeAt : 0;
    }
    signatures = [Shot.specialOf(child.style)];
    roster = Roster(_rng.nextInt(1 << 30), born);
    talents = _bornWith(child.style);
    results = [];
    fatigue = 5;
    if (elder case final e?) {
      if (!signatures.contains(e.shot)) signatures.add(e.shot);
      if (e.after == After.away) {
        allowed = true;
      } else {
        passGift(talents, e.gift);
        insight[e.gift.index] = insightNeeded;
      }
      timeline.add((now, Say('{elder}から「${e.shot.label.ja}」を受け継いだ', 'Inherited from {elder}: ${e.shot.label.en}')));
      news = [
        const Say('町のクラブには、まだグスト先生がいた。{elder}のことも、よく覚えていた。', 'Old Coach Gust was still at the town club. He remembered {elder} very well.'),
        Say('受け継いだ決め技：「${e.shot.label.ja}」', 'Inherited signature shot: ${e.shot.label.en}'),
      ];
    }
  }

  /// 18歳の冬、プロになる直前から始める。次に [turnPro]。子どもの頃は、もう起きたこととして持つ。
  factory Season.eve(Me me, Player child, {Legend? elder, Random? random}) {
    final s = Season.child(me, child, elder: elder, random: random).._ready();
    final to = const {Style.power: 0, Style.grinder: 1, Style.net: 2}[child.style];
    if (to != null) s.tilt = [for (var i = 0; i < 24; i++) i % 3 == to ? 2 : -1];
    for (final a in ([...Ability.values]..sort((a, b) => s.abilities[b.index] - s.abilities[a.index])).take(4)) {
      s.skills.add(s._nextSkill(a, 0));
    }
    s.insight.fillRange(0, s.insight.length, insightNeeded);
    // 離れた人の子は、自分で1つ多く覚えている
    for (final x in Scheme.values.where((x) => !s.knows(x)).take(elder?.after == After.away ? 2 : 1).toList()) {
      s.craft[x] = schemeAt;
    }
    s.met[Roster.rivalId] = (2, 4);
    s.firsts.add(First.meet);
    const event = Say('全国ジュニア', 'National Juniors');
    final text = fill(First.meet.text, event, Roster.rivalName);
    s.cards.add(Chapter(First.meet.title, Say('12歳の夏。${text.ja}', 'The summer you were twelve. ${text.en}'), fill(First.meet.headline, event, Roster.rivalName, 12)));
    s.timeline.add((-6 * calendar.length, First.meet.title));
    return s;
  }

  /// [turnPro] を待つ所へ。前の版の、学生の途中だった記録もここへ来る。
  void _ready() {
    final sum = abilities.reduce((a, b) => a + b);
    for (final a in Ability.values) {
      _grow(a, max(0, ((_expected - sum) / 8).round()));
    }
    year = -1;
    slot = months.length;
    run = null;
    live = null;
    story = null;
    pain = null;
    care = null;
    talk = null;
    toShow = 0;
  }

  Season.fromJson(Map<String, dynamic> j, {Random? random})
      : _rng = random ?? Random(),
        style = Style.values.byName(j['style'] as String),
        born = Style.values.byName(j['born'] as String),
        coach = Coach.values.byName(j['coach'] as String),
        goal = Goal.values.byName(j['goal'] as String),
        me = j['me'] == null ? const Me() : Me.fromJson(j['me'] as Map<String, dynamic>),
        abilities = _ints(j['abilities']) {
    roster = Roster(j['world'] as int, born);
    if (j['tilt'] != null) tilt = _ints(j['tilt']);
    if (j['stock'] != null) stock = _ints(j['stock']);
    yearFrom = j['yearFrom'] == null ? [...abilities] : _ints(j['yearFrom']);
    if (j['flow'] case final List all) flow = [for (final v in all) _ints(v)];
    if (j['courts'] case final List all) courts = [for (final v in all) _ints(v)];
    if (j['yearTally'] case final List v) yearTally = MatchStats.from(v);
    yearHands = j['yearHands'] as int? ?? 0;
    worked = _by(Ability.values, j['worked']);
    feat = _by(Shot.values, j['feat']);
    featDone = j['featDone'] as int? ?? 0;
    taught = {for (final n in j['taught'] as List? ?? const []) Shot.values.byName(n as String)};
    primed = {for (final n in j['primed'] as List? ?? const []) Shot.values.byName(n as String)};
    honed = {for (final e in (j['honed'] as Map? ?? const {}).entries) Shot.values.byName(e.key as String): e.value as int};
    tended = j['tended'] as int? ?? 0;
    if (j['worn'] case final List w) worn = [for (final x in w) (x as num).toDouble()];
    if (j['pupil'] case [final int n, final int at]) {
      pupil = n;
      pupilAt = at;
    }
    strained = j['strained'] as bool? ?? false;
    knacks = {for (final n in j['knacks'] as List? ?? const []) Knack.values.byName(n as String)};
    mastery = {for (final e in (j['mastery'] as Map? ?? const {}).entries) Shot.values.byName(e.key as String): e.value as int};
    seenArts = {..._ints(j['seenArts'] ?? const [])};
    streak = {for (final e in (j['streak'] as Map? ?? const {}).entries) e.key as String: e.value as int};
    if (j['runPoints'] case final p?) runPoints = _ints(p);
    talents = [for (final i in _ints(j['talents'])) Talent.values[i]];
    signatures = [for (final n in j['signatures'] as List) Shot.values.byName(n as String)];
    // 段を持たない前の保存は、決めた回数から
    stages = j['stages'] is Map
        ? {for (final e in (j['stages'] as Map).entries) Shot.values.byName(e.key as String): e.value as int}
        : {for (final e in mastery.entries) e.key: Shot.stageAt(e.value)};
    benched = j['benched'] is List ? {for (final n in j['benched'] as List) Shot.values.byName(n as String)} : signatures.skip(carryMost).toSet();
    final n = j['numbers'] as Map<String, dynamic>;
    int of(String name) => n[name] as int;
    slot = of('slot');
    year = n['year'] as int? ?? 0;
    byHand = n['byHand'] as int? ?? 0;
    yearBest = n['yearBest'] as int? ?? bestRank;
    aimRank = n['aimRank'] as int? ?? 0;
    money = of('money');
    wins = of('wins');
    losses = of('losses');
    titles = of('titles');
    minorTitles = of('minorTitles');
    earned = of('earned');
    spent = of('spent');
    events = of('events');
    rankBefore = of('rankBefore');
    bestRank = of('bestRank');
    out = of('out');
    painCount = of('painCount');
    protectedLeft = of('protectedLeft');
    protectedRank = of('protectedRank');
    rivalPoints = of('rivalPoints');
    rivalWins = of('rivalWins');
    rivalLosses = of('rivalLosses');
    noaFire = n['noaFire'] as int? ?? 0;
    hunted = n['hunted'] as int? ?? 0;
    noaUp = n['noaUp'] as int? ?? 0;
    exposure = of('exposure');
    calm = n['calm'] as int? ?? calm;
    flawLeft = of('flawLeft');
    firstLosses = of('firstLosses');
    noOffer = of('noOffer');
    offeredAt = of('offeredAt');
    fatigue = (j['fatigue'] as num).toDouble();
    form = (j['form'] as num).toDouble();
    goalMet = j['goalMet'] as bool;
    comingBack = j['comingBack'] as bool;
    champion = j['champion'] as bool? ?? false;
    skills = {for (final n in j['skills'] as List? ?? const []) Skill.values.byName(n as String)};
    for (final (i, v) in _ints(j['craft'] ?? const []).indexed) {
      craft[Scheme.values[i]] = v;
    }
    reach = [for (final v in j['reach'] as List? ?? reach) (v as num).toDouble()];
    stuck = _by(Practice.values, j['stuck']);
    hitWall = j['wall'] as bool? ?? false;
    flaw = _by(Ability.values, j['flaw']);
    lastFlaw = _by(Ability.values, j['lastFlaw']);
    pain = _by(Body.values, j['pain']);
    care = _by(Care.values, j['care']);
    story = _by(Story.values, j['story']);
    insight.setAll(0, _ints(j['insight']));
    for (final (i, v) in _ints(j['lean']).indexed) {
      lean[Style.values[i]] = v;
    }
    results = [for (final r in j['results'] as List) ((r as List)[0] as int, r[1] as int)];
    known = {for (final e in (j['known'] as Map).entries) int.parse(e.key as String): {for (final h in _ints(e.value)) Habit.values[h]}};
    notes = {for (final e in (j['notes'] as Map? ?? const {}).entries) int.parse(e.key as String): (Scheme.values[(e.value as List)[0] as int], e.value[1] as int, e.value[2] as int)};
    if (j['live'] case [final int seed, final List moves]) live = (seed, [for (final v in moves) _ints(v)]);
    if (j['wanted'] case [final int foe, final int mine]) wanted = (Scheme.values[foe], Scheme.values[mine]);
    if (j['noaSaw'] case final int i) noaSaw = Scheme.values[i];
    if (j['noaRead'] case final String n) noaRead = Shot.values.byName(n);
    met = {for (final e in (j['met'] as Map).entries) int.parse(e.key as String): ((e.value as List)[0] as int, e.value[1] as int)};
    firsts = {for (final n in j['firsts'] as List) First.values.byName(n as String)};
    cards = [for (final c in j['cards'] as List) Chapter(_say(c[0]), _say(c[1]), _say(c[2]))];
    timeline = [for (final t in j['timeline'] as List) ((t as List)[0] as int, _say(t[1]))];
    trophies = [for (final t in j['trophies'] as List) _say(t)];
    news = [for (final t in j['news'] as List) _say(t)];
    elder = j['elder'] == null ? null : Legend.fromJson(j['elder'] as Map<String, dynamic>);
    if (j['fame'] case final Map<String, dynamic> f) {
      fame = Fame.fromJson(f);
    } else if (year >= 0) {
      fame.n[Tally.old] = 1;
    }
    sendoff = j['sendoff'] as int? ?? 0;
    sendoffWon = j['sendoffWon'] as bool? ?? false;
    told = {for (final t in j['told'] as List? ?? const []) t as String};
    talk = [...hearts, for (final v in visits.values) v.talk].where((t) => t.id == j['talk']).firstOrNull;
    love = _by(Who.values, j['love']);
    chosen = j['chosen'] as bool? ?? false;
    kid = j['kid'] == null ? null : Child.fromJson(j['kid'] as List);
    ritual = _by(Ritual.values, j['ritual']);
    shirt = _by(Shirt.values, j['shirt']) ?? shirt;
    frame = _by(Frame.values, j['frame']) ?? frame;
    townSeen = j['townSeen'] as String? ?? '';
    house = _by(House.values, j['house']) ?? House.room;
    houses = {House.room, for (final n in j['houses'] as List? ?? const []) House.values.byName(n as String)};
    set = _ints(j['set'] ?? set);
    owned = {for (final n in j['owned'] as List? ?? const []) n as String};
    lifeSeen = {for (final n in j['lifeSeen'] as List? ?? const []) n as String};
    lifeId = j['lifeId'] as String?;
    lifeAt = j['lifeAt'] as int?;
    car = _by(Car.values, j['car']);
    cars = {for (final n in j['cars'] as List? ?? const []) Car.values.byName(n as String)};
    keeps = {for (final n in j['keeps'] as List? ?? const []) Keep.values.byName(n as String)};
    hobbyDays = _ints(j['hobbyDays'] ?? hobbyDays);
    library = {for (final n in j['library'] as List? ?? const []) Skill.values.byName(n as String)};
    reading = {for (final n in j['reading'] as List? ?? const []) Skill.values.byName(n as String)};
    // 前の版の、特訓の旅
    if (_by(Ability.values, j['quest']) case final a?) taught.add(Shot.learnedBy(a));
    questYear = j['questYear'] as int?;
    museum = _by(Museum.values, j['museum']);
    // 前の版では、トレーナーは初めからいた
    trainer = _by(Trainer.values, j['trainer']) ?? (j['newTrainer'] == true ? Trainer.halvard : Trainer.otto);
    nextTrainer = _by(Trainer.values, j['nextTrainer']);
    coachYears = j['coachYears'] as int? ?? 0;
    marks = {
      for (final e in (j['marks'] as Map? ?? const {}).entries)
        e.key as String: Mark(Memory.values.byName((e.value as List)[0] as String), e.value[1] as int, _say(e.value[2])),
    };
    bought = {for (final n in j['bought'] as List? ?? const []) Story.values.byName(n as String)};
    offered = {for (final n in j['offered'] as List? ?? const []) Story.values.byName(n as String)};
    moments = [for (final p in j['moments'] as List? ?? const []) Photo.fromJson(p as List)];
    album = [for (final p in j['album'] as List? ?? const []) Photo.fromJson(p as List)];
    toShow = j['toShow'] as int? ?? 0;
    offs = [for (final o in j['offs'] as List? ?? const []) (_ints(o)[0], _ints(o)[1])];
    offShown = _ints(j['offShown'] ?? offShown);
    offLeft = j['offLeft'] as int? ?? 0;
    tv = j['tv'] as int?;
    aim = _by(Aim.values, j['aim']);
    mission = _by(Aim.values, j['mission']);
    wear = (j['wear'] as num? ?? 0).toDouble();
    farewell = j['farewell'] as bool? ?? false;
    decided = j['decided'] as bool? ?? false;
    ending = _by(End.values, j['ending']);
    hurt = j['hurt'] as bool? ?? false;
    since = j['since'] == null ? since : _ints(j['since']);
    history = [for (final y in j['history'] as List? ?? const []) _ints(y)];
    nextCoach = _by(Coach.values, j['nextCoach']);
    missed = _ints(j['missed'] ?? missed);
    laid = {for (final e in (j['laid'] as Map? ?? const {}).entries) int.parse(e.key as String): [for (final w in _ints(e.value)) Week.values[w]]};
    log = [for (final l in j['log'] as List? ?? const []) Stamp.fromJson(l as List)];
    extra = j['extra'] == null ? null : (_ints(j['extra'])[0], _ints(j['extra'])[1]);
    learned = {for (final n in j['learned'] as List? ?? const []) Rule.values.byName(n as String)};
    rules = [for (final n in j['rules'] as List? ?? const []) Rule.values.byName(n as String)];
    grade = (j['grade'] as num? ?? grade).toDouble();
    allowed = j['allowed'] as bool? ?? false;
    pledged = j['pledged'] as bool? ?? false;
    warned = j['warned'] as bool? ?? false;
    grounded = j['grounded'] as int? ?? 0;
    way = _by(Way.values, j['way']);
    scholar = j['scholar'] as bool? ?? false;
    teamIn = j['teamIn'] as bool? ?? false;
    court = j['court'] as int? ?? court;
    invited = j['invited'] as int? ?? -1;
    slamWon = j['slamWon'] as int? ?? -1;
    if (j['deal'] case final List<dynamic> d) deal = Deal(d[0] as int, d[1] as int);
    if (j['run'] case final Map<String, dynamic> r) {
      run = Run((junior ? months[slot].$2 : [for (final f in fairs(slot)) f.event])[r['event'] as int], r['seed'] as int,
          qualifying: r['qualifying'] as bool,
          rivalRound: r['rivalRound'] as int?,
          coach: r['coach'] as bool,
          trainer: r['trainer'] as bool,
          edge: (r['edge'] as num).toDouble(),
          prep: r['prep'] == null ? null : (Scheme.values.byName(r['prep'] as String), r['prepped'] as int),
          focus: _by(Ability.values, r['focus']),
          guard: _by(Body.values, r['guard']),
          mine: r['mine'] as bool? ?? false,
          seeded: r['seeded'] as bool? ?? false,
          lucky: r['lucky'] as bool? ?? false,
          round: r['round'] as int,
          played: [for (final p in r['played'] as List) Played.fromJson(p as Map<String, dynamic>)]);
    }
    // 学生編は無くした（0.52.0）。途中だった記録は、プロになる所へ進める
    if (junior && !leavingHome) _ready();
  }

  static List<int> _ints(dynamic v) => (v as List).cast<int>().toList();
  static T? _by<T extends Enum>(List<T> values, dynamic name) => name == null ? null : values.byName(name as String);

  Map<String, dynamic> toJson() => {
        'style': style.name,
        'born': born.name,
        'coach': coach.name,
        'goal': goal.name,
        'me': me.toJson(),
        'grade': grade,
        'allowed': allowed,
        'pledged': pledged,
        'warned': warned,
        'grounded': grounded,
        'way': way?.name,
        'scholar': scholar,
        'teamIn': teamIn,
        'court': court,
        'abilities': abilities,
        'tilt': tilt,
        'stock': stock,
        'yearFrom': yearFrom,
        'flow': flow,
        'courts': courts,
        'yearTally': yearTally.json,
        'yearHands': yearHands,
        'worked': worked?.name,
        'feat': feat?.name,
        'featDone': featDone,
        'taught': [for (final s in taught) s.name],
        'primed': [for (final s in primed) s.name],
        'honed': {for (final e in honed.entries) e.key.name: e.value},
        'tended': tended,
        'worn': worn,
        'pupil': [pupil, pupilAt],
        'stages': {for (final e in stages.entries) e.key.name: e.value},
        'benched': [for (final s in benched) s.name],
        'strained': strained,
        'knacks': [for (final k in knacks) k.name],
        'streak': streak,
        'runPoints': runPoints,
        'mastery': {for (final e in mastery.entries) e.key.name: e.value},
        'seenArts': [...seenArts],
        'world': roster.seed,
        'talents': [for (final t in talents) t.index],
        'signatures': [for (final s in signatures) s.name],
        'numbers': {
          'slot': slot,
          'year': year,
          'byHand': byHand,
          'yearBest': yearBest,
          'aimRank': aimRank,
          'money': money,
          'wins': wins,
          'losses': losses,
          'titles': titles,
          'minorTitles': minorTitles,
          'earned': earned,
          'spent': spent,
          'events': events,
          'rankBefore': rankBefore,
          'bestRank': bestRank,
          'out': out,
          'painCount': painCount,
          'protectedLeft': protectedLeft,
          'protectedRank': protectedRank,
          'rivalPoints': rivalPoints,
          'rivalWins': rivalWins,
          'rivalLosses': rivalLosses,
          'noaFire': noaFire,
          'hunted': hunted,
          'noaUp': noaUp,
          'exposure': exposure,
          'calm': calm,
          'flawLeft': flawLeft,
          'firstLosses': firstLosses,
          'noOffer': noOffer,
          'offeredAt': offeredAt,
        },
        'comingBack': comingBack,
        'champion': champion,
        'skills': [for (final k in skills) k.name],
        'reach': reach,
        'craft': [for (final s in Scheme.values) craft[s]],
        'stuck': stuck?.name,
        'wall': hitWall,
        'fatigue': fatigue,
        'form': form,
        'goalMet': goalMet,
        'flaw': flaw?.name,
        'lastFlaw': lastFlaw?.name,
        'pain': pain?.name,
        'care': care?.name,
        'story': story?.name,
        'insight': insight,
        'lean': [for (final s in Style.values) lean[s]],
        'results': [for (final (s, p) in results) [s, p]],
        'known': {for (final e in known.entries) '${e.key}': [for (final h in e.value) h.index]},
        'notes': {for (final e in notes.entries) '${e.key}': [e.value.$1.index, e.value.$2, e.value.$3]},
        'noaSaw': noaSaw?.index,
        'noaRead': noaRead?.name,
        if (wanted case (final foe, final mine)) 'wanted': [foe.index, mine.index],
        if (live case (final seed, final moves) when moves.isNotEmpty) 'live': [seed, moves],
        'met': {for (final e in met.entries) '${e.key}': [e.value.$1, e.value.$2]},
        'firsts': [for (final f in firsts) f.name],
        'cards': [for (final c in cards) [_pair(c.title), _pair(c.text), _pair(c.headline)]],
        'timeline': [for (final (s, t) in timeline) [s, _pair(t)]],
        'trophies': [for (final t in trophies) _pair(t)],
        'news': [for (final t in news) _pair(t)],
        'deal': deal == null ? null : [deal!.target, deal!.until],
        'told': [...told],
        'talk': talk?.id,
        'marks': {for (final e in marks.entries) e.key: [e.value.kind.name, e.value.slot, _pair(e.value.foe)]},
        'love': love?.name,
        'chosen': chosen,
        'kid': kid?.toJson(),
        'ritual': ritual?.name,
        'shirt': shirt.name,
        'frame': frame.name,
        'townSeen': townSeen,
        'house': house.name,
        'houses': [for (final h in houses) h.name],
        'set': set,
        'owned': [...owned],
        'lifeSeen': [...lifeSeen],
        'lifeId': lifeId,
        'lifeAt': lifeAt,
        'car': car?.name,
        'cars': [for (final c in cars) c.name],
        'keeps': [for (final k in keeps) k.name],
        'hobbyDays': hobbyDays,
        'library': [for (final k in library) k.name],
        'reading': [for (final k in reading) k.name],
        'questYear': questYear,
        'museum': museum?.name,
        'trainer': trainer.name,
        'nextTrainer': nextTrainer?.name,
        'coachYears': coachYears,
        'bought': [for (final b in bought) b.name],
        'offered': [for (final b in offered) b.name],
        'moments': [for (final p in moments) p.toJson()],
        'album': [for (final p in album) p.toJson()],
        'toShow': toShow,
        'offs': [for (final (y, o) in offs) [y, o]],
        'offShown': offShown,
        'offLeft': offLeft,
        'tv': tv,
        'aim': aim?.name,
        'mission': mission?.name,
        'wear': wear,
        'farewell': farewell,
        'decided': decided,
        'ending': ending?.name,
        'elder': elder?.toJson(),
        'fame': fame.toJson(),
        'sendoff': sendoff,
        'sendoffWon': sendoffWon,
        'hurt': hurt,
        'since': since,
        'history': history,
        'nextCoach': nextCoach?.name,
        'missed': missed,
        'laid': {for (final MapEntry(:key, :value) in laid.entries) '$key': [for (final w in value) w.index]},
        'log': [for (final l in log) l.toJson()],
        'extra': extra == null ? null : [extra!.$1, extra!.$2],
        'learned': [for (final r in learned) r.name],
        'rules': [for (final r in rules) r.name],
        'invited': invited,
        'slamWon': slamWon,
        if (run case final r?)
          'run': {
            'event': junior ? months[slot].$2.indexOf(r.event) : fairs(slot).indexWhere((f) => f.event == r.event),
            'seed': r.seed,
            'qualifying': r.qualifying,
            'rivalRound': r.rivalRound,
            'coach': r.coach,
            'trainer': r.trainer,
            'edge': r.edge,
            'focus': r.focus?.name,
            if (r.prep case final p?) ...{'prep': p.$1.name, 'prepped': p.$2},
            'guard': r.guard?.name,
            'mine': r.mine,
            'seeded': r.seeded,
            'lucky': r.lucky,
            'round': r.round,
            'played': [for (final p in r.played) p.toJson()],
          },
      };

  /// プロになるときの残高。前の主人公のアカデミーから、奨学金が出る。
  int get debutMoney => elder?.after == After.academy ? 16000 : 6000;

  static const startRank = 412, living = 700, jobPay = 1600, travelWith = 1200, support = 500, dealBonus = 4000;

  final Random _rng;
  Style style;

  /// 始めに選んだ型。ライバルの型はここから決まる。
  final Style born;
  Coach coach;
  Goal goal;
  final Me me;
  final List<int> abilities;

  /// [Facet] ごとの、能力からのずれ。能力は3つの平均なので、3つの合計はいつも -1〜1。
  List<int> tilt = List.filled(24, 0);
  int facet(Facet f) => (abilities[f.of.index] + tilt[f.index]).clamp(1, 99);

  void _hone(Facet f) {
    final all = Facet.inside(f.of);
    if (tilt[f.index] > 4 || all.any((x) => x != f && tilt[x.index] < -5)) return;
    for (final x in all) {
      tilt[x.index] += x == f ? 2 : -1;
    }
  }

  late final Roster roster;
  late final List<Talent> talents;

  /// 能力ごとの、才能の見え方。[insightNeeded] で開く。
  final List<int> insight = List.filled(Ability.values.length, 0);
  static const insightNeeded = 6;

  /// 覚えた決め技。型の決め技が先頭。
  late List<Shot> signatures;

  /// 型ごとの、練習と打ち方のたまり具合。
  final Map<Style, int> lean = {for (final s in Style.values) s: 0};

  /// 何年目か（18歳が0、12歳は -6）と、その年の何回目か。
  int year = 0, slot = 0;
  int get age => 18 + year;

  /// 12〜17歳。お金は動かない。
  bool get junior => year < 0;

  /// 今年の月と大会。
  List<(int, List<Event>)> get months => monthsOf(year, home: me.nation.home, way: way);

  // 12〜14歳だけのこと。[grade] は学校の成績で、画面には出さない。
  double grade = 70;

  /// 遠い大会に行くのを、親が許した。成績を約束して許された。成績のことを言われた。
  bool allowed = false, pledged = false, warned = false;

  /// 成績が落ちて、大会に出られない残りの回数。
  int grounded = 0;

  // 15〜17歳だけのこと
  /// 15歳で選んだ道。プロになっても、思い出の月のために残す。
  Way? way;

  /// アカデミーに奨学金で入った。そうでなければ、母の貯金で通う。
  bool scholar = false;

  /// 団体戦で、今年の全国に出られる。
  bool teamIn = false;

  /// アカデミーで打つコート。第4から始まり、第1がいちばん上。
  int court = 4;

  /// 学校の成績が、大会に響くか。
  bool get schooled => junior && way != Way.academy;

  /// よく伸びる能力。プロはコーチ、15〜17歳は道で決まる。
  List<Ability> get _focus => !junior ? focusOf(coach) : way?.focus ?? const [];

  List<Ability> focusOf(Coach c) => c == Coach.elder ? {elder!.gift, Ability.mental}.toList() : c.focus;

  /// 前の主人公と、何代目の人生か。
  Legend? elder;
  int get generation => (elder?.generation ?? 0) + 1;

  /// 成し遂げたことと異名。プロになってから数える。
  Fame fame = Fame();

  /// いまの世界1位の番号。自分は入れない。
  int get topId => [...roster.prosIn(year), if (noaPlays) roster.rival(now)].reduce((a, b) => b.level > a.level ? b : a).id;

  /// 4大大会の優勝の数。
  int get slams => trophies.where((t) => slamTitles.contains(t.ja)).length;

  /// ノアが、ふだん近くにいるか。
  bool get noaAround => !junior || firsts.contains(First.meet) && way != Way.school;

  /// 本拠地のコートの種類と姿。0〜2 は [base]、4 は高校、5 はアカデミー。
  Surface get groundSurface => junior && way != Way.academy ? me.nation.home : Surface.hard;
  int get ground => !junior ? base : switch (way) { null => 0, Way.school => 4, Way.academy => 5 };

  double get exactAge => age + (junior ? slot / months.length : 0);
  double get height => me.heightAt(exactAge);
  bool get growing => junior && me.growingAt(exactAge);

  /// 18歳の1月からの通しの回。点・思い出・契約はこれで数える。
  int get now => year * calendar.length + slot;
  int get _stamp => year * calendar.length + min(slot, months.length - 1);

  double fatigue = 15;
  int money = 6000;
  Run? run;

  /// 調子。-2〜2。
  double form = 0;

  /// 直近1年の、大会ごとの（回, 点）。良かった [counted] 大会だけが順位に入る。
  List<(int, int)> results = [...rookie];
  static final rookie = [
    for (final (i, p) in const [5, 12, 6, 11, 8, 11, 11, 11, 7].indexed) ...[(i - 9, p), (i - 9, 2)],
  ];
  static const counted = 18;

  /// 最終戦の（回, 点）。数える大会に上乗せされる。
  (int, int)? extra;

  /// 出る義務のある大会を休んだ回。1年のあいだ、0点の枠として数えられる。
  List<int> missed = [];

  /// 過ぎた回（[now]）の、週ごとの過ごし方。今年のぶんだけ持つ。
  Map<int, List<Week>> laid = {};

  void _lay(List<Week> weeks, List<Drill> menu) {
    var i = 0;
    laid
      ..removeWhere((at, _) => at < year * calendar.length)
      ..[now] = [
        for (final w in weeks)
          if ((w == Week.rest || w == Week.train) && i + 1 < menu.length) menu.sublist(i, i += 2).every((d) => d.base == Practice.rest) ? Week.rest : Week.train else w,
      ];
  }

  /// [slot] の週の並び。過ぎた回は実際、これからは見込み。子どもの頃は、次の大会までずっと練習。
  List<Week> weeksAt(int slot, {Practice? practice, List<Fair>? picks, Week last = Week.work}) {
    final resting = practice == Practice.rest;
    if (laid[year * calendar.length + slot] case final w? when junior || w.length == weeksIn[slot]) return w;
    if (!junior) {
      final p = picks ?? draft(slot);
      return weeksOf(slot,
          main: p.isEmpty ? null : (p.last.at, p.last.weeks), sides: [for (final f in p.take(max(0, p.length - 1))) (f.at, f.weeks)], resting: resting || offMonth(slot), last: last);
    }
    final gap = months[slot].$1 - (slot == 0 ? 0 : months[slot - 1].$1);
    return [for (var i = (gap * 4).clamp(3, 7); i > 1; i--) resting ? Week.rest : Week.train, picks == null ? Week.event : last];
  }

  // ---- 予定 ----

  /// 終わった大会。今年と去年のぶんだけ持つ。
  List<Stamp> log = [];

  void _note(Event e, int week, int weeks, Say result, int points, bool won) {
    log
      ..removeWhere((l) => l.year < year - 1)
      ..add(Stamp(year, week, weeks, e.title, e.tier, e.surface, result, points, won: won));
  }

  /// 去年の同じ大会の結果。
  Stamp? lastTime(Event e) => log.where((l) => l.year == year - 1 && l.title.ja == e.title.ja).firstOrNull;

  List<Fair> fairs(int slot) => fairsAt(slot, me.nation.home);
  Fair fairOf(Event e) => fairs(slot).firstWhere((f) => f.event == e);

  /// いまの順位で出る段の大会か。上へ行けば、下の段には出ない。
  bool fits(Event e) => switch (e.tier) { Tier.futures => rank > 100, Tier.challenger => rank > 50, _ => true };

  /// 合間に出られるか。予選から出る大会は、その回の最後の1つにしか選べない。
  // 合間のチャレンジャーは段の低いものなので、本戦に入れる順位が少し緩い
  bool sideOpen(Event e) => fits(e) && e.tier != Tier.finals && rank <= (e.tier == Tier.challenger ? 450 : e.tier.mainRank);

  /// コーチがすすめる、いちばん大事な大会。
  Event? advised(int slot) {
    if (offMonth(slot) && !(slot == this.slot && finalEight)) return stopsAt(slot).where(inMain).lastOrNull;
    final open = stopsAt(slot).where((e) => canEnter(e) && (slot != this.slot || canPay(e)));
    return open.where(inMain).lastOrNull ?? open.firstOrNull;
  }

  /// コーチの予定の案。最後の1つが、自分で戦う大会。
  /// [count] は合間の大会の数。
  List<Fair> draft(int slot, {Event? main, Effort effort = Effort.normal, int? count}) {
    final e = main ?? advised(slot);
    if (e == null) return [];
    final goal = fairs(slot).firstWhere((f) => f.event == e), picks = <Fair>[];
    if (offMonth(slot) && main == null) return [goal];
    final fit = [for (final f in fairs(slot)) if (f.end <= goal.at && sideOpen(f.event)) f]
      // 得意なコートを先に
      ..sort((a, b) => 10 * (style.on(b.event.surface) - style.on(a.event.surface)) + b.at - a.at);
    final low = rank > 450 ? Tier.futures : Tier.challenger, n = count ?? sidesAt(slot, effort);
    final wish = rank > 100 ? List.filled(n, low) : [...e.tier == Tier.finals ? [Tier.t1000] : sideTrips[slot], Tier.t250].take(n);
    for (final t in wish) {
      for (final tier in {t, Tier.t250, Tier.t500, Tier.challenger, Tier.futures}) {
        final f = fit.where((f) => f.event.tier == tier && !picks.any(f.clashes)).firstOrNull;
        if (f == null) continue;
        picks.add(f);
        break;
      }
    }
    return [...picks..sort((a, b) => a.at - b.at), goal];
  }

  /// コーチが [f] をすすめるわけ。[goal] は、その回に自分で戦う大会。
  Say adviceFor(Fair f, Fair goal) {
    final e = f.event, suits = style.on(e.surface) > 0, same = goal.event.surface == e.surface;
    if (f == goal) {
      if (e.tier.grand) return const Say('1年でいちばん大きな舞台。ここに合わせよう', 'The biggest stage of the year. Build up to it');
      if (suits) return const Say('得意なコートだ。勝ちに行こう', 'This surface suits you. Go and win it');
      if (mustPlay(e)) return const Say('強い人が、みんな集まる。逃げずに行こう', 'All the best will be there. Face them');
      if (!inMain(e)) return const Say('予選からでも、挑む値打ちがある', 'Worth a shot, even through qualifying');
      return const Say('今の順位で、点をいちばん伸ばせる', 'Your best chance to gain points right now');
    }
    if (same && goal.event.tier.grand) return const Say('大舞台と同じコート。足を慣らしておこう', 'Same surface as the big one. Find your feet');
    if (suits) return const Say('得意なコートで、点を積める', 'Collect points on a surface that suits you');
    if (same) return const Say('次の大会と同じコート。足を慣らせる', 'Same surface as your next event');
    if (!e.far) return const Say('近い町だから、体に響かない', 'Close to home, easy on the body');
    return const Say('試合の勘を、切らさないために', 'Keeps your match sharpness');
  }

  /// [f] を予定に入れる。重なる大会は外れ、予選から出る大会なら、そのあとの大会も外れる。
  List<Fair> pick(List<Fair> picks, Fair f) => [
        for (final p in picks)
          if (!p.clashes(f) && (p.at < f.at ? sideOpen(p.event) : sideOpen(f.event))) p,
        f,
      ]..sort((a, b) => a.at - b.at);

  /// この過ごし方で大会まで進んだときの、体のおよその重さ。
  Load loadAfter(List<Drill> menu, int sides) => Load.of((fatigue + tireOf(menu) + (junior ? 0 : sides * sideTiring(effortOf(slot, sides))))
      .clamp(0, 100)
      .toDouble());

  /// 合間の大会1つぶんの疲れ。詰めこむほど、1つずつが重くなる。
  static double sideTiring(Effort e) => e == Effort.light ? 9 : 4;

  /// もう説明した決まりと、これから見せる説明。
  Set<Rule> learned = {};
  List<Rule> rules = [];

  /// 主催者の推薦で出た、最後の年。4大大会で優勝した、最後の年。
  int invited = -1, slamWon = -1;

  /// [events] は出た大会の数（小さな大会を含む）。
  int wins = 0, losses = 0, titles = 0, minorTitles = 0, earned = 0, spent = 0, events = 0;

  /// 直前の予定を決めたときの順位と、今年いちばん良かった順位。
  int rankBefore = startRank, bestRank = startRank, yearBest = startRank;

  /// 年の始めの数。[勝ち, 負け, 優勝, 大会, 稼ぎ, 使い, 順位]。引くと今年のぶんになる。
  List<int> since = [0, 0, 0, 0, 0, 0, startRank];
  /// 人に見せる優勝の数。勝敗と同じで、合間の大会も入れる（[titles] は自分で戦う大会だけ）。
  int get allTitles => titles + minorTitles;
  int get yearTitles => log.where((l) => l.year == year && l.won).length;
  List<int> get _sums => [wins, losses, titles, events, earned, spent, rank];

  /// 終わった年ごとの [年齢, 順位, 勝ち, 負け, 優勝, 稼ぎ]。
  List<List<int>> history = [];

  /// 今年、自分で戦った試合の数。
  int byHand = 0;

  // 体のへたりと、引き際
  /// 無理と大けがのつけ。大きいほど早く衰える。画面には出さない。
  double wear = 0;

  /// 今年、休む回があった。
  bool hurt = false;

  /// 今年を最後にすると発表した。
  bool farewell = false;

  /// 今年の年末に、続けるかをもう決めた。
  bool decided = false;
  End? ending;

  /// 発表して終えた人だけの、引退試合。0 なし、1 これから、2 終わった。
  int sendoff = 0;
  bool sendoffWon = false;

  /// 体がもつ最後の年齢。大事にした人だけ40歳まで。
  int get bodyLimit => (40 - wear * .8).round().clamp(33, 40);
  static const decideFrom = 30;
  bool get mustDecide => finished && ending == null && !decided && age >= decideFrom;
  bool get canGoOn => age + 1 < bodyLimit;
  bool get canLast => age < bodyLimit;

  /// 30代は回を絞る。この回は選ばず、結果だけになる。
  /// 最後の1年だけは、最後の大会も自分で選ぶ。
  bool offMonth(int slot) => age >= 30 && (slot == 1 || slot == 5 || slot == 8 && !farewell || age >= 34 && slot == 2);

  bool get noaPlays => age <= Roster.rivalLast;

  // 相手とライバル
  Map<int, Set<Habit>> known = {};

  /// 自分で戦った相手の記録。次に当たったとき、試合の前に読める。
  Map<int, Note> notes = {};

  /// 前の対戦でノアに覚えられた組み立て。1つの手に頼ると、次はそれに備えてくる。
  Scheme? noaSaw;

  /// 前の負けから、次に覚えたい手（苦しめられた手, 覚えたい手）。覚えると消える。
  (Scheme, Scheme)? wanted;

  void _write(TennisMatch m) {
    if (m.missing case final w?) wanted = w;
    if (m.lesson case final n?) notes[m.opponent.id] = n;
    if (m.opponent.id == Roster.rivalId) noaSaw = m.main;
  }

  /// 相手ごとの（勝ち, 負け）。
  Map<int, (int, int)> met = {};
  int rivalPoints = 97, rivalWins = 0, rivalLosses = 0;

  /// ノアの意地。続けて負けるほど、あなたとの試合でだけ強くなる。勝つと、半分ほど静まる。
  int noaFire = 0;
  static const fireMost = 6, firePower = 1.5;

  /// 子どもの頃からの、ノアとの通算。[rivalWins] はプロになってからのもの。
  (int, int) get lifeRival => met[Roster.rivalId] ?? (rivalWins, rivalLosses);

  // 課題
  Ability? flaw, lastFlaw;
  int flawLeft = 0, exposure = 0;

  /// 課題を越えると、この回までは次の課題が付かない。無いと練習の8割が課題になり、選ぶ意味が無くなる。
  int calm = -999;

  // けが
  Body? pain;
  Care? care;

  /// 休む残りの回数と、違和感をおして出た回数。
  int out = 0, painCount = 0;

  /// 大けがのあと、まだ大会に戻っていない。
  bool comingBack = false;

  /// 直前の大会で優勝した。本拠地での顔に使う。
  bool champion = false;

  /// 長い離脱のあと、元の順位で出られる残りの大会。
  int protectedLeft = 0, protectedRank = 9999;

  // 目標と人
  bool goalMet = false;
  Story? story;
  Deal? deal;

  /// 次に契約の話が来てよい回と、前に話が来たときの順位。
  int noOffer = 0, offeredAt = startRank;

  // 人との関係
  /// もう出た場面と、いま話す場面。
  Set<String> told = {};
  Talk? talk;

  /// 大切な人。25歳の冬に自分で選び（[chosen]）、そのあと別れることはない。
  Who? love;
  bool chosen = false;

  /// 迎えた子。[kidAge] は、まだいなければ -1。
  Child? kid;
  int get kidAge => kid == null ? -1 : year - kid!.since;

  /// サーブ前のしぐさと、着ている服・ラケット。
  Ritual? ritual;
  Shirt shirt = Shirt.white;
  Frame frame = Frame.red;
  Map<String, Object> get kit => junior ? kitOf(Shirt.white, Frame.red) : kitOf(shirt, frame);

  /// プロになってから、[on] のコートで優勝したことがあるか。
  bool wonOn(Surface on) {
    final won = {for (final t in trophies) t.ja};
    return monthsOf(0, home: me.nation.home).any((m) => m.$2.any((e) => e.surface == on && won.contains(e.title.ja)));
  }

  /// 町を、最後に見たときの姿。
  String townSeen = '';

  bool get choosing => finished && year == 7 && !chosen && ending == null;

  /// 会いに行く。誰にも会わないなら null。
  void choose(Who? w) {
    if (!choosing || w != null && !heartFolk.contains(w)) throw StateError('選べない');
    chosen = true;
    if (w == null) return;
    talk = visits[w]!.talk;
    offs.add((year, -1));
  }

  /// 大切な人が、客席にいるか。大きな大会と、地元の大会。
  bool get loveHere => love != null && run != null && (run!.event.tier.index >= Tier.t1000.index || run!.event.trait == Trait.home);

  /// 雇っているトレーナーと、いまのコーチと続いた年。
  Trainer trainer = Trainer.none;
  int coachYears = 0;

  /// 直前の大会でのライバルとの結果。1 は勝ち、-1 は負け。保存しない。
  int rivalJust = 0;

  /// 1回戦負けが続いている数。
  int firstLosses = 0;

  /// 町ごとの思い出。一生残る。
  Map<String, Mark> marks = {};

  // お金の使い道。[offered] は、今年もう話が来たもの
  Set<Story> bought = {}, offered = {};

  /// 本拠地。0 古い町のコート、1 クラブ、2 自分のコート。
  int get base => bought.contains(Story.own) ? 2 : bought.contains(Story.club) ? 1 : 0;

  /// 今年の出来事と、一生たまる写真。[toShow] は、まだ見ていない今年の写真の数。
  List<Photo> moments = [], album = [];
  int toShow = 0;

  // オフの過ごし方
  /// 過ごした（年, [Off] の番号）。会いに行った冬は -1。
  List<(int, int)> offs = [];

  /// 過ごし方ごとに、最後に札に出た年。
  List<int> offShown = List.filled(Off.values.length, -9);

  /// 今年の効き目が、まだ残っているか。1回で終わるものだけに使う。
  int offLeft = 0;

  /// 去年の冬の過ごし方。
  Off? get off => switch (offs.lastOrNull) { (final y, final o) when y == year - 1 && o >= 0 => Off.values[o], _ => null };

  /// 今年のオフを、まだ決めていない。
  bool get resting => finished && !junior && ending == null && !choosing && !mustDecide && aim == null && offs.lastOrNull?.$1 != year;

  /// 「テニスの町」は、土と芝が1年おき。
  Surface get offSurface => (roster.seed + (finished ? year : year - 1)).isEven ? Surface.clay : Surface.grass;

  YearShape get yearShape => hurt
      ? YearShape.hurt
      : titles > since[2]
          ? YearShape.title
          : losses - since[1] > wins - since[0]
              ? YearShape.hard
              : YearShape.plain;

  /// 今年の3つ。去年選んだものは外し、しばらく出ていないものと、今年に似合うものを先に出す。
  List<Off> get offers {
    final rng = Random(roster.seed + year * 97), last = offs.where((o) => o.$2 >= 0).lastOrNull?.$2;
    final score = {for (final o in Off.values) o: min(5, year - offShown[o.index]) + (yearShape.suits.contains(o) ? 1.5 : 0) + rng.nextDouble() * 3};
    final all = [for (final o in Off.values) if (o.index != last) o]..sort((a, b) => score[b]!.compareTo(score[a]!));
    final top = all.take(3).toList();
    if (!top.any((o) => o.gentle)) top[2] = all.firstWhere((o) => o.gentle);
    return top..sort((a, b) => a.index - b.index);
  }

  /// 地元の大会に手が届かない（小さすぎるか、まだ大きすぎる）順位。
  bool get _noHome => rank > Tier.t250.mainRank && rank <= Tier.t250.qualifyingRank;

  /// 来年の始まり方。
  Say offNote(Off o) => switch (o) {
        Off.rest => const Say('体が軽いまま、1月を迎える', 'Start January with fresh legs'),
        Off.trip => const Say('気持ちが晴れて、最初の大会を好調で迎える', 'Go into your first event in high spirits'),
        Off.back => _noHome
            ? const Say('最初の大会に、町の人が応援に来る', 'Your town comes to cheer at your first event')
            : const Say('地元の大会で、名前を呼ぶ人が増える', 'More voices call your name at home events'),
        Off.town => offSurface == Surface.clay
            ? const Say('最初の土の大会で、足がもう慣れている', 'Your feet are ready for the first clay event')
            : const Say('最初の芝の大会で、足がもう慣れている', 'Your feet are ready for the first grass event'),
        Off.camp => const Say('春まで、練習の「つかむ日」が来やすい。体は少し重い', 'Practice clicks more often until spring, but you start a little heavy'),
        Off.hobby => const Say('負けたあと、一度だけ気持ちを早く切り替えられる', 'Once next year, you shake off a loss right away'),
      };

  /// オフを過ごす。
  void spend(Off o) {
    final all = offers;
    if (!resting || !all.contains(o)) throw StateError('選べない');
    for (final s in all) {
      offShown[s.index] = year;
    }
    offs.add((year, o.index));
    album.add(Photo(Snap.off, age, months.length - 1, null, switch (o) {
      Off.rest => const Say('年の終わり。実家で、よく眠った。母のごはんを、3杯食べた。', 'The end of the year. You slept and slept at your mother\'s house, and had three helpings of her cooking.'),
      Off.trip => const Say('南の海。何もしない日が、ちゃんとあった。', 'The southern sea. A day with nothing in it at all.'),
      Off.back => const Say('冬の、町のコート。暗くなるまで、球を出した。', 'Winter at the town court. You fed balls until dark.'),
      Off.town => offSurface == Surface.clay ? const Say('赤い土の町。靴下まで、赤くなった。', 'The clay town. Even your socks turned red.') : const Say('芝の町。朝の匂いを、まだ覚えている。', 'The grass town. You still remember the smell of its mornings.'),
      Off.camp => const Say('冬の道。日がのぼるまで、走った。', 'The winter road. You ran until sunrise.'),
      Off.hobby => const Say('球のことを、忘れていた1週間。', 'A week when you forgot about tennis.'),
    }, who: o == Off.town ? '${o.name}_${offSurface.name}' : o == Off.rest ? '${o.name}:mother' : o.name, base: o == Off.back && bought.contains(Story.kids) ? 3 : o == Off.back ? 0 : ground));
  }

  /// 去年の冬が、この大会で力になるか。
  bool offHelps(Event e) => switch (off) { Off.town => offLeft > 0 && e.surface == offSurface, Off.back => e.trait == Trait.home || offLeft > 0, _ => false };

  /// これから家のテレビで見る、4大大会の回。
  int? tv;

  /// 今年の目標（2年目から。1年目は [goal]）と、目指す順位。
  Aim? mission;
  int aimRank = 0;
  Say get goalLabel => switch (mission) {
        null => goal.label,
        Aim.wall => wallLabel(aimRank),
        final m => m.label,
      };
  static Say wallLabel(int rank) => rank == 1 ? const Say('世界1位になる', 'Become world No. 1') : Say('世界$rank位に入る', 'Break into the top $rank');

  /// いまの順位から、次に越える順位。
  int get nextWall => Wall.next(rank)?.rank ?? switch (rank) { > 50 => 50, > 20 => 20, > 10 => 10, > 5 => 5, _ => 1 };

  // 年末に決めた、来年のこと
  Aim? aim;
  Coach? nextCoach;
  Trainer? nextTrainer;

  // 節目
  Set<First> firsts = {};

  /// まだ見せていない「初めて」。
  List<Chapter> cards = [];
  List<(int, Say)> timeline = [];
  List<Say> trophies = [];

  /// 前の回のあとに起きたこと。次の予定を決めるまで出す。
  List<Say> news = [];

  /// できるようになった打ち方と、能力ごとの、次へのたまり具合。
  Set<Skill> skills = {};
  List<double> reach = List.filled(Ability.values.length, 0);
  static const _needs = [6, 13];

  /// 噛み合わなかった練習。続けて取り組むと越えられる。[hitWall] は、その場面をまだ見せていない。
  Practice? stuck;
  bool hitWall = false;

  // 直前の予定の結果。保存しない
  Lesson? lesson;
  List<Gain> gains = [];

  Gap? gap;

  /// 型が変わった直後だけ入る。
  Style? changedTo;

  bool get finished => slot >= months.length;
  int get month => months[min(slot, months.length - 1)].$1;

  /// 空と木の色が変わる回。
  bool get newPhase => slot == 0 || Phase.of(month) != Phase.of(months[slot - 1].$1);

  /// 選べる大会は3つ。順位が上がると、上の段に入れ替わる。最後はいつも、その月の一番大きな大会。
  List<Event> get stops => stopsAt(slot);
  List<Event> stopsAt(int slot) {
    final all = months[slot].$2;
    // 町と、手の届く段と、その1つ上
    if (year >= 0) return _proStops(all, slot);
    if (way != null) return all;
    return rank > Tier.district.mainRank ? all.sublist(0, 3) : all.sublist(1);
  }

  List<Event> _proStops(List<Event> all, int slot) {
    return [
      for (final i in entryRank > Tier.t250.qualifyingRank
          ? [0, 1, slamAt(slot) ? 2 : 3]
          : entryRank > 100
              ? const [1, 3, 2]
              : slot == this.slot && finalEight
                  ? const [4, 2, 5]
                  : const [3, 4, 2])
        all[i],
    ];
  }

  static int _best(Iterable<int> all, int count) => ([...all]..sort((a, b) => b - a)).take(max(0, count)).fold(0, (a, b) => a + b);
  int get points => _best([for (final (_, p) in results) p], counted - missed.length) + (extra?.$2 ?? 0);

  /// この回が終わると消える、去年の点。
  int get defending => results.where((r) => r.$1 == now - calendar.length).fold(extra?.$1 == now - calendar.length ? extra!.$2 : 0, (a, r) => a + r.$2);

  /// 11月に、今年の点で上位8人に入っている。4大大会の優勝者は、20位まで。
  bool get finalEight =>
      !junior &&
      slot == calendar.length - 1 &&
      (rankOf(_best([for (final (at, p) in results) if (at >= year * calendar.length) p], counted) * 11 ~/ 10) <= Tier.finals.mainRank ||
          slamWon == year && rank <= 20);

  /// 名前を覚えてくれた町の大会は、順位が少し足りなくても本戦に招いてくれる。1年に1度。
  bool wildFor(Event e) =>
      invited != year && e.tier.big && !e.tier.grand && !_direct(e) && entryRank <= e.tier.qualifyingRank * 3 ~/ 2 && (marks[e.town]?.loved ?? false);

  /// 休むと0点が数えられる大会か。4大大会と1000は、本戦に入れる順位なら出る義務がある。
  // shortcut: 上位30人の「500に年4大会」の義務は入れていない。500を選ぶ理由が足りないと分かったら足す
  bool mustPlay(Event e) => (e.tier == Tier.slam || e.tier == Tier.t1000) && rank <= e.tier.mainRank;
  int get rank => !junior ? rankOf(points) : way == Way.academy ? worldRankOf(points) : juniorRankOf(points);
  int get rivalRank => junior ? (way == Way.academy ? const [38, 9, 1][year + 3] : const [5, 3, 1, 1, 1, 1][year + 6]) : rankOf(rivalPoints);

  /// 次の順位の壁と、そこまでの点。
  ({Say label, int gap})? get wall {
    if (!junior) return switch (Wall.next(rank)) { null => null, final w => (label: w.label, gap: w.gap(points)) };
    final academy = way == Way.academy;
    for (final (at, label) in academy ? worldWalls : juniorWalls.where((w) => way == null || w.$1 < 200)) {
      if (rank <= at) continue;
      var need = 0;
      while ((academy ? worldRankOf : juniorRankOf)(points + need) > at) {
        need++;
      }
      return (label: label, gap: need);
    }
    return null;
  }
  Player get hero => Player(me.family, style, abilities, tilt: tilt);

  /// 大会に出るときの順位。長く休んだあとは、前の順位でも出られる。
  int get entryRank => protectedLeft > 0 ? min(rank, protectedRank) : rank;
  bool canEnter(Event e) => junior ? grounded == 0 && ranksFor(e) && (!e.far || allowed || way != null) && (e.tier != Tier.teamNation || teamIn) : e.tier == Tier.finals ? finalEight : entryRank <= e.tier.qualifyingRank || wildFor(e);
  bool _direct(Event e) => e.tier == Tier.finals ? finalEight : entryRank <= e.tier.mainRank;

  /// ジュニアの順位が、その大会に足りているか。
  bool ranksFor(Event e) => rank <= e.tier.mainRank;

  /// 順位は足りているのに、親の許しがまだ無い。

  /// 4大大会のある月か。そこに出られるか。
  bool get eve => !junior && slamAt(slot);
  bool get inSlam => canEnter(peakOf(slot));
  bool inMain(Event e) => _direct(e) || wildFor(e);

  /// 連れて行けるのは、稼げるようになってから。
  bool coachCan(Event e) => coach != Coach.alone && rank <= 260 && (e.tier.big || rank <= 100);
  bool trainerCan(Event e) => trainer != Trainer.none && rank <= 150 && (e.tier.big || rank <= 100);
  int costOf(Event e, {bool coach = false, bool trainer = false}) => (e.far ? (e.cost * me.nation.trip).round() : e.cost) + (coach ? travelWith : 0) + (trainer ? travelWith : 0);
  bool canPay(Event e, {bool coach = false, bool trainer = false}) => junior || money >= costOf(e, coach: coach, trainer: trainer);

  Load get load => Load.of(fatigue);

  /// 疲れていると身につかない。
  bool get tooTired => fatigue >= 60;

  /// 子どもの体は、伸びているときと重いときに追い込んでも、身につかない。
  bool get tooYoung => junior && (growing || load.index >= Load.heavy.index);
  int _bonus(Effort e) => e == Effort.hard && tooYoung ? -4 : e.gain;

  bool talentKnown(Ability a) => insight[a.index] >= insightNeeded;

  /// 才能ごとの、伸びの天井。
  /// 画面に出す上限。経験で才能の天井を越えた分は、いまの値まで。
  int limitOf(Ability a) => max(capOf(a), abilities[a.index]);
  int capOf(Ability a) => switch (talents[a.index]) { Talent.gift => 94, Talent.quick => 88, Talent.normal => 82, Talent.slow => 76 };

  /// 次にできるようになること。もう無ければ null。
  Say? targetOf(Ability a) {
    final step = _stepOf(a);
    return step < 2 ? _nextSkill(a, step).label : null;
  }

  int _stepOf(Ability a) => skills.where((k) => k.ability == a).length;

  /// コーチの教え方で枝分かれする。ユナは、才能のある所だけ力で押させる。
  Skill _nextSkill(Ability a, int step) => reading.where((k) => k.ability == a && k.step == step + 1).firstOrNull ?? _taught(a, step);

  Skill _taught(Ability a, int step) => Skill.of(a, step + 1,
      bold: switch (coach) {
        Coach.mira => false,
        Coach.dante => true,
        Coach.yuna => talents[a.index].bonus > 0,
        Coach.elder => elder!.style == Style.power || elder!.style == Style.net,
        Coach.alone => born == Style.power || born == Style.net,
      });

  /// 近さ。0〜1。
  double nearOf(Ability a) => min(1, reach[a.index] / _needOf(a));
  int _needOf(Ability a) => _needs[min(_stepOf(a), 1)];

  void _reach(Ability a, double by, Lesson l) {
    final target = targetOf(a);
    if (target == null) return;
    // 子どもの体では、まだ形にならないことが多い
    reach[a.index] += junior ? by / 2 : by;
    final step = _stepOf(a);
    if (reach[a.index] < _needOf(a)) return;
    reach[a.index] = 0;
    skills.add(_nextSkill(a, step));
    l.learned.add(target);
    timeline.add((_stamp, Say('「${target.ja}」ができるようになった', 'Learned: ${target.en}')));
  }

  /// 練習の出来の割合（つかむ, 噛み合わない）。調子と疲れで変わる。
  (double, double) chancesOf(Practice p) => p == Practice.rest || p == Practice.prepare
      ? (0, 0)
      : (
          .12 + (form >= .8 || off == Off.camp && slot < 3 ? .12 : 0) + (p.abilities.any(_focus.contains) ? .08 : 0),
          .1 + (fatigue >= freshLine ? .15 : 0) + (form <= -.8 ? .12 : 0),
        );

  Day _dayOf(Practice p) {
    if (p == Practice.rest || p == Practice.prepare) return Day.plain;
    if (stuck == p) {
      stuck = null;
      hitWall = false;
      return Day.through;
    }
    stuck = null;
    final (grasp, off) = chancesOf(p);
    final dice = _rng.nextDouble();
    if (dice < grasp) return Day.grasp;
    if (dice >= grasp + off) return Day.plain;
    stuck = p;
    hitWall = true;
    return Day.off;
  }

  List<Talent> _bornWith(Style s) {
    final likely = switch (s) {
      Style.power => const [Ability.serve, Ability.forehand],
      Style.grinder => const [Ability.footwork, Ability.stamina],
      Style.net => const [Ability.net, Ability.serve],
      Style.allRound => const [Ability.backhand, Ability.mental],
    };
    final hat = [...Ability.values, for (var i = 0; i < 3; i++) ...likely]..shuffle(_rng);
    final gifts = hat.toSet().take(2).toSet();
    return [
      for (final a in Ability.values)
        gifts.contains(a) ? Talent.gift : const [Talent.slow, Talent.normal, Talent.normal, Talent.quick][_rng.nextInt(4)],
    ];
  }

  /// 出来事への答え。
  void answer(bool yes) {
    final s = story;
    if (s == null) throw StateError('出来事がない');
    story = null;
    switch ((s, yes)) {
      case (Story.wall, true):
        break;
      case (Story.wall, false):
        stuck = null;
        _feel(.5);
      case (Story.sponsor, true):
        deal = Deal((rank * .85).round(), now + 4);
        news.add(Say('用具メーカーと契約した。', 'You signed with the racket maker.'));
      case (Story.sponsor, false):
        noOffer = now + 3;
      case (Story.familyMoney, true):
        _earn(familyHelp);
      case (Story.familyLosing, true):
        _tire(-20);
        form = max(form, 0);
      case (Story.school, _):
        grounded = 1;
        grade = yes ? 68 : 52;
        warned = false;
        if (pledged) allowed = pledged = false;
        if (!yes) _grow(Ability.mental, 2);
      case (Story.gift || Story.club || Story.kids || Story.own, _):
        if (yes) _buy(s);
      case (_, false):
        _grow(Ability.mental, 2);
    }
  }

  void _buy(Story s) {
    _pay(s.cost);
    bought.add(s);
    final (snap, done, text) = switch (s) {
      Story.gift => (Snap.gift, const Say('母に、新しいテレビを贈った', 'Bought Mom a new TV'),
          const Say('新しいテレビの前で、母はずっと笑っていた。', 'Mom couldn\'t stop smiling in front of the new TV.')),
      Story.club => (Snap.club, const Say('練習場所を、クラブに移した', 'Moved to a proper club'),
          const Say('新しい練習場所。まっすぐな白い線が、まぶしかった。', 'A new place to train. The straight white lines were dazzling.')),
      Story.kids => (Snap.kids, const Say('町の古いコートを直した', 'Repaired the old town court'),
          const Say('直したコートに、子どもたちの声が戻った。', 'The voices of children came back to the old court.')),
      _ => (Snap.own, const Say('自分のコートを作った', 'Built a court of your own'),
          const Say('丘の上に、自分のコートができた。最初の1球を打った日。', 'A court of your own on the hill. The day you hit the first ball.')),
    };
    news.add(Say('${done.ja}。', '${done.en}.'));
    timeline.add((_stamp, done));
    moments.add(Photo(snap, age, slot, null, text, base: ground));
  }

  bool get needsCare => pain != null && care == null && out == 0;

  /// 違和感が出ているときの決め方。休むなら、この回はそれで終わる。
  void decideCare(Care c) {
    if (!needsCare) throw StateError('違和感はない');
    care = c;
    if (c == Care.rest) plan(Practice.rest, null);
  }

  /// 練習をして、大会へ向かう。[event] が null なら練習相手の仕事をして稼ぐ。
  /// [sides] は合間に出る大会。無ければコーチの案どおり。
  /// [work] を渡すと、中身はコーチが組む。[menu] は、大会の無い週の午前と午後（[framesFor]）に置く練習。どちらも無ければ [practice] だけで埋める。
  void plan(Practice practice, Event? event, {Work? work, List<Drill>? menu, Effort effort = Effort.normal, List<Fair>? sides, bool withCoach = false, bool withTrainer = false, bool mine = false}) {
    if (run != null || finished || story != null) throw StateError('今は予定を決められない');
    if (needsCare) throw StateError('違和感をどうするか決めていない');
    final resting = out > 0 || care == Care.rest;
    if (resting && (practice != Practice.rest || event != null)) throw StateError('けがで動けない');
    if (practice == Practice.flaw && flaw == null) throw StateError('課題がない');
    if (practice == Practice.prepare && event == null && menu == null) throw StateError('備える大会がない');
    if (withCoach && (event == null || !coachCan(event))) throw StateError('コーチは同行できない');
    if (withTrainer && (event == null || !trainerCan(event))) throw StateError('トレーナーは同行できない');
    if (event != null && (!canPay(event, coach: withCoach, trainer: withTrainer) || !canEnter(event))) throw StateError('出られない大会');
    if (work != null && !canDo(work, event)) throw StateError('選べない練習');
    final goal = junior || event == null ? null : fairOf(event);
    final trips = goal == null || practice == Practice.rest && menu == null && work == null ? const <Fair>[] : sides ?? draft(slot, main: event, effort: effort).where((f) => f != goal).toList();
    if (trips.length > mostSides(slot) || trips.any((f) => f.end > goal!.at || !sideOpen(f.event) || trips.any((o) => o != f && f.clashes(o)))) throw StateError('組めない予定');
    final frames = framesFor(event, [...trips, ?goal]);
    if (work != null) menu = menuFor(work, frames);
    final drills = menu ?? menuOf(practice, frames);
    if (drills.length != frames || !canStudy && drills.contains(Drill.study) || drills.contains(Drill.special) && (feat == null || !canFeat(feat!))) throw StateError('組めない練習');
    if (menu != null) {
      practice = work == null ? themeOf(menu) : themeFor(work);
      if (practice == Practice.prepare && event == null) practice = Practice.sparring;
      if (!junior) effort = effortOf(slot, trips.length);
    }
    if (junior && menu != null) effort = toilOf(menu);

    talk = null;
    rivalJust = 0;
    changedTo = null;
    gap = null;
    news = [];
    champion = false;
    rankBefore = rank;
    final wild = event != null && wildFor(event), qualifying = event != null && !inMain(event);
    final seeded = event != null && rank <= event.tier.seeds, rivalHere = event != null && event == noaAt, lastMeeting = rivalHere && _lastMeeting;
    if (event != null && tooTired || (junior ? effort == Effort.hard : practice != Practice.rest && effort == Effort.light) && load.index >= Load.heavy.index) wear += .12;
    if (!junior && event != peakOf(slot) && event?.tier != Tier.finals && !trips.any((f) => f.event == peakOf(slot)) && mustPlay(peakOf(slot))) {
      missed.add(now);
      if (!resting) news.add(Say('${peakOf(slot).title.ja}を休んだ。0点が、1年残る。', 'You skipped the ${peakOf(slot).title.en}. The zero stays for a year.'));
    }
    if (qualifying) _teach(Rule.qualifying);
    if (seeded && event.tier == Tier.slam) _teach(Rule.seed);
    if (wild) {
      invited = year;
      _teach(Rule.wild);
    }
    // 練習と遠征のぶん、机に向かう時間が減る
    if (schooled) grade += (practice == Practice.rest ? 9 : const [2, -4, -11][effort.index]) + (event == null ? 14 : event.far ? -8 : -2);
    if (event?.tier != Tier.teamNation && teamIn && months[slot].$2.last.tier == Tier.teamNation) {
      news.add(Say(resting ? '客席から声をからした。全国の団体戦は、2人では届かなかった。' : '全国の団体戦は、2人では届かなかった。', resting ? 'You shouted yourself hoarse from the stands. Two weren\'t enough at the team nationals.' : 'Two weren\'t enough at the team nationals.'));
      teamIn = false;
    }
    _lay(weeksAt(slot, practice: practice, picks: [...trips, ?goal], last: event != null ? Week.event : resting || junior ? Week.rest : Week.work), drills);
    if (work?.ability case final a?) worked = a;
    _train(practice, effort, drills, work);
    lesson?.weeks = laid[now]!;
    _pay(living + staff);

    if (event == null) {
      _dropLastYear();
      if (resting) hurt = true;
      if (!resting) _earn(jobPay);
      _heal(resting);
      _next();
      return;
    }
    _pay(costOf(event, coach: withCoach, trainer: withTrainer));
    if (!junior && (practice != Practice.rest || trips.isNotEmpty)) _playGap(trips, effort);
    if (protectedLeft > 0) {
      if (protectedRank < rank) _teach(Rule.protect);
      protectedLeft--;
    }
    // 重い体で戦うほど、あとで早く衰える
    wear += max(0, fatigue - 25) * .004;
    events++;
    final (seed, rivalRound) = _drawOf(event);
    final studied = drills.where((d) => d == Drill.study).length;
    run = Run(
      event,
      seed,
      qualifying: qualifying,
      rivalRound: rivalRound,
      prep: studied == 0 ? null : (studyOf(event), studied),
      focus: work?.ability,
      mine: mine,
      seeded: seeded,
      coach: withCoach,
      trainer: withTrainer,
      edge: min(5, drills.where((d) => d == Drill.film).length * 1.5),
      guard: care == Care.guard ? pain : null,
    );
    runPoints = List.filled(Pts.values.length, 0);
    // 名前を呼んでくれる町では、気持ちが上がる
    if (memory?.loved ?? false) _feel(.3);
    if (farewell) _feel(.2);
    if (lastMeeting) _first(First.lastRival, event.title, Roster.rivalName);
    if (event.tier.big && event.tier != Tier.slam) _first(First.tour, event.title);
    if (event.tier == Tier.slam) _first(First.slam, event.title);
    if (event.tier == Tier.national) _first(First.nation, event.title);
    if (event.tier == Tier.slamJr) _first(First.slamJr, event.title);
    if (comingBack) {
      comingBack = false;
      _first(First.comeback, event.title);
    }
    studyOn = null;
    _autoRounds();
  }

  /// 組み合わせは、回と大会だけで決まる。予定を決める前の見込み（[preview]）と、実際が同じになる。
  (int, int?) _drawOf(Event e) {
    final rng = Random(e.town.codeUnits.fold<int>(roster.seed + now * 7927, (a, b) => (a * 31 + b) & 0x3fffffff));
    return (
      rng.nextInt(1 << 30),
      // 順位が上がるほど、ノアと当たるのは勝ち進んだ先になる
      e != noaAt ? null : _lastMeeting ? 0 : rank <= 100 ? 1 + rng.nextInt(e.tier.main.length - 1) : rng.nextInt(3) ~/ 2,
    );
  }

  /// [e] に出ると、当たりそうな相手（試合の番号と人）。
  List<(int, Pro)> preview(Event e) {
    final (seed, rival) = _drawOf(e);
    final r = Run(e, seed, qualifying: !inMain(e), rivalRound: rival, seeded: rank <= e.tier.seeds);
    return [for (final (i, p) in pathOf(r).indexed) if (i >= r.round) (i, p)];
  }

  /// [preview] のうち、[a] を伸ばして行くと弱い所を突ける相手。
  List<(int, Pro)> openTo(Ability a, Event e) => [for (final x in preview(e)) if (x.$2.on(e.surface, e.title, 0).softTo(a)) x];

  /// 対策練習で備える組み立て。選んでいなければ、当たりそうな相手に多いもの。後で当たる強い人ほど重く見る。
  Scheme? studyOn;
  Scheme studyOf(Event e) {
    if (studyOn case final s?) return s;
    final weight = {for (final c in Scheme.values) c: 0};
    for (final (i, (_, p)) in preview(e).indexed) {
      weight.update(p.on(e.surface, e.title, 0).usual, (n) => n + 2 + i);
    }
    return Scheme.values.reduce((a, b) => weight[b]! > weight[a]! ? b : a);
  }

  bool get canStudy => !junior;

  /// 最後の1年の秋、まだノアとの最後の対戦をしていない。順位の届く大会で、最初の試合に必ず当たる。
  bool get _lastMeeting => farewell && noaPlays && slot >= 6 && !firsts.contains(First.lastRival);

  void _train(Practice p, Effort effort, List<Drill> menu, [Work? work]) {
    final on = work?.ability;
    // 狙った能力が、いちばん伸びる
    final day = _dayOf(p), worked = p == Practice.flaw ? [flaw!] : p.abilities.contains(on) ? [on!, ...p.abilities.where((a) => a != on)] : p.abilities;
    if (day == Day.through) {
      moments.add(Photo(Snap.through, age, slot, null, Say('噛み合わなかった「${(work?.label ?? p.label).ja}」が、急に音を変えた日。', 'The day it finally clicked: ${(work?.label ?? p.label).en}.'), base: ground));
    }
    final l = lesson = p == Practice.rest ? null : Lesson(p, worked.firstOrNull, day, wordOf(coach, day, p, now, worked.firstOrNull), work);
    gains = [];
    final raw = forecast(menu);
    final got = [for (final v in raw) (v * const [1.0, 1.3, .7, 1.5][day.index]).round()];
    _bank(got);
    l?.points = got;
    for (final (i, a) in worked.indexed) {
      final by = 3 + _bonus(effort) + (_focus.contains(a) ? 1 : 0) + (junior && way == Way.academy && court <= 2 ? 1 : 0) + (talents[a.index] == Talent.gift ? 1 : 0) - (i > 0 ? 1 : 0) - (tooTired ? 1 : 0) + (p == Practice.sparring && a == Ability.mental ? 1 : 0);
      _reach(a, max(1, by) * day.reach, l!);
    }
    for (final a in p.abilities) {
      insight[a.index] += coach == Coach.yuna ? 6 : 3;
    }
    if (p.style case final s?) _leanTo(s, 3);
    final main = schemeOf(p);
    if (main != null) _craft(main, 2 + effort.gain, l);
    // 中心でなくても、2枠入れた練習の組み立ては少し身につく
    for (final q in Practice.values) {
      if (q.scheme case final s? when s != main && menu.where((d) => d.base == q && !d.chosen).length > 1) _craft(s, 1);
    }
    _tire(tireOf(menu));
    // 実家で休むと、沈んだ調子が戻る
    if (form < 0) form = min(0, form + .6 * menu.where((d) => d == Drill.home).length);
    strained = tooHard(menu);
    _special(menu.where((d) => d == Drill.special).length, l);
    if (p != Practice.flaw) return;
    final a = flaw!;
    insight[a.index] += coach == Coach.yuna ? 6 : 3;
    final frames = menu.where((d) => d.trains(a)).length;
    flawLeft -= max(1, 1 + (frames > 1 ? 1 : 0) + (frames > 3 ? 1 : 0) + day.gain + (coach == Coach.dante ? 1 : 0) - (tooYoung && effort == Effort.hard ? 2 : 0));
    exposure = 0;
    if (flawLeft > 0) return;
    // 負けて見つけた課題を越えたときだけ、才能の天井を少し破れる
    final v = abilities[a.index], by = min(junior ? 5 : v < 70 ? 7 : v < 80 ? 4 : 2, max(0, capOf(a) + 5 - v));
    _grow(a, by);
    // 課題を越えると、3つのうち一番低い所が埋まる
    if (by > 0) _hone(Facet.inside(a).reduce((x, y) => tilt[y.index] < tilt[x.index] ? y : x));
    gains = [if (by > 0) Gain(a, by)];
    _feel(1);
    news.add(Say('課題を克服した。「${flawOf(a).ja}」は、もう過去のこと。', 'Flaw fixed: "${flawOf(a).en}" is behind you.'));
    // 越えた課題の技は、能力が足りなくても特訓を始められる
    final shot = Shot.learnedBy(a);
    if (!signatures.contains(shot) && taught.add(shot) && !junior) {
      news.add(Say('必殺技「${shot.arts.first.ja}」の特訓を、始められるようになった。', 'You can now train for a special: ${shot.arts.first.en}.'));
    }
    lastFlaw = a;
    flaw = null;
    calm = now + (junior ? 1 : 3);
    if (stuck == Practice.flaw) stuck = null;
  }

  // ---- ポイントと、枠に置く練習 ----

  /// たまっているポイント（[Pts] の順）と、いまの大会でもらった分。
  List<int> stock = List.filled(Pts.values.length, 0), runPoints = List.filled(Pts.values.length, 0);

  /// 今年の記録（画面に見せるだけ）。年の始めの能力・ポイントの出入り（練習で、試合で、使った）・コートごとの勝ち負け（[Surface] の順）。
  late List<int> yearFrom;
  List<List<int>> flow = _noFlow(), courts = _noCourts();
  /// 今年、自分で戦った試合の数字を合わせたものと、その数。
  MatchStats yearTally = MatchStats();
  int yearHands = 0;
  static List<List<int>> _noFlow() => [for (var i = 0; i < 3; i++) List.filled(Pts.values.length, 0)];
  static List<List<int>> _noCourts() => [for (final _ in Surface.values) [0, 0]];
  void _newLedger() {
    yearFrom = [...abilities];
    flow = _noFlow();
    courts = _noCourts();
    yearTally = MatchStats();
    yearHands = 0;
  }

  /// 前の練習で狙った能力。コーチに任せて振るときは、ここから上がる。
  Ability? worked;

  /// きつい練習を続けた。次の大会のあとまで、体を痛めやすい。
  bool strained = false;

  void _bank(List<int> got, {bool match = false}) {
    for (var i = 0; i < got.length; i++) {
      stock[i] += got[i];
      flow[match ? 1 : 0][i] += got[i];
    }
  }

  /// 能力 [f] を1つ上げるのに使うポイント。
  Map<Pts, int> costToRaise(Facet f) {
    final all = priceOf(facet(f), talents[f.of.index]), most = (all * .7).ceil();
    final (main, sub) = f.kinds;
    return {main: most, sub: all - most};
  }

  bool canAfford(Map<Pts, int> cost) => cost.entries.every((e) => stock[e.key.index] >= e.value);
  bool capped(Facet f) => facet(f) >= capOf(f.of);

  /// ほかの2つより伸びすぎている。先にそちらを上げる。
  static const tiltMost = 8;
  bool lopsided(Facet f) => tilt[f.index] >= tiltMost;
  bool canRaise(Facet f) => !capped(f) && !lopsided(f) && canAfford(costToRaise(f));

  void _use(Map<Pts, int> cost) {
    if (!canAfford(cost)) throw StateError('ポイントが足りない');
    cost.forEach((p, n) {
      stock[p.index] -= n;
      flow[2][p.index] += n;
    });
  }

  /// ポイントを振って、[f] を1つ上げる。能力8つは3つの平均で動く。
  void raise(Facet f) {
    if (!canRaise(f)) throw StateError('上げられない: $f');
    _use(costToRaise(f));
    final a = f.of.index, all = Facet.inside(f.of), now = [for (final x in all) abilities[a] + tilt[x.index] + (x == f ? 1 : 0)];
    abilities[a] = (now.reduce((x, y) => x + y) / 3).round();
    for (final (i, x) in all.indexed) {
      tilt[x.index] = now[i] - abilities[a];
    }
  }

  /// 型の組み立てと、覚えたい必殺技に要る能力。
  Set<Facet> get _likes => {for (final s in Scheme.first(style)) ...s.facets, for (final (f, _) in (feat ?? wishes.firstOrNull)?.needs ?? const <(Facet, int)>[]) f};

  /// いま上げられるもののうち、コーチが先に上げるもの。
  Facet? _nextRaise(Set<Facet> likes, bool Function(Facet) skip) {
    Facet? best;
    var low = double.infinity;
    for (final f in Facet.values) {
      if (!canRaise(f) || skip(f)) continue;
      final v = priceOf(facet(f), talents[f.of.index]) * (likes.contains(f) ? .85 : 1.0) * (f.of == worked ? .85 : 1.0);
      if (v < low) (best, low) = (f, v);
    }
    return best;
  }

  /// おすすめの3つまで。先に上げる順。
  List<Facet> get tips {
    final out = <Facet>[], likes = _likes;
    while (out.length < 3) {
      final f = _nextRaise(likes, out.contains);
      if (f == null) break;
      out.add(f);
    }
    return out;
  }

  /// コーチに任せる。覚えたい技と型に合う所を少し先にして、安いものから上げる。上げた数を返す。
  Map<Facet, int> autoSpend() {
    final done = <Facet, int>{};
    // もうすぐ進化する技が先。足りなければ、そのぶんは残しておく
    final next = carried.where((s) => stageOf(s) < 2 && !primed.contains(s) && (mastery[s] ?? 0) + 1 >= Shot.steps[stageOf(s)]).firstOrNull;
    if (next != null && canPrime(next)) prime(next);
    final hold = next == null || primed.contains(next) || junior ? const <Pts, int>{} : next.evolveCost(stageOf(next));
    // 衰える年ごろは、体の手入れが先
    while (canTend) {
      tend();
    }
    final care = tending && tended < tendMost ? tendCost : const <Pts, int>{};
    final likes = _likes;
    while (true) {
      final best = _nextRaise(likes, (f) => costToRaise(f).entries.any((e) => stock[e.key.index] - e.value < (hold.containsKey(e.key) ? 0 : care[e.key] ?? -99999)));
      if (best == null) return done;
      raise(best);
      done[best] = (done[best] ?? 0) + 1;
    }
  }

  /// 1試合でもらえるポイント。5〜30。格上・大きな大会・接戦ほど多く、負けても入る。
  List<int> matchPoints(TennisMatch m, Tier tier) {
    final close = m.sets.length > 2, tight = m.sets.any((s) => s.$1 + s.$2 >= 12), gap = m.foe.overall - hero.overall;
    final double sum = (6 + tier.index * (junior ? .3 : .6) + (gap * .5).clamp(-4, 8) + (close ? 4 : 0) + (tight ? 2 : 0) + (m.winner == Side.me ? 2 : 0)).clamp(5, 30);
    // 心は使う能力が少ないので、ふだんは入りにくい
    final w = [for (final p in Pts.values) p == Pts.heart ? .3 : 1.0];
    void add(Pts p, double by) => w[p.index] += by;
    switch (m.my.scheme) {
      case Scheme.attack:
        add(Pts.power, 2);
        add(Pts.speed, 1);
      case Scheme.grind:
        add(Pts.body, 2);
        add(Pts.steady, 1);
      case Scheme.net:
        add(Pts.touch, 2);
        add(Pts.speed, 1);
      case Scheme.counter:
        add(Pts.steady, 2);
        add(Pts.speed, 1);
      case Scheme.mix:
        add(Pts.touch, 2);
        add(Pts.heart, 1);
    }
    if (m.heldEasily) add(Pts.power, 2);
    if (close) add(Pts.body, 2);
    if (tight || m.saved > 0) add(Pts.heart, 1);
    final all = w.reduce((a, b) => a + b);
    return [for (final v in w) (sum * matchRate * (junior ? .75 : 1) * v / all).round()];
  }

  /// 大会 [event]（無ければ仕事か休み）までに、練習を置ける枠の数。1週に午前と午後の2つ。
  int framesFor(Event? event, List<Fair> picks) {
    final weeks = weeksAt(slot, picks: picks, last: event != null ? Week.event : junior ? Week.rest : Week.work);
    return 2 * (junior ? weeks.length - 1 : weeks.where((w) => w == Week.rest || w == Week.train).length);
  }

  /// 練習でもらえるポイントの、いちばん大きな調整つまみ。
  static const drillRate = .78, matchRate = .43, tireRate = .16;

  double tireOf(List<Drill> menu) => menu.fold(0, (n, d) => n + d.tire * tireRate);

  /// その組み方でたまるポイント。出来（[Day]）で上下する前のもの。
  List<double> forecast(List<Drill> menu) {
    final focused = menu.where((d) => d.base.abilities.any(_focus.contains)).length;
    final rate = drillRate *
        (1 + .2 * focused / max(1, menu.length)) *
        (tooTired ? .7 : 1) *
        (tooYoung && toilOf(menu) == Effort.hard ? .4 : 1) *
        (junior ? .78 : 1) *
        (junior && way == Way.academy && court <= 2 ? 1.1 : 1);
    return [for (final v in yieldOf(menu)) v * rate];
  }

  /// 17歳までの、組み方のきつさ。
  static Effort toilOf(List<Drill> menu) {
    final v = menu.isEmpty ? 0 : menu.fold(0, (n, d) => n + d.tire) / menu.length;
    return v >= 10 ? Effort.hard : v < 5 ? Effort.light : Effort.normal;
  }

  /// その組み方の中心。課題に3枠に1つ以上使えば、課題に取り組んだことになる。
  Practice themeOf(List<Drill> menu) {
    if (flaw case final a? when menu.isNotEmpty && menu.where((d) => d.trains(a)).length * 3 >= menu.length) return Practice.flaw;
    final count = <Practice, int>{};
    for (final d in menu.where((d) => d.base != Practice.rest)) {
      count[d.base] = (count[d.base] ?? 0) + 1;
    }
    return count.isEmpty ? Practice.rest : count.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  /// [p] だけで [frames] 枠を埋める。
  List<Drill> menuOf(Practice p, int frames) {
    final of = p == Practice.flaw ? [for (final d in Drill.values) if (!d.chosen && d.trains(flaw!)) d] : p == Practice.rest ? [Drill.off] : [for (final d in Drill.values) if (!d.chosen && d.base == p) d];
    return [for (var i = 0; i < frames; i++) of[i % of.length]];
  }

  // ---- 練習の狙い ----

  /// いま選べるか。備えるには大会、特訓には条件のそろった必殺技が要る。
  bool canDo(Work w, Event? e) => switch (w) { Work.study => canStudy && e != null, Work.special => feat != null && canFeat(feat!), _ => true };

  /// [w] が、どの練習として数えられるか。
  Practice themeFor(Work w) => switch (w) {
        Work.rest || Work.home => Practice.rest,
        Work.study => Practice.prepare,
        Work.special => Practice.sparring,
        _ => w.ability == flaw ? Practice.flaw : Practice.values.firstWhere((p) => p.abilities.contains(w.ability)),
      };

  /// コーチのすすめと、その理由。ふだんは、伸ばしやすいのにポイントが足りない能力。
  (Work, Say) advice(Event? e) {
    if (load.index >= Load.heavy.index) return (form <= -.8 ? Work.home : Work.rest, const Say('体が重い。まず疲れを抜く', 'Heavy legs. Clear the fatigue first'));
    if (flaw case final a?) return (Work.of(a), Say('課題「${flawOf(a).ja}」を直す', 'Fix your flaw: ${flawOf(a).en}'));
    if (canDo(Work.special, e)) return (Work.special, Say('「${feat!.arts[stageOf(feat!)].ja}」の特訓が $featDone/${featNeed(feat!)} まで進んでいる', '${feat!.arts[stageOf(feat!)].en}: training $featDone/${featNeed(feat!)}'));
    if (wanted case (final foe, final how)) return (Work.of(Practice.teaching(how).abilities.first), Say('前に負けた「${foe.label.ja}」に勝てる手を覚える', 'Learn the answer to the ${foe.label.en} that beat you'));
    if (close case (final p, final what) when p.abilities.isNotEmpty) return (Work.of(p.abilities.first), Say('もうすぐ「${what.ja}」を覚える', 'Close to learning ${what.en}'));
    final likes = _likes;
    var best = Ability.serve, low = double.infinity;
    for (final a in Ability.values) {
      var v = a == worked ? 8.0 : 0.0;
      for (final f in Facet.inside(a)) {
        v += capped(f) ? 60 : priceOf(facet(f), talents[a.index]) * (likes.contains(f) ? .85 : 1) + stock[f.kinds.$1.index] * .1;
      }
      if (v < low) (best, low) = (a, v);
    }
    return (Work.of(best), const Say('いま一番伸ばしやすい', 'The easiest to improve right now'));
  }

  /// [w] を狙う、コーチの組み方。半分まではその能力の練習、残りはそこで使うポイントが多く入る練習。重くなる前に休みを入れる。
  List<Drill> menuFor(Work w, int frames) {
    if (w == Work.home) return List.filled(frames, Drill.home);
    final out = <Drill>[], seen = <Drill, int>{};
    var body = fatigue, hard = 0;
    void add(Drill d) {
      out.add(d);
      seen[d] = (seen[d] ?? 0) + 1;
      body = max(0, body + d.tire * tireRate);
      hard = d.hard ? hard + 1 : 0;
    }

    if (w == Work.rest) {
      while (out.length < frames) {
        add(body > 0 ? Drill.off : Drill.stretch);
      }
      return out;
    }
    final on = w.ability;
    final need = [
      for (final p in Pts.values)
        .2 + Facet.values.where((f) => !capped(f)).fold<double>(0, (n, f) => n + (f.of == on ? 4 : 1) * (f.kinds.$1 == p ? 1 : f.kinds.$2 == p ? .4 : 0)),
    ], have = [for (final v in stock) v + 12.0];
    if (w == Work.study) {
      for (var i = min(2, frames); i > 0; i--) {
        add(Drill.study);
      }
    }
    var feats = w == Work.special ? min(featNeed(feat!) - featDone, (frames / 2).ceil()) : 0, own = on == null ? 0 : (frames / 2).ceil();
    while (out.length < frames) {
      Drill best = Drill.off;
      var top = double.negativeInfinity;
      final total = [for (var i = 0; i < need.length; i++) need[i] / have[i]].reduce((a, b) => a + b);
      for (final d in Drill.values) {
        if (d == Drill.study || d == Drill.home || d == Drill.special && feats == 0 || d.hard && hard > 1) continue;
        var v = d == Drill.special ? 14.0 : 0.0;
        d.points.forEach((p, n) => v += n * need[p.index] / have[p.index] / total * 3);
        // 同じ日に同じ練習は並べない
        if (d != Drill.special && d != Drill.off) v *= out.length.isOdd && out.last == d ? .6 : (seen[d] ?? 0) > 1 ? .5 : 1;
        // 3回目からは半分しか入らないので、同じ練習で埋めない
        if (own > 0 && d.trains(on!) && (seen[d] ?? 0) < 2) v += 8;
        v -= max(0, body + d.tire * tireRate - 24) * 3;
        if (v > top) (best, top) = (d, v);
      }
      add(best);
      best.points.forEach((p, n) => have[p.index] += n * drillRate);
      if (best == Drill.special) feats--;
      if (on != null && best.trains(on)) own--;
    }
    return out;
  }

  // ---- 必殺技の特訓と進化 ----

  /// いま特訓している技と、終えた枠の数。
  Shot? feat;
  int featDone = 0;

  /// 手ほどきを受けたか、課題を越えて、能力が足りなくても特訓できる技。
  Set<Shot> taught = {};

  /// 技の段。[primed] は、次の段のためのポイントを払って仕込んである技。
  Map<Shot, int> stages = {};
  Set<Shot> primed = {};

  /// 試合に持っていかない技。持っていけるのは [carryMost] つまで。
  Set<Shot> benched = {};
  static const carryMost = 3;
  List<Shot> get carried => signatures.where((s) => !benched.contains(s)).take(carryMost).toList();

  void carry(Shot s, bool on) {
    if (on ? carried.length >= carryMost : carried.length < 2) throw StateError('持ち替えられない');
    on ? benched.remove(s) : benched.add(s);
  }

  void _gainShot(Shot s) {
    if (carried.length >= carryMost) benched.add(s);
    signatures.add(s);
  }

  /// 次に決めれば進化する技。
  Set<Shot> get ready => {for (final s in primed) if (stageOf(s) < 2 && (mastery[s] ?? 0) + 1 >= Shot.steps[stageOf(s)]) s};

  bool meets(Shot s) => taught.contains(s) || s.needs.every((n) => facet(n.$1) >= n.$2);

  /// 特訓できるか。覚えていない技は条件の能力がそろったとき、覚えた技はノアに見切られたとき。
  bool canFeat(Shot s) => !junior && (signatures.contains(s) ? noaRead == s : meets(s));
  int featNeed(Shot s) => signatures.contains(s) ? 2 : 4;

  /// まだ覚えていない技。条件に近いものから。
  List<Shot> get wishes {
    int far(Shot s) => meets(s) ? 0 : s.needs.fold(0, (n, x) => n + max(0, x.$2 - facet(x.$1)));
    return [for (final s in Shot.values) if (s.signature && !signatures.contains(s)) s]..sort((a, b) => far(a) - far(b));
  }

  void aimFeat(Shot? s) {
    if (s != null && !canFeat(s)) throw StateError('まだ特訓できない: $s');
    if (s != feat) featDone = 0;
    feat = s;
  }

  Map<Pts, int> evolveCost(Shot s) => s.evolveCost(min(1, stageOf(s)));
  bool canPrime(Shot s) => signatures.contains(s) && stageOf(s) < 2 && !primed.contains(s) && canAfford(s.evolveCost(stageOf(s)));

  /// ポイントを払って、次の段を仕込む。決めた回数が足りていれば、次に決めた1球で進化する。
  void prime(Shot s) {
    if (!canPrime(s)) throw StateError('仕込めない: $s');
    _use(s.evolveCost(stageOf(s)));
    primed.add(s);
  }

  /// 最後の段まで来た技を、さらに磨いた数。
  Map<Shot, int> honed = {};
  static const honeMost = 3;
  Map<Pts, int> honeCost(Shot s) {
    final (main, sub) = s.needs.first.$1.kinds;
    final n = honed[s] ?? 0;
    return {main: 120 + 40 * n, sub: 60 + 20 * n};
  }

  bool canHone(Shot s) => signatures.contains(s) && s.needs.isNotEmpty && stageOf(s) == 2 && (honed[s] ?? 0) < honeMost && canAfford(honeCost(s));
  void hone(Shot s) {
    if (!canHone(s)) throw StateError('磨けない: $s');
    _use(honeCost(s));
    honed[s] = (honed[s] ?? 0) + 1;
  }

  /// 体の手入れ。その年の終わりの衰えを軽くする。年ごとに始めから。
  int tended = 0;
  static const tendMost = 3, tendRate = .2;
  bool get tending => age >= 28;
  Map<Pts, int> get tendCost => {Pts.body: 60 + 30 * tended, Pts.steady: 30 + 10 * tended};
  bool get canTend => tending && tended < tendMost && canAfford(tendCost);
  void tend() {
    if (!canTend) throw StateError('手入れできない');
    _use(tendCost);
    tended++;
  }

  /// 若手に教えた回数と、最後に教えた年。強さには効かない。
  int pupil = 0, pupilAt = -1;
  static const teachCost = {Pts.heart: 40, Pts.touch: 20};
  bool get teaching => age >= 30;
  bool get canTeach => teaching && pupilAt != year && canAfford(teachCost);
  void teach() {
    if (!canTeach) throw StateError('教えられない');
    _use(teachCost);
    pupilAt = year;
    final (_, mark) = lessonsGiven[min(pupil++, lessonsGiven.length - 1)];
    if (mark != null) timeline.add((_stamp, mark));
  }

  void _special(int frames, Lesson? l) {
    final s = feat;
    if (s == null || frames == 0) return;
    featDone += frames;
    if (featDone < featNeed(s)) return;
    feat = null;
    featDone = 0;
    final name = s.arts[stageOf(s)];
    if (signatures.contains(s)) {
      noaRead = null;
      news.add(Say('「${name.ja}」を磨き直した。ノアには、もう読まれない。', 'You reworked ${name.en}. Noa can no longer read it.'));
      return;
    }
    _gainShot(s);
    l?.learned.add(Say('必殺技「${name.ja}」', 'Special: ${name.en}'));
    news.add(Say('特訓の末に、必殺技「${name.ja}」を覚えた。', 'After all that training, you learned a special: ${name.en}.'));
    timeline.add((_stamp, Say('必殺技「${name.ja}」を覚えた', 'Learned a special: ${name.en}')));
  }

  /// 合間の大会は、近くを続けて回るので安い。
  static int sideCost(Event e) => e.tier.big ? 1500 : 800;

  /// その時期に回る、ほかの大会。結果だけまとめる。
  void _playGap(List<Fair> trips, Effort effort) {
    // 試合から離れると、勘がにぶる。続けて出ていると、冴える
    _feel(const [.3, 0.0, -.4][effort.index]);
    if (trips.isEmpty) return;
    var w = 0, l = 0, t = 0, sum = 0;
    for (final f in trips) {
      final tier = f.event.tier;
      final seen = <int>{};
      var round = tier == Tier.t1000 && rank <= tier.seeds ? 1 : 0;
      final bye = round;
      while (round < tier.main.length) {
        final pro = roster.near(tier.main[round], _rng, seen, year);
        seen.add(pro.id);
        final m = _match(pro.on(f.event.surface, tier.label, _rng.nextInt(5) - 2.0))..playOut();
        _bank(matchPoints(m, tier), match: true);
        courts[f.event.surface.index][m.winner == Side.me ? 0 : 1]++;
        if (m.winner == Side.foe) break;
        round++;
      }
      w += round - bye;
      round == tier.main.length ? t++ : l++;
      sum += tier.points[round];
      results.add((now, tier.points[round]));
      _note(f.event, startOf(slot) + f.at, f.weeks, Stamp.reached(round, tier.main.length - round), tier.points[round], round == tier.main.length);
      _pay(sideCost(f.event));
      _earn(tier.prizes[round]);
      _tire(sideTiring(effort));
    }
    wins += w;
    losses += l;
    minorTitles += t;
    events += trips.length;
    gap = Gap([for (final f in trips) f.event.tier].reduce((a, b) => a.index > b.index ? a : b), trips.length, w, l, t, sum);
  }

  // ---- 試合 ----

  Opponent? _next0;
  (Run, int)? _nextKey;

  /// 次の相手。同じ大会の中では二度当たらない。
  Opponent get opponent {
    final r = run!;
    if (_nextKey == (r, r.round)) return _next0!;
    _nextKey = (r, r.round);
    final (pro, day) = _foeAt(r, r.round, {for (final p in r.played) p.foeId});
    return _next0 = pro.on(
      r.event.surface,
      Say('${r.event.title.ja} ${r.roundName(r.round).ja}', '${r.event.title.en} ${r.roundName(r.round).en}'),
      day + (chased ? huntPower : 0),
    );
  }

  /// [round] で待っている人と、その日の出来。[seen] は、そこまでに当たった人。
  (Pro, double) _foeAt(Run r, int round, Set<int> seen) {
    final rng = Random(r.seed + round * 7919), day = rng.nextInt(5) - 2.0;
    final target = r.targetAt(round) + _lift;
    final pro = round == r.rivalRound ? noaPro : (junior ? null : roster.faceNear(target, r.seed + round, seen, year)) ?? roster.near(target, rng, seen, year);
    return (pro, day);
  }

  Pro get noaPro => roster.rival(now, junior ? 0 : noaFire * firePower);

  /// 勝ち進むと当たる人。もう戦った人は、そのまま。
  List<Pro> pathOf(Run r) {
    final seen = <int>{}, out = <Pro>[];
    for (var i = 0; i < r.rounds; i++) {
      final done = i < r.round || r.over ? r.playedAt(i) : null;
      final pro = done == null ? _foeAt(r, i, {...seen, for (final p in r.played) p.foeId}).$1 : proOf(done.foeId) ?? Pro(done.foeId, done.foe, Style.allRound, r.targetAt(i).toDouble(), const []);
      seen.add(pro.id);
      out.add(pro);
    }
    return out;
  }

  /// 世界の顔ぶれを順位の順に。17歳までは、同い年の32人を強い順に並べ、順位は出さない。
  List<Standing> get standings {
    if (junior) return [for (final p in [...roster.prosIn(year), if (noaPlays) noaPro]..sort((a, b) => b.level.compareTo(a.level))) Standing(p, null, null)];
    final before = year == 0 ? const <int, int>{} : _ranksIn(year - 1, {since[6]}), now = _ranksIn(year, {rank, if (noaPlays) rivalRank});
    return [
      Standing(null, rank, year == 0 ? null : since[6]),
      if (noaPlays) Standing(noaPro, rivalRank, null),
      for (final p in _world(year)) Standing(p, now[p.id]!, before[p.id]),
    ]..sort((a, b) => a.rank! - b.rank!);
  }

  List<Pro> _world(int year) => [...roster.prosIn(year), for (final f in roster.faces) ?roster.faceIn(f, year)]..sort((a, b) => b.level.compareTo(a.level));

  /// 強さから決めた順位。[taken] は、もう埋まっている順位。
  Map<int, int> _ranksIn(int year, Set<int> taken) {
    final out = <int, int>{};
    var last = 0;
    for (final p in _world(year)) {
      last = max(last + 1, p.level > 92 ? 1 : rankOf(_pointsFor(p.level)));
      while (taken.contains(last)) {
        last++;
      }
      out[p.id] = last;
    }
    return out;
  }

  /// 番号から、いまの顔ぶれの人を引く。引退した人は null。
  Pro? proOf(int id) => id == Roster.rivalId ? (noaPlays ? noaPro : null) : Face.of(id) != null ? roster.faceIn(Face.of(id)!, year) : roster.prosIn(year).where((p) => p.id == id).firstOrNull;

  /// 17歳までの相手は、年ごとに強くなる。
  double get _lift => junior ? juniorLift(year) : 0;

  /// この回まで、相手が研究してくる。上位に入った最初の1年ほど。
  int hunted = 0;
  static const huntPower = 3.0;
  bool get chased => !junior && now < hunted;

  /// 次の相手の、見抜いてある癖。
  /// 解説者だった人からは、初めて当たる相手の癖を1つ聞ける。
  Set<Habit> get knownHabits => known[opponent.id] ?? (elder?.after == After.booth ? {opponent.habits.first} : const {});

  /// 1年に自分で戦う試合の目安。
  static const handsAYear = 5;

  /// 自分で戦うのは、ライバル・決勝・4大大会の山場・10歳下の若手・初めての舞台。
  /// 山場の少ない年は、互角以上の相手を足して年に [handsAYear] 試合へ近づける。
  bool get _worthPlaying {
    final r = run!, foe = opponent, slam = r.event.tier == Tier.slam;
    if (r.mine || r.rivalNext || wins + losses == 0 || now == 0 && r.round == 0) return true;
    if (r.round == r.rounds - 1 && (slam || byHand < handsAYear + 1)) return true;
    if ((slam || r.event.tier == Tier.finals) && r.round >= r.rounds - 2) return true;
    if (byHand >= handsAYear) return false;
    if (foe.id == Roster.starId || slam && r.round >= r.rounds - 3) return true;
    final (won, lost) = met[foe.id] ?? (0, 0);
    final pace = (slot + 1) * handsAYear / months.length;
    return byHand + 1 <= pace && (Face.of(foe.id) != null || foe.player.overall > hero.overall - 3 || won + lost == 0 && r.round >= r.rounds - 2);
  }

  /// 少しの疲れは試合に響かない。響くと、休み続けるのが一番良い手になってしまう。
  static const freshLine = 40;
  double get _matchFatigue => 20 + max(0, fatigue - freshLine);

  TennisMatch newMatch() {
    final r = run!, foe = opponent;
    final seen = {...knownHabits};
    if (r.coach) {
      final hidden = foe.habits.where((h) => !seen.contains(h)).firstOrNull;
      if (hidden != null) seen.add(hidden);
    }
    // 途中でアプリが閉じても、最後に決めた所から続けられるようにする
    final seed = live?.$1 ?? _rng.nextInt(1 << 30);
    TennisMatch fresh() => _match(foe, known: seen, random: Random(seed));
    var m = fresh();
    try {
      m.replay(live?.$2 ?? const []);
    } on StateError {
      m = fresh();
    }
    live = (seed, m.moves);
    return m;
  }

  /// いま戦っている試合の、乱数の種と決めたこと。
  (int, List<List<int>>)? live;

  TennisMatch _match(Opponent foe, {Set<Habit> known = const {}, Random? random}) {
    final r = run, guard = care == Care.guard ? pain : null;
    final mine = guard == null && !growing
        ? hero
        : Player(hero.name, style, [
            for (final a in Ability.values)
              // 背が伸びている間は、足がもつれる
              abilities[a.index] - (guard?.weakened.contains(a) ?? false ? 9 : 0) - (growing && a == Ability.footwork ? 4 : 0),
          ], tilt: tilt);
    return TennisMatch(
      mine,
      foe,
      random: random ?? _rng,
      fatigue: _matchFatigue,
      trait: r?.event.trait,
      form: form,
      edge: (r?.edge ?? 0) + (r != null && offHelps(r.event) ? 3 : 0) + (r != null && r.event.surface == me.likes ? 2 : 0),
      flaw: flaw,
      exposure: exposure,
      // 癖を見抜く目は、経験で育つ
      eye: (coach == Coach.mira ? .16 : .05) + min(.12, max(0, year) * .01),
      tiring: r?.trainer ?? false ? .5 : 1,
      known: known,
      signatures: carried,
      skills: skills,
      coach: junior ? null : coach,
      open: _open,
      novice: year == 0 && notes.isEmpty && elder == null && firsts.contains(First.meet),
      polished: {for (final s in Scheme.values) if (polished(s)) s},
      note: notes[foe.id],
      knacks: knacks,
      traits: !junior,
      stages: stages,
      ready: ready,
      honed: honed,
      prep: r?.prep,
      focus: r?.focus,
      foeArt: artOf(foe)?.$1,
      foeStage: artOf(foe)?.$2 ?? 0,
      foeRead: seenArts.contains(foe.id),
      readShot: foe.id == Roster.rivalId ? noaRead : null,
      last: r != null && r.round == r.rounds - 1,
      grand: r?.event.tier.grand ?? false,
      studied: foe.id == Roster.rivalId ? noaSaw : null,
    );
  }

  void _autoRounds() {
    while (!run!.over && !_worthPlaying) {
      _record(newMatch()..playOut(), auto: true);
    }
    if (junior && !run!.over && run!.rivalNext) _first(First.meet, run!.event.title, Roster.rivalName);
  }

  /// 自分で戦った試合の結果を入れる。
  void play(TennisMatch m) {
    if (m.winner == null || run == null || run!.over) throw StateError('終わっていない試合');
    // 使った組み立ては、試合の中でも磨かれる
    for (final s in m.leaned.toSet()) {
      _craft(s, 1);
    }
    for (final s in m.leaned) {
      _leanTo(s.style, 1);
      for (final a in s.uses) {
        insight[a.index]++;
      }
    }
    byHand++;
    _write(m);
    _record(m, auto: false);
    _autoRounds();
  }

  void skip() {
    _record(newMatch()..playOut(), auto: true);
    _autoRounds();
  }

  /// 特性と、それを数える続きぐあい（正は続けて良い・負は続けて悪い。`back`・`cup`・コートの名前は通算）。
  Set<Knack> knacks = {};
  Map<String, int> streak = {};

  /// 決め技ごとの、自分で決めた回数。必殺技の段階のもと。
  Map<Shot, int> mastery = {};
  int stageOf(Shot s) => stages[s] ?? 0;

  /// 必殺技を見たことのある相手。
  Set<int> seenArts = {};

  void _master(TennisMatch m) {
    if (m.foeShown) seenArts.add(m.opponent.id);
    m.landed.forEach(_land);
    if (m.opponent.id == Roster.rivalId && !junior) _duel(m);
  }

  void _land(Shot s, [int by = 1]) {
    final before = stageOf(s);
    mastery[s] = (mastery[s] ?? 0) + by;
    if (before == 2 || !primed.contains(s) || mastery[s]! < Shot.steps[before]) return;
    stages[s] = before + 1;
    primed.remove(s);
    final a = s.arts[before], b = s.arts[before + 1];
    news.insert(0, Say('必殺技が進化した。「${a.ja}」は、「${b.ja}」になった。', 'Your special has evolved. ${a.en} is now ${b.en}.'));
    timeline.add((_stamp, Say('必殺技「${b.ja}」が生まれた', 'New special: ${b.en}')));
  }

  /// 図鑑に載るもの。いま持っている技の段・特性・異名の印。
  Set<String> get finds => {
        for (final s in signatures) for (var i = 0; i <= stageOf(s); i++) 'art:${s.name}:$i',
        for (final k in knacks) 'knack:${k.name}',
        for (final d in fame.nicks) 'nick:${d.name}',
      };

  /// ノアに見切られた自分の技と、破られたノアが磨き直した段。
  Shot? noaRead;
  int noaUp = 0;

  /// ノアとの、技の破り合い。
  void _duel(TennisMatch m) {
    final s = m.specialShot;
    if (s != null) {
      final a = s.arts[stageOf(s)];
      if (m.specialWon! && noaRead == s) {
        noaRead = null;
        news.add(Say('見切られていた「${a.ja}」で、ノアを破り返した。ノアは笑って言った。「……そう来るのか」', 'You broke through Noa with ${a.en}, the very shot he had figured out. He laughed. "...So that\'s your answer."'));
        timeline.add((_stamp, Say('「${a.ja}」で、ノアを破り返した', 'Broke back through Noa with ${a.en}')));
        _land(s, 2);
      } else if (!m.specialWon! && m.winner != Side.me && noaRead != s) {
        noaRead = s;
        news.add(Say('「${a.ja}」が、ノアに返された。「それは、もう見えてる」。次も同じ技なら、読まれている。', 'Noa sent ${a.en} back. "I can see that one now." Use it again and he will be waiting.'));
        timeline.add((_stamp, Say('「${a.ja}」を、ノアに破られた', 'Noa broke ${a.en}')));
      }
    }
    if (m.foeBroken == true && noaUp == 0 && m.foeStage < 2) {
      final b = m.foeArt!.arts[m.foeStage];
      noaUp = 1;
      news.add(Say('ノアの「${b.ja}」を破った。ノアは長いあいだ、落ちた球を見ていた。次に会うとき、あの技は変わっている。', 'You broke Noa\'s ${b.en}. He stood looking at the ball for a long time. Next time, that shot will be different.'));
      timeline.add((_stamp, Say('ノアの「${b.ja}」を破った', 'Broke Noa\'s ${b.en}')));
    }
  }

  /// 相手の必殺技。ノア・顔なじみ・世界の上位だけが持つ。
  (Shot, int)? artOf(Opponent foe) => junior
      ? null
      : foe.id == Roster.rivalId
          ? (Shot.backFlash, min(2, (year < 4 ? 0 : year < 10 ? 1 : 2) + noaUp))
          : Face.of(foe.id) != null || foe.player.overall >= 78
              ? (Shot.specialOf(foe.player.style), foe.player.overall >= 84 ? 1 : 0)
              : null;

  void _learn(TennisMatch m, Run r) {
    if (junior) return;
    final won = m.winner == Side.me, first = m.sets.first.$1 > m.sets.first.$2;
    void run(String key, bool good) => streak[key] = good ? max(1, (streak[key] ?? 0) + 1) : min(-1, (streak[key] ?? 0) - 1);
    void sum(String key) => streak[key] = (streak[key] ?? 0) + 1;
    for (final (a, b) in m.sets) {
      if (a + b == 13) run('tb', a > b);
    }
    run('first', first);
    if (m.sets.length == 3) run('decider', won);
    if (first) run('lead', won);
    if (r.event.tier == Tier.slam && r.round == r._qualifiers) run('slam', won);
    if (won && !first) sum('back');
    if (won && r.round == r.rounds - 1) sum('cup');
    if (won) sum(r.event.surface.name);
    int of(String key) => streak[key] ?? 0;
    void set(Knack k, bool gain, bool lose) {
      if (gain && knacks.add(k)) {
        // 青い札は2枚まで。3枚目が付くと、一番古い1枚が外れる
        final blue = knacks.where((x) => x.good).toList();
        // 数え直さないと、次の試合ですぐ戻って、付くと外れるを毎試合くり返す
        if (blue.length > 2) {
          knacks.remove(blue.first);
          for (final key in blue.first.counts) {
            streak[key] = 0;
          }
        }
        news.add(Say('${k.good ? '良い' : '悪い'}特性「${k.label.ja}」が付いた。${k.note.ja.split('。').first}。', '${k.good ? 'New trait' : 'New weakness'}: ${k.label.en}. ${k.note.en.split('. ').first}.'));
      } else if (lose && knacks.remove(k)) {
        news.add(Say('特性「${k.label.ja}」が消えた。', 'Trait gone: ${k.label.en}.'));
      }
    }

    set(Knack.tiebreak, of('tb') >= 3, of('tb') <= -3);
    set(Knack.fastStart, of('first') >= 6, of('first') <= -3);
    set(Knack.slowStart, of('first') <= -4, of('first') >= 2);
    set(Knack.closer, of('decider') >= 3, of('decider') <= -2);
    set(Knack.fade, of('decider') <= -3, of('decider') >= 2);
    set(Knack.tight, of('lead') <= -2, of('lead') >= 3);
    set(Knack.stageFright, of('slam') <= -2, of('slam') >= 1);
    set(Knack.comeback, of('back') >= 3, false);
    set(Knack.finals, of('cup') >= 3, false);
    // コートの特性は1つだけ。先に勝ちを重ねた所
    if (!knacks.any((k) => k.index >= Knack.clay.index && k.index <= Knack.hard.index)) {
      set(Knack.values.byName(r.event.surface.name), of(r.event.surface.name) >= 15, false);
    }
  }

  void _record(TennisMatch m, {required bool auto}) {
    final r = run!, won = m.winner == Side.me, foe = m.opponent, title = r.event.title;
    _learn(m, r);
    _master(m);
    final got = matchPoints(m, r.event.tier);
    _bank(got, match: true);
    courts[r.event.surface.index][won ? 0 : 1]++;
    for (var i = 0; i < got.length; i++) {
      runPoints[i] += got[i];
    }
    live = null;
    final match = Played(r.roundName(r.round), m.foe.name, foe.id, won, m.scoreText, auto: auto, mates: r.event.tier.team ? _matesWin(r) : null, got: got, tally: auto || m.tally.empty ? null : m.tally);
    if (match.tally case final t?) {
      yearTally.merge(t);
      yearHands++;
    }
    r.played.add(match);
    known[foe.id] = {...knownHabits, ...m.known};
    final (w, l) = met[foe.id] ?? (0, 0);
    met[foe.id] = won ? (w + 1, l) : (w, l + 1);
    // 試合の疲れの多くは翌日までに抜ける
    _tire((m.fatigue - _matchFatigue) * .2);
    if (won) {
      wins++;
      if (m.foe.overall >= hero.overall) _feel(.5);
      if (_first(junior ? First.debut : First.win, title, m.foe.name)) _remember(Memory.firstWin, m.foe.name);
      if (memory?.kind == Memory.bitter) {
        _remember(Memory.settled, m.foe.name);
        _feel(.5);
        news.add(const [
          Say('苦い負けの町で勝った。借りは返した。', 'You won in the town that once broke you. The score is settled.'),
          Say('あの日と同じコートで、今度は手を上げて終わった。', 'The same court as that day. This time you finished with your hand in the air.'),
          Say('前は下を向いて出た門を、今日は顔を上げて出た。', 'You once left through that gate looking down. Today you looked up.'),
          Say('この町の名前を聞いても、もう胸は痛まない。', 'The name of this town doesn\'t hurt anymore.'),
        ][now % 4]);
      }
      if (r.event.tier == Tier.slam && r.round >= r._qualifiers) _first(First.slamWin, title, m.foe.name);
    } else {
      losses++;
      _setFlaw(m);
      if (foe.id == Roster.rivalId || r.round == r.rounds - 1 && !match.through) {
        _remember(Memory.bitter, m.foe.name);
        _photo(Snap.bitter, Say('${title.ja}で、${m.foe.name.ja}に負けた。帰り道のことは、よく覚えていない。', 'Lost to ${m.foe.name.en} at the ${title.en}. You barely remember the way home.'));
      }
    }
    if (foe.id == Roster.rivalId) {
      won ? rivalWins++ : rivalLosses++;
      if (!junior) {
        if (!won && noaFire >= 3) news.add(const Say('握手のとき、ノアがやっと笑った。「長かったよ」', 'At the handshake Noa finally smiled. "That took a while."'));
        noaFire = won ? min(fireMost, noaFire + 1) : noaFire ~/ 2;
        if (won && noaFire >= 2 && !farewell && age < Roster.rivalLast) news.add(noaFires[(rivalWins + rivalLosses) % noaFires.length]);
      }
      rivalJust = won ? 1 : -1;
      if (won) _first(First.rival, title, m.foe.name);
    }
    if (!junior) fame.match(this, r, m, auto: auto);
    if (match.through || r.event.tier == Tier.finals && r.played.length <= Run.groupGames) r.round++;
    // 予選の最後で負けても、本戦に欠場が出れば繰り上がる
    if (!match.through && r.qualifying && r.round == r._qualifiers - 1 && r.event.tier.big && rank <= r.event.tier.qualifyingRank && Random(r.seed + 1).nextInt(4) == 0) {
      r
        ..lucky = true
        ..round = r._qualifiers;
      _teach(Rule.lucky);
    }
    if (r.over) _finishRun(r);
  }

  /// 団体戦で、仲間2人が取る数。まとまっているチームほど強い。
  int _matesWin(Run r) {
    final rng = Random(r.seed + r.round * 131);
    final chance = (r.event.tier == Tier.teamLocal ? .42 : .34) + (year + 3) * .03 - r.round * .03;
    return [for (var i = 0; i < 2; i++) rng.nextDouble() < chance].where((w) => w).length;
  }

  /// 大会のあとの、15〜17歳だけのこと。
  void _afterYouth(Run r) {
    if (r.event.tier == Tier.teamLocal && r.mainWins >= 2) {
      teamIn = true;
      if (!_first(First.summer, r.event.title)) news.add(const Say('今年も、3人で全国へ行ける。', 'The three of you are going to nationals again.'));
    }
    if (r.event.tier == Tier.teamNation) teamIn = false;
    if (r.event.tier != Tier.ladder) return;
    // 第1コートにだけは、優勝しないと上がれない
    if (r.mainWins >= (court == 2 ? 3 : 2) && court > 1) {
      court--;
      news.add(Say('名札が、第$courtコートの列に上がった。', 'Your name tag moved up to Court $court.'));
      if (court == 1) _first(First.center, r.event.title);
    } else if (r.mainWins == 0 && court < 4) {
      court++;
      news.add(Say('名札が、第$courtコートの列に下がった。', 'Your name tag moved down to Court $court.'));
    }
  }

  void _finishRun(Run r) {
    firstLosses = r.round == 0 ? firstLosses + 1 : 0;
    if (firstLosses >= 2) _feel(-1);
    _dropLastYear();
    r.event.tier == Tier.finals ? extra = (now, r.points) : results.add((now, r.points));
    _earn(r.prize);
    for (final line in const [20, 5]) {
      if (junior || bestRank <= line || rank > line) continue;
      hunted = now + calendar.length;
      news.add(Say('世界$line位に入った。ここからは追われる側だ。1年ほど、どの相手もあなたを調べ尽くして向かってくる。', 'You have broken into the top $line. Now you are the hunted. For about a year, everyone comes with a plan for you.'));
      timeline.add((_stamp, const Say('追われる立場になった', 'Became the hunted')));
    }
    bestRank = min(bestRank, rank);
    yearBest = min(yearBest, rank);
    if (elder case final e? when !junior && (bestRank < e.best || e.best == 1 && slams > e.slams)) _first(First.beyond, r.event.title);
    _afterYouth(r);
    if (r.champion) {
      titles++;
      if (r.event.tier == Tier.slam) slamWon = year;
      _remember(Memory.title, r.played.last.foe);
      trophies.add(r.event.title);
      if (!junior) _prizes(r.event);
      if (!_first(r.event.tier == Tier.teamNation ? First.crew : junior ? First.cup : First.champion, r.event.title)) {
        timeline.add((_stamp, Say('${r.event.title.ja}で優勝', 'Won the ${r.event.title.en}')));
        _photo(Snap.title, Say('${r.event.title.ja}で優勝。皿は、前より少し重く感じた。', 'Champion at the ${r.event.title.en}. The plate felt heavier this time.'));
      }
      _feel(1);
    }
    if (!junior) fame.run(this, r);
    final done = switch (mission) {
      null => goal == Goal.title && titles > 0 || goal == Goal.top300 && rank <= 300 || goal == Goal.slam && rank <= 260,
      Aim.wall => rank <= aimRank,
      Aim.title => titles > since[2],
      Aim.rival || Aim.healthy => false,
    };
    if (done && !junior) _goalDone();
    if (off == Off.town && offHelps(r.event) || off == Off.back) offLeft = 0;
    if (off == Off.hobby && offLeft > 0 && !r.champion) {
      offLeft = 0;
      form = max(form, .9);
      news.add(const Say('負けた夜、冬に夢中になったことを思い出した。朝には、もう前を向いていた。', 'The night you lost, you thought of what you loved last winter. By morning you had moved on.'));
    }
    _body();
  }

  /// 去年のこの回の点が消える。大会の途中で順位が下がって見えないよう、終わってから消す。
  void _dropLastYear() {
    results.removeWhere((r) => r.$1 <= now - calendar.length);
    missed.removeWhere((at) => at <= now - calendar.length);
    if (extra case (final at, _) when at <= now - calendar.length) extra = null;
  }

  void _teach(Rule r) {
    if (learned.add(r)) rules.add(r);
  }

  /// 負けた試合の、点を多く落とした所から課題を決める。
  void _setFlaw(TennisMatch m) {
    if (flaw != null || now <= calm) return;
    final lost = m.lostOn.where((a) => a != lastFlaw);
    flaw = lost.isNotEmpty
        ? lost.reduce((a, b) => abilities[a.index] <= abilities[b.index] ? a : b)
        : switch (m.foe.style) {
            Style.power => Ability.returning,
            Style.grinder => Ability.stamina,
            Style.net => Ability.backhand,
            Style.allRound => Ability.mental,
          };
    flawLeft = 5;
    exposure = 0;
  }

  // ---- 町 ----

  /// いまの大会の町での、前に来たときの思い出。
  Mark? get memory => switch (marks[run?.event.town]) { final m? when m.slot < now => m, _ => null };

  /// いまの大会で、新しく残った思い出。
  Mark? get marked => switch (marks[run?.event.town]) { final m? when m.slot == now => m, _ => null };

  void _remember(Memory kind, Say foe) {
    final town = run!.event.town, old = marks[town];
    if (old == null || old.kind == Memory.settled || old.slot < 0 && !junior || kind.index > old.kind.index) marks[town] = Mark(kind, now, foe);
  }

  /// ノアが出る大会。順位が届けば、大きな大会にも出てくる。
  Event? get noaAt {
    if (_lastMeeting) return stops.where((e) => inMain(e) && e.tier != Tier.finals).lastOrNull ?? stops.where(canEnter).lastOrNull;
    if (!noaPlays || !roster.rivalStops.contains(slot)) return null;
    final rng = Random(roster.seed + now * 17), top = rng.nextBool();
    // 顔を合わせるのは、2年目からは年に3〜4回
    if (year > 0 && rng.nextInt(9) >= 5) return null;
    // 上へ行けば、下の大会には出てこない
    final fit = [for (final e in stops) if (rivalRank <= e.tier.qualifyingRank && (e.tier.big || rivalRank > 100)) e];
    return fit.isEmpty ? null : top || rivalRank <= 100 ? fit.last : fit[rng.nextInt(fit.length)];
  }

  /// 強さ [strength] の相手（[Tier.main] などの目盛り）に、大会 [e] で当たるときの見込み。1 有利・0 五分・-1 不利。
  int oddsOf(Event e, int strength) {
    final gap = hero.overall - _lift + style.on(e.surface) - strength;
    return gap >= 3 ? 1 : gap > -3 ? 0 : -1;
  }

  /// その段の1試合でもらえるポイントの目安。少ないときと、多いとき。
  (int, int) matchGuess(Tier tier) {
    final base = 6 + tier.index * (junior ? .3 : .6), rate = matchRate * (junior ? .75 : 1);
    return ((max(5, base - 2) * rate).round(), (min(30, base + 10) * rate).round());
  }

  /// その大会へ行く理由（気がかりも）。いまの自分に合うものを、強い順に2つまで。
  List<Say> reasonsFor(Event e) {
    final wall = this.wall, tier = e.tier;
    bool suits(Style s) => s.on(e.surface) + (e.trait?.on(s) ?? 0) > 0;
    final shots = [for (final k in skills) if (suits(k.shot.style)) k.label, for (final x in signatures) if (suits(x.style)) x.label];
    // 同じ文が続かないように、回ごとに替える
    final turn = now + (e.far ? 1 : 0), shot = shots.isEmpty ? null : shots[turn % shots.length];
    Say say(List<Say> from) => from[turn ~/ 2 % from.length];
    return [
      if (e.tier == Tier.teamLocal) const Say('3人で、夏の全国をかける', 'Three of you, playing for nationals'),
      if (e.tier == Tier.teamNation) const Say('この3人で出られる、1年に1度の全国', 'Nationals with these two, once a year'),
      if (e.tier == Tier.ladder)
        switch (court) {
          1 => const Say('1つも勝てないと、下のコートへ', 'Lose your first match and you move down'),
          2 => const Say('優勝すれば、第1コートへ', 'Win it and Court One is yours'),
          _ => const Say('決勝まで進めば、上のコートへ', 'Reach the final and you move up a court'),
        },
      if (chased && e.tier.big) const Say('追われる1年。相手がみな、あなたを調べて来る', 'You are the hunted. Everyone has studied you'),
      if (e == noaAt) _lastMeeting ? const Say('ノアと、最後の対戦になる', 'Your last match against Noa') : noaFire >= 2 ? const Say('ノアが、借りを返しに来る', 'Noa is coming to settle the score') : const Say('ノアが出る', 'Noa will be there'),
      if (marks[e.town] case final m?) m.label(now, way),
      if (e.trait == Trait.heat && load.index >= Load.heavy.index) const Say('重い体に、この暑さはこたえる', 'Hard on heavy legs in this heat'),
      if (wildFor(e)) const Say('主催者の推薦で、本戦から出られる', 'Invited straight into the main draw'),
      if (offHelps(e)) off == Off.town ? const Say('冬に、足が覚えたコート', 'Your feet learned this surface last winter') : const Say('町の人が、応援に来る', 'People from your town are coming to cheer'),
      if (shot != null)
        say([
          Say('「${shot.ja}」が生きるコート', 'A court made for "${shot.en}"'),
          Say('このコートで「${shot.ja}」を試したい', 'A place to try "${shot.en}"'),
          Say('「${shot.ja}」が、いつもより効く', '"${shot.en}" bites harder here'),
        ]),
      if (oddsOf(e, tier.main.first) < 0) const Say('1回戦から、格上ばかり', 'Stronger rivals from round one'),
      if (oddsOf(e, tier.main.last) >= 0) const Say('今の力なら、優勝をねらえる', 'You\'re good enough to win it'),
      if (!junior && e.cost == stops.map((x) => x.cost).reduce(min) && money < 2500) const Say('遠征費がいちばん安い', 'The cheapest trip'),
      if (canEnter(e) && wall != null && wall.gap <= tier.points.last)
        Say('優勝すれば、${wall.label.ja}が見えてくる', 'A title would put ${wall.label.en} in sight'),
      say(e.far
          ? const [
              Say('遠い町で、腕試し', 'A test far from home'),
              Say('まだ見たことのない相手がいる', 'Players you have never seen'),
              Say('知らない町で、名前を覚えてもらう', 'A new town to learn your name'),
            ]
          : const [
              Say('近くの町で、腕試し', 'A test close to home'),
              Say('移動が短い。体が楽', 'A short trip, easy on the body'),
              Say('慣れた空気の中で戦える', 'Air you already know'),
            ]),
    ].take(2).toList();
  }

  // ---- 体 ----

  /// 大会のあとに違和感が出る割合。
  double get painRisk => (-tilt[Facet.bodyTough.index] * .006 + (junior ? .06 : .15) + (strained ? .06 : 0) + max(0, fatigue - 35) / 120 + (growing ? .1 + max(0, fatigue - 15) / 80 : 0)).clamp(0, .6);

  void _body() {
    final p = pain;
    if (p == null) {
      if (_rng.nextDouble() >= painRisk) return;
      if (trainer == Trainer.otto && _rng.nextBool()) {
        _tire(-8);
        news.add([
          Say('${trainerName.ja}が、痛みになる前の張りに気づいてくれた。', '${trainerName.en} caught the tightness before it turned into pain.'),
          Say('「今日はここまで」。${trainerName.ja}の一言で、痛めずに済んだ。', '"That\'s enough today." One word from ${trainerName.en} saved you from an injury.'),
          Say('歩き方を見ただけで、${trainerName.ja}が足の張りをほぐしてくれた。', '${trainerName.en} saw how you walked and worked the tightness out of your legs.'),
          Say('${trainerName.ja}がテープを1本巻いた。それだけで、足が軽くなった。', '${trainerName.en} put on one strip of tape. Your legs felt lighter at once.'),
        ][now % 4]);
        return;
      }
      pain = Body.values[_rng.nextInt(Body.values.length)];
      care = null;
      return;
    }
    final guarded = care == Care.guard;
    care = null;
    if (!guarded) {
      painCount++;
      wear += .3;
    }
    final serious = guarded ? .01 : .02 + painCount * .05, worse = guarded ? .1 : .3;
    final dice = _rng.nextDouble();
    if (dice < serious) {
      _injure(p, junior ? 2 : 5);
    } else if (dice < serious + worse) {
      _injure(p, 1);
    } else if (dice < serious + worse + (guarded ? .55 : .3)) {
      pain = null;
    }
  }

  void _injure(Body p, int stops) {
    pain = p;
    out = stops;
    hurt = true;
    final long = stops > 1 && !junior;
    if (!junior) fame.hurt(this, long: long);
    if (long) {
      wear += 2;
      if (age >= 32 && _rng.nextDouble() < .35) {
        ending = End.injury;
        timeline.add((_stamp, Say('${p.label.ja}の大けがで、選手を終える', 'Career ended by injury: ${p.label.en}')));
        return;
      }
      protectedRank = rank;
      protectedLeft = 4;
      comingBack = true;
    }
    timeline.add((_stamp, long ? Say('${p.label.ja}の大けがで長期離脱', 'Sidelined for months: ${p.label.en}') : Say('${p.label.ja}を痛めて離脱', 'Out injured: ${p.label.en}')));
  }

  void _heal(bool resting) {
    if (!resting) {
      // 仕事だけの回も、体には休みになる
      if (pain != null && _rng.nextDouble() < .6) pain = null;
      care = null;
      return;
    }
    if (out > 0) out--;
    if (out > 0) return;
    pain = null;
    care = null;
    painCount = 0;
  }

  // ---- 回の終わり ----

  /// 大会を終えて次の回へ。
  void leave() {
    if (run == null || !run!.over) throw StateError('大会が終わっていない');
    champion = run!.champion;
    final played = run!.event;
    _logRun(run!);
    run = null;
    _next(played);
  }

  void _logRun(Run r) {
    final e = r.event, f = junior ? null : fairOf(e), left = r.rounds - r.round;
    final result = r.missedMain
        ? const Say('予選敗退', 'Out in qualifying')
        : r._group
            ? const Say('総当たり敗退', 'Out in the group')
            : Stamp.reached(r.round - r._qualifiers, left);
    _note(e, f == null ? kidWeek(month) : startOf(slot) + f.at, f?.weeks ?? 1, result, r.points, r.champion);
  }

  void _next([Event? played]) {
    if (!junior) fame.tick(this);
    if (_broadcast(played)) tv = slot;
    if (flaw != null) exposure = min(4, exposure + 1);
    slot = ending == null ? slot + 1 : months.length;
    if (grounded > 0 && played == null) grounded--;
    _tire(-15 - tilt[Facet.bodyRecover.index] * .5 - (trainer == Trainer.halvard ? 5 : 0));
    form *= .7;
    if (junior) {
      grade = grade.clamp(0, 100);
      // 知らない国で暮らすと、調子は崩れやすい。同室の友だちがいると、少し支えになる
      if (way == Way.academy && _rng.nextDouble() < .4) {
        _feel(-.9);
        if (form <= -.8) news.add(const Say('知らない言葉の中で目が覚める。今日は、家のことばかり考えてしまう。', 'You wake up among words you don\'t know. Today your mind keeps drifting home.'));
      }
      if (finished) return _endYear();
      if (schooled && grade < 45 && grade >= 30 && !warned) {
        warned = true;
        news.add(const Say('母「宿題、たまってない？　先生から手紙が来たよ」', 'Mom: "Is your homework piling up? Your teacher sent a note."'));
      }
      story = _tellStory();
      return;
    }
    // 順位は、強さに少し遅れてついてくる
    rivalPoints = max(60, rivalPoints + ((_pointsFor(roster.rival(now).level) - rivalPoints) * .16).round() + _rng.nextInt(28) - 10);
    if (finished) {
      if (switch (mission) { null => goal == Goal.rival && rivalWins > rivalLosses, Aim.rival => !noaPlays || rank < rivalRank, Aim.healthy => !hurt, _ => false }) _goalDone();
      _endYear();
      return;
    }
    if (deal != null) {
      _earn(support);
      _tire(4);
      _checkDeal();
    }
    if (rank <= Tier.slam.mainRank) _teach(Rule.direct);
    if (rank <= Tier.t1000.mainRank) _teach(Rule.duty);
    if (finalEight) _teach(Rule.finals);
    if (offMonth(slot) && !finalEight) {
      _offMonth();
      return _next();
    }
    story = _tellStory();
    talk = hearts.where((t) => slot > 0 && t.fits(this)).firstOrNull;
  }

  static int _pointsFor(double level) {
    const table = [(60, 60), (64, 97), (69, 200), (73, 380), (77, 750), (80, 1300), (84, 2600), (88, 4800), (92, 8500)];
    for (var i = 1; i < table.length; i++) {
      final (l1, p1) = table[i];
      final (l0, p0) = table[i - 1];
      if (level <= l1) return (p0 + (p1 - p0) * max(0, level - l0) / (l1 - l0)).round();
    }
    return table.last.$2;
  }

  /// 30代の、選ばない回。体を休めるか、いちばん大きな大会に出て結果だけ残す。
  void _offMonth() {
    _dropLastYear();
    _pay(living + staff);
    final e = out > 0 || pain != null ? null : stops.where((e) => inMain(e) && canPay(e)).lastOrNull;
    _lay(weeksOf(slot, main: e == null ? null : (fairOf(e).at, fairOf(e).weeks), resting: true, last: out > 0 || pain != null ? Week.rest : Week.work), const []);
    if (out > 0 || pain != null) return _heal(out > 0);
    if (e == null) return _earn(jobPay);
    _pay(costOf(e));
    events++;
    final r = run = Run(e, _rng.nextInt(1 << 30), qualifying: false);
    while (!r.over) {
      _record(newMatch()..playOut(), auto: true);
    }
    champion = r.champion;
    _logRun(r);
    run = null;
    final month = monthName(calendar[slot].$1), at = r.champion ? const Say('優勝', 'champion') : r.outAt;
    news.add(Say('${month.ja}の${e.title.ja}：${at.ja}${r.champion ? '' : 'で敗退'}', '${month.en}, ${e.title.en}: ${r.champion ? '' : 'out in the '}${at.en.toLowerCase()}'));
  }

  /// 出られなかった4大大会を、家で見るか。1月と、あと1回だけ。
  bool _broadcast(Event? played) => !junior && slamAt(slot) && played?.tier != Tier.slam && !inSlam && (slot == 0 || slot == const [3, 4, 6][roster.seed % 3]);

  /// 年末。今年の3枚を選び、いちばん近い人と過ごす。
  void _endYear() {
    if (!junior) history.add([age, rank, wins - since[0], losses - since[1], yearTitles, earned - since[4]]);
    if (!junior) fame.yearEnd(this);
    if (ending == null && farewell) {
      ending = End.last;
      sendoff = 1;
    }
    final best = bestThree(age, moments, ground, way);
    album.addAll(best);
    toShow = best.length;
    moments = [];
    if (year == 7 && !choosing) chosen = true;
  }

  /// 引退試合の相手。まだ戦っているノアとは大会で別れを済ませているので、10歳下の若手が来る。
  /// 先に去ったノアは、この日のために戻ってくる。力は、いまの自分に合わせてくれる。
  Opponent get sendoffFoe {
    final p = noaPlays ? roster.star(year) : roster.rival(now);
    return p.on(groundSurface, const Say('引退試合', 'Farewell match'), hero.overall - p.level);
  }

  TennisMatch sendoffMatch() => TennisMatch(hero, sendoffFoe, random: _rng, form: 1, stages: stages, ready: ready, honed: honed, foeArt: artOf(sendoffFoe)?.$1, foeStage: artOf(sendoffFoe)?.$2 ?? 0, foeRead: seenArts.contains(sendoffFoe.id), signatures: carried, skills: skills, known: known[sendoffFoe.id] ?? const {}, coach: coach, open: _open, polished: {for (final s in Scheme.values) if (polished(s)) s}, note: notes[sendoffFoe.id], studied: sendoffFoe.id == Roster.rivalId ? noaSaw : null);

  /// 引退試合の結果。勝敗の数や順位には入れない。
  void endSendoff(TennisMatch m) {
    if (sendoff != 1 || m.winner == null) throw StateError('引退試合がない');
    sendoff = 2;
    sendoffWon = m.winner == Side.me;
    final foe = m.foe.name;
    album.add(Photo(Snap.sendoff, age, months.length - 1, null, Say('引退試合。最後の握手は、${foe.ja}とだった。', 'Your farewell match. The last handshake was with ${foe.en}.'), base: ground));
    timeline.add((_stamp, sendoffWon ? Say('引退試合で${foe.ja}に勝つ', 'Beat ${foe.en} in your farewell match') : Say('引退試合で${foe.ja}に敗れる', 'Lost to ${foe.en} in your farewell match')));
  }

  /// 来年の目標と、組む人を決める。
  void settle(Aim next, Coach partner, [Trainer? body]) {
    if (!finished || resting || !partners.contains(partner)) throw StateError('決められない');
    aim = next;
    nextCoach = partner;
    nextTrainer = body ?? trainer;
  }

  /// 30歳からの年末。続けるか、来年を最後にするか、今年でやめるか。
  void decide(Road choice) {
    if (!mustDecide || choice == Road.go && !canGoOn || choice == Road.last && !canLast) throw StateError('選べない');
    decided = true;
    farewell = choice == Road.last;
    if (choice == Road.stop) {
      ending = age >= bodyLimit ? End.limit : End.chosen;
    }
    if (farewell) timeline.add((_stamp, const Say('来年を最後にすると発表した', 'Announced that next year will be the last')));
  }

  /// 次の年へ。年を取り、世界の顔ぶれが変わる。
  void nextYear() {
    if (!finished || aim == null || ending != null || mustDecide) throw StateError('まだ次の年へ進めない');
    year++;
    slot = 0;
    news = [];
    if (nextCoach! != coach) {
      coach = nextCoach!;
      coachYears = 0;
      if (coach != Coach.alone) news.add(Say('${coach.label.ja}と契約した。', '${coach.label.en} is your new coach.'));
    } else if (coach != Coach.alone) {
      coachYears++;
      // 同じコーチと1年を越えるごとに、教えられる決め技を1つずつ受け継ぐ
      if (lessonLeft case final shot?) {
        final name = nameOf(Who.coach);
        _gainShot(shot);
        news.add(Say('${name.ja}から「${shot.label.ja}」を教わった。', '${name.en} taught you: ${shot.label.en}.'));
        timeline.add((_stamp, Say('${name.ja}から「${shot.label.ja}」を教わった', '${name.en} taught you: ${shot.label.en}')));
      }
    }
    if (nextTrainer case final t? when t != trainer) {
      trainer = t;
      if (t != Trainer.none) news.add(Say('トレーナーの${t.label.ja}と契約した。', '${t.label.en} is your new trainer.'));
    }
    nextTrainer = null;
    mission = aim;
    aim = nextCoach = null;
    aimRank = nextWall;
    goalMet = hurt = decided = false;
    since = _sums;
    _newLedger();
    yearBest = rank;
    byHand = 0;
    offered = {};
    champion = false;
    rivalJust = 0;
    lesson = null;
    gains = [];
    // 冬の休みで、体は戻る
    fatigue = 10;
    form = 0;
    painCount = 0;
    if (out > 0) out--;
    if (out == 0) pain = null;
    offLeft = off == Off.back && !_noHome ? 0 : 1;
    switch (off) {
      case Off.rest:
        fatigue = 0;
      case Off.trip:
        form = .8;
      case Off.camp:
        fatigue = 25;
      case _:
    }
    if (off case final o?) {
      news.add(switch (o) {
        Off.rest => const Say('よく休んだ体が、羽のように軽い。', 'After a good rest your body feels light as a feather.'),
        Off.trip => const Say('波の音が、まだ耳に残っている。調子がいい。', 'You can still hear the waves. You feel great.'),
        Off.back => const Say('町のコートの子たちから、応援の寄せ書きが届いた。', 'The kids at the town court sent you a card full of messages.'),
        Off.town => offSurface == Surface.clay ? const Say('靴の裏に、まだ赤い土がついている。', 'There\'s still red clay on the soles of your shoes.') : const Say('靴の裏に、まだ芝がついている。', 'There\'s still grass on the soles of your shoes.'),
        Off.camp => const Say('走り込んだ足が、少し重い。そのぶん、練習がよく身につきそうだ。', 'Your legs are heavy from all that running. But practice is starting to click.'),
        Off.hobby => const Say('テニスのほかにも、帰る場所ができた。', 'You have found another place to go back to, besides tennis.'),
      });
    }
    _age();
    if (roster.retiredBy(year) case final p?) news.add(Say('${p.name.ja}が${p.age}歳で引退した。', '${p.name.en} has retired at ${p.age}.'));
    for (final f in Face.values) {
      if (f.ageIn(year) == f.until + 1 && met.containsKey(f.id)) news.add(Say(f.bye.ja.replaceAll('{f}', f.full.ja), f.bye.en.replaceAll('{f}', f.full.en)));
    }
    if (Roster.starAge(year) == 18) news.add(Say('10歳下の新人、${Roster.starName.ja}がプロになった。', '${Roster.starName.en}, ten years younger than you, has turned pro.'));
    if (Roster.starAge(year) == 22) news.add(Say('${Roster.starName.ja}が、世界の上位に立った。', '${Roster.starName.en} is now among the best in the world.'));
    if (age == Roster.rivalLast + 1) {
      news.add(const Say('ノア・ヴァルシュが、コートを去った。', 'Noa Valsh has left the game.'));
      timeline.add((_stamp, const Say('ノアが引退した', 'Noa retired')));
    }
    if (kid case final k? when kidAge == 0) {
      final n = nameOf(love!);
      news.add(Say('家族が増えた。名前は、${k.name.ja}。', 'Your family has grown. Meet ${k.name.en}.'));
      moments.add(Photo(Snap.child, age, 0, null, Say('${k.name.ja}を迎えた日。${n.ja}と2人で、同じ寝顔を何度も見に行った。', 'The day ${k.name.en} came home. You and ${n.en} kept going back to look at the same sleeping face.'), who: bodyOf(love!), base: ground));
      timeline.add((_stamp, Say('${k.name.ja}を迎えた', 'Welcomed ${k.name.en} into the family')));
    }
    _handmade();
    if (year == 1) _teach(Rule.lastYear);
    if (farewell) news.add(const Say('最後の1年が始まる。', 'Your last year begins.'));
  }

  /// 18歳の冬。このあとは [turnPro] で、プロの1年目へ。
  bool get leavingHome => finished && year == -1;

  /// 17歳の終わりから、18歳のプロ1年目へ。育ち方の形は残し、強さは18歳の新人にそろえる。道の違いは形にだけ出る。
  void turnPro(Coach partner, Goal first, [Trainer body = Trainer.none]) {
    if (!leavingHome) throw StateError('まだプロになれない');
    // 18歳でそろえる前に、ためた分も能力にする
    autoSpend();
    stock = List.filled(Pts.values.length, 0);
    final sum = abilities.reduce((a, b) => a + b), mean = sum / abilities.length;
    // 遊び方の良し悪しは、18歳で±12（全部の能力の合計）まで残る
    final goal8 = (488 + ((sum - _expected) * .25).clamp(-12, 12)).round();
    final big = me.tall - (me.woman ? 171 : 183);
    for (final a in Ability.values) {
      final reachy = a == Ability.serve ? big / 4 : a == Ability.footwork ? -big / 4 : 0;
      abilities[a.index] = (goal8 / 8 + ((abilities[a.index] - mean) * .9).clamp(-13, 13) + reachy).round();
    }
    for (var i = 0, rest = goal8 - abilities.reduce((a, b) => a + b); rest != 0; i++, rest -= rest.sign) {
      abilities[i % 8] += rest.sign;
    }
    year = 0;
    slot = 0;
    coach = partner;
    trainer = body;
    goal = first;
    results = [...rookie];
    wins = losses = titles = events = earned = spent = 0;
    rivalWins = rivalLosses = noaFire = 0;
    money = debutMoney;
    rankBefore = bestRank = yearBest = startRank;
    since = _sums;
    _newLedger();
    byHand = painCount = out = firstLosses = rivalJust = noOffer = 0;
    wear = 0;
    hurt = goalMet = champion = comingBack = allowed = pledged = false;
    offeredAt = startRank;
    fatigue = 15;
    form = 0;
    pain = null;
    care = null;
    flaw = lastFlaw = null;
    exposure = flawLeft = 0;
    stuck = null;
    hitWall = false;
    lesson = null;
    gains = [];
    grounded = 0;
    teamIn = false;
    for (final s in Style.values) {
      lean[s] = lean[s]! ~/ 2;
    }
    known.removeWhere((id, _) => id >= Roster.kidId && id < Roster.kidId + 32);
    notes.removeWhere((id, _) => id >= Roster.kidId && id < Roster.kidId + 32);
    met.removeWhere((id, _) => id >= Roster.kidId && id < Roster.kidId + 32);
    news = [
      Say('遠征の初日、安宿の2人部屋で、${Face.jukka.full.ja}という新人と相部屋になった。夕食のパンを、半分くれた。', 'First night on tour. A cheap room for two, shared with another rookie, ${Face.jukka.full.en}, who gave you half a loaf of bread.'),
      const Say('幼なじみのアキが、焼きたてのパンを持たせてくれた。町のパン屋の匂いがした。', 'Aki, your childhood friend, sent you off with fresh bread. It smelled of the bakery back home.'),
    ];
    fame = Fame();
    timeline.add((0, const Say('18歳。プロになった', 'Turned pro at 18')));
  }

  /// 17歳の終わりの、ふつうの能力の合計。
  static const _expected = 480;

  /// 年を取るぶん。足とスタミナ、それから力の順に落ちる。心は経験で育つ。
  /// [age] 歳になるときの衰え。端数は [worn] に残って、次の年に回る。
  double fadeOf(Ability a, int age, int care) {
    final legs = age < 28 ? 0 : age < 31 ? 2 : age < 34 ? 4 : 6, power = age < 31 ? 0 : age < 34 ? 2 : 4;
    final by = switch (a) { Ability.footwork || Ability.stamina => legs, Ability.mental => 0, Ability.net => power / 2, _ => power };
    return by * (1 + wear * .08) * (1 - care * tendRate);
  }

  List<double> worn = List.filled(Ability.values.length, 0);

  void _age() {
    if (year <= 12) _grow(Ability.mental, 1);
    for (final a in Ability.values) {
      final by = worn[a.index] + fadeOf(a, age, tended), whole = by.floor();
      worn[a.index] = by - whole;
      abilities[a.index] = max(30, abilities[a.index] - whole);
    }
    tended = 0;
    if (age == 28 || age == 33) {
      news.add(Say(age == 28 ? '届いたはずの球に、半歩届かなかった。' : 'サーブの音が、去年より少し軽い。',
          age == 28 ? 'A ball you used to reach was half a step away.' : 'Your serve sounds a little lighter than last year.'));
    }
  }

  void _photo(Snap kind, Say text, [String? who]) => moments.add(Photo(kind, age, slot, months[slot].$2.indexOf(run!.event), text, who: who));

  // ---- 人 ----


  /// 1回ごとに払う、コーチとトレーナーの給料。
  int get staff => coach.salary + trainer.salary;
  Say get trainerName => Say(trainer.label.ja.split('・').first, trainer.label.en.split(' ').first);
  static const gust = Say('グスト', 'Gust');

  /// 3D の体の名前（`main.js` の FOLK）。
  String bodyOf(Who w) => switch (w) { Who.coach => junior ? const {null: 'gust', Way.school: 'kosaka', Way.academy: 'viktor'}[way]! : coach.name, Who.noa => 'noa', Who.trainer when junior => way == Way.academy ? 'sasha' : 'chihiro', Who.trainer => trainer == Trainer.halvard ? 'trainer2' : 'trainer', Who.mother => 'mother', Who.elder || Who.aki || Who.claire || Who.frida => w.name };

  Say nameOf(Who w) => switch (w) {
        Who.coach when junior => switch (way) { null => gust, Way.school => const Say('香坂先生', 'Ms. Kosaka'), Way.academy => const Say('ヴィクトル', 'Viktor') },
        Who.trainer when junior && way != null => way == Way.school ? const Say('千尋', 'Chihiro') : const Say('サーシャ', 'Sasha'),
        Who.coach => Say(coach.label.ja.split('・').first, coach.label.en.split(' ').first),
        Who.noa => const Say('ノア', 'Noa'),
        Who.mother => const Say('母', 'Mom'),
        Who.elder => Coach.elder.label,
        Who.trainer => trainerName,
        Who.aki || Who.claire || Who.frida => heartName(w, me, generation),
      };

  /// 場面の文。`{n}` は話している人、`{kid}` は子の名前になる。
  String voice(Who w, Say t) {
    final n = nameOf(w);
    return tr(t.ja.replaceAll('{n}', n.ja).replaceAll('{kid}', kid?.name.ja ?? ''), t.en.replaceAll('{n}', n.en).replaceAll('{kid}', kid?.name.en ?? ''));
  }

  static const familyHelp = 2000;

  /// まだ覚えていない、いまのコーチが教えられる決め技。
  Shot? get lessonLeft => [for (final a in focusOf(coach)) Shot.learnedBy(a)].where((s) => !signatures.contains(s)).firstOrNull;

  /// いまの場面に返事をする。
  void reply(Reply r) {
    final t = talk;
    if (t == null || !t.replies.contains(r)) throw StateError('話していない');
    talk = null;
    told.add(t.id);
    if (r.feel != 0) _feel(r.feel);
    switch (r.act) {
      case Act.none:
        break;
      case Act.love:
        love = t.who;
        final n = nameOf(t.who);
        album.add(Photo(Snap.love, age, months.length - 1, null, Say('25歳の冬。${n.ja}に会いに行った夜。', 'The winter you were 25. The night you went to see ${n.en}.'), who: bodyOf(t.who), base: ground));
        timeline.add((_stamp, Say('${n.ja}と生きていくと決めた', 'Chose a life with ${n.en}')));
      case Act.child:
        // 女子の主人公は絵がそろうまで外しているので、息子だけ。自分と同じ名前にはしない
        kid = Child(year + 1, false, [for (final n in me.nation.boys) if (n.ja != me.given.ja) n][roster.seed % 3]);
    }
  }

  /// 組める人。前の主人公は、コーチの道を選んでいれば、いつでも引き受けてくれる。
  List<Coach> get partners => [if (elder?.after == After.coach) Coach.elder, for (final c in const [Coach.mira, Coach.dante, Coach.yuna, Coach.alone]) c];

  void _checkDeal() {
    final d = deal!;
    if (rank <= d.target) {
      deal = null;
      noOffer = now + 2;
      offeredAt = rank;
      _earn(dealBonus);
      news.add(Say('メーカーの目標を達成。契約金 \$$dealBonus が入った。', 'You hit the sponsor target. Bonus: \$$dealBonus.'));
    } else if (now >= d.until) {
      deal = null;
      noOffer = now + 3;
      _feel(-.5);
      news.add(const Say('目標に届かず、メーカーとの契約が終わった。', 'You missed the target and the sponsor walked away.'));
    }
  }

  Story? _tellStory() {
    if (out > 0) return null;
    if (hitWall && stuck != null) {
      hitWall = false;
      return Story.wall;
    }
    if (junior) return schooled && grade < 30 && grounded == 0 ? Story.school : null;
    if (deal == null && now >= noOffer && slot < calendar.length - 1 && offeredAt - rank >= 35) {
      offeredAt = rank;
      return Story.sponsor;
    }
    if (money < 900 && !_told.contains(Story.familyMoney)) return _tell(Story.familyMoney);
    if (firstLosses >= 2 && !_told.contains(Story.familyLosing)) return _tell(Story.familyLosing);
    if (now < 2) return null;
    final next = [Story.gift, if (base == 0) Story.club, if (base > 0) Story.kids, if (base == 1) Story.own]
        .where((s) => money >= s.cost + spare && !bought.contains(s) && !offered.contains(s))
        .firstOrNull;
    if (next != null) offered.add(next);
    return next;
  }

  /// お金の使い道の話は、払ったあともこれだけ残るときに来る。
  static const spare = 5000;

  // ---- 住まい。お金の使い道で、強さには効かない ----

  /// 住んでいる家と、持っている家。
  House house = House.room;
  Set<House> houses = {House.room};

  /// 置き場所（[Spot]）ごとの、いま置いてある家具と、買った家具（`sofa1`）。
  List<int> set = List.filled(Spot.values.length, 0);
  Set<String> owned = {};

  /// 見たことのある暮らしの一瞬と、この回に見えているもの。
  Set<String> lifeSeen = {};
  String? lifeId;
  int? lifeAt;

  /// 大切な人と、一緒に暮らしている。
  bool get together => love != null && year >= 8;

  bool holds(House h) => h == House.hers ? together : houses.contains(h);
  bool has(Spot p, int i) => i == 0 || owned.contains('${p.name}$i');

  /// 払うと、次の遠征が心細くなるか。
  bool tight(int cost) => money - cost < spare;

  void moveTo(House h) {
    if (junior || !holds(h) && (h == House.hers || money < h.cost)) throw StateError('まだ住めない: $h');
    if (!holds(h)) {
      _pay(h.cost);
      houses.add(h);
      timeline.add((_stamp, Say('「${h.label.ja}」に引っ越した', 'Moved into a new home: ${h.label.en}')));
    }
    house = h;
  }

  void place(Spot p, int i) {
    final cost = p.goods[i].cost;
    if (junior || !has(p, i) && money < cost) throw StateError('まだ買えない: ${p.name}$i');
    if (!has(p, i)) {
      _pay(cost);
      owned.add('${p.name}$i');
    }
    set[p.index] = i;
  }

  /// 趣味ごとの、家に帰った日の数。続けるほど、見える一瞬が変わる。
  List<int> hobbyDays = List.filled(Spot.hobby.goods.length, 0);

  /// いまの趣味の腕前。0〜2。
  int get hobbyStep => switch (hobbyDays[set[Spot.hobby.index]]) { >= 12 => 2, >= 5 => 1, _ => 0 };

  Car? car;
  Set<Car> cars = {};

  void drive(Car c) {
    if (junior || !cars.contains(c) && (c == Car.prize || money < c.cost)) throw StateError('まだ乗れない: $c');
    if (cars.add(c)) _pay(c.cost);
    car = c;
  }

  /// 思い出の棚。もらった順。
  Set<Keep> keeps = {};

  /// 本で選んだ「できること」と、買った本。お金で買えるのは覚える順と向きだけで、数は変わらない。
  Set<Skill> library = {}, reading = {};

  /// 本の値段。2段目は高い。
  static int bookCost(Skill k) => k.step == 1 ? 2500 : 18000;

  /// 次に覚えるものを、2つのうちから選ぶ。コーチの教え方のままなら、本は要らない。
  void study(Skill k) {
    final step = _stepOf(k.ability), plain = _taught(k.ability, step);
    if (junior || step > 1 || k.step != step + 1) throw StateError('いまは覚えられない: $k');
    if (k != plain && !library.contains(k)) {
      if (money < bookCost(k)) throw StateError('本が買えない: $k');
      _pay(bookCost(k));
      library.add(k);
    }
    reading.removeWhere((r) => r.ability == k.ability);
    if (k != plain) reading.add(k);
  }

  /// 次に覚えられる2つ。もう2段とも覚えていれば空。
  List<Skill> choicesOf(Ability a) => _stepOf(a) > 1 ? const [] : [for (final b in [true, false]) Skill.of(a, _stepOf(a) + 1, bold: b)];
  Skill? nextOf(Ability a) => _stepOf(a) > 1 ? null : _nextSkill(a, _stepOf(a));

  /// 特訓の旅。その技は、能力が足りなくても特訓を始められる（[taught]）。旅は年に1度。
  int? questYear;
  static const questCost = 400000;

  bool canQuest(Ability a) => !junior && questYear != year && !taught.contains(Shot.learnedBy(a)) && !signatures.contains(Shot.learnedBy(a));

  void journey(Ability a) {
    if (!canQuest(a) || money < questCost) throw StateError('まだ旅に出られない: $a');
    _pay(questCost);
    taught.add(Shot.learnedBy(a));
    questYear = year;
    timeline.add((_stamp, Say('特訓の旅で「${Shot.learnedBy(a).label.ja}」の手ほどきを受けた', 'Trained with a master: ${Shot.learnedBy(a).label.en}')));
  }

  /// 建てた記念館。
  Museum? museum;

  void build(Museum m) {
    if (!m.openTo(this) || (museum?.index ?? -1) >= m.index || money < m.cost) throw StateError('まだ建てられない: $m');
    _pay(m.cost);
    museum = m;
    timeline.add((_stamp, Say('${m.label.ja}を建てた', 'Built ${m.label.en.replaceFirst('The', 'the')}')));
  }

  /// 優勝の副賞と、その町の土産。
  void _prizes(Event e) {
    keeps.add(e.trait == Trait.indoor ? Keep.snow : switch (e.surface) { Surface.clay => Keep.clay, Surface.grass => Keep.grass, _ => Keep.hard });
    if (e.tier.index >= Tier.t500.index && cars.add(Car.prize)) {
      car ??= Car.prize;
      news.add(const Say('優勝の副賞で、車をもらった。家の車庫に入れてある。', 'You won a car along with the title. It\'s in your garage at home.'));
    }
  }

  /// 子の誕生日の、手作りの物。
  void _handmade() {
    for (final (years, k) in const [(5, Keep.medal), (8, Keep.racket), (11, Keep.letter)]) {
      if (kid != null && kidAge >= years && keeps.add(k)) news.add(Say('${kid!.name.ja}が、${k.label.ja}をくれた。家の棚に飾ってある。', '${kid!.name.en} gave you ${k.label.en.replaceFirst('A ', 'a ')}. It\'s on the shelf at home.'));
    }
  }

  /// 家に帰る。いま見えている一瞬を、見たことにする。
  Life comeHome() {
    final l = lifeOf(this);
    if (lifeAt != now) hobbyDays[set[Spot.hobby.index]]++;
    lifeId = l.id;
    lifeAt = now;
    lifeSeen.add(l.id);
    return l;
  }

  /// 家族の話は1年に1度ずつ。年表に残るので、そこから分かる。
  Set<Story> get _told => {
        for (final s in Story.values)
          if (timeline.any((t) => t.$1 >= year * calendar.length && t.$2.ja == s.title.ja)) s,
      };

  Story _tell(Story s) {
    timeline.add((_stamp, s.title));
    return s;
  }

  // ---- 小さな道具 ----

  /// 初めてなら場面と年表に入れて true。
  bool _first(First f, Say event, [Say foe = const Say('', ''), String? who]) {
    if (!firsts.add(f)) return false;
    cards.add(Chapter(f.title, fill(f.text, event, foe), fill(f.headline, event, foe, age)));
    _photo(Snap.of(f), _caption(f, event, foe), who);
    timeline.add((_stamp, f == First.champion ? Say('${f.title.ja}（${event.ja}）', '${f.title.en} (${event.en})') : f.title));
    return true;
  }

  static Say _caption(First f, Say event, Say foe) => fill(
      switch (f) {
        First.win => const Say('{e}。プロになって、初めて勝った日。', 'The {e}. Your first win as a pro.'),
        First.champion => const Say('{e}。初めての優勝。', 'The {e}. Your first title.'),
        First.rival => const Say('{e}で、ノアに初めて勝った。', 'At the {e}, you beat Noa for the first time.'),
        First.tour => const Say('{e}。初めてのツアー大会。', 'The {e}. Your first tour event.'),
        First.slam => const Say('{e}。初めての4大大会。', 'The {e}. Your first grand slam.'),
        First.slamWin => const Say('{e}。4大大会での、初めての勝利。', 'The {e}. Your first grand slam win.'),
        First.comeback => const Say('長い休みのあと、{e}でもう一度コートに立った。', 'After the long break, back on court at the {e}.'),
        First.debut => const Say('{e}。生まれて初めて、試合に勝った日。', 'The {e}. The first match you ever won.'),
        First.meet => const Say('{e}。{f}と、初めて会った日。', 'The {e}. The day you met {f}.'),
        First.cup => const Say('{e}。初めてのトロフィーは、片手で持てた。', 'The {e}. Your first trophy fit in one hand.'),
        First.summer => const Say('{e}。3人で、全国への切符をつかんだ日。', 'The {e}. The day the three of you earned your place at nationals.'),
        First.crew => const Say('{e}。3人で、いちばん長く笑った日。', 'The {e}. The day the three of you laughed the longest.'),
        First.center => const Say('朝いちばんの第1コート。名札は、まだ新しいままだった。', 'Court One, first thing in the morning. The name tag was still brand new.'),
        First.slamJr => const Say('{e}。初めての、ジュニアの4大大会。', 'The {e}. Your first junior grand slam.'),
        First.lastRival => const Say('{e}。{f}との、最後の対戦。', 'The {e}. The last time you faced {f}.'),
        First.beyond => const Say('{e}。{elder}の記録を超えた日。', 'The {e}. The day you passed {elder}.'),
        First.nation => const Say('{e}。初めての全国。', 'The {e}. Your first nationals.'),
        First.journey => const Say('{f}と、初めて一緒に回った{e}。', 'The {e}, your first trip with {f}.'),
      },
      event,
      foe);

  void _goalDone() {
    if (goalMet) return;
    goalMet = true;
    final reward = mission == null ? goal.reward : 5000;
    _earn(reward);
    news.add(Say('今年の目標「${goalLabel.ja}」を達成。強化費 \$$reward が出た。', 'Goal reached: ${goalLabel.en}. You receive \$$reward.'));
    timeline.add((_stamp, Say('目標を達成：${goalLabel.ja}', 'Goal reached: ${goalLabel.en}')));
  }

  void _feel(double by) => form = (form + by).clamp(-2, 2).toDouble();

  void _grow(Ability a, int by) => abilities[a.index] = min(99, abilities[a.index] + by);

  void _tire(double by) => fatigue = (fatigue + by).clamp(0, 100).toDouble();

  void _pay(int by) {
    if (junior) return;
    final paid = min(by, money);
    money -= paid;
    spent += paid;
  }

  void _earn(int by) {
    if (junior) return;
    money += by;
    earned += by;
  }

  /// 組み立てごとの、積んだ練習。[schemeAt] で試合に使え、[polishAt] で得意になる。始めの値は、全部使えるところから。
  final Map<Scheme, int> craft = {for (final s in Scheme.values) s: schemeAt};
  static const schemeAt = 4, polishAt = 60;
  bool knows(Scheme s) => craft[s]! >= schemeAt;
  bool polished(Scheme s) => craft[s]! >= polishAt;
  List<Scheme> get _open => [for (final s in Scheme.values) if (knows(s)) s];

  /// 覚えるまで、または磨き上がるまでの近さ。0〜1。
  double craftNear(Scheme s) => knows(s) ? min(1, (craft[s]! - schemeAt) / (polishAt - schemeAt)) : craft[s]! / schemeAt;

  /// 続ければ、もうすぐ何かを覚える練習と、覚えるもの。無ければ null。
  (Practice, Say)? get close {
    (Practice, Say)? best;
    var top = .7;
    void look(Practice p, double near, Say what) {
      if (near >= top) (best, top) = ((p, what), near + 1e-9);
    }

    for (final p in Practice.values) {
      // 練習の画面で「次は」と出るものと同じ
      if (p.abilities.where((a) => targetOf(a) != null).firstOrNull case final a?) look(p, nearOf(a), targetOf(a)!);
      if (p.scheme case final c? when !polished(c)) look(p, craftNear(c), c.label);
    }
    return best;
  }

  /// その練習で身につく組み立て。課題の練習は、直す能力しだい。
  Scheme? schemeOf(Practice p) => p == Practice.flaw && flaw != null ? Practice.values.firstWhere((q) => q.abilities.contains(flaw)).scheme : p.scheme;

  void _craft(Scheme s, int by, [Lesson? l]) {
    final knew = knows(s), shone = polished(s);
    craft[s] = min(polishAt, craft[s]! + by);
    if (knows(s) == knew && polished(s) == shone) return;
    if (wanted case (final foe, _) when _open.any(foe.beaters.contains)) wanted = null;
    l
      ?..scheme = s
      ..mastered = knew;
    if (l == null) news.add(Say('組み立て「${s.label.ja}」が得意になった。', 'You have mastered a game plan: ${s.label.en}.'));
    timeline.add((_stamp, knew ? Say('組み立て「${s.label.ja}」が得意になった', 'Mastered a game plan: ${s.label.en}') : Say('組み立て「${s.label.ja}」を覚えた', 'Learned a game plan: ${s.label.en}')));
  }

  void _leanTo(Style s, int by) {
    lean[s] = lean[s]! + by;
    // 少し上回っただけで行ったり来たりしないよう、差がついてから変わる
    if (s != style && lean[s]! > lean[style]! + 5) {
      style = s;
      changedTo = s;
      final shot = Shot.specialOf(s);
      signatures = [shot, ...signatures.where((x) => x != shot)];
      benched.remove(shot);
      benched.addAll(signatures.where((x) => !carried.contains(x)).toList());
    }
  }
}
