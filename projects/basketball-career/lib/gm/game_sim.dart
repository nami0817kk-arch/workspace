import 'dart:math' as math;

import '../l10n/lang.dart';
import 'combos.dart';
import 'league.dart';
import 'personality.dart';
import 'player.dart';
import 'policy.dart';
import 'rng.dart';

/// 1試合を、1回の攻めずつ実際に進める(2026-11-14、ユーザー「各機能の質を2kに寄せよう」「要素だけのハリボテ」)。
///
/// - コートの5人は、選手ごとの出場時間から1分ごとに入れ替える(先発は始めと終わりに出る)
/// - 攻めごとに、ミス(スティール)→シュートを打つ人と種類(2点・3点)→ファウル→入るか→ブロック→リバウンド→アシストを決める
/// - 入る見込みは、チームの強さの差(けが人・出場時間・方針・相性・コーチを含む。ホーム+1)と、
///   打つ人の能力(コートの5人の中で外・中のシュートがうまいか)と、守る5人の守りから決める
/// - コートにいる5人の力がチームの平均より低いと(控えが多いと)、その時間は弱くなる
/// - 方針も試合の形に出る: 展開の速さ(攻めの長さ)・攻めの重点(3点の割合)・ボールの回し方(アシストと打つ人の偏り)・守り方
/// - 同点なら5分の延長
/// - 個人の数字(点・シュート・リバウンド・アシスト・スティール・ブロック・ミス・分・±)は、ここで起きたことをそのまま数える
class SimTeam {
  SimTeam(this.team, this.str) : order = team.order, mins = team.playMinutes() {
    final n = order.length;
    stat = List.generate(n, (_) => List.filled(_nStat, 0));
    secs = List.filled(n, 0);
    pm = List.filled(n, 0);
    var w = 0.0, s = 0.0;
    for (var i = 0; i < n; i++) {
      w += mins[i];
      s += mins[i] * order[i].ovr;
    }
    avgOvr = w == 0 ? 60 : s / w;
    out = [for (final p in order) p.attr(Attr.outside)];
    ins = [for (final p in order) p.attr(Attr.inside)];
    pas = [for (final p in order) p.attr(Attr.passing)];
    reb = [for (final p in order) p.attr(Attr.rebound)];
    def = [for (final p in order) p.attr(Attr.defense)];
    pace = policy(PolicyAxis.pace);
    focus = policy(PolicyAxis.focus);
    share = policy(PolicyAxis.passing);
    press = policy(PolicyAxis.defense);
    // 細かい能力(画面の35項目のもとの数字)。試合のそれぞれの場面で、対応する項目を使う
    int sub(Player p, String label) => subRatingRaw(p, subRatingByLabel[label]!);
    s3 = [for (final p in order) sub(p, '3-pt shooting')];
    sRim = [for (final p in order) (sub(p, 'Layups') + sub(p, 'Close shots') + sub(p, 'Dunks')) ~/ 3];
    sFt = [for (final p in order) sub(p, 'Free throws')];
    sFoul = [for (final p in order) sub(p, 'Drawing fouls')];
    sSafe = [for (final p in order) sub(p, 'Ball security')];
    sStl = [for (final p in order) sub(p, 'Steals')];
    sPerD = [for (final p in order) sub(p, 'Perimeter D')];
    sIntD = [for (final p in order) sub(p, 'Interior D')];
    sStam = [for (final p in order) sub(p, 'Stamina')];
    tier = [
      for (final p in order) [for (final a in Attr.values) badgeTierOf(p, a)],
    ];
    clutch = [for (final p in order) hasTrait(p, Trait.clutch)];
    roles = [for (final p in order) roleOf(p)];
    bigs = [for (final p in order) p.pos.big];
    form = List.filled(n, 0.0);
    final usageExp = const [1.75, 1.4, 1.1][share];
    wUse = [for (var i = 0; i < n; i++) _pow((out[i] + ins[i]) / 2 - 40, usageExp)];
    // ボールを持つ人ほどミスに関わり、ミスの少なさが高いほど減る
    wTov = [for (var i = 0; i < n; i++) (0.6 + sub(order[i], 'Ball handling') / 100 * (order[i].pos == Pos.pg ? 1.4 : 1.0)) * (1.5 - sSafe[i] / 100)];
    wStl = [for (var i = 0; i < n; i++) _pow(sStl[i] - 35, 1.3)];
    wBlk = [for (var i = 0; i < n; i++) _pow(sub(order[i], 'Blocks') - 35, 1.4) * _blkPos[order[i].pos]!];
    // リバウンドの取りやすさ(2026-11-22: 一部の大型に集まりすぎて、リバウンド王が18本ほどになっていた。べき乗と位置の差を弱めた)
    wOreb = [for (var i = 0; i < n; i++) _pow(sub(order[i], 'Off. rebounding') - 35, 0.7) * _rebPos[order[i].pos]! * (1 + 0.05 * (tier[i][Attr.rebound.index] + 1))];
    wReb = [
      for (var i = 0; i < n; i++)
        _pow((sub(order[i], 'Def. rebounding') + sub(order[i], 'Boxing out')) / 2 - 35, 0.7) * _rebPos[order[i].pos]! * (1 + 0.05 * (tier[i][Attr.rebound.index] + 1)),
    ];
    wAst = [
      for (var i = 0; i < n; i++)
        _pow((sub(order[i], 'Pass accuracy') + sub(order[i], 'Court vision')) / 2 - 35, 1.3) * _astPos[order[i].pos]! * (1 + 0.06 * (tier[i][Attr.passing.index] + 1)),
    ];
  }

