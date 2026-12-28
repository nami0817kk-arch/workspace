import 'dart:math' as math;

import '../l10n/lang.dart';
import 'names.dart';
import 'rng.dart';
import 'rookie.dart';

/// ポジション。ガード(PG・SG)、ウイング(SF)、ビッグ(PF・C)。
enum Pos {
  pg('PG', Say('ポイントガード', 'Point Guard')),
  sg('SG', Say('シューティングガード', 'Shooting Guard')),
  sf('SF', Say('スモールフォワード', 'Small Forward')),
  pf('PF', Say('パワーフォワード', 'Power Forward')),
  c('C', Say('センター', 'Center'));

  const Pos(this.short, this._label);
  final String short;
  final Say _label;
  String get label => _label.t;

  bool get guard => this == pg || this == sg;
  bool get big => this == pf || this == c;
}

/// 能力の内訳(6つ)。表示する値は「力＋ずれ」([Player.attr])。
enum Attr {
  outside(Say('外のシュート', 'Outside shooting')),
  inside(Say('中の得点', 'Inside scoring')),
  passing(Say('パス', 'Passing')),
  rebound(Say('リバウンド', 'Rebounding')),
  defense(Say('守り', 'Defense')),
  athletic(Say('運動能力', 'Athleticism'));

  const Attr(this._label);
  final Say _label;
  String get label => _label.t;
}

/// 背番号(0〜99。選手の id から決まる。作った選手は決めた番号)。
int jerseyOf(Player p) => p.made?.jersey ?? jerseyOfId(p.id);
int jerseyOfId(int id) => (id * 37 + 11) % 100;

/// けがの部位。
const _injuryPartSays = [
  Say('足首', 'ankle'),
  Say('膝', 'knee'),
  Say('ふくらはぎ', 'calf'),
  Say('太もも', 'thigh'),
  Say('腰', 'hip'),
  Say('肩', 'shoulder'),
  Say('手首', 'wrist'),
  Say('指', 'finger'),
  Say('脳しんとう', 'concussion'),
  Say('背中', 'back'),
];
List<String> get injuryParts => [for (final x in _injuryPartSays) x.t];

/// ポジションごとの能力のずれ(外・中・パス・リバウンド・守り・運動)。
const _posProfile = <Pos, List<int>>{
  Pos.pg: [4, -3, 9, -9, 0, 3],
  Pos.sg: [8, 0, 2, -6, 0, 2],
  Pos.sf: [2, 2, 0, 0, 2, 2],
  Pos.pf: [-4, 5, -3, 6, 2, 0],
  Pos.c: [-9, 7, -5, 9, 4, -2],
};

/// 能力のずれを作る。[noise] は 0〜10 の数を6つ返す関数(種から決まる乱数)。
List<int> makeAttrs(Pos pos, int Function() noise) => [for (final b in _posProfile[pos]!) b + noise() - 5];

/// 1シーズンの個人成績(合計)。
class Stats {
  Stats({
    this.gp = 0,
    this.pts = 0,
    this.reb = 0,
    this.ast = 0,
    this.min = 0,
    this.fgm = 0,
    this.fga = 0,
    this.tpm = 0,
    this.tpa = 0,
    this.ftm = 0,
    this.fta = 0,
    this.stl = 0,
    this.blk = 0,
    this.tov = 0,
  });
  int gp, pts, reb, ast;

  /// 出場時間・シュートの成功と試投(全体・3ポイント・フリースロー)・スティール・ブロック・ミス(ターンオーバー)。
  int min, fgm, fga, tpm, tpa, ftm, fta, stl, blk, tov;

  double per(int v) => gp == 0 ? 0 : v / gp;
  double get ppg => per(pts);
  double get rpg => per(reb);
  double get apg => per(ast);
  double get mpg => per(min);
  double get spg => per(stl);
  double get bpg => per(blk);
  double get tpg => per(tov);

  /// 成功率(0〜1)。試投が無ければ0。
  double get fgPct => fga == 0 ? 0 : fgm / fga;
  double get tpPct => tpa == 0 ? 0 : tpm / tpa;
  double get ftPct => fta == 0 ? 0 : ftm / fta;

