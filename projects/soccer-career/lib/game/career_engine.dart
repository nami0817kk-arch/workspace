// 名前（`_label`）は private だが、**`this._label` には書けない**
// ——Dart は名前付き引数を `_` で始められない。
// ignore_for_file: prefer_initializing_formals

import '../l10n/lang.dart';
import 'dart:math';

import '../models/agent.dart';
import '../models/attributes.dart';
import '../models/career.dart';
import '../models/club.dart';
import '../models/competition.dart';
import '../models/cup.dart';
import '../models/aptitude.dart';
import '../models/country.dart';
import '../models/entourage.dart';
import '../models/life.dart';
import '../models/nationality.dart';
import '../models/origin.dart';
import '../models/personality.dart';
import '../models/look.dart';
import '../models/physique.dart';
import '../models/player.dart';
import '../models/reputation.dart';
import '../models/season.dart';
import '../models/support.dart';
import '../models/training.dart';
import '../models/traits.dart';
import 'acquaintances.dart';
import 'club_legend.dart';
import 'rivalry.dart';
import 'career_engine_extras.dart';
import 'competitions.dart';
import 'eligibility.dart';
import 'person.dart';
import 'formulas.dart';
import 'market_memory.dart';
import '../models/comeback.dart';
import 'newsroom.dart';
import 'pyramid.dart';
import 'world.dart';

/// シーズン終了時に届くオファー。残留の契約更改もこの形で扱う。
class TransferOffer {
  const TransferOffer({
    required this.club,
    required this.reason,
    required this.salary,
    required this.role,
    required this.years,
    this.eligibility,
    this.isRenewal = false,
    this.negotiated = false,
    this.fee = 0,
    this.releaseClause,
    this.loan = false,
    this.buyOption,
    this.returning = false,
  });

  final Club club;
  final String reason;

  /// 提示年俸（万円）。
  final int salary;

  /// 起用の約束。
  final String role;

  /// 契約年数。
  final int years;

  /// 外国人枠と労働許可の判定。国内の移籍や契約更改なら null。
  final EligibilityReport? eligibility;

  /// 今のクラブとの契約更改なら true。
  final bool isRenewal;

  /// 上乗せ交渉を済ませた（もう要求できない）。
  final bool negotiated;

  /// クラブ間で動く移籍金（万円）。自分の懐には入らないが、
  /// 高く買われるほど期待も重くなる。
  final int fee;

  /// 新しい契約に付く違約金（万円）。
  final int? releaseClause;

  /// ローン（期限付き移籍）か。1シーズンで戻る。
  final bool loan;

  /// ローンに付いた買い取り option の金額。無ければ null。
  final int? buyOption;

  /// ローンから保有元へ戻る契約か。
  final bool returning;

  TransferOffer copyWith({int? salary, bool? negotiated}) => TransferOffer(
    club: club,
    reason: reason,
    salary: salary ?? this.salary,
    role: role,
    years: years,
    eligibility: eligibility,
    isRenewal: isRenewal,
    negotiated: negotiated ?? this.negotiated,
    fee: fee,
    releaseClause: releaseClause,
    loan: loan,
    buyOption: buyOption,
    returning: returning,
  );

  /// 画面に出す但し書き。
  String get terms {
    final parts = <String>[
      if (loan) tr('ローン（1年）', 'Loan (1 year)'),
      if (buyOption != null) tr('買い取りオプション ${_money(buyOption!)}', 'Option to buy ${_money(buyOption!)}'),
      if (fee > 0) tr('移籍金 ${_money(fee)}', 'Fee ${_money(fee)}'),
      if (releaseClause != null) tr('違約金 ${_money(releaseClause!)}', 'Release clause ${_money(releaseClause!)}'),
    ];
    return parts.join(tr(' ・ ', ' - '));
  }

  static String _money(int value) =>
      value >= 10000 ? tr('${(value / 10000).toStringAsFixed(1)}億円', 'JPY ${(value / 100).toStringAsFixed(1)}M') : tr('$value万円', 'JPY ${(value / 100).toStringAsFixed(1)}M');
}

/// 上乗せ要求の結果。
enum NegotiationResult {
  raised(Say('上乗せに成功', 'They came up to meet you')),
  refused(Say('据え置き', 'No change')),
  withdrawn(Say('オファー撤回', 'Offer withdrawn'));

  const NegotiationResult(Say label) : _label = label;

  final Say _label;

  String get label => _label.t;
}

/// シーズン終了時に、所属クラブがどう動くか。
enum ClubFate {
  stay(Say('残留', 'Staying')),
  promoted(Say('昇格', 'Promoted')),
  relegated(Say('降格', 'Relegated'));

  const ClubFate(Say label) : _label = label;

  final Say _label;

  String get label => _label.t;
}

/// キャリアの進行（シーズンの組み立て・結果の反映・移籍・引退）を受け持つ。
class CareerEngine {
  CareerEngine({Random? random})
    : _random = random ?? Random(),
      extras = CareerExtras(random: random);

  final Random _random;

  /// 代表招集と監督の目標。
  final CareerExtras extras;

  /// 大陸カップ・昇格プレーオフ・移籍の窓・登録メンバー。
  late final Competitions competitions = Competitions(random: _random);

  /// 性格・市場価値・評判・関係・お金。
  late final Person person = Person(random: _random);

  /// 新しいキャリアを始める。2部の下位クラブから、無名の選手として始まる。
  CareerState startCareer({
    required String name,
    required Position position,
    required int age,
    required Agent agent,
    String? countryId,
    Side side = Side.center,
    Physique? physique,
    PlayerLook? look,
    int? squadNumber,
    Map<AttributeKey, int> tweaks = const {},
    List<Trait>? traits,

    /// 殿堂ポイントで乗る伸びしろ。前の選手たちが残したもの。
    int potentialBonus = 0,

    /// 天才チケットで決めた才能。**選んだ数字ちょうどになる**
    /// （特性と殿堂の上乗せは足さない）。null ならこれまでどおり引く。
    int? talent,

    /// 今回狙うと宣言した挑戦。
    String? declaredChallenge,

    /// 始まりの物語。**選んだときだけ余分に乱数を引く**
    /// （null のときの並びを変えない）。
    Origin? origin,
  }) {
    final home = countryId == null
        ? World.randomHome(_random)
        : World.byId(countryId);
    // 2部から始める。1部しか無い国なら1部の下位から。
    //
    // 16〜17歳で始めた選手は育成年代の扱いで、一番下の部から。
    // 遠回りだが、その分だけ長く伸びる時間がある。
    // 単身海外なら、格の近い別の国で始める（労働許可の要らない国だけ）。
    var host = home;
    if (origin == Origin.abroad) {
      final near = [
        for (final c in World.countries)
          if (c.id != home.id &&
              c.permitRule.required == 0 &&
              (c.prestige - home.prestige).abs() <= 1)
            c,
      ];
      if (near.isNotEmpty) host = near[_random.nextInt(near.length)];
    }
    final tier = age <= Formulas.youthAge
        ? host.tiers
        : (host.tiers >= 2 ? 2 : 1);
    final league = World.buildLeague(host.id, tier);
    // 下位3クラブのどれかに所属。最初から強豪だと成り上がる余地がない。
    var club = league[league.length - 1 - _random.nextInt(3)];
    final strongest = league.reduce((a, b) => b.strength > a.strength ? b : a);
    if (origin == Origin.powerhouse) club = strongest;
    final attributes = _startingAttributes(position, age, tweaks: tweaks);
    final overall = attributes.overallFor(position);
    // そのポジションで意味を持つ特性からだけ引く。
    // 天才はポテンシャルに乗るので、ポテンシャルより先に引く。
    //
    // 選手作成画面は**先に引いて見せてから**ここへ渡す。渡されなければ
    // これまでどおりここで引く（テストとシミュレーションのため）。
    final rolled = traits ?? Trait.roll(_random, position: position);
    final player = Player(
      name: name,
      age: age,
      position: position,
      // 左右のある役割でなければ、指定されていても中央に倒す。
      side: position.hasSide ? side : Side.center,
      attributes: attributes,
      potential:
          (talent ??
                  rollPotential(overall) +
                      rolled.potentialBonus +
                      potentialBonus)
              .clamp(Formulas.potentialMin, Formulas.maxAttribute),
      nationality: _rollNationality(home),
      personality: Personality.roll(_random),
      physique: physique ?? Physique.roll(_random, position),
      look: look ?? PlayerLook.roll(_random),
      aptitude: Aptitude.initial(position),
      traits: rolled,
    );
    final started = CareerState(
      player: player,
      club: club,
      league: league,
      year: 2026,
      fixtures: _buildFixtures(league, club),
      results: [],
      table: _emptyTable(league),
      history: [],
      agent: agent,
      salary: salaryFor(
        overall: overall,
        tier: club.tier,
        prestige: host.prestige,
      ),
      contractYears: extras.rollContractYears(),
      countryId: host.id,
      objective: extras.objectiveFor(player: player, club: club),
      declaredChallenge: declaredChallenge,
      origin: origin,
      originClubId: origin == Origin.released ? strongest.id : '',
      squadNumber: squadNumber ?? squadNumberFor(position, _random),
      // 最初から練習している状態で始める。休養が既定だと、育成タブを
      // 開かない人は何も伸びないまま1年が過ぎる。
      menu: TrainingMenu.defaultFor(position),
      // 国内カップは毎年、順位に関係なく全クラブが出る。
      domesticCup: CupRun(kind: CupKind.domestic, round: CupRound.round32),
      nationalTeamId: home.id,
      manager: Manager.roll(_random),
      competitor: Teammate.roll(
        _random,
        kind: TeammateKind.rival,
        clubStrength: club.strength,
      ),
      partner: Teammate.roll(
        _random,
        kind: TeammateKind.partner,
        clubStrength: club.strength,
      ),
      mentor: Teammate.roll(
        _random,
        kind: TeammateKind.mentor,
        clubStrength: club.strength,
      ),
      // 同期のライバル。別のクラブで、同じ年に出てきた選手。
      rival: Rival.roll(
        _random,
        overall: overall,
        clubName: league[_random.nextInt(league.length)].name,
      ),
    );
    // 競争相手と相方は、**名簿の実在の人から**（2026-11-22）。
    // 乱数は上でこれまでどおり引いてある——並びを変えないため。
    final mates = Acquaintances.seat(
      club: club,
      year: started.year,
      position: position,
      overall: overall,
      known: const [],
      competitor: started.competitor!,
      partner: started.partner!,
      movedClub: true,
    );
    started
      ..competitor = mates.competitor
      ..partner = mates.partner
      ..rival = Rivalry.enroll(
        started.rival!,
        position: position,
        countryId: home.id,
        age: age,
        year: started.year,
        // 同期は一足先に1部のクラブへ。初めて当たるのは数年後になる
        // （自分を落としたクラブに残った相手だけは、同じリーグに居る）。
        league: origin == Origin.released
            ? league
            : World.buildLeague(host.id, 1),
        myClubId: club.id,
        clubId: started.originClubId,
      );
    _applyOrigin(started);
    return started;
  }