  /// 細かい能力: 3ポイント・ゴール下(レイアップ・ゴール下・ダンク)・フリースロー・ファウルのもらいやすさ・ミスの少なさ・スティール・外の守り・中の守り・スタミナ。
  late final List<int> s3, sRim, sFt, sFoul, sSafe, sStl, sPerD, sIntD, sStam;

  /// バッジの段階([Attr] の順。-1 は無し、0 銅〜3 殿堂)。
  late final List<List<int>> tier;
  late final List<double> wOreb;

  /// 大舞台に強い選手か。
  late final List<bool> clutch;

  /// 選手の型と、大型(PF・C)か(組み合わせ B-1 を見るため)。
  late final List<Role> roles;
  late final List<bool> bigs;

  /// いまのコートの5人の組み合わせと、その攻め・守りの足し引き(チームの強さの単位)。
  List<Combo> combos = const [];
  double comboOff = 0, comboDef = 0;

  /// 組み合わせごとの、この試合で一緒に出た秒([Combo] の順)。
  final comboSecs = List<int>.filled(Combo.values.length, 0);

  /// 守りのリバウンドの数(チームのリバウンドを10本に1本にするため)。
  int drebs = 0;

  /// 方針どうしの相性が効いた攻めの数([Matchup] の順。攻めた側も守った側も数える)。
  final matchups = List<int>.filled(Matchup.values.length, 0);

  /// その試合の調子(シュートの入る見込みの±。性格で幅が変わる)。
  late List<double> form;

  /// いまが接戦の終盤か(4Q残り5分・8点差以内、と延長)。
  bool crunch = false;

  /// 後半の大差(0〜1)。リードしている側は主力を下げて緩み、負けている側は粘る(ガベージタイム)。
  /// 本物のリーグで50点差がほぼ起きないのはこのため(2026-11-23、6000試合で50点差が1.7%出ていた)。
  double blowout = 0;

  /// [blowout] の向き(+1 リードしている、-1 負けている)。
  int blowoutSide = 0;

  /// 試合ごとの調子を決める(試合の乱数で)。
  void rollForm(Rng r) {
    form = [for (final p in order) (r.nextInt(2001) - 1000) / 1000 * formRange(p) - wearSlump(p)];
  }

  final Team team;
  final double str;
  final List<Player> order;
  final List<int> mins;
  late final List<List<int>> stat;
  late final List<int> secs;
  late final List<int> pm;
  late final double avgOvr;
  late final List<int> out, ins, pas, reb, def;
  late final List<double> wUse, wTov, wStl, wBlk, wReb, wAst;
  late int pace, focus, share, press;

  /// 采配のタイムアウトで足す強さ(残り [boostLeft] 秒)。采配しない試合ではずっと 0。
  double boost = 0;
  int boostLeft = 0;

  /// 采配で決めたコートの5人(null なら出場時間どおり)。
  List<int>? courtOverride;
  int pts = 0;
  final periods = <int>[];

  /// コートの5人(order の番号)。
  List<int> court = const [];

  /// コートの5人の平均(外・中・パス・リバウンド・守り・力)。
  double cOut = 0, cIns = 0, cPas = 0, cReb = 0, cDef = 0, cOvr = 0;

  /// コートの5人の平均(3ポイント・ゴール下・ミスの少なさ・スティール・外の守り・中の守り)と、鉄壁と司令塔のバッジの段階の合計。
  double c3 = 0, cRim = 0, cSafe = 0, cStl = 0, cPerD = 0, cIntD = 0;
  int cWall = 0, cGeneral = 0;

  void setCourt(List<int> c) {
    if (identical(c, court)) return;
    court = c;
    if (c.isEmpty) return;
    var o = 0, i2 = 0, pa = 0, rb = 0, df = 0, ov = 0;
    for (final i in c) {
      o += out[i];
      i2 += ins[i];
      pa += pas[i];
      rb += reb[i];
      df += def[i];
      ov += order[i].ovr;
    }
    final n = c.length;
    var a3 = 0, rim = 0, safe = 0, stl = 0, perD = 0, intD = 0;
    cWall = 0;
    cGeneral = 0;
    for (final i in c) {
      a3 += s3[i];
      rim += sRim[i];
      safe += sSafe[i];
      stl += sStl[i];
      perD += sPerD[i];
      intD += sIntD[i];
      cWall += tier[i][Attr.defense.index] + 1;
      cGeneral += tier[i][Attr.passing.index] + 1;
    }
    c3 = a3 / n;
    cRim = rim / n;
    cSafe = safe / n;
    cStl = stl / n;
    cPerD = perD / n;
    cIntD = intD / n;
    combos = combosOf([for (final i in c) roles[i]], [for (final i in c) bigs[i]]);
    comboOff = combos.fold(0.0, (s, x) => s + x.off);
    comboDef = combos.fold(0.0, (s, x) => s + x.def);
    cOut = o / n;
    cIns = i2 / n;
    cPas = pa / n;
    cReb = rb / n;
    cDef = df / n;
    cOvr = ov / n;
  }

  int policy(PolicyAxis a) => team.policy.length > a.index ? team.policy[a.index] : 1;
}

const _nStat = 13;
const _pts = 0, _fgm = 1, _fga = 2, _tpm = 3, _tpa = 4, _ftm = 5, _fta = 6, _reb = 7, _ast = 8, _stl = 9, _blk = 10, _tov = 11, _oreb = 12;

