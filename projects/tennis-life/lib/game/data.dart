import '../l10n.dart';
import 'tactic.dart';

enum Ability {
  serve(Say('サーブ', 'Serve')),
  returning(Say('リターン', 'Return')),
  forehand(Say('フォアハンド', 'Forehand')),
  backhand(Say('バックハンド', 'Backhand')),
  net(Say('ネットプレー', 'Net play')),
  footwork(Say('フットワーク', 'Footwork')),
  stamina(Say('スタミナ', 'Stamina')),
  mental(Say('メンタル', 'Mental'));

  const Ability(this.label);
  final Say label;
}

/// 能力の中の3つ。[Ability] の順に3つずつで、並びは「攻め・確かさ・技」。**並びは保存に使うので変えない**
enum Facet {
  servePace(Say('1本目の速さ', 'First-serve pace')),
  serveSecond(Say('2本目の確かさ', 'Second-serve safety')),
  servePlace(Say('コースの打ち分け', 'Serve placement')),
  returnAttack(Say('攻めるリターン', 'Attacking return')),
  returnBlock(Say('返す確かさ', 'Return consistency')),
  returnReact(Say('速い球への反応', 'Reaction to pace')),
  forePower(Say('フォアの威力', 'Forehand power')),
  foreSteady(Say('フォアの安定', 'Forehand consistency')),
  foreAngle(Say('フォアの角度', 'Forehand angles')),
  backPower(Say('バックの威力', 'Backhand power')),
  backSteady(Say('バックの安定', 'Backhand consistency')),
  backSlice(Say('スライス', 'Slice')),
  netSmash(Say('スマッシュ', 'Smash')),
  netVolley(Say('ボレー', 'Volley')),
  netApproach(Say('前へ出る判断', 'Approach sense')),
  footSpeed(Say('走る速さ', 'Speed')),
  footReach(Say('守りの広さ', 'Court coverage')),
  footBalance(Say('体のバランス', 'Balance')),
  bodyPower(Say('体力', 'Endurance')),
  bodyRecover(Say('回復', 'Recovery')),
  bodyTough(Say('けがへの強さ', 'Durability')),
  mindClutch(Say('勝負強さ', 'Clutch play')),
  mindFocus(Say('集中', 'Focus')),
  mindReset(Say('切り替え', 'Bouncing back'));

  const Facet(this.label);
  final Say label;
  Ability get of => Ability.values[index ~/ 3];

  /// 組み立て（`Scheme` の順）ごとに、相手が試される2つ。
  static const tested = [footReach, returnBlock, mindFocus, bodyPower, returnReact, backPower, netApproach, servePlace, footBalance, mindReset];
  /// いつ効くか。
  Say get when => switch (this) {
        servePace => const Say('サーブを速く打つとき', 'On your big serves'),
        serveSecond => const Say('サーブを確実に入れるとき', 'On your safe serves'),
        servePlace => const Say('サーブを打ち分けるとき', 'When you place your serve'),
        returnAttack => const Say('前で叩くリターンのとき', 'When you attack the return'),
        returnBlock => const Say('下がって返すリターンのとき', 'When you return from deep'),
        returnReact => const Say('ふつうの位置のリターンのとき', 'When you return from the middle'),
        forePower => const Say('「攻め込む」のとき', 'When you attack'),
        foreSteady => const Say('「粘る」のとき', 'When you grind'),
        foreAngle => const Say('相手の待ちの逆をつくとき', 'When you hit away from their guess'),
        backPower => const Say('相手が前に出てくるとき', 'When they come to the net'),
        backSteady => const Say('「受けて返す」のとき', 'When you counter'),
        backSlice => const Say('「揺さぶる」のとき', 'When you mix it up'),
        netSmash => const Say('相手が粘ってくるとき', 'When they grind'),
        netVolley => const Say('「前に出る」のとき', 'When you go to the net'),
        netApproach => const Say('「前に出る」のとき', 'When you go to the net'),
        footSpeed => const Say('相手が攻めてくるとき', 'When they attack'),
        footReach => const Say('「粘る」のとき', 'When you grind'),
        footBalance => const Say('相手が揺さぶる・受けて返すとき', 'When they mix it up or counter'),
        bodyPower => const Say('最終セット', 'In the deciding set'),
        bodyRecover => const Say('セットの間と、大会のあとの疲れ', 'Between sets and after events'),
        bodyTough => const Say('違和感の出にくさ', 'Fewer niggles'),
        mindClutch => const Say('勝負どころの1点', 'On the big points'),
        mindFocus => const Say('リードしているとき', 'When you are ahead'),
        mindReset => const Say('続けて点を落としたとき', 'After losing points in a row'),
      };

