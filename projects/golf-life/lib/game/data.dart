import 'dart:math';

import '../text.dart';
import 'scenes.dart';

/// 12個の能力。順番は [abilityLabels] と同じ。
enum Ability {
  driveDistance,
  driveAccuracy,
  wood,
  longIron,
  midIron,
  shortIron,
  wedge,
  bunker,
  rough,
  longPutt,
  shortPutt,
  mental;

  String get label => abilityLabels[index];
}

/// 12個の能力を、クラブの言葉で5つにまとめたもの。
enum Club {
  driver([Ability.driveDistance, Ability.driveAccuracy, Ability.wood]),
  iron([Ability.longIron, Ability.midIron, Ability.shortIron]),
  wedge([Ability.wedge, Ability.bunker, Ability.rough]),
  putter([Ability.longPutt, Ability.shortPutt]),
  mental([Ability.mental]);

  const Club(this.abilities);
  final List<Ability> abilities;
  String get label => clubTexts[index].$1;
  String get note => clubTexts[index].$2;
  static Club of(Ability a) => values.firstWhere((c) => c.abilities.contains(a));
}

/// 力の段。0がF（40未満）で、10ごとに E・D・C・B・A、90からが S。画面に出る数字で決める。
/// 物差しは一生変えない。舞台に合わせて上げると、伸びているのに段が下がる。
int gradeOf(num value) => (value.round() ~/ 10 - 3).clamp(0, 6);

/// 体つき。
enum Build {
  slim,
  normal,
  solid;

  String get label => buildTexts[index];
}

/// 生まれつきの球筋。図の、どちら側の池や林が怖いかが変わる。
enum Shape {
  fade,
  draw,
  low,
  high,
  straight;

  String get label => shapeTexts[index].$1;
  String get note => shapeTexts[index].$2;
}

/// 性格。重圧の受け方が変わる。
enum Nature {
  fighter,
  calm,
  thinker,
  sunny,
  bold,
  careful,
  moody,
  stubborn;

  String get label => natureTexts[index].$1;
  String get note => natureTexts[index].$2;
}

/// 隠れた素質。高校1年は気づくきっかけまで。試合で何度も効くと、その人だけの特性になる。
enum Talent { wind, clutch, touch, power, narrow, pin, sand, grass, focus, chased }

/// 生まれた家。お金と、子どものころの出来事が変わる。
enum Home {
  rich,
  normal,
  range;

  String get label => homeTexts[index].$1;
  String get note => homeTexts[index].$2;
}

/// 袋をかついでくれる相棒。得意な読みが違う。
enum Caddie {
  wind,
  green;

  String get name => caddieNames[index].$1;
  String get note => caddieNames[index].$2;
  String get art => const ['koharu', 'daichi'][index];
}

/// 相手の顔の絵。[rivalNames] と同じ順。
const rivalArts = ['rival', 'amano', 'kurose'];

/// [partnerNames] と同じ順。
const partnerArts = ['minori', 'naoto'];

/// 芯（人生を変えた経験と、生まれ持った素質）は3つまで。ほかは、戦歴・打てる球・人との関係として別に持つ。
enum TraitSource {
  deeds(4),
  practice(6),
  people(6),
  talent(9),
  life(9);

  const TraitSource(this.power);

  /// 効くときに、成功しやすさへ足す分。
  final int power;
}

enum Trait {
  windproof(TraitSource.deeds),
  comeback(TraitSource.deeds),
  holdLead(TraitSource.deeds),
  recovery(TraitSource.deeds),
  fullSwing(TraitSource.practice),
  lowShot(TraitSource.practice),
  highStop(TraitSource.practice),
  bumpRun(TraitSource.practice),
  linePutt(TraitSource.practice),
  coachRhythm(TraitSource.people),
  fatherLine(TraitSource.people),
  rivalFire(TraitSource.people),
  easyWalk(TraitSource.people),
  windSense(TraitSource.talent),
  iceHeart(TraitSource.talent),
  quietHand(TraitSource.talent),
  bigWin(TraitSource.life),
  bigFall(TraitSource.life),
  rebirth(TraitSource.life),
  duel(TraitSource.life),
  healed(TraitSource.life),
  powerSense(TraitSource.talent),
  narrowSense(TraitSource.talent),
  pinSense(TraitSource.talent),
  sandSense(TraitSource.talent),
  grassSense(TraitSource.talent),
  focusSense(TraitSource.talent),
  chasedSense(TraitSource.talent);

