import '../l10n/lang.dart';
import 'club.dart';
import 'competition.dart';
import 'cup.dart';

/// 大会のどこに居るか。**1つずつ順に進む。**
enum WorldCupPhase {
  /// 発表の日。
  announcement,

  /// 合宿（背番号と役割）。
  camp,

  /// 次の試合を待っている。
  play,

  /// 決勝トーナメントの前の晩。
  eve,

  /// 帰国の日。
  home,

  /// 選ばれなかった夏。
  summer,

  /// 終わった。4年後の発表で触れるので、次の大会まで残す。
  done,
}

/// 選ばれなかった夏の過ごし方。
enum WorldCupSummer {
  watch(
    Say('家で見る', 'Watch it at home'),
    Say('気持ちが戻る', 'Morale recovers'),
    Say(
      '全試合を見た。自分ならどう動いたか、そればかり考えていた。',
      'You watched every game, thinking only about what you would have done.',
    ),
    Say('4年前は、家のテレビで見ていた。', 'Four years ago you watched it on television.'),
  ),
  train(
    Say('練習する', 'Train'),
    Say('経験点が入るが、疲れが残る', 'Experience, but you carry the fatigue'),
    Say(
      '誰も居ないグラウンドで、ひと夏を走った。',
      'You ran the whole summer on an empty pitch.',
    ),
    Say('4年前は、誰も居ないグラウンドを走っていた。', 'Four years ago you were running on an empty pitch.'),
  ),
  pundit(
    Say('解説の仕事を受ける', 'Work as a pundit'),
    Say('知名度が上がるが、気持ちは沈む', 'Fame, but it hurts'),
    Say(
      'スタジオから試合を伝えた。言葉は褒められた。立ちたかったのは、そこではない。',
      'You called the games from a studio. People liked it. It was not where you wanted to be.',
    ),
    Say('4年前は、スタジオから試合を伝えていた。', 'Four years ago you were calling games from a studio.'),
  );

  const WorldCupSummer(this._label, this._effect, this._scene, this._later);

  final Say _label;
  final Say _effect;
  final Say _scene;
  final Say _later;

  String get label => _label.t;
  String get effect => _effect.t;
  String get scene => _scene.t;

  /// 4年後の発表で触れる1行。
  String get later => _later.t;
}

/// 前の晩の過ごし方。
enum WorldCupEve {
  rest(Say('早く眠る', 'Go to bed early'), Say('コンディション +6', 'Condition +6')),
  talk(Say('仲間と話す', 'Talk with the others'), Say('気持ち +4', 'Morale +4'));

  const WorldCupEve(this._label, this._effect);

  final Say _label;
  final Say _effect;

  String get label => _label.t;
  String get effect => _effect.t;
}

/// 大会で戦った1試合。
class WorldCupGame {
  const WorldCupGame({
    required this.round,
    required this.opponentId,
    required this.scored,
    required this.conceded,
    this.advanced,
    this.sentOff = false,
    this.rating,
  });

  final CupRound round;
  final String opponentId;
  final int scored;
  final int conceded;

  /// 勝ち上がったか。1次リーグでは null。
  final bool? advanced;
  final bool sentOff;
  final double? rating;

  /// 同点のまま PK戦で決まったか。
  bool get onPenalties => advanced != null && scored == conceded;

  Map<String, dynamic> toJson() => {
    'round': round.name,
    'opponentId': opponentId,
    'scored': scored,
    'conceded': conceded,
    'advanced': advanced,
    'sentOff': sentOff,
    'rating': rating,
  };

  static WorldCupGame fromJson(Map<String, dynamic> json) => WorldCupGame(
    round: CupRound.values.byName(json['round'] as String),
    opponentId: json['opponentId'] as String,
    scored: json['scored'] as int,
    conceded: json['conceded'] as int,
    advanced: json['advanced'] as bool?,
    sentOff: json['sentOff'] as bool? ?? false,
    rating: (json['rating'] as num?)?.toDouble(),
  );
}

/// 世界大会の1回ぶん（2.0 の F）。進めるのは `WorldCupEngine`。
class WorldCup {
  WorldCup({
    required this.year,
    required this.selected,
    required this.group,
    this.phase = WorldCupPhase.announcement,
    this.number = 0,
    this.starter = false,
    this.round = CupRound.group,
    this.opponentId = '',
    List<WorldCupGame>? games,
    this.stage = WorldCupStage.none,
    this.summer,
    this.before,
  }) : games = games ?? [];

  final int year;
  final bool selected;

  /// 1次リーグの4か国。先頭が自分の国。
  final List<TableRow> group;
  WorldCupPhase phase;
  int number;
  bool starter;
  CupRound round;
  String opponentId;
  final List<WorldCupGame> games;

  /// いま負けたらこの成績になる、という段。
  WorldCupStage stage;
  WorldCupSummer? summer;

  /// 前の大会で落ちていたら、その夏の過ごし方。
  final WorldCupSummer? before;

  bool get running => phase != WorldCupPhase.done;

  /// 順位どおりに並べた表。
  List<TableRow> get standings => [...group]
    ..sort((a, b) {
      final points = b.points - a.points;
      if (points != 0) return points;
      final gap = b.goalDifference - a.goalDifference;
      return gap != 0 ? gap : b.goalsFor - a.goalsFor;
    });

  /// 32強の「1回戦」は、この大会では「ラウンド32」と呼ぶ。
  static String roundLabel(CupRound round) => switch (round) {
    CupRound.group => tr('1次リーグ', 'Group stage'),
    CupRound.round32 => tr('ラウンド32', 'Round of 32'),
    CupRound.round16 => tr('ラウンド16', 'Round of 16'),
    _ => round.label,
  };

  /// 次の試合の名前。
  String get nextLabel => round == CupRound.group
      ? tr('1次リーグ 第${games.length + 1}戦', 'Group stage, game ${games.length + 1}')
      : roundLabel(round);

  Map<String, dynamic> toJson() => {
    'year': year,
    'selected': selected,
    'group': [for (final r in group) r.toJson()],
    'phase': phase.name,
    'number': number,
    'starter': starter,
    'round': round.name,
    'opponentId': opponentId,
    'games': [for (final g in games) g.toJson()],
    'stage': stage.name,
    'summer': summer?.name,
    'before': before?.name,
  };

  /// **読めなければ null。** 大会だけ捨てて、キャリアは壊さない
  /// （季末の途中で捨てても、`resolveSeasonEnd` が結果を振って埋める）。
  static WorldCup? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    try {
      WorldCupSummer? summer(String key) => WorldCupSummer.values
          .where((s) => s.name == raw[key])
          .firstOrNull;
      return WorldCup(
        year: raw['year'] as int,
        selected: raw['selected'] as bool,
        group: [
          for (final r in raw['group'] as List)
            TableRow.fromJson(r as Map<String, dynamic>),
        ],
        phase: WorldCupPhase.values.byName(raw['phase'] as String),
        number: raw['number'] as int? ?? 0,
        starter: raw['starter'] as bool? ?? false,
        round: CupRound.values.byName(raw['round'] as String),
        opponentId: raw['opponentId'] as String? ?? '',
        games: [
          for (final g in raw['games'] as List)
            WorldCupGame.fromJson(g as Map<String, dynamic>),
        ],
        stage: WorldCupStage.values.byName(raw['stage'] as String),
        summer: summer('summer'),
        before: summer('before'),
      );
    } catch (_) {
      return null;
    }
  }
}