  static List<Facet> inside(Ability a) => values.sublist(a.index * 3, a.index * 3 + 3);
}

/// 試合の場面の得意（[good]）と苦手。相手は得意も苦手も持ち、自分は得意だけを [Skill] として覚える。**名前は保存に使うので変えない**
enum Knack {
  tiebreak(Say('タイブレークに強い', 'Tiebreak ace'), Say('タイブレークを3回続けて取った', 'Won three tiebreaks in a row'), true),
  comeback(Say('逆転に強い', 'Comeback kid'), Say('第1セットを落としてから3回勝った', 'Won three times after dropping the first set'), true),
  clay(Say('土の鬼', 'Clay demon'), Say('土のコートで勝ちを重ねた', 'Win after win on clay'), true),
  grass(Say('芝の申し子', 'Born for grass'), Say('芝のコートで勝ちを重ねた', 'Win after win on grass'), true),
  hard(Say('ハードの主', 'Hard-court boss'), Say('ハードコートで勝ちを重ねた', 'Win after win on hard courts'), true),
  finals(Say('決勝に強い', 'Big in finals'), Say('決勝を3回勝った', 'Won three finals'), true),
  fastStart(Say('立ち上がりが良い', 'Fast starter'), Say('第1セットを続けて取った', 'Kept taking the first set'), true),
  closer(Say('最終セットに強い', 'Decider specialist'), Say('最終セットを続けて取った', 'Kept winning deciding sets'), true),
  slowStart(Say('立ち上がりが悪い', 'Slow starter'), Say('第1セットを続けて落とした。第1セットを2回続けて取れば消える', 'Kept dropping the first set. Take it twice in a row to shake this'), false),
  stageFright(Say('大舞台で固くなる', 'Stage fright'), Say('4大大会の初戦で続けて負けた。4大大会の初戦を勝てば消える', 'Lost back-to-back slam openers. Win one to shake this'), false),
  tight(Say('リードを守れない', 'Shaky in front'), Say('第1セットを取ってから続けて負けた。取った試合を3回続けて勝てば消える', 'Lost twice from a set up. Close out three in a row to shake this'), false),
  fade(Say('最終セットで落ちる', 'Fades in deciders'), Say('最終セットを続けて落とした。最終セットを2回続けて取れば消える', 'Kept losing deciding sets. Win two in a row to shake this'), false);

  const Knack(this.label, this.note, this.good);
  final Say label, note;
  final bool good;

  /// 相手が持ちうるもの。良い4つと悪い4つ。
  static const forFoes = [tiebreak, slowStart, comeback, fade, closer, tight, fastStart, stageFright];
}

enum Surface {
  hard(Say('ハードコート', 'Hard court'), 0xff3a86bd, 0xff2f6f9f),
  clay(Say('土のコート', 'Clay court'), 0xffc9683f, 0xffb2573a),
  grass(Say('芝のコート', 'Grass court'), 0xff6aa348, 0xff56903b);

  const Surface(this.label, this.color, this.outer);
  final Say label;
  final int color, outer;
}

enum Style {
  power(Say('強打', 'Power'), Say('一撃で決めにいく。ハードが得意', 'Goes for winners. Best on hard')),
  grinder(Say('粘り', 'Grinder'), Say('拾い続けて崩す。土が得意', 'Wears rivals down. Best on clay')),
  net(Say('ネット', 'Net rusher'), Say('前に出て終わらせる。芝が得意', 'Finishes at the net. Best on grass')),
  allRound(Say('万能', 'All-round'), Say('穴がなく、どこでも戦える', 'No weak spot, at home anywhere'));

  const Style(this.label, this.note);
  final Say label, note;

  /// コートとの相性（企画書の表）。
  int on(Surface s) => switch ((this, s)) {
        (power, Surface.hard) || (grinder, Surface.clay) || (net, Surface.grass) => 5,
        (power, Surface.clay) || (grinder, Surface.grass) || (net, Surface.clay) => -5,
        _ => 0,
      };
}

class Player {
  const Player(this.name, this.style, this.abilities, {this.tilt = const [], this.nerve = 0});
  final Say name;
  final Style style;

  /// [Ability] の順に8つ。1〜100。
  final List<int> abilities;