  const Trait(this.source);
  final TraitSource source;
  String get label => traitTexts[index].$1;
  String get note => traitTexts[index].$2;

  /// 芯になれるものか。
  bool get isCore => source == TraitSource.talent || source == TraitSource.life;

  static Trait ofTalent(Talent t) => const [windSense, iceHeart, quietHand, powerSense, narrowSense, pinSense, sandSense, grassSense, focusSense, chasedSense][t.index];

  /// 課題を乗り越えたときに、その能力から覚えられる特性。
  static Trait forAbility(Ability a) => switch (a) {
        Ability.driveDistance || Ability.driveAccuracy || Ability.wood => fullSwing,
        Ability.longIron || Ability.midIron => lowShot,
        Ability.shortIron || Ability.wedge || Ability.bunker => highStop,
        Ability.rough => bumpRun,
        Ability.longPutt || Ability.shortPutt => linePutt,
        Ability.mental => comeback,
      };
}

/// 終わった人生から、次の人生へ渡すもの。
class Legacy {
  const Legacy({
    required this.gen,
    required this.female,
    required this.kind,
    required this.wins,
    required this.majors,
    required this.caddie,
    required this.money,
    required this.child,
    required this.traits,
    required this.line,
    this.lost = const [],
    this.duel = const [0, 0],
    this.seen = 0,
    this.misses = const [],
    this.tall = 0,
    this.tree = const [],
  });
  final int gen, wins, majors, caddie, money;

  /// 親の型。0から順に、名選手・あと一歩・プロになれず・家族を選んだ。
  final int kind;
  final bool female, child;
  final List<int> traits;

  /// 代々の記録。プロか・国内の勝ち・海外の勝ち。
  final List<List<int>> line;

  /// 勝てなかった大会の番号・そのときの順位・年。無ければ空。
  final List<int> lost;

  /// 氷室との勝ち負け。
  final List<int> duel;

  /// 家の誰かが立ったことのある舞台。1が下部、2が国内、4が海外。プロテストは、いつも。
  final int seen;

  /// 親が大事な日に外した場面［場面の番号・大会の番号・年］。
  final List<List<int>> misses;

  /// 背の高さの、生まれつきの分（[Hero.tall]）。子は少し似る。
  final int tall;

  /// 家系図。代ごとに［名字・名前・女子か・つながり（0が初代、1が子、2が弟子）・一代記の題・型・残した宿題の大会］。
  final List<List<Object>> tree;
  String get family => tree.isEmpty ? '' : tree.last[0] as String;

  /// 親から聞いて、歩き方を知っている舞台か。
  bool knows(Event e) => switch (e.tier) { EventTier.amateur => true, EventTier.lower => seen & 1 > 0, EventTier.main => seen & 2 > 0, EventTier.major => seen & 4 > 0 };

  /// 親子の宿題になる大会。プロになれなかった人なら、プロテスト。
  Event homework({required bool female}) {
    if (kind == 2) return finalTest;
    final id = lost.isNotEmpty ? lost[0] : wins == 0 ? 26 : majors == 0 ? 28 : 29;
    final slot = switch (id) { 28 || 41 => 2, 29 || 42 => 3, 27 || 40 => 1, _ => 0 };
    return events[(female ? const [39, 40, 41, 42] : const [26, 27, 28, 29])[slot]];
  }

  Home get home => money >= 10000
      ? Home.rich
      : kind == 2
          ? Home.range
          : Home.normal;

  Map<String, Object?> toJson() => {
        'n': [gen, female ? 1 : 0, kind, wins, majors, caddie, money, child ? 1 : 0],
        'traits': traits,
        'line': line,
        'lost': lost,
        'duel': duel,
        'seen': seen,
        'misses': misses,
        'tall': tall,
        'tree': tree,
      };