  /// 「18.2点 6.1リバウンド 3.4アシスト」を短く。
  String get line => gp == 0 ? '' : tr('${ppg.toStringAsFixed(1)}点 ${rpg.toStringAsFixed(1)}リ ${apg.toStringAsFixed(1)}ア', '${ppg.toStringAsFixed(1)} pts ${rpg.toStringAsFixed(1)} reb ${apg.toStringAsFixed(1)} ast');

  List<int> toJson() => [gp, pts, reb, ast, min, fgm, fga, tpm, tpa, ftm, fta, stl, blk, tov];
  static Stats fromJson(Object? j) {
    // 前の版の保存は4つ(試合・点・リバウンド・アシスト)だけ。足りない所は0
    final l = j is List ? j : const [];
    int at(int i) => i < l.length ? l[i] as int : 0;
    return Stats(
      gp: at(0),
      pts: at(1),
      reb: at(2),
      ast: at(3),
      min: at(4),
      fgm: at(5),
      fga: at(6),
      tpm: at(7),
      tpa: at(8),
      ftm: at(9),
      fta: at(10),
      stl: at(11),
      blk: at(12),
      tov: at(13),
    );
  }
}

/// お金の単位は「10万ドル」(10 = 100万ドル)。画面では「4900万ドル」「1.6億ドル」のように見せる([money])。
///
/// 金額は 2026-27 シーズンの公式の値(NBA の発表: 上限 1億6,496万ドル・税 2億43万ドル・第1の壁 2億901万ドル・第2の壁 2億2,168万ドル)。
/// https://pr.nba.com/2026-27-salary-cap/
const salaryCap = 1650;

/// 旧い版(上限 1.4億ドル)の金額を、いまの上限に合わせて直す倍率。収入・チームの作り方など、旧い数字に合わせて調整した値に掛ける。
const capScale = 1650 / 1400;

/// 旧い版の金額(10万ドル)を、いまの上限に合わせて直す。
int capScaled(num legacy) => (legacy * capScale).round();

/// これを超えた分にはぜいたく税がかかり、シーズンの終わりにオーナーの信頼が下がる([luxuryTaxTrust])。
const taxLine = 2004;

/// 第1の壁。これを超えるチームは、トレードで受け取る年俸を出す年俸の110%までにしなければならない。
const firstApron = 2090;

/// 第2の壁。これを超えるチームは、トレードで複数の選手の年俸を合わせて受け取る年俸に当てられない
/// (受け取る年俸は、出す選手のうち最も高い1人の年俸まで)。年俸の合計に固い上限は無い(再契約はいつでもできる)。
const secondApron = 2217;

/// ぜいたく税で下がる信頼。
/// ぜいたく税の線を超えたときに、1シーズンで減る信頼の上限(2026-11-14。上限が無いと、年俸が膨らんだ優勝チームが税だけで解任されていた)。
const maxTaxTrust = 40;

int luxuryTaxTrust(int payroll) => payroll <= taxLine ? 0 : math.min(maxTaxTrust, ((payroll - taxLine) / 10).ceil());

/// 最低年俸。上限を超えていても、最低年俸の契約はいつでも結べる。
const minSalary = 14;

/// 1人の年俸の上限(いちばん高い段階)。実際の上限は在籍年数で変わる([maxSalaryFor])。
const maxSalary = 577;

/// 在籍年数(プロでの年数)ごとの1人の年俸の上限。上限額の25%(6年まで)・30%(7〜9年)・35%(10年から)。
int maxSalaryFor(int exp) => exp >= 10 ? 577 : exp >= 7 ? 495 : 412;

/// 登録できる人数。
const maxRoster = 15;

/// オフ(ドラフト・契約・シーズン前)は、ここまで抱えてよい。シーズンを始めるまでに [maxRoster] 人にする。
const offseasonRoster = 17;

/// 中くらいの例外枠(第1の壁までの間なら、上限を超えていても使える)の年俸の上限。上限額の約9%。
const mleSalary = 150;

/// 自分の選手との再契約・延長で付く、毎年の昇給(%)。
const ownRaisePct = 5;

/// 自分の選手と結べる最長の契約年数(ほかは4年まで)。
const ownMaxYears = 5;

/// 課税者向けの中くらいの例外枠(第1の壁を超えるチーム用)の年俸の上限。上限額の約3.7%。
const taxMleSalary = 61;

/// 2年ごとの例外枠(第1の壁までの間なら使える。前の年に使っていなければ)の年俸の上限。上限額の約3.3%。
const biennialSalary = 54;

