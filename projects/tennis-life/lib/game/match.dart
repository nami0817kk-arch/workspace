import 'dart:math';

import '../l10n.dart';
import 'ball.dart';
import 'data.dart';
import 'people.dart';
import 'rally.dart';
import 'tactic.dart';
import 'tally.dart';

enum Side {
  me,
  foe;

  Side get other => this == me ? foe : me;
}

/// 企画書どおり、数字ではなく3段階の言葉で見せる。
enum Odds {
  good(Say('有利', 'Favored')),
  even(Say('五分', 'Even')),
  bad(Say('不利', 'Risky'));

  const Odds(this.label);
  final Say label;

  static Odds of(double percent) => percent >= 56
      ? good
      : percent >= 46
          ? even
          : bad;
}

/// 1点。勝敗は引いた時点で決まっていて、見せ終わってから [TennisMatch.settle] で得点に入れる。
class Point {
  const Point(this.server, this.advantage, this.won, this.why, this.text, this.strokes, {this.on, this.habit, this.key = false, this.went = false, this.special = false});
  final Side server;
  final bool advantage, won;
  final Why why;

  /// 何がこの点を分けたか。
  final Say text;
  final List<Stroke> strokes;

  /// 打ち合いを分けた能力（フォア・バック・ネット・足・スタミナ）。サーブで終わった点は null。
  final Ability? on;

  /// 突いた癖。
  final Habit? habit;

  /// 大事な1点か。勝負をかけたか。
  final bool key, went;

  /// 必殺技で勝負した1点。
  final bool special;
}

/// 大事な1点の前。勝負をかけるか、このままいくか、手を替えるかを選ぶ。
class Moment {
  const Moment(this.title, this.shot, {this.foe = false});

  /// 相手が必殺技を出してくる1点。
  final bool foe;
  final Say title;

  /// 勝負をかけるときの決め技。使い切っていれば null。
  final Shot? shot;
}

/// 1点の取りやすさを作るもの。試合のあとに、何点分効いたかを見せる。
enum Part { ability, skill, art, tactic, body, foe, luck }

/// 3セットの試合1つ。ラリーは操作せず、相手を読んで [my] の作戦を替える。
/// [drawPoint] と [settle] を繰り返すと1点ずつ進み、ベンチ（[bench]）と大事な1点（[moment]）で止まる。
class TennisMatch {
  TennisMatch(
    this.hero,
    this.opponent, {
    Random? random,
    double fatigue = 20,
    double foeFatigue = 20,
    this.trait,
    this.form = 0,
    this.edge = 0,
    this.flaw,
    this.exposure = 0,
    this.eye = .06,
    this.tiring = 1,
    Set<Habit> known = const {},
    List<Shot>? signatures,
    this.skills = const {},
    this.coach,
    List<Scheme>? open,
    this.polished = const {},
    this.note,
    this.novice = false,
    this.last = false,
    this.grand = false,
    this.traits = true,
    this.stages = const {},
    this.prep,
    this.focus,
    this.foeArt,
    this.foeStage = 0,
    this.foeRead = false,
    this.tall = 183,
  })  : _rng = random ?? Random(),
        known = {...known},
        signatures = signatures ?? [Shot.specialOf(hero.style)],
        open = open ?? Scheme.values,
        _fatigue = {Side.me: fatigue, Side.foe: foeFatigue} {
    _server = _rng.nextBool() ? Side.me : Side.foe;
    if (trait == Trait.home) momentum = 1;
    foePlan = _rng.nextDouble() < .7 ? opponent.usual : _any(Scheme.values);
    foeStand = opponent.habits.contains(Habit.standsBack) ? 0 : _rng.nextInt(3);
    // うわさの外れやすさ。20回のうち
    final miss = switch (coach) { Coach.mira => 1, Coach.elder => 4, Coach.alone => 10, _ => 6 };
    rumor = _rng.nextInt(20) < miss && note == null ? opponent.weak.other : opponent.weak;
    my = Tactic(scheme: this.open.first);
  }

  final Trait? trait;

  /// 主人公の背。サーブの速さに出る。
  final int tall;

  /// 調子。-2〜2。
  final double form;

  /// この大会に備えた練習の効き目。
  final double edge;

  /// 直していない課題と、それが知れ渡った度合い。
  final Ability? flaw;
  final int exposure;

  /// 1ゲームごとに相手の癖を1つ見抜く割合。
  final double eye;

  /// 疲れのたまりやすさ。
  final double tiring;

  /// 見抜いた癖。
  final Set<Habit> known;
  final List<Shot> signatures;

  /// 覚えたスキルの段（1〜3）。
  final Map<Skill, int> skills;

  /// 試合の前に話をしてくれる人。子どもの頃は町や学校の先生で、null。
  final Coach? coach;

  /// 覚えた組み立てと、その中で磨き上げたもの。
  final List<Scheme> open;
  final Set<Scheme> polished;

  /// 前に自分で戦ったときの記録。
  final Note? note;

  /// 決めたことの記録（[種類, それまでの点の数, 中身…]）。同じ種の乱数で [replay] すると、同じ試合になる。
  List<List<int>> moves = [];

  /// 決めるたびに呼ぶ。ここで保存する。
  void Function()? onMove;

  void _note(List<int> v) {
    moves.add(v);
    onMove?.call();
  }

  /// 途中まで進めた試合を、最後に決めた所まで戻す。合わない記録なら StateError。
  void replay(List<List<int>> log) {
    for (final v in log) {
      while (_points < v[1]) {
        final p = drawPoint();
        if (p == null) throw StateError('記録と合わない');
        settle(p);
      }
      if (v[0] == 0) {
        sit(Tactic(scheme: Scheme.values[v[2]], aim: Target.values[v[3]], serve: v[4], ret: v[5]));
      } else {
        if (moment == null) drawPoint();
        settle(drawKey(go: v[2] > 0, special: v[2] == 2));
      }
    }
  }

  final Player hero;
  final Opponent opponent;
  final Random _rng;
  final Map<Side, double> _fatigue;

  late Side _server;
  final List<(int, int)> sets = [];
  int myGames = 0, foeGames = 0, myPoints = 0, foePoints = 0;

  /// 勢い。正なら自分。1点ごとに薄れる。
  double momentum = 0;
  Side? winner;
  Say lastCall = const Say('試合開始。', 'Match begins.');

  /// いまの作戦。次の1点から効く。
  Tactic my = const Tactic();

  /// ベンチにいるか。[sit] で作戦を決めるまで進まない。
  bool bench = true;
  Moment? moment;

