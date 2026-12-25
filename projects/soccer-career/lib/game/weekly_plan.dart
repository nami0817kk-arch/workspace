import 'dart:math';

import '../l10n/lang.dart';
import 'origins.dart';
import '../models/career.dart';
import '../models/development.dart';
import '../models/objective.dart';
import '../models/season.dart';
import '../models/training.dart';
import '../models/traits.dart';
import 'formulas.dart';
import 'match_engine.dart';

/// 今週やることの重み。上ほど先に出す。
enum WeekFocus {
  /// 離脱中。試合も練習もできない。
  injured,

  /// 疲れが残っている。休むほうが試合に効く。
  rest,

  /// 相手の戦い方が、自分の手を潰しにくる。
  matchup,

  /// 監督の期待に届いていない。
  objective,

  /// 特にどうということはない。積み上げる週。
  steady,
}

/// 「今週なにをするか」を、次の相手・監督の期待・体の状態から1つに絞る。
///
/// 練習は育成タブ、相手はクラブタブ、監督の期待は試合タブと、
/// 判断に要るものが3か所に散っていた。決めるのは1つなので、
/// 決める場所に材料を集める。
class WeekPlan {
  const WeekPlan({
    required this.focus,
    required this.headline,
    required this.reason,
    this.suggested,
  });

  final WeekFocus focus;

  /// 一言。「疲れが残っている」など。
  final String headline;

  /// なぜそう言えるのか。数字で書く。
  final String reason;

  /// 一手で切り替えられる練習。無ければ null。
  final TrainingMenu? suggested;

  /// これ以下のコンディションなら、練習より休養を勧める。
  static const int tiredCondition = 48;

  static WeekPlan of(CareerState state) {
    if (state.suspended) {
      return WeekPlan(
        focus: WeekFocus.injured,
        headline: tr('出場停止', 'Suspended'),
        reason:
            tr('あと${state.suspension}試合は出られない。'
            '練習はできるので、戻ったときのために積んでおく。', 'You cannot play for another ${state.suspension} match(es). You can still train, so build for when you are back.'),
      );
    }
    if (state.injured) {
      final injury = state.injury!;
      return WeekPlan(
        focus: WeekFocus.injured,
        headline: tr('離脱中', 'Out injured'),
        reason: tr('${injury.name}。あと${injury.matchesOut}試合は戻れない。', '${injury.name}. ${injury.matchesOut} match(es) until you are back.'),
      );
    }

    final condition = state.player.condition;
    if (condition <= tiredCondition) {
      final loss =
          (Formulas.conditionBaseline - condition) *
          Formulas.conditionChanceSlope *
          100;
      return WeekPlan(
        focus: WeekFocus.rest,
        headline: tr('疲れが残っている', 'Still carrying fatigue'),
        reason:
            tr('コンディション$condition。'
            'このまま出ると、どの手も ${loss.toStringAsFixed(1)}% 通りにくい。', 'Condition $condition. Play like this and every move is ${loss.toStringAsFixed(1)}% less likely to come off.'),
        suggested: TrainingMenu.lightWork,
      );
    }

    // 次の相手が潰しにくる能力。慣れているぶんは戻る。
    if (!state.seasonFinished) {
      final opponent = state.opponentFor(state.matchday);
      final style = ClubStyle.of(opponent);
      // **判定と同じ定数から出す。** −0.05 と手で書いてあって、
      // 実際の判定は −0.08 だった（`styleMismatch` を深くしたときに
      // ここだけ古くなった）。表示と判定の食い違いは、このゲームで
      // 一番やってはいけないこと。
      final penalty =
          (-Formulas.styleMismatch +
              state.development.adaptationFor(
                style,
                factor: state.player.traits.adaptationFactor,
              )) *
          100;
      final menu = TrainingMenu.forKey(style.hardFor);
      return WeekPlan(
        focus: WeekFocus.matchup,
        headline: tr('${opponent.name}は${style.label}', '${opponent.name} play ${style.label}'),
        reason:
            tr('${style.description}。'
            '${style.hardFor.label}の局面が ${penalty.toStringAsFixed(1)}% 通りにくい'
            '（${state.development.faced[style] ?? 0}回戦って慣れてきたぶんを含む）。'
            '${style.openFor.label}は +'
            '${(Formulas.styleOpening * 100).toStringAsFixed(0)}%。', '${style.description}. ${style.hardFor.label} moves are ${penalty.toStringAsFixed(1)}% less likely to come off (including what you have got used to over ${plural(state.development.faced[style] ?? 0, 'meeting')}). ${style.openFor.label} is +${(Formulas.styleOpening * 100).toStringAsFixed(0)}%.'),
        suggested: menu.availableFor(state.player.position) ? menu : null,
      );
    }

    final objective = state.objective;
    if (objective != null) {
      final stats = state.seasonStats;
      if (!objective.achieved(stats)) {
        return WeekPlan(
          focus: WeekFocus.objective,
          headline: tr('監督の期待に届いていない', 'Short of what the manager expects'),
          reason: _objectiveGap(objective, stats),
        );
      }
    }

    return WeekPlan(
      focus: WeekFocus.steady,
      headline: tr('積み上げる週', 'A week to build'),
      reason: tr('急ぎの用は無い。伸ばしたい能力に時間を使える。', 'Nothing urgent. You can spend the time on what you want to improve.'),
    );
  }

