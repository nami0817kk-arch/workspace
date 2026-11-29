import 'dart:math' as math;

import 'fighter.dart';
import 'lang.dart';
import 'persona.dart';
import 'training.dart';
import 'rng.dart';
import 'stats.dart';

/// 動き方の作戦（合間に選ぶ5つ）
enum Tactic {
  jab('ジャブで距離を取れ', 'Keep him on the jab', 0.55, 0.0, 0.03),
  press('前に出て打ち合え', 'Press and trade', 0.7, 0.06, -0.04),
  move('足を使って回れ', 'Move and circle', 0.38, -0.03, 0.06),
  counter('カウンターを狙え', 'Wait and counter', 0.36, 0.0, 0.04),
  rest('固めて休め', 'Cover up and rest', 0.2, -0.06, 0.09);

  const Tactic(this.ja, this.en, this.rate, this.power, this.defense);
  final String ja, en;
  final double rate, power, defense; // 手数・強さ・守りの補正
  String get label => tr(ja, en);
}

/// 狙う所
enum Target {
  head('顔', 'Head'),
  body('ボディ', 'Body'),
  mix('半々', 'Mix');

  const Target(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 合間の手当て（2つまで）
enum Care {
  cut('傷を塞ぐ', 'Close the cut'),
  swelling('腫れを冷やす', 'Ice the swelling'),
  breath('水と息を整える', 'Water and breathe');

  const Care(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 合間にかける言葉（性格と信頼で効き目が変わる）
enum Word {
  encourage('励ます', 'Encourage', 'いいぞ、その調子だ', 'Good, keep it up'),
  scold('叱る', 'Scold', '何をやってる！目を覚ませ', 'What are you doing? Wake up!'),
  calm('落ち着かせる', 'Calm him', '落ち着け。息をしろ。見えてるぞ', 'Easy. Breathe. You can see it');

  const Word(this.ja, this.en, this.lineJa, this.lineEn);
  final String ja, en, lineJa, lineEn;
  String get label => tr(ja, en);
}

/// ラウンド中の声かけ（1試合に3回）
enum Shout {
  now('今だ！攻めろ', 'Now! Go!'),
  guard('ガード！固めろ', 'Guard up!'),
  away('離れろ！', 'Get out!');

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
  techDraw('負傷引き分け', 'Technical draw');

  const Method(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 試合中の1人分の状態
class Corner {
  Corner(this.f, {this.tactic = Tactic.jab, this.target = Target.mix, double cutPenalty = 0}) : st = (100 - cutPenalty).clamp(40, 100).toDouble();
  final Fighter f;
  Tactic tactic;
  Target target;
  double hp = 100, body = 0, st;
  int cut = 0, downs = 0, downsRound = 0;
  Tech? lastTech; // 直前に振った派手な技（外すと打ち返されやすい）
  int landed = 0, thrown = 0, power = 0, landedRound = 0, powerRound = 0;
  Shout? shout;
  int shoutLeft = 0;
  int recentHeadHits = 0;
  double swell = 0; // 目の腫れ（読みが落ちる）
  double sharp = 0; // このラウンドの当たりの上乗せ（言葉が効いた）
  bool steady = false; // このラウンドは硬さが取れている
  bool setupReady = false; // 腹に当てた直後（上下の打ち分けが効く）
  final List<int> judge = [0, 0, 0];

  int v(Stat s) => f.value(s);
}

/// 試合の流れの1行（実況）
class Call {
  Call(this.ja, this.en, {this.side = -1, this.big = false, this.down = false});
  final String ja, en;
  final int side; // 0=自分 1=相手 -1=どちらでもない
  final bool big, down;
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
  final int eye; // 担当トレーナーの見る目（様子と採点の読みの正しさ）
  final bool big; // 大きな試合（大舞台で固まる性格に効く）
  final double careBonus; // 傷の手当てのうまさ（トレーナー上がりの会長）
  final bool waterCut; // 自分が水抜きで落とした（打たれ弱い）
  final bool missedWeight; // 自分が計量に失敗した（相手は当日楽）
  final bool away; // 敵地（ジャッジが相手寄り）
  int round = 1, moment = 0;
  int shoutsLeft = 3;
  BoutResult? result;
  final List<Call> calls = [];
  final Set<Weak> found = {}; // 見抜いた相手の弱み
  final List<String> oppSigns = []; // 相手の様子（日本語・英語の対）
  static const momentsPerRound = 30;

  bool get over => result != null;
  bool get betweenRounds => moment == 0 && round > 1 && !over;

  void _say(String ja, String en, {int side = -1, bool big = false, bool down = false}) => calls.add(Call(ja, en, side: side, big: big, down: down));

  String _n(int s) => c[s].f.shortName;

  /// 作戦を形と状態で決める（相手はいつも。自分は結果だけのとき）
  void _plan(int s) {
    final o = c[s], me = c[1 - s];
    final f = o.f;
    final byStyle = switch (f.style) {
      Style.outBoxer => rng.chance(0.7) ? Tactic.jab : Tactic.move,
      Style.infighter || Style.bull || Style.slugger || Style.bodyPuncher => Tactic.press,
      Style.counter => Tactic.counter,
      Style.unorthodox => Tactic.values[rng.range(0, 3)],
      Style.boxerFighter => rng.chance(0.5) ? Tactic.jab : Tactic.press,
    };
    o.tactic = o.hp < 35 || o.st < 25 ? Tactic.rest : me.hp < 40 ? Tactic.press : byStyle;
    o.target = f.style == Style.bodyPuncher ? (rng.chance(0.7) ? Target.body : Target.mix) : rng.chance(0.3) ? Target.body : Target.mix;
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
      _say('会長の声が届いた。${_n(0)}が${s == Shout.now ? '一気に前へ出る' : s == Shout.guard ? 'ガードを固める' : '距離を取る'}', 'Your shout gets through. ${_n(0)} ${s == Shout.now ? 'surges forward' : s == Shout.guard ? 'shells up' : 'backs off'}', side: 0);
      return true;
    }
    _say('${_n(0)}には聞こえていない', '${_n(0)} doesn\'t hear you', side: 0);
    return false;
  }

  /// 合間：作戦・狙い・手当てを決めて次のラウンドへ
  void setCorner(Tactic t, Target tg, List<Care> care, {Word? word}) {
    final me = c[0];
    me.tactic = t;
    me.target = tg;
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
      case Word.encourage:
        effect = 0.5 + (f.has(Trait.coachable) ? 0.3 : 0) + (behind ? -0.2 : 0.2);
      case Word.scold:
        effect = (f.has(Trait.hatesLosing) || (f.has(Trait.cocky) && f.trust >= 50) ? 0.9 : 0.2) + (behind ? 0.3 : -0.2) - (f.has(Trait.bigStageNerves) || f.has(Trait.moody) ? 0.8 : 0) - (f.trust < 30 ? 0.5 : 0);
      case Word.calm:
        effect = 0.3 + (hurt ? 0.5 : 0) + (f.has(Trait.bigStageNerves) ? 0.4 : 0) - (f.has(Trait.cocky) ? 0.3 : 0);
    }
    effect = (effect * k).clamp(-1.0, 1.2);
    final n = _n(0);
    if (effect >= 0.45) {
      me.sharp = 0.025 * effect;
      me.hp = math.min(100, me.hp + 4 * effect);
      me.st = math.min(100, me.st + (w == Word.calm ? 7 : 3) * effect);
      if (w == Word.calm) me.steady = true;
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
    final guess = d + (Rng(round * 97 + eye).gauss() * noise);
    if (guess > 2.5) return tr('見立て：はっきりリード', 'Read: clearly ahead');
    if (guess > 0.7) return tr('見立て：少しリード', 'Read: a little ahead');
    if (guess > -0.7) return tr('見立て：互角', 'Read: even');
    if (guess > -2.5) return tr('見立て：少し劣勢', 'Read: a little behind');
    return tr('見立て：はっきり劣勢', 'Read: clearly behind');
  }

  /// 結果だけで進め、山場が来たら止まる（ダウン・深い傷・終盤の接戦）。止まったら true
  bool runUntilDrama() {
    final downs = c[0].downs + c[1].downs;
    while (!over) {
      step();
      if (over) return false;
      if (c[0].downs + c[1].downs > downs) return true;
      if (c[0].cut >= 2) return true;
      if (betweenRounds) {
        final me = c[0];
        _plan(0);
        setCorner(me.tactic, found.contains(Weak.body) ? Target.body : me.target, [if (me.cut > 0) Care.cut, Care.breath]);
        final d = [for (var j = 0; j < 3; j++) c[0].judge[j] - c[1].judge[j]].reduce((a, b) => a + b).abs();
        if (round >= rounds - 1 && d <= 3) return true;
      }
    }
    return false;
  }

  /// 1場面進める
  void step() {
    if (over) return;
    if (moment == 0) {
      _say('第$roundラウンド開始', 'Round $round', big: true);
      for (final x in c) {
        x.downsRound = 0;
        x.landedRound = 0;
        x.powerRound = 0;
      }
    }
    moment++;
    // どちらが打つか
    final w0 = _rate(0), w1 = _rate(1);
    final roll = rng.next() * 1.25;
    if (roll < w0 / (w0 + w1 + 0.0001) * math.min(1.0, (w0 + w1))) {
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
    if (moment >= momentsPerRound) _endRound();
  }

  double _rate(int s) {
    final x = c[s];
    var r = x.tactic.rate * (0.45 + x.st / 180);
    if (x.shout == Shout.now) r = 0.95;
    if (x.shout == Shout.guard) r *= 0.2;
    if (x.shout == Shout.away) r *= 0.35;
    return r;
  }

  void _attack(int a) {
    final d = 1 - a;
    final A = c[a], D = c[d];
    final head = A.target == Target.head || (A.target == Target.mix && rng.chance(0.65));
    final type = head ? _pickHead(A) : Stat.body;
    A.thrown++;
    A.st = math.max(0, A.st - _cost(type) * (1.15 - A.v(Stat.stamina) / 20 * 0.4));
    // 当たるか
    final off = A.stats(type) * 0.6 + A.v(Stat.speed) * 0.4;
    final def = head ? (D.v(Stat.guardFace) + D.v(Stat.slip)) / 2 : D.v(Stat.guardBody).toDouble();
    var p = 0.36 + (off - def) * 0.024 + A.tactic.power * 0.3 - D.tactic.defense;
    if (D.shout == Shout.guard) p -= 0.15;
    if (D.shout == Shout.away) p -= 0.1;
    if (D.st < 30) p += 0.08;
    if (A.st < 25) p -= 0.08;
    p -= (A.swell / 100) * 0.1;
    if (a == 0 && coachAbsent) p -= 0.012;
    if (A.f.has(Trait.bigStageNerves) && big && !A.steady) p -= 0.04;
    p += A.sharp;
    // 決め技（種類ごとに効く。同じ種類を重ねても上限あり）
    final acc = switch (type) { Stat.jab => TK.jabAcc, Stat.cross => TK.crossAcc, Stat.hook => TK.hookAcc, Stat.upper => TK.upperAcc, _ => TK.bodyAcc };
    p += math.min(0.07, _count(A, acc) * 0.035);
    if (head && A.setupReady) p += math.min(0.08, _count(A, TK.setup) * 0.05);
    p += math.min(0.04, _count(A, TK.feint) * 0.02);
    if (head) p -= math.min(0.07, _count(D, TK.headGuard) * 0.03);
    if (A.tactic == Tactic.press) p -= math.min(0.07, _count(D, TK.pressGuard) * 0.03);
    if (head && D.f.techs.contains(Tech.noGuard)) p += 0.03; // ノーガードは打たれやすいが、打ち返す
    A.setupReady = false;
    // 型の相性（少し有利になる程度）
    p += styleEdge(A.f.style, D.f.style) * 0.03;
    // リーチ：ジャブとストレートは腕の長い方が当てやすい（懐に入る型は気にしない）
    if (type == Stat.jab || type == Stat.cross) {
      final reach = (A.f.reachCm - D.f.reachCm) * 0.0025;
      p += (D.f.style == Style.infighter || D.f.style == Style.bull) && reach > 0 ? reach * 0.4 : reach.clamp(-0.04, 0.04);
    }
    // 相手の右の前の癖：見抜いてカウンターを狙えば当たる
    if (a == 0 && A.tactic == Tactic.counter && oppWeak == Weak.rightHand) p += found.contains(Weak.rightHand) ? 0.12 : 0.05;
    if (!rng.chance(p.clamp(0.05, 0.85))) {
      // 外れ：カウンターの構えなら打ち返す
      final check = D.f.techs.contains(Tech.checkHook) && A.f.style.forward && rng.chance(0.12);
      final roll = D.f.techs.contains(Tech.shoulderRoll) && head && rng.chance(0.06);
      final others = [for (final t in D.f.techs) if (t.kinds.contains(TK.counter) && t != Tech.checkHook && t != Tech.shoulderRoll) t];
      final ctr = others.isNotEmpty && D.st > 15 && rng.chance(math.min(0.18, others.length * 0.06)) ? rng.pick(others) : null;
      // 派手な技を外すと、打ち返されやすい
      final exposed = A.lastTech != null && A.lastTech!.flashy && rng.chance(0.2);
      A.lastTech = null;
      if (check || roll) {
        _say(check ? '${_n(d)}のチェックフック！踏み込んだところに合わせた' : '${_n(d)}、肩で受け流して打ち返す！', check ? '${_n(d)} lands the check hook as he steps in!' : '${_n(d)} rolls it off the shoulder and fires back!', side: d, big: true);
        _land(d, check ? Stat.hook : Stat.cross, true, counter: true, silent: true);
      } else if (ctr != null) {
        _say('${_n(d)}の${ctr.ja}！', '${_n(d)} with the ${ctr.en}!', side: d, big: true);
        _land(d, ctr.kinds.contains(TK.crossPow) ? Stat.cross : Stat.hook, true, counter: true, silent: true, tech: ctr);
      } else if (exposed) {
        _say('大振りを外した${_n(a)}に、${_n(d)}がまともに打ち返す', '${_n(a)} misses big and ${_n(d)} makes him pay', side: d, big: true);
        _land(d, Stat.cross, true, counter: true, silent: true);
      } else if (D.tactic == Tactic.counter && rng.chance(0.18 + D.v(Stat.read) * 0.012) && D.st > 15) {
        _land(d, Stat.cross, true, counter: true);
      } else if (rng.chance(0.22)) {
        _say('${_n(d)}、${_name(type)}を${head ? 'かわす' : 'ブロック'}', '${_n(d)} ${head ? 'slips' : 'blocks'} the ${_nameEn(type)}', side: d);
      }
      return;
    }
    _land(a, type, head);
  }

  Stat _pickHead(Corner A) {
    final w = {Stat.jab: A.stats(Stat.jab) * (A.tactic == Tactic.jab ? 2.0 : 1.0), Stat.cross: A.stats(Stat.cross), Stat.hook: A.stats(Stat.hook) * (A.tactic == Tactic.press ? 1.4 : 0.9), Stat.upper: A.stats(Stat.upper) * 0.6};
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
  String _name(Stat t) => switch (t) { Stat.jab => 'ジャブ', Stat.cross => 'ストレート', Stat.hook => 'フック', Stat.upper => 'アッパー', _ => 'ボディ' };
  String _nameEn(Stat t) => switch (t) { Stat.jab => 'jab', Stat.cross => 'cross', Stat.hook => 'hook', Stat.upper => 'uppercut', _ => 'body shot' };

  /// その種類の技をいくつ持っているか
  int _count(Corner x, TK k) => x.f.techs.where((t) => t.kinds.contains(k)).length;

  /// この打ち方を強くする技（打つたびに1つ選ぶ。なければ null）
  Tech? _powerTech(Corner A, Stat type) {
    final k = switch (type) { Stat.cross => TK.crossPow, Stat.hook => TK.hookPow, Stat.upper => TK.upperPow, Stat.body => TK.bodyPow, _ => null };
    if (k == null) return null;
    final l = [for (final t in A.f.techs) if (t.kinds.contains(k) && t != Tech.liverShot) t];
    return l.isEmpty ? null : rng.pick(l);
  }

  void _land(int a, Stat type, bool head, {bool counter = false, bool silent = false, Tech? tech}) {
    final d = 1 - a;
    final A = c[a], D = c[d];
    var dmg = _base(type) * (0.6 + A.v(Stat.power) / 20 * 0.8) * (0.7 + rng.next() * 0.6) * (1 + A.tactic.power) * (A.st < 25 ? 0.75 : 1) * (counter ? 1.35 : 1);
    if (A.shout == Shout.now) dmg *= 1.1;
    if (type != Stat.jab) dmg *= 1 - A.f.parts[Part.fist]! / 250; // 古傷の拳は強打が弱まる
    if (A.f.techs.contains(Tech.stepIn) && type == Stat.cross) dmg *= 1.12;
    final liver = !head && A.f.techs.contains(Tech.liverShot) && rng.chance(0.25);
    if (liver) dmg *= 1.35;
    // 打ち方を強くする技（派手な技は、時々大きく決まる）
    final pt = tech ?? _powerTech(A, type);
    var shown = false;
    if (pt != null && tech == null) {
      if (pt.flashy) {
        A.lastTech = pt;
        if (rng.chance(0.22)) {
          dmg *= 1.45;
          shown = true;
        } else {
          dmg *= 1.08;
        }
      } else {
        dmg *= 1.12;
        shown = rng.chance(0.15);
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
    A.landed++;
    A.landedRound++;
    if (type != Stat.jab) {
      A.power++;
      A.powerRound++;
    }
    if (head) {
      D.hp -= dmg / (0.65 + D.v(Stat.chin) / 20 * 0.6) * (1 + D.f.parts[Part.chin]! / 300);
      D.recentHeadHits++;
      if (dmg > 9) D.swell = math.min(100, D.swell + dmg * 0.8);
      if (dmg > 10 && rng.chance(0.07 * (1 + D.f.parts[Part.brow]! / 40))) {
        D.cut++;
        _say('${_n(d)}の${rng.chance(0.5) ? '右目の上' : '左のまぶた'}が切れた', '${_n(d)} is cut ${rng.chance(0.5) ? 'over the right eye' : 'on the left eyelid'}', side: d, big: true);
      }
    } else {
      D.body += dmg * 1.1;
      D.st = math.max(0, D.st - dmg * 0.9);
      D.hp -= dmg * 0.25;
    }
    final big = dmg > 10.5;
    if (silent) {
      // 決め技の実況はもう出した
    } else if (shown && pt != null) {
      _say('${_n(a)}の${pt.ja}！${pt.flashy ? '決まった！' : ''}', '${_n(a)} lands the ${pt.en}!${pt.flashy ? ' What a shot!' : ''}', side: a, big: true);
    } else if (liver) {
      _say('${_n(a)}のレバーブロー！${_n(d)}の動きが止まる', '${_n(a)} digs a liver shot! ${_n(d)} freezes', side: a, big: true);
    } else if (counter) {
      _say('${_n(a)}のカウンター！右がまともに入った', '${_n(a)} counters! A clean right lands', side: a, big: true);
      if (a == 0 && oppWeak == Weak.rightHand) _find(Weak.rightHand);
    } else if (big) {
      _say(rng.chance(0.5) ? '${_n(a)}の${_name(type)}が入った！' : '強烈な${_name(type)}！${_n(d)}がよろめく', rng.chance(0.5) ? '${_n(a)} lands a big ${_nameEn(type)}!' : 'Huge ${_nameEn(type)}! ${_n(d)} is rocked', side: a, big: true);
    } else if (rng.chance(0.5)) {
      _say('${_n(a)}の${_name(type)}が当たる', '${_n(a)} lands a ${_nameEn(type)}', side: a);
    }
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
    if (D.hp < 14 && D.recentHeadHits >= 4 && rng.chance(0.25)) {
      _say('レフェリーが割って入った！試合を止める', 'The referee steps in and waves it off!', big: true);
      _finish(a, Method.tko);
      return;
    }
    // 傷がひどい
    if (D.cut >= 3) {
      _say('ドクターが傷を見て、試合を止めた', 'The doctor checks the cut and stops the fight', big: true);
      if (round < 4) {
        _finish(-1, Method.techDraw);
      } else {
        _decide(tech: true);
      }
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
    } else {
      _say('カウント10。${_n(d)}は立てない', 'Ten! ${_n(d)} can\'t get up', big: true);
      _finish(1 - d, Method.ko);
    }
  }

  void _endRound() {
    // 3人のジャッジ：力のある当たり・手数・ダウン
    for (var j = 0; j < 3; j++) {
      final s0 = c[0].powerRound * 1.0 + c[0].landedRound * 0.45 + rng.gauss() * 0.9, s1 = c[1].powerRound * 1.0 + c[1].landedRound * 0.45 + rng.gauss() * 0.9 + (away ? 0.45 : 0);
      var p0 = 10, p1 = 10;
      if ((s0 - s1).abs() > 0.6) {
        if (s0 > s1) {
          p1 = 9;
        } else {
          p0 = 9;
        }
      }
      p0 -= c[0].downsRound;
      p1 -= c[1].downsRound;
      if (c[0].downsRound > 0 && p0 == 10) p0 = 9;
      if (c[1].downsRound > 0 && p1 == 10) p1 = 9;
      c[0].judge[j] += p0;
      c[1].judge[j] += p1;
    }
    _say('第$roundラウンド終了', 'End of round $round', big: true);
    for (final x in c) {
      x.sharp = 0;
      x.steady = false;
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
    if (round >= rounds) {
      _decide();
      return;
    }
    // 合間の回復
    for (final x in c) {
      x.st = math.min(100, x.st + 14 + x.v(Stat.stamina) * 0.9);
      x.hp = math.min(100, x.hp + 5 + x.v(Stat.heart) * 0.35);
      x.body = math.max(0, x.body - 8);
    }
    // 相手の陣営も合間に水と息を整える
    c[1].st = math.min(100, c[1].st + 8);
    if (c[1].cut > 0 && rng.chance(0.4)) c[1].cut--;
    if (oppWeak == Weak.stamina && round >= rounds ~/ 2) c[1].st = math.max(0, c[1].st - 10);
    round++;
    moment = 0;
    _plan(1);
  }

  void _find(Weak w) {
    if (found.add(w)) _say('見抜いた：${w.ja}', 'Read him: ${w.en}', side: 0, big: true);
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
    _say('${_n(0)}の陣営がタオルを投げた', "${_n(0)}'s corner throws in the towel", big: true);
    _finish(1, Method.tko);
  }

  /// 最後まで一気に進める（結果だけ）
  BoutResult runToEnd({Tactic t = Tactic.jab, Target tg = Target.mix}) {
    c[0].tactic = t;
    c[0].target = tg;
    while (!over) {
      step();
      if (betweenRounds) {
        final me = c[0];
        _plan(0);
        setCorner(me.tactic, found.contains(Weak.body) ? Target.body : me.target, [if (me.cut > 0) Care.cut, Care.breath]);
      }
    }
    return result!;
  }
}

extension on Corner {
  double stats(Stat s) => f.stats[s]!;
}
