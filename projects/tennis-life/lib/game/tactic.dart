import '../l10n.dart';
import 'data.dart';

/// 打ち合いの組み立て。5つの相性は輪になっていて、どれも2つに強く、2つに弱い。
enum Scheme {
  attack(Say('攻め込む', 'Attack'), Say('早く決めにいく', 'End it early'), Style.power, [Ability.forehand, Ability.serve], 0, .02, .01),
  grind(Say('粘る', 'Grind'), Say('拾って走らせる', 'Chase and make them run'), Style.grinder, [Ability.stamina, Ability.footwork], 3, .09, .1),
  net(Say('前に出る', 'Net'), Say('ネットで終わらせる', 'Finish at the net'), Style.net, [Ability.net, Ability.footwork], 0, .04, .02),
  counter(Say('受けて返す', 'Counter'), Say('相手の力を使う', 'Use their pace'), Style.allRound, [Ability.backhand, Ability.returning], 2, .03, .03),
  mix(Say('揺さぶる', 'Mix it up'), Say('短い球と高い球', 'Short balls and high ones'), Style.allRound, [Ability.mental, Ability.backhand], 2, .03, .08);

  const Scheme(this.label, this.note, this.style, this.uses, this.length, this.mine, this.theirs);
  final Say label, note;
  final Style style;
  final List<Ability> uses;

  /// 打ち合いの長さと、1点ごとの自分・相手の疲れ。
  final int length;
  final double mine, theirs;

  List<Scheme> get beats => switch (this) {
        attack => const [grind, mix],
        grind => const [mix, counter],
        net => const [attack, grind],
        counter => const [net, attack],
        mix => const [counter, net],
      };

  /// これに強い2つ。
  List<Scheme> get beaters => [for (final s in values) if (s.beats.contains(this)) s];

  /// 12歳の始めから使える2つ。残りは練習で覚える。
  static List<Scheme> first(Style s) => switch (s) {
        Style.power => const [attack, counter],
        Style.grinder => const [grind, counter],
        Style.net => const [net, mix],
        Style.allRound => const [counter, mix],
      };

  /// 相手がこれをしているときの見え方。
  Say get seen => switch (this) {
        attack => const Say('強打で攻めてきている', 'They are swinging hard'),
        grind => const Say('下がって粘っている', 'They sit back and chase'),
        net => const Say('前に詰めてきている', 'They keep closing in on the net'),
        counter => const Say('こちらの強い球を待っている', 'They wait for your pace'),
        mix => const Say('短い球と高い球で揺さぶっている', 'They mix short balls and high ones'),
      };
}

/// 前に戦って分かったこと。いちばん点を取れた組み立てと、その打った数・取った点。
/// これがある相手は、弱い側とふだんの組み立ても分かっている。
typedef Note = (Scheme, int, int);

/// ねらう所。
enum Target {
  fore(Say('フォア', 'Forehand')),
  back(Say('バック', 'Backhand')),
  body(Say('体の正面', 'Body'));

  const Target(this.label);
  final Say label;
  Target get other => this == fore ? back : this == back ? fore : body;
}

const serveNames = [Say('入れにいく', 'Safe'), Say('ふつう', 'Normal'), Say('攻める', 'Go big')];
const returnNames = [Say('下がる', 'Deep'), Say('ふつう', 'Normal'), Say('前で打つ', 'Step in')];

/// 自分の作戦。[serve] と [ret] は 0〜2 で、大きいほど強気。
class Tactic {
  const Tactic({this.scheme = Scheme.attack, this.aim = Target.body, this.serve = 1, this.ret = 1});
  final Scheme scheme;
  final Target aim;
  final int serve, ret;

  Tactic copy({Scheme? scheme, Target? aim, int? serve, int? ret}) =>
      Tactic(scheme: scheme ?? this.scheme, aim: aim ?? this.aim, serve: serve ?? this.serve, ret: ret ?? this.ret);

  bool same(Tactic t) => scheme == t.scheme && aim == t.aim && serve == t.serve && ret == t.ret;

  /// 練習で覚えた打ち方が、この作戦で出るか。
  bool uses(Shot s, {required bool serving}) => switch (s) {
        Shot.bigServe => serving && serve == 2,
        Shot.spinServe => serving && serve == 0,
        Shot.attackReturn => !serving && ret == 2,
        Shot.blockReturn => !serving && ret == 0,
        Shot.line || Shot.cross => scheme == Scheme.attack,
        Shot.approach || Shot.serveVolley => scheme == Scheme.net,
        Shot.rally => scheme == Scheme.grind,
        Shot.backLine => scheme == Scheme.counter,
        _ => scheme == Scheme.mix,
      };