  static String _objectiveGap(SeasonObjective objective, SeasonStats stats) {
    final parts = <String>[];
    if (stats.appearances < objective.appearances) {
      parts.add(tr('出場 あと${objective.appearances - stats.appearances}試合', 'Appearances ${objective.appearances - stats.appearances} to go'));
    }
    if (stats.goals + stats.assists < objective.contributions) {
      parts.add(
        tr('得点関与 あと${objective.contributions - stats.goals - stats.assists}', 'Goals and assists ${objective.contributions - stats.goals - stats.assists} to go'),
      );
    }
    if (stats.averageRating < objective.rating) {
      parts.add(tr('平均評価 ${objective.rating.toStringAsFixed(2)} に届いていない', 'Average rating short of ${objective.rating.toStringAsFixed(2)}'));
    }
    return tr('${parts.join('・')}。3つのうち2つで達成。', '${parts.join(' - ')}. Two of the three is enough.');
  }
}

/// 次節、先発できそうか。
///
/// 出場機会は評価点・監督の信頼・方針・競争相手で決まるが、その式は
/// どこにも出ていなかった。落ちた理由が分からないまま数試合が過ぎるのが
/// 一番きつい。判定と同じ式（[MatchEngine.decideAppearance]）から出す。
class SelectionOutlook {
  const SelectionOutlook({
    required this.likely,
    required this.average,
    required this.bonus,
    required this.forgiveness,
    this.decisive = 0,
    this.debut = false,
    this.outOfSquad = false,
    this.frozenOut = false,
    this.reserve = false,
  });

  /// 強豪ユースの控えとして、まだ途中からしか出られないか。
  final bool reserve;

  /// 見込み。ローテーションで前後するので「必ず」ではない。
  final Appearance likely;

  /// 直近の評価点の平均（下駄を含まない素の値）。
  final double average;

  /// 監督の信頼・方針・競争相手ぶんの下駄（決めているぶんも含む）。
  final double bonus;

  /// 外れ続けているぶんの情け。
  final double forgiveness;

  /// まだ評価点が付いていないか。
  final bool debut;

  /// 登録メンバーから外れているか。評価点とは別の理由で出られない。
  final bool outOfSquad;

  /// 監督の構想から外れているか。
  final bool frozenOut;

  /// 判定に使われる値。
  double get effective => average + bonus + forgiveness;

  /// そのうち「直近で試合を動かした」ぶん。
  ///
  /// 下駄の合計だけを出すと、監督の信頼で上がっているのか
  /// 決めているから上がっているのかが区別できない。
  final double decisive;

