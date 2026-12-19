import 'corner_routine.dart';
import 'opposition_plan.dart';
import 'enum_json.dart';
import 'formation.dart';
import 'player.dart';
import 'player_stub.dart';
import 'tactic_preset.dart';
import 'training_focus.dart';
import '../l10n/tr.dart';

/// 保存できる戦術プリセットの上限数。
const int maxTacticPresets = 5;

/// チーム全体の姿勢(メンタリティ)。攻撃的なほどチャンスは増えるが
/// 守備のリスクも増え、守備的なほどその逆になる(合計の期待値は概ね
/// 中立で、相手・状況に応じた使い分けに意味を持たせる)。
enum TeamMentality {
  veryDefensive,
  defensive,
  balanced,
  attacking,
  veryAttacking
}

extension TeamMentalityInfo on TeamMentality {
  String get label => switch (this) {
        TeamMentality.veryDefensive => Tr.pick('超守備的', 'Very defensive'),
        TeamMentality.defensive => Tr.pick('守備的', 'Defensive'),
        TeamMentality.balanced => Tr.pick('バランス', 'Balanced'),
        TeamMentality.attacking => Tr.pick('攻撃的', 'Attacking'),
        TeamMentality.veryAttacking => Tr.pick('超攻撃的', 'Very attacking'),
      };

  String get description => switch (this) {
        TeamMentality.veryDefensive => Tr.pick('守備を最優先。攻撃力-12% / 守備力+10%',
            'Defence above all. Attack -12% / Defence +10%'),
        TeamMentality.defensive => Tr.pick('やや守備寄り。攻撃力-6% / 守備力+5%',
            'Slightly cautious. Attack -6% / Defence +5%'),
        TeamMentality.balanced => Tr.pick('攻守のバランスを取る標準の姿勢',
            'The balanced default, weighing attack against defence'),
        TeamMentality.attacking => Tr.pick('やや攻撃寄り。攻撃力+6% / 守備力-5%',
            'Slightly positive. Attack +6% / Defence -5%'),
        TeamMentality.veryAttacking => Tr.pick('攻撃に全振り。攻撃力+12% / 守備力-10%',
            'Everything forward. Attack +12% / Defence -10%'),
      };

  double get attackFactor => switch (this) {
        TeamMentality.veryDefensive => 0.88,
        TeamMentality.defensive => 0.94,
        TeamMentality.balanced => 1.0,
        TeamMentality.attacking => 1.06,
        TeamMentality.veryAttacking => 1.12,
      };

  double get defenseFactor => switch (this) {
        TeamMentality.veryDefensive => 1.10,
        TeamMentality.defensive => 1.05,
        TeamMentality.balanced => 1.0,
        TeamMentality.attacking => 0.95,
        TeamMentality.veryAttacking => 0.90,
      };
}

/// チームの戦術スタイル(攻撃の組み立て方の型)。スカッドの適性
/// (関連能力値)が高いほど効果が大きく、スタイル間には相性がある
/// (詳細は StyleEngine)。柔軟(flexible)は補正なし・相性なしの中立。
enum TacticalStyle {
  flexible,
  possession,
  gegenpress,
  counter,
  longBall,
  wingPlay,
}

extension TacticalStyleInfo on TacticalStyle {
  String get label => switch (this) {
        TacticalStyle.flexible => Tr.pick('柔軟', 'Flexible'),
        TacticalStyle.possession => Tr.pick('ポゼッション', 'Possession'),
        TacticalStyle.gegenpress => Tr.pick('ゲーゲンプレス', 'Gegenpress'),
        TacticalStyle.counter => Tr.pick('カウンター', 'Counter-attack'),
        TacticalStyle.longBall => Tr.pick('ロングボール', 'Direct'),
        TacticalStyle.wingPlay => Tr.pick('ウイングプレー', 'Wing play'),
      };

