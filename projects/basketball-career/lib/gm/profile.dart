import '../l10n/lang.dart';
import 'career.dart';
import 'codex.dart';
import 'legacy.dart';
import 'player.dart';
import 'scenario.dart';

/// 実績。任期をまたいで端末に残る。
enum Achievement {
  firstTitle(Say('はじめての優勝', 'First Title'), Say('ファイナルで勝って優勝する', 'Win the Finals')),
  rebuildTitle(Say('どん底からの頂点', 'Rock Bottom to Top'), Say('「立て直し」のチームを任されて優勝する', 'Win a title with a rebuilding team')),
  backToBack(Say('連覇', 'Back-to-Back'), Say('2年続けて優勝する', 'Win the title two years in a row')),
  dynasty(Say('黄金期', 'Dynasty'), Say('1回の任期で3回優勝する', 'Win 3 titles in one tenure')),
  bigSeason(Say('圧倒', 'Dominant'), Say('レギュラーシーズンで60勝する', 'Win 60 regular-season games')),
  homegrown(Say('生え抜きのエース', 'Homegrown Ace'), Say('自分で指名した選手の力が80に届く', 'A player you drafted reaches 80 OVR')),
  dealer(Say('やり手', 'Wheeler-Dealer'), Say('1回の任期でトレードを8回成立させる', 'Complete 8 trades in one tenure')),
  fullTerm(Say('10年の任期', '10-Year Tenure'), Say('解任されずに10年を務める', 'Last 10 years without being fired')),
  longHaul(Say('長期政権', 'Long Reign'), Say('解任されずに20年を務める', 'Last 20 years without being fired')),
  level5(Say('敏腕', 'Sharp GM'), Say('GM の格が5になる', 'Reach GM Level 5')),
  level10(Say('殿堂のGM', 'Hall of Fame GM'), Say('GM の格が10になる', 'Reach GM Level 10')),
  lottery(Say('くじを引き当てる', 'Lottery Luck'), Say('ドラフトで全体1位の指名権を手にする', 'Win the No. 1 pick in the draft')),
  capMaster(Say('身の丈経営', 'Living Within Means'), Say('ぜいたく税を払わずに優勝する', 'Win a title without paying luxury tax')),
  mvp(Say('MVPを育てる', 'MVP Maker'), Say('自分のチームの選手がMVPに選ばれる', 'One of your players wins MVP')),

  // 縛りの実績(2026-11-15、ユーザー「更に調査」。Basketball GM の「年俸が上限の半分以下で優勝」のような縛りが、
  // 長く遊ぶ目標になっているという声から)。保存は名前なので、並びは変えてよい
  quickRebuild(Say('3年で頂点', 'Top in 3 Years'), Say('強さ23位以下のチームを任され、3シーズン以内に優勝する', 'Take over a team ranked 23rd or lower and win a title within 3 seasons')),
  threePeat(Say('3連覇', 'Three-Peat'), Say('3年続けて優勝する', 'Win the title three years in a row')),
  homegrownCore(Say('生え抜きの先発', 'Homegrown Core'), Say('自分で指名した選手を先発に3人以上置いて優勝する', 'Win a title with 3+ of your own draftees starting')),
  youngTitle(Say('若き王者', 'Young Champs'), Say('先発5人の平均年齢が25歳以下で優勝する', 'Win a title with starters averaging 25 or younger')),
  veteranTitle(Say('ベテランの意地', 'Veteran Pride'), Say('先発5人の平均年齢が31歳以上で優勝する', 'Win a title with starters averaging 31 or older')),
  underCap(Say('倹約の優勝', 'Frugal Champs'), Say('年俸の合計が上限(1.65億ドル)以下のまま優勝する', 'Win a title with payroll at or under the salary cap')),
  sweep(Say('完全制覇', 'Perfect Run'), Say('プレーオフを1敗もせずに優勝する', 'Win a title without losing a playoff game')),
  allGoals(Say('オーナーの信頼', 'Owner\'s Trust'), Say('オーナーの目標を1シーズンで全部果たす', 'Hit all of the owner\'s goals in one season')),
  wordKeeper(Say('有言実行', 'Man of His Word'), Say('GMの言葉の重みを90まで上げる', 'Raise your Credibility to 90'));

  const Achievement(this._title, this._text);
  final Say _title, _text;
  String get title => _title.t;
  String get text => _text.t;
}

/// 端末に残る記録。
class Profile {
  Profile({Set<Achievement>? done, this.careers = 0, this.titles = 0, this.bestWins = 0, this.bestTitles = 0, this.bestLevel = 0, this.bestFirst10 = 0})
      : done = done ?? {};