  /// [Facet] ごとの、能力からのずれ。無ければ0。
  final List<int> tilt;
  int tiltOf(Facet f) => f.index < tilt.length ? tilt[f.index] : 0;
  int at(Facet f) => (abilities[f.of.index] + tiltOf(f)).clamp(1, 99);

  /// 場数。能力の数字に出ない、上位の相手の強さ。[overall] に足す。
  final double nerve;

  int operator [](Ability a) => abilities[a.index];
  double get mean => abilities.reduce((a, b) => a + b) / abilities.length;
  double get overall => mean + nerve;
}

/// 18歳までの育ち方で決まる、始めの能力。合計はどれも 488 にそろえてある。
const heroes = [
  Player(Say('あなた', 'You'), Style.power, [68, 57, 70, 60, 54, 57, 58, 64]),
  Player(Say('あなた', 'You'), Style.grinder, [54, 62, 59, 61, 50, 70, 70, 62]),
  Player(Say('あなた', 'You'), Style.net, [67, 57, 58, 56, 72, 63, 56, 59]),
  Player(Say('あなた', 'You'), Style.allRound, [61, 61, 61, 61, 61, 61, 61, 61]),
];

/// 相手の癖。突くと成功率が上がる。始めは「？」で、実況か自分の選択で見抜く。
enum Habit {
  slowForward(Say('短い球に出遅れる', 'Slow to short balls'), Say('短い球への一歩目が遅い。', 'Their first step to short balls is late.')),
  shallowBack(Say('バックが浅くなる', 'Backhand lands short'), Say('バックハンドが浅く返ってくる。', 'Their backhand keeps landing short.')),
  earlyNet(Say('前に出すぎる', 'Crowds the net'), Say('ネットに詰めすぎて、後ろが空く。', 'They crowd the net and leave space behind.')),
  softSecond(Say('二本目のサーブが甘い', 'Soft second serve'), Say('二本目のサーブが真ん中に集まる。', 'Second serves drift to the middle.')),
  leansEarly(Say('先に動いてしまう', 'Moves too early'), Say('打つ前に、片側へ動き出している。', 'They start moving before you strike.')),
  impatient(Say('長い打ち合いで焦る', 'Loses patience'), Say('十本を超えると、無理な強打が増える。', 'Past ten shots, they start forcing it.')),
  standsBack(Say('下がって構える', 'Stands too deep'), Say('リターンの位置がずいぶん後ろだ。', 'They return from way behind the line.')),
  latePace(Say('速い球に差し込まれる', 'Late on fast balls'), Say('速い球に振り遅れている。', 'They\'re swinging late at pace.'));

  const Habit(this.label, this.hint);
  final Say label, hint;
}

/// 大会の土地の個性。
enum Trait {
  home(Say('地元', 'Home crowd'), Say('応援で流れが来やすい', 'the crowd lifts you')),
  altitude(Say('高地', 'High altitude'), Say('球が飛び、強打が有利', 'the ball flies, power pays')),
  heat(Say('暑い', 'Hot'), Say('疲れやすい', 'you tire faster')),
  indoor(Say('屋内', 'Indoor'), Say('ネットの型が有利', 'net play pays')),
  wind(Say('風が強い', 'Windy'), Say('強打が乱れ、粘りが有利', 'patience beats power'));

  const Trait(this.label, this.note);
  final Say label, note;

  int on(Style s) => switch ((this, s)) {
        (altitude, Style.power) || (indoor, Style.net) || (wind, Style.grinder) => 4,
        (altitude, Style.grinder) || (indoor, Style.grinder) || (wind, Style.power) => -3,
        _ => 0,
      };
}

class Opponent {
  const Opponent(this.player, this.surface, this.round, this.intro, {this.id = -1, this.habits = const [], this.polish = 0});

  /// スキルと必殺技の分の強さ。能力の総合と同じ目盛り。
  final double polish;
  final Player player;
  final Surface surface;
  final Say round, intro;

  /// 顔ぶれの中の番号。何度も当たる。
  final int id;
  final List<Habit> habits;

  int get _n => id < 0 ? player.name.en.length : id;

  /// 強い所と弱い所。何度当たっても同じ。
  ///
  /// どちらも、どれかの組み立てが試す所（[Facet.tested]）から、別々の組み立てのものを選ぶ。読めば必ず手が決まる。
  Facet get soft => softOf(_n);
  Facet get strong => strongOf(_n);
  static Facet softOf(int n) => Facet.tested[n % 5 * 2 + n ~/ 5 % 2];
  static Facet strongOf(int n) => Facet.tested[(n % 5 + 1 + n % 4) % 5 * 2 + n ~/ 3 % 2];
  int tiltOf(Facet f) => f == strong ? 6 : f == soft ? -6 : 0;