  String get description => switch (this) {
        TacticalStyle.flexible => Tr.pick('型を決めず相手に合わせる。補正も弱点もない中立スタイル',
            'No fixed shape; you adapt to the opponent. A neutral style with neither bonus nor weakness.'),
        TacticalStyle.possession => Tr.pick('ボールを保持して主導権を握る。パス・テクニック・視野が生命線',
            'Keep the ball and dictate. Passing, technique and vision are everything.'),
        TacticalStyle.gegenpress => Tr.pick('失った瞬間に前から奪い返す。労働量・スタミナ・積極性が必要',
            'Win it back the moment you lose it. Demands work rate, stamina and aggression.'),
        TacticalStyle.counter => Tr.pick('受けて裏の一撃で仕留める。スピード・オフザボール・予測が武器',
            'Absorb, then kill on the break. Pace, movement off the ball and anticipation are the weapons.'),
        TacticalStyle.longBall => Tr.pick('長いボールで最前線へ届ける。ヘディング・強さ・ジャンプ力が土台',
            'Long balls to the front line. Built on heading, strength and jumping reach.'),
        TacticalStyle.wingPlay => Tr.pick('サイドを起点に崩す。クロス・ドリブル・スピードで勝負',
            'Break them down from wide. Crossing, dribbling and pace decide it.'),
      };
}

class Team {
  final String id;
  String name;
  List<Player> players;
  Formation formation;

  /// 現在の先発11人（Player.id）。フォーメーションの人数配分と一致する。
  List<String> startingXI;

  /// 個別方針を設定していない選手に適用されるチーム既定のトレーニング方針。
  TrainingFocus defaultTrainingFocus;

  /// トレーニングの強度(軽め/通常/追い込み)。成長速度と疲労・怪我リスクの
  /// トレードオフを調整する。
  TrainingIntensity trainingIntensity;

  /// 週の中で重点的にトレーニングを行う曜日(1=月〜5=金、既定は火曜)。
  /// カレンダー画面での表示専用で、試合日と重ならない前提。
  int trainingDayOfWeek;

  /// 有効にすると、毎節の進行時に未実施であれば自動的に週次トレーニングを
  /// 実施する(既定の方針・強度に従う)。
  bool autoTrainingEnabled;

  /// プレッシングの強度（0-100）。高いほど守備が強まるが疲労が増えやすい。
  int pressing;

  /// 守備ラインの高さ（0-100）。高いほど攻撃的だが裏を突かれやすい。
  int lineHeight;

  /// チーム全体の姿勢(メンタリティ)。旧セーブはバランス扱い。
  TeamMentality mentality;

  /// 新しくゲームを始めたとき、いま使っている布陣に与える習熟度。
  ///
  /// 満点にはしない。開幕直後から完成された状態だと、習熟度が上がっていく
  /// 手応えが無くなる。
  static const int familiarityStartForCurrent = 70;

  /// 習熟度が最低のときにチーム力へ掛かる係数。
  ///
  /// 0 と 100 の差を12%に収めてある。ここを大きくすると布陣変更が
  /// 事実上できなくなり、小さくすると入れた意味が無くなる。
  static const double familiarityFloorFactor = 0.88;

  /// 対戦相手への対策指示。試合ごとに選び直す。
  OppositionPlan oppositionPlan;

  /// コーナーキックの狙い。手持ちの選手に合うものを選ぶ。
  CornerRoutine cornerRoutine;

  /// フォーメーションごとの習熟度(0-100)。
  ///
  /// 新しい布陣はすぐには機能しない。毎週の練習と試合で馴染んでいき、
  /// 使わない布陣は少しずつ忘れる。シーズン途中で戦術を変えることに
  /// 代償が生まれ、選ぶ判断に重みが出る。
  Map<Formation, int> formationFamiliarity;

  /// 戦術スタイル。旧セーブは柔軟(中立)扱い。
  TacticalStyle tacticalStyle;

  /// 攻撃の幅（0-100）。高いほどサイドを広く使い攻撃力が上がるが、中央の守備が薄くなる。
  int width;

  /// プレーのテンポ（0-100）。高いほど攻撃的だが疲労が溜まりやすい。
  int tempo;

  /// キャプテン・副キャプテンの選手ID(未指名の場合はnull)。
  String? captainId;
  String? viceCaptainId;

  /// セットプレー担当の選手ID(未指名の場合はnull)。指名されていれば
  /// 該当する場面で優先的にボールに関わる(PK・FKは優先的に打ち、
  /// CKはキッカーの精度がチャンスの質に反映される)。
  String? penaltyTakerId;
  String? freeKickTakerId;
  String? cornerTakerId;