  /// 相手の癖を突いているか。
  bool hits(Habit h, {required bool serving}) => switch (h) {
        Habit.slowForward => scheme == Scheme.mix || scheme == Scheme.net,
        Habit.shallowBack => aim == Target.back,
        Habit.earlyNet => scheme == Scheme.counter || scheme == Scheme.mix,
        Habit.softSecond => !serving && ret == 2,
        Habit.leansEarly => aim == Target.body,
        Habit.impatient => scheme == Scheme.grind || scheme == Scheme.counter,
        Habit.standsBack => scheme == Scheme.net || serving && serve == 0,
        Habit.latePace => scheme == Scheme.attack || serving && serve == 2,
      };
}

/// 癖に効く手。ベンチで、見抜いた癖に添える。
Say cureOf(Habit h) => switch (h) {
      Habit.slowForward => const Say('「揺さぶる」「前に出る」が効く', 'Mix or Net works'),
      Habit.shallowBack => const Say('バックねらいが効く', 'Aim at the backhand'),
      Habit.earlyNet => const Say('「受けて返す」「揺さぶる」が効く', 'Counter or Mix works'),
      Habit.softSecond => const Say('リターンを前で打つと効く', 'Step in on the return'),
      Habit.leansEarly => const Say('体の正面ねらいが効く', 'Aim at the body'),
      Habit.impatient => const Say('「粘る」「受けて返す」が効く', 'Grind or Counter works'),
      Habit.standsBack => const Say('「前に出る」か、入れにいくサーブが効く', 'Net or a safe serve works'),
      Habit.latePace => const Say('「攻め込む」か、攻めるサーブが効く', 'Attack or a big serve works'),
    };

/// その点を分けた理由。
enum Why { scheme, aim, body, covered, open, habit, serve, ret, legs, fit, skill, go, ace, fault, none }

/// 1点を分けた理由を、ひとことで。
Say reasonOf(Why why, bool won, {required bool serving, required Tactic my, required Scheme foe, Habit? habit, Skill? skill, int turn = 0}) {
  final ja = my.aim.label.ja, en = my.aim.label.en.toLowerCase();
  return switch (why) {
    Why.scheme => won ? _won(my.scheme, foe) : _lost(my.scheme, foe),
    Why.aim => won
        ? Say('$jaへ集めた球が、浅く返ってきた', 'Aimed at the $en, the reply fell short')
        : Say('$jaへ打つと、いい球が返ってくる', 'Their $en answers with a good ball'),
    Why.body => won ? const Say('体の正面へ。相手が詰まった', 'Into the body. They were jammed') : const Say('正面の球を、楽に打たれた', 'Straight at them, and they hit it freely'),
    Why.covered => Say('$jaを読まれて、待たれていた', 'They were waiting on the $en side'),
    Why.open => Say('待っていた逆、$ja側ががら空き', 'They guarded the other side. The $en was open'),
    Why.habit => switch (habit!) {
        Habit.slowForward => const Say('短い球へ、一歩目が遅れた', 'Late off the mark to a short ball'),
        Habit.shallowBack => const Say('バックが、また浅くなった', 'The backhand landed short again'),
        Habit.earlyNet => const Say('前に詰めすぎた裏が空いた', 'They crowded in and left space behind'),
        Habit.softSecond => const Say('甘い二本目を、たたいた', 'You punished a soft second serve'),
        Habit.leansEarly => const Say('先に動いた相手が、詰まった', 'They moved early and got jammed'),
        Habit.impatient => const Say('長くなって、相手が焦れた', 'The rally ran long and they lost patience'),
        Habit.standsBack => const Say('下がった相手の前に落とした', 'They stood too deep. You used the space'),
        Habit.latePace => const Say('速い球に、振り遅れた', 'They were late on the pace'),
      },
    Why.serve => switch ((won, my.serve)) {
        (true, 2) => const Say('前で待つ相手を、速いサーブで押した', 'They crept in, and the big serve rushed them'),
        (true, _) => const Say('下がった相手の前に、ゆるく落とした', 'They stood deep, and the slow serve died short'),
        (_, 2) => const Say('下がった相手に、速いサーブを返された', 'From deep, they handled the big serve'),
        _ => const Say('ゆるいサーブを、前でたたかれた', 'They stepped in on the safe serve'),
      },
    Why.ret => switch ((won, my.ret)) {
        (true, 2) => const Say('前に入ったリターンが決まった', 'You stepped in and the return landed'),
        (true, _) => const Say('下がって、速いサーブを返しきった', 'From deep, you got the fast serve back'),
        (_, 2) => const Say('前で構えて、差し込まれた', 'You stood in and got jammed'),
        (_, 0) => const Say('下がった分、主導権を取られた', 'You stood deep and gave up the initiative'),
        _ => const Say('リターンが浅くなった', 'The return fell short'),
      },
    Why.legs => won ? const Say('相手の足が、もう止まっている', 'Their legs are gone') : const Say('あと一歩、足が出ない', 'One step short. Your legs are heavy'),
    Why.fit => won
        ? Say('得意の「${my.scheme.label.ja}」で押し切った', '${my.scheme.label.en} is your game, and it showed')
        : Say('「${my.scheme.label.ja}」は、まだ苦手だ', '${my.scheme.label.en} is still a weakness'),
    Why.skill => Say('練習した「${skill!.label.ja}」が決まった', 'Practice paid off: ${skill.label.en}'),
    Why.go => won ? const Say('勝負をかけた1本が決まった', 'You went for it, and it came off') : const Say('勝負をかけたが、取れなかった', 'You went for it, and it got away'),
    Why.ace => won ? const Say('サービスエース', 'Ace') : const Say('サービスエースを取られた', 'They serve an ace'),
    Why.fault => won ? const Say('相手のダブルフォルト', 'They double-fault') : const Say('ダブルフォルト', 'Double fault'),
    Why.none => won
        ? const [Say('相手の球が、わずかに外れた', 'Their shot just missed'), Say('打ち合いを制した', 'You won the rally'), Say('ライン際に決まった', 'It caught the line')][turn % 3]
        : _doing(foe)[turn % 2],
  };
}

