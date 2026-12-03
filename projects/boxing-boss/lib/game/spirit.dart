import 'dart:math' as math;

import 'career.dart';
import 'events.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'persona.dart';
import 'rng.dart';
import 'scout.dart';
import 'ringsense.dart';
import 'stats.dart';

/// 戦う理由（入門の面談で聞く。2割は表向きと別の本当の理由を隠している）
enum Reason {
  family('家族を楽にしたい', 'For his family', '家族に楽をさせたいんです', 'I want to take care of my family', '報酬の大きい試合で力を出す', 'Fights harder for a big purse'),
  prove('見返したい', 'To prove them wrong', 'バカにしてきた奴らを見返したいんです', 'I want to shut up everyone who looked down on me', '宿敵や格上との試合で力を出す。負けると発奮する', 'Rises for rivals and better men; losses fire him up'),
  father('亡き父の夢', "His late father's dream", '親父がなれなかったチャンピオンになりたいんです', 'I want to be the champion my father never was', '王座戦で力を出す。引退は強く拒む', 'Rises for title fights; refuses to retire'),
  strength('強くなりたいだけ', 'Just to get stronger', '強くなりたい。それだけです', 'I just want to get stronger', '強い相手との試合で力を出す。練習でよく伸びる', 'Rises for strong opponents; trains well'),
  fame('有名になりたい', 'To be famous', 'テレビに出て、名前を売りたいんです', 'I want to be on TV and make a name', 'テレビ・大晦日・王座戦で力を出す。人気が伸びやすい', 'Rises on TV, New Year\'s Eve and title nights; gains fans fast'),
  home('ジムが居場所', 'The gym is home', 'ここしか居場所がないんです', 'This place is all I have', '会長が見ている試合で力を出す。信頼が上がりやすい', 'Rises when you are in his corner; trusts you quickly'),
  expect('期待を背負う', 'Carrying expectations', 'みんなの期待に応えたいんです', 'I have to live up to what people expect', '大舞台で力を出す。負けると落ち込みが深い', 'Rises on the big stage; losses hit hard'),
  unknown('まだ見つけていない', 'Still searching', 'なんとなく……まだ分かりません', 'I... don\'t really know yet', '出来事や大舞台で本当の理由が見つかる', 'A big moment may show him why');

  const Reason(this.ja, this.en, this.lineJa, this.lineEn, this.descJa, this.descEn);
  final String ja, en, lineJa, lineEn, descJa, descEn;
  String get label => tr(ja, en);
  String get line => tr(lineJa, lineEn);
  String get desc => tr(descJa, descEn);
}

/// 言葉の効き方（見せない）：0 ×・1 △・2 ○・3 ◎
const _baseAff = <Reason, Map<AfterWord, int>>{
  Reason.family: {AfterWord.family: 3, AfterWord.dinner: 3, AfterWord.encourage: 2, AfterWord.praise: 2, AfterWord.goal: 2, AfterWord.scold: 0},
  Reason.prove: {AfterWord.scold: 3, AfterWord.rivalName: 3, AfterWord.nextOpp: 3, AfterWord.review: 2, AfterWord.humble: 2, AfterWord.leave: 0},
  Reason.father: {AfterWord.family: 3, AfterWord.goal: 3, AfterWord.oldStory: 2, AfterWord.encourage: 2, AfterWord.fans: 0},
  Reason.strength: {AfterWord.film: 3, AfterWord.review: 3, AfterWord.nextOpp: 2, AfterWord.humble: 2, AfterWord.dinner: 0, AfterWord.fans: 0},
  Reason.fame: {AfterWord.fans: 3, AfterWord.praise: 3, AfterWord.goal: 2, AfterWord.dinner: 2, AfterWord.humble: 0, AfterWord.leave: 0},
  Reason.home: {AfterWord.dinner: 3, AfterWord.encourage: 3, AfterWord.oldStory: 3, AfterWord.praise: 2, AfterWord.leave: 0, AfterWord.scold: 0},
  Reason.expect: {AfterWord.leave: 3, AfterWord.dayOff: 3, AfterWord.encourage: 2, AfterWord.family: 2, AfterWord.scold: 0, AfterWord.goal: 0},
  Reason.unknown: {AfterWord.encourage: 2, AfterWord.praise: 2},
};

