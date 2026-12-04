import '../l10n/lang.dart';
import '../models/career.dart';
import 'formulas.dart';

/// 悪い季の種類。
enum BadSeason {
  frozenOut(Say('構想外', 'out of the plans')),
  noApps(Say('無出場', 'no appearances')),
  relegated(Say('降格', 'relegation')),
  poorRating(Say('低い評価', 'poor ratings'));

  const BadSeason(this._label);
  final Say _label;
  String get label => _label.t;
}

/// **市場は悪い季を覚えている**（2026-12-04、1.3.0 の B）。
///
/// 以前は落ちても必ず1季で戻った（`recover_sim`: 構想外のあと翌季に戻る、
/// 降格も9割が翌季に戻る）。このゲームで本当に戻らないのは重傷だけで、
/// 悪い季を過ごしても翌年の話は何も変わらなかった。
///
/// 構想外・無出場・降格・低い評価の季を、**市場が2季（30歳からは3季）覚える**。
/// 覚えている季1つにつき、声がかかる先が [Formulas.stainReach] 下がり、
/// 年俸が [Formulas.stainSalary] 削られる。画面にも理由を出す。
class MarketMemory {
  const MarketMemory(this.seasons);

  /// 覚えられている悪い季。新しい順。季ごとに理由は1つ（重いほう）。
  final List<({int year, BadSeason kind})> seasons;

  int get count => seasons.length;
  bool get isEmpty => seasons.isEmpty;

  /// 声がかかる先が下がるぶん。
  int get reachPenalty =>
      (count * Formulas.stainReach).clamp(0, Formulas.stainReachMax);

  /// 年俸に掛かる倍率。
  double get salaryFactor => 1 - count * Formulas.stainSalary;

  /// 何季覚えているか。30歳からは長くなる。
  static int windowFor(int age) => age >= Formulas.stainLongAge
      ? Formulas.stainSeasonsLong
      : Formulas.stainSeasons;

  /// 終えた季から数える。**今季はシーズンが終わってから数える**——
  /// 途中だと出場が0で「無出場の季」に見えてしまう（測って見つけた）。
  ///
  /// [relegatedNow] は今季の降格（判定はエンジンが持つので外から渡す）。
  static MarketMemory of(CareerState state, {bool relegatedNow = false}) {
    final window = windowFor(state.player.age);
    final out = <({int year, BadSeason kind})>[];
    final finished = state.seasonFinished;
    if (finished) {
      final now = kindOf(
        frozenOut: state.frozenOut,
        appearances: state.seasonStats.appearances,
        averageRating: state.seasonStats.averageRating,
        relegated: relegatedNow,
        onLoan: state.onLoan,
      );
      if (now != null) out.add((year: state.year, kind: now));
    }
    final past = state.history.reversed.take(finished ? window - 1 : window);
    for (final r in past) {
      final k = kindOf(
        frozenOut: r.frozenOut,
        appearances: r.stats.appearances,
        averageRating: r.stats.averageRating,
        relegated: r.relegated,
        onLoan: r.onLoan,
      );
      if (k != null) out.add((year: r.year, kind: k));
    }
    return MarketMemory(out);
  }

  /// その季が悪い季か。重い順に1つだけ返す。
  static BadSeason? kindOf({
    required bool frozenOut,
    required int appearances,
    required double averageRating,
    required bool relegated,
    required bool onLoan,
  }) {
    if (frozenOut) return BadSeason.frozenOut;
    // ローンの季は、出られる場所へ行った季。無出場には数えない。
    if (appearances == 0 && !onLoan) return BadSeason.noApps;
    if (relegated) return BadSeason.relegated;
    if (appearances >= Formulas.transferOfferAppearances &&
        averageRating < Formulas.stainRating) {
      return BadSeason.poorRating;
    }
    return null;
  }

  /// 画面に出す一文。覚えている季が無ければ null。
  String? get label {
    if (isEmpty) return null;
    final parts = seasons.map(
      (s) => tr('${s.year}年の${s.kind.label}', '${s.year} ${s.kind.label}'),
    );
    return tr(
      '市場は${parts.join('・')}を覚えている。声がかかる先が$reachPenalty下がり、'
          '年俸は${((1 - salaryFactor) * 100).round()}%低く出る。',
      'The market remembers ${parts.join(', ')}. Offers reach $reachPenalty lower '
          'and come in ${((1 - salaryFactor) * 100).round()}% cheaper.',
    );
  }
}
