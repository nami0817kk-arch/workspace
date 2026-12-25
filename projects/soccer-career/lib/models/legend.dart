/// 引退した選手の記録。
///
/// これまで**引退した選手は消えていた**。引退画面に「この選手の記録は
/// 消えます」と書いてあって、新しいキャリアを始めた瞬間に本当に消えた。
/// 20年ぶんの選択の結果が、次の選手を作るために捨てられる。
///
/// キャリアの状態（`CareerState`）をそのまま残すと重いし、形式を変えるたびに
/// 読めなくなる。**引退した時点で必要なぶんだけを写し取って**、以後は
/// このかたちのまま持つ。
library;

import '../l10n/lang.dart';
import '../game/formulas.dart';
import 'career.dart';
import 'challenge.dart';
import 'club_bond.dart';
import 'competition.dart';
import 'life.dart';
import 'crossroad.dart';
import 'entourage.dart';
import 'highlight.dart';
import 'look.dart';
import 'origin.dart';
import 'reputation.dart';
import 'traits.dart';

/// クラブでの1区切り。何年そこに居たか。
class LegendSpell {
  const LegendSpell({
    required this.clubName,
    required this.seasons,
    required this.tier,
    this.countryId = '',
  });

  final String clubName;
  final int seasons;

  /// 一番上でプレーした部。
  final int tier;

  /// そのクラブの国。**挑戦は「何か国を渡ったか」を見る**ので要る。
  /// 持たせる前に引退した選手は空のままで、その挑戦には数えない。
  final String countryId;

  Map<String, dynamic> toJson() => {
    'clubName': clubName,
    'seasons': seasons,
    'tier': tier,
    'countryId': countryId,
  };

  factory LegendSpell.fromJson(Map<String, dynamic> json) => LegendSpell(
    clubName: json['clubName'] as String? ?? '',
    seasons: json['seasons'] as int? ?? 0,
    tier: json['tier'] as int? ?? 1,
    countryId: json['countryId'] as String? ?? '',
  );
}

/// 歴代の記録1つ。次の選手が追う的。
///
/// 殿堂は**過去を見るだけの場所**だった。並んでいるだけで、
/// 次のキャリアが何を目指すのかがどこにも書いていない。
class HallRecord {
  const HallRecord({
    required this.label,
    required this.holder,
    required this.value,
    required this.unit,
  });

  final String label;

  /// 持ち主の名前。
  final String holder;
  final int value;
  final String unit;
}

/// 引退した選手1人ぶんの記録。
class Legend {
  const Legend({
    required this.name,
    required this.positionLabel,
    required this.retiredYear,
    required this.retiredAge,
    required this.seasons,
    required this.appearances,
    required this.goals,
    required this.assists,
    required this.averageRating,
    required this.caps,
    required this.internationalGoals,
    required this.peakOverall,
    required this.potential,
    required this.spells,
    required this.awards,
    required this.traits,
    required this.leagueTitles,
    required this.cupTitles,
    required this.continentalTitles,
    required this.worldCupBest,
    required this.bestTier,
    this.firstTier = 0,
    this.peakAge = 0,
    this.clubId = '',
    this.home,
    this.highlights = const [],
    this.origin,
    this.rival,
    this.whatIf,
    required this.look,
    required this.squadNumber,
    required this.secondCareer,
    required this.tampered,
    required this.recordedAt,
  });

  final String name;
  final String positionLabel;

  /// 最後に在籍したクラブのID。**似顔はクラブの色を着る**ので、
  /// これが無いと引退した選手はテーマの色（明暗で反転する）を着てしまう。
  /// 持たせる前に引退した選手は空のままで、そのときは今までどおり。
  final String clubId;

  /// 背番号を永久欠番にしたクラブ（2.0）。無ければ null。
  final ClubBond? home;

  /// 記録映像の材料（2.0）。それより前に引退した選手には無く、
  /// 残った数字だけの短い版になる。
  final List<Highlight> highlights;
  final Origin? origin;
  final Rival? rival;

  /// 「もしもの人生」なら、その分かれ道。**点・歴代の記録・挑戦には数えない。**
  final Crossroad? whatIf;

