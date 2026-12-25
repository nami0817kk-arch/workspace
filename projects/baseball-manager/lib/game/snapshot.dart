import 'career.dart';
import 'difficulty.dart';
import 'game.dart';
import 'life_log.dart';
import 'path.dart';
import 'player.dart';
import 'records.dart';
import 'skills.dart';
import 'traits.dart';
import 'flavor.dart';
import 'heritage.dart';
import 'world.dart';

/// 選手情報の写し。育成中の選手も、殿堂に残った過去の選手も、同じ画面で見られるようにする。
class PlayerSnapshot {
  const PlayerSnapshot({
    required this.name,
    required this.role,
    required this.age,
    required this.stage,
    required this.potential,
    required this.abilities,
    required this.traits,
    this.skills = const {},
    required this.records,
    required this.events,
    required this.overallHistory,
    this.proStartAge,
    this.proTeam,
    this.endingTitle,
    this.rivalName,
    this.rivalWins = 0,
    this.rivalLosses = 0,
    this.difficulty = Difficulty.normal,
    this.married = false,
    this.route,
    this.worldRecords = const [],
    this.position,
    this.overseasTeam,
    this.parentName,
    this.teamSeed = 0,
    this.fromHigh = false,
    this.corporate,
    this.money = 0,
    this.investTotal = 0,
    this.purchases = const [],
    this.rivalTalent,
    this.gifts = const {},
    this.awakened = false,
    this.afterPath,
    this.afterTier,
    this.peakAbility = 0,
    this.heritage = const Heritage(),
  });

  final String name;
  final Role role;
  final int age;
  final Stage stage;
  final int potential;
  final Map<Ability, int> abilities;
  final Set<Trait> traits;

  /// 特殊能力(古い写しは空。昔の特性で特殊能力に移したものは読み替える)。
  final Set<Skill> skills;
  final List<SeasonRecord> records;
  final List<LifeEvent> events;
  final List<int> overallHistory;
  final int? proStartAge;

  /// 入団した球団(架空)。プロ入りしていなければ null。
  final String? proTeam;

  /// 引退済みなら称号(「一流選手」など)。
  final String? endingTitle;
  final String? rivalName;
  final int rivalWins;
  final int rivalLosses;
  final Difficulty difficulty;

  /// 引退時に恋人と結婚していたか。
  final bool married;

  /// 選んだ進路(大学・社会人)。選んでいなければ null。
  final Course? route;

  /// 日本代表として出た世界大会の結果。
  final List<WorldRecord> worldRecords;

  /// 自分で決めた守備位置・役割(決めていなければ null)。
  final Pos? position;

  /// 海外(アメリカ)でいま所属している球団。海外にいなければ null。
  final String? overseasTeam;

  /// 二世のとき、親の名前。
  final String? parentName;

  /// チーム名の種(`Game.teamSeed`)。古い記録は0(名前だけで決める)。
  final int teamSeed;

  /// 「高校1年の春から」始めた選手か。
  final bool fromHigh;

  /// 大学・社会人のどちらに進んだか(進んでいなければ null)。
  final bool? corporate;

  /// 資産(万円)と、投資のレベルの合計(最大9)。
  final int money;
  final int investTotal;

  /// 一生に一度の買い物で買ったもの(`ShopItem` の名前)。
  final List<String> purchases;

  /// ライバルの素質(物語を作るのに使う)。
  final int? rivalTalent;

  /// 天賦(能力ごとの才能の偏り)。古い記録は空。
  final Map<Ability, int> gifts;

  /// 一生のうちに特性が覚醒したか。
  final bool awakened;

  /// 引退後に選んだ道の名前(`AfterPath.name`)と、その結果の段階(0〜2)。選んでいなければ null。
  final String? afterPath;
  final int? afterTier;

  /// 人生の中で、どれか1つの能力がいちばん高かったときの値(体の衰えで引退時には落ちている)。
  /// 古い写しは 0(引退時の能力で見る)。
  final int peakAbility;

  /// 受け継いだもの(親ゆずり・継承ポイント)。古い写しは空。
  final Heritage heritage;

  int of(Ability a) => abilities[a] ?? 0;