/// 2ウェイ契約の選手を抱えられる人数。登録の [maxRoster] 人には数えない。
const twoWayMax = 3;

/// 2ウェイ契約の年俸(上限にも合計にも数えない。オーナーの支出には入る)。
const twoWaySalary = 7;

/// 10日契約の長さ(試合数)と、そのあいだの年俸の合計への数え方(最低年俸の日割り)。
const tenDayRounds = 5;
const tenDaySalary = 3;

/// 2ウェイ契約にできる、リーグでの年数の上限(若手のための契約)。
const twoWayMaxExp = 3;

/// シーズンを始めるのに要る人数。
const minRoster = 10;

/// 10万ドルを「4900万ドル」「1.4億ドル」のように見せる。
String money(int m) {
  // 英語は百万ドル(M)で。単位は10万ドルなので小数1けたで正確に出せる($49M・$1.4M・$200.4M)
  if (isEn) {
    final s = (m.abs() / 10).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
    return '${m < 0 ? '-' : ''}\$${s}M';
  }
  if (m.abs() >= 1000) {
    // 単位は10万ドルなので、小数3けたで正確に出せる(1.95億と2.04億を、どちらも「2億」にしない)
    final s = (m / 1000).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    return tr('$s億ドル', '\$${s}B'); // 英語は上で返している
  }
  return tr('${m * 10}万ドル', '\$${m / 10}M'); // 同上
}

/// 力の数字から見た、ふつうの年俸。
int fairSalary(int ovr, int age) {
  final over = math.max(0, ovr - 58);
  var s = minSalary + over * over * 0.9 * capScale;
  if (age >= 31) s *= 0.85;
  if (age >= 34) s *= 0.8;
  return s.round().clamp(minSalary, maxSalary);
}

/// 伸びしろの大きさ(今の力との差)を、字で見せる。
String potentialGrade(int ovr, int pot, int age) {
  final room = age >= 28 ? 0 : pot - ovr;
  if (room >= 20) return 'S';
  if (room >= 13) return 'A';
  if (room >= 7) return 'B';
  if (room >= 3) return 'C';
  return '-';
}

class Player {
  Player({
    required this.id,
    required String name,
    required this.pos,
    required this.age,
    required this.ovr,
    required this.pot,
    required this.salary,
    required this.years,
    this.drafted,
    this.lastDelta = 0,
    List<int>? attrs,
    Stats? stats,
    Stats? prev,
    this.exp = 0,
    this.morale = 60,
    this.injured = 0,
    this.injPart = -1,
    this.injCount = 0,
    this.wear = 0,
    this.restGames = 0,
    this.allStars = 0,
    this.nextSalary,
    this.optionYears = 0,
    this.tenure = 0,
    this.tenDay = 0,
    this.guarantee = 100,
    this.tenDayCount = 0,
    this.raise = 0,
    List<List<int>>? career,
    this.focus,
    this.traitsKnown = false,
    this.made,
  })  : nameJa = name,
        career = career ?? [],
        attrs = attrs ?? makeAttrs(pos, _idNoise(id)),
        stats = stats ?? Stats(),
        prev = prev ?? Stats();

  /// 保存に能力が無かったとき用: id から決まる揺らぎ。
  static int Function() _idNoise(int id) {
    var x = (id * 2654435761) & 0xFFFFFFFF;
    return () {
      x = (x * 1103515245 + 12345) & 0x7FFFFFFF;
      return (x >> 8) % 11;
    };
  }

  final int id;

  /// 保存している名前(日本語)。名前が重ならないかの判定・永久欠番など、遊びの計算はこちらで見る(言語で結果を変えない)。
  final String nameJa;

  /// 今の言語で見せる名前。
  String get name => localName(nameJa);
  final Pos pos;
  int age;

  /// 今の力(40〜99)。
  int ovr;

  /// 伸びきったときの力。画面には [potentialGrade] でだけ見せる。
  int pot;

  /// 年俸(百万円)。
  int salary;

  /// 契約の残り年数(今のシーズンを含む)。0 は契約切れ。
  int years;

  /// ドラフトで指名したチームの名前(自分のチームの生え抜きを見せるため)。
  String? drafted;

  /// 前のオフに力がいくつ動いたか。
  int lastDelta;

  /// 能力のずれ([Attr] の順)。
  final List<int> attrs;