/// 相性ごとの「効いた・変わらない・逆効果」の割合
const _odds = [
  [0.10, 0.40, 0.50], // ×
  [0.20, 0.60, 0.20], // △
  [0.45, 0.45, 0.10], // ○
  [0.70, 0.25, 0.05], // ◎
];

extension FighterSpirit on Fighter {
  bool get hasReason => x['rs'] != null;
  Reason get reason => Reason.values[((x['rs'] ?? Reason.unknown.index) as int).clamp(0, Reason.values.length - 1)];
  set reason(Reason r) => x['rs'] = r.index;

  /// 隠している本当の理由（打ち明けるまで）
  Reason? get hiddenReason => x['rh'] == null ? null : Reason.values[(x['rh'] as int).clamp(0, Reason.values.length - 1)];

  /// 力の出方を決めるのは本当の理由
  Reason get trueReason => hiddenReason ?? reason;

  /// 本当の理由を打ち明ける（表向きの理由が入れ替わる）
  Reason? revealReason() {
    final h = hiddenReason;
    if (h == null) return null;
    reason = h;
    x.remove('rh');
    trust = (trust + 8).clamp(0, 100);
    return h;
  }

  /// 選手ごとの思わぬ相性（言葉の名前→相性）
  Map<String, int> get twist => ((x['tw'] as Map?) ?? {}).map((k, v) => MapEntry('$k', (v as num).toInt()));

  /// 会長のメモ：言葉ごとに［効いた, いまひとつ, 逆効果］の回数
  Map<String, List<int>> get memo => ((x['mm'] as Map?) ?? {}).map((k, v) => MapEntry('$k', [for (final n in (v as List)) (n as num).toInt()]));

  void _addMemo(AfterWord w, int outcome) {
    final m = memo;
    final row = m[w.name] ?? [0, 0, 0];
    row[outcome]++;
    m[w.name] = row;
    x['mm'] = m;
  }

  /// その言葉との相性（0 ×〜3 ◎）。理由→性格→選手ごとの思わぬ相性の順に重ねる
  int affinity(AfterWord w) {
    final tw = twist[w.name];
    if (tw != null) return tw;
    var a = _baseAff[trueReason]![w] ?? 1;
    if (has(Trait.coachable) && (w == AfterWord.encourage || w == AfterWord.praise)) a++;
    if (has(Trait.cocky) && w == AfterWord.humble) a++;
    if (has(Trait.hatesLosing) && (w == AfterWord.scold || w == AfterWord.rivalName)) a++;
    if (has(Trait.bigStageNerves) && w == AfterWord.scold) a--;
    if (has(Trait.moody) && w == AfterWord.leave) a++;
    if (has(Trait.moody) && w == AfterWord.scold) a--;
    return a.clamp(0, 3);
  }
}

