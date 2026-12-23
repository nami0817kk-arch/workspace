import 'dart:math';

import '../l10n.dart';
import 'data.dart';
import 'match.dart';

/// 練習。1回に1つだけ選ぶ。
enum Practice {
  serve(Say('サーブ', 'Serve'), Style.power, 8, [Ability.serve]),
  forehand(Say('フォアハンド', 'Forehand'), Style.power, 8, [Ability.forehand]),
  backhand(Say('バックハンドと返球', 'Backhand and return'), Style.allRound, 8, [Ability.backhand, Ability.returning]),
  net(Say('ネットプレー', 'Net play'), Style.net, 8, [Ability.net]),
  running(Say('走り込み', 'Running'), Style.grinder, 12, [Ability.footwork, Ability.stamina]),
  sparring(Say('試合形式', 'Practice sets'), Style.allRound, 11, [Ability.mental, Ability.returning]),
  rest(Say('休む', 'Rest'), null, -25, []);

  const Practice(this.label, this.style, this.fatigue, this.abilities);
  final Say label;

  /// 重ねると近づく型。
  final Style? style;
  final int fatigue;

  /// 伸びる能力。2つあるときは前のほうがよく伸びる。
  final List<Ability> abilities;
}

/// 大会の段階。[points] と [prizes] は本戦で勝った数（0〜優勝）の順。
enum Tier {
  challenger(Say('下部大会', 'Challenger'), [54, 57, 60, 63, 66], [], 9999, 9999, [0, 6, 14, 24, 40, 60],
      [300, 600, 1200, 2200, 4500, 8000]),
  tour(Say('ツアー大会', 'Tour event'), [62, 65, 67, 70, 73], [58, 60], 150, 420, [5, 20, 45, 80, 130, 200],
      [3000, 6000, 12000, 22000, 45000, 90000]),
  slam(Say('4大大会', 'Grand slam'), [63, 65, 68, 70, 73, 76, 79], [59, 61], 100, 260, [10, 45, 90, 180, 360, 560, 750, 1000],
      [40000, 70000, 110000, 180000, 320000, 600000, 1200000, 2500000]);

  const Tier(this.label, this.main, this.qualifying, this.mainRank, this.qualifyingRank, this.points, this.prizes);
  final Say label;

  /// 相手の強さ。本戦と予選の、1回戦から順に。
  final List<int> main, qualifying;

  /// この順位までなら本戦（予選）に出られる。
  final int mainRank, qualifyingRank;
  final List<int> points, prizes;
}

class Event {
  const Event(this.tier, this.surface, this.cost, {this.far = false, this.name});
  final Tier tier;
  final Surface surface;
  final int cost;
  final bool far;
  final Say? name;

  Say get title => name ?? tier.label;
}

const _near = 900, _far = 2200, _tour = 4800, _slam = 5500;

/// 1年の9回。どの月も「近い下部大会・遠い下部大会・大きな大会」。
const calendar = <(int, List<Event>)>[
  (1, [
    Event(Tier.challenger, Surface.hard, _near),
    Event(Tier.challenger, Surface.clay, _far, far: true),
    Event(Tier.slam, Surface.hard, _slam, far: true, name: Say('サザンスカイ・オープン', 'Southern Sky Open')),
  ]),
  (3, [
    Event(Tier.challenger, Surface.hard, _near),
    Event(Tier.challenger, Surface.clay, _far, far: true),
    Event(Tier.tour, Surface.hard, _tour, far: true),
  ]),
  (4, [
    Event(Tier.challenger, Surface.clay, _near),
    Event(Tier.challenger, Surface.grass, _far, far: true),
    Event(Tier.tour, Surface.clay, _tour, far: true),
  ]),
  (6, [
    Event(Tier.challenger, Surface.clay, _near),
    Event(Tier.challenger, Surface.hard, _far, far: true),
    Event(Tier.slam, Surface.clay, _slam, far: true, name: Say('リュミエール・オープン', 'Lumiere Open')),
  ]),
  (7, [
    Event(Tier.challenger, Surface.grass, _near),
    Event(Tier.challenger, Surface.clay, _far, far: true),
    Event(Tier.slam, Surface.grass, _slam, far: true, name: Say('グリーンフィールド選手権', 'Greenfield Championships')),
  ]),
  (8, [
    Event(Tier.challenger, Surface.hard, _near),
    Event(Tier.challenger, Surface.grass, _far, far: true),
    Event(Tier.tour, Surface.hard, _tour, far: true),
  ]),
  (9, [
    Event(Tier.challenger, Surface.hard, _near),
    Event(Tier.challenger, Surface.clay, _far, far: true),
    Event(Tier.slam, Surface.hard, _slam, far: true, name: Say('ハーバーライト・オープン', 'Harborlight Open')),
  ]),
  (10, [
    Event(Tier.challenger, Surface.hard, _near),
    Event(Tier.challenger, Surface.grass, _far, far: true),
    Event(Tier.tour, Surface.clay, _tour, far: true),
  ]),
  (11, [
    Event(Tier.challenger, Surface.clay, _near),
    Event(Tier.challenger, Surface.hard, _far, far: true),
    Event(Tier.tour, Surface.grass, _tour, far: true),
  ]),
];