/// リバウンドとアシストの、ポジションごとの取りやすさ。
const _rebPos = {Pos.pg: 0.6, Pos.sg: 0.7, Pos.sf: 0.95, Pos.pf: 1.15, Pos.c: 1.3};
const _astPos = {Pos.pg: 2.2, Pos.sg: 1.1, Pos.sf: 0.8, Pos.pf: 0.55, Pos.c: 0.45};
const _blkPos = {Pos.pg: 0.25, Pos.sg: 0.35, Pos.sf: 0.7, Pos.pf: 1.3, Pos.c: 1.8};

/// 強さの差1あたり、シュートが入る見込みがどれだけ動くか(勝つ見込みの式 [winChance] とほぼ合うように測った値)。
const edgePerStrength = 0.0028;

/// 1回の攻めの中の1つの出来事(見せる用)。番号は、そのチームの order の番号。
enum PlayStepKind {
  /// シュート(入った・外れた・ファウルをもらった)
  shot,

  /// 攻める側がリバウンドを取って、もう一度攻める
  offRebound,

  /// 守る側がリバウンドを取って、攻めが終わる
  defRebound,

  /// ボールを失った(スティールされたときは [PlayStep.steal] に守る側の番号)
  turnover,
}

class PlayStep {
  const PlayStep(this.kind, this.who, {this.three = false, this.made = false, this.fouled = false, this.ftMade = 0, this.ftTry = 0, this.assist = -1, this.block = -1, this.steal = -1});
  final PlayStepKind kind;

  /// 打った人・リバウンドを取った人・ボールを失った人(守る側のリバウンドなら守る側の番号)。
  final int who;
  final bool three, made, fouled;

  /// フリースローの入った数と打った数。
  final int ftMade, ftTry;

  /// アシストした人(-1 は無し)。ブロックした守る側の人。スティールした守る側の人。
  final int assist, block, steal;
}

/// 1回の攻め(見せる用。自分の試合で記録するときだけ作る。乱数は使わないので、結果は変わらない)。
class PlayEvent {
  PlayEvent({
    required this.period,
    required this.clockStart,
    required this.clockEnd,
    required this.side,
    required this.offCourt,
    required this.defCourt,
    this.pace = 1,
    this.focus = 1,
    this.share = 1,
    this.press = 1,
  });

  /// その攻めのときの方針(試合中の采配で変わったあとの値)。攻める側の展開の速さ・攻めの重点・ボールの回し方と、守る側の守り方。
  final int pace, focus, share, press;

  /// クォーター(0〜3、4から延長)と、攻めの始めと終わりの残り時間(秒)。
  final int period, clockStart, clockEnd;

  /// 攻めたチーム(0 ホーム・1 アウェー)。
  final int side;

  /// 攻める5人と守る5人(order の番号)。
  final List<int> offCourt, defCourt;
  final steps = <PlayStep>[];

  /// 攻めのあとの点(ホーム・アウェー)。
  int homePts = 0, awayPts = 0;

  /// この攻めで入った点。
  int get points => steps.fold(0, (s, x) => s + (x.kind == PlayStepKind.shot ? (x.made ? (x.three ? 3 : 2) : 0) + x.ftMade : 0));
}

/// 方針どうしの相性(じゃんけん。2026-11-21 の作り込み B-2)。[edge] は攻める側に足す強さ。
enum Matchup {
  packVsInside(Say('中を固める守り は 中の攻め に強い', 'Pack-the-paint defense beats inside offense'), -1.5),
  packVsOutside(Say('中を固める守り は 外の攻め に弱い', 'Pack-the-paint defense loses to outside offense'), 1.5),
  pressVsAce(Say('前から当たる守り は エース任せ に強い', 'Pressure defense beats isolation offense'), -1.5),
  pressVsPass(Say('前から当たる守り は パス回し に弱い', 'Pressure defense loses to ball movement'), 1.5),
  runVsSlow(Say('速攻 は じっくりの相手 に効く(リバウンドで負けていなければ)', 'Fast pace works against slow teams (if not losing the boards)'), 1.0),
  runBack(Say('速攻 は リバウンドで負けると逆に走られる', 'Fast pace backfires if you lose the boards'), -1.0);

  const Matchup(this._label, this.edge);
  final Say _label;
  String get label => _label.t;
  final double edge;
}

/// 攻める側 [o] と守る側 [d] のあいだで効く相性。
List<Matchup> matchupsOf(SimTeam o, SimTeam d) => [
      if (d.press == 0 && o.focus == 2) Matchup.packVsInside,
      if (d.press == 0 && o.focus == 0) Matchup.packVsOutside,
      if (d.press == 2 && o.share == 0) Matchup.pressVsAce,
      if (d.press == 2 && o.share == 2) Matchup.pressVsPass,
      if (o.pace == 2 && d.pace == 0) o.cReb >= d.cReb ? Matchup.runVsSlow : Matchup.runBack,
    ];

/// 試合の中身(見せる用)。
class SimResult {
  SimResult(this.home, this.away);
  final SimTeam home, away;

  /// 1分ごとの点差(ホーム − アウェー)。延長も続ける。
  final flow = <int>[];

  /// 見せ場(自分の試合だけ使う)。「4Q 0:42 名前の3ポイント 101-99」の形。
  final plays = <String>[];

  /// 攻めごとの出来事(自分の試合だけ。コートで選手を動かして見せる)。
  final events = <PlayEvent>[];

  /// 負けているチームが方針を切り替えた所(クォーター・チーム 0 ホーム/1 アウェー・ひとこと)。
  final switches = <(int, int, String)>[];