/// 来た理由と行き先から、戦う理由を決める（2割は本当の理由を隠す）。選手ごとの思わぬ相性も1〜2つ
void giveReason(Fighter f, Rng r, {Place? place, String from = ''}) {
  if (f.hasReason) return;
  final w = <Reason, double>{for (final x in Reason.values) x: 1.0};
  void add(Reason x, double v) => w[x] = w[x]! + v;
  switch (place) {
    case Place.street:
      add(Reason.prove, 5);
    case Place.college:
      add(Reason.expect, 4);
      add(Reason.strength, 1);
    case Place.school:
      add(Reason.strength, 2);
      add(Reason.fame, 2);
    case Place.forces:
      add(Reason.strength, 2);
      add(Reason.home, 2);
    case Place.crossover:
      add(Reason.strength, 2);
      add(Reason.fame, 2);
    case Place.stalled:
      add(Reason.prove, 3);
      add(Reason.family, 2);
    case Place.abroad:
      add(Reason.family, 5);
    case Place.mentor:
      add(Reason.strength, 3);
      add(Reason.expect, 2);
    case null:
      break;
  }
  if (from.contains('喧嘩') || from.contains('不良') || from.contains('いじめ')) add(Reason.prove, 5);
  if (from.contains('会社員') || from.contains('ダイエット')) add(Reason.strength, 2);
  if (from.contains('高校')) add(Reason.fame, 2);
  if (f.has(Trait.hatesLosing)) add(Reason.prove, 2);
  if (f.has(Trait.cocky)) add(Reason.fame, 2);
  if (f.has(Trait.coachable)) add(Reason.home, 2);
  if (f.has(Trait.gymRat)) add(Reason.strength, 2);
  Reason pick() {
    var roll = r.next() * w.values.reduce((a, b) => a + b);
    for (final e in w.entries) {
      roll -= e.value;
      if (roll < 0) return e.key;
    }
    return Reason.unknown;
  }

  final shown = pick();
  f.reason = shown;
  if (r.chance(0.2)) {
    var hidden = pick();
    for (var i = 0; i < 5 && (hidden == shown || hidden == Reason.unknown); i++) {
      hidden = pick();
    }
    if (hidden != shown && hidden != Reason.unknown) f.x['rh'] = hidden.index;
  }
  final tw = <String, int>{};
  for (var i = 0; i < r.range(1, 2); i++) {
    tw[r.pick(AfterWord.values).name] = r.chance(0.5) ? 3 : 0;
  }
  f.x['tw'] = tw;
}

extension SpiritWork on Game {
  /// 試合の後の一言の候補（場面ごとに8つ）
  List<AfterWord> afterWordsFor(Fighter f) => f.lastResult == 1
      ? [AfterWord.praise, AfterWord.humble, AfterWord.goal, AfterWord.dinner, AfterWord.family, AfterWord.rivalName, AfterWord.fans, AfterWord.film]
      : f.lastResult == -1
          ? [AfterWord.encourage, AfterWord.scold, AfterWord.leave, AfterWord.review, AfterWord.dinner, AfterWord.oldStory, AfterWord.dayOff, AfterWord.nextOpp]
          : [AfterWord.encourage, AfterWord.humble, AfterWord.nextOpp, AfterWord.dinner, AfterWord.goal, AfterWord.film, AfterWord.leave, AfterWord.family]; // 引き分け：敗因の振り返りは出さない