  /// 今シーズンと前のシーズンの個人成績。
  Stats stats;
  Stats prev;

  /// リーグでの年数(新人は0)。
  int exp;

  /// 気持ち(0〜100)。出場時間が期待より少ない・チームが負けると下がる。低いと再契約で高く求め、20を切ると残らない。
  int morale;

  /// けがで休む残りの試合数(0なら出られる)。
  int injured;

  /// 今のけがの部位([injuryParts] の番号。-1 は無し)。
  int injPart;

  /// これまでのけがの回数(繰り返すとけがしがちと言われる)。
  int injCount;

  /// シーズンの疲れ(0〜100。自分のチームの選手だけ数える)。出場時間が長いほど、年が上なほどたまり、休むと抜ける。
  /// たまるとけがしやすく、[wearSlumpLine] を超えるとシュートも入りにくい。
  int wear;

  /// 今季、疲れで休ませた試合の数。
  int restGames;

  /// 今のけがの重さ(軽い・中くらい・重い)。
  String get injurySeverity => injured <= 3 ? tr('軽い', 'minor') : injured <= 14 ? tr('中くらい', 'moderate') : tr('重い', 'serious');

  /// けがの説明(部位・重さ・残り)。けがをしていなければ空。
  String get injuryText => injured <= 0 || injPart < 0 ? '' : tr('${injuryParts[injPart % injuryParts.length]}の$injurySeverityけが・あと$injured試合', 'Out ${plural(injured, 'game')}: $injurySeverity ${injuryParts[injPart % injuryParts.length]} injury');

  /// オールスターに選ばれた回数。
  int allStars;

  /// 延長した契約の、来季からの年俸(延長していなければ null)。
  int? nextSalary;

  /// 契約の最後の何年がチームの選択権か(1巡目の新人は4年のうち最後の2年。0なら無い)。
  /// 残りの年数がこれと同じになるオフに、チームが次の年を使うか決める。
  int optionYears;

  /// 今のチームで過ごしたシーズン数(移籍・自由契約で取り直すと0。バード権の段階を決める)。
  int tenure;

  /// 10日契約の残りの節の数(0は10日契約ではない)。
  int tenDay;

  /// 契約の2年目以降の保証(%)。100は全額保証。50なら、放したときに2年目以降の年俸は半分だけ残る。
  int guarantee;

  /// 今季に自分のチームと10日契約を結んだ回数(3回目は今季の契約にするしかない)。
  int tenDayCount;

  /// 毎年の昇給(%)。再契約と延長で付く(自分の選手5%)。契約の途中で年俸が上がっていく。
  int raise;

  /// 練習の重点(自分のチームだけ。オフに、この能力が伸びてほかが少し落ちる)。
  Attr? focus;

  /// 性格をスカウトで調べてあるか(ドラフトの前に。同じチームに2年いなくても見える)。
  bool traitsKnown;

  /// 自分で作った選手の決めごと(ふつうの選手は null)。背番号・顔・体格・性格・伸び方は、id よりこちらが先。
  final RookiePlan? made;

  /// このリーグでの年ごとの成績([シーズン, チーム, 試合, 得点, リバウンド, アシスト]、古い順)。
  final List<List<int>> career;

  /// 通算の成績。
  Stats get careerTotals => Stats(
        gp: career.fold(0, (n, r) => n + r[2]),
        pts: career.fold(0, (n, r) => n + r[3]),
        reb: career.fold(0, (n, r) => n + r[4]),
        ast: career.fold(0, (n, r) => n + r[5]),
      );

  String get moraleLabel => morale >= 70
      ? tr('満足', 'Happy')
      : morale >= 45
          ? tr('ふつう', 'Fine')
          : morale >= 20
              ? tr('不満', 'Unhappy')
              : tr('移籍したい', 'Wants out');

  /// 能力の値(25〜99)。
  int attr(Attr a) => (ovr + attrs[a.index]).clamp(25, 99);

  String get grade => potentialGrade(ovr, pot, age);

  /// 何年か先の見込みの力。
  int get future => futureWith(pot);