  /// 相手の攻撃時の要注意選手(キープレイヤー)にマンマークを付ける自チームの
  /// 選手ID(未指名の場合はnull)。マーク対象は試合ごとにスカウティングレポートの
  /// キープレイヤーとして動的に決まる。マーカーが出場している間、相手キー
  /// プレイヤーの攻撃力への貢献が抑えられる。
  String? manMarkerId;

  /// 相手のセットプレー(コーナーキック・フリーキック)を守る担当の選手ID
  /// (未指名の場合はnull)。指名されていて出場している場合、ヘディング・
  /// ジャンプ力に応じて相手のセットプレー由来のチャンスの質を下げる。
  String? setPieceDefenderId;

  /// 逃げ切りモード。有効にすると自チームの攻撃力がやや下がる代わりに
  /// 守備が安定し、時間を使うぶん疲労の蓄積も抑えられる。リードした
  /// 終盤の采配として使う想定。
  bool timeWastingMode;

  /// 監督が「リードしている終盤は逃げ切る」考え方か。試合の終盤の区間
  /// ([MatchEngine.lateHoldFromMinute]分以降)をリードして迎えたときだけ、
  /// その区間を逃げ切りモードで戦う。監督が毎節決める(ManagerTactics)。
  bool holdLeadLate;

  /// 保存済みの戦術プリセット(最大[maxTacticPresets]件)。
  List<TacticPreset> tacticPresets;

  /// デプスチャートの手動並び替え結果(Position.name → 選手IDの優先順)。
  /// 未設定のポジションは総合力順で自動表示する。
  Map<String, List<String>> depthChartOrder;

  /// 戦術ミーティングの再実施までの残り週数(0なら実施可能)。連発による
  /// 効果の形骸化を防ぐためのクールダウン。
  int tacticalMeetingCooldownWeeks;

  /// 選手を持たないチームの強度。他ディビジョンのチームはセーブ容量のために
  /// 選手データを保存しないので、[overallRating]の代わりにこの値を使う
  /// (詳細は`SaveGame.otherDivisionLeagues`の宣言直下)。
  /// 選手を持つチームでは使われない。
  int? retainedOverall;

  Team({
    required this.id,
    required this.name,
    required this.players,
    this.retainedOverall,
    this.formation = Formation.f442,
    List<String>? startingXI,
    this.defaultTrainingFocus = TrainingFocus.balanced,
    this.trainingIntensity = TrainingIntensity.normal,
    this.trainingDayOfWeek = DateTime.tuesday,
    this.autoTrainingEnabled = false,
    this.pressing = 50,
    this.lineHeight = 50,
    this.mentality = TeamMentality.balanced,
    this.tacticalStyle = TacticalStyle.flexible,
    this.width = 50,
    this.tempo = 50,
    this.captainId,
    this.viceCaptainId,
    this.penaltyTakerId,
    this.freeKickTakerId,
    this.cornerTakerId,
    this.manMarkerId,
    this.setPieceDefenderId,
    this.timeWastingMode = false,
    this.holdLeadLate = false,
    List<TacticPreset>? tacticPresets,
    Map<String, List<String>>? depthChartOrder,
    this.tacticalMeetingCooldownWeeks = 0,
    this.cornerRoutine = CornerRoutine.farPost,
    this.oppositionPlan = OppositionPlan.none,
    Map<Formation, int>? formationFamiliarity,
  })  : startingXI = startingXI ?? [],
        tacticPresets = tacticPresets ?? [],
        depthChartOrder = depthChartOrder ?? {},
        // 開始時は「いま使っている布陣だけは仕込み済み」とする。全部0から
        // 始めると、新規開始した瞬間に全チームが機能しなくなる。
        formationFamiliarity = formationFamiliarity ??
            {formation: Team.familiarityStartForCurrent};

  /// いま使っている布陣の習熟度(0-100)。
  int get currentFamiliarity =>
      formationFamiliarity[formation] ?? 0;