  /// 引退した年と、そのときの年齢。
  final int retiredYear;
  final int retiredAge;

  final int seasons;
  final int appearances;
  final int goals;
  final int assists;
  final double averageRating;
  final int caps;
  final int internationalGoals;

  /// キャリアで一番高かった総合力と、そのときのポテンシャル。
  final int peakOverall;
  final int potential;

  /// 渡り歩いたクラブ。新しい順ではなく、歩いた順。
  final List<LegendSpell> spells;

  final List<Award> awards;
  final List<Trait> traits;

  final int leagueTitles;
  final int cupTitles;
  final int continentalTitles;
  final WorldCupStage worldCupBest;

  /// 到達した一番上の部。
  final int bestTier;

  /// 初めて所属した部。**「下から上がった」を見るのに要る。**
  final int firstTier;

  /// 総合力が一番高かったときの年齢。**遅咲きを見るのに要る。**
  final int peakAge;

  final PlayerLook look;
  final int squadNumber;
  final SecondCareer secondCareer;

  /// 管理画面で書き換えたキャリアか。
  ///
  /// **印は殿堂にも持ち込む。** ここで落とすと、改変済みの記録が
  /// 普通の記録に紛れる（引き継ぎコードで持ち出せてしまうので）。
  final bool tampered;

  /// 記録した時刻。並べ替えと、同じ選手の重複を弾くのに使う。
  final int recordedAt;

  /// 一覧に出す一言。
  String get summary =>
      tr('$seasons季 ・ $appearances試合 ${goals}G ${assists}A ・ '
      '平均 ${averageRating.toStringAsFixed(2)}', '${plural(seasons, 'season')} - ${plural(appearances, 'app')} ${goals}G ${assists}A - avg ${averageRating.toStringAsFixed(2)}');

  /// 手にしたタイトルの数。0 なら出さない。
  int get titles => leagueTitles + cupTitles + continentalTitles;

  /// 次のキャリアの世界に、どの役で現れうるか。
  ///
  /// 引退後の道（[secondCareer]）がそのまま役になる。
  /// footballから離れた人は出てこない。
  bool get canManage => secondCareer == SecondCareer.manager;
  bool get canCoach => secondCareer == SecondCareer.coach;