  /// 始まりの物語の、開始時の違い。能力には触らない。
  void _applyOrigin(CareerState s) {
    switch (s.origin) {
      case null:
      case Origin.powerhouse:
        break;
      case Origin.townStar:
        s.squadNumber = 10;
        s.reputation = s.reputation.copyWith(fame: Formulas.originFameLow);
      case Origin.released:
        s.relations = const Relations(manager: Formulas.originLowTrust);
      case Origin.abroad:
        s.reputation = s.reputation.copyWith(fame: Formulas.originFameMid);
        s.relations = const Relations(teammates: Formulas.originStranger);
      case Origin.comeback:
        s.rehabWatch = Formulas.originFragileMatches;
        s.partner = s.partner?.withSynergy(Formulas.originSynergy);
      case Origin.starChild:
        s.reputation = s.reputation.copyWith(fame: Formulas.originFameHigh);
    }
  }

  /// 国籍を決める。2割でルーツの国籍が付き、代表を選ぶ余地が生まれる。
  ///
  /// ホームグロウンは最初のクラブで育った扱いにする。母国の登録枠で有利になり、
  /// 「出てきたクラブ」という設定にもなる。
  Nationality _rollNationality(Country home) {
    String? roots;
    if (_random.nextDouble() < 0.2) {
      final others = World.countries.where((c) => c.id != home.id).toList();
      roots = others[_random.nextInt(others.length)].id;
    }
    return Nationality(
      primary: home.id,
      roots: roots,
      homegrownCountryId: home.id,
    );
  }

  /// ポテンシャル。今の総合力より必ず上で、上振れも下振れもある。
  ///
  /// **ここが「強い選手と弱い選手」の幅をほとんど決めている。**
  /// 実測（`test/spread_sim.dart`）で、引退までのピーク総合力は
  /// **だいたい「ポテンシャルの半分＋36」**に落ちる（上限が高い選手ほど
  /// 届かないため）。つまりピークの幅は、ポテンシャルの幅の半分になる。
  ///
  /// **以前は3つ引いて最大を取っていた。** 高いほうに寄るぶん、
  /// 0〜23 の幅が実質 10〜22 に潰れ、**ポテンシャルの幅（下位1割〜上位1割）が
  /// 12、ピークの幅が 6** しかなかった。開始の総合力の幅が4しかないので、
  /// **20年やっても全員が同じところに着く**。
  ///
  /// いまは 0〜17 を2つ足す（平均は 17 で以前と同じ、幅は倍）。
  /// **山型のまま裾を広げる**——一様にすると、凡庸も大器も同じ数だけ出て
  /// 「稀に凄いのが生まれる」という手触りが消える。
  int rollPotential(int overall) {
    final bonus = _random.nextInt(18) + _random.nextInt(18);
    return (overall + 8 + bonus).clamp(
      Formulas.potentialMin,
      Formulas.potentialMax,
    );
  }

  /// 年俸（万円）。総合力とリーグで決まる。
  static int salaryFor({
    required int overall,
    required int tier,
    int prestige = 3,
  }) {
    final base = pow(max(0, overall - 40), 2).toDouble();
    final tierFactor = tier == 1 ? 4.0 : 1.2;
    // 国の格で水準が変わる。同じ実力でも行き先で年俸が跳ねる。
    final countryFactor = 0.5 + prestige * 0.25;
    return max(120, (base * tierFactor * countryFactor / 10).round() * 10);
  }

  /// **今季の出来が、年俸をどれだけ動かすか。**
  ///
  /// 契約更改と移籍オファーの**両方がここを読む**。以前は更改だけが
  /// 出来を見ていて、移籍の話は `salaryFor` の素の値だった——
  /// 25歳以降に来た「上のクラブからの話」403件で、**残留の更改 9985万に対して
  /// 上のクラブは 8480万（−15%）**。上へ行くと損をするので誰も動かず、
  /// 移籍が 22歳の 53% から 25歳以降 1〜7% に落ちていた（`arc_sim`）。
  static double performanceFactor(SeasonStats stats) => stats.appearances == 0
      ? 0.85
      : (0.85 + (stats.averageRating - 6.0) * 0.25).clamp(0.7, 1.4);

  /// **今より強いクラブは、その差のぶん上乗せして払う。ただし主力として。**
  ///
  /// 強さの差1につき [Formulas.stepUpPayPerPoint]、上限 [Formulas.stepUpPayCap]。
  /// 格下や同格からの話には何も足さない（下がるわけでもない）。
  ///
  /// **上乗せは「自分が主力でいられる格」までで止める**
  /// （[overall] + [Formulas.stepUpStarterMargin]）。強いほど青天井に払う形に
  /// していたら、身の丈より上のクラブへ行って登録から外れる選手が増え、
  /// **無出場シーズンが 0.38 → 1.72 回/キャリア（4.5倍）**になった。
  /// 現実のクラブも、控えに主力の年俸は払わない。
  static double stepUpFactor(int fromStrength, int toStrength, int overall) {
    final paidUpTo = min(toStrength, overall + Formulas.stepUpStarterMargin);
    final premium =
        1 +
        ((paidUpTo - fromStrength) * Formulas.stepUpPayPerPoint).clamp(
          0.0,
          Formulas.stepUpPayCap,
        );
    // **控えとして呼ぶクラブは、控えの値段しか出さない。**
    // 主力の線で止めるだけでは、格上の国ほど基本給が高い（`salaryFor` の
    // 国の格）ぶんで額が勝ち、無出場シーズンが master の倍（0.38 → 0.84）残った。
    final bench = toStrength - overall > Formulas.benchOfferGap
        ? Formulas.benchOfferFactor
        : 1.0;
    return premium * bench;
  }

  /// ポジションごとの初期能力の基準値。
  ///
  /// 選手作成画面の割り振りもここを起点にする。数字を2か所に持つと、
  /// 画面に見せている基準と実際に配られる能力がずれる。
  static Map<AttributeKey, int> startingBaseFor(Position position) =>
      switch (position) {
        Position.gk => const {
          AttributeKey.pace: 40,
          AttributeKey.shooting: 20,
          AttributeKey.passing: 44,
          AttributeKey.dribbling: 28,
          AttributeKey.defending: 48,
          AttributeKey.physical: 54,
          AttributeKey.goalkeeping: 56,
        },
        Position.cb => const {
          AttributeKey.pace: 49,
          AttributeKey.shooting: 29,
          AttributeKey.passing: 46,
          AttributeKey.dribbling: 39,
          AttributeKey.defending: 58,
          AttributeKey.physical: 57,
        },
        Position.sb => const {
          AttributeKey.pace: 58,
          AttributeKey.shooting: 36,
          AttributeKey.passing: 52,
          AttributeKey.dribbling: 50,
          AttributeKey.defending: 54,
          AttributeKey.physical: 50,
        },
        Position.dm => const {
          AttributeKey.pace: 50,
          AttributeKey.shooting: 42,
          AttributeKey.passing: 58,
          AttributeKey.dribbling: 48,
          AttributeKey.defending: 58,
          AttributeKey.physical: 56,
        },
        Position.cm => const {
          AttributeKey.pace: 54,
          AttributeKey.shooting: 50,
          AttributeKey.passing: 60,
          AttributeKey.dribbling: 57,
          AttributeKey.defending: 50,
          AttributeKey.physical: 52,
        },
        Position.am => const {
          AttributeKey.pace: 54,
          AttributeKey.shooting: 54,
          AttributeKey.passing: 58,
          AttributeKey.dribbling: 58,
          AttributeKey.defending: 36,
          AttributeKey.physical: 44,
        },
        Position.wg => const {
          AttributeKey.pace: 62,
          AttributeKey.shooting: 52,
          AttributeKey.passing: 50,
          AttributeKey.dribbling: 60,
          AttributeKey.defending: 32,
          AttributeKey.physical: 46,
        },
        Position.st => const {
          AttributeKey.pace: 57,
          AttributeKey.shooting: 57,
          AttributeKey.passing: 45,
          AttributeKey.dribbling: 53,
          AttributeKey.defending: 29,
          AttributeKey.physical: 53,
        },
      };

  /// 初期能力。ポジションの主要能力を少し高くして、役割の違いを出す。
  /// 年齢が高いほど初期値は上がるが、その分ピークまでの時間は短い。
  ///
  /// [tweaks] は選手作成画面での割り振り。合計0で渡ってくるので、
  /// 平均の総合力は振らない場合と変わらない。
  Attributes _startingAttributes(
    Position position,
    int age, {
    Map<AttributeKey, int> tweaks = const {},
  }) {
    final ageBonus = (age - 17) * 2;
    final base = startingBaseFor(position);
    int roll(AttributeKey key) =>
        (base[key] ?? Formulas.defaultGoalkeeping) +
        ageBonus +
        (tweaks[key] ?? 0) +
        _random.nextInt(9) -
        4;
    return Attributes.scattered(
      random: _random,
      pace: roll(AttributeKey.pace),
      shooting: roll(AttributeKey.shooting),
      passing: roll(AttributeKey.passing),
      dribbling: roll(AttributeKey.dribbling),
      defending: roll(AttributeKey.defending),
      physical: roll(AttributeKey.physical),
      goalkeeping: position == Position.gk
          ? roll(AttributeKey.goalkeeping)
          : Formulas.defaultGoalkeeping,
    );
  }

  /// 対戦相手を並べる。同じ相手とホームとアウェイで2回ずつ当たる。
  ///
  /// 試合数は国とクラブ数で決まる。16クラブの国は30試合、20クラブなら38試合。
  List<String> _buildFixtures(List<Club> league, Club club) {
    final opponents = league.where((c) => c.id != club.id).map((c) => c.id);
    final fixtures = [...opponents, ...opponents]..shuffle(_random);
    return fixtures.take((league.length - 1) * 2).toList();
  }

  List<TableRow> _emptyTable(List<Club> league) => [
    for (final c in league) TableRow(clubId: c.id, clubName: c.name),
  ];

  /// 1試合ぶんの結果をキャリアに反映する。
  ///
  /// 自分の試合は確定した結果を使い、他クラブ同士の試合はその場で簡易に
  /// 決めて順位表に足す。順位表が自分の試合ぶんしか動かないと、
  /// リーグが生きている感じがしない。
  void applyResult(CareerState state, MatchResult result) {
    state.results.add(result);

    // 代表戦はリーグの順位表に影響しない。キャップだけ増える。
    if (result.international) {
      // 出場停止で見ていた試合は数えない（世界大会で起きる）。
      if (result.appearance.played) state.caps++;
      state.internationalGoals += result.goals;
      return;
    }
    // カップ戦も順位表には影響しない。勝ち上がりは `Cups` が持つ。
    if (result.cup != null) return;

    final opponent = state.opponentFor(result.matchday);
    _row(
      state,
      state.club.id,
    ).record(scored: result.scored, conceded: result.conceded);
    _row(
      state,
      opponent.id,
    ).record(scored: result.conceded, conceded: result.scored);

    _simulateOtherMatches(state, exclude: {state.club.id, opponent.id});
  }