  /// 勝負をかけられる残りの回数。
  int goLeft = 2;

  /// 相手の組み立てとリターンの位置（0 後ろ〜2 前）。
  late Scheme foePlan;
  late int foeStand;

  /// 相手がふだんする組み立て。一人で回っていると、誰も教えてくれない。
  Scheme? get tip => coach == Coach.alone && note == null ? null : opponent.usual;

  /// 相手が始めに出しそうな手の全部に勝てて、いちばん自分に合う手。まだ覚えていなければ null。
  Scheme? get advice => open.where((s) => s.beats.contains(opponent.usual)).fold(null, (a, b) => a == null || fitOf(b) > fitOf(a) ? b : a);

  /// 自分で戦う、人生で最初の試合。先生が手をすすめ、決めることを減らす。
  final bool novice;

  /// 決勝か・大きな会場か。
  final bool last, grand;

  /// 決め技ごとの、必殺技の段。
  final Map<Shot, int> stages;

  /// 対策練習で備えた組み立てと、その枠の数。
  /// この大会へ向けて伸ばしてきた能力。相手の弱い所に通るなら、点が取りやすい。
  final Ability? focus;
  bool get hitsSoft => opponent.softTo(focus);
  static const focusGain = .08;

  final (Scheme, int)? prep;
  double _prepped(Scheme s) => prep?.$1 != s ? 0 : prep!.$2 > 1 ? .11 : .065;
  int stageOf(Shot s) => stages[s] ?? 0;


  /// 相手の必殺技・その段階・前に見たことがあるか。
  final Shot? foeArt;
  final int foeStage;
  final bool foeRead;

  /// 必殺技は、互いに1試合に1回。[landed] はこの試合で決めた決め技。
  bool specialUsed = false, foeShown = false;
  final List<Shot> landed = [];
  bool get canSpecial => !novice && !specialUsed && moment?.shot != null;

  /// 必殺技のあとの流れ。正なら自分に、負なら相手に、あと何点続くか。
  int surge = 0;

  /// 相手の得意・苦手な場面が効く試合か。17歳までは効かない。
  final bool traits;
  Set<Knack> get foeKnacks => traits ? opponent.knacks : const {};

  /// 得意・苦手な場面が、いま効く分。
  double _knack(Knack x, Side s) {
    final mine = _setsOf(s), theirs = _setsOf(s.other), early = sets.isEmpty && myGames + foeGames < 3;
    return switch (x) {
      Knack.tiebreak => tiebreak ? .015 : 0,
      Knack.comeback => mine < theirs ? .006 : 0,
      Knack.clay => surface == Surface.clay ? .002 : 0,
      Knack.grass => surface == Surface.grass ? .002 : 0,
      Knack.hard => surface == Surface.hard ? .002 : 0,
      Knack.finals => last ? .004 : 0,
      Knack.fastStart => early ? .01 : 0,
      Knack.slowStart => early ? -.01 : 0,
      Knack.closer => sets.length == 2 ? .006 : 0,
      Knack.fade => sets.length == 2 ? -.006 : 0,
      Knack.tight => mine > theirs ? -.006 : 0,
      Knack.stageFright => grand ? -.004 : 0,
    };
  }

  /// 場面の得意（スキルの3つ目）が、段ごとに効く分。
  late final _strong = [for (final e in skills.entries) if (e.key.knack case final x?) (x, const [0, .4, .7, 1][e.value])];
  double get _scenes {
    var v = 0.0;
    for (final (x, by) in _strong) {
      v += _knack(x, Side.me) * by;
    }
    return v;
  }

  /// [k] の打ち方が、いまの場面と作戦で出るか。
  bool cues(Skill k) {
    final serving = server == Side.me;
    return switch (k) {
      Skill.serveBold => serving && my.serve == 2,
      Skill.serveClever => serving && my.serve == 1,
      Skill.returningBold => !serving && my.ret == 2,
      Skill.returningClever => !serving && my.ret == 0,
      Skill.forehandBold => my.scheme == Scheme.attack,
      Skill.forehandClever => cover != null && my.aim == cover!.other,
      Skill.backhandBold => my.scheme == Scheme.counter,
      Skill.backhandClever => my.scheme == Scheme.mix,
      Skill.netBold => my.scheme == Scheme.net,
      Skill.netClever => foePlan == Scheme.grind,
      Skill.footworkBold => foePlan == Scheme.attack,
      Skill.footworkClever => foePlan == Scheme.net,
      Skill.staminaBold => my.scheme == Scheme.grind,
      Skill.staminaClever => foeGames > myGames,
      Skill.mentalBold => serving && moment != null,
      Skill.mentalClever => _lostInRow >= 2,
      _ => false,
    };
  }

  /// 打ち方ごとの、その場面で取った点の数。試合のあとの「コツ」のもと。
  final Map<Skill, int> tried = {};

  /// 前の1点で使った決め技。
  Shot? _spent;

  /// 聞いてきた弱い側。外れていることもあり、外れやすさはコーチで違う。
  late final Target rumor;

  /// 相手が待っている側。同じ側をねらい続けると待たれる。
  Target? cover;
  final _lean = {Target.fore: 0.0, Target.back: 0.0};

  /// 相手がいまの組み立てにしてから見た点の数と、その間に取った点。
  int _seen = 0, _took = 0;

  /// 手ごとの、打った数と取った点。
  final Map<Object, (int, int)> count = {};

  /// サーブ・エース・ミスなどの数と、相手の組み立てごとの、打った数と取った点。
  final MatchStats tally = MatchStats();
  final Map<Scheme, (int, int)> against = {};

  /// この試合で半分より多く使った組み立て。
  Scheme? get main => Scheme.values.where((s) => (count[s]?.$1 ?? 0) * 2 > _points).firstOrNull;

  /// 相手の組み立てごとの、失った点。
  final Map<Scheme, int> _hurt = {};

  /// 負けた試合で、いちばん点を失った相手の組み立てと、それに勝つために覚えたい手。もう持っていれば null。
  (Scheme, Scheme)? get missing {
    if (winner != Side.foe || _hurt.isEmpty) return null;
    final top = _hurt.keys.reduce((a, b) => _hurt[b]! > _hurt[a]! ? b : a);
    if (open.any(top.beaters.contains)) return null;
    return (top, top.beaters.reduce((a, b) => fitOf(b) > fitOf(a) ? b : a));
  }

  /// 手帳に残すこと。よく使った中で、いちばん点を取れた組み立て。
  Note? get lesson {
    final tried = [for (final s in Scheme.values) if (count[s] case (final n, final w) when n >= 8) (s, n, w)];
    return tried.isEmpty ? null : tried.reduce((a, b) => b.$3 / b.$2 > a.$3 / a.$2 ? b : a);
  }

