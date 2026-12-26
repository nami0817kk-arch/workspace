import '../l10n.dart';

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
  const Player(this.name, this.style, this.abilities);
  final Say name;
  final Style style;

  /// [Ability] の順に8つ。1〜100。
  final List<int> abilities;

  int operator [](Ability a) => abilities[a.index];
  double get overall => abilities.reduce((a, b) => a + b) / abilities.length;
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
  latePace(Say('速い球に差し込まれる', 'Late on fast balls'), Say('速い球に振り遅れている。', 'They are swinging late at pace.'));

  const Habit(this.label, this.hint);
  final Say label, hint;

  Set<Shot> get shots => switch (this) {
        slowForward => const {Shot.drop, Shot.approach},
        shallowBack => const {Shot.approach, Shot.serveVolley},
        earlyNet => const {Shot.lob, Shot.line},
        softSecond => const {Shot.attackReturn},
        leansEarly => const {Shot.backLine, Shot.cross},
        impatient => const {Shot.rally, Shot.blockReturn},
        standsBack => const {Shot.serveVolley, Shot.spinServe, Shot.drop},
        latePace => const {Shot.bigServe, Shot.line},
      };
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
  const Opponent(this.player, this.surface, this.round, this.intro, {this.id = -1, this.habits = const []});
  final Player player;
  final Surface surface;
  final Say round, intro;

  /// 顔ぶれの中の番号。何度も当たる。
  final int id;
  final List<Habit> habits;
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

/// 勝負どころの場面。座標はコートの真ん中が (0, 0)、下が自分で単位はメートル。
class Scene {
  const Scene(this.turn, this.text, this.me, this.foe, this.options, this.edge, {this.second = false, this.long = false});

  /// 1本目のサーブを外したあとか。長い打ち合いのあとか。
  final bool second, long;
  final Turn turn;
  final Say text;
  final (double, double) me, foe;
  final List<Shot> options;

  /// この場面での [options] ごとの向き不向き。
  final List<int> edge;
}

const scenes = [
  Scene(Turn.any, Say('深い球で右に大きく振られた。相手は左に寄っている。', 'A deep ball drags you wide right. They lean to the left.'),
      (3.6, 12.6), (-3.2, -12.4), [Shot.line, Shot.lob, Shot.rally], [7, 0, -5]),
  Scene(Turn.any, Say('相手の返球が浅く浮いた。前に踏み込める。', 'Their reply floats short. You can step in.'),
      (0.8, 7.2), (1.6, -12.6), [Shot.approach, Shot.cross, Shot.drop], [6, 3, -4]),
  Scene(Turn.any, Say('相手はベースラインのはるか後ろ。息が上がっている。', 'They stand far behind the baseline, breathing hard.'),
      (-1.2, 11.8), (0.4, -14.6), [Shot.drop, Shot.rally, Shot.cross], [8, 3, -5]),
  Scene(Turn.any, Say('長い打ち合い。バックハンドの引っぱり合いが続く。', 'A long exchange, backhand to backhand.'),
      (-3.0, 12.2), (3.0, -12.2), [Shot.backLine, Shot.rally, Shot.line], [4, 3, -3], long: true),
  Scene(Turn.any, Say('相手が前に出てきた。迷うひまはない。', 'They charge the net. No time to think.'),
      (1.8, 12.4), (0.2, -3.2), [Shot.line, Shot.lob, Shot.backLine], [2, 5, 1]),
  Scene(Turn.any, Say('真ん中に入った打ちごろの球。相手は少しだけ右へ動いた。', 'A sitter in the middle. They edge to the right.'),
      (0.0, 10.4), (1.9, -12.0), [Shot.cross, Shot.backLine, Shot.approach], [3, 5, 0]),
  Scene(Turn.serving, Say('自分のサーブ。相手はバック側を守って立っている。', 'Your serve. They shade toward the backhand side.'),
      (1.0, 12.2), (-3.4, -12.6), [Shot.bigServe, Shot.spinServe, Shot.serveVolley], [5, 0, 1]),
  Scene(Turn.serving, Say('自分のサーブ。相手は一歩前に出て、強気に待っている。', 'Your serve. They creep forward, ready to pounce.'),
      (-1.0, 12.2), (3.0, -10.8), [Shot.spinServe, Shot.bigServe, Shot.serveVolley], [5, 1, -3]),
  Scene(Turn.serving, Say('最初のサーブを外した。二本目は甘くなりやすい。', 'First serve missed. The second must not sit up.'),
      (1.0, 12.2), (-2.8, -11.4), [Shot.spinServe, Shot.serveVolley, Shot.bigServe], [4, 0, -6], second: true),
  Scene(Turn.receiving, Say('相手のサーブ。トスがいつもより低い。', 'Their serve. The toss is lower than usual.'),
      (-3.2, 12.2), (1.0, -12.2), [Shot.attackReturn, Shot.blockReturn, Shot.approach], [5, 1, -3]),
  Scene(Turn.receiving, Say('相手のサーブ。この試合いちばんの速い球が続いている。', 'Their serve. The fastest balls of the match keep coming.'),
      (3.2, 13.2), (-1.0, -12.2), [Shot.blockReturn, Shot.attackReturn, Shot.lob], [5, -5, 1]),
  Scene(Turn.receiving, Say('相手の二本目のサーブ。球が弱い。', 'Their second serve sits up.'),
      (-2.8, 11.0), (1.0, -12.2), [Shot.attackReturn, Shot.approach, Shot.blockReturn], [6, 4, 0], second: true),
];

