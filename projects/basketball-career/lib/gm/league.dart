import 'dart:math' as math;

import '../l10n/lang.dart';
import 'game_sim.dart';
import 'names.dart';
import 'personality.dart';
import 'player.dart';
import 'policy.dart';
import 'rng.dart';

/// チームの決まり。都市は実在、愛称は架空(実在のプロのチームの愛称は使わない)。[color] は絵の色の名前。
class TeamDef {
  const TeamDef(this.cityJa, this.nickJa, this.east, this.color, this.cityEn, this.nickEn);
  final String cityJa, nickJa, cityEn, nickEn;

  /// 今の言語の都市と愛称。
  String get city => tr(cityJa, cityEn);
  String get nick => tr(nickJa, nickEn);

  /// 東地区か(でなければ西地区)。
  final bool east;
  final String color;

  /// 短い呼び名。同じ都市に2チームあるときは愛称も付ける。
  /// ロサンゼルスは表で切れないよう「LA」と縮める(LAスクーナーズ)。
  String get short {
    if (teamDefs.where((d) => d.cityJa == cityJa).length <= 1) return city;
    final head = cityJa == _laJa.ja ? tr('LA', 'LA ') : tr('$city・', '$city ');
    return '$head$nick';
  }
}

const _laJa = Say('ロサンゼルス', 'Los Angeles');

/// 30チームのリーグ。都市・地区・色は NBA にそろえ、愛称は元のチームを思わせる題材の別の言葉にする
/// (実在の愛称はそのまま使わない。商標と審査 5.2)。0 が自分のチーム。
const teamDefs = <TeamDef>[
  TeamDef('シャーロット', 'スティンガーズ', true, 'teal', 'Charlotte', 'Stingers'),
  TeamDef('アトランタ', 'カイツ', true, 'red', 'Atlanta', 'Kites'),
  TeamDef('ボストン', 'シャムロックス', true, 'green', 'Boston', 'Shamrocks'),
  TeamDef('ブルックリン', 'ブリッジズ', true, 'navy', 'Brooklyn', 'Bridges'),
  TeamDef('シカゴ', 'バイソンズ', true, 'red', 'Chicago', 'Bison'),
  TeamDef('クリーブランド', 'ナイツ', true, 'purple', 'Cleveland', 'Knights'),
  TeamDef('デトロイト', 'モーターズ', true, 'blue', 'Detroit', 'Motors'),
  TeamDef('インディアナ', 'スピードスターズ', true, 'yellow', 'Indiana', 'Speedsters'),
  TeamDef('マイアミ', 'ブレイズ', true, 'red', 'Miami', 'Blaze'),
  TeamDef('ミルウォーキー', 'スタッグス', true, 'lime', 'Milwaukee', 'Stags'),
  TeamDef('ニューヨーク', 'エンパイアズ', true, 'orange', 'New York', 'Empires'),
  TeamDef('オーランド', 'スペルズ', true, 'blue', 'Orlando', 'Spells'),
  TeamDef('フィラデルフィア', 'ファウンダーズ', true, 'blue', 'Philadelphia', 'Founders'),
  TeamDef('トロント', 'ダイノス', true, 'purple', 'Toronto', 'Dinos'),
  TeamDef('ワシントン', 'ソーサラーズ', true, 'navy', 'Washington', 'Sorcerers'),
  TeamDef('ダラス', 'アウトローズ', false, 'sky', 'Dallas', 'Outlaws'),
  TeamDef('デンバー', 'プロスペクターズ', false, 'yellow', 'Denver', 'Prospectors'),
  TeamDef('サンフランシスコ', 'センチネルズ', false, 'yellow', 'San Francisco', 'Sentinels'),
  TeamDef('ヒューストン', 'オービッツ', false, 'red', 'Houston', 'Orbits'),
  TeamDef('ロサンゼルス', 'スクーナーズ', false, 'blue', 'Los Angeles', 'Schooners'),
  TeamDef('ロサンゼルス', 'ショータイム', false, 'purple', 'Los Angeles', 'Showtime'),
  TeamDef('メンフィス', 'コディアックス', false, 'sky', 'Memphis', 'Kodiaks'),
  TeamDef('ミネソタ', 'ハウラーズ', false, 'green', 'Minnesota', 'Howlers'),
  TeamDef('ニューオーリンズ', 'ヘロンズ', false, 'navy', 'New Orleans', 'Herons'),
  TeamDef('オクラホマシティ', 'トルネードズ', false, 'sky', 'Oklahoma City', 'Tornadoes'),
  TeamDef('フェニックス', 'フレアーズ', false, 'orange', 'Phoenix', 'Flares'),
  TeamDef('ポートランド', 'パスファインダーズ', false, 'red', 'Portland', 'Pathfinders'),
  TeamDef('サクラメント', 'クラウンズ', false, 'purple', 'Sacramento', 'Crowns'),
  TeamDef('サンアントニオ', 'ラングラーズ', false, 'navy', 'San Antonio', 'Wranglers'),
  TeamDef('ユタ', 'リズムズ', false, 'lime', 'Utah', 'Rhythms'),
];

/// 市場の大きさ([teamDefs] と同じ順)。スポンサーとグッズの収入に掛かる(平均はほぼ1)。
const marketSizes = <double>[
  0.8, 1.1, 1.2, 1.3, 1.3, 0.85, 0.9, 0.75, 1.1, 0.7, 1.5, 0.85, 1.1, 1.1, 1.0,
  1.2, 0.95, 1.35, 1.2, 1.5, 1.4, 0.7, 0.85, 0.75, 0.7, 1.0, 0.85, 0.75, 0.85, 0.75,
];

/// 1シーズンは82試合。4つの区切り(20・21・20・21試合)で進める。
const blockSizes = [20, 21, 20, 21];
const blocksPerSeason = 4;
const gamesPerSeason = 82;

/// [block] 番目の区切りが始まる節(0始まり)。
int blockStart(int block) => blockSizes.take(block).fold(0, (s, n) => s + n);

/// トレードの締め切り(この区切りまで終えたら、シーズン中のトレードはできない)。41試合目のあと。
const tradeDeadlineBlock = 2;

/// 地区ごとに、プレーオフへそのまま進む数と、プレーインに出る数(7〜10位)。
const directSeeds = 6;
const playInSeeds = 10;

