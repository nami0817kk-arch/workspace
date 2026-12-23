import 'dart:math';

import '../l10n.dart';
import 'data.dart';

typedef Spot = (double, double);

/// 打ち合いの1打。
class Stroke {
  const Stroke(this.text, this.from, this.to, {required this.mine, this.miss = false});
  final Say text;
  final Spot from, to;
  final bool mine;

  /// 入らなかった最後の1打。
  final bool miss;
}

/// 勝負どころの決着までの3〜4打。粘る打ち方は相手の1打で終わり、ほかは自分の1打で終わる。
List<Stroke> rallyOf(Scene scene, Shot shot, bool won, Random rng) {
  T pick<T>(List<T> from) => from[rng.nextInt(from.length)];
  final away = scene.foe.$1 > 0 ? -1.0 : 1.0;
  final Spot wide = (away * 3.4, -11.4), back = (-away * 2.6, -11.8), mySide = (away * 2.8, 11.6), myOther = (-away * 3.2, 12.4);
  final open = Stroke(_opening(shot), scene.me, wide, mine: true);
  final reply = Stroke(pick(_replies), wide, mySide, mine: false);

  if (shot.style == Style.grinder) {
    return [
      open,
      reply,
      Stroke(pick(_again), mySide, back, mine: true),
      won
          ? Stroke(pick(_foeMiss), back, (away * 1.4, -.2), mine: false, miss: true)
          : Stroke(pick(_foeWinner), back, myOther, mine: false),
    ];
  }
  final target = switch (shot) {
    Shot.drop || Shot.fingertip => (-away * 2.6, -2.6),
    _ => (-away * 3.5, -11.0),
  };
  final miss = shot.style == Style.power ? (-away * 3.5, -13.6) : (-away * 1.6, .1);
  return [
    open,
    reply,
    Stroke(won ? _finish(shot, pick) : pick(shot.style == Style.power ? _long : _netted), mySide, won ? target : miss,
        mine: true, miss: !won),
  ];
}

Say _opening(Shot s) => switch (s) {
      Shot.line => const Say('ストレートへ、迷わず振り抜く。', 'Down the line, no hesitation.'),
      Shot.cross => const Say('クロスへ深く打ち込んだ。', 'Driven deep crosscourt.'),
      Shot.backLine => const Say('バックハンドで、相手の動いた逆へ。', 'Backhand, behind their first step.'),
      Shot.lob => const Say('高く、深く。まず時間を作る。', 'High and deep, buying time.'),
      Shot.rally => const Say('腰を落として、深く返す。', 'Knees bent, ball kept deep.'),
      Shot.approach => const Say('深く打って、そのまま前へ走る。', 'Deep approach, and you follow it in.'),
      Shot.drop => const Say('打つと見せて、短く落とす。', 'You shape to hit, then drop it short.'),
      Shot.bigServe => const Say('全力のサーブが角をかすめる。', 'A full-blooded serve clips the corner.'),
      Shot.spinServe => const Say('大きく跳ねるサーブを体の正面へ。', 'A kicking serve into the body.'),
      Shot.serveVolley => const Say('サーブと同時に前へ走る。', 'You charge in behind the serve.'),
      Shot.blockReturn => const Say('面を合わせて、深く返す。', 'Blocked back, nice and deep.'),
      Shot.attackReturn => const Say('踏み込んで、リターンをたたく。', 'You step in and crush the return.'),
      Shot.untouchable => const Say('静かなトスから、いちばん速い球。', 'A quiet toss, then your fastest ball.'),
      Shot.stepIn => const Say('一歩、また一歩。コートの中で待つ。', 'Step by step, you wait inside the court.'),
      Shot.backFlash => const Say('片手に持ちかえた。相手の目が追う。', 'One hand on the racket. Their eyes follow.'),
      Shot.impossibleGet => const Say('誰もが抜けたと思った球に、届いた。', 'Everyone thought it was past you. You got there.'),
      Shot.runningWinner => const Say('コートの外まで走りながら構える。', 'Racing off the court, racket already back.'),
      Shot.twentyBalls => const Say('十本、十二本。まだ終わらせない。', 'Ten shots, twelve. Not finished yet.'),
      Shot.fingertip => const Say('ネットぎわ、体を投げ出す構え。', 'Tight to the net, ready to dive.'),
      Shot.deepBreath => const Say('ひとつ深呼吸。会場の音が消える。', 'One deep breath. The noise fades.'),
    };

const _replies = [
  Say('相手が飛びついて返す。', 'They lunge and get it back.'),
  Say('相手も読んでいた。深い返球。', 'They read it. A deep reply.'),
  Say('かろうじて返ってきた。', 'It just about comes back.'),
  Say('相手が走り込んで、角度をつけてくる。', 'They run it down and find an angle.'),
];

const _again = [
  Say('もう一本。足を止めない。', 'One more. Keep the feet moving.'),
  Say('苦しい体勢から、また深く。', 'Off balance, but deep again.'),
  Say('息が切れる。それでも返す。', 'Lungs burning, you send it back.'),
];

const _foeMiss = [
  Say('相手の球が、ネットにかかった！', 'Their shot dies in the net!'),
  Say('しびれを切らした強打が外れた！', 'They force it, and it flies wide!'),
];

const _foeWinner = [
  Say('空いた所へ、打ち抜かれた……', 'They thread it into the gap…'),
  Say('あと一歩、届かない……', 'One step short…'),
];

const _long = [
  Say('わずかに長い……', 'Just long…'),
  Say('白線の外へ、指一本ぶん……', 'Out, by a finger\'s width…'),
];

const _netted = [
  Say('ネットの白い帯に当たって、落ちた……', 'It clips the tape and falls back…'),
  Say('ラケットの端に当たった……', 'Off the frame…'),
];

Say _finish(Shot s, Say Function(List<Say>) pick) => switch (s) {
      Shot.drop || Shot.fingertip => const Say('ネットの向こうに、そっと落ちた！', 'It dies just over the net!'),
      _ => pick(const [
          Say('ライン際に落ちた！', 'It lands on the line!'),
          Say('相手は一歩も動けない！', 'They cannot even move!'),
          Say('空いたコートに決めた！', 'Put away into the open court!'),
        ]),
    };