  /// 組み立ての読みで取った点と、外して失った点。
  int readWon = 0, readLost = 0;

  /// 何が何点分効いたか。全部を足すと、取った点と半分との差になる。
  final List<double> worth = List.filled(Part.values.length, 0);

  /// スキルごとの、出た点の数と、この試合で決めた必殺技。
  final Map<Skill, int> lit = {};

  /// 能力ごとの分。サーブは相手のリターンと、リターンは相手のサーブと比べる。
  final Map<Ability, double> abilityWorth = {};

  /// 作戦の中身ごとの分。
  final Map<Say, double> plans = {};
  Shot? shown;

  /// [_chance] の中身を、この1点の分だけ [worth] に足す。計算を変えたら、ここも合わせる。
  void _weigh(Point p) {
    final foeArtNow = moment?.foe ?? false, parts = _parts();
    double of(bool skill) => parts.where((e) => (e.$1 == Why.skill) == skill).fold(0.0, (a, e) => a + e.$2) * _weight;
    double here(Player x) => (x.style.on(surface) + (trait?.on(x.style) ?? 0)) * .3;
    final v = {
      Part.ability: _power(hero, Side.me) - _power(foe, Side.foe) + _detail(),
      Part.skill: of(true) + _scenes,
      Part.art: artsOf(signatures, stages, skills) + max(surge.sign, 0) * .1 + (p.went ? _goGain(moment!.shot!) : 0) + (p.special ? 1 - _chance(go: true) : 0),
      Part.tactic: of(false) + _lift,
      Part.body: (here(hero) - here(foe) + (foeFatigue - fatigue) * .12 + form * .8 + edge * .25 - min(exposure, 4) * .7) * perLevel,
      Part.foe: -opponent.polish * perLevel - foeKnacks.fold(0.0, (v, k) => v + _knack(k, Side.foe)) + min(surge.sign, 0) * .1 - (foeArtNow ? (foeRead ? .04 : .09) : 0),
    };
    v.forEach((k, x) => worth[k.index] += x);
    for (final a in Ability.values) {
      abilityWorth[a] = (abilityWorth[a] ?? 0) + (server == Side.me ? _serving : _returning)[a.index] * (hero[a] - foe[facing(a)]) * perLevel;
    }
    for (final (why, x, _) in parts) {
      final name = switch (why) {
        Why.scheme => const Say('組み立ての読み', 'Game plan'),
        Why.fit => const Say('合う組み立て', 'Plan fit'),
        Why.prep => const Say('対策練習', 'Match prep'),
        Why.focus => const Say('弱い所への練習', 'Weak spot'),
        Why.habit => const Say('癖', 'Habits'),
        Why.serve => const Say('サーブの打ち方', 'Serve choice'),
        Why.ret => const Say('リターンの位置', 'Return position'),
        Why.skill => null,
        _ => const Say('ねらう所', 'Aim'),
      };
      if (name != null) plans[name] = (plans[name] ?? 0) + x * _weight;
    }
    worth[Part.luck.index] += (p.won ? .5 : -.5) - v.values.fold(0.0, (a, x) => a + x);
    for (final k in _cued) {
      lit[k] = (lit[k] ?? 0) + 1;
    }
    if (p.special) shown = moment!.shot;
  }

  /// 続けて使った組み立て（35点ごとに1つ）。型の寄り方と、才能の見え方に効く。
  final List<Scheme> leaned = [];
  int _points = 0;

  /// 点を落とした所。課題はここから見つかる。
  final Map<Ability, int> _lostOn = {};
  List<Ability> get lostOn => (_lostOn.keys.toList()..sort((a, b) => _lostOn[b]! - _lostOn[a]!)).take(2).toList();

  int _momentsInSet = 0, _gamesSinceMoment = 1, _lostInRow = 0;

  T _any<T>(List<T> of) => of[_rng.nextInt(of.length)];

  /// 相手の組み立て。替えてから6点見るまでは分からない。対策した形なら2点で分かる。
  Scheme? get read => _seen >= (prep?.$1 == foePlan ? 2 : 6) ? foePlan : null;

  Surface get surface => opponent.surface;
  Player get foe => opponent.player;
  bool get tiebreak => myGames == 6 && foeGames == 6;
  double get fatigue => _fatigue[Side.me]!;
  double get foeFatigue => _fatigue[Side.foe]!;

  /// タイブレークは、1本目のあと2本ずつ交代する。
  Side get server => tiebreak && ((myPoints + foePoints + 1) ~/ 2).isOdd ? _server.other : _server;

  /// サーブを打つのが左側（アドバンテージサイド）か。1点ごとに入れ替わる。
  bool get advantage => (myPoints + foePoints).isOdd;

  String get pointText {
    if (tiebreak) return '$myPoints-$foePoints';
    const names = ['0', '15', '30', '40'];
    if (myPoints >= 3 && foePoints >= 3) {
      if (myPoints == foePoints) return '40-40';
      return myPoints > foePoints ? 'A-40' : '40-A';
    }
    return '${names[myPoints]}-${names[foePoints]}';
  }

  /// 負ける1点前をしのいだ数。
  int saved = 0;

  /// 自分のサーブで取った点と、落とした点。
  int _served = 0, _broken = 0;
  bool get heldEasily => _served > (_served + _broken) * .64;

  String get scoreText => [...sets, if (winner == null) (myGames, foeGames)].map((s) => '${s.$1}-${s.$2}').join(' ');

  int _setsOf(Side s) => sets.where((e) => s == Side.me ? e.$1 > e.$2 : e.$2 > e.$1).length;

  bool _wouldWinGame(Side s) {
    final (a, b) = s == Side.me ? (myPoints + 1, foePoints) : (foePoints + 1, myPoints);
    return a >= (tiebreak ? 7 : 4) && a - b >= 2;
  }

  bool _wouldWinSet(Side s) {
    if (!_wouldWinGame(s)) return false;
    if (tiebreak) return true;
    final (a, b) = s == Side.me ? (myGames + 1, foeGames) : (foeGames + 1, myGames);
    return a >= 6 && a - b >= 2;
  }

  bool _wouldWinMatch(Side s) => _wouldWinSet(s) && _setsOf(s) == 1;

  bool get matchPoint => _wouldWinMatch(Side.me) || _wouldWinMatch(Side.foe);