  /// リードが入れ替わった回数。
  int leadChanges = 0;

  /// それぞれの最大リード。
  int homeMaxLead = 0, awayMaxLead = 0;

  int get overtimes => home.periods.length - 4;

  /// 采配で止めたとき、止めた時刻(クォーターと残り秒)。最後まで進めたら null。
  LiveStop? stop;
  bool get finished => stop == null;
}

/// 采配で止める時刻(クォーター 0〜3・延長は4から と、そのクォーターの残り秒)。その時刻より前の最後の攻めのあとで止まる。
typedef LiveStop = (int, int);

/// クォーターの区切り(1Q・前半・3Qの終わり)。ここでは止まって指示と交代ができる(タイムアウトは使わない)。
/// 2026-11-21、ユーザー「タイムアウトとQごとに指示できる」。前の「4Q残り4分」の止まりは無くし、タイムアウトで代えた。
List<String> get liveBreaks => [tr('1Q終了', 'End of Q1'), tr('前半終了', 'Halftime'), tr('3Q終了', 'End of Q3')];

/// 区切り [k] で止める時刻(次のクォーターの始め)。
LiveStop breakStop(int k) => (k + 1, 720);

/// 1試合で取れるタイムアウトの数。試合の途中で押すと、そこで止まって指示と交代ができ、3分のあいだ少し強くなる。
const liveTimeouts = 2;

/// 采配の1つ(自分のチームだけ)。[period] の残り [clock] 秒の時刻から効く。
/// [timeout] はタイムアウトを取って止めたとき。[call] は指示、[five] は交代で決めたコートの5人(order の番号)。
class LiveCall {
  const LiveCall({required this.period, required this.clock, this.call, this.timeout = false, this.five});
  final int period, clock;
  final GameCall? call;
  final bool timeout;
  final List<int>? five;

  /// 区切り [k] での指示(タイムアウトは使わない)。
  factory LiveCall.atBreak(int k, GameCall? call, {List<int>? five}) {
    final s = breakStop(k);
    return LiveCall(period: s.$1, clock: s.$2, call: call, five: five);
  }
}

/// 区切りごとの指示のリストを、采配のリストにする(区切りの数より多い分は使わない)。
List<LiveCall> breakCalls(List<GameCall?> perBreak) => [
      for (var k = 0; k < perBreak.length && k < liveBreaks.length; k++)
        if (perBreak[k] != null) LiveCall.atBreak(k, perBreak[k]),
    ];

/// 試合の途中の指示(自分のチームだけ)。
enum GameCall {
  outside(Say('外から打つ', 'Shoot outside'), Say('3ポイントを増やす(攻めの重点を外へ)', 'More 3-pointers (focus the offense outside)')),
  inside(Say('中で攻める', 'Attack inside'), Say('ゴール下を増やす(攻めの重点を中へ)', 'More shots at the rim (focus the offense inside)')),
  fast(Say('速く攻める', 'Push the pace'), Say('攻めの回数を増やす(点の取り合いに)', 'More possessions (a shootout)')),
  slow(Say('じっくり攻める', 'Slow it down'), Say('攻めの回数を減らす(差を守る・追い上げを抑える)', 'Fewer possessions (protect a lead, stop a run)')),
  pressure(Say('前から当たる', 'Full-court pressure'), Say('ボールを奪いにいく(奪えるがファウルと失点の危険も)', 'Go for steals (risks fouls and easy baskets)')),
  packPaint(Say('中を固める', 'Pack the paint'), Say('ゴール下を守る(相手の3ポイントは増える)', 'Protect the rim (opponent takes more 3s)')),
  stars(Say('主力で押し切る', 'Ride the starters'), Say('ここから主力5人を出し続ける(疲れとけがが増える)', 'Keep the top 5 on the floor (more fatigue and injuries)')),
  bench(Say('控えに任せる', 'Rest the starters'), Say('ここから控えを出す(主力を休ませる。大差のとき)', 'Play the bench from here (for blowouts)')),
  plan(Say('いつもの起用に戻す', 'Back to normal'), Say('出場時間どおりの入れ替えに戻す', 'Return to the regular minutes plan'));

  const GameCall(this._label, this._help);
  final Say _label, _help;
  String get label => _label.t;
  String get help => _help.t;
}

double _pow(num x, double e) => math.pow(math.max(1, x), e).toDouble();

/// コートの [c] から、重み [w](order の番号ごと)で1人選ぶ。[skip] の人は除く。
int _pick(Rng r, List<int> c, List<double> w, [int skip = -1]) {
  var sum = 0.0;
  for (final i in c) {
    if (i != skip) sum += w[i];
  }
  final x0 = r.nextInt(1000000) / 1000000;
  if (sum <= 0) {
    for (final i in c) {
      if (i != skip) return i;
    }
    return c.first;
  }
  var x = x0 * sum;
  var last = c.first;
  for (final i in c) {
    if (i == skip) continue;
    last = i;
    if (x < w[i]) return i;
    x -= w[i];
  }
  return last;
}

String _clock(int period, int left) {
  final q = period < 4
      ? '${period + 1}Q'
      : period == 4
      ? tr('延長', 'OT')
      : tr('延長${period - 3}', 'OT${period - 3}');
  final m = left ~/ 60, s = left % 60;
  return '$q $m:${s.toString().padLeft(2, '0')}';
}

