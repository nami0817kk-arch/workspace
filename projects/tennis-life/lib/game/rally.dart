import 'dart:math';

import '../l10n.dart';
import 'ball.dart';
import 'data.dart';

/// 1打の終わり方。[on] はまだ続く。1本目のサーブだけは、[net] か [long] でも2本目へ続く。
enum End { on, into, net, long }

/// 打ち合いの1打。どこへ飛ぶかは見せる側（tool/match3d/main.js）が決める。
class Stroke {
  const Stroke(this.text, {required this.mine, this.end = End.on, this.serve = false, this.ball, this.art, this.stage = 0, this.name});
  final Say text;
  final bool mine, serve;
  final End end;

  /// 速さと回転。
  final Ball? ball;

  /// 必殺技の1球なら、その技と段（0〜2）。
  final Shot? art;
  final int stage;

  /// 球の種類のかわりに見せる名前。
  final Say? name;

  Stroke as({Ball? ball, Shot? art, int? stage, Say? name}) =>
      Stroke(text, mine: mine, end: end, serve: serve, ball: ball ?? this.ball, art: art ?? this.art, stage: stage ?? this.stage, name: name ?? this.name);

  /// 決着の判定。3D に出る言葉と同じ。まだ続く球には無い。
  Say call({bool double = false}) => double
      ? const Say('ダブルフォルト', 'Double fault')
      : switch (end) {
          End.into => serve ? const Say('エース', 'Ace') : const Say('決まった', 'Winner'),
          End.net => const Say('ネット', 'Net'),
          _ => const Say('アウト', 'Out'),
        };

  Map<String, Object> get json => {
        'text': '$text', 'mine': mine, 'end': end.name, 'serve': serve, //
        if (art case final a?) ...{'art': a.name, 'level': stage},
        if (ball case final b?) ...{'kind': b.kind.name, 'kmh': b.kmh, 'rpm': b.rpm, 'name': '${name ?? b.kind.label}', 'spin': '${b.spin} ${b.turns}'},
      };
}

/// 必殺技がぶつかる1点。[mine] は自分の技、[foe] は相手の技。どちらかは必ずある。
/// 自分の技は必ず決まる。相手の技と重なったら、相手の技を自分の技で打ち抜く。
List<Stroke> artRally(Shot shot, bool won, Random rng, {required bool serving, int? mine, (Shot, int)? foe}) {
  final serves = serving && serveShots.contains(shot);
  final list = [
    if (serving && !serves) ...[_plainServe, Stroke(_pick(rng, _replies), mine: false)],
  ];
  Stroke my([End end = End.on, Say? text]) => Stroke(text ?? (end == End.on ? _opening(shot) : _finish(shot, rng)), mine: true, serve: serves, end: end, art: mine == null ? null : shot, stage: mine ?? 0);
  assert(won || mine == null);
  // サーブの技は、相手が構える前に決まる
  if (mine != null && serves) return [my(End.into)];
  if (foe case (final art, final stage) when mine != null) {
    return [
      if (serving) _plainServe else Stroke(_pick(rng, _again), mine: true),
      Stroke(const Say('相手の必殺技が来る！', 'Here comes their special!'), mine: false, end: End.on, art: art, stage: stage),
      my(End.into),
    ];
  }
  if (foe case (final art, final stage)) {
    list.add(my());
    list.add(Stroke(won ? const Say('相手の必殺技が来る！', 'Here comes their special!') : const Say('相手の必殺技が、コートを貫いた……', 'Their special tears through the court…'),
        mine: false, end: won ? End.on : End.into, art: art, stage: stage));
    if (won) list.add(const Stroke(Say('必殺技を、真っ向から打ち返した！', 'You hit their special straight back!'), mine: true, end: End.into));
    return list;
  }
  if (shot == Shot.twentyBalls) {
    list.addAll([my(), for (var i = 0; i < 2; i++) ...[Stroke(_pick(rng, _replies), mine: false), Stroke(_pick(rng, _again), mine: true)]]);
    return list..add(Stroke(_pick(rng, _foeMiss), mine: false, end: End.net));
  }
  return list..add(my(End.into));
}