  /// 試合の後の一言：相性（見せない）と揺れで「効いた・変わらない・逆効果」が決まる。返すのは選手の様子（日本語・英語）
  List<String> afterWord(Fighter f, AfterWord w) {
    if (f.talked) return ['', ''];
    f.talked = true;
    final lost = f.lastResult == -1, won = f.lastResult == 1;
    // 効く割合：相性で決まり、信頼とその日の疲れで揺れる
    final o = _odds[f.affinity(w)];
    final good = (o[0] + (f.trust - 50) / 400 - (f.fatigue > 70 ? 0.05 : 0)).clamp(0.02, 0.95);
    final bad = (o[2] - (f.trust - 50) / 800).clamp(0.02, 0.8);
    final roll = rng.next();
    final outcome = roll < good ? 0 : roll < 1 - bad ? 1 : 2;
    f._addMemo(w, outcome);
    // 言葉ごとの手当て（効いたかどうかに関わらず起きること）
    switch (w) {
      case AfterWord.dinner:
        gym.money -= 10000;
      case AfterWord.dayOff:
        f.fatigue = math.max(0, f.fatigue - 15);
      case AfterWord.review:
        if (outcome < 2) f.lessonStyle = f.lastOppStyle;
        if (f.moodWeeks < 0) f.moodWeeks -= 1;
      case AfterWord.film:
        if (outcome < 2) {
          f.lessonStyle = f.lastOppStyle;
          f.stats[Stat.read] = math.max(f.stats[Stat.read]!, math.min(statMaxOf(f, Stat.read), f.stats[Stat.read]! + 0.05));
        }
      default:
        break;
    }
    if (outcome == 0) {
      f.trust = (f.trust + 3).clamp(0, 100);
      f.motivation = (f.motivation + 5).clamp(0, 100);
      if (lost) {
        f.moodWeeks = (f.moodWeeks / 2).ceil();
        if (w == AfterWord.scold || w == AfterWord.rivalName || w == AfterWord.nextOpp) f.boostWeeks = math.max(f.boostWeeks, 4);
      } else {
        f.moodWeeks = math.max(f.moodWeeks, 0) + 1;
      }
      if (w == AfterWord.goal) f.motivation = (f.motivation + 6).clamp(0, 100);
      if (w == AfterWord.rivalName && won) f.boostWeeks = math.max(f.boostWeeks, 3);
      if (w == AfterWord.fans) f.fans = math.min(100, f.fans + 1);
    } else if (outcome == 1) {
      f.trust = (f.trust + 1).clamp(0, 100);
    } else {
      f.trust = (f.trust - 3).clamp(0, 100);
      f.motivation = (f.motivation - 4).clamp(0, 100);
      if (lost) {
        f.moodWeeks = math.min(f.moodWeeks, 0) - 2;
      } else {
        f.moodWeeks = math.max(0, f.moodWeeks - 2);
      }
    }
    final line = _reply(f, w, outcome, lost);
    // 信頼が高く、言葉が届いたとき：隠していた本当の理由を打ち明けることがある
    if (outcome == 0 && f.trust >= 70 && f.hiddenReason != null && rng.chance(0.3)) {
      final r = f.revealReason()!;
      return ['${line[0]}\n${f.shortName}がぽつりと話した。「本当は……${r.lineJa}」', '${line[1]}\n${f.shortName} opens up: "Truth is... ${r.lineEn}"'];
    }
    return line;
  }