  Say? _pressure() {
    if (_wouldWinMatch(Side.me)) return const Say('マッチポイント', 'Match point');
    if (_wouldWinMatch(Side.foe)) return const Say('相手のマッチポイント', 'Match point against you');
    if (_wouldWinSet(Side.me)) return const Say('セットポイント', 'Set point');
    if (_wouldWinSet(Side.foe)) return const Say('相手のセットポイント', 'Set point against you');
    if (tiebreak && myPoints + foePoints >= 6) return const Say('タイブレーク', 'Tiebreak');
    if (server == Side.foe && _wouldWinGame(Side.me)) return const Say('ブレークポイント', 'Break point');
    if (server == Side.me && _wouldWinGame(Side.foe)) return const Say('相手のブレークポイント', 'Break point against you');
    if (_lostInRow >= 4) return const Say('悪い流れを止めたい', 'Stop the slide');
    return null;
  }

  /// 1セットに2回まで。
  Say? _momentNow() {
    if (_momentsInSet >= 2) return null;
    final big = _wouldWinSet(Side.me) || _wouldWinSet(Side.foe);
    return big || _gamesSinceMoment >= 2 ? _pressure() : null;
  }

  /// 次の1点の、理由ごとの足し引き。
  List<(Why, double, Object?)> _parts() {
    final serving = server == Side.me, s = my.scheme;
    final on = _cued;
    return [
      if (s.beats.contains(foePlan)) (Why.scheme, _gain, null) else if (foePlan.beats.contains(s)) (Why.scheme, -_gain, null),
      (Why.fit, fitOf(s), null),
      if (_prepped(foePlan) case final p when p > 0) (Why.prep, p, null),
      if (hitsSoft) (Why.focus, focusGain, null),
      switch (my.aim) {
        Target.body => (Why.body, foePlan == Scheme.net || foePlan == Scheme.attack ? .012 : -.012, null),
        _ when cover == my.aim => (Why.covered, -.045, null),
        _ when cover == my.aim.other => (Why.open, .035, null),
        _ => (Why.aim, my.aim == opponent.weak ? .035 : -.035, null),
      },
      for (final h in opponent.habits)
        if (my.hits(h, serving: serving)) (Why.habit, .025, h),
      if (on.isNotEmpty) (Why.skill, on.fold(0, (n, k) => n + skills[k]!) * skillRate, on.first),
      if (serving)
        (Why.serve, const [[.035, 0.0, -.04], [0.0, 0.0, 0.0], [-.04, 0.0, .035]][foeStand][my.serve], null)
      else
        (Why.ret, const [[-.04, 0.0, .035], [-.01, .01, -.01], [.035, 0.0, -.04]][opponent.pace][my.ret], null),
    ];
  }

  static const _gain = .055;

  /// スキル1段が、出る場面で効く分。[_skillPar] は、結果だけの試合で同じくらいになる分。
  static const skillRate = .004, _skillPar = .0007;

  /// 必殺技を持つ分。相手は技を警戒して、ふだんの打ち合いでも引いてしまう。
  /// 進化の段と相性の段がいちばん高い1つ（切り札）と、始めの1つより多く覚えた数（2つまで）で決まる。1つの技に合わせて特性をそろえるほど強い。
  static const _stagePar = .003, _linkPar = .004, _artPar = .0015;
  static double artsOf(List<Shot> own, Map<Shot, int> stages, Map<Skill, int> skills) =>
      own.isEmpty ? 0 : own.map((s) => (stages[s] ?? 0) * _stagePar + s.link(skills) * _linkPar).reduce(max) + min(own.length - 1, 2) * _artPar;

  /// 自分の必殺技のあと、流れが続く点の数。
  int flowOf(Shot s) => 2 + stageOf(s) + s.link(skills);
  static double skillsOf(Map<Skill, int> skills) => skills.entries.fold(0, (n, e) => n + (e.key.knack == null ? e.value : 0)) * _skillPar;

  /// 能力の総合1つ分の、1点の取りやすさ。
  static const perLevel = .0058;

  /// 1点の中で、どの能力がどれだけものを言うか（[Ability] の順。足すと1）。自分のサーブの点と、受ける点。
  /// 8つを同じだけ伸ばしたときの効き目は、どちらの点でも [perLevel] になる。
  /// サーブとリターンは半分の点でしか効かないので、ほかの倍ほど。1試合で均すと8つがほぼ並び、どの型も損をしない。
  static const _serving = [.28, 0.0, .13, .12, .1, .12, .12, .13], _returning = [0.0, .28, .13, .12, .1, .12, .12, .13];

  /// いまの1点での、[p] の力。
  double _power(Player p, Side s) {
    final use = server == s ? _serving : _returning;
    var v = p.nerve;
    for (final (i, a) in p.abilities.indexed) {
      v += a * use[i];
    }
    return v * perLevel;
  }

  /// 自分のその能力とぶつかる、相手の能力。
  static Ability facing(Ability a) => switch (a) { Ability.serve => Ability.returning, Ability.returning => Ability.serve, _ => a };

  /// 作戦の重み。大きいほど、読めれば勝ち、外せば負ける。[_lift] は、ほどほどに読む人を五分に戻す分（狙いの練習 [focus] がたまたま当たる分は引いてある）。
  static const _weight = .52, _lift = -.0043;

  /// その組み立てが、自分の力とこのコートに合っているか。
  double fitOf(Scheme s) {
    final able = (hero[s.uses[0]] * 2 + hero[s.uses[1]]) / 3 - hero.overall;
    // 磨いた所が合う手と、相手の弱い所を突く手は少し通りやすい
    final sharp = (hero.tiltOf(s.facets[0]) * 2 + hero.tiltOf(s.facets[1])) / 3 - (opponent.tiltOf(s.tests[0]) * 2 + opponent.tiltOf(s.tests[1])) / 4;
    return (able * .002 + sharp * .0015 + s.style.on(surface) * .002 + (trait?.on(s.style) ?? 0) * .002 - (s.uses.contains(flaw) ? .01 : 0)).clamp(-.03, .03) + (polished.contains(s) ? .005 : 0);
  }

  /// 24の能力のうち、組み立て（[fitOf]）の外で効く所。いまの場面に当たるものだけ。
  double _detail() {
    final ahead = _setsOf(Side.me) > _setsOf(Side.foe) || myGames - foeGames >= 2;
    return [
          server == Side.me
              ? const [Facet.serveSecond, Facet.servePlace, Facet.servePace][my.serve]
              : const [Facet.returnBlock, Facet.returnReact, Facet.returnAttack][my.ret],
          switch (foePlan) { Scheme.attack => Facet.footSpeed, Scheme.grind => Facet.netSmash, Scheme.net => Facet.backPower, _ => Facet.footBalance },
          if (cover != null && my.aim == cover!.other) Facet.foreAngle,
          if (sets.length == 2) Facet.bodyPower,
          if (ahead) Facet.mindFocus,
          if (_lostInRow >= 2) Facet.mindReset,
          if (moment != null) ...[Facet.mindClutch, Facet.mindClutch, Facet.mindClutch],
        ].fold(0, (a, f) => a + hero.tiltOf(f)) *
        .0014;
  }