  factory Legacy.fromJson(Map<String, dynamic> j) {
    final n = (j['n'] as List).cast<int>();
    return Legacy(
      gen: n[0],
      female: n[1] == 1,
      kind: RangeError.checkValueInInterval(n[2], 0, 3),
      wins: n[3],
      majors: n[4],
      caddie: RangeError.checkValueInInterval(n[5], 0, 1),
      money: n[6],
      child: n[7] == 1,
      traits: [for (final i in (j['traits'] as List).cast<int>()) Trait.values[i].index],
      line: [for (final x in j['line'] as List) (x as List).cast<int>().toList()],
      lost: ((j['lost'] ?? const <int>[]) as List).cast<int>().toList(),
      duel: ((j['duel'] ?? const [0, 0]) as List).cast<int>().toList(),
      // 前の版の親は、舞台の記録が無い。プロだったなら、下部だけは知っている
      seen: (j['seen'] ?? (n[2] == 2 ? 0 : 1)) as int,
      misses: [for (final x in (j['misses'] ?? const <List<int>>[]) as List) (x as List).cast<int>().toList()],
      tall: (j['tall'] ?? 0) as int,
      // 名前の無かった版の親は、名前を空にして並べる
      tree: [
        if (j['tree'] case final List t)
          for (final x in t) [(x as List)[0] as String, x[1] as String, for (final v in x.skip(2)) v as int]
        else
          for (var i = 0; i <= n[0]; i++) ['', '', i == n[0] ? n[1] : 0, i == 0 ? 0 : 1, -1, -1, -1],
      ],
    );
  }
}

class Hero {
  Hero(this.type, this.abilities, this.shape, this.nature, this.talent, [this.home = Home.normal]);

  /// 新しく始めるときの3人。得意は型どおりで、球筋・性格・素質・家は毎回変わる。
  static List<Hero> roll(Random rng) {
    final natures = [...Nature.values]..shuffle(rng);
    final shapes = [...Shape.values]..shuffle(rng);
    final homes = [...Home.values]..shuffle(rng);
    return [
      for (final (i, a) in _starts.indexed) Hero(i, [...a], shapes[i], natures[i], Talent.values[rng.nextInt(Talent.values.length)], homes[i]).._body(rng),
    ];
  }

  /// 1人目の人生。初めての1球の選び方で、得意と性格が決まる。
  factory Hero.first(Random rng, int type, Nature nature) => Hero(
      type, [..._starts[type]], Shape.values[rng.nextInt(Shape.values.length)], nature, Talent.values[rng.nextInt(Talent.values.length)], Home.values[rng.nextInt(3)])
    .._body(rng);

  static const _starts = [
    [59, 35, 47, 47, 43, 41, 39, 37, 47, 39, 41, 41],
    [41, 51, 43, 51, 51, 49, 41, 37, 35, 39, 39, 39],
    [29, 47, 37, 35, 41, 45, 55, 51, 45, 45, 43, 43],
  ];

  static const maxTraits = 3, maxLife = 2;

  /// 名字は家で受け継ぎ、名前は代ごとに付ける。付けるまでは空。
  String family = '', given = '';
  String get fullName => given.isEmpty ? you : '$family $given';

  /// 背の高さの、生まれつきの分。0がふつうで、10ごとに6cmほど。[late] は、伸びるのが何年遅いか。
  int tall = 0, late = 0;
  Build build = Build.normal;

  void _body(Random rng) {
    tall = ((rng.nextDouble() + rng.nextDouble() + rng.nextDouble() - 1.5) * 20).round();
    late = rng.nextInt(3);
    build = Build.values[rng.nextInt(3)];
  }

  /// 前の版の途中保存には、体の記録が無い。
  void giveBody(Random rng) => _body(rng);

  static const _growth = [
    [.80, .83, .87, .915, .95, .97, .985, .995, 1.0],
    [.875, .92, .955, .98, .99, .995, 1.0, 1.0, 1.0],
  ];

  /// その年の身長（cm）。18歳で止まる。
  int height(int age) => ((female ? 160 : 172) * (1 + tall * .0035) * (age >= 18 ? 1 : _growth[female ? 1 : 0][(age - late - 10).clamp(0, 8)])).round();

  /// 体の違いを力に写す。飛ぶ人は小技に苦労し、合計は変わらない。
  void applyBody() {
    final far = (tall / 7).round().clamp(-2, 2) + (build.index - 1) * 3;
    grow(Ability.driveDistance, far);
    for (var i = 0; i < far.abs(); i++) {
      grow(const [Ability.wedge, Ability.shortPutt, Ability.bunker][i % 3], -far.sign);
    }
  }

  double club(Club c) => c.abilities.fold(0, (a, x) => a + this[x]) / c.abilities.length;

