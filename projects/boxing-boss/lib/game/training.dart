import 'lang.dart';
import 'persona.dart';
import 'stats.dart';

/// 覚えられる決め技（実在のボクシングの技）。覚えると試合で特別な場面になる
enum Tech {
  checkHook('チェックフック', 'Check Hook', '踏み込んでくる相手に、引きながら左フックを合わせる', 'Pivots off and lands the hook as they rush in', {Stat.read: 12, Stat.hook: 11}, [Style.counter, Style.boxerFighter, Style.outBoxer]),
  flickerJab('フリッカージャブ', 'Flicker Jab', '下げた腕からしなるように打つジャブ。距離の外から当てる', 'A whipping jab from a low lead hand', {Stat.jab: 12, Stat.speed: 11}, [Style.outBoxer, Style.unorthodox]),
  shoulderRoll('ショルダーロール', 'Shoulder Roll', '肩で受け流して、すぐ打ち返す守り', 'Rolls shots off the shoulder and fires back', {Stat.guardFace: 12, Stat.read: 11}, [Style.counter, Style.outBoxer, Style.boxerFighter]),
  liverShot('レバーブロー', 'Liver Shot', '脇腹への左のボディ。効くと立てなくなる', 'A left hook to the liver that drops people', {Stat.body: 12, Stat.power: 10}, [Style.bodyPuncher, Style.infighter, Style.bull]),
  stepIn('踏み込みのストレート', 'Step-In Cross', '一気に距離を詰めて打ち抜く右', 'Closes the gap in one step behind the cross', {Stat.cross: 12, Stat.power: 11}, [Style.slugger, Style.boxerFighter]),
  pivot('ピボット', 'Pivot', 'ロープ際で軸足を返して回り込む', 'Spins off the ropes to escape and reset', {Stat.foot: 12, Stat.slip: 10}, [Style.outBoxer, Style.infighter, Style.unorthodox]);

  const Tech(this.ja, this.en, this.descJa, this.descEn, this.needs, this.styles);
  final String ja, en, descJa, descEn;
  final Map<Stat, int> needs; // 覚え始めるのに要る能力
  final List<Style> styles; // 覚えやすい型
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 合宿・出稽古（数週ジムを離れる。お金がかかるが大きく伸びる）
enum Camp {
  mountain('山ごもり合宿', 'Mountain Camp', 3, 300000, '走り込みと薪割りの3週間。スタミナ・ハート・足が大きく伸びる', 'Three weeks of hills and woodchopping. Big gains in stamina, heart and footwork',
      {Stat.stamina: 1.4, Stat.heart: 1.2, Stat.foot: 1.0, Stat.chin: 0.4}),
  abroad('海外の出稽古', 'Sparring Trip Abroad', 4, 800000, '海外の強いジムで4週間スパーリング。読みと守りが大きく伸びるが、傷みも少し残る', 'Four weeks sparring at a top gym overseas. Big gains in ring IQ and defense, with a little wear',
      {Stat.read: 1.4, Stat.slip: 1.0, Stat.guardFace: 1.0, Stat.jab: 0.6, Stat.heart: 0.6});

  const Camp(this.ja, this.en, this.weeks, this.cost, this.descJa, this.descEn, this.effects);
  final String ja, en, descJa, descEn;
  final int weeks, cost;
  final Map<Stat, double> effects;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 減量の進め方
enum CutPlan {
  early('早めに落とす', 'Cut early', '試合の3週前から落とす。練習の効き目が弱まるが、当日は楽', 'Start three weeks out. Training suffers, fight night is easier'),
  normal('普通', 'Normal', 'いつもどおり', 'The usual'),
  water('直前に水抜き', 'Water cut', '練習はできるが、当日のスタミナと打たれ強さが下がる。落としきれない恐れ', 'Train as normal, but stamina and chin suffer on the night. Risk of missing weight');

  const CutPlan(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// トレーナーが持ちかける一度きりの練習
class Proposal {
  Proposal(this.fighterId, this.kind, this.expires);
  final int fighterId, kind, expires;
  static const kinds = [
    ['目隠しのディフェンス練習', 'Blindfolded defense drills', '音と気配だけでパンチをよける', 'Slip punches by sound and feel alone', 'slip'],
    ['左手だけのスパーリング', 'One-hand sparring', '左しか使わずに1週間スパーリングする', 'A week of sparring with only the lead hand', 'jab'],
    ['川の中の走り込み', 'River runs', '膝まで水に浸かって走る', 'Running knee-deep in the river', 'stamina'],
    ['タイヤ叩き', 'Tire smashing', 'ハンマーで古タイヤを叩き続ける', 'Hammering an old tire for hours', 'power'],
    ['鏡の前で相手の映像をまねる', 'Mirror the opponent', '次の相手の動きを鏡の前でまねて体に入れる', 'Copy the next opponent in the mirror until it clicks', 'read'],
    ['ロープ際だけのスパーリング', 'Rope-a-dope sparring', '背中をロープに付けたまま打たれ続ける', 'Sparring with your back on the ropes', 'chin'],
  ];
  String get title => tr(kinds[kind][0], kinds[kind][1]);
  String get desc => tr(kinds[kind][2], kinds[kind][3]);
  Stat get stat => Stat.values.firstWhere((s) => s.name == kinds[kind][4]);
  Map<String, dynamic> toJson() => {'f': fighterId, 'k': kind, 'x': expires};
  factory Proposal.fromJson(Map<String, dynamic> j) => Proposal(j['f'] ?? 0, ((j['k'] ?? 0) as int).clamp(0, kinds.length - 1), j['x'] ?? 0);
}