  /// 本当の理由を打ち明ける（毎週：信頼がとても高いと少しずつ）
  void spiritWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    if (!f.hasReason) giveReason(f, rng);
    giveRing(f);
    if (f.hiddenReason != null && f.trust >= 80 && rng.chance(0.02)) {
      final r = f.revealReason()!;
      add('${f.shortName}が打ち明けた。「本当は……${r.lineJa}」', '${f.shortName} opened up: "Truth is... ${r.lineEn}"', good: true);
    }
  }

  /// 戦う理由の力を出す場面：当たりの上乗せと、家族が客席に来るか
  (double, bool) reasonDrive(Fighter f, Offer o, {bool coachAbsent = false}) {
    final opp = o.opp;
    final title = o.title != null;
    final bigPurse = o.purse >= purseFor(o.rounds, ranked: true) * 1.5;
    final local = o.show != 0;
    switch (f.trueReason) {
      case Reason.family:
        return (bigPurse || title ? 0.02 : 0, title || local);
      case Reason.prove:
        return (opp.rival >= 0 || opp.rating > f.overall + 0.5 ? 0.02 : 0, false);
      case Reason.father:
        return (title ? 0.025 : 0, title || local);
      case Reason.strength:
        return (opp.rating >= f.overall ? 0.02 : 0, false);
      case Reason.fame:
        return (title || o.event == Ev.newYear || local ? 0.02 : 0, false);
      case Reason.home:
        return (coachAbsent ? 0 : 0.015, false);
      case Reason.expect:
        return (title || o.event != 0 ? 0.02 : 0, false);
      case Reason.unknown:
        return (0, false);
    }
  }

  /// 試合のあと：戦う理由でやる気と人気の動き方が変わる
  void reasonAfterFight(Fighter f, Offer o, int res) {
    final weaker = o.opp.rating < f.overall - 1.0;
    switch (f.trueReason) {
      case Reason.strength:
        if (weaker) f.motivation = (f.motivation - 3).clamp(0, 100);
      case Reason.fame:
        if (o.title != null || o.event == Ev.newYear) {
          f.motivation = (f.motivation + 5).clamp(0, 100);
        } else if (weaker) {
          f.motivation = (f.motivation - 2).clamp(0, 100);
        }
        if (res == 1) f.fans = math.min(100, f.fans + 1.5);
      case Reason.family:
        if (o.purse >= purseFor(o.rounds, ranked: true) * 1.5) f.motivation = (f.motivation + 3).clamp(0, 100);
      case Reason.father:
        if (o.title != null) f.motivation = (f.motivation + 5).clamp(0, 100);
      case Reason.prove:
        if (res == 1 && (o.opp.rival >= 0 || o.opp.rating > f.overall)) f.motivation = (f.motivation + 5).clamp(0, 100);
        if (res == -1) f.boostWeeks = math.max(f.boostWeeks, 2);
      case Reason.expect:
        if (res == -1) f.moodWeeks -= 1;
      default:
        break;
    }
    // まだ見つけていない子は、大舞台や大きな勝ち負けで理由が見つかることがある
    if (f.reason == Reason.unknown && (o.title != null || o.event != 0 || o.opp.rival >= 0) && rng.chance(0.35)) {
      final r = res == -1 ? Reason.prove : o.title != null ? Reason.father : Reason.strength;
      f.reason = r;
      note('${f.shortName}が言った。「やっと分かりました。${r.lineJa}」', '${f.shortName} says: "Now I know. ${r.lineEn}"', good: true);
    }
  }

  List<String> _reply(Fighter f, AfterWord w, int outcome, bool lost) {
    final n = f.shortName;
    final story = switch (bg) {
      Background.exChallenger => ['世界に挑んで散った夜の話をした', 'the night you lost your world title shot'],
      Background.exTrainer => ['昔育てた王者の若い頃の話をした', 'the champion you raised, back when he was nobody'],
      Background.salesman => ['会社を辞めてジムを開いた日の話をした', 'the day you quit your job to run a gym'],
      Background.family => ['先代の会長の話をした', 'the old boss who ran this gym before you'],
    };
    final lines = <AfterWord, List<List<String>>>{
      AfterWord.praise: [['$nはうれしそうに笑った', '$n grins'], ['$nは照れくさそうに頭を下げた', '$n ducks his head, embarrassed'], ['$nは「まだまだです」と目をそらした', '$n looks away: "I\'ve got a long way to go"']],
      AfterWord.humble: [['$nは「浮かれてました」と頭をかいた', '$n scratches his head: "I got carried away"'], ['$nは少し表情を引き締めた', '$n tightens up a little'], ['$nはむっとして黙り込んだ', '$n goes quiet, annoyed']],
      AfterWord.goal: [['$nの目が輝いた。「次はもっと上を目指します」', '$n\'s eyes light up: "I want to go higher"'], ['$nは「はい」とだけ言った', '$n just says "Yes"'], ['$nは重そうな顔をした。「……先のことは、まだ」', '$n looks weighed down: "...I\'m not there yet"']],
      AfterWord.dinner: [['焼肉をごちそうした。$nは三人前を平らげて笑った', 'You took him out for barbecue. $n ate for three and laughed'], ['ラーメンを食べて帰った。$nは静かだった', 'You had ramen. $n was quiet'], ['$nは「今日は一人でいたいです」と帰っていった', '$n says "I\'d rather be alone tonight" and goes home']],
      AfterWord.family: [['家族の話をすると、$nは「親に電話します」と笑った', 'You talked about his family. $n smiles: "I\'ll call my folks"'], ['$nは「そうですね」と小さくうなずいた', '$n nods: "Yeah"'], ['$nの顔がこわばった。家族の話はしたくないらしい', '$n stiffens. He doesn\'t want to talk about family']],
      AfterWord.rivalName: [['ライバルの名を出すと、$nの目つきが変わった', 'At the rival\'s name, $n\'s eyes harden'], ['$nは「あいつは関係ないです」と言った', '$n says: "He\'s got nothing to do with it"'], ['$nはいら立って、グローブを投げた', '$n snaps and throws his gloves']],
      AfterWord.fans: [['ファンの声を伝えると、$nは「もっと見せたい」と身を乗り出した', 'You passed on the fans\' messages. $n leans in: "I want to give them more"'], ['$nは「ありがたいです」と言った', '$n says: "That\'s nice of them"'], ['$nは「人の目なんて関係ない」と言った', '$n says: "I don\'t care what people think"']],
      AfterWord.film: [['二人で映像を見た。$nは自分の癖に気づいた', 'You watched the tape together. $n spots his own habits'], ['二人で映像を見た。$nは眠そうだった', 'You watched the tape. $n was half asleep'], ['$nは「勝ったからいいでしょう」と見ようとしなかった', '$n won\'t watch: "I won, didn\'t I?"']],
      AfterWord.encourage: [['$nは黙ってうなずいた。少し前を向いた', '$n nods quietly. He is looking forward again'], ['$nは聞いていたが、まだ悔しさが残っている', '$n listens, but it still stings'], ['$nは「慰めはいいです」と背を向けた', '$n turns away: "I don\'t need comforting"']],
      AfterWord.scold: [['$nの目に火がついた。「次は勝ちます」', 'Something lights up in $n\'s eyes: "I\'ll win the next one"'], ['$nは黙って聞いていた', '$n takes it in silence'], ['$nはうつむいて、黙り込んでしまった', '$n hangs his head and goes quiet']],
      AfterWord.leave: [['一人にしておいた。翌日、$nは自分から練習に来た', 'You left him alone. Next day $n was first in the gym'], ['$nは静かに帰っていった', '$n heads home quietly'], ['$nは何日か連絡がつかなかった', 'You couldn\'t reach $n for days']],
      AfterWord.review: [['二人で試合を見返した。$nは負けた理由が分かった顔をした', 'You went over the tape. $n understands what went wrong'], ['二人で試合を見返した。$nは黙って画面を見ていた', 'You went over the tape. $n stared at the screen'], ['$nは「今は見たくないです」と席を立った', '$n gets up: "I can\'t watch it right now"']],
      AfterWord.oldStory: [['${story[0]}。$nは真剣に聞いていた', 'You told him about ${story[1]}. $n listened closely'], ['${story[0]}。$nは「そうなんすね」と言った', 'You told him about ${story[1]}. "Huh," says $n'], ['${story[0]}。$nは「会長の話じゃないです」と言った', 'You told him about ${story[1]}. "This isn\'t about you," says $n']],
      AfterWord.dayOff: [['休みを与えた。$nは「ありがとうございます」と深く頭を下げた', 'You gave him time off. $n bows deeply: "Thank you"'], ['休みを与えた。$nは黙ってうなずいた', 'You gave him time off. $n nods'], ['休みを与えた。$nは「休んでる場合じゃない」と不満そうだ', 'You gave him time off. $n bristles: "I can\'t afford to rest"']],
      AfterWord.nextOpp: [['次の相手の映像を見せた。$nは「やらせてください」と言った', 'You showed him the next opponent. $n says: "Let me at him"'], ['次の相手の映像を見せた。$nはうなずいた', 'You showed him the next opponent. $n nods'], ['$nは「今は次のことなんて考えられない」と言った', '$n says: "I can\'t think about the next one yet"']],
    };
    // 引き分け：勝ち負けを前提にした台詞を言い換える
    if (f.lastResult == 0) {
      lines[AfterWord.film]![2] = ['$nは「負けてはいないでしょう」と見ようとしなかった', '$n won\'t watch: "I didn\'t lose, did I?"'];
      lines[AfterWord.review]![0] = ['二人で試合を見返した。$nは勝ちきれなかった理由が分かった顔をした', 'You went over the tape. $n sees why he couldn\'t close it out'];
    }
    final l = lines[w]![outcome];
    return [l[0], l[1]];
  }
}


double statMaxOf(Fighter f, Stat s) => math.max(20.0, f.ceil[s]!);