  /// 今のキャリアから写し取る。引退した時点で1度だけ呼ぶ。
  factory Legend.from(CareerState state, {required SecondCareer secondCareer}) {
    final totals = state.careerTotals;
    // 歩いた順にクラブをまとめる。同じクラブに戻ってきたら別の区切りにする
    // （「古巣へのラストダンス」がキャリアの形として残る）。
    final spells = <LegendSpell>[];
    for (final record in [...state.history]) {
      if (spells.isNotEmpty && spells.last.clubName == record.clubName) {
        final last = spells.removeLast();
        spells.add(
          LegendSpell(
            clubName: last.clubName,
            seasons: last.seasons + 1,
            tier: last.tier < record.tier ? last.tier : record.tier,
            countryId: last.countryId,
          ),
        );
      } else {
        spells.add(
          LegendSpell(
            clubName: record.clubName,
            seasons: 1,
            tier: record.tier,
            countryId: record.countryId,
          ),
        );
      }
    }
    var worldCupBest = WorldCupStage.none;
    for (final record in state.history) {
      if (record.worldCupStage.index > worldCupBest.index) {
        worldCupBest = record.worldCupStage;
      }
    }
    final peak = [
      state.player.overall,
      for (final h in state.history) h.overall,
    ].reduce((a, b) => a > b ? a : b);
    // ピークに並んだ最初の季の年齢。**届いた年で見る**
    // （そのあと同じ数字を維持しても、遅咲きにはならない）。
    // 年齢は年の差から引く。`SeasonRecord` は年齢を持っていない。
    var peakAt = state.player.age;
    for (final h in state.history) {
      if (h.overall >= peak) {
        peakAt = state.player.age - (state.year - h.year);
        break;
      }
    }
    return Legend(
      name: state.player.name,
      clubId: state.club.id,
      home: state.bonds
          .where((b) => b.has(ClubMoment.number))
          .firstOrNull,
      highlights: Highlight.pick(state.highlights),
      origin: state.origin,
      rival: state.rival,
      whatIf: state.whatIf,
      positionLabel: state.player.positionLabel,
      retiredYear: state.year,
      retiredAge: state.player.age,
      seasons: state.history.length,
      appearances: totals.appearances,
      goals: totals.goals,
      assists: totals.assists,
      averageRating: totals.averageRating,
      caps: state.caps,
      internationalGoals: state.internationalGoals,
      // 引退時の総合力ではなく、一番高かったところを残す。
      // 衰えた後の数字だけが残るのは、その選手の記録として正しくない。
      peakOverall: peak,
      // **ピークに届いた年齢。** 引退時の年齢から遡って数える。
      // `history` は古い順なので、最後に peak と並んだ季がピークの季。
      peakAge: peakAt,
      // 初めて所属した部。**下から上がったキャリアかどうか**はここで決まる。
      firstTier: state.history.isEmpty
          ? state.club.tier
          : state.history.first.tier,
      potential: state.player.potential,
      spells: spells,
      awards: state.reputation.awards,
      traits: state.player.traits,
      leagueTitles: state.history
          .where((h) => h.tier == 1 && h.leaguePosition == 1)
          .length,
      cupTitles: state.history
          .where((h) => h.cupStage == CupStage.winner)
          .length,
      continentalTitles: state.history
          .where((h) => h.continentalStage == ContinentalStage.winner)
          .length,
      worldCupBest: worldCupBest,
      bestTier: state.history.isEmpty
          ? state.club.tier
          : state.history.map((h) => h.tier).reduce((a, b) => a < b ? a : b),
      look: state.player.look,
      squadNumber: state.squadNumber,
      secondCareer: secondCareer,
      tampered: state.tampered,
      recordedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'clubId': clubId,
    'home': home?.toJson(),
    'highlights': [for (final h in highlights) h.toJson()],
    'origin': origin?.name,
    'rival': rival?.toJson(),
    'whatIf': whatIf?.toJson(),
    'positionLabel': positionLabel,
    'retiredYear': retiredYear,
    'retiredAge': retiredAge,
    'seasons': seasons,
    'appearances': appearances,
    'goals': goals,
    'assists': assists,
    'averageRating': averageRating,
    'caps': caps,
    'internationalGoals': internationalGoals,
    'peakOverall': peakOverall,
    'potential': potential,
    'spells': [for (final s in spells) s.toJson()],
    'awards': [for (final a in awards) a.name],
    'traits': [for (final t in traits) t.name],
    'leagueTitles': leagueTitles,
    'cupTitles': cupTitles,
    'continentalTitles': continentalTitles,
    'worldCupBest': worldCupBest.name,
    'bestTier': bestTier,
    'firstTier': firstTier,
    'peakAge': peakAge,
    'look': look.toJson(),
    'squadNumber': squadNumber,
    'secondCareer': secondCareer.name,
    'tampered': tampered,
    'recordedAt': recordedAt,
  };

  factory Legend.fromJson(Map<String, dynamic> json) => Legend(
    name: json['name'] as String? ?? tr('名無し', 'Unnamed'),
    clubId: json['clubId'] as String? ?? '',
    home: ClubBond.fromJson(json['home']),
    highlights: [
      for (final h in (json['highlights'] as List? ?? const []))
        ?Highlight.fromJson(h),
    ],
    origin: Origin.parse(json['origin']),
    rival: Rival.fromJson(json['rival'] as Map<String, dynamic>?),
    whatIf: Crossroad.fromJson(json['whatIf']),
    positionLabel: json['positionLabel'] as String? ?? '',
    retiredYear: json['retiredYear'] as int? ?? 0,
    retiredAge: json['retiredAge'] as int? ?? 0,
    seasons: json['seasons'] as int? ?? 0,
    appearances: json['appearances'] as int? ?? 0,
    goals: json['goals'] as int? ?? 0,
    assists: json['assists'] as int? ?? 0,
    averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
    caps: json['caps'] as int? ?? 0,
    internationalGoals: json['internationalGoals'] as int? ?? 0,
    peakOverall: json['peakOverall'] as int? ?? 0,
    potential: json['potential'] as int? ?? 0,
    spells: [
      for (final s in (json['spells'] as List? ?? const []))
        LegendSpell.fromJson(s as Map<String, dynamic>),
    ],
    awards: [
      for (final a in (json['awards'] as List? ?? const []))
        if (Award.values.any((v) => v.name == a))
          Award.values.byName(a as String),
    ],
    traits: [
      for (final t in (json['traits'] as List? ?? const []))
        if (Trait.values.any((v) => v.name == t))
          Trait.values.byName(t as String),
    ],
    leagueTitles: json['leagueTitles'] as int? ?? 0,
    cupTitles: json['cupTitles'] as int? ?? 0,
    continentalTitles: json['continentalTitles'] as int? ?? 0,
    worldCupBest:
        WorldCupStage.values.any((v) => v.name == json['worldCupBest'])
        ? WorldCupStage.values.byName(json['worldCupBest'] as String)
        : WorldCupStage.none,
    bestTier: json['bestTier'] as int? ?? 1,
    firstTier: json['firstTier'] as int? ?? 0,
    peakAge: json['peakAge'] as int? ?? 0,
    look: PlayerLook.fromJson(json['look'] as Map<String, dynamic>?),
    squadNumber: json['squadNumber'] as int? ?? 0,
    secondCareer: SecondCareer.values.any((v) => v.name == json['secondCareer'])
        ? SecondCareer.values.byName(json['secondCareer'] as String)
        : SecondCareer.quiet,
    tampered: json['tampered'] as bool? ?? false,
    recordedAt: json['recordedAt'] as int? ?? 0,
  );
}

/// 引退した選手たち。新しい順に並ぶ。
class Hall {
  const Hall({
    this.legends = const [],
    this.cleared = const {},
    this.legacyPoints = 0,
  });