  /// 選手の型。いちばん得意なクラブの番号。差が小さければ4（全部がそろった人）。
  int get kind {
    final v = [for (final c in Club.values.take(4)) club(c)], top = v.reduce(max);
    return top - v.reduce(min) < 6 ? 4 : v.indexOf(top);
  }

  /// 型をひとことで。人生を変えた経験があれば、頭に付く。
  String get kindName {
    final k = kind, high = k == 4 ? Club.values.take(4).map(club).reduce(min) : club(Club.values[k]);
    return '${lived.isEmpty ? '' : lifeLeads[lived.last] ?? ''}${kindText(k, high >= 70)}';
  }

  final int type;
  final List<int> abilities;
  final Shape shape;
  final Nature nature;
  final Talent talent;
  Home home;

  /// この人の芯。素質1つと、人生を変えた経験2つまで。
  final List<Trait> traits = [];

  /// 打てる球・人との関係・戦歴。芯にしなかった経験も、ここに残る。
  final Set<Trait> known = {};

  /// 芯のうち、素質でないもの。古い順。
  List<Trait> get lived => [for (final t in traits) if (t != Trait.ofTalent(talent)) t];

  /// 試合で効くもの。
  Iterable<Trait> get powers => [...traits, for (final t in known) if (!t.isCore) t];
  bool has(Trait t) => traits.contains(t) || known.contains(t);

  /// 芯に加える。経験がもう2つあれば、古いほうが戦歴に回る。
  void carry(Trait t) {
    if (traits.contains(t)) return;
    if (t != Trait.ofTalent(talent) && lived.length >= maxLife) {
      final old = lived.first;
      traits.remove(old);
      known.add(old);
    }
    known.remove(t);
    traits.add(t);
  }

  /// 女子か。隣に立つ人（[parentLabels]）。親か師匠から継いだもの。始める前に決める。
  bool female = false;
  int elder = 0;
  Legacy? legacy;

  /// 何代目か。0から。
  int get gen => legacy == null ? 0 : legacy!.gen + 1;

  /// 0がふつう、1が飛ばしの時代、2が荒れた風の時代。
  int get era => gen % 3;

  /// 前の人生から継いで始める。[pupil] なら弟子。
  void inherit(Legacy l, {required bool pupil, Trait? gift}) {
    legacy = l;
    elder = pupil
        ? 2
        : l.female
            ? 1
            : 0;
    home = l.home;
    if (!pupil) {
      family = l.family;
      tall = (l.tall * .5 + tall * .87).round();
    }
    if (gift != null) gift.isCore ? traits.add(gift) : known.add(gift);
  }

  late final Map<String, String> _words = {
    if (female) ...girlWords,
    if (elder == 1) ...motherWords,
    if (elder == 2) ...masterWords,
    if (elder == 2) masterCall.$1: masterCall.$2,
    if (elder > 0) fatherName: parentLabels[elder],
    if (legacy?.caddie == 1) ...manCoachWords,
    if (legacy case final l?)
      for (final c in [coachName, for (final n in caddieGiven[0]) coachOf(n)]) c: coachOf(caddieGiven[l.gen % 3][l.caddie]),
    for (final (i, n) in rivalNames.indexed) n: '${rivalShort[i]} ${rivalGiven[female ? 1 : 0][era][i]}',
    for (final (i, n) in caddieGiven[0].indexed) n: caddieGiven[era][i],
  };
  late final _pattern = RegExp((_words.keys.toList()..sort((a, b) => b.length.compareTo(a.length))).map(RegExp.escape).join('|'));

  /// 性別・隣に立つ人・世代に合わせて、文を言い換える。画面に出す直前に通す。
  String say(String text) => text.replaceAllMapped(_pattern, (m) => _words[m[0]]!);

  static const _women = {
    'pass', 'win', 'dawn', 'bench', 'walk', 'home', 'lesson', 'child', 'spring', 'summer', 'autumn', 'winter', 'caddie', 'grad', 'farewell', 'heir', //
    'hero', 'rival', 'amano', 'kurose',
  };

  static const _seasons = {'spring', 'summer', 'autumn', 'winter'};
  bool grown = false;

  /// 器。18歳からは、力がこの高さに近づくほど伸びにくい。[ripe] は、高校を出たか。
  int vessel = 0;
  bool ripe = false;
  double get reach => reachBase + (vessel - 44) * .9;
  static const reachBase = 73;
  final List<double> _part = List.filled(12, 0);