  /// 習熟度がチーム力へ掛ける係数(0.88〜1.00)。
  ///
  /// 攻撃力・守備力の両方に同じだけ掛ける。馴染んでいない布陣は、攻めも
  /// 守りもかみ合わない。
  double get familiarityFactor =>
      familiarityFloorFactor +
      (1 - familiarityFloorFactor) * (currentFamiliarity / 100);

  /// 1週ぶん習熟度を進める。使っていない布陣は少しずつ薄れる。
  ///
  /// [coachingBonus]はヘッドコーチの水準(1-8)。良いコーチほど早く仕込める。
  void advanceFamiliarity({int coachingBonus = 1}) {
    final gain = 4 + coachingBonus;
    formationFamiliarity[formation] =
        (currentFamiliarity + gain).clamp(0, 100);
    for (final f in Formation.values) {
      if (f == formation) continue;
      final v = formationFamiliarity[f];
      if (v == null || v <= 0) continue;
      formationFamiliarity[f] = (v - 1).clamp(0, 100);
    }
  }

  int get overallRating {
    // 選手を持たないチーム(他ディビジョン)は保持しておいた強度を返す。
    // ここで0を返すと背面シミュレーションの力量差が壊れる。
    if (players.isEmpty) return retainedOverall ?? 0;
    final sum = players.fold<int>(0, (s, p) => s + p.overall);
    return (sum / players.length).round();
  }

  /// 指定ポジションを主戦場とする選手を、控え順(デプスチャート)の順で返す。
  /// 手動で並び替えた順序があればそれを優先し、未設定なら総合力の高い順。
  /// 並び替え後にチームを離れた選手は自動的に除外され、新加入者は
  /// 総合力順で末尾に追加される。
  List<Player> depthChartFor(Position position) {
    final owned = players.where((p) => p.position == position).toList();
    final overrideIds = depthChartOrder[position.name];
    if (overrideIds == null) {
      owned.sort((a, b) => b.overall.compareTo(a.overall));
      return owned;
    }
    final byId = {for (final p in owned) p.id: p};
    final ordered = <Player>[];
    for (final id in overrideIds) {
      final p = byId.remove(id);
      if (p != null) ordered.add(p);
    }
    final remaining = byId.values.toList()
      ..sort((a, b) => b.overall.compareTo(a.overall));
    ordered.addAll(remaining);
    return ordered;
  }