  /// **積み上げた殿堂ポイント。** 次の選手の伸びしろになる。
  ///
  /// 参考にした野球のキャリアゲームの「殿堂ポイント」。
  /// 引退のたびに貯まり、**減らない**。使うのではなく、総量が効く。
  final int legacyPoints;

  final List<Legend> legends;

  /// これまでに達成した挑戦の名前。
  ///
  /// **達成は消さない。** 殿堂は40人しか残らないので、
  /// 達成した選手が押し出されたら記録ごと消える——それでは
  /// 「追いかけるもの」にならない。人が消えても達成は残す。
  final Set<String> cleared;

  /// 残しておく数。端末の保存領域を無限には使わない。
  static const int keep = 40;

  /// あふれたら**もしもの人生から先に**落とす。本当の人生を押し出さない。
  Hall add(Legend legend, {int points = 0}) {
    final next = [legend, ...legends];
    if (next.length > keep) {
      final at = next.lastIndexWhere((l) => l.whatIf != null);
      next.removeAt(at > 0 ? at : next.length - 1);
    }
    return Hall(
      legends: next,
      cleared: {
        ...cleared,
        if (legend.whatIf == null) ...challengesOf(legend).map((c) => c.name),
      },
      legacyPoints: legacyPoints + points,
    );
  }

  /// 引退した後の選び直しを写す。同じ人生の記録が無ければ何もしない。
  Hall rewrite(Legend legend) {
    final at = legends.indexWhere(
      (l) =>
          l.name == legend.name &&
          l.retiredYear == legend.retiredYear &&
          l.whatIf?.label == legend.whatIf?.label,
    );
    if (at < 0) return this;
    return Hall(
      legends: [...legends]..[at] = legend,
      cleared: cleared,
      legacyPoints: legacyPoints,
    );
  }

  /// 次の選手に乗るポテンシャルの上乗せ。
  int get potentialBonus => Formulas.legacyPotentialBonus(legacyPoints);