  /// 主人公と世代に合う絵。隣に立つ人が女性なら、男性の描かれた絵を避ける。コーチが男性のときも同じ。
  String art(String name) => switch (name) {
        'home' when elder > 0 && legacy!.female => female ? 'lesson_f' : 'lesson',
        'child' when elder > 0 && legacy!.female => 'heir_f',
        'grad' when elder > 0 && legacy!.female => art('spring'),
        'lesson' when legacy?.caddie == 1 => art('dawn'),
        'father' when legacy != null => legacy!.female ? 'elder_f' : 'elder',
        'coach' when legacy != null => const ['koharu_old', 'daichi_old'][legacy!.caddie],
        'koharu' when gen.isOdd => 'natsuki',
        'daichi' when gen.isOdd => 'riku',
        'work' when female => 'summer_f',
        _ when female && _women.contains(name) => '${name}_f',
        _ when grown && _seasons.contains(name) => '${name}_m',
        _ => name,
      };

  String get bent => heroTexts[type].$1;
  String get bentNote => heroTexts[type].$2;
  int operator [](Ability a) => abilities[a.index];

  /// 高い力ほど伸びにくい。実際に動いた分を返す。
  int grow(Ability a, int by) {
    final v = abilities[a.index];
    if (ripe && by > 0) {
      // 端数はためておき、1に届いたときに伸びる。大きな出来事の伸びは、器に関わらず効く
      final p = _part[a.index] + by * max(by >= 5 ? .8 : 0, v < reach ? .5 : v < reach + 6 ? .13 : .05);
      by = p.floor();
      _part[a.index] = p - by;
    }
    final real = by <= 0 || v < 80
        ? by
        : v < 88
            ? (by + 1) ~/ 2
            : 1;
    return (abilities[a.index] = (v + real).clamp(1, 97)) - v;
  }

  List<Ability> get best => ([...Ability.values]..sort((a, b) => this[b].compareTo(this[a]))).take(3).toList();
}

enum EventKind {
  /// 結果だけ
  brief,

  /// 勝負どころを自分で選ぶ
  big,
}

enum EventTier { amateur, lower, main, major }

class Event {
  const Event(this.id, this.kind, {required this.level, required this.wind, required this.demands, required this.art, this.pass = 0, this.tier = EventTier.amateur, this.purse = 0});
  final int id;
  final EventKind kind;

  /// コースの難しさ。能力がこの数と同じなら五分。相手の平均は、これより少し低い。
  final int level;

  /// ふだんの風。0〜3。
  final int wind;

  /// このコースで特に効く能力。
  final List<Ability> demands;
  final String art;

  /// プロの大会の段。
  final EventTier tier;

  /// 優勝の賞金（万円）。女子は [womenRate] 倍にしてある。
  final int purse;
  static const womenRate = .6;

  /// プロテストなら、合格できる順位。ふつうの大会は0。
  final int pass;

  /// 相手の平均。一生の厳しさは、ここで決まる（目安は CLAUDE.md。変えたら test/career_test.dart の「道のり」を見る）。
  double get field => level + switch (tier) { EventTier.main => 13, EventTier.major => 2, EventTier.lower => 15.5, _ => pass > 0 ? 6.6 : -7 };

  /// 高校を出てから受けるテストの、相手の強さの上乗せ。何度でも受けられるぶん、1回は狭き門。
  static const adultRise = 22.0, amateurRise = 14.0;

  /// 3ホールだけの大会。子どもの日と、氷室と2人だけの日。
  bool get mini => id == 43 || id == 51;

  /// 人生が変わるほどの舞台か。
  bool get grand => tier == EventTier.major || pass > 0 || level >= 90 || (tier == EventTier.amateur && kind == EventKind.big && id != 1 && id != 5 && id != 11);

  (String, String) get _texts => id < eventTexts.length ? eventTexts[id] : proEventTexts[id - eventTexts.length];
  String get name => _texts.$1;
  String get note => _texts.$2;

  /// 飛ばしの時代は、どのコースでも飛距離が効く。
  List<Ability> demandsFor(Hero h) => [...demands, if (h.era == 1) Ability.driveDistance];