  /// 相手の特性。1つか2つ。何度当たっても同じ。
  Set<Knack> get knacks => {Knack.forFoes[_n * 3 % 8], if (_n % 3 == 0) Knack.forFoes[(_n * 3 + 3) % 8]};

  /// 弱い側。何度当たっても同じ。
  Target get weak => habits.contains(Habit.shallowBack) || (id < 0 ? player.name.en.length : id) % 5 < 3 ? Target.back : Target.fore;

  /// ふだんの組み立て。
  Scheme get usual => switch (player.style) {
        Style.power => Scheme.attack,
        Style.grinder => Scheme.grind,
        Style.net => Scheme.net,
        Style.allRound => id.isEven ? Scheme.counter : Scheme.mix,
      };

  /// サーブの速さ。0 ゆるい・1 ふつう・2 速い。
  int get pace => switch (player[Ability.serve] - player.mean) { > 4 => 2, < -4 => 0, _ => 1 };
}

/// 打ち方。自分の [mine] と相手の [theirs] を比べて成功率が決まる。
enum Shot {
  line(Say('ストレートに強打', 'Rip it down the line'), Style.power, Ability.forehand, Ability.footwork, -3, 2, 0),
  cross(Say('クロスに打ち込む', 'Drive it crosscourt'), Style.power, Ability.forehand, Ability.footwork, 0, 1, 0),
  backLine(Say('バックハンドで逆をつく', 'Backhand behind them'), Style.allRound, Ability.backhand, Ability.mental, -1, 1, 0),
  lob(Say('高く返して立て直す', 'Loop it high and reset'), Style.grinder, Ability.footwork, Ability.net, 1, 1, 2),
  rally(Say('粘って相手のミスを待つ', 'Grind and wait for an error'), Style.grinder, Ability.stamina, Ability.stamina, 2, 1, 5),
  approach(Say('前に出て決める', 'Move in and finish'), Style.net, Ability.net, Ability.backhand, 0, 2, 0),
  drop(Say('短く落とす', 'Drop shot'), Style.net, Ability.net, Ability.footwork, 0, 2, 0),
  bigServe(Say('全力のサーブ', 'Go for the ace'), Style.power, Ability.serve, Ability.returning, -3, 2, 0),
  spinServe(Say('回転をかけて確実に入れる', 'Safe spin serve'), Style.allRound, Ability.mental, Ability.returning, 1, 1, 0),
  serveVolley(Say('サーブから前へ', 'Serve and volley'), Style.net, Ability.net, Ability.returning, -1, 2, 1),
  blockReturn(Say('深く返すことに集中', 'Just get it back deep'), Style.grinder, Ability.returning, Ability.mental, 1, 1, 1),
  attackReturn(Say('リターンから攻める', 'Attack the return'), Style.power, Ability.returning, Ability.serve, -1, 2, 0),
  // 決め技。1試合に1回だけ
  untouchable(Say('置き去りのサーブ', 'Untouchable serve'), Style.power, Ability.serve, Ability.returning, 14, 3, 1),
  stepIn(Say('踏み込みの返球', 'Step-in return'), Style.allRound, Ability.returning, Ability.serve, 14, 3, 1),
  backFlash(Say('逆をつく片手打ち', 'One-handed flash'), Style.allRound, Ability.backhand, Ability.footwork, 14, 3, 1),
  impossibleGet(Say('届くはずのない一球', 'The impossible get'), Style.grinder, Ability.footwork, Ability.net, 14, 3, 4),
  runningWinner(Say('走り抜けの一撃', 'Running winner'), Style.power, Ability.forehand, Ability.footwork, 14, 3, 2),
  twentyBalls(Say('二十本ラリー', 'Twenty-ball rally'), Style.grinder, Ability.stamina, Ability.stamina, 14, 3, 6),
  fingertip(Say('指先ボレー', 'Fingertip volley'), Style.net, Ability.net, Ability.backhand, 14, 3, 1),
  deepBreath(Say('静かな深呼吸', 'Quiet breath'), Style.allRound, Ability.mental, Ability.mental, 14, 3, -8);

  const Shot(this.label, this.style, this.mine, this.theirs, this.base, this.swing, this.fatigue);
  final Say label;
  final Style style;
  final Ability mine, theirs;