/// スタッフ(コーチ陣)。段階が上がるほど効くが、給料も高い。保存は番号なので、足すときは後ろに。
enum Staff {
  coach(Say('ヘッドコーチ', 'Head coach'), Say('試合の采配(チームの強さ)', 'Game strategy (team strength)')),
  trainer(Say('トレーナー', 'Trainer'), Say('けがの少なさ・治りの早さ', 'Fewer injuries, faster recovery')),
  scout(Say('スカウト', 'Scout'), Say('ドラフトで送れるスカウトの数と、調べた見立ての細かさ', 'Number of scouts for the draft and how precise their reports are')),
  development(Say('育成コーチ', 'Development coach'), Say('若手の伸び・練習の重点', 'Young player growth and practice focus'));

  const Staff(this._label, this._effect);
  final Say _label, _effect;
  String get label => _label.t;
  String get effect => _effect.t;
}

/// スタッフの段階ごとの1シーズンの給料(10万ドル)。名前のあるコーチを雇っていないチームの分。
const staffCosts = [10, 30, 60];

/// 名前と力のあるコーチ(自分のチームだけが雇う。ほかのチームは段階だけ)。
class Coach {
  const Coach({required String name, required this.role, required this.rating}) : nameJa = name;

  /// 保存している名前(日本語)。得意な方針はこちらから決める(言語で変えない)。
  final String nameJa;

  /// 今の言語で見せる名前。
  String get name => localName(nameJa);
  final Staff role;

  /// 力(40〜99)。80以上が一流、65以上が良い。
  final int rating;

  int get level => rating >= 80
      ? 3
      : rating >= 65
          ? 2
          : 1;

  /// 1シーズンの給料(10万ドル)。力が高いほど、ぐっと高くなる。
  int get salary => math.max(5, ((rating - 45) * (rating - 45) / 30).round());

  Map<String, dynamic> toJson() => {'n': nameJa, 'r': role.index, 'v': rating};
  static Coach fromJson(Map<String, dynamic> j) => Coach(
        name: j['n'] as String,
        role: Staff.values[((j['r'] as int?) ?? 0).clamp(0, Staff.values.length - 1)],
        rating: ((j['v'] as int?) ?? 65).clamp(40, 99),
      );
}

/// 1試合の出場時間の合計(5人×48分)と、1人の上限。[fatigueLine] を超えると疲れる。
const totalMinutes = 240;
const maxMinutes = 44;
const fatigueLine = 36;

/// シーズンの疲れ([Player.wear])。この線から上で「疲れ」と出し、休ませる設定の選手はこの線で1試合休む。
const wearRestLine = 50;

/// 疲れがこの線を超えると、シュートが入りにくくなる(ふつうの出場時間では届かない)。
const wearSlumpLine = 70;

/// 疲れによる、けがの起きやすさの倍率(疲れ0で0.6倍、50で1.0倍、100で1.4倍)。
double wearInjury(Player p) => 0.6 + p.wear / 100 * 0.8;

/// 疲れによる、シュートの入る見込みの下がり(線を超えた分。100で-6%)。
double wearSlump(Player p) => p.wear <= wearSlumpLine ? 0 : (p.wear - wearSlumpLine) * 0.002;

/// 1試合のあとの疲れ([order] は試合のときの並び、[mins] はその順の出場時間)。出た分だけたまり(31歳から年ごとに5%ずつ多く)、毎試合1割抜ける。出なかった試合は4分の1抜ける。
/// 乱数は使わない。
void updateWear(List<Player> order, List<int> mins) {
  for (var i = 0; i < order.length && i < mins.length; i++) {
    final p = order[i];
    final m = mins[i];
    final age = 1 + math.max(0, p.age - 30) * 0.05;
    p.wear = (m <= 0 ? p.wear * 0.75 : p.wear * 0.9 + m * 0.16 * age).round().clamp(0, 100);
  }
}

/// チームの考え方。トレードで欲しがるものが変わる。
enum TeamMode {
  contend(Say('優勝を狙う', 'Win-now'), Say('今すぐ勝てる選手が欲しい', 'Wants players who can win right now')),
  balanced(Say('上を目指す', 'Rising'), Say('力と年俸の釣り合う選手が欲しい', 'Wants players whose rating matches their salary')),
  rebuild(Say('立て直し中', 'Rebuilding'), Say('若手とドラフトの指名権が欲しい', 'Wants young players and draft picks')),
  cutCost(Say('年俸を減らしたい', 'Cost-cutting'), Say('年俸の軽い選手か、契約の短い選手が欲しい', 'Wants cheap players or short contracts'));

  const TeamMode(this._label, this._wants);
  final Say _label, _wants;
  String get label => _label.t;
  String get wants => _wants.t;
}

class Team {
  Team({required this.index, required this.roster, this.wins = 0, this.losses = 0, this.mode = TeamMode.balanced, this.deadCap = 0, List<int>? rotation, List<int>? staff, List<Player>? twoWay})
      : rotation = rotation ?? [],
        twoWay = twoWay ?? [],
        staff = staff ?? [2, 2, 2, 2];

  final int index;
  final List<Player> roster;

  /// 2ウェイ契約の選手(自分のチームだけ。登録の15人と年俸の合計に数えず、試合には出ない)。
  final List<Player> twoWay;
  int wins;
  int losses;
  TeamMode mode;

  /// 放出した選手の、今シーズン分の年俸(今季の合計に数える)。
  int deadCap;

  /// 放した選手の年俸のうち、来季以降に残る分(先頭が来季。放した選手の契約の残りと、ストレッチで延ばした分)。
  List<int> deadLater = [];

  /// スタッフの段階(1〜3)。[Staff] の順(コーチ・トレーナー・スカウト)。
  List<int> staff;

  /// 練習の強さ(0: 軽め、1: ふつう、2: きつい)。自分のチームだけが変える。
  int training = 1;

  /// 雇っているコーチ(自分のチームだけ)。いない役は [staff] の段階で数える。
  List<Coach> coaches = [];

  Coach? coachOf(Staff s) => coaches.where((c) => c.role == s).firstOrNull;

  int staffLevel(Staff s) => coachOf(s)?.level ?? (s.index < staff.length ? staff[s.index] : 2).clamp(1, 3);

  /// スタッフに払う1シーズンの給料(10万ドル)。
  int get staffCost => [for (final s in Staff.values) coachOf(s)?.salary ?? staffCosts[staffLevel(s) - 1]].fold(0, (a, b) => a + b);

  /// ヘッドコーチの采配で足される強さ。名前のあるコーチは力から、ほかは段階から。
  double get coachBonus {
    final c = coachOf(Staff.coach);
    if (c != null) return (c.rating - 70) * 0.03;
    return const [-0.4, 0.0, 0.4][staffLevel(Staff.coach) - 1];
  }

  /// 選手ごとの出場時間(選手の id → 分)。空なら出場の順で自動([minutesByOrder])。
  Map<int, int> minutes = {};