  static SelectionOutlook of(CareerState state, {required double bonus}) {
    // 出られない理由は評価点より先に来る。`startNextMatch` と同じ順で見る。
    // ここを飛ばしていたので、離脱中でも「先発の見込み」と出ていた
    // （headline の injured / suspended にそもそも到達しなかった）。
    if (state.suspended || state.injured) {
      return SelectionOutlook(
        likely: state.suspended ? Appearance.suspended : Appearance.injured,
        average: 0,
        bonus: 0,
        forgiveness: 0,
        outOfSquad: false,
      );
    }
    if (!state.squadStatus.canPlay) {
      return const SelectionOutlook(
        likely: Appearance.benched,
        average: 0,
        bonus: 0,
        forgiveness: 0,
        outOfSquad: true,
      );
    }
    // 構想外。評価点では戻せない。`startNextMatch` と同じ順で見る。
    if (state.frozenOut) {
      return const SelectionOutlook(
        likely: Appearance.benched,
        average: 0,
        bonus: 0,
        forgiveness: 0,
        frozenOut: true,
      );
    }
    final rated = state.leagueResults
        .where((r) => r.rating != null)
        .map((r) => r.rating!)
        .toList();
    final bench = Origins.startsOnBench(state);
    if (rated.isEmpty && !bench) {
      return const SelectionOutlook(
        likely: Appearance.start,
        average: 0,
        bonus: 0,
        forgiveness: 0,
        debut: true,
      );
    }
    // 判定と同じ式。試合数が足りないぶんは基準点で埋まっている。
    final average = MatchEngine.formAverage(rated);
    final forgiveness = min(
      MatchEngine.idleRun(state.leagueResults) * Formulas.benchRecoveryPerMatch,
      Formulas.benchRecoveryMax,
    );
    return SelectionOutlook(
      reserve: bench,
      likely: bench
          ? Appearance.sub
          : MatchEngine.decideAppearance(state.leagueResults, bonus: bonus),
      average: average,
      bonus: bonus,
      forgiveness: forgiveness,
      decisive: MatchEngine.decisiveBonus(
        state.leagueResults,
        state.player.position,
      ),
      debut: false,
    );
  }

  /// 画面に出す一言。
  String get headline => frozenOut
      ? tr('構想外', 'Frozen out')
      : switch (likely) {
          Appearance.start => tr('先発の見込み', 'Likely to start'),
          Appearance.sub => tr('途中出場の見込み', 'Likely off the bench'),
          Appearance.benched => tr('ベンチ外の見込み', 'Likely out of the squad'),
          Appearance.injured => tr('出られない', 'Cannot play'),
          Appearance.suspended => tr('出場停止', 'Suspended'),
        };

  /// なぜそうなるのか。数字で書く。
  String get reason {
    if (likely == Appearance.suspended) return tr('出場停止が明けるまで出られない。', 'You cannot play until the suspension is served.');
    if (likely == Appearance.injured) return tr('離脱中。治るまで出られない。', 'Out injured. You cannot play until it heals.');
    if (outOfSquad) return tr('登録メンバーから外れている。評価点では戻せない。', 'You are out of the registered squad. Ratings will not get you back.');
    if (frozenOut) {
      return tr('監督の構想から外れている。出られないので評価点も付かない。'
          '監督が代わるか、移籍するか、ピッチの外で歩み寄るしかない。', 'The manager has no plans for you. You cannot play, so no ratings either. Only a new manager, a transfer, or making peace off the pitch will change it.');
    }
    if (reserve) {
      return tr(
        '強豪ユースの控えとして入った。最初の${Formulas.originBenchMatches}節は途中から出る。',
        'You came in as a reserve. For the first ${Formulas.originBenchMatches} rounds you come off the bench.',
      );
    }
    if (debut) return tr('まだ評価点が付いていない。デビュー戦は必ず先発する。', 'No ratings yet. You always start your debut.');
    final parts = <String>[
      tr('直近${Formulas.formWindow}試合の平均 ${average.toStringAsFixed(2)}', 'Last ${Formulas.formWindow} matches, average ${average.toStringAsFixed(2)}'),
    ];
    if (bonus.abs() >= 0.01) {
      parts.add(
        tr('${bonus > 0 ? '信頼と序列で +' : '信頼と序列で '}'
        '${bonus.toStringAsFixed(2)}', '${bonus > 0 ? 'Trust and pecking order +' : 'Trust and pecking order '}${bonus.toStringAsFixed(2)}'),
      );
    }
    if (forgiveness >= 0.01) {
      parts.add(tr('外れているぶん +${forgiveness.toStringAsFixed(2)}', 'Out of the side, so +${forgiveness.toStringAsFixed(2)}'));
    }
    return tr('${parts.join('・')}。'
        '先発の線は ${Formulas.benchThreshold.toStringAsFixed(1)}、'
        'ベンチ入りの線は ${Formulas.squadThreshold.toStringAsFixed(1)}。', '${parts.join(' - ')}. The line to start is ${Formulas.benchThreshold.toStringAsFixed(1)}, and to make the bench ${Formulas.squadThreshold.toStringAsFixed(1)}.');
  }
}