  /// 次の1点を取る割合。
  double _chance({bool go = false}) {
    final tactics = _parts().fold(0.0, (a, p) => a + p.$2);
    return (_base() + _detail() + _lift + tactics * _weight + (go ? _goGain(moment!.shot!) : 0) - (moment?.foe ?? false ? (foeRead ? .04 : .09) : 0)).clamp(.1, .9);
  }

  /// いまの組み立てから自然に出る決め技か。
  bool suits(Shot s) => my.scheme.uses.contains(s.mine);

  /// 大事な1点で打つ決め技。組み立てに合うものが先で、同じものは続けない。
  Shot? _shotNow() {
    if (goLeft == 0) return null;
    final turn = server == Side.me ? Turn.serving : Turn.receiving, fit = signatures.where((s) => s.fits(turn)).toList();
    final fresh = fit.where((s) => s != _spent);
    return fresh.where(suits).firstOrNull ?? fresh.firstOrNull ?? fit.firstOrNull;
  }

  double _goGain(Shot s) => (suits(s) ? .18 : .14) + (hero[s.mine] - foe[s.theirs] - foe.nerve).clamp(-20, 20) * .003;

  /// 大事な1点の見込み。数字では見せない。
  Odds oddsOf({required bool go}) => Odds.of(_chance(go: go) * 100);

  /// 作戦を抜きにした、1点を取る割合。
  double _base() {
    double strength(Player p, Side s) => _power(p, s) / perLevel + (p.style.on(surface) + (trait?.on(p.style) ?? 0)) * .3 - _fatigue[s]! * .12;
    final serveEdge = switch (surface) { Surface.grass => .14, Surface.hard => .115, Surface.clay => .085 };
    return .5 +
        (strength(hero, Side.me) - strength(foe, Side.foe) - opponent.polish + form * .8 + edge * .25 - min(exposure, 4) * .7) * perLevel +
        (server == Side.me ? serveEdge : -serveEdge) +
        momentum * .03 +
        surge.sign * .1 +
        artsOf(signatures, stages, skills) +
        _scenes -
        foeKnacks.fold(0.0, (v, k) => v + _knack(k, Side.foe));
  }

  /// 作戦を決めて、コートへ戻る。
  void sit(Tactic t) {
    if (!open.contains(t.scheme)) throw StateError('まだ覚えていない組み立て: ${t.scheme}');
    my = t;
    bench = false;
    if (moment case final k?) moment = Moment(k.title, _shotNow(), foe: k.foe);
    _note([0, _points, t.scheme.index, t.aim.index, t.serve, t.ret]);
  }

  /// 次の1点を決める。スコアは [settle] まで動かない。ベンチか大事な1点で止まっていれば null。
  Point? drawPoint() {
    if (winner != null || bench || moment != null) return null;
    if (_momentNow() case final title?) {
      moment = Moment(title, _shotNow(), foe: foeArt != null && !foeShown && _rng.nextDouble() < .5);
      return null;
    }
    // サーブ → 返球 → 打ち合い、の順に決める。全部を通した割合は [_chance] と同じになる
    final serving = server == Side.me, o = _opening(server), second = _rng.nextDouble() < o.miss, r = _rng.nextDouble();
    final through = second ? o.second : o.first, ace = r < through * (second ? o.ace * .2 : o.ace), heavy = !ace && r < through;
    final fault = second && !heavy && !ace && r < through + o.fault;
    final rally = second ? o.rallySecond : o.rallyFirst;
    final held = ace || heavy || !fault && _rng.nextDouble() < rally, won = held == serving;
    final on = ace || heavy || fault ? null : _decider(won, serving ? rally : 1 - rally);
    final cause = ace ? (Why.ace, 0.0, null) : fault ? (Why.fault, 0.0, null) : heavy ? (Why.heavy, 0.0, null) : _cause(won);
    final text = _textOf(cause, won);
    return Point(server, advantage, won, cause.$1, text,
        _dress(pointOf(won, serving, _rng, ace: ace, fault: fault, heavy: heavy, second: second, length: my.scheme.length + foePlan.length, winner: endingOf(text, won)),
            on: on, lob: text.ja.contains(RegExp('頭の上')), short: text.ja.contains(RegExp('短く触|前に落とし|ゆるく落とし|軽く落とされ'))),
        on: on, habit: cause.$1 == Why.habit ? cause.$3! as Habit : null);
  }

  /// サーブの側から見た、1点の始まり方。[first]・[second] はサーブだけで取る割合（エースと、返球のミス）、残りが打ち合い。
  /// サーブの能力が上がると、上がった分はサーブだけで取る点になる。
  ({double miss, double first, double second, double ace, double fault, double rallyFirst, double rallySecond}) _opening(Side s) {
    final c = _chance(), p = s == Side.me ? c : 1 - c, speed = s == Side.me ? my.serve : opponent.pace;
    final miss = (const [.27, .38, .47][speed] - ((s == Side.me ? arm : foeArm).v(Facet.servePlace) - 64) * .002).clamp(.18, .55), gap = .2 * 4 * p * (1 - p), p1 = p + gap * miss, p2 = p - gap * (1 - miss);
    final court = switch (surface) { Surface.grass => .04, Surface.hard => 0.0, Surface.clay => -.05 };
    final free = .27 + const [-.05, 0.0, .05][speed] + court + _serveEdge(s) * _serving[0] * perLevel * 2.3;
    final first = min(free * 1.25, p1 * .75).clamp(.03, .7), second = min(free * .45, p2 * .6).clamp(.01, .5);
    final fault = min(faultRate(s), (1 - p2) * .6);
    return (miss: miss, first: first, second: second, ace: aceRate(s), fault: fault, rallyFirst: (p1 - first) / (1 - first), rallySecond: ((p2 - second) / (1 - second - fault)).clamp(0, 1));
  }

