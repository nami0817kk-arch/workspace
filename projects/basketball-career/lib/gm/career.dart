import 'dart:math' as math;

import '../l10n/lang.dart';

import 'combos.dart';
import 'difficulty.dart';
import 'eras.dart';
import 'draft.dart';
import 'game_sim.dart';
import 'gm_people.dart';
import 'inbox.dart';
import 'promise.dart';
import 'league.dart';
import 'league_base.dart';
import 'league_plans.dart';
import 'names.dart';
import 'personality.dart';
import 'player.dart';
import 'policy.dart';
import 'potential_view.dart';
import 'rating.dart';
import 'records.dart';
import 'rookie.dart';
import 'skills.dart';
import 'summer.dart';
import 'rng.dart';
import 'scenario.dart';
import 'situation.dart';
import 'trade_ledger.dart';
import 'wishes.dart';
import 'trade.dart';

/// 自動で遊ぶGM・点検が1回に進める年数。ゲームの任期に上限は無い(解任か、自分で終えるまで続く)。
const careerSeasons = 10;

/// 任されたときのチームの状態(強さの順位から決まる。0始まり)。
enum Outlook {
  contender(Say('優勝候補', 'Contender'), Say('主力がそろい、すぐに優勝を狙える。オーナーの期待も高い。', 'The core is in place and ready to win now. The owner expects a lot.')),
  playoff(Say('プレーオフ圏', 'Playoff team'), Say('プレーオフには届く力。あと一押しで上を狙える。', 'Good enough for the playoffs. One more push and you can aim higher.')),
  bubble(Say('瀬戸際', 'Bubble team'), Say('プレーオフに届くかどうか。補強しだいで上にも下にも行く。', 'On the playoff bubble. Your moves decide which way it goes.')),
  rebuild(Say('立て直し', 'Rebuilding'), Say('下位のチーム。若手を育て、指名権を集めて先を見る。オーナーは気長に待ってくれる。', 'A bottom team. Develop the kids, stack picks and play the long game. The owner will be patient.'));

  const Outlook(this._label, this._text);
  final Say _label;
  final Say _text;
  String get label => _label.t;
  String get text => _text.t;

  static Outlook of(int rank) => rank < 6
      ? Outlook.contender
      : rank < 14
          ? Outlook.playoff
          : rank < 22
              ? Outlook.bubble
              : Outlook.rebuild;
}

/// 入場料の段階(ドル)。
const ticketPrices = [70, 100, 140, 180];
List<String> get ticketLabels => [tr('安い', 'Low'), tr('ふつう', 'Normal'), tr('高い', 'High'), tr('とても高い', 'Very high')];

/// 会場の席の数。
const arenaSeats = 19000;

/// 1シーズンの放映料など、勝ち負けによらない収入(10万ドル)。
final baseIncome = capScaled(900);

/// 売店の値段の段階(ドル)。
const concessionPrices = [12, 18, 26];
List<String> get concessionLabels => [tr('安い', 'Low'), tr('ふつう', 'Normal'), tr('高い', 'High')];

/// 収入の種類。
enum Income {
  tv(Say('放映料', 'TV')),
  gate(Say('入場料', 'Tickets')),
  concession(Say('売店', 'Concessions')),
  merch(Say('グッズ', 'Merch')),
  sponsor(Say('スポンサー', 'Sponsors')),
  playoffs(Say('プレーオフ', 'Playoffs')),
  cup(Say('カップ戦', 'Cup'));

  const Income(this._label);
  final Say _label;
  String get label => _label.t;
}

/// 自分のチームの施設(2026-11-14、ユーザー「経営に手をつけて」)。段階1〜3。はじめは1で、お金を払って上げる(下げられない)。
/// 稼いだお金の使い道で、試合と育成に効く。ほかのチームは段階1のまま(自動で遊ぶGMも上げない=釣り合いは変わらない)。
enum Facility {
  training(Say('練習施設', 'Practice facility'), Say('若手が毎オフ伸びやすい(段階2: 22歳まで+1、段階3: 24歳まで+1。伸びしろの範囲で)', 'Young players grow more each offseason (Level 2: +1 up to age 22, Level 3: +1 up to age 24, within potential)')),
  medical(Say('医療', 'Medical'), Say('けがが起きにくく、早く治る(段階2: ×0.85、段階3: ×0.7)', 'Fewer injuries and faster recovery (Level 2: x0.85, Level 3: x0.7)')),
  arena(Say('アリーナ', 'Arena'), Say('客が入りやすく、人気が上がる(段階ごとに入り+4%、シーズンの終わりの人気+2)', 'Bigger crowds and more hype (+4% attendance and +2 end-of-season hype per level)'));

  const Facility(this._label, this._text);
  final Say _label;
  final Say _text;
  String get label => _label.t;
  String get text => _text.t;
}

/// 施設を、その段階へ上げる費用(10万ドル。番号が段階)。上げた分はその(次の)シーズンの支出に入る。
const facilityUpgradeCost = [0, 0, 300, 600];

/// 施設の段階ごとの、1シーズンの維持費(10万ドル)。
const facilityUpkeep = [0, 0, 20, 50];

/// オーナーの性格。続けて気に入られると、信頼に上乗せが付く(嫌われて減ることはない)。
enum OwnerType {
  winNow(Say('勝利一筋', 'Win at all costs'), Say('勝つことだけを見る。優勝を争える年は信頼が大きく上がる。お金にはおおらか', 'Only cares about winning. Trust jumps in title-contending years. Relaxed about money')),
  steady(Say('堅実', 'Prudent'), Say('収支とぜいたく税を見る。黒字で税を払わない年は信頼が上がる', 'Watches the books and the luxury tax. Trust rises in years with a profit and no tax')),
  youth(Say('育成好き', 'Player developer'), Say('若手を育てるのを好む。毎年「25歳以下を先発に2人」を目標にし、果たすと信頼が大きく上がる', 'Loves developing youth. Sets "2 starters age 25 or under" every year; meeting it boosts trust a lot')),
  popular(Say('人気重視', 'Showman'), Say('人気の上がり下がりを見る。人気が上がった年は信頼が上がる', 'Watches hype. Trust rises in years when hype goes up'));

  const OwnerType(this._label, this._text);
  final Say _label;
  final Say _text;
  String get label => _label.t;
  String get text => _text.t;
}

/// 予算の段階(年俸の合計の目安)。低く約束して守るほど、オーナーに気に入られる。
List<String> get budgetLabels => [tr('上限まで', 'Up to the cap'), tr('ぜいたく税の手前まで', 'Below the tax'), tr('第2の壁まで', 'Up to the second apron')];

/// オーナーの目標の種類。
enum GoalKind {
  wins(Say('勝ち数', 'Wins')),
  profit(Say('収支を黒字にする', 'Turn a profit')),
  playoffs(Say('プレーオフに出る', 'Make the playoffs')),
  youth(Say('25歳以下を先発に2人', '2 starters age 25 or under')),
  noTax(Say('ぜいたく税を払わない', 'Stay under the tax'));

  const GoalKind(this._label);
  final Say _label;
  String get label => _label.t;
}

/// オーナーの目標1つ。[met] はシーズンの終わりに決まる。
class OwnerGoal {
  OwnerGoal(this.kind, {this.met});
  final GoalKind kind;
  bool? met;

  Map<String, dynamic> toJson() => {'k': kind.index, if (met != null) 'm': met};
  static OwnerGoal fromJson(Map<String, dynamic> j) =>
      OwnerGoal(GoalKind.values[(j['k'] as int).clamp(0, GoalKind.values.length - 1)], met: j['m'] as bool?);
}

/// 目標を1つ果たすと増え、外すと減る信頼。
const goalTrust = 6;

/// はじめのオーナーの信頼。
const startTrust = 50;

/// 進み具合。
enum Phase {
  /// シーズン前。トレードと補強ができる。
  preseason,

  /// シーズン中(20〜21試合ずつ4区切り)。
  season,

  /// レギュラーシーズンを終えた。次はプレーオフ。
  playoffs,

  /// シーズンを終えた(結果とオーナーの評価)。
  seasonEnd,

  /// オフ: 成長と引退の知らせを見たあと、ドラフト。
  draft,

  /// オフ: 契約切れの選手との再契約と、自由契約の選手との契約。
  contracts,

  /// 任期が終わった(10年を終えた・解任された)。
  over,
}

/// 1シーズンの記録。
class SeasonRecord {
  SeasonRecord({required this.season, required this.wins, required this.losses, required this.rank, required this.result, required this.trustAfter, required this.target});

  final int season;
  final int wins;
  final int losses;
  final int rank;

  /// 0: プレーオフに出られず、1: 1回戦で敗退、2: 2回戦で敗退、3: 地区決勝で敗退、4: ファイナルで敗退、5: 優勝。
  final int result;
  final int trustAfter;
  final int target;

  bool get champion => result == 5;

  String get resultLabel => resultLabels[result.clamp(0, 5)];

  Map<String, dynamic> toJson() => {'s': season, 'w': wins, 'l': losses, 'r': rank, 'x': result, 't': trustAfter, 'g': target};

  static SeasonRecord fromJson(Map<String, dynamic> j) => SeasonRecord(
        season: j['s'] as int,
        wins: j['w'] as int,
        losses: j['l'] as int,
        rank: j['r'] as int,
        result: j['x'] as int,
        trustAfter: j['t'] as int,
        target: (j['g'] as int?) ?? 0,
      );
}

List<String> get resultLabels => [
      tr('プレーオフ届かず', 'Missed playoffs'),
      tr('1回戦で敗退', 'Lost in First Round'),
      tr('2回戦で敗退', 'Lost in Second Round'),
      tr('地区決勝で敗退', 'Lost in Conf. Finals'),
      tr('ファイナルで敗退', 'Lost in Finals'),
      tr('優勝', 'Champions'),
    ];

/// プレーオフの結果ごとに増えるオーナーの信頼。
const resultTrust = [0, 4, 8, 13, 19, 28];

/// シーズンの表彰。
enum AwardKind {
  mvp(Say('MVP', 'MVP')),
  roy(Say('新人王', 'Rookie of the Year')),
  dpoy(Say('最優秀守備選手', 'Defensive POY')),
  // ここから下は後から足した(保存は番号なので、足すときは後ろに)
  sixth(Say('シックスマン賞', 'Sixth Man')),
  mip(Say('躍進賞', 'Most Improved')),
  finalsMvp(Say('ファイナルMVP', 'Finals MVP')),
  allLeague1(Say('オールリーグ1st', 'All-League 1st')),
  allLeague2(Say('オールリーグ2nd', 'All-League 2nd')),
  allLeague3(Say('オールリーグ3rd', 'All-League 3rd')),
  month(Say('月間MVP', 'Player of the Month'));

  const AwardKind(this._label);
  final Say _label;
  String get label => _label.t;

  bool get allLeague => this == allLeague1 || this == allLeague2 || this == allLeague3;
}

/// 殿堂に入った選手。
class HallEntry {
  const HallEntry({required this.name, required this.pos, required this.season, required this.team, required this.seasons, required this.line, required this.honors});
  final String name;
  final Pos pos;

  /// 殿堂に入った年(引退した年)。
  final int season;

  /// 最後にいたチーム(-1 は自由契約のまま引退)。
  final int team;

  /// このリーグで出たシーズンの数。
  final int seasons;

  /// 通算の成績(「21.3点 7.0リ 4.1ア」)。
  final String line;

  /// 主な実績(「MVP 2回・オールスター 5回」)。
  final String honors;

  Map<String, dynamic> toJson() => {'n': name, 'p': pos.index, 's': season, 't': team, 'y': seasons, 'l': line, 'h': honors};
  static HallEntry fromJson(Map<String, dynamic> j) => HallEntry(
        name: j['n'] as String,
        pos: Pos.values[((j['p'] as int?) ?? 0).clamp(0, Pos.values.length - 1)],
        season: j['s'] as int,
        team: ((j['t'] as int?) ?? -1).clamp(-1, teamDefs.length - 1),
        seasons: (j['y'] as int?) ?? 0,
        line: (j['l'] as String?) ?? '',
        honors: (j['h'] as String?) ?? '',
      );
}

/// 練習の強さ(軽め・ふつう・きつい)と、その効き目。
List<String> get trainingLabels => [tr('軽め', 'Light'), tr('ふつう', 'Normal'), tr('きつい', 'Hard')];
List<String> get trainingNotes => [
      tr('けがが少なく、気持ちが少し上がる。30歳を過ぎた選手が落ちにくい', 'Fewer injuries, morale up a bit. Players over 30 decline less'),
      '',
      tr('25歳以下が伸びやすい。けがが増え、気持ちが少し下がる', 'Players 25 and under grow more. More injuries, morale down a bit'),
    ];

/// オフの成長の記録(自分のチームの1人分)。
class GrowthLine {
  const GrowthLine({required this.name, required this.age, required this.before, required this.after, this.focus, this.parts = const [], this.team = -1});
  final String name;

  /// いたチーム(リーグ全体の成長の発表で使う。自分の選手の行では -1)。
  final int team;

  /// 伸びの内訳(年齢・育成・練習・出場時間・性格。力のもとの数字で)。
  final List<(String, int)> parts;

  /// 1つ年を取ったあとの年齢。
  final int age;
  final int before;
  final int after;
  final Attr? focus;

  int get delta => after - before;

  Map<String, dynamic> toJson() => {
        'n': name,
        'a': age,
        'b': before,
        'f': after,
        if (focus != null) 'fo': focus!.index,
        if (parts.isNotEmpty) 'pt': [for (final (l, v) in parts) [l, v]],
        if (team >= 0) 't': team,
      };
  static GrowthLine fromJson(Map<String, dynamic> j) => GrowthLine(
        name: j['n'] as String,
        age: j['a'] as int,
        before: j['b'] as int,
        after: j['f'] as int,
        team: (j['t'] as int?) ?? -1,
        focus: j['fo'] is int && (j['fo'] as int) >= 0 && (j['fo'] as int) < Attr.values.length ? Attr.values[j['fo'] as int] : null,
        parts: [
          if (j['pt'] is List)
            for (final x in j['pt'] as List)
              if (x is List && x.length == 2 && x[0] is String && x[1] is int) (x[0] as String, x[1] as int),
        ],
      );
}

/// 過去のドラフトの1指名(リーグ全体。2026-11-16、ユーザー「他チーム含めてドラフト見れない」)。
class DraftRecord {
  const DraftRecord({required this.season, required this.no, required this.team, required this.id, required this.name, required this.pos, required this.ovr, required this.pot});
  final int season, no, team, id;
  final String name;

  /// 位置の番号([Pos] の index)。
  final int pos;

  /// 指名したときの本当の力と伸びしろ。
  final int ovr, pot;

  List<Object> toJson() => [season, no, team, id, name, pos, ovr, pot];
  static DraftRecord fromJson(List<dynamic> j) => DraftRecord(
    season: j[0] as int,
    no: j[1] as int,
    team: j[2] as int,
    id: j[3] as int,
    name: j[4] as String,
    pos: j[5] as int,
    ovr: j[6] as int,
    pot: j[7] as int,
  );
}

/// 殿堂に入る点の基準([Career.hallScore] がこれ以上)。
const hallThreshold = 10;

class Award {
  const Award({required this.season, required this.kind, required this.player, required this.name, required this.team, required this.line, this.block = 0});
  final int season;
  final AwardKind kind;
  final int player;
  final String name;
  final int team;

  /// 受けたときの成績(「27.1点 8.0リ 6.2ア」)。
  final String line;

  /// 月間MVP の、何区切り目か(1〜4。ほかの表彰は0)。
  final int block;

  Map<String, dynamic> toJson() => {'s': season, 'k': kind.index, 'p': player, 'n': name, 't': team, 'l': line, if (block != 0) 'b': block};
  static Award fromJson(Map<String, dynamic> j) => Award(
        season: j['s'] as int,
        kind: AwardKind.values[(j['k'] as int).clamp(0, AwardKind.values.length - 1)],
        player: j['p'] as int,
        name: j['n'] as String,
        team: j['t'] as int,
        line: (j['l'] as String?) ?? '',
        block: (j['b'] as int?) ?? 0,
      );
}

/// オフの自由契約の日数。大物(最低年俸より高く求める選手)は、この日数のあいだに申し込みを比べて決める。
const faDays = 10;

/// 日ごとの、大物が決める見込み(最後の日は必ず決める)。
const faDecideChance = [0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.65, 0.8, 1.0];

/// 自由契約の選手への申し込み。
/// 選手を放すときの年俸の残し方。
enum ReleaseMode {
  full(Say('全額を払う', 'Pay in full'), Say('残りの年俸を全部、契約どおりの年に払う', 'Pay the rest of the salary in full, on the original schedule')),
  stretch(Say('ストレッチ', 'Stretch'), Say('残りの年俸を、残り年数の2倍＋1年に均して払う。今季の負担は軽いが、長く残る', 'Spread what is left over twice the remaining years plus 1. Lighter this season, but it lingers')),
  buyout(Say('バイアウト', 'Buyout'), Say('選手が残りの年俸の3割を諦める。払いは契約どおりの年に、3割少ない', 'The player gives up 30% of what is left. Paid on schedule, 30% less'));

  const ReleaseMode(this._label, this._text);
  final Say _label;
  final Say _text;
  String get label => _label.t;
  String get text => _text.t;
}

/// バード権の段階。
enum Bird {
  none(Say('バード権なし', 'Non-Bird')),
  early(Say('アーリーバード権', 'Early Bird')),
  full(Say('フルバード権', 'Full Bird'));

  const Bird(this._label);
  final Say _label;
  String get label => _label.t;
}

/// 上限を超えて自由契約の選手を取るのに使う例外枠。
enum CapException {
  mle(Say('中くらいの例外枠', 'Mid-level exception'), mleSalary, 3),
  taxMle(Say('課税者の中くらいの例外枠', 'Taxpayer MLE'), taxMleSalary, 2),
  biennial(Say('2年ごとの例外枠', 'Bi-annual exception'), biennialSalary, 2);

  const CapException(this._label, this.limit, this.maxYears);
  final Say _label;
  String get label => _label.t;
  final int limit;
  final int maxYears;
}

/// オフの自由契約で決まった1件([day] は何日目か。[faDays] ならオフの終わりにまとめて決まった分)。
class FaMove {
  const FaMove(this.id, this.name, this.ovr, this.team, this.salary, this.years, this.day);
  final int id;
  final String name;
  final int ovr, team, salary, years, day;

  List<Object> toJson() => [id, name, ovr, team, salary, years, day];
  static FaMove fromJson(List<dynamic> j) =>
      FaMove(j[0] as int, j[1] as String, j[2] as int, j[3] as int, j[4] as int, j[5] as int, j[6] as int);
}

class FaBid {
  const FaBid(this.team, this.salary, this.years);
  final int team;
  final int salary;
  final int years;

  List<int> toJson() => [team, salary, years];
}

/// 契約切れの選手が求める条件。
class Ask {
  const Ask(this.salary, this.maxYears);
  final int salary;
  final int maxYears;
}

/// GMの任期1回分。仕組みはすべてここにあり、画面はこれを呼ぶだけ。
class Career {
  Career._({required this.seed, required this.mine, required this.rng, required this.teams});

  /// 新しく任される。リーグは [seed] だけで決まる(どのチームを選んでも同じリーグになる)。[team] が自分のチーム。
  factory Career.start({required int seed, int team = 0, Difficulty difficulty = Difficulty.normal}) {
    final rng = Rng(seed);
    final c = Career._(seed: seed, mine: team.clamp(0, teamDefs.length - 1), rng: rng, teams: [])..difficulty = difficulty;
    c._build();
    c.ownerType = OwnerType.values[(seed * 7 + c.mine) % OwnerType.values.length];
    // はじめのコーチ陣はみな「良い」。ヘッドコーチは70ちょうど(強さを変えないので、どのチームを選んでも同じリーグ)
    c.me.coaches = [
      for (final x in c._makeCoaches(-1, start: true)) x.role == Staff.coach ? Coach(name: x.nameJa, role: x.role, rating: 70) : x,
    ];
    c.coachPool = c._makeCoaches(0, start: false);
    c.startRank = c.strengthRank(c.mine);
    // 始めるたびに違うリーグ(D-3): 施設の古さと、始める前の10年の歴史
    c.facilities = List.filled(3, leagueBaseOf(seed, c.mine).facility);
    final byStrength = [for (var t = 0; t < c.teams.length; t++) t]..sort((a, b) => c.strengthRank(a).compareTo(c.strengthRank(b)));
    c.prehistory = makePrehistory(seed, byStrength);
    c.stints = [
      [c.mine, 1],
    ];
    return c;
  }

  final int seed;
  final Rng rng;
  final List<Team> teams;

  /// 難しさ(始めるときに選び、途中では変えない)。
  Difficulty difficulty = Difficulty.normal;

  /// 自分のチーム(解任されたあと、誘いを受けると替わる)。
  int mine;
  Team get me => teams[mine];

  /// GM の経歴: 受け持ったチームと、任された最初のシーズン([チーム, シーズン] の並び)。
  /// 2026-11-16、Basketball GM の GM History・2K26 の GM Legacy のように、任期をまたいだ足跡を残す。
  List<List<int>> stints = [];

  /// 今の任期が始まったシーズン。
  int get stintStart => stints.isEmpty ? 1 : stints.last[1];

  /// 経歴の行(チームごとのシーズン・勝敗・プレーオフ・優勝)。古い保存で経歴が無ければ、今のチームの1行。
  List<({int team, int from, int to, int wins, int losses, int playoffs, int titles})> gmCareer() {
    final st = stints.isEmpty
        ? [
            [mine, 1],
          ]
        : stints;
    return [
      for (var i = 0; i < st.length; i++)
        () {
          final from = st[i][1];
          final to = i + 1 < st.length ? st[i + 1][1] - 1 : season;
          final hs = [for (final h in history) if (h.season >= from && h.season <= to) h];
          return (
            team: st[i][0],
            from: from,
            to: to,
            wins: hs.fold(0, (n, h) => n + h.wins),
            losses: hs.fold(0, (n, h) => n + h.losses),
            playoffs: hs.where((h) => h.result >= 1).length,
            titles: hs.where((h) => h.champion).length,
          );
        }(),
    ];
  }

  /// そのシーズンに受け持っていたチーム。
  int teamOfSeason(int s) {
    var t = stints.isEmpty ? mine : stints.first[0];
    for (final x in stints) {
      if (x[1] <= s) t = x[0];
    }
    return t;
  }

  /// 解任されたときに届いた、ほかのチームからの誘い(チームの番号)。GM の格が高いほど、強めのチームからも来る。
  List<int> jobOffers = [];

  /// 誘いを作る(乱数を使わない。弱いほうのチームから、格に応じた幅で選ぶ)。
  List<int> _makeOffers() {
    final weak = [for (final t in [...teams]..sort((a, b) => a.strength.compareTo(b.strength))) if (t.index != mine) t.index];
    final window = (8 + 2 * gmLevel).clamp(8, weak.length);
    final pool = weak.take(window).toList();
    final n = gmLevel >= 3 ? 3 : 2;
    // 種とシーズンで決めた所から順に回す(飛び飛びに選ぶと、候補の数によっては同じチームを引き続けて終わらない)
    final k = (seed * 31 + season * 17) % pool.length;
    return [for (var i = 0; i < pool.length; i++) pool[(k + i) % pool.length]].take(n).toList();
  }

  /// 誘いの選び方(テストで、格のどの段階でも止まることを確かめる)。
  List<int> debugMakeOffers() => _makeOffers();

  bool get canTakeJob => fired && phase == Phase.seasonEnd && jobOffers.isNotEmpty;

  /// 誘いを受けて、ほかのチームの GM になる。GM の格・実績・言葉の重みは持っていく。
  /// チームに付いていたもの(施設・オーナー・予算・約束・トレードブロック・2ウェイ)は新しいチームのものに替わる。
  void takeJob(int team) {
    if (!canTakeJob || !jobOffers.contains(team)) return;
    final old = mine;
    // 前のチームの2ウェイの選手は自由契約へ(ほかのチームは2ウェイを使わない)
    freeAgents.addAll(teams[old].twoWay);
    teams[old].twoWay.clear();
    for (final x in promises.where((x) => x.open)) {
      x.state = PromiseState.voided;
    }
    tradeBlock = [];
    restIds = [];
    extAsked = [];
    h2h = {};
    // 施設の古さは、このリーグでのそのチームの土台から(D-3)
    facilities = List.filled(3, leagueBaseOf(seed, team).facility);
    facilityDebt = 0;
    staffDebt = 0;
    budgetLevel = 2;
    goalStance = 0;
    namingSold = false;
    arenaName = '';
    camp = {};
    mentor = [];
    teams[old]
      ..rotation = []
      ..minutes = {}
      ..policy = defaultPolicy()
      ..training = 1
      ..coaches = []
      ..familiar = 0;
    hype = 50;
    policyGames = 0;
    priceLevel = 1;
    concessionLevel = 1;
    for (final m in inbox) {
      if ((m.kind == MsgKind.offCamp || m.kind == MsgKind.offRetire || m.kind == MsgKind.press) && m.needsAnswer) m.answer = m.choices.length - 1;
    }
    mine = team;
    ownerType = OwnerType.values[(seed * 7 + mine) % OwnerType.values.length];
    startRank = strengthRank(mine);
    trust = 40;
    fired = false;
    jobOffers = [];
    stints.add([team, season + 1]);
    _mail(Sender.owner, tr('${teams[team].name}のGMに就任', 'New GM of the ${teams[team].name}'),
        tr(
            '${teams[old].def.short}を離れ、${teams[team].name}のGMになった。オーナーは「${ownerType.label}」。信頼は40から始まる。\n'
                'チームの状態は「${outlook.label}」。${outlook.text}',
            'You left ${teams[old].def.short} to become GM of the ${teams[team].name}. Owner type: "${ownerType.label}". Trust starts at 40.\n'
                'Team outlook: "${outlook.label}". ${outlook.text}'));
    _log(tr('GM の交代: ${teams[team].def.short}が新しい GM を迎えた', 'GM change: ${teams[team].def.short} hired a new GM'));
  }

  /// 任されたときの強さの順位(0始まり)と、そこから決まるチームの状態。
  int startRank = 0;
  Outlook get outlook => Outlook.of(startRank);

  int season = 1;
  Phase phase = Phase.preseason;

  /// 今のシーズンで終えた区切り(0〜4)。
  int block = 0;

  /// 今のシーズンで終えた節(試合の数。0〜82)。
  int roundAt = 0;

  /// 直前の区切りの、自分のチームの試合。
  List<GameResult> lastGames = [];

  /// 直近の自分の試合の点差(勝ちはプラス。新しいものが後ろ、[formLength] 試合まで)。シーズンが始まると空にする。
  List<int> form = [];
  static const formLength = 10;

  /// 試合の見どころ(大勝・接戦・逆転・40点)。新しい順。
  List<String> highlightsOf(List<GameResult> games) {
    final out = <String>[];
    for (final g in games.reversed) {
      final opp = teams[g.opponentOf(mine)].def.short;
      final diff = g.ptsOf(mine) - g.ptsAgainst(mine);
      final score = '${g.ptsOf(mine)}-${g.ptsAgainst(mine)}';
      if (g.quarters.length == 8) {
        // 3クォーターまでの点差(自分から見て)
        final h3 = g.quarters[0] + g.quarters[1] + g.quarters[2];
        final a3 = g.quarters[4] + g.quarters[5] + g.quarters[6];
        final lead3 = g.home == mine ? h3 - a3 : a3 - h3;
        if (diff > 0 && lead3 <= -8) {
          out.add(tr('逆転勝ち: $opp戦、3Qまで${-lead3}点負けていたが $score', 'Comeback win: vs $opp, down ${-lead3} after 3Q, won $score'));
          continue;
        }
        if (diff < 0 && lead3 >= 8) {
          out.add(tr('逆転負け: $opp戦、3Qまで$lead3点勝っていたが $score', 'Blown lead: vs $opp, up $lead3 after 3Q, lost $score'));
          continue;
        }
      }
      if (diff >= 20) {
        out.add(tr('大勝: $opp戦 $score', 'Blowout win: vs $opp $score'));
      } else if (diff <= -20) {
        out.add(tr('大敗: $opp戦 $score', 'Blowout loss: vs $opp $score'));
      } else if (diff.abs() <= 2) {
        out.add(tr('${diff > 0 ? '接戦を制した' : '接戦を落とした'}: $opp戦 $score', '${diff > 0 ? 'Close win' : 'Close loss'}: vs $opp $score'));
      }
      for (final b in g.box) {
        if (b.pts >= 40) out.add(tr('${b.name}が${b.pts}点($opp戦)', '${b.name} scored ${b.pts} (vs $opp)'));
      }
    }
    return out;
  }

  /// プレーオフ(プレーイン・1回戦・2回戦・地区決勝・ファイナルの順)。
  List<Series> playoffs = [];

  /// 自由契約の選手。
  List<Player> freeAgents = [];

  /// 指名権(今年と来年の分)。
  List<DraftPick> picks = [];

  /// ドラフトの候補・順番・何番目まで進んだか。
  List<Prospect> prospects = [];

  /// 自分で作った、まだ入団していない選手(新人選手チケット)。次のドラフトで必ず自分のチームに入る。
  /// 指名するまで [prospects] には入れない(他チームの指名・うわさ・予想順位に関わらず、乱数の列も変えない)。
  RookiePlan? rookieNext;

  /// 作った選手が、いまのドラフトで指名を待っているか(1回のドラフトに1人。2人目は次のドラフト)。
  bool get rookieInDraft => phase == Phase.draft && rookieNext != null && !prospects.any((p) => p.player.made != null);

  /// 自分の最後の指名権が来た。作った選手は指名権を1つ使って入る決まりなので、ほかの候補は指名できない(見送ればドラフト外で入る)。
  bool get rookieMustPick => rookieInDraft && myTurn && ![for (var k = draftAt + 1; k < order.length; k++) picks[order[k]].owner].contains(mine);

  /// [r] をドラフトに出せない理由(出せるなら null)。[edit] は、出したあとの作り直し(チケットは使わない)。
  String? rookieProblem(RookiePlan r, {bool edit = false}) {
    if (phase == Phase.over) return tr('任期が終わっているので、出せない', 'Your term is over');
    if (!edit && rookieNext != null) return tr('次のドラフトに出る選手が、もう1人いる', 'You already have a player entering the next draft');
    final n = r.nameProblem;
    if (n != null) return n;
    final name = r.name.trim();
    if (_usedNames.contains(name) && name != rookieNext?.name.trim()) return tr('同じ名前の選手がリーグにいる', 'Another player in the league has that name');
    return null;
  }

  // 作った選手の番号。リーグの続き(_nextId)をずらさない。1回のドラフトに1人なので、シーズンで重ならない
  int get _rookieId => 1000000 + season;

  /// 自分の番で、作った選手を指名する。
  void pickRookie() {
    final r = rookieNext;
    if (r == null || !rookieInDraft || !canDraftPick) return;
    final p = r.toProspect(_rookieId);
    prospects.add(p);
    rookieNext = null;
    pickProspect(p);
  }

  /// ドラフトの終わりまでに指名しなかった(指名権が無い・見送った・人数がいっぱい)なら、ドラフト外で入る。
  /// 払った人が受け取れないことがないよう、人数の上限は見ない(開幕までに減らす)。
  void _joinUndrafted() {
    if (!rookieInDraft) return;
    final p = rookieNext!.toPlayer(_rookieId)..drafted = me.name;
    rookieNext = null;
    me.roster.add(p);
    draftedIds.add(p.id);
    news.add(tr('${p.name}がドラフト外で入団した', '${p.name} joined as an undrafted rookie'));
    _log(tr('ドラフト外: ${p.name}(${me.def.short})', 'Undrafted: ${p.name} (${me.def.short})'));
  }
  List<int> order = [];
  int draftAt = 0;

  /// 指名された順の候補(prospects の番号)。
  List<int> draftLog = [];

  /// 今年のくじの前の並び(くじに入ったチーム、成績の悪い順)。くじの結果を見せるのに使う。
  List<int> lotteryPre = [];

  /// オフに入ったときの自分の選手(id)と強さの順位(0が1位)。オフのまとめで、入った・出た選手と順位の変化を出す。
  List<int> offStartIds = [];
  int offStartRank = -1;
  int scoutsLeft = 0;
  bool scoutAdUsed = false;

  /// 契約の話し合いを待っている自分の選手(id)。
  List<int> expiring = [];

  /// オーナーの信頼(0で解任)と、今シーズンの勝ち数の目標。
  int trust = 50;

  /// オーナーの性格(始めるときに決まる)。
  OwnerType ownerType = OwnerType.steady;

  /// 面談で決めた予算の段階([budgetLabels] の番号)。0 は上限、1 はぜいたく税、2 は第2の壁(既定。どちらも縛らない)。
  int budgetLevel = 2;

  /// 最後に面談したシーズン。
  int meetingSeason = -1;

  /// 予算の年俸の合計の目安。
  int get budgetCap => const [salaryCap, taxLine, secondApron][budgetLevel];

  /// 今季の面談ができるか(シーズン前に1回)。
  bool get meetingOpen => phase == Phase.preseason && meetingSeason != season;

  /// オーナーと面談して予算を決める。
  void ownerMeeting(int level) {
    if (!meetingOpen) return;
    budgetLevel = level.clamp(0, 2);
    meetingSeason = season;
    _mail(
        Sender.owner,
        tr('予算の面談', 'Budget meeting'),
        tr('今季の予算は「${budgetLabels[budgetLevel]}」で合意した。${budgetLevel == 2 ? '' : '守れば信頼が上がる。超える補強やトレードは、オーナーが許さない。'}',
            'Budget agreed for this season: "${budgetLabels[budgetLevel]}".${budgetLevel == 2 ? '' : ' Stick to it and trust goes up. The owner will block signings or trades that go over.'}'));
  }

  /// 予算を超える補強・トレードを止める理由(止めないなら null)。年俸の合計が増えるときだけ。
  String? budgetProblem(int after) {
    if (budgetLevel >= 2 || after <= budgetCap || after <= me.payroll) return null;
    return tr('オーナーとの約束(${budgetLabels[budgetLevel]}=${money(budgetCap)})を超える', 'Breaks your budget promise to the owner (${budgetLabels[budgetLevel]} = ${money(budgetCap)})');
  }
  int target = 0;

  /// 解任を1度だけ取り消せる(動画)。
  bool rescueUsed = false;
  bool fired = false;

  List<SeasonRecord> history = [];

  /// オフの知らせ(成長・引退など)。
  List<String> news = [];

  /// 相手から届いているトレードの申し込み。
  TradeOffer? incoming;

  int tradesDone = 0;

  /// 受信箱(新しい順、[inboxLimit] 件まで)。
  List<Message> inbox = [];
  static const inboxLimit = 40;
  int _msgId = 1;

  /// GM の約束(受信箱の返事から)。新しい順。
  List<Promise> promises = [];

  /// GM の言葉の重み(0〜100)。約束を守ると上がり、破ると下がる。返事の効き目に掛かる。
  int word = startWord;

  /// 今季のオーナーとの目標の話し合いの答え(0: 受けた、1: 下げてもらった、2: もっと上を約束した)。
  int goalStance = 0;

  /// シーズン中のスカウトの向け先(遊ぶ人が受信箱で答えるまでは null。自動で遊ぶ GM は答えないので、下調べはたまらない)。
  ScoutFocus? scoutFocus;

  /// 向け先ごとの下調べ(0〜100%)。ドラフトの初めに、25%ごとに1人を調べ済みにする。
  List<int> scoutPrep = List.filled(ScoutFocus.values.length, 0);

  /// 試合で見たほかのチームの選手(選手の id → 対戦した試合の数。けがで出ていない選手は数えない)。
  /// 伸びしろの見立ての幅を狭める(2026-11-21 の作り込み A-1。乱数は使わない)。
  Map<int, int> seenGames = {};

  /// 自分のチームにいた区切りの数(選手の id → 区切り)。隠れた特性が分かる目安(A-4)。
  Map<int, int> blocksWithMe = {};

  /// 特性らしい出来事で分かった隠れた特性(選手の id × 32 + 特性の番号)。
  Set<int> traitSeen = {};

  /// 伸び方の型が分かった選手(選手の id)。
  Set<int> growthKnown = {};

  /// [p] の伸び方の型が分かっているか(型らしい伸びを見せた、または自分のチームに段階3の育成コーチがいる)。
  bool growthTypeKnown(Player p) =>
      p.made != null || growthKnown.contains(p.id) || ((me.roster.contains(p) || me.twoWay.contains(p)) && me.staffLevel(Staff.development) == 3);

  /// 見立てが外れていたと分かって、知らせた選手(選手の id)。
  Set<int> potentialRevealed = {};

  /// 自分の選手で、外れていた見立てが正確に分かった選手を知らせる(「見立てを上回った/より伸びなかった」)。
  void _potentialNews() {
    for (final p in [...me.roster, ...me.twoWay]) {
      if (potentialRevealed.contains(p.id)) continue;
      final m = potentialMissOf(p);
      if (m == 0 || !potentialOf(p).exact) continue;
      potentialRevealed.add(p.id);
      final was = potentialViewOf(p, 89, miss: m).text;
      _mail(
        Sender.staff,
        m < 0 ? tr('${p.name}は見立てを上回った', '${p.name} beat the projection') : tr('${p.name}は見立てより伸びなかった', '${p.name} fell short of the projection'),
        m < 0
            ? tr('長く見てきて分かった。${p.name}の伸びしろは${p.grade}だ。前の見立て($was)より上だった。',
                'After watching him a long time, we know now: ${p.name} has ${p.grade} potential. Higher than our earlier read ($was).')
            : tr('長く見てきて分かった。${p.name}の伸びしろは${p.grade == '-' ? 'ほとんど無い' : p.grade}。前の見立て($was)ほどは伸びない。',
                'After watching him a long time, we know now: ${p.name} has ${p.grade == '-' ? 'almost no' : p.grade} potential. Lower than our earlier read ($was).'),
        player: p.id,
      );
    }
  }

  /// 指名権の値打ちに、うわさの出た年(今季のあとのドラフト)の顔ぶれを入れる。ほかの年は 1。
  void refreshPickScales({bool started = false}) {
    final known = started || phase != Phase.preseason;
    for (final p in picks) {
      p.classScale = known && p.season == season ? draftClassFor(p.season).valueScale : 1.0;
    }
  }

  /// 自分のチームで、組み合わせごとに一緒に出た秒([Combo] の順)。たまると組み合わせが分かる(B-1)。
  List<int> comboSecs = List.filled(Combo.values.length, 0);

  /// 分かった組み合わせ。
  List<Combo> get combosFound => [for (final x in Combo.values) if (comboSecs[x.index] >= comboDiscoverSecs) x];

  /// 方針を変えずに続けた自分の試合の数(慣れ。B-2)。
  int policyGames = 0;

  /// 慣れで足す強さ(10試合で最大 +1)。
  double get familiarity => math.min(1.0, policyGames / 10);

  /// 自分のチームが関わった方針どうしの相性の数([Matchup] の順)。たまると相性が分かる(B-2・図鑑 B-3)。
  List<int> matchupSeen = List.filled(Matchup.values.length, 0);

  /// 分かった方針どうしの相性。
  List<Matchup> get matchupsFound => [for (final x in Matchup.values) if (matchupSeen[x.index] >= matchupDiscoverCount) x];
  static const matchupDiscoverCount = 30;

  /// プレーオフの2戦目からは、相手がこちらの方針に対策する(B-2)。相手 [opp] の守り方を変え、元の方針を返す(試合のあとで戻す)。
  /// こちらが中で攻めるなら中を固め、エース任せなら前から当たり、外で攻めるならふつうに戻す。
  List<int>? _counterFor(int opp, int gamesPlayed) {
    if (phase != Phase.playoffs || gamesPlayed == 0 || opp == mine) return null;
    final t = teams[opp];
    final keep = List.of(t.policy);
    final f = me.policy[PolicyAxis.focus.index], s = me.policy[PolicyAxis.passing.index];
    t.policy[PolicyAxis.defense.index] = f == 2
        ? 0
        : s == 0
            ? 2
            : f == 0
                ? 1
                : keep[PolicyAxis.defense.index];
    return keep;
  }

  /// いまの自分のプレーオフのシリーズ(無ければ null)。
  Series? get _mySeries => playoffs.where((s) => !s.over && (s.high == mine || s.low == mine)).lastOrNull;

  /// ほかのチームの方針を、選手に合うものにする(AIの監督の好み。B-2)。合いが小さい軸は「ふつう」。乱数は使わない。
  void _aiPolicies() {
    for (final t in teams) {
      if (t.index == mine) continue;
      final top = [...t.healthy]..sort((a, b) => b.ovr.compareTo(a.ovr));
      if (top.length < 5) continue;
      for (final axis in [PolicyAxis.pace, PolicyAxis.focus, PolicyAxis.defense, PolicyAxis.passing]) {
        final lo = teamAxisFit(top, axis, 0), hi = teamAxisFit(top, axis, 2);
        t.policy[axis.index] = lo >= hi && lo > 0.25 ? 0 : hi > lo && hi > 0.25 ? 2 : 1;
      }
    }
  }

  /// 自分の試合 [g] の組み合わせの時間を足し、新しく分かった組み合わせを知らせる。慣れと相性もここで数える。
  void _noteCombos(GameResult g) {
    policyGames = math.min(99, policyGames + 1);
    me.familiar = familiarity;
    if (g.matchups.length == Matchup.values.length) {
      for (final x in Matchup.values) {
        final before = matchupSeen[x.index];
        matchupSeen[x.index] = math.min(9999, before + g.matchups[x.index]);
        if (before < matchupDiscoverCount && matchupSeen[x.index] >= matchupDiscoverCount) {
          _mail(Sender.staff, tr('方針の相性が分かった', 'Philosophy matchup found'),
              tr('試合で確かめた: ${x.label}。相手の方針を見て、こちらの方針を選びたい。', 'Confirmed in games: ${x.label}. Pick our philosophy based on the opponent.'));
        }
      }
    }
    if (g.comboSecs.length != Combo.values.length) return;
    for (final x in Combo.values) {
      final before = comboSecs[x.index];
      comboSecs[x.index] = math.min(1 << 30, before + g.comboSecs[x.index]);
      if (before < comboDiscoverSecs && comboSecs[x.index] >= comboDiscoverSecs) {
        _mail(
          Sender.staff,
          x.good ? tr('新しい組み合わせを発見: ${x.label}', 'New combo found: ${x.label}') : tr('良くない組み合わせが分かった: ${x.label}', 'Bad combo found: ${x.label}'),
          tr('${x.label}が一緒にコートに立つと、${x.text}。${x.good ? '先発や出場時間で、この組み合わせを長く出したい。' : 'この組み合わせは、なるべく避けたい。'}',
              'When ${x.label} share the floor: ${x.text}. ${x.good ? 'Give this combo long minutes through starters and minutes.' : 'Avoid this combo when you can.'}'),
        );
      }
    }
  }

  /// 自分の試合の相手 [t] の選手を、見たことにする。
  void _sawTeam(int t) {
    if (t == mine) return;
    for (final p in teams[t].roster) {
      if (p.injured == 0) seenGames[p.id] = math.min(99, (seenGames[p.id] ?? 0) + 1);
    }
  }

  /// このドラフトで、シーズン中の下調べから調べ済みにした候補の数。
  int prepScouted = 0;

  /// 区切りの終わりのスカウトの報告。向け先が決まっていれば下調べを進め、次の向け先を聞く。
  void _scoutReport() {
    final level = me.staffLevel(Staff.scout);
    final f = scoutFocus;
    final gain = 20 + 6 * (level - 1);
    if (f != null) scoutPrep[f.index] = (scoutPrep[f.index] + gain).clamp(0, 100);
    for (final m in inbox) {
      if (m.kind == MsgKind.scoutFocus && m.needsAnswer) m.answer = f?.index ?? 0;
    }
    final coach = me.coachOf(Staff.scout);
    final who = coach == null ? tr('スカウト', 'Scout') : tr('スカウトの${coach.name}', 'Scout ${coach.name}');
    final lines = [
      if (f == null)
        tr('ドラフトの候補を見に行きたい。どこを重点に見るか決めてほしい(決めると、区切りごとに下調べが進む)。',
            'I want to go scout draft prospects. Tell me where to focus (once set, prep work advances every stretch).')
      else
        tr('「${f.label}」を見てきた。下調べ ${scoutPrep[f.index]}%(+$gain)。', 'Scouted "${f.label}". Prep ${scoutPrep[f.index]}% (+$gain).'),
      for (final x in ScoutFocus.values)
        if (scoutPrep[x.index] > 0)
          tr('・${x.label} ${scoutPrep[x.index]}% → ドラフトの初めに${scoutPrep[x.index] ~/ 25}人を調べ済みに',
              '- ${x.label} ${scoutPrep[x.index]}% -> ${plural(scoutPrep[x.index] ~/ 25, 'prospect')} pre-scouted at the draft'),
      tr('次はどこを見るか。', 'Where should I look next?'),
    ];
    _mail(Sender.staff, tr('$whoの報告', '$who report'), lines.join('\n'), kind: MsgKind.scoutFocus, choices: [for (final x in ScoutFocus.values) x.label]);
  }

  /// ドラフトの初めに、シーズン中の下調べを候補に当てる(乱数を使わない)。
  void _applyScoutPrep() {
    prepScouted = 0;
    if (scoutPrep.every((v) => v == 0)) return;
    final ranks = mockRanks(prospects);
    final level = me.staffLevel(Staff.scout);
    final byRank = [...prospects]..sort((a, b) => ranks[a]!.compareTo(ranks[b]!));
    for (final f in ScoutFocus.values) {
      final n = (scoutPrep[f.index] ~/ 25).clamp(0, 4);
      var done = 0;
      for (final p in byRank) {
        if (done >= n) break;
        if (p.scouted || !f.matches(p, ranks[p]!)) continue;
        scoutQuiet(p, level: level);
        done++;
      }
      prepScouted += done;
    }
    scoutPrep = List.filled(ScoutFocus.values.length, 0);
    if (prepScouted > 0) {
      _mail(Sender.staff, tr('シーズン中の下調べ', 'In-season scouting'),
          tr('シーズン中の下調べで、$prepScouted人の候補を初めから調べ済みにした(見立ての幅が狭く、性格も分かる)。',
              'In-season prep work means ${plural(prepScouted, 'prospect')} start the draft already scouted (narrower ranges, personality known).'));
    }
  }

  /// 通しの区切りの番号(シーズン×4＋区切り)。約束の期限に使う。
  int get blockIndex => season * blocksPerSeason + block;

  /// まだ期限が来ていない約束。
  List<Promise> get openPromises => [for (final x in promises) if (x.open) x];

  void _promise(PromiseKind kind, int due, {Player? p}) {
    // 同じ選手・同じ種類の約束は重ねない
    promises.removeWhere((x) => x.open && x.kind == kind && x.player == p?.id);
    promises.insert(0, Promise(kind: kind, season: season, due: due, player: p?.id, name: p?.nameJa ?? ''));
    if (promises.length > 30) promises.removeRange(30, promises.length);
  }

  /// 約束を守った・破ったときの、選手とチームと言葉の重みの動き。
  void _settle(Promise x, bool kept) {
    x.state = kept ? PromiseState.kept : PromiseState.broken;
    final p = x.player == null ? null : me.roster.where((y) => y.id == x.player).firstOrNull;
    if (kept) {
      word = (word + wordKept).clamp(0, 100);
      me.chem = (me.chem + 3).clamp(0, 100);
      if (p != null) p.morale = (p.morale + 6).clamp(0, 100);
    } else {
      word = (word - wordBroken).clamp(0, 100);
      me.chem = (me.chem - 5).clamp(0, 100);
      // 約束を破ると、本人だけでなくロッカールーム全体が GM の言葉を疑う
      for (final y in me.roster) {
        y.morale = (y.morale - (y == p ? 20 : 3)).clamp(0, 100);
      }
    }
    final who = x.name.isEmpty ? '' : tr('${x.name}「', '${localName(x.name)}: "');
    final body = switch ((x.kind, kept)) {
      (PromiseKind.starter, true) => tr('$who約束どおり先発で使ってくれた。信じてよかった」', '${who}You started me like you promised. Glad I trusted you."'),
      (PromiseKind.starter, false) => tr('$who先発で使うと言ったはずだ。話が違う」(本人の気持ち-20・チームの相性-5)', '${who}You said I would start. That is not what we agreed." (his morale -20, team chemistry -5)'),
      (PromiseKind.trade, true) => tr('トレードの希望に応えた。ほかの選手も、GM は言ったことを守ると見ている。', 'You granted his trade request. The rest of the locker room sees a GM who keeps his word.'),
      (PromiseKind.trade, false) => tr('$who探すと言ったのに、締め切りが過ぎても何も起きなかった」(本人の気持ち-20・チームの相性-5)', '${who}You said you would find me a team. The deadline passed and nothing happened." (his morale -20, team chemistry -5)'),
      (PromiseKind.playoffs, true) => tr('記者に「優勝を狙う」と言ったとおり、プレーオフに進んだ。人気が上がった。', 'You told the press "we are going for the title" and made the playoffs. Hype went up.'),
      (PromiseKind.playoffs, false) => tr('記者に「優勝を狙う」と言ったのに、プレーオフに届かなかった。報道が厳しくなり、人気と信頼が下がった。', 'You told the press "we are going for the title" and missed the playoffs. The coverage turned harsh; hype and trust dropped.'),
    };
    _mail(x.kind == PromiseKind.playoffs ? Sender.press : Sender.player, kept ? tr('約束を守った: ${x.line}', 'Promise kept: ${x.line}') : tr('約束を破った: ${x.line}', 'Promise broken: ${x.line}'),
        tr('$body\nGMの言葉の重み ${kept ? '+$wordKept' : '-$wordBroken'}(いま$word・${wordLabel(word)})', '$body\nCredibility ${kept ? '+$wordKept' : '-$wordBroken'} (now $word, ${wordLabel(word)})'), player: x.player);
  }

  /// 区切りの終わりに、約束の期限と中身を確かめる。
  void _checkPromises() {
    final now = blockIndex;
    for (final x in openPromises) {
      final p = x.player == null ? null : me.roster.where((y) => y.id == x.player).firstOrNull;
      switch (x.kind) {
        case PromiseKind.starter:
          if (p == null) {
            x.state = PromiseState.voided;
          } else if (p.injured <= 0 && !me.order.take(5).contains(p)) {
            _settle(x, false);
          } else if (now >= x.due) {
            _settle(x, true);
          }
        case PromiseKind.trade:
          if (p == null) {
            // トレードで出したときだけ守ったことにする(放した・契約が切れた・引退したなら約束は無かったことに)
            if (myTrades.any((t) => t.give.any((g) => g.$1 == x.player))) {
              _settle(x, true);
            } else {
              x.state = PromiseState.voided;
            }
          } else if (now >= x.due) {
            _settle(x, false);
          }
        case PromiseKind.playoffs:
          break;
      }
    }
    // 目標の話し合いに答えないまま区切りを進めたら、受けたことにする
    for (final m in inbox) {
      if (m.kind == MsgKind.ownerGoal && m.needsAnswer) m.answer = 0;
    }
  }

  /// 返事を待っている知らせ・読んでいない知らせの数。
  int get unread => inbox.where((m) => !m.read || m.needsAnswer).length;

  /// 返事を待っている知らせの数(メニューの数字はこれだけ。読むだけの知らせは点で見せる)。
  int get needsReply => inbox.where((m) => m.needsAnswer).length;

  void _mail(Sender from, String title, String body, {MsgKind kind = MsgKind.info, List<String> choices = const [], int? player}) {
    inbox.insert(0, Message(id: _msgId++, season: season, from: from, title: title, body: body, kind: kind, choices: choices, player: player));
    if (inbox.length > inboxLimit) {
      // 上限を超えた古い知らせを消す。返事を待っている知らせは消さない(答えられなくなるので)
      final over = [for (var i = inboxLimit; i < inbox.length; i++) if (!inbox[i].needsAnswer) inbox[i]];
      inbox.removeWhere(over.contains);
    }
  }

  /// 知らせを読んだ。
  void readMessage(int id) {
    for (final m in inbox) {
      if (m.id == id) m.read = true;
    }
  }

  /// 返事が要らない知らせを、全部読んだことにする(受信箱を閉じるとき)。
  void readAllMessages() {
    for (final m in inbox) {
      if (!m.needsAnswer) m.read = true;
    }
  }

  /// 読んだ知らせを消す(返事を待っている知らせは残す)。消した数を返す。
  int clearReadMessages() {
    final before = inbox.length;
    inbox.removeWhere((m) => m.read && !m.needsAnswer);
    return before - inbox.length;
  }

  /// 知らせに返事をする。返事ごとの効き目(選手の気持ち・先発の順)をここで起こす。
  /// いま返事ができるか(時期が限られた知らせは、時期を過ぎると答えられない)。
  bool canAnswer(Message m) {
    if (!m.needsAnswer) return false;
    if (m.kind == MsgKind.ownerGoal) return m.season == season && phase == Phase.season && block == 0;
    if (m.kind == MsgKind.press) return m.season == season && phase == Phase.season;
    return true;
  }

  /// 答える時期を過ぎた記者の質問を、はぐらかしたことにして閉じる(効き目は付けない)。
  void _closeStalePress() {
    for (final m in inbox) {
      if (m.kind == MsgKind.press && m.needsAnswer && !canAnswer(m)) m.answer = m.choices.length - 1;
    }
  }

  void answer(int id, int choice) {
    final m = inbox.where((x) => x.id == id).firstOrNull;
    if (m == null || !canAnswer(m) || choice < 0 || choice >= m.choices.length) return;
    m
      ..answer = choice
      ..read = true;
    if (m.kind == MsgKind.scoutFocus) {
      scoutFocus = ScoutFocus.values[choice.clamp(0, ScoutFocus.values.length - 1)];
      return;
    }
    if (m.kind == MsgKind.ownerGoal) {
      // 下げてもらうと今すぐ信頼が減り、シーズンの終わりにも少し引かれる。上を約束すると、果たせば信頼と格の点
      if (m.season != season || phase != Phase.season || block > 0) return;
      goalStance = choice;
      if (choice == 1) {
        target -= 5;
        trust = (trust - 3).clamp(0, 100);
      } else if (choice == 2) {
        target += 4;
      }
      return;
    }
    if (m.kind == MsgKind.press) {
      // 強気は人気を呼ぶが、勝てていないと信頼を失う。慎重は信頼が少し上がる。はぐらかすと人気が少し下がる
      switch (choice) {
        case 0:
          hype = (hype + 3).clamp(0, 100);
          trust = (trust + (me.winPct >= 0.5 ? 1 : -2)).clamp(0, 100);
          // 強気に答えると、プレーオフに進むことが約束になる(シーズンに1つ)
          if (phase == Phase.season && !promises.any((x) => x.kind == PromiseKind.playoffs && x.season == season)) {
            _promise(PromiseKind.playoffs, season * blocksPerSeason + blocksPerSeason);
          }
        case 1:
          trust = (trust + 1).clamp(0, 100);
        default:
          hype = (hype - 1).clamp(0, 100);
      }
      return;
    }
    if (m.kind == MsgKind.sponsor) {
      if (m.season != season || phase != Phase.preseason) return;
      sponsorDeal = choice >= 3 ? 0 : choice + 1;
      sponsorSeason = season;
      return;
    }
    if (m.kind == MsgKind.naming) {
      if (choice == 0 && !namingSold) {
        namingSold = true;
        final company = _namingCompanies[(seed + m.season) % _namingCompanies.length];
        arenaName = tr('$companyアリーナ', '$company Arena');
        hype = (hype - 4).clamp(0, 100);
      }
      return;
    }
    if (m.kind == MsgKind.declare) {
      if (m.season != season || phase != Phase.preseason) return;
      final before = declaredNow;
      declared = choice == 3 ? 0 : choice + 1;
      declaredSeason = season;
      // すぐ効く人気は、前の答えを取り消してから(答え直しはできないが、念のため)
      if (before == 1) hype = (hype - 3).clamp(0, 100);
      if (before == 3) hype = (hype + 3).clamp(0, 100);
      if (declared == 1) hype = (hype + 3).clamp(0, 100);
      if (declared == 3) hype = (hype - 3).clamp(0, 100);
      return;
    }
    if (m.kind == MsgKind.forecast) {
      if (m.season == season && forecastSeason == season && phase == Phase.preseason) forecastBet = choice + 1;
      return;
    }
    if (m.kind == MsgKind.offCamp) {
      switch (choice) {
        case 0:
          hype = (hype + 3).clamp(0, 100);
        case 1:
          me.chem = (me.chem + 4).clamp(0, 100);
        default:
          for (final x in me.roster) {
            x.morale = (x.morale + 3).clamp(0, 100);
          }
      }
      return;
    }
    if (m.kind == MsgKind.offRetire) {
      if (choice == 0) {
        hype = (hype + 4).clamp(0, 100);
        me.chem = (me.chem + 2).clamp(0, 100);
        // 名前と在籍は、送ったときの題と本文から読む(選手はもう引退していて、どこにもいない)
        // 英語の題(Send-off for 名前)からも読む。名前は保存の形(日本語)に戻して比べる
        // 日本語の目印(「の引退を」「このチームで」)は \u で書く(読み戻す鍵で、画面に出す文ではない)
        final name = rawNameOf(m.title.contains('\u306e\u5f15\u9000\u3092') ? m.title.split('\u306e\u5f15\u9000\u3092').first : m.title.replaceFirst('Send-off for ', ''));
        final tenure = int.tryParse(RegExp(r'(?:\u3053\u306e\u30c1\u30fc\u30e0\u3067|with this team for )(\d+)').firstMatch(m.body)?.group(1) ?? '') ?? 0;
        if (m.player != null && !retiredNames.contains(name)) {
          // 番号は、送ったときの返事の文から読む(作った選手の番号は id から決まらない)
          final jersey = int.tryParse(RegExp(r'\d+').firstMatch(m.choices.firstOrNull ?? '')?.group(0) ?? '') ?? jerseyOfId(m.player!);
          retiredNumbers.add([jersey, season, tenure]);
          retiredNames.add(name);
          _log(tr('永久欠番: $nameの背番号$jersey', 'Jersey retired: #$jersey of ${localName(name)}'));
        }
      } else {
        hype = (hype + 1).clamp(0, 100);
      }
      return;
    }
    final p = m.player == null ? null : me.roster.where((x) => x.id == m.player).firstOrNull;
    if (p == null) return;
    // 約束の効き目は GM の言葉の重みで変わる(破ってきた GM の約束は、選手があまり喜ばない)
    final w = wordScale(word);
    switch (m.kind) {
      case MsgKind.minutes:
        if (choice == 0) {
          // 先発に入れる: いまの順の5番目に入れる。2区切りのあいだ先発から外すと約束を破ったことになる
          final order = [for (final x in me.order) x.id]..remove(p.id);
          // 先発の5人のうち、先発の約束が無いいちばん下の選手と入れ替える(約束した選手を押し出さない)
          final promised = {for (final x in promises) if (x.open && x.kind == PromiseKind.starter) x.player};
          var at = -1;
          for (var i = math.min(4, order.length - 1); i >= 0; i--) {
            if (!promised.contains(order[i])) {
              at = i;
              break;
            }
          }
          if (at < 0) {
            order.insert(math.min(4, order.length), p.id);
          } else {
            final out = order.removeAt(at);
            order.insert(at, p.id);
            order.insert(math.min(5, order.length), out);
          }
          me.rotation = order;
          p.morale = (p.morale + (15 * w).round()).clamp(0, 100);
          _promise(PromiseKind.starter, blockIndex + 2, p: p);
        } else {
          p.morale = (p.morale - 8).clamp(0, 100);
        }
      case MsgKind.tradeRequest:
        if (choice == 0) {
          // 次のトレードの締め切りまでに出す約束
          final due = block < tradeDeadlineBlock ? season * blocksPerSeason + tradeDeadlineBlock : (season + 1) * blocksPerSeason + tradeDeadlineBlock;
          p.morale = (p.morale + (8 * w).round()).clamp(0, 100);
          _promise(PromiseKind.trade, due, p: p);
        } else {
          p.morale = (p.morale - 6).clamp(0, 100);
        }
      case MsgKind.storyContract:
        if (choice == 0) {
          p.morale = (p.morale + (10 * w).round()).clamp(0, 100);
        } else {
          // 結果で見せると燃える: 気持ちは少し下がるが、延長で上乗せを求めない
          p.morale = (p.morale - 3).clamp(0, 100);
          if (!hungry.contains(p.id)) hungry = [...hungry, p.id];
        }
      case MsgKind.storyRookie:
        if (choice == 0) {
          final order = [for (final x in me.order) x.id]..remove(p.id);
          order.insert(5.clamp(0, order.length), p.id);
          me.rotation = order;
          p.morale = (p.morale + (10 * w).round()).clamp(0, 100);
        } else {
          p.pot = (p.pot + 2).clamp(0, 100);
          p.morale = (p.morale - 4).clamp(0, 100);
        }
      case MsgKind.storyVeteran:
        if (choice == 0) {
          if (!stayIds.contains(p.id)) stayIds = [...stayIds, p.id];
          p.morale = (p.morale + 5).clamp(0, 100);
        }
      case MsgKind.offNational:
        if (choice == 0) {
          // 代表で揉まれて伸びることも、けがをして帰ることもある(リーグの乱数とは別の乱数)
          final r = Rng(seed * 4099 + season * 211 + p.id);
          hype = (hype + 3).clamp(0, 100);
          p.morale = (p.morale + 6).clamp(0, 100);
          final notes = <String>[];
          if (p.age <= 27 && p.ovr < p.pot && r.chance(0.35)) {
            p.ovr = (p.ovr + 1).clamp(35, 99);
            p.lastDelta += 1;
            notes.add(tr('代表で揉まれて、力が上がった(OVR+1)', 'National team minutes made him better (OVR +1)'));
          }
          if (r.chance(0.18)) {
            p
              ..injured = math.max(p.injured, 4 + r.nextInt(8))
              ..injPart = r.nextInt(injuryParts.length)
              ..injCount = p.injCount + 1;
            notes.add(tr('代表の試合でけがをした(${p.injuryText})', 'Got hurt playing for the national team (${p.injuryText})'));
          }
          _mail(Sender.staff, tr('${p.name}が代表から戻った', '${p.name} is back from the national team'),
              notes.isEmpty ? tr('大きなけがもなく、元気に戻った。', 'Back healthy, no major injuries.') : notes.join(tr('。', '. ')), player: p.id);
        } else {
          p.morale = (p.morale - 6).clamp(0, 100);
        }
      case MsgKind.offTalk:
        // 約束の期限は来シーズン(オフを終えるとシーズンが1つ進む)
        switch (choice) {
          case 0:
            p.morale = (p.morale + (15 * w).round()).clamp(0, 100);
            _promise(PromiseKind.starter, (season + 1) * blocksPerSeason + 2, p: p);
          case 1:
            p.morale = (p.morale + (8 * w).round()).clamp(0, 100);
            _promise(PromiseKind.trade, (season + 1) * blocksPerSeason + tradeDeadlineBlock, p: p);
          default:
            // 説明が通じるかは、これまで約束を守ってきたか(言葉の重み)で決まる
            p.morale = (p.morale + (word >= 45 ? (6 * w).round() : -4)).clamp(0, 100);
        }
      case MsgKind.offCamp:
      case MsgKind.offRetire:
      case MsgKind.forecast:
      case MsgKind.declare:
      case MsgKind.sponsor:
      case MsgKind.naming:
      case MsgKind.info:
      case MsgKind.press:
      case MsgKind.ownerGoal:
      case MsgKind.scoutFocus:
        break;
    }
  }

  /// 今季すでに出来事が起きた自分の選手(1人に1シーズン1回)。
  List<int> storyIds = [];

  /// もう1年と頼まれた選手(このオフは引退しない)。
  List<int> stayIds = [];

  /// 契約最終年で「結果を見てから」と言われた選手(延長で上乗せを求めない)。
  List<int> hungry = [];

  // ---------------------------------------------------------------- サマーリーグ

  /// サマーリーグを最後に開いたシーズン(このシーズンなら、今年のオフは済んだ)。
  int summerSeason = 0;

  /// 直近のサマーリーグの成績(出た選手ごと)と勝ち負け。
  List<SummerLine> summer = [];
  int summerWins = 0;

  bool get summerDone => summerSeason == season && summer.isNotEmpty;

  /// サマーリーグに出す選手(若手を力の高い順に、[summerMaxPlayers] 人まで)。
  List<Player> get summerPlayers =>
      ([...me.roster, ...me.twoWay].where(summerEligible).toList()..sort((a, b) => b.ovr.compareTo(a.ovr))).take(summerMaxPlayers).toList();

  /// サマーリーグを開けない理由(開けるなら null)。
  String? get summerProblem {
    if (phase != Phase.contracts) return tr('サマーリーグはオフの契約の時期だけ', 'Summer League is only during offseason signings');
    if (summerSeason == season) return tr('今年のサマーリーグは済んだ', 'Summer League is done for this year');
    if (summerPlayers.isEmpty) return tr('出られる若手(24歳まで・2年目まで)がいない', 'No eligible young players (age 24 or under, 2nd year or less)');
    return null;
  }

  // ---------------------------------------------------------------- 夏の個人練習

  /// 夏の個人練習(選手の id → 伸ばす能力)。オフを終えるときに結果が出て、空になる。
  Map<int, Attr> camp = {};

  /// 個人練習の枠(練習施設の段階＋1。2〜4人)。
  int get campSlots => facilityLevel(Facility.training) + 1;

  /// 個人練習に選べない理由(選べるなら null)。
  String? campProblem(Player p) {
    if (phase != Phase.contracts) return tr('個人練習はオフの契約の時期だけ', 'Summer workouts are only during offseason signings');
    if (!me.roster.contains(p) && !me.twoWay.contains(p)) return tr('自分のチームの選手だけ', 'Your own players only');
    if (expiring.contains(p.id)) return tr('契約が切れた選手は選べない(再契約してから)', 'Expired contracts are not eligible (re-sign first)');
    if (!camp.containsKey(p.id) && campUsed >= campSlots) return tr('枠がいっぱい(練習施設を上げると増える)', 'No slots left (upgrade the practice facility for more)');
    return null;
  }

  /// 個人練習に選んでいて、今もチームにいる選手の数(トレード・放出で出た選手は枠に数えない)。
  int get campUsed => camp.keys.where((id) => [...me.roster, ...me.twoWay].any((p) => p.id == id)).length;

  /// 個人練習で伸ばす能力を決める([a] が null なら外す)。
  void setCamp(int id, Attr? a) {
    // チームを出た選手は、ここで外す
    camp = {for (final e in camp.entries) if ([...me.roster, ...me.twoWay].any((p) => p.id == e.key)) e.key: e.value};
    final p = [...me.roster, ...me.twoWay].where((x) => x.id == id).firstOrNull;
    if (p == null) return;
    if (a == null) {
      camp = {...camp}..remove(id);
      return;
    }
    if (campProblem(p) != null) return;
    camp = {...camp, id: a};
  }

  /// 個人練習の結果を出す(オフを終えるとき)。リーグの乱数は使わない(選んでいなければ何も変わらない)。
  /// 若手(25歳まで)は伸びやすく、30歳を過ぎた選手は衰えを取り戻すことがある。選んだ能力はどの年でも上がる。
  void _runCamp() {
    if (camp.isEmpty) return;
    final r = Rng(seed * 6151 + season * 389 + 3);
    final lines = <String>[];
    for (final e in camp.entries) {
      final p = [...me.roster, ...me.twoWay].where((x) => x.id == e.key).firstOrNull;
      if (p == null) continue;
      final a = e.value;
      final up = p.age <= 25 ? 2 : p.age <= 30 ? 2 : 1;
      p.attrs[a.index] = math.min(p.attrs[a.index] + up, 15);
      final chance = p.age <= 25
          ? (p.ovr < p.pot ? 0.5 : 0.1)
          : p.age <= 30
              ? (p.ovr < p.pot ? 0.3 : 0.12)
              : 0.35;
      final grew = r.chance(chance);
      if (grew) {
        p.ovr = (p.ovr + 1).clamp(35, 99);
        if (p.pot < p.ovr) p.pot = p.ovr;
        p.lastDelta += 1;
      }
      p.morale = (p.morale + 3).clamp(0, 100);
      lines.add(tr('${p.name}(${p.age}歳): ${a.label}+$up${grew ? '・OVR+1' : ''}', '${p.name} (age ${p.age}): ${a.label} +$up${grew ? ', OVR +1' : ''}'));
    }
    camp = {};
    if (lines.isEmpty) return;
    _mail(Sender.staff, tr('夏の個人練習の結果', 'Summer workout results'),
        tr('${lines.join('\n')}\n練習に付き合ってもらった選手は、気持ちが少し上がった。', '${lines.join('\n')}\nPlayers who got the extra work saw their morale rise a little.'));
  }

  /// サマーリーグを開く。若手が4試合に出て、出来が良いと少し伸び、気持ちが上がる。出た選手は性格が分かる。
  /// リーグの乱数は使わない(押さなければ、何も変わらない)。
  void playSummerLeague() {
    if (summerProblem != null) return;
    final r = Rng(seed * 7919 + season * 131 + 17);
    final players = summerPlayers;
    final avg = players.fold(0, (a, p) => a + p.ovr) / players.length;
    summerWins = 0;
    for (var g = 0; g < summerGames; g++) {
      if (avg + r.nextInt(13) - 6 >= 56 + r.nextInt(8)) summerWins++;
    }
    summer = [];
    for (var i = 0; i < players.length; i++) {
      final p = players[i];
      // 出来: 運と、伸びしろの大きさ(伸びしろの大きい若手ほど、夏に目立ちやすい)
      final form = r.nextInt(17) - 8 + ((p.pot - p.ovr) / 6).round();
      final grade = form >= 7 ? 'A' : form >= 1 ? 'B' : form >= -4 ? 'C' : 'D';
      final lead = i < 3 ? 5 : i < 6 ? 2 : 0;
      final pts = ((p.ovr - 42) * 0.45 + form * 0.6 + lead).round().clamp(2, 34);
      final reb = (3 + (p.attr(Attr.rebound) - 55) / 5 + form / 4).round().clamp(1, 15);
      final ast = (1 + (p.attr(Attr.passing) - 55) / 5 + form / 5).round().clamp(0, 12);
      var delta = 0;
      if (p.ovr < p.pot && (grade == 'A' ? r.chance(0.6) : grade == 'B' ? r.chance(0.25) : false)) delta = 1;
      final mood = switch (grade) { 'A' => 8, 'B' => 4, 'C' => 0, _ => -3 };
      p
        ..ovr = (p.ovr + delta).clamp(35, 99)
        ..lastDelta = p.lastDelta + delta
        ..morale = (p.morale + mood).clamp(0, 100)
        ..traitsKnown = true;
      summer.add(SummerLine(id: p.id, name: p.nameJa, pts: pts, reb: reb, ast: ast, grade: grade, delta: delta, mood: mood));
    }
    if (summerWins >= 3) hype = (hype + 1).clamp(0, 100);
    summerSeason = season;
    final best = ([...summer]..sort((a, b) => b.pts.compareTo(a.pts))).first;
    _mail(
        Sender.staff,
        tr('サマーリーグを終えた($summerWins勝${summerGames - summerWins}敗)', 'Summer League wrapped ($summerWins-${summerGames - summerWins})'),
        tr(
            '${players.length}人の若手が$summerGames試合に出た。いちばん目立ったのは${best.name}(1試合${best.pts}点)。'
                '${summer.where((x) => x.delta > 0).isEmpty ? '' : '伸びた選手: ${[for (final x in summer.where((x) => x.delta > 0)) x.name].join('・')}。'}'
                '出た選手は、性格が分かるようになった。',
            '${plural(players.length, 'young player')} played ${plural(summerGames, 'game')}. Standout: ${best.name} (${best.pts}-point game).'
                '${summer.where((x) => x.delta > 0).isEmpty ? '' : ' Improved: ${[for (final x in summer.where((x) => x.delta > 0)) x.name].join(', ')}.'}'
                ' We now know the personalities of everyone who played.'));
  }

  /// オフの出来事(契約の時期の始め。乱数は使わない)。合宿の場所は毎年、代表は2年ごとに力のある選手へ。
  void _offEvents() {
    _mail(
        Sender.staff,
        tr('夏の合宿をどこでするか', 'Where to hold training camp'),
        tr(
            'コーチたちが、シーズン前の合宿の場所を決めてほしいと言っている。\n'
                '地元で公開練習をすると人気が上がる(+3)。遠くで合宿をするとチームの相性が深まる(+4)。選手を休ませると、全員の気持ちが少し上がる(+3)。',
            'The coaches want you to pick a site for preseason camp.\n'
                'Open practices at home raise hype (+3). Camp on the road builds chemistry (+4). Resting the players lifts everyone\'s morale a bit (+3).'),
        kind: MsgKind.offCamp,
        choices: [tr('地元で公開練習', 'Open practice at home'), tr('遠くで合宿', 'Camp on the road'), tr('選手を休ませる', 'Rest the players')]);
    if (season.isEven) {
      final star = ([for (final p in me.roster) if (p.age <= 32 && shown(p.ovr) >= 70 && !expiring.contains(p.id)) p]..sort((a, b) => b.ovr.compareTo(a.ovr))).firstOrNull;
      if (star != null) {
        _mail(
            Sender.league,
            tr('${star.name}が代表に呼ばれた', '${star.name} called up to the national team'),
            tr(
                '${star.name}(${star.age}歳・OVR${shown(star.ovr)})が、夏の国際大会の代表に選ばれた。\n'
                    '送り出すと人気(+3)と本人の気持ち(+6)が上がり、揉まれて伸びることもあるが、けがをして帰ってくることもある。断ると本人の気持ちが下がる(-6)。',
                '${star.name} (age ${star.age}, OVR ${shown(star.ovr)}) was picked for a summer international tournament.\n'
                    'Letting him go raises hype (+3) and his morale (+6), and he may improve, but he could come back hurt. Saying no lowers his morale (-6).'),
            kind: MsgKind.offNational,
            choices: [tr('送り出す', 'Let him go'), tr('休ませたいと断る', 'Decline, he needs rest')],
            player: star.id);
      }
    }
  }

  /// オフの面談: 気持ちの低い選手(契約が続く選手)が、2人まで話をしに来る。乱数は使わない。
  void _offTalks() {
    final top = me.order.take(5).toSet();
    final unhappy = [for (final p in me.roster) if (p.morale < 45 && !expiring.contains(p.id)) p]..sort((a, b) => a.morale.compareTo(b.morale));
    for (final p in unhappy.take(2)) {
      final want = p.morale < 20
          ? tr('「正直、ここを出たいと思っている」', '"Honestly, I want out of here."')
          : !top.contains(p) && shown(p.ovr) >= 65
              ? tr('「来季はもっと出番がほしい。このままでは力を出せない」', '"I need more minutes next season. I can\'t show what I can do like this."')
              : tr('「チームがどこへ向かっているのか、聞かせてほしい」', '"Tell me where this team is headed."');
      _mail(
          Sender.player,
          tr('${p.name}が話をしたいと言ってきた', '${p.name} wants to talk'),
          tr(
              '${p.name}(${p.pos.short}・${p.age}歳・OVR${shown(p.ovr)}・気持ち${p.moraleLabel})$want\n'
                  '約束すると気持ちは大きく上がるが、来季に守れないと本人とチームの気持ちが下がる。説明が通じるかは、これまで約束を守ってきたか(言葉の重み)で決まる。',
              '${p.name} (${p.pos.short}, age ${p.age}, OVR ${shown(p.ovr)}, morale ${p.moraleLabel}) $want\n'
                  'A promise lifts his morale a lot, but breaking it next season hurts him and the team. Whether an explanation lands depends on your track record (Credibility).'),
          kind: MsgKind.offTalk,
          choices: [tr('来季は先発で使うと約束する', 'Promise him a starting role'), tr('トレード先を探すと約束する', 'Promise to find him a trade'), tr('チームの考えを説明する', 'Explain the team plan')],
          player: p.id);
    }
  }

  // ---------------------------------------------------------------- スポンサー契約と命名権

  /// 今シーズンのスポンサー契約(0: なし、1: 決まった額、2: 勝ち数で上乗せ、3: プレーオフで上乗せ)と、結んだシーズン。
  int sponsorDeal = 0;
  int sponsorSeason = 0;

  int get sponsorNow => sponsorSeason == season ? sponsorDeal : 0;

  /// スポンサーの額の単位(10万ドル)。
  int get sponsorUnit => (baseIncome * 0.06).round();

  /// 契約ごとの(はじめから入る額, 条件を満たすと上乗せされる額)。
  (int, int) sponsorTerms(int deal) => switch (deal) {
        1 => (sponsorUnit, 0),
        2 => ((sponsorUnit * 0.4).round(), (sponsorUnit * 1.4).round()),
        3 => ((sponsorUnit * 0.2).round(), (sponsorUnit * 2.2).round()),
        _ => (0, 0),
      };

  static List<String> get sponsorLabels => [tr('なし', 'None'), tr('決まった額', 'Flat fee'), tr('勝ち数で上乗せ', 'Win bonus'), tr('プレーオフで上乗せ', 'Playoff bonus')];

  /// スポンサーの「勝ち数で上乗せ」の目標。方針の宣言やオーナーとの交渉で動く前の、チームの力から決まった勝ち数
  /// (宣言で目標を下げても、スポンサーとの約束は軽くならない)。
  int get sponsorTarget =>
      target +
      switch (declaredNow) {
        2 => 3,
        3 => 6,
        _ => 0,
      } +
      switch (goalStance) {
        1 => 5,
        2 => -4,
        _ => 0,
      };

  /// アリーナの命名権を売ったか、と今の名前。
  bool namingSold = false;
  String arenaName = '';

  /// 命名権で毎シーズン入る額(10万ドル)。
  int get namingIncome => (sponsorUnit * 0.8).round();

  static List<String> get _namingCompanies => [
        tr('ソラリ通信', 'Solari Telecom'),
        tr('カザミ電機', 'Kazami Electric'),
        tr('ナギサ食品', 'Nagisa Foods'),
        tr('ハヤテ自動車', 'Hayate Motors'),
        tr('ミナモ銀行', 'Minamo Bank'),
        tr('ツバサ航空', 'Tsubasa Air'),
        tr('イブキ製薬', 'Ibuki Pharma'),
      ];

  /// シーズン前の、スポンサーと命名権の申し出(乱数は使わない)。
  void _askSponsor() {
    final (a, _) = sponsorTerms(1);
    final (b0, b1) = sponsorTerms(2);
    final (c0, c1) = sponsorTerms(3);
    _mail(
        Sender.owner,
        tr('$season年目のスポンサーの申し出', 'Year $season sponsor offers'),
        tr(
            '3社から申し出が来ている。開幕までに1つ選ぶ(答えなければ断ったことになる)。\n'
                '・決まった額: ${money(a)}\n'
                '・勝ち数で上乗せ: ${money(b0)}、勝ち数の目標に届けば${money(b1)}を上乗せ\n'
                '・プレーオフで上乗せ: ${money(c0)}、プレーオフに出れば${money(c1)}を上乗せ\n'
                '入るのはシーズンの終わり(収支に入る)。',
            'Three companies made offers. Pick one before opening night (no answer means you declined).\n'
                '- Flat fee: ${money(a)}\n'
                '- Win bonus: ${money(b0)}, plus ${money(b1)} if you hit the win target\n'
                '- Playoff bonus: ${money(c0)}, plus ${money(c1)} if you make the playoffs\n'
                'Paid at season end (counts toward the books).'),
        kind: MsgKind.sponsor,
        choices: [tr('決まった額', 'Flat fee'), tr('勝ち数で上乗せ', 'Win bonus'), tr('プレーオフで上乗せ', 'Playoff bonus'), tr('断る', 'Decline')]);
    if (!namingSold && season >= 2 && season % 3 == 2) {
      final company = _namingCompanies[(seed + season) % _namingCompanies.length];
      _mail(
          Sender.owner,
          tr('アリーナの命名権を買いたいという会社がある', 'A company wants arena naming rights'),
          tr(
              '$companyが、アリーナの名前を「$companyアリーナ」にしたいと言っている。\n'
                  '売ると毎シーズン${money(namingIncome)}が入る(ずっと続く)。ただ、古くからのファンは嫌がり、すぐ人気-4。売ったら戻せない。',
              '$company wants to rename the arena "$company Arena".\n'
                  'Selling brings in ${money(namingIncome)} every season, forever. Longtime fans will hate it: hype -4 right away. It cannot be undone.'),
          kind: MsgKind.naming,
          choices: [tr('売る', 'Sell'), tr('売らない', 'Keep the name')]);
    }
  }

  /// シーズンの終わりに、スポンサーと命名権の額を収入に入れる。
  void _sponsorIncome(int res) {
    final d = sponsorNow;
    if (d != 0) {
      final (base, bonus) = sponsorTerms(d);
      final hit = switch (d) {
        2 => me.wins >= sponsorTarget,
        3 => res >= 1,
        _ => false,
      };
      final v = base + (hit ? bonus : 0);
      _earn(Income.sponsor, v);
      final cond = d == 2 ? tr('(目標$sponsorTarget勝に対して${me.wins}勝)', ' (${plural(me.wins, 'win')} vs. target of $sponsorTarget)') : '';
      _mail(
          Sender.owner,
          tr('スポンサーから${money(v)}', '${money(v)} from the sponsor'),
          tr('「${sponsorLabels[d]}」の契約。${bonus == 0 ? '' : hit ? '条件を満たし、上乗せが付いた$cond。' : '条件に届かず、上乗せは無かった$cond。'}',
              '"${sponsorLabels[d]}" deal.${bonus == 0 ? '' : hit ? ' Target met, bonus paid$cond.' : ' Target missed, no bonus$cond.'}'));
      sponsorDeal = 0;
    }
    if (namingSold) _earn(Income.sponsor, namingIncome);
  }

  // ---------------------------------------------------------------- 他チームからの電話

  /// オフの契約の時期に、ほかの GM から電話で届いたトレードの申し込み(2件まで)。
  List<TradeOffer> calls = [];

  /// 契約の時期の始めに、ほかの GM から電話が来る。トレードブロックの選手への申し込みが先。
  /// 申し込みを作るのに、リーグとは別の乱数で相手の順を決める(受けなければ何も変わらない)。
  void _makeCalls() {
    calls = [];
    final r = Rng(seed * 2027 + season * 53 + 7);
    final others = [for (var i = 0; i < teams.length; i++) if (i != mine) i];
    r.shuffle(others);
    final used = <int>{};
    for (final id in tradeBlock.where((id) => me.roster.any((p) => p.id == id))) {
      for (final t in others) {
        if (used.contains(t)) continue;
        final o = blockOfferFrom(teams, picks, mine, t, id, season, hardness: _hard(t), seen: _eyeFn(t), fashion: fashion);
        if (o != null && judge(o).ok) {
          calls.add(o);
          used.add(t);
          break;
        }
      }
      if (calls.length >= 2) break;
    }
    for (final t in others) {
      if (calls.length >= 2) break;
      if (used.contains(t)) continue;
      final o = makeIncomingOffer(teams, picks, mine, t, season, hardness: _hard(t), seen: _eyeFn(t), fashion: fashion);
      // 同じ選手への申し込みは重ねない
      // 契約の話し合い中の選手など、今は成り立たない申し込みは掛けてこない
      if (o == null || calls.any((c) => c.give.any(o.give.contains)) || !judge(o).ok) continue;
      calls.add(o);
      used.add(t);
    }
    for (final o in calls) {
      final give = [for (final id in o.give) me.roster.where((p) => p.id == id).firstOrNull?.name ?? ''].join(tr('・', ', '));
      _mail(Sender.league, tr('${teams[o.partner].def.short}の GM から電話', 'Call from the ${teams[o.partner].def.short} GM'),
          tr('$giveが欲しいという。進行の画面の「他チームからの電話」で中身を見て返事できる。', 'They want $give. See the details and reply under "Calls from other teams" on the progress screen.'));
    }
  }

  /// 電話の申し込みが、まだ成り立つか(出す選手も受け取る選手も、それぞれのチームにいる)。
  bool callValid(TradeOffer o) =>
      o.give.every((id) => me.roster.any((p) => p.id == id)) &&
      o.get.every((id) => teams[o.partner].roster.any((p) => p.id == id)) &&
      o.getPicks.every((i) => i >= 0 && i < picks.length && picks[i].owner == o.partner) &&
      o.givePicks.every((i) => i >= 0 && i < picks.length && picks[i].owner == mine);

  /// 電話の申し込みを受ける。成立したら true。
  bool acceptCall(int i) {
    if (i < 0 || i >= calls.length || phase != Phase.contracts) return false;
    final o = calls[i];
    if (!callValid(o)) {
      calls = [...calls]..removeAt(i);
      return false;
    }
    final ok = propose(o);
    calls = [for (final x in calls) if (x != o && callValid(x)) x];
    if (ok) tradeBlock.removeWhere((id) => o.give.contains(id));
    return ok;
  }

  void declineCall(int i) {
    if (i < 0 || i >= calls.length) return;
    calls = [...calls]..removeAt(i);
  }

  // ---------------------------------------------------------------- 大物の勧誘

  /// このオフに会いに行った大物(選手の id → 話したこと。[pitchLines] の番号)。
  Map<int, int> pitches = {};

  /// 1オフに会える大物の数。
  static const pitchMax = 2;

  static List<String> get pitchLines => [tr('優勝を狙えるチームだ', 'We can win a title'), tr('主役として使う', 'You will be our star'), tr('この街で長くやってほしい', 'Make this city your home')];

  /// 会いに行けない理由(行けるなら null)。
  String? pitchProblem(Player p) {
    if (phase != Phase.contracts || faDay >= faDays) return tr('会いに行けるのは、自由契約の日が残っているあいだ', 'Meetings only while free agency days remain');
    if (!isBigFa(p)) return tr('会いに行けるのは大物(最低年俸より高く求める選手)だけ', 'Only for top free agents (asking above the minimum)');
    if (pitches.containsKey(p.id)) return tr('もう会った', 'Already met');
    if (pitches.length >= pitchMax) return tr('このオフに会えるのは$pitchMax人まで', 'Max ${plural(pitchMax, 'meeting')} this offseason');
    return null;
  }

  /// 話が本当らしく聞こえるか(優勝: 戦力が10位以内、主役: 自分より力が上の選手が2人まで、街: 人気が50以上)。
  bool pitchCredible(Player p, int kind) => switch (kind) {
        0 => strengthRank(mine) < 10,
        1 => me.roster.where((x) => x.ovr > p.ovr && !expiring.contains(x.id)).length < 3,
        _ => hype >= 50,
      };

  /// 話が選手の大事にしていることに合うか(勝ちたい→優勝、お金→主役、忠誠・地元っ子→街)。
  bool pitchFits(Player p, int kind) {
    final pers = personalityOf(p);
    return switch (kind) {
      0 => pers.value == Value.win,
      1 => pers.value == Value.money,
      _ => pers.value == Value.loyal || pers.traits.contains(Trait.hometown),
    };
  }

  /// 勧誘で上がった関心(会っていなければ 0)。
  int pitchBonus(Player p) {
    final k = pitches[p.id];
    if (k == null) return 0;
    final fits = pitchFits(p, k), credible = pitchCredible(p, k);
    return fits && credible ? 14 : fits ? 4 : credible ? 5 : -3;
  }

  /// 会ったときの選手の様子。
  String pitchReaction(Player p) {
    final b = pitchBonus(p);
    return b >= 14
        ? tr('身を乗り出して聞いていた', 'He leaned in, all ears')
        : b >= 5
            ? tr('うなずいていた', 'He nodded along')
            : b >= 0
                ? tr('表情を変えなかった', 'He showed no reaction')
                : tr('首をかしげていた(口だけだと思われた)', 'He looked doubtful (thinks it is just talk)');
  }

  /// 大物に会いに行く。乱数は使わない(会わなければ何も変わらない)。
  void pitch(int id, int kind) {
    final p = freeAgents.where((x) => x.id == id).firstOrNull;
    if (p == null || kind < 0 || kind >= pitchLines.length || pitchProblem(p) != null) return;
    pitches = {...pitches, id: kind};
  }

  // ---------------------------------------------------------------- 若手の指導役

  /// 指導役の組(ベテランの id、若手の id)。次のオフの伸びで答えが出て、空になる。
  List<int> mentor = [];

  /// 指導役になれるベテラン(29歳から)と、教わる若手(24歳まで)。
  bool mentorVet(Player p) => p.age >= 29;
  bool mentorYoung(Player p) => p.age <= 24;

  /// 指導役を付けられない理由(付けられるなら null)。
  String? mentorProblem(Player vet, Player young) {
    if (phase != Phase.contracts && phase != Phase.preseason) return tr('指導役はオフとシーズン前に決める', 'Mentors are set in the offseason and preseason');
    if (!me.roster.contains(vet) || !me.roster.contains(young)) return tr('自分のチームの選手だけ', 'Your own players only');
    if (!mentorVet(vet)) return tr('指導役は29歳からの選手', 'Mentors must be 29 or older');
    if (!mentorYoung(young)) return tr('教わるのは24歳までの選手', 'Mentees must be 24 or younger');
    if (expiring.contains(vet.id) && phase == Phase.contracts) return tr('契約が切れたベテランは選べない(再契約してから)', 'Veterans with expired deals are not eligible (re-sign first)');
    if (mentorLive) return tr('もう指導役を付けている(外してから)', 'A mentor is already set (remove first)');
    return null;
  }

  /// 指導役の組が生きているか(2人ともまだ自分のチームにいる)。片方がトレード・放出で出たら、組は無かったことになる。
  bool get mentorLive => mentor.length == 2 && mentor.every((id) => me.roster.any((p) => p.id == id));

  /// 指導役のベテランが若手を伸ばす見込み(性格で変わる)。
  double mentorChance(Player vet) =>
      (0.45 + (hasTrait(vet, Trait.leader) ? 0.2 : 0) + (hasTrait(vet, Trait.grinder) ? 0.1 : 0) - (hasTrait(vet, Trait.troublemaker) ? 0.3 : 0)).clamp(0.1, 0.8);

  /// 指導役を付ける。ベテランは頼られて気持ちが上がる。
  void setMentor(int vetId, int youngId) {
    final vet = me.roster.where((p) => p.id == vetId).firstOrNull;
    final young = me.roster.where((p) => p.id == youngId).firstOrNull;
    if (vet == null || young == null || mentorProblem(vet, young) != null) return;
    mentor = [vetId, youngId];
    vet.morale = (vet.morale + 5).clamp(0, 100);
    young.morale = (young.morale + 2).clamp(0, 100);
  }

  /// 指導役を外す(気持ちは戻さない)。
  void clearMentor() {
    if (phase != Phase.contracts && phase != Phase.preseason) return;
    mentor = [];
  }

  /// オフの伸びのあとに、指導役の答えを出す。リーグの乱数は使わない(付けていなければ何も変わらない)。
  void _runMentor() {
    if (mentor.length != 2) return;
    final young = me.roster.where((p) => p.id == mentor[1]).firstOrNull;
    // ベテランは自分のチームにいるときだけ(引退したばかりなら、教えた分は残る)
    final vet = me.roster.where((p) => p.id == mentor[0]).firstOrNull;
    final gone = vet == null && teams.any((t) => t.roster.any((p) => p.id == mentor[0]));
    mentor = [];
    if (young == null || gone) return;
    final r = Rng(seed * 3307 + season * 97 + young.id);
    final chance = vet == null ? 0.45 : mentorChance(vet);
    final who = vet?.name ?? tr('指導役', 'The mentor');
    if (young.ovr < young.pot && r.chance(chance)) {
      young
        ..ovr = (young.ovr + 1).clamp(35, 99)
        ..lastDelta = young.lastDelta + 1;
      news.add(tr('$whoの指導で、${young.name}が伸びた(OVR+1)', '${young.name} improved under $who (OVR +1)'));
    } else if (vet != null && hasTrait(vet, Trait.troublemaker)) {
      young.morale = (young.morale - 5).clamp(0, 100);
      news.add(tr('$whoの指導は、${young.name}に合わなかった', '$who was a bad fit as mentor for ${young.name}'));
    } else {
      news.add(tr('$whoが${young.name}に付いたが、目に見える伸びは無かった', '$who mentored ${young.name}, with no visible progress'));
    }
  }

  // ---------------------------------------------------------------- 方針の宣言

  /// 今シーズンの方針の宣言(0: なし、1: 優勝を狙う、2: 若手を育てる、3: 立て直す)と、宣言したシーズン。
  int declared = 0;
  int declaredSeason = 0;

  static List<String> get declareLabels => [tr('宣言しない', 'No statement'), tr('優勝を狙う', 'Win now'), tr('若手を育てる', 'Develop youth'), tr('立て直す', 'Rebuild')];

  /// 今シーズンの宣言(シーズンが違えば 0)。
  int get declaredNow => declaredSeason == season ? declared : 0;

  void _askDeclare() {
    _mail(
        Sender.owner,
        tr('$season年目の方針を宣言するか', 'Year $season: state your goal?'),
        tr(
            'オーナーと記者が、今シーズンの方針を聞いている。開幕までに答える(答えなければ宣言しない)。\n'
                '・優勝を狙う: すぐ人気+3。プレーオフの2回戦に届けば信頼+5、届かなければ-5\n'
                '・若手を育てる: 勝ち数の目標が3つ下がる。25歳以下を先発に2人置けば信頼+4、置けなければ-3\n'
                '・立て直す: 勝ち数の目標が6つ下がり、すぐ人気-3。黒字で終えれば信頼+3',
            'The owner and the press want to know your plan for this season. Answer before opening night (no answer = no statement).\n'
                '- Win now: hype +3 right away. Trust +5 if you reach the Second Round, -5 if not\n'
                '- Develop youth: win target drops by 3. Trust +4 with 2 starters age 25 or under, -3 if not\n'
                '- Rebuild: win target drops by 6, hype -3 right away. Trust +3 if you turn a profit'),
        kind: MsgKind.declare,
        choices: [tr('優勝を狙う', 'Win now'), tr('若手を育てる', 'Develop youth'), tr('立て直す', 'Rebuild'), tr('宣言しない', 'No statement')]);
  }

  /// シーズンの終わりの、宣言の答え合わせ(信頼の増減を返す)。
  int _settleDeclare(int res) {
    final d = declaredNow;
    if (d == 0) return 0;
    final (ok, delta) = switch (d) {
      1 => (res >= 2, res >= 2 ? 5 : -5),
      2 => (goalOk(OwnerGoal(GoalKind.youth)), goalOk(OwnerGoal(GoalKind.youth)) ? 4 : -3),
      _ => (profit >= 0, profit >= 0 ? 3 : 0),
    };
    _mail(Sender.owner, tr('「${declareLabels[d]}」の答え合わせ', 'Review: "${declareLabels[d]}"'),
        tr('${ok ? '宣言どおりのシーズンだった' : '宣言どおりにはいかなかった'}。信頼${delta >= 0 ? '+' : ''}$delta。', '${ok ? 'The season went as promised' : 'The season did not go as promised'}. Trust ${delta >= 0 ? '+' : ''}$delta.'));
    declared = 0;
    return delta;
  }

  // ---------------------------------------------------------------- 記者の順位予想

  /// 順位予想を出したシーズン(このシーズンの予想が [forecast])。
  int forecastSeason = 0;

  /// 自分の地区の、記者の予想の並び(チームの番号、上から)。
  List<int> forecast = [];

  /// 予想への答え(0: まだ・答えていない、1: 覆してみせる、2: 妥当だ)。
  int forecastBet = 0;

  /// 今シーズンの、記者の予想での自分の順位(予想が無ければ 0)。
  int get forecastRank => forecastSeason == season ? forecast.indexOf(mine) + 1 : 0;

  /// シーズン前に、記者が自分の地区の順位を予想する(戦力の順。乱数は使わない)。
  void _makeForecast() {
    final conf = [for (final t in teams) if (t.east == me.east) t.index]..sort((a, b) => strengthRank(a).compareTo(strengthRank(b)));
    forecast = conf;
    forecastSeason = season;
    forecastBet = 0;
    final rank = forecast.indexOf(mine) + 1;
    _mail(
        Sender.press,
        tr('記者の順位予想: ${me.east ? '東' : '西'}地区$rank位', 'Press predictions: ${ordinal(rank)} in the ${me.east ? 'East' : 'West'}'),
        tr(
            '記者たちが$season年目の順位を予想した。${teams[forecast[0]].def.short}が1位、${teams[forecast[1]].def.short}が2位、${teams[forecast[2]].def.short}が3位。'
                'このチームは$rank位という見立て。\n'
                '${rank == 1 ? '「期待に応えてみせる」と答えると、1位で終えたとき人気と信頼が上がり、届かなければ人気が下がる。' : '「覆してみせる」と答えると、予想より上で終えたとき人気と信頼が上がり、届かなければ人気が下がる。'}',
            'The press made its Year $season predictions: ${teams[forecast[0]].def.short} 1st, ${teams[forecast[1]].def.short} 2nd, ${teams[forecast[2]].def.short} 3rd. '
                'They have us finishing ${ordinal(rank)}.\n'
                '${rank == 1 ? 'Answer "We will live up to it" and finishing 1st raises hype and trust; falling short lowers hype.' : 'Answer "We will prove them wrong" and beating the prediction raises hype and trust; falling short lowers hype.'}'),
        kind: MsgKind.forecast,
        choices: rank == 1
            ? [tr('期待に応えてみせる', 'We will live up to it'), tr('妥当な予想だ', 'A fair prediction')]
            : [tr('予想を覆してみせる', 'We will prove them wrong'), tr('妥当な予想だ', 'A fair prediction')]);
  }

  /// シーズンの終わりに、予想と結果を突き合わせる。
  void _settleForecast() {
    final rank = forecastRank;
    if (rank == 0) return;
    final now = confRank;
    final beat = now < rank;
    // 1位の予想には「期待に応える」と答える(1位で終えたら果たした)
    final said = rank == 1 ? tr('期待に応えてみせる', 'We will live up to it') : tr('覆してみせる', 'We will prove them wrong');
    final made = rank == 1 ? now == 1 : beat;
    var note = '';
    if (forecastBet == 1) {
      if (made) {
        hype = (hype + 4).clamp(0, 100);
        trust = (trust + 2).clamp(0, 100);
        note = tr('\n「$said」と言ったとおりになった。人気+4・信頼+2。', '\nYou said "$said" and delivered. Hype +4, trust +2.');
      } else {
        hype = (hype - 3).clamp(0, 100);
        note = tr('\n「$said」と言ったが、届かなかった。人気-3。', '\nYou said "$said" but fell short. Hype -3.');
      }
    }
    _mail(Sender.press, tr('予想は$rank位、結果は$now位', 'Predicted ${ordinal(rank)}, finished ${ordinal(now)}'),
        tr('${beat ? '記者の予想を上回った。' : now == rank ? '記者の予想どおりだった。' : '記者の予想を下回った。'}$note',
            '${beat ? 'Beat the press prediction.' : now == rank ? 'Finished right where the press predicted.' : 'Fell short of the press prediction.'}$note'));
    forecastBet = 0;
  }

  /// 選手の出来事(区切りのあと、1区切りに1つまで。乱数は使わない)。
  /// 1区切り目のあと: 契約最終年の主力、2区切り目のあと: 伸び悩む新人、最後の区切りの前: 34歳以上のベテラン。
  void _storyEvent() {
    final roster = [for (final p in me.roster) if (!storyIds.contains(p.id)) p]..sort((a, b) => b.ovr.compareTo(a.ovr));
    Player? first(bool Function(Player) f) => roster.where(f).firstOrNull;
    if (block == 1) {
      final p = first((p) => p.years == 1 && p.nextSalary == null && shown(p.ovr) >= 68);
      if (p == null) return;
      storyIds = [...storyIds, p.id];
      _mail(
          Sender.player,
          tr('${p.name}、契約最終年に燃える', '${p.name} fired up in contract year'),
          tr('${p.name}(${p.age}歳・OVR${shown(p.ovr)})は今季で契約が切れる。「ここで結果を出して、このチームに残りたい」と話している。どう伝えるか。',
              '${p.name} (age ${p.age}, OVR ${shown(p.ovr)}) is in the last year of his deal. "I want to produce and stay with this team," he says. What do you tell him?'),
          kind: MsgKind.storyContract,
          choices: [
            tr('残ってほしいと伝える(気持ちが上がる)', 'We want you to stay (morale up)'),
            tr('結果を見てからと伝える(気持ちは少し下がるが、延長で上乗せを求めなくなる)', 'Let\'s see how you play (morale down a bit, but he won\'t ask for more in an extension)'),
          ],
          player: p.id);
    } else if (block == 2) {
      final p = first((p) => draftedIds.contains(p.id) && p.exp <= 1 && p.stats.gp >= 5 && p.stats.ppg < 7);
      if (p == null) return;
      storyIds = [...storyIds, p.id];
      _mail(
          Sender.player,
          tr('${p.name}、プロの壁', '${p.name} hits the rookie wall'),
          tr('新人の${p.name}は平均${p.stats.ppg.toStringAsFixed(1)}点と伸び悩み、落ち込んでいる。コーチは「出番か、練習か」と判断を求めている。',
              'Rookie ${p.name} is stuck at ${p.stats.ppg.toStringAsFixed(1)} PPG and feeling down. The coach wants your call: more minutes, or more practice?'),
          kind: MsgKind.storyRookie,
          choices: [
            tr('出番を増やす(控えの1番手に入れる・気持ちが上がる)', 'More minutes (first off the bench, morale up)'),
            tr('じっくり育てる(伸びしろ+2・気持ちは少し下がる)', 'Bring him along slowly (potential +2, morale down a bit)'),
          ],
          player: p.id);
    } else if (block == blocksPerSeason - 1) {
      final p = first((p) => p.age >= 34);
      if (p == null) return;
      storyIds = [...storyIds, p.id];
      _mail(
          Sender.player,
          tr('${p.name}、引退を考えている', '${p.name} is thinking about retiring'),
          tr('${p.age}歳の${p.name}が「今季で区切りをつけるかもしれない」と打ち明けた。若手からの信頼は厚い。',
              '${p.name}, ${p.age}, confided, "This might be my last season." The young guys look up to him.'),
          kind: MsgKind.storyVeteran,
          choices: [tr('もう1年やってほしいと頼む(このオフは引退しない)', 'Ask for one more year (no retirement this offseason)'), tr('本人に任せる', 'Leave it up to him')],
          player: p.id);
    }
  }

  /// MVP争い(いまの成績での順位)。試合の半分以上に出た選手だけ。
  List<(Player, int)> mvpRace({int count = 5}) {
    final min = math.max(1, (roundAt * 0.5).round());
    final all = [
      for (final t in teams)
        for (final p in t.roster)
          if (p.stats.gp >= min) (p, t.index),
    ];
    double score((Player, int) x) => x.$1.stats.ppg + 0.6 * x.$1.stats.rpg + 0.9 * x.$1.stats.apg + teams[x.$2].winPct * 12;
    all.sort((a, b) => score(b).compareTo(score(a)));
    return all.take(count).toList();
  }

  /// 今シーズンのオールスター(選手の id)。
  List<int> allStarIds = [];

  /// オールスターを選ぶ(シーズンの半分、41試合のあと)。地区ごとに12人。
  // ---------------------------------------------------------------- 入れ替え権

  /// 入れ替え権([その年, 権利を持つチーム, 入れ替えの相手のチーム])。ドラフトの順が決まったときに使う。
  List<List<int>> swaps = [];

  /// その年の1巡目の指名権の番号(無ければ -1)。
  int _firstRound(int s, int from) => picks.indexWhere((p) => p.season == s && p.round == 1 && p.from == from);

  /// ドラフトの順が決まったあと、入れ替え権を使う。権利を持つチームが自分の1巡目を持ったままで、相手の1巡目のほうが上位なら入れ替える。
  void _applySwaps() {
    for (final s in swaps.where((x) => x[0] == season)) {
      final h = _firstRound(season, s[1]), t = _firstRound(season, s[2]);
      if (h < 0 || t < 0 || picks[h].owner != s[1]) continue;
      final ph = order.indexOf(h), pt = order.indexOf(t);
      if (ph < 0 || pt < 0 || pt >= ph) continue;
      final tOwner = picks[t].owner;
      picks[t].owner = s[1];
      picks[h].owner = tOwner;
      _log(tr('入れ替え権: ${teams[s[1]].def.short}が${teams[s[2]].def.short}の1巡目(${pt + 1}番目)と自分の1巡目(${ph + 1}番目)を入れ替えた',
          'Pick swap: ${teams[s[1]].def.short} swapped its 1st-rounder (No. ${ph + 1}) for ${teams[s[2]].def.short}\'s (No. ${pt + 1})'));
    }
    swaps.removeWhere((x) => x[0] <= season);
  }

  // ---------------------------------------------------------------- 締め切り日

  /// 締め切り日のまとめ(朝・昼・夕・直前の4つに分けて、今季のトレードを時間順に見せる)。乱数は使わない。
  void _deadlineDay() {
    // ログの頭(「n年目 」/「Year n: 」)。英語で遊んだ回と日本語で遊んだ回が混ざっても、どちらも拾う
    // 「年目」「トレード」は \u で書く(読み戻す鍵で、画面に出す文ではない)
    final heads = ['$season\u5e74\u76ee ', 'Year $season: '];
    // ニュースは新しい順。今季のトレードを時間順(古い順)に並べる
    final trades = [
      for (final l in log.reversed)
        for (final h in heads)
          if (l.startsWith('$h\u30c8\u30ec\u30fc\u30c9') || l.startsWith('${h}Trade')) l.substring(h.length),
    ];
    final slots = [tr('朝', 'Morning'), tr('昼', 'Midday'), tr('夕', 'Evening'), tr('直前', 'Final hour')];
    final buf = StringBuffer(tr('トレードの締め切り日。動きを時間順に。\n', 'Trade deadline day. The moves, in order.\n'));
    for (var i = 0; i < slots.length; i++) {
      final from = trades.length * i ~/ slots.length, to = trades.length * (i + 1) ~/ slots.length;
      final part = trades.sublist(from, to);
      buf.writeln(tr('\n【${slots[i]}】${part.isEmpty ? '目立った動きはなかった' : ''}', '\n[${slots[i]}]${part.isEmpty ? ' Nothing notable' : ''}'));
      for (final t in part.take(3)) {
        buf.writeln(tr('・$t', '- $t'));
      }
      if (part.length > 3) buf.writeln(tr('・ほか${part.length - 3}件', '- ${part.length - 3} more'));
    }
    _mail(Sender.league, tr('締め切り日のまとめ', 'Deadline day recap'), buf.toString().trim());
    _log(tr('トレードの締め切りを迎えた(今季のトレード${trades.length}件)', 'Trade deadline passed (${plural(trades.length, 'trade')} this season)'));
  }

  // --- 締め切りの競り合い(2026-11-21 の作り込み T-5) ---

  /// 締め切りの目玉(ほかのチームの選手。選手の id → (いたチーム, 関心のあるチームの数))。
  Map<int, (int, int)> hotTargets = {};

  /// 締め切りの1区切り前に、目玉を知らせる。自分の選手は関心のあるチームの数、ほかのチームの選手は今のいちばん高い案のうわさ。
  void _announceHot() {
    hotTargets = {};
    if (!canTrade) return;
    // 自分の選手: 申し込みの来る数(3チーム以上なら目玉)
    final mineTop = [...me.roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
    for (final p in mineTop.take(6)) {
      if (expiring.contains(p.id) || optionPending.contains(p.id)) continue;
      final n = [
        for (var t = 0; t < teams.length; t++)
          if (t != mine && blockOfferFrom(teams, picks, mine, t, p.id, season, hardness: _hard(t), seen: _eyeFn(t), fashion: fashion) != null) t,
      ].length;
      if (n >= 3) {
        _mail(Sender.staff, tr('目玉: ${p.name}に$nチームが関心', 'Hot name: ${plural(n, 'team')} want ${p.name}'),
            tr('締め切りを前に、${p.name}に$nチームが関心を持っている。トレードブロックに載せて申し込みを集めれば、並べて比べられる。待つと、ほかの選手に乗り換えるチームも出てくる。',
                'Ahead of the deadline, ${plural(n, 'team')} are interested in ${p.name}. Put him on the trade block and gather offers to compare them. Wait, and some teams will move on to other targets.'),
            player: p.id);
      }
    }
    // ほかのチームの目玉: 立て直し中・お金に困っている・もめているチームの主力
    final buyers = [for (final t in teams) if (t.index != mine && t.mode == TeamMode.contend) t.index];
    final cands = <(Player, int)>[];
    for (final t in teams) {
      if (t.index == mine) continue;
      final selling = t.mode == TeamMode.rebuild || t.mode == TeamMode.cutCost || feudOf(t) != null;
      if (!selling) continue;
      for (final p in t.roster) {
        if (p.ovr >= 74 && p.age >= 25) cands.add((p, t.index));
      }
    }
    cands.sort((a, b) => b.$1.ovr.compareTo(a.$1.ovr));
    for (final (p, t) in cands.take(3)) {
      final n = (buyers.length).clamp(2, 6);
      hotTargets[p.id] = (t, n);
      // いちばん高い案のうわさ(優勝を狙うチームのうち、出せる案があるところ)
      String best = tr('1巡目と若手くらい', 'a 1st-rounder and a young player');
      for (final b in buyers) {
        final o = findPackage(teams, picks, b, t, get: [p.id], nowSeason: season);
        if (o == null) continue;
        final k = o.give.length + o.givePicks.length;
        best = tr('${o.givePicks.isNotEmpty ? '指名権' : '選手'}を含めて$k件くらい', 'about $k pieces, ${o.givePicks.isNotEmpty ? 'picks' : 'players'} included');
        break;
      }
      _mail(Sender.league, tr('締め切りの目玉: ${p.name}(${teams[t].def.short})', 'Deadline target: ${p.name} (${teams[t].def.short})'),
          tr('${p.name}に$nチームほどが関心を持っているらしい。今のいちばん高い案は、$bestといううわさだ(外れることもある)。締め切りまでに取らなければ、ほかのチームへ行く。',
              'About ${plural(n, 'team')} are said to be interested in ${p.name}. Word is the best offer so far is $best (rumors can be wrong). If you do not land him by the deadline, he goes elsewhere.'),
          player: p.id);
    }
  }

  /// 締め切りの日に、まだ動いていない目玉を、関心のあったチームが取っていく(競り負け)。
  void _rivalsTakeHot() {
    for (final e in hotTargets.entries) {
      final (from, _) = e.value;
      final owner = teams[from];
      final p = owner.roster.where((x) => x.id == e.key).firstOrNull;
      if (p == null) continue; // もう動いた(自分が取った・ほかで動いた)
      // 取りに行くのは、そのポジションの選手が少ない(2人まで)優勝を狙うチームから(先発が偏らないように)
      int count(int t) => teams[t].roster.where((x) => x.pos == p.pos).length;
      final buyers = [for (final t in teams) if (t.index != mine && t.index != from && t.mode == TeamMode.contend && count(t.index) <= 2) t.index]
        ..sort((a, b) => count(a).compareTo(count(b)));
      for (final b in buyers) {
        final o = findPackage(teams, picks, b, from, get: [p.id], nowSeason: season);
        if (o == null) continue;
        // 両チームとも、どのポジションにも選手が残る取引だけ(ポジションが空くと試合にならない)
        if (!_keepsPositions(b, o.give, [p]) || !_keepsPositions(from, [p.id], [for (final id in o.give) ...teams[b].roster.where((x) => x.id == id)])) continue;
        _logTrade(b, o);
        applyTrade(teams, picks, b, o);
        _log(tr('競り合い: ${p.name}は${teams[b].def.short}へ(締め切りの目玉)', 'Bidding war: ${p.name} goes to ${teams[b].def.short} (deadline target)'));
        break;
      }
    }
    hotTargets = {};
  }

  /// [team] が [outIds] を出して [incoming] を受け取っても、どのポジションにも選手が残るか。
  bool _keepsPositions(int team, List<int> outIds, List<Player> incoming) {
    final after = [...teams[team].roster.where((x) => !outIds.contains(x.id)), ...incoming];
    return Pos.values.every((pos) => after.any((x) => x.pos == pos));
  }

  /// 締め切り前の最後の区切りの前に、知らせを出す。
  void _deadlineWarning() {
    _mail(Sender.league, tr('トレードの締め切りが近い', 'Trade deadline approaching'),
        tr('このあとの区切りでトレードの締め切りを迎える。補強やトレードを動かすなら、いまのうち。', 'The trade deadline hits during the next stretch. If you want to make a move, now is the time.'));
  }

  // ---------------------------------------------------------------- カップ戦

  /// 歴代のカップ戦の結果(シーズン・優勝・準優勝のチーム)。
  List<List<int>> cupHistory = [];

  /// 今季のカップ戦の8チーム(41試合のあと、地区の上位4チームずつ)。
  List<int> cupField = [];

  /// 今季のカップ戦の経過(例: 準々決勝の勝ち上がり。チームの番号を勝者の順に)。
  List<int> cupRounds = [];

  /// 41試合のあと、地区の上位4チームずつ(8チーム)で1試合勝負のトーナメントを行う。82試合には数えない。
  /// 勝敗は専用の乱数で決める(リーグの続きを変えない)。優勝は賞金と人気が入る。
  void _runCup() {
    final r = Rng(seed * 131 + season * 977 + 5);
    final east = [for (final t in standings(teams, east: true).take(4)) t.index];
    final west = [for (final t in standings(teams, east: false).take(4)) t.index];
    cupField = [...east, ...west];
    int play(int a, int b) => r.chance(winChance(teams[a].strength, teams[b].strength)) ? a : b;
    final rounds = <int>[];
    int bracket(List<int> g) {
      final a = play(g[0], g[3]), b = play(g[1], g[2]);
      rounds.addAll([a, b]);
      final w = play(a, b);
      rounds.add(w);
      return w;
    }

    final e = bracket(east), w = bracket(west);
    final champ = play(e, w);
    final runnerUp = champ == e ? w : e;
    rounds.add(champ);
    cupRounds = rounds;
    cupHistory.add([season, champ, runnerUp]);
    if (cupField.contains(mine)) {
      final prize = champ == mine ? capScaled(40) : runnerUp == mine ? capScaled(20) : capScaled(8);
      _earn(Income.cup, prize);
      hype = (hype + (champ == mine ? 4 : runnerUp == mine ? 2 : 1)).clamp(0, 100);
    }
    _log(tr('カップ戦: ${teams[champ].def.short}が優勝(決勝の相手は${teams[runnerUp].def.short})${champ == mine ? '。賞金${money(capScaled(40))}' : ''}',
        'Cup: ${teams[champ].def.short} won (beat ${teams[runnerUp].def.short} in the final)${champ == mine ? '. Prize ${money(capScaled(40))}' : ''}'));
    if (champ == mine) _mail(Sender.owner, tr('カップ戦の優勝', 'Cup champions'), tr('カップ戦で優勝した。賞金と人気が入った。', 'We won the Cup. Prize money and hype are in.'));
  }

  void _pickAllStars() {
    allStarIds = [];
    final race = mvpRace(count: 300);
    for (final east in [true, false]) {
      final picks = race.where((x) => teams[x.$2].east == east).take(12);
      for (final (p, _) in picks) {
        allStarIds.add(p.id);
        p.allStars++;
      }
    }
    final mine = [for (final p in me.roster) if (allStarIds.contains(p.id)) p];
    for (final p in mine) {
      p.morale = (p.morale + 10).clamp(0, 100);
    }
    _log(tr('オールスター: 東西24人が決まった${mine.isEmpty ? '' : '(${me.def.short}から${mine.map((p) => p.name).join('・')})'}',
        'All-Star: 24 players named${mine.isEmpty ? '' : ' (${me.def.short}: ${mine.map((p) => p.name).join(', ')})'}'));
    _mail(
        Sender.league,
        tr('オールスターの選手が決まった', 'All-Stars announced'),
        mine.isEmpty
            ? tr('今年は${me.def.short}から選ばれた選手はいなかった。', 'Nobody from ${me.def.short} was picked this year.')
            : tr('${mine.map((p) => p.name).join('・')}が選ばれた。本人たちの気持ちも上がっている。', '${mine.map((p) => p.name).join(', ')} made it. Their morale is up.'));
  }

  /// 区切りのあとに届く知らせ(出番の不満・トレードの希望・MVP争い・オーナーの声)。
  // ---------------------------------------------------------------- 報道

  /// 自分のチームの見出し(新しいものが先頭。最大12)。
  List<String> headlines = [];

  /// 区切りのあとに、自分のチームの見出しを作る(乱数を使わない)。
  void _makeHeadlines() {
    final out = <String>[];
    final st = standings(teams, east: me.east);
    final rank = st.indexWhere((t) => t.index == mine) + 1;
    if (me.streak >= 5) out.add(tr('${me.def.short}が${me.streak}連勝、勢いが止まらない', '${me.def.short} win ${me.streak} straight and keep rolling'));
    if (me.streak <= -4) out.add(tr('${me.def.short}が${-me.streak}連敗、チームに重い空気', '${me.def.short} drop ${-me.streak} straight, a heavy mood in the locker room'));
    if (rank == 1 && roundAt >= 20) out.add(tr('${me.def.short}が${me.east ? '東' : '西'}地区の首位に立つ', '${me.def.short} take 1st in the ${me.east ? 'East' : 'West'}'));
    if (rank > playInSeeds && roundAt >= 40) out.add(tr('${me.def.short}、プレーオフ圏外で苦しい戦い', '${me.def.short} struggling outside the playoff picture'));
    final star = me.roster.where((p) => p.injured > 0 && p.ovr >= 70).toList()..sort((a, b) => b.ovr.compareTo(a.ovr));
    if (star.isNotEmpty) out.add(tr('主力の${star.first.name}が${star.first.injuryText.isEmpty ? 'けが' : star.first.injuryText}', 'Key player ${star.first.name}: ${star.first.injuryText.isEmpty ? 'injured' : star.first.injuryText}'));
    if (hype >= 75) out.add(tr('人気が沸騰、チケットは売り切れ続出', 'Hype is through the roof, sellouts every night'));
    if (hype <= 25) out.add(tr('客席に空席目立つ、人気の低迷が続く', 'Empty seats everywhere as hype keeps sliding'));
    final unhappy = me.roster.where((p) => p.morale < 25 && p.ovr >= 62).toList();
    if (unhappy.isNotEmpty) out.add(tr('${unhappy.first.name}に不満の声、移籍の観測も', '${unhappy.first.name} unhappy, trade talk swirling'));
    if (out.isEmpty) out.add(tr('${me.def.short}は${me.wins}勝${me.losses}敗(地区$rank位)、静かな区切り', '${me.def.short} at ${me.wins}-${me.losses} (${ordinal(rank)} in conf.), a quiet stretch'));
    headlines = [...out.map((h) => tr('$season年目・$roundAt試合: $h', 'Yr $season, game $roundAt: $h')), ...headlines].take(12).toList();
  }

  /// リーグの話題(週ごとのニュース欄)。乱数を使わず、いまの成績から作る。
  /// 地区の首位争い・連勝と連敗・得点王争い・記録的なペース・締め切り前のうわさ。
  List<String> get leagueColumn {
    if (phase != Phase.season || roundAt == 0) return const [];
    final out = <String>[];
    for (final east in const [true, false]) {
      final conf = teams.where((t) => t.east == east).toList()
        ..sort((a, b) {
          final c = b.winPct.compareTo(a.winPct);
          return c != 0 ? c : b.wins.compareTo(a.wins);
        });
      if (conf.length < 2) continue;
      final top = conf[0], second = conf[1];
      final gap = ((top.wins - top.losses) - (second.wins - second.losses)) / 2;
      final g = gap == gap.roundToDouble() ? '${gap.round()}' : gap.toStringAsFixed(1);
      out.add(tr('${east ? '東' : '西'}地区: ${top.def.short}が${top.wins}勝${top.losses}敗で首位${gap >= 3 ? '(2位に$gゲーム差)' : gap <= 0 ? '(${second.def.short}と並ぶ)' : '。${second.def.short}が$gゲーム差で追う'}',
          '${east ? 'East' : 'West'}: ${top.def.short} lead at ${top.wins}-${top.losses}${gap >= 3 ? ' ($g GB ahead of 2nd)' : gap <= 0 ? ' (tied with ${second.def.short})' : '. ${second.def.short} trail by $g GB'}'));
    }
    final hot = [for (final t in teams) if (t.streak.abs() >= 5) t]..sort((a, b) => b.streak.abs().compareTo(a.streak.abs()));
    for (final t in hot.take(2)) {
      out.add(t.streak > 0
          ? tr('${t.def.short}が${t.streak}連勝中。勢いが止まらない', '${t.def.short} have won ${t.streak} straight. Red hot')
          : tr('${t.def.short}が${-t.streak}連敗。出口が見えない', '${t.def.short} have lost ${-t.streak} straight. No end in sight'));
    }
    final minGp = math.max(3, (roundAt * 0.5).round());
    final all = [
      for (final t in teams)
        for (final p in t.roster)
          if (p.stats.gp >= minGp) (p, t),
    ];
    if (all.length >= 2) {
      final byPts = [...all]..sort((a, b) => b.$1.stats.ppg.compareTo(a.$1.stats.ppg));
      final (a, at) = byPts[0];
      final (b, bt) = byPts[1];
      out.add(tr('得点王争い: ${a.name}(${at.def.short})${a.stats.ppg.toStringAsFixed(1)}点、${b.name}(${bt.def.short})${b.stats.ppg.toStringAsFixed(1)}点',
          'Scoring race: ${a.name} (${at.def.short}) ${a.stats.ppg.toStringAsFixed(1)} PPG, ${b.name} (${bt.def.short}) ${b.stats.ppg.toStringAsFixed(1)} PPG'));
      if (a.stats.ppg >= 32) out.add(tr('${a.name}が平均${a.stats.ppg.toStringAsFixed(1)}点。歴史に残るペース', '${a.name} is averaging ${a.stats.ppg.toStringAsFixed(1)} PPG. A historic pace'));
      final byReb = [...all]..sort((x, y) => y.$1.stats.rpg.compareTo(x.$1.stats.rpg));
      if (byReb.first.$1.stats.rpg >= 13.5) {
        out.add(tr('${byReb.first.$1.name}がリバウンド平均${byReb.first.$1.stats.rpg.toStringAsFixed(1)}。ゴール下の王', '${byReb.first.$1.name} is pulling ${byReb.first.$1.stats.rpg.toStringAsFixed(1)} RPG. King of the paint'));
      }
      final byAst = [...all]..sort((x, y) => y.$1.stats.apg.compareTo(x.$1.stats.apg));
      if (byAst.first.$1.stats.apg >= 10.5) {
        out.add(tr('${byAst.first.$1.name}がアシスト平均${byAst.first.$1.stats.apg.toStringAsFixed(1)}。司令塔ぶりが光る', '${byAst.first.$1.name} is dishing ${byAst.first.$1.stats.apg.toStringAsFixed(1)} APG. A true floor general'));
      }
    }
    if (block < tradeDeadlineBlock && roundAt >= 10) {
      final others = [for (final t in teams) if (t.index != mine) t]..sort((a, b) => a.winPct.compareTo(b.winPct));
      // 下位3チームのうち、27歳以上の選手がいる最下位のチーム(若いチームしかいなければ出さない)
      for (final worst in others.take(3)) {
        final star = ([...worst.roster.where((p) => p.age >= 27)]..sort((a, b) => b.ovr.compareTo(a.ovr))).firstOrNull;
        if (star == null) continue;
        out.add(tr('うわさ: 不振の${worst.def.short}が${star.name}(${star.age}歳・OVR${shown(star.ovr)})の放出を探っているとの声',
            'Rumor: struggling ${worst.def.short} are said to be shopping ${star.name} (age ${star.age}, OVR ${shown(star.ovr)})'));
        break;
      }
    }
    return out;
  }

  /// ファンの反応(自分のトレード・補強・指名のたびに足す。新しい順・[fanLimit] 件まで)。「いいねの数|本文」の形。
  List<String> fanPosts = [];
  static const fanLimit = 12;

  static Map<int, List<String>> get _fanLines => {
        2: [
          tr('{x}が来るなんて最高! 今年は行ける', 'Getting {x} is huge! This is our year'),
          tr('GMやるじゃん。{x}は大当たり', 'Nice work, GM. {x} is a home run'),
          tr('{x}を見にチケット取った', 'Just bought tickets to see {x}'),
          tr('この動きは歴史に残る。{x}ようこそ', 'A franchise-changing move. Welcome, {x}'),
        ],
        1: [
          tr('{x}、いい動きだと思う', '{x}? I like this move'),
          tr('{x}は地味に効きそう', '{x} could be a quiet difference-maker'),
          tr('悪くない。{x}に期待', 'Not bad. Excited to see {x}'),
          tr('{x}か。チームに合いそう', '{x}, huh. Seems like a good fit'),
        ],
        0: [
          tr('{x}か…様子見かな', '{x}... wait and see, I guess'),
          tr('{x}、どんな選手なんだろう', 'What kind of player is {x}?'),
          tr('まあ、こんなもんか({x})', 'Meh, about what I expected ({x})'),
          tr('{x}の評価は試合を見てから', 'I will judge {x} once I see him play'),
        ],
        -1: [
          tr('{x}を出すのはもったいない気がする', 'Feels like a waste to give up {x}'),
          tr('うーん、{x}の件はよくわからない', 'Hmm, not sure about the {x} move'),
          tr('GMの考えが見えない({x})', 'What is the GM thinking? ({x})'),
          tr('{x}がいなくなるのは寂しい', 'Gonna miss {x}'),
        ],
        -2: [
          tr('{x}を手放すなんて信じられない', 'Cannot believe we let {x} go'),
          tr('このトレードは失敗だろ…({x})', 'This trade is a disaster... ({x})'),
          tr('{x}を返してくれ', 'Give us {x} back'),
          tr('GM、{x}の件は説明してほしい', 'GM, explain the {x} move. Now'),
        ],
      };

  /// [x] についてのファンの投稿を2つ足す([mood] は -2〜2)。乱数は使わない。
  void _fan(int mood, String x) {
    final lines = _fanLines[mood.clamp(-2, 2)]!;
    final h = (seed + season * 31 + roundAt * 7 + fanPosts.length * 13 + x.length * 5).abs();
    final a = h % lines.length, b = (a + 1 + (h ~/ 7) % (lines.length - 1)) % lines.length;
    for (final (k, i) in [(0, a), (1, b)]) {
      final likes = (12 + (h * 37 + k * 101) % 300) * (mood.abs() + 1);
      fanPosts.insert(0, '$likes|${lines[i].replaceAll('{x}', x)}');
    }
    if (fanPosts.length > fanLimit) fanPosts.removeRange(fanLimit, fanPosts.length);
  }

  /// トレードへの反応。もらう側と出す側のいちばん良い選手の力の差で決める。
  void _fanTrade(TradeOffer o) {
    final give = [for (final id in o.give) teams[mine].roster.where((p) => p.id == id).firstOrNull].nonNulls.toList();
    final get = [for (final id in o.get) teams[o.partner].roster.where((p) => p.id == id).firstOrNull].nonNulls.toList();
    if (give.isEmpty && get.isEmpty) return;
    int best(List<Player> ps) => ps.isEmpty ? 0 : ps.map((p) => shown(p.ovr)).reduce(math.max);
    final d = best(get) - best(give) + (get.length - give.length);
    final mood = d >= 6
        ? 2
        : d >= 2
        ? 1
        : d > -2
        ? 0
        : d > -6
        ? -1
        : -2;
    final x = mood >= 0
        ? (get.isEmpty ? tr('指名権', 'the picks') : ([...get]..sort((a, b) => b.ovr.compareTo(a.ovr))).first.name)
        : ([...give]..sort((a, b) => b.ovr.compareTo(a.ovr))).first.name;
    _fan(mood, x);
  }

  /// 補強(自由契約・申し込みの成立)への反応。力の高い選手だけ。
  void _fanSign(Player p) {
    final o = shown(p.ovr);
    if (o < 70) return;
    _fan(o >= 80 ? 2 : 1, p.name);
  }

  /// ファンの声(人気と勝率から、その場で決まる)。
  String get fanVoice {
    final pct = me.winPct;
    final voices = hype >= 70 && pct >= 0.55
        ? [tr('今年は本当にいける気がする!', 'I really think this is our year!'), tr('毎試合チケットを取るのが大変だよ', 'Tickets are impossible to get'), tr('GMは神様か?', 'Is the GM a genius or what?')]
        : pct < 0.4
            ? [tr('そろそろ立て直しを見せてほしい', 'Time to show us a turnaround'), tr('いつまで待てばいいんだ…', 'How long do we have to wait...'), tr('GM、何か手を打ってくれ', 'GM, do something')]
            : hype <= 30
                ? [tr('最近、試合を見に行かなくなった', 'I stopped going to games lately'), tr('もっとワクワクさせてほしい', 'Give us something to get excited about'), tr('若手に期待してるよ', 'Counting on the young guys')]
                : [tr('まあまあ楽しませてもらってる', 'Pretty fun to watch so far'), tr('次の補強に期待', 'Looking forward to the next signing'), tr('勝ち越しならファンは満足', 'A winning record keeps the fans happy')];
    return voices[(seed + season * 7 + roundAt) % voices.length];
  }

  /// 区切りのあとの記者の質問(3区切りに1回ほど。乱数を使わない)。
  void _pressQuestion() {
    if ((seed + season * 3 + block) % 3 != 0) return;
    final pct = me.winPct;
    final q = pct >= 0.6
        ? tr('好調が続いていますが、今季の目標は優勝ですか?', 'You keep winning. Is the goal a title this season?')
        : pct < 0.4
            ? tr('苦しい戦いが続きます。立て直しの手はありますか?', 'It has been a tough stretch. Any plan to turn it around?')
            : tr('ここまでのチームをどう評価しますか?', 'How would you rate the team so far?');
    _mail(Sender.press, tr('記者の質問', 'Press question'), q,
        kind: MsgKind.press,
        choices: [tr('強気に答える(「優勝を狙う」)', 'Go bold ("we are going for the title")'), tr('慎重に答える(「一試合ずつ」)', 'Play it safe ("one game at a time")'), tr('はぐらかす', 'Dodge the question')]);
  }

  void _mailAfterBlock() {
    _storyEvent();
    _makeHeadlines();
    _pressQuestion();
    final race = mvpRace(count: 5);
    if (race.isNotEmpty) {
      _mail(Sender.league, tr('MVP争い($roundAt試合のあと)', 'MVP race (after ${plural(roundAt, 'game')})'),
          [for (var i = 0; i < race.length; i++) tr('${i + 1}. ${race[i].$1.name}(${teams[race[i].$2].def.short}) ${race[i].$1.stats.line}', '${i + 1}. ${race[i].$1.name} (${teams[race[i].$2].def.short}) ${race[i].$1.stats.line}')].join('\n'));
    }
    // 出番の不満: 力の順位より2つ以上下で、気持ちが下がってきた選手から1人
    final order = me.order;
    final byOvr = [...me.roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
    final waiting = inbox.where((m) => m.needsAnswer).map((m) => m.player).toSet();
    for (var i = 0; i < order.length; i++) {
      final p = order[i];
      final expected = byOvr.indexOf(p);
      if (waiting.contains(p.id) || p.injured > 0) continue;
      if (p.morale < 20) {
        _mail(Sender.player, tr('${p.name}がトレードを希望', '${p.name} requests a trade'),
            tr('${p.name}(OVR${shown(p.ovr)})「このチームでは先が見えない。よそでプレーしたい」', '${p.name} (OVR ${shown(p.ovr)}): "I do not see a future here. I want to play somewhere else."'),
            kind: MsgKind.tradeRequest, choices: [tr('相手を探すと約束する', 'Promise to find a trade'), tr('残ってほしいと伝える', 'Ask him to stay')], player: p.id);
        break;
      }
      if (i >= 5 && expected < 5 && p.morale < 50) {
        _mail(Sender.player, tr('${p.name}が出番を求めている', '${p.name} wants more minutes'),
            tr('${p.name}(OVR${shown(p.ovr)})「自分は先発で出られるはずだ。もっと出番がほしい」', '${p.name} (OVR ${shown(p.ovr)}): "I should be starting. I want more minutes."'),
            kind: MsgKind.minutes, choices: [tr('先発に入れると約束する', 'Promise him a starting spot'), tr('今の役割を続けてもらう', 'Keep his current role')], player: p.id);
        break;
      }
    }
    // オーナー: 目標の勝ち数に遠いとき
    final pace = roundAt == 0 ? 0.0 : me.wins / roundAt * gamesPerSeason;
    if (roundAt >= blockStart(2) && pace < target - 6) {
      _mail(Sender.owner, tr('オーナーから', 'From the owner'),
          tr('このままでは目標の$target勝に届かない(いまの勢いだと${pace.round()}勝)。何か手を打ってほしい。', 'At this rate we will not reach the $target-win target (on pace for ${pace.round()}). Do something.'));
    }
  }

  /// 人気(0〜100)。勝つ・プレーオフに出ると上がる。観客の入りに効く。
  int hype = 50;

  /// メディア好きの主力(上から9人)がいると、シーズンの終わりに人気が上がる(1人+2、2人まで)。
  int get mediaHype => 2 * me.order.take(9).where((p) => hasTrait(p, Trait.media)).length.clamp(0, 2);

  /// 入場料の段階([ticketPrices] の番号)。
  int priceLevel = 1;

  /// 施設の段階([Facility] の順、1〜3)。
  List<int> facilities = [1, 1, 1];

  /// 施設を上げた費用のうち、まだ支出に入れていない分(シーズン前・オフに上げると、次の開幕で入る)。
  int facilityDebt = 0;

  /// オフとシーズン前にコーチを替えた違約金(開幕で支出に入れる)。
  int staffDebt = 0;

  int facilityLevel(Facility f) => f.index < facilities.length ? facilities[f.index].clamp(1, 3) : 1;

  /// 施設の維持費の合計(1シーズン)。
  int get facilityUpkeepTotal => [for (final f in Facility.values) facilityUpkeep[facilityLevel(f)]].fold(0, (a, b) => a + b);

  /// 施設を上げられない理由(上げられるなら null)。
  String? facilityProblem(Facility f) {
    if (phase != Phase.preseason && phase != Phase.contracts) return tr('シーズン前とオフの契約のときに上げられる', 'Upgrades only in the preseason or offseason signings');
    if (facilityLevel(f) >= 3) return tr('これ以上は上げられない', 'Already at max level');
    return null;
  }

  /// 施設を1段上げる。費用は次の開幕(シーズン前ならこの開幕)の支出に入る。
  bool upgradeFacility(Facility f) {
    if (facilityProblem(f) != null) return false;
    while (facilities.length < Facility.values.length) {
      facilities.add(1);
    }
    facilities[f.index] = facilityLevel(f) + 1;
    facilityDebt += facilityUpgradeCost[facilities[f.index]];
    return true;
  }

  /// 医療の施設による、けがの起きやすさと治るまでの倍率。
  double get medicalScale => const [1.0, 1.0, 0.85, 0.7][facilityLevel(Facility.medical)];

  /// 売店の値段の段階([concessionPrices] の番号)。
  int concessionLevel = 1;

  /// 自分のチームの市場の大きさ(スポンサーとグッズに掛かる)。
  /// 街の大きさ(チームの市場の大きさに、このリーグでの土台の倍率を掛ける。D-3)。
  double get market => marketSizes[mine] * leagueBaseOf(seed, mine).market;

  /// 始める前の10年の歴史(古い順。(優勝チーム, ファイナルの相手))。D-3。
  List<(int, int)> prehistory = [];

  /// [t] が最後に優勝してから何年か(始める前の歴史と、このリーグの優勝から。無ければ null = 10年以上)。
  int? yearsSinceTitle(int t) {
    for (var i = champs.length - 1; i >= 0; i--) {
      if (champs[i][1] == t) return season - champs[i][0];
    }
    for (var i = prehistory.length - 1; i >= 0; i--) {
      if (prehistory[i].$1 == t) return season - 1 + (prehistory.length - i);
    }
    return null;
  }

  /// [t] のライバル(始める前の10年で、ファイナルで2回以上当たったチーム)。
  List<int> rivalsOf(int t) {
    final n = <int, int>{};
    for (final (a, b) in prehistory) {
      if (a == t) n[b] = (n[b] ?? 0) + 1;
      if (b == t) n[a] = (n[a] ?? 0) + 1;
    }
    return [for (final e in n.entries) if (e.value >= 2) e.key];
  }

  /// 区切りの終わりの、ファンの気質による人気の動き(D-3)。
  void _fanDrift() {
    final f = leagueBaseOf(seed, mine).fans;
    final pct = me.wins + me.losses == 0 ? 0.5 : me.wins / (me.wins + me.losses);
    final d = switch (f) {
      FanTemper.fair => pct >= 0.6 ? 1 : pct < 0.45 ? -1 : 0,
      FanTemper.loyal => pct < 0.45 ? 1 : 0,
      FanTemper.fickle => pct >= 0.6 ? 3 : pct < 0.45 ? -3 : 0,
    };
    hype = (hype + d).clamp(0, 100);
  }

  /// 今シーズンの収入の内訳([Income] の順)。合計は [revenue]。
  List<int> incomeBy = List.filled(Income.values.length, 0);

  void _earn(Income i, int v) {
    incomeBy[i.index] += v;
    revenue += v;
  }

  /// 勝ち負けによらない1シーズンの収入(放映料・スポンサー・グッズ)。人気と市場の大きさで変わる。
  Map<Income, int> get baseIncomeParts => {
        Income.tv: (baseIncome * 0.45).round(),
        Income.sponsor: (baseIncome * 0.25 * market).round(),
        Income.merch: (baseIncome * 0.20 * market * (0.6 + hype * 0.008)).round(),
      };

  /// 1試合のホームの売店の収入(10万ドル)。
  int get concessionPerGame => (arenaSeats * attendance * concessionPrices[concessionLevel] * capScale / 100000).round();

  /// 今シーズンの収入と支出(10万ドル)。区切りごとに足していく。
  int revenue = 0;
  int costs = 0;
  int get profit => revenue - costs;

  /// 前のシーズンの収支。
  int lastProfit = 0;

  /// 今シーズンのオーナーの目標(勝ち数・収支・もう1つ)。
  List<OwnerGoal> goals = [];

  /// 観客の入り(0.3〜1.0)。人気が高いほど、値段が安いほど入る。
  double get attendance => (0.55 + (facilityLevel(Facility.arena) - 1) * 0.04 + hype * 0.0045 - (ticketPrices[priceLevel] - 100) * 0.003 - (concessionPrices[concessionLevel] - 18) * 0.002).clamp(0.3, 1.0);

  /// 1試合のホームの入場収入(10万ドル)。
  int get gatePerGame => (arenaSeats * attendance * ticketPrices[priceLevel] * capScale / 100000).round();

  void setConcession(int level) {
    if (phase == Phase.over) return;
    concessionLevel = level.clamp(0, concessionPrices.length - 1);
  }

  void setPrice(int level) {
    if (phase == Phase.over) return;
    priceLevel = level.clamp(0, ticketPrices.length - 1);
  }

  /// 目標が果たせているか(シーズン中は見込み)。
  bool goalOk(OwnerGoal g) => switch (g.kind) {
        GoalKind.wins => me.wins >= target,
        GoalKind.profit => _projectedProfit >= 0,
        GoalKind.playoffs => confRank <= playInSeeds && (finals == null || myResult >= 1),
        GoalKind.youth => me.order.take(5).where((p) => p.age <= 25).length >= 2,
        GoalKind.noTax => me.payroll <= taxLine,
      };

  /// シーズンの終わりの収支の見込み(残りの試合を今の入りで数える)。
  int get _projectedProfit {
    // シーズンを閉じたあと(税もプレーオフの収入も入ったあと)と、オフは、そのままの収支
    if ((_booksClosed && phase == Phase.playoffs) || phase == Phase.seasonEnd || phase == Phase.draft || phase == Phase.contracts || phase == Phase.over) return profit;
    // 支出は試合ごとに、年俸・コーチの給料・2ウェイの年俸を入れている(_playRounds と同じ)
    final perGameCost = (me.payroll + me.staffCost + me.twoWay.length * twoWaySalary) / gamesPerSeason;
    final tax = me.payroll > taxLine ? ((me.payroll - taxLine) * 1.5).round() : 0;
    final base = baseIncomeParts.values.fold(0, (a, b) => a + b);
    // シーズンの終わりに入ると決まっている分(スポンサーの決まった額と命名権)
    final sure = (sponsorNow == 0 ? 0 : sponsorTerms(sponsorNow).$1) + (namingSold ? namingIncome : 0);
    if (phase == Phase.preseason) {
      // シーズン前は、開幕から数える今季の見込み(施設の費用・コーチの違約金・施設の維持費は開幕で支出に入る)
      final all = (gamesPerSeason / 2 * (gatePerGame + concessionPerGame) + base - perGameCost * gamesPerSeason).round();
      return all - facilityDebt - staffDebt - facilityUpkeepTotal - tax + sure;
    }
    final left = phase == Phase.season ? gamesPerSeason - roundAt : 0;
    final rest = (left / 2 * (gatePerGame + concessionPerGame) + base * left / gamesPerSeason - perGameCost * left).round();
    return profit + rest - tax + sure;
  }

  /// 1試合ずつ進めたときの、収入と支出の端数(保存しない。開幕で空にする)。
  List<double> _incomeCarry = List.filled(Income.values.length + 1, 0.0);

  /// シーズンの収支を閉じたか(税とプレーオフの収入を入れたあと。開幕で戻す)。
  bool _booksClosed = false;

  /// シーズンの終わりの収支の見込み(画面用)。
  int get projectedProfit => _projectedProfit;

  /// これまでの表彰(古い順)。
  List<Award> awards = [];

  /// [season] の表彰。
  List<Award> awardsOf(int season) => [for (final a in awards) if (a.season == season) a];

  /// 個人成績の上位([key] で並べる。試合の半分以上に出た選手だけ)。
  List<(Player, int)> leaders(double Function(Stats) key, {int count = 5}) {
    final all = [
      for (final t in teams)
        for (final p in t.roster)
          if (p.stats.gp >= math.max(1, (roundAt * 0.5).round())) (p, t.index),
    ]..sort((a, b) => key(b.$1.stats).compareTo(key(a.$1.stats)));
    return all.take(count).toList();
  }

  /// 歴代の優勝([シーズン, 優勝, ファイナルの相手]、古い順)。
  List<List<int>> champs = [];

  /// 殿堂(古い順)。
  List<HallEntry> hall = [];

  /// 殿堂に入る点。表彰・オールスター・優勝・通算得点から。
  int hallScore(Player p) {
    var n = p.allStars + p.careerTotals.pts ~/ 4000;
    for (final a in awards.where((a) => a.player == p.id)) {
      n += switch (a.kind) {
        AwardKind.mvp => 6,
        AwardKind.finalsMvp => 3,
        AwardKind.allLeague1 => 3,
        AwardKind.dpoy || AwardKind.allLeague2 => 2,
        AwardKind.allLeague3 || AwardKind.roy || AwardKind.sixth || AwardKind.mip => 1,
        AwardKind.month => 0,
      };
    }
    return n;
  }

  /// 永久欠番(背番号・引退した年・自分のチームでのシーズン数)。名前は [retiredNames] の同じ順。
  List<List<int>> retiredNumbers = [];
  List<String> retiredNames = [];

  /// 今オフに引退した、力のある選手(名前・力)。コーチ候補に加わる(最大4人)。
  List<List<Object>> retirees = [];

  void _noteRetiree(Player p) {
    // 望みを満たして長くいた自分の選手は、力が落ちていてもコーチ候補に戻ってくる(C-2)
    final mineLong = me.roster.contains(p) && p.tenure >= 3 && wishMet(this, p, me);
    if ((p.ovr >= 62 || mineLong) && retirees.length < 4) retirees.add([p.nameJa, math.max(p.ovr, 62)]);
  }

  /// 望みが分かっている選手(面談・契約の話し合い・自分のチームにしばらくいる。C-2)。
  Set<int> wishKnown = {};

  bool wishIsKnown(Player p) => wishKnown.contains(p.id) || ((me.roster.contains(p) || me.twoWay.contains(p)) && ((blocksWithMe[p.id] ?? 0) >= 2 || p.tenure >= 1));

  /// 望みが満たされない区切りが続いた数(選手の id → 区切り)。
  Map<int, int> wishUnmet = {};

  /// 区切りの終わりに、望みが満たされない主力の気持ちを下げる(どのチームも)。自分の主力は、続くとトレードを申し出る(C-2)。
  void _checkWishes() {
    for (final t in teams) {
      final top = [...t.roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
      for (final p in top.take(6)) {
        if (wishMet(this, p, t)) {
          wishUnmet.remove(p.id);
          continue;
        }
        final n = (wishUnmet[p.id] ?? 0) + 1;
        wishUnmet[p.id] = n;
        if (n >= 2) p.morale = (p.morale - 8).clamp(0, 100);
        if (t.index == mine && n == 3) {
          wishKnown.add(p.id);
          _mail(Sender.player, tr('${p.name}がトレードを望んでいる', '${p.name} wants out'),
              tr('${p.name}は「${wishOf(p).label}」を望んでいる(${wishOf(p).text})。満たされないままなら、契約が切れたら出ていくといううわさもある。',
                  '${p.name} wants "${wishOf(p).label}" (${wishOf(p).text}). Word is he will leave when his deal expires if that does not happen.'),
              player: p.id);
        }
      }
    }
  }

  /// テスト用: 引退した選手の殿堂入りと永久欠番の判定をそのまま行う。
  void toHallForTest(Player p, int team) => _toHall(p, team);

  /// 引退した選手が殿堂に入るか確かめる。
  void _toHall(Player p, int team) {
    if (hallScore(p) < hallThreshold) return;
    final mine = awards.where((a) => a.player == p.id).toList();
    String count(bool Function(Award) f, String label) {
      final n = mine.where(f).length;
      return n == 0 ? '' : tr('$label $n回', '${n}x $label');
    }

    final honors = [
      count((a) => a.kind == AwardKind.mvp, 'MVP'),
      count((a) => a.kind == AwardKind.finalsMvp, tr('ファイナルMVP', 'Finals MVP')),
      count((a) => a.kind == AwardKind.dpoy, tr('最優秀守備', 'DPOY')),
      count((a) => a.kind.allLeague, tr('オールリーグ', 'All-League')),
      if (p.allStars > 0) tr('オールスター ${p.allStars}回', '${p.allStars}x All-Star'),
    ].where((s) => s.isNotEmpty).join(tr('・', ', '));
    hall.add(HallEntry(name: p.nameJa, pos: p.pos, season: season, team: team, seasons: p.career.length, line: p.careerTotals.line, honors: honors));
    // 自分のチームで4シーズン以上プレーした殿堂入りの選手は、背番号が永久欠番になる
    final withMe = p.career.where((r) => r[1] == this.mine).length;
    if (withMe >= 4) {
      retiredNumbers.add([jerseyOf(p), season, withMe]);
      retiredNames.add(p.nameJa);
      _log(tr('永久欠番: ${p.name}の背番号${jerseyOf(p)}(自分のチームで$withMeシーズン)', 'Jersey retired: #${jerseyOf(p)} of ${p.name} (${plural(withMe, 'season')} with us)'));
      _mail(Sender.owner, tr('${p.name}の背番号を永久欠番に', 'Retiring ${p.name}\'s jersey'),
          tr('${p.name}は$withMeシーズン、チームでプレーした。背番号${jerseyOf(p)}を永久欠番にする。', '${p.name} played ${plural(withMe, 'season')} for us. His No. ${jerseyOf(p)} goes to the rafters.'));
    }
    _log(tr('殿堂入り: ${p.name}($honors)', 'Hall of Fame: ${p.name} ($honors)'));
    _mail(Sender.league, tr('${p.name}が殿堂入り', '${p.name} enters the Hall of Fame'),
        tr('${p.name}が引退し、殿堂に入った。通算 ${p.careerTotals.line}。$honors', '${p.name} retired and was inducted into the Hall of Fame. Career: ${p.careerTotals.line}. $honors'));
  }

  /// 現役の選手の通算成績の上位([key] で並べる)。
  List<(Player, int)> careerLeaders(int Function(Stats) key, {int count = 5}) {
    final all = [
      for (final t in teams)
        for (final p in t.roster)
          if (p.career.isNotEmpty) (p, t.index),
    ]..sort((a, b) => key(b.$1.careerTotals).compareTo(key(a.$1.careerTotals)));
    return all.take(count).toList();
  }

  /// シーズンの終わりに表彰を決める(MVP・新人王・最優秀守備選手・シックスマン賞・躍進賞・ファイナルMVP・オールリーグ)。
  void _giveAwards() {
    final pool = [
      for (final t in teams)
        for (final p in t.roster)
          if (p.stats.gp >= 50) (p, t),
    ];
    if (pool.isEmpty) return;
    double mvp((Player, Team) x) => x.$1.stats.ppg + 0.6 * x.$1.stats.rpg + 0.9 * x.$1.stats.apg + x.$2.winPct * 12;
    double dpoy((Player, Team) x) => x.$1.attr(Attr.defense) + x.$1.stats.rpg * 0.8 + x.$2.winPct * 4;
    void give(AwardKind k, Iterable<(Player, Team)> cands, double Function((Player, Team)) score) {
      final list = cands.toList();
      if (list.isEmpty) return;
      final best = list.reduce((a, b) => score(a) >= score(b) ? a : b);
      awards.add(Award(season: season, kind: k, player: best.$1.id, name: best.$1.nameJa, team: best.$2.index, line: best.$1.stats.line));
      _log(tr('${k.label}: ${best.$1.name}(${best.$2.def.short}・${best.$1.stats.line})', '${k.label}: ${best.$1.name} (${best.$2.def.short}, ${best.$1.stats.line})'));
      _mail(Sender.league, tr('${k.label}の発表', '${k.label} announced'),
          tr('${best.$1.name}(${best.$2.def.short})が選ばれた。${best.$1.stats.line}', '${best.$1.name} (${best.$2.def.short}) wins it. ${best.$1.stats.line}'));
    }

    give(AwardKind.mvp, pool, mvp);
    // 新人王は、出場して点を取った新人がいるときだけ(控えの奥で出ていない新人には出さない)
    give(AwardKind.roy, pool.where((x) => x.$1.exp == 0 && x.$1.stats.ppg >= 5), mvp);
    give(AwardKind.dpoy, pool, dpoy);
    // シックスマン賞は、シーズンの終わりに先発の5人に入っていない選手から
    double mpg(Player p) => p.stats.gp == 0 ? 0 : p.stats.min / p.stats.gp;
    final starters = {
      for (final t in teams) ...(t.roster.toList()..sort((a, b) => mpg(b).compareTo(mpg(a)))).take(5).map((p) => p.id),
    };
    give(AwardKind.sixth, pool.where((x) => !starters.contains(x.$1.id)), (x) => x.$1.stats.ppg + 0.4 * x.$1.stats.rpg + 0.6 * x.$1.stats.apg);
    // 躍進賞は、前のシーズンにも出ていた選手の伸び
    double rise((Player, Team) x) => x.$1.stats.ppg - x.$1.prev.ppg + 0.5 * (x.$1.stats.rpg - x.$1.prev.rpg + x.$1.stats.apg - x.$1.prev.apg);
    give(AwardKind.mip, pool.where((x) => x.$1.prev.gp >= 30 && rise(x) > 0), rise);
    // ファイナルMVPは、優勝したチームでいちばんの選手
    if (champion >= 0) {
      give(AwardKind.finalsMvp, pool.where((x) => x.$2.index == champion), (x) => x.$1.stats.ppg + 0.6 * x.$1.stats.rpg + 0.9 * x.$1.stats.apg);
    }
    // オールリーグは3チーム。各チームにガード2人・フォワード2人・センター1人
    final left = [...pool]..sort((a, b) => mvp(b).compareTo(mvp(a)));
    final teamsOf = <List<(Player, Team)>>[];
    for (var k = 0; k < 3; k++) {
      final five = <(Player, Team)>[];
      for (final (want, n) in [((Pos p) => p.guard, 2), ((Pos p) => p == Pos.sf || p == Pos.pf, 2), ((Pos p) => p == Pos.c, 1)]) {
        five.addAll(left.where((x) => want(x.$1.pos)).take(n));
        left.removeWhere(five.contains);
      }
      teamsOf.add(five);
      for (final x in five) {
        awards.add(Award(season: season, kind: AwardKind.values[AwardKind.allLeague1.index + k], player: x.$1.id, name: x.$1.nameJa, team: x.$2.index, line: x.$1.stats.line));
      }
    }
    if (teamsOf.first.isNotEmpty) {
      _mail(Sender.league, tr('オールリーグの発表', 'All-League teams announced'), [
        for (var k = 0; k < teamsOf.length; k++)
          tr('${AwardKind.values[AwardKind.allLeague1.index + k].label}: ${teamsOf[k].map((x) => '${x.$1.name}(${x.$2.def.short})').join('・')}',
              '${AwardKind.values[AwardKind.allLeague1.index + k].label}: ${teamsOf[k].map((x) => '${x.$1.name} (${x.$2.def.short})').join(', ')}'),
      ].join('\n'));
    }
  }

  /// リーグのニュース(新しい順、[logLimit] 件まで)。トレード・大物の移籍・ドラフト1位・優勝・引退。
  List<String> log = [];
  static const logLimit = 60;

  void _log(String text) {
    log.insert(0, tr('$season年目 $text', 'Year $season: $text'));
    if (log.length > logLimit) log.removeRange(logLimit, log.length);
  }

  String _names(List<Player> ps) => ps.map((p) => p.name).join(tr('・', ', '));

  /// トレードの中身を1行にする。
  String _tradeText(int a, int b, TradeOffer o, List<Player> give, List<Player> get) {
    String side(List<Player> ps, List<int> ix) => [
          if (ps.isNotEmpty) _names(ps),
          for (final i in ix) tr('指名権(${picks[i].label(teams, season)})', 'pick (${picks[i].label(teams, season)})'),
        ].join(tr('・', ', '));
    return tr('トレード: ${teams[a].def.short}が${side(give, o.givePicks)}を出し、${teams[b].def.short}から${side(get, o.getPicks)}を獲得',
        'Trade: ${teams[a].def.short} send ${side(give, o.givePicks)} to ${teams[b].def.short} for ${side(get, o.getPicks)}');
  }

  /// 前のシーズンのぜいたく税で下がった信頼。
  int lastTax = 0;

  /// 指名して入団した選手の id(生え抜き)。
  List<int> draftedIds = [];

  /// リーグの中で使っている名前(同じ名前の選手が2人いないように)。
  Set<String> get _usedNames => {
        for (final t in teams)
          for (final p in t.roster) p.nameJa,
        for (final p in freeAgents) p.nameJa,
        for (final p in prospects) p.player.nameJa,
        if (rookieNext != null) rookieNext!.name.trim(),
      };

  /// まだ使われていない名前を作る(20回試して、だめなら重なってもよい)。
  String _uniqueName([List<Player> building = const []]) {
    final used = {..._usedNames, for (final p in building) p.nameJa};
    var n = randomName(rng);
    for (var i = 0; i < 20 && used.contains(n); i++) {
      n = randomName(rng);
    }
    return n;
  }

  int _nextId = 1;
  int nextId() => _nextId++;

  // ---------------------------------------------------------------- はじめ

  void _build() {
    trust = startTrust;
    final qualities = [for (var i = 0; i < teamDefs.length; i++) -5.5 + 10 * i / (teamDefs.length - 1)];
    rng.shuffle(qualities);
    for (var i = 0; i < teamDefs.length; i++) {
      final q = qualities[i];
      // 弱いチームは若く、強いチームの一部は主力が年寄りで年俸が高い(チームごとに違う状態にする)
      final style = q <= -3 && rng.chance(0.7)
          ? 1
          : q >= 3 && rng.chance(0.5)
              ? 2
              : 0;
      teams.add(Team(index: i, roster: _makeRoster(q, style)));
    }
    // はじめの選手は、リーグでの年数だけ今のチームにいたことにする(新人は0)
    for (final t in teams) {
      for (final p in t.roster) {
        p.tenure = math.min(p.exp, 4);
      }
    }
    // 指名権は今年から6年先まで(7回のドラフト)
    for (final s in [for (var i = 0; i < pickYears; i++) season + i]) {
      for (final r in [1, 2]) {
        for (var t = 0; t < teams.length; t++) {
          picks.add(DraftPick(season: s, round: r, from: t, owner: t));
        }
      }
    }
    freeAgents = [for (var i = 0; i < 12; i++) _filler()];
    _setModes();
  }

  /// 14人の選手を作る。[q] はチームの強さのずれ、[style] は 1: 若い、2: 年寄りで年俸が高い。
  List<Player> _makeRoster(double q, int style) {
    const tmpl = [80, 75, 72, 70, 68, 66, 64, 62, 60, 57, 55, 53, 50, 48];
    // ポジションはチームごとに並べ替える(エースがどのチームも同じポジションにならないように)。
    // 先発の5人は5つのポジションに1人ずつ、控えも2・3人ずつ
    final posCycle = <Pos>[];
    for (final n in [5, 5, 4]) {
      final ps = [...Pos.values];
      rng.shuffle(ps);
      posCycle.addAll(ps.take(n));
    }
    final roster = <Player>[];
    for (var k = 0; k < tmpl.length; k++) {
      final ovr = (tmpl[k] + q + rng.nextInt(5) - 2).round().clamp(42, 92);
      int age;
      if (style == 1) {
        age = 20 + rng.nextInt(6);
      } else if (style == 2 && k < 5) {
        age = 30 + rng.nextInt(4);
      } else {
        age = 21 + rng.nextInt(12);
      }
      final room = age <= 22 ? 10 + rng.nextInt(14) : age <= 25 ? 4 + rng.nextInt(10) : age <= 27 ? rng.nextInt(5) : 0;
      final pot = (ovr + room + (style == 1 ? 4 : 0)).clamp(ovr, 96);
      var sal = (fairSalary(ovr, age) * (0.8 + rng.nextInt(45) / 100)).round();
      if (style == 2 && k < 5) sal = (sal * 1.2).round();
      roster.add(Player(
        id: nextId(),
        name: _uniqueName(roster),
        pos: posCycle[k],
        age: age,
        ovr: ovr,
        pot: pot,
        salary: sal.clamp(minSalary, maxSalaryFor(math.max(1, age - 20))),
        years: 1 + rng.nextInt(4),
        exp: math.max(1, age - 20),
      ));
    }
    // 年俸の合計が上限の外へ大きく出ないように整える。チームごとに空きの大きさを散らす
    final limit = style == 2 ? secondApron - capScaled(80) - rng.nextInt(capScaled(120)) : salaryCap - capScaled(style == 1 ? 260 : 20) - rng.nextInt(capScaled(220)) + capScaled(80);
    var total = roster.fold(0, (s, p) => s + p.salary);
    if (total > limit) {
      final f = limit / total;
      for (final p in roster) {
        p.salary = (p.salary * f).round().clamp(minSalary, maxSalaryFor(p.exp));
      }
    } else if (total < capScaled(950)) {
      // 若いチームでも、年俸の合計が少なすぎないようにする(上限の3分の2ほどまでは払っている)
      final f = capScaled(950) / total;
      for (final p in roster) {
        p.salary = (p.salary * f).round().clamp(minSalary, maxSalaryFor(p.exp));
      }
    }
    if (style == 2) {
      total = roster.fold(0, (s, p) => s + p.salary);
      if (total < salaryCap + capScaled(120)) {
        final f = (salaryCap + capScaled(120)) / total;
        for (final p in roster.take(5)) {
          p.salary = (p.salary * f).round().clamp(minSalary, maxSalaryFor(p.exp));
        }
      }
    }
    return roster;
  }

  /// 最低年俸で来てくれる控えの選手。
  Player _filler({Pos? pos}) {
    final age = 23 + rng.nextInt(10);
    final ovr = 50 + rng.nextInt(9);
    final r = Pos.values[rng.nextInt(5)];
    return Player(id: nextId(), name: _uniqueName(), pos: pos ?? r, age: age, ovr: ovr, pot: ovr + (age < 26 ? rng.nextInt(5) : 0), salary: minSalary, years: 1, exp: age - 21);
  }

  // --- 時代の流行(2026-11-21 の作り込み C-3) ---

  /// 前の任期で育てた名選手の名前(このリーグの歴史に「伝説の選手」として残る。D-1)。始めるときに入れる。
  List<String> legendNames = [];

  /// 伝説の選手を、コーチ候補として出したか。
  bool legendCoachDone = false;

  /// [p] の憧れの選手(若手だけ。伝説の選手から決まる)。
  String? idolOf(Player p) => legendNames.isEmpty || p.age > 23 ? null : localName(legendNames[p.id % legendNames.length]);

  /// 4つの時代の重み(合わせて1)。はじめはリーグの種で決まる時代が少し強い。
  late List<double> eraWeights = [for (var i = 0; i < Era.values.length; i++) i == seed % Era.values.length ? 0.4 : 0.2];

  /// 年ごとの流行(シーズンの順。時代の番号)。
  List<int> eraHistory = [];

  Era get era => currentEra(eraWeights);

  /// 次に来そうな時代(いまの次に重いもの)。
  Era get nextEra {
    final order = [for (var i = 0; i < eraWeights.length; i++) i]..sort((a, b) => eraWeights[b].compareTo(eraWeights[a]));
    return Era.values[order[1]];
  }

  /// 流行で変わる選手の値打ちの倍率(流行に合う型は高く、外れた型は安い)。
  double fashion(Player p) => fashionScale(eraWeights, p);

  /// [s] 年目のドラフトの顔ぶれ。得意なポジションの無い豊作の年は、その年の流行のポジションが豊作になる(C-3)。
  DraftClass draftClassFor(int s) {
    final d = draftClassOf(seed, s);
    if (d.strongPos != null || d.quality < 1) return d;
    final e = s - 1 < eraHistory.length && s >= 1 ? Era.values[eraHistory[s - 1]] : era;
    return DraftClass(d.quality, e.pos, d.star);
  }

  /// 季の終わりに、優勝チームの先発の型で流行を動かす。時代が移ったら知らせる。
  void _moveEra(int champion) {
    final before = era;
    final five = [for (final p in teams[champion].order.take(5)) roleOf(p)];
    eraWeights = nextWeights(eraWeights, five);
    eraHistory = [...eraHistory, era.index];
    if (era != before) {
      _mail(Sender.league, tr('時代が移った: ${era.label}', 'A new era: ${era.label}'),
          tr('優勝した${teams[champion].def.short}のやり方を、ほかのチームが真似している。${era.text}。流行から外れた型の選手は、安く手に入る。',
              'Teams are copying the champion ${teams[champion].def.short}. ${era.text}. Players whose archetype is out of style come cheap.'));
    }
  }

  /// AI のチームの計画(チームの番号 → (計画, 始めたシーズン))。C-1。
  Map<int, (TeamPlan, int)> teamPlans = {};

  /// 計画が決まった・変わったチーム(その季のうわさにする。保存する: 読み直しても同じ続きになるように)。
  List<int> planNews = [];

  /// [t] の計画を決める(GM の型・強さの順・若いエース・年俸から。乱数は使わない)。
  TeamPlan _choosePlan(Team t, int rank) {
    final style = gmPerson(t.index).style;
    final star = t.roster.any((p) => p.age <= 25 && p.ovr >= 78);
    if (rank < 10 && (style == GmStyle.aggressive || style == GmStyle.gambler)) return TeamPlan.allIn;
    if (rank >= 20) return style == GmStyle.thrifty || t.payroll > taxLine ? TeamPlan.slim : TeamPlan.rebuild3;
    if (star) return TeamPlan.core;
    if (t.payroll > taxLine) return TeamPlan.slim;
    return rank < 12 ? TeamPlan.core : TeamPlan.rebuild3;
  }

  /// 計画からチームの考え方を決める(前倒し・切り替えも)。C-1。
  void _planModes(Map<int, int> rankOf) {
    // 自分のチームにも計画を当てて考え方を決める(どのチームを選んでも同じリーグになるように。自分の計画はうわさにしない)
    for (final t in teams) {
      final r = rankOf[t.index]!;
      var cur = teamPlans[t.index];
      // 計画が無い・終わった・外れたときは選び直す
      if (cur != null) {
        final (plan, since) = cur;
        final year = season - since + 1;
        final failed = plan == TeamPlan.allIn && year >= 2 && r >= 12;
        final done = (plan == TeamPlan.rebuild3 && year > 4) || (plan == TeamPlan.slim && year > 2) || (plan == TeamPlan.core && !t.roster.any((p) => p.age <= 28 && p.ovr >= 76));
        if (failed) {
          // 賭けが外れた: すぐ立て直しへ
          cur = (TeamPlan.rebuild3, season);
          teamPlans[t.index] = cur;
          planNews.add(t.index);
        } else if (done) {
          cur = null;
        }
      }
      if (cur == null) {
        cur = (_choosePlan(t, r), season);
        teamPlans[t.index] = cur;
        planNews.add(t.index);
      }
      final (plan, since) = cur;
      final year = season - since + 1;
      t.mode = switch (plan) {
        // 立て直し: 1〜2年目は売り手、3年目(早く強くなれば2年目)に勝負に出る
        TeamPlan.rebuild3 => year >= 3 || (year >= 2 && r < 10) ? TeamMode.contend : TeamMode.rebuild,
        TeamPlan.allIn => TeamMode.contend,
        TeamPlan.core => r < 8 ? TeamMode.contend : TeamMode.balanced,
        // 身軽に: 1年目は年俸を減らし、2年目は FA の大物を狙う(バランス)
        TeamPlan.slim => year <= 1 ? TeamMode.cutCost : TeamMode.balanced,
      };
    }
  }

  /// 季の初めに、計画が決まった・変わったチームのうわさを1つ届ける(全部は分からない)。
  void _planRumor() {
    final news = [for (final t in planNews) if (t != mine) t];
    planNews = [];
    if (news.isEmpty) return;
    final t = news[(season * 7 + seed) % news.length];
    final p = teamPlans[t];
    if (p == null) return;
    _mail(Sender.league, tr('うわさ: ${teams[t].def.short}の計画', 'Rumor: the ${teams[t].def.short} plan'),
        tr('${teams[t].def.short}は「${p.$1.label}」つもりらしい。${p.$1.text}。', 'Word is ${teams[t].def.short} are going with "${p.$1.label}". ${p.$1.text}.'));
  }

  /// 各チームの考え方を、強さの順と年俸から決める。
  void _setModes() {
    final st = {for (final t in teams) t.index: t.strength};
    final order = [...teams]..sort((a, b) => st[b.index]!.compareTo(st[a.index]!));
    for (var r = 0; r < order.length; r++) {
      final t = order[r];
      if (t.payroll > salaryCap + capScaled(150) && r >= 6) {
        t.mode = TeamMode.cutCost;
      } else if (r < 6) {
        t.mode = TeamMode.contend;
      } else if (r >= order.length - 10) {
        t.mode = TeamMode.rebuild;
      } else {
        t.mode = TeamMode.balanced;
      }
    }
    // AI のチームは、計画で考え方を決め直す(C-1)
    _planModes({for (var r = 0; r < order.length; r++) order[r].index: r});
  }

  /// 強さの順位(0が1位)。
  int strengthRank(int team) {
    final mine = teams[team].strength;
    return teams.where((t) => t.index != team && t.strength > mine).length;
  }

  // ---------------------------------------------------------------- シーズン

  /// シーズンを始められない理由(始められるなら null)。
  String? get startProblem {
    if (me.roster.length < minRoster) return tr('選手が$minRoster人そろっていない(いま${me.roster.length}人)', 'Need at least ${plural(minRoster, 'player')} (now ${me.roster.length})');
    if (me.roster.length > maxRoster) return tr('選手が$maxRoster人を超えている(いま${me.roster.length}人)', 'Over the $maxRoster-player limit (now ${me.roster.length})');
    return null;
  }

  /// 今のシーズンの試合が始まっているか(シーズン中・プレーオフ前・シーズン終了)。
  bool get seasonStarted => phase == Phase.season || phase == Phase.playoffs || phase == Phase.seasonEnd;

  bool get canTrade => phase == Phase.preseason || phase == Phase.contracts || phase == Phase.draft || (phase == Phase.season && block < tradeDeadlineBlock);

  /// 自由契約の選手と契約できるか(シーズン中も最低年俸の選手なら取れる)。
  bool get canSign => phase == Phase.preseason || phase == Phase.contracts || phase == Phase.season;

  void startSeason() {
    if (phase != Phase.preseason || startProblem != null) return;
    _potentialNews();
    // 伝説の選手が、コーチ候補として現れる(D-1。1度だけ)
    if (!legendCoachDone && legendNames.isNotEmpty && retirees.length < 4) {
      retirees.add([legendNames.first, 74]);
      legendCoachDone = true;
      _mail(Sender.league, tr('伝説の選手がコーチに', 'A legend turns coach'),
          tr('${legendNames.first}がコーチとして現場に戻ってきた。前の時代を知る人だ。コーチ陣の候補に入っている。',
              '${localName(legendNames.first)} is back in the game as a coach. He knows the old days. He is now on the list of coaching candidates.'));
    }
    _planRumor();
    if (season > 1) {
      _mail(Sender.league, tr('リーグの流行', 'League trends'),
          tr('今は「${era.label}」。${era.text}。次は「${nextEra.label}」が来るといううわさもある。', 'It is the "${era.label}". ${era.text}. Rumor has it the "${nextEra.label}" is next.'));
    }
    _settleTrust();
    _tradeAnswers();
    // 今季のあとのドラフトのうわさ(A-5)。指名権の値打ちもその年の顔ぶれで変わる
    _mail(Sender.staff, tr('ドラフトのうわさ', 'Draft buzz'), tr('${draftClassFor(season).rumor}。', '${draftClassFor(season).rumor}.'));
    _aiPolicies();
    refreshPickScales(started: true);
    for (final t in teams) {
      t.wins = 0;
      t.losses = 0;
      t.streak = 0;
      t.pointsFor = 0;
      for (final p in t.roster) {
        p.prev = p.stats;
        p.stats = Stats();
        p.wear = 0;
        p.restGames = 0;
      }
      storyIds = [];
      stayIds = [];
      seasonLog = [];
      if (t.index != mine) _aiTrim(t);
    }
    // 自由契約と2ウェイの選手も、昨季の成績を前のシーズンへ移す(途中で取ったとき、昨季の分が今季に足されないように)
    for (final p in [...freeAgents, ...me.twoWay]) {
      p.prev = p.stats;
      p.stats = Stats();
      p.wear = 0;
      p.restGames = 0;
    }
    _setModes();
    final r = strengthRank(mine);
    target = (gamesPerSeason * (0.72 - r * 0.016)).round();
    if (declaredNow == 2) target -= 3;
    if (declaredNow == 3) target -= 6;
    // 答えないまま開幕したら、宣言しないことにして閉じる
    for (final m in inbox) {
      if (m.kind == MsgKind.declare && m.needsAnswer) m.answer = 3;
      if (m.kind == MsgKind.sponsor && m.needsAnswer) m.answer = 3;
      if (m.kind == MsgKind.naming && m.needsAnswer) m.answer = 1;
      if (m.kind == MsgKind.forecast && m.needsAnswer) m.answer = 1;
    }
    revenue = 0;
    cupField = [];
    cupRounds = [];
    incomeBy = List.filled(Income.values.length, 0);
    // 施設を上げた費用と維持費は、開幕で支出に入れる
    costs = facilityDebt + staffDebt + facilityUpkeepTotal;
    facilityDebt = 0;
    staffDebt = 0;
    _booksClosed = false;
    _incomeCarry = List.filled(Income.values.length + 1, 0.0);
    // 予算の合意はその年だけ(面談しなかった年は、ふつうに戻す)
    if (meetingSeason != season) budgetLevel = 2;
    final third = [GoalKind.playoffs, GoalKind.youth, GoalKind.noTax];
    // 強いチームにはプレーオフ、立て直しには若手、上限を大きく超えたチームには税を
    final kind = r < 12 ? GoalKind.playoffs : r >= 22 ? GoalKind.youth : me.payroll > taxLine - capScaled(50) ? GoalKind.noTax : third[rng.nextInt(third.length)];
    goals = [OwnerGoal(GoalKind.wins), OwnerGoal(GoalKind.profit), OwnerGoal(ownerType == OwnerType.youth ? GoalKind.youth : kind)];
    allStarIds = [];
    extAsked = [];
    for (final p in me.roster.where((p) => p.years == 1 && p.ovr >= 70 && p.nextSalary == null)) {
      _mail(
          Sender.agent,
          tr('${p.name}の代理人から', 'From ${p.name}\'s agent'),
          tr(
              '${p.name}の契約は今季で切れる。延長の話をしたい(チームの画面で選手を押すと申し出られる)。'
                  '求める年俸は${money(extensionAsk(p).salary)}ほど。',
              '${p.name}\'s deal expires after this season. We would like to talk extension (tap the player on the Team screen to offer). '
                  'He is asking for about ${money(extensionAsk(p).salary)}.'),
          player: p.id);
    }
    goalStance = 0;
    // 前のシーズンの話し合いが残っていたら、受けたことにして閉じる
    for (final m in inbox) {
      if (m.kind == MsgKind.ownerGoal && m.needsAnswer) m.answer = 0;
    }
    _mail(
      Sender.owner,
      tr('$season年目の目標の話し合い', 'Year $season goals talk'),
      [
        tr('オーナーからの今シーズンの目標:', 'The owner\'s goals for this season:'),
        for (final g in goals) tr('・${g.kind == GoalKind.wins ? '$target勝する' : g.kind.label}', '- ${g.kind == GoalKind.wins ? 'Win ${plural(target, 'game')}' : g.kind.label}'),
        '',
        tr('勝ち数の目標は話し合える。最初の区切りを進めるまでに答える(答えなければこのまま受ける)。',
            'The win target is negotiable. Answer before you play the first stretch (no answer means you accept as is).'),
      ].join('\n'),
      kind: MsgKind.ownerGoal,
      choices: [
        tr('この目標で受ける', 'Accept these goals'),
        tr('${target - 5}勝に下げてもらう(すぐ信頼-3、終わりに-5)', 'Lower it to ${plural(target - 5, 'win')} (trust -3 now, -5 at season end)'),
        tr('${target + 4}勝を約束する(果たせば信頼+8・格の点+10、外せば信頼-3)', 'Promise ${plural(target + 4, 'win')} (hit it: trust +8, GM Level pts +10; miss: trust -3)'),
      ],
    );
    block = 0;
    roundAt = 0;
    lastGames = [];
    form = [];
    playoffs = [];
    incoming = null;
    phase = Phase.season;
  }

  /// 次の区切り(20〜21試合)を進める。
  void playBlock() => _playRounds(blockStart(block + 1) - roundAt);

  /// 1週間(3節)進める。区切りの終わりは越えない。区切りの終わりに着いたら true。
  bool playWeek() => playDays(daysPerWeek);

  /// [n] 節進める。区切りの終わりは越えない。区切りの終わりに着いたら true。
  bool playDays(int n) {
    final before = block;
    _playRounds(math.min(n, blockStart(block + 1) - roundAt));
    return block != before;
  }

  /// 今から [round] 節目の手前まで(その節は進めない)の節の数。
  int roundsUntil(int round) => (round - roundAt).clamp(0, gamesPerSeason - roundAt);

  /// 1週間に進める節の数。
  static const daysPerWeek = 3;

  /// 今季の自分の試合([相手, ホームなら1, 自分の点, 相手の点]、古い順)。日程表に使う。
  List<List<int>> seasonLog = [];

  /// 順位が決まったら主力を休ませる(はじめは切。自動で遊ぶ確かめは使わない)。
  bool restWhenSettled = false;

  /// 順位が決まったあとに休ませる、主力の疲れの線。
  static const settledRestLine = 25;

  /// 残りの試合で、プレーオフに出るか出ないかがもう決まった(残り10試合以内)。
  bool get standingSettled {
    if (phase != Phase.season) return false;
    final left = gamesPerSeason - roundAt;
    if (left > 10) return false;
    final table = standings(teams, east: me.east);
    final rank = table.indexWhere((t) => t.index == mine);
    if (rank < 0 || table.length < 11) return false;
    // 6位以内で、7位に残り試合より多く勝ち越している(プレーインに落ちない)
    if (rank < 6 && me.wins - table[6].wins > left) return true;
    // 11位以下で、10位に残り試合でも追いつけない
    if (rank >= 10 && table[9].wins - me.wins > left) return true;
    return false;
  }

  /// シナリオ([Scenario] の番号。ふつうに始めたら null)と、そのチーム・結果(0: 途中、1: 達成、-1: 失敗)。
  int? scenario;
  int scenarioTeamId = -1;
  int scenarioResult = 0;

  Scenario? get scenarioOf => scenario == null ? null : Scenario.values[scenario!.clamp(0, Scenario.values.length - 1)];

  /// シナリオを始める(新しく任されたすぐあとに呼ぶ)。
  void startScenario(Scenario s) {
    scenario = s.index;
    scenarioTeamId = mine;
    scenarioResult = 0;
    // 遊ぶうちに出てくるお題の、始めの形(D-2)
    switch (s) {
      case Scenario.noPicks:
        // 先の指名権を、すべてほかのチームへ(順に配る)
        var k = 0;
        for (final p in picks.where((p) => p.owner == mine && p.season >= season)) {
          p.owner = (mine + 1 + k++ % (teams.length - 1)) % teams.length;
          if (p.owner == mine) p.owner = (mine + 1) % teams.length;
        }
      case Scenario.troubled:
        for (final p in me.roster) {
          if (hasTrait(p, Trait.troublemaker) || p.ovr >= 70) p.morale = math.min(p.morale, 35);
        }
        me.chem = math.min(me.chem, 35);
      case Scenario.expansion:
        // 主力の上から3人を、自由契約に(引き抜かれた)
        final top = [...me.roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
        for (final p in top.take(3)) {
          me.roster.remove(p);
          freeAgents.add(p);
        }
        while (me.roster.length < minRoster) {
          me.roster.add(_filler());
        }
      default:
        break;
    }
    _mail(Sender.owner, tr('シナリオ: ${s.label}', 'Scenario: ${s.label}'), tr('${s.goal}。期限は${s.years}年目のシーズンまで。', '${s.goal}. Deadline: end of Year ${s.years}.'));
  }

  /// シーズンの終わりにシナリオを確かめる。
  void _checkScenario(int res) {
    final s = scenarioOf;
    if (s == null || scenarioResult != 0) return;
    if (mine != scenarioTeamId) {
      scenarioResult = -1;
      _mail(Sender.owner, tr('シナリオ失敗: ${s.label}', 'Scenario failed: ${s.label}'), tr('任されたチームを離れたため、お題は果たせなかった。', 'You left the team you were given, so the challenge was not completed.'));
      return;
    }
    if (scenarioDone(this, s, rank: confRank, result: res)) {
      scenarioResult = 1;
      trust = (trust + 10).clamp(0, 100);
      hype = (hype + 10).clamp(0, 100);
      _mail(Sender.owner, tr('シナリオ達成: ${s.label}', 'Scenario complete: ${s.label}'),
          tr('$season年目でお題を果たした(${s.goal})。オーナーの信頼+10・人気+10。', 'Challenge completed in Year $season (${s.goal}). Owner trust +10, hype +10.'));
    } else if (season >= s.years) {
      scenarioResult = -1;
      _mail(Sender.owner, tr('シナリオ失敗: ${s.label}', 'Scenario failed: ${s.label}'),
          tr('期限の${s.years}年目までに、お題を果たせなかった(${s.goal})。任期はこのまま続けられる。', 'The challenge was not completed by Year ${s.years} (${s.goal}). Your tenure can continue.'));
    }
  }

  /// 采配する試合の乱数。リーグの乱数を使わず、季と節から決める(見ながら進めても、確定しても同じ試合になる)。
  int get liveSeed => (seed * 1000003 + season * 9176 + roundAt * 131 + 0x2545) & 0x7fffffff;

  /// 次の節の自分の試合(ホーム, アウェー)。レギュラーシーズン中で残っているときだけ。
  (int, int)? get nextMyGame {
    final po = myLiveSeries;
    if (po != null) return po.highHomeNext ? (po.high, po.low) : (po.low, po.high);
    if (phase != Phase.season || block >= blocksPerSeason) return null;
    final sched = seasonSchedule(teams.length);
    if (roundAt >= sched.length || roundAt >= blockStart(block + 1)) return null;
    for (final g in sched[roundAt]) {
      if (g.$1 == mine || g.$2 == mine) return g;
    }
    return null;
  }

  /// 采配しながら見る途中の結果(リーグも選手も変えない)。[stopAt] の時刻で止める(null なら最後まで)。
  SimResult? previewLive(List<LiveCall> calls, LiveStop? stopAt) {
    final g = nextMyGame;
    if (g == null) return null;
    final po = phase == Phase.playoffs;
    final rested = _restBeforeGame();
    final opp = g.$1 == mine ? g.$2 : g.$1;
    final ms = _mySeries;
    final keep = po && ms != null ? _counterFor(opp, ms.highWins + ms.lowWins) : null;
    try {
      final h = teams[g.$1], a = teams[g.$2];
      return simulateGame(h, a, Rng(po ? poLiveSeed : liveSeed),
          homeStr: h.strength, awayStr: a.strength, record: true, calls: calls, stopAt: stopAt, side: g.$1 == mine ? 0 : 1, userSide: g.$1 == mine ? 0 : 1);
    } finally {
      for (final p in rested) {
        p.injured = 0;
      }
      if (keep != null) teams[opp].policy = keep;
    }
  }

  List<LiveCall>? _liveCalls;

  /// 采配した試合のある1節を進める(ほかの試合はふつうに進む)。区切りの終わりに着いたら true。
  bool playLiveDay(List<LiveCall> calls) {
    if (nextMyGame == null) return false;
    if (phase == Phase.playoffs) {
      playPlayoffGame(calls: calls);
      return false;
    }
    final before = block;
    _liveCalls = calls;
    try {
      _playRounds(1);
    } finally {
      _liveCalls = null;
    }
    return block != before;
  }

  /// まとめて進めるときに止まる場面([SimStop] の番号)。はじめは申し込みとけが(前からの動き)。
  List<int> simStops = [SimStop.offer.index, SimStop.injury.index];

  bool stopsOn(SimStop s) => simStops.contains(s.index);

  void toggleSimStop(SimStop s) {
    if (!simStops.remove(s.index)) simStops = [...simStops, s.index]..sort();
  }

  /// [n] 節進める。区切りの終わりに着いたら、区切りのあとの出来事(気持ち・相手同士のトレード・申し込み)を起こす。
  void _playRounds(int n) {
    if (phase != Phase.season || block >= blocksPerSeason || n <= 0) return;
    injuries.clear();
    incoming = null;
    // 区切りの初めから進めるときは、結果の一覧を空にする(区切りの途中なら足していく)
    if (roundAt == blockStart(block)) {
      lastGames = [];
      _snapshotBlock();
    }
    final games = <GameResult>[];
    var bestStreak = 0;
    for (final round in seasonSchedule(teams.length).sublist(roundAt, roundAt + n)) {
      for (final (h, a) in round) {
        final rested = h == mine || a == mine ? _restBeforeGame() : const <Player>[];
        final live = _liveCalls != null && (h == mine || a == mine);
        final g = playGame(teams[h], teams[a], rng,
            mine: mine,
            injuryScale: difficulty.injury * medicalScale,
            healScale: medicalScale,
            liveSeed: live ? liveSeed : null,
            calls: live ? _liveCalls! : const []);
        if (h == mine || a == mine) {
          _sawTeam(h == mine ? a : h);
          _noteCombos(g);
        }
        for (final p in rested) {
          p.injured = 0;
          p.restGames++;
        }
        if (g.involves(mine)) {
          games.add(g);
          bestStreak = math.max(bestStreak, me.streak);
        }
      }
    }
    if (bestStreak > 0) _setRecord('s_streak', bestStreak.toDouble(), me.def.short);
    roundAt += n;
    lastGames = [...lastGames, ...games];
    seasonLog = [
      ...seasonLog,
      for (final g in games) [g.opponentOf(mine), g.home == mine ? 1 : 0, g.ptsOf(mine), g.ptsAgainst(mine)],
    ];
    form = [...form, for (final g in games) g.ptsOf(mine) - g.ptsAgainst(mine)];
    if (form.length > formLength) form = form.sublist(form.length - formLength);
    _checkGameRecords(games);
    final homeGames = games.where((g) => g.home == mine).length;
    _earn(Income.gate, homeGames * gatePerGame);
    _earn(Income.concession, homeGames * concessionPerGame);
    // 1試合ずつ進めると丸めの誤差がたまるので、端数を次へ持ち越す(区切りでまとめて進めるときは今までどおり)
    int share(int i, double v) {
      if (n != 1) return v.round();
      final x = v + _incomeCarry[i];
      final r = x.round();
      _incomeCarry[i] = x - r;
      return r;
    }

    for (final e in baseIncomeParts.entries) {
      _earn(e.key, share(e.key.index, e.value * games.length / gamesPerSeason));
    }
    costs += share(Income.values.length, (me.payroll + me.staffCost + me.twoWay.length * twoWaySalary) * games.length / gamesPerSeason);
    // 10日契約が切れるのは、この節の支出を数えたあと
    _tickTenDay(n);
    for (final (t, p) in injuries) {
      // けがしがち: 自分の選手がけがをすると分かる(特性らしい出来事)
      if (t == mine && hasTrait(p, Trait.fragile) && traitSeen.add(p.id * 32 + Trait.fragile.index)) {
        _mail(Sender.staff, tr('${p.name}はけがしがちだ', '${p.name} is injury-prone'),
            tr('トレーナーの見立て: ${p.name}は体が強くない。けがが多い(起きやすさ1.6倍)。出場時間を考えたい。', 'Trainer\'s view: ${p.name} is not durable. He gets hurt a lot (1.6x injury rate). Watch his minutes.'),
            player: p.id);
      }
      if (t == mine || p.ovr >= 76) _log(tr('けが: ${p.name}(${teams[t].def.short})が${p.injured}試合欠場', 'Injury: ${p.name} (${teams[t].def.short}) out ${plural(p.injured, 'game')}'));
    }
    injuries.clear();
    if (roundAt < blockStart(block + 1)) return;
    block++;
    _updateMorale();
    _fanDrift();
    _checkWishes();
    _aiPolicies();
    // 区切りごとに、どこかのチームの事情のうわさが1つ届く(T-2)
    if (block < blocksPerSeason) {
      final r = makeRumor(this);
      if (r != null) {
        rumors = [r, ...rumors].take(12).toList();
        _mail(Sender.staff, tr('うわさ: ${teams[r.team].def.short}', 'Rumor: ${teams[r.team].def.short}'), tr('${r.text}。(${r.situation.text})', '${r.text}. (${r.situation.text})'));
      }
    }
    for (final p in [...me.roster, ...me.twoWay]) {
      blocksWithMe[p.id] = math.min(99, (blocksWithMe[p.id] ?? 0) + 1);
    }
    _potentialNews();
    _updateChem();
    _giveMonthly();
    if (block == tradeDeadlineBlock) {
      _rivalsTakeHot();
      _deadlineDay();
      _runCup();
      _pickAllStars();
    }
    if (block == tradeDeadlineBlock - 1) {
      _deadlineWarning();
      _announceHot();
    }
    _checkPromises();
    _scoutReport();
    if (block < blocksPerSeason) _mailAfterBlock();
    if (block <= tradeDeadlineBlock && rng.chance(0.5)) _aiTrades(1);
    if (block >= blocksPerSeason) {
      phase = Phase.playoffs;
      _closeStalePress();
    } else if (rng.chance(0.6)) {
      _makeIncoming();
    }
  }

  /// このオフの自分のチームの成長(年を取る前と後の力)。
  List<GrowthLine> growth = [];

  /// このオフのリーグ全体の成長(伸び・落ちの大きい選手。2026-11-16、Basketball GM ではオフの成長の発表が
  /// 遊ぶ人の話題になっている)。力のもとの数字で、差の大きい順に残す。
  List<GrowthLine> leagueGrowth = [];

  void _noteLeagueGrowth(GrowthLine g) {
    if ((g.after - g.before).abs() < 2) return;
    leagueGrowth.add(g);
    if (leagueGrowth.length > 48) {
      leagueGrowth.sort((a, b) => (b.after - b.before).abs().compareTo((a.after - a.before).abs()));
      // 伸びと落ちをそれぞれ残す
      final up = [for (final x in leagueGrowth) if (x.after > x.before) x].take(12);
      final down = [for (final x in leagueGrowth) if (x.after < x.before) x].take(12);
      leagueGrowth = [...up, ...down];
    }
  }

  /// このオフに大きく伸びた選手(上から [n] 人)と、落ちた選手。
  List<GrowthLine> leagueRisers([int n = 6]) => ([for (final x in leagueGrowth) if (x.after > x.before) x]..sort((a, b) => (b.after - b.before).compareTo(a.after - a.before))).take(n).toList();
  List<GrowthLine> leagueFallers([int n = 6]) => ([for (final x in leagueGrowth) if (x.after < x.before) x]..sort((a, b) => (a.after - a.before).compareTo(b.after - b.before))).take(n).toList();

  /// 来季の強さ予想(今の強さの順。0が1位)。
  List<int> powerRanking() => [for (final t in [...teams]..sort((a, b) => b.strength.compareTo(a.strength))) t.index];

  void setTraining(int level) {
    if (phase == Phase.playoffs || phase == Phase.seasonEnd) return;
    me.training = level.clamp(0, 2);
  }

  /// チームの方針の [axis] 番目の軸を [choice](0・1・2)にする。
  void setPolicy(int axis, int choice) {
    if (axis < 0 || axis >= me.policy.length || phase == Phase.over) return;
    final c = choice.clamp(0, 2);
    // 方針を変えると、慣れはゼロから(B-2)
    if (me.policy[axis] != c) {
      policyGames = 0;
      me.familiar = 0;
    }
    me.policy[axis] = c;
  }

  void setFocus(int id, Attr? a) {
    final p = _mineById(id);
    if (p != null) p.focus = a;
  }

  /// オフの練習の効き目。力の変わった分を返す(重点は能力のずれだけを動かす)。
  int _train(Player p, int d) {
    var b = 0;
    if (me.training == 2 && p.age <= 25 && d >= 0 && p.ovr < p.pot && rng.chance(0.35)) b = 1;
    if (me.training == 0 && p.age >= 30 && d < 0 && rng.chance(0.5)) b = 1;
    if (b != 0) {
      p.ovr = (p.ovr + b).clamp(35, 99);
      if (p.pot < p.ovr) p.pot = p.ovr;
      p.lastDelta += b;
    }
    final f = p.focus;
    if (f != null) {
      p.attrs[f.index] = math.min(p.attrs[f.index] + (me.staffLevel(Staff.development) == 3 ? 3 : 2), 15);
      final others = [for (final a in Attr.values) if (a != f) a];
      final o = others[rng.nextInt(others.length)];
      p.attrs[o.index] = math.max(p.attrs[o.index] - 1, -20);
    }
    return b;
  }

  /// 自分のチームの選手の気持ちを、区切りごとに動かす。
  /// 力の順位より出場の順が2つ以上下なら下がり、上なら上がる。チームの勝率でも動く。
  /// 相性が決まる要素(先発から9人目まで)。続けて一緒にいる選手の割合・不満の人数・好調の人数・勝ち。
  ({double continuity, int unhappy, int happy}) get chemFactors {
    final top = me.order.take(9).toList();
    if (top.isEmpty) return (continuity: 0.5, unhappy: 0, happy: 0);
    return (
      continuity: top.where((p) => p.tenure >= 1).length / top.length,
      unhappy: top.where((p) => p.morale < 35).length,
      happy: top.where((p) => p.morale >= 70).length,
    );
  }

  /// 区切りごとに、相性を目標へ寄せる(新しい選手が多い・不満がある・負けが続くと下がる)。
  void _updateChem() {
    final f = chemFactors;
    final top = me.order.take(9).toList();
    final leaders = top.where((p) => hasTrait(p, Trait.leader)).length.clamp(0, 2);
    final troublemakers = top.where((p) => hasTrait(p, Trait.troublemaker)).length;
    final target = 50 + (f.continuity - 0.5) * 20 + (me.winPct - 0.5) * 16 + (f.happy - 4) * 1.5 - f.unhappy * 6 + leaders * 3 - troublemakers * 3 + (skillOf(Skill.charisma) >= 2 ? skillOf(Skill.charisma) * 2 : 0);
    me.chem = (me.chem + ((target - me.chem) * 0.4).round()).clamp(0, 100);
  }

  void _updateMorale() {
    final order = me.order;
    final mins = me.playMinutes();
    final byOvr = [...me.roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
    final pct = me.winPct;
    for (var i = 0; i < order.length; i++) {
      final p = order[i];
      final expected = byOvr.indexOf(p);
      var d = 0;
      if (me.minutes.isEmpty) {
        if (i >= expected + 2 && expected < 9) d -= 3 + (i - expected);
        if (i < expected) d += 2;
      } else {
        // 出場時間を決めたときは、期待より何分少ないか・多いかで
        final diff = mins[i] - expectedMinutes(p);
        if (diff <= -6 && expectedMinutes(p) >= 8) d -= 3 + (-diff) ~/ 4;
        if (diff >= 4) d += 2;
      }
      if (pct >= 0.6) d += 3;
      if (pct < 0.4) d -= 3;
      // 勝ちたい選手は、勝ち負けに敏感
      if (personalityOf(p).value == Value.win) d += pct >= 0.55 ? 1 : pct < 0.4 ? -2 : 0;
      if (skillOf(Skill.charisma) > 0) d += 1;
      d += me.training == 2 && hasTrait(p, Trait.grinder) ? 0 : const [1, 0, -1][me.training.clamp(0, 2)];
      final before = p.morale;
      p.morale = (p.morale + d).clamp(0, 100);
      if (before >= 20 && p.morale < 20) _log(tr('${p.name}(${me.def.short})がトレードを希望', '${p.name} (${me.def.short}) requests a trade'));
    }
  }

  void _makeIncoming() {
    if (block >= tradeDeadlineBlock) return;
    final others = [for (var i = 0; i < teams.length; i++) if (i != mine) i];
    rng.shuffle(others);
    // トレードブロックに選手がいれば、まずその選手への申し込みを探す
    final onBlock = tradeBlock.where((id) => me.roster.any((p) => p.id == id)).toList();
    if (onBlock.isNotEmpty) {
      final id = onBlock[rng.nextInt(onBlock.length)];
      for (final t in others.take(8)) {
        final o = blockOfferFrom(teams, picks, mine, t, id, season, hardness: _hard(t), seen: _eyeFn(t), fashion: fashion);
        if (o != null) {
          incoming = o;
          final name = me.roster.firstWhere((p) => p.id == id).name;
          _mail(Sender.league, tr('${teams[t].def.short}が$nameに申し込み', '${teams[t].def.short} offer for $name'),
              tr('トレードブロックの$nameが欲しいという。進行の画面で中身を見て返事できる。', 'They want $name off your trade block. See the details and reply on the progress screen.'));
          return;
        }
      }
    }
    for (final t in others.take(4)) {
      final o = makeIncomingOffer(teams, picks, mine, t, season, hardness: _hard(t), seen: _eyeFn(t), fashion: fashion);
      if (o != null) {
        incoming = o;
        _mail(Sender.league, tr('${teams[t].def.short}からトレードの申し込み', 'Trade offer from ${teams[t].def.short}'),
            tr('進行の画面で、出す選手と受け取る選手を見て返事できる。', 'See who goes where and reply on the progress screen.'));
        return;
      }
    }
  }

  /// 届いた申し込みを受ける。
  bool acceptIncoming() {
    final o = incoming;
    if (o == null || !canTrade) return false;
    incoming = null;
    // 届いたあとで出す選手を放した・指名権が動いた、なら成り立たない。オーナーとの予算の約束も守る
    if (!callValid(o) || _tradeBudgetProblem(o) != null) return false;
    if (!judgeTrade(teams, picks, mine, o, season, hardness: _hard(o.partner), seen: _eyeFn(o.partner), fashion: fashion).ok) return false;
    _logTrade(mine, o);
    _fanTrade(o);
    _keepTrade(o);
    applyTrade(teams, picks, mine, o);
    tradesDone++;
    // 相手からの申し込みを受けると、信用が少し上がる(T-4)
    _addTrust(o.partner, 5);
    if (phase == Phase.draft) _advanceDraft();
    return true;
  }

  void declineIncoming() => incoming = null;

  // ------------------------------------------------------------ 疲れと休ませる判断

  /// 疲れたら休ませる、と決めた自分の選手の id。疲れが [wearRestLine] に届くと、次の試合を1つ休む(レギュラーシーズンだけ)。
  List<int> restIds = [];

  /// 休ませる設定を切り替える。
  void toggleRest(int id) {
    if (_mineById(id) == null) return;
    if (!restIds.remove(id)) restIds.add(id);
  }

  /// 自分の試合の前に、休ませる選手を決めて、その試合だけ出られないようにする(試合のあとに戻す)。
  /// 出られる選手が8人を切るときは休ませない。乱数は使わない。
  List<Player> _restBeforeGame() {
    final settled = restWhenSettled && standingSettled;
    if (restIds.isEmpty && !settled) return const [];
    var healthy = me.roster.where((p) => p.injured == 0).length;
    final out = <Player>[];
    // 順位が決まったあとは、疲れ$settledRestLine以上の主力(先発の5人)も休ませる
    final starters = {for (final p in me.order.take(5)) p.id};
    final cands = [
      for (final p in me.roster)
        if (p.injured == 0 && ((restIds.contains(p.id) && p.wear >= wearRestLine) || (settled && starters.contains(p.id) && p.wear >= settledRestLine))) p,
    ]..sort((a, b) => b.wear.compareTo(a.wear));
    for (final p in cands) {
      if (healthy <= 8) break;
      p.injured = 1;
      healthy--;
      out.add(p);
    }
    return out;
  }

  /// 疲れがたまっている自分の選手(疲れの多い順)。
  List<Player> get tiredPlayers => [for (final p in me.roster) if (p.wear >= wearRestLine) p]..sort((a, b) => b.wear.compareTo(a.wear));

  // ------------------------------------------------------------ トレードブロック

  /// トレードブロック(出してもよいと周りに知らせた自分の選手の id)。区切りのあと、この選手への申し込みが届きやすい。
  List<int> tradeBlock = [];

  /// トレードブロックに載せる・外す。載せると、本人の気持ちが少し下がる。
  void toggleTradeBlock(int id) {
    final p = _mineById(id);
    if (p == null) return;
    if (tradeBlock.remove(id)) return;
    tradeBlock.add(id);
    p.morale = (p.morale - 5).clamp(0, 100);
  }

  /// サイン＆トレードができない理由(できるなら null)。契約が切れる自分の選手を、再契約したうえでトレードに出す。
  String? signAndTradeProblem(Player p) {
    if (phase != Phase.contracts) return tr('オフの契約の画面だけ', 'Only during offseason signings');
    if (!expiring.contains(p.id)) return tr('契約が切れる選手だけ', 'Expiring contracts only');
    if (!canTrade) return tr('今はトレードできない', 'Trades are not allowed right now');
    return resignProblem(p);
  }

  /// サイン＆トレード: 求める条件(最長4年)で再契約して、そのままトレードブロックに載せる。
  /// 載せたあと、トレードの画面で申し込みを集められる(再契約した選手を出す形なので、受けるチームの年俸の決まりも通る)。
  bool signAndTrade(int id) {
    final p = _mineById(id);
    if (p == null || signAndTradeProblem(p) != null) return false;
    final years = math.min(4, askOf(p, me).maxYears);
    resign(id, years);
    if (!tradeBlock.contains(id)) tradeBlock.add(id);
    _log(tr('サイン＆トレード: ${p.name}と再契約し、トレードブロックに載せた', 'Sign-and-trade: re-signed ${p.name} and put him on the trade block'));
    return true;
  }

  /// トレードブロックの選手への、いま届く申し込み(チームごとに1つ。こちらに値打ちの高い順)。
  List<TradeOffer> blockOffers(int id) {
    if (!canTrade) return const [];
    final out = [
      for (var t = 0; t < teams.length; t++)
        if (t != mine) blockOfferFrom(teams, picks, mine, t, id, season, hardness: _hard(t), seen: _eyeFn(t), fashion: fashion),
    ].whereType<TradeOffer>().toList();
    double value(TradeOffer o) =>
        o.get.fold(0.0, (n, pid) => n + playerValue(teams[o.partner].roster.firstWhere((p) => p.id == pid), me.mode)) +
        o.getPicks.fold(0.0, (n, i) => n + pickValue(picks[i], me.mode, 15, season));
    out.sort((a, b) => value(b).compareTo(value(a)));
    return out;
  }

  /// 申し込みを受けて成立させる(トレードブロックから選んだもの)。
  bool acceptBlockOffer(TradeOffer o) {
    final ok = propose(o);
    if (ok) tradeBlock.removeWhere((id) => o.give.contains(id));
    return ok;
  }

  // ------------------------------------------------------------ 月間MVP

  /// 区切りの初めの、選手ごとの成績(id → [試合, 点, リバウンド, アシスト])。区切りの成績はここからの差。
  Map<int, List<int>> blockBase = {};

  /// 月間MVP(区切りごとに東西1人ずつ。古い順)。
  List<Award> monthly = [];

  void _snapshotBlock() {
    blockBase = {
      for (final t in teams)
        for (final p in t.roster) p.id: [p.stats.gp, p.stats.pts, p.stats.reb, p.stats.ast],
    };
  }

  /// 区切りを終えたら、東西で区切りのあいだいちばん良かった選手を選ぶ。
  void _giveMonthly() {
    for (final east in [true, false]) {
      (Player, Team, double, String)? best;
      for (final t in teams.where((t) => t.east == east)) {
        for (final p in t.roster) {
          final b = blockBase[p.id] ?? const [0, 0, 0, 0];
          final gp = p.stats.gp - b[0];
          if (gp < 10) continue;
          final ppg = (p.stats.pts - b[1]) / gp, rpg = (p.stats.reb - b[2]) / gp, apg = (p.stats.ast - b[3]) / gp;
          final score = ppg + 0.6 * rpg + 0.9 * apg + t.winPct * 10;
          if (best == null || score > best.$3) {
            best = (p, t, score, tr('${ppg.toStringAsFixed(1)}点 ${rpg.toStringAsFixed(1)}リ ${apg.toStringAsFixed(1)}ア', '${ppg.toStringAsFixed(1)} pts ${rpg.toStringAsFixed(1)} reb ${apg.toStringAsFixed(1)} ast'));
          }
        }
      }
      if (best == null) continue;
      monthly.add(Award(season: season, kind: AwardKind.month, player: best.$1.id, name: best.$1.nameJa, team: best.$2.index, line: best.$4, block: block));
      if (best.$2.index == mine) {
        _mail(Sender.league, tr('${best.$1.name}が月間MVP', '${best.$1.name} is Player of the Month'),
            tr('${east ? '東' : '西'}地区の月間MVPに選ばれた。${best.$4}', 'Named ${east ? 'East' : 'West'} Player of the Month. ${best.$4}'));
        best.$1.morale = (best.$1.morale + 5).clamp(0, 100);
      }
    }
  }

  /// 試合をまとめて進める先。
  bool get canSimToDeadline => phase == Phase.season && block < tradeDeadlineBlock;

  /// プレーオフ。地区ごとに1〜6位はそのまま、7〜10位はプレーインで2枠を争う。どの回戦も4勝で勝ち抜け。
  /// 始めていなければ最初から、1試合ずつ進めている途中なら続きから、最後まで戦う。
  void playPlayoffs() {
    if (phase != Phase.playoffs) return;
    if (!poLive) playoffs = [];
    _runBracket(null);
    _finishPlayoffs();
  }

  // ---------------------------------------------------------------- プレーオフを1試合ずつ

  /// プレーオフを1試合ずつ進めている途中か(2026-11-19、ユーザー「プレーオフを1試合ずつ」)。
  bool poLive = false;

  /// 自分の、いま戦っているシリーズ(1試合ずつ進めている途中だけ)。
  Series? get myLiveSeries =>
      phase == Phase.playoffs && poLive ? playoffs.where((s) => (s.high == mine || s.low == mine) && !s.over).lastOrNull : null;

  /// 采配するプレーオフの試合の乱数の種(見る途中と、確定した試合でそろう)。
  int get poLiveSeed => (seed * 1000003 + season * 9176 + 0x7a11 + playoffs.length * 131 + (myLiveSeries?.games.length ?? 0) * 17) & 0x7fffffff;

  /// 自分の、いちばん新しいプレーオフの試合(まだ無ければ null)。
  GameResult? get myLastPlayoffGame => playoffs.where((s) => (s.high == mine || s.low == mine) && s.games.isNotEmpty).lastOrNull?.games.last;

  /// プレーオフを始める。自分の最初の試合の手前まで進める(出られなければ最後まで)。
  void startPlayoffs() {
    if (phase != Phase.playoffs || poLive) return;
    playoffs = [];
    poLive = true;
    if (_runBracket(0)) _finishPlayoffs();
  }

  /// 自分の次の1試合を戦う(ほかのシリーズは、その前後に決まった順で進む)。[calls] は采配したとき。
  void playPlayoffGame({List<LiveCall>? calls}) {
    if (phase != Phase.playoffs || !poLive) return;
    if (_runBracket(1, calls: calls)) _finishPlayoffs();
  }

  /// 今のシリーズが決まるまで戦う。
  void playPlayoffSeries() {
    final s = myLiveSeries;
    while (s != null && phase == Phase.playoffs && poLive && myLiveSeries == s) {
      playPlayoffGame();
    }
  }

  /// プレーオフの組み合わせを、いつも同じ順にたどって進める。自分のシリーズは [myBudget] 試合まで(null なら最後まで)。
  /// 前から順にたどり直すので、途中で止めても、あとで続きから進められる。最後まで終わったら true。
  /// [myBudget] が null のときは前と同じ順で乱数を使う(自動で遊ぶGMの結果は変わらない)。
  bool _runBracket(int? myBudget, {List<LiveCall>? calls}) {
    var k = 0;
    var budget = myBudget;
    var live = calls;
    var stopped = false;
    Series? run(int high, int low, int need, int round) {
      if (stopped) return null;
      final Series s;
      if (k < playoffs.length) {
        s = playoffs[k];
      } else {
        s = Series(high: high, low: low, need: need, round: round);
        playoffs.add(s);
      }
      k++;
      final mineIn = s.high == mine || s.low == mine;
      while (!s.over) {
        if (mineIn && budget != null) {
          if (budget == 0) {
            stopped = true;
            return null;
          }
          budget = budget! - 1;
          final seed = live == null ? null : poLiveSeed;
          final rested = _restBeforeGame();
          final opp = s.high == mine ? s.low : s.high;
          final keep = _counterFor(opp, s.highWins + s.lowWins);
          try {
            s.playOne(teams, rng, mine, liveSeed: seed, calls: live ?? const []);
            _sawTeam(s.high == mine ? s.low : s.high);
            if (s.games.isNotEmpty) _noteCombos(s.games.last);
          } finally {
            for (final p in rested) {
              p.injured = 0;
            }
            if (keep != null) teams[opp].policy = keep;
          }
          live = null;
        } else {
          // 自分のシリーズは、休ませると決めた選手を休ませる(自動で遊ぶGMは決めないので、何も変わらない)
          final rested = mineIn ? _restBeforeGame() : const <Player>[];
          try {
            s.playOne(teams, rng, mine);
            if (mineIn) {
              _sawTeam(s.high == mine ? s.low : s.high);
              if (s.games.isNotEmpty) _noteCombos(s.games.last);
            }
          } finally {
            for (final p in rested) {
              p.injured = 0;
            }
          }
        }
      }
      return s;
    }

    final champs = <int>[];
    for (final east in [true, false]) {
      final st = standings(teams, east: east).map((t) => t.index).toList();
      // プレーイン: 7位と8位の勝者が7番目。敗者と、9位と10位の勝者が8番目を争う
      final a = run(st[6], st[7], 1, 0);
      if (a == null) return false;
      final b = run(st[8], st[9], 1, 0);
      if (b == null) return false;
      final c = run(a.loser, b.winner, 1, 0);
      if (c == null) return false;
      final seeds = [...st.take(directSeeds), a.winner, c.winner];
      // 1回戦: 1-8・4-5・2-7・3-6。勝ち上がりは山の形のまま
      var alive = [seeds[0], seeds[7], seeds[3], seeds[4], seeds[1], seeds[6], seeds[2], seeds[5]];
      for (var round = 1; alive.length > 1; round++) {
        final next = <int>[];
        for (var j = 0; j < alive.length; j += 2) {
          final hi = st.indexOf(alive[j]) < st.indexOf(alive[j + 1]) ? alive[j] : alive[j + 1];
          final lo = hi == alive[j] ? alive[j + 1] : alive[j];
          final s = run(hi, lo, 4, round);
          if (s == null) return false;
          next.add(s.winner);
        }
        alive = next;
      }
      champs.add(alive.single);
    }
    // ファイナルは、シーズンの成績が上のほうがホーム
    final all = standings(teams).map((t) => t.index).toList();
    final hi = all.indexOf(champs[0]) < all.indexOf(champs[1]) ? champs[0] : champs[1];
    return run(hi, hi == champs[0] ? champs[1] : champs[0], 4, 4) != null;
  }

  void _finishPlayoffs() {
    poLive = false;
    _giveAwards();
    _closeSeason();
    _log(tr('優勝: ${teams[champion].name}(ファイナルで${teams[finals!.loser].def.short}を${finals!.winner == finals!.high ? finals!.highWins : finals!.lowWins}勝${finals!.winner == finals!.high ? finals!.lowWins : finals!.highWins}敗)',
        'Champions: ${teams[champion].name} (beat ${teams[finals!.loser].def.short} ${finals!.winner == finals!.high ? finals!.highWins : finals!.lowWins}-${finals!.winner == finals!.high ? finals!.lowWins : finals!.highWins} in the Finals)'));
    phase = Phase.seasonEnd;
  }

  /// ファイナル。
  Series? get finals => playoffs.isNotEmpty && playoffs.last.round == 4 ? playoffs.last : null;

  int get champion => finals?.winner ?? -1;

  /// 自分のチームのプレーオフの結果(0〜5)。
  int get myResult {
    if (finals == null) return 0;
    if (champion == mine) return 5;
    for (final s in playoffs) {
      if (s.round >= 1 && s.loser == mine) return s.round;
    }
    return 0;
  }

  /// 自分の地区での順位(1始まり)。
  int get confRank => standings(teams, east: me.east).indexWhere((t) => t.index == mine) + 1;

  // ---------------------------------------------------------------- 記録帳

  /// 記録帳(種類 → いちばんの記録)。自分のチームの試合とシーズンの成績から。破ると知らせる。
  Map<String, RecordEntry> records = {};

  void _setRecord(String key, double v, String name) {
    final old = records[key];
    if (old != null && v <= old.value) return;
    records[key] = RecordEntry(v, name, season);
    if (old != null) {
      _log(tr('記録更新: ${recordLabels[key]} ${recordText(key, v)}($name・前は${recordText(key, old.value)})',
          'New record: ${recordLabels[key]} ${recordText(key, v)} (${localName(name)}, old mark ${recordText(key, old.value)})'));
    }
  }

  // ---------------------------------------------------------------- ライバル

  /// 相手ごとの通算の対戦(チームの番号 → [勝ち, 負け, プレーオフで当たった回数, プレーオフの勝ち越し(勝ち−負け)])。
  Map<int, List<int>> h2h = {};

  List<int> _h2h(int opp) => h2h.putIfAbsent(opp, () => [0, 0, 0, 0]);

  /// 宿敵(対戦が多く、プレーオフで当たった相手ほど上)。まだ決まらなければ null。
  int? get rival {
    int? best;
    var bestScore = 5;
    for (final e in h2h.entries) {
      final r = e.value;
      final score = r[0] + r[1] + r[2] * 6;
      if (score > bestScore) {
        bestScore = score;
        best = e.key;
      }
    }
    return best;
  }

  /// 宿敵との対戦の説明。
  String rivalLine(int opp) {
    final r = h2h[opp] ?? [0, 0, 0, 0];
    return tr('通算 ${r[0]}勝${r[1]}敗・プレーオフで${r[2]}回対戦', 'All-time ${r[0]}-${r[1]}, met ${plural(r[2], 'time')} in the playoffs');
  }

  /// 自分のチームの試合の、選手の数字から1試合の記録を見る。
  void _checkGameRecords(List<GameResult> games) {
    for (final g in games) {
      if (g.involves(mine)) {
        final opp = g.home == mine ? g.away : g.home;
        _h2h(opp)[g.winner == mine ? 0 : 1]++;
      }
      for (final l in [...g.box, ...g.oppBox]) {
        _setRecord('g_pts', l.pts.toDouble(), l.nameJa);
        _setRecord('g_reb', l.reb.toDouble(), l.nameJa);
        _setRecord('g_ast', l.ast.toDouble(), l.nameJa);
        _setRecord('g_stl', l.stl.toDouble(), l.nameJa);
        _setRecord('g_blk', l.blk.toDouble(), l.nameJa);
      }
    }
    if (me.streak > 0) _setRecord('s_streak', me.streak.toDouble(), me.def.short);
  }

  /// シーズンの終わりに、シーズンの記録を見る(40試合以上出た選手の平均)。
  void _checkSeasonRecords() {
    _setRecord('s_wins', me.wins.toDouble(), me.def.short);
    for (final t in teams) {
      for (final p in t.roster) {
        final s = p.stats;
        if (s.gp < 40) continue;
        _setRecord('s_ppg', s.pts / s.gp, p.nameJa);
        _setRecord('s_rpg', s.reb / s.gp, p.nameJa);
        _setRecord('s_apg', s.ast / s.gp, p.nameJa);
      }
    }
  }

  void _closeSeason() {
    _checkSeasonRecords();
    for (final s in playoffs) {
      if (s.round >= 1 && (s.high == mine || s.low == mine)) {
        final opp = s.high == mine ? s.low : s.high;
        final r = _h2h(opp);
        r[2]++;
        r[3] += s.winner == mine ? 1 : -1;
      }
    }
    final res = myResult;
    lastTax = luxuryTaxTrust(me.payroll);
    _booksClosed = true;
    // ぜいたく税は、超えた分の1.5倍を払う。プレーオフのホームの試合も入場収入になる
    if (me.payroll > taxLine) costs += ((me.payroll - taxLine) * 1.5).round();
    final poHome = playoffs.where((s) => s.round >= 1 && (s.high == mine || s.low == mine)).fold(0, (n, s) => n + (s.games.where((g) => g.home == mine).length));
    _earn(Income.playoffs, poHome * ((gatePerGame + concessionPerGame) * 1.5).round());
    _sponsorIncome(res);
    lastProfit = profit;
    for (final g in goals) {
      g.met = goalOk(g);
    }
    final goalDelta = goals.where((g) => g.kind != GoalKind.wins).fold(0, (n, g) => n + (g.met! ? goalTrust : -goalTrust));
    // 人気: 勝率とプレーオフで動く
    hype = (hype + ((me.winPct - 0.5) * 40).round() + const [-4, 3, 6, 9, 12, 16][res] + mediaHype + (facilityLevel(Facility.arena) - 1) * 2).clamp(0, 100);
    // オーナーの性格に合う年は、信頼に上乗せが付く(嫌われて減ることはない)
    final liked = switch (ownerType) {
      OwnerType.winNow => res >= 3 ? 5 : 0,
      OwnerType.steady => profit >= 0 && lastTax == 0 ? 3 : 0,
      OwnerType.youth => goals.any((g) => g.kind == GoalKind.youth && g.met == true) ? 5 : 0,
      OwnerType.popular => me.winPct > 0.5 ? 3 : 0,
    };
    // 予算を守った年(上限か税の手前を約束していたとき)
    final kept = budgetLevel < 2 && me.payroll <= budgetCap ? (budgetLevel == 0 ? 6 : 3) : 0;
    // 目標の話し合い: 下げてもらった年は少し引かれ、上を約束した年は果たせば上乗せ・外せば減る
    final stance = switch (goalStance) {
      1 => -5,
      2 => me.wins >= target ? 8 : -3,
      _ => 0,
    };
    // 記者に「優勝を狙う」と言った約束
    for (final x in openPromises.where((x) => x.kind == PromiseKind.playoffs && x.season == season)) {
      final ok = goalOk(OwnerGoal(GoalKind.playoffs));
      _settle(x, ok);
      hype = (hype + (ok ? 3 : -4)).clamp(0, 100);
      trust = (trust + (ok ? 2 : -2)).clamp(0, 100);
    }
    _settleForecast();
    final declare = _settleDeclare(res);
    final raw = ((me.wins - target) * 1.5).round() + resultTrust[res] - lastTax + goalDelta + liked + kept + stance + declare;
    // オーナーの厳しさ: 信頼が減るときだけ、難しさの倍率をかける
    final delta = raw < 0 ? (raw * difficulty.ownerStrict).round() : raw;
    trust = (trust + delta).clamp(0, 100);
    history.add(SeasonRecord(season: season, wins: me.wins, losses: me.losses, rank: confRank, result: res, trustAfter: trust, target: target));
    _checkScenario(res);
    if (trust <= 0) fired = true;
    jobOffers = fired ? _makeOffers() : [];
    _awardRating(res);
    if (finals != null) {
      champs.add([season, champion, finals!.loser]);
      _moveEra(champion);
    }
    // 選手の年ごとの成績を残す(シーズンの終わりにいたチームで)
    for (final t in teams) {
      for (final p in t.roster) {
        final s = p.stats;
        if (s.gp > 0) p.career.add([season, t.index, s.gp, s.pts, s.reb, s.ast, p.ovr]);
      }
    }
  }

  /// 前のシーズンの、オーナーの信頼の変わり方。
  int get lastTrustDelta {
    if (history.isEmpty) return 0;
    // 誘いを受けて移った最初のシーズンは、信頼40から始めている
    final moved = stints.length > 1 && history.last.season == stintStart;
    final prev = moved ? 40 : history.length >= 2 ? history[history.length - 2].trustAfter : startTrust;
    return history.last.trustAfter - prev;
  }

  /// 解任を取り消す(動画を見たとき。1度だけ)。信頼は少し戻る。
  bool get canRescue => fired && !rescueUsed && phase == Phase.seasonEnd;

  void rescue() {
    if (!canRescue) return;
    rescueUsed = true;
    fired = false;
    trust = 15;
    history.last = SeasonRecord(
      season: history.last.season,
      wins: history.last.wins,
      losses: history.last.losses,
      rank: history.last.rank,
      result: history.last.result,
      trustAfter: trust,
      target: history.last.target,
    );
  }

  /// 任期を自分で終える(シーズンの結果を見たあと)。任期に上限は無いので、やめたいときはここで。
  void endCareer() {
    if (phase == Phase.seasonEnd) phase = Phase.over;
  }

  // ---------------------------------------------------------------- GM の格

  /// GM の格の通算の点と、最初の10シーズンで取った点(ランキングはこちらで比べる)。
  int gmPoints = 0;
  int gmPointsFirst10 = 0;

  /// 直前のシーズンの点の内訳(難しさの倍率をかけたあと)。
  List<RatingPart> lastRating = [];

  int get gmLevel => ratingLevelOf(gmPoints);

  // ---------------------------------------------------------------- 技能

  /// 技能の段階([Skill] の順に 0〜3)。
  List<int> skills = List.filled(Skill.values.length, 0);

  int skillOf(Skill s) => skills[s.index];

  /// 使える技能の点(格が1つ上がるごとに1点)。
  int get skillPoints => gmLevel - 1 - skills.fold(0, (a, b) => a + b);

  String? skillProblem(Skill s) {
    if (skillOf(s) >= skillMax) return tr('もう最高の段階', 'Already maxed out');
    if (skillPoints <= 0) return tr('技能の点が無い(格が上がると1点)', 'No skill points (1 per GM Level up)');
    return null;
  }

  void learnSkill(Skill s) {
    if (skillProblem(s) != null) return;
    skills[s.index]++;
  }

  /// 代理人との値切りの最大の往復(交渉の技能で1回増える)。
  int get haggleLimit => maxHaggle + (skillOf(Skill.negotiation) >= 3 ? 1 : 0);

  /// 直前のシーズンで格が上がったか(上がる前の段階。上がっていなければ null)。
  int? levelBefore;

  /// シーズンの結果から点をつける。賞のあと、信頼を動かしたあとに呼ぶ。
  void _awardRating(int res) {
    final scale = difficulty.ratingScale;
    final parts = <RatingPart>[];
    void add(String label, int raw) {
      final pts = (raw * scale).round();
      if (pts > 0) parts.add(RatingPart(label, pts));
    }

    if (res > 0) {
      add(
          res == 5
              ? tr('優勝', 'Won the title')
              : res == 4
                  ? tr('ファイナルまで進んだ', 'Reached the Finals')
                  : res == 3
                      ? tr('地区決勝まで進んだ', 'Reached the Conf. Finals')
                      : res == 2
                          ? tr('2回戦まで進んだ', 'Reached the Second Round')
                          : tr('プレーオフに出た', 'Made the playoffs'),
          playoffPoints[res]);
    }
    if (me.wins > me.losses) add(tr('勝ち越し', 'Winning record'), 5);
    for (final a in awardsOf(season)) {
      if (a.team != mine || !draftedIds.contains(a.player)) continue;
      final raw = switch (a.kind) {
        AwardKind.mvp || AwardKind.finalsMvp => 20,
        AwardKind.month => 0,
        AwardKind.allLeague1 || AwardKind.allLeague2 || AwardKind.allLeague3 => 5,
        _ => 10,
      };
      if (raw > 0) add(tr('自分で指名した${a.name}が${a.kind.label}', 'Your draftee ${localName(a.name)}: ${a.kind.label}'), raw);
    }
    for (final g in goals) {
      if (g.met == true) add(tr('オーナーの目標「${g.kind.label}」', 'Owner goal: "${g.kind.label}"'), 5);
    }
    if (lastProfit > 0 && !goals.any((g) => g.kind == GoalKind.profit && g.met == true)) add(tr('黒字', 'Profit'), 5);
    if (goalStance == 2 && me.wins >= target) add(tr('オーナーに約束した$target勝を果たした', 'Hit the ${plural(target, 'win')} promised to the owner'), 10);
    // オフにした約束は、期限の来るシーズン(次のシーズン)の評価で数える
    final keptNow = promises.where((x) => (x.due - 1) ~/ blocksPerSeason == season && x.state == PromiseState.kept).length;
    if (keptNow > 0) add(tr('選手や記者との約束を守った($keptNow件)', 'Kept promises to players or press ($keptNow)'), 3 * keptNow.clamp(0, 3));
    final before = gmLevel;
    final total = parts.fold(0, (n, x) => n + x.points);
    gmPoints += total;
    if (history.length <= 10) gmPointsFirst10 += total;
    lastRating = parts;
    levelBefore = gmLevel > before ? before : null;
  }

  // ---------------------------------------------------------------- オフ

  /// シーズンを閉じてオフへ(成長・引退・契約の年数を進め、ドラフトの準備をする)。
  void toOffseason() {
    if (phase != Phase.seasonEnd) return;
    if (fired) {
      phase = Phase.over;
      return;
    }
    news = [];
    growth = [];
    leagueGrowth = [];
    optionPending = [];
    for (final p in [...freeAgents, ...me.roster]) {
      p
        ..tenDay = 0
        ..tenDayCount = 0;
    }
    for (final t in teams) {
      t.deadCap = t.deadLater.isEmpty ? 0 : t.deadLater.removeAt(0);
      final retired = <Player>[];
      for (final p in t.roster) {
        final start = p.ovr;
        var d = ageOneYear(p, rng);
        final byAge = d;
        var byCoach = 0, byTraining = 0;
        p.injured = 0;
        // コーチの段階で若手の伸びが変わる(力が上がる年だけ)
        final coach = t.staffLevel(Staff.development);
        if (p.age <= 26 && d >= 0) {
          var b = coach == 3 && rng.chance(0.55) ? 1 : coach == 1 && rng.chance(0.4) ? -1 : 0;
          // 育成の技能(自分のチームだけ。段階が0なら乱数を使わない)
          if (t.index == mine && skillOf(Skill.development) > 0 && rng.chance(0.12 * skillOf(Skill.development))) b += 1;
          if (b != 0) {
            p.ovr = (p.ovr + b).clamp(35, 99);
            if (p.pot < p.ovr) p.pot = p.ovr;
            p.lastDelta += b;
            d += b;
            byCoach = b;
          }
        }
        if (t.index == mine) {
          byTraining = _train(p, d);
          d += byTraining;
        }
        // 出場時間と性格(どのチームも。乱数は使わない)。自分のチームは練習施設も
        final extra = [
          ...extraGrowth(p, d),
          if (t.index == mine && d >= 0 && p.ovr < p.pot && p.age <= const [0, 0, 22, 24][facilityLevel(Facility.training)]) (Facility.training.label, 1),
        ];
        for (final (label, v) in extra) {
          p.ovr = (p.ovr + v).clamp(35, 99);
          // 伸び方の型: 遅咲きと化けるは伸びしろも上がり、伸び悩むは下がる
          if (label == GrowthType.late.label && v > 0 && p.pot < p.ovr + 1) p.pot = math.min(99, p.ovr + 1);
          if (label == GrowthType.boom.label && v > 0) p.pot = math.min(99, math.max(p.pot + 2, p.ovr + 4));
          if (label == GrowthType.bust.label) p.pot = math.max(p.ovr, p.pot - 1);
          // 型らしい伸びを見せたら、自分のチームの選手の型が分かる
          if (t.index == mine && GrowthType.values.any((x) => x.label == label)) growthKnown.add(p.id);
          if (p.pot < p.ovr) p.pot = p.ovr;
          p.lastDelta += v;
          d += v;
        }
        _noteLeagueGrowth(GrowthLine(name: p.name, age: p.age, before: start, after: p.ovr, team: t.index));
        if (t.index == mine) {
          growth.add(GrowthLine(name: p.nameJa, age: p.age, before: start, after: p.ovr, focus: p.focus, parts: [
            if (byAge != 0) (p.age <= 25 ? tr('年齢(若さ)', 'Age (youth)') : tr('年齢', 'Age'), byAge),
            if (byCoach != 0) (tr('育成コーチ', 'Development coach'), byCoach),
            if (byTraining != 0) (tr('練習の強さ', 'Practice intensity'), byTraining),
            ...extra,
          ]));
        }
        p.years--;
        p.tenure++;
        if (p.nextSalary != null) {
          p.salary = p.nextSalary!;
          p.nextSalary = null;
        } else if (p.raise > 0 && p.years > 0) {
          p.salary = (p.salary * (1 + p.raise / 100)).round().clamp(minSalary, maxSalaryFor(p.exp));
        }
        if (p.years <= 0) p.raise = 0;
        // 選択権の年が来た選手: 次の年を使うか決める(自分のチームは契約の画面で。相手はここで決める)
        if (p.optionYears > 0 && p.years == p.optionYears) {
          if (t.index == mine) {
            optionPending.add(p.id);
          } else if (p.ovr >= 55 || playerValue(p, t.mode) > 8) {
            _exerciseOption(p);
          } else {
            p
              ..years = 0
              ..optionYears = 0;
          }
        }
        if (t.index == mine) {
          if (d >= 4) news.add(tr('${p.name}が大きく伸びた(OVR ${shown(p.ovr)})', '${p.name} made a big jump (OVR ${shown(p.ovr)})'));
          if (d <= -4) news.add(tr('${p.name}の力が落ちた(OVR ${shown(p.ovr)})', '${p.name} declined (OVR ${shown(p.ovr)})'));
        }
        // もう1年と頼まれた選手は残る(乱数の使い方は変えない)
        if (retires(p, rng) && !(t.index == mine && stayIds.contains(p.id))) retired.add(p);
      }
      for (final p in retired) {
        t.roster.remove(p);
        _toHall(p, t.index);
        _noteRetiree(p);
        if (t.index == mine) news.add(tr('${p.name}(${p.age}歳)が引退した', '${p.name} (age ${p.age}) retired'));
        if (t.index == mine && !retiredNames.contains(p.nameJa) && (p.tenure >= 5 || (p.tenure >= 3 && p.allStars >= 2))) {
          // 題と本文は、答えたときに名前と在籍を読み戻す(上の offRetire)。形を変えるときは両方を直す
          _mail(Sender.owner, tr('${p.name}の引退を、どう送り出すか', 'Send-off for ${p.name}'),
              tr('${p.name}(${p.age}歳)がこのチームで${p.tenure}シーズンを過ごし、引退した。${p.allStars > 0 ? 'オールスター${p.allStars}回。' : ''}\n'
                  '背番号${jerseyOf(p)}を永久欠番にすると、人気(+4)とチームの相性(+2)が上がる。記念の映像を流すだけなら、人気が少し上がる(+1)。',
                  '${p.name} (age ${p.age}) has retired after playing with this team for ${plural(p.tenure, 'season')}.${p.allStars > 0 ? ' ${plural(p.allStars, 'All-Star selection')}.' : ''}\n'
                  'Retiring jersey #${jerseyOf(p)} raises fan hype (+4) and team chemistry (+2). Just playing a tribute video raises hype a little (+1).'),
              kind: MsgKind.offRetire, choices: [tr('背番号${jerseyOf(p)}を永久欠番にする', 'Retire jersey #${jerseyOf(p)}'), tr('記念の映像を流す', 'Play a tribute video')], player: p.id);
        }
        if (p.ovr >= 72 || t.index == mine) _log(tr('引退: ${p.name}(${t.def.short}・${p.age}歳)', 'Retired: ${p.name} (${t.def.short}, age ${p.age})'));
      }
    }
    _runMentor();
    for (final p in freeAgents) {
      ageOneYear(p, rng);
    }
    freeAgents.removeWhere((p) {
      final gone = retires(p, rng);
      if (gone) {
        _toHall(p, p.career.isEmpty ? -1 : p.career.last[1]);
        _noteRetiree(p);
      }
      return gone || p.ovr < 45;
    });
    // 2ウェイの選手も年を取る。契約が切れたら自由契約に出る(戻したければ自由契約から取り直す)
    for (final p in [...me.twoWay]) {
      final start = p.ovr;
      ageOneYear(p, rng);
      p.years--;
      if (retires(p, rng)) {
        me.twoWay.remove(p);
        news.add(tr('${p.name}(${p.age}歳・2ウェイ)が引退した', '${p.name} (age ${p.age}, two-way) retired'));
      } else if (p.years <= 0) {
        me.twoWay.remove(p);
        p.salary = askOf(p, teams[(mine + 1) % teams.length]).salary;
        freeAgents.add(p);
        news.add(tr('${p.name}の2ウェイ契約が切れた(自由契約へ)', '${p.name}\'s two-way deal expired (now a free agent)'));
      } else if (p.ovr - start >= 4) {
        news.add(tr('${p.name}(2ウェイ)が大きく伸びた(OVR ${shown(p.ovr)})', '${p.name} (two-way) made a big jump (OVR ${shown(p.ovr)})'));
      }
    }
    offStartIds = [for (final p in me.roster) p.id];
    offStartRank = strengthRank(mine);
    // ドラフト
    // 1回戦に出たチーム(プレーインを勝ち抜いたチームを含む)は、くじに入らない
    final inPlayoffs = {for (final s in playoffs.where((s) => s.round == 1)) ...[s.high, s.low]}.toList();
    lotteryPre = standings(teams).reversed.map((t) => t.index).where((i) => !inPlayoffs.contains(i)).toList();
    order = draftOrder(teams, picks, season, inPlayoffs, rng);
    _applySwaps();
    for (final i in conveyedBack) {
      _log(tr('保護: ${teams[picks[i].from].def.short}の1巡目は上位${picks[i].protect}位に入ったので、${teams[picks[i].from].def.short}に戻った',
          'Protected: ${teams[picks[i].from].def.short}\'s 1st-rounder landed in the top ${picks[i].protect}, so it stays with ${teams[picks[i].from].def.short}'));
    }
    final main = makeProspects(rng, nextId, order.length + 8, name: _uniqueName, cls: draftClassFor(season));
    // 層を厚くする(2巡目の後半にも選ぶ余地を残す)。リーグの続きをずらさないよう、別の乱数で作る
    final deepRng = Rng(seed * 104723 + season * 613 + 29);
    final used = {..._usedNames, for (final p in main) p.player.nameJa};
    String deepName() {
      var n = randomName(deepRng);
      for (var i = 0; i < 200 && used.contains(n); i++) {
        n = randomName(deepRng);
      }
      used.add(n);
      return n;
    }

    prospects = [...main, ...makeProspects(deepRng, nextId, deepProspects, name: deepName, deep: true)];
    _applyScoutPrep();
    board = [];
    draftAt = 0;
    draftLog = [];
    scoutsLeft = 1 + me.staffLevel(Staff.scout) + skillOf(Skill.eye);
    scoutAdUsed = false;
    workoutsLeft = workoutsPerDraft;
    workedOut = [];
    phase = Phase.draft;
    _advanceDraft();
  }

  /// 今の指名権(ドラフト中)。
  DraftPick? get currentPick => phase == Phase.draft && draftAt < order.length ? picks[order[draftAt]] : null;

  bool get myTurn => currentPick?.owner == mine;

  /// ドラフトで数える人数(契約が切れる選手は数えない)。
  int get signedCount => me.roster.where((p) => p.years > 0).length;

  /// 指名できない理由(できるなら null)。
  String? get draftProblem {
    if (signedCount >= offseasonRoster) {
      return tr('契約中の選手が$offseasonRoster人いて、これ以上は指名できない。トレードで減らすか、見送る', 'You have ${plural(offseasonRoster, 'player')} under contract and cannot draft more. Trade someone or pass');
    }
    return null;
  }

  bool get canDraftPick => myTurn && draftProblem == null;

  /// チームのポジションごとの人数。
  Map<Pos, int> posCounts(Team t) => {for (final p in Pos.values) p: t.roster.where((x) => x.pos == p).length};

  /// いちばん人数の少ないポジション(同じなら PG から)。
  Pos _neededPos(Team t) {
    final c = posCounts(t);
    return Pos.values.reduce((a, b) => c[b]! < c[a]! ? b : a);
  }

  /// 自分の番まで、相手のチームの指名を進める。
  void _advanceDraft() {
    while (phase == Phase.draft && draftAt < order.length && picks[order[draftAt]].owner != mine) {
      final pick = picks[order[draftAt]];
      final t = teams[pick.owner];
      final p = aiDraftChoice(prospects, t.mode, rng, counts: posCounts(t), wanted: workedOut.toSet());
      _sign(t, p, draftAt);
      draftAt++;
    }
    if (draftAt >= order.length) _endDraft();
  }

  void _sign(Team t, Prospect p, int overall) {
    p.pickedBy = t.index;
    p.pickNo = overall + 1;
    draftLog.add(prospects.indexOf(p));
    if (overall == 0) _log(tr('ドラフト全体1位: ${p.player.name}(${t.def.short})', 'No. 1 overall pick: ${p.player.name} (${t.def.short})'));
    final (sal, yrs) = rookieContract(overall);
    p.player
      ..salary = sal
      ..years = yrs
      ..optionYears = rookieOptionYears(overall)
      ..drafted = t.name;
    t.roster.add(p.player);
    if (t.index == mine) draftedIds.add(p.player.id);
  }

  /// 自分の番で、候補を指名する。
  void pickProspect(Prospect p) {
    if (!canDraftPick || p.pickedBy != null || (rookieMustPick && p.player.made == null)) return;
    final pot = shown(p.player.pot);
    _fan(pot >= 82 ? 2 : pot >= 74 ? 1 : 0, tr('${p.player.name}の指名', 'drafting ${p.player.name}'));
    _sign(me, p, draftAt);
    draftAt++;
    _advanceDraft();
  }

  /// 自分の番を飛ばす(指名しない)。
  void passPick() {
    if (!myTurn) return;
    draftAt++;
    _advanceDraft();
  }

  /// 自分のボード(注目の候補の選手 id。印を付けた順)。
  List<int> board = [];

  void toggleBoard(Prospect p) {
    if (!board.remove(p.player.id)) board.add(p.player.id);
  }

  /// 次の自分の指名までに、ほかのチームが何人取るか(自分の番なら0、指名権が無ければ null)。
  int? picksBeforeMine() {
    for (var k = draftAt; k < order.length; k++) {
      if (picks[order[k]].owner == mine) return k - draftAt;
    }
    return null;
  }

  /// ドラフトごとに呼べるワークアウトの数。
  static const workoutsPerDraft = 2;
  int workoutsLeft = 0;

  /// ワークアウトに呼んだ候補(選手の id)。話が漏れて、ほかのチームも高く見る。
  List<int> workedOut = [];

  /// 候補をワークアウトに呼ぶ。今の力と伸びしろが正確に分かり、性格も分かる。
  /// ただし狙いが漏れ、ほかのチームもその候補を高く見るようになる。乱数は使わない。
  void workout(Prospect p) {
    if (phase != Phase.draft || workoutsLeft <= 0 || p.pickedBy != null || workedOut.contains(p.player.id)) return;
    workoutsLeft--;
    workedOut = [...workedOut, p.player.id];
    p
      ..scouted = true
      ..ovrLo = p.player.ovr
      ..ovrHi = p.player.ovr
      ..potLo = p.player.pot
      ..potHi = p.player.pot;
    p.player.traitsKnown = true;
  }

  /// ドラフトのうわさ: 今から自分の次の指名までに、ほかのチームが取りそうな候補(指名の番号・チーム・候補)。
  List<(int, int, Prospect)> draftRumors({int max = 6}) {
    if (phase != Phase.draft) return const [];
    final open = [for (final p in prospects) if (p.pickedBy == null) p];
    final wanted = workedOut.toSet();
    final out = <(int, int, Prospect)>[];
    // 自分の番なら、その次から見る
    var k = draftAt + (myTurn ? 1 : 0);
    for (; k < order.length && out.length < max; k++) {
      final owner = picks[order[k]].owner;
      if (owner == mine) break;
      final t = teams[owner];
      final g = aiDraftGuess(open, t.mode, counts: posCounts(t), wanted: wanted);
      if (g == null) break;
      open.remove(g);
      out.add((k + 1, owner, g));
    }
    return out;
  }

  void scoutProspect(Prospect p) {
    if (phase != Phase.draft || scoutsLeft <= 0 || p.scouted || p.pickedBy != null) return;
    scoutsLeft--;
    scout(p, rng, level: me.staffLevel(Staff.scout));
  }

  /// 動画を見てスカウトを2回増やす(ドラフトごとに1度)。
  bool get canAddScouts => phase == Phase.draft && !scoutAdUsed && draftAt < order.length;

  void addScouts() {
    if (!canAddScouts) return;
    scoutAdUsed = true;
    scoutsLeft += 2;
  }

  /// 過去のドラフト(新しい年から12年分)。
  List<DraftRecord> draftHistory = [];

  /// 記録のある年(新しい順)。
  List<int> draftYears() => ({for (final x in draftHistory) x.season}.toList()..sort((a, b) => b.compareTo(a)));

  /// 次のドラフトの指名の順の見込み(くじの前。今の勝率の低い順、同じなら戦力の低い順)。
  /// 返すのは (元のチーム, 指名権の持ち主, 保護) の並び(1巡目のあと2巡目)。乱数は使わない。
  List<(int, int, int)> projectedDraftOrder() {
    // シーズン中とプレーオフは今の勝率で、それ以外(シーズン前など)はまだ試合が無いので戦力の低い順
    final byStrength = phase == Phase.preseason || phase == Phase.contracts;
    // 契約の時期は今年のドラフトが済んでいるので、次の年の指名権を並べる
    final s = phase == Phase.contracts ? season + 1 : season;
    final byRecord = [...teams]
      ..sort((a, b) {
        final w = byStrength ? 0 : a.winPct.compareTo(b.winPct);
        return w != 0 ? w : a.strength.compareTo(b.strength);
      });
    return [
      for (final round in [1, 2])
        for (final t in byRecord)
          for (final pk in picks)
            if (pk.season == s && pk.round == round && pk.from == t.index) (pk.from, pk.owner, pk.protect),
    ];
  }

  void _endDraft() {
    _joinUndrafted();
    // リーグ全体の指名を残す(過去のドラフトの表)
    for (final p in prospects) {
      if (p.pickedBy == null || p.pickNo == null) continue;
      draftHistory.add(DraftRecord(season: season, no: p.pickNo!, team: p.pickedBy!, id: p.player.id, name: p.player.name, pos: p.player.pos.index, ovr: p.player.ovr, pot: p.player.pot));
    }
    draftHistory.removeWhere((x) => x.season <= season - 12);
    // 指名されなかった候補の一部は、最低年俸の自由契約に
    for (final p in prospects.where((p) => p.pickedBy == null).take(4)) {
      p.player
        ..salary = minSalary
        ..years = 1;
      freeAgents.add(p.player);
    }
    // 指名権を1年進める
    picks.removeWhere((p) => p.season <= season);
    _fillPicks(season + 1);
    _startContracts();
  }

  void _startContracts() {
    haggled = [];
    agentAsks = {};
    rfa = [];
    sheet = null;
    capYear++;
    mleUsed = false;
    phase = Phase.contracts;
    expiring = [for (final p in me.roster) if (p.years <= 0) p.id];
    // 相手のチームの契約切れ
    for (final t in teams) {
      if (t.index == mine) continue;
      for (final p in [...t.roster.where((p) => p.years <= 0)]) {
        final ask = askOf(p, t);
        final keep = (p.ovr >= 62 || playerValue(p, t.mode) > 10) && t.payroll - p.salary + ask.salary <= secondApron - capScaled(40) && rng.chance(0.95);
        if (keep) {
          p
            ..salary = ask.salary
            ..years = 1 + rng.nextInt(ask.maxYears);
        } else {
          t.roster.remove(p);
          freeAgents.add(p);
        }
      }
    }
    while (freeAgents.where((p) => p.salary <= minSalary).length < 6) {
      freeAgents.add(_filler());
    }
    for (final p in freeAgents) {
      p.salary = askOf(p, me).salary;
    }
    freeAgents.sort((a, b) => b.ovr.compareTo(a.ovr));
    faDay = 0;
    bids = {};
    faLog = [];
    faMoves = [];
    coachPool = _makeCoaches(season, start: false);
    _offTalks();
    _offEvents();
    pitches = {};
    _makeCalls();
    // 引退した力のある選手が、コーチやスカウトの候補に加わる
    for (final r in retirees) {
      final role = Staff.values[(r[0] as String).length % Staff.values.length];
      // 名前は保存の形(日本語の「(元選手)」付き)。見せるときに localName が英語に直す
      coachPool.add(Coach(name: '${r[0]}(\u5143\u9078\u624b)', role: role, rating: ((r[1] as int) * 0.9).round().clamp(55, 92)));
    }
    retirees = [];
  }

  /// 選手が求める年俸。弱いチームには高く、強いチームには少し安く言う。
  Ask askOf(Player p, Team t) {
    final last = history.isEmpty || history.last.season < stintStart ? null : history.last;
    var f = 1.0;
    if (t.index == mine && last != null) {
      if (last.champion) {
        f = 0.92;
      } else if (last.wins < gamesPerSeason * 0.4) {
        f = 1.12;
      }
    }
    // 気持ちが低い選手は、残るなら高く求める
    if (t.index == mine) f *= 1 + (60 - p.morale).clamp(0, 60) / 250;
    if (t.index == mine && t.roster.contains(p) && p.tenure >= 1 && hasTrait(p, Trait.hometown)) f *= 0.9;
    // 望みを満たしてきた選手は、再契約で値引きに応じる(C-2)
    // (自分のチームで1季以上すごした選手だけ。入ったばかりの選手には効かない)
    if (t.index == mine && t.roster.contains(p) && (blocksWithMe[p.id] ?? 0) >= blocksPerSeason && wishMet(this, p, t)) f *= 0.93;
    // 流行(C-3): 流行に合う型は高く、外れた型は安く求める
    f *= fashion(p);
    final sal = p.ovr < 58 ? minSalary : (fairSalary(p.ovr, p.age) * f).round().clamp(minSalary, maxSalaryFor(p.exp));
    final own = t.index == mine && t.roster.contains(p);
    final maxYears = p.age >= 33 ? 1 : p.age >= 30 ? 2 : own ? ownMaxYears : 4;
    return Ask(sal, maxYears);
  }

  Player? _mineById(int id) {
    for (final p in me.roster) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// 契約切れの選手と再契約できない理由(できるなら null)。再契約は年俸の上限を超えてもよい(固い上限は無い。ぜいたく税と信頼で重くなる)。
  String? resignProblem(Player p, {int? salary}) {
    if (p.morale < 20) return tr('${p.name}は移籍を希望していて、残らない', '${p.name} wants out and will not re-sign');
    final sal = salary ?? askOf(p, me).salary;
    final cap = birdLimit(p);
    if (cap != null && me.payroll - p.salary + sal > salaryCap && sal > cap) {
      return tr('${birdOf(p).label}では、上限を超えて再契約できるのは${money(cap)}まで(求める額は${money(sal)})', 'With ${birdOf(p).label} rights you can go over the cap only up to ${money(cap)} (he asks ${money(sal)})');
    }
    return null;
  }

  // ---------------------------------------------------------------- バード権と例外枠

  /// 選手のバード権(在籍年数で決まる。上限を超えて再契約できる範囲が変わる)。
  Bird birdOf(Player p) => p.tenure >= 3 ? Bird.full : p.tenure == 2 ? Bird.early : Bird.none;

  /// 上限を超える再契約で出せる年俸の上限(フルバード権は無制限なので null)。
  /// アーリーは前の年俸の175%、バード権なしは120%＋100万ドル。上限に空きがあれば、この制限は無い。
  int? birdLimit(Player p) => switch (birdOf(p)) {
        Bird.full => null,
        Bird.early => math.max(minSalary, (p.salary * 1.75).round()),
        Bird.none => math.max(minSalary, (p.salary * 1.2).round() + 10),
      };

  /// 今の例外枠の年(オフの契約が始まるたびに1つ進む)。
  int capYear = 0;

  /// 中くらいの例外枠(2種類のうち1つ)を、今の年に使ったか。
  bool mleUsed = false;

  /// 2年ごとの例外枠を最後に使った年([capYear])。
  int biennialYear = -9;

  bool get biennialReady => capYear - biennialYear >= 2;

  /// 年俸 [salary] で自由契約の選手を取るのに使える例外枠(上限を超えるときだけ要る。使えなければ null)。
  /// [base] は今の年俸の合計(申し込み中の分を足して数えるとき用)。第2の壁を超えると、どの例外枠も使えない。
  CapException? exceptionFor(int salary, {int? base}) {
    final after = (base ?? me.payroll) + salary;
    if (after > secondApron) return null;
    if (after <= firstApron) {
      if (biennialReady && salary <= biennialSalary) return CapException.biennial;
      if (!mleUsed && salary <= mleSalary) return CapException.mle;
      return null;
    }
    if (!mleUsed && salary <= taxMleSalary) return CapException.taxMle;
    return null;
  }

  /// いま自由契約の選手に出せる年俸の上限と、その元(上限の空き・例外枠・最低年俸)。申し込み中の分は差し引く。
  (int, String) get maxOfferNow {
    if (phase == Phase.season) return (minSalary, tr('シーズン中は最低年俸だけ', 'Minimum only during the season'));
    final base = me.payroll + _bidTotal(mine);
    final room = salaryCap - base;
    var best = (minSalary, tr('最低年俸', 'Minimum'));
    if (room > best.$1) best = (room, tr('上限の空き', 'Cap space'));
    for (final (amt, label) in [(mleSalary, tr('中くらいの例外枠', 'MLE')), (taxMleSalary, tr('課税者の例外枠', 'Taxpayer MLE')), (biennialSalary, tr('2年ごとの例外枠', 'Bi-annual'))]) {
      if (amt > best.$1 && exceptionFor(amt, base: base) != null) best = (amt, label);
    }
    return best;
  }

  void _useException(CapException e) {
    if (e == CapException.biennial) {
      biennialYear = capYear;
    } else {
      mleUsed = true;
    }
  }

  void resign(int id, int years) {
    final p = _mineById(id);
    if (phase != Phase.contracts || p == null || !expiring.contains(id) || resignProblem(p) != null) return;
    final ask = askOf(p, me);
    p
      ..salary = ask.salary
      ..years = years.clamp(1, ask.maxYears);
    p.raise = p.years >= 2 ? ownRaisePct : 0;
    expiring.remove(id);
  }

  // ---------------------------------------------------------------- チームの選択権

  /// チームの選択権の年が来て、使うか決める自分の選手(id)。決めないまま契約を終えると、使ったことになる。
  List<int> optionPending = [];

  /// 選択権を使ったときの年俸(新人の契約表で毎年少しずつ上がる)。
  int optionSalary(Player p) => (p.salary * 1.08).round().clamp(minSalary, maxSalaryFor(p.exp));

  void _exerciseOption(Player p) {
    p
      ..salary = optionSalary(p)
      ..optionYears -= 1;
  }

  /// 選択権を使って、次の年も契約を続ける。
  void exerciseOption(int id) {
    final p = _mineById(id);
    if (phase != Phase.contracts || p == null || !optionPending.contains(id)) return;
    optionPending.remove(id);
    _exerciseOption(p);
  }

  /// 選択権を使わない。契約は切れた扱いになり、再契約か、放すかを話し合う。
  void declineOption(int id) {
    final p = _mineById(id);
    if (phase != Phase.contracts || p == null || !optionPending.contains(id)) return;
    optionPending.remove(id);
    p
      ..years = 0
      ..optionYears = 0;
    expiring.add(id);
  }

  void letGo(int id) {
    final p = _mineById(id);
    if (phase != Phase.contracts || p == null || !expiring.contains(id)) return;
    expiring.remove(id);
    me.roster.remove(p);
    // 自分で指名した新人の契約が終わって手放すと、制限付きの自由契約になる(ほかのチームの条件に同じで残せる)
    if (draftedIds.contains(id) && p.exp <= 5 && !rfa.contains(id)) rfa.add(id);
    p.salary = askOf(p, teams[(mine + 1) % teams.length]).salary;
    freeAgents
      ..add(p)
      ..sort((a, b) => b.ovr.compareTo(a.ovr));
  }

  // ---------------------------------------------------------------- 制限付き自由契約(オファーシート)

  /// 制限付きの自由契約の自分の選手(このオフのあいだ、ほかのチームの申し込みに同じ条件で残せる)。
  List<int> rfa = [];

  /// ほかのチームから届いたオファーシート(選手の id・チーム・年俸・年数)。自分が答えるまで保留。
  List<int>? sheet;

  /// オファーシートの選手。
  Player? get sheetPlayer => sheet == null ? null : freeAgents.where((p) => p.id == sheet![0]).firstOrNull;

  /// 同じ条件で残せない理由(残せるなら null)。上限は超えてよいが、登録の人数は守る。
  String? matchProblem() {
    if (sheet == null || sheetPlayer == null) return tr('オファーシートが無い', 'No offer sheet');
    if (me.roster.length - expiring.length >= offseasonRoster) return tr('登録がいっぱいで、残せない(先に空ける)', 'Roster is full, cannot match (clear a spot first)');
    return null;
  }

  /// オファーシートと同じ条件で残す。
  bool matchSheet() {
    final p = sheetPlayer;
    if (p == null || matchProblem() != null) return false;
    final s = sheet!;
    sheet = null;
    rfa.remove(p.id);
    _signBid(p, FaBid(mine, s[2], s[3]), useException: false);
    p.morale = 70;
    return true;
  }

  /// オファーシートを見送る(選手はそのチームに行く)。
  void declineSheet() {
    final p = sheetPlayer;
    final s = sheet;
    sheet = null;
    if (p == null || s == null) return;
    rfa.remove(p.id);
    _signBid(p, FaBid(s[1], s[2], s[3]));
  }

  // ---------------------------------------------------------------- 10日契約

  /// 10日契約で取れない理由(取れるなら null)。シーズン中の、最低年俸の選手だけ。同じ選手とは今季2回まで。
  String? tenDayProblem(Player p) {
    if (phase != Phase.season) return tr('10日契約はシーズン中だけ', '10-day contracts are in-season only');
    if (me.roster.length - expiring.length >= maxRoster) return tr('登録が15人いっぱい', 'Roster is full (15)');
    if (askOf(p, me).salary > minSalary) return tr('10日契約は最低年俸の選手だけ', '10-day contracts are for minimum players only');
    if (p.tenDayCount >= 2) return tr('10日契約は2回まで。あとは今季の契約だけ', 'Max two 10-day contracts. After that, rest of season only');
    return null;
  }

  /// 10日契約を結ぶ(5試合。年俸は日割りで合計に数える。切れたら自由契約に戻る)。
  void signTenDay(int id) {
    final i = freeAgents.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final p = freeAgents[i];
    if (tenDayProblem(p) != null) return;
    p
      ..salary = tenDaySalary
      ..years = 1
      ..tenDay = tenDayRounds
      ..tenDayCount += 1
      ..tenure = 0
      ..morale = 65;
    freeAgents.removeAt(i);
    me.roster.add(p);
    // 画面に出す「${money(tenDaySalary)}」は、この契約で払う額
    costs += tenDaySalary;
  }

  /// 10日契約の選手の残りの節を進める。切れたら自由契約に戻す。
  void _tickTenDay(int n) {
    for (final p in [...me.roster]) {
      if (p.tenDay <= 0) continue;
      p.tenDay -= n;
      if (p.tenDay > 0) continue;
      p.tenDay = 0;
      me.roster.remove(p);
      p
        ..salary = askOf(p, me).salary
        ..years = 1;
      freeAgents
        ..add(p)
        ..sort((a, b) => b.ovr.compareTo(a.ovr));
      _log(tr('10日契約: ${p.name}の契約が切れた(あと${2 - p.tenDayCount}回まで10日契約を結べる)', '10-day contract: ${p.name}\'s deal expired (${2 - p.tenDayCount} more 10-day deal(s) allowed)'));
    }
  }

  /// 自由契約の選手と契約できない理由。
  String? signProblem(Player p, {int? salary}) {
    if (!canSign) return tr('今は契約できない', 'Cannot sign right now');
    if (me.roster.length - expiring.length >= maxRoster) return tr('登録が15人いっぱい', 'Roster is full (15)');
    final ask = askOf(p, me);
    final sal = salary ?? ask.salary;
    if (phase == Phase.season && ask.salary > minSalary) return tr('シーズン中は最低年俸の選手だけ', 'Minimum-salary players only during the season');
    if (phase == Phase.contracts && ask.salary > minSalary) return tr('申し込んで、返事を待つ(ほかのチームと競り合う)', 'Make an offer and wait for an answer (other teams bid too)');
    if (sal > minSalary && me.payroll + sal > salaryCap && exceptionFor(sal) == null) {
      return tr('年俸の上限まで${money(math.max(0, me.capRoom))}しか空きがなく、使える例外枠も無い', 'Only ${money(math.max(0, me.capRoom))} of cap space and no exception available');
    }
    if (sal > minSalary) return budgetProblem(me.payroll + sal);
    return null;
  }

  void signFreeAgent(int id, int years, {int? salary}) {
    final i = freeAgents.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final p = freeAgents[i];
    if (signProblem(p, salary: salary) != null) return;
    final ask = askOf(p, me);
    final sal = salary ?? ask.salary;
    final ex = sal > minSalary && me.payroll + sal > salaryCap ? exceptionFor(sal) : null;
    p
      ..salary = sal
      ..years = years.clamp(1, math.min(ask.maxYears, ex?.maxYears ?? 9))
      ..tenDay = 0
      ..tenure = 0;
    freeAgents.removeAt(i);
    p.morale = 65;
    me.roster.add(p);
    _fanSign(p);
    if (phase == Phase.contracts) faMoves.add(FaMove(p.id, p.name, p.ovr, mine, p.salary, p.years, faDay));
    if (ex != null) _useException(ex);
  }

  // ------------------------------------------------------------ 自由契約の競り合い

  /// オフの自由契約の何日目か(0始まり。[faDays] で終わり)。
  int faDay = 0;

  /// 大物への申し込み(選手の id → 申し込んだチームごと)。
  Map<int, List<FaBid>> bids = {};

  /// このオフの自由契約の動き(新しい順)。
  List<String> faLog = [];

  /// このオフの自由契約の契約(日ごとの発表とオフのまとめ用)。
  List<FaMove> faMoves = [];

  /// 大物として競り合いになる選手か(オフの契約のあいだ、最低年俸より高く求める選手)。
  bool isBigFa(Player p) => phase == Phase.contracts && freeAgents.contains(p) && askOf(p, me).salary > minSalary;

  /// 自分の申し込み。
  FaBid? myBid(int id) => bids[id]?.where((b) => b.team == mine).firstOrNull;

  /// ほかのチームの申し込みの数。
  int rivalBids(int id) => bids[id]?.where((b) => b.team != mine).length ?? 0;

  List<(int, FaBid)> _bidsOf(int team) => [
        for (final e in bids.entries)
          for (final b in e.value)
            if (b.team == team) (e.key, b),
      ];

  /// 申し込み中の年俸の合計(ほかの選手への分。[except] は数えない)。
  int _bidTotal(int team, {int? except}) => _bidsOf(team).where((x) => x.$1 != except).fold(0, (n, x) => n + x.$2.salary);

  /// 選手がチームに向ける関心(0〜100)。昨季の勝率・優勝を狙うか・出番(先発になれるか)・人気で決まる。
  int interest(Player p, int team) {
    final t = teams[team];
    var v = 45.0 + (t.winPct - 0.5) * 80;
    if (team != mine && t.mode == TeamMode.contend) v += 8;
    final better = t.roster.where((x) => x.ovr > p.ovr && !(team == mine && expiring.contains(x.id))).length;
    v += better < 3 ? 18 : better < 5 ? 10 : better < 8 ? 0 : -12;
    if (team == mine) v += (hype - 50) / 5 + (me.chem - 50) / 10 + pitchBonus(p);
    // 価値観: 勝ちたい選手は勝率をさらに重く見る。忠誠と地元っ子は前のチームに残りたがる
    final pers = personalityOf(p);
    if (pers.value == Value.win) v += (t.winPct - 0.5) * 25;
    if (lastTeamOf(p) == team) {
      if (pers.value == Value.loyal) v += 10;
      if (pers.traits.contains(Trait.hometown)) v += 12;
    }
    // 望み(C-2): 優勝したい選手は強いチームを、出番が欲しい選手は出られるチームを選ぶ
    v += wishInterest(this, p, team);
    return v.round().clamp(0, 100);
  }

  /// 選手が最後にシーズンを終えたチーム(無ければ -1)。
  int lastTeamOf(Player p) => p.career.isEmpty ? -1 : p.career.last[1];

  /// 自由契約で選手が重く見ること(価値観から。代理人から聞ける)。
  String faPriority(Player p) => switch (personalityOf(p).value) {
        Value.win => tr('勝てるチーム', 'A winning team'),
        Value.money => tr('年俸の額', 'The money'),
        Value.loyal => tr('前のチーム', 'His old team'),
      };

  /// 申し込みの額の重み(お金の選手は額を重く、忠誠の選手は軽く見る)。
  double _moneyWeight(Player p) => switch (personalityOf(p).value) {
        Value.money => 300.0,
        Value.loyal => 170.0,
        Value.win => 220.0,
      };

  /// 申し込みの値打ち(選手の目から)。関心に、求める額との差を足す。
  double _bidScore(Player p, FaBid b) {
    final ask = askOf(p, teams[b.team]).salary;
    return interest(p, b.team) + (b.salary / ask - 1) * _moneyWeight(p) + math.min(b.years, askOf(p, me).maxYears) * 1.5;
  }

  /// 選手がいま傾いているチーム(申し込みの中で、選手の目から最も良いもの)。申し込みが無ければ -1。
  /// 2026-11-16、2K27 の FA は選手ごとに「どこに傾いているか」が見える。乱数は使わない。
  int leaningTo(Player p) {
    final bs = bids[p.id];
    if (bs == null || bs.isEmpty) return -1;
    var best = bs.first;
    for (final b in bs.skip(1)) {
      if (_bidScore(p, b) > _bidScore(p, best)) best = b;
    }
    return best.team;
  }

  /// 今の申し込みで、自分のチームを選ぶ見込み(0〜1)。画面用の目安で、乱数は使わない。
  double winChanceOf(Player p) {
    final mineBid = myBid(p.id);
    if (mineBid == null) return 0;
    final others = bids[p.id]!.where((b) => b.team != mine).map((b) => _bidScore(p, b));
    final best = others.isEmpty ? 0.0 : others.reduce(math.max);
    final d = _bidScore(p, mineBid) - best;
    return others.isEmpty ? 1 : (0.5 + d / 40).clamp(0.05, 0.95);
  }

  /// 大物に申し込めない理由(できるなら null)。
  String? bidProblem(Player p, {double factor = 1}) {
    if (phase != Phase.contracts || faDay >= faDays) return tr('今は申し込めない', 'Cannot make offers right now');
    if (!isBigFa(p)) return tr('最低年俸の選手は、そのまま契約できる', 'Minimum players can be signed directly');
    final others = _bidsOf(mine).where((x) => x.$1 != p.id).length;
    if (me.roster.length - expiring.length + others >= maxRoster) return tr('登録が15人いっぱい(申し込み中も数える)', 'Roster is full at 15 (pending offers count)');
    final salary = _offerSalary(p, factor);
    final room = salaryCap - me.payroll - _bidTotal(mine, except: p.id);
    if (salary > room && exceptionFor(salary, base: me.payroll + _bidTotal(mine, except: p.id)) == null) {
      return tr('年俸の上限まで${money(math.max(0, room))}しか空きがなく、使える例外枠も無い(申し込み中も数える)', 'Only ${money(math.max(0, room))} of cap space and no exception available (pending offers count)');
    }
    return budgetProblem(me.payroll + _bidTotal(mine, except: p.id) + salary);
  }

  /// 大物に申し込む(前の申し込みは置きかえる)。[factor] は求める額に掛ける数。返事は日が進むと来る。
  bool bid(int id, int years, double factor) {
    final p = freeAgents.where((x) => x.id == id).firstOrNull;
    if (p == null || bidProblem(p, factor: factor) != null) return false;
    final sal = _offerSalary(p, factor);
    final base = me.payroll + _bidTotal(mine, except: id);
    final ex = sal > minSalary && base + sal > salaryCap ? exceptionFor(sal, base: base) : null;
    wishKnown.add(id);
    final list = bids.putIfAbsent(id, () => [])..removeWhere((b) => b.team == mine);
    list.add(FaBid(mine, sal, years.clamp(1, math.min(askOf(p, me).maxYears, ex?.maxYears ?? 9))));
    return true;
  }

  void withdrawBid(int id) {
    bids[id]?.removeWhere((b) => b.team == mine);
    if (bids[id]?.isEmpty ?? false) bids.remove(id);
  }

  /// 自由契約を1日進める。ほかのチームが申し込み、大物の一部が行き先を決める。
  void nextFaDay() {
    if (phase != Phase.contracts || faDay >= faDays) return;
    if (sheet != null) declineSheet(); // 答えないまま日が進めば、見送り
    _aiBids();
    final chance = faDecideChance[faDay.clamp(0, faDecideChance.length - 1)];
    for (final id in bids.keys.toList()) {
      final p = freeAgents.where((x) => x.id == id).firstOrNull;
      if (p == null) {
        bids.remove(id);
        continue;
      }
      // 決めるときに、まだ取れるチームの申し込みだけ
      final list = bids[id]!.where((b) {
        final t = teams[b.team];
        final count = b.team == mine ? t.roster.length - expiring.length : t.roster.length;
        if (count >= maxRoster) return false;
        if (b.team == mine && budgetProblem(t.payroll + b.salary) != null) return false;
        if (t.payroll + b.salary <= salaryCap) return true;
        return b.team == mine && exceptionFor(b.salary) != null;
      }).toList();
      if (list.isEmpty) {
        bids.remove(id);
        continue;
      }
      if (!rng.chance(chance)) continue;
      final best = list.reduce((a, b) => _bidScore(p, a) >= _bidScore(p, b) ? a : b);
      bids.remove(id);
      if (best.team != mine && rfa.contains(p.id) && sheet == null) {
        sheet = [p.id, best.team, best.salary, best.years];
        _mail(Sender.agent, tr('${p.name}にオファーシート', 'Offer sheet for ${p.name}'),
            tr('${teams[best.team].name}が${best.years}年 ${money(best.salary)}を出した。同じ条件で残すか、見送るか。答えないまま日が進むと、見送りになる。',
                'The ${teams[best.team].name} offered ${plural(best.years, 'year')}, ${money(best.salary)}. Match it or let him go? If a day passes with no answer, you let him go.'));
        continue;
      }
      _signBid(p, best);
      if (best.team != mine && list.any((b) => b.team == mine)) {
        _mail(Sender.agent, tr('${p.name}は${teams[best.team].def.short}を選んだ', '${p.name} chose ${teams[best.team].def.short}'),
            tr('申し込みに感謝しつつ、${teams[best.team].name}と${best.years}年 ${money(best.salary)}で契約した。',
                'He thanked you for the offer, but signed with the ${teams[best.team].name} for ${plural(best.years, 'year')}, ${money(best.salary)}.'));
      }
    }
    faDay++;
  }

  void _signBid(Player p, FaBid b, {bool useException = true}) {
    freeAgents.remove(p);
    p
      ..salary = b.salary
      ..years = b.years
      ..nextSalary = null;
    final t = teams[b.team];
    p.tenure = 0;
    if (b.team == mine) p.guarantee = 100;
    if (useException && b.team == mine && t.payroll + b.salary > salaryCap) {
      final ex = exceptionFor(b.salary);
      if (ex != null) _useException(ex);
    }
    t.roster.add(p);
    if (b.team == mine) _fanSign(p);
    faMoves.add(FaMove(p.id, p.name, p.ovr, b.team, b.salary, b.years, faDay));
    final text = tr('${p.name}(OVR${shown(p.ovr)})が${t.def.short}と${b.years}年 ${money(b.salary)}', '${p.name} (OVR ${shown(p.ovr)}) to ${t.def.short}, ${b.years}-yr ${money(b.salary)}');
    faLog.insert(0, tr('${faDay + 1}日目 $text', 'Day ${faDay + 1}: $text'));
    if (b.team == mine) {
      p.morale = 65;
      if (pitches[p.id] == 1) _promise(PromiseKind.starter, (season + 1) * blocksPerSeason + 2, p: p);
      _mail(
          Sender.agent,
          tr('${p.name}が契約に合意', '${p.name} agrees to terms'),
          tr(
              '${p.name}が申し込みを受けた。${b.years}年 ${money(b.salary)}。'
                  '${pitches[p.id] == 1 ? '「主役として使う」と言ったので、来季は先発で使う約束になった。' : ''}',
              '${p.name} accepted your offer: ${plural(b.years, 'year')}, ${money(b.salary)}.'
                  '${pitches[p.id] == 1 ? ' You told him "You will be our star," so you have promised him a starting role next season.' : ''}'));
      _log(tr('移籍: $text', 'Signing: $text'));
    } else if (p.ovr >= 70) {
      _log(tr('移籍: $text', 'Signing: $text'));
    }
  }

  /// ほかのチームが大物に申し込む(1人に1日2チームまで)。
  void _aiBids() {
    final big = freeAgents.where((p) => askOf(p, me).salary > minSalary).toList()..sort((a, b) => b.ovr.compareTo(a.ovr));
    final others = [for (final t in teams) if (t.index != mine) t];
    for (final p in big.take(14)) {
      rng.shuffle(others);
      var added = 0;
      for (final t in others) {
        if (added >= 2) break;
        if (bids[p.id]?.any((b) => b.team == t.index) ?? false) continue;
        final ask = askOf(p, t);
        if (t.roster.length + _bidsOf(t.index).length >= maxRoster) continue;
        if (t.payroll + _bidTotal(t.index) + ask.salary > salaryCap) continue;
        // そのポジションがもう3人以上いるチームは申し込まない(先発が偏らないように。流行で同じ型に寄りやすいため)
        if (t.roster.where((x) => x.pos == p.pos).length >= 3) continue;
        if (!rng.chance(t.mode == TeamMode.contend ? 0.45 : 0.3)) continue;
        final salary = (ask.salary * (0.95 + rng.nextInt(4) * 0.05)).round().clamp(minSalary, maxSalaryFor(p.exp));
        bids.putIfAbsent(p.id, () => []).add(FaBid(t.index, salary, 1 + rng.nextInt(ask.maxYears)));
        added++;
      }
    }
  }

  /// 放した選手の年俸の残り方。[now] は今季の合計に残る分、[later] は来季以降に残る分(先頭が来季)。
  ({int now, List<int> later}) releaseCost(Player p, ReleaseMode mode) {
    final r = math.max(1, p.years);
    // 一部保証の契約は、2年目以降の年俸が保証の割合だけ残る
    final gf = p.guarantee / 100;
    // 延長した選手は、来季から延長の額になる
    final ns = p.nextSalary ?? p.salary;
    switch (mode) {
      case ReleaseMode.full:
        return (now: p.salary, later: List.filled(r - 1, (ns * gf).round()));
      case ReleaseMode.stretch:
        // 残りの年俸の全部を、残り年数の2倍＋1年に均して払う(今季の負担は軽く、長く残る)
        final n = 2 * r + 1;
        final per = ((p.salary + (r - 1) * ns * gf) / n).ceil();
        return (now: per, later: List.filled(n - 1, per));
      case ReleaseMode.buyout:
        // 選手が残りの年俸の3割を諦める。払いは全額のときと同じ形で、3割少ない
        return (now: (p.salary * 0.7).round(), later: List.filled(r - 1, (ns * 0.7 * gf).round()));
    }
  }

  /// 選手を放せない理由(放せるなら null)。
  String? releaseProblem(Player p, [ReleaseMode mode = ReleaseMode.full]) {
    if (!me.roster.contains(p)) return tr('自分の登録選手だけ', 'Your own roster only');
    if (expiring.contains(p.id)) return tr('契約が切れる選手は放す必要がない', 'Expiring players do not need to be waived');
    if (!(phase == Phase.preseason || phase == Phase.season || phase == Phase.contracts)) return tr('今は放せない', 'Cannot waive right now');
    if (phase == Phase.season && me.roster.length - 1 < minRoster) return tr('シーズン中は登録を$minRoster人より減らせない', 'Cannot drop below ${plural(minRoster, 'player')} in season');
    if (mode == ReleaseMode.stretch && p.years < 2) return tr('残りが1年の契約はストレッチできない(2年以上の契約だけ)', 'Cannot stretch a deal with 1 year left (2+ years only)');
    if (mode == ReleaseMode.buyout) {
      if (p.years < 2) return tr('バイアウトは残りが2年以上の契約だけ', 'Buyouts need 2+ years left on the deal');
      if (p.morale < 45) return tr('${p.name}は今、年俸を諦める話に乗らない(気持ちが低い)', '${p.name} will not give up salary right now (low morale)');
    }
    return null;
  }

  /// ウェーバーで、ほかのチームが拾う確率(全額で放す選手だけ。力が高く年俸が安いほど拾われる)。
  double waiverChance(Player p) {
    if (p.salary > 100 || p.ovr < 58) return 0;
    return (0.3 + (p.ovr - 58) * 0.03 - p.salary / 400).clamp(0.0, 0.85);
  }

  /// 選手を放す。年俸は [mode] の形で合計に残る(全額・ストレッチ・バイアウト)。
  /// 全額で放すと、まずウェーバーに出る。ほかのチームが拾えば、年俸の負担は残らない。拾われたら true。
  bool release(int id, {ReleaseMode mode = ReleaseMode.full}) {
    final p = _mineById(id);
    if (p == null || releaseProblem(p, mode) != null) return false;
    // 拾われるかは乱数の列を使わず、選手と年から決める(同じ局面なら同じ結果で、ほかの出来事の乱数をずらさない)
    final waived = phase != Phase.contracts && ((p.id * 7919 + season * 104729) % 100) / 100 < waiverChance(p);
    if (mode == ReleaseMode.full && waived) {
      final open = [for (final t in teams) if (t.index != mine && t.roster.length < maxRoster) t]..sort((a, b) => a.wins.compareTo(b.wins));
      if (open.isNotEmpty) {
        final t = open.first;
        me.roster.remove(p);
        optionPending.remove(p.id);
        p.tenure = 0;
        t.roster.add(p);
        _log(tr('ウェーバー: ${p.name}を${t.def.short}が拾った(年俸の負担は残らない)', 'Waivers: ${t.def.short} claimed ${p.name} (no dead money left)'));
        return true;
      }
    }
    me.roster.remove(p);
    optionPending.remove(p.id);
    final cost = releaseCost(p, mode);
    me.deadCap += cost.now;
    for (var i = 0; i < cost.later.length; i++) {
      if (i < me.deadLater.length) {
        me.deadLater[i] += cost.later[i];
      } else {
        me.deadLater.add(cost.later[i]);
      }
    }
    p.raise = 0;
    p
      ..salary = askOf(p, teams[(mine + 1) % teams.length]).salary
      ..years = 1
      ..nextSalary = null
      ..guarantee = 100;
    freeAgents
      ..add(p)
      ..sort((a, b) => b.ovr.compareTo(a.ovr));
    return false;
  }

  // ---------------------------------------------------------------- 2ウェイ契約

  Player? _twoWayById(int id) {
    for (final p in me.twoWay) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// 2ウェイ契約にできない理由(できるなら null)。若手(リーグでの年数が [twoWayMaxExp] 以下)だけ。
  String? twoWayProblem(Player p) {
    if (!canSign) return tr('今は契約できない', 'Cannot sign right now');
    if (me.twoWay.length >= twoWayMax) return tr('2ウェイは$twoWayMax人まで', 'Max $twoWayMax two-way players');
    if (p.exp > twoWayMaxExp) return tr('2ウェイはリーグ$twoWayMaxExp年目までの若手だけ', 'Two-way is for players in their first ${plural(twoWayMaxExp, 'year')} only');
    // 求める額が最低年俸より上の選手は、2ウェイでは来ない(競り合いや上限を飛ばせないように)
    if (freeAgents.contains(p) && askOf(p, me).salary > minSalary) return tr('最低年俸より上を求める選手は、2ウェイでは来ない', 'Players asking above the minimum will not take a two-way deal');
    return null;
  }

  /// 自由契約の若手を2ウェイ契約で取る(登録の15人にも上限にも数えない。年俸は ${twoWaySalary * 10}万ドル。競り合いにならない)。
  void signTwoWay(int id, {int years = 2}) {
    final i = freeAgents.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final p = freeAgents[i];
    if (twoWayProblem(p) != null || bids[id]?.any((b) => b.team == mine) == true) return;
    freeAgents.removeAt(i);
    p
      ..salary = twoWaySalary
      ..years = years.clamp(1, 2)
      ..optionYears = 0
      ..morale = 65;
    me.twoWay.add(p);
  }

  /// 登録の選手を2ウェイに変えられない理由(できるなら null)。契約を結んだままの年俸は払い終えた扱いで、デッドキャップは残らない。
  String? toTwoWayProblem(Player p) {
    if (!(phase == Phase.draft || phase == Phase.contracts || phase == Phase.preseason)) return tr('オフとシーズン前だけ', 'Offseason and preseason only');
    if (expiring.contains(p.id)) return tr('契約が切れる選手は、再契約か自由契約で決める', 'Expiring players: re-sign them or let them walk');
    if (optionPending.contains(p.id)) return tr('選択権を決めてから', 'Decide the team option first');
    if (p.salary > minSalary || p.nextSalary != null) return tr('2ウェイに下げられるのは、最低年俸の選手だけ', 'Only minimum-salary players can move to two-way');
    return twoWayProblem(p);
  }

  /// 登録の若手を2ウェイに下げる(登録に空きができる)。
  void toTwoWay(int id) {
    final p = _mineById(id);
    if (p == null || toTwoWayProblem(p) != null) return;
    me.roster.remove(p);
    me.rotation.remove(id);
    me.minutes.remove(id);
    p
      ..salary = twoWaySalary
      ..years = 2
      ..optionYears = 0
      ..nextSalary = null
      ..raise = 0;
    me.twoWay.add(p);
  }

  /// 2ウェイの選手を登録に上げられない理由(できるなら null)。
  String? promoteProblem(Player p) {
    if (!(phase == Phase.preseason || phase == Phase.season || phase == Phase.contracts)) return tr('今は登録に上げられない', 'Cannot promote right now');
    if (me.roster.length - expiring.length >= maxRoster) return tr('登録が$maxRoster人いっぱい', 'Roster is full ($maxRoster)');
    return null;
  }

  /// 2ウェイの選手を登録に上げる(最低年俸の2年契約)。
  void promoteTwoWay(int id) {
    final p = _twoWayById(id);
    if (p == null || promoteProblem(p) != null) return;
    me.twoWay.remove(p);
    p
      ..salary = minSalary
      ..years = 2
      ..guarantee = 100;
    me.roster.add(p);
  }

  /// 2ウェイの選手を自由契約にする(払うお金は残らない)。
  void waiveTwoWay(int id) {
    final p = _twoWayById(id);
    if (p == null) return;
    me.twoWay.remove(p);
    p.salary = askOf(p, teams[(mine + 1) % teams.length]).salary;
    freeAgents
      ..add(p)
      ..sort((a, b) => b.ovr.compareTo(a.ovr));
  }

  /// オフを終えてシーズン前へ。残った契約切れの選手は放し、相手のチームが自由契約の選手を取る。
  void finishContracts() {
    if (phase != Phase.contracts) return;
    for (final id in [...optionPending]) {
      exerciseOption(id);
    }
    for (final id in [...expiring]) {
      letGo(id);
    }
    // 残りの日を進めて、大物の行き先を決める
    while (faDay < faDays) {
      nextFaDay();
    }
    if (sheet != null) declineSheet();
    calls = [];
    for (final m in inbox) {
      if (m.kind == MsgKind.offTalk && m.needsAnswer) m.answer = 2;
      // 出来事は効き目なしで閉じる(代表は断った扱いにはせず、送り出さなかっただけ)
      if ((m.kind == MsgKind.offCamp || m.kind == MsgKind.offNational || m.kind == MsgKind.offRetire) && m.needsAnswer) m.answer = m.choices.length - 1;
    }
    _runCamp();
    bids = {};
    _aiFreeAgency();
    for (final t in teams) {
      if (t.index != mine) {
        _aiBalance(t);
        _aiTrim(t);
      }
    }
    // ドラフトの候補は、指名された選手とつながっている。シーズンに入る前に手放す(保存で別の物にならないように)
    prospects = [];
    order = [];
    draftLog = [];
    season++;
    _setModes();
    _aiTrades(1);
    phase = Phase.preseason;
    _setModes();
    _makeForecast();
    _askDeclare();
    _askSponsor();
  }

  void _aiFreeAgency() {
    final others = [for (final t in teams) if (t.index != mine) t];
    for (final p in [...freeAgents]..sort((a, b) => b.ovr.compareTo(a.ovr))) {
      rng.shuffle(others);
      for (final t in others) {
        final ask = askOf(p, t);
        if (t.roster.length >= 15) continue;
        if (ask.salary > minSalary && t.payroll + ask.salary > salaryCap) continue;
        if (p.ovr < 60 && t.roster.length >= 13) continue;
        // 同じポジションが4人以上いれば取らない(よほどの選手でなければ)
        if (p.ovr < 72 && t.roster.where((x) => x.pos == p.pos).length >= 4) continue;
        p
          ..salary = ask.salary
          ..years = 1 + rng.nextInt(ask.maxYears);
        t.roster.add(p);
        freeAgents.remove(p);
        if (p.ovr >= 60) faMoves.add(FaMove(p.id, p.name, p.ovr, t.index, p.salary, p.years, faDays));
        if (p.ovr >= 70) _log(tr('移籍: ${p.name}(OVR${shown(p.ovr)})が${t.def.short}と${p.years}年契約', 'Signing: ${p.name} (OVR ${shown(p.ovr)}) to ${t.def.short}, ${p.years}-yr deal'));
        break;
      }
    }
    for (final t in others) {
      while (t.roster.length < 13) {
        t.roster.add(_filler(pos: _neededPos(t)));
      }
    }
    while (freeAgents.where((p) => p.salary <= minSalary).length < 6) {
      freeAgents.add(_filler());
    }
  }

  /// 相手のチームの、2人に満たないポジションを埋める(自由契約のその位置でいちばんの選手を最低年俸か上限の空きで。いなければ補充の選手)。
  /// 15人いっぱいなら、4人以上いるポジションの力の低い選手を先に放す。
  void _aiBalance(Team t) {
    for (final pos in Pos.values) {
      if (t.roster.where((p) => p.pos == pos).length >= 2) continue;
      if (t.roster.length >= maxRoster) {
        final c = posCounts(t);
        final surplus = t.roster.where((p) => c[p.pos]! >= 4).toList();
        if (surplus.isEmpty) continue;
        t.roster.remove(surplus.reduce((a, b) => a.ovr <= b.ovr ? a : b));
      }
      final cands = freeAgents.where((p) => p.pos == pos && (p.salary <= minSalary || t.payroll + p.salary <= salaryCap)).toList()
        ..sort((a, b) => b.ovr.compareTo(a.ovr));
      if (cands.isNotEmpty) {
        final p = cands.first;
        freeAgents.remove(p);
        p.years = 1 + rng.nextInt(2);
        t.roster.add(p);
      } else {
        t.roster.add(_filler(pos: pos));
      }
    }
  }

  /// 相手のチームの人数を15人以内に保つ。3人以上いるポジションの、力の低い選手から放す。
  void _aiTrim(Team t) {
    while (t.roster.length > maxRoster) {
      final c = posCounts(t);
      final pool = t.roster.where((p) => c[p.pos]! >= 3).toList();
      final worst = (pool.isEmpty ? t.roster : pool).reduce((a, b) => a.ovr <= b.ovr ? a : b);
      t.roster.remove(worst);
    }
  }

  // ---------------------------------------------------------------- トレード

  TradeVerdict judge(TradeOffer o) {
    if (!canTrade) return TradeVerdict(false, tr('今はトレードできない(締め切りを過ぎた)', 'No trades right now (deadline has passed)'), 0);
    if (o.give.any((id) => expiring.contains(id) || optionPending.contains(id))) {
      return TradeVerdict(false, tr('契約の話し合い中の選手は出せない', 'Players in contract talks cannot be traded'), 0);
    }
    if (phase == Phase.season && me.roster.length - o.give.length + o.get.length < minRoster) {
      return TradeVerdict(false, tr('シーズン中は登録を$minRoster人より減らせない', 'Cannot drop below ${plural(minRoster, 'player')} in season'), 0);
    }
    if (phase == Phase.draft) {
      final used = {for (var k = 0; k < draftAt && k < order.length; k++) order[k]};
      if ([...o.givePicks, ...o.getPicks].any(used.contains)) return TradeVerdict(false, tr('その指名権は、もう使った', 'That pick has already been used'), 0);
    }
    if ([...o.giveSwaps, ...o.getSwaps].any((s) => s < swapFrom)) {
      return TradeVerdict(false, tr('その年の入れ替え権は、もう順が決まっている', 'That year\'s draft order is already set, so the swap is locked'), 0);
    }
    final bp = _tradeBudgetProblem(o);
    if (bp != null) return TradeVerdict(false, bp, 0);
    // 強く警戒している相手は、話に応じない(T-4)
    if (trustOf(o.partner) <= -60) return TradeVerdict(false, tr('${teams[o.partner].def.short}は警戒していて、話に応じない', 'The ${teams[o.partner].def.short} are wary of you and will not talk'), 0);
    return judgeTrade(teams, picks, mine, o, season,
        rosterLimit: phase == Phase.season ? maxRoster : offseasonRoster, hardness: _hard(o.partner) * (keenFor(o) ? 0.93 : 1.0), needs: true, seen: _eyeFn(o.partner), cheap: _cheapOf(o.partner), fashion: fashion);
  }

  /// 入れ替え権を出し入れできる最初の年(今年のドラフトの順が決まったあとは、次の年から)。
  int get swapFrom => phase == Phase.draft || phase == Phase.contracts ? season + 1 : season;

  /// トレードで年俸が増えて、オーナーとの予算の約束を超えるなら、その理由。
  String? _tradeBudgetProblem(TradeOffer o) {
    final gs = [for (final id in o.give) me.roster.where((p) => p.id == id).firstOrNull?.salary ?? 0].fold(0, (a, b) => a + b);
    final ts = [for (final id in o.get) teams[o.partner].roster.where((p) => p.id == id).firstOrNull?.salary ?? 0].fold(0, (a, b) => a + b);
    return budgetProblem(me.payroll - gs + ts);
  }

  /// トレードで両チームの強さと、82試合での勝ち数の見込みがどう変わるか
  /// ((自分の前, 自分の後, 相手の前, 相手の後)の強さと、(自分の前, 後)の勝ち数)。選手を入れ替えて数え、元に戻す。
  ({double myBefore, double myAfter, double theirBefore, double theirAfter, double winsBefore, double winsAfter}) tradeImpact(TradeOffer o) {
    final them = teams[o.partner];
    final give = [for (final id in o.give) ...me.roster.where((p) => p.id == id)];
    final get = [for (final id in o.get) ...them.roster.where((p) => p.id == id)];
    double wins(Team t, double str) {
      var w = 0.0;
      for (final x in teams) {
        if (x == t) continue;
        final xs = x.strength;
        w += (winChance(str, xs) + 1 - winChance(xs, str)) / 2;
      }
      return w / (teams.length - 1) * gamesPerSeason;
    }

    final myBefore = me.strength, theirBefore = them.strength;
    final winsBefore = wins(me, myBefore);
    me.roster
      ..removeWhere(give.contains)
      ..addAll(get);
    them.roster
      ..removeWhere(get.contains)
      ..addAll(give);
    final myAfter = me.strength, theirAfter = them.strength;
    final winsAfter = wins(me, myAfter);
    me.roster
      ..removeWhere(get.contains)
      ..addAll(give);
    them.roster
      ..removeWhere(give.contains)
      ..addAll(get);
    return (myBefore: myBefore, myAfter: myAfter, theirBefore: theirBefore, theirAfter: theirAfter, winsBefore: winsBefore, winsAfter: winsAfter);
  }

  bool propose(TradeOffer o) {
    final v = judge(o);
    if (!v.ok) return false;
    // 相手の逆の案を受けて成立したなら、信用が少し上がる(T-3・T-4)
    if (_talkPartner == o.partner && _talkRounds > 1) _addTrust(o.partner, 5);
    _talkPartner = -1;
    _talkRounds = 0;
    _logTrade(mine, o);
    _fanTrade(o);
    _keepTrade(o);
    applyTrade(teams, picks, mine, o, swaps: swaps);
    tradesDone++;
    incoming = null;
    // ドラフト中に今の指名権を出したら、次の自分の番まで進める(止まったままにならないように)
    if (phase == Phase.draft) _advanceDraft();
    return true;
  }

  // --- 駆け引き(2026-11-21 の作り込み T-3) ---
  int _talkPartner = -1;
  int _talkRounds = 0;

  /// [partner] とあと何回やり取りできるか。
  int talkRoundsLeft(int partner) => temperOf(gmPerson(partner)).rounds - (_talkPartner == partner ? _talkRounds : 0);

  /// 相手の本気度: 相手の事情に合う申し込みか(ポジションの穴を埋める・年俸を引き取る・もめている選手を引き取る・優勝狙いに主力を出す)。
  /// 本気なら相手は少し折れやすい(受けにくさ 0.93倍)。
  bool keenFor(TradeOffer o) {
    final t = teams[o.partner];
    final give = [for (final id in o.give) ...me.roster.where((p) => p.id == id)];
    final get = [for (final id in o.get) ...t.roster.where((p) => p.id == id)];
    final hole = holeOf(t);
    if (hole != null && give.any((p) => p.pos == hole)) return true;
    if ((t.mode == TeamMode.cutCost || t.payroll > taxLine) && get.fold(0, (s, p) => s + p.salary) > give.fold(0, (s, p) => s + p.salary) + 50) return true;
    final f = feudOf(t);
    if (f != null && o.get.contains(f.id)) return true;
    if (t.mode == TeamMode.contend && give.any((p) => p.ovr >= 78)) return true;
    return false;
  }

  /// こちらの案 [o] への相手の返事(T-3)。受ける・逆の案(どこを直せば通るか)・打ち切り のどれか。
  TalkReply talk(TradeOffer o) {
    if (_talkPartner != o.partner) {
      _talkPartner = o.partner;
      _talkRounds = 0;
    }
    final temper = temperOf(gmPerson(o.partner));
    final keen = keenFor(o);
    final v = judge(o);
    _talkRounds++;
    final left = temper.rounds - _talkRounds;
    if (v.ok) {
      return TalkReply(
        ok: true,
        keen: keen,
        roundsLeft: left,
        line: keen
            ? tr('どうしても欲しかった。受けよう', 'We really wanted this. Deal')
            : temper == GmTemper.strong
                ? tr('…いいだろう。乗った', '...Fine. You have a deal')
                : tr('いい話だ。受けよう', 'Good offer. We accept'),
      );
    }
    if (v.ratio <= 0) return TalkReply(line: v.reason, roundsLeft: left);
    if (left < 0) {
      // しつこく言い返すと、機嫌が下がる(T-4 の信用)
      _addTrust(o.partner, -3);
      return TalkReply(
          ended: true,
          roundsLeft: 0,
          line: temper == GmTemper.short ? tr('もういい。この話は終わりだ', 'Enough. We are done here') : tr('これ以上は話にならない。また今度にしよう', 'This is going nowhere. Let us talk another time'));
    }
    var counter = suggestAddition(o);
    // 強気の GM は、最初の返事で1つ多く求める(吹っかける)
    if (counter != null && temper == GmTemper.strong && _talkRounds == 1) counter = _addCheapest(counter) ?? counter;
    final what = counter == null ? '' : _addedText(o, counter);
    final head = keen
        ? tr('この話は前向きに考えたい。', 'We are open to this. ')
        : v.ratio < 0.5
            ? tr('それなら他を当たる。', 'Then we will look elsewhere. ')
            : '';
    final line = counter == null
        ? tr('$headどう足されても、この形では受けない', '${head}No add-on makes this structure work for us')
        : switch (temper) {
            GmTemper.strong => tr('$head$whatも付けるなら、考えてやる', '${head}Throw in $what and we will think about it'),
            GmTemper.honest => tr('$head$whatを足してくれれば受ける', '${head}Add $what and we have a deal'),
            GmTemper.short => tr('$head$what。それで決めてくれ', '$head$what. Take it or leave it'),
          };
    return TalkReply(counter: counter, keen: keen, roundsLeft: left, line: line);
  }

  /// こちらから出すものに、相手から見ていちばん惜しくないもの(選手か指名権)を1つ足した案(受けるかは見ない)。
  TradeOffer? _addCheapest(TradeOffer o) {
    final mode = teams[o.partner].mode;
    TradeOffer? best;
    var bv = double.infinity;
    for (final p in me.roster) {
      if (o.give.contains(p.id) || expiring.contains(p.id) || optionPending.contains(p.id)) continue;
      final v = playerValue(p, mode);
      if (v > 0 && v < bv) {
        bv = v;
        best = TradeOffer(partner: o.partner, give: [...o.give, p.id], get: o.get, givePicks: o.givePicks, protections: o.protections, getPicks: o.getPicks, giveSwaps: o.giveSwaps, getSwaps: o.getSwaps);
      }
    }
    return best;
  }

  /// [from] から [to] で足されたもの(「○○と2巡目」)。
  String _addedText(TradeOffer from, TradeOffer to) {
    final names = [
      for (final id in to.give)
        if (!from.give.contains(id)) ...me.roster.where((p) => p.id == id).map((p) => p.name),
      for (final i in to.givePicks)
        if (!from.givePicks.contains(i)) tr('${picks[i].when(season)}の${picks[i].round}巡目', '${picks[i].when(season)} ${picks[i].round == 1 ? '1st' : '2nd'}-rounder'),
    ];
    return names.join(tr('と', ' and '));
  }

  /// 自分のトレードの記録(古い順)。あとで「今の力」で評価する。
  List<MyTrade> myTrades = [];

  void _keepTrade(TradeOffer o) {
    List<(int, String, int)> of(Team t, List<int> ids) => [
          for (final id in ids)
            if (t.roster.where((p) => p.id == id).firstOrNull case final p?) (p.id, p.nameJa, p.ovr),
        ];
    myTrades = [
      ...myTrades,
      MyTrade(
        season: season,
        partner: o.partner,
        give: of(me, o.give),
        get: of(teams[o.partner], o.get),
        givePicks: o.givePicks.length,
        getPicks: o.getPicks.length,
      ),
    ];
  }

  /// 選手の今の力(引退したなどで見つからなければ null)。
  int? ovrNow(int id) {
    for (final t in teams) {
      for (final p in t.roster) {
        if (p.id == id) return p.ovr;
      }
    }
    return freeAgents.where((p) => p.id == id).firstOrNull?.ovr;
  }

  /// 自分の選手としてトレードのあとに出た試合と点(もらった選手の働き)。
  (int, int) playedForMe(int id, int since) {
    var gp = 0, pts = 0;
    for (final t in teams) {
      for (final p in t.roster) {
        if (p.id != id) continue;
        for (final r in p.career) {
          if (r[1] == mine && r[0] >= since) {
            gp += r[2];
            pts += r[3];
          }
        }
        if (t.index == mine && phase == Phase.season) {
          gp += p.stats.gp;
          pts += p.stats.pts;
        }
      }
    }
    return (gp, pts);
  }

  /// トレードの評価(-100〜100 くらい。+ ならもらった側が上)。今の力(見つからなければ当時の力)を、力の高い選手ほど重く足し合わせる。
  /// 指名権は1つ6点で数える。
  double tradeScore(MyTrade t) {
    double v(int ovr) => math.pow(math.max(0, shown(ovr) - 55), 1.5).toDouble() / 4;
    final get = t.get.fold(0.0, (n, x) => n + v(ovrNow(x.$1) ?? x.$3)) + t.getPicks * 6;
    final give = t.give.fold(0.0, (n, x) => n + v(ovrNow(x.$1) ?? x.$3)) + t.givePicks * 6;
    return get - give;
  }

  void _logTrade(int from, TradeOffer o) {
    final give = [for (final id in o.give) teams[from].roster.firstWhere((p) => p.id == id)];
    final get = [for (final id in o.get) teams[o.partner].roster.firstWhere((p) => p.id == id)];
    _log(_tradeText(from, o.partner, o, give, get));
  }

  /// スタッフの段階を変えられるか(シーズン前とオフの契約のときだけ)。
  bool get canChangeStaff => phase == Phase.preseason || phase == Phase.contracts;

  /// 雇えるコーチ(オフごとに入れ替わる)。
  List<Coach> coachPool = [];

  /// コーチの候補を作る(試合の乱数とは別の種で。リーグの続きを変えない)。
  List<Coach> _makeCoaches(int salt, {required bool start}) {
    final r = Rng(seed * 7919 + salt);
    return [
      for (final s in Staff.values)
        for (var k = 0; k < (start ? 1 : 3); k++) Coach(name: randomName(r), role: s, rating: start ? 66 + r.nextInt(9) : 50 + r.nextInt(46)),
    ];
  }

  /// コーチを雇う(同じ役の今のコーチは辞め、給料の半年分を払う)。
  bool hireCoach(int poolIndex) {
    if (!canChangeStaff || poolIndex < 0 || poolIndex >= coachPool.length) return false;
    final c = coachPool.removeAt(poolIndex);
    final old = me.coachOf(c.role);
    if (old != null) {
      me.coaches.remove(old);
      // 開幕で支出をまとめ直すので、それまで持ち越す
      staffDebt += old.salary ~/ 2;
      coachPool.add(old);
    }
    me.coaches.add(c);
    return true;
  }

  /// 雇ったときに払う、今のコーチへの違約金。
  int buyoutOf(Staff s) => (me.coachOf(s)?.salary ?? 0) ~/ 2;

  /// 出場時間を決める(空なら自動)。合計は [totalMinutes]、1人 [maxMinutes] まで。
  void setMinutes(Map<int, int> m) {
    if (m.isEmpty) {
      me.minutes = {};
      return;
    }
    final total = m.values.fold(0, (a, b) => a + b);
    if (total != totalMinutes || m.values.any((v) => v < 0 || v > maxMinutes)) return;
    me.minutes = {for (final e in m.entries) if (me.roster.any((p) => p.id == e.key && p.injured == 0)) e.key: e.value};
  }

  /// 選手が期待する出場時間(力の順位から)。
  int expectedMinutes(Player p) {
    final byOvr = [...me.roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
    final i = byOvr.indexOf(p);
    return i >= 0 && i < minutesByOrder.length ? minutesByOrder[i] : 0;
  }

  /// 値切りを断られた選手(断られるたびに1回足す。代理人との交渉は [maxHaggle] 回まで)。
  List<int> haggled = [];

  /// 代理人の今の言い値(往復するたびに下がる。このオフのあいだ覚えている)。
  Map<int, int> agentAsks = {};

  Player? _talkTarget(int id) => expiring.contains(id) ? _mineById(id) : freeAgents.where((x) => x.id == id).firstOrNull;

  /// 代理人がのむ最低の年俸。乱数は使わず、値切りに応じやすい選手ほど低い。30歳以上は長い契約なら安くてよい。
  int agentFloor(Player p, int years) {
    final ch = discountChance(p, freeAgent: !expiring.contains(p.id));
    var f = 1 - (0.05 + 0.18 * ch);
    if (p.age >= 30) f -= 0.02 * (years - 1);
    f += ((p.id * 7919 + seed) % 5 - 2) / 100;
    return (askOf(p, me).salary * f).round().clamp(minSalary, maxSalaryFor(p.exp));
  }

  /// 代理人の今の言い値。
  int agentAskOf(Player p) => agentAsks[p.id] ?? askOf(p, me).salary;

  /// 代理人に額を申し出る(契約はまだ結ばない。まとまったら [offer] を agreed で呼ぶ)。
  /// 言い値に近ければまとまる。最低線より上なら間を取った額を返してくる。最低線より大きく低いと気を悪くする(気持ち-4)。
  /// 往復は [haggleLimit] 回まで。使い切ると、言い値が最後の提示になる。
  AgentReply talkAgent(int id, int years, int salary) {
    final p = _talkTarget(id);
    if (p == null) return const AgentReply(AgentMood.closed, 0);
    final ask = askOf(p, me).salary, now = agentAskOf(p), floor = agentFloor(p, years);
    final near = (ask * 0.03).round();
    if (salary >= now - near) return AgentReply(AgentMood.agreed, math.min(salary, now));
    if (haggleRounds(id) >= haggleLimit) return AgentReply(AgentMood.closed, now);
    haggled.add(id);
    if (salary < floor * 0.9) {
      p.morale = (p.morale - 4).clamp(0, 100);
      return AgentReply(AgentMood.insulted, now);
    }
    if (salary >= floor) {
      final next = math.max(salary, ((now + salary) / 2).round());
      if (next - salary <= near) return AgentReply(AgentMood.agreed, salary);
      agentAsks[id] = next;
      return AgentReply(haggleRounds(id) >= haggleLimit ? AgentMood.last : AgentMood.counter, next);
    }
    final next = math.max(floor, ((now + salary) / 2).round());
    agentAsks[id] = next;
    return AgentReply(haggleRounds(id) >= haggleLimit ? AgentMood.last : AgentMood.low, next);
  }

  /// 代理人との値切りの交渉の最大の往復。
  static const maxHaggle = 3;

  /// この選手の値切りを、いままでに断られた回数。
  int haggleRounds(int id) => haggled.where((x) => x == id).length;

  /// 値切ったときに受けてくれる見込み(0〜1)。気持ちが高い・チームが強いほど受ける。
  double discountChance(Player p, {required bool freeAgent}) {
    var base = freeAgent ? 0.35 + hype / 250 : 0.3 + p.morale / 200;
    if (!freeAgent) base += personalityOf(p).value == Value.loyal ? 0.1 : personalityOf(p).value == Value.money ? -0.1 : 0;
    final win = history.isEmpty ? 0.0 : (history.last.wins / gamesPerSeason - 0.5) * 0.6;
    return (base + win + 0.06 * skillOf(Skill.negotiation)).clamp(0.1, 0.85);
  }

  /// 交渉の結果。
  int _offerSalary(Player p, double factor) => (askOf(p, me).salary * factor).round().clamp(minSalary, maxSalaryFor(p.exp));

  /// 次の契約を一部保証にするか(交渉の画面のスイッチ。申し出たら元に戻る)。
  bool partialNext = false;

  /// 一部保証にできるか(2年以上の契約で、29歳以上の選手)。
  bool partialOk(Player p, int years) => years >= 2 && p.age >= 29;

  /// 契約を申し出る。[factor] は求める額に掛ける数(0.9 で1割安く、1.1 で1割高く)。受けたら true。
  /// 1割安くを断られると気持ちが4下がり、次は受けにくくなる(3回断られたら、このオフはもう値切れない)。1割高くは気持ちが10上がる。
  /// [agreed] なら代理人との交渉でまとまった額なので、値切りの見込みは見ない。
  bool offer(int id, int years, double factor, {bool agreed = false}) {
    final partial = partialNext;
    partialNext = false;
    final exp = expiring.contains(id);
    final p = exp ? _mineById(id) : freeAgents.where((x) => x.id == id).firstOrNull;
    if (p == null) return false;
    if (factor < 1 && !agreed) {
      final rounds = haggleRounds(id);
      if (rounds >= haggleLimit) return false;
      // 断られるたびに、次は受けにくくなる(代理人は往復するほど硬くなる)
      if (!rng.chance((discountChance(p, freeAgent: !exp) - 0.1 * rounds).clamp(0.05, 0.85))) {
        haggled.add(id);
        p.morale = (p.morale - 4).clamp(0, 100);
        return false;
      }
    }
    // 一部保証は、選手の保証が減る分、年俸が8%高くなる
    final isPartial = partial && partialOk(p, years);
    final salary = isPartial ? (_offerSalary(p, factor) * 1.08).round().clamp(minSalary, maxSalaryFor(p.exp)) : _offerSalary(p, factor);
    if (exp) {
      if (resignProblem(p, salary: salary) != null || me.payroll - p.salary + salary > secondApron) return false;
      resign(id, years);
    } else {
      if (signProblem(p, salary: salary) != null) return false;
      signFreeAgent(id, years, salary: salary);
    }
    p.salary = salary;
    p.guarantee = isPartial ? 50 : 100;
    if (factor > 1) p.morale = (p.morale + 10).clamp(0, 100);
    return true;
  }

  /// これからの自分のチームの試合(相手・ホームか)。今の節から [count] 試合。
  List<(int, bool)> upcoming({int count = 5}) {
    if (phase != Phase.season) return const [];
    final out = <(int, bool)>[];
    for (final round in seasonSchedule(teams.length).skip(roundAt)) {
      for (final (h, a) in round) {
        if (h == mine) out.add((a, true));
        if (a == mine) out.add((h, false));
      }
      if (out.length >= count) break;
    }
    return out;
  }

  /// このシーズンに延長を申し出て断られた選手(シーズンのあいだ、もう申し出られない)。
  List<int> extAsked = [];

  /// 契約の延長ができない理由(できるなら null)。残り1年の自分の選手だけ、シーズン前とシーズン中に申し出られる。
  String? extendProblem(Player p) {
    if (!(phase == Phase.preseason || phase == Phase.season)) return tr('シーズン前かシーズン中だけ', 'Preseason or in-season only');
    if (!me.roster.contains(p)) return tr('自分のチームの選手だけ', 'Your own players only');
    if (p.years != 1) return tr('契約の残りが1年の選手だけ', 'Only players with 1 year left');
    if (p.nextSalary != null) return tr('もう延長した', 'Already extended');
    if (extAsked.contains(p.id)) return tr('今季はもう断られた', 'Already turned down this season');
    if (p.morale < 35) return tr('${p.name}は今、延長の話に乗らない(気持ちが低い)', '${p.name} will not talk extension right now (low morale)');
    return null;
  }

  /// 延長で求める年俸(早く決める分、少し高く求める。新人の延長は伸びしろも見る)。
  Ask extensionAsk(Player p) {
    final base = askOf(p, me);
    final rookie = draftedIds.contains(p.id) && p.exp <= 3;
    final f = rookie ? 1.0 + (p.pot - p.ovr).clamp(0, 20) / 100 : (hungry.contains(p.id) ? 1.0 : 1.05);
    return Ask((base.salary * f).round().clamp(minSalary, maxSalaryFor(p.exp)), base.maxYears);
  }

  /// 延長を申し出る。受けたら true。[years] は今の契約のあとに足す年数。
  /// 1割安くは断られることがある(断られると今季はもう申し出られず、気持ちが下がる)。
  bool extend(int id, int years, double factor) {
    final p = me.roster.where((x) => x.id == id).firstOrNull;
    if (p == null || extendProblem(p) != null) return false;
    final ask = extensionAsk(p);
    final chance = factor < 1 ? discountChance(p, freeAgent: false) : factor > 1 ? 1.0 : 0.85;
    if (!rng.chance(chance)) {
      extAsked.add(id);
      p.morale = (p.morale - 8).clamp(0, 100);
      return false;
    }
    p
      ..nextSalary = (ask.salary * factor).round().clamp(minSalary, maxSalaryFor(p.exp))
      ..years = 1 + years.clamp(1, ask.maxYears)
      ..raise = ownRaisePct;
    if (factor > 1) p.morale = (p.morale + 10).clamp(0, 100);
    _log(tr('延長: ${p.name}(${me.def.short})が$years年延長(来季から${money(p.nextSalary!)})', 'Extension: ${p.name} (${me.def.short}) adds ${plural(years, 'year')} (${money(p.nextSalary!)} from next season)'));
    return true;
  }

  /// けが人を順の後ろへ回し、出場時間を自動に戻す(まとめて進める途中で主力がけがをしたときの「自動で組み直す」)。
  void benchInjured() {
    if (phase == Phase.over) return;
    // 順を固定すると、治ったあとも後ろに残るので触らない(けが人は order がいつも後ろへ回す)
    me.minutes = {};
  }

  /// 先発と控えの順を決める([ids] は上から。空なら自動に戻す)。
  void setRotation(List<int> ids) {
    if (phase == Phase.over) return;
    me.rotation = [for (final id in ids) if (me.roster.any((p) => p.id == id)) id];
  }

  /// 相手のチームのトレードの受けにくさ(難しさ × 相手の GM の型)。
  double _hard(int partner) =>
      difficulty.tradeHardness * gmOf(seed, partner).style.hardness * (1 - 0.03 * skillOf(Skill.network)) * (1 - 0.001 * trustOf(partner));

  /// GM ごとの信用(-100〜100。0 はふつう。T-4)。公平な取引や相手の頼みを受けると上がり、だまされたと気づかれると下がる。
  Map<int, int> gmTrust = {};

  int trustOf(int team) => gmTrust[team] ?? 0;

  /// 信用の言い方(信頼している・ふつう・警戒している)。
  String trustLabel(int team) => trustOf(team) >= 25
      ? tr('信頼している', 'Trusts you')
      : trustOf(team) <= -25
          ? tr('警戒している', 'Wary')
          : tr('ふつう', 'Neutral');

  void _addTrust(int team, int d) {
    if (team == mine) return;
    gmTrust[team] = (trustOf(team) + d).clamp(-100, 100);
  }

  /// トレードごとの、前に知らせた判定(myTrades と同じ順。-2 はまだ。T-6)。
  List<int> tradeLastVerdict = [];

  /// トレードに付けた名前(myTrades の番号 → 名前。T-6)。
  Map<int, String> tradeNames = {};

  void nameTrade(int i, String name) {
    if (i < 0 || i >= myTrades.length) return;
    final n = name.trim();
    if (n.isEmpty) {
      tradeNames.remove(i);
    } else {
      tradeNames[i] = n.length > 20 ? n.substring(0, 20) : n;
    }
  }

  /// 通算のトレードの勝ち・五分・負けの数(判定まだは数えない)。
  (int, int, int) get tradeRecord {
    var w = 0, d = 0, l = 0;
    for (final t in myTrades) {
      switch (tradeVerdict(this, t)) {
        case 1:
          w++;
        case 0:
          d++;
        case -1:
          l++;
      }
    }
    return (w, d, l);
  }

  /// いちばんの勝ちと負けのトレード(myTrades の番号。無ければ null)。
  (int?, int?) get tradeBestWorst {
    int? best, worst;
    var bd = 0.0, wd = 0.0;
    for (var i = 0; i < myTrades.length; i++) {
      if (tradeVerdict(this, myTrades[i]) == null) continue;
      final (a, b) = tradeValues(this, myTrades[i]);
      final d = a - b;
      if (d > bd) {
        bd = d;
        best = i;
      }
      if (d < wd) {
        wd = d;
        worst = i;
      }
    }
    return (best, worst);
  }

  /// 開幕に、昔のトレードの判定が変わっていたら知らせる(答え合わせ。T-6)。
  void _tradeAnswers() {
    while (tradeLastVerdict.length < myTrades.length) {
      tradeLastVerdict.add(-2);
    }
    for (var i = 0; i < myTrades.length; i++) {
      final t = myTrades[i];
      final v = tradeVerdict(this, t);
      if (v == null || v == tradeLastVerdict[i]) continue;
      final first = tradeLastVerdict[i] == -2;
      tradeLastVerdict[i] = v;
      // 初めての判定が五分なら黙っておく(知らせが多くなりすぎないように)
      if (first && v == 0) continue;
      final word = v == 1 ? tr('勝ち', 'a win') : v == -1 ? tr('負け', 'a loss') : tr('五分', 'even');
      final ago = season - t.season;
      final gave = t.give.map((x) => localName(x.$2)).join(tr('・', ', '));
      final got = t.get.map((x) => localName(x.$2)).join(tr('・', ', '));
      _mail(
        Sender.staff,
        tr('トレードの答え合わせ: $word', 'Trade review: $word'),
        tr('$ago年前の${teams[t.partner].def.short}とのトレード(出した: ${gave.isEmpty ? '指名権' : gave} / もらった: ${got.isEmpty ? '指名権' : got})は、今の力で比べると$wordだ。${first ? '' : '(前の判定から変わった)'}',
            'The trade with ${teams[t.partner].def.short} ${plural(ago, 'year')} ago (sent: ${gave.isEmpty ? 'picks' : gave} / got: ${got.isEmpty ? 'picks' : got}) looks like $word by current ratings.${first ? '' : ' (The verdict has changed.)'}'),
      );
    }
  }

  /// 開幕に、前の季のトレードの答え合わせをして信用を動かす(T-4)。信用は季ごとに「ふつう」へ2割戻る。
  void _settleTrust() {
    for (final k in gmTrust.keys.toList()) {
      gmTrust[k] = (gmTrust[k]! * 0.8).round();
    }
    for (final t in myTrades.where((t) => t.season == season - 1)) {
      final (mineV, theirsV) = tradeValues(this, t);
      final total = mineV + theirsV;
      if (total <= 0) continue;
      final d = (mineV - theirsV) / total;
      final name = teams[t.partner].def.short;
      if (d > 0.3) {
        // 一方的だった: 相手が気づいて警戒する。ほかの GM にも少し伝わる
        _addTrust(t.partner, -35);
        for (var i = 0; i < teams.length; i++) {
          if (i != t.partner) _addTrust(i, -5);
        }
        _mail(Sender.staff, tr('$nameの GM が警戒している', 'The $name GM is wary of you'),
            tr('前の季のトレードで、$nameは損をしたと気づいたらしい。しばらくは上乗せを求められ、話を断られることもある。ほかの GM にも話が伝わっている。',
                'The $name seem to have realized they lost last season\'s trade. Expect them to ask for extras, or refuse to talk, for a while. Word has spread to other GMs too.'));
      } else if (d > -0.15) {
        _addTrust(t.partner, 10);
      }
    }
  }

  /// チームの GM(名前と型)。
  GmPerson gmPerson(int team) => gmOf(seed, team);

  /// [team] の GM が、ほかのチームの選手の伸びしろをどれだけずれて見るか(T-1)。自分のチームの選手は正しく見る。乱数は使わない。
  int Function(Player) _eyeFn(int team) {
    final gm = gmPerson(team);
    final amp = eyeOf(gm).noise;
    var g = 7;
    for (final u in gm.nameJa.codeUnits) {
      g = (g * 31 + u) & 0x7fffffff;
    }
    return (p) {
      if (teams[team].roster.contains(p) || p.age >= 28) return 0;
      final h = ((p.id * 2654435761) ^ (g * 97) ^ (season * 7919)) & 0x7fffffff;
      return h % (2 * amp + 1) - amp;
    };
  }

  /// 届いたうわさ(新しい順に12まで。T-2)。
  List<Rumor> rumors = [];

  /// [team] について届いているうわさ(今季のもの)。
  List<Rumor> rumorsOf(int team) => [for (final r in rumors) if (r.team == team && r.season == season) r];

  /// [team] がもめていて安く出したい選手(T-2)。
  Set<int> _cheapOf(int team) => {if (feudOf(teams[team]) case final p?) p.id};

  /// [team] の GM が [p] を見るずれ(画面とテスト用)。
  int eyeShift(int team, Player p) => _eyeFn(team)(p);

  /// [team] の GM の見る目が分かっているか(その相手と2回トレードすると分かる。T-1)。
  bool eyeKnown(int team) => myTrades.where((t) => t.partner == team).length >= 2;

  /// 「相手に聞く」: [partner] から [get] を受け取るのに、こちらが出せばよい組み合わせ。契約の話し合い中の選手は出さない。
  TradeOffer? askPartner(int partner, {List<int> get = const [], List<int> getPicks = const []}) {
    if (!canTrade || (get.isEmpty && getPicks.isEmpty)) return null;
    final o = findPackage(teams, picks, mine, partner,
        get: get, getPicks: getPicks, exclude: [...expiring, ...optionPending], nowSeason: season, hardness: _hard(partner), seen: _eyeFn(partner), fashion: fashion);
    return o != null && judge(o).ok ? o : null;
  }

  /// 今の申し込みに、こちらから1つ(選手か指名権)足せば受けてもらえるもの。相手にとって値打ちの低いものから選ぶ。無ければ null。
  TradeOffer? suggestAddition(TradeOffer o) {
    if (!canTrade || judge(o).ok) return null;
    final mode = teams[o.partner].mode;
    final cands = <(double, TradeOffer)>[];
    TradeOffer withGive(List<int> give, List<int> givePicks) => TradeOffer(
          partner: o.partner,
          give: give,
          get: o.get,
          givePicks: givePicks,
          protections: o.protections,
          getPicks: o.getPicks,
          giveSwaps: o.giveSwaps,
          getSwaps: o.getSwaps,
        );
    for (final p in me.roster) {
      if (o.give.contains(p.id) || expiring.contains(p.id) || optionPending.contains(p.id)) continue;
      cands.add((playerValue(p, mode), withGive([...o.give, p.id], o.givePicks)));
    }
    for (var i = 0; i < picks.length; i++) {
      if (picks[i].owner != mine || o.givePicks.contains(i)) continue;
      cands.add((pickValue(picks[i], mode, slotGuess(teams, picks[i].from), season), withGive(o.give, [...o.givePicks, i])));
    }
    cands.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, x) in cands) {
      if (judge(x).ok) return x;
    }
    return null;
  }

  /// 相手のチーム同士のトレード。優勝を狙うチームが、立て直し中・年俸を減らしたいチームのベテランを、若手や指名権で取る。
  /// どちらの見方でも損にならないときだけ成立する。
  void _aiTrades(int count) {
    final buyers = [for (final t in teams) if (t.index != mine && (t.mode == TeamMode.contend || t.mode == TeamMode.balanced)) t.index];
    final sellers = [for (final t in teams) if (t.index != mine && (t.mode == TeamMode.rebuild || t.mode == TeamMode.cutCost)) t.index];
    rng.shuffle(buyers);
    var done = 0;
    // 探すのは重いので、試す組み合わせの数を絞る(買い手4つ×売り手2つまで)
    for (final a in buyers.take(4)) {
      if (done >= count) break;
      rng.shuffle(sellers);
      for (final b in sellers.take(2)) {
        final vets = teams[b].roster.where((p) => p.age >= 27 && p.ovr >= 68).toList()..sort((x, y) => y.ovr.compareTo(x.ovr));
        if (vets.isEmpty) continue;
        final target = vets.first;
        final o = findPackage(teams, picks, a, b, get: [target.id], nowSeason: season);
        if (o == null) continue;
        // 取る側から見ても得か
        final give = [for (final id in o.give) teams[a].roster.firstWhere((p) => p.id == id)];
        final out = give.fold(0.0, (s, p) => s + playerValue(p, teams[a].mode)) +
            o.givePicks.fold(0.0, (s, i) => s + pickValue(picks[i], teams[a].mode, slotGuess(teams, picks[i].from), season));
        if (playerValue(target, teams[a].mode) < out) continue;
        _log(_tradeText(a, b, o, give, [target]));
        applyTrade(teams, picks, a, o);
        done++;
        break;
      }
    }
  }

  /// [from] から7回分のドラフトの指名権がそろうように足す(前の保存で2年分しか無かったときも)。
  void _fillPicks(int from) {
    for (var s = from; s < from + pickYears; s++) {
      for (final r in [1, 2]) {
        for (var t = 0; t < teams.length; t++) {
          if (!picks.any((p) => p.season == s && p.round == r && p.from == t)) {
            picks.add(DraftPick(season: s, round: r, from: t, owner: t));
          }
        }
      }
    }
  }

  /// [team] が出した(ほかのチームが持っている)自分の指名権。
  List<int> picksOwedBy(int team) => [for (var i = 0; i < picks.length; i++) if (picks[i].from == team && picks[i].owner != team) i];

  /// 自分の持っている指名権(全体の並びでの番号)。
  List<int> picksOf(int team) => [for (var i = 0; i < picks.length; i++) if (picks[i].owner == team) i];

  // ---------------------------------------------------------------- 保存

  Map<String, dynamic> toJson() => {
        'v': 1,
        'seed': seed,
        'mine': mine,
        'sr': startRank,
        'df': difficulty.index,
        'gp': gmPoints,
        'gp10': gmPointsFirst10,
        'rp': [for (final x in lastRating) x.toJson()],
        if (levelBefore != null) 'lvb': levelBefore,
        'rng': rng.state,
        'teams': [for (final t in teams) t.toJson()],
        'season': season,
        'phase': phase.index,
        'block': block,
        'ra': roundAt,
        'lg': [for (final g in lastGames) g.toJson()],
        if (form.isNotEmpty) 'frm': form,
        'po': [for (final s in playoffs) s.toJson()],
        if (poLive) 'pol': true,
        'fa': [for (final p in freeAgents) p.toJson()],
        'picks': [for (final p in picks) p.toJson()],
        'pros': [for (final p in prospects) p.toJson()],
        if (rookieNext != null) 'rk': rookieNext!.toJson(),
        if (board.isNotEmpty) 'bb': board,
        'order': order,
        'da': draftAt,
        'dl': draftLog,
        if (lotteryPre.isNotEmpty) 'lpre': lotteryPre,
        if (offStartIds.isNotEmpty) 'ofs': offStartIds,
        if (offStartRank != -1) 'ofr': offStartRank,
        if (faMoves.isNotEmpty) 'fm': [for (final m in faMoves) m.toJson()],
        'sl': scoutsLeft,
        'wkl': workoutsLeft,
        'wko': workedOut,
        'sau': scoutAdUsed,
        'exp': expiring,
        if (optionPending.isNotEmpty) 'opp': optionPending,
        'trust': trust,
        if (swaps.isNotEmpty) 'swp': swaps,
        if (retirees.isNotEmpty) 'rtr': retirees,
        if (retiredNumbers.isNotEmpty) 'rnum': retiredNumbers,
        if (retiredNames.isNotEmpty) 'rnam': retiredNames,
        if (h2h.isNotEmpty) 'h2h': {for (final e in h2h.entries) '${e.key}': e.value},
        if (headlines.isNotEmpty) 'hl': headlines,
        if (skills.any((x) => x != 0)) 'skl': skills,
        if (cupHistory.isNotEmpty) 'cup': cupHistory,
        if (cupField.isNotEmpty) 'cf': cupField,
        if (cupRounds.isNotEmpty) 'cr': cupRounds,
        if (records.isNotEmpty) 'rcd': {for (final e in records.entries) e.key: e.value.toJson()},
        if (ownerType != OwnerType.steady) 'ot': ownerType.index,
        if (budgetLevel != 2) 'bl': budgetLevel,
        if (meetingSeason != -1) 'ms': meetingSeason,
        'target': target,
        'ru': rescueUsed,
        'fired': fired,
        'st': stints,
        if (jobOffers.isNotEmpty) 'jo': jobOffers,
        'hist': [for (final h in history) h.toJson()],
        'news': news,
        if (incoming != null) 'inc': incoming!.toJson(),
        'td': tradesDone,
        'ea': extAsked,
        'ib': [for (final m in inbox) m.toJson()],
        'mid': _msgId,
        if (draftHistory.isNotEmpty) 'dhx': [for (final x in draftHistory) x.toJson()],
        if (scoutFocus != null) 'sf': scoutFocus!.index,
        'sp': scoutPrep,
        if (potentialRevealed.isNotEmpty) 'pv': [...potentialRevealed],
        if (growthKnown.isNotEmpty) 'gk': [...growthKnown],
        if (blocksWithMe.isNotEmpty) 'wb': [for (final e in blocksWithMe.entries) [e.key, e.value]],
        if (traitSeen.isNotEmpty) 'ts': [...traitSeen],
        if (comboSecs.any((x) => x > 0)) 'cb': comboSecs,
        if (policyGames > 0) 'pgm': policyGames,
        if (rumors.isNotEmpty) 'rmr': [for (final r in rumors) r.toJson()],
        if (hotTargets.isNotEmpty) 'hot': [for (final e in hotTargets.entries) [e.key, e.value.$1, e.value.$2]],
        if (planNews.isNotEmpty) 'apn': planNews,
        if (wishKnown.isNotEmpty) 'wk': [...wishKnown],
        if (wishUnmet.isNotEmpty) 'wu': [for (final e in wishUnmet.entries) [e.key, e.value]],
        'era': eraWeights,
        if (prehistory.isNotEmpty) 'phs': [for (final x in prehistory) [x.$1, x.$2]],
        if (legendNames.isNotEmpty) 'lgn': legendNames,
        if (legendCoachDone) 'lgc': 1,
        if (eraHistory.isNotEmpty) 'erh': eraHistory,
        if (teamPlans.isNotEmpty) 'apl': [for (final e in teamPlans.entries) [e.key, e.value.$1.index, e.value.$2]],
        if (gmTrust.isNotEmpty) 'gtr': [for (final e in gmTrust.entries) [e.key, e.value]],
        if (tradeLastVerdict.isNotEmpty) 'tlv': tradeLastVerdict,
        if (tradeNames.isNotEmpty) 'tnm': [for (final e in tradeNames.entries) [e.key, e.value]],
        if (matchupSeen.any((x) => x > 0)) 'mtu': matchupSeen,
        if (seenGames.isNotEmpty) 'sg': [for (final e in seenGames.entries) [e.key, e.value]],
        if (prepScouted > 0) 'ps': prepScouted,
        if (promises.isNotEmpty) 'pr': [for (final x in promises) x.toJson()],
        'wd': word,
        'gs': goalStance,
        'asi': allStarIds,
        'hg': haggled,
        'myt': [for (final t in myTrades) t.toJson()],
        'slg': seasonLog,
        if (restWhenSettled) 'rws': true,
        if (scenario != null) 'scn': [scenario, scenarioTeamId, scenarioResult],
        'aga': {for (final e in agentAsks.entries) '${e.key}': e.value},
        'fp': fanPosts,
        'so': simStops,
        'sty': storyIds,
        'stay': stayIds,
        'hun': hungry,
        if (summerSeason != 0) 'sms': summerSeason,
        if (summer.isNotEmpty) 'sml': [for (final x in summer) x.toJson()],
        if (summerWins != 0) 'smw': summerWins,
        if (forecastSeason != 0) 'fcs': forecastSeason,
        if (forecast.isNotEmpty) 'fc': forecast,
        if (forecastBet != 0) 'fcb': forecastBet,
        if (declared != 0) 'dcl': [declared, declaredSeason],
        if (mentor.isNotEmpty) 'mnt': mentor,
        if (sponsorDeal != 0) 'spd': [sponsorDeal, sponsorSeason],
        if (namingSold) 'arn': arenaName,
        if (pitches.isNotEmpty) 'pch': {for (final e in pitches.entries) '${e.key}': e.value},
        if (calls.isNotEmpty) 'cal': [for (final o in calls) o.toJson()],
        if (camp.isNotEmpty) 'cmp': {for (final e in camp.entries) '${e.key}': e.value.index},
        if (rfa.isNotEmpty) 'rf': rfa,
        if (sheet != null) 'sh': sheet,
        'hy': hype,
        'pl': priceLevel,
        'rv': revenue,
        'incb': incomeBy,
        if (concessionLevel != 1) 'cl': concessionLevel,
        if (facilities.any((x) => x != 1)) 'fcl': facilities,
        if (facilityDebt != 0) 'fcd': facilityDebt,
        if (staffDebt != 0) 'sfd': staffDebt,
        'cs': costs,
        'lp': lastProfit,
        'gl': [for (final g in goals) g.toJson()],
        'aw': [for (final a in awards) a.toJson()],
        if (tradeBlock.isNotEmpty) 'tbk': tradeBlock,
        if (restIds.isNotEmpty) 'rsw': restIds,
        'bbs': [for (final e in blockBase.entries) [e.key, ...e.value]],
        'mvm': [for (final a in monthly) a.toJson()],
        'cp': [for (final c in coachPool) c.toJson()],
        'gr': [for (final g in growth) g.toJson()],
        if (leagueGrowth.isNotEmpty) 'lgr': [for (final g in leagueGrowth) g.toJson()],
        'fd': faDay,
        'bd': {for (final e in bids.entries) '${e.key}': [for (final b in e.value) b.toJson()]},
        'fl': faLog,
        if (capYear != 0) 'cy': capYear,
        if (mleUsed) 'mu': true,
        if (biennialYear != -9) 'by': biennialYear,
        'chp': champs,
        'hof': [for (final h in hall) h.toJson()],
        'log': log,
        'tax': lastTax,
        'dr': draftedIds,
        'nid': _nextId,
      };

  static Career fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> maps(String k) => [for (final x in (j[k] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
    final c = Career._(
      seed: j['seed'] as int,
      mine: ((j['mine'] as int?) ?? 0).clamp(0, teamDefs.length - 1),
      rng: Rng(j['seed'] as int)..state = j['rng'] as int,
      teams: [for (final t in maps('teams')) Team.fromJson(t)],
    );
    if (c.teams.length != teamDefs.length) throw const FormatException('teams');
    c
      ..startRank = (j['sr'] as int?) ?? 0
      ..stints = [
        for (final x in (j['st'] as List? ?? const []))
          if (x is List && x.length == 2) [x[0] as int, x[1] as int],
      ]
      ..jobOffers = [for (final x in (j['jo'] as List? ?? const [])) x as int]
      ..difficulty = Difficulty.fromIndex(j['df'])
      ..gmPoints = (j['gp'] as int?) ?? 0
      ..gmPointsFirst10 = (j['gp10'] as int?) ?? 0
      ..lastRating = [for (final x in (j['rp'] as List? ?? const [])) RatingPart.fromJson(x as List)]
      ..levelBefore = j['lvb'] as int?
      ..season = j['season'] as int
      ..phase = Phase.values[(j['phase'] as int).clamp(0, Phase.values.length - 1)]
      ..block = j['block'] as int
      ..roundAt = (j['ra'] as int?) ?? blockStart((j['block'] as int).clamp(0, blocksPerSeason))
      ..lastGames = [for (final g in maps('lg')) GameResult.fromJson(g)]
      ..form = [for (final x in (j['frm'] as List? ?? const [])) x as int]
      ..playoffs = [for (final s in maps('po')) Series.fromJson(s)]
      ..poLive = j['pol'] == true
      ..freeAgents = [for (final p in maps('fa')) Player.fromJson(p)]
      ..picks = [for (final p in maps('picks')) DraftPick.fromJson(p)]
      ..prospects = [for (final p in maps('pros')) Prospect.fromJson(p)]
      ..rookieNext = RookiePlan.fromJson(j['rk'])
      ..board = [for (final x in (j['bb'] as List? ?? const [])) x as int]
      ..order = [for (final x in (j['order'] as List? ?? const [])) x as int]
      ..draftAt = (j['da'] as int?) ?? 0
      ..draftLog = [for (final x in (j['dl'] as List? ?? const [])) x as int]
      ..lotteryPre = [for (final x in (j['lpre'] as List? ?? const [])) x as int]
      ..offStartIds = [for (final x in (j['ofs'] as List? ?? const [])) x as int]
      ..offStartRank = (j['ofr'] as int?) ?? -1
      ..faMoves = [
        for (final x in (j['fm'] as List? ?? const []))
          if (x is List && x.length == 7) FaMove.fromJson(x),
      ]
      ..scoutsLeft = (j['sl'] as int?) ?? 0
      ..workoutsLeft = (j['wkl'] as int?) ?? 0
      ..workedOut = [for (final x in (j['wko'] as List? ?? const [])) x as int]
      ..scoutAdUsed = (j['sau'] as bool?) ?? false
      ..expiring = [for (final x in (j['exp'] as List? ?? const [])) x as int]
      ..optionPending = [for (final x in (j['opp'] as List? ?? const [])) x as int]
      ..trust = (j['trust'] as int?) ?? 50
      ..swaps = [for (final x in (j['swp'] as List? ?? const [])) [for (final y in x as List) y as int]]
      ..retirees = [for (final x in (j['rtr'] as List? ?? const [])) [(x as List)[0] as String, x[1] as int]]
      ..retiredNumbers = [for (final x in (j['rnum'] as List? ?? const [])) [for (final y in x as List) y as int]]
      ..retiredNames = [for (final x in (j['rnam'] as List? ?? const [])) x as String]
      ..h2h = {for (final e in ((j['h2h'] as Map?) ?? const {}).entries) int.parse(e.key as String): [for (final x in e.value as List) x as int]}
      ..headlines = [for (final x in (j['hl'] as List? ?? const [])) x as String]
      ..skills = [for (var i = 0; i < Skill.values.length; i++) i < ((j['skl'] as List?)?.length ?? 0) ? ((j['skl'] as List)[i] as int).clamp(0, skillMax) : 0]
      ..cupHistory = [for (final x in (j['cup'] as List? ?? const [])) [for (final y in x as List) y as int]]
      ..cupField = [for (final x in (j['cf'] as List? ?? const [])) x as int]
      ..cupRounds = [for (final x in (j['cr'] as List? ?? const [])) x as int]
      ..records = {for (final e in ((j['rcd'] as Map?) ?? const {}).entries) e.key as String: RecordEntry.fromJson(e.value as List)}
      ..ownerType = OwnerType.values[((j['ot'] as int?) ?? OwnerType.steady.index).clamp(0, OwnerType.values.length - 1)]
      ..budgetLevel = ((j['bl'] as int?) ?? 2).clamp(0, 2)
      ..meetingSeason = (j['ms'] as int?) ?? -1
      ..target = (j['target'] as int?) ?? 0
      ..rescueUsed = (j['ru'] as bool?) ?? false
      ..fired = (j['fired'] as bool?) ?? false
      ..history = [for (final h in maps('hist')) SeasonRecord.fromJson(h)]
      ..news = [for (final x in (j['news'] as List? ?? const [])) x as String]
      ..incoming = j['inc'] == null ? null : TradeOffer.fromJson(Map<String, dynamic>.from(j['inc'] as Map))
      ..tradesDone = (j['td'] as int?) ?? 0
      ..extAsked = [for (final x in (j['ea'] as List? ?? const [])) x as int]
      ..inbox = [for (final m in maps('ib')) Message.fromJson(m)]
      .._msgId = (j['mid'] as int?) ?? 1
      ..draftHistory = [
        for (final x in (j['dhx'] as List? ?? const []))
          if (x is List && x.length == 8) DraftRecord.fromJson(x),
      ]
      ..scoutFocus = j['sf'] is int ? ScoutFocus.values[(j['sf'] as int).clamp(0, ScoutFocus.values.length - 1)] : null
      ..scoutPrep = [for (var i = 0; i < ScoutFocus.values.length; i++) (j['sp'] is List && (j['sp'] as List).length > i) ? ((j['sp'] as List)[i] as int) : 0]
      ..prepScouted = (j['ps'] as int?) ?? 0
      ..potentialRevealed = {for (final x in (j['pv'] as List? ?? const [])) x as int}
      ..growthKnown = {for (final x in (j['gk'] as List? ?? const [])) x as int}
      ..blocksWithMe = {
        for (final x in (j['wb'] as List? ?? const []))
          if (x is List && x.length == 2) x[0] as int: x[1] as int,
      }
      ..traitSeen = {for (final x in (j['ts'] as List? ?? const [])) x as int}
      ..comboSecs = [for (var i = 0; i < Combo.values.length; i++) (j['cb'] is List && (j['cb'] as List).length > i) ? ((j['cb'] as List)[i] as int) : 0]
      ..policyGames = (j['pgm'] as int?) ?? 0
      ..hotTargets = {
        for (final x in (j['hot'] as List? ?? const []))
          if (x is List && x.length == 3) x[0] as int: (x[1] as int, x[2] as int),
      }
      ..tradeLastVerdict = [for (final x in (j['tlv'] as List? ?? const [])) x as int]
      ..tradeNames = {
        for (final x in (j['tnm'] as List? ?? const []))
          if (x is List && x.length == 2) x[0] as int: x[1] as String,
      }
      ..planNews = [for (final x in (j['apn'] as List? ?? const [])) x as int]
      ..wishKnown = {for (final x in (j['wk'] as List? ?? const [])) x as int}
      ..wishUnmet = {
        for (final x in (j['wu'] as List? ?? const []))
          if (x is List && x.length == 2) x[0] as int: x[1] as int,
      }
      ..eraWeights = j['era'] is List && (j['era'] as List).length == Era.values.length
          ? [for (final x in j['era'] as List) (x as num).toDouble()]
          : [for (var i = 0; i < Era.values.length; i++) i == (j['seed'] as int) % Era.values.length ? 0.4 : 0.2]
      ..prehistory = [
        for (final x in (j['phs'] as List? ?? const []))
          if (x is List && x.length == 2) (x[0] as int, x[1] as int),
      ]
      ..legendNames = [for (final x in (j['lgn'] as List? ?? const [])) '$x']
      ..legendCoachDone = j['lgc'] == 1
      ..eraHistory = [for (final x in (j['erh'] as List? ?? const [])) x as int]
      ..teamPlans = {
        for (final x in (j['apl'] as List? ?? const []))
          if (x is List && x.length == 3) x[0] as int: (TeamPlan.values[(x[1] as int).clamp(0, TeamPlan.values.length - 1)], x[2] as int),
      }
      ..gmTrust = {
        for (final x in (j['gtr'] as List? ?? const []))
          if (x is List && x.length == 2) x[0] as int: x[1] as int,
      }
      ..rumors = [
        for (final x in (j['rmr'] as List? ?? const []))
          if (Rumor.fromJson(x) case final r?) r,
      ]
      ..matchupSeen = [for (var i = 0; i < Matchup.values.length; i++) (j['mtu'] is List && (j['mtu'] as List).length > i) ? ((j['mtu'] as List)[i] as int) : 0]
      ..seenGames = {
        for (final x in (j['sg'] as List? ?? const []))
          if (x is List && x.length == 2) x[0] as int: x[1] as int,
      }
      ..promises = [for (final x in maps('pr')) Promise.fromJson(x)]
      ..word = (j['wd'] as int?) ?? startWord
      ..goalStance = (j['gs'] as int?) ?? 0
      ..allStarIds = [for (final x in (j['asi'] as List? ?? const [])) x as int]
      ..haggled = [for (final x in (j['hg'] as List? ?? const [])) x as int]
      ..myTrades = [for (final x in (j['myt'] as List? ?? const [])) MyTrade.fromJson(Map<String, dynamic>.from(x as Map))]
      ..seasonLog = [for (final r in (j['slg'] as List? ?? const [])) [for (final x in r as List) x as int]]
      ..restWhenSettled = j['rws'] == true
      ..scenario = j['scn'] is List ? (j['scn'] as List)[0] as int : null
      ..scenarioTeamId = j['scn'] is List ? (j['scn'] as List)[1] as int : -1
      ..scenarioResult = j['scn'] is List ? (j['scn'] as List)[2] as int : 0
      ..agentAsks = {for (final e in ((j['aga'] as Map?) ?? const {}).entries) int.parse(e.key as String): e.value as int}
      ..fanPosts = [for (final x in (j['fp'] as List? ?? const [])) x as String]
      ..simStops = j['so'] == null ? [SimStop.offer.index, SimStop.injury.index] : [for (final x in j['so'] as List) x as int]
      ..storyIds = [for (final x in (j['sty'] as List? ?? const [])) x as int]
      ..stayIds = [for (final x in (j['stay'] as List? ?? const [])) x as int]
      ..hungry = [for (final x in (j['hun'] as List? ?? const [])) x as int]
      ..summerSeason = (j['sms'] as int?) ?? 0
      ..summer = [for (final x in (j['sml'] as List? ?? const [])) SummerLine.fromJson((x as Map).cast<String, dynamic>())]
      ..summerWins = (j['smw'] as int?) ?? 0
      ..forecastSeason = (j['fcs'] as int?) ?? 0
      ..forecast = [for (final x in (j['fc'] as List? ?? const [])) x as int]
      ..forecastBet = (j['fcb'] as int?) ?? 0
      ..declared = j['dcl'] is List ? ((j['dcl'] as List)[0] as int).clamp(0, 3) : 0
      ..declaredSeason = j['dcl'] is List ? (j['dcl'] as List)[1] as int : 0
      ..mentor = [for (final x in (j['mnt'] as List? ?? const [])) x as int]
      ..sponsorDeal = j['spd'] is List ? ((j['spd'] as List)[0] as int).clamp(0, 3) : 0
      ..sponsorSeason = j['spd'] is List ? (j['spd'] as List)[1] as int : 0
      ..namingSold = j['arn'] is String
      ..arenaName = (j['arn'] as String?) ?? ''
      ..calls = [for (final x in (j['cal'] as List? ?? const [])) TradeOffer.fromJson(Map<String, dynamic>.from(x as Map))]
      ..pitches = {for (final e in ((j['pch'] as Map?) ?? const {}).entries) int.parse(e.key as String): ((e.value as int?) ?? 0).clamp(0, 2)}
      ..camp = {
        for (final e in ((j['cmp'] as Map?) ?? const {}).entries)
          if (e.value is int && (e.value as int) >= 0 && (e.value as int) < Attr.values.length) int.parse(e.key as String): Attr.values[e.value as int]
      }
      ..rfa = [for (final x in (j['rf'] as List? ?? const [])) x as int]
      ..sheet = j['sh'] is List ? [for (final x in j['sh'] as List) x as int] : null
      ..hype = ((j['hy'] as int?) ?? 50).clamp(0, 100)
      ..priceLevel = ((j['pl'] as int?) ?? 1).clamp(0, ticketPrices.length - 1)
      ..revenue = (j['rv'] as int?) ?? 0
      ..incomeBy = [for (var i = 0; i < Income.values.length; i++) i < ((j['incb'] as List?)?.length ?? 0) ? (j['incb'] as List)[i] as int : 0]
      ..concessionLevel = ((j['cl'] as int?) ?? 1).clamp(0, concessionPrices.length - 1)
      ..facilities = [
        for (var i = 0; i < Facility.values.length; i++)
          (j['fcl'] is List && (j['fcl'] as List).length > i && (j['fcl'] as List)[i] is int) ? ((j['fcl'] as List)[i] as int).clamp(1, 3) : 1,
      ]
      ..facilityDebt = ((j['fcd'] as int?) ?? 0).clamp(0, 100000)
      ..staffDebt = ((j['sfd'] as int?) ?? 0).clamp(0, 100000)
      ..costs = (j['cs'] as int?) ?? 0
      ..lastProfit = (j['lp'] as int?) ?? 0
      ..goals = [for (final g in maps('gl')) OwnerGoal.fromJson(g)]
      ..awards = [for (final a in maps('aw')) Award.fromJson(a)]
      ..tradeBlock = [for (final x in (j['tbk'] as List? ?? const [])) x as int]
      ..restIds = [for (final x in (j['rsw'] as List? ?? const [])) x as int]
      ..blockBase = {
        for (final r in (j['bbs'] as List? ?? const []))
          if (r is List && r.length == 5) r[0] as int: [for (final x in r.skip(1)) x as int],
      }
      ..monthly = [for (final a in maps('mvm')) Award.fromJson(a)]
      ..coachPool = [for (final x in maps('cp')) Coach.fromJson(x)]
      ..growth = [for (final g in maps('gr')) GrowthLine.fromJson(g)]
      ..leagueGrowth = [for (final g in maps('lgr')) GrowthLine.fromJson(g)]
      ..faDay = ((j['fd'] as int?) ?? 0).clamp(0, faDays)
      ..bids = {
        for (final e in (j['bd'] as Map? ?? const {}).entries)
          int.parse(e.key as String): [
            for (final b in e.value as List)
              if (b is List && b.length == 3) FaBid((b[0] as int).clamp(0, teamDefs.length - 1), b[1] as int, b[2] as int),
          ],
      }
      ..faLog = [for (final x in (j['fl'] as List? ?? const [])) x as String]
      ..capYear = (j['cy'] as int?) ?? 0
      ..mleUsed = (j['mu'] as bool?) ?? false
      ..biennialYear = (j['by'] as int?) ?? -9
      ..champs = [
        for (final r in (j['chp'] as List? ?? const []))
          if (r is List && r.length == 3) [for (final x in r) x as int],
      ]
      ..hall = [for (final h in maps('hof')) HallEntry.fromJson(h)]
      ..log = [for (final x in (j['log'] as List? ?? const [])) x as String]
      ..lastTax = (j['tax'] as int?) ?? 0
      ..draftedIds = [for (final x in (j['dr'] as List? ?? const [])) x as int]
      .._nextId = (j['nid'] as int?) ?? 100000;
    // 前の版の保存(指名権が2年分)でも、4年分そろえる
    c._fillPicks(c.phase == Phase.contracts ? c.season + 1 : c.season);
    c.refreshPickScales();
    c.me.familiar = c.familiarity;
    // 前の版の保存には、答える時期を過ぎたまま残った記者の質問がある(押しても何も起きなかった)
    c._closeStalePress();
    return c;
  }

  /// 優勝の回数。
  int get titles => history.where((h) => h.champion).length;
}

/// 代理人の返事。
enum AgentMood {
  /// まとまった。
  agreed,

  /// 間を取った額を返してきた。
  counter,

  /// まだ低いが、少し下げてきた。
  low,

  /// これが最後の提示(もう値切れない)。
  last,

  /// 低すぎて気を悪くした(額は下げない)。
  insulted,

  /// もう値切れない。
  closed,
}

class AgentReply {
  const AgentReply(this.mood, this.salary);
  final AgentMood mood;

  /// まとまった額、または代理人の今の言い値。
  final int salary;
}

/// まとめて進めるときに止まる場面(保存は番号なので、増やすときは後ろに足す)。
enum SimStop {
  offer(Say('トレードの申し込みが届いた', 'A trade offer arrives')),
  injury(Say('先発が3試合以上のけがをした', 'A starter is out 3+ games')),
  mail(Say('返事が要る知らせが届いた', 'A message needs an answer')),
  slump(Say('4連敗した', '4-game losing streak')),
  hot(Say('5連勝した', '5-game winning streak')),
  tired(Say('疲れが70を超えた選手が出た', 'A player\'s fatigue tops 70')),
  deadline(Say('トレードの締め切りの前(締め切り前の最後の1試合の手前)', 'Before the trade deadline (ahead of the last game before it)'));

  const SimStop(this._label);
  final Say _label;
  String get label => _label.t;
}
/// 自分のトレードの記録。選手は (id, 名前, そのときの力)。
class MyTrade {
  const MyTrade({required this.season, required this.partner, required this.give, required this.get, this.givePicks = 0, this.getPicks = 0});
  final int season, partner, givePicks, getPicks;
  final List<(int, String, int)> give, get;

  Map<String, dynamic> toJson() => {
        's': season,
        'p': partner,
        'g': [for (final x in give) [x.$1, x.$2, x.$3]],
        'r': [for (final x in get) [x.$1, x.$2, x.$3]],
        'gp': givePicks,
        'rp': getPicks,
      };

  static MyTrade fromJson(Map<String, dynamic> j) {
    List<(int, String, int)> list(Object? v) => [for (final x in (v as List? ?? const [])) ((x as List)[0] as int, x[1] as String, x[2] as int)];
    return MyTrade(
      season: j['s'] as int,
      partner: j['p'] as int,
      give: list(j['g']),
      get: list(j['r']),
      givePicks: (j['gp'] as int?) ?? 0,
      getPicks: (j['rp'] as int?) ?? 0,
    );
  }
}

/// トレードの評価の文字(A+〜F)。
String tradeGradeOf(double score) => score >= 30
    ? 'A+'
    : score >= 15
        ? 'A'
        : score >= 6
            ? 'B'
            : score > -6
                ? 'C'
                : score > -15
                    ? 'D'
                    : 'F';

/// 申し込みへの相手の返事(T-3)。
class TalkReply {
  const TalkReply({required this.line, this.ok = false, this.counter, this.keen = false, this.roundsLeft = 0, this.ended = false});

  /// 相手のひとこと。
  final String line;

  /// 受ける。
  final bool ok;

  /// 逆の案(これなら受ける)。
  final TradeOffer? counter;

  /// 本気度が高い(事情に合う申し込み)。
  final bool keen;

  /// あと何回やり取りできるか。
  final int roundsLeft;

  /// 話を打ち切られた。
  final bool ended;
}