/// 練習の節目で「できるようになる」打ち方。能力ごとに2段あり、どちらを覚えるかはコーチと才能で分かれる。
/// [scenes] の場面では、いつもの [shot] がこの打ち方に替わり、決まりやすくなる。
enum Skill {
  serveBold(Say('二本目でも攻めるサーブ', 'Attack on the second serve'), Shot.bigServe, 1, [8], bold: true),
  serveClever(Say('逆へ打ち分けるサーブ', 'Serve to the open side'), Shot.bigServe, 1, [6, 7], bold: false),
  serveBold2(Say('体ごとぶつけるサーブ', 'Serve into the body'), Shot.bigServe, 2, [6, 7], bold: true),
  serveClever2(Say('トスで隠すサーブ', 'Same toss, big serve'), Shot.bigServe, 2, [7, 8], bold: false),
  returningBold(Say('踏み込んで叩くリターン', 'Step in and hammer it'), Shot.attackReturn, 1, [9, 11], bold: true),
  returningClever(Say('足もとへ沈める返球', 'Return at their feet'), Shot.blockReturn, 1, [9, 11], bold: false),
  returningBold2(Say('速い球をそのまま打ち返す', 'Fire back at full pace'), Shot.attackReturn, 2, [10], bold: true),
  returningClever2(Say('コースを読んで待つ返球', 'Read the serve and wait'), Shot.blockReturn, 2, [10, 11], bold: false),
  forehandBold(Say('走りながら打ち抜く', 'Rip it on the run'), Shot.line, 1, [0, 3], bold: true),
  forehandClever(Say('空いた側へ流し込む', 'Guide it to the gap'), Shot.cross, 1, [1, 5], bold: false),
  forehandBold2(Say('高い打点から叩き込む', 'Hammer it from up high'), Shot.cross, 2, [2, 5], bold: true),
  forehandClever2(Say('ぎりぎりまで隠して打つ', 'Hide it, then go line'), Shot.line, 2, [3, 4], bold: false),
  backhandBold(Say('両手で押し込むバック', 'Drive with both hands'), Shot.backLine, 1, [3, 5], bold: true),
  backhandClever(Say('ためて逆をつく', 'Hold, then wrong-foot them'), Shot.backLine, 1, [4, 5], bold: false),
  backhandBold2(Say('飛び上がって叩くバック', 'Leaping backhand'), Shot.backLine, 2, [3, 4], bold: true),
  backhandClever2(Say('足もとに沈めるバック', 'Dip it at their feet'), Shot.backLine, 2, [3, 4], bold: false),
  netBold(Say('打ってすぐ前へ詰める', 'Hit and charge'), Shot.approach, 1, [5, 9], bold: true),
  netClever(Say('強打と見せて落とす', 'Fake big, drop short'), Shot.drop, 1, [1, 2], bold: false),
  netBold2(Say('サーブの勢いで前を取る', 'Ride the serve forward'), Shot.serveVolley, 2, [7, 8], bold: true),
  netClever2(Say('相手の足もとへ運ぶ', 'Approach at their feet'), Shot.approach, 2, [1, 11], bold: false),
  footworkBold(Say('追いついて高く返す', 'Chase it down and loop'), Shot.lob, 1, [0, 10], bold: true),
  footworkClever(Say('頭の上を抜く', 'Lift it over them'), Shot.lob, 1, [4], bold: false),
  footworkBold2(Say('滑り込んで拾う', 'Slide and dig it out'), Shot.lob, 2, [0, 10], bold: true),
  footworkClever2(Say('下がりながら深く返す', 'Back up, send it deep'), Shot.lob, 2, [0, 10], bold: false),
  staminaBold(Say('足を止めずに打ち続ける', 'Keep the legs moving'), Shot.rally, 1, [0, 3], bold: true),
  staminaClever(Say('深く深くつなぐ', 'Deep, deep, deep'), Shot.rally, 1, [2, 3], bold: false),
  staminaBold2(Say('テンポを上げて走らせる', 'Raise the tempo'), Shot.rally, 2, [0, 2], bold: true),
  staminaClever2(Say('左右に散らして待つ', 'Spread it and wait'), Shot.rally, 2, [0, 3], bold: false),
  mentalBold(Say('迷わず振り切るサーブ', 'Swing free on serve'), Shot.spinServe, 1, [6, 8], bold: true),
  mentalClever(Say('間をとってから打つ', 'Take your time, then serve'), Shot.spinServe, 1, [6, 7], bold: false),
  mentalBold2(Say('大事な点ほど大きく曲げる', 'Big spin on big points'), Shot.spinServe, 2, [6, 8], bold: true),
  mentalClever2(Say('相手の待ちを外すサーブ', 'Serve off their rhythm'), Shot.spinServe, 2, [6, 7], bold: false);

  const Skill(this.label, this.shot, this.step, this.scenes, {required this.bold});
  final Say label;
  final Shot shot;
  final int step;

  /// [scenes] の並びの番号。
  final List<int> scenes;

  /// 体で押すほうか、相手の逆をつくほうか。
  final bool bold;

  Ability get ability => shot.mine;

  /// 成功率への上乗せ。使える場面が1つだけのものは大きい。
  int get boost => (step == 1 ? 6 : 10) + (scenes.length == 1 ? 4 : 0);

  static Skill of(Ability a, int step, {required bool bold}) => values.firstWhere((s) => s.ability == a && s.step == step && s.bold == bold);
}
