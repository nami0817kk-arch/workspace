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
  hard(Say('ハードコート', 'Hard court'), 0xff1f5f9e, 0xff174a7c),
  clay(Say('土のコート', 'Clay court'), 0xffa4492a, 0xff843a21),
  grass(Say('芝のコート', 'Grass court'), 0xff33703a, 0xff27592d);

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

/// 試作で選べる主人公。合計はどれも 488 にそろえてある。
const heroes = [
  Player(Say('あなた', 'You'), Style.power, [68, 57, 70, 60, 54, 57, 58, 64]),
  Player(Say('あなた', 'You'), Style.grinder, [54, 62, 59, 61, 50, 70, 70, 62]),
  Player(Say('あなた', 'You'), Style.net, [67, 57, 58, 56, 72, 63, 56, 59]),
  Player(Say('あなた', 'You'), Style.allRound, [61, 61, 61, 61, 61, 61, 61, 61]),
];

class Opponent {
  const Opponent(this.player, this.surface, this.round, this.intro);
  final Player player;
  final Surface surface;
  final Say round, intro;
}

const opponents = [
  Opponent(
    Player(Say('ディエゴ・サルモラ', 'Diego Salmora'), Style.grinder, [52, 60, 58, 60, 44, 68, 70, 60]),
    Surface.clay,
    Say('下部大会 準決勝', 'Challenger semifinal'),
    Say('どこまでも拾う。前に出るのは苦手で、短い球を嫌がる。', 'Chases everything. Hates coming forward for short balls.'),
  ),
  Opponent(
    Player(Say('エリオット・ウェイン', 'Elliot Wayne'), Style.net, [66, 56, 60, 52, 72, 64, 56, 60]),
    Surface.grass,
    Say('ツアー大会 準々決勝', 'Tour quarterfinal'),
    Say('すぐ前に出てくる。バックハンドは細い。', 'Rushes the net. The backhand is shaky.'),
  ),
  Opponent(
    Player(Say('ヴィクトル・ハルデン', 'Viktor Halden'), Style.power, [76, 60, 76, 66, 58, 56, 58, 66]),
    Surface.hard,
    Say('ツアー大会 決勝', 'Tour final'),
    Say('格上。サーブとフォアは速いが、走らされると乱れる。', 'Ranked above you. Huge serve and forehand, but poor on the run.'),
  ),
];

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
  const Scene(this.turn, this.text, this.me, this.foe, this.options, this.edge);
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
      (-3.0, 12.2), (3.0, -12.2), [Shot.backLine, Shot.rally, Shot.line], [4, 3, -3]),
  Scene(Turn.any, Say('相手が前に出てきた。迷うひまはない。', 'They charge the net. No time to think.'),
      (1.8, 12.4), (0.2, -3.2), [Shot.line, Shot.lob, Shot.backLine], [2, 5, 1]),
  Scene(Turn.any, Say('真ん中に入った打ちごろの球。相手は少しだけ右へ動いた。', 'A sitter in the middle. They edge to the right.'),
      (0.0, 10.4), (1.9, -12.0), [Shot.cross, Shot.backLine, Shot.approach], [3, 5, 0]),
  Scene(Turn.serving, Say('自分のサーブ。相手はバック側を守って立っている。', 'Your serve. They shade toward the backhand side.'),
      (1.0, 12.2), (-3.4, -12.6), [Shot.bigServe, Shot.spinServe, Shot.serveVolley], [5, 0, 1]),
  Scene(Turn.serving, Say('自分のサーブ。相手は一歩前に出て、強気に待っている。', 'Your serve. They creep forward, ready to pounce.'),
      (-1.0, 12.2), (3.0, -10.8), [Shot.spinServe, Shot.bigServe, Shot.serveVolley], [5, 1, -3]),
  Scene(Turn.serving, Say('最初のサーブを外した。二本目は甘くなりやすい。', 'First serve missed. The second must not sit up.'),
      (1.0, 12.2), (-2.8, -11.4), [Shot.spinServe, Shot.serveVolley, Shot.bigServe], [4, 0, -6]),
  Scene(Turn.receiving, Say('相手のサーブ。トスがいつもより低い。', 'Their serve. The toss is lower than usual.'),
      (-3.2, 12.2), (1.0, -12.2), [Shot.attackReturn, Shot.blockReturn, Shot.approach], [5, 1, -3]),
  Scene(Turn.receiving, Say('相手のサーブ。この試合いちばんの速い球が続いている。', 'Their serve. The fastest balls of the match keep coming.'),
      (3.2, 13.2), (-1.0, -12.2), [Shot.blockReturn, Shot.attackReturn, Shot.lob], [5, -5, 1]),
  Scene(Turn.receiving, Say('相手の二本目のサーブ。球が弱い。', 'Their second serve sits up.'),
      (-2.8, 11.0), (1.0, -12.2), [Shot.attackReturn, Shot.approach, Shot.blockReturn], [6, 4, 0]),
];
