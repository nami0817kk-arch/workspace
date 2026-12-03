import 'dart:math' as math;

import 'fighter.dart';
import 'ringsense.dart';
import 'ringcraft.dart';
import 'craft.dart';
import 'lang.dart';
import 'persona.dart';
import 'training.dart';
import 'rng.dart';
import 'stats.dart';

/// 作戦の軸1：距離
enum Range {
  inside('前に出る', 'Get inside', 'フック・アッパー・ボディが当たる。前に出る型ほど詰めやすい', 'Hooks, uppercuts and body shots land. Pressure styles close in best'),
  mid('中間', 'Mid range', 'どのパンチもそこそこ当たる', 'Every punch works a little'),
  outside('離れる', 'Stay outside', 'ジャブとストレートが当たる。足と腕の長さで距離を保つ', 'Jab and cross land. Feet and reach keep the distance');

  const Range(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 作戦の軸3：手数
enum Pace {
  high('手数多め', 'Volume', 0.66, -0.06, 0.0, '手数で押す。疲れやすく、1発は軽い', 'Outwork him. Tiring, lighter shots'),
  normal('普通', 'Normal', 0.52, 0.0, 0.0, '手数と強さの釣り合い', 'Balanced output'),
  big('一発狙い', 'Big shots', 0.38, 0.12, -0.02, '手数を減らして強く打つ。倒しやすいが判定では不利', 'Fewer, harder shots. Better for knockouts, worse on the cards');

  const Pace(this.ja, this.en, this.rate, this.power, this.acc, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  final double rate, power, acc; // 手数・強さ・当たりの補正
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 作戦の軸4：守り
enum Guard {
  block('ガード', 'High guard', '腕で受ける。顔のガード・ボディのガードが効く。手数が少し減る', 'Take it on the arms. Uses the guard ratings. Slightly fewer punches'),
  slip('よける', 'Slip and counter', '頭を振って外し、打ち返す。よける・読みが効く。ボディは守れない', 'Slip and fire back. Uses slipping and ring IQ. Does not cover the body'),
  clinch('クリンチ', 'Clinch', '近くで組みついて休む。息が戻るが、ジャッジの印象は悪い', 'Tie him up to rest. Recovers, but the judges do not like it'),
  counter('カウンター', 'Counter', '待って外させ、打ち返す。前に出て手数の多い相手に強い。離れてジャブを突く相手には何もできない',
      'Wait, make him miss, fire back. Beats pressure and volume. Useless against a jabber who stays outside');

  const Guard(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 戦い方10（作戦の4つの軸をまとめた形。選ぶと軸がそろい、その戦い方だけの効き目もある）
enum Way {
  jabOut('離れながらジャブ', 'Jab and move', '足とジャブで距離を保つ', 'Keep him on the end of the jab', [Stat.foot, Stat.jab, Stat.speed]),
  swarm('前に出て手数', 'Swarm', '前に出て、手数で押す', 'Walk forward and outwork him', [Stat.slip, Stat.hook, Stat.stamina]),
  counterWait('カウンター待ち', 'Counter-punch', '待って外させ、打ち返す', 'Wait, make him miss, fire back', [Stat.read, Stat.cross, Stat.speed]),
  trade('中間で打ち合い', 'Trade in the pocket', '中間の距離で強打を打ち合う', 'Stand in the pocket and trade', [Stat.power, Stat.cross, Stat.hook]),
  bodyAttack('ボディ攻め', 'Go to the body', '腹を叩いて足とスタミナを削る', 'Break him down to the body', [Stat.body, Stat.hook, Stat.stamina]),
  clinchRest('組みついて休む', 'Tie up and rest', '組みついて息を戻す。点は取れない', 'Hold and recover. Wins no rounds', [Stat.strength, Stat.stamina]),
  cutOff('追い詰める', 'Cut off the ring', '先回りしてロープ際へ追い込む', 'Cut off the ring and trap him', [Stat.ring, Stat.foot, Stat.strength]),
  duckIn('頭を振って潜る', 'Slip inside', '頭を振って懐に潜り込む', 'Slip and get inside', [Stat.slip, Stat.guardFace, Stat.hook]),
  hitRun('打って離れる', 'Hit and move', '打ったらすぐ離れ、打ち返させない', 'Score and get out before he answers', [Stat.foot, Stat.speed, Stat.cross]),
  upDown('上下の打ち分け', 'Mix head and body', '顔と腹を打ち分けて守りを散らす', 'Split the guard upstairs and down', [Stat.combo, Stat.body, Stat.read]);

  const Way(this.ja, this.en, this.descJa, this.descEn, this.keys);
  final String ja, en, descJa, descEn;
  final List<Stat> keys; // 主に効く能力
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);

  /// この戦い方の作戦
  GamePlan plan() {
    final p = switch (this) {
      Way.jabOut => GamePlan(range: Range.outside, punches: {Stat.jab, Stat.cross}, guard: Guard.slip),
      Way.swarm => GamePlan(range: Range.inside, punches: {Stat.hook, Stat.body}, pace: Pace.high),
      Way.counterWait => GamePlan(range: Range.mid, punches: {Stat.cross}, pace: Pace.big, guard: Guard.counter),
      Way.trade => GamePlan(range: Range.mid, punches: {Stat.cross, Stat.hook}),
      Way.bodyAttack => GamePlan(range: Range.inside, punches: {Stat.body, Stat.hook}),
      Way.clinchRest => GamePlan(range: Range.inside, punches: {Stat.jab}, guard: Guard.clinch),
      Way.cutOff => GamePlan(range: Range.inside, punches: {Stat.body, Stat.hook}, pace: Pace.high),
      Way.duckIn => GamePlan(range: Range.inside, punches: {Stat.hook, Stat.upper}, guard: Guard.slip),
      Way.hitRun => GamePlan(range: Range.outside, punches: {Stat.jab, Stat.cross}, guard: Guard.slip),
      Way.upDown => GamePlan(range: Range.mid, punches: {Stat.body, Stat.hook}),
    };
    p.way = this;
    return p;
  }

  /// 向き不向き：2＝◎・1＝○・0＝△（主に効く能力が、その選手の能力の平均よりどれだけ高いか）
  int fit(Fighter f) {
    final avg = Stat.values.map(f.value).reduce((a, b) => a + b) / Stat.values.length;
    final k = keys.map(f.value).reduce((a, b) => a + b) / keys.length;
    return k - avg >= 1.5 ? 2 : k - avg >= -0.5 ? 1 : 0;
  }

  String mark(Fighter f) => const ['△', '○', '◎'][fit(f)];
}

/// 作戦の軸2：主に使うパンチ（1〜2つ）の候補
const planPunches = [Stat.jab, Stat.cross, Stat.hook, Stat.upper, Stat.body];

String punchJa(Stat t) => switch (t) { Stat.jab => 'ジャブ', Stat.cross => 'ストレート', Stat.hook => 'フック', Stat.upper => 'アッパー', _ => 'ボディ' };
String punchEn(Stat t) => switch (t) { Stat.jab => 'jab', Stat.cross => 'cross', Stat.hook => 'hook', Stat.upper => 'uppercut', _ => 'body shot' };
String punchLabel(Stat t) => tr(punchJa(t), punchEn(t));

/// 試合の作戦：距離・主に使うパンチ・手数・守り＋狙わせる技
class GamePlan {
  GamePlan({this.range = Range.mid, Set<Stat>? punches, this.pace = Pace.normal, this.guard = Guard.block, this.aim}) : punches = punches ?? {Stat.jab, Stat.cross};
  Range range;
  final Set<Stat> punches;
  Pace pace;
  Guard guard;
  Tech? aim; // 覚えた技から1つを狙わせる
  Way? way; // 戦い方（軸を手で変えると外れる）
  Pacing pacing = Pacing.even; // ラウンドの配分
  Set<int> peaks = {}; // 山を作るラウンド

  GamePlan copy() => GamePlan(range: range, punches: Set.of(punches), pace: pace, guard: guard, aim: aim)
    ..way = way
    ..pacing = pacing
    ..peaks = Set.of(peaks);

  /// 型に合った作戦（相手と、結果だけのときの自分）
  factory GamePlan.forStyle(Style s, Rng rng) => switch (s) {
        Style.outBoxer => Way.jabOut.plan(),
        Style.infighter => Way.swarm.plan(),
        Style.bull => GamePlan(range: Range.inside, punches: {Stat.hook, Stat.upper}, pace: Pace.high),
        Style.slugger => GamePlan(range: Range.mid, punches: {Stat.cross, Stat.hook}, pace: Pace.big),
        Style.bodyPuncher => Way.bodyAttack.plan(),
        Style.counter => Way.counterWait.plan(),
        Style.boxerFighter => GamePlan(range: rng.chance(0.5) ? Range.mid : Range.outside, punches: {Stat.jab, Stat.cross}),
        Style.unorthodox => GamePlan(range: Range.values[rng.range(0, 2)], punches: {planPunches[rng.range(0, 4)]}, guard: Guard.slip),
        Style.pressure => Way.cutOff.plan(),
        Style.hitAway => Way.hitRun.plan(),
      };

  /// 一行で（実況・記録用）
  String get summary => tr('${way != null ? '${way!.ja}：' : ''}${range.ja}・${punches.map(punchJa).join('と')}・${pace.ja}・${guard.ja}${aim != null ? '・${aim!.ja}' : ''}',
      '${way != null ? '${way!.en}: ' : ''}${range.en} · ${punches.map(punchEn).join(' & ')} · ${pace.en} · ${guard.en}${aim != null ? ' · ${aim!.en}' : ''}');
}

/// ラウンドごとの採点と、その理由（自分の側から見て）
class RoundCard {
  RoundCard(this.round, this.points, this.ja, this.en);
  final int round;
  final List<List<int>> points; // ジャッジ3人 [自分, 相手]
  final String ja, en;
  String get reason => tr(ja, en);
}

/// 合間の手当て（2つまで）
enum Care {
  cut('傷を塞ぐ', 'Close the cut'),
  swelling('腫れを冷やす', 'Ice the swelling'),
  breath('水と息を整える', 'Water and breathe'),
  legs('足をほぐす', 'Work the legs'),
  arms('腕をほぐす', 'Loosen the arms'),
  cool('頭を冷やす', 'Cool his head');

  const Care(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 合間にかける言葉（性格と信頼で効き目が変わる）
enum Word {
  encourage('励ます', 'Encourage', 'いいぞ、その調子だ', 'Good, keep it up'),
  scold('叱る', 'Scold', '何をやってる！目を覚ませ', 'What are you doing? Wake up!'),
  calm('落ち着かせる', 'Calm him', '落ち着け。息をしろ。見えてるぞ', 'Easy. Breathe. You can see it'),
  keepGoing('このまま行け', 'Keep it going', 'このまま行け。お前のペースだ', 'Keep it going. This is your fight'),
  careful('油断するな', 'Stay sharp', '油断するな。一発もらえばひっくり返るぞ', 'Stay sharp. One punch can turn this around'),
  goForKo('倒しに行け', 'Go for the KO', '倒しに行け。もう相手は限界だ', 'Go and finish it. He has nothing left'),
  comeback('まだ取り返せる', 'You can still win', 'まだ取り返せる。一つずつ取り返すぞ', 'You can still win this. One round at a time'),
  rest('休め、組みつけ', 'Tie him up', 'このラウンドは休め。組みついて足を戻せ', 'Take this round off. Tie him up, get your legs back'),
  chinUp('顔を上げろ', 'Chin up', '顔を上げろ。お前はまだ立ってる', 'Chin up. You are still standing'),
  finish('次で仕留めろ', 'Finish him', '次のラウンドで仕留めろ。相手は効いてる', 'Finish him this round. He is hurt'),
  allIn('この3分に全部出せ', 'Leave it all out there', 'この3分に全部出せ。残すものは何もない', 'Leave it all in these three minutes'),
  // 戦う理由に合わせた言葉（その選手の理由が分かっている時だけ出る）
  rFamily('家族が見てるぞ', 'Your family is watching', '家族が見てるぞ。楽させてやるんだろ', "Your family is watching. You said you'd take care of them"),
  rProve('あいつらを黙らせろ', 'Shut them up', 'バカにした奴らを黙らせろ', 'Shut up everyone who laughed at you'),
  rFather('親父さんに見せるんだろ', 'Show your father', '親父さんに見せるんだろ。ここで負けてどうする', 'You wanted to show your father. Not like this'),
  rStrength('楽しめ。これが強いやつだ', 'Enjoy it', '楽しめ。これが強いやつだ。お前が望んだ相手だ', 'Enjoy it. This is the strong guy you wanted'),
  rFame('満員の客が見てるぞ', 'The whole crowd is watching', '満員の客が見てるぞ。名前を刻め', 'The whole place is watching. Make them remember you'),
  rHome('ジムのみんなが待ってる', 'The gym is waiting', 'ジムのみんなが待ってる。一緒に帰るぞ', 'Everyone at the gym is waiting. We go home together'),
  rExpect('背負うな。自分のために打て', 'Fight for yourself', '何も背負うな。自分のために打て', 'Put it all down. Fight for yourself');

  const Word(this.ja, this.en, this.lineJa, this.lineEn);
  final String ja, en, lineJa, lineEn;
  String get label => tr(ja, en);
}

/// ラウンド中の声かけ（1ラウンドに1回）
enum Shout {
  now('今だ！攻めろ', 'Now! Go!'),
  guard('ガード！固めろ', 'Guard up!'),
  away('下がれ！', 'Get out!'),
  finish('仕留めろ！', 'Finish him!'),
  clinch('組みつけ！', 'Tie him up!'),
  jab('ジャブ！', 'Jab!'),
  body('ボディだ！', 'Body!'),
  eyes('目を狙え！', 'Go for the eye!'),
  stopLegs('足を止めろ！', 'Take his legs!'),
  crushHand('利き手を潰せ！', 'Kill the power hand!'),
  circle('回れ！', 'Circle out!'),
  center('中央を取れ！', 'Take the centre!'),
  settle('落ち着け！', 'Settle down!');

  const Shout(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 相手の弱み（見抜くと作戦が当たる）
enum Weak {
  body('ボディを打たれると止まる', 'Wilts under body shots'),
  stamina('後半に息が上がる', 'Fades late'),
  rightHand('右の前に右肩が下がる（カウンターが当たる）', 'Drops his right shoulder before the right (counter it)'),
  chin('顎が弱い', 'Weak chin');

  const Weak(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

enum Method {
  ko('KO', 'KO'),
  tko('TKO', 'TKO'),
  decision('判定', 'Decision'),
  techDecision('負傷判定', 'Technical decision'),
  draw('引き分け', 'Draw'),
  techDraw('負傷引き分け', 'Technical draw'),
  dq('反則負け', 'Disqualification');

  const Method(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 試合中の1人分の状態
class Corner {
  Corner(this.f, {GamePlan? plan, double cutPenalty = 0})
      : plan = plan ?? GamePlan(),
        st = (100 - cutPenalty).clamp(40, 100).toDouble();
  final Fighter f;
  GamePlan plan;
  double hp = 100, body = 0, st;
  int cut = 0, downs = 0, downsRound = 0;
  int punchCuts = 0, buttCuts = 0, foulCuts = 0; // 傷のうち、パンチでできたもの・偶然のバッティングでできたもの・相手の故意のバッティングでできたもの
  Tech? lastTech; // 直前に振った派手な技（外すと打ち返されやすい）
  int landed = 0, thrown = 0, power = 0, landedRound = 0, powerRound = 0;
  Shout? shout;
  int shoutLeft = 0;
  int recentHeadHits = 0;
  double swell = 0; // 目の腫れ（読みが落ちる）
  double legs = 0, armL = 0, armR = 0; // 足・左腕・右腕のたまり（0〜100）
  GamePlan? basePlan; // 合間に決めた作戦（「落ち着け」で戻す）
  double rebound = 0; // 計量の後の戻し（kg）
  double spFam = 1; // 構えの違う相手への慣れ（0〜1）
  List<Quirk> quirks = []; // この選手の癖
  final Set<Quirk> seen = {}; // 相手に見抜かれた癖
  Stat? lastThrown; // 前に打ったパンチ（癖の場面）
  bool takeRound = false; // このラウンドは取りに行く
  int conduct = 1; // 素行（0 良い・1 ふつう・2 荒い）
  int deduct = 0, deductR = 0; // 減点（試合・このラウンド）
  final Set<Foul> warned = {};
  final List<Foul> fouls = [];
  String mode = ''; // 山場の判断（そのラウンドの残り）

  /// 前の手（右構えなら左）・後ろの手のたまり
  double arm(bool lead) => (f.stance == Stance.orthodox) == lead ? armL : armR;
  void addArm(bool lead, double v) {
    if ((f.stance == Stance.orthodox) == lead) {
      armL = math.min(100, armL + v);
    } else {
      armR = math.min(100, armR + v);
    }
  }
  double sharp = 0; // このラウンドの当たりの上乗せ（言葉が効いた）
  bool steady = false; // このラウンドは硬さが取れている
  bool koRound = false; // このラウンドは倒しに行く（強く打つが、打たれやすい）
  bool restRound = false; // このラウンドは休む（手を出さず組みつく）
  double lesson = 0; // 前の試合で同じ型の相手を振り返った（当たりの上乗せ）
  double poise = 0; // 王者の貫禄（防衛を重ねるほど落ち着いて当てる）
  double drive = 0; // 戦う理由の力を出す場面（当たりの上乗せ）
  double minHp = 100; // この試合でいちばん効いた時の体力（素質が分かる場面に使う）
  late final Set<RingTrait> rts = f.ring.toSet(); // 試合で分かる素質
  bool rt(RingTrait t) => rts.contains(t);
  bool chain = false; // 前の1発が当たった（連打のつながり）
  Stat? lastType; // 前に当たったパンチ（ワンツー・3連打）
  double moodSwing = 0; // 気分屋のラウンドごとの揺れ
  bool setupReady = false; // 腹に当てた直後（上下の打ち分けが効く）
  final List<int> judge = [0, 0, 0];
  // このラウンドの数字（合間に見せる）
  final Map<Stat, int> thrownR = {}, landedR = {};
  final Map<Stat, int> landedT = {}; // この試合でパンチごとに当てた数
  final Map<Tech, int> techLands = {}; // この試合で決めた技
  int rangeWonR = 0, rangeAllR = 0, dodgedR = 0, clinchR = 0;
  // 試合の合計（勝ち負けの理由に使う）
  int rangeWonT = 0, rangeAllT = 0;
  double bodyTaken = 0;

  int v(Stat s) => f.value(s);
  late final double avgStat = Stat.values.map(f.value).reduce((a, b) => a + b) / Stat.values.length; // 能力の平均（得意・不得意を見る）

  /// 部位の様子（数字は出さず、短い言葉で）
  String partsLine() {
    String lv(double x) => x >= 60 ? tr('重い', 'heavy') : x >= 30 ? tr('たまってきた', 'building') : tr('大丈夫', 'fine');
    return tr('頭 ${lv(100 - hp)}・ボディ ${lv(body)}・足 ${lv(legs)}・目 ${lv(swell)}・傷 ${cut == 0 ? '無し' : cut == 1 ? '浅い' : '深い'}・左腕 ${lv(armL)}・右腕 ${lv(armR)}',
        'Head ${lv(100 - hp)} · body ${lv(body)} · legs ${lv(legs)} · eye ${lv(swell)} · cut ${cut == 0 ? 'none' : cut == 1 ? 'shallow' : 'deep'} · left arm ${lv(armL)} · right arm ${lv(armR)}');
  }
  int get thrownRound => thrownR.values.fold(0, (a, b) => a + b);
  int get landedRoundAll => landedR.values.fold(0, (a, b) => a + b);
  double get rangeShareR => rangeAllR == 0 ? 0.5 : rangeWonR / rangeAllR;
}

/// 試合の流れの1行（実況）
/// 実況の行の種類
enum CallKind {
  play, // 試合の動き
  flow, // 流れのまとめ
  pundit, // 解説者
  crowd, // 会場
  ring, // リングアナ・レフェリー・ゴング
}

class Call {
  Call(this.ja, this.en, {this.side = -1, this.big = false, this.down = false, this.kind = CallKind.play});
  final String ja, en;
  final int side; // 0=自分 1=相手 -1=どちらでもない
  final bool big, down;
  final CallKind kind;
  String get text => tr(ja, en);
}

class BoutResult {
  BoutResult(this.winner, this.method, this.round, this.cards);
  final int winner; // 0=自分 1=相手 -1=引き分け
  final Method method;
  final int round;
  final List<List<int>> cards; // 3人のジャッジ [自分, 相手]
}

/// 試合を1場面ずつ進める（1ラウンド＝30場面）
class Bout {
  Bout({required Fighter me, required Fighter opp, required this.rounds, required this.rng, required this.oppWeak, this.weightPenaltyMe = 0, this.weightPenaltyOpp = 0, this.coachAbsent = false, this.big = false, this.careBonus = 0, this.waterCut = false, this.missedWeight = false, this.away = false, this.eye = 8})
      : c = [Corner(me, cutPenalty: weightPenaltyMe), Corner(opp, cutPenalty: weightPenaltyOpp)] {
    _plan(1);
  }

  final List<Corner> c;
  final int rounds;
  final Rng rng;
  final Weak oppWeak;
  final double weightPenaltyMe, weightPenaltyOpp;
  bool coachAbsent; // 会長がいない（結果だけ）と少し不利。途中からリングに向かうと消える
  double cornerPenalty = 0.012; // 会長がいないときの不利（担当トレーナーのセコンドの腕で変わる）
  final int eye; // 担当トレーナーの見る目（様子と採点の読みの正しさ）
  final bool big; // 大きな試合（大舞台で固まる性格に効く）
  final double careBonus; // 傷の手当てのうまさ（トレーナー上がりの会長）
  final bool waterCut; // 自分が水抜きで落とした（打たれ弱い）
  final bool missedWeight; // 自分が計量に失敗した（相手は当日楽）
  final bool away; // 敵地（ジャッジが相手寄り）
  bool homeChamp = false; // 国内での防衛戦（ジャッジが少し王者寄り）
  String punditName = ''; // 解説者（ジムの元選手が解説者になっていれば、その名前）
  bool familyWatch = false;
  int peak = -1; // 自分の選手の仕上がり（−1 は測っていない） // 家族が客席に来ている（戦う理由が家族・亡き父）
  int round = 1, moment = 0;
  int shoutsLeft = 1; // 1ラウンドに1回
  int ringSize = 1; // 0 狭い・1 ふつう・2 広い（試合の前に分かる）
  int crowd = 1; // 0 空席が目立つ・1 ふつう・2 満員
  List<Judge> panel = const []; // ジャッジ3人
  bool interactive = false; // 会長が見ている（山場で一時止める）
  bool trainerDecides = false; // セコンドを任せている（山場はトレーナーが判断）
  bool strictCoach = false; // 担当トレーナーが厳しい人（山場で攻める・タオルが遅い）
  int coachCare = 6; // 担当トレーナーのケア（タオルの的確さ）
  Crux? crux; // 今止まっている山場
  final Set<Crux> cruxUsed = {};
  int towelSide = -1; // タオルを投げた側
  String oppChangeJa = '', oppChangeEn = ''; // 相手が変えた作戦（合間に知らせる）
  bool oppChangeSeen = false; // トレーナーが気づいた
  bool neutralJudges = false; // 交渉で中立の国のジャッジ
  int hype = 0; // 前評判
  late int seed = c[1].f.id * 7919 + c[0].f.id * 31; // 試合ごとの種（見立て・一言の揺れ。試合の乱数は使わない）
  BoutResult? result;
  final List<Call> calls = [];
  final Set<Weak> found = {}; // 見抜いた相手の弱み
  final List<String> oppSigns = []; // 相手の様子（日本語・英語の対）
  final List<RoundCard> roundCards = []; // ラウンドごとの採点と理由
  Range dist = Range.mid; // 今の場面の距離
  static const momentsPerRound = 30;

  bool get over => result != null;
  bool get betweenRounds => moment == 0 && round > 1 && !over;

  void _say(String ja, String en, {int side = -1, bool big = false, bool down = false, CallKind kind = CallKind.play}) => calls.add(Call(ja, en, side: side, big: big, down: down, kind: kind));

  /// 解説者の一言（元世界王者）
  void _pundit(String ja, String en) {
    if (punditLines >= rounds * 2) return; // 言いすぎない
    punditLines++;
    calls.add(Call(punditName.isEmpty ? '解説「$ja」' : '解説の$punditName「$ja」', punditName.isEmpty ? 'Analyst: "$en"' : 'Analyst $punditName: "$en"', kind: CallKind.pundit));
  }

  /// 会場の様子
  void _crowd(String ja, String en, {bool big = false}) => calls.add(Call(ja, en, kind: CallKind.crowd, big: big));

  /// 流れ（＋が自分の優勢）。当たりの強さで動き、少しずつ0へ戻る
  double momentum = 0;
  int _strongSide = -1; // はっきり優勢だった側（流れが変わったかを見る）
  int punditLines = 0;

  /// 優勢の棒（−1〜1。＋が自分）
  double get flowBar => (momentum / 8).clamp(-1.0, 1.0);

  void _swing(int a, double dmg) {
    momentum += (a == 0 ? 1 : -1) * dmg / 4;
    final side = momentum > 0 ? 0 : 1;
    if (momentum.abs() > 4.5) {
      if (_strongSide >= 0 && _strongSide != side) {
        _say('流れが変わった！${_n(side)}が盛り返す', 'The momentum swings! ${_n(side)} is fighting back', side: side, big: true, kind: CallKind.flow);
        _crowd('場内がどよめく', 'The crowd roars', big: true);
        _pundit('${_n(side)}が盛り返しました。ここが勝負所です', '${_n(side)} has turned it around. This is the moment');
      }
      _strongSide = side;
    }
  }

  String _n(int s) => c[0].f.name.familyJa == c[1].f.name.familyJa ? c[s].f.fullName : c[s].f.shortName;

  /// 作戦を形と状態で決める（相手はいつも。自分は結果だけのとき）
  void _plan(int s) {
    final o = c[s], me = c[1 - s];
    final p = GamePlan.forStyle(o.f.style, rng);
    if (o.hp < 35 || o.st < 25) {
      p.guard = Guard.clinch;
      p.pace = Pace.big;
    } else if (me.hp < 40) {
      p.range = Range.inside;
      p.pace = Pace.high;
    }
    if (s == 0 && found.contains(Weak.body)) {
      p.punches
        ..clear()
        ..addAll({Stat.body, Stat.hook});
    }
    if (o.f.techs.isNotEmpty) p.aim = o.f.techs.elementAt(rng.range(0, o.f.techs.length - 1));
    o.plan = p;
    o.basePlan = p.copy(); // 同じ物にしない（熱くなって作戦を忘れたかを比べる）
  }

  /// その戦い方に強い戦い方（③の表の「強い相手」）
  static Way counterWay(Way w) => switch (w) {
        Way.jabOut => Way.cutOff,
        Way.swarm => Way.counterWait,
        Way.counterWait => Way.jabOut,
        Way.trade => Way.hitRun,
        Way.bodyAttack => Way.jabOut,
        Way.clinchRest => Way.trade,
        Way.cutOff => Way.counterWait,
        Way.duckIn => Way.counterWait,
        Way.hitRun => Way.bodyAttack,
        Way.upDown => Way.swarm,
      };

  /// 作戦にいちばん近い戦い方
  static Way nearestWay(GamePlan p) =>
      p.way ??
      (p.guard == Guard.counter
          ? Way.counterWait
          : p.guard == Guard.clinch
              ? Way.clinchRest
              : p.range == Range.outside
                  ? Way.jabOut
                  : p.range == Range.inside
                      ? (p.punches.contains(Stat.body) ? Way.bodyAttack : Way.swarm)
                      : Way.trade);

  /// 試合前：上位・王者の陣営は、こちらの直近の戦い方に強い戦い方で来ることがある
  void studyUs(List<int> lastWays, double chance) {
    if (lastWays.isEmpty || !rng.chance(chance)) return;
    final counts = <int, int>{};
    for (final w in lastWays) {
      counts[w] = (counts[w] ?? 0) + 1;
    }
    final top = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    final p = counterWay(Way.values[top]).plan();
    p.aim = c[1].plan.aim;
    p.pacing = c[1].plan.pacing;
    c[1].plan = p;
    c[1].basePlan = p.copy();
    studied = true;
  }

  bool studied = false; // 相手の陣営がこちらを研究してきた

  /// 合間：相手の陣営が作戦を変える（上手さは読み・強さ・陣営の腕、揺れあり）
  void _adapt() {
    final o = c[1], me = c[0];
    final before = o.plan.way ?? nearestWay(o.plan);
    Way? to;
    final behind = scoreDiff;
    if (o.hp < 45 || o.st < 25) {
      to = rng.chance(0.5) ? Way.clinchRest : Way.hitRun;
    } else if (me.hp < 45) {
      to = rng.chance(0.5) ? Way.cutOff : Way.trade;
    } else if (round == rounds && behind > 0) {
      to = Way.swarm;
    } else if (behind >= 2 && rng.chance(0.35 + o.v(Stat.read) * 0.02)) {
      to = counterWay(me.plan.way ?? nearestWay(me.plan));
    }
    if (to == null || to == before) return;
    if (!rng.chance(0.55 + o.v(Stat.read) * 0.02)) return; // 変え損ねることもある
    final p = to.plan();
    p.aim = o.plan.aim;
    p.pacing = o.plan.pacing;
    p.peaks = o.plan.peaks;
    o.plan = p;
    o.basePlan = p.copy();
    oppChangeJa = to.ja;
    oppChangeEn = to.en;
    oppChangeSeen = rng.chance(0.4 + eye * 0.04); // 見る目が低いと見落とす
    if (oppChangeSeen) _pundit('${_n(1)}の陣営、作戦を変えてきましたね。${to.ja}です', '${_n(1)}\'s corner has changed it up: ${to.en.toLowerCase()}');
  }

  /// 声かけ。信頼と疲れ、性格で聞くかが決まる
  bool shout(Shout s) {
    if (shoutsLeft <= 0 || over) return false;
    shoutsLeft--;
    final f = c[0].f;
    var p = 0.45 + f.trust / 200 - (100 - c[0].st) / 400;
    if (f.has(Trait.cocky) && f.trust < 50) p -= 0.25;
    if (f.has(Trait.coachable)) p += 0.1;
    if (rng.chance(p.clamp(0.1, 0.95))) {
      c[0].shout = s;
      c[0].shoutLeft = 10;
      final did = switch (s) {
        Shout.now => ['一気に前へ出る', 'surges forward'],
        Shout.finish => ['ラッシュをかける', 'goes for the finish'],
        Shout.guard => ['ガードを固める', 'shells up'],
        Shout.away => ['距離を取る', 'backs off'],
        Shout.clinch => ['組みついて時間を稼ぐ', 'ties him up to buy time'],
        Shout.jab => ['ジャブを突いて組み立て直す', 'goes back to the jab'],
        Shout.body => ['ボディを狙い始めた', 'starts digging to the body'],
        Shout.eyes => ['相手の目を狙って顔を打ち始めた', 'goes after the eye'],
        Shout.stopLegs => ['腹を叩いて足を止めにいく', 'digs to the body to take his legs'],
        Shout.crushHand => ['相手の利き腕をガードの上から叩く', 'hammers the power arm through the guard'],
        Shout.circle => ['回り込んでロープ際から抜ける', 'circles off the ropes'],
        Shout.center => ['リングの真ん中を取りに行く', 'takes the centre of the ring'],
        Shout.settle => ['息をついて、作戦に戻った', 'takes a breath and goes back to the plan'],
      };
      if (s == Shout.settle && c[0].basePlan != null) c[0].plan = c[0].basePlan!.copy();
      _say('会長の声が届いた。${_n(0)}が${did[0]}', 'Your shout gets through. ${_n(0)} ${did[1]}', side: 0);
      return true;
    }
    _say('${_n(0)}には聞こえていない', '${_n(0)} doesn\'t hear you', side: 0);
    return false;
  }

  /// 採点の差（ジャッジ3人の平均。＋が自分）
  double get scoreDiff => [for (var j = 0; j < 3; j++) c[0].judge[j] - c[1].judge[j]].reduce((a, b) => a + b) / 3;

  /// ラウンド中の声かけ：状況でボタンが変わる（相手が効いている・自分が効いている・ふだん）
  List<Shout> shoutsFor() {
    final me = c[0], o = c[1];
    final hot = me.basePlan != null && me.plan.summary != me.basePlan!.summary; // 熱くなって作戦を忘れている
    final List<Shout> l;
    if (o.hp < 40 || o.downsRound > 0) {
      l = [Shout.finish, Shout.body, Shout.stopLegs, Shout.guard];
    } else if (me.hp < 45 || me.downsRound > 0) {
      l = [Shout.clinch, Shout.away, Shout.circle, Shout.guard];
    } else {
      l = [Shout.jab, Shout.body, Shout.guard, Shout.eyes, Shout.stopLegs, Shout.crushHand, Shout.center, Shout.circle];
    }
    return [...l, if (hot) Shout.settle];
  }

  /// 合間の言葉：流れで選べる言葉が変わる
  List<Word> wordsFor() {
    final me = c[0], o = c[1];
    final d = scoreDiff;
    final out = <Word>[];
    if (round == rounds && d.abs() <= 2) out.add(Word.allIn);
    if (o.hp < 45) out.add(Word.finish);
    if (me.hp < 50 || me.downsRound > 0) out.addAll([Word.rest, Word.chinUp]);
    out.addAll(d > 1
        ? [Word.keepGoing, Word.careful, Word.goForKo]
        : d < -1
            ? [Word.comeback, Word.scold, Word.calm]
            : [Word.encourage, Word.scold, Word.calm]);
    final picked = out.toSet().take(3).toList();
    // 戦う理由の言葉（理由が分かっていれば4つ目に）
    final rw = reasonWord;
    if (rw != null) picked.add(rw);
    return picked;
  }

  /// 表向きの戦う理由に合わせた言葉（自分の選手の理由の番号は reasonIdx。−1 は分からない）
  int reasonIdx = -1, trueReasonIdx = -1;
  Word? get reasonWord => reasonIdx < 0 || reasonIdx > 6 ? null : const [Word.rFamily, Word.rProve, Word.rFather, Word.rStrength, Word.rFame, Word.rHome, Word.rExpect][reasonIdx];

  /// 合間：作戦・狙い・手当てを決めて次のラウンドへ
  void setCorner(GamePlan p, List<Care> care, {Word? word, bool take = false}) {
    c[0].takeRound = take;
    final me = c[0];
    final changed = me.plan.summary != p.summary;
    me.plan = p.copy();
    me.basePlan = p.copy();
    if (changed && me.f.has(Trait.coachable)) me.sharp += 0.01;
    if (me.plan.punches.isEmpty) me.plan.punches.add(Stat.jab);
    if (me.plan.aim != null && !me.f.techs.contains(me.plan.aim)) me.plan.aim = null;
    final trustK = 0.6 + me.f.trust / 250;
    for (final k in care.take(2)) {
      switch (k) {
        case Care.cut:
          if (me.cut > 0 && rng.chance(0.55 * trustK + 0.2 + careBonus)) me.cut--;
        case Care.swelling:
          me.swell = math.max(0, me.swell - 25);
          me.hp = math.min(100, me.hp + 3);
        case Care.breath:
          me.st = math.min(100, me.st + 8);
          me.body = math.max(0, me.body - 4);
        case Care.legs:
          me.legs = math.max(0, me.legs - 22 * trustK);
        case Care.arms:
          me.armL = math.max(0, me.armL - 18 * trustK);
          me.armR = math.max(0, me.armR - 18 * trustK);
        case Care.cool:
          me.hp = math.min(100, me.hp + 2);
          me.steady = true;
      }
    }
    if (word != null) _word(word);
  }

  /// かける言葉：性格・信頼・試合の流れで効き目が変わる
  void _word(Word w) {
    final me = c[0], f = me.f;
    final k = 0.5 + f.trust / 100; // 信頼が高いほど届く
    final behind = me.judge[0] + me.judge[1] + me.judge[2] < c[1].judge[0] + c[1].judge[1] + c[1].judge[2];
    final hurt = me.hp < 50 || me.downs > 0 || me.cut > 0;
    var effect = 0.0; // −1〜+1
    switch (w) {
      case Word.encourage || Word.keepGoing:
        effect = 0.5 + (f.has(Trait.coachable) ? 0.3 : 0) + (behind ? -0.2 : 0.2);
      case Word.comeback:
        effect = 0.5 + (f.has(Trait.hatesLosing) ? 0.4 : 0) + (f.has(Trait.coachable) ? 0.2 : 0) - (f.has(Trait.bigStageNerves) ? 0.2 : 0);
      case Word.scold:
        effect = (f.has(Trait.hatesLosing) || (f.has(Trait.cocky) && f.trust >= 50) ? 0.9 : 0.2) + (behind ? 0.3 : -0.2) - (f.has(Trait.bigStageNerves) || f.has(Trait.moody) ? 0.8 : 0) - (f.trust < 30 ? 0.5 : 0);
      case Word.calm || Word.chinUp:
        effect = 0.3 + (hurt ? 0.5 : 0) + (f.has(Trait.bigStageNerves) ? 0.4 : 0) - (f.has(Trait.cocky) ? 0.3 : 0) + (w == Word.chinUp ? me.v(Stat.heart) * 0.02 : 0);
      case Word.careful:
        // 油断するな：守りが固くなる。自信家には特に効く
        effect = 0.5 + (f.has(Trait.cocky) ? 0.4 : 0);
        me.steady = true;
      case Word.goForKo || Word.finish:
        // 倒しに行け：次のラウンドは強く打つが、打たれやすい
        effect = 0.6 + (f.has(Trait.hatesLosing) || f.has(Trait.cocky) ? 0.3 : 0) - (f.has(Trait.bigStageNerves) ? 0.3 : 0);
        me.koRound = true;
      case Word.rest:
        // 休め：次のラウンドは手を出さず組みついて回復する
        effect = 0.5 + (f.has(Trait.coachable) ? 0.2 : 0);
        me.restRound = true;
        me.hp = math.min(100, me.hp + 5);
        me.st = math.min(100, me.st + 8);
      case Word.allIn:
        effect = 0.7 + (f.has(Trait.hatesLosing) ? 0.3 : 0) - (f.has(Trait.bigStageNerves) ? 0.4 : 0);
        me.st = math.min(100, me.st + 10);
      case Word.rFamily || Word.rProve || Word.rFather || Word.rStrength || Word.rFame || Word.rHome || Word.rExpect:
        // 本当の理由に届けば大きく効く。表向きだけの理由なら少し
        final i = const [Word.rFamily, Word.rProve, Word.rFather, Word.rStrength, Word.rFame, Word.rHome, Word.rExpect].indexOf(w);
        effect = i == trueReasonIdx ? 0.95 : 0.35;
        me.st = math.min(100, me.st + 5);
    }
    // 言葉の届き方には揺れがある（同じ言葉でも、効く日と効かない日がある）
    effect += rng.gauss() * 0.3;
    effect = (effect * k).clamp(-1.0, 1.2);
    final n = _n(0);
    final rushWord = w == Word.goForKo || w == Word.finish; // 攻める言葉は、気持ちの上乗せではなく「倒しに行く」こと自体が効き目
    if (effect >= 0.45) {
      if (!rushWord) me.sharp = 0.025 * effect;
      if (!rushWord) me.hp = math.min(100, me.hp + 4 * effect);
      me.st = math.min(100, me.st + (w == Word.calm || w == Word.chinUp ? 7 : 3) * effect);
      if (w == Word.calm || w == Word.chinUp) me.steady = true;
      _say('会長「${w.lineJa}」——$nの目つきが変わった', 'You: "${w.lineEn}" — $n\'s eyes change', side: 0);
    } else if (effect >= 0) {
      me.st = math.min(100, me.st + 2);
      _say('会長「${w.lineJa}」——$nは小さくうなずいた', 'You: "${w.lineEn}" — $n gives a small nod', side: 0);
    } else {
      me.st = math.max(0, me.st - 5);
      _say('会長「${w.lineJa}」——$nはうつむいてしまった', 'You: "${w.lineEn}" — $n hangs his head', side: 0);
    }
  }

  /// 自分の選手の様子（数字は出さない）
  List<String> mySigns() {
    final me = c[0];
    final out = <String>[];
    if (me.hp < 35) {
      out.add(tr('かなり効いている。膝が揺れる', 'He is badly hurt, legs wobbling'));
    } else if (me.hp < 60) {
      out.add(tr('効いているパンチがある', 'He has been stung'));
    }
    if (me.st < 35) {
      out.add(tr('息が上がっている', 'He is gassed'));
    } else if (me.st < 60) {
      out.add(tr('少し息が上がってきた', 'Breathing a little hard'));
    }
    if (me.body > 45) out.add(tr('ボディが効いて足が止まりかけている', 'The body shots are slowing his feet'));
    if (me.swell > 40) out.add(tr('目が腫れて見えにくそうだ', 'His eye is swelling shut'));
    if (me.cut > 0) out.add(me.cut >= 2 ? tr('傷が深い。止められるかもしれない', 'The cut is bad. The doctor may stop it') : tr('まぶたから出血している', 'Bleeding from the eyelid'));
    if (out.isEmpty) out.add(tr('まだ元気だ', 'Still fresh'));
    return out;
  }

  /// 採点の見立て（トレーナーの見る目で正しさが変わる）
  String scoreRead() {
    final d = [for (var j = 0; j < 3; j++) c[0].judge[j] - c[1].judge[j]].reduce((a, b) => a + b) / 3;
    final noise = (12 - eye).clamp(0, 10) * 0.25;
    final guess = d + (Rng(seed * 13 + round * 97 + eye).gauss() * noise);
    if (guess > 2.5) return tr('見立て：はっきりリード', 'Read: clearly ahead');
    if (guess > 0.7) return tr('見立て：少しリード', 'Read: a little ahead');
    if (guess > -0.7) return tr('見立て：互角', 'Read: even');
    if (guess > -2.5) return tr('見立て：少し劣勢', 'Read: a little behind');
    return tr('見立て：はっきり劣勢', 'Read: clearly behind');
  }

  /// 結果だけで進め、山場が来たら止まる（ダウン・深い傷・終盤の接戦）。止まったら true
  /// 合間の手当ては、止まったときはまだかけない（リングに向かえば画面で、結果を待てば続きの初めにかける）
  bool runUntilDrama() {
    if (moment == 0 && round == 1 && calls.isEmpty) _plan(0); // 結果だけ：型に合った作戦で始める
    if (betweenRounds && _autoCornered != round) _autoCorner(); // 合間で止まっていた：結果を待つなら、ここで手当て
    final downs = c[0].downs + c[1].downs;
    var cut = c[0].cut;
    while (!over) {
      step();
      if (over) return false;
      if (c[0].downs + c[1].downs > downs) return true;
      if (betweenRounds) {
        final d = [for (var j = 0; j < 3; j++) c[0].judge[j] - c[1].judge[j]].reduce((a, b) => a + b).abs();
        if (round >= rounds - 1 && d <= 3) return true;
        _autoCorner();
      }
      // 深い傷：深くなったその時だけ止まる（合間の手当てで塞いだ分は先に引いてから見る）
      if (c[0].cut >= 2 && c[0].cut > cut) return true;
      cut = c[0].cut;
    }
    return false;
  }

  int _autoCornered = 0; // 結果だけで合間の手当てをしたラウンド

  /// 結果だけの合間：型に合った作戦に戻し、傷と息の手当て
  void _autoCorner() {
    _autoCornered = round;
    final me = c[0];
    _plan(0);
    setCorner(me.plan, [if (me.cut > 0) Care.cut, Care.breath]);
  }

  /// 1場面進める
  void step() {
    if (over) return;
    if (moment == 0) {
      if (round == 1 && calls.isEmpty) _intro();
      _say('第$roundラウンド開始', 'Round $round', big: true, kind: CallKind.ring);
      if (round == rounds && rounds >= 4) _finalRound();
      for (final x in c) {
        x.downsRound = 0;
        x.landedRound = 0;
        x.powerRound = 0;
        x.thrownR.clear();
        x.landedR.clear();
        x.rangeWonR = 0;
        x.rangeAllR = 0;
        x.dodgedR = 0;
        x.clinchR = 0;
      }
    }
    moment++;
    _settleRange();
    if (dist == Range.inside && rng.chance(0.004)) {
      final s = rng.range(0, 1);
      c[s].cut++;
      c[s].buttCuts++;
      _say('偶然のバッティング！${_n(s)}の額が切れた', 'Accidental clash of heads! ${_n(s)} is cut', side: s, big: true);
      _cutStop(s);
      if (over) return;
    }
    // 近い距離で、組みつく作戦なら休む
    final cl = dist == Range.inside ? [for (var s = 0; s < 2; s++) if (c[s].plan.guard == Guard.clinch || c[s].restRound || c[s].shout == Shout.clinch || (c[s].hp < 40 && _count(c[s], TK.clinch) > 0)) s] : <int>[];
    var clinched = false;
    if (cl.isNotEmpty && rng.chance(0.25)) {
      clinched = true;
      final s = rng.pick(cl);
      c[s].clinchR++;
      c[s].st = math.min(100, c[s].st + 1.6);
      c[s].hp = math.min(100, c[s].hp + 0.5);
      if (rng.chance(0.35)) _say('${_n(s)}が組みついた。レフェリーが分ける', '${_n(s)} ties him up. The referee breaks them', side: s);
    }
    // 流れのまとめ（ラウンドの3分の1ごと）と、作戦の効き目
    momentum *= 0.97;
    if (moment == 10 || moment == 20) _flowCall();
    if (moment == 25) _effectCall();
    if (round == rounds && moment == momentsPerRound - 5 && _close()) _crowd('残り30秒！場内が総立ちで声を送る', 'Thirty seconds left! The whole arena is on its feet', big: true);
    // どちらが打つか
    final w0 = _rate(0), w1 = _rate(1);
    final roll = rng.next() * 1.25;
    if (clinched) {
      // 組み合った場面は打ち合いにならない
    } else if (roll < w0 / (w0 + w1 + 0.0001) * math.min(1.0, (w0 + w1))) {
      _attack(0);
    } else if (roll < math.min(1.0, w0 + w1)) {
      _attack(1);
    } else if (rng.chance(0.12)) {
      const quiet = [
        ['にらみ合い。お互いに出方をうかがう', 'They size each other up'],
        ['リングの中央で探り合いが続く', 'Feeling each other out in the center'],
        ['フェイントの掛け合い', 'Trading feints'],
      ];
      final q = rng.pick(quiet);
      _say(q[0], q[1]);
    }
    for (final x in c) {
      if (x.shoutLeft > 0 && --x.shoutLeft == 0) x.shout = null;
      x.st = math.min(100, x.st + 0.35 + x.v(Stat.stamina) * 0.02);
      if (x.hp < 40 && x.f.techs.any((t) => t.kinds.contains(TK.clinch))) x.hp = math.min(100, x.hp + 0.4);
      x.recentHeadHits = math.max(0, x.recentHeadHits - (moment % 3 == 0 ? 1 : 0));
    }
    if (over) return;
    for (var s = 0; s < 2 && !over; s++) {
      if (rng.chance(_foulRate(c[s]))) _foul(s);
    }
    if (over) return;
    _checkCrux();
    if (moment >= momentsPerRound) _endRound();
  }

  // ---------- ③B 癖 ----------
  double _quirkEdge(Corner A, Corner D, Stat type, bool head) {
    var e = 0.0;
    for (final q in D.quirks) {
      final hit = switch (q) {
        Quirk.rightShoulder => head && D.lastThrown == Stat.cross && (A.plan.guard == Guard.counter || A.plan.guard == Guard.slip),
        Quirk.openAfterJab => head && D.lastThrown == Stat.jab,
        Quirk.bodyBack => !head,
        Quirk.wideHook => head && D.lastThrown == Stat.hook,
        Quirk.flatFeet => dist == Range.mid && type != Stat.jab,
        Quirk.chinUp => head && D.st < 40 && (type == Stat.upper || type == Stat.cross),
        Quirk.ropeFreeze => dist == Range.inside && A.plan.range == Range.inside,
        Quirk.guardDrop => head && D.plan.range == Range.inside && (type == Stat.cross || type == Stat.upper),
      };
      if (hit) e += D.seen.contains(q) ? 0.05 : 0.008;
    }
    return math.min(0.08, e);
  }

  /// 合間：癖を見抜く（読み・見る目・研究熱心。後半に勝負なら序盤に探る）
  void _readQuirks() {
    for (var s = 0; s < 2; s++) {
      final r = c[s], t = c[1 - s];
      final left = [for (final q in t.quirks) if (!t.seen.contains(q)) q];
      if (left.isEmpty) continue;
      var ch = 0.08 + r.v(Stat.read) * 0.008 + (s == 0 ? eye * 0.008 : 0.04) + (r.f.has(Trait.studious) ? 0.1 : 0);
      if (r.plan.pacing == Pacing.late && round <= (rounds / 3).ceil()) ch += 0.12;
      if (!rng.chance(ch)) continue;
      final q = rng.pick(left);
      t.seen.add(q);
      if (s == 0) {
        _say('トレーナー「見えたぞ。${_n(1)}は${q.ja}」', 'Coach: "Got it. ${_n(1)}: ${q.en.toLowerCase()}"', side: 0, kind: CallKind.flow);
      } else if (eye >= 10) {
        _say('トレーナー「こっちの癖（${q.ja}）を読まれてるぞ」', 'Coach: "They have read our habit (${q.en.toLowerCase()})"', side: 1, kind: CallKind.flow);
      }
    }
  }

  // ---------- ③C 配分 ----------
  bool _firstHalf() => round <= (rounds + 1) ~/ 2;
  bool _early() => round <= (rounds / 3).ceil();
  double _paceRate(Corner x) {
    var r = switch (x.plan.pacing) {
      Pacing.even => 1.0,
      Pacing.early => _firstHalf() ? 1.1 : 0.92,
      Pacing.late => _early() ? 0.9 : !_firstHalf() ? 1.12 : 1.0,
      Pacing.peak => x.plan.peaks.contains(round) ? 1.2 : 0.95,
    };
    if (x.takeRound) r *= 1.15;
    return r;
  }

  double _paceCost(Corner x) =>
      (x.plan.pacing == Pacing.early && _firstHalf()
          ? 1.1
          : x.plan.pacing == Pacing.late && _early()
              ? 0.7
              : x.plan.pacing == Pacing.peak && x.plan.peaks.contains(round)
                  ? 1.3
                  : 1.0) *
      (x.takeRound ? 1.25 : 1);

  double _paceAcc(Corner x) => (x.takeRound ? 0.02 : 0) + (x.plan.pacing == Pacing.peak && x.plan.peaks.contains(round) ? 0.01 + (x.v(Stat.focus) - 10) * 0.002 : 0) + (x.plan.pacing == Pacing.late && !_firstHalf() ? 0.015 : 0); // 後半に勝負：温存した分、後半は鋭い

  /// 合間に出す、このラウンドの配分の一言
  String get paceNote {
    final p = c[0].plan.pacing;
    if (p == Pacing.late) return _early() ? tr('配分：様子見のラウンド', 'Pacing: a feeling-out round') : !_firstHalf() ? tr('配分：ここから勝負', 'Pacing: time to push') : '';
    if (p == Pacing.early) return _firstHalf() ? tr('配分：前半の勝負どころ', 'Pacing: push while fresh') : tr('配分：後半は粘る', 'Pacing: hang on late');
    if (p == Pacing.peak) return c[0].plan.peaks.contains(round) ? tr('配分：山のラウンド（全力）', 'Pacing: an all-out round') : '';
    return '';
  }

  // ---------- ③E 反則と減点 ----------
  double _foulRate(Corner x) {
    if (x.conduct == 0) return 0.00012; // 素行が良いと、基本的に反則しない
    var r = x.conduct == 2 ? 0.0045 : 0.0016;
    if (x.st < 30) r *= 1.5;
    if (x.basePlan != null && x.plan.summary != x.basePlan!.summary) r *= 1.5; // 熱くなっている
    if (x.f.has(Trait.aggressive)) r *= 1.3;
    if (x.f.has(Trait.calm)) r *= 0.6;
    return r * (1.3 - x.v(Stat.focus) / 40);
  }

  void _foul(int s) {
    final x = c[s], o = c[1 - s];
    final pool = x.conduct == 2 ? [Foul.headbutt, Foul.afterBell, Foul.lowBlow, Foul.holding, Foul.rabbit, Foul.headbutt] : [Foul.lowBlow, Foul.holding, Foul.holding, Foul.rabbit];
    final k = rng.pick(pool);
    x.fouls.add(k);
    _say('${_n(s)}の${k.ja}！', '${k.en} by ${_n(s)}!', side: s, big: true);
    if (!x.warned.contains(k) && k != Foul.headbutt && k != Foul.afterBell) {
      x.warned.add(k);
      _say('レフェリーが${_n(s)}に注意を与える', 'The referee warns ${_n(s)}', kind: CallKind.ring);
      return;
    }
    var pts = 1;
    if (k == Foul.headbutt && rng.chance(0.4)) {
      o.cut++;
      o.foulCuts++;
      pts = 2;
      _say('${_n(1 - s)}の額が切れた', '${_n(1 - s)} is cut by the headbutt', side: s, big: true);
    }
    x.deduct += pts;
    x.deductR += pts;
    _say('${_n(s)}に減点$pts', '${_n(s)} has $pts point${pts > 1 ? 's' : ''} deducted', big: true, kind: CallKind.ring);
    _crowd('場内からブーイング', 'Boos ring out');
    if (x.deduct >= 3) {
      _say('減点3。${_n(s)}は失格', 'A third point gone. ${_n(s)} is disqualified', big: true, kind: CallKind.ring);
      _finish(1 - s, Method.dq);
      return;
    }
    if (pts == 2) _cutStop(1 - s); // 故意のバッティングの傷が深ければ、そこで止まる
  }

  // ---------- ③G 山場 ----------
  void _checkCrux() {
    if (crux != null || over || cruxUsed.length >= 3) return;
    final me = c[0], o = c[1];
    Crux? k = _cruxAt;
    _cruxAt = null;
    if (k == null) {
      if (o.hp < 30 && o.downsRound == 0) k = Crux.oppHurt;
      if (me.hp < 35) k = Crux.meHurt;
      if (round == rounds && moment == 2 && _close()) k = Crux.lastClose;
      if (me.cut >= 2) k = Crux.cut;
    }
    if (k == null || cruxUsed.contains(k)) return;
    if (!interactive && !trainerDecides) return;
    cruxUsed.add(k);
    if (!interactive) {
      // 結果だけで、セコンドを任せている：トレーナーが判断する
      resolveCrux(k, strictCoach ? 0 : (k.options.length > 1 ? 1 : 0), byCoach: true);
      return;
    }
    crux = k;
    _say('— ${k.ja} —', '— ${k.en} —', big: true, kind: CallKind.flow);
  }

  /// 山場の各選択肢に、見る目が高いトレーナーの一言
  String cruxHint(Crux k, int i) {
    if (eye < 12) return '';
    final me = c[0];
    final finish = me.v(Stat.power) + me.v(Stat.combo) >= 26;
    return switch ((k, i)) {
      (Crux.oppHurt, 0) => finish ? tr('決めきれる力がある', 'He has the power to close it') : tr('打ち返される恐れ', 'Risky: he may fire back'),
      (Crux.oppHurt, 1) => tr('確実に削れる', 'Steady damage'),
      (Crux.oppHurt, 2) => tr('息を整えられる', 'Gets his breath back'),
      (Crux.meHurt, 0) => tr('時間を稼げる', 'Buys time'),
      (Crux.meHurt, 1) => me.v(Stat.heart) >= 14 ? tr('ハートなら返せる', 'His heart can carry it') : tr('危ない', 'Dangerous'),
      (Crux.meHurt, 2) => me.legs < 40 ? tr('足は残っている', 'His legs are still there') : tr('足が重い', 'His legs are heavy'),
      (Crux.lastClose, 0) => tr('大きく賭ける', 'A big gamble'),
      (Crux.lastClose, 1) => tr('取れる見込みが高い', 'Likely to win the round'),
      (Crux.lastClose, 2) => scoreDiff > 0 ? tr('リードしているなら有り', 'Fine if we are ahead') : tr('負けているなら危ない', 'Risky if we are behind'),
      (Crux.cut, 0) => tr('止められにくくなる', 'Less chance of a stoppage'),
      (Crux.cut, 1) => tr('傷が広がる恐れ', 'The cut may open up'),
      (Crux.down, 0) => tr('時間を稼げる', 'Buys time'),
      (Crux.down, 1) => me.legs < 50 ? tr('足は残っている', 'His legs are still there') : tr('足が重い', 'His legs are heavy'),
      (Crux.down, 2) => tr('流れを返せることもある', 'Could turn it around'),
      (Crux.oppChange, 0) => tr('相手の新しい作戦に強い形へ', 'Switch to what beats it'),
      (Crux.oppChange, 1) => me.v(Stat.focus) >= 12 ? tr('集中力があるので崩れない', 'He has the focus to hold') : tr('押し込まれる恐れ', 'He may get pushed around'),
      _ => '',
    };
  }

  /// 山場を選ぶ（そのラウンドの残りに効く）
  void resolveCrux(Crux k, int i, {bool byCoach = false}) {
    crux = null;
    final me = c[0];
    final key = switch ((k, i)) {
      (Crux.oppHurt, 0) => 'rush',
      (Crux.oppHurt, 1) => 'sure',
      (Crux.oppHurt, _) => 'wait',
      (Crux.meHurt, 0) || (Crux.down, 0) => 'clinch',
      (Crux.meHurt, 1) || (Crux.down, 2) => 'fightBack',
      (Crux.meHurt, _) || (Crux.down, _) => 'move',
      (Crux.lastClose, 0) => 'ko',
      (Crux.lastClose, 1) => 'points',
      (Crux.lastClose, _) => 'defend',
      (Crux.cut, 0) => 'defend',
      (Crux.cut, _) => 'attack',
      (Crux.oppChange, 0) => 'match',
      (Crux.oppChange, _) => 'stick',
    };
    me.mode = key;
    switch (key) {
      case 'rush' || 'fightBack' || 'ko' || 'attack':
        me.koRound = true;
      case 'clinch':
        me.restRound = true;
      case 'move':
        me.shout = Shout.circle;
        me.shoutLeft = 10;
      case 'wait':
        me.st = math.min(100, me.st + 5);
      case 'match':
        final p = counterWay(c[1].plan.way ?? nearestWay(c[1].plan)).plan();
        p.aim = me.plan.aim;
        p.pacing = me.plan.pacing;
        p.peaks = me.plan.peaks;
        me.plan = p;
      case 'stick':
        me.sharp += me.v(Stat.focus) >= 12 ? 0.01 : -0.01;
    }
    final (ja, en) = k.options[i];
    _say(byCoach ? 'トレーナーの判断：$ja' : '会長の指示：$ja', byCoach ? 'Coach\'s call: $en' : 'Your call: $en', side: 0, kind: CallKind.flow);
  }

  // ---------- ③H タオル ----------
  /// 相手の陣営もタオルを投げる
  void _oppTowel() {
    final o = c[1];
    if (o.hp < 22 && o.downs >= 2 && scoreDiff > 3 && rng.chance(0.3)) {
      towelSide = 1;
      _say('${_n(1)}の陣営がタオルを投げ入れた', "${_n(1)}'s corner throws in the towel", big: true);
      _finish(0, Method.tko);
    }
  }

  /// 担当トレーナーがタオルを判断する（結果だけで任せているとき）
  void _coachTowel() {
    final me = c[0];
    final line = strictCoach ? 12 : 20;
    if (me.hp < line && me.downs >= 2 && scoreDiff < -3 && rng.chance(0.25 + coachCare * 0.02)) towel();
  }

  double _rate(int s) {
    final x = c[s];
    var r = x.plan.pace.rate * (0.45 + x.st / 180);
    if (dist == Range.inside) r *= 1.12;
    if (dist == Range.outside) r *= 0.85;
    if (x.plan.guard == Guard.block || x.plan.guard == Guard.slip) r *= 0.94; // 守りに気を使う分、手数が減る
    if (x.plan.guard == Guard.counter) r *= 0.65; // 待つ
    if (x.plan.range != dist && x.shout == null) r *= 0.85; // 思いどおりの距離でないと手が出にくい
    if (x.restRound) r *= 0.5;
    if (x.f.has(Trait.lazy) && round >= 7) r *= 0.9; // 後半に手数が落ちる
    r *= _paceRate(x);
    r *= switch (x.mode) { 'rush' => 1.3, 'wait' => 0.7, 'points' => 1.1, 'defend' => 0.7, 'attack' => 1.15, _ => 1.0 };
    if (x.f.has(Trait.timid)) r *= 0.9; // 打ち合いを避ける
    if (x.rt(RingTrait.lateBurst) && moment >= momentsPerRound * 0.8) r *= 1.15; // 終了間際の爆発
    if (x.koRound) r *= 1.1;
    if (x.shout == Shout.now || x.shout == Shout.finish) r *= 1.2; // 一気に攻める（打たれやすく、息も上がる）
    if (x.shout == Shout.clinch) r *= 0.3;
    if (x.shout == Shout.guard) r *= 0.2;
    if (x.shout == Shout.away) r *= 0.35;
    if (x.shout == Shout.circle) r *= 0.8;
    return r;
  }

  /// 攻める言葉・声かけの息の使い方（強く打ち続けると早く疲れる）
  double _rushCost(Corner x) => (x.koRound ? 1.35 : 1) * (x.shout == Shout.now || x.shout == Shout.finish ? 1.8 : 1);

  /// 距離ごとの当たりやすさ
  static const _fit = {
    Range.inside: {Stat.jab: 0.45, Stat.cross: 0.75, Stat.hook: 1.35, Stat.upper: 1.35, Stat.body: 1.35},
    Range.mid: {Stat.jab: 1.0, Stat.cross: 1.1, Stat.hook: 1.0, Stat.upper: 0.7, Stat.body: 0.95},
    Range.outside: {Stat.jab: 1.5, Stat.cross: 1.15, Stat.hook: 0.55, Stat.upper: 0.35, Stat.body: 0.55},
  };

  /// 能力の差が当たりに効く強さ（強い方が勝ちやすい）
  static const _skillK = 0.036;

  /// 1発で減る体力の目盛り（倒れる試合の割合を決める）
  static const _dmgK = 0.76;

  int _want(Corner x) => x.f.has(Trait.timid) && x.hp < 50 && x.shout == null ? 2 : x.shout == Shout.now || x.shout == Shout.finish || x.shout == Shout.clinch ? 0 : x.shout == Shout.away || x.shout == Shout.jab || x.shout == Shout.circle ? 2 : x.shout == Shout.center ? 1 : x.plan.range.index;

  /// この場面の距離：望む距離が違えば、足・速さ・腕の長さで取り合う
  void _settleRange() {
    final w0 = _want(c[0]), w1 = _want(c[1]);
    for (final x in c) {
      x.rangeAllR++;
      x.rangeAllT++;
    }
    if (w0 == w1) {
      dist = Range.values[w0];
      for (final x in c) {
        x.rangeWonR++;
        x.rangeWonT++;
      }
      return;
    }
    double ctl(int s) {
      final x = c[s], o = c[1 - s];
      var v = x.v(Stat.foot) * 1.0 + x.v(Stat.speed) * 0.4 + x.st / 40 + x.v(Stat.ring) * 0.5 + rng.gauss() * 2.2; // リングの支配も距離の取り合いに効く
      if (_want(x) > _want(o)) {
        v += (x.f.reachCm - o.f.reachCm) * 0.06; // 離れたい側は腕の長さが効く
        v += x.v(Stat.foot) * 0.3; // 足で外す（詰める側の体の強さと釣り合う）
      } else {
        if (x.f.style.forward) v += 1.2; // 前に出る型は詰めるのがうまい
        if (x.plan.pace == Pace.high) v += 3.0; // 手数で圧をかけると下がらせられる
        v += x.v(Stat.strength) * 0.3; // 体の強さで押し込む
      }
      if (x.shout != null) v += 2;
      v += math.min(3.0, _count(x, TK.ringCut) * 1.5); // 逃げ道を塞ぐ・急に出る
      if (x.rt(RingTrait.backsUp) && x.hp < 60 && x.shout != Shout.center) v -= 3; // 効くとロープを背負う
      v -= x.legs / 100 * 4; // 足が効いていると距離を取れない
      final closer = _want(x) < _want(o);
      if (closer) {
        v += (1 - ringSize) * 1.5; // 狭いリングは詰める側が有利
        if (x.plan.way == Way.cutOff) v += x.v(Stat.ring) * 0.4; // 追い詰める
        if (x.plan.way == Way.duckIn) v += (x.v(Stat.slip) - x.avgStat).clamp(0.0, 4.0) * 0.6; // 潜る（よけるが得意なほど）
        v += (x.rebound - o.rebound) * 0.25; // 戻しが大きいと押し込める
      } else {
        v += (ringSize - 1) * 1.5; // 広いリングは足を使う側が有利
        if (x.plan.way == Way.hitRun) v += 1.5;
        if (x.shout == Shout.circle) v += x.v(Stat.foot) * 0.4;
      }
      if (x.shout == Shout.center) v += x.v(Stat.ring) * 0.4;
      return v;
    }

    final win = ctl(0) >= ctl(1) ? 0 : 1;
    dist = Range.values[_want(c[win])];
    c[win].rangeWonR++;
    c[win].rangeWonT++;
  }

  /// 作戦の効き目を実況で言う
  void _effectCall() {
    final me = c[0], o = c[1];
    final share = me.rangeShareR;
    if (me.plan.range != o.plan.range) {
      if (share >= 0.65) {
        _say('${_n(0)}、${me.plan.range == Range.outside ? '足を使って距離を保っている。${_n(1)}は入れない' : me.plan.range == Range.inside ? '圧をかけて懐に入っている。${_n(1)}は下がるばかり' : '中間の距離を守っている'}',
            '${_n(0)} ${me.plan.range == Range.outside ? 'is keeping it long. ${_n(1)} cannot get in' : me.plan.range == Range.inside ? 'is walking him down and working inside' : 'holds the middle distance'}',
            side: 0);
        return;
      }
      if (share <= 0.35) {
        _say('${_n(0)}は${_n(1)}の距離に引き込まれている', '${_n(0)} is being pulled into ${_n(1)}\'s range', side: 1);
        return;
      }
    }
    // 主に使うパンチの当たり
    for (final t in me.plan.punches) {
      final th = me.thrownR[t] ?? 0, la = me.landedR[t] ?? 0;
      if (th >= 4 && la / th >= 0.45) {
        _say('${_n(0)}の${punchJa(t)}がよく当たっている（$th発中$la発）', '${_n(0)}\'s ${punchEn(t)} is landing well ($la of $th)', side: 0);
        return;
      }
      if (th >= 4 && la / th <= 0.2) {
        _say('${_n(0)}の${punchJa(t)}は読まれている（$th発中$la発）', '${_n(1)} has read the ${punchEn(t)} ($la of $th land)', side: 1);
        return;
      }
    }
    if ((o.body > 35) && (me.landedR[Stat.body] ?? 0) >= 2) _say('ボディが効いてきた。${_n(1)}の足が止まり始める', 'The body work is telling. ${_n(1)} is slowing', side: 0);
  }

  /// 狙わせている技が強くする打ち方
  Stat? _aimType(Corner A) {
    final t = A.plan.aim;
    if (t == null || !A.f.techs.contains(t)) return null;
    for (final k in t.kinds) {
      final s = switch (k) {
        TK.jabAcc => Stat.jab,
        TK.crossAcc || TK.crossPow => Stat.cross,
        TK.hookAcc || TK.hookPow => Stat.hook,
        TK.upperAcc || TK.upperPow => Stat.upper,
        TK.bodyAcc || TK.bodyPow => Stat.body,
        _ => null,
      };
      if (s != null) return s;
    }
    return null;
  }

  void _attack(int a) {
    final d = 1 - a;
    final A = c[a], D = c[d];
    final type = _pickPunch(A);
    final head = type != Stat.body;
    A.lastThrown = type;
    A.thrown++;
    A.thrownR[type] = (A.thrownR[type] ?? 0) + 1;
    final late = (A.rt(RingTrait.lateGrit) && round >= 8 ? 0.75 : 1.0) * (A.rt(RingTrait.fadeLate) && round >= 6 ? 1.3 : 1.0);
    A.st = math.max(0, A.st - _cost(type) * (1.15 - A.v(Stat.stamina) / 20 * 0.4) * late * _paceCost(A) * (A.plan.pace == Pace.high ? 1.3 : 1) * _rushCost(A)); // 手数多めは1発ごとにも疲れる
    // 当たるか
    final off = A.stats(type) * 0.6 + A.v(Stat.speed) * 0.4;
    final def = head ? (D.v(Stat.guardFace) + D.v(Stat.slip)) / 2 : D.v(Stat.guardBody).toDouble();
    var p = 0.36 + (off - def) * _skillK + (_fit[dist]![type]! - 1) * 0.1 + A.plan.pace.acc;
    final wasChain = A.chain;
    if (wasChain) p += (A.v(Stat.combo) - 10) * 0.004; // 前の1発が当たっていれば、連打のつながり
    A.chain = false; // 当たれば _land でまた立つ
    if (A.st < 30) p -= (12 - A.v(Stat.focus)).clamp(0, 12) * 0.002 * (A.f.has(Trait.calm) || A.f.has(Trait.gymRat) ? 0.5 : 1); // 疲れると集中力の差が出る
    // 連打の技：ワンツー（ジャブの後のストレート）・スリーパンチコンビ（つながった後のフック）
    if (wasChain && type == Stat.cross && A.lastType == Stat.jab && A.f.techs.contains(Tech.oneTwo)) p += 0.04 * techMult(A.f, Tech.oneTwo, scouted: big);
    if (wasChain && type == Stat.hook && A.f.techs.contains(Tech.threePunch)) p += (0.03 + (A.v(Stat.combo) - 10) * 0.002) * techMult(A.f, Tech.threePunch, scouted: big);
    // 部位：打つ腕が効いていると当たりにくい。足と腕が効いた相手は守れない
    final lead = type == Stat.jab || type == Stat.hook || type == Stat.body;
    p -= A.arm(lead) / 100 * 0.04;
    p += D.legs / 100 * 0.05 + (D.armL + D.armR) / 200 * 0.03;
    // 戦い方だけの効き目
    if (A.plan.way == Way.upDown && ((!head && A.lastType != null && A.lastType != Stat.body) || (head && A.setupReady))) p += 0.025;
    if (D.plan.way == Way.duckIn && head && dist == Range.inside) p -= 0.02;
    if (D.plan.way == Way.hitRun && dist == Range.outside) p -= 0.01;
    // 癖：その場面になると当たる（見抜いていれば大きく）
    p += _quirkEdge(A, D, type, head);
    // 配分と「取りに行く」
    p += _paceAcc(A);
    // 山場の判断
    p += switch (A.mode) { 'sure' => 0.03, 'points' => 0.02, 'fightBack' => 0.02 + (A.v(Stat.heart) - 10) * 0.003, _ => 0.0 };
    p += switch (D.mode) { 'rush' => 0.03, 'defend' => -0.04, 'wait' => -0.02, _ => 0.0 };
    // 構えの違う相手：慣れていないと当たりにくい
    if (A.f.stance != D.f.stance) p -= 0.03 * (1 - A.spFam);
    // 落ち着け：集中力で作戦どおりに
    if (A.shout == Shout.settle) p += (A.v(Stat.focus) - 8) * 0.003;
    // 距離の技：近いストレート・中間からのフック・入ってくる相手へのリードアッパー・組み際
    if (type == Stat.cross && dist == Range.inside && A.f.techs.contains(Tech.shortStraight)) p += 0.05;
    if (type == Stat.hook && dist != Range.inside && A.f.techs.contains(Tech.longHook)) p += 0.04;
    if (type == Stat.upper && D.f.style.forward && D.plan.range == Range.inside && A.f.techs.contains(Tech.leadUpper)) p += 0.04;
    if (dist == Range.inside && A.f.techs.contains(Tech.insideWork)) p += (A.v(Stat.strength) - 10) * 0.003;
    // 守りの技：ジャブとストレートをはじく・離れた距離で反らす
    if ((type == Stat.jab || type == Stat.cross) && D.f.techs.contains(Tech.parry)) p -= 0.03;
    if (head && dist == Range.outside && D.f.techs.contains(Tech.swayBack)) p -= 0.03;
    // 守り方
    switch (D.plan.guard) {
      case Guard.block:
        p -= 0.03 + ((head ? D.v(Stat.guardFace) : D.v(Stat.guardBody)) - 10) * 0.004;
      case Guard.slip:
        if (head) p -= 0.02 + (D.v(Stat.slip) - 10) * 0.006;
      case Guard.clinch:
        if (dist == Range.inside) p -= 0.06; // 近いと組みつかれて打ちにくい
      case Guard.counter:
        if (head) p -= 0.02 + (D.v(Stat.read) - 10) * 0.004;
    }
    // 作戦の三すくみ：前に出て手数 ＞ 離れる、カウンター ＞ 前に出て手数（外れたときの打ち返しで）、離れてジャブ ＞ カウンター・一発狙い
    if (dist == Range.inside && A.plan.range == Range.inside && D.plan.range == Range.outside) p += 0.04;
    if (D.plan.guard == Guard.counter && dist == Range.outside && type == Stat.jab) p += 0.03;
    if (A.plan.pace == Pace.big && D.plan.range == Range.outside && dist == Range.outside) p -= 0.03;
    if (A.plan.guard == Guard.counter && dist == Range.outside) p -= 0.04; // 待つ側は離れると届かない
    if (A.plan.range == Range.outside && dist == Range.inside && D.plan.pace == Pace.high) p -= 0.11; // 詰められて手数に飲まれる
    if (D.shout == Shout.guard) p -= 0.15;
    if (D.koRound) p += 0.05; // 倒しに行くと隙ができる
    if (D.shout == Shout.now || D.shout == Shout.finish) p += A.hp < 45 ? 0.04 : 0.12; // 元気な相手に攻めに出ると、まともにもらう // 攻めに出た所は打ち返されやすい
    if (D.steady && !D.koRound) p -= 0.01;
    p += A.lesson + A.poise + A.drive;
    // 素質：立ち上がり・大舞台・逆境
    if (A.rt(RingTrait.fastStart) && round <= 2) p += 0.03;
    if (A.rt(RingTrait.slowStart) && round <= 3) p -= 0.03;
    if (A.rt(RingTrait.bigStage) && big) p += 0.03;
    if (A.rt(RingTrait.adversity) && A.downs > 0) p += 0.03;
    p -= D.poise * 0.5;
    if (D.shout == Shout.away) p -= 0.1;
    if (D.st < 30) p += 0.08;
    if (A.st < 25) p -= 0.08;
    p -= (A.swell / 100) * 0.1;
    if (a == 0 && coachAbsent) p -= cornerPenalty;
    if (A.f.has(Trait.bigStageNerves) && big && !A.steady) p -= 0.04 * (round <= 3 ? 1 : round <= 6 ? 0.5 : 0.2); // 序盤ほど固い
    // 性格：負けず嫌い（劣勢で当たる）・自信家（優勢になると守りが雑）・気分屋（ラウンドで揺れる）・臆病・好戦的・目立ちたがり
    if (A.f.has(Trait.hatesLosing) && (a == 0 ? scoreDiff : -scoreDiff) < -0.5) p += 0.02;
    if (D.f.has(Trait.cocky) && (d == 0 ? momentum : -momentum) > 3) p += 0.02;
    p += A.moodSwing;
    if (D.f.has(Trait.timid)) p -= 0.02;
    if (D.f.has(Trait.aggressive)) p += 0.02;
    final home = a == 0 ? !away : away;
    final loud = big || crowd == 2;
    if (A.f.has(Trait.showoff) && loud) p += 0.02;
    // 素質：当て勘（打ち合いで先に当たる）・終了間際の爆発・声援で燃える
    if (A.rt(RingTrait.timing) && dist != Range.outside) p += 0.02;
    if (A.rt(RingTrait.lateBurst) && moment >= momentsPerRound * 0.8) p += 0.03;
    if (A.rt(RingTrait.crowdFuel) && home && loud) p += 0.03;
    p += A.sharp;
    // 決め技（種類ごとに効く。同じ種類を重ねても上限あり）
    final acc = switch (type) { Stat.jab => TK.jabAcc, Stat.cross => TK.crossAcc, Stat.hook => TK.hookAcc, Stat.upper => TK.upperAcc, _ => TK.bodyAcc };
    p += math.min(0.07, _count(A, acc) * 0.035);
    if (head && A.setupReady) p += math.min(0.08, _count(A, TK.setup) * 0.05);
    p += math.min(0.04, _count(A, TK.feint) * 0.02);
    if (head) p -= math.min(0.07, _count(D, TK.headGuard) * 0.03);
    if (A.plan.range == Range.inside) p -= math.min(0.07, _count(D, TK.pressGuard) * 0.03);
    if (head && D.f.techs.contains(Tech.noGuard)) p += 0.03; // ノーガードは打たれやすいが、打ち返す
    A.setupReady = false;
    // 型の相性（少し有利になる程度）
    final edge = styleEdge(A.f.style, D.f.style);
    if (edge != 0) p += edge * ((edge > 0 ? A : D).f.style.homeRange == dist.index ? 0.08 : 0.03);
    if (A.f.style == Style.unorthodox) p += math.max(0.0, 0.04 - math.max(0, D.v(Stat.read) - 8) * 0.0015 * round);
    // リーチ：離れた距離のジャブとストレートは腕の長い方が当てやすい
    if ((type == Stat.jab || type == Stat.cross) && dist != Range.inside) {
      p += ((A.f.reachCm - D.f.reachCm) * 0.0025).clamp(-0.04, 0.04);
    }
    // 相手の右の前の癖：見抜いて、よけて打ち返す作戦なら当たる
    if (a == 0 && (A.plan.guard == Guard.slip || A.plan.guard == Guard.counter) && oppWeak == Weak.rightHand) p += found.contains(Weak.rightHand) ? 0.12 : 0.05;
    if (!rng.chance(p.clamp(0.05, 0.85))) {
      D.dodgedR++;
      if (D.plan.guard == Guard.block && head) D.addArm(A.shout == Shout.crushHand ? false : type == Stat.jab || type == Stat.cross ? false : true, _base(type) * 0.15 * (D.f.techs.contains(Tech.parry) ? 0.3 : 1) * (A.shout == Shout.crushHand ? 2.5 : 1));
      // 外れ：カウンターの構えなら打ち返す
      final check = D.f.techs.contains(Tech.checkHook) && A.f.style.forward && rng.chance(0.12 * (D.plan.aim == Tech.checkHook ? 1.6 : 1));
      final roll = D.f.techs.contains(Tech.shoulderRoll) && head && rng.chance(0.06 * (D.plan.aim == Tech.shoulderRoll ? 1.6 : 1));
      final others = [
        for (final t in D.f.techs)
          if (t.kinds.contains(TK.counter) && t != Tech.checkHook && t != Tech.shoulderRoll && (t != Tech.blockReturn || D.plan.guard == Guard.block) && (t != Tech.jabCounter || A.plan.range == Range.inside) && (t != Tech.bodyCounter || head)) t
      ];
      final aimedCtr = D.plan.aim != null && others.contains(D.plan.aim);
      final ctr = others.isNotEmpty && D.st > 15 && rng.chance(math.min(0.18, others.length * 0.06) * (aimedCtr ? 1.6 : 1)) ? (aimedCtr ? D.plan.aim! : rng.pick(others)) : null;
      // 派手な技を外すと、打ち返されやすい
      final exposed = A.lastTech != null && A.lastTech!.flashy && rng.chance(0.2);
      A.lastTech = null;
      if (check || roll) {
        _say(check ? '${_n(d)}のチェックフック！踏み込んだところに合わせた' : '${_n(d)}、肩で受け流して打ち返す！', check ? '${_n(d)} lands the check hook as he steps in!' : '${_n(d)} rolls it off the shoulder and fires back!', side: d, big: true);
        _land(d, check ? Stat.hook : Stat.cross, true, counter: true, silent: true);
      } else if (ctr != null) {
        _say('${_n(d)}の${ctr.ja}！', '${_n(d)} with the ${ctr.en}!', side: d, big: true);
        final ct = ctr == Tech.jabCounter ? Stat.jab : ctr == Tech.bodyCounter ? Stat.body : ctr.kinds.contains(TK.crossPow) ? Stat.cross : Stat.hook;
        _land(d, ct, ct != Stat.body, counter: true, silent: true, tech: ctr);
      } else if (exposed) {
        _say('大振りを外した${_n(a)}に、${_n(d)}がまともに打ち返す', '${_n(a)} misses big and ${_n(d)} makes him pay', side: d, big: true);
        _land(d, Stat.cross, true, counter: true, silent: true);
      } else if (D.plan.guard == Guard.counter && D.st > 15 && rng.chance(_counterChance(A, D, type))) {
        // カウンター待ち：前に出て手数の多い相手ほど当たる。離れたジャブには合わせられない
        _land(d, rng.chance(0.6) ? Stat.cross : Stat.hook, true, counter: true);
      } else if (D.plan.guard == Guard.slip && D.plan.pace != Pace.high && head && D.st > 15 && rng.chance(_slipBack(A, D))) {
        // よけて打ち返す：読みとよけるが高い選手ほど返せる（ふつうの選手はたまに）。待って合わせるカウンターほどは強くない
        _land(d, Stat.cross, true, counter: true, hard: D.plan.range.index > A.plan.range.index ? 1.2 : 1.0);
      } else if (rng.chance(0.22)) {
        _say('${_n(d)}、${_n(a)}の${punchJa(type)}を${head ? (D.plan.guard == Guard.slip || D.plan.guard == Guard.counter ? '頭を振ってかわす' : 'ガードで止める') : '肘でブロック'}',
            '${_n(d)} ${head ? (D.plan.guard == Guard.slip || D.plan.guard == Guard.counter ? 'slips' : 'blocks') : 'elbows away'} ${_n(a)}\'s ${punchEn(type)}', side: d);
      }
      return;
    }
    A.landedR[type] = (A.landedR[type] ?? 0) + 1;
    _land(a, type, head);
  }

  /// よけて打ち返せる確率：読み・よけるの高い選手ほど高い
  /// 自分より近い距離を望んで入ってくる相手には、外して返しやすい（同じ距離で打ち合う相手には、たまに）
  /// ふだんは、読みとよけるがその選手の中で高いほど返せる（得意でなければ、ほぼ返せない）
  double _slipBack(Corner A, Corner D) => ((D.v(Stat.read) + D.v(Stat.slip)) / 2 - D.avgStat).clamp(0.0, 4.0) * 0.03 + (D.plan.range.index > A.plan.range.index ? 0.15 : 0);

  /// カウンター待ちが打ち返せる確率：前に出て手数の多い相手ほど高く、離れたジャブには低い
  double _counterChance(Corner A, Corner D, Stat type) {
    var c = 0.05 + D.v(Stat.read) * 0.006 + _count(D, TK.counter) * 0.03 + (D.rt(RingTrait.counterSense) ? 0.05 : 0);
    if (A.plan.pace == Pace.high) c += 0.04;
    if (dist == Range.inside || A.plan.range == Range.inside) c += 0.04;
    if (type == Stat.jab && dist == Range.outside) c -= 0.15;
    if (A.plan.guard == Guard.slip && A.plan.range == Range.inside) c += 0.06; // 頭を振って潜ってくる相手：下がる頭にアッパー・ストレートを合わせる
    return c.clamp(0.02, 0.3);
  }

  /// 打つパンチを選ぶ：主に使うパンチ・距離・能力・狙わせる技で決まる
  Stat _pickPunch(Corner A) {
    final aimType = _aimType(A);
    final w = <Stat, double>{};
    for (final s in planPunches) {
      var v = A.stats(s) * _fit[dist]![s]! * (A.plan.punches.contains(s) ? 3.0 : 1.0) * (s == Stat.upper ? 0.7 : 1);
      if ((A.shout == Shout.jab && s == Stat.jab) || ((A.shout == Shout.body || A.shout == Shout.stopLegs) && s == Stat.body)) v *= 4;
      if (A.shout == Shout.eyes && (s == Stat.cross || s == Stat.hook)) v *= 2.5;
      if (A.shout == Shout.crushHand && (s == Stat.cross || s == Stat.hook)) v *= 1.5;
      if (s == aimType) v *= 1.5;
      w[s] = v;
    }
    final sum = w.values.reduce((x, y) => x + y);
    var r = rng.next() * sum;
    for (final e in w.entries) {
      r -= e.value;
      if (r <= 0) return e.key;
    }
    return Stat.jab;
  }

  double _cost(Stat t) => switch (t) { Stat.jab => 1.6, Stat.cross => 2.8, Stat.hook => 3.2, Stat.upper => 3.2, _ => 2.6 };
  double _base(Stat t) => switch (t) { Stat.jab => 4.0, Stat.cross => 8.5, Stat.hook => 9.5, Stat.upper => 9.5, _ => 7.5 };

  /// その種類の技をいくつ持っているか
  double _count(Corner x, TK k) => x.f.techs.where((t) => t.kinds.contains(k)).fold<double>(0, (s, t) => s + techMult(x.f, t, scouted: big)) + (x.plan.aim != null && x.f.techs.contains(x.plan.aim) && x.plan.aim!.kinds.contains(k) ? 1 : 0);

  /// この打ち方を強くする技（打つたびに1つ選ぶ。なければ null）
  Tech? _powerTech(Corner A, Stat type) {
    final k = switch (type) { Stat.cross => TK.crossPow, Stat.hook => TK.hookPow, Stat.upper => TK.upperPow, Stat.body => TK.bodyPow, _ => null };
    if (k == null) return null;
    final l = [for (final t in A.f.techs) if (t.kinds.contains(k) && t != Tech.liverShot) t];
    if (A.plan.aim != null && l.contains(A.plan.aim)) return A.plan.aim; // 狙わせている技を使う
    return l.isEmpty ? null : rng.pick(l);
  }

  void _land(int a, Stat type, bool head, {bool counter = false, bool silent = false, Tech? tech, double hard = 1.35}) {
    final d = 1 - a;
    final A = c[a], D = c[d];
    if (counter) {
      // 打ち返しも打った数・当てた数に入れる（命中率が100%を超えないように）
      A.thrown++;
      A.thrownR[type] = (A.thrownR[type] ?? 0) + 1;
      A.landedR[type] = (A.landedR[type] ?? 0) + 1;
    }
    var dmg = _base(type) * (0.6 + A.v(Stat.power) / 20 * 0.8) * (0.7 + rng.next() * 0.6) * (1 + A.plan.pace.power + (dist == Range.inside ? 0.04 : 0)) * (A.st < 25 ? 0.75 : 1) * (counter ? hard : 1);
    // 攻める言葉・声かけ：効いた相手を詰めると大きい。まだ元気な相手には、ほとんど上乗せがない
    final rush = A.koRound || A.shout == Shout.now || A.shout == Shout.finish;
    if (rush) dmg *= D.hp < 45 || D.downs > 0 && D.hp < 60 ? 1.2 : 1.0;
    if (A.f.has(Trait.aggressive)) dmg *= 1.06;
    final lead = type == Stat.jab || type == Stat.hook || type == Stat.body;
    dmg *= 1 - A.arm(lead) / 250; // 腕が効いていると弱まる
    if (type != Stat.jab) A.addArm(lead, 0.6 * (1 + A.f.parts[Part.fist]! / 100)); // 強打を打つと腕にたまる（拳の古傷で多く）
    dmg *= 1 + ((A.rebound - D.rebound) * 0.008).clamp(-0.04, 0.04);
    if (type != Stat.jab) dmg *= 1 - A.f.parts[Part.fist]! / 250; // 古傷の拳は強打が弱まる
    if (A.f.techs.contains(Tech.stepIn) && type == Stat.cross) dmg *= 1.12;
    final liver = !head && A.f.techs.contains(Tech.liverShot) && rng.chance(A.plan.aim == Tech.liverShot ? 0.35 : 0.25);
    if (liver) dmg *= 1.35;
    // 打ち方を強くする技（派手な技は、時々大きく決まる）
    final pt = tech ?? _powerTech(A, type);
    var shown = false;
    if (pt != null && tech == null) {
      final aimed = pt == A.plan.aim;
      final m = techMult(A.f, pt, scouted: this.big); // 技の段階（覚えた0.7・使える1・得意1.25）
      if (pt.flashy) {
        A.lastTech = pt;
        if (rng.chance((aimed ? 0.3 : 0.22) * m)) {
          dmg *= 1 + 0.45 * m;
          shown = true;
        } else {
          dmg *= 1.08;
        }
      } else {
        dmg *= 1 + (aimed ? 0.16 : 0.12) * m;
        shown = rng.chance((aimed ? 0.3 : 0.15) * m);
      }
      if (shown) {
        A.techLands[pt] = (A.techLands[pt] ?? 0) + 1;
        if (A.f.techStage(pt) == 3 && rng.chance(0.5)) {
          _say('${_n(a)}の代名詞、${pt.ja}！', "${_n(a)}'s signature ${pt.en}!", side: a, big: true);
        }
      }
    }
    // 相手が効いているときに強い技（ロープ際の連打・デンプシーロールなど）
    final fin = [for (final t in A.f.techs) if (t.kinds.contains(TK.finisher)) t];
    if (fin.isNotEmpty && D.hp < 40) {
      dmg *= 1.2;
      if (!shown && rng.chance(0.3)) {
        shown = true;
        _say('${_n(a)}の${rng.pick(fin).ja}！${_n(d)}を追い詰める', '${_n(a)} with the ${rng.pick(fin).en}! ${_n(d)} is trapped', side: a, big: true);
      }
    }
    if (!head) A.setupReady = true;
    if (head && d == 0 && waterCut) dmg *= 1.07; // 水抜きの日は打たれ弱い
    if (head && d == 1 && missedWeight) dmg *= 1.05; // 計量に失敗すると相手は当日楽
    // 相手の弱み：見抜く前は少し、見抜いて狙えば大きく効く
    if (d == 1 && oppWeak == Weak.chin && head) dmg *= found.contains(Weak.chin) ? 1.25 : 1.08;
    if (d == 1 && oppWeak == Weak.body && !head) dmg *= found.contains(Weak.body) ? 1.35 : 1.1;
    if (A.rt(RingTrait.onePunch) && type != Stat.jab) dmg *= 1.12;
    A.landed++;
    A.chain = true;
    A.lastType = type;
    A.landedT[type] = (A.landedT[type] ?? 0) + 1;
    A.landedRound++;
    if (type != Stat.jab) {
      A.power++;
      A.powerRound++;
    }
    if (head) {
      D.hp -= _dmgK * dmg / (0.65 + D.v(Stat.chin) / 20 * 0.6) * (1 + D.f.parts[Part.chin]! / 300) * (D.rt(RingTrait.ironChin) ? 0.85 : 1) * (D.rt(RingTrait.glassChin) ? 1.2 : 1) * (D.rt(RingTrait.sturdyLegs) ? 0.95 : 1);
      D.minHp = math.min(D.minHp, D.hp);
      D.recentHeadHits++;
      if (dmg > 9) D.swell = math.min(100, D.swell + dmg * 0.8 * (D.rt(RingTrait.swellProne) ? 1.4 : 1) * (A.shout == Shout.eyes ? 1.6 : 1));
      if (dmg > 10.5) D.legs = math.min(100, D.legs + dmg * 0.5 * (D.rt(RingTrait.sturdyLegs) ? 0.6 : 1)); // 効いた強打で足にくる
      if (A.shout == Shout.crushHand) D.addArm(false, 1.5);
      if (dmg > 10 && rng.chance(0.07 * (1 + D.f.parts[Part.brow]! / 40) * (D.rt(RingTrait.cutProne) ? 1.5 : 1) * (D.f.has(Trait.durable) ? 0.7 : 1))) {
        D.cut++;
        D.punchCuts++;
        _say('${_n(d)}の${rng.chance(0.5) ? '右目の上' : '左のまぶた'}が切れた', '${_n(d)} is cut ${rng.chance(0.5) ? 'over the right eye' : 'on the left eyelid'}', side: d, big: true);
      }
    } else {
      D.body += _dmgK * dmg * 1.1 * (D.rt(RingTrait.ironBody) ? 0.8 : 1);
      D.bodyTaken += dmg;
      D.legs = math.min(100, D.legs + _dmgK * dmg * (liver ? 1.6 : 0.4) * (D.rt(RingTrait.sturdyLegs) ? 0.6 : 1) * (A.shout == Shout.stopLegs ? 1.6 : 1) * (A.plan.way == Way.bodyAttack ? 1.8 : 1)); // ボディ攻めは足を削る（足を使う相手に効く）
      D.st = math.max(0, D.st - dmg * 0.9);
      D.hp -= _dmgK * dmg * 0.25;
    }
    final big = dmg > 10.5;
    // 打たれると熱くなる：作戦を忘れて打ち合いに行く（次の合間まで）
    if (big && D.rt(RingTrait.hotHead) && !D.f.has(Trait.calm) && rng.chance(0.4)) {
      D.plan.range = Range.inside;
      D.plan.pace = Pace.high;
    }
    if (silent) {
      // 決め技の実況はもう出した
    } else if (shown && pt != null) {
      _say('${_n(a)}の${pt.ja}！${pt.flashy ? '決まった！' : ''}', '${_n(a)} lands the ${pt.en}!${pt.flashy ? ' What a shot!' : ''}', side: a, big: true);
    } else if (liver) {
      _say('${_n(a)}のレバーブロー！${_n(d)}の動きが止まる', '${_n(a)} digs a liver shot! ${_n(d)} freezes', side: a, big: true);
    } else if (counter) {
      final h = _hand(A, type);
      final pj = type == Stat.body ? 'ボディ' : '${h.$1}${punchJa(type)}', pe = type == Stat.body ? 'body shot' : '${h.$2} ${punchEn(type)}';
      _say('${_n(a)}のカウンター！$pjがまともに入った', '${_n(a)} counters! A clean $pe lands', side: a, big: true);
      if (a == 0 && oppWeak == Weak.rightHand) _find(Weak.rightHand);
    } else if (big || rng.chance(0.55)) {
      final t = _hitText(a, type, big);
      _say(t[0], t[1], side: a, big: big);
      if (big && rng.chance(0.3)) _crowd(rng.chance(0.5) ? '会場がどよめく' : '大きな歓声が上がる', rng.chance(0.5) ? 'The crowd gasps' : 'A big roar goes up');
    }
    _swing(a, dmg);
    if (d == 1) {
      if (!head && oppWeak == Weak.body && D.body > 35) _find(Weak.body);
      if (head && oppWeak == Weak.chin && big) _find(Weak.chin);
    }
    // ダウン
    if (D.hp <= 0 || D.body >= 100) {
      _down(d, bodyShot: D.body >= 100 && D.hp > 0);
      return;
    }
    // レフェリーが止める
    if ((D.hp < 14 && D.recentHeadHits >= (D.rt(RingTrait.sturdyLegs) ? 6 : 4) || D.hp < 25 && D.legs >= 85) && rng.chance(0.25)) {
      _say('レフェリーが割って入った！試合を止める', 'The referee steps in and waves it off!', big: true);
      _finish(a, Method.tko);
      return;
    }
    // 傷がひどい
    _cutStop(d);
  }

  /// 傷が深くなったらドクターが止める。パンチの傷なら打った側のTKO勝ち、
  /// 故意のバッティングの傷なら反則した側の失格、
  /// 偶然のバッティングの傷なら、4ラウンド終了前は負傷引き分け・5ラウンドからは途中のラウンドも採点して負傷判定
  void _cutStop(int d) {
    final D = c[d];
    if (D.cut < 3 || over) return;
    _say('ドクターが傷を見て、試合を止めた', 'The doctor checks the cut and stops the fight', big: true, kind: CallKind.ring);
    if (D.foulCuts > 0 && D.foulCuts >= D.punchCuts && D.foulCuts >= D.buttCuts) {
      _say('故意のバッティングによる傷と判断され、${_n(1 - d)}は失格', 'The cut came from a deliberate butt — ${_n(1 - d)} is disqualified', big: true, kind: CallKind.ring);
      _finish(d, Method.dq);
    } else if (D.buttCuts > 0 && D.buttCuts >= D.punchCuts) {
      _say('バッティングによる傷と判断された', 'The cut is ruled to be from a clash of heads', kind: CallKind.ring);
      if (round <= 4) {
        _finish(-1, Method.techDraw);
      } else {
        _scoreRound(); // 止まったラウンドも、そこまでで採点する
        _decide(tech: true);
      }
    } else {
      _say('パンチによる傷と判断され、${_n(1 - d)}のTKO勝ち', 'The cut came from punches — TKO win for ${_n(1 - d)}', big: true, kind: CallKind.ring);
      _finish(1 - d, Method.tko);
    }
  }

  void _down(int d, {bool bodyShot = false}) {
    final D = c[d];
    D.downs++;
    D.downsRound++;
    _say(bodyShot ? 'ボディで${_n(d)}が崩れ落ちた！ダウン！' : 'ダウン！${_n(d)}が倒れた！', bodyShot ? '${_n(d)} folds from the body shot! Down!' : 'Down goes ${_n(d)}!', side: 1 - d, big: true, down: true);
    if (D.downsRound >= 3) {
      _say('1ラウンドに3度のダウン。試合終了', 'Three knockdowns in the round. It\'s over', big: true);
      _finish(1 - d, Method.tko);
      return;
    }
    final rise = 0.3 + D.v(Stat.chin) * 0.018 + D.v(Stat.heart) * 0.014 - (D.downs - 1) * 0.18 - D.f.wear * 0.003;
    if (rng.chance(rise.clamp(0.05, 0.95))) {
      D.hp = 18 + D.v(Stat.chin) * 1.1 + D.v(Stat.heart) * 0.6;
      D.body = math.min(D.body, 70);
      _say('${_n(d)}、カウント8で立ち上がった', '${_n(d)} beats the count at eight', side: d);
      if (d == 0 && !cruxUsed.contains(Crux.down)) _cruxAt = Crux.down;
      _crowd('場内が総立ちになる', 'The arena is on its feet', big: true);
      _pundit(D.hp < 45 ? 'よく立ちました。でもダメージは残っています' : 'すぐ立ちました。足はしっかりしています', D.hp < 45 ? 'He beat the count, but he is still hurt' : 'Up quickly. His legs look fine');
    } else {
      _say('カウント10。${_n(d)}は立てない', 'Ten! ${_n(d)} can\'t get up', big: true);
      _finish(1 - d, Method.ko);
    }
  }

  void _endRound() {
    shoutsLeft = 1;
    for (final x in c) {
      x.moodSwing = x.f.has(Trait.moody) ? (rng.gauss() * 0.025).clamp(-0.05, 0.05) : 0;
    }
    _scoreRound();
    for (final x in c) {
      x.deductR = 0;
      x.takeRound = false;
      x.mode = '';
    }
    _say('第$roundラウンド終了', 'End of round $round', big: true, kind: CallKind.ring);
    if (round == rounds - 1 && rounds >= 4 && _close()) _say('接戦のまま、最終ラウンドへ', 'Too close to call going into the last round', big: true, kind: CallKind.flow);
    if (round == 3 && rounds >= 6) _roundThreePundit();
    for (final x in c) {
      x.sharp = 0;
      x.steady = false;
      x.koRound = false;
      x.restRound = false;
    }
    // 相手の様子
    final o = c[1];
    oppSigns.clear();
    if (o.st < 40) oppSigns.addAll(['相手は息が上がってきた', 'He is breathing hard']);
    if (o.hp < 40) oppSigns.addAll(['相手の膝が揺れている', 'His legs look shaky']);
    if (o.body > 45) oppSigns.addAll(['ボディを嫌がっている', 'He hates the body shots']);
    if (o.swell > 40) oppSigns.addAll(['相手の目が腫れてきた', 'His eye is swelling']);
    if (oppWeak == Weak.stamina && round >= rounds ~/ 2 && o.st < 55) _find(Weak.stamina);
    if (oppWeak == Weak.rightHand && round >= 2 && rng.chance(0.25 + c[0].v(Stat.read) * 0.02)) _find(Weak.rightHand);
    _readQuirks();
    if (round >= rounds) {
      _decide();
      return;
    }
    _oppTowel();
    if (over) return;
    if (trainerDecides && !interactive) _coachTowel();
    if (over) return;
    // 合間の回復
    for (final x in c) {
      final rec = x.rt(RingTrait.quickRecover) ? 1.25 : 1.0;
      x.st = math.min(100, x.st + (14 + x.v(Stat.stamina) * 0.9) * rec);
      x.hp = math.min(100, x.hp + (5 + x.v(Stat.heart) * 0.15 + x.v(Stat.recovery) * 0.25) * rec); // 回復力
      x.body = math.max(0, x.body - 8);
      x.legs = math.max(0, x.legs - 5);
      x.armL = math.max(0, x.armL - 4);
      x.armR = math.max(0, x.armR - 4);
    }
    // 相手の陣営も合間に水と息を整える
    c[1].st = math.min(100, c[1].st + 8);
    if (c[1].cut > 0 && rng.chance(0.4)) c[1].cut--;
    if (oppWeak == Weak.stamina && round >= rounds ~/ 2) c[1].st = math.max(0, c[1].st - 10);
    round++;
    moment = 0;
    _adapt();
    if (oppChangeJa.isNotEmpty && interactive && !cruxUsed.contains(Crux.oppChange)) _cruxAt = Crux.oppChange;
  }

  Crux? _cruxAt; // 次のラウンドの初めに止める山場

  /// 互角とみなす差（これより小さいとジャッジは10-10を付ける）
  static const _evenBand = 0.2;

  /// 3人のジャッジがこのラウンドを採点する：力のある当たり・手数・主導権（距離）・守り・ダウン
  /// ダウンを奪った側が10、奪われた側は 9−（ダウンの差）。両者ダウンなら差し引き。減点はその後で引く
  void _scoreRound() {
    final base0 = _roundScore(0), base1 = _roundScore(1);
    final net = c[0].downsRound - c[1].downsRound;
    final pts = <List<int>>[];
    for (var j = 0; j < 3; j++) {
      final je = panel.length == 3 ? panel[j].eye : null;
      final s0 = base0 + _judgeLean(0, je) + rng.gauss() * 0.6 + (homeChamp ? 0.4 : 0), s1 = base1 + _judgeLean(1, je) + rng.gauss() * 0.6 + (away && !neutralJudges ? 0.45 : 0);
      var p0 = 10, p1 = 10;
      if (net > 0) {
        p0 = 9 - net;
      } else if (net < 0) {
        p1 = 9 + net;
      } else if ((s0 - s1).abs() > _evenBand) {
        if (s0 > s1) {
          p1 = 9;
        } else {
          p0 = 9;
        }
      }
      p0 -= c[0].deductR;
      p1 -= c[1].deductR;
      c[0].judge[j] += p0;
      c[1].judge[j] += p1;
      pts.add([p0, p1]);
    }
    final why = _roundWhy(pts);
    roundCards.add(RoundCard(round, pts, why[0], why[1]));
  }

  /// ジャッジの好みで足す点
  double _judgeLean(int s, JudgeEye? e) {
    final x = c[s], o = c[1 - s];
    return switch (e) {
      JudgeEye.volume => x.thrownRound * 0.025 + x.landedRound * 0.1,
      JudgeEye.power => x.powerRound * 0.35,
      JudgeEye.control => (x.rangeShareR - 0.5) * 1.6,
      JudgeEye.defense => x.dodgedR * 0.05 - o.landedRound * 0.04,
      null => 0.0,
    };
  }

  /// 見る目の高いトレーナーの、ジャッジについての助言
  String judgeAdvice() {
    if (eye < 12 || panel.length < 3) return '';
    final n = <JudgeEye, int>{};
    for (final j in panel) {
      n[j.eye] = (n[j.eye] ?? 0) + 1;
    }
    final top = n.entries.reduce((a, b) => a.value >= b.value ? a : b);
    if (top.value < 2) return tr('好みがばらけている。どの回もはっきり取りたい', 'Mixed panel. Win every round clearly');
    return switch (top.key) {
      JudgeEye.volume => tr('手数を見るジャッジが2人。手を止めるな', 'Two of them count punches. Keep busy'),
      JudgeEye.power => tr('強打を見るジャッジが2人。大きいのを当てろ', 'Two of them like power. Land the big ones'),
      JudgeEye.control => tr('主導権を見るジャッジが2人。自分の距離で戦え', 'Two of them score ring control. Fight at your range'),
      JudgeEye.defense => tr('守りを見るジャッジが2人。もらうな', 'Two of them like defence. Don\'t get hit'),
    };
  }

  /// ラウンドの採点のもと（ジャッジが見るもの）
  double _roundScore(int s) {
    final x = c[s];
    final lead = (x.rangeShareR - 0.5) * (x.plan.range == Range.inside ? 2.0 : 1.2);
    return x.powerRound * 1.0 + x.landedRound * 0.4 + lead + x.dodgedR * 0.04 - x.clinchR * 0.15;
  }

  /// ラウンドの採点の理由（自分の側から）
  List<String> _roundWhy(List<List<int>> pts) {
    final me = c[0], o = c[1];
    final m0 = pts.where((p) => p[0] > p[1]).length, m1 = pts.where((p) => p[1] > p[0]).length;
    final n = _n(0);
    if (me.downsRound != o.downsRound) {
      return o.downsRound > me.downsRound
          ? ['$nがダウンを奪った', '$n scored a knockdown']
          : ['$nがダウンを奪われた', '$n was knocked down'];
    }
    if (m0 == m1) return ['互角のラウンド', 'An even round'];
    final good = m0 > m1;
    final diffs = <(double, String, String)>[
      ((me.powerRound - o.powerRound) * 1.0, '強打の数（${me.powerRound}対${o.powerRound}）', 'power shots (${me.powerRound}–${o.powerRound})'),
      ((me.landedRound - o.landedRound) * 0.4, '当たった数（${me.landedRound}対${o.landedRound}）', 'punches landed (${me.landedRound}–${o.landedRound})'),
      ((me.rangeShareR - o.rangeShareR) * 1.6, me.plan.range == Range.inside ? '前に出た圧力' : '距離の支配', me.plan.range == Range.inside ? 'pressure' : 'ring control'),
      ((me.dodgedR - o.dodgedR) * 0.04, '守り（外させた数 ${me.dodgedR}対${o.dodgedR}）', 'defence (${me.dodgedR}–${o.dodgedR} made to miss)'),
    ];
    diffs.sort((a, b) => good ? b.$1.compareTo(a.$1) : a.$1.compareTo(b.$1));
    final d = diffs.first;
    return good ? ['$nが${d.$2}で上回った', '$n won it on ${d.$3}'] : ['$nは${d.$2}で下回った', '$n lost it on ${d.$3}'];
  }

  /// 担当トレーナーの一言（前のラウンドを見て。見る目が低いと大ざっぱ）
  String coachLine() {
    final me = c[0], o = c[1];
    final myL = me.landedRoundAll, opL = o.landedRoundAll;
    final lines = <List<String>>[];
    if (me.hp < 45 || me.downs > 0 && me.downsRound > 0) lines.add(['効いてるぞ。まずガードを固めて、立て直せ', 'You are hurt. Tighten up and recover first']);
    if (opL > myL * 1.4 + 2) lines.add(['打ち合いで負けている（当たり$myL対$opL）。守り方を変えろ', 'You are losing the exchanges ($myL–$opL landed). Change how you defend']);
    final share = me.rangeShareR;
    if (me.plan.range != o.plan.range && share < 0.4) {
      lines.add([me.plan.range == Range.outside ? '距離を取れていない。足を使え' : me.plan.range == Range.inside ? '中に入れていない。もっと圧をかけろ' : '距離を相手に決められている', me.plan.range == Range.outside ? 'You are not keeping him off. Use your feet' : me.plan.range == Range.inside ? 'You are not getting inside. More pressure' : 'He is deciding the distance']);
    }
    if (me.plan.range != o.plan.range && share > 0.65) lines.add(['距離はこっちのものだ。このまま', 'The distance is ours. Keep it there']);
    if (o.plan.guard == Guard.counter && me.plan.range == Range.inside && me.plan.pace == Pace.high) lines.add(['相手はカウンター待ちだ。不用意に入るな。離れてジャブを突け', 'He is waiting to counter. Stop walking in. Stay out and jab']);
    if (me.plan.guard == Guard.counter && o.plan.range == Range.outside) lines.add(['相手が出てこない。待っていても始まらない', 'He will not come to you. Waiting gets you nothing']);
    if (me.plan.guard != Guard.counter && (o.plan.range == Range.inside || o.plan.pace == Pace.high) && me.v(Stat.read) >= 10) lines.add(['相手は前に出てくる。カウンターを狙え', 'He keeps coming forward. Set up the counter']);
    for (final t in me.plan.punches) {
      final th = me.thrownR[t] ?? 0, la = me.landedR[t] ?? 0;
      if (th >= 4 && la / th < 0.25) lines.add(['${punchJa(t)}が読まれている（$th発中$la発）。別の手を混ぜろ', 'He has read the ${punchEn(t)} ($la of $th). Mix it up']);
      if (th >= 4 && la / th >= 0.45) lines.add(['${punchJa(t)}がよく当たっている（$th発中$la発）', 'The ${punchEn(t)} is landing ($la of $th)']);
    }
    if (o.body > 40 && (me.landedR[Stat.body] ?? 0) >= 2) lines.add(['ボディが効いている。続けろ', 'The body shots are working. Keep at it']);
    if (o.st < 40) lines.add(['相手はばてている。攻め時だ', 'He is tiring. Time to go']);
    if (me.st < 40) lines.add(['息が上がっている。手数を落とせ', 'You are gassed. Throw less']);
    if (lines.isEmpty) lines.add(['悪くない。このまま行け', 'Not bad. Keep going']);
    // 見る目が低いトレーナーは、時々大ざっぱなことしか言えない
    if (eye < 6 && Rng(seed * 17 + round * 31 + eye).chance(0.4)) return tr('「とにかく気合いだ！」', '"Just dig deep!"');
    return tr('「${lines.first[0]}」', '"${lines.first[1]}"');
  }

  /// 勝ち負けを分けたこと（3つ。日本語・英語の対）
  List<List<String>> reasons() {
    final me = c[0], o = c[1];
    final n = _n(0);
    final cand = <(double, String, String)>[];
    void add(double v, String ja, String en) => cand.add((v, ja, en));
    if (o.downs > 0) add(o.downs * 3.0, 'ダウンを${o.downs}度奪った', 'Put him down ${o.downs} time${o.downs > 1 ? 's' : ''}');
    if (me.downs > 0) add(-me.downs * 3.0, 'ダウンを${me.downs}度奪われた', 'Was put down ${me.downs} time${me.downs > 1 ? 's' : ''}');
    final pd = me.power - o.power;
    if (pd != 0) add(pd / 5, pd > 0 ? '強打の数で上回った（${me.power}対${o.power}）' : '強打の数で下回った（${me.power}対${o.power}）', pd > 0 ? 'Out-landed him with power shots (${me.power}–${o.power})' : 'Was out-landed with power shots (${me.power}–${o.power})');
    final share = me.rangeAllT == 0 ? 0.5 : me.rangeWonT / me.rangeAllT, oShare = o.rangeAllT == 0 ? 0.5 : o.rangeWonT / o.rangeAllT;
    if (me.plan.range != o.plan.range || (share - oShare).abs() > 0.1) {
      final pct = (share * 100).round();
      add((share - oShare) * 6, share >= oShare ? '思いどおりの距離で戦えた（$pct%）' : '相手の距離で戦わされた（自分の距離は$pct%）', share >= oShare ? 'Fought at his own distance ($pct%)' : 'Was dragged into the other man\'s range (own distance $pct%)');
    }
    final e = styleEdge(me.f.style, o.f.style);
    if (e != 0) add(e * 1.5, e > 0 ? '型の相性がよかった（${me.f.style.ja}は${o.f.style.ja}に強い）' : '型の相性が悪かった（${me.f.style.ja}は${o.f.style.ja}が苦手）', e > 0 ? 'Good style match-up (${me.f.style.en} beats ${o.f.style.en})' : 'Bad style match-up (${me.f.style.en} struggles with ${o.f.style.en})');
    if (o.bodyTaken > 90) add(o.bodyTaken / 70, 'ボディで${_n(1)}のスタミナを削った', 'Body work drained ${_n(1)}');
    if (me.bodyTaken > 90) add(-me.bodyTaken / 70, 'ボディを打たれて足が止まった', 'The body shots slowed $n down');
    if (o.st < 30) add(1.4, '${_n(1)}が終盤に失速した', '${_n(1)} faded late');
    if (me.st < 30) add(-1.4, '$nが終盤に息が上がった', '$n ran out of gas');
    for (final w in found) {
      add(1.2, '相手の弱み（${w.ja}）を突いた', 'Exploited his weakness (${w.en})');
    }
    final a0 = me.thrown == 0 ? 0.0 : me.landed / me.thrown, a1 = o.thrown == 0 ? 0.0 : o.landed / o.thrown;
    if ((a0 - a1).abs() > 0.04) add((a0 - a1) * 12, a0 > a1 ? '正確さで上回った（命中${(a0 * 100).round()}%対${(a1 * 100).round()}%）' : '正確さで下回った（命中${(a0 * 100).round()}%対${(a1 * 100).round()}%）', a0 > a1 ? 'More accurate (${(a0 * 100).round()}% vs ${(a1 * 100).round()}%)' : 'Less accurate (${(a0 * 100).round()}% vs ${(a1 * 100).round()}%)');
    if (me.cut >= 2) add(-1.2, '傷に苦しんだ', 'The cut hurt his chances');
    if (away && (result?.method == Method.decision || result?.method == Method.draw)) add(-1.0, '敵地の判定だった', 'Away judges on the cards');
    final win = result?.winner == 0, lose = result?.winner == 1;
    cand.sort((a, b) => win ? b.$1.compareTo(a.$1) : lose ? a.$1.compareTo(b.$1) : b.$1.abs().compareTo(a.$1.abs()));
    return [for (final x in cand.take(3)) [x.$2, x.$3]];
  }

  void _find(Weak w) {
    if (found.add(w)) {
      _say('見抜いた：${w.ja}', 'Read him: ${w.en}', side: 0, big: true);
      _pundit('${_n(0)}の陣営は気づきましたね。${_n(1)}の${w == Weak.body ? 'ボディ' : w == Weak.chin ? 'あご' : w == Weak.stamina ? '後半のスタミナ' : '右の癖'}を狙えます', '${_n(0)}\'s corner has spotted it. They can go after ${_n(1)}\'s ${w == Weak.body ? 'body' : w == Weak.chin ? 'chin' : w == Weak.stamina ? 'late stamina' : 'right-hand habit'}');
    }
  }

  /// 採点が競っているか（ジャッジ3人の差の平均が2点以内）
  bool _close() => ([for (var j = 0; j < 3; j++) c[0].judge[j] - c[1].judge[j]].reduce((a, b) => a + b) / 3).abs() <= 2;

  /// タイトル戦の入場とリングアナのコール。ふつうの試合は短く
  void _intro() {
    final a = _n(0), b = _n(1);
    if (hype >= 60) _say('計量でにらみ合った二人。前評判は最高潮だ', 'They stared each other down at the weigh-in. The buzz is enormous', kind: CallKind.crowd);
    if (peak >= 85) _say('$aは最高の仕上がりでリングに上がった', "$a looks in perfect shape tonight", kind: CallKind.pundit);
    if (peak >= 0 && peak < 60) _say('$aは、どこか体が重そうに見える', "$a doesn't look quite himself", kind: CallKind.pundit);
    if (familyWatch) _say('客席には$aの家族の姿がある', "$a's family is in the crowd tonight", kind: CallKind.crowd);
    if (big) {
      _say('リングアナ「青コーナー、$b！」', 'Ring announcer: "In the blue corner, $b!"', kind: CallKind.ring);
      _crowd('相手の応援団から声が上がる', 'His supporters make some noise');
      _say('リングアナ「赤コーナー、$a！」', 'Ring announcer: "In the red corner, $a!"', kind: CallKind.ring, big: true);
      _crowd('会場が揺れるほどの歓声', 'The building shakes', big: true);
      _pundit('${c[0].f.style.ja}の$aと、${c[1].f.style.ja}の$b。距離の取り合いが鍵です', '$a (${c[0].f.style.en.toLowerCase()}) against $b (${c[1].f.style.en.toLowerCase()}). The fight for distance is the key');
    } else {
      _say('両者リング中央へ。レフェリーの注意を聞く', 'Both men meet the referee at center ring', kind: CallKind.ring);
    }
  }

  /// 最終ラウンドの初め：採点の見立てと解説
  void _finalRound() {
    final d = [for (var j = 0; j < 3; j++) c[0].judge[j] - c[1].judge[j]].reduce((a, b) => a + b) / 3;
    final a = _n(0);
    if (d.abs() <= 2) {
      _pundit('採点は競っています。この3分で決まります', 'The cards are close. These three minutes decide it');
    } else if (d > 0) {
      _pundit('$aは守り切れば勝ちが見えます', 'If $a stays safe, the win is there');
    } else {
      _pundit('$aは倒しにいくしかありません', '$a has to go for the knockout');
    }
  }

  /// 3ラウンド目の終わりの解説：ここまでの流れ
  void _roundThreePundit() {
    final me = c[0], o = c[1];
    final s0 = me.rangeAllT == 0 ? 0.5 : me.rangeWonT / me.rangeAllT, s1 = o.rangeAllT == 0 ? 0.5 : o.rangeWonT / o.rangeAllT;
    if ((s0 - s1).abs() > 0.2) {
      final w = s0 > s1 ? 0 : 1;
      _pundit('ここまでは${_n(w)}が距離を支配していますね', 'So far ${_n(w)} is controlling the distance');
    } else if (me.power != o.power) {
      final w = me.power > o.power ? 0 : 1;
      _pundit('${_n(w)}の強打のほうが多く当たっています', '${_n(w)} is landing the heavier shots');
    } else {
      _pundit('互いに譲らない、いい試合です', 'Neither man is giving an inch. A good fight');
    }
  }

  /// 流れのまとめ：どちらが押しているか、このラウンドの当たりの数
  void _flowCall() {
    final me = c[0], o = c[1];
    final x = me.landedRoundAll, y = o.landedRoundAll;
    final lead = momentum + (x - y) * 0.6; // 流れと、このラウンドの当たりの差
    if (lead.abs() < 1.5) {
      _say('流れ：互角。$_n0と$_n1が探り合う（当たり$x対$y）', 'Momentum: even. Both men probing ($x–$y landed)', kind: CallKind.flow);
      return;
    }
    final w = lead > 0 ? 0 : 1, l = 1 - w;
    final L = c[l];
    final how = L.body > 40
        ? '${_n(l)}はボディが効いて足が止まりかけている'
        : L.hp < 50
            ? '${_n(l)}は効いている'
            : c[w].rangeShareR > 0.65 && c[w].plan.range != L.plan.range
                ? '${_n(w)}の距離で試合が進んでいる'
                : '${_n(l)}は下がり始めた';
    final howEn = L.body > 40
        ? '${_n(l)} is slowing from the body work'
        : L.hp < 50
            ? '${_n(l)} is hurt'
            : c[w].rangeShareR > 0.65 && c[w].plan.range != L.plan.range
                ? 'it is being fought at ${_n(w)}\'s distance'
                : '${_n(l)} is starting to back up';
    _say('流れ：${_n(w)}が押している（当たり$x対$y）。$how', 'Momentum: ${_n(w)} on top ($x–$y landed). ${howEn[0].toUpperCase()}${howEn.substring(1)}', side: w, kind: CallKind.flow);
  }

  String get _n0 => _n(0);
  String get _n1 => _n(1);

  /// 打った手（右構えは前が左・後ろが右。サウスポーは入れ替わる）
  (String, String) _hand(Corner A, Stat type) {
    final lead = type == Stat.jab || type == Stat.hook;
    return (A.f.stance == Stance.orthodox) == lead ? ('左', 'left') : ('右', 'right');
  }

  /// 当たったときの文：距離・パンチ・効き方で変える
  List<String> _hitText(int a, Stat type, bool big) {
    final A = _n(a), D = _n(1 - a), d = c[1 - a];
    final h = _hand(c[a], type);
    final where = switch (dist) {
      Range.outside => ['距離の外から', 'From range,'],
      Range.inside => ['懐に潜って', 'Up close,'],
      Range.mid => ['踏み込んで', 'Stepping in,'],
    };
    final punch = switch (type) {
      Stat.jab => rng.chance(0.5) ? ['ジャブを2つ突く', 'doubles the jab'] : ['鋭いジャブ', 'snaps out a sharp jab'],
      Stat.cross => ['${h.$1}ストレートを打ち抜く', 'drives the ${h.$2} hand through'],
      Stat.hook => ['${h.$1}フックを叩きつける', 'slams a ${h.$2} hook'],
      Stat.upper => ['アッパーを突き上げる', 'rips an uppercut'],
      _ => ['低く沈んでボディ', 'dips and digs to the body'],
    };
    List<String> react;
    if (big) {
      react = type == Stat.body
          ? rng.pick([['$Dが体を折る', '$D doubles over'], ['$Dの動きが止まる', '$D freezes']])
          : rng.pick([['$Dの顔が跳ね上がる', "$D's head snaps back"], ['$Dがよろめく', '$D staggers'], ['$Dの膝が落ちかける', "$D's knees dip"]]);
    } else if (d.hp < 40) {
      react = ['$Dの膝が揺れている', "$D's legs are shaky"];
    } else if (type == Stat.jab) {
      react = rng.pick([['$Dは前に出られない', '$D cannot get in'], ['$Dの顔がのけぞる', "$D's head goes back"]]);
    } else if (type == Stat.body) {
      react = d.body > 40 ? ['$Dが顔をしかめる', '$D winces'] : ['$Dが肘を下げる', '$D drops his elbows'];
    } else {
      react = rng.pick([['$Dはガードを固める', '$D covers up'], ['$Dが一歩下がる', '$D takes a step back']]);
    }
    return ['$A、${where[0]}${punch[0]}。${react[0]}', '${where[1]} $A ${punch[1]}. ${react[1][0].toUpperCase()}${react[1].substring(1)}'];
  }

  void _decide({bool tech = false}) {
    var w0 = 0, w1 = 0;
    for (var j = 0; j < 3; j++) {
      if (c[0].judge[j] > c[1].judge[j]) w0++;
      if (c[1].judge[j] > c[0].judge[j]) w1++;
    }
    final m = tech ? Method.techDecision : Method.decision;
    if (w0 >= 2) {
      _finish(0, m);
    } else if (w1 >= 2) {
      _finish(1, m);
    } else {
      _finish(-1, tech ? Method.techDraw : Method.draw);
    }
  }

  void _finish(int winner, Method m) {
    result = BoutResult(winner, m, round, [for (var j = 0; j < 3; j++) [c[0].judge[j], c[1].judge[j]]]);
  }

  /// タオルを投げる（負けになる）
  void towel() {
    if (over) return;
    towelSide = 0;
    _say('${_n(0)}の陣営がタオルを投げた', "${_n(0)}'s corner throws in the towel", big: true);
    _finish(1, Method.tko);
  }

  /// 最後まで一気に進める（結果だけ）
  BoutResult runToEnd({GamePlan? plan}) {
    if (plan != null) {
      c[0].plan = plan.copy();
    } else if (moment == 0 && round == 1) {
      _plan(0);
    }
    while (!over) {
      step();
      if (betweenRounds) {
        final me = c[0];
        _plan(0);
        setCorner(me.plan, [if (me.cut > 0) Care.cut, Care.breath]);
      }
    }
    return result!;
  }
}

extension on Corner {
  double stats(Stat s) => f.stats[s]!;
}