  /// 打ち合いを分けた能力。作戦でよく使う所ほど多い。その所で取る割合は、[rally] にその能力の差の分だけを足したもので、
  /// ほかの能力を伸ばしても下がらない。
  Ability _decider(bool won, double rally) {
    final plan = my.scheme;
    final use = {
      Ability.forehand: .36,
      Ability.backhand: .3,
      Ability.net: plan == Scheme.net ? .3 : .06,
      Ability.footwork: .14,
      Ability.stamina: plan == Scheme.grind || foePlan == Scheme.grind ? .2 : .07,
    };
    final all = use.values.fold(0.0, (a, b) => a + b);
    final shift = {for (final a in use.keys) a: _serving[a.index] * (hero[a] - foe[a]) * perLevel / (use[a]! / all * .72)};
    final mean = use.entries.fold(0.0, (v, e) => v + e.value / all * shift[e.key]!);
    use.updateAll((a, w) {
      final p = (rally + shift[a]! - mean).clamp(.04, .96);
      return w * (won ? p : 1 - p);
    });
    var x = _rng.nextDouble() * use.values.fold(0.0, (a, b) => a + b);
    for (final MapEntry(:key, :value) in use.entries) {
      if ((x -= value) < 0) return key;
    }
    return Ability.forehand;
  }

  /// サーブの速さ・コース・背と、受ける側の反応・返す力の差。
  double _serveEdge(Side s) {
    final (by, to) = s == Side.me ? (arm, foeArm) : (foeArm, arm);
    return (by.v(Facet.servePace) * 2 + by.v(Facet.servePlace)) / 3 + (by.tall - 183) * .3 - (to.v(Facet.returnReact) + to.v(Facet.returnBlock)) / 2;
  }

  /// サーブだけで取った点のうち、エースの割合。
  double aceRate(Side s) => (const [.24, .36, .46][s == Side.me ? my.serve : opponent.pace] * exp(_serveEdge(s) / 28)).clamp(.05, .75);

  /// 2本目も外して、ダブルフォルトになる割合。2本目の確かさで減る。
  double faultRate(Side s) => const [.06, .09, .13][s == Side.me ? my.serve : opponent.pace] * exp((66 - (s == Side.me ? arm : foeArm).v(Facet.serveSecond)) / 20).clamp(.3, 2.2);

  /// 大事な1点を決める。[go] なら決め技で勝負をかける。
  Point drawKey({required bool go, bool special = false}) {
    final m = moment;
    if (m == null || go && m.shot == null || special && !(go && canSpecial)) throw StateError('大事な1点ではない');
    _note([1, _points, special ? 2 : go ? 1 : 0]);
    // 自分の必殺技は、必ず決まる（2027-01-01 ユーザー「必殺技が外れる」）
    final won = _rng.nextDouble() < _chance(go: go) || special, serving = server == Side.me;
    final cause = go ? (Why.go, 0.0, null) : _cause(won);
    return Point(server, advantage, won, cause.$1, _textOf(cause, won),
        _dress(special || m.foe
            ? artRally(go ? m.shot! : plainShot, won, _rng, serving: serving, mine: special ? stageOf(m.shot!) : null, foe: m.foe ? (foeArt!, foeStage) : null)
            : rallyOf(go ? m.shot! : plainShot, won, _rng, turn: serving ? Turn.serving : Turn.receiving), key: go ? m.shot! : plainShot),
        habit: cause.$1 == Why.habit ? cause.$3! as Habit : null, key: true, went: go, special: special);
  }

  /// 自分と相手の球質。
  late final arm = Arm(hero, tall: tall), foeArm = Arm.of(opponent);

  /// 1打ずつに、速さと回転を持たせる。[key] は選んだ打ち方、[lob]・[short] は最後の1球が高い球・短い球か。
  /// 試合の計算とは別の乱数なので、勝ち負けには触らない。
  List<Stroke> _dress(List<Stroke> list, {Shot? key, Ability? on, bool lob = false, bool short = false}) {
    final rng = Random(_points * 7919 + opponent.id * 31 + 5), chosen = key == null ? -1 : list.indexWhere((s) => s.mine && !(s.serve && !serveShots.contains(key)));
    Stroke one(int i, Stroke s) {
      final by = s.mine ? arm : foeArm, plan = s.mine ? my.scheme : foePlan, picked = i == chosen, last = i == list.length - 1;
      var push = switch (plan) { Scheme.attack => .7, Scheme.grind => -.6, _ => 0.0 } + (last && s.end == End.into ? .8 : 0);
      if (s.serve) push = ((s.mine ? my.serve : opponent.pace) - 1) * 1.0;
      final kind = s.serve
          ? i > 0 && list[i - 1].serve ? Kind.second : Kind.first
          : picked
              ? switch (key!) { Shot.drop || Shot.fingertip => Kind.drop, Shot.lob => Kind.lob, Shot.backLine || Shot.backFlash => Kind.back, _ => key.mine == Ability.backhand ? Kind.back : Kind.fore }
              : last && lob ? Kind.lob
              : last && short ? Kind.drop
              : last && s.mine && on == Ability.net ? Kind.volley
              : last && s.mine && (on == Ability.forehand || on == Ability.backhand) ? (on == Ability.forehand ? Kind.fore : Kind.back)
              : plan == Scheme.net && i >= 3 ? Kind.volley
              : rng.nextDouble() < (s.mine ? .55 : switch (my.aim) { Target.fore => .85, Target.back => .15, _ => .5 }) ? Kind.fore
              : plan == Scheme.mix && rng.nextBool() ? Kind.slice : Kind.back;
      final b = by.hit(kind, rng, push: push);
      return s.as(ball: s.art == null ? b : b.charged(s.art!, s.stage), name: s.art != null ? s.art!.arts[s.stage] : picked && !s.serve ? key!.label : null);
    }

    return [for (final (i, s) in list.indexed) one(i, s)];
  }

  /// 勝負をかけない1点で見せる打ち方。
  Shot get plainShot => server == Side.me
      ? my.serve == 2 ? Shot.bigServe : my.scheme == Scheme.net ? Shot.serveVolley : Shot.spinServe
      : my.ret == 2 ? Shot.attackReturn : my.scheme == Scheme.net ? Shot.approach : Shot.blockReturn;

  /// いちばん効いた理由。小さい理由は、ときどきしか言わない。
  (Why, double, Object?) _cause(bool won) {
    final legs = (_fatigue[Side.foe]! - fatigue) * .0015;
    var best = (Why.none, .012, null as Object?);
    for (final p in [..._parts(), (Why.legs, legs, null)]) {
      if (p.$2 > 0 != won) continue;
      // スキルの言葉が多すぎないように、少し引いて選ぶ
      final size = p.$2.abs() * (p.$1 == Why.skill ? .6 : 1) * (.5 + _rng.nextDouble());
      if (size > best.$2) best = (p.$1, size, p.$3);
    }
    return best;
  }

