import 'lang.dart';
import 'persona.dart';
import 'stats.dart';

/// 技が試合で何に効くか
enum TK {
  jabAcc, crossAcc, hookAcc, upperAcc, bodyAcc, // その打ち方が当たりやすい
  crossPow, hookPow, upperPow, bodyPow, // その打ち方が強い
  headGuard, // 顔を打たれにくい
  pressGuard, // 前に出てくる相手に打たれにくい
  counter, // 外させた後に打ち返す
  setup, // 腹を打った後、顔が当たりやすい
  feint, // 相手の守りが下がる
  clinch, // 効いたときに持ち直す
  finisher, // 相手が効いているときに強い
  ringCut, // 距離の取り合いに強い（逃げ道を塞ぐ・急に出る）
}

/// 覚えられる決め技（実在のボクシングの技と戦法。漫画の作者が作った技名は使わない）。保存は名前で持つので並びを変えてよい
enum Tech {
  checkHook('チェックフック', 'Check Hook', '踏み込んでくる相手に、引きながら左フックを合わせる', 'Pivots off and lands the hook as they rush in', {Stat.read: 12, Stat.hook: 11}, [Style.counter, Style.boxerFighter, Style.outBoxer], {TK.counter}),
  flickerJab('フリッカージャブ', 'Flicker Jab', '下げた腕からしなるように打つジャブ。距離の外から当てる', 'A whipping jab from a low lead hand', {Stat.jab: 12, Stat.speed: 11}, [Style.outBoxer, Style.unorthodox], {TK.jabAcc}),
  shoulderRoll('ショルダーロール', 'Shoulder Roll', '肩で受け流して、すぐ打ち返す守り', 'Rolls shots off the shoulder and fires back', {Stat.guardFace: 12, Stat.read: 11}, [Style.counter, Style.outBoxer, Style.boxerFighter], {TK.headGuard, TK.counter}),
  liverShot('レバーブロー', 'Liver Shot', '脇腹への左のボディ。効くと立てなくなる', 'A left hook to the liver that drops people', {Stat.body: 12, Stat.power: 10}, [Style.bodyPuncher, Style.infighter, Style.bull], {TK.bodyPow}),
  stepIn('踏み込みのストレート', 'Step-In Cross', '一気に距離を詰めて打ち抜く右', 'Closes the gap in one step behind the cross', {Stat.cross: 12, Stat.power: 11}, [Style.slugger, Style.boxerFighter], {TK.crossAcc, TK.crossPow}),
  pivot('ピボット', 'Pivot', 'ロープ際で軸足を返して回り込む', 'Spins off the ropes to escape and reset', {Stat.foot: 12, Stat.slip: 10}, [Style.outBoxer, Style.infighter, Style.unorthodox], {TK.pressGuard}),
  doubleJab('ダブルジャブ', 'Double Jab', 'ジャブを2つ続けて距離を支配する', 'Two jabs in a row to own the distance', {Stat.jab: 10, Stat.foot: 9}, [Style.outBoxer, Style.boxerFighter], {TK.jabAcc}),
  pawing('パウイング', 'Pawing Jab', '前の手で触って相手の目と手を塞ぐ', 'Paws with the lead hand to blind and block', {Stat.jab: 9, Stat.read: 10}, [Style.outBoxer, Style.counter], {TK.headGuard}),
  bodyJab('ボディジャブ', 'Jab to the Body', '腹へのジャブで相手の手を下げる', 'Jabs downstairs to bring the hands down', {Stat.jab: 10, Stat.body: 9}, [Style.boxerFighter, Style.bodyPuncher], {TK.setup}),
  pullCounter('プルカウンター', 'Pull Counter', '上体を引いて外し、すぐ右を返す', 'Pulls back from the shot and fires the right', {Stat.read: 13, Stat.slip: 11}, [Style.counter], {TK.counter}),
  crossCounter('クロスカウンター', 'Cross Counter', '相手のパンチに交差させて打つ。当たると大きい', 'Crosses over his punch. Huge if it lands', {Stat.read: 13, Stat.cross: 12}, [Style.counter, Style.slugger], {TK.counter, TK.crossPow}, flashy: true),
  shovelHook('ショベルフック', 'Shovel Hook', 'すくい上げるような近距離のフック', 'A scooping hook up close', {Stat.hook: 11, Stat.body: 10}, [Style.infighter, Style.bodyPuncher], {TK.hookAcc, TK.hookPow}),
  insideUpper('インサイドアッパー', 'Inside Uppercut', '懐の中で突き上げるアッパー', 'An uppercut from inside the guard', {Stat.upper: 11, Stat.speed: 10}, [Style.infighter, Style.bull], {TK.upperAcc, TK.upperPow}),
  bobWeave('ボブ＆ウィーブ', 'Bob and Weave', '頭を振って潜り込み、打たれにくくする', 'Bobs and weaves under the punches', {Stat.slip: 12, Stat.stamina: 10}, [Style.infighter, Style.bull], {TK.headGuard, TK.pressGuard}),
  duckReturn('ダッキングからの返し', 'Duck and Return', '潜ってすぐ左フックを返す', 'Ducks under and comes back with the hook', {Stat.slip: 11, Stat.hook: 10}, [Style.infighter, Style.unorthodox], {TK.counter}),
  feint('フェイント', 'Feints', '打つふりで相手を固め、隙を作る', 'Freezes the opponent with fakes', {Stat.read: 11, Stat.speed: 10}, [Style.boxerFighter, Style.unorthodox], {TK.feint}),
  clinchWork('クリンチワーク', 'Clinch Work', '組みついて休み、相手の勢いを止める', 'Ties up to rest and kill momentum', {Stat.heart: 10, Stat.stamina: 10}, [Style.bull, Style.boxerFighter], {TK.clinch}),
  ropeRush('ロープ際の連打', 'Rope Rush', '追い詰めてまとめて打つ', 'Traps him and lets the hands go', {Stat.power: 11, Stat.stamina: 10}, [Style.slugger, Style.bull], {TK.finisher}),
  gazelle('ガゼルパンチ', 'Gazelle Punch', '低く沈んで跳ね上がりながら打つフック', 'A leaping hook from a deep crouch', {Stat.hook: 13, Stat.power: 12, Stat.foot: 11}, [Style.infighter], {TK.hookPow}, flashy: true),
  dempsey('デンプシーロール', 'Dempsey Roll', '頭を振りながら左右のフックを連打する。外すと打たれる', 'Weaves while firing hooks both ways. Miss and you get hit', {Stat.hook: 14, Stat.slip: 13, Stat.stamina: 12}, [Style.infighter, Style.bull], {TK.finisher, TK.hookPow}, flashy: true),
  smash('スマッシュ', 'Smash', 'フックとアッパーの間から突き上げる', 'Rips up between hook and uppercut', {Stat.upper: 12, Stat.power: 12}, [Style.slugger], {TK.upperPow}),
  corkscrew('コークスクリューブロー', 'Corkscrew Punch', '拳をひねりながら打ち込むストレート', 'A cross that twists on impact', {Stat.cross: 12, Stat.power: 11}, [Style.slugger, Style.boxerFighter], {TK.crossPow}),
  bolo('ボロパンチ', 'Bolo Punch', '大きく回して下から打ち上げる', 'A big looping shot from below', {Stat.upper: 11, Stat.speed: 11}, [Style.unorthodox, Style.infighter], {TK.upperPow}, flashy: true),
  frogUpper('カエル跳びアッパー', 'Frog Punch', 'しゃがんで跳び上がりながら打つ', 'Springs up from a squat to throw', {Stat.upper: 12, Stat.foot: 12}, [Style.unorthodox], {TK.upperPow}, flashy: true),
  chopping('チョッピングライト', 'Chopping Right', '打ち下ろす右', 'A right hand chopped down from above', {Stat.cross: 11, Stat.power: 12}, [Style.slugger], {TK.crossPow}),
  overhand('オーバーハンドライト', 'Overhand Right', '上から弧を描いて振り下ろす右', 'A looping right over the top', {Stat.power: 12, Stat.cross: 10}, [Style.slugger, Style.bull], {TK.crossPow}, flashy: true),
  jolt('ジョルトブロー', 'Jolt Blow', '体ごと突っ込んで打つ一撃', 'Throws the whole body behind one shot', {Stat.power: 13, Stat.heart: 11}, [Style.slugger, Style.bull], {TK.crossPow, TK.finisher}, flashy: true),
  upDown('上下の打ち分け', 'Head-Body Mix', '顔と腹を交互に打って守りを散らす', 'Mixes head and body to split the guard', {Stat.body: 10, Stat.read: 10}, [Style.boxerFighter, Style.bodyPuncher], {TK.setup}),
  bodyUpper('ボディアッパー', 'Body Uppercut', '腹へ突き上げるアッパー', 'An uppercut dug into the stomach', {Stat.body: 11, Stat.upper: 10}, [Style.bodyPuncher, Style.infighter], {TK.bodyAcc, TK.bodyPow}),
  ropeADope('ロープ・ア・ドープ', 'Rope-a-Dope', 'ロープにもたれて打たせ、相手を疲れさせる', 'Lays on the ropes and lets him punch himself out', {Stat.chin: 13, Stat.guardFace: 12}, [Style.counter, Style.bull], {TK.clinch, TK.headGuard}),
  peekaboo('ピーカブー', 'Peek-a-Boo', '両手で顔を隠して潜り込む構え', 'High hands and head movement to get inside', {Stat.guardFace: 11, Stat.slip: 11}, [Style.infighter], {TK.headGuard, TK.pressGuard}),
  hitAway('ヒットアンドアウェイ', 'Hit and Away', '打ったらすぐ離れる', 'Hits and gets out', {Stat.foot: 12, Stat.jab: 10}, [Style.outBoxer], {TK.jabAcc, TK.pressGuard}),
  aliShuffle('アリシャッフル', 'Ali Shuffle', '足を素早く入れ替えて相手を惑わす', 'Quick foot shuffle to bamboozle him', {Stat.foot: 13, Stat.speed: 12}, [Style.outBoxer, Style.unorthodox], {TK.feint}),
  switchStance('スイッチ', 'Switch-Hitting', '試合中に構えを左右入れ替える', 'Switches stance mid-fight', {Stat.read: 12, Stat.foot: 11}, [Style.unorthodox, Style.boxerFighter], {TK.feint}),
  noGuard('ノーガード', 'No Guard', 'わざと手を下げて誘い、打ち返す', 'Drops the hands to bait and counter', {Stat.read: 13, Stat.slip: 12}, [Style.unorthodox, Style.counter], {TK.counter}, flashy: true),
  // ③で足した15（すべて実在の技と戦法）
  jabCounter('ジャブカウンター', 'Counter Jab', '相手の入り際にジャブを合わせ、距離を戻す', 'Meets him on the way in with a jab', {Stat.jab: 11, Stat.read: 11}, [Style.outBoxer, Style.hitAway, Style.counter], {TK.counter}),
  bodyCounter('ボディカウンター', 'Body Counter', '相手が顔を打つ瞬間に腹へ返す', 'Digs to the body as he throws upstairs', {Stat.body: 11, Stat.read: 11}, [Style.counter, Style.bodyPuncher], {TK.counter, TK.bodyPow}),
  oneTwo('ワンツー', 'One-Two', 'ジャブからまっすぐのストレート。基本の連打', 'Jab then straight. The basic combination', {Stat.jab: 9, Stat.cross: 9}, [Style.boxerFighter, Style.outBoxer, Style.hitAway], {TK.crossAcc}),
  threePunch('スリーパンチコンビ', 'Three-Punch Combo', 'ジャブ・ストレート・フックの3連打', 'Jab, straight, hook', {Stat.combo: 11, Stat.hook: 10}, [Style.boxerFighter, Style.infighter, Style.pressure], {TK.hookAcc}),
  doubleHook('ダブルフック', 'Double Hook', '同じ手で腹と顔にフックを続ける', 'Same hand, body then head', {Stat.hook: 11, Stat.body: 10}, [Style.infighter, Style.bodyPuncher, Style.pressure], {TK.setup, TK.hookAcc}),
  swayBack('スウェーバック', 'Sway Back', '上体を反らして外す', 'Leans back out of range', {Stat.slip: 11, Stat.foot: 10}, [Style.outBoxer, Style.hitAway, Style.counter], {TK.headGuard}),
  parry('パーリング', 'Parrying', 'ジャブとストレートを手ではじく', 'Slaps away jabs and straights', {Stat.guardFace: 11, Stat.read: 10}, [Style.outBoxer, Style.counter, Style.boxerFighter], {TK.headGuard}),
  blockReturn('ブロック＆リターン', 'Block and Return', 'ガードで受けてすぐ打ち返す', 'Takes it on the gloves and fires straight back', {Stat.guardFace: 11, Stat.combo: 10}, [Style.bull, Style.boxerFighter, Style.pressure], {TK.counter, TK.headGuard}),
  insideWork('インサイドワーク', 'Inside Work', '組み際の頭の位置取りと短い連打', 'Head position and short shots in the clinch', {Stat.strength: 11, Stat.hook: 10}, [Style.infighter, Style.bull, Style.pressure], {TK.clinch, TK.hookAcc}),
  sideStep('サイドステップ', 'Side Step', '横に外れて相手の正面を外す', 'Steps off the line of attack', {Stat.foot: 11, Stat.ring: 10}, [Style.outBoxer, Style.hitAway, Style.boxerFighter], {TK.pressGuard}),
  cutRing('カッティング・ザ・リング', 'Cutting Off the Ring', '先回りして逃げ道を塞ぐ', 'Cuts the angles so he cannot escape', {Stat.ring: 12, Stat.foot: 10}, [Style.pressure, Style.infighter, Style.bull], {TK.ringCut}),
  stopGo('ストップ＆ゴー', 'Stop and Go', '足を止めて誘い、急に出る', 'Stops dead, then explodes forward', {Stat.foot: 11, Stat.speed: 11}, [Style.hitAway, Style.unorthodox, Style.boxerFighter], {TK.ringCut, TK.feint}),
  leadUpper('リードアッパー', 'Lead Uppercut', '前の手のアッパー。潜って入る相手に合わせる', 'Lead-hand uppercut for fighters ducking in', {Stat.upper: 11, Stat.read: 10}, [Style.counter, Style.boxerFighter, Style.outBoxer], {TK.upperAcc, TK.pressGuard}),
  shortStraight('ショートストレート', 'Short Straight', '近い距離でまっすぐ打つ', 'A straight shot thrown up close', {Stat.cross: 11, Stat.speed: 10}, [Style.infighter, Style.pressure, Style.boxerFighter], {TK.crossAcc}),
  longHook('ロングフック', 'Long Hook', '中間から外側を回るフック。ガードの横を抜く', 'A wide hook from mid range around the guard', {Stat.hook: 11, Stat.power: 10}, [Style.slugger, Style.unorthodox], {TK.hookAcc, TK.hookPow});

  const Tech(this.ja, this.en, this.descJa, this.descEn, this.needs, this.styles, this.kinds, {this.flashy = false});
  final String ja, en, descJa, descEn;
  final Map<Stat, int> needs; // 覚え始めるのに要る能力
  final List<Style> styles; // 覚えやすい型
  final Set<TK> kinds; // 試合での効き目
  final bool flashy; // 決まると大きいが、外すと打たれやすい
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