/// 相手の名字。作り物だけ。男女どちらの話でも使えるよう、名は頭文字にする。
const _surnames = [
  Say('サルモラ', 'Salmora'), Say('ハルデン', 'Halden'), Say('モルヴェイン', 'Morvane'), Say('テッサーロ', 'Tessaro'),
  Say('ブランデル', 'Brandel'), Say('リンドヴァル', 'Lindvarr'), Say('オルティーガ', 'Ortiega'), Say('ケストラン', 'Kestran'),
  Say('ドレイモンド', 'Draymond'), Say('イルヴァネ', 'Ilvane'), Say('コルヴィッシュ', 'Corvish'), Say('ヴェルナック', 'Vernack'),
  Say('アシュコム', 'Ashcombe'), Say('ノルデイル', 'Nordale'), Say('ファルケッタ', 'Falchetta'), Say('ザヴェリン', 'Zaverin'),
  Say('トルミナ', 'Tolmina'), Say('ペルグレイ', 'Pelgray'), Say('ロスメア', 'Rosmere'), Say('ガルディノ', 'Gardino'),
];

const _shape = {
  Style.power: [8, -2, 9, 1, -5, -5, -4, -2],
  Style.grinder: [-8, 1, -1, 1, -13, 9, 10, 1],
  Style.net: [6, -4, -2, -6, 12, 3, -5, -4],
  Style.allRound: [0, 0, 0, 0, 0, 0, 0, 0],
};

const _foeNotes = {
  Style.power: Say('一撃が速い。走らせると乱れる。', 'Hits huge, but falters on the run.'),
  Style.grinder: Say('どこまでも拾う。前に出るのは苦手。', 'Chases everything. Uneasy at the net.'),
  Style.net: Say('すぐ前に出てくる。バックハンドは細い。', 'Rushes the net. Shaky backhand.'),
  Style.allRound: Say('穴がない。先に崩れないことが大事。', 'No weak spot. Stay patient.'),
};

const _rankTable = [(0, 900), (50, 600), (100, 412), (200, 270), (400, 160), (700, 100), (1100, 60), (2000, 30), (4000, 10), (8000, 1)];

/// 直近1年の点から世界の順位を出す。
int rankOf(int points) {
  for (var i = 1; i < _rankTable.length; i++) {
    final (p1, r1) = _rankTable[i];
    if (points > p1) continue;
    final (p0, r0) = _rankTable[i - 1];
    return (r0 + (r1 - r0) * (points - p0) / (p1 - p0)).round();
  }
  return 1;
}

/// 終わった1試合。
class Played {
  Played(this.round, this.foe, this.won, this.score, {required this.auto});
  Played.fromJson(Map<String, dynamic> j)
      : round = _say(j['round']),
        foe = _say(j['foe']),
        won = j['won'] as bool,
        score = j['score'] as String,
        auto = j['auto'] as bool;
  final Say round, foe;
  final bool won, auto;
  final String score;

  Map<String, dynamic> toJson() => {'round': [round.ja, round.en], 'foe': [foe.ja, foe.en], 'won': won, 'score': score, 'auto': auto};
}

Say _say(dynamic v) => Say((v as List)[0] as String, v[1] as String);

/// 出ている大会。
class Run {
  Run(this.event, this.seed, {required this.qualifying, this.round = 0, List<Played>? played}) : played = played ?? [];
  final Event event;

  /// 相手はこの数から決まる。開き直しても同じ相手になる。
  final int seed;
  final bool qualifying;

  /// 次の試合。予選から数える。
  int round;
  final List<Played> played;

  int get _qualifiers => qualifying ? event.tier.qualifying.length : 0;
  int get rounds => _qualifiers + event.tier.main.length;
  int get mainWins => max(0, round - _qualifiers);
  bool get champion => round == rounds;
  bool get over => champion || (played.isNotEmpty && !played.last.won);
  bool get missedMain => over && !champion && round < _qualifiers;

  int get points => missedMain ? 0 : event.tier.points[mainWins];
  int get prize => missedMain ? 800 : event.tier.prizes[mainWins];