  void _simulateOtherMatches(
    CareerState state, {
    required Set<String> exclude,
  }) {
    final others = state.league.where((c) => !exclude.contains(c.id)).toList()
      ..shuffle(_random);
    for (var i = 0; i + 1 < others.length; i += 2) {
      final a = others[i];
      final b = others[i + 1];
      final advantage = a.strength - b.strength;
      final goalsA = _goals(1.3 + advantage / 40);
      final goalsB = _goals(1.3 - advantage / 40);
      _row(state, a.id).record(scored: goalsA, conceded: goalsB);
      _row(state, b.id).record(scored: goalsB, conceded: goalsA);
    }
  }

  int _goals(double mean) {
    final m = mean.clamp(0.2, 4.0);
    var goals = 0;
    for (var i = 0; i < 6; i++) {
      if (_random.nextDouble() < m / 6) goals++;
    }
    return goals;
  }

  TableRow _row(CareerState state, String clubId) =>
      state.table.firstWhere((r) => r.clubId == clubId);

  /// 今シーズンの順位から、所属クラブの去就を決める。
  ClubFate fateOf(CareerState state) {
    final country = World.byId(state.club.countryId);
    final position = state.leaguePosition;
    final size = country.clubsInTier(state.club.tier);

    if (state.club.tier > 1 && position <= Formulas.promotionPlaces) {
      return ClubFate.promoted;
    }
    // 3〜6位はプレーオフ。勝てば昇格、負ければ残留。
    if (inPromotionPlayoff(state) &&
        // **同じ季なら何度聞いても同じ答え。** 引き直すと、画面に出した結果と
        // 実際の来季の部が食い違う。
        competitions.winsPromotionPlayoff(
          position,
          random: Random(
            Pyramid.seedOf(
              '${state.player.name}|${state.club.id}|${state.year}|'
              '${_row(state, state.club.id).goalsFor}',
            ),
          ),
        )) {
      return ClubFate.promoted;
    }
    // 降格は下から3クラブ。クラブ数が国ごとに違うので相対で決める。
    if (state.club.tier < country.tiers && position > size - 3) {
      return ClubFate.relegated;
    }
    return ClubFate.stay;
  }

  /// 昇格プレーオフに回ったか（3〜6位）。
  bool inPromotionPlayoff(CareerState state) {
    final country = World.byId(state.club.countryId);
    if (state.club.tier <= 1) return false;
    final position = state.leaguePosition;
    return position > Formulas.promotionPlaces &&
        position <= 6 &&
        country.tiers > 1;
  }

  /// 大陸カップに出られる順位か。
  bool inContinental(CareerState state) {
    final country = World.byId(state.club.countryId);
    // 前年に国内カップを獲っていれば、順位に関係なく出られる。
    final viaCup =
        state.history.isNotEmpty &&
        state.history.last.cupStage.qualifiesContinental &&
        state.history.last.clubName == state.club.name;
    if (viaCup) return true;
    return state.club.tier == 1 &&
        state.leaguePosition <= country.continentalSlots;
  }

  /// この年齢で引退を選べるか。
  bool canRetire(CareerState state) =>
      state.player.age >= Formulas.retirementOptionalAge;

  /// この年齢なら引退するしかない。
  bool mustRetire(CareerState state) =>
      state.player.age >= Formulas.retirementForcedAge;

  /// 昇降格後のクラブ（残留した場合の来季の所属）。
  Club nextClubIfStaying(CareerState state) =>
      nextPyramid(state).club(state.club.id) ?? state.club;

  /// 来季の世界。季末に届く話も、移った先のリーグも、ここから引く。
  Pyramid nextPyramid(CareerState state) => state.pyramid.after(
    state,
    up: switch (fateOf(state)) {
      ClubFate.promoted => 1,
      ClubFate.relegated => -1,
      ClubFate.stay => 0,
    },
  );

  /// 今のクラブとの契約更改。良いシーズンなら上がり、悪ければ下がる。
  ///
  /// ローンに出ている間は「保有元に戻る」契約がこの位置に来る。
  /// 残留の選択肢は常に1つ提示する（無いと、失敗した瞬間に無所属になる）。
  TransferOffer renewalOffer(CareerState state) {
    if (state.onLoan) {
      final parent =
          nextPyramid(state).club(state.parentClub!.id) ?? state.parentClub!;
      return TransferOffer(
        club: parent,
        reason: tr('ローンが明ける。${parent.name}に戻る。', 'The loan is up. You go back to ${parent.name}.'),
        salary: state.salary,
        role: _roleFor(state.player.overall, parent),
        years: max(1, state.contractYears),
        isRenewal: true,
        returning: true,
      );
    }
    final club = nextClubIfStaying(state);

    // 契約が残っているうちは、残留しても条件は動かない。1年減るだけ。
    //
    // 以前はここで毎年新しい契約年数を配っていたため、残留し続けると
    // 契約が永久に残り1年より短くならず、移籍の話が一度も来なかった
    // （100キャリアで平均0.13件）。契約は減るものとして扱う。
    if (state.contractYears > 1) {
      return TransferOffer(
        club: club,
        reason: tr('${club.name}との契約はあと${state.contractYears - 1}年ある。', 'You have ${state.contractYears - 1} year(s) left at ${club.name}.'),
        salary: state.salary,
        role: _roleFor(state.player.overall, club),
        years: state.contractYears - 1,
        isRenewal: true,
        releaseClause: state.releaseClause,
      );
    }

    final stats = state.seasonStats;
    final base = salaryFor(
      overall: state.player.overall,
      tier: club.tier,
      prestige: World.byId(club.countryId).prestige,
    );
    final performance = performanceFactor(stats);
    // 監督の目標を達成したかどうかも年俸に効く。
    final objectiveFactor = state.objective == null
        ? 1.0
        : (state.objective!.achieved(stats)
              ? Formulas.objectiveMetSalaryFactor
              : Formulas.objectiveMissedSalaryFactor);
    // 自分から口にした約束も年俸に効く。大きく出たぶんだけ振れる。
    // 信頼は監督が代われば白紙に戻るので、効き目の中心はこちらに置く。
    final promise = state.promise;
    final promiseFactor = promise == null
        ? 1.0
        : (promise.achievedBy(stats)
              ? promise.weight.salaryKept
              : promise.weight.salaryBroken);
    // 大陸カップに出たシーズンは評価が上がる。
    final continentalFactor = state.continentalStage.participated
        ? Formulas.continentalSalaryBonus
        : 1.0;
    // 実力に見合う額（base）を軸にする。前の年俸に倍率を掛け続けると、
    // 良いシーズンが続くだけで年俸が指数で伸びる（100シーズン回して
    // 平均11億円、最大200億円になっていた）。
    // 下げ幅も緩めて、1年の不調で半減しないようにする。
    final target =
        base *
        performance *
        objectiveFactor *
        promiseFactor *
        continentalFactor *
        // 監督に何を求めたか。出場を優先してくれと言えば条件は後回しになり、
        // 条件を上げたいと言えば提示そのものが上がる。
        state.directive.salaryFactor;
    // 約束は交渉の枠ごと動かす。上限・下限に丸めた後で掛けると、
    // 良いシーズンで上限に張り付いた瞬間に約束の効き目が消える
    // （実測で、果たしても破っても同じ 1350万円になっていた）。
    final salary = _round(
      target.clamp(
        max(base * 0.6, state.salary * 0.7) * promiseFactor,
        max(base * 1.8, state.salary * 1.1) * promiseFactor,
      ),
    );
    return TransferOffer(
      club: club,
      // **残れば部が変わることを、更改の文に出す。**
      // 実測で、移籍を選び続けるキャリアは昇格を一度も経験しない（5%）。
      // 上がる/落ちるクラブに残る意味は、ここでしか伝わらない。
      reason: switch (fateOf(state)) {
        ClubFate.promoted => tr('${club.name}が契約更改を提示した。来季は${club.tier}部で戦う。', '${club.name} have offered new terms. Next season is in tier ${club.tier}.'),
        ClubFate.relegated => tr('${club.name}が契約更改を提示した。来季は${club.tier}部に落ちる。', '${club.name} have offered new terms. Next season drops to tier ${club.tier}.'),
        ClubFate.stay => tr('${club.name}が契約更改を提示した。', '${club.name} have offered new terms.'),
      },
      salary: salary,
      role: _roleFor(state.player.overall, club),
      years: extras.rollContractYears(),
      isRenewal: true,
      releaseClause: releaseClauseFor(state.reputation.marketValue),
    );
  }

  /// 名指しのクラブからの話。分かれ道をやり直すときに、断った話を作り直す。
  /// 額は [_marketOffers] と同じ式。クラブが見つからなければ null。
  TransferOffer? offerFrom(CareerState state, String clubId) {
    final club = nextPyramid(state).club(clubId);
    if (club == null) return null;
    return TransferOffer(
      club: club,
      reason: tr('あの時の${club.name}の話。', 'The ${club.name} offer from back then.'),
      salary: _marketSalary(state, club, MarketMemory.of(
        state,
        relegatedNow: fateOf(state) == ClubFate.relegated,
      )),
      role: _roleFor(state.player.overall, club),
      years: extras.rollContractYears(),
      fee: _marketFee(state),
      releaseClause: releaseClauseFor(state.reputation.marketValue),
    );
  }

  /// 移籍金は値札そのもの。契約が短いほど安く買われる。
  int _marketFee(CareerState state) => _round(
    state.reputation.marketValue * (0.7 + state.contractYears * 0.2),
  );

  /// **買う側も今季の出来を見て払い、上のクラブほど上乗せする。**
  /// 素の値だけで出していた頃は、残留の更改に 15% 負けていた。
  int _marketSalary(CareerState state, Club club, MarketMemory memory) => _round(
    salaryFor(
          overall: state.player.overall,
          tier: club.tier,
          prestige: World.byId(club.countryId).prestige,
        ) *
        performanceFactor(state.seasonStats) *
        stepUpFactor(state.club.strength, club.strength, state.player.overall) *
        (1 + state.agent.negotiation * 0.03) *
        memory.salaryFactor,
  );

  /// 契約に付く違約金。今の値札から決まる。
  ///
  /// 年俸を基準にしていた頃は、年俸の8倍＝市場価値の10倍以上になり、
  /// どれだけ伸びても一度も発動しなかった。値札の2.5倍なら、
  /// 伸びた選手は数年で追い越す。
  int releaseClauseFor(int marketValue) => _round(max(400, marketValue * 4));

