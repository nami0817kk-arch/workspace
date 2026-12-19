import '../l10n/lang.dart';

/// 難しさ。任期を始めるときに選び、途中では変えられない(2026-11-11 仕様)。
///
/// 今ここで効くのは、けが・オーナーの厳しさ・トレードの通りやすさ・GM の格の点。
/// 要求年俸・新人の見立ての幅は、それぞれの仕組みを作るときに足す。
enum Difficulty {
  easy(Say('やさしい', 'Easy'), Say('けがが少なく、オーナーが寛大で、トレードが通りやすい。', 'Fewer injuries, a lenient owner, and trades go through more easily.')),
  normal(Say('ふつう', 'Normal'), Say('基準の難しさ。', 'The standard difficulty.')),
  hard(Say('きびしい', 'Hard'), Say('けがが多く、オーナーが厳しく、トレードが通りにくい。', 'More injuries, a strict owner, and trades are harder to get through.'));

  const Difficulty(this._label, this._text);
  final Say _label, _text;
  String get label => _label.t;
  String get text => _text.t;

  /// 自分のチームのけがの起きやすさ。
  double get injury => const [0.7, 1.0, 1.3][index];

  /// オーナーの信頼が減るときの倍率(増えるときは変えない)。
  double get ownerStrict => const [0.75, 1.0, 1.3][index];

  /// 相手がトレードを受けるのに要る釣り合いの倍率(大きいほど通りにくい)。
  double get tradeHardness => const [0.92, 1.0, 1.1][index];

  /// GM の格の点にかける倍率。
  double get ratingScale => const [0.7, 1.0, 1.5][index];

  static Difficulty fromIndex(Object? i) => i is int && i >= 0 && i < values.length ? values[i] : normal;
}