  /// コースとの相性を入れた、ふだんのホールの強さ。効く能力は3倍に数える。
  double fit(Hero h) {
    var sum = 0, weight = 0;
    final strong = demandsFor(h);
    for (final a in Ability.values) {
      final w = strong.contains(a) ? 3 : 1;
      sum += h[a] * w;
      weight += w;
    }
    return sum / weight;
  }
}

const _woods = [Ability.driveAccuracy, Ability.midIron, Ability.shortPutt];
const _hills = [Ability.wood, Ability.shortIron, Ability.longPutt];
const _sea = [Ability.longIron, Ability.rough, Ability.wedge];
const _test = [Ability.driveAccuracy, Ability.longIron, Ability.shortPutt];

const springMeet = Event(0, EventKind.brief, level: 45, wind: 1, demands: _woods, art: 'woods');
const summerCup = Event(1, EventKind.big, level: 46, wind: 1, demands: _woods, art: 'woods');
const autumnCup = Event(2, EventKind.brief, level: 48, wind: 1, demands: _hills, art: 'autumn');
const qualifier = Event(3, EventKind.brief, level: 49, wind: 2, demands: _sea, art: 'sea');
const nationalCup = Event(4, EventKind.big, level: 55, wind: 2, demands: _sea, art: 'sea');
const prefectureCup = Event(5, EventKind.big, level: 50, wind: 1, demands: _woods, art: 'woods');
const springMeet2 = Event(6, EventKind.brief, level: 53, wind: 1, demands: _hills, art: 'spring');
const highCup = Event(7, EventKind.big, level: 56, wind: 1, demands: _hills, art: 'woods');
const autumnCup2 = Event(8, EventKind.brief, level: 57, wind: 1, demands: _woods, art: 'autumn');
const qualifier2 = Event(9, EventKind.brief, level: 58, wind: 2, demands: _sea, art: 'sea');
const nationalCup2 = Event(10, EventKind.big, level: 62, wind: 2, demands: _sea, art: 'sea');
const prefectureCup2 = Event(11, EventKind.big, level: 58, wind: 1, demands: _woods, art: 'woods');
const springMeet3 = Event(12, EventKind.brief, level: 64, wind: 1, demands: _woods, art: 'spring');
const highCup2 = Event(13, EventKind.big, level: 68, wind: 1, demands: _sea, art: 'sea');
const firstTest = Event(14, EventKind.brief, level: 69, wind: 1, demands: _hills, art: 'test', pass: 14);
const finalTest = Event(15, EventKind.big, level: 77, wind: 2, demands: _test, art: 'test', pass: 8);
const monthlyCup = Event(16, EventKind.brief, level: 71, wind: 1, demands: _woods, art: 'spring');
const districtOpen = Event(17, EventKind.brief, level: 73, wind: 1, demands: _sea, art: 'sea');

const kidsCup = Event(43, EventKind.big, level: 42, wind: 1, demands: _woods, art: 'woods');

const collegeCup = Event(48, EventKind.brief, level: 74, wind: 1, demands: _hills, art: 'crowd');
const cityCup = Event(49, EventKind.brief, level: 71, wind: 1, demands: _woods, art: 'woods');
const amateurCup = Event(50, EventKind.big, level: 78, wind: 1, demands: _test, art: 'crowd');
/// ツアーを離れたプロが、出場権を取り戻す場。プロの資格は消えないので、プロテストは受け直さない。
const tourTrial = Event(52, EventKind.big, level: 77, wind: 2, demands: _test, art: 'test', pass: 8);
const threeHoles = Event(51, EventKind.big, level: 72, wind: 1, demands: _woods, art: 'woods');

