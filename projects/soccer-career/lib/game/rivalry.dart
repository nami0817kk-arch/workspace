import 'dart:math';

import '../l10n/lang.dart';
import '../models/attributes.dart';
import '../models/career.dart';
import '../models/club.dart';
import '../models/entourage.dart';
import '../models/news.dart';
import '../models/season.dart';
import 'acquaintances.dart';
import 'formulas.dart';
import 'pyramid.dart';

/// 同期の20年（2.0 の E）。
///
/// 移籍・引退は知り合いと同じ道（[Acquaintances.advance]）を通す。
/// **キャリアの乱数は引かない**——名前と生まれ年と年から決める。
class Rivalry {
  const Rivalry._();

  /// クラブと歳を持たせる。2.0 より前の保存データも最初の季替わりで通る。
  static Rival enroll(
    Rival r, {
    required Position position,
    required String countryId,
    required int age,
    required int year,
    required List<Club> league,
    required String myClubId,
    String clubId = '',
  }) {
    final others = [
      for (final c in league)
        if (c.id != myClubId) c,
    ];
    final club =
        others.where((c) => c.id == clubId).firstOrNull ??
        others.where((c) => c.name == r.clubName).firstOrNull ??
        _nearest(others, r.overall);
    final family = [
      for (final p in Position.values)
        if (p.family == position.family) p,
    ];
    return r.copyWith(
      clubId: club.id,
      position: family[_hash(r.name) % family.length],
      countryId: countryId,
      born: year - age,
      peak: max(r.peak, r.overall),
    );
  }

  /// 1年進める。[s] は終えた季。
  static ({Rival rival, List<NewsItem> news}) advance(
    CareerState s,
    Rival before, {
    required Club nextClub,
    required List<Club> nextLeague,
    Pyramid? world,
    required int myOverall,
  }) {
    var r = before.clubId.isNotEmpty
        ? before
        : enroll(
            before,
            position: s.player.position,
            countryId: s.nationalTeam,
            age: s.player.age,
            year: s.year,
            league: s.league,
            myClubId: s.club.id,
          );
    if (r.retired) return (rival: r, news: const []);

    final year = s.year + 1;
    final age = r.ageIn(year);
    // 自分の名前も混ぜる。同期の名前は一覧から引くので、混ぜないと
    // 同じ名前の同期が毎回同じ道をたどる。
    final dice = Random(_hash('$year|${s.player.name}|${r.name}|${r.born}'));
    final news = <NewsItem>[];

    // 終えた季の成績。
    r = r.copyWith(
      goals:
          r.goals +
          switch (r.position.family) {
            ScenarioFamily.forward => 5 + dice.nextInt(15),
            ScenarioFamily.midfield => 1 + dice.nextInt(7),
            ScenarioFamily.defence => dice.nextInt(4),
            ScenarioFamily.goalkeeper => 0,
          },
      caps:
          r.caps +
          (r.overall >= Formulas.rivalCapsFrom ? 3 + dice.nextInt(7) : 0),
    );

    // 伸び・移籍・引退は知り合いと同じ道。若いうちの伸びだけ足す。
    final next = Acquaintances.advance(
      [r.asKnown.copyWith(overall: r.overall + _extraGrowth(age))],
      year: year,
      nextClub: nextClub,
      world: world,
    );
    final now = next.people.first;
    r = r.copyWith(
      overall: now.overall,
      clubId: now.clubId,
      retiredYear: now.retiredYear,
      peak: max(r.peak, now.overall),
    );
    if (r.retired) {
      return (
        rival: r.copyWith(clearBeat: true),
        news: [_item(year, next.news.first.headline, r.tie.farewell)],
      );
    }
    news.addAll(next.news);

    // 19歳。先を越される。
    if (age == 19 && dice.nextDouble() < Formulas.rivalOvertakeChance) {
      r = r.copyWith(overall: max(r.overall, myOverall + 4));
      news.insert(
        0,
        _item(
          year,
          tr('同期の${r.name}、一足先に主力へ', '${r.name} breaks through before you'),
          tr(
            '${r.clubName}で先発に定着。総合力${r.overall}。先を越された。',
            'Now a regular starter at ${r.clubName}. Overall ${r.overall}.',
          ),
        ),
      );
    }

    // 22歳までに当たっていなければ、同じリーグへ来る。
    if (age >= 22 &&
        r.games == 0 &&
        r.clubId != nextClub.id &&
        !nextLeague.any((c) => c.id == r.clubId)) {
      final to = _nearest([
        for (final c in nextLeague)
          if (c.id != nextClub.id) c,
      ], r.overall);
      r = r.copyWith(clubId: to.id);
      news
        ..clear()
        ..add(
          _item(
            year,
            tr('同期の${r.name}、同じリーグへ', '${r.name} joins your league'),
            tr(
              '${r.clubName}に加入。ついに直接当たる。',
              'Your old rival has signed for ${r.clubName}. You will finally meet.',
            ),
          ),
        );
    }

    if (r.beat == null &&
        age >= 24 &&
        !r.met.contains(RivalBeat.national) &&
        s.caps > 0 &&
        r.caps > 0 &&
        s.nationalTeam == r.countryId) {
      r = r.copyWith(beat: RivalBeat.national);
    } else if (r.beat == null &&
        age >= 27 &&
        age <= 29 &&
        !r.met.contains(RivalBeat.injury) &&
        dice.nextDouble() < Formulas.rivalInjuryChance) {
      r = r.copyWith(beat: RivalBeat.injury, overall: r.overall - 4);
      news.insert(
        0,
        _item(
          year,
          tr('同期の${r.name}が大けが', '${r.name} badly injured'),
          tr('復帰まで長くかかる見込み。', 'A long road back for your old rival.'),
        ),
      );
    }
    return (rival: r, news: news.take(2).toList());
  }

  /// 直接対決を数える。**自分が出たリーグ戦だけ。**
  static Rival afterMatch(Rival r, MatchResult m) {
    if (r.retired ||
        !m.isLeague ||
        r.clubId.isEmpty ||
        m.opponentId != r.clubId ||
        !m.appearance.played) {
      return r;
    }
    final drawn = m.scored == m.conceded;
    return r.copyWith(
      wins: r.wins + (m.won ? 1 : 0),
      draws: r.draws + (drawn ? 1 : 0),
      losses: r.losses + (!m.won && !drawn ? 1 : 0),
      beat: r.beat ?? (r.met.contains(RivalBeat.duel) ? null : RivalBeat.duel),
    );
  }

  /// 名簿の曲線に足すぶん。同期は「いつか代表に届く」くらいまで伸びる。
  static int _extraGrowth(int age) => switch (age) {
    <= 19 => 1,
    <= 22 => 2,
    <= 26 => 1,
    <= 28 => 0,
    _ => 1,
  };

  static Club _nearest(List<Club> clubs, int overall) => clubs.reduce(
    (a, b) =>
        (a.strength - overall).abs() <= (b.strength - overall).abs() ? a : b,
  );

  static NewsItem _item(int year, String headline, String body) => NewsItem(
    year: year,
    matchday: 0,
    kind: NewsKind.people,
    headline: headline,
    body: body,
  );

  static int _hash(String s) =>
      s.codeUnits.fold<int>(11, (a, b) => (a * 31 + b) & 0x3fffffff);
}
