import 'dart:math' as math;

import 'lang.dart';
import 'names.dart';
import 'persona.dart';
import 'training.dart';
import 'rng.dart';
import 'stats.dart';

/// 性格。伸び方と、試合中に会長の声を聞くかに効く
enum Trait {
  hatesLosing('負けず嫌い', 'Hates Losing', '負けた後によく伸びる', 'Grows faster after a loss'),
  badCut('減量が苦手', 'Bad Weight Cutter', '減量が当日のスタミナに響きやすい', 'Weight cuts drain more stamina'),
  bigStageNerves('大舞台で固まる', 'Big-Stage Nerves', '大きな試合で力を出しにくい', 'Underperforms in big fights'),
  gymRat('練習の虫', 'Gym Rat', '練習でよく伸びるが疲れやすい', 'Grows faster, tires faster'),
  lazy('怠け癖', 'Lazy', '練習の伸びが鈍い', 'Slower growth in training'),
  moody('気分屋', 'Moody', '週ごとの伸びにむらがある', 'Uneven weekly growth'),
  coachable('素直', 'Coachable', '信頼が早く上がる', 'Builds trust quickly'),
  cocky('自信家', 'Cocky', '信頼が低いと指示を聞かない', 'Ignores orders when trust is low'),
  durable('丈夫', 'Durable', '怪我をしにくい。試合の傷も負いにくい', 'Rarely gets injured or cut'),
  calm('冷静', 'Composed', '劣勢でも作戦が崩れない。疲れても集中が切れない', 'Sticks to the plan when behind or tired'),
  timid('臆病', 'Timid', '打ち合いを避ける。打たれにくいが手数も少なく、効くと下がる', 'Avoids exchanges: hit less, throws less, backs off when hurt'),
  aggressive('好戦的', 'Aggressive', '打ち合いに付き合う。倒す力が上がるが、打たれやすい', 'Loves a war: more power, but more punches taken'),
  studious('研究熱心', 'Student of the Game', 'ビデオ研究がよく効く。試合中に相手の癖を見抜くのが速い', 'Film study pays off; reads opponents faster'),
  showoff('目立ちたがり', 'Showman', '大舞台・満員の会場で力を出す。派手な技を出したがる', 'Lifts on big nights and loves the flashy shots'),
  moodMaker('ムードメーカー', 'Life of the Gym', 'ジムの空気を良くして、仲間のやる気を上げる', 'Lifts the whole gym\'s spirits');