  /// 1試合の出場時間([order] の順)。決めた時間の合計が足りない(けが・移籍)ときは上から足し、多いときは下から削る。
  List<int> playMinutes() {
    final o = order;
    // 自動のときも、出られる選手が少ない(けが人が多い)と時間が余るので、上から足して240分にする
    final m = minutes.isEmpty
        ? [for (var i = 0; i < o.length; i++) i < minutesByOrder.length && o[i].injured == 0 ? minutesByOrder[i] : 0]
        // 表に無い選手(後から来た・決めたときけがだった)は、自動の時間から始める(多すぎる分は下から削る)
        : [
            for (var i = 0; i < o.length; i++)
              o[i].injured == 0 ? (minutes[o[i].id] ?? (i < minutesByOrder.length ? minutesByOrder[i] : 0)).clamp(0, maxMinutes) : 0,
          ];
    var total = m.fold(0, (a, b) => a + b);
    for (var i = 0; i < m.length && total < totalMinutes; i++) {
      if (o[i].injured > 0) continue;
      final add = math.min(totalMinutes - total, maxMinutes - m[i]);
      if (add > 0) {
        m[i] += add;
        total += add;
      }
    }
    for (var i = m.length - 1; i >= 0 && total > totalMinutes; i--) {
      final cut = math.min(total - totalMinutes, m[i]);
      m[i] -= cut;
      total -= cut;
    }
    return m;
  }

  /// 出場時間を決めたときの強さの差。時間で重みを付けた力を、自動の時間のときと比べる。
  /// [fatigueLine] を超えた分は、1分ごとに力が0.8落ちたものとして数える。
  double get minutesEffect {
    if (minutes.isEmpty) return 0;
    final o = order.where((p) => p.injured == 0).toList();
    final m = playMinutes();
    double avg(int Function(int) at) {
      var s = 0.0;
      for (var i = 0; i < o.length; i++) {
        final mm = at(i);
        s += (o[i].ovr - math.max(0, mm - fatigueLine) * 0.8) * mm;
      }
      return s / totalMinutes;
    }

    return avg((i) => m[i]) - avg((i) => i < minutesByOrder.length ? minutesByOrder[i] : 0);
  }

  /// 今季のチームの得点の合計(レギュラーシーズンだけ)。
  int pointsFor = 0;

  /// 今季の1試合あたりの得点。
  double get ppg => wins + losses == 0 ? 0 : pointsFor / (wins + losses);

  /// けがをしていない選手。
  List<Player> get healthy => [for (final p in roster) if (p.injured == 0) p];

  /// 連勝(+)・連敗(-)。
  int streak = 0;

  /// 先発と控えの順(選手の id)。空なら自動(力の高い順に、ガードとビッグを先発に入れる)。
  List<int> rotation;

  /// 出場の順(先発5人、控えの順)。[rotation] にいない選手は自動の順で後ろに付く。
  /// けがの選手は出られないので、いちばん後ろに回す。
  List<Player> get order {
    final auto = lineup(healthy);
    final hurt = [for (final p in roster) if (p.injured > 0) p];
    if (rotation.isEmpty) return [...auto, ...hurt];
    final byId = {for (final p in healthy) p.id: p};
    final fixed = [for (final id in rotation) if (byId[id] != null) byId[id]!];
    return [...fixed, ...auto.where((p) => !fixed.contains(p)), ...hurt];
  }

  TeamDef get def => teamDefs[index];
  String get city => def.city;
  String get nick => def.nick;
  String get name => tr('$city・$nick', '$city $nick');
  bool get east => def.east;

  int get payroll => roster.fold(0, (s, p) => s + p.salary) + deadCap;
  int get capRoom => salaryCap - payroll;

  /// 選手どうしの相性(0〜100、50がふつう)。自分のチームだけ動く。強さに最大 ±1.5。
  int chem = 50;

  /// 上がる方は最大 +0.2、下がる方は最大 -1.5(強いチームが強くなりすぎない。測ると +0.4 でも強いチームの優勝が増えすぎた)。
  double get chemEffect => chem >= 50 ? ((chem - 50) / 50 * 0.2).clamp(0.0, 0.2) : ((chem - 50) / 50 * 1.5).clamp(-1.5, 0.0);

  /// チームの方針(軸ごとに 0・1・2。1 が「ふつう」)。自分のチームだけ変えられる。
  List<int> policy = defaultPolicy();

  /// 方針を変えずに続けた慣れで足す強さ(自分のチームだけ。保存しない。キャリアが入れる。B-2)。
  double familiar = 0;

  /// 方針が強さに足す値(全部「ふつう」なら0)。
  double get policyEffect {
    if (policy.every((c) => c == 1)) return 0;
    final top = [...healthy]..sort((a, b) => b.ovr.compareTo(a.ovr));
    return policyBonus(top, policy, coachOf(Staff.coach));
  }

  double get winPct => wins + losses == 0 ? 0 : wins / (wins + losses);

  /// チームの強さ。力の高い順に9人を重み付きで平均し、ガードとビッグがいなければ下げる。
  /// 自分で順を決めたときは、その順で数える(力の低い選手を先発にすると弱くなる)。
  double get strength =>
      (rotation.isEmpty && minutes.isEmpty ? teamStrength(healthy) : orderStrength(order.where((p) => p.injured == 0).toList())) + minutesEffect + coachBonus + policyEffect + chemEffect + familiar;

  Map<String, dynamic> toJson() => {
        'i': index,
        'r': [for (final p in roster) p.toJson()],
        'w': wins,
        'l': losses,
        'm': mode.index,
        if (deadCap != 0) 'dc': deadCap,
        if (deadLater.isNotEmpty) 'dl': deadLater,
        if (policy.any((c) => c != 1)) 'po': policy,
        if (chem != 50) 'ch': chem,
        if (rotation.isNotEmpty) 'ro': rotation,
        'sf': staff,
        if (twoWay.isNotEmpty) 'tw': [for (final p in twoWay) p.toJson()],
        if (streak != 0) 'sk': streak,
        if (pointsFor != 0) 'pf': pointsFor,
        if (training != 1) 'tr': training,
        if (coaches.isNotEmpty) 'co': [for (final c in coaches) c.toJson()],
        if (minutes.isNotEmpty) 'mn': [for (final e in minutes.entries) [e.key, e.value]],
      };