  /// 成功率への足し引き。
  final int base;

  /// 決まった（外した）あとの勢いの大きさ。1〜3。
  final int swing;

  /// 使うとたまる疲労。
  final int fatigue;

  /// 必殺技の名前。使い込むほど、次の名前になる（[stageAt]）。実在の作品の技の名は使わない。
  List<Say> get arts => switch (this) {
        untouchable => const [Say('流れ星', 'Falling Star'), Say('ほうき星', 'Comet'), Say('天を割る星', 'Sky-Splitting Star')],
        stepIn => const [Say('水鏡', 'Water Mirror'), Say('月の水鏡', 'Moonlit Mirror'), Say('砕けない水鏡', 'Unbreakable Mirror')],
        backFlash => const [Say('三日月', 'Crescent'), Say('二重の三日月', 'Twin Crescents'), Say('月を断つ', 'Moon Severed')],
        impossibleGet => const [Say('つむじ風', 'Whirlwind'), Say('竜巻の足', 'Tornado Feet'), Say('空を走る', 'Running on Air')],
        runningWinner => const [Say('火走り', 'Running Fire'), Say('炎の尾', 'Tail of Flame'), Say('消えない炎', 'Undying Flame')],
        twentyBalls => const [Say('寄せる波', 'Rolling Wave'), Say('千の波', 'A Thousand Waves'), Say('終わらない海', 'Endless Sea')],
        fingertip => const [Say('雪の羽根', 'Snow Feather'), Say('凍る羽根', 'Frozen Feather'), Say('時を止める羽根', 'Feather That Stops Time')],
        deepBreath => const [Say('静寂', 'Silence'), Say('音の消えたコート', 'The Court Goes Quiet'), Say('世界に一人', 'Alone in the World')],
        _ => [label, label, label],
      };

  /// 決めた回数から、必殺技の段階（0〜2）。
  static const steps = [5, 15];
  static int stageAt(int landed) => landed >= steps[1] ? 2 : landed >= steps[0] ? 1 : 0;

  /// もとになるスキル。3段まで磨くと、特訓を始められる。
  Skill? get root => switch (this) {
        untouchable => Skill.serveBold,
        stepIn => Skill.returningBold,
        backFlash => Skill.backhandClever,
        impossibleGet => Skill.footworkBold,
        runningWinner => Skill.forehandBold,
        twentyBalls => Skill.staminaBold,
        fingertip => Skill.netClever,
        deepBreath => Skill.mentalClever,
        _ => null,
      };

  /// 相性の良いスキル2つ。磨くほど、技のあとの流れが長くなる（[link]）。どのスキルも、どれか1つの技のもとか相性に入る。
  List<Skill> get mates => switch (this) {
        untouchable => const [Skill.mentalBold, Skill.tiebreak],
        stepIn => const [Skill.returningClever, Skill.fastStart],
        backFlash => const [Skill.forehandClever, Skill.closer],
        impossibleGet => const [Skill.staminaClever, Skill.comeback],
        runningWinner => const [Skill.footworkClever, Skill.hard],
        twentyBalls => const [Skill.backhandBold, Skill.clay],
        fingertip => const [Skill.netBold, Skill.grass],
        deepBreath => const [Skill.serveClever, Skill.finals],
        _ => const [],
      };

  /// 相性の段（0〜[linkMost]）。相性の良いスキルの★が2つたまるごとに1段。
  static const linkMost = 3;
  int link(Map<Skill, int> skills) => mates.fold(0, (n, k) => n + (skills[k] ?? 0)) ~/ 2;

  /// 決め技か。
  bool get signature => base == 14;

  /// この決め技を打てる場面か。
  bool fits(Turn turn) => switch (this) {
        untouchable => turn == Turn.serving,
        stepIn => turn == Turn.receiving,
        _ => true,
      };

  /// 課題を克服したときに覚える決め技。
  static Shot learnedBy(Ability a) => values.firstWhere((s) => s.signature && s.mine == a);

  static Shot specialOf(Style s) => switch (s) {
        Style.power => runningWinner,
        Style.grinder => twentyBalls,
        Style.net => fingertip,
        Style.allRound => deepBreath,
      };
}

enum Turn { serving, receiving, any }

