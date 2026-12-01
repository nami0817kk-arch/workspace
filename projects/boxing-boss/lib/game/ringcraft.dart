import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'rng.dart';

/// ③B 癖（試合の中で読み合う。見抜くと、その場面で当たり+0.05ほど）
enum Quirk {
  rightShoulder('右の前に肩が下がる', 'Drops the shoulder before the right'),
  openAfterJab('ジャブの後に顔が空く', 'Open after the jab'),
  bodyBack('ボディを打たれると下がる', 'Backs off when hit to the body'),
  wideHook('左フックが大振り', 'Loops the left hook'),
  flatFeet('打ち終わりに足が止まる', 'Flat-footed after punching'),
  chinUp('疲れると顎が上がる', 'Chin comes up when tired'),
  ropeFreeze('ロープを背負うと手が止まる', 'Stops punching on the ropes'),
  guardDrop('前に出る時にガードが下がる', 'Hands drop coming forward');

  const Quirk(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 癖を1〜3つ（名前のある選手は種で毎回同じ）
List<Quirk> rollQuirks(Rng r) {
  final n = r.chance(0.5) ? 1 : r.chance(0.6) ? 2 : 3;
  final out = <Quirk>[];
  while (out.length < n) {
    final q = r.pick(Quirk.values);
    if (!out.contains(q)) out.add(q);
  }
  return out;
}

/// ③C ラウンドの配分
enum Pacing {
  even('平均して戦う', 'Even pace', 'どのラウンドも同じ力で', 'Same output every round'),
  early('前半に勝負', 'Fast start', '前半に手数を上げる。後半はスタミナが落ちる', 'Push early; pay for it late'),
  late('後半に勝負', 'Strong finish', '序盤は様子見で癖を探り、後半に上げる', 'Feel him out early, read his habits, then push late'),
  peak('山を作る', 'Pick your rounds', '決めたラウンドだけ全力（集中力で効く）', 'All-out in the rounds you choose (focus helps)');

  const Pacing(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// ③D ジャッジの好み
enum JudgeEye {
  volume('手数派', 'Volume', '手数と当たった数を見る', 'Scores output and clean shots'),
  power('強打派', 'Power', '強い当たりを見る', 'Scores the hard shots'),
  control('主導権派', 'Ring control', '自分の距離で戦った方を見る', 'Scores whoever controls the distance'),
  defense('守り派', 'Defence', '外した数と打たれなかった方を見る', 'Scores slipping and not getting hit');

  const JudgeEye(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
}

class Judge {
  const Judge(this.ja, this.en, this.eye);
  final String ja, en;
  final JudgeEye eye;
  String get name => tr(ja, en);
}

/// 名前のあるジャッジ30人（架空の名前。同じ人に何度も当たる）
const judges = [
  Judge('浅野 正', 'Tadashi Asano', JudgeEye.power), Judge('石井 和夫', 'Kazuo Ishii', JudgeEye.volume), Judge('上田 誠', 'Makoto Ueda', JudgeEye.control),
  Judge('遠藤 博', 'Hiroshi Endo', JudgeEye.defense), Judge('大川 茂', 'Shigeru Okawa', JudgeEye.power), Judge('加藤 隆', 'Takashi Kato', JudgeEye.volume),
  Judge('北村 進', 'Susumu Kitamura', JudgeEye.control), Judge('小松 修', 'Osamu Komatsu', JudgeEye.defense), Judge('坂本 勇', 'Isamu Sakamoto', JudgeEye.power),
  Judge('杉山 実', 'Minoru Sugiyama', JudgeEye.volume), Judge('高木 清', 'Kiyoshi Takagi', JudgeEye.control), Judge('田村 明', 'Akira Tamura', JudgeEye.defense),
  Judge('中島 健', 'Ken Nakajima', JudgeEye.power), Judge('西田 昭', 'Akira Nishida', JudgeEye.volume), Judge('野口 豊', 'Yutaka Noguchi', JudgeEye.control),
  Judge('原 久', 'Hisashi Hara', JudgeEye.defense), Judge('福田 稔', 'Minoru Fukuda', JudgeEye.power), Judge('松井 武', 'Takeshi Matsui', JudgeEye.volume),
  Judge('村上 浩', 'Hiroshi Murakami', JudgeEye.control), Judge('山口 功', 'Isao Yamaguchi', JudgeEye.defense),
  Judge('ロペス', 'Miguel Lopez', JudgeEye.power), Judge('サントス', 'Ramon Santos', JudgeEye.volume), Judge('ブラウン', 'Gary Brown', JudgeEye.control),
  Judge('キム', 'Kim Dong-hyun', JudgeEye.defense), Judge('レイエス', 'Arturo Reyes', JudgeEye.power), Judge('ミラー', 'Steve Miller', JudgeEye.volume),
  Judge('チャン', 'Chang Wei', JudgeEye.control), Judge('ガルシア', 'Luis Garcia', JudgeEye.defense), Judge('デービス', 'Paul Davis', JudgeEye.volume), Judge('ペレス', 'Jorge Perez', JudgeEye.power),
];

/// 試合の3人（敵地は相手の国の人が多い：後ろの10人から2人）
List<Judge> pickJudges(int seed, {bool away = false}) {
  final r = Rng(seed ^ 0x6a09e667);
  final out = <Judge>[];
  while (out.length < 3) {
    final foreign = away ? out.length < 2 : r.chance(0.25);
    final pool = foreign ? judges.sublist(20) : judges.sublist(0, 20);
    final j = r.pick(pool);
    if (!out.contains(j)) out.add(j);
  }
  return out;
}

/// ③E 反則
enum Foul {
  lowBlow('ローブロー', 'Low blow'),
  holding('ホールディング', 'Holding'),
  headbutt('故意のバッティング', 'Intentional headbutt'),
  rabbit('後頭部への打撃', 'Rabbit punch'),
  afterBell('ゴングの後の加撃', 'Hitting after the bell');

  const Foul(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 素行（隠れている。良い 0・ふつう 1・荒い 2）
const conductJa = ['良い', 'ふつう', '荒い'], conductEn = ['Clean', 'Normal', 'Dirty'];

extension FighterCraft on Fighter {
  /// 癖（新しい選手も続きのセーブも、初めて読んだときに種から決める）
  List<Quirk> get quirks {
    x['qk'] ??= [for (final q in rollQuirks(Rng(id * 7919 + 13))) q.index];
    return [for (final i in (x['qk'] as List)) Quirk.values[(i as num).toInt()]];
  }

  set quirks(List<Quirk> l) => x['qk'] = [for (final q in l) q.index];

  /// 素行：好戦的・自信家は荒い寄り、素直・冷静は良い寄り
  int get conduct {
    if (x['cd'] == null) {
      final r = Rng(id * 104729 + 7);
      var v = r.chance(0.3) ? 0 : r.chance(0.8) ? 1 : 2;
      if (has(Trait.aggressive) || has(Trait.cocky)) v = (v + 1).clamp(0, 2);
      if (has(Trait.coachable) || has(Trait.calm)) v = (v - 1).clamp(0, 2);
      x['cd'] = v;
    }
    return (x['cd'] as num).toInt();
  }

  set conduct(int v) => x['cd'] = v.clamp(0, 2);
  bool get conductKnown => x['cdk'] == 1;
  String get conductLabel => tr(conductJa[conduct], conductEn[conduct]);
}

/// 名前のある選手の素行（種から）
int npcConduct(int seed) => seed % 7 == 0 ? 2 : seed % 3 == 0 ? 0 : 1;

/// ③G 山場（試合を見ているときに一時止めて選ぶ。1試合2〜3回）
enum Crux {
  oppHurt('相手がダウン寸前', 'He is on the brink', [('ラッシュ', 'Rush him'), ('確実に当てる', 'Pick your shots'), ('待つ', 'Wait')]),
  meHurt('こちらが効いている', 'Your man is hurt', [('組みつく', 'Hold'), ('打ち返す', 'Fire back'), ('足を使う', 'Move')]),
  lastClose('最終ラウンド、競っている', 'Final round, it is close', [('倒しに行く', 'Go for the KO'), ('ポイントを取る', 'Win the round on points'), ('守り切る', 'Play it safe')]),
  cut('傷が深い', 'The cut is bad', [('守って様子を見る', 'Tighten up'), ('構わず攻める', 'Ignore it and attack')]),
  down('ダウンを奪われた', 'He has been dropped', [('組みつく', 'Hold'), ('逃げる', 'Get away'), ('打ち返す', 'Fire back')]),
  oppChange('相手が作戦を変えた', 'He has changed his approach', [('合わせる', 'Adjust to it'), ('貫く', 'Stick to the plan')]);

  const Crux(this.ja, this.en, this.options);
  final String ja, en;
  final List<(String, String)> options;
  String get label => tr(ja, en);
}

extension QuirkWork on Game {
  /// 毎週：ビデオ研究とシャドーの日が多いほど、癖が直りやすい
  void quirkWeek(Fighter f) {
    final days = f.menu.where((t) => t == Train.video || t == Train.shadow).length;
    if (days == 0 || f.quirks.isEmpty || !rng.chance(0.025 * days)) return;
    final l = f.quirks;
    final q = l.removeAt(rng.range(0, l.length - 1));
    f.quirks = l;
    note('${f.shortName}の癖「${q.ja}」が、ビデオとシャドーで直ってきた', "${f.shortName}'s habit (${q.en.toLowerCase()}) is fading thanks to film and shadowboxing", good: true);
  }
}