  /// 違約金を超える評価になったか。ここを超えると契約が残っていても話が動く。
  bool clauseTriggered(CareerState state) {
    final clause = state.releaseClause;
    if (clause == null) return false;
    return state.reputation.marketValue >= clause;
  }

  /// シーズン終了時の移籍オファー。
  ///
  /// 良いシーズンを送るほど、強いクラブから声がかかる。代理人の人脈で
  /// 上限が伸びる。何もしなくても残留できるので、常に選択肢として提示する。
  List<TransferOffer> offersFor(CareerState state) {
    // ローン中は、買い取りの話が出るかどうかだけ。戻る契約は renewalOffer 側。
    if (state.onLoan) return _buyOutOffers(state);

    final offers = <TransferOffer>[];
    // 構想外から戻る道を決めていれば、その道の話が必ず来る（2026-12-04）。
    offers.addAll(_comebackOffers(state));
    // 出番の無い若手には、試合に出るためのローンの話が来る。
    // 期限付きの道を選んでいれば、上で必ず1件来ているので重ねない。
    if (!(state.frozenOut && state.comeback == Comeback.loan)) {
      offers.addAll(_loanOffers(state));
    }

    final clause = clauseTriggered(state);
    // **使われていない選手は、契約が残っていても話が動く。** 登録外か構想外なら
    // クラブの側に売る理由がある。閉じたままだと、昇格で強さが +6 された
    // クラブで登録から外れ、契約が切れるまで2年間まるごと無出場になっていた
    // （`world_sim` で無出場シーズンの 8割がこれ）。
    // 役割の打診を断った季も、クラブの側に売る理由がある（2026-12-04）。
    final unused =
        !state.squadStatus.canPlay ||
        state.frozenOut ||
        state.declinedRoleYear == state.year;
    final stats = state.seasonStats;
    // **契約が残っている間は、行き先が「上のクラブ」に狭まる。**
    // 動けないのではなく、移籍金を積む理由のある相手しか来ない。
    if (state.contractYears > 1 && !clause && !unused) {
      if (stats.appearances < Formulas.transferOfferAppearances) return offers;
      if (stats.averageRating < Formulas.transferUnderContractRating) {
        return offers;
      }
      // 契約を破って獲りに来るのは1クラブだけ。しかも一段上に限る。
      // 市場を丸ごと開けると、誰もが最短で強豪へ上がってしまう
      // （試したらリーグ優勝が1割増え、無出場シーズンが0.31→0.51になった）。
      final up =
          _marketOffers(state)
              .where(
                (o) =>
                    o.club.strength >=
                    state.club.strength + Formulas.transferUnderContractStep,
              )
              .toList()
            ..sort((a, b) => a.club.strength.compareTo(b.club.strength));
      return [...offers, ...up.take(1)];
    }

    // クラブの器を超えている選手は、評価点が平凡でも見られている。
    final outgrown =
        stats.appearances >= Formulas.transferOfferAppearances &&
        state.player.overall - state.club.strength >=
            Formulas.transferOutgrownGap;
    if (!clause && !unused && !outgrown) {
      if (stats.appearances < Formulas.transferOfferAppearances) return offers;
      if (stats.averageRating < Formulas.transferOfferRating) return offers;
    }
    return [...offers, ..._marketOffers(state)];
  }

  /// **構想外から戻る道の話**（2026-12-04、1.3.0 の B）。
  ///
  /// 冬の移籍はまだ無いので、話がまとまるのは季末。構想外のまま季を
  /// 終えたときだけ出す（残って戻り切った選手には要らない）。
  List<TransferOffer> _comebackOffers(CareerState state) {
    final path = state.comeback;
    if (path == null || !state.frozenOut || path == Comeback.stay) {
      return const [];
    }
    final country = World.byId(state.club.countryId);
    final overall = state.player.overall;
    final world = nextPyramid(state);
    // 自分より下の、主力でいられるクラブ。今の国の1部か2部から探す。
    final below = [
      for (var tier = state.club.tier; tier <= min(country.tiers, state.club.tier + 1); tier++)
        ...world.league(country.id, tier).where(
          (c) =>
              c.id != state.club.id &&
              c.strength <= overall - 3 &&
              c.strength >= overall - 14,
        ),
    ]..sort((a, b) => b.strength.compareTo(a.strength));
    if (below.isEmpty) return const [];
    final club = below.first;
    if (path == Comeback.loan) {
      return [
        TransferOffer(
          club: club,
          reason: tr(
            '代理人が期限付きの行き先を見つけてきた。${club.name}は毎試合使うと言っている。',
            'Your agent found a loan. ${club.name} say you will play every week.',
          ),
          salary: _round(state.salary * 0.85),
          role: tr('主力として使う', 'Used as a first choice'),
          years: 1,
          loan: true,
          // 結果を出せば、そのまま買い取られる道も残す。
          buyOption: _round(max(state.reputation.marketValue * 1.1, 300)),
        ),
      ];
    }
    final salary = _round(
      salaryFor(
            overall: overall,
            tier: club.tier,
            prestige: country.prestige,
          ) *
          Formulas.comebackDropSalary,
    );
    final eligibility = Eligibility.report(
      nationality: state.player.nationality,
      club: club,
      origin: country,
      caps: state.caps,
      professionalYears: state.professionalYears,
      marketValue: state.reputation.marketValue,
      continentalExperience: state.continentalExperience,
      year: state.year,
      known: state.known,
    );
    if (!eligibility.canJoin) return const [];
    return [
      TransferOffer(
        club: club,
        reason: tr(
          '${club.name}の監督が、構想外のあなたを欲しがっている。最初から使うつもりだ。',
          'The ${club.name} manager wants you, plans and all. You would start from day one.',
        ),
        salary: salary,
        role: _roleFor(overall, club),
        years: extras.rollContractYears(),
        eligibility: eligibility,
        fee: _round(state.reputation.marketValue * 0.5),
        releaseClause: releaseClauseFor(state.reputation.marketValue),
      ),
    ];
  }

  /// ローン先が買い取りに動くか。
  ///
  /// 買い取りオプションが付いていて、そのシーズンに結果を出したときだけ。
  /// 出せなければ、黙って保有元に戻ることになる。
  List<TransferOffer> _buyOutOffers(CareerState state) {
    final option = state.loanBuyOption;
    if (option == null) return const [];
    final stats = state.seasonStats;
    if (stats.appearances < 15 || stats.averageRating < 6.6) return const [];

    final salary = _round(state.salary * 1.15);
    return [
      TransferOffer(
        club: state.club,
        reason: tr('${state.club.name}が買い取りオプションを行使する構えを見せている。', '${state.club.name} look ready to trigger the option to buy.'),
        salary: salary,
        role: _roleFor(state.player.overall, state.club),
        years: extras.rollContractYears(),
        fee: option,
        releaseClause: releaseClauseFor(state.reputation.marketValue),
      ),
    ];
  }

  /// 出番の無い若手に届くローンの話。
  ///
  /// 登録から外れている、力が足りない、出場が少ない。どれかに当てはまる
  /// 若手だけに来る。移籍と違って成績は問わない。出られないことが理由だから。
  List<TransferOffer> _loanOffers(CareerState state) {
    // 若手だけ。ただし登録外・構想外は歳に関係なく出る（出る場所を探す動機は同じ）。
    final unused = !state.squadStatus.canPlay || state.frozenOut;
    if (state.player.age > Formulas.loanMaxAge && !unused) return const [];
    // 先発で見る。途中出場だけを積み重ねている選手こそ、
    // 「出られる場所」を探す動機がある。
    final starts = state.leagueResults
        .where((r) => r.appearance == Appearance.start)
        .length;
    final stuck =
        !state.squadStatus.canPlay ||
        state.player.overall - state.club.strength < -6 ||
        starts < Formulas.loanStartsThreshold;
    if (!stuck) return const [];

    final country = World.byId(state.club.countryId);
    final tier = min(country.tiers, state.club.tier + 1);
    final clubs =
        nextPyramid(state)
            .league(country.id, tier)
            .where((c) => c.id != state.club.id)
            .toList()
          ..sort((a, b) => b.strength.compareTo(a.strength));
    if (clubs.isEmpty) return const [];

    final club = clubs[_random.nextInt(min(4, clubs.length))];
    // 買い取りオプションは半々。付いていると、出れば道が開ける。
    final option = _random.nextBool()
        ? _round(max(state.reputation.marketValue * 1.2, 300))
        : null;
    return [
      TransferOffer(
        club: club,
        reason: tr('${club.name}が期限付きでの獲得を打診してきた。試合に出られる。', '${club.name} have asked to take you on loan. You would play.'),
        salary: _round(state.salary * 0.85),
        role: tr('主力として使う', 'Used as a first choice'),
        years: 1,
        loan: true,
        buyOption: option,
      ),
    ];
  }