  const Trait(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 一緒に持たない性格（練習の虫と怠け癖・臆病と好戦的・冷静と気分屋）
bool traitClash(Trait t, List<Trait> have) {
  const pairs = [(Trait.gymRat, Trait.lazy), (Trait.timid, Trait.aggressive), (Trait.calm, Trait.moody), (Trait.timid, Trait.cocky)];
  return pairs.any((p) => (p.$1 == t && have.contains(p.$2)) || (p.$2 == t && have.contains(p.$1)));
}

/// 練習の種類（週の献立の1枠）。伸びる能力が違い、偏りで型を寄せられる
enum Train {
  mitt('ミット打ち', 'Mitts', 'ミット', 'Mitts', 10, {Stat.jab: 1.0, Stat.cross: 1.0, Stat.hook: 0.8, Stat.upper: 0.7, Stat.speed: 0.8, Stat.read: 0.2, Stat.combo: 0.7}),
  bag('サンドバッグ', 'Heavy Bag', 'バッグ', 'Bag', 11, {Stat.power: 1.1, Stat.body: 1.0, Stat.hook: 0.5, Stat.stamina: 0.3}),
  spar('スパーリング', 'Sparring', 'スパー', 'Spar', 16, {Stat.read: 1.0, Stat.slip: 0.8, Stat.guardFace: 0.8, Stat.guardBody: 0.5, Stat.heart: 0.6, Stat.chin: 0.25, Stat.jab: 0.3, Stat.ring: 0.6, Stat.focus: 0.4}),
  mass('マスボクシング', 'Mass Boxing', 'マス', 'Mass', 8, {Stat.read: 0.6, Stat.foot: 0.6, Stat.jab: 0.5, Stat.slip: 0.3, Stat.ring: 0.4}),
  shadow('シャドー', 'Shadowboxing', 'シャドー', 'Shadow', 6, {Stat.speed: 0.9, Stat.foot: 0.7}),
  road('ロードワーク', 'Roadwork', '走る', 'Run', 12, {Stat.stamina: 1.2, Stat.foot: 0.8, Stat.recovery: 0.6}),
  weights('筋力トレーニング', 'Strength Training', '筋トレ', 'Lift', 13, {Stat.power: 0.9, Stat.chin: 0.8, Stat.speed: -0.15, Stat.strength: 1.0}),
  defense('ディフェンス練習', 'Defense Drills', '守り', 'Defense', 9, {Stat.slip: 1.0, Stat.guardFace: 0.9, Stat.guardBody: 0.7}),
  core('腹筋・ボディ受け', 'Core & Body Work', '腹筋', 'Core', 14, {Stat.guardBody: 0.9, Stat.chin: 0.5, Stat.stamina: 0.3}),
  video('ビデオ研究', 'Film Study', 'ビデオ', 'Film', 2, {Stat.read: 0.9, Stat.focus: 0.4}),
  tech('技の練習', 'Technique Work', '技', 'Tech', 9, {}),
  rest('休み', 'Rest', '休み', 'Rest', -22, {}),
  // 強化：能力を1つだけ大きく伸ばす（保存は名前なので、並びは後ろに足していく）
  dJab('ジャブ強化', 'Jab Drills', 'ジャブ', 'Jab', 10, {Stat.jab: 1.5}),
  dCross('ストレート強化', 'Cross Drills', 'ストレート', 'Cross', 10, {Stat.cross: 1.5}),
  dHook('フック強化', 'Hook Drills', 'フック', 'Hook', 10, {Stat.hook: 1.5}),
  dUpper('アッパー強化', 'Uppercut Drills', 'アッパー', 'Upper', 10, {Stat.upper: 1.5}),
  dBody('ボディ打ち強化', 'Body Shot Drills', 'ボディ', 'Body', 11, {Stat.body: 1.5}),
  dPower('パンチ力強化', 'Power Drills', '強打', 'Power', 12, {Stat.power: 1.5}),
  dSpeed('速さ強化', 'Hand Speed Drills', '速さ', 'Speed', 9, {Stat.speed: 1.5}),
  dGuardFace('顔のガード強化', 'Head Guard Drills', '顔ガード', 'Guard', 9, {Stat.guardFace: 1.5}),
  dGuardBody('ボディのガード強化', 'Body Guard Drills', '腹ガード', 'Body G', 10, {Stat.guardBody: 1.5}),
  dSlip('よける強化', 'Slipping Drills', 'よける', 'Slip', 9, {Stat.slip: 1.5}),
  dFoot('足の強化', 'Footwork Drills', '足', 'Feet', 9, {Stat.foot: 1.5}),
  dStamina('スタミナ強化', 'Stamina Drills', 'スタミナ', 'Cardio', 13, {Stat.stamina: 1.5}),
  dChin('打たれ強さ強化', 'Chin Drills', '打たれ', 'Chin', 11, {Stat.chin: 1.5}),
  dRead('読み強化', 'Ring IQ Drills', '読み', 'IQ', 7, {Stat.read: 1.5}),
  dHeart('ハート強化', 'Grit Drills', 'ハート', 'Grit', 14, {Stat.heart: 1.5}),
  dCombo('コンビネーション強化', 'Combination Drills', '連打', 'Combos', 11, {Stat.combo: 1.5}),
  dRecovery('回復力強化', 'Recovery Drills', '回復', 'Recover', 10, {Stat.recovery: 1.5}),
  dStrength('体の強さ強化', 'Strength Drills', '体幹', 'Strength', 13, {Stat.strength: 1.5}),
  dRing('リングの支配強化', 'Ring Control Drills', 'リング', 'Ring', 10, {Stat.ring: 1.5}),
  dFocus('集中力強化', 'Focus Drills', '集中', 'Focus', 8, {Stat.focus: 1.5});

  const Train(this.ja, this.en, this.shortJa, this.shortEn, this.fatigue, this.effects);
  final String ja, en, shortJa, shortEn;
  String get short => tr(shortJa, shortEn);
  final int fatigue;
  final Map<Stat, double> effects;
  String get label => tr(ja, en);

  /// 能力を1つだけ鍛える「強化」の練習か
  bool get isDrill => name.startsWith('d') && effects.length == 1;

  /// 強化で鍛える能力
  Stat? get drillStat => isDrill ? effects.keys.first : null;

  /// ふつうの練習（強化でないもの）
  static List<Train> get basics => [for (final t in Train.values) if (!t.isDrill) t];

  /// 強化の練習
  static List<Train> get drills => [for (final t in Train.values) if (t.isDrill) t];

  /// 能力に当てる強化の練習
  static Train drillFor(Stat s) => Train.values.firstWhere((t) => t.drillStat == s);

  String get note => switch (this) {
        Train.mitt => tr('トレーナーの腕で伸びが変わる', 'Gains depend on the coach'),
        Train.bag => tr('拳を傷めることがある', 'Can hurt the hands'),
        Train.spar => tr('よく伸びるが、怪我と傷みの恐れ', 'Big gains, but injuries and wear'),
        Train.mass => tr('当てない軽いスパー。安全', 'Light, no-contact sparring. Safe'),
        Train.shadow => tr('型を寄せる効き目が強い', 'Best for shifting style'),
        Train.road => tr('減量の助けにもなる', 'Helps make weight'),
        Train.weights => tr('やりすぎると速さが少し落ちる', 'Too much costs a little speed'),
        Train.defense => tr('ウィービング・パーリング', 'Weaving and parrying'),
        Train.core => tr('疲れが大きい', 'Very tiring'),
        Train.video => tr('次の相手の弱みが見つかりやすい', 'May spot the next opponent\'s weakness'),
        Train.tech => tr('覚えている途中の技が進む', 'Works on the technique being learned'),
        Train.rest => tr('疲れが抜け、やる気が戻る', 'Recover and recharge'),
        Train.dJab => tr('引きの速いジャブを数百本', 'Hundreds of snapping jabs'),
        Train.dCross => tr('腰を回して打ち抜く', 'Turning the hips through the punch'),
        Train.dHook => tr('肘の角度を固めて振る', 'Locking the elbow angle'),
        Train.dUpper => tr('膝を使って下から突き上げる', 'Driving up from the knees'),
        Train.dBody => tr('低い姿勢から腹を打つ', 'Dropping low to dig to the body'),
        Train.dPower => tr('タイヤ叩き・メディシンボール', 'Tyre hammer and medicine ball'),
        Train.dSpeed => tr('スピードバッグ・軽い連打', 'Speed bag and fast combos'),
        Train.dGuardFace => tr('打たせてブロックで受ける', 'Taking shots on the gloves'),
        Train.dGuardBody => tr('肘で腹を守る形を固める', 'Elbows tight to cover the body'),
        Train.dSlip => tr('ロープをくぐる・首でかわす', 'Rope ducks and head movement'),
        Train.dFoot => tr('ラダー・リングの角を回る', 'Ladder work and cutting angles'),
        Train.dStamina => tr('坂道ダッシュ・縄跳び', 'Hill sprints and skipping rope'),
        Train.dChin => tr('首を鍛え、衝撃に慣れる', 'Neck work to absorb impact'),
        Train.dRead => tr('相手の癖を当てる指導つきの実戦', 'Coached rounds reading tells'),
        Train.dHeart => tr('限界まで追い込む', 'Pushed past the limit'),
        Train.dCombo => tr('3発・4発の連打をつなげる', 'Chaining three- and four-punch combinations'),
        Train.dRecovery => tr('全力と休みを短く繰り返す', 'Short bursts with quick recoveries'),
        Train.dStrength => tr('組み合い・押し合いの稽古', 'Clinch and push-off work'),
        Train.dRing => tr('コーナーに追い込む・中央を取る稽古', 'Cutting off the ring and taking the centre'),
        Train.dFocus => tr('疲れた後に指示どおり動く稽古', 'Sticking to the plan when exhausted'),
      };
}

/// 試合の後の休む間の過ごし方
enum RestWay {
  full('完全休養', 'Full rest', '疲れと傷みが一番抜ける', 'Best for fatigue and wear'),
  light('軽い練習', 'Light work', 'シャドーと走り込み。少し伸びるが、疲れの抜けは減る', 'Shadowboxing and runs. A little growth, slower recovery'),
  film('試合を見返す', 'Review the tape', '読みが少し伸びる。次の相手の弱みも見つけやすい', 'A little ring IQ, and a chance to spot the next opponent\'s weakness'),
  treat('労う', 'Treat him', '食事に連れていく（2万円）。信頼とやる気が上がる', 'Take him out to eat (¥20k). Trust and motivation go up'),
  media('取材とファン', 'Media and fans', '勝ったときだけ。評判が上がり、スポンサーの話が来やすい', 'After a win only. Reputation up, sponsors take notice');

  const RestWay(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 試合の後にかける一言
enum AfterWord {
  praise('褒める', 'Praise him'),
  scold('叱る', 'Get on him'),
  leave('そっとしておく', 'Leave him be'),
  encourage('励ます', 'Encourage'),
  humble('気を引き締めさせる', 'Keep him humble'),
  goal('次の目標を話す', 'Talk about the next goal'),
  review('敗因を一緒に振り返る', 'Go over what went wrong'),
  dinner('飯に連れて行く', 'Take him to dinner'),
  family('家族の話をする', 'Talk about his family'),
  rivalName('ライバルの名を出す', 'Bring up his rival'),
  fans('ファンの声を伝える', "Pass on the fans' messages"),
  film('一緒に映像を見る', 'Watch the tape together'),
  oldStory('自分の昔話をする', 'Tell him your own story'),
  dayOff('休みを与える', 'Give him time off'),
  nextOpp('次の相手を見せる', 'Show him the next opponent');

  const AfterWord(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 怪我の治し方
enum InjuryCare {
  undecided('まだ決めていない', 'Not decided', '', ''),
  rest('安静', 'Rest', 'お金はかからない。ふつうに治る', 'Free. Heals at the normal pace'),
  hospital('病院で治療', 'Treatment', '費用がかかる。治りが4割ほど早い', 'Costs money. Heals about 40% faster'),
  surgery('手術', 'Surgery', '重い怪我だけ。費用が大きく期間も少し長いが、傷みが残らない', 'Serious injuries only. Expensive and a little longer, but leaves no lasting damage'),
  push('無理をさせる', 'Play through it', '練習も試合もできる。伸びは落ち、悪化や傷みの恐れがある', 'He can train and fight. Slower gains, risk of making it worse');

  const InjuryCare(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 献立の方針。自分で組むか、選んだ方針で担当トレーナーが毎週組む
enum TrainPlan {
  manual('自分で組む', 'My own plan', '献立を自分で決める', 'You set every day yourself'),
  attack('攻め中心', 'Offense', 'ミット・バッグと攻めの強化', 'Mitts, bag and offense drills'),
  defense('守り中心', 'Defense', '守り・スパーと守りの強化', 'Defense, sparring and defense drills'),
  body('体づくり', 'Conditioning', '走り込み・筋トレと体の強化', 'Running, lifting and body drills'),
  balance('バランス', 'Balanced', '満遍なく、伸びしろの大きい所を強化', 'All-round, drilling where there is room');

  const TrainPlan(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// ライセンス（C級＝4回戦、B級＝6回戦、A級＝8回戦以上）。C級で4勝するとB級、B級で2勝するとA級
enum License {
  c('C級', 'Class C', 4),
  b('B級', 'Class B', 6),
  a('A級', 'Class A', 8),
  none('ライセンスなし', 'No license', 0); // プロテストに受かるまで試合に出られない（保存の番号を変えないよう最後に置く）

  const License(this.ja, this.en, this.rounds);
  final String ja, en;
  final int rounds;
  String get label => tr(ja, en);
}

const defaultMenu = [Train.mitt, Train.road, Train.bag, Train.spar, Train.weights, Train.rest];

/// 総合の力の重み（能力ごと）
const overallWeight = <Stat, double>{
  Stat.jab: 1.0, Stat.cross: 1.0, Stat.hook: 0.8, Stat.upper: 0.6, Stat.body: 0.7, Stat.power: 1.1, Stat.speed: 1.0,
  Stat.guardFace: 1.0, Stat.guardBody: 0.7, Stat.slip: 0.9, Stat.foot: 0.9, Stat.stamina: 1.0, Stat.chin: 1.0, Stat.read: 1.0, Stat.heart: 0.8,
  Stat.combo: 0.6, Stat.recovery: 0.6, Stat.strength: 0.6, Stat.ring: 0.6, Stat.focus: 0.6,
};

class Fighter {
  Fighter({
    required this.id,
    required this.name,
    required this.age,
    required this.walkKg,
    required this.cls,
    required this.stance,
    required this.stats,
    required this.ceil,
    required this.traits,
    required this.faceSeed,
    this.face = -1,
    this.ageWeeks = 0,
    this.trust = 30,
    this.fatigue = 0,
    this.wear = 0,
    this.injuryWeeks = 0,
    this.injuryJa = '',
    this.injuryEn = '',
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.kos = 0,
    this.license = License.none,
    this.restWeeks = 0,
    this.seekWeek = -1,
    this.testEntered = false,
    this.winsInLicense = 0,
    this.potSeen = 0,
    this.pts = 0,
    this.lastFight = -99,
    this.lastChallenge = -99,
    this.defenses = 0,
    this.boostWeeks = 0,
    this.style = Style.boxerFighter,
    this.natStyle = Style.boxerFighter,
    this.heightCm = 170,
    this.reachCm = 170,
    this.growth = Growth.normal,
    this.growthSeen = false,
    this.motivation = 60,
    this.partsChecked = -99,
    this.mentor = -1,
    this.retireAdvised = false,
    this.aimStyle,
    this.styleProgress = 0,
    this.learning,
    this.techProgress = 0,
    this.camp,
    this.campWeeks = 0,
    this.cutPlan = CutPlan.normal,
    this.stuckWeeks = 0,
    this.lastProposal = -99,
    this.plan = TrainPlan.balance,
    this.injSevere = false,
    this.injPart,
    this.injCare = InjuryCare.rest,
    this.strainJa = '',
    this.strainEn = '',
    this.strainWeeks = 0,
    this.easeWeeks = 0,
    this.moodWeeks = 0,
    this.lastResult = 0,
    this.talked = true,
    this.restChoice = 0,
    this.restWay = RestWay.full,
    this.restPerks = 0,
    this.delegated = false,
    this.ownBits = 0,
    this.lastCamp = -99,
    this.lastMandatory = -99,
    this.fans = 5,
    this.streak = 0,
    this.seekKind = 0,
    this.lastOppStyle = -1,
    this.shotDue = -1,
    this.shotTier = -1,
    this.paceIdx = 1,
    List<String>? honors,
    Map<String, dynamic>? x,
    this.lessonStyle = -1,
    this.mandMisses = 0,
    List<Map<Stat, double>>? gainLog,
    Map<Stat, double>? monthGain,
    Set<Tech>? techs,
    Set<Trait>? traitsKnown,
    Map<Part, double>? parts,
    List<String>? belts,
    List<Train>? menu,
    Map<Stat, double>? lastGain,
    List<Stat>? lastUp,
  })  : techs = techs ?? {},
        traitsKnown = traitsKnown ?? {},
        parts = parts ?? {for (final p in Part.values) p: 0},
        belts = belts ?? [],
        menu = menu ?? List.of(defaultMenu),
        lastGain = lastGain ?? {},
        lastUp = lastUp ?? [],
        gainLog = gainLog ?? [],
        monthGain = monthGain ?? {},
        honors = honors ?? [],
        x = x ?? {};

  final int id;
  final PersonName name;
  int age, ageWeeks;
  double walkKg; // 普段の体重
  int cls; // 階級（weightClasses の番号）
  final Stance stance;
  final Map<Stat, double> stats; // 今の力（1〜20）
  final Map<Stat, double> ceil; // 伸びしろの天井（見えない）
  final List<Trait> traits;
  final int faceSeed;
  int face; // 顔の絵の番号（faceArts の番号。-1 は絵なし＝仮の顔）
  double trust, fatigue, wear;
  int injuryWeeks;
  String injuryJa, injuryEn;
  int wins, losses, draws, kos;
  License license;
  int restWeeks; // 試合の後の休養（練習しない）
  int seekWeek; // 「試合を探す」を頼んだ：この週までに話が来る（-1 は頼んでいない）
  bool testEntered; // 次のプロテストに申し込んだ
  bool get resting => restWeeks > 0;
  bool get licensed => license != License.none;
  int winsInLicense;
  double potSeen; // 伸びしろがどれだけ分かっているか（0〜1）
  double pts; // ランキングの点（強さのめやすと同じ目盛り）
  int lastFight, lastChallenge, defenses, boostWeeks;
  List<String> belts; // 取ったことのある王座（Belt のキー）
  final List<Train> menu; // 月〜土の6枠
  Map<Stat, double> lastGain; // 先週の伸び
  List<Stat> lastUp; // 先週、数字が1つ上がった能力（矢印の表示用）
  TrainPlan plan; // 献立の方針（自分で組む以外は、担当トレーナーが毎週組む）
  bool injSevere; // 重い怪我（手術を選べる。安静だと傷みが残る）
  Part? injPart; // 怪我が傷みとして残る部位
  InjuryCare injCare; // 治し方（未定なら選ぶまで知らせる）
  String strainJa, strainEn; // 張り（怪我の前触れ）
  int strainWeeks; // 張りが続いている週（0 はなし）
  int easeWeeks; // 軽めにして休ませる週
  int moodWeeks; // 試合の後の気持ち（＋は乗っている、−は落ち込み。週ごとに0へ戻る）
  int lastResult; // 前の試合（1 勝ち・0 引き分け・−1 負け）
  bool talked; // 試合の後の一言をかけた
  int restChoice; // 休む期間（0 医師のすすめ・−1 短く・1 長く）
  RestWay restWay; // 休む間の過ごし方
  int restPerks; // 労う・取材を済ませたか（1 労う・2 取材）
  bool delegated; // 育成を担当トレーナーに任せている
  int ownBits; // 任せていても会長が手で決めた項目（1 献立・2 技・8 型・16 減量）
  int lastCamp; // 前に合宿へ行った週
  int lastMandatory; // 前に指名試合を戦った（か王座を取った）週
  int mandMisses; // 指名試合を断った回数（2度で剥奪）
  double fans; // 人気（0〜100）。チケットの売り上げに効く
  int streak; // 連勝（ランキングの点に上乗せ）
  int seekKind; // 試合を探すときの種類（0 なんでも・1 ランキング戦・2 調整試合）
  int lastOppStyle; // 前の試合の相手の型（Style の番号）
  int shotDue; // 指名挑戦者：この週までに王座挑戦の話が来る（−1 なし・−2 断った）
  int shotTier; // 指名挑戦者になっている段（Tier の番号）
  int paceIdx; // 試合の間隔の方針（FightPace の番号。0 詰めて・1 ふつう・2 じっくり）
  final Map<String, dynamic> x; // 選手の深み（戦う理由・目標・暮らし・素質・歩みなど）。中身は spirit.dart ほかの拡張が読み書きする
  final List<String> honors; // 勲章（新人王など。「日本語|English」）
  int lessonStyle; // 振り返った相手の型（次の試合で同じ型なら少し有利。−1 はなし）
  static const ownMenu = 1, ownTech = 2, ownAim = 8, ownCut = 16;
  bool owns(int bit) => ownBits & bit != 0;
  bool get strained => strainWeeks > 0;
  String get strain => tr(strainJa, strainEn);

  /// 怪我で練習も試合もできない（無理をさせているときは出られる）
  bool get sidelined => injured && injCare != InjuryCare.push;
  List<Map<Stat, double>> gainLog; // この4週の伸び（新しい順）
  Map<Stat, double> monthGain; // 今月の伸び（月の終わりにまとめて知らせる）

  /// この4週の伸び（能力ごとの合計）
  Map<Stat, double> get recentGain {
    final m = <Stat, double>{};
    for (final w in gainLog) {
      w.forEach((s, v) => m[s] = (m[s] ?? 0) + v);
    }
    return m;
  }
  Style style; // 今の戦い方の型
  final Style natStyle; // 生まれつきの向き
  double heightCm, reachCm; // 身長・リーチ
  final Growth growth; // 伸びる時期（隠れている）
  bool growthSeen; // 伸びる時期が分かったか
  final Set<Trait> traitsKnown; // 分かっている性格
  double motivation; // やる気（0〜100）
  final Map<Part, double> parts; // 部位ごとの傷み（0〜100、医師の検査で分かる）
  int partsChecked; // 最後に医師の検査を受けた週
  int mentor; // 先輩（同じジムの選手の id。-1 はなし）
  bool retireAdvised; // 医師に引退を勧められた
  Style? aimStyle; // 会長が寄せようとしている型
  double styleProgress; // 寄せる進み（100で型が変わる）
  final Set<Tech> techs; // 覚えた決め技
  Tech? learning; // 覚えている途中の技
  double techProgress; // 技の進み（100で覚える）
  Camp? camp; // 合宿・出稽古の最中
  int campWeeks; // 合宿の残り週
  CutPlan cutPlan; // 減量の進め方
  int stuckWeeks; // 能力が上がらない週が続いた数
  int lastProposal; // 最後に一度きりの練習を持ちかけられた週
  bool get away => campWeeks > 0;

  /// 日曜の休みと夜の眠りで、週の終わりに抜ける疲れ
  static const weeklyRecovery = 28;

  String get fullName => x['fr'] == 1
      // 外国から来た選手（海外の合宿）は「名・姓」の順。名前が1つだけの人もいる
      ? (name.givenJa.isEmpty ? (Lang.ja ? name.familyJa : name.familyEn) : Lang.ja ? '${name.givenJa}・${name.familyJa}' : '${name.givenEn} ${name.familyEn}')
      : Lang.ja ? '${name.familyJa} ${name.givenJa}' : '${name.givenEn} ${name.familyEn}';
  String get shortName => Lang.ja ? name.familyJa : name.familyEn;
  String get injury => tr(injuryJa, injuryEn);
  bool get injured => injuryWeeks > 0;
  bool has(Trait t) => traits.contains(t);
  bool knows(Trait t) => traits.contains(t) && traitsKnown.contains(t);

  /// 性格を1つ明かす（分かっていない物から）。明かした物を返す
  Trait? revealTrait(Rng r) {
    final hidden = [for (final t in traits) if (!traitsKnown.contains(t)) t];
    if (hidden.isEmpty) return null;
    final t = r.pick(hidden);
    traitsKnown.add(t);
    return t;
  }

  /// 医師の検査の結果が今も見えるか（半年）
  bool partsKnown(int week) => week - partsChecked <= 26;

  /// 部位の傷みの合計（引退の目安）
  double get partsTotal => parts.values.reduce((a, b) => a + b);
  String get record => tr('$wins勝$losses敗${draws > 0 ? '$draws分' : ''}（$kos KO）', '$wins-$losses${draws > 0 ? '-$draws' : ''} ($kos KO)');

  int value(Stat s) => stats[s]!.round().clamp(1, 25);

  /// 画面に出す能力（1〜125）
  int shownStat(Stat s) => shown(stats[s]!);

  /// 画面に出す総合（1〜125）
  int get ovr => shown(overall);

  /// 総合の力（重み付きの平均）
  double get overall {
    var s = 0.0, n = 0.0;
    overallWeight.forEach((k, v) { s += stats[k]! * v; n += v; });
    return s / n;
  }

  double get potential => ceil.values.reduce((a, b) => a + b) / ceil.length;

  /// ★（伸びしろ）で練習の伸びる速さが変わる：★1 0.75倍ほど・★3 1.05倍・★5 1.3倍ほど（2026-12-03「★5なのに最初は弱い」）
  double get talentGrowth => (0.86 + (potential - 11.3) * 0.075).clamp(0.65, 1.4);

  /// 怪物級の素質：天井が100（中身20）を超える能力がある
  bool get monster => ceil.values.any((v) => v > 20.0);

  /// 素質のレア度（★1〜★5）。★5は世界も狙える器
  int get stars {
    final p = potential;
    return p >= 15.8 ? 5 : p >= 14.3 ? 4 : p >= 12.8 ? 3 : p >= 11.3 ? 2 : 1;
  }

  /// 伸びしろの見え方：「？？？」→ 幅 → ほぼ1つの値
  String get potentialText {
    if (potSeen < 0.15) return '？？？';
    final p = potential, half = ((1 - potSeen) * 6).clamp(0.2, 6.0);
    final lo = shown(p - half), hi = shown(p + half);
    return lo == hi ? '$lo' : '$lo〜$hi';
  }

  /// 戦い方の一言
  String get styleLine => style.desc;

  /// その技を覚え始められるか（能力が足りているか）
  /// 覚えられる技の数（3〜5。伸びしろの高さとハートで決まる）
  int get techCap => 3 + (potential >= 15 ? 1 : 0) + (ceil[Stat.heart]! >= 14 ? 1 : 0);

  bool canLearn(Tech t) => !techs.contains(t) && techs.length < techCap && t.needs.entries.every((e) => value(e.key) >= e.value);

  /// 寄せられる型か（変則型は生まれつきだけ）
  bool canAim(Style s) => s != style && s != Style.unorthodox;

  /// 年齢による伸び方（伸びる時期で変わる）
  double get ageGrowth => growth.rate(age);

  /// 伸びる時期の見え方
  String get growthText => growthSeen ? growth.label : tr('？？？', '???');

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name.toJson(), 'age': age, 'aw': ageWeeks, 'walk': walkKg, 'cls': cls, 'stance': stance.index,
        'stats': {for (final e in stats.entries) e.key.name: e.value},
        'ceil': {for (final e in ceil.entries) e.key.name: e.value},
        'traits': traits.map((t) => t.name).toList(), 'face': faceSeed, 'art': face, 'trust': trust, 'fat': fatigue, 'wear': wear,
        'inj': injuryWeeks, 'injJa': injuryJa, 'injEn': injuryEn, 'w': wins, 'l': losses, 'd': draws, 'ko': kos,
        'lic': license.index, 'rw': restWeeks, 'sk': seekWeek, 'te': testEntered ? 1 : 0, 'wil': winsInLicense, 'pot': potSeen, 'pts': pts, 'lf': lastFight, 'lc': lastChallenge, 'def': defenses, 'bw': boostWeeks, 'belts': belts, 'menu': menu.map((m) => m.name).toList(),
        'gain': {for (final s in Stat.values) if (lastGain[s] != null) s.name: lastGain[s]},
        'up': lastUp.map((s) => s.name).toList(),
        'pl': plan.name,
        'isv': injSevere ? 1 : 0, 'ipt': injPart?.index ?? -1, 'icr': injCare.name,
        'stJa': strainJa, 'stEn': strainEn, 'stw': strainWeeks, 'ease': easeWeeks,
        'dlg': delegated ? 1 : 0, 'own': ownBits, 'lcp': lastCamp, 'lmd': lastMandatory, 'mms': mandMisses, 'fans': fans, 'stk': streak, 'skk': seekKind, 'los': lastOppStyle, 'lsn': lessonStyle, 'sd': shotDue, 'st1': shotTier, 'fpc': paceIdx, 'hon': honors, 'x': x,
        'mood': moodWeeks, 'lres': lastResult, 'talk': talked ? 1 : 0, 'rch': restChoice, 'rway': restWay.name, 'perk': restPerks,
        'g4': [for (final w in gainLog) {for (final s in Stat.values) if (w[s] != null) s.name: w[s]}],
        'gm': {for (final s in Stat.values) if (monthGain[s] != null) s.name: monthGain[s]},
        'sty': style.index, 'nsty': natStyle.index, 'h': heightCm, 'rc': reachCm, 'gr': growth.index, 'grs': growthSeen ? 1 : 0,
        'tk': traitsKnown.map((t) => t.name).toList(), 'mo': motivation, 'pc': partsChecked, 'men': mentor, 'ra': retireAdvised ? 1 : 0,
        'parts': {for (final p in Part.values) p.name: parts[p]},
        if (aimStyle != null) 'aim': aimStyle!.index, 'sp': styleProgress, 'techs': techs.map((t) => t.name).toList(),
        if (learning != null) 'lrn': learning!.name, 'tp': techProgress, if (camp != null) 'camp': camp!.index, 'cw': campWeeks,
        'cut': cutPlan.index, 'stuck': stuckWeeks, 'lp': lastProposal,
      };

  factory Fighter.fromJson(Map<String, dynamic> j) {
    Map<Stat, double> sm(dynamic m, double d) {
      final src = (m as Map?) ?? {};
      return {for (final s in Stat.values) s: ((src[s.name] as num?) ?? d).toDouble()};
    }
    final menuNames = (j['menu'] as List?)?.cast<String>() ?? [];
    final menu = <Train>[
      for (var i = 0; i < 6; i++)
        i < menuNames.length ? Train.values.firstWhere((t) => t.name == menuNames[i], orElse: () => defaultMenu[i]) : defaultMenu[i]
    ];
    final gainSrc = (j['gain'] as Map?) ?? {};
    final f = Fighter(
      id: j['id'] ?? 0,
      name: PersonName.fromJson((j['name'] as Map?)?.cast<String, dynamic>() ?? {}),
      age: j['age'] ?? 20,
      ageWeeks: j['aw'] ?? 0,
      walkKg: ((j['walk'] as num?) ?? 60).toDouble(),
      cls: j['cls'] ?? 8,
      stance: Stance.values[(j['stance'] ?? 0).clamp(0, 1)],
      stats: sm(j['stats'], 5),
      ceil: sm(j['ceil'], 12),
      traits: ((j['traits'] as List?) ?? []).map((n) => Trait.values.where((t) => t.name == n)).expand((e) => e).toList(),
      faceSeed: j['face'] ?? 0,
      face: j['art'] ?? -1,
      trust: ((j['trust'] as num?) ?? 30).toDouble(),
      fatigue: ((j['fat'] as num?) ?? 0).toDouble(),
      wear: ((j['wear'] as num?) ?? 0).toDouble(),
      injuryWeeks: j['inj'] ?? 0,
      injuryJa: j['injJa'] ?? '',
      injuryEn: j['injEn'] ?? '',
      wins: j['w'] ?? 0,
      losses: j['l'] ?? 0,
      draws: j['d'] ?? 0,
      kos: j['ko'] ?? 0,
      license: License.values[((j['lic'] as int?) ?? 0).clamp(0, License.values.length - 1)],
      restWeeks: j['rw'] ?? 0,
      seekWeek: j['sk'] ?? -1,
      testEntered: j['te'] == 1,
      winsInLicense: j['wil'] ?? 0,
      potSeen: ((j['pot'] as num?) ?? 0).toDouble(),
      pts: ((j['pts'] as num?) ?? 0).toDouble(),
      lastFight: j['lf'] ?? -99,
      lastChallenge: j['lc'] ?? -99,
      defenses: j['def'] ?? 0,
      boostWeeks: j['bw'] ?? 0,
      belts: ((j['belts'] as List?) ?? []).map((b) => b is int ? const ['japan', 'asia', 'w0'][b.clamp(0, 2)] : '$b').toList(),
      menu: menu,
      lastGain: {for (final s in Stat.values) if (gainSrc[s.name] != null) s: (gainSrc[s.name] as num).toDouble()},
      lastUp: ((j['up'] as List?) ?? []).map((n) => Stat.values.where((s) => s.name == n)).expand((e) => e).toList(),
      // 方針が無い古い保存は、今までどおり自分で組んだ献立のまま
      plan: TrainPlan.values.firstWhere((p) => p.name == j['pl'], orElse: () => TrainPlan.manual),
      injSevere: j['isv'] == 1,
      injPart: (j['ipt'] ?? -1) is int && (j['ipt'] ?? -1) >= 0 && (j['ipt'] as int) < Part.values.length ? Part.values[j['ipt'] as int] : null,
      injCare: InjuryCare.values.firstWhere((c) => c.name == j['icr'], orElse: () => InjuryCare.rest),
      strainJa: j['stJa'] ?? '',
      strainEn: j['stEn'] ?? '',
      strainWeeks: j['stw'] ?? 0,
      easeWeeks: j['ease'] ?? 0,
      moodWeeks: j['mood'] ?? 0,
      delegated: j['dlg'] == 1,
      ownBits: j['own'] ?? 0,
      lastCamp: j['lcp'] ?? -99,
      lastMandatory: j['lmd'] ?? -99,
      mandMisses: j['mms'] ?? 0,
      fans: ((j['fans'] as num?) ?? 5).toDouble(),
      streak: j['stk'] ?? 0,
      seekKind: j['skk'] ?? 0,
      lastOppStyle: j['los'] ?? -1,
      shotDue: j['sd'] ?? -1,
      shotTier: j['st1'] ?? -1,
      paceIdx: ((j['fpc'] ?? 1) as int).clamp(0, 2),
      x: (j['x'] as Map?)?.cast<String, dynamic>(),
      honors: ((j['hon'] as List?) ?? []).cast<String>().toList(),
      lessonStyle: j['lsn'] ?? -1,
      lastResult: j['lres'] ?? 0,
      talked: (j['talk'] ?? 1) == 1,
      restChoice: j['rch'] ?? 0,
      restWay: RestWay.values.firstWhere((w) => w.name == j['rway'], orElse: () => RestWay.full),
      restPerks: j['perk'] ?? 0,
      gainLog: [for (final w in (j['g4'] as List?) ?? []) _statMap(w)],
      monthGain: _statMap(j['gm']),
      style: Style.values[((j['sty'] as int?) ?? 1).clamp(0, Style.values.length - 1)],
      natStyle: Style.values[((j['nsty'] as int?) ?? 1).clamp(0, Style.values.length - 1)],
      heightCm: ((j['h'] as num?) ?? 170).toDouble(),
      reachCm: ((j['rc'] as num?) ?? 170).toDouble(),
      growth: Growth.values[((j['gr'] as int?) ?? 1).clamp(0, 2)],
      growthSeen: j['grs'] == 1,
      traitsKnown: ((j['tk'] as List?) ?? []).map((n) => Trait.values.where((t) => t.name == n)).expand((e) => e).toSet(),
      motivation: ((j['mo'] as num?) ?? 60).toDouble(),
      partsChecked: j['pc'] ?? -99,
      mentor: j['men'] ?? -1,
      retireAdvised: j['ra'] == 1,
      parts: {for (final p in Part.values) p: (((j['parts'] as Map?)?[p.name] as num?) ?? 0).toDouble()},
      aimStyle: j['aim'] == null ? null : Style.values[(j['aim'] as int).clamp(0, Style.values.length - 1)],
      styleProgress: ((j['sp'] as num?) ?? 0).toDouble(),
      techs: ((j['techs'] as List?) ?? []).map((n) => Tech.values.where((t) => t.name == n)).expand((e) => e).toSet(),
      learning: j['lrn'] == null ? null : j['lrn'] is int ? Tech.values[(j['lrn'] as int).clamp(0, 5)] : Tech.values.where((t) => t.name == j['lrn']).firstOrNull,
      techProgress: ((j['tp'] as num?) ?? 0).toDouble(),
      camp: j['camp'] == null ? null : Camp.values[(j['camp'] as int).clamp(0, Camp.values.length - 1)],
      campWeeks: j['cw'] ?? 0,
      cutPlan: CutPlan.values[((j['cut'] as int?) ?? 1).clamp(0, CutPlan.values.length - 1)],
      stuckWeeks: j['stuck'] ?? 0,
      lastProposal: j['lp'] ?? -99,
    );
    // 能力が15個だった頃の保存：新しい5つを近い能力から作る
    if ((j['stats'] as Map?)?.containsKey('combo') != true) {
      double avg(List<Stat> l, Map<Stat, double> m) => l.map((x) => m[x]!).reduce((a, b) => a + b) / l.length;
      for (final m in [f.stats, f.ceil]) {
        m[Stat.combo] = avg([Stat.speed, Stat.jab, Stat.cross], m);
        m[Stat.recovery] = m[Stat.heart]!;
        m[Stat.strength] = avg([Stat.chin, Stat.stamina], m);
        m[Stat.ring] = avg([Stat.foot, Stat.read], m);
        m[Stat.focus] = avg([Stat.read, Stat.heart], m);
      }
    }
    return f;
  }

  /// 新しく作る（入門者・スカウトで見つけた選手）。level は今の力のだいたいの高さ、talent は伸びしろの高さ
  static Fighter create(Rng r, int id, {int? age, double level = 5, double talent = 12, Set<String> avoid = const {}, Set<String> prefer = const {}, bool recruit = false, PersonName? name}) {
    final a = age ?? r.range(17, 24);
    // ジムに来る子は、★が高いほど始めから強い（★5は★1より総合で10ほど上）
    if (recruit) level += ((talent - 11.5) * 0.45).clamp(0.0, 2.5);
    // 日本の選手は軽い階級が多い（普段の体重 50〜78kg、軽い側に寄せる）。まれに重い階級の大きな選手（80〜105kg）
    final walk = r.chance(0.03) ? 80 + 25 * r.next() : 50.5 + 28 * math.pow(r.next(), 1.7).toDouble();
    final st = <Stat, double>{}, ce = <Stat, double>{};
    // 生まれつきの型を決め、その型の能力を高めに（加えて1つ、型と関係ない得意を付ける）
    final nat = pickStyle(r);
    final extra = r.pick(Stat.values);
    for (final s in Stat.values) {
      final bonus = (nat.keys[s] ?? 0) * 2.4 + (s == extra ? 1.5 : 0) + (nat == Style.boxerFighter ? 0.6 : 0);
      st[s] = (level + r.gauss() * 1.3 + bonus).clamp(1.0, 18.0);
      ce[s] = (talent + r.gauss() * 2.2 + bonus).clamp(st[s]! + 1, 20.0); // 100を超える天井は怪物級の素質だけ（monsterCeil）
    }
    final traits = <Trait>[];
    final n = r.chance(0.35) ? 2 : 1;
    while (traits.length < n) {
      final t = r.pick(Trait.values);
      if (!traits.contains(t) && !traitClash(t, traits)) traits.add(t);
    }
    final g = r.chance(0.25) ? Growth.early : r.chance(0.67) ? Growth.normal : Growth.late;
    // 身長は普段の体重から（実際のプロのだいたいの平均）、リーチは身長より少し長い
    final h = heightFor(walk, r);
    final reach = reachFor(h, r, outBoxer: nat == Style.outBoxer);
    return Fighter(
      id: id,
      style: nat,
      natStyle: nat,
      heightCm: h,
      reachCm: reach,
      growth: g,
      motivation: r.between(50, 75),
      parts: {for (final p in Part.values) p: r.between(0, 5)},
      name: name ?? PersonName.random(r, avoid: avoid, prefer: prefer),
      age: a,
      ageWeeks: r.range(0, 51),
      walkKg: double.parse(walk.toStringAsFixed(1)),
      cls: naturalClassFor(walk),
      stance: r.chance(0.18) ? Stance.southpaw : Stance.orthodox,
      stats: st,
      ceil: ce,
      traits: traits,
      faceSeed: r.range(0, 1 << 20),
      trust: r.between(20, 40),
    );
  }
}

/// 生まれつきの型をくじで選ぶ
Style pickStyle(Rng r) {
  final total = styleOdds.values.reduce((a, b) => a + b);
  var x = r.next() * total;
  for (final e in styleOdds.entries) {
    x -= e.value;
    if (x <= 0) return e.key;
  }
  return Style.boxerFighter;
}

Map<Stat, double> _statMap(Object? j) {
  if (j is! Map) return {};
  return {for (final s in Stat.values) if (j[s.name] is num) s: (j[s.name] as num).toDouble()};
}

/// 怪物級の素質を与える：生まれつきの型が伸ばしやすい能力を中心に2〜4つ、天井を21〜25（画面で105〜125）に
void monsterCeil(Fighter f, Rng r) {
  final picked = <Stat>{};
  final n = r.range(2, 4);
  final favored = f.natStyle.keys.keys.toList();
  while (picked.length < n) {
    picked.add(r.chance(0.7) && picked.length < favored.length ? favored[r.range(0, favored.length - 1)] : r.pick(Stat.values));
  }
  for (final s in picked) {
    f.ceil[s] = 21 + r.next() * 4;
  }
}