  final Set<Achievement> done;
  int careers;
  int titles;
  int bestWins;

  /// 1回の任期での最多の優勝。
  int bestTitles;

  /// これまでで最も高い GM の格(段階)と、最初の10シーズンで取った点の最高(ランキングで比べる)。
  int bestLevel;
  int bestFirst10;

  bool has(Achievement a) => done.contains(a);

  /// GM の名鑑(D-1)。キャリア(リーグの種)ごとの、任期の札・殿堂の選手・名場面。任期をまたいで残る。
  final Map<int, ({List<TenureCard> tenures, List<LegendCard> legends, List<String> moments})> legacy = {};

  /// [c] の名鑑を書き直す(同じキャリアは上書き)。
  void recordLegacy(Career c) {
    legacy[c.seed] = (tenures: tenuresOf(c), legends: legendsOf(c), moments: momentsOf(c));
    tradeWins[c.seed] = c.tradeRecord.$1;
    // 古いものから消す(多くなりすぎないように)
    while (legacy.length > 20) {
      legacy.remove(legacy.keys.first);
    }
  }

  /// キャリアごとのトレードの勝ち数(リーグの種 → 勝ち)。お題の解放に使う(D-2)。
  final Map<int, int> tradeWins = {};

  /// お題 [s] が出ているか(D-2)。
  bool scenarioOpen(Scenario s) => switch (s) {
        Scenario.rebuild || Scenario.dynasty || Scenario.taxHell => true,
        Scenario.legacyMess => titles >= 1,
        Scenario.noPicks => tradeWins.values.fold(0, (a, b) => a + b) >= 10,
        Scenario.outdated => legacy.values.any((l) => l.tenures.any((t) => t.to - t.from + 1 >= 5)),
        Scenario.troubled => codex.containsKey('trait:troublemaker'),
        Scenario.expansion => bestWins >= 55,
      };

  /// これまでの殿堂の選手の名前(新しいリーグの伝説にする)。
  List<String> get legendNames => [for (final l in legacy.values) ...l.legends.map((x) => x.name)].take(12).toList();

  /// 図鑑で見つけたもの(項目の key → いつ・何で見つけたか)。任期をまたいで残る(B-3)。
  final Map<String, String> codex = {};

  /// [c] で見つけたものを図鑑に足す(前に見つけたものは、そのまま)。新しく見つけた項目を返す。
  List<CodexEntry> syncCodex(Career c) {
    final got = <CodexEntry>[];
    for (final e in discoveriesOf(c).entries) {
      if (codex.containsKey(e.key)) continue;
      codex[e.key] = e.value;
      final entry = codexEntries.where((x) => x.key == e.key).firstOrNull;
      if (entry != null) got.add(entry);
    }
    return got;
  }

  List<Achievement> _grant(Iterable<Achievement> list) {
    final got = <Achievement>[];
    for (final a in list) {
      if (done.add(a)) got.add(a);
    }
    return got;
  }

  /// シーズンを終えたとき(プレーオフのあと)に呼ぶ。新しく達成した実績を返す。
  List<Achievement> recordSeason(Career c) {
    syncCodex(c);
    recordLegacy(c);
    final h = c.history.last;
    if (h.wins > bestWins) bestWins = h.wins;
    if (h.champion) titles++;
    if (c.gmLevel > bestLevel) bestLevel = c.gmLevel;
    if (c.gmPointsFirst10 > bestFirst10) bestFirst10 = c.gmPointsFirst10;
    final got = <Achievement>[
      if (h.champion) Achievement.firstTitle,
      if (h.champion && c.outlook == Outlook.rebuild) Achievement.rebuildTitle,
      if (h.champion && c.history.length >= 2 && c.history[c.history.length - 2].champion) Achievement.backToBack,
      if (c.titles >= 3) Achievement.dynasty,
      // 解任されずに続けた年数(誘いを受けて移った任期は数えない)
      if (!c.fired && c.stints.length <= 1 && c.history.length >= 10) Achievement.fullTerm,
      if (!c.fired && c.stints.length <= 1 && c.history.length >= 20) Achievement.longHaul,
      if (c.gmLevel >= 5) Achievement.level5,
      if (c.gmLevel >= 10) Achievement.level10,
      if (h.wins >= 60) Achievement.bigSeason,
      if (h.champion && c.lastTax == 0) Achievement.capMaster,
      if (c.awardsOf(c.season).any((a) => a.kind == AwardKind.mvp && a.team == c.mine)) Achievement.mvp,
      if (c.me.roster.any((p) => c.draftedIds.contains(p.id) && p.ovr >= 80)) Achievement.homegrown,
      ...challengesOf(c),
    ];
    return _grant(got);
  }