  /// 移籍市場から届くオファー。
  List<TransferOffer> _marketOffers(CareerState state) {
    // **名前が届く先を広げる。** 総合力と代理人だけで決めていたので、
    // 代表でも大陸カップでも「華がある」でも、行ける先は1つも増えなかった。
    // **市場は悪い季を覚えている**（2026-12-04）。構想外・無出場・降格・
    // 低い評価の季が残っているあいだ、声がかかる先が下がり、年俸も低く出る。
    final memory = MarketMemory.of(
      state,
      relegatedNow: fateOf(state) == ClubFate.relegated,
    );
    final reach =
        (state.player.overall * Formulas.transferReachFactor +
                state.reputation.fame * Formulas.fameReach)
            .round() +
        state.agent.reach -
        memory.reachPenalty;
    final origin = World.byId(state.club.countryId);
    final candidates = <TransferOffer>[];
    final fee = _marketFee(state);

    final world = nextPyramid(state);
    // 声がかかる国。今の国と、代理人の人脈で届く範囲の国。
    for (final country in reachableCountries(state)) {
      for (final tier in [1, 2]) {
        if (tier > country.tiers) continue;
        // 手の届く範囲の中から、格の近いクラブを選ぶ。
        //
        // 常に「届く中で一番強いクラブ」を出していた頃は、誰もが最短で
        // 強豪に行き着き、キャリアで平均2回リーグ優勝していた。
        // 大きく格下のクラブは声をかけてこないので、下も切る。
        // 監督に伝えた方針で、声がかかる範囲そのものが動く。
        // 出場機会が欲しいと言えば身の丈まで、勝ちたいと言えば格下は来ない。
        final cap = state.directive.reachCap;
        final floor = state.directive.reachFloor;
        final reached = reach + state.directive.reachBonus;
        final upper = cap == null
            ? reached
            : min(reached, state.player.overall + cap);
        final lower = state.player.overall + (floor ?? -14);
        final clubs =
            world
                .league(country.id, tier)
                .where(
                  (c) =>
                      c.id != state.club.id &&
                      c.strength <= upper &&
                      c.strength >= lower,
                )
                .toList()
              ..sort((a, b) => b.strength.compareTo(a.strength));
        if (clubs.isEmpty) continue;
        final club = clubs[_random.nextInt(min(4, clubs.length))];

        final eligibility = Eligibility.report(
          nationality: state.player.nationality,
          club: club,
          origin: origin,
          caps: state.caps,
          professionalYears: state.professionalYears,
          marketValue: state.reputation.marketValue,
          continentalExperience: state.continentalExperience,
          year: state.year,
          known: state.known,
        );
        // 枠が空いていない、または許可が下りない移籍は成立しない。
        if (!eligibility.canJoin) continue;

        final salary = _marketSalary(state, club, memory);
        candidates.add(
          TransferOffer(
            club: club,
            reason: country.id == state.club.countryId
                ? (tier == 1
                      ? tr('1部の${club.name}が、昨季の活躍を評価して獲得に動いた。', '${club.name} of the top flight have moved for you on the back of last season.')
                      : tr('${club.name}が、主力としての起用を約束している。', '${club.name} promise to use you as a first choice.'))
                : tr('${country.name}の${club.name}から国外移籍の打診が届いた。', 'An approach from ${club.name} in ${country.name}.'),
            salary: salary,
            role: _roleFor(state.player.overall, club),
            years: extras.rollContractYears(),
            eligibility: eligibility,
            fee: fee,
            releaseClause: releaseClauseFor(state.reputation.marketValue),
          ),
        );
      }
    }

    // 晩年になると、古巣が最後の1年を過ごさないかと声をかけてくる。
    // 条件は良くないが、始まった場所で終われる。
    // 条件では選ばれない特別な話は、別に持っておく。年俸順に切ると
    // 「古巣からの薄給の誘い」が必ず消えてしまう。
    final special = <TransferOffer>[];
    // **古巣は ID で覚える。** 名前は言語で変わるので、名前で探すと
    // 言語を切り替えた人の履歴に当たらない（当たらないと、黙って
    // 別のクラブからの話になっていた）。ID を持たせる前の保存データは
    // 空なので、そのときは名前で探す。
    final former = [
      for (final h in state.history)
        if (h.clubId.isNotEmpty
            ? h.clubId != state.club.id
            : h.clubName != state.club.name)
          h,
    ];
    if (state.player.age >= Formulas.lastDanceAge &&
        former.isNotEmpty &&
        _random.nextDouble() < 0.4) {
      // 一番深く関わったクラブを先に見る（2.0）。無ければ始まりのクラブ。
      final home = ClubLegend.home(state)?.clubId;
      final record =
          former.where((h) => h.clubId == home).firstOrNull ?? former.first;
      final club =
          world.club(record.clubId) ??
          [
            for (var t = 1; t <= World.byId(record.countryId).tiers; t++)
              ...world.league(record.countryId, t),
          ].firstWhere(
            (c) => c.name == record.clubName,
            orElse: () => world.league(record.countryId, 2).last,
          );
      final name = club.name;
      special.add(
        TransferOffer(
          club: club,
          reason: tr('古巣の$nameが、最後の1年をここで過ごさないかと言っている。', 'Your old club $name are asking you to spend your last year there.'),
          salary: _round(state.salary * 0.7),
          role: tr('経験を買われての加入', 'Signed for your experience'),
          years: 1,
        ),
      );
    }

    // 30歳を過ぎた頃、同期の居るクラブから話が来る（2.0）。
    final mate = state.rival;
    final mateClub =
        mate == null ||
            mate.retired ||
            state.player.age < Formulas.rivalOfferFrom ||
            state.player.age > Formulas.rivalOfferUntil ||
            mate.clubId == state.club.id ||
            candidates.any((c) => c.club.id == mate.clubId)
        ? null
        : world.club(mate.clubId);
    if (mateClub != null &&
        mateClub.strength - state.player.overall <= Formulas.rivalOfferGap) {
      final eligibility = Eligibility.report(
        nationality: state.player.nationality,
        club: mateClub,
        origin: origin,
        caps: state.caps,
        professionalYears: state.professionalYears,
        marketValue: state.reputation.marketValue,
        continentalExperience: state.continentalExperience,
        year: state.year,
        known: state.known,
      );
      if (eligibility.canJoin) {
        special.add(
          TransferOffer(
            club: mateClub,
            reason: tr(
              '同期の${mate!.name}が居る${mateClub.name}から。'
                  '「同じユニフォームを着るなら、今しかない」。',
              'From ${mateClub.name}, where your old rival ${mate.name} plays. If the two of you are ever going to wear the same shirt, it is now.',
            ),
            salary: _round(
              salaryFor(
                    overall: state.player.overall,
                    tier: mateClub.tier,
                    prestige: World.byId(mateClub.countryId).prestige,
                  ) *
                  performanceFactor(state.seasonStats) *
                  memory.salaryFactor,
            ),
            role: _roleFor(state.player.overall, mateClub),
            years: 2,
            eligibility: eligibility,
            fee: fee,
            releaseClause: releaseClauseFor(state.reputation.marketValue),
          ),
        );
      }
    }

    // 恩師が別のクラブで待っていることがある。条件は良く、起用も約束される。
    final mentorName = state.mentorManager;
    if (mentorName != null &&
        candidates.isNotEmpty &&
        _random.nextDouble() < 0.3) {
      final base = candidates.first;
      special.add(
        TransferOffer(
          club: base.club,
          reason:
              tr('${base.club.name}の監督に就任した恩師・$mentorNameが、'
              'あなたを呼んでいる。', '$mentorName, the mentor who has taken over at ${base.club.name}, wants you.'),
          salary: _round(base.salary * 1.15),
          role: tr('絶対的な主力', 'Guaranteed starter'),
          years: base.years,
          eligibility: base.eligibility,
          fee: base.fee,
          releaseClause: base.releaseClause,
        ),
      );
    }

    // 良い条件の順に3件まで。並べすぎると選ぶのが作業になる。
    candidates.sort((a, b) => b.salary.compareTo(a.salary));
    return [...candidates.take(3), ...special];
  }

  /// 声がかかる国を決める。
  ///
  /// 今の国は常に対象。国外は「自分の格」と「代理人の人脈」で決まり、
  /// いきなり最上位リーグから声はかからない。
  List<Country> reachableCountries(CareerState state) {
    final here = World.byId(state.club.countryId);
    // 上の国へ行くには、実力に加えて「名前が知られていること」が要る。
    //
    // 以前は総合力55から1段ずつ届いたので、普通に育てた選手の半数以上が
    // 最上位の国の1部に流れ着いていた。代表歴を条件に足して、
    // 格上の国は一段ハードルを上げる。
    final reachPrestige =
        ((state.player.overall - 66) ~/ 7 +
                state.agent.reach ~/ 4 +
                (state.caps >= 10 ? 1 : 0))
            .clamp(0, 1);
    // **最上位の国は、名前で入る。** 総合力だけで一段ずつ上がれると、
    // クラブを持ち上げて昇格し、上のクラブに払われて（2026-09-22/23）、
    // 83% が格5の国の1部に着いていた。最上位の国のクラブが声をかけるのは、
    // 代表で積み上げた選手か、名前が国の外まで届いている選手だけにする。
    final top = World.countries.map((c) => c.prestige).reduce(max);
    final known =
        state.caps >= Formulas.eliteCaps ||
        state.reputation.fame >= Formulas.eliteFame;
    return [
      here,
      ...World.countries.where(
        (c) =>
            c.id != here.id &&
            c.prestige <= here.prestige + reachPrestige &&
            (c.prestige < top || here.prestige >= top || known),
      ),
    ];
  }

  /// **同じクラブに居続けた季数（今季を含む）。**
  ///
  /// 別に持たずに履歴から数える。項目を足すと古い保存データで 0 に戻り、
  /// 続きから遊ぶ人の在籍年数だけが消える。
  static int seasonsAtClub(CareerState state) {
    var seasons = 1;
    for (var i = state.history.length - 1; i >= 0; i--) {
      if (state.history[i].clubName != state.club.name) break;
      seasons++;
    }
    return seasons;
  }

  /// 起用の見込み。クラブの強さと自分の力の差で決まる。
  String _roleFor(int overall, Club club) => roleFor(overall, club);

  /// **起用の約束。** クラブの強さと総合力の差で決まる。
  ///
  /// 実測（`test/promise_role_sim.dart`、24歳以上の1538季）では、
  /// この言葉どおりに出場が並ぶ:
  ///
  /// | 約束 | 出場/38 | 先発 | 無出場の季 |
  /// |---|---|---|---|
  /// | 絶対的な主力 | 32.5 | 28.5 | 0.0% |
  /// | 主力 | 29.9 | 25.4 | 0.0% |
  /// | ローテーション | 28.4 | 23.7 | **4.8%** |
  ///
  /// **差が出るのは先発と、1季を棒に振る危険のほう**（出場数は 4 しか
  /// 違わない）。言葉だけだと「ローテーション」がその危険を含むことが
  /// 読めないので、`roleNoteFor` で添える。
  static String roleFor(int overall, Club club) {
    final gap = overall - club.strength;
    if (gap >= 5) return tr('絶対的な主力', 'Guaranteed starter');
    if (gap >= -3) return tr('主力', 'First choice');
    if (gap >= -10) return tr('ローテーション', 'Rotation');
    return tr('控え', 'Back-up');
  }

  /// その約束が、実際に何を意味するか。オファーを選ぶ材料。
  static String roleNoteFor(int overall, Club club) {
    final gap = overall - club.strength;
    if (gap >= 5) return tr('ほぼ全試合に先発できる', 'You will start almost every match');
    if (gap >= -3) return tr('先発が基本。外れる試合もある', 'A starter most weeks, left out now and then');
    if (gap >= -10) return tr('先発と控えを行き来する。出られない季もありうる', 'In and out of the side. Some seasons you may not play');
    return tr('出番を勝ち取るところから', 'Starting from the back of the queue');
  }

  /// 上乗せを要求する。
  ///
  /// 通るかは代理人の交渉力と今季の成績で決まる。失敗すると、
  /// 相手が引くこともある。強気の代理人は高く取ってくるが、その分手数料も高い。
  (NegotiationResult, TransferOffer?) negotiate(
    CareerState state,
    TransferOffer offer,
  ) {
    if (offer.negotiated) return (NegotiationResult.refused, offer);

    final stats = state.seasonStats;
    final performance = stats.appearances == 0
        ? -0.1
        : (stats.averageRating - 6.8) * 0.3;
    // 気性が荒いほど強気に出られる。代理人の腕とは別の要素。
    final chance =
        (Formulas.negotiationBase +
                state.agent.negotiation * Formulas.negotiationPerSkill +
                performance +
                // 監督に「条件を上げたい」と伝えてあるか。
                state.directive.negotiationBonus +
                state.player.personality.negotiationModifier)
            .clamp(0.05, 0.9);

    if (_random.nextDouble() < chance) {
      return (
        NegotiationResult.raised,
        offer.copyWith(
          salary: _round(offer.salary * Formulas.negotiationRaise),
          negotiated: true,
        ),
      );
    }
    // 契約更改は撤回されない（クラブに残る権利は消えない）。
    if (!offer.isRenewal &&
        _random.nextDouble() < Formulas.withdrawChanceOnFail) {
      return (NegotiationResult.withdrawn, null);
    }
    return (NegotiationResult.refused, offer.copyWith(negotiated: true));
  }