  /// 直前までの4点と同じ言い方は、なるべく避ける。
  final List<String> _said = [];
  Say _textOf((Why, double, Object?) c, bool won) {
    Say at(int turn) => reasonOf(c.$1, won,
        serving: server == Side.me, my: my, foe: foePlan, habit: c.$1 == Why.habit ? c.$3! as Habit : null, skill: c.$1 == Why.skill ? c.$3! as Skill : null, turn: turn);
    final from = _rng.nextInt(12);
    // スキルは1点あたりの効き目が小さく、いちばんの理由になりにくい。取った点では、磨いた段に応じて言葉にする
    final on = won && const {Why.none, Why.aim, Why.body, Why.fit, Why.legs, Why.focus}.contains(c.$1) ? _cued : const <Skill>[];
    if (on.isNotEmpty && from < skills[on[from % on.length]]!) {
      final said = skilled(on[from % on.length], from);
      if (!_said.contains(said.ja)) return _say(said);
    }
    final all = [for (var i = 0; i < 4; i++) at(from + i)];
    final text = all.reduce((a, b) => _said.lastIndexOf(b.ja) < _said.lastIndexOf(a.ja) ? b : a);
    return _say(text);
  }

  Say _say(Say text) {
    _said.add(text.ja);
    if (_said.length > 4) _said.removeAt(0);
    return text;
  }

  /// いまの場面で出る、覚えたスキル。磨いた順。
  List<Skill> get _cued => [for (final k in skills.keys) if (cues(k)) k]..sort((a, b) => skills[b]! - skills[a]!);

  /// 見せ終えた1点を得点に入れ、相手の動きの変化などを返す。
  List<Say> settle(Point p) {
    _weigh(p);
    final news = <Say>[], s = my.scheme, by = p.won ? 1 : 0;
    void tick(Object key) => count[key] = ((count[key]?.$1 ?? 0) + 1, (count[key]?.$2 ?? 0) + by);
    if (p.won) {
      for (final k in Skill.values) {
        if (cues(k)) tried[k] = (tried[k] ?? 0) + 1;
      }
    }
    if (p.why != Why.fault) {
      tick(s);
      tick(my.aim);
    }
    tick(p.server == Side.me ? ('serve', my.serve) : ('ret', my.ret));
    tally.add(p, chance: !tiebreak && _wouldWinGame(p.server.other));
    against[foePlan] = ((against[foePlan]?.$1 ?? 0) + 1, (against[foePlan]?.$2 ?? 0) + by);
    if (p.why == Why.scheme) p.won ? readWon++ : readLost++;
    if (!p.won) {
      _hurt[foePlan] = (_hurt[foePlan] ?? 0) + 1;
      final a = switch (p.why) {
        Why.fault || Why.serve => Ability.serve,
        Why.ret || Why.ace || Why.heavy => Ability.returning,
        Why.covered || Why.go => Ability.mental,
        Why.legs => Ability.stamina,
        _ => p.on ?? s.uses[_points % 2],
      };
      _lostOn[a] = (_lostOn[a] ?? 0) + 1;
    }
    if (p.habit case final h? when known.add(h)) news.add(Say('癖を見抜いた：${h.label.ja}', 'Habit spotted: ${h.label.en}'));
    void tire(Side side, double by) => _fatigue[side] = (_fatigue[side]! + by).clamp(0, 100).toDouble();
    tire(Side.me, s.mine * tiring);
    tire(Side.foe, s.theirs * (foe[Ability.stamina] < foe.mean - 4 ? 1.7 : 1));
    if (++_points % 35 == 0) leaned.add(s);
    _seen++;
    _took += by;

    for (final side in _lean.keys) {
      _lean[side] = (_lean[side]! + (my.aim == side ? 1 : -1.3)).clamp(0, 16).toDouble();
    }
    final before = cover;
    cover = _lean.keys.where((k) => _lean[k]! >= 13).firstOrNull ?? (before != null && _lean[before]! >= 6 ? before : null);
    if (cover != before) {
      news.add(cover != null
          ? Say('相手が${cover!.label.ja}側で待ち始めた', 'They started guarding the ${cover!.label.en.toLowerCase()} side')
          : Say('相手の${before!.label.ja}側の待ちが解けた', 'They stopped guarding the ${before.label.en.toLowerCase()} side'));
    }

    if (!p.key) surge -= surge.sign;
    if (p.key) {
      momentum = (p.won ? 1.0 : -1.0) * (p.went ? 1.6 : 1) + (p.won && trait == Trait.home ? .4 : 0);
      if (p.went) {
        goLeft--;
        _spent = moment?.shot;
        tire(Side.me, 3);
        if (p.won) landed.add(_spent!);
      }
      if (p.special) {
        specialUsed = true;
      }
      if (moment?.foe ?? false) {
        foeShown = true;
      }
      // 自分の必殺技は、進化するほど流れが長く続く
      if (p.special || (moment?.foe ?? false)) surge = p.special ? flowOf(_spent!) : p.won ? 2 : -2;
      moment = null;
      _momentsInSet++;
      _gamesSinceMoment = 0;
    }
    final eyes = known.length, set = sets.length;
    if (_point(p.won ? Side.me : Side.foe, keepMomentum: p.key) && winner == null) {
      if (known.length > eyes) news.add(Say('癖を見抜いた：${known.last.label.ja}', 'Habit spotted: ${known.last.label.en}'));
      final games = myGames + foeGames;
      bench = sets.length > set || games % 4 == 3;
      if (_adapt()) news.add(const Say('相手の動きが変わった', 'They changed something'));
    }
    return news;
  }

  /// うまくいっていなければ、相手も組み立てを替える。考える力のある相手ほど、こちらに強い手を当ててくる。
  bool _adapt() {
    if (_seen < 10 || _took / _seen < .52) {
      if (_seen > 24) {
        _took = _took * 12 ~/ _seen;
        _seen = 12;
      }
      return false;
    }
    final next = _rng.nextDouble() < .25 + foe[Ability.mental] / 180 ? _any([for (final s in Scheme.values) if (s.beats.contains(my.scheme)) s]) : _any(Scheme.values);
    if (!opponent.habits.contains(Habit.standsBack)) foeStand = _rng.nextInt(3);
    _took = 0;
    final changed = next != foePlan;
    // 替えていなければ、見えたものは見えたまま
    _seen = changed ? 0 : 6;
    foePlan = next;
    return changed;
  }