/// サーブで始まる打ち方。静かな深呼吸は、自分のサーブならサーブとして打つ。
const serveShots = {Shot.bigServe, Shot.spinServe, Shot.serveVolley, Shot.untouchable, Shot.deepBreath};

/// 選んだ打ち方から決着まで。決めにいく打ち方の多くは、その1打で終わる。
/// 自分のサーブの場面だけサーブから始まる。[second] なら、もう外せない2本目。
List<Stroke> rallyOf(Shot shot, bool won, Random rng, {Turn turn = Turn.any, bool second = false}) {
  if (turn == Turn.serving) {
    return serveShots.contains(shot) ? _serving(shot, won, rng, second) : [_plainServe, Stroke(_pick(rng, _replies), mine: false), ..._hitting(shot, won, rng)];
  }
  return _hitting(shot, won, rng);
}

T _pick<T>(Random rng, List<T> from) => from[rng.nextInt(from.length)];

const _plainServe = Stroke(Say('サーブを入れて、打ち合いへ。', 'The serve goes in and the rally begins.'), mine: true, serve: true);
const _secondServe = Stroke(Say('二本目は、入れにいくしかない。', 'The second one simply has to go in.'), mine: true, serve: true);

List<Stroke> _serving(Shot shot, bool won, Random rng, bool second) {
  final r = rng.nextDouble(), serve = Stroke(_opening(shot), mine: true, serve: true);
  final reply = Stroke(_pick(rng, _replies), mine: false), beaten = Stroke(_pick(rng, _returned), mine: false, end: End.into);
  final fast = shot == Shot.bigServe;
  if (shot == Shot.serveVolley) {
    if (won) return [serve, reply, Stroke(_pick(rng, _volleys), mine: true, end: End.into)];
    return r < .7
        ? [serve, Stroke(_pick(rng, _passed), mine: false, end: End.into)]
        : [serve, reply, Stroke(_pick(rng, _netted), mine: true, end: End.net)];
  }
  if (won) {
    if (shot.signature || (fast && r < .65)) return [Stroke(_pick(rng, _aces), mine: true, serve: true, end: End.into)];
    if (fast || r < .5) return [serve, Stroke(_pick(rng, _returnMiss), mine: false, end: End.net)];
    return [serve, reply, Stroke(_pick(rng, _finishes), mine: true, end: End.into)];
  }
  if (!shot.signature && r < (fast ? .5 : .25)) {
    final miss = Stroke(second ? const Say('入らない。ダブルフォルト……', 'Out. Double fault…') : const Say('わずかに外れた。フォルト。', 'Just out. Fault.'), mine: true, serve: true, end: fast ? End.long : End.net);
    return second ? [miss] : [miss, _secondServe, beaten];
  }
  return r < .75 ? [serve, beaten] : [serve, reply, Stroke(_pick(rng, _netted), mine: true, end: End.net)];
}

List<Stroke> _hitting(Shot shot, bool won, Random rng) {
  final r = rng.nextDouble(), open = Stroke(_opening(shot), mine: true);
  Stroke reply() => Stroke(_pick(rng, _replies), mine: false);
  Stroke again() => Stroke(_pick(rng, _again), mine: true);
  final direct = Stroke(_finish(shot, rng), mine: true, end: End.into);
  final foeMiss = Stroke(_pick(rng, _foeMiss), mine: false, end: End.net), foeWinner = Stroke(_pick(rng, _foeWinner), mine: false, end: End.into);
  switch (shot) {
    // 粘る。どちらかが先に崩れるまで続く
    case Shot.lob when won && r < .4:
      return [direct];
    case Shot.rally || Shot.blockReturn || Shot.lob || Shot.twentyBalls:
      final long = [open, reply(), again(), if (shot == Shot.twentyBalls) ...[reply(), again()]];
      return won
          ? [...long, foeMiss]
          : r < .5
              ? [...long, foeWinner]
              : [...long.take(long.length - 1), Stroke(_pick(rng, _netted), mine: true, end: End.net)];
    // 前へ出て、次のボレーで決める
    case Shot.approach:
      if (won) return [open, reply(), Stroke(_pick(rng, _volleys), mine: true, end: End.into)];
      return r < .65 ? [open, Stroke(_pick(rng, _passed), mine: false, end: End.into)] : [open, reply(), Stroke(_pick(rng, _netted), mine: true, end: End.net)];
    // 決めにいく
    default:
      if (won) {
        if (shot.signature || r < .7) return [direct];
        return r < .85 ? [open, foeMiss] : [open, reply(), Stroke(_pick(rng, _finishes), mine: true, end: End.into)];
      }
      final wide = shot.style == Style.power;
      return r < .6 ? [Stroke(_pick(rng, wide ? _long : _netted), mine: true, end: wide ? End.long : End.net)] : [open, foeWinner];
  }
}