  /// 代理人に売り込ませる。
  ///
  /// 待っていても声がかからない選手のための道。前金を払って動いてもらい、
  /// 人脈と交渉力で決まる確率で話を取ってくる。空振りなら金だけが減る。
  /// 失敗しうるからこそ、雇う代理人の選択に意味が出る。
  (bool, List<TransferOffer>) solicitOffers(CareerState state) {
    final cost = solicitCostFor(state);
    if (state.finances.savings < cost) return (false, const []);

    state.finances = state.finances.spend(cost);
    final chance =
        (0.15 +
                state.agent.reach * 0.04 +
                state.agent.negotiation * 0.05 +
                (state.seasonStats.averageRating - 6.4) * 0.1)
            .clamp(0.05, 0.85);
    if (_random.nextDouble() >= chance) return (false, const []);

    // 売り込みで取れるのは、待っていれば来た話より1段落ちる条件。
    final found = _marketOffers(state)
        .map((o) => o.copyWith(salary: _round(o.salary * 0.92)))
        .take(2)
        .toList();
    return (found.isNotEmpty, found);
  }

  /// 売り込みの前金（万円）。
  int solicitCostFor(CareerState state) => max(100, _round(state.salary * 0.1));

  /// 代理人の手取り差し引き後の年俸。
  int takeHome(CareerState state, int salary) =>
      _round(salary * (1 - state.agent.feePercent / 100));

  int _round(num value) => (value / 10).round() * 10;

  /// 次のシーズンへ進む。受けたオファーのクラブと年俸で始める。
  CareerState advanceSeason(
    CareerState state, {
    required TransferOffer accepted,
    Offseason offseason = Offseason.sharpen,

    /// 受けた契約を出来高払いにするか。年俸が減る代わりに、
    /// 監督の目標の達成で戻ってくる。
    bool incentive = false,
  }) {
    final record = SeasonRecord(
      year: state.year,
      clubName: state.club.name,
      clubId: state.club.id,
      tier: state.club.tier,
      leaguePosition: state.leaguePosition,
      stats: state.seasonStats,
      salary: state.salary,
      caps: state.seasonCaps,
      objectiveMet: state.objective?.achieved(state.seasonStats) ?? false,
      countryId: state.club.countryId,
      continentalStage: state.continentalStage,
      cupStage: state.cupStage,
      worldCupStage: state.worldCupStage,
      onLoan: state.onLoan,
      overall: state.player.overall,
      promiseLabel: state.promise?.label,
      promiseKept: state.promiseKept ?? false,
      // 市場が覚える悪い季（2026-12-04）。
      frozenOut: state.frozenOut,
      relegated: fateOf(state) == ClubFate.relegated,
      cleanSheets: ClubLegend.cleanSheetsOf(state),
    );

    // 来季の世界。話が来てから入るまでに、行き先の部がずれない。
    final pyramid = nextPyramid(state);
    final resolved = pyramid.club(accepted.club.id) ?? accepted.club;
    final league = _leagueContaining(resolved, pyramid);
    // 同じ国に5年いると帰化できる。外国人枠から外れ、行ける先が広がる。
    final yearsHere =
        1 +
        state.history.where((h) => h.countryId == state.club.countryId).length;
    var nationality = state.player.nationality;
    if (yearsHere >= 5 && !nationality.has(state.club.countryId)) {
      nationality = nationality.naturalize(state.club.countryId);
    }

    // オフの肉体改造。体重が動き、筋力と機動力が入れ替わる。
    var nextPlayer = state.player.copyWith(
      age: state.player.age + 1,
      condition: Formulas.conditionMax,
      nationality: nationality,
      personality: person.evolve(state),
      physique: state.player.physique.afterOffseason(offseason.body),
      attributes: _afterOffseason(state.player.attributes, offseason.body),
    );
    // 限界突破。頭打ちのまま腐らせない代わりに、条件は厳しくしてある。
    var development = state.development;
    if (breaksThrough(state)) {
      nextPlayer = Player.rebuild(
        nextPlayer,
        attributes: nextPlayer.attributes,
        potential: nextPlayer.potential + Formulas.breakthroughGain,
      );
      development = development.copyWith(
        breakthroughs: development.breakthroughs + 1,
      );
    }
    final stayed = accepted.club.name == state.club.name;

    // ローンの扱い。保有元はローンの間だけ持ち、戻るか買われるかで消える。
    final parentClub = accepted.loan ? (state.parentClub ?? state.club) : null;
    final releaseClause = accepted.returning
        ? state.releaseClause
        : accepted.releaseClause;

    // 称号・知名度・関係・お金は、シーズンを終えた時点で確定させる。
    final promoted = fateOf(state) == ClubFate.promoted;
    var reputation = state.reputation;
    for (final award in person.awardsFor(state, promoted: promoted)) {
      reputation = reputation.earn(award);
    }
    reputation = reputation.copyWith(
      fame: person.fameFor(state),
      marketValue: person.marketValueFor(state),
    );
    var finances = state.finances.afterSeason(
      salary: state.salary,
      agentFeePercent: state.agent.feePercent,
      staffCost: state.staff.costPerSeason,
      extraLivingRate: state.habits.livingCostExtra,
      appearances: state.seasonStats.appearances,
    );
    // **出来高払いの清算。** 今季削られていたぶんが、目標の達成数で戻る。
    if (state.incentiveCut > 0) {
      final count = state.objective?.achievedCount(state.seasonStats) ?? 0;
      final pay = Formulas.incentivePay(state.incentiveCut, count);
      if (pay > 0) {
        finances = Finances(
          savings: finances.savings + pay,
          lifestyle: finances.lifestyle,
        );
      }
    }
    // 払えない専属は契約を切る。金の裏付けの無い環境は続かない。
    final staff = finances.savings < 0 ? const StaffTeam() : state.staff;
    var relations = person.updateRelations(state);
    // 高く買われた選手には、それだけの期待が乗る。信頼は最初から厚い。
    if (accepted.fee >= state.reputation.marketValue * 1.3 &&
        accepted.fee > 0) {
      relations = relations.bump(manager: 8);
    }

    // 監督。飛べば戦術が変わり、信頼は白紙に戻る。
    // 信頼の厚かった監督は「恩師」として覚えておく。
    var manager = state.manager ?? Manager.roll(_random);
    var mentorManager = state.mentorManager;
    final movedClub = resolved.name != state.club.name;
    if (movedClub || managerLeaves(state)) {
      if (state.relations.manager >= 75) mentorManager = manager.name;
      manager = Manager.roll(_random);
      // **来た経緯で、新しい監督の信頼が変わる**（2026-12-04）。
      // 構想外・登録外のまま逃げるように来た選手は疑われて始まり、
      // 格下へ移る道を選んで来た選手は、向こうが欲しがった選手として始まる。
      final unused = state.frozenOut || !state.squadStatus.canPlay;
      final trust = !movedClub
          ? 50
          : unused && state.comeback == Comeback.drop && !accepted.loan
          ? Formulas.comebackDropTrust
          : unused
          ? Formulas.fledTrust
          : 50;
      relations = Relations(
        manager: trust,
        teammates: movedClub ? 45 : relations.teammates,
      );
    } else {
      manager = manager.aged();
    }

    // 同僚。移籍すれば総入れ替えで、呼吸も一から。
    final mates = movedClub
        ? rollTeammates(resolved)
        : (
            competitor:
                state.competitor ??
                Teammate.roll(
                  _random,
                  kind: TeammateKind.rival,
                  clubStrength: resolved.strength,
                ),
            partner:
                state.partner ??
                Teammate.roll(
                  _random,
                  kind: TeammateKind.partner,
                  clubStrength: resolved.strength,
                ),
            mentor:
                state.mentor ??
                Teammate.roll(
                  _random,
                  kind: TeammateKind.mentor,
                  clubStrength: resolved.strength,
                ),
          );

    // 関わった人の続き（2026-11-22）。今季の競争相手・相方・
    // 得点王レースの相手を覚え、1年進め、次の季の同僚を名簿の
    // 実在の人から据える。**ここで渡した `known` を名簿に渡し忘れると、
    // 「△△へ移籍」と書いたのに△△の名簿に居ない、になる。**
    final carried = Acquaintances.advance(
      Acquaintances.remember(state),
      year: state.year + 1,
      nextClub: resolved,
      world: pyramid,
    );
    final seated = Acquaintances.seat(
      club: resolved,
      year: state.year + 1,
      position: nextPlayer.position,
      overall: nextPlayer.overall,
      known: carried.people,
      competitor: mates.competitor,
      partner: mates.partner,
      movedClub: movedClub,
    );

    // スポンサー・疲労・キャプテン・愛称・代表。シーズンの切れ目で動く。
    var sponsor = state.sponsor?.aged();
    if (sponsor != null && sponsor.expired) sponsor = null;
    final sponsorOffer = sponsor == null
        ? Sponsor.offerFor(
            fame: reputation.fame,
            random: _random,
            marketValue: reputation.marketValue,
          )
        : null;
    // スポンサー料は年俸とは別に入る。
    final withSponsor = sponsor == null
        ? finances
        : Finances(
            savings: finances.savings + sponsor.annual,
            lifestyle: finances.lifestyle,
          );

    // 同期の続き。種から決めるので、キャリアの乱数は引かない。
    final rivalNext = state.rival == null
        ? null
        : Rivalry.advance(
            state,
            state.rival!,
            nextClub: resolved,
            nextLeague: league,
            world: pyramid,
            myOverall: nextPlayer.overall,
          );

    return CareerState(
      player: nextPlayer,
      club: resolved,
      league: league,
      year: state.year + 1,
      fixtures: _buildFixtures(league, resolved),
      results: [],
      table: _emptyTable(league),
      history: [...state.history, record],
      agent: state.agent,
      // 出来高払いなら、来季の年俸はそのぶん削られる。
      salary: incentive
          ? accepted.salary - Formulas.incentiveCutOf(accepted.salary)
          : accepted.salary,
      incentiveCut: incentive ? Formulas.incentiveCutOf(accepted.salary) : 0,
      menu: state.menu,
      // 国内カップは毎年ある。大陸カップは前季の順位か、国内カップ優勝で。
      domesticCup: CupRun(kind: CupKind.domestic, round: CupRound.round32),
      continentalCup: inContinental(state)
          ? CupRun(kind: CupKind.continental, round: CupRound.group)
          : null,
      // 週の設定はシーズンを跨いで残す。ここを渡し忘れると、
      // 毎年こっそり「普通・一人」に戻る（実測で、追い込むを選び続けても
      // 大成功が 46回 にしかならなかった）。
      effort: state.effort,
      companion: state.companion,
      drill: state.drill,
      staff: staff,
      habits: state.habits,
      development: development,
      manager: manager,
      directive: state.directive,
      competitor: seated.competitor,
      partner: seated.partner,
      // **渡し忘れると毎年オフに全員忘れる**（狙いで先に踏んだ形）。
      acquaintances: carried.people,
      mentor: mates.mentor,
      // 乱数はこれまでと同じ場所・同じ回数で引いて捨てる（並びを変えない）。
      rival: state.rival?.advanced(_random, clubName: '') == null
          ? null
          : rivalNext!.rival,
      origin: state.origin,
      originGoalMet: state.originGoalMet,
      originClubId: state.originClubId,
      whatIf: state.whatIf,
      ticket: state.ticket,
      highlights: state.highlights,
      bonds: state.bonds,
      worldCup: state.worldCup,
      pyramid: pyramid,
      rehab: state.rehab,
      mentorManager: mentorManager,
      // 契約更改か移籍なら新しい年数。ただ残っただけなら1年減る。
      // ローンの間は保有元との契約が凍る。戻ってきた年から再び減り始める。
      contractYears: accepted.loan
          ? max(1, state.contractYears)
          : stayed && !accepted.isRenewal
          ? max(1, state.contractYears - 1)
          : accepted.years,
      parentClub: parentClub,
      releaseClause: releaseClause,
      loanBuyOption: accepted.loan ? accepted.buyOption : null,
      countryId: resolved.countryId,
      professionalYears: state.professionalYears + 1,
      continentalExperience:
          state.continentalExperience || state.continentalStage.participated,
      objective: extras.objectiveFor(player: nextPlayer, club: resolved),
      continentalStage: ContinentalStage.none,
      cupStage: CupStage.none,
      worldCupStage: WorldCupStage.none,
      reputation: reputation,
      relations: relations,
      finances: withSponsor,
      // 稼ぎの使い道は、気持ちに小さく返ってくる。
      morale: state.morale.bump(state.finances.moraleShift),
      // 疲れはオフでだいたい抜けるが、歳を取るほど残る。
      fatigue: state.fatigue
          .afterOffseason(nextPlayer.age)
          .add(offseason.fatigue),
      offseason: offseason,
      captain: movedClub ? false : state.captain,
      // 腕章の話は、認められた選手にオフの間に来る。
      captaincyOffered: !movedClub && offersCaptaincy(state),
      squadNumber: movedClub
          ? squadNumberFor(
              nextPlayer.position,
              _random,
              senior: nextPlayer.overall >= 78,
            )
          : state.squadNumber,
      nickname: state.nickname ?? nicknameFor(state, reputation.fame),
      sponsor: sponsor,
      sponsorOffer: sponsorOffer,
      charity: state.charity,
      nationalTeamId: state.nationalTeamId,
      seenEvents: state.seenEvents,
      // 見出しはキャリアの記録。シーズンを跨いでも消さない。
      // 関わった人の続き（移籍・引退・加入）は、新しい季の頭に載せる。
      news: [
        ...?rivalNext?.news,
        ...carried.news,
        ?Newsroom.clubsMoved(state, pyramid, resolved),
        ...state.news,
      ].take(Newsroom.keep).toList(),
      backedUpYear: state.backedUpYear,
      autoRestBelow: state.autoRestBelow,
      focus: state.focus,
      // 狙いもシーズンを跨いで残す。ここを渡し忘れると、毎年オフに
      // 狙いが外れて、実測で取得率が 30.5% → 31.0% しか動かなかった。
      signatureAim: state.signatureAim,
      // 切り札は季をまたいで残る。移籍すれば新しい監督の下では白紙。
      superSub:
          state.superSub && accepted.club.id == state.club.id && !accepted.loan,
      superSubOfferYear: state.superSubOfferYear,
      declinedRoleYear: state.declinedRoleYear,
      // 累積警告はシーズンをまたぐと消える。出場停止は持ち越す。
      yellowCards: 0,
      suspension: state.suspension,
      // 改変の印は消さない。消すと、1年跨いだだけで普通の記録に見える。
      tampered: state.tampered,
      // 怪我はシーズンを跨いでも消えない。オフの間に少しは進む。
      injury: state.injury == null || state.injury!.matchesOut <= 4
          ? null
          : state.injury,
      // **抱えている重傷と、早まった衰えは引き継ぐ。**
      // ここを落としていたぶん、衰えの累積が毎シーズン消えていた。
      pendingSevere: state.pendingSevere,
      declineYearsLost: state.declineYearsLost,
      caps: state.caps,
      internationalGoals: state.internationalGoals,
    );
  }