  /// 伸びきったときの力を [pot] と見たときの、何年か先の見込みの力(トレードの相手の見立てに使う。T-1)。
  int futureWith(int pot) {
    final f = age <= 21
        ? 0.85
        : age <= 23
            ? 0.65
            : age <= 25
                ? 0.4
                : age <= 27
                    ? 0.15
                    : 0.0;
    var v = ovr + ((pot - ovr) * f).round();
    if (age >= 31) v -= (age - 30) * 2;
    return v;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': nameJa,
        'p': pos.index,
        'a': age,
        'o': ovr,
        'pt': pot,
        's': salary,
        'y': years,
        if (drafted != null) 'd': drafted,
        if (lastDelta != 0) 'ld': lastDelta,
        'at': attrs,
        if (stats.gp > 0) 'st': stats.toJson(),
        if (prev.gp > 0) 'pv': prev.toJson(),
        if (exp != 0) 'ex': exp,
        if (morale != 60) 'mo': morale,
        if (injured != 0) 'in': injured,
        if (injPart != -1) 'ip': injPart,
        if (injCount != 0) 'ic': injCount,
        if (wear != 0) 'wr': wear,
        if (restGames != 0) 'rg': restGames,
        if (allStars != 0) 'as': allStars,
        if (nextSalary != null) 'ns': nextSalary,
        if (optionYears != 0) 'op': optionYears,
        if (tenure != 0) 'tn': tenure,
        if (tenDay != 0) 'td': tenDay,
        if (guarantee != 100) 'gr': guarantee,
        if (tenDayCount != 0) 'tc': tenDayCount,
        if (raise != 0) 'rz': raise,
        if (career.isNotEmpty) 'cr': career,
        if (focus != null) 'fo': focus!.index,
        if (traitsKnown) 'tk': 1,
        if (made != null) 'mk': made!.toJson(),
      };

  static Player fromJson(Map<String, dynamic> j) => Player(
        id: j['id'] as int,
        name: j['n'] as String,
        pos: Pos.values[(j['p'] as int).clamp(0, Pos.values.length - 1)],
        age: j['a'] as int,
        ovr: j['o'] as int,
        pot: j['pt'] as int,
        salary: j['s'] as int,
        years: j['y'] as int,
        drafted: j['d'] as String?,
        lastDelta: (j['ld'] as int?) ?? 0,
        attrs: j['at'] is List && (j['at'] as List).length == Attr.values.length ? [for (final x in j['at'] as List) x as int] : null,
        stats: Stats.fromJson(j['st']),
        prev: Stats.fromJson(j['pv']),
        exp: (j['ex'] as int?) ?? 0,
        morale: ((j['mo'] as int?) ?? 60).clamp(0, 100),
        injured: ((j['in'] as int?) ?? 0).clamp(0, 99),
        injPart: ((j['ip'] as int?) ?? -1).clamp(-1, 99),
        injCount: ((j['ic'] as int?) ?? 0).clamp(0, 99),
        wear: ((j['wr'] as int?) ?? 0).clamp(0, 100),
        restGames: ((j['rg'] as int?) ?? 0).clamp(0, 82),
        allStars: (j['as'] as int?) ?? 0,
        nextSalary: j['ns'] as int?,
        optionYears: ((j['op'] as int?) ?? 0).clamp(0, 4),
        tenure: ((j['tn'] as int?) ?? 0).clamp(0, 30),
        tenDay: ((j['td'] as int?) ?? 0).clamp(0, 20),
        guarantee: ((j['gr'] as int?) ?? 100).clamp(0, 100),
        tenDayCount: ((j['tc'] as int?) ?? 0).clamp(0, 5),
        raise: ((j['rz'] as int?) ?? 0).clamp(0, 8),
        focus: j['fo'] is int && (j['fo'] as int) >= 0 && (j['fo'] as int) < Attr.values.length ? Attr.values[j['fo'] as int] : null,
        traitsKnown: j['tk'] == 1,
        made: RookiePlan.fromJson(j['mk']),
        career: [
          for (final r in (j['cr'] as List? ?? const []))
            if (r is List && (r.length == 6 || r.length == 7)) [for (final x in r) x as int],
        ],
      );
}