  /// 縛りの実績のうち、このシーズンで果たしたもの(シーズンの終わりに見る)。
  static List<Achievement> challengesOf(Career c) {
    final h = c.history.last;
    final starters = c.me.order.take(5).toList();
    final age = starters.isEmpty ? 0.0 : starters.fold(0, (n, p) => n + p.age) / starters.length;
    final mine = [for (final s in c.playoffs) if (s.high == c.mine || s.low == c.mine) s];
    final lost = mine.fold(0, (n, s) => n + (s.high == c.mine ? s.lowWins : s.highWins));
    final n = c.history.length;
    // 立て直しの早さは、今の任期の年数で数える
    final stintYears = c.history.where((r) => r.season >= c.stintStart).length;
    return [
      if (h.champion && c.startRank >= 22 && stintYears <= 3) Achievement.quickRebuild,
      if (h.champion && n >= 3 && c.history[n - 2].champion && c.history[n - 3].champion) Achievement.threePeat,
      if (h.champion && starters.where((p) => c.draftedIds.contains(p.id)).length >= 3) Achievement.homegrownCore,
      if (h.champion && starters.length == 5 && age <= 25) Achievement.youngTitle,
      if (h.champion && starters.length == 5 && age >= 31) Achievement.veteranTitle,
      if (h.champion && c.me.payroll <= salaryCap) Achievement.underCap,
      if (h.champion && mine.isNotEmpty && lost == 0) Achievement.sweep,
      if (c.goals.isNotEmpty && c.goals.every((g) => g.met == true)) Achievement.allGoals,
      if (c.word >= 90) Achievement.wordKeeper,
    ];
  }

  /// 動きのたびに呼ぶ(トレード・ドラフトの順番)。
  List<Achievement> recordProgress(Career c) {
    syncCodex(c);
    return _grant([
        if (c.tradesDone >= 8) Achievement.dealer,
        if (c.word >= 90) Achievement.wordKeeper,
        if (c.phase == Phase.draft && c.order.isNotEmpty && c.picks[c.order.first].owner == c.mine) Achievement.lottery,
        if (c.me.roster.any((p) => c.draftedIds.contains(p.id) && p.ovr >= 80)) Achievement.homegrown,
      ]);
  }

  /// 任期を閉じるときに呼ぶ。
  List<Achievement> recordCareerEnd(Career c) {
    syncCodex(c);
    recordLegacy(c);
    careers++;
    if (c.titles > bestTitles) bestTitles = c.titles;
    return const [];
  }

  Map<String, dynamic> toJson() => {
        'done': [for (final a in done) a.name],
        'c': careers,
        't': titles,
        'bw': bestWins,
        'bt': bestTitles,
        'bl': bestLevel,
        'bp': bestFirst10,
        if (codex.isNotEmpty) 'cx': codex,
        if (tradeWins.isNotEmpty) 'tw': [for (final e in tradeWins.entries) [e.key, e.value]],
        if (legacy.isNotEmpty)
          'lg': [
            for (final e in legacy.entries)
              {
                's': e.key,
                't': [for (final x in e.value.tenures) x.toJson()],
                'l': [for (final x in e.value.legends) x.toJson()],
                'm': e.value.moments,
              },
          ],
      };

  static Profile fromJson(Map<String, dynamic> j) => Profile(
        done: {
          for (final n in (j['done'] as List? ?? const []))
            for (final a in Achievement.values)
              if (a.name == n) a,
        },
        careers: (j['c'] as int?) ?? 0,
        titles: (j['t'] as int?) ?? 0,
        bestWins: (j['bw'] as int?) ?? 0,
        bestTitles: (j['bt'] as int?) ?? 0,
        bestLevel: (j['bl'] as int?) ?? 0,
        bestFirst10: (j['bp'] as int?) ?? 0,
      )
        ..codex.addAll({for (final e in (j['cx'] as Map? ?? const {}).entries) '${e.key}': '${e.value}'})
        ..tradeWins.addAll({
          for (final x in (j['tw'] as List? ?? const []))
            if (x is List && x.length == 2) x[0] as int: x[1] as int,
        })
        ..legacy.addAll({
          for (final x in (j['lg'] as List? ?? const []))
            if (x is Map)
              x['s'] as int: (
                tenures: [for (final t in (x['t'] as List? ?? const [])) TenureCard.fromJson(Map<String, dynamic>.from(t as Map))],
                legends: [for (final t in (x['l'] as List? ?? const [])) LegendCard.fromJson(Map<String, dynamic>.from(t as Map))],
                moments: [for (final t in (x['m'] as List? ?? const [])) '$t'],
              ),
        });
}