  Say roundName(int r) {
    if (r < _qualifiers) return Say('予選${r + 1}回戦', 'Qualifying round ${r + 1}');
    return switch (rounds - r) {
      1 => const Say('決勝', 'Final'),
      2 => const Say('準決勝', 'Semifinal'),
      3 => const Say('準々決勝', 'Quarterfinal'),
      _ => Say('${r - _qualifiers + 1}回戦', 'Round ${r - _qualifiers + 1}'),
    };
  }

  Opponent get opponent {
    final rng = Random(seed + round * 7919);
    final target = [...event.tier.qualifying.take(_qualifiers), ...event.tier.main][round] + rng.nextInt(5) - 2;
    final style = Style.values[rng.nextInt(Style.values.length)];
    // 1つの大会で同じ名字に当たらないよう、回戦ごとにずらす
    final last = _surnames[(seed + round * 7) % _surnames.length];
    final initial = String.fromCharCode(65 + rng.nextInt(26));
    return Opponent(
      Player(Say('$initial・${last.ja}', '$initial. ${last.en}'), style, [for (final d in _shape[style]!) (target + d).clamp(1, 99)]),
      event.surface,
      Say('${event.title.ja} ${roundName(round).ja}', '${event.title.en} ${roundName(round).en}'),
      _foeNotes[style]!,
    );
  }
}

class Gain {
  Gain(this.ability, this.amount);
  final Ability ability;
  final int amount;
}

/// プロ1年目。画面を持たない。
///
/// [run] が null なら練習と大会を選ぶ番（[plan]）。入っていれば大会の途中で、
/// [play]／[skip] で試合を進め、終わったら [leave] で次の月へ。
class Season {
  Season(Player hero, {Random? random})
      : _rng = random ?? Random(),
        style = hero.style,
        abilities = [...hero.abilities] {
    lean[hero.style] = 12;
  }

  Season.fromJson(Map<String, dynamic> j, {Random? random})
      : _rng = random ?? Random(),
        style = Style.values.byName(j['style'] as String),
        abilities = _ints(j['abilities']),
        slot = j['slot'] as int,
        fatigue = (j['fatigue'] as num).toDouble(),
        money = j['money'] as int,
        injured = j['injured'] as bool,
        wins = j['wins'] as int,
        losses = j['losses'] as int,
        titles = j['titles'] as int,
        earned = j['earned'] as int,
        spent = j['spent'] as int,
        rankBefore = j['rankBefore'] as int {
    points.setAll(0, _ints(j['points']));
    for (final (i, v) in _ints(j['lean']).indexed) {
      lean[Style.values[i]] = v;
    }
    final r = j['run'] as Map<String, dynamic>?;
    if (r != null) {
      run = Run(calendar[slot].$2[r['event'] as int], r['seed'] as int,
          qualifying: r['qualifying'] as bool,
          round: r['round'] as int,
          played: [for (final p in r['played'] as List) Played.fromJson(p as Map<String, dynamic>)]);
    }
  }

  static List<int> _ints(dynamic v) => (v as List).cast<int>().toList();

  Map<String, dynamic> toJson() => {
        'style': style.name,
        'abilities': abilities,
        'slot': slot,
        'fatigue': fatigue,
        'money': money,
        'injured': injured,
        'wins': wins,
        'losses': losses,
        'titles': titles,
        'earned': earned,
        'spent': spent,
        'rankBefore': rankBefore,
        'points': points,
        'lean': [for (final s in Style.values) lean[s]],
        if (run case final r?)
          'run': {
            'event': events.indexOf(r.event),
            'seed': r.seed,
            'qualifying': r.qualifying,
            'round': r.round,
            'played': [for (final p in r.played) p.toJson()],
          },
      };

  final Random _rng;
  Style style;
  final List<int> abilities;

  /// 型ごとの、練習と打ち方のたまり具合。
  final Map<Style, int> lean = {for (final s in Style.values) s: 0};

  int slot = 0;
  double fatigue = 15;
  int money = 6000;
  bool injured = false;
  Run? run;

  /// 月ごとの点。始めはジュニア時代の点で、その月が来ると入れ替わる。
  final List<int> points = [10, 14, 6, 12, 8, 14, 12, 14, 10];
  int wins = 0, losses = 0, titles = 0, earned = 0, spent = 0;

  /// 直前の予定を決めたときの順位。
  int rankBefore = startRank;

  /// 直前の練習で伸びた能力。
  List<Gain> gains = [];

  /// 型が変わった直後だけ入る。
  Style? changedTo;

  static const startRank = 412, living = 500, jobPay = 1600;