/// オフに1年分の成長・衰えを入れる。力の変化を返す。
int ageOneYear(Player p, Rng rng) {
  p.age++;
  p.exp++;
  final before = p.ovr;
  int d;
  if (p.age <= 22) {
    d = 2 + rng.nextInt(6);
  } else if (p.age <= 25) {
    d = 1 + rng.nextInt(4);
  } else if (p.age <= 28) {
    d = rng.nextInt(3) - 1;
  } else if (p.age <= 31) {
    d = -rng.nextInt(4);
  } else if (p.age <= 33) {
    d = -1 - rng.nextInt(4);
  } else {
    d = -3 - rng.nextInt(5);
  }
  if (d > 0) {
    // 伸びしろに近いほど伸びにくい
    final room = p.pot - p.ovr;
    if (room <= 0) {
      d = rng.chance(0.2) ? 1 : 0;
    } else if (d > room) {
      d = room;
    }
  }
  p.ovr = (p.ovr + d).clamp(35, 99);
  if (p.pot < p.ovr) p.pot = p.ovr;
  p.lastDelta = p.ovr - before;
  return p.lastDelta;
}

/// 引退するか(力が落ちたベテラン)。
bool retires(Player p, Rng rng) {
  if (p.age >= 38) return true;
  if (p.age >= 35 && p.ovr < 66) return true;
  if (p.age >= 33 && p.ovr < 55) return rng.chance(0.6);
  return false;
}

/// 選手の型(能力の偏りとポジションから決まる)。
String archetypeOf(Player p) => archetypeSay(p).t;

/// [archetypeOf] の日英両方(判定には [Say.ja] を使う)。
Say archetypeSay(Player p) {
  int a(Attr x) => p.attrs[x.index];
  final out = a(Attr.outside), ins = a(Attr.inside), pas = a(Attr.passing), reb = a(Attr.rebound), def = a(Attr.defense), ath = a(Attr.athletic);
  if (p.pos.big) {
    if (out >= -3 && out >= ins - 6) return const Say('ストレッチビッグ', 'Stretch Big');
    if (pas >= -1) return const Say('プレーメイクビッグ', 'Playmaking Big');
    if (def + reb >= ins * 2 + 4) return const Say('リムプロテクター', 'Rim Protector');
    return const Say('ポストスコアラー', 'Post Scorer');
  }
  if (p.pos == Pos.pg && pas >= out) return const Say('プレーメーカー', 'Playmaker');
  if (def >= 2 && out >= 3) return const Say('3&D', '3&D');
  if (ath >= 4 && ins >= out - 2) return const Say('スラッシャー', 'Slasher');
  if (out >= 6) return const Say('シューター', 'Shooter');
  if (def >= 3) return const Say('ディフェンダー', 'Defender');
  return p.pos == Pos.sf ? const Say('ツーウェイ', 'Two-Way Wing') : const Say('スコアラー', 'Scorer');
}

/// 特性のバッジ。能力の値が高いほど、銅・銀・金・殿堂と上がる。
const _badgeNameSays = {
  Attr.outside: Say('シューター', 'Sharpshooter'),
  Attr.inside: Say('フィニッシャー', 'Finisher'),
  Attr.passing: Say('司令塔', 'Floor General'),
  Attr.rebound: Say('リバウンダー', 'Rebounder'),
  Attr.defense: Say('鉄壁', 'Lockdown'),
  Attr.athletic: Say('身体能力', 'Athlete'),
};

Map<Attr, String> get badgeNames => {for (final e in _badgeNameSays.entries) e.key: e.value.t};

const _badgeTierSays = [Say('銅', 'Bronze'), Say('銀', 'Silver'), Say('金', 'Gold'), Say('殿堂', 'Hall of Fame')];

List<String> get badgeTiers => [for (final x in _badgeTierSays) x.t];

/// バッジの試合での効き(段階ごとに強くなる)。
const _badgeEffectSays = {
  Attr.outside: Say('3ポイントが入りやすい(段階ごとに+0.4%)', 'Better 3-point shooting (+0.4% per tier)'),
  Attr.inside: Say('ゴール下のシュートが入りやすい(段階ごとに+0.4%)', 'Better shooting at the rim (+0.4% per tier)'),
  Attr.passing: Say('コートにいるとチームのミスが減り、アシストを集める', 'Fewer team turnovers and more assists while on the floor'),
  Attr.rebound: Say('リバウンドを取りやすい(段階ごとに+8%)', 'Better rebounding (+8% per tier)'),
  Attr.defense: Say('コートにいると相手のシュートが入りにくい', 'Opponents shoot worse while he is on the floor'),
  Attr.athletic: Say('ゴール下でファウルをもらいやすい', 'Draws more fouls at the rim'),
};

Map<Attr, String> get badgeEffects => {for (final e in _badgeEffectSays.entries) e.key: e.value.t};