  /// **1人ぶんの引退で貯まる点。**
  ///
  /// キャリアの中身をそのまま点にする。宣言した挑戦を達成していれば、
  /// そのぶんが上乗せされる（[declared]）。
  static int pointsFor(Legend legend, {Challenge? declared}) {
    var points =
        legend.appearances ~/ 40 +
        legend.goals ~/ 20 +
        legend.caps ~/ 10 +
        legend.titles * 3 +
        (legend.worldCupBest == WorldCupStage.winner ? 15 : 0) +
        challengesOf(legend).length * 5;
    if (declared != null && declared.clearedBy(legend)) {
      points += declared.declaredBonus;
    }
    return points;
  }

  /// その選手が達成した挑戦。
  static List<Challenge> challengesOf(Legend legend) => [
    for (final c in Challenge.values)
      if (c.clearedBy(legend)) c,
  ];

  /// その選手が**初めて**達成した挑戦。引退の直後に「初めて達成した」と言うため。
  List<Challenge> firstTimeFor(Legend legend) => [
    for (final c in challengesOf(legend))
      if (!cleared.contains(c.name)) c,
  ];

  bool isCleared(Challenge challenge) => cleared.contains(challenge.name);

  Hall removeAt(int index) => Hall(
    legends: [
      for (var i = 0; i < legends.length; i++)
        if (i != index) legends[i],
    ],
    // 記録を1つ消しても、達成と点は消えない。
    cleared: cleared,
    legacyPoints: legacyPoints,
  );

  bool get isEmpty => legends.isEmpty;

  /// 歴代の記録。次の選手が追う的。
  ///
  /// **記録を持っていない項目は出さない**（0ゴールの「歴代最多」は的にならない）。
  List<HallRecord> get records {
    final real = legends.where((l) => l.whatIf == null);
    if (real.isEmpty) return const [];
    HallRecord? best(String label, String unit, int Function(Legend) of) {
      final top = real.reduce((a, b) => of(a) >= of(b) ? a : b);
      final value = of(top);
      if (value <= 0) return null;
      return HallRecord(
        label: label,
        holder: top.name,
        value: value,
        unit: unit,
      );
    }

    return [
      for (final r in [
        best(tr('通算ゴール', 'Career goals'), 'G', (l) => l.goals),
        best(tr('通算出場', 'Career appearances'), tr('試合', ' apps'), (l) => l.appearances),
        best(tr('タイトル', 'Titles'), tr('冠', ' titles'), (l) => l.titles),
        best(tr('ピーク総合力', 'Peak overall'), '', (l) => l.peakOverall),
      ])
        ?r,
    ];
  }

  /// その選手が持っている歴代の記録。引退した直後に「更新した」と言うため。
  List<HallRecord> recordsHeldBy(Legend legend) => [
    for (final r in records)
      if (legend.whatIf == null && r.holder == legend.name) r,
  ];

  /// 次のキャリアで、その役に据えられる選手。
  ///
  /// **新しく引退した人から先に見る**（`legends` は新しい順）。
  /// 古い記録ほど出にくくなるが、40人の中から均等に引くと
  /// 「さっき引退させた選手」が出る確率が 1/40 になって、繋がりが感じられない。
  Legend? castFor(bool Function(Legend) fits) {
    for (final legend in legends) {
      if (legend.whatIf == null && fits(legend)) return legend;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'cleared': cleared.toList(),
    'legacyPoints': legacyPoints,
    'legends': [for (final l in legends) l.toJson()],
  };

  factory Hall.fromJson(Map<String, dynamic>? json) => Hall(
    legends: [
      for (final l in (json?['legends'] as List? ?? const []))
        Legend.fromJson(l as Map<String, dynamic>),
    ],
    legacyPoints: json?['legacyPoints'] as int? ?? 0,
    // 挑戦を持たせる前に保存した殿堂は、残っている選手から読み直す。
    cleared: {
      for (final c in (json?['cleared'] as List? ?? const [])) c as String,
      for (final l in (json?['legends'] as List? ?? const []))
        for (final c in challengesOf(
          Legend.fromJson(l as Map<String, dynamic>),
        ))
          c.name,
    },
  );
}
