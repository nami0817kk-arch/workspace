import 'lang.dart';
import 'stats.dart';

/// 戦い方の型（8つ）。生まれつきの向きがあり、練習で別の型へ寄せられる（変則型は生まれつきだけ）
enum Style {
  outBoxer('アウトボクサー', 'Out-Boxer', '距離を取ってジャブと足で組み立てる', 'Boxes from range behind the jab and feet', {Stat.jab: 1, Stat.foot: 1, Stat.read: 0.6}),
  boxerFighter('ボクサーファイター', 'Boxer-Puncher', '距離を選ばず何でもこなす', 'Does a bit of everything at any range', {}),
  infighter('インファイター', 'Swarmer', '頭を振って懐に潜り、連打する', 'Bobs inside and lets the hands go', {Stat.slip: 1, Stat.speed: 0.8, Stat.hook: 0.8}),
  slugger('強打者', 'Slugger', '一発で倒しにいく', 'Hunts the one-punch knockout', {Stat.power: 1, Stat.cross: 0.8, Stat.upper: 0.6}),
  counter('カウンター', 'Counter-Puncher', '待って見切り、打ち返す', 'Waits, reads and fires back', {Stat.read: 1, Stat.guardFace: 0.8, Stat.cross: 0.6}),
  bodyPuncher('ボディ屋', 'Body Snatcher', '腹を叩いて足とスタミナを削る', 'Breaks you down to the body', {Stat.body: 1, Stat.stamina: 0.8}),
  bull('ブルファイター', 'Bull', 'ガードを固めて真っすぐ前進する', 'Walks straight through behind a high guard', {Stat.chin: 1, Stat.heart: 0.8, Stat.guardBody: 0.6}),
  unorthodox('変則型', 'Unorthodox', 'リズムも角度も読ませない', 'Odd rhythm, odd angles', {Stat.speed: 1, Stat.slip: 0.8, Stat.upper: 0.6}),
  pressure('プレッシャーファイター', 'Pressure Fighter', '前に圧をかけ続け、リングを狭めて追い詰める', 'Cuts off the ring and never lets up', {Stat.ring: 1, Stat.foot: 0.6, Stat.strength: 0.6}),
  hitAway('ヒットアンドアウェイ型', 'Hit-and-Run', '速さで打って、すぐ離れる', 'Darts in, scores and gets out', {Stat.foot: 1, Stat.speed: 0.8, Stat.cross: 0.6});

  const Style(this.ja, this.en, this.descJa, this.descEn, this.keys);
  final String ja, en, descJa, descEn;

  /// この型で伸びやすい能力（伸びに 1 + 0.25×重み を掛ける）
  final Map<Stat, double> keys;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);

  /// 前に出て打ち合う型か（相性と作戦の決め方に使う）
  bool get forward => this == infighter || this == slugger || this == bull || this == bodyPuncher || this == pressure;

  /// 得意な距離（型の相性は、この距離で戦えたときに大きく効く）
  int get homeRange => switch (this) {
        outBoxer || hitAway => 2,
        infighter || bull || bodyPuncher || pressure => 0,
        _ => 1,
      };
}

/// 得意な相手（表の「得意な相手」）
/// 苦手は「得意な距離の取り合い」で負ける相手（③で決めた表）
const _beats = <Style, Set<Style>>{
  Style.outBoxer: {Style.bull, Style.bodyPuncher, Style.slugger}, // 離れて詰めさせない
  Style.boxerFighter: {Style.counter}, // 手を出さない相手を崩す
  Style.infighter: {Style.outBoxer, Style.hitAway},
  Style.slugger: {Style.infighter, Style.bull},
  Style.counter: {Style.infighter, Style.pressure, Style.bull}, // 入る所を合わせる
  Style.bodyPuncher: {Style.hitAway, Style.counter}, // 足を削れば止まる
  Style.bull: {Style.bodyPuncher, Style.boxerFighter}, // 突出した型が得意な土俵で押す
  Style.unorthodox: {Style.bull, Style.counter},
  Style.pressure: {Style.outBoxer, Style.unorthodox}, // リングを狭める
  Style.hitAway: {Style.slugger, Style.bull}, // 当てさせない
};

/// 相性：a から見て有利なら 1、不利なら -1、どちらでもなければ 0
int styleEdge(Style a, Style b) {
  final win = _beats[a]!.contains(b), lose = _beats[b]!.contains(a);
  if (win && !lose) return 1;
  if (lose && !win) return -1;
  return 0;
}