  static Team fromJson(Map<String, dynamic> j) => _fromJson(j)
    ..streak = (j['sk'] as int?) ?? 0
    ..pointsFor = (j['pf'] as int?) ?? 0
    ..training = ((j['tr'] as int?) ?? 1).clamp(0, 2)
    ..chem = ((j['ch'] as int?) ?? 50).clamp(0, 100)
    ..policy = [for (var i = 0; i < PolicyAxis.values.length; i++) i < ((j['po'] as List?)?.length ?? 0) ? ((j['po'] as List)[i] as int).clamp(0, 2) : 1]
    ..deadLater = [for (final x in (j['dl'] as List? ?? const [])) x as int]
    ..coaches = [for (final c in (j['co'] as List? ?? const [])) Coach.fromJson(Map<String, dynamic>.from(c as Map))]
    ..minutes = {
      for (final e in (j['mn'] as List? ?? const []))
        if (e is List && e.length == 2) e[0] as int: (e[1] as int).clamp(0, maxMinutes),
    };

  static Team _fromJson(Map<String, dynamic> j) => Team(
        index: j['i'] as int,
        roster: [for (final p in j['r'] as List) Player.fromJson(Map<String, dynamic>.from(p as Map))],
        wins: j['w'] as int,
        losses: j['l'] as int,
        mode: TeamMode.values[((j['m'] as int?) ?? 1).clamp(0, TeamMode.values.length - 1)],
        deadCap: (j['dc'] as int?) ?? 0,
        twoWay: [for (final p in (j['tw'] as List? ?? const [])) Player.fromJson(Map<String, dynamic>.from(p as Map))],
        rotation: [for (final x in (j['ro'] as List? ?? const [])) x as int],
        // 前の版の保存は3役(育成コーチが無い)。足りない役はふつう
        staff: j['sf'] is List && (j['sf'] as List).isNotEmpty
            ? [for (var i = 0; i < Staff.values.length; i++) i < (j['sf'] as List).length ? ((j['sf'] as List)[i] as int).clamp(1, 3) : 2]
            : null,
      );
}

/// 首位とのゲーム差。
double gamesBehind(Team leader, Team t) => ((leader.wins - t.wins) + (t.losses - leader.losses)) / 2;

String streakLabel(int s) => s == 0 ? '-' : s > 0 ? tr('$s連勝', 'W$s') : tr('${-s}連敗', 'L${-s}');

/// 勝ち数の見せ方。
String record(Team t) => tr('${t.wins}勝${t.losses}敗', '${t.wins}-${t.losses}');

const _weights = [1.0, 1.0, 0.95, 0.9, 0.85, 0.6, 0.45, 0.35, 0.2];

