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

  /// 自分が使う2つ（前が重い）と、相手が試される2つ。
  List<Facet> get facets => switch (this) {
        attack => const [Facet.forePower, Facet.servePace],
        grind => const [Facet.foreSteady, Facet.footReach],
        net => const [Facet.netVolley, Facet.netApproach],
        counter => const [Facet.backSteady, Facet.returnBlock],
        mix => const [Facet.backSlice, Facet.foreAngle],
      };
  List<Facet> get tests => Facet.tested.sublist(index * 2, index * 2 + 2);

  List<Scheme> get beats => switch (this) {
        attack => const [grind, mix],
        grind => const [mix, counter],
        net => const [attack, grind],
        counter => const [net, attack],
        mix => const [counter, net],
      };

  /// これに強い2つ。
  List<Scheme> get beaters => [for (final s in values) if (s.beats.contains(this)) s];

  /// 12歳の始めから使える2つ。残りは練習で覚える。2つ合わせても5つのうち3つにしか勝てない組にして、覚える意味を残す。
  static List<Scheme> first(Style s) => switch (s) {
        Style.power => const [attack, grind],
        Style.grinder => const [grind, mix],
        Style.net => const [net, attack],
        Style.allRound => const [counter, net],
      };

  /// 相手がこれをしているときの見え方。
  Say get seen => switch (this) {
        attack => const Say('強打で攻めてきている', 'They\'re swinging hard'),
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
extension Opening on Opponent {
  /// 弱い所に通る組み立てと、それに使う能力。
  Scheme get opening => Scheme.values[Facet.tested.indexOf(soft) ~/ 2];
  bool softTo(Ability? a) => opening.uses.contains(a);
}

/// 覚えたスキルで取った1点のひとこと。
Say skilled(Skill k, int turn) => switch (turn % 3) {
      0 => Say('練習した「${k.label.ja}」が決まった', 'Practice paid off: ${k.label.en}'),
      1 => Say('「${k.label.ja}」。身についた形で取った', '${k.label.en}. Second nature by now'),
      _ => Say('ここで「${k.label.ja}」が出た', 'And there it was: ${k.label.en}'),
    };

enum Why { scheme, aim, body, covered, open, habit, serve, ret, legs, fit, skill, prep, focus, go, ace, fault, none, heavy }

/// その文が、決めた球（true）と、負けた側のミス（false）のどちらを言っているか。どちらでもよければ null。
/// 映す打ち合いと文を食い違わせないために使う。
bool? endingOf(Say text, bool won) {
  final t = text.ja;
  if (won) {
    if (RegExp(r'ミス|崩れ|焦れ|焦|詰ま|ぶれ|外れ|荒れ|乱れ|振り遅|間に合わ|下を向い|つんのめ|振り切れな|待てなかった|返せない').hasMatch(t)) return false;
    if (RegExp(r'抜い|たたい|たたき|たたいた|決まった|決めた|越し|沈め|落とし|止めた|終わらせた|届かない|動けなかった|見送|がら空き|裏が空い|浅く返|踏み込|打ち返した|逆へ返した|ライン|出た$|弾んだ|遅れた|打つ所が消え|止まっている|追ってこない').hasMatch(t)) return true;
  } else {
    if (RegExp(r'ミス|先に崩れ|振り切れな|つんのめ|差し込まれ|息が切れ|苦手だ|外された|受けきれなかった|打つ所が無い').hasMatch(t)) return false;
    if (RegExp(r'抜かれ|たたかれ|止められ|越され|打たれ|打ち返され|返され|落とされ|足が出ない|戻りが遅れ|先回り|待たれて|いい球|詰められ').hasMatch(t)) return true;
  }
  return null;
}

/// 1点を分けた理由を、ひとことで。[turn] で言い方が替わる。
Say reasonOf(Why why, bool won, {required bool serving, required Tactic my, required Scheme foe, Habit? habit, Skill? skill, int turn = 0}) {
  final ja = my.aim.label.ja, en = my.aim.label.en.toLowerCase();
  Say of(List<Say> l) => l[turn % l.length];
  return switch (why) {
    Why.scheme => won ? of([_won(my.scheme, foe), ..._pushing(my.scheme)]) : of([_lost(my.scheme, foe), ..._pushed(foe)]),
    Why.aim => won
        ? of([
            Say('$jaへ集めた球が、浅く返ってきた', 'Aimed at the $en, the reply fell short'),
            Say('$jaを突くと、面がぶれた', 'You went at the $en and the racket wobbled'),
            Say('$jaが、また詰まった', 'The $en jammed up again'),
          ])
        : of([
            Say('$jaへ打つと、いい球が返ってくる', 'Their $en answers with a good ball'),
            Say('$jaは、苦手ではなさそうだ', 'The $en doesn\'t look like a weakness'),
            Say('$jaから、気持ちよく打たれた', 'They swung freely from the $en'),
          ]),
    Why.body => won ? const Say('体の正面へ。相手が詰まった', 'Into the body. They were jammed') : const Say('正面の球を、楽に打たれた', 'Straight at them, and they hit it freely'),
    Why.covered => of([
        Say('$jaを読まれて、待たれていた', 'They were waiting on the $en side'),
        Say('打つ前から、$ja側に寄っていた', 'They leaned to the $en before you hit'),
        Say('また$ja。もう驚いてくれない', 'The $en again. No surprise left in it'),
        Say('$jaへの球に、先回りされた', 'They got to the $en side first'),
      ]),
    Why.open => of([
        Say('待っていた逆、$ja側ががら空き', 'They guarded the other side. The $en was open'),
        Say('逆を突いた。$ja側へ、動けなかった', 'Wrong-footed. They couldn\'t get back to the $en'),
      ]),
    Why.habit => of(switch (habit!) {
        Habit.slowForward => const [
            Say('短い球へ、一歩目が遅れた', 'Late off the mark to a short ball'),
            Say('前へ走らせると、面が下を向いた', 'Made to run in, they dumped it'),
            Say('ネット際の球に、届かない', 'They couldn\'t reach the ball by the net'),
          ],
        Habit.shallowBack => const [
            Say('バックが、また浅くなった', 'The backhand landed short again'),
            Say('短くなったバックを、踏み込んで打った', 'You stepped in on the short backhand'),
            Say('バックの球が、伸びてこない', 'No depth on that backhand'),
          ],
        Habit.earlyNet => const [
            Say('前に詰めすぎた裏が空いた', 'They crowded in and left space behind'),
            Say('出てくるのが早い。横を抜いた', 'In too soon. You passed them'),
            Say('前に出た足もとへ沈めた', 'You dipped it at their feet'),
          ],
        Habit.softSecond => const [
            Say('甘い二本目を、たたいた', 'You punished a soft second serve'),
            Say('二本目が、打ちごろに弾んだ', 'The second serve sat up nicely'),
            Say('二本目の前で、もう踏み込んでいた', 'You were already moving in on the second serve'),
          ],
        Habit.leansEarly => const [
            Say('先に動いた相手が、詰まった', 'They moved early and got jammed'),
            Say('逆へ動いた体に、球が食い込んだ', 'They leaned the wrong way and it ran into them'),
            Say('読みすぎた相手の、正面を突いた', 'They guessed, and you went right at them'),
          ],
        Habit.impatient => const [
            Say('長くなって、相手が焦れた', 'The rally ran long and they lost patience'),
            Say('あと1球を、相手が待てなかった', 'They couldn\'t wait one more ball'),
            Say('つなぐほど、相手の球が荒れる', 'The longer it goes, the wilder they get'),
          ],
        Habit.standsBack => const [
            Say('下がった相手の前に落とした', 'They stood too deep. You used the space'),
            Say('後ろに立つ相手に、前が広い', 'Standing that far back, they left the front open'),
            Say('短い球に、走りだしが遠い', 'Too far to run for the short one'),
          ],
        Habit.latePace => const [
            Say('速い球に、振り遅れた', 'They were late on the pace'),
            Say('速さに、面が間に合わない', 'The racket didn\'t get there in time'),
            Say('強く打つたび、返球が乱れる', 'Every hard ball shakes the reply'),
          ],
      }),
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
    Why.legs => of(won
        ? const [
            Say('相手の足が、もう止まっている', 'Their legs are gone'),
            Say('相手が、球を見送った', 'They watched the ball go by'),
            Say('相手の肩で息。追ってこない', 'They\'re breathing hard and let it go'),
          ]
        : const [
            Say('あと一歩、足が出ない', 'One step short. Your legs are heavy'),
            Say('追いついたが、振り切れなかった', 'You got there, but couldn\'t finish the swing'),
            Say('足が重い。戻りが遅れた', 'Heavy legs. Late getting back'),
            Say('長い打ち合いで、息が切れた', 'Out of breath in a long rally'),
          ]),
    Why.fit => won
        ? Say('得意の「${my.scheme.label.ja}」で押し切った', '${my.scheme.label.en} is your game, and it showed')
        : Say('「${my.scheme.label.ja}」は、まだ苦手だ', '${my.scheme.label.en} is still a weakness'),
    Why.skill => skilled(skill!, turn),
    Why.prep => of([
        Say('対策してきた。「${foe.label.ja}」の次の1球が見えていた', 'You prepared for this. You saw the next ball of their ${foe.label.en} coming'),
        const Say('練習で何度も見た形。体が先に動いた', 'You had seen this a hundred times in practice. Your body moved first'),
        Say('「${foe.label.ja}」への備えが効いた', 'Your prep for ${foe.label.en} paid off'),
      ]),
    Why.focus => of(const [
        Say('伸ばしてきた力が、弱い所に刺さった', 'The work you put in found their weak spot'),
        Say('狙いどおり。相手のいちばん嫌な球になった', 'As planned: the ball they hate most'),
        Say('練習の狙いが、この相手に通っている', 'What you trained is getting through to them'),
        Say('相手が、同じ所でまた崩れた', 'They cracked in the same place again'),
        Say('弱い所へ、もう1球。返せない', 'One more into the weak spot. No answer'),
        Say('練習どおりの1球で取った', 'Won it exactly the way you drilled it'),
      ]),
    Why.go => won ? const Say('勝負をかけた1本が決まった', 'You went for it, and it came off') : const Say('勝負をかけたが、取れなかった', 'You went for it, and it got away'),
    Why.ace => of(won
        ? const [Say('サービスエース', 'Ace'), Say('サーブだけで取った', 'Won on the serve alone')]
        : const [Say('サービスエースを取られた', 'They serve an ace'), Say('サーブに、触れなかった', 'You couldn\'t touch the serve')]),
    Why.fault => won ? const Say('相手のダブルフォルト', 'They double-fault') : const Say('ダブルフォルト', 'Double fault'),
    Why.heavy => of(won
        ? const [
            Say('サーブの速さに、相手が振り遅れた', 'The pace of your serve rushed them'),
            Say('サーブに押されて、相手の返球がミスになった', 'Your serve forced the error'),
            Say('サーブが食い込み、相手の面がぶれた', 'Your serve jammed them and the racket twisted'),
          ]
        : const [
            Say('速いサーブに、差し込まれた', 'Their serve jammed you'),
            Say('サーブの重さを、受けきれなかった', 'Their serve was too heavy to handle'),
            Say('サーブに押されて、返球がミスになった', 'Their serve forced your error'),
          ]),
    Why.none => won
        ? const [Say('相手の球が、わずかに外れた', 'Their shot just missed'), Say('打ち合いを制した', 'You won the rally'), Say('ライン際に決まった', 'It caught the line')][turn % 3]
        : of(_doing(foe)),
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

/// 組み立てが当たって取った点と、外して失った点の、ほかの言い方。
List<Say> _pushing(Scheme my) => switch (my) {
      Scheme.attack => const [Say('先に振り抜いて、守らせなかった', 'You swung first and never let them settle'), Say('強打の3本目で、崩れた', 'They broke on your third big hit')],
      Scheme.grind => const [Say('走って、返して、相手がミスした', 'Run, return, repeat. They missed'), Say('長くなるほど、こちらのものだ', 'The longer it goes, the more it is yours')],
      Scheme.net => const [Say('前に立つと、相手の打つ所が消えた', 'At the net, you left them nowhere to hit'), Say('短く触って、終わらせた', 'One soft touch, and it was over')],
      Scheme.counter => const [Say('相手の力を借りて、逆へ返した', 'You borrowed their pace and sent it the other way'), Say('待っていた球が来た', 'The ball you were waiting for')],
      Scheme.mix => const [Say('高い球のあとの短い球に、つんのめった', 'High, then short. They stumbled forward'), Say('同じ球が来ないので、振り切れない', 'Never the same ball twice, and they couldn\'t commit')],
    };

List<Say> _pushed(Scheme foe) => switch (foe) {
      Scheme.attack => const [Say('強打が続いて、受けきれなかった', 'Hit after hit, until you couldn\'t hold'), Say('先に打たれて、後手に回った', 'They struck first, and you were chasing')],
      Scheme.grind => const [Say('決めたはずの球が、また返ってきた', 'The winner you hit came back again'), Say('何本打っても終わらず、こちらがミスした', 'It wouldn\'t end, and you missed')],
      Scheme.net => const [Say('前に立たれて、打つ所が無い', 'They stood at the net, and there was no gap'), Say('ネットの前で、軽く落とされた', 'A soft touch at the net, and it died')],
      Scheme.counter => const [Say('強く打つほど、速く返ってくる', 'The harder you hit, the faster it returns'), Say('打たされていた', 'They let you do the hitting')],
      Scheme.mix => const [Say('短い球に、つんのめった', 'A short ball left you stumbling'), Say('毎回違う球で、振り切れない', 'Every ball is different. You couldn\'t commit')],
    };

/// 決め手のない1点。相手が何をしているかの手がかりになる。
List<Say> _doing(Scheme foe) => switch (foe) {
      Scheme.attack => const [Say('相手が早めに強打してきた', 'They pulled the trigger early'), Say('相手は振り抜いてくる', 'They\'re swinging freely')],
      Scheme.grind => const [Say('相手は深く下がって返すだけ', 'They just send it back from deep'), Say('相手がどこまでも拾ってくる', 'They chase everything down')],
      Scheme.net => const [Say('相手がネットへ詰めてきた', 'They charged the net'), Say('相手は前に出たがっている', 'They want to come forward')],
      Scheme.counter => const [Say('相手はこちらの強打を待っている', 'They\'re waiting for your big shot'), Say('相手は打たずに、待って返した', 'They held back and redirected')],
      Scheme.mix => const [Say('短い球と高い球を混ぜてきた', 'They mixed short balls with high ones'), Say('相手が球の長さを変えてくる', 'They keep changing the depth')],
    };