/// 能力 [a] のバッジの段階(-1 は無し、0 銅・1 銀・2 金・3 殿堂)。
int badgeTierOf(Player p, Attr a) {
  final v = p.attr(a);
  return v >= 96
      ? 3
      : v >= 90
          ? 2
          : v >= 84
              ? 1
              : v >= 78
                  ? 0
                  : -1;
}

/// 選手の持つバッジ(名前と段階0〜3)。段階の高い順。
List<(String, int)> badgesOf(Player p) {
  final out = <(String, int)>[];
  for (final a in Attr.values) {
    final tier = badgeTierOf(p, a);
    if (tier >= 0) out.add((_badgeNameSays[a]!.t, tier));
  }
  out.sort((x, y) => y.$2.compareTo(x.$2));
  return out;
}

/// 画面に見せる力の数字(2K のような幅: 控えは70前後、主力は80台、スターは90台)。
/// 試合や年俸の計算は、もとの数字([Player.ovr] など)で行う。
int shown(int v) => (39 + v * 0.62).round().clamp(40, 99);

/// 細かい能力(2026-11-14 から試合でも使う: 3ポイント・レイアップ/ゴール下/ダンク・フリースロー・ファウルのもらいやすさ・
/// ボール運び・ターンオーバーの少なさ・パスの正確さ/視野・攻め/守りのリバウンド・ボックスアウト・スティール・ブロック・外/中の守り・スタミナ。
/// ほかの項目は画面に見せるだけ)。
/// [tweak] はポジションごとのずれ(PG・SG・SF・PF・C の順)。
class SubRating {
  const SubRating(this._label, this.attr, this.tweak);
  final Say _label;
  String get label => _label.t;

  /// 試合の計算が引く日本語の鍵(言語によらない)。
  String get key => _label.ja;
  String get en => _label.en;
  final Attr attr;
  final List<int> tweak;
}

const subRatings = <SubRating>[
  SubRating(Say('3ポイント', '3-pt shooting'), Attr.outside, [2, 3, 0, -2, -6]),
  SubRating(Say('ミドルレンジ', 'Mid-range'), Attr.outside, [0, 2, 1, 0, -3]),
  SubRating(Say('フリースロー', 'Free throws'), Attr.outside, [3, 3, 0, -2, -6]),
  SubRating(Say('シュートの安定', 'Shot consistency'), Attr.outside, [0, 0, 0, 0, 0]),
  SubRating(Say('レイアップ', 'Layups'), Attr.inside, [2, 1, 1, -1, -3]),
  SubRating(Say('ダンク', 'Dunks'), Attr.inside, [-10, -5, 0, 4, 6]),
  SubRating(Say('ポストの技', 'Post moves'), Attr.inside, [-8, -5, 0, 4, 6]),
  SubRating(Say('ゴール下', 'Close shots'), Attr.inside, [-4, -2, 0, 3, 5]),
  SubRating(Say('パスの正確さ', 'Pass accuracy'), Attr.passing, [2, 0, 0, 0, -2]),
  SubRating(Say('ボール運び', 'Ball handling'), Attr.passing, [4, 2, 0, -6, -10]),
  SubRating(Say('ドリブルの速さ', 'Dribble speed'), Attr.passing, [4, 2, 0, -5, -9]),
  SubRating(Say('視野', 'Court vision'), Attr.passing, [2, 0, 0, 0, 0]),
  SubRating(Say('攻めのリバウンド', 'Off. rebounding'), Attr.rebound, [-3, -2, 0, 2, 3]),
  SubRating(Say('守りのリバウンド', 'Def. rebounding'), Attr.rebound, [-2, -1, 0, 2, 4]),
  SubRating(Say('外の守り', 'Perimeter D'), Attr.defense, [4, 3, 2, -3, -8]),
  SubRating(Say('中の守り', 'Interior D'), Attr.defense, [-8, -5, 0, 4, 8]),
  SubRating(Say('スティール', 'Steals'), Attr.defense, [4, 3, 1, -2, -5]),
  SubRating(Say('ブロック', 'Blocks'), Attr.defense, [-10, -6, 0, 5, 9]),
  SubRating(Say('守りの判断', 'Defensive IQ'), Attr.defense, [0, 0, 0, 0, 0]),
  SubRating(Say('スピード', 'Speed'), Attr.athletic, [5, 3, 0, -4, -8]),
  SubRating(Say('加速', 'Acceleration'), Attr.athletic, [5, 3, 0, -4, -7]),
  SubRating(Say('跳躍', 'Vertical'), Attr.athletic, [0, 1, 1, 0, -1]),
  SubRating(Say('力強さ', 'Strength'), Attr.athletic, [-8, -5, 0, 5, 9]),
  SubRating(Say('スタミナ', 'Stamina'), Attr.athletic, [2, 1, 0, -1, -2]),
  // 2026-11-12: 35項目にそろえるための追加(見せる数字だけ。試合の強さは6つの能力から)
  SubRating(Say('キャッチ&シュート', 'Catch & shoot'), Attr.outside, [2, 2, 1, -1, -4]),
  SubRating(Say('ドリブルからのシュート', 'Pull-up shooting'), Attr.outside, [3, 2, 0, -3, -6]),
  SubRating(Say('フィンガーロール', 'Finger rolls'), Attr.inside, [1, 1, 0, 0, -1]),
  SubRating(Say('ファウルのもらいやすさ', 'Drawing fouls'), Attr.inside, [2, 2, 0, 1, 2]),
  SubRating(Say('ターンオーバーの少なさ', 'Ball security'), Attr.passing, [3, 2, 0, -2, -5]),
  SubRating(Say('セカンドチャンス', 'Second chances'), Attr.rebound, [-3, -1, 0, 2, 4]),
  SubRating(Say('ボックスアウト', 'Boxing out'), Attr.rebound, [-5, -3, 0, 3, 6]),
  SubRating(Say('ポストでの守り', 'Post defense'), Attr.defense, [-9, -6, 0, 5, 9]),
  SubRating(Say('ピック&ロールの守り', 'Pick-and-roll D'), Attr.defense, [0, 1, 1, 0, -1]),
  SubRating(Say('ヘルプの守り', 'Help defense'), Attr.defense, [-4, -2, 0, 3, 5]),
  SubRating(Say('ハッスル', 'Hustle'), Attr.athletic, [1, 1, 1, 1, 1]),
];