/// スキル。能力（[Ability] の並び）ごとに3つで、どれも3段まで磨ける。覚えたものは、[cue] の場面で全部効く（`TennisMatch.cues`）。
/// 3つ目は [knack]（相手も持つ、試合の場面の得意）と同じもの。**名前は保存に使うので変えない**
enum Skill {
  serveBold(Ability.serve, Say('サーブで攻めるとき', 'When you go big on serve'), Say('二本目でも攻めるサーブ', 'Attack on the second serve')),
  serveClever(Ability.serve, Say('ふつうのサーブのとき', 'On a normal serve'), Say('逆へ打ち分けるサーブ', 'Serve to the open side')),
  tiebreak(Ability.serve, Say('タイブレークのとき', 'In a tiebreak'), null, Knack.tiebreak),
  returningBold(Ability.returning, Say('前で打つリターンのとき', 'When you step in to return'), Say('踏み込んで叩くリターン', 'Step in and hammer it')),
  returningClever(Ability.returning, Say('下がって返すとき', 'When you return from deep'), Say('足もとへ沈める返球', 'Return at their feet')),
  fastStart(Ability.returning, Say('最初の3ゲーム', 'In the first three games'), null, Knack.fastStart),
  forehandBold(Ability.forehand, Say('「攻め込む」で戦うとき', 'When you play Attack'), Say('走りながら打ち抜く', 'Rip it on the run')),
  forehandClever(Ability.forehand, Say('相手の空いた側をねらうとき', 'When you aim at the open side'), Say('空いた側へ流し込む', 'Guide it to the gap')),
  hard(Ability.forehand, Say('ハードコートの試合', 'On hard courts'), null, Knack.hard),
  backhandBold(Ability.backhand, Say('「受けて返す」で戦うとき', 'When you play Counter'), Say('両手で押し込むバック', 'Drive with both hands')),
  backhandClever(Ability.backhand, Say('「揺さぶる」で戦うとき', 'When you play Mix'), Say('ためて逆をつく', 'Hold, then wrong-foot them')),
  closer(Ability.backhand, Say('最終セット', 'In a deciding set'), null, Knack.closer),
  netBold(Ability.net, Say('「前に出る」で戦うとき', 'When you play Net'), Say('打ってすぐ前へ詰める', 'Hit and charge')),
  netClever(Ability.net, Say('相手が下がって粘っているとき', 'When they sit back and chase'), Say('強打と見せて落とす', 'Fake big, drop short')),
  grass(Ability.net, Say('芝のコートの試合', 'On grass'), null, Knack.grass),
  footworkBold(Ability.footwork, Say('強打で攻められているとき', 'When they swing hard'), Say('追いついて高く返す', 'Chase it down and loop')),
  footworkClever(Ability.footwork, Say('相手が前に出てくるとき', 'When they close in on the net'), Say('頭の上を抜く', 'Lift it over them')),
  comeback(Ability.footwork, Say('セットを先に取られたあと', 'After losing the first set'), null, Knack.comeback),
  staminaBold(Ability.stamina, Say('「粘る」で戦うとき', 'When you play Grind'), Say('足を止めずに打ち続ける', 'Keep the legs moving')),
  staminaClever(Ability.stamina, Say('ゲームの数で負けているとき', 'When you are behind in games'), Say('深く深くつなぐ', 'Deep, deep, deep')),
  clay(Ability.stamina, Say('土のコートの試合', 'On clay'), null, Knack.clay),
  mentalBold(Ability.mental, Say('大事な1点が自分のサーブのとき', 'On your serve at a big point'), Say('迷わず振り切るサーブ', 'Swing free on serve')),
  mentalClever(Ability.mental, Say('続けて点を落としたあと', 'After losing points in a row'), Say('間をとってから打つ', 'Take your time, then serve')),
  finals(Ability.mental, Say('決勝', 'In a final'), null, Knack.finals);

  const Skill(this.ability, this.cue, this._label, [this.knack]);
  final Ability ability;
  final Say cue;
  final Say? _label;
  final Knack? knack;
  Say get label => _label ?? knack!.label;

  static const most = 3;
  static List<Skill> of(Ability a) => values.sublist(a.index * 3, a.index * 3 + 3);

  /// 3段まで磨くと特訓できる必殺技。無ければ null。
  Shot? get shot => Shot.values.where((s) => s.root == this).firstOrNull;

  /// 相性の良い必殺技。無ければ null。
  Shot? get mate => Shot.values.where((s) => s.mates.contains(this)).firstOrNull;

  /// 図鑑の印。
  String get mark => '${knack == null ? 'skill' : 'knack'}:$name';
}