/// 番号は、途中保存に使うので変えない。
const events = [
  springMeet, summerCup, autumnCup, qualifier, nationalCup, prefectureCup, //
  springMeet2, highCup, autumnCup2, qualifier2, nationalCup2, prefectureCup2,
  springMeet3, highCup2, firstTest, finalTest, monthlyCup, districtOpen,
  // 男子ツアー
  Event(18, EventKind.brief, tier: EventTier.lower, purse: 200, level: 78, wind: 1, demands: _woods, art: 'woods'),
  Event(19, EventKind.brief, tier: EventTier.lower, purse: 200, level: 78, wind: 2, demands: _sea, art: 'sea'),
  Event(20, EventKind.brief, tier: EventTier.lower, purse: 200, level: 78, wind: 1, demands: _hills, art: 'spring'),
  Event(21, EventKind.brief, tier: EventTier.lower, purse: 300, level: 79, wind: 1, demands: _test, art: 'autumn'),
  Event(22, EventKind.brief, tier: EventTier.main, purse: 2000, level: 87, wind: 1, demands: _woods, art: 'spring'),
  Event(23, EventKind.brief, tier: EventTier.main, purse: 2000, level: 87, wind: 2, demands: _sea, art: 'sea'),
  Event(24, EventKind.brief, tier: EventTier.main, purse: 2000, level: 88, wind: 1, demands: _hills, art: 'woods'),
  Event(25, EventKind.brief, tier: EventTier.main, purse: 2000, level: 88, wind: 1, demands: _woods, art: 'autumn'),
  Event(26, EventKind.brief, tier: EventTier.main, purse: 4000, level: 90, wind: 1, demands: _test, art: 'crowd'),
  Event(27, EventKind.brief, tier: EventTier.main, purse: 3000, level: 89, wind: 2, demands: _sea, art: 'crowd'),
  Event(28, EventKind.brief, tier: EventTier.major, purse: 12000, level: 94, wind: 2, demands: _sea, art: 'links'),
  Event(29, EventKind.brief, tier: EventTier.major, purse: 12000, level: 94, wind: 1, demands: _test, art: 'crowd'),
  // 女子ツアー
  Event(30, EventKind.brief, tier: EventTier.lower, purse: 120, level: 78, wind: 1, demands: _woods, art: 'woods'),
  Event(31, EventKind.brief, tier: EventTier.lower, purse: 120, level: 78, wind: 2, demands: _sea, art: 'sea'),
  Event(32, EventKind.brief, tier: EventTier.lower, purse: 120, level: 78, wind: 1, demands: _hills, art: 'spring'),
  Event(33, EventKind.brief, tier: EventTier.lower, purse: 180, level: 79, wind: 1, demands: _test, art: 'autumn'),
  Event(34, EventKind.brief, tier: EventTier.main, purse: 1200, level: 87, wind: 1, demands: _hills, art: 'spring'),
  Event(35, EventKind.brief, tier: EventTier.main, purse: 1200, level: 87, wind: 1, demands: _woods, art: 'woods'),
  Event(36, EventKind.brief, tier: EventTier.main, purse: 1200, level: 87, wind: 2, demands: _sea, art: 'sea'),
  Event(37, EventKind.brief, tier: EventTier.main, purse: 1200, level: 88, wind: 1, demands: _hills, art: 'woods'),
  Event(38, EventKind.brief, tier: EventTier.main, purse: 1200, level: 88, wind: 2, demands: _sea, art: 'sea'),
  Event(39, EventKind.brief, tier: EventTier.main, purse: 2400, level: 90, wind: 1, demands: _test, art: 'autumn'),
  Event(40, EventKind.brief, tier: EventTier.main, purse: 1800, level: 89, wind: 2, demands: _sea, art: 'sea'),
  Event(41, EventKind.brief, tier: EventTier.major, purse: 7200, level: 94, wind: 2, demands: _sea, art: 'links'),
  Event(42, EventKind.brief, tier: EventTier.major, purse: 7200, level: 94, wind: 1, demands: _test, art: 'links'),
  kidsCup,
  // 名前の出ない、毎週の試合。男子の下部・国内、女子の下部・国内
  Event(44, EventKind.brief, tier: EventTier.lower, purse: 150, level: 78, wind: 1, demands: _hills, art: 'woods'),
  Event(45, EventKind.brief, tier: EventTier.main, purse: 1500, level: 88, wind: 1, demands: _test, art: 'autumn'),
  Event(46, EventKind.brief, tier: EventTier.lower, purse: 90, level: 78, wind: 1, demands: _hills, art: 'woods'),
  Event(47, EventKind.brief, tier: EventTier.main, purse: 900, level: 88, wind: 1, demands: _test, art: 'autumn'),
  collegeCup, cityCup, amateurCup, threeHoles, tourTrial,
];

/// 球がどちらへ外れやすいか。1が右、-1が左、0はどちらでもない。
int missSide(Option o) {
  final d = o.miss.$1 - o.to.$1;
  return d > 6 ? 1 : d < -6 ? -1 : 0;
}