/// [home] と [away] の1試合を進める。チームの勝敗・個人成績・けがはここでは触らない(呼ぶ側で行う)。
/// [calls] は自分の采配([side] 0 ならホーム。時刻の順)。[stopAt] の時刻に着いたら、そこで止めて途中の結果を返す。
/// どちらも無ければ、ふつうの試合(采配で増やした処理は何もしない)。止める確かめと采配は乱数を使わないので、同じ采配なら止める位置で試合は変わらない。
/// [userSide] は遊ぶ人のチーム(0 ホーム・1 アウェー・-1 どちらでもない)。それ以外のチームは、前半と3Qの終わりに8点以上負けていれば方針を切り替える。
SimResult simulateGame(Team home, Team away, Rng r,
    {required double homeStr,
    required double awayStr,
    bool record = false,
    List<LiveCall> calls = const [],
    LiveStop? stopAt,
    int side = 0,
    int userSide = -1}) {
  final h = SimTeam(home, homeStr + 1.0), a = SimTeam(away, awayStr);
  h.rollForm(r);
  a.rollForm(r);
  final res = SimResult(h, a);
  // 1分ごとのコートの5人を、残りの出場時間の割合が大きい順に決める(先発が始めに出て、控えと入れ替わり、最後は残りの多い人)
  List<List<int>> plan(SimTeam t) {
    final n = t.order.length;
    final left = [for (final m in t.mins) m.toDouble()];
    final out = <List<int>>[];
    for (var m = 0; m < 48; m++) {
      final idx = [
        for (var i = 0; i < n; i++)
          if (t.mins[i] > 0) i,
      ];
      final rem = 48 - m;
      idx.sort((x, y) {
        final c = (left[y] / rem).compareTo(left[x] / rem);
        return c != 0 ? c : x.compareTo(y);
      });
      final five = idx.take(5).toList()..sort();
      for (final i in five) {
        left[i] -= 1;
      }
      // 前の分と同じ5人なら同じリストを使う(数え直しを省く)
      final prev = out.isEmpty ? null : out.last;
      out.add(prev != null && prev.length == five.length && List.generate(five.length, (k) => prev[k] == five[k]).every((x) => x) ? prev : five);
    }
    return out;
  }

  final hp = plan(h), ap = plan(a);
  // 延長は出場時間の長い5人
  List<int> closers(SimTeam t) {
    final idx = [for (var i = 0; i < t.order.length; i++) i]..sort((x, y) => t.mins[y].compareTo(t.mins[x]));
    return (idx.take(5).toList()..sort());
  }

  final hClose = closers(h), aClose = closers(a);
  final live = calls.isNotEmpty || stopAt != null;
  final me = side == 0 ? h : a;
  var timeoutsUsed = 0;

  // 時刻の順に並べた采配と、次に当てる番号
  final pending = [...calls]..sort((x, y) => x.period != y.period ? x.period.compareTo(y.period) : y.clock.compareTo(x.clock));
  var nextCall = 0;

  /// 采配を1つ当てる。
  void apply(LiveCall c) {
    if (c.timeout && timeoutsUsed < liveTimeouts) {
      timeoutsUsed++;
      me.boost = 4;
      me.boostLeft = 180;
    }
    // 交代(出られる選手だけの5人のときだけ)
    final five = c.five;
    if (five != null && five.length == 5 && five.toSet().length == 5 && five.every((i) => i >= 0 && i < me.order.length && me.mins[i] > 0)) {
      me.courtOverride = [...five]..sort();
    }
    switch (c.call) {
      case null:
        break;
      case GameCall.outside:
        me.focus = 0;
      case GameCall.inside:
        me.focus = 2;
      case GameCall.fast:
        me.pace = 2;
      case GameCall.slow:
        me.pace = 0;
      case GameCall.pressure:
        me.press = 2;
      case GameCall.packPaint:
        me.press = 0;
      case GameCall.stars:
        me.courtOverride = closers(me);
      case GameCall.bench:
        final idx = [for (var i = 0; i < me.order.length; i++) i]..sort((x, y) => me.mins[y].compareTo(me.mins[x]));
        // 控えは出られる選手だけ(けが人と休ませた選手は時間が0)
        final rest = idx.skip(5).where((i) => me.mins[i] > 0).toList();
        final five = [...rest.take(5), ...idx.take(5).toList().reversed].take(5).toList()..sort();
        me.courtOverride = five;
      case GameCall.plan:
        me.courtOverride = null;
    }
  }

  /// いまの時刻で、止めるか(止めるなら true)。その前に、時刻の来た采配を当てる。
  bool reach(int period, int clock) {
    if (stopAt != null && (period > stopAt.$1 || (period == stopAt.$1 && clock <= stopAt.$2))) {
      res.stop = (period, clock);
      return true;
    }
    var any = false;
    while (nextCall < pending.length) {
      final c = pending[nextCall];
      if (c.period > period || (c.period == period && c.clock < clock)) break;
      apply(c);
      nextCall++;
      any = true;
    }
    return any;
  }

  final teams = [h, a];
  var offense = r.nextInt(2); // ジャンプボール
  final firstBall = offense;
  var hScore = 0, aScore = 0;
  var lead = 0; // 直前のリードの向き(+1 ホーム、-1 アウェー、0 同点)

  void addPlay(int period, int left, String text) {
    if (!record) return;
    res.plays.add('${_clock(period, left)}  $text  ${h.pts}-${a.pts}');
  }

  for (var period = 0; ; period++) {
    if (period >= 4 && hScore != aScore) break;
    final len = period < 4 ? 720 : 300;
    // 各クォーターの最初の攻めは、交互に(2Qと3Qはジャンプボールで取らなかった側)
    if (period > 0 && period < 4) offense = (period == 1 || period == 2) ? 1 - firstBall : firstBall;
    // 負けている AI は、前半と3Qの終わりに方針を切り替える(外から打ち、前から当たる)。乱数は使わない
    if (period == 2 || period == 3) {
      for (final (k, t) in [(0, h), (1, a)]) {
        if (k == userSide) continue;
        final behind = k == 0 ? aScore - hScore : hScore - aScore;
        if (behind >= 8 && (t.focus != 0 || t.press != 2)) {
          t.focus = 0;
          t.press = 2;
          res.switches.add((period, k, tr('外から打ち、前から当たってきた', 'Switched to outside shooting and full-court pressure')));
        }
      }
    }
    var clock = len;
    final h0 = hScore, a0 = aScore;
    var nextMinute = len - 60;
    void setCourt() {
      if (period >= 4) {
        h.setCourt(hClose);
        a.setCourt(aClose);
      } else {
        final minute = (period * 12 + (len - clock) ~/ 60).clamp(0, 47);
        h.setCourt(h.courtOverride ?? hp[minute]);
        a.setCourt(a.courtOverride ?? ap[minute]);
      }
    }

    setCourt();
    while (clock > 0) {
      if (live) {
        final before = me.courtOverride;
        final hit = reach(period, clock);
        if (res.stop != null) {
          // クォーターの途中で止めたら、そこまでの点も数えておく(画面の「1Q・2Q」の点)
          if (clock < len) {
            h.periods.add(hScore - h0);
            a.periods.add(aScore - a0);
          }
          return res;
        }
        if (hit || !identical(before, me.courtOverride)) setCourt();
      }
      final o = teams[offense], d = teams[1 - offense];
      var used = (const [13, 10, 7][o.pace]) + r.nextInt(9);
      if (used > clock) used = clock;
      clock -= used;
      if (me.boostLeft > 0) {
        me.boostLeft -= used;
        if (me.boostLeft <= 0) me.boost = 0;
      }
      // 出ている時間を数える(組み合わせの時間も)
      for (final t in teams) {
        for (final i in t.court) {
          t.secs[i] += used;
        }
        for (final x in t.combos) {
          t.comboSecs[x.index] += used;
        }
      }
      final before = o.pts;
      o.crunch = period >= 4 || (period == 3 && clock <= 300 && (hScore - aScore).abs() <= 8);
      final m = offense == 0 ? hScore - aScore : aScore - hScore;
      o.blowout = period >= 2 && period < 4 ? ((m.abs() - 22) / 18).clamp(0.0, 1.0) * (period == 3 ? 1.0 : 0.6) : 0.0;
      o.blowoutSide = m.sign;
      final ev = record ? PlayEvent(
              period: period,
              clockStart: clock + used,
              clockEnd: clock,
              side: offense,
              offCourt: List.of(o.court),
              defCourt: List.of(d.court),
              pace: o.pace,
              focus: o.focus,
              share: o.share,
              press: d.press,
            ) : null;
      _possession(o, d, r, record ? (text) => addPlay(period, clock, text) : null, ev);
      final got = o.pts - before;
      if (got > 0) {
        for (final i in o.court) {
          o.pm[i] += got;
        }
        for (final i in d.court) {
          d.pm[i] -= got;
        }
        if (offense == 0) {
          hScore += got;
        } else {
          aScore += got;
        }
        final nowLead = hScore > aScore
            ? 1
            : hScore < aScore
            ? -1
            : 0;
        if (nowLead != 0 && lead != 0 && nowLead != lead) {
          res.leadChanges++;
          if (record && (period >= 3)) addPlay(period, clock, tr('逆転', 'Lead change'));
        }
        if (nowLead != 0) lead = nowLead;
        res.homeMaxLead = math.max(res.homeMaxLead, hScore - aScore);
        res.awayMaxLead = math.max(res.awayMaxLead, aScore - hScore);
      }
      if (ev != null) {
        ev
          ..homePts = hScore
          ..awayPts = aScore;
        res.events.add(ev);
      }
      offense = 1 - offense;
      // 1分ごとに5人を入れ替え、点差を残す
      while (clock <= nextMinute && nextMinute >= 0) {
        res.flow.add(hScore - aScore);
        nextMinute -= 60;
      }
      setCourt();
    }
    h.periods.add(hScore - h0);
    a.periods.add(aScore - a0);
    if (period >= 12) break; // 念のため(延長が終わらないことは無いが)
  }
  // 同点のまま上限に来たら(起きないはず)、最後の攻めのチームに1点
  if (hScore == aScore) {
    h.pts++;
    h.periods[h.periods.length - 1]++;
  }
  if (record) _trimPlays(res);
  return res;
}