List<Style> beatsOf(Style s) => _beats[s]!.toList();
List<Style> losesTo(Style s) => [for (final e in _beats.entries) if (e.value.contains(s)) e.key];

/// 生まれつきの型の出やすさ（変則型はまれ）
const styleOdds = <Style, int>{
  Style.outBoxer: 16, Style.boxerFighter: 22, Style.infighter: 14, Style.slugger: 14, Style.counter: 10, Style.bodyPuncher: 10, Style.bull: 10, Style.unorthodox: 4, Style.pressure: 8, Style.hitAway: 6,
};

/// 伸びる時期（早熟・普通・晩成）。最初は隠れていて、だんだん分かる
enum Growth {
  early('早熟', 'Early bloomer', 27),
  normal('普通', 'Normal', 30),
  late('晩成', 'Late bloomer', 33);

  const Growth(this.ja, this.en, this.declineAge);
  final String ja, en;
  final int declineAge; // この年から衰えが始まる
  String get label => tr(ja, en);

  /// 年齢ごとの伸び方（若いうちに伸び切らないよう、早熟・普通は10代の伸びを抑えて20代半ばに回してある）
  double rate(int age) => switch (this) {
        Growth.early => age <= 20 ? 1.25 : age <= 23 ? 1.15 : age <= 26 ? 0.7 : age <= 29 ? 0.3 : 0.1,
        Growth.normal => age <= 21 ? 1.0 : age <= 25 ? 1.05 : age <= 28 ? 0.85 : age <= 31 ? 0.4 : 0.15,
        Growth.late => age <= 21 ? 0.75 : age <= 24 ? 0.95 : age <= 29 ? 1.15 : age <= 32 ? 0.7 : 0.25,
      };
}

/// 衰え方の速さ（能力ごと）。読みは30代でも伸びる（負の数）
const declineRate = <Stat, double>{
  Stat.speed: 1.4, Stat.foot: 1.3, Stat.stamina: 1.0, Stat.chin: 1.1, Stat.slip: 0.9, Stat.power: 0.4, Stat.jab: 0.5, Stat.cross: 0.4, Stat.hook: 0.4, Stat.upper: 0.4,
  Stat.body: 0.4, Stat.guardFace: 0.3, Stat.guardBody: 0.3, Stat.heart: 0.2, Stat.read: -0.5,
  Stat.combo: 0.5, Stat.recovery: 1.0, Stat.strength: 0.6, Stat.ring: -0.2, Stat.focus: 0.1,
};

/// 体の部位ごとの傷み（0〜100）。医師の検査で分かる
enum Part {
  fist('拳', 'Hands', '強打を打つと痛む', 'Big shots hurt his hands'),
  brow('目の上', 'Brows', '切れやすくなる', 'Cuts more easily'),
  chin('あご', 'Chin', '打たれ弱くなる', 'Takes shots worse'),
  back('腰', 'Lower back', '疲れが抜けにくい', 'Recovers more slowly'),
  eye('目の奥', 'Eyes', '重くなると引退を勧められる', 'Too much and the doctor will tell him to retire');

  const Part(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

String partLevel(double v) => v < 15 ? tr('問題なし', 'Fine') : v < 35 ? tr('軽い', 'Minor') : v < 60 ? tr('古傷', 'Old injury') : tr('重い', 'Serious');

/// 会長の経歴
enum Background {
  exChallenger('元世界挑戦者', 'Former World Challenger', 'ミットで攻めが伸びやすく、ジムの評判が高めに始まる', 'Fighters grow faster on offense; the gym starts with more reputation'),
  exTrainer('トレーナー上がり', 'Former Trainer', '全体に伸びやすく、傷の手当てがうまい', 'Better growth overall and better cut work'),
  salesman('元営業マン', 'Former Salesman', '手持ちが多く、報酬とスポンサーが多めに取れる', 'More starting money, bigger purses and sponsors'),
  family('未経験の身内', 'Family, No Boxing Background', '得意はないが、選手の信頼が上がりやすい', 'No special skill, but fighters trust you quickly');

  const Background(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 始め方
enum StartMode {
  inherit('潰れかけのジムを継ぐ', 'Take over a struggling gym', '恩師が倒れ、選手3人とトレーナーが残った下町のジム。易しめ', 'Your mentor collapsed, leaving 3 fighters and a coach. Easier'),
  scratch('ゼロから開く', 'Open from scratch', '空き店舗を借りて自分で開く。選手は0人から。厳しめ', 'Rent an empty shop and start with no fighters. Harder');

  const StartMode(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}
