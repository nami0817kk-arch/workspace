import '../l10n/lang.dart';
import '../models/career.dart';
import '../models/news.dart';
import '../models/origin.dart';
import '../models/season.dart';
import 'formulas.dart';
import 'world.dart';

/// 始まりの物語の効きと、最初の目標の判定。
class Origins {
  const Origins._();

  static bool _firstYear(CareerState s) => s.history.isEmpty;

  /// 最初の1年だけの、出番の下駄。
  static double appearanceBonus(CareerState s) => !_firstYear(s)
      ? 0
      : switch (s.origin) {
          Origin.townStar => Formulas.originAppearance,
          Origin.powerhouse => -Formulas.originAppearance,
          _ => 0,
        };

  /// 強豪の控えは、最初の数節は途中から出る。
  static bool startsOnBench(CareerState s) =>
      s.origin == Origin.powerhouse &&
      _firstYear(s) &&
      s.leagueResults.length < Formulas.originBenchMatches;

  /// 有名選手の子がたたかれる試合か。
  static bool tornApart(CareerState s, MatchResult r) =>
      s.origin == Origin.starChild &&
      _firstYear(s) &&
      (r.rating ?? 10) < Formulas.originHarshRating;

  /// 目標に届いたか。[result] は直前の試合（季の終わりに見るときは null）。
  static bool reached(CareerState s, {MatchResult? result}) {
    final stats = s.seasonStats;
    return switch (s.origin) {
      null => false,
      Origin.townStar =>
        s.seasonFinished &&
            stats.appearances >= Formulas.originNoticeGames &&
            stats.averageRating >= Formulas.originNoticeRating,
      Origin.powerhouse => s.leagueResults.any(
        (r) => r.appearance == Appearance.start,
      ),
      Origin.released =>
        result != null &&
            s.originClubId.isNotEmpty &&
            result.opponentId == s.originClubId &&
            (result.goals + result.assists > 0 ||
                (result.rating ?? 0) >= Formulas.originRevengeRating),
      Origin.abroad =>
        s.relations.teammates >= Formulas.originFriends &&
            (s.history.any((h) => h.stats.goals + h.stats.assists > 0) ||
                s.leagueResults.any(
                  (r) => r.decisiveFor(s.player.position) > 0,
                )),
      Origin.comeback =>
        s.seasonFinished && stats.appearances >= Formulas.originHealthyGames,
      Origin.starChild => s.nickname != null,
    };
  }

  static NewsItem news(CareerState s) {
    final name = s.player.name;
    final club = World.clubNameFor(s.originClubId) ?? '';
    final (head, body) = switch (s.origin!) {
      Origin.townStar => (
        tr('$name、町クラブから全国へ', '$name puts a small town on the map'),
        tr(
          '上のクラブのスカウトが、スタンドに並び始めた。',
          'Scouts from bigger clubs are filling the stand.',
        ),
      ),
      Origin.powerhouse => (
        tr('$name、先発の座をつかむ', '$name wins a starting place'),
        tr('控えの札が、ようやく外れた。', 'No longer just a reserve.'),
      ),
      Origin.released => (
        tr('$name、自分を落とした$clubを見返す', '$name makes $club regret it'),
        tr(
          '試合後、$clubの監督は「手放したのは間違いだった」と話した。',
          'Afterwards the $club manager said: letting $name go was a mistake.',
        ),
      ),
      Origin.abroad => (
        tr('$name、異国に居場所を作る', '$name finds a home abroad'),
        tr(
          '言葉より先に、プレーが通じた。',
          'The football got through before the language did.',
        ),
      ),
      Origin.comeback => (
        tr('$name、1年を無事に戦い抜く', '$name gets through a full season'),
        tr(
          '大けがを知る人たちが、最後の笛に立ち上がった。',
          'Those who knew about the injury stood up at the final whistle.',
        ),
      ),
      Origin.starChild => (
        tr('もう「誰かの子」ではない', 'No longer just somebody\'s child'),
        tr(
          'スタンドが呼んだのは「${s.nickname}」だった。',
          'The name the stand sang was ${s.nickname}.',
        ),
      ),
    };
    return NewsItem(
      year: s.year,
      matchday: s.matchday,
      kind: NewsKind.milestone,
      headline: head,
      body: body,
    );
  }
}