  /// 画面を出さずに最後まで進める。作戦はほどほどに当たったものとして、力の差だけで決める。
  void playOut() {
    moment = null;
    bench = false;
    // 自分の磨いた所が生きる手で戦う
    int top(List<Facet> of) => [for (var i = 0; i < 3; i++) i].reduce((a, b) => hero.tiltOf(of[b]) > hero.tiltOf(of[a]) ? b : a);
    my = Tactic(
        scheme: open.reduce((a, b) => fitOf(b) > fitOf(a) ? b : a),
        serve: top(const [Facet.serveSecond, Facet.servePlace, Facet.servePace]),
        ret: top(const [Facet.returnBlock, Facet.returnReact, Facet.returnAttack]));
    // 型の分は、疲れにくい粘りの型だけが勝ちすぎないようにならすもの
    final own = skillsOf(skills) +
        switch (hero.style) { Style.power => .0005, Style.grinder => -.0115, Style.net => .009, Style.allRound => .011 };
    while (winner == null) {
      _point(_rng.nextDouble() < (_base() + _detail() + (fitOf(my.scheme) + _prepped(opponent.usual) * .25 + (hitsSoft ? focusGain : 0)) * _weight + _par + own).clamp(.15, .85) ? Side.me : Side.foe);
    }
    final shots = [for (final s in Shot.values) if (!s.signature) s.mine];
    for (var i = 0; i < 2; i++) {
      final a = _any(shots);
      _lostOn[a] = (_lostOn[a] ?? 0) + 1;
    }
    for (final h in opponent.habits) {
      if (_rng.nextInt(3) == 0) known.add(h);
    }
  }

  /// 結果だけの試合が、ほどほどに読んで戦った試合と同じくらい勝てるようにする分。
  static const _par = .0145;

  /// 1点を付ける。ゲームが終わったら true。
  bool _point(Side s, {bool keepMomentum = false}) {
    final served = server;
    if (served == Side.me) s == Side.me ? _served++ : _broken++;
    if (s == Side.me && _wouldWinMatch(Side.foe)) saved++;
    s == Side.me ? myPoints++ : foePoints++;
    _lostInRow = s == Side.me ? 0 : _lostInRow + 1;
    if (!keepMomentum) momentum *= .975;
    final a = max(myPoints, foePoints), b = min(myPoints, foePoints);
    if (a < (tiebreak ? 7 : 4) || a - b < 2) return false;
    _endGame(s, served);
    return true;
  }

  void _endGame(Side s, Side served) {
    final wasTiebreak = tiebreak;
    final long = myPoints + foePoints >= 10;
    s == Side.me ? myGames++ : foeGames++;
    myPoints = foePoints = 0;
    _server = _server.other;
    _gamesSinceMoment++;
    for (final side in Side.values) {
      final stamina = side == Side.me ? hero[Ability.stamina] : foe[Ability.stamina];
      final cost = ((100 - stamina) / 45 + (long ? .8 : 0)) * (trait == Trait.heat ? 1.5 : 1) * (side == Side.me ? tiring : 1);
      _fatigue[side] = (_fatigue[side]! + cost).clamp(0, 100).toDouble();
    }
    lastCall = _call(s, held: s == served, long: long, tiebreak: wasTiebreak);
    final unknown = opponent.habits.where((h) => !known.contains(h)).firstOrNull;
    if (unknown != null && _rng.nextDouble() < eye) {
      known.add(unknown);
      lastCall = Say('見抜いた。${unknown.hint.ja}', 'You spot it. ${unknown.hint.en}');
    }

    final a = max(myGames, foeGames), b = min(myGames, foeGames);
    if (a == 7 || (a == 6 && a - b >= 2)) {
      sets.add((myGames, foeGames));
      _fatigue[Side.me] = (fatigue - hero.tiltOf(Facet.bodyRecover)).clamp(0, 100).toDouble();
      myGames = foeGames = 0;
      _momentsInSet = 0;
      _gamesSinceMoment = 2;
      if (_setsOf(s) == 2) winner = s;
      lastCall = switch ((winner, s)) {
        (Side.me, _) => const Say('試合終了。あなたの勝ち。', 'Game, set and match. You win.'),
        (Side.foe, _) => const Say('試合終了。あなたの負け。', 'Game, set and match. You lose.'),
        (_, Side.me) => const Say('セットを取った。', 'You take the set.'),
        _ => const Say('セットを落とした。', 'You drop the set.'),
      };
    }
  }

  Say _call(Side s, {required bool held, required bool long, required bool tiebreak}) {
    final pool = s == Side.me
        ? held
            ? long
                ? const [Say('何度も並ばれたが、守りきった。', 'Pushed to deuce again and again, you hold.')]
                : const [
                    Say('サーブが決まり、危なげなく取った。', 'The serve clicks. An easy hold.'),
                    Say('先に攻めて、サービスゲームを守った。', 'You strike first and hold serve.'),
                    Say('相手のリターンが浅い。落ち着いて取った。', 'Their returns land short. You hold calmly.'),
                    Say('ほとんど走らずに、取りきった。', 'You hold, and barely had to run.'),
                    Say('大事な所で、1本目が入った。', 'The first serve lands when it matters. You hold.'),
                  ]
            : const [
                Say('ブレーク。相手の足が止まった。', 'You break. Their legs have gone.'),
                Say('ブレーク成功。客席がわいた。', 'You break serve and the crowd roars.'),
                Say('深いリターンで押し込み、ブレーク。', 'Deep returns pin them back. You break.'),
                Say('ブレーク。相手がラケットを見つめている。', 'You break. They stare at their racket.'),
              ]
        : held
            ? long
                ? const [Say('あと一歩まで迫ったが、守られた。', 'So close, but they escape with the hold.')]
                : const [
                    Say('相手のサーブが速い。手が出なかった。', 'Their serve is too quick this time.'),
                    Say('相手がすんなり取った。', 'They hold with ease.'),
                    Say('打ち合いで先にミスが出た。', 'You blink first in the rallies.'),
                    Say('追いかけたが、届かなかった。', 'You chase the game but never catch it.'),
                    Say('ここは相手がうまかった。', 'Too good this time.'),
                  ]
            : const [
                Say('ブレークされた。二本目のサーブを狙われた。', 'Broken. They jumped on your second serve.'),
                Say('ミスが続き、サービスゲームを落とした。', 'Errors pile up and you drop serve.'),
                Say('ブレークされた。切り替えるしかない。', 'Broken. Nothing to do but reset.'),
              ];
    return pool[_rng.nextInt(pool.length)];
  }
}