  /// 限界を超えるか。
  ///
  /// ポテンシャルに届いた選手が、まだ若く、身体を作り込み、試合を重ねている
  /// ときだけ起きる。ここを緩めると上限が飾りになる。
  bool breaksThrough(CareerState state) {
    final player = state.player;
    if (!player.atPotential) return false;
    // **ポテンシャルを広げたときに、ここが黙って死んだ。**
    // 上限に届くのが遅くなったのに歳の門を 27+2 のままにしていたので、
    // 届いた頃にはもう門を過ぎていた（実測で 追い込む 25% → 5%）。
    if (player.age > Formulas.peakAge + Formulas.breakthroughAgeGrace) {
      return false;
    }
    // **この 14 は、全員がプロ意識 20 に張り付いていた頃の数字だった。**
    // 性格を生まれ持った値へ寄せる形にしてから平均は 10.8 なので、
    // この門だけで**ほぼ全員が弾かれていた**。
    if (player.personality.professionalism <
        Formulas.breakthroughProfessionalism) {
      return false;
    }
    // 追い込んだ週の積み上げ。ここが週の選択と上限を繋ぐ唯一の線。
    // **殻を破る選手は、条件そのものが軽い。** 確率の倍率だけでは、
    // 条件に届かないキャリアに何も返らない。
    if (state.development.greatWeeks < player.breakthroughWeeks) return false;
    if (state.development.experience < 150) return false;
    if (player.potential >= Formulas.maxAttribute) return false;
    return _random.nextDouble() <
        Formulas.breakthroughChance * player.traits.breakthroughFactor;
  }

  /// オフの肉体改造が能力に与える増減。
  ///
  /// 体重そのものは [Physique] が持つ。ここで動かすのは、増やした身体を
  /// 使えるようにする筋力と、絞って戻ってくるキレのほう。
  Attributes _afterOffseason(Attributes attributes, BodyPlan plan) =>
      switch (plan) {
        BodyPlan.bulk =>
          attributes
              .bumpDetail(Detail.strength, 2)
              .bumpDetail(Detail.stamina, -1),
        BodyPlan.cut =>
          attributes
              .bumpDetail(Detail.acceleration, 1)
              .bumpDetail(Detail.stamina, 1)
              .bumpDetail(Detail.strength, -1),
        BodyPlan.maintain => attributes,
      };

  /// 背番号を決める。ポジションらしい番号から引く。
  ///
  /// 若いうちは大きい番号しか空いていない。エースナンバーは、
  /// 実績を積んでクラブの中心になってから回ってくる。
  static int squadNumberFor(
    Position position,
    Random random, {
    bool senior = false,
  }) {
    final classic = switch (position) {
      Position.gk => [1, 12, 21],
      Position.cb => [4, 5, 15],
      Position.sb => [2, 3, 26],
      Position.dm => [6, 16, 24],
      Position.cm => [8, 14, 18],
      Position.am => [10, 20, 23],
      Position.wg => [7, 11, 17],
      Position.st => [9, 19, 29],
    };
    if (senior) return classic.first;
    return classic[random.nextInt(classic.length)];
  }

  /// キャプテンの打診が来る条件。
  ///
  /// 監督にもロッカールームにも認められていて、若すぎないこと。
  /// 数字だけでは腕章は回ってこない。
  bool offersCaptaincy(CareerState state) =>
      !state.captain &&
      state.player.age >= 24 &&
      state.relations.manager >= 70 &&
      state.relations.teammates >= 65;

  /// 愛称。知名度が上がってから付く。
  ///
  /// 呼ばれ方が変わることが、有名になったということの実感になる。
  String? nicknameFor(CareerState state, int fame) {
    if (fame < 50) return null;
    final identity = state.development.identity;
    final base = switch (identity) {
      AttributeKey.pace => tr('弾丸', 'The Bullet'),
      AttributeKey.shooting => tr('点取り屋', 'The Poacher'),
      AttributeKey.passing => tr('司令塔', 'The Conductor'),
      AttributeKey.dribbling => tr('仕掛け人', 'The Spark'),
      AttributeKey.defending => tr('壁', 'The Wall'),
      AttributeKey.physical => tr('猛牛', 'The Bull'),
      AttributeKey.goalkeeping => tr('門番', 'The Gatekeeper'),
      null => tr('${state.club.name}の心臓', 'The heart of ${state.club.name}'),
    };
    return base;
  }

  /// 引退後の道を、やってきたことから見立てる。
  /// **順番が配分を決める。** 上から順に当てはめるので、線の緩いものを
  /// 先に置くとそれだけになる。解説者（知名度）を2番目に置いていた頃、
  /// 知名度が誰でも 100 に張り付いていた（2026-09-23 に直した）ぶんも重なって、
  /// **引退の 58% が解説者**だった。監督は 10%・コーチは 5% しか出ず、
  /// **引退させた選手が次のキャリアに現れる仕組みがほとんど動いていなかった**
  /// （ピッチに戻るのは監督とコーチだけ）。
  SecondCareer secondCareerFor(CareerState state) {
    final p = state.player.personality;
    final totals = state.careerTotals;
    // 腕章を巻いてロッカールームをまとめた選手は、監督へ。
    if (state.captain && p.professionalism >= Formulas.managerProfessionalism) {
      return SecondCareer.manager;
    }
    // 積み上げたものを渡す側へ。プロ意識が要る。
    if (p.professionalism >= Formulas.coachProfessionalism) {
      return SecondCareer.coach;
    }
    // 稼いで、外の世界を見ていた選手。
    if (state.finances.savings >= Formulas.entrepreneurSavings &&
        p.ambition >= Formulas.entrepreneurAmbition) {
      return SecondCareer.entrepreneur;
    }
    // 名前が残っている選手は、話す側に呼ばれる。
    if (state.reputation.fame >= Formulas.punditFame) {
      return SecondCareer.pundit;
    }
    if (totals.appearances >= Formulas.directorAppearances) {
      return SecondCareer.director;
    }
    return SecondCareer.quiet;
  }