/// ふつうの1点。[winner] は、決めて終わる（true）か、負けた側のミスで終わる（false）か。無ければくじ。必ずサーブから始まる。[length] が大きいほど長く続く。[second] は1本目のサーブを外した点、[heavy] は受けた側の返球がミスになる点。文は出さない。
List<Stroke> pointOf(bool won, bool server, Random rng, {bool ace = false, bool fault = false, bool heavy = false, int length = 1, bool second = false, bool? winner}) {
  const none = Say('', '');
  Stroke serve([End end = End.on]) => Stroke(none, mine: server, end: end, serve: true);
  End out() => rng.nextBool() ? End.net : End.long;
  if (ace) return [if (second) serve(out()), serve(End.into)];
  if (fault) return [serve(out()), serve(out())];
  final list = [if (second) serve(out()), serve()];
  // サーブの強さだけで、返球がミスになる
  if (heavy) return list..add(Stroke(none, mine: !server, end: out()));
  // 決めた側が打つか、負けた側が外すか。その人の番で終わるまで続ける
  final coin = rng.nextBool(), clean = winner ?? coin, last = clean ? won : !won, extra = min(3, rng.nextInt(2) + length ~/ 2);
  var turn = !server;
  for (var i = 0; i < extra || turn != last; i++, turn = !turn) {
    list.add(Stroke(none, mine: turn));
  }
  return list..add(Stroke(none, mine: last, end: clean ? End.into : out()));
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
  Say('しびれを切らした強打が、ネットに刺さった！', 'They force it, straight into the net!'),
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
  Say('ラケットの端に当たり、ネットへ……', 'Off the frame and into the net…'),
];

const _aces = [
  Say('エース！ 相手は一歩も動けない！', 'Ace! They can\'t even move!'),
  Say('角に突き刺さった。エース！', 'Right in the corner. Ace!'),
];

const _returnMiss = [
  Say('速さに押されて、返球がネットにかかった！', 'Rushed by the pace, the return hits the net!'),
  Say('返すだけで精いっぱい。ネットに落ちた！', 'They barely reach it. Into the net!'),
];

const _returned = [
  Say('踏み込んだ返球に、打ち抜かれた……', 'They step in and the return flies past…'),
  Say('待たれていた。返球が足もとを抜ける……', 'They were waiting. The return is past you…'),
];

const _volleys = [
  Say('前で待っていた。ボレーで決めた！', 'Waiting at the net, you put the volley away!'),
  Say('浮いた球を、ネットぎわで押し込んだ！', 'It floats, and you punch it away!'),
];

const _passed = [
  Say('前に出た横を、抜かれた……', 'They pass you at the net…'),
  Say('足もとから、すれすれを通された……', 'Threaded past you by inches…'),
];

const _finishes = [
  Say('ライン際に落ちた！', 'It lands on the line!'),
  Say('相手は一歩も動けない！', 'They can\'t even move!'),
  Say('空いたコートに決めた！', 'Put away into the open court!'),
];

Say _finish(Shot s, Random rng) => switch (s) {
      Shot.drop || Shot.fingertip => const Say('ネットの向こうに、そっと落ちた！', 'It dies just over the net!'),
      Shot.lob => const Say('追いつけない。ベースラインの内側に落ちた！', 'They can\'t get back. It drops just inside the baseline!'),
      Shot.attackReturn || Shot.stepIn => const Say('返球がそのまま抜けた！ リターンエース！', 'Straight past them! A return winner!'),
      _ => _pick(rng, _finishes),
    };