/// 見せ場を、終盤と逆転を中心に12個までにする。
void _trimPlays(SimResult res) {
  if (res.plays.length <= 12) return;
  final keep = res.plays.sublist(res.plays.length - 12);
  res.plays
    ..clear()
    ..addAll(keep);
}

/// 1回の攻め。点は o.pts に足す。オフェンスリバウンドを取れば続ける。[play] は見せ場を残すとき(自分の試合)だけ。
void _possession(SimTeam o, SimTeam d, Rng r, void Function(String)? play, [PlayEvent? ev]) {
  final oc = o.court, dc = d.court;
  if (oc.isEmpty || dc.isEmpty) return;
  // チームの強さの差と、いまコートにいる5人がチームの平均よりどれだけ強いか
  // 組み合わせ(B-1): 攻める5人の型のかみ合いと、守る5人の守りのかみ合い。方針どうしの相性(B-2)
  var diff = ((o.str + o.boost) - (d.str + d.boost)) + 0.35 * ((o.cOvr - o.avgOvr) - (d.cOvr - d.avgOvr)) + o.comboOff - d.comboDef;
  for (final m in matchupsOf(o, d)) {
    diff += m.edge;
    o.matchups[m.index]++;
    d.matchups[m.index]++;
  }
  // 後半の大差では、強さの差が薄れ、リードしている側が少し緩む
  final edge = diff * edgePerStrength * (1 - 0.7 * o.blowout) - o.blowoutSide * o.blowout * 0.03;
  final press = d.press; // 0 中を固める / 2 前から当たる
  final focus = o.focus; // 0 外 / 2 中
  final share = o.share; // 0 エース任せ / 2 パス回し

  for (var tries = 0; tries < 4; tries++) {
    // ミス
    // ミスの見込み: 相手のスティールの力とこちらのミスの少なさ。司令塔のバッジがコートにいると減る
    final toP = (0.125 - edge * 0.6 + (d.cStl - o.cSafe) / 900 + (press == 2 ? 0.015 : 0) - o.cGeneral * 0.001).clamp(0.06, 0.2);
    if (r.nextInt(10000) < (toP * 10000).round()) {
      final who = _pick(r, oc, o.wTov);
      o.stat[who][_tov]++;
      var stealer = -1;
      if (r.nextInt(100) < 55) {
        stealer = _pick(r, dc, d.wStl);
        d.stat[stealer][_stl]++;
      }
      ev?.steps.add(PlayStep(PlayStepKind.turnover, who, steal: stealer));
      return;
    }
    // 打つ人(点を取る力の高い人ほど多く打つ。エース任せなら偏り、パス回しなら散る)
    final shooter = _pick(r, oc, o.wUse);
    final p = o.order[shooter];
    final out = o.s3[shooter], ins = o.sRim[shooter];
    final tiers = o.tier[shooter];
    // 3点の割合: 外のうまさとポジション、攻めの重点、相手が中を固めると増える
    final share3 = (0.14 + (out - 55) / 80 + (p.pos.guard ? 0.12 : (p.pos == Pos.c ? -0.2 : 0.02)) + const [0.08, 0, -0.08][focus] + (press == 0 ? 0.04 : 0))
        .clamp(0.0, 0.62);
    final three = r.nextInt(1000) < (share3 * 1000).round();
    // コートの5人の中での、打つ人のうまさ(3ポイントは「3ポイント」、2点は「レイアップ・ゴール下・ダンク」)
    final skill = three ? out - o.c3 : ins - o.cRim;
    final paint = press == 0 ? (three ? 0.01 : -0.02) : 0.0;
    // 守る5人の得意(外の守りと中の守りのどちらが高いか)と、鉄壁のバッジ
    final guard = (three ? d.cPerD - d.cDef : d.cIntD - d.cDef) / 400 + d.cWall * 0.0015;
    // バッジ(シューターは3点、フィニッシャーは2点)
    final badge = 0.004 * ((three ? tiers[Attr.outside.index] : tiers[Attr.inside.index]) + 1);
    // 疲れ: その試合で30分を超えて出ると、スタミナが低いほど入りにくい
    final played = o.secs[shooter] / 60 - 30;
    final tired = played <= 0 ? 0.0 : played * 0.002 * (1.6 - o.sStam[shooter] / 100);
    // その日の調子と、大舞台に強い選手の接戦の終盤
    final mood = o.form[shooter] + (o.crunch && o.clutch[shooter] ? clutchBonus : 0);
    var make = (three ? 0.35 + skill / 300 + edge * 0.85 + paint : 0.52 + skill / 300 + edge + paint) + badge - guard - tired + mood;
    make = make.clamp(three ? 0.18 : 0.3, three ? 0.52 : 0.72);
    // ファウルをもらう(中で多い。前から当たる守りは増える)
    // ファウルのもらいやすさと、身体能力のバッジ
    final foulP = three ? 0.02 : (0.15 + (o.sFoul[shooter] - 70) / 500 + (press == 2 ? 0.02 : 0) + 0.005 * (tiers[Attr.athletic.index] + 1)).clamp(0.08, 0.26);
    final fouled = r.nextInt(1000) < (foulP * 1000).round();
    // フリースロー(2026-11-22: リーグ全体が73%で低かった。実際は78%ほど)
    final pft = (0.79 + (o.sFt[shooter] - 70) / 200).clamp(0.5, 0.95);
    final st = o.stat[shooter];
    void freeThrows(int n) {
      for (var k = 0; k < n; k++) {
        st[_fta]++;
        if (r.nextInt(1000) < (pft * 1000).round()) {
          st[_ftm]++;
          st[_pts]++;
          o.pts++;
        }
      }
    }

    final made = r.nextInt(1000) < ((fouled ? make * 0.45 : make) * 1000).round();
    final ft0 = st[_ftm];
    if (fouled && !made) {
      freeThrows(three ? 3 : 2);
      ev?.steps.add(PlayStep(PlayStepKind.shot, shooter, three: three, fouled: true, ftMade: st[_ftm] - ft0, ftTry: three ? 3 : 2));
      return;
    }
    st[_fga]++;
    if (three) st[_tpa]++;
    if (made) {
      final v = three ? 3 : 2;
      st[_fgm]++;
      if (three) st[_tpm]++;
      st[_pts] += v;
      o.pts += v;
      // アシスト
      final astP = (three ? 0.82 : 0.5) + const [-0.1, 0, 0.08][share];
      var by = -1;
      if (oc.length > 1 && r.nextInt(100) < (astP * 100).round()) {
        by = _pick(r, oc, o.wAst, shooter);
        o.stat[by][_ast]++;
      }
      if (fouled) freeThrows(1);
      ev?.steps.add(PlayStep(PlayStepKind.shot, shooter, three: three, made: true, fouled: fouled, ftMade: st[_ftm] - ft0, ftTry: fouled ? 1 : 0, assist: by));
      if (play != null) {
        final kind = three ? tr('3ポイント', '3-pointer') : (fouled ? tr('バスケットカウント', 'and-one') : tr('シュート', 'shot'));
        play(tr('${p.name}の$kind${by < 0 ? '' : '(アシスト ${o.order[by].name})'}', '${p.name} $kind${by < 0 ? '' : ' (assist: ${o.order[by].name})'}'));
      }
      return;
    }
    // 外れた: ブロック
    var blocker = -1;
    if (!three && r.nextInt(100) < 17) {
      blocker = _pick(r, dc, d.wBlk);
      d.stat[blocker][_blk]++;
    }
    ev?.steps.add(PlayStep(PlayStepKind.shot, shooter, three: three, block: blocker));
    // リバウンド
    final orebP = (0.24 + (o.cReb - d.cReb) / 250 + (press == 0 ? -0.02 : 0)).clamp(0.12, 0.36);
    if (r.nextInt(1000) < (orebP * 1000).round()) {
      final ri = _pick(r, oc, o.wOreb);
      o.stat[ri][_reb]++;
      o.stat[ri][_oreb]++;
      ev?.steps.add(PlayStep(PlayStepKind.offRebound, ri));
      continue; // もう一度攻める
    }
    final dr = _pick(r, dc, d.wReb);
    // 10本に1本は、ボールが外に出るなどして選手に付かない「チームのリバウンド」(実際の記録と同じ)。乱数は使わない(試合の流れを変えない)
    if (++d.drebs % 10 != 0) d.stat[dr][_reb]++;
    ev?.steps.add(PlayStep(PlayStepKind.defRebound, dr));
    return;
  }
}