  /// [includePlayers]をfalseにすると選手データを書き出さず、代わりに
  /// そのときの強度を`retainedOverall`として残す。他ディビジョンのチームに
  /// 使う(セーブの79%がこの選手データだったため)。
  Map<String, dynamic> toJson({bool includePlayers = true}) => {
        'id': id,
        'name': name,
        'formation': formation.name,
        'cornerRoutine': cornerRoutine.name,
        'oppositionPlan': oppositionPlan.name,
        'formationFamiliarity': {
          for (final e in formationFamiliarity.entries) e.key.name: e.value,
        },
        'startingXI': startingXI,
        'defaultTrainingFocus': defaultTrainingFocus.name,
        'trainingIntensity': trainingIntensity.name,
        'trainingDayOfWeek': trainingDayOfWeek,
        'autoTrainingEnabled': autoTrainingEnabled,
        'pressing': pressing,
        'lineHeight': lineHeight,
        'mentality': mentality.name,
        'tacticalStyle': tacticalStyle.name,
        'width': width,
        'tempo': tempo,
        'captainId': captainId,
        'viceCaptainId': viceCaptainId,
        'penaltyTakerId': penaltyTakerId,
        'freeKickTakerId': freeKickTakerId,
        'cornerTakerId': cornerTakerId,
        'manMarkerId': manMarkerId,
        'setPieceDefenderId': setPieceDefenderId,
        'timeWastingMode': timeWastingMode,
        if (holdLeadLate) 'holdLeadLate': true,
        'tacticPresets': tacticPresets.map((t) => t.toJson()).toList(),
        'depthChartOrder': depthChartOrder,
        'tacticalMeetingCooldownWeeks': tacticalMeetingCooldownWeeks,
        'players':
            includePlayers ? players.map((p) => p.toJson()).toList() : const [],
        // 他の部・他国のクラブは、選手を軽い形で残す([PlayerStub])。
        if (!includePlayers)
          'stubs': players.map(PlayerStub.encode).toList(),
        'retainedOverall': includePlayers ? retainedOverall : overallRating,
      };

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        id: json['id'] as String,
        name: json['name'] as String,
        formation: _parseFormation(json['formation'] as String?),
        // 旧セーブは従来の挙動(ファーで競る)のまま読む。
        cornerRoutine: CornerRoutine.values.firstWhere(
          (r) => r.name == json['cornerRoutine'],
          orElse: () => CornerRoutine.farPost,
        ),
        // 旧セーブは対策なし。従来と挙動が変わらない。
        oppositionPlan: OppositionPlan.values.firstWhere(
          (p) => p.name == json['oppositionPlan'],
          orElse: () => OppositionPlan.none,
        ),
        // 旧セーブには習熟度が無い。null のままにしてコンストラクタに
        // 「いまの布陣は仕込み済み」を作らせる。読み込んだ途端に全チームの
        // 戦術が機能しなくなるのを避ける。
        formationFamiliarity: (json['formationFamiliarity'] as Map?) == null
            ? null
            : {
                for (final f in Formation.values)
                  if ((json['formationFamiliarity'] as Map)[f.name] != null)
                    f: (json['formationFamiliarity'] as Map)[f.name] as int,
              },
        startingXI:
            (json['startingXI'] as List?)?.map((e) => e as String).toList() ??
                [],
        defaultTrainingFocus: enumFromName(
          TrainingFocus.values,
          json['defaultTrainingFocus'] as String?,
          TrainingFocus.balanced,
        ),
        trainingIntensity: enumFromName(
          TrainingIntensity.values,
          json['trainingIntensity'] as String?,
          TrainingIntensity.normal,
        ),
        trainingDayOfWeek:
            json['trainingDayOfWeek'] as int? ?? DateTime.tuesday,
        autoTrainingEnabled: json['autoTrainingEnabled'] as bool? ?? false,
        pressing: json['pressing'] as int? ?? 50,
        lineHeight: json['lineHeight'] as int? ?? 50,
        mentality: enumFromName(
          TeamMentality.values,
          json['mentality'] as String?,
          TeamMentality.balanced,
        ),
        tacticalStyle: enumFromName(
          TacticalStyle.values,
          json['tacticalStyle'] as String?,
          TacticalStyle.flexible,
        ),
        width: json['width'] as int? ?? 50,
        tempo: json['tempo'] as int? ?? 50,
        captainId: json['captainId'] as String?,
        viceCaptainId: json['viceCaptainId'] as String?,
        penaltyTakerId: json['penaltyTakerId'] as String?,
        freeKickTakerId: json['freeKickTakerId'] as String?,
        cornerTakerId: json['cornerTakerId'] as String?,
        manMarkerId: json['manMarkerId'] as String?,
        setPieceDefenderId: json['setPieceDefenderId'] as String?,
        timeWastingMode: json['timeWastingMode'] as bool? ?? false,
        holdLeadLate: json['holdLeadLate'] as bool? ?? false,
        tacticPresets: (json['tacticPresets'] as List?)
                ?.map((e) => TacticPreset.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        depthChartOrder: (json['depthChartOrder'] as Map?)?.map(
              (k, v) => MapEntry(
                k as String,
                (v as List).map((e) => e as String).toList(),
              ),
            ) ??
            {},
        tacticalMeetingCooldownWeeks:
            json['tacticalMeetingCooldownWeeks'] as int? ?? 0,
        // 選手データを持たないセーブ(他ディビジョン)では空になる。旧セーブは
        // 必ず持っているので、そのときは従来どおり選手から強度を計算する。
        players: [
          ...?(json['players'] as List?)
              ?.map((e) => Player.fromJson(e as Map<String, dynamic>)),
          ...?(json['stubs'] as List?)
              ?.map((e) => PlayerStub.decode(e as List<dynamic>)),
        ],
        retainedOverall: json['retainedOverall'] as int?,
      );

  /// 廃止されたフォーメーション名（旧f532など）のセーブでもクラッシュしないようにする。
  static Formation _parseFormation(String? name) {
    if (name == null) return Formation.f442;
    for (final f in Formation.values) {
      if (f.name == name) return f;
    }
    return Formation.f442;
  }
}
