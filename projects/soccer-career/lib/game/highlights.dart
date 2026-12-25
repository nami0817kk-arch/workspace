import '../models/career.dart';
import '../models/highlight.dart';
import '../models/season.dart';

/// 名場面を拾う場所。判定には一切効かない。
class Highlights {
  const Highlights._();

  static Highlight of(
    CareerState s,
    HighlightKind kind, {
    MatchResult? result,
    int minute = 0,
    String? clubId,
  }) => Highlight(
    kind: kind,
    year: s.year,
    age: s.player.age,
    clubId: clubId ?? s.club.id,
    matchday: result?.matchday ?? 0,
    opponentId: result?.opponentId ?? '',
    opponentName: result?.opponentName ?? '',
    scored: result?.scored ?? 0,
    conceded: result?.conceded ?? 0,
    goals: result?.goals ?? 0,
    assists: result?.assists ?? 0,
    minute: minute,
  );

  /// その試合の名場面。**1試合に1つだけ**——一番重いものを残す。
  /// 結果を状態に反映した後に呼ぶ。
  static Highlight? fromMatch(CareerState s, MatchResult r) {
    if (!r.appearance.played) return null;
    final totals = s.careerTotals;
    final last = r.goalMinutes.isEmpty ? 0 : r.goalMinutes.last;
    final rival = s.rival;
    final kinds = [
      if (r.wonFinal) HighlightKind.finalWinner,
      if (r.international && s.caps == 1) HighlightKind.firstCap,
      if (r.international && r.goals > 0 && s.internationalGoals == r.goals)
        HighlightKind.capGoal,
      if (r.isLeague && r.goals > 0 && totals.goals == r.goals)
        HighlightKind.firstGoal,
      if (r.goals >= 3) HighlightKind.hatTrick,
      if (rival != null &&
          !rival.retired &&
          rival.clubId.isNotEmpty &&
          r.opponentId == rival.clubId &&
          r.won &&
          r.decisiveFor(s.player.position) > 0)
        HighlightKind.rivalWin,
      if (r.isLeague && totals.appearances == 1) HighlightKind.debut,
      if (last >= 85 && r.scored - r.conceded == 1) HighlightKind.lateWinner,
    ]..sort((a, b) => b.weight.compareTo(a.weight));
    if (kinds.isEmpty) return null;
    return of(
      s,
      kinds.first,
      result: r,
      minute: r.goalMinutes.isEmpty ? 0 : last,
    );
  }
}