Say _won(Scheme my, Scheme foe) => switch ((my, foe)) {
      (Scheme.attack, Scheme.grind) => const Say('下がった相手を、力で打ち抜いた', 'They sat back, and you hit through them'),
      (Scheme.attack, _) => const Say('浮いた短い球を、たたき込んだ', 'You crushed a floating short ball'),
      (Scheme.net, Scheme.attack) => const Say('強打される前に詰めて、決めた', 'You closed in before they could swing'),
      (Scheme.net, _) => const Say('返すだけの球を、ネットで止めた', 'A soft reply, put away at the net'),
      (Scheme.counter, Scheme.net) => const Say('詰めてきた相手の横を抜いた', 'You passed them as they closed in'),
      (Scheme.counter, _) => const Say('相手の強打を、そのまま打ち返した', 'You sent their pace straight back'),
      (Scheme.mix, Scheme.counter) => const Say('力のない球に、相手が崩れた', 'No pace to use, and they broke down'),
      (Scheme.mix, _) => const Say('前に出た相手の頭の上を越した', 'You lifted it over their head'),
      (Scheme.grind, Scheme.mix) => const Say('短い球にも、全部追いついた', 'You ran down every short ball'),
      (Scheme.grind, _) => const Say('強い球を渡さない。相手が先に焦れた', 'No pace to feed on. They cracked first'),
    };

Say _lost(Scheme my, Scheme foe) => switch ((my, foe)) {
      (Scheme.grind, Scheme.attack) => const Say('下がったところを、強打で抜かれた', 'You sat back, and they hit through you'),
      (Scheme.grind, _) => const Say('返した球を、ネットで止められた', 'Your reply was cut off at the net'),
      (Scheme.mix, Scheme.attack) => const Say('短くした球を、強くたたかれた', 'They crushed your short ball'),
      (Scheme.mix, _) => const Say('短い球を、全部拾われた', 'They reached every short ball'),
      (Scheme.attack, Scheme.net) => const Say('打つ前に、前へ詰められていた', 'They closed in before you could swing'),
      (Scheme.attack, _) => const Say('強打を、そのまま打ち返された', 'They sent your pace straight back'),
      (Scheme.net, Scheme.counter) => const Say('前に出た横を、抜かれた', 'They passed you at the net'),
      (Scheme.net, _) => const Say('前に出た頭の上を、越された', 'They lifted it over your head'),
      (Scheme.counter, Scheme.mix) => const Say('力のない球で、待ちを外された', 'No pace to use. Your timing was gone'),
      (Scheme.counter, _) => const Say('ゆるい球が続き、先に崩れた', 'Slow ball after slow ball, and you cracked'),
    };

/// 決め手のない1点。相手が何をしているかの手がかりになる。
List<Say> _doing(Scheme foe) => switch (foe) {
      Scheme.attack => const [Say('相手が早めに強打してきた', 'They pulled the trigger early'), Say('相手は振り抜いてくる', 'They are swinging freely')],
      Scheme.grind => const [Say('相手は深く下がって返すだけ', 'They just send it back from deep'), Say('相手がどこまでも拾ってくる', 'They chase everything down')],
      Scheme.net => const [Say('相手がネットへ詰めてきた', 'They charged the net'), Say('相手は前に出たがっている', 'They want to come forward')],
      Scheme.counter => const [Say('相手はこちらの強打を待っている', 'They are waiting for your big shot'), Say('相手は打たずに、待って返した', 'They held back and redirected')],
      Scheme.mix => const [Say('短い球と高い球を混ぜてきた', 'They mixed short balls with high ones'), Say('相手が球の長さを変えてくる', 'They keep changing the depth')],
    };