  factory PlayerSnapshot.fromGame(Game g) => PlayerSnapshot(
        name: g.player.name,
        role: g.player.role,
        age: g.player.age,
        stage: g.stage,
        potential: g.player.potential,
        abilities: Map.of(g.player.abilities),
        traits: Set.of(g.player.traits),
        skills: Set.of(g.player.skills),
        records: List.of(g.records),
        events: List.of(g.lifeLog),
        overallHistory: List.of(g.overallHistory),
        proStartAge: g.proStartAge,
        proTeam: g.proTeam,
        endingTitle: g.ending?.title,
        rivalName: g.cast.rival?.name,
        rivalWins: g.cast.rivalWins,
        rivalLosses: g.cast.rivalLosses,
        difficulty: g.difficulty,
        married: g.ending?.married ?? false,
        route: g.route,
        worldRecords: List.of(g.worldRecords),
        position: g.position,
        overseasTeam: g.overseas ? g.overseasTeam : null,
        parentName: g.parentName,
        heritage: g.heritage,
        teamSeed: g.teamSeed,
        fromHigh: g.fromHigh,
        corporate: g.route == null ? null : g.route == Course.corporate,
        money: g.money,
        investTotal: g.invests.values.fold(0, (a, b) => a + b),
        purchases: [for (final p in g.purchases) p.name],
        rivalTalent: g.cast.rival?.talent,
        gifts: Map.of(g.player.gifts),
        awakened: g.awakened,
        afterPath: g.afterPath?.name,
        afterTier: g.secondCareer?.tier,
        peakAbility: g.peakAbilityNow,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'role': role.name,
        'age': age,
        'stage': stage.name,
        'potential': potential,
        'abilities': {for (final e in abilities.entries) e.key.name: e.value},
        'traits': [for (final t in traits) t.name],
        'skills': [for (final s in skills) s.name],
        'records': [for (final r in records) r.toJson()],
        'events': [for (final e in events) e.toJson()],
        'overallHistory': overallHistory,
        'proStartAge': proStartAge,
        'proTeam': proTeam,
        'endingTitle': endingTitle,
        'rivalName': rivalName,
        'rivalWins': rivalWins,
        'rivalLosses': rivalLosses,
        'difficulty': difficulty.name,
        'married': married,
        'route': route?.name,
        'worldRecords': [for (final r in worldRecords) r.toJson()],
        'position': position?.name,
        'overseasTeam': overseasTeam,
        'parentName': parentName,
        'heritage': heritage.toJson(),
        'teamSeed': teamSeed,
        'fromHigh': fromHigh,
        'corporate': corporate,
        'money': money,
        'investTotal': investTotal,
        'purchases': purchases,
        'rivalTalent': rivalTalent,
        'gifts': {for (final e in gifts.entries) e.key.name: e.value},
        'awakened': awakened,
        'afterPath': afterPath,
        'afterTier': afterTier,
        'peakAbility': peakAbility,
      };

  /// 項目を足すときは既定値を置く(殿堂の古い記録を壊さない)。
  factory PlayerSnapshot.fromJson(Map<String, dynamic> j) {
    final ab = <Ability, int>{};
    for (final e in ((j['abilities'] as Map?) ?? const {}).entries) {
      final a = Ability.parse(e.key as String);
      if (a != null) ab[a] = (e.value as num).toInt();
    }
    final role = Role.values
        .firstWhere((r) => r.name == j['role'], orElse: () => Role.batter);
    // 能力が5つだった頃に引退した選手は、弾道・肩力・捕球が無く 0(G)と出ていた
    fillMissingAbilities(role, ab);
    return PlayerSnapshot(
      name: (j['name'] as String?) ?? '名無し',
      role: role,
      age: (j['age'] as num?)?.toInt() ?? 0,
      stage: Stage.values
          .firstWhere((s) => s.name == j['stage'], orElse: () => Stage.retired),
      potential: (j['potential'] as num?)?.toInt() ?? 50,
      abilities: ab,
      traits: {
        for (final s in (j['traits'] as List?) ?? const [])
          if (Trait.parse(s as String) != null) Trait.parse(s)!,
      },
      skills: {
        for (final s in (j['skills'] as List?) ?? const [])
          if (Skill.parse(s as String) != null) Skill.parse(s)!,
        for (final s in (j['traits'] as List?) ?? const [])
          if (legacyTraitSkills[s] != null) legacyTraitSkills[s]!,
      },
      records: [
        for (final r in (j['records'] as List?) ?? const [])
          SeasonRecord.fromJson((r as Map).cast<String, dynamic>()),
      ],
      events: [
        for (final e in (j['events'] as List?) ?? const [])
          LifeEvent.fromJson((e as Map).cast<String, dynamic>()),
      ],
      overallHistory: [
        for (final v in (j['overallHistory'] as List?) ?? const [])
          (v as num).toInt(),
      ],
      proStartAge: (j['proStartAge'] as num?)?.toInt(),
      proTeam: j['proTeam'] as String?,
      endingTitle: j['endingTitle'] as String?,
      rivalName: j['rivalName'] as String?,
      rivalWins: (j['rivalWins'] as num?)?.toInt() ?? 0,
      rivalLosses: (j['rivalLosses'] as num?)?.toInt() ?? 0,
      difficulty: Difficulty.parse(j['difficulty']),
      married: (j['married'] as bool?) ?? false,
      route: Course.values.where((c) => c.name == j['route']).firstOrNull,
      worldRecords: [
        for (final r in (j['worldRecords'] as List?) ?? const [])
          WorldRecord.fromJson((r as Map).cast<String, dynamic>()),
      ],
      position: Pos.parse(j['position'] as String?),
      overseasTeam: j['overseasTeam'] as String?,
      parentName: j['parentName'] as String?,
      heritage: Heritage.fromJson(j['heritage'] is Map
          ? (j['heritage'] as Map).cast<String, dynamic>()
          : null),
      teamSeed: (j['teamSeed'] as num?)?.toInt() ?? 0,
      fromHigh: j['fromHigh'] == true,
      corporate: j['corporate'] as bool?,
      money: (j['money'] as num?)?.toInt() ?? 0,
      investTotal: (j['investTotal'] as num?)?.toInt() ?? 0,
      purchases: [
        for (final x in (j['purchases'] as List?) ?? const []) x as String
      ],
      rivalTalent: (j['rivalTalent'] as num?)?.toInt(),
      gifts: giftsFromJson(j['gifts']),
      awakened: j['awakened'] == true,
      afterPath: j['afterPath'] as String?,
      afterTier: (j['afterTier'] as num?)?.toInt(),
      peakAbility: (j['peakAbility'] as num?)?.toInt() ?? 0,
    );
  }
}