  bool get finished => slot >= calendar.length;
  int get month => calendar[slot].$1;
  List<Event> get events => calendar[slot].$2;
  int get rank => rankOf(points.fold(0, (a, b) => a + b));
  Player get hero => Player(const Say('あなた', 'You'), style, abilities);

  bool canPay(Event e) => money >= e.cost;
  bool canEnter(Event e) => rank <= e.tier.qualifyingRank;
  bool inMain(Event e) => rank <= e.tier.mainRank;

  /// 疲れていると身につかない。
  bool get tooTired => fatigue >= 60;

  int gainOf(Ability a, {bool second = false}) {
    final v = abilities[a.index];
    final base = v < 60 ? 4 : v < 75 ? 3 : 2;
    return max(0, base - (second ? 1 : 0) - (tooTired ? 1 : 0));
  }

  /// 練習をして、大会へ向かう。[event] が null なら練習相手の仕事をして稼ぐ。
  void plan(Practice practice, Event? event) {
    if (run != null || finished) throw StateError('今は予定を決められない');
    if (injured && (practice != Practice.rest || event != null)) throw StateError('けがで動けない');
    if (event != null && (!canPay(event) || !canEnter(event))) throw StateError('出られない大会');
    changedTo = null;
    rankBefore = rank;
    gains = [
      for (final (i, a) in practice.abilities.indexed)
        if (gainOf(a, second: i > 0) case final g when g > 0) Gain(a, g),
    ];
    for (final g in gains) {
      abilities[g.ability.index] = min(99, abilities[g.ability.index] + g.amount);
    }
    if (practice.style case final s?) _leanTo(s, 3);
    _tire(practice.fatigue.toDouble());
    _pay(living);
    if (event != null) {
      _pay(event.cost);
      run = Run(event, _rng.nextInt(1 << 30), qualifying: !inMain(event));
      _autoRounds();
      return;
    }
    if (!injured) _earn(jobPay);
    injured = false;
    points[slot] = 0;
    _next();
  }

  /// 次の試合を自分で戦うか。はっきり格下の相手は結果だけにする。
  bool get _worthPlaying {
    final r = run!;
    final left = r.rounds - r.round;
    return left <= 2 || r.opponent.player.overall > hero.overall - 4;
  }

  /// 少しの疲れは試合に響かない。響くと、休み続けるのが一番良い手になってしまう。
  static const freshLine = 40;
  double get _matchFatigue => 20 + max(0, fatigue - freshLine);

  TennisMatch newMatch() => TennisMatch(hero, run!.opponent, random: _rng, fatigue: _matchFatigue);

  void _autoRounds() {
    while (!run!.over && !_worthPlaying) {
      _record(newMatch()..playOut(), auto: true);
    }
  }

  /// 自分で戦った試合の結果を入れる。
  void play(TennisMatch m) {
    if (m.winner == null || run == null || run!.over) throw StateError('終わっていない試合');
    for (final d in m.decisions) {
      _leanTo(d.choice.shot.style, 1);
    }
    _record(m, auto: false);
    _autoRounds();
  }

  void skip() {
    _record(newMatch()..playOut(), auto: true);
    _autoRounds();
  }

  void _record(TennisMatch m, {required bool auto}) {
    final r = run!, won = m.winner == Side.me;
    r.played.add(Played(r.roundName(r.round), m.foe.name, won, m.scoreText, auto: auto));
    // 試合の疲れの多くは翌日までに抜ける
    _tire((m.fatigue - _matchFatigue) * .2);
    if (won) {
      wins++;
      r.round++;
    } else {
      losses++;
    }
    if (!r.over) return;
    if (r.champion) titles++;
    points[slot] = r.points;
    _earn(r.prize);
    injured = _rng.nextDouble() < injuryRisk;
  }

  /// 大会のあとにけがをする割合。
  double get injuryRisk => max(0, (fatigue - 55) / 90);

  /// 大会を終えて次の月へ。
  void leave() {
    if (run == null || !run!.over) throw StateError('大会が終わっていない');
    run = null;
    _next();
  }

  void _next() {
    slot++;
    _tire(-15);
  }

  void _tire(double by) => fatigue = (fatigue + by).clamp(0, 100).toDouble();

  void _pay(int by) {
    final paid = min(by, money);
    money -= paid;
    spent += paid;
  }

  void _earn(int by) {
    money += by;
    earned += by;
  }

  void _leanTo(Style s, int by) {
    lean[s] = lean[s]! + by;
    // 少し上回っただけで行ったり来たりしないよう、差がついてから変わる
    if (s != style && lean[s]! > lean[style]! + 5) {
      style = s;
      changedTo = s;
    }
  }
}