double teamStrength(List<Player> roster) {
  final sorted = [...roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
  var sum = 0.0, wsum = 0.0;
  for (var i = 0; i < _weights.length; i++) {
    final o = i < sorted.length ? sorted[i].ovr : 38;
    sum += o * _weights[i];
    wsum += _weights[i];
  }
  return sum / wsum - positionPenalty(lineup(roster).take(5).toList());
}

/// ポジションの離れ方(PG・SG・SF・PF・C の並びで、いくつ離れているか)ごとの、強さの引き。
const _offPosition = [0.0, 0.5, 1.5, 2.5, 3.5];

/// 先発の5人を5つのポジションに当てはめたときの、強さの引き(いちばん合う当てはめで数える)。
/// ガードが1人もいない・ビッグが1人もいないと大きく下がる。
double positionPenalty(List<Player> five) {
  if (five.isEmpty) return 0;
  var best = 1e9;
  void go(int k, List<int> used, double acc) {
    if (acc >= best) return;
    if (k == five.length) {
      best = acc;
      return;
    }
    for (var s = 0; s < Pos.values.length; s++) {
      if (used.contains(s)) continue;
      go(k + 1, [...used, s], acc + _offPosition[(five[k].pos.index - s).abs()]);
    }
  }

  go(0, const [], 0);
  return best;
}

/// 先発の5人を、PG・SG・SF・PF・C の順に並べる(いちばん合う当てはめで)。画面で見せる用。
List<(Pos, Player)> bySlot(List<Player> five) {
  var best = 1e9;
  var bestPerm = <int>[];
  void go(int k, List<int> used, double acc) {
    if (acc >= best) return;
    if (k == five.length) {
      best = acc;
      bestPerm = used;
      return;
    }
    for (var s = 0; s < Pos.values.length; s++) {
      if (used.contains(s)) continue;
      go(k + 1, [...used, s], acc + _offPosition[(five[k].pos.index - s).abs()]);
    }
  }

  go(0, const [], 0);
  final out = [for (var k = 0; k < five.length; k++) (Pos.values[bestPerm[k]], five[k])]..sort((a, b) => a.$1.index.compareTo(b.$1.index));
  return out;
}

/// 決めた順のままの強さ(上から重みを付ける)。先発にガードとビッグがいなければ下げる。
double orderStrength(List<Player> order) {
  var sum = 0.0, wsum = 0.0;
  for (var i = 0; i < _weights.length; i++) {
    final o = i < order.length ? order[i].ovr : 38;
    sum += o * _weights[i];
    wsum += _weights[i];
  }
  return sum / wsum - positionPenalty(order.take(5).toList());
}

/// 先発の5人(ポジションが偏らないように選ぶ)と、控え。
List<Player> lineup(List<Player> roster) {
  final sorted = [...roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
  // 5つのポジションの枠に、力からポジションの離れ方の引きを引いた値の高い組から順に入れる。
  // 本来のポジションの選手を優先するが、ずっと力の高い選手なら隣のポジションでも先発にする
  final cands = sorted.take(10).toList();
  final pairs = [
    for (final p in cands)
      for (var s = 0; s < Pos.values.length; s++) (p, s, p.ovr - const [0, 6, 14, 20, 26][(p.pos.index - s).abs()]),
  ]..sort((a, b) => b.$3.compareTo(a.$3));
  final starters = <Player>[];
  final filled = <int>{};
  for (final (p, s, _) in pairs) {
    if (starters.length >= 5) break;
    if (filled.contains(s) || starters.contains(p)) continue;
    starters.add(p);
    filled.add(s);
  }
  // 出場時間は上から長いので、先発の中は力の高い順
  starters.sort((a, b) => b.ovr.compareTo(a.ovr));
  return [...starters, ...sorted.where((p) => !starters.contains(p))];
}

/// 1試合の結果。
/// ボックススコアの1行(自分のチームの試合だけ残す)。
class BoxLine {
  const BoxLine(this.nameJa, this.pos, this.min, this.pts, this.reb, this.ast,
      {this.fgm = 0, this.fga = 0, this.tpm = 0, this.tpa = 0, this.ftm = 0, this.fta = 0, this.stl = 0, this.blk = 0, this.tov = 0, this.pm = 0});
  /// 保存している名前(日本語)。
  final String nameJa;

  /// 今の言語で見せる名前。
  String get name => localName(nameJa);
  final String pos;
  final int min, pts, reb, ast;
  final int fgm, fga, tpm, tpa, ftm, fta, stl, blk, tov;

  /// 出ているあいだの点差(プラスマイナス)。
  final int pm;

  /// 試合の働き(ゲームスコア。点・シュート・リバウンド・アシスト・スティール・ブロック・ミスから)。試合の最優秀選手を選ぶのに使う。
  double get gameScore => pts + 0.4 * fgm - 0.7 * fga - 0.4 * (fta - ftm) + 0.5 * reb + stl + 0.7 * ast + 0.7 * blk - tov;

  List<Object> toJson() => [nameJa, pos, min, pts, reb, ast, fgm, fga, tpm, tpa, ftm, fta, stl, blk, tov, pm];
  static BoxLine fromJson(List j) {
    // 前の版の保存は6つだけ
    int at(int i) => i < j.length ? j[i] as int : 0;
    return BoxLine(j[0] as String, j[1] as String, at(2), at(3), at(4), at(5),
        fgm: at(6), fga: at(7), tpm: at(8), tpa: at(9), ftm: at(10), fta: at(11), stl: at(12), blk: at(13), tov: at(14), pm: at(15));
  }
}

/// 点から、シュートの内訳(成功と試投)を決める。点の合計は変えない。外のシュートが高いほど3ポイントが多く、よく入る。
({int fgm, int fga, int tpm, int tpa, int ftm, int fta}) shootingOf(Player p, int pts, Rng r) {
  final out = p.attr(Attr.outside), ins = p.attr(Attr.inside);
  final share3 = ((out - 55) / 90 + (p.pos.guard ? 0.12 : p.pos == Pos.c ? -0.15 : 0)).clamp(0.0, 0.42);
  var tpm = (pts * share3 / 3 * (0.7 + r.nextInt(60) / 100)).round();
  tpm = math.min(tpm, pts ~/ 3);
  final ftShare = (0.12 + (ins - 60) / 400).clamp(0.06, 0.25);
  var ftm = math.min((pts * ftShare * (0.6 + r.nextInt(80) / 100)).round(), pts - 3 * tpm);
  var rest = pts - 3 * tpm - ftm;
  if (rest.isOdd) {
    ftm++;
    rest--;
  }
  final twom = rest ~/ 2;
  final p2 = (0.46 + (ins - 70) / 250).clamp(0.38, 0.62);
  final p3 = (0.34 + (out - 70) / 250).clamp(0.22, 0.45);
  final pft = (0.74 + (out - 70) / 200).clamp(0.5, 0.92);
  final twoA = twom == 0 ? r.nextInt(3) : math.max(twom, (twom / p2 * (0.9 + r.nextInt(20) / 100)).round());
  final tpa = tpm == 0 ? (share3 > 0.1 ? r.nextInt(3) : 0) : math.max(tpm, (tpm / p3 * (0.9 + r.nextInt(20) / 100)).round());
  final fta = ftm == 0 ? 0 : math.max(ftm, (ftm / pft).round());
  return (fgm: twom + tpm, fga: twoA + tpa, tpm: tpm, tpa: tpa, ftm: ftm, fta: fta);
}

/// 試合の点を4つのクォーターに分ける(合計は変えない)。
List<int> splitQuarters(int pts, Rng rng) {
  final w = [for (var i = 0; i < 4; i++) 80 + rng.nextInt(40)];
  final sum = w.fold(0, (a, b) => a + b);
  final q = [for (final x in w) pts * x ~/ sum];
  q[3] += pts - q.fold(0, (a, b) => a + b);
  return q;
}

class GameResult {
  GameResult({
    required this.home,
    required this.away,
    required this.homePts,
    required this.awayPts,
    this.topName,
    this.topPts = 0,
    this.quarters = const [],
    this.box = const [],
    this.oppBox = const [],
    this.chance = -1,
    this.homeStr = 0,
    this.awayStr = 0,
    this.overtime = const [],
    this.flow = const [],
    this.plays = const [],
    this.leadChanges = 0,
    this.homeMaxLead = 0,
    this.awayMaxLead = 0,
    this.comboSecs = const [],
    this.matchups = const [],
  });

  /// ホームとアウェーの最大リード(自分のチームの試合だけ。前の版の保存は 0)。
  final int homeMaxLead, awayMaxLead;

  /// 自分のチームの組み合わせごとの、一緒に出た秒(保存しない。組み合わせを見つけるのに使う)。
  final List<int> comboSecs;

  /// 自分のチームが関わった方針どうしの相性の数([Matchup] の順。保存しない)。
  final List<int> matchups;

  /// 延長の点(1回目のホーム、アウェー、2回目の…)。自分のチームの試合だけ。
  final List<int> overtime;

  /// 1分ごとの点差(ホーム − アウェー)。自分のチームの試合だけ。前の版の保存は空。
  final List<int> flow;

  /// 見せ場(終盤の得点と逆転)。自分のチームの試合だけ。
  final List<String> plays;

  /// リードが入れ替わった回数。
  final int leadChanges;

  int get overtimes => overtime.length ~/ 2;

  /// 試合前の、ホームが勝つ見込み(0〜1)。自分のチームの試合だけ。前の版の保存は -1。
  final double chance;

  /// 試合前の両チームの強さ(けが人を除いた先発と控え・出場時間・方針・相性・コーチから)。自分のチームの試合だけ。
  final double homeStr;
  final double awayStr;

  bool get hasChance => chance >= 0;

  /// [t] のチームが勝つ見込み(試合前)。
  double chanceOf(int t) => t == home ? chance : 1 - chance;

  double strOf(int t) => t == home ? homeStr : awayStr;

  /// 番狂わせ(勝つ見込みが4割未満のほうが勝った)。
  bool get upset => hasChance && chanceOf(winner) < 0.4;

  /// 相手のチームのボックススコア(自分のチームの試合だけ)。
  final List<BoxLine> oppBox;

  /// クォーターごとの点(ホームの4つ、アウェーの4つ)。自分のチームの試合だけ。
  final List<int> quarters;

  /// 自分のチームのボックススコア(出場した選手)。
  final List<BoxLine> box;

  final int home;
  final int away;
  final int homePts;
  final int awayPts;

  /// 自分のチームの試合だけ: いちばん点を取った選手。
  final String? topName;
  final int topPts;

  int get winner => homePts > awayPts ? home : away;
  bool involves(int t) => home == t || away == t;
  int ptsOf(int t) => t == home ? homePts : awayPts;
  int ptsAgainst(int t) => t == home ? awayPts : homePts;
  int opponentOf(int t) => t == home ? away : home;

  Map<String, dynamic> toJson() => {
        'h': home,
        'a': away,
        'hp': homePts,
        'ap': awayPts,
        if (topName != null) 'tn': topName,
        if (topPts != 0) 'tp': topPts,
        if (quarters.isNotEmpty) 'q': quarters,
        if (box.isNotEmpty) 'bx': [for (final b in box) b.toJson()],
        if (oppBox.isNotEmpty) 'ob': [for (final b in oppBox) b.toJson()],
        if (hasChance) 'wc': (chance * 1000).round(),
        if (hasChance) 'hs': (homeStr * 10).round(),
        if (hasChance) 'as': (awayStr * 10).round(),
        if (overtime.isNotEmpty) 'ot': overtime,
        if (flow.isNotEmpty) 'fl': flow,
        if (plays.isNotEmpty) 'pl': plays,
        if (leadChanges != 0) 'lc': leadChanges,
        if (homeMaxLead != 0) 'hm': homeMaxLead,
        if (awayMaxLead != 0) 'am': awayMaxLead,
      };

  static GameResult fromJson(Map<String, dynamic> j) => GameResult(
        home: j['h'] as int,
        away: j['a'] as int,
        homePts: j['hp'] as int,
        awayPts: j['ap'] as int,
        topName: j['tn'] as String?,
        topPts: (j['tp'] as int?) ?? 0,
        quarters: [for (final x in (j['q'] as List? ?? const [])) x as int],
        box: [for (final x in (j['bx'] as List? ?? const [])) BoxLine.fromJson(x as List)],
        oppBox: [for (final x in (j['ob'] as List? ?? const [])) BoxLine.fromJson(x as List)],
        chance: j['wc'] is int ? (j['wc'] as int) / 1000 : -1,
        homeStr: ((j['hs'] as int?) ?? 0) / 10,
        awayStr: ((j['as'] as int?) ?? 0) / 10,
        overtime: [for (final x in (j['ot'] as List? ?? const [])) x as int],
        flow: [for (final x in (j['fl'] as List? ?? const [])) x as int],
        plays: [for (final x in (j['pl'] as List? ?? const [])) x as String],
        leadChanges: (j['lc'] as int?) ?? 0,
        homeMaxLead: (j['hm'] as int?) ?? 0,
        awayMaxLead: (j['am'] as int?) ?? 0,
      );
}

/// 強さの差から、ホームが勝つ見込み。
double winChance(double home, double away) => 1 / (1 + math.exp(-(home - away + 1.0) / 3.6));

/// リバウンドとアシストの、ポジションごとの取りやすさ(ビッグはリバウンド、ガードはアシスト)。
const _rebPos = {Pos.pg: 0.5, Pos.sg: 0.6, Pos.sf: 0.9, Pos.pf: 1.2, Pos.c: 1.35};
const _astPos = {Pos.pg: 2.2, Pos.sg: 1.1, Pos.sf: 0.8, Pos.pf: 0.55, Pos.c: 0.45};

/// この区切りで起きたけが(チームの番号と選手)。区切りを進める側が読んで空にする。
final injuries = <(int, Player)>[];

/// 出場時間の配分(先発から順に、分)。
const minutesByOrder = [34, 33, 32, 30, 28, 22, 18, 14, 10, 8, 6, 3, 2, 0, 0];

/// 1試合の個人の数字を配る。点はチームの得点を、外と中の得点の力と出場時間で分ける。
/// リバウンドとアシストも同じように配る。[count] なら個人成績に足す(プレーオフは足さない)。
/// いちばん点を取った選手と、その点を返す。
(Player?, int) boxScore(Team t, int teamPts, Rng rng, {bool count = true, List<BoxLine>? lines, int oppPts = 0, double injuryScale = 1.0}) {
  final order = t.order;
  if (order.isEmpty) return (null, 0);
  final mins = t.playMinutes();
  List<int> share(int total, double Function(Player) skill) {
    final w = [for (var i = 0; i < order.length; i++) mins[i] * skill(order[i]) * (0.75 + rng.nextInt(50) / 100)];
    final sum = w.fold(0.0, (a, b) => a + b);
    if (sum <= 0) return List.filled(order.length, 0);
    final out = [for (final x in w) (total * x / sum).floor()];
    // 端数は、いちばん多く配られた選手へ
    var left = total - out.fold(0, (a, b) => a + b);
    var k = 0;
    while (left > 0) {
      out[k % out.length]++;
      left--;
      k++;
    }
    return out;
  }

  double pow(num x, double e) => math.pow(math.max(1, x), e).toDouble();
  final pts = share(teamPts, (p) => pow((p.attr(Attr.outside) + p.attr(Attr.inside)) / 2 - 40, 1.7));
  final reb = share(38 + rng.nextInt(8), (p) => pow(p.attr(Attr.rebound) - 35, 1.3) * _rebPos[p.pos]!);
  final ast = share(20 + rng.nextInt(10), (p) => pow(p.attr(Attr.passing) - 35, 1.3) * _astPos[p.pos]!);
  // けがの残りを1試合ぶん減らし、出た選手はけがの抽選(トレーナーが良いほど少なく、治りも早い)
  final trainer = t.staffLevel(Staff.trainer);
  // 練習がきついほど、けがが増える
  final chance = const [0.0075, 0.005, 0.003][trainer - 1] * const [0.8, 1.0, 1.35][t.training.clamp(0, 2)] * injuryScale;
  final speed = const [1.25, 1.0, 0.75][trainer - 1];
  for (var i = 0; i < order.length; i++) {
    final p = order[i];
    if (p.injured > 0) {
      p.injured--;
    } else if (count && mins[i] > 0 && rng.nextInt(100000) < (chance * injuryProne(p) * mins[i] / 30 * (1 + math.max(0, mins[i] - fatigueLine) * 0.1) * 100000).round()) {
      final r = rng.nextInt(100);
      final games = r < 80 ? 1 + rng.nextInt(6) : r < 97 ? 8 + rng.nextInt(15) : 30 + rng.nextInt(30);
      p.injured = math.max(1, (games * speed).round());
      // 部位は乱数を使わず、選手と回数から決める(リーグの続きを変えない)
      p.injPart = (p.id * 7 + p.injCount * 13 + games) % injuryParts.length;
      p.injCount++;
      injuries.add((t.index, p));
    }
  }
  // 細かい数字(シュートの内訳・スティール・ブロック・ミス・点差)は、試合の乱数とは別の乱数で決める(リーグの勝ち負けを変えない)
  final r = Rng(teamPts * 1000003 + oppPts * 7919 + order.first.id * 31 + t.wins * 131 + t.losses * 17 + t.index);
  List<int> split(int total, double Function(Player) w) {
    final ws = [for (var i = 0; i < order.length; i++) mins[i] * math.max(0.05, w(order[i])) * (0.6 + r.nextInt(80) / 100)];
    final sum = ws.fold(0.0, (a, b) => a + b);
    if (sum <= 0) return List.filled(order.length, 0);
    final out = [for (final x in ws) (total * x / sum).floor()];
    var left = total - out.fold(0, (a, b) => a + b);
    for (var k = 0; left > 0; k++) {
      if (mins[k % out.length] > 0) {
        out[k % out.length]++;
        left--;
      }
    }
    return out;
  }

  final stl = split(5 + r.nextInt(6), (p) => pow(p.attr(Attr.defense) - 35, 1.2) * (p.pos.guard ? 1.3 : 0.8));
  final blk = split(2 + r.nextInt(6), (p) => pow(p.attr(Attr.defense) - 35, 1.2) * const {Pos.pg: 0.25, Pos.sg: 0.35, Pos.sf: 0.7, Pos.pf: 1.3, Pos.c: 1.8}[p.pos]!);
  final tov = split(10 + r.nextInt(7), (p) => 0.6 + p.attr(Attr.passing) / 100 * (p.pos == Pos.pg ? 1.4 : 1.0));
  final margin = teamPts - oppPts;
  var top = 0;
  for (var i = 0; i < order.length; i++) {
    if (pts[i] > pts[top]) top = i;
    if (mins[i] <= 0) continue;
    final sh = shootingOf(order[i], pts[i], r);
    final pm = ((margin + r.nextInt(9) - 4) * mins[i] / 48).round();
    lines?.add(BoxLine(order[i].nameJa, order[i].pos.short, mins[i], pts[i], reb[i], ast[i],
        fgm: sh.fgm, fga: sh.fga, tpm: sh.tpm, tpa: sh.tpa, ftm: sh.ftm, fta: sh.fta, stl: stl[i], blk: blk[i], tov: tov[i], pm: pm));
    if (count) {
      order[i].stats
        ..gp += 1
        ..pts += pts[i]
        ..reb += reb[i]
        ..ast += ast[i]
        ..min += mins[i]
        ..fgm += sh.fgm
        ..fga += sh.fga
        ..tpm += sh.tpm
        ..tpa += sh.tpa
        ..ftm += sh.ftm
        ..fta += sh.fta
        ..stl += stl[i]
        ..blk += blk[i]
        ..tov += tov[i];
    }
  }
  return (order[top], pts[top]);
}

/// 試合のあとの、けがの残りとけがの抽選(トレーナーが良いほど少なく、治りも早い)。[mins] は実際に出た分。
void injuriesAfterGame(Team t, List<int> mins, Rng rng, {bool count = true, double injuryScale = 1.0, double healScale = 1.0, bool wear = false}) {
  final order = t.order;
  final trainer = t.staffLevel(Staff.trainer);
  // 練習がきついほど、けがが増える
  final chance = const [0.0075, 0.005, 0.003][trainer - 1] * const [0.8, 1.0, 1.35][t.training.clamp(0, 2)] * injuryScale;
  final speed = const [1.25, 1.0, 0.75][trainer - 1] * healScale;
  for (var i = 0; i < order.length; i++) {
    final p = order[i];
    if (p.injured > 0) {
      p.injured--;
    } else if (count && mins[i] > 0 && rng.nextInt(100000) < (chance * (wear ? wearInjury(p) : 1.0) * mins[i] / 30 * (1 + math.max(0, mins[i] - fatigueLine) * 0.1) * 100000).round()) {
      final r = rng.nextInt(100);
      final games = r < 80 ? 1 + rng.nextInt(6) : r < 97 ? 8 + rng.nextInt(15) : 30 + rng.nextInt(30);
      p.injured = math.max(1, (games * speed).round());
      // 部位は乱数を使わず、選手と回数から決める(リーグの続きを変えない)
      p.injPart = (p.id * 7 + p.injCount * 13 + games) % injuryParts.length;
      p.injCount++;
      injuries.add((t.index, p));
    }
  }
}

/// 1試合を進める(`game_sim.dart` で1回の攻めずつ)。どちらのチームにも個人の数字を付ける([count] ならシーズンの成績に足す)。
/// [mine] のチームの試合なら、ボックススコア・クォーター・点差の流れ・見せ場を結果に残す。
/// [injuryScale] は、[mine] のチームのけがの起きやすさの倍率(難しさと医療の施設)。[healScale] は治るまでの試合の倍率(医療の施設)。
/// [liveSeed] があれば、自分が采配した試合([calls])をその乱数で進める(リーグの乱数の使い方は同じ)。
GameResult playGame(Team home, Team away, Rng rng,
    {int? mine, bool count = true, double injuryScale = 1.0, double healScale = 1.0, int? liveSeed, List<LiveCall> calls = const []}) {
  final hStr = home.strength, aStr = away.strength;
  final p = winChance(hStr, aStr);
  final isMine = mine == home.index || mine == away.index;
  final userSide = mine == home.index ? 0 : mine == away.index ? 1 : -1;
  // 試合の中は、この試合だけの乱数で進める(リーグの乱数は1つだけ使う)
  final simSeed = rng.next() ^ 0x5bd1e995;
  final sim = liveSeed == null
      ? simulateGame(home, away, Rng(simSeed), homeStr: hStr, awayStr: aStr, record: isMine, userSide: userSide)
      : simulateGame(home, away, Rng(liveSeed), homeStr: hStr, awayStr: aStr, record: isMine, calls: calls, side: mine == away.index ? 1 : 0, userSide: userSide);
  final h = sim.home, a = sim.away;
  final hp = h.pts, ap = a.pts;
  final homeWins = hp > ap;
  if (count) {
    addSeasonStats(h);
    addSeasonStats(a);
  }
  final hMins = [for (var i = 0; i < h.order.length; i++) minutesOf(h, i)], aMins = [for (var i = 0; i < a.order.length; i++) minutesOf(a, i)];
  injuriesAfterGame(home, hMins, rng, count: count, injuryScale: mine == home.index ? injuryScale : 1.0, healScale: mine == home.index ? healScale : 1.0, wear: count && mine == home.index);
  injuriesAfterGame(away, aMins, rng, count: count, injuryScale: mine == away.index ? injuryScale : 1.0, healScale: mine == away.index ? healScale : 1.0, wear: count && mine == away.index);
  // シーズンの疲れは自分のチームだけ数える(レギュラーシーズンの試合)
  if (count && mine == home.index) updateWear(h.order, hMins);
  if (count && mine == away.index) updateWear(a.order, aMins);
  String? topName;
  var topPts = 0;
  if (isMine) {
    final t = mine == home.index ? h : a;
    if (t.order.isNotEmpty) {
      final i = topScorerOf(t);
      topName = t.order[i].name;
      topPts = ptsAt(t, i);
    }
  }
  final r = GameResult(
    home: home.index,
    away: away.index,
    homePts: hp,
    awayPts: ap,
    topName: topName,
    topPts: topPts,
    quarters: isMine ? [...h.periods.take(4), ...a.periods.take(4)] : const [],
    overtime: isMine ? [for (var k = 4; k < h.periods.length; k++) ...[h.periods[k], a.periods[k]]] : const [],
    box: isMine ? boxLinesOf(mine == home.index ? h : a) : const [],
    oppBox: isMine ? boxLinesOf(mine == home.index ? a : h) : const [],
    chance: isMine ? p : -1,
    homeStr: isMine ? hStr : 0,
    awayStr: isMine ? aStr : 0,
    flow: isMine ? sim.flow : const [],
    plays: isMine ? sim.plays : const [],
    leadChanges: isMine ? sim.leadChanges : 0,
    homeMaxLead: isMine ? sim.homeMaxLead : 0,
    awayMaxLead: isMine ? sim.awayMaxLead : 0,
    comboSecs: isMine ? List.of((mine == home.index ? h : a).comboSecs) : const [],
    matchups: isMine ? List.of((mine == home.index ? h : a).matchups) : const [],
  );
  if (homeWins) {
    home.wins++;
    away.losses++;
  } else {
    away.wins++;
    home.losses++;
  }
  if (count) {
    home.pointsFor += hp;
    away.pointsFor += ap;
    // 連勝・連敗(+なら連勝、-なら連敗)
    final (w, l) = homeWins ? (home, away) : (away, home);
    w.streak = w.streak > 0 ? w.streak + 1 : 1;
    l.streak = l.streak < 0 ? l.streak - 1 : -1;
  }
  return r;
}

/// 総当たり1周(n-1節)の組み合わせ。[cycle] ごとにホームとアウェーを入れ替える(円形の組み方)。
List<List<(int, int)>> roundRobin(int n, int cycle) {
  final ids = List<int>.generate(n, (i) => i);
  final rounds = <List<(int, int)>>[];
  for (var r = 0; r < n - 1; r++) {
    final games = <(int, int)>[];
    for (var i = 0; i < n ~/ 2; i++) {
      var a = ids[i], b = ids[n - 1 - i];
      // 節ごとにホームとアウェイを入れ替える(どのチームも交互になり、ホームは82試合で40〜42)
      if ((r + cycle).isOdd) (a, b) = (b, a);
      games.add((a, b));
    }
    rounds.add(games);
    // 先頭を固定して回す
    ids.insert(1, ids.removeLast());
  }
  return rounds;
}

/// 1シーズン82節の組み合わせ(総当たりを2周と、3周目の24節)。どのチームも1節に1試合。
List<List<(int, int)>> seasonSchedule(int n) => [
      for (var c = 0; c < 3; c++) ...roundRobin(n, c),
    ].take(gamesPerSeason).toList();

/// 順位(勝ち数 → 負け数 → 番号の順)。[east] を渡すと、その地区だけ。
List<Team> standings(List<Team> teams, {bool? east}) => [...teams.where((t) => east == null || t.east == east)]
  ..sort((a, b) {
    final c = b.wins.compareTo(a.wins);
    if (c != 0) return c;
    return a.losses.compareTo(b.losses) != 0 ? a.losses.compareTo(b.losses) : a.index.compareTo(b.index);
  });

/// プレーオフの1カード(何勝先取か)。
class Series {
  Series({required this.high, required this.low, required this.need, this.round = 1, this.highWins = 0, this.lowWins = 0, List<GameResult>? games})
      : games = games ?? [];

  /// 0: プレーイン、1: 1回戦、2: 2回戦、3: 地区決勝、4: ファイナル。
  final int round;

  String get label => [tr('プレーイン', 'Play-In'), tr('1回戦', 'First Round'), tr('2回戦', 'Conf. Semis'), tr('地区決勝', 'Conf. Finals'), tr('ファイナル', 'Finals')][round];

  final int high;
  final int low;
  final int need;
  int highWins;
  int lowWins;
  final List<GameResult> games;

  bool get over => highWins >= need || lowWins >= need;
  int get winner => highWins >= need ? high : low;
  int get loser => winner == high ? low : high;

  void play(List<Team> teams, Rng rng, int mine) {
    while (!over) {
      playOne(teams, rng, mine);
    }
  }

  /// 次の試合で、上位のチームがホームか(上位のチームが1・2・5・7試合目をホームで)。
  bool get highHomeNext {
    final n = highWins + lowWins;
    return n == 0 || n == 1 || n == 4 || n == 6;
  }

  /// 次の1試合を戦う。[liveSeed] と [calls] は、自分の試合を采配したとき。
  void playOne(List<Team> teams, Rng rng, int mine, {int? liveSeed, List<LiveCall> calls = const []}) {
    if (over) return;
    final highHome = highHomeNext;
    final h = teams[highHome ? high : low], a = teams[highHome ? low : high];
    final w0 = h.wins, l0 = h.losses, w1 = a.wins, l1 = a.losses;
    final g = playGame(h, a, rng, mine: mine, count: false, liveSeed: liveSeed, calls: calls);
    // プレーオフはシーズンの勝敗に数えない
    h.wins = w0;
    h.losses = l0;
    a.wins = w1;
    a.losses = l1;
    games.add(g);
    if (g.winner == high) {
      highWins++;
    } else {
      lowWins++;
    }
  }

  Map<String, dynamic> toJson() => {'h': high, 'l': low, 'n': need, 'rd': round, 'hw': highWins, 'lw': lowWins, 'g': [for (final g in games) g.toJson()]};

  static Series fromJson(Map<String, dynamic> j) => Series(
        high: j['h'] as int,
        low: j['l'] as int,
        need: j['n'] as int,
        round: (j['rd'] as int?) ?? 1,
        highWins: j['hw'] as int,
        lowWins: j['lw'] as int,
        games: [for (final g in j['g'] as List) GameResult.fromJson(Map<String, dynamic>.from(g as Map))],
      );
}