/// 試合の数字を、ボックススコアの行にする(出場した選手だけ)。
List<BoxLine> boxLinesOf(SimTeam t) => [
  for (var i = 0; i < t.order.length; i++)
    if (t.secs[i] > 0) boxLineAt(t, i),
];

BoxLine boxLineAt(SimTeam t, int i) {
  final s = t.stat[i];
  return BoxLine(
    t.order[i].nameJa,
    t.order[i].pos.short,
    minutesOf(t, i),
    s[_pts],
    s[_reb],
    s[_ast],
    fgm: s[_fgm],
    fga: s[_fga],
    tpm: s[_tpm],
    tpa: s[_tpa],
    ftm: s[_ftm],
    fta: s[_fta],
    stl: s[_stl],
    blk: s[_blk],
    tov: s[_tov],
    pm: t.pm[i],
  );
}

/// 出場時間(分)。合計がちょうど 240分(延長は+25分ずつ)になるよう、端数の大きい順に1分ずつ配る。出ていれば1分以上。
int minutesOf(SimTeam t, int i) => _minutes(t)[i];

final _minCache = Expando<List<int>>();

List<int> _minutes(SimTeam t) {
  final cached = _minCache[t];
  if (cached != null) return cached;
  final n = t.secs.length;
  final total = t.secs.fold(0, (a, b) => a + b) ~/ 60;
  final out = [for (final s in t.secs) s ~/ 60];
  for (var i = 0; i < n; i++) {
    if (t.secs[i] > 0 && out[i] == 0) out[i] = 1;
  }
  var left = total - out.fold(0, (a, b) => a + b);
  final byRem = [for (var i = 0; i < n; i++) i]..sort((a, b) => (t.secs[b] % 60).compareTo(t.secs[a] % 60));
  for (var k = 0; left > 0 && k < n * 2; k++) {
    final i = byRem[k % n];
    if (t.secs[i] <= 0) continue;
    out[i]++;
    left--;
  }
  // 1分に繰り上げた人の分が多すぎたら、いちばん長く出た人から引く
  while (left < 0) {
    var top = 0;
    for (var i = 1; i < n; i++) {
      if (out[i] > out[top]) top = i;
    }
    out[top]--;
    left++;
  }
  return _minCache[t] = out;
}

/// 個人成績に足す。
void addSeasonStats(SimTeam t) {
  for (var i = 0; i < t.order.length; i++) {
    if (t.secs[i] <= 0) continue;
    final s = t.stat[i];
    t.order[i].stats
      ..gp += 1
      ..pts += s[_pts]
      ..reb += s[_reb]
      ..ast += s[_ast]
      ..min += minutesOf(t, i)
      ..fgm += s[_fgm]
      ..fga += s[_fga]
      ..tpm += s[_tpm]
      ..tpa += s[_tpa]
      ..ftm += s[_ftm]
      ..fta += s[_fta]
      ..stl += s[_stl]
      ..blk += s[_blk]
      ..tov += s[_tov];
  }
}

/// いちばん点を取った選手(order の番号)。
int topScorerOf(SimTeam t) {
  var top = 0;
  for (var i = 1; i < t.order.length; i++) {
    if (t.stat[i][_pts] > t.stat[top][_pts]) top = i;
  }
  return top;
}

int ptsAt(SimTeam t, int i) => t.stat[i][_pts];