/// 細かい能力の値(画面に見せる数字)。選手ごとに id から決まる揺らぎが付く。
int subRating(Player p, SubRating s) => shown(subRatingRaw(p, s));

/// 細かい能力のもとの数字(25〜99。試合の計算に使う)。
int subRatingRaw(Player p, SubRating s) {
  final i = subRatings.indexOf(s);
  final x = ((p.id * 2654435761 + i * 40503) & 0xFFFFFFFF) >> 13;
  final noise = x % 11 - 5;
  return (p.attr(s.attr) + s.tweak[p.pos.index] + noise).clamp(25, 99);
}

/// 試合の計算に使う細かい能力(`game_sim.dart`)。
final simSubRatings = {
  for (final s in subRatings)
    if (_simKeys.contains(s.en)) ...[s.key, s.en],
};

/// 試合の計算に使う項目(英語名で持つ。日本語は [SubRating.key])。
const _simKeys = {
  '3-pt shooting', 'Layups', 'Close shots', 'Dunks', 'Free throws', 'Drawing fouls', 'Ball security', 'Steals', 'Perimeter D', 'Interior D', 'Stamina', 'Ball handling', 'Blocks', 'Off. rebounding', 'Def. rebounding', 'Boxing out', 'Pass accuracy', 'Court vision'
};

/// 名前から細かい能力を引く(英語名で。言語によらない)。
final subRatingByLabel = {for (final s in subRatings) s.en: s};

/// 身長(cm)・体重(kg)・ウイングスパン(cm)。ポジションと id から決まる。
(int, int, int) physicalOf(Player p) {
  const base = {Pos.pg: 187, Pos.sg: 193, Pos.sf: 201, Pos.pf: 206, Pos.c: 211};
  final x = (p.id * 2246822519) & 0xFFFFFFFF;
  final h = p.made?.height ?? base[p.pos]! + (x % 9) - 3;
  final w = (h - 100) + ((x >> 8) % 14) - 4;
  final span = h + ((x >> 16) % 13) - 2;
  return (h, w, span);
}

/// 伸びきったときの見込みの数字(5刻みの幅)。
(int, int) potentialRange(Player p) {
  final v = shown(p.pot);
  final lo = v ~/ 5 * 5;
  return (lo, (lo + 5).clamp(0, 99));
}