  /// **その道に進めるか。** 進めないなら、何が足りないかを返す。
  ///
  /// 引退画面では6つとも自由に選べていた。「やってきたことが、そのまま
  /// 次の適性になる」と書いてあるのに、**20年のキャリアが結末に
  /// 一切効いていなかった**——しかも殿堂の選手が次のキャリアに現れるのは
  /// 監督とコーチだけなので、毎回監督を選ぶのが正解になっていた。
  String? blockedReason(CareerState state, SecondCareer path) {
    final p = state.player.personality;
    final totals = state.careerTotals;
    return switch (path) {
      SecondCareer.manager =>
        !state.captain
            ? tr('腕章を巻いたことが無い', 'You have never worn the armband')
            : p.professionalism < Formulas.managerProfessionalism
            ? tr('プロ意識が${Formulas.managerProfessionalism}に届かない', 'Professionalism is short of ${Formulas.managerProfessionalism}')
            : null,
      SecondCareer.coach =>
        p.professionalism < Formulas.coachProfessionalism
            ? tr('プロ意識が${Formulas.coachProfessionalism}に届かない', 'Professionalism is short of ${Formulas.coachProfessionalism}')
            : null,
      SecondCareer.entrepreneur =>
        state.finances.savings < Formulas.entrepreneurSavings
            ? tr('貯蓄が${Formulas.entrepreneurSavings ~/ 10000}億円に届かない', 'Savings are short of JPY ${Formulas.entrepreneurSavings ~/ 100}M')
            : p.ambition < Formulas.entrepreneurAmbition
            ? tr('野心が${Formulas.entrepreneurAmbition}に届かない', 'Ambition is short of ${Formulas.entrepreneurAmbition}')
            : null,
      SecondCareer.pundit =>
        state.reputation.fame < Formulas.punditFame
            ? tr('知名度が${Formulas.punditFame}に届かない', 'Fame is short of ${Formulas.punditFame}')
            : null,
      SecondCareer.director =>
        totals.appearances < Formulas.directorAppearances
            ? tr('通算出場が${Formulas.directorAppearances}試合に届かない', 'Career appearances are short of ${Formulas.directorAppearances}')
            : null,
      // どのキャリアからでも選べる。
      SecondCareer.quiet => null,
    };
  }

  /// 監督が代わるか。
  ///
  /// 成績が期待を下回ると飛ぶ。長くやっている監督ほど、次の1年で切られる。
  /// 代われば戦術が変わり、自分の立ち位置も変わる。
  bool managerLeaves(CareerState state) {
    final manager = state.manager;
    if (manager == null) return true;
    final expected = _expectedPosition(state);
    final under = state.leaguePosition - expected;
    final chance = (0.12 + under * 0.035 + manager.tenure * 0.05).clamp(
      0.05,
      0.85,
    );
    return _random.nextDouble() < chance;
  }

  /// そのクラブが本来居るべき順位。クラブの強さをリーグの中で見る。
  int _expectedPosition(CareerState state) {
    final sorted = [...state.league]
      ..sort((a, b) => b.strength.compareTo(a.strength));
    return sorted.indexWhere((c) => c.id == state.club.id) + 1;
  }

  /// 新しいクラブでの同僚を引き直す。
  ///
  /// 相方との呼吸は移籍で失われる。積み上げたものが移籍で消えるのは
  /// 現実の通りで、だから移籍が「良い話」だけではなくなる。
  ({Teammate competitor, Teammate partner, Teammate mentor}) rollTeammates(
    Club club,
  ) => (
    competitor: Teammate.roll(
      _random,
      kind: TeammateKind.rival,
      clubStrength: club.strength,
    ),
    partner: Teammate.roll(
      _random,
      kind: TeammateKind.partner,
      clubStrength: club.strength,
    ),
    mentor: Teammate.roll(
      _random,
      kind: TeammateKind.mentor,
      clubStrength: club.strength,
    ),
  );

  /// そのクラブが入るリーグを組む。
  ///
  /// 名簿はリーグごとに固定なので、昇降格で移ってきたクラブは
  /// 元々の名簿の1クラブと入れ替える（昇格なら一番弱いクラブ、降格なら一番強いクラブ）。
  /// これで20クラブが保たれ、自分のクラブは必ずリーグに存在する。
  List<Club> _leagueContaining(Club club, Pyramid pyramid) {
    final league = pyramid.league(club.countryId, club.tier);
    if (league.any((c) => c.id == club.id)) return league;

    final replaced = club.tier == 1
        ? league.reduce((a, b) => a.strength <= b.strength ? a : b)
        : league.reduce((a, b) => a.strength >= b.strength ? a : b);
    // **入れ替えるのは枠ではなくクラブそのもの。**
    //
    // 以前は「空いた枠の ID に、移ってきたクラブの名前を付けた」クラブを
    // 作っていた。名前が保存の文字列だった頃はそれで動いたが、
    // **名前を ID から作り直すようにした**ので、枠の ID を使うと
    // 枠のほうの名前になり、移ってきたクラブが消えてしまう。
    // ID は不変という決まりに合わせて、クラブはそのまま入れる。
    return [
      for (final c in league)
        if (c.id == replaced.id) club else c,
    ];
  }

  /// シーズン終了時に、大陸カップの結果と来季の登録状況を確定させる。
  ///
  /// リーグ戦を戦い終えてから呼ぶ。出場していなければ none のまま。
  ///
  /// **1シーズンに1回だけ効く**（`CareerState.seasonEndResolved`）。
  /// 2回目以降は何もしない。季末の画面から抜けずにアプリが落ちると、
  /// 起動し直したときにもう一度呼ばれ、世界大会が引き直されてキャップが
  /// 二重に入っていた。
  void resolveSeasonEnd(CareerState state) {
    if (state.seasonEndResolved) return;
    state.seasonEndResolved = true;
    // 到達ラウンドは**戦った結果**から決まる。
    //
    // かつては `runContinental` / `runDomesticCup` がここで振っていた。
    // 年俸にも評判にも記録にも効く数字なのに、プレイヤーは1分もプレーしない
    // ——「優勝した」と書かれるだけで、そこに試合が無かった。
    // まだ戦い終えていない大会は、残りをその場で消化する（引退・強制終了用）。
    // カップ戦を持たない保存データ（この仕組みより前のもの）は、
    // これまでどおりその場で振って埋める。黙って不出場にすると、
    // 続きから遊ぶ人のシーズンから大会が1つ消える。
    final continental = state.continentalCup;
    state.continentalStage = continental == null
        ? competitions.runContinental(state, qualified: inContinental(state))
        : continental.running
        ? competitions.runContinental(state, qualified: true)
        : continental.continentalStage;
    if (state.continentalStage.participated) {
      state.continentalExperience = true;
    }
    final domestic = state.domesticCup;
    state.cupStage = domestic == null || domestic.running
        ? competitions.runDomesticCup(state)
        : domestic.domesticStage;
    // 世界大会は4年に1度。戦い終えた大会があれば、その結果を読む
    // （キャップは1試合ごとに入っている）。無ければその場で振って埋める。
    final world = state.worldCup;
    if (world != null && world.year == state.year && !world.running) {
      state.worldCupStage = world.stage;
      return;
    }
    state.worldCupStage = Competitions.isWorldCupYear(state.year)
        ? competitions.runWorldCup(state, calledUp: state.calledUp)
        : WorldCupStage.none;
    state.caps += state.worldCupStage.games;
  }

  /// 引退する。今シーズンの記録を残して、以後は試合をしない。
  CareerState retire(CareerState state) {
    final record = SeasonRecord(
      year: state.year,
      clubName: state.club.name,
      clubId: state.club.id,
      tier: state.club.tier,
      leaguePosition: state.leaguePosition,
      stats: state.seasonStats,
      salary: state.salary,
      caps: state.seasonCaps,
      objectiveMet: state.objective?.achieved(state.seasonStats) ?? false,
      countryId: state.club.countryId,
      continentalStage: state.continentalStage,
      cupStage: state.cupStage,
      worldCupStage: state.worldCupStage,
      onLoan: state.onLoan,
      overall: state.player.overall,
      promiseLabel: state.promise?.label,
      promiseKept: state.promiseKept ?? false,
      // 市場が覚える悪い季（2026-12-04）。
      frozenOut: state.frozenOut,
      relegated: fateOf(state) == ClubFate.relegated,
      cleanSheets: ClubLegend.cleanSheetsOf(state),
    );
    return CareerState(
      player: state.player,
      club: state.club,
      league: state.league,
      year: state.year,
      fixtures: state.fixtures,
      results: [],
      table: state.table,
      history: [...state.history, record],
      agent: state.agent,
      salary: state.salary,
      contractYears: state.contractYears,
      countryId: state.countryId,
      professionalYears: state.professionalYears,
      continentalExperience: state.continentalExperience,
      continentalStage: state.continentalStage,
      caps: state.caps,
      internationalGoals: state.internationalGoals,
      // 改変の印は引退しても消さない。
      tampered: state.tampered,
      reputation: state.reputation,
      relations: state.relations,
      finances: state.finances.afterSeason(
        salary: state.salary,
        agentFeePercent: state.agent.feePercent,
        staffCost: state.staff.costPerSeason,
        extraLivingRate: state.habits.livingCostExtra,
        appearances: state.seasonStats.appearances,
      ),
      staff: state.staff,
      habits: state.habits,
      development: state.development,
      morale: state.morale,
      fatigue: state.fatigue,
      captain: state.captain,
      squadNumber: state.squadNumber,
      nickname: state.nickname,
      sponsor: state.sponsor,
      charity: state.charity,
      nationalTeamId: state.nationalTeamId,
      secondCareer: state.secondCareer ?? secondCareerFor(state),
      seenEvents: state.seenEvents,
      news: state.news,
      backedUpYear: state.backedUpYear,
      autoRestBelow: state.autoRestBelow,
      focus: state.focus,
      // 狙いもシーズンを跨いで残す。ここを渡し忘れると、毎年オフに
      // 狙いが外れて、実測で取得率が 30.5% → 31.0% しか動かなかった。
      signatureAim: state.signatureAim,
      manager: state.manager,
      directive: state.directive,
      competitor: state.competitor,
      partner: state.partner,
      mentor: state.mentor,
      rival: state.rival,
      origin: state.origin,
      originGoalMet: state.originGoalMet,
      originClubId: state.originClubId,
      whatIf: state.whatIf,
      ticket: state.ticket,
      highlights: state.highlights,
      bonds: state.bonds,
      worldCup: state.worldCup,
      pyramid: state.pyramid,
      acquaintances: state.acquaintances,
      retired: true,
    );
  }
}
