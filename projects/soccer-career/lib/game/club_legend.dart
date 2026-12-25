import 'dart:math' as math;

import '../l10n/lang.dart';
import '../models/career.dart';
import '../models/club_bond.dart';
import '../models/competition.dart';
import '../models/highlight.dart';
import '../models/news.dart';
import '../models/season.dart';
import 'career_engine.dart';
import 'formulas.dart';
import 'highlights.dart';
import 'pyramid.dart';
import 'squads.dart';
import 'world.dart';

/// そのクラブで残した数字。前に居たときのぶんも足す。
typedef Footprint = ({
  int seasons,
  int games,
  int goals,
  int assists,
  int cleanSheets,
  int titles,
});

/// 起きたことの見出しと名場面。
typedef ClubScenes = ({List<NewsItem> news, List<Highlight> scenes});

/// 1つのクラブの伝説になる（2.0）。
///
/// **能力にも判定にも効かない。** 残るのは場面と記録だけ。
class ClubLegend {
  const ClubLegend._();

  static ClubBond bondOf(CareerState s, [String? clubId]) {
    final id = clubId ?? s.club.id;
    return s.bonds.where((b) => b.clubId == id).firstOrNull ??
        ClubBond(clubId: id);
  }

  static void _set(CareerState s, ClubBond bond) => s.bonds = [
    for (final b in s.bonds)
      if (b.clubId != bond.clubId) b,
    bond,
  ];

  /// 今季の無失点。守る役でなければ 0。
  static int cleanSheetsOf(CareerState s) =>
      Formulas.cleanSheetShareFor(s.player.position) < 1
      ? 0
      : s.leagueResults
            .where((r) => r.appearance.played && r.conceded == 0)
            .length;

  /// 季の記録から数える。**今までのキャリアの年数もそのまま入る。**
  static Footprint footprint(CareerState s, [String? clubId]) {
    final id = clubId ?? s.club.id;
    // ID を持つ前の記録は名前で探す。
    final name = Pyramid.base.club(id)?.name;
    final here = [
      for (final h in s.history)
        if (h.clubId.isNotEmpty ? h.clubId == id : h.clubName == name) h,
    ];
    // 引退した後は、最後の季も記録の側に入っている。
    final now = !s.retired && s.club.id == id;
    int sum(int Function(SeasonRecord) of) => here.fold(0, (n, h) => n + of(h));
    return (
      seasons: here.length + (now ? 1 : 0),
      games:
          sum((h) => h.stats.appearances) +
          (now ? s.seasonStats.appearances : 0),
      goals: sum((h) => h.stats.goals) + (now ? s.seasonStats.goals : 0),
      assists: sum((h) => h.stats.assists) + (now ? s.seasonStats.assists : 0),
      cleanSheets: sum((h) => h.cleanSheets) + (now ? cleanSheetsOf(s) : 0),
      titles: sum(
        (h) =>
            (h.leaguePosition == 1 ? 1 : 0) +
            (h.cupStage == CupStage.winner ? 1 : 0) +
            (h.continentalStage == ContinentalStage.winner ? 1 : 0),
      ),
    );
  }

  /// 街との近さ。年数・試合・得点や無失点・優勝・残った回数を合わせる。
  /// 小さいクラブほど早い。
  static double closeness(CareerState s, [String? clubId]) {
    final id = clubId ?? s.club.id;
    final f = footprint(s, id);
    final size = s.pyramid.club(id)?.strength ?? s.club.strength;
    return (f.seasons * Formulas.bondPerSeason +
            f.games * Formulas.bondPerGame +
            // 点の数だけでは街の人にならない。3試合に1つぶんまで数える。
            math.min(f.goals + f.cleanSheets + f.assists / 2, f.games / 3) *
                Formulas.bondPerContribution +
            f.titles * Formulas.bondPerTitle +
            bondOf(s, id).stays * Formulas.bondPerStay) *
        Formulas.bondSizeFactor(size);
  }

  /// クラブの最多記録と、その持ち主。クラブの ID から決まる（保存しない）。
  static ({int games, int goals, String holder}) recordOf(String clubId) {
    final size = Pyramid.base.club(clubId)?.strength ?? 50;
    final seed = Pyramid.seedOf(clubId);
    return (
      games: 290 + size + seed % 50,
      goals: 90 + size + seed ~/ 50 % 40,
      holder: Squad.nameFor(seed),
    );
  }

  /// 記録までの残り。近いほうを1つ。
  static ({bool goals, int left, int target, String holder}) chase(
    CareerState s, [
    String? clubId,
  ]) {
    final id = clubId ?? s.club.id;
    final f = footprint(s, id);
    final r = recordOf(id);
    final goals = f.goals / r.goals > f.games / r.games;
    final target = goals ? r.goals : r.games;
    return (
      goals: goals,
      left: target + 1 - (goals ? f.goals : f.games),
      target: target,
      holder: r.holder,
    );
  }

  /// 今、返事や場面を待っているもの。出来事として出す。
  static ClubMoment? waiting(CareerState s) {
    if (s.retired || s.onLoan) return null;
    final bond = bondOf(s);
    if (!bond.has(ClubMoment.banner)) {
      return closeness(s) >= Formulas.bannerBond ? ClubMoment.banner : null;
    }
    if (!bond.has(ClubMoment.chant)) {
      return closeness(s) >= Formulas.chantBond ? ClubMoment.chant : null;
    }
    if (!bond.has(ClubMoment.testimonial) &&
        footprint(s).games >= Formulas.testimonialGames) {
      return ClubMoment.testimonial;
    }
    return null;
  }

  /// 出来事に答えた。
  static ClubScenes settle(CareerState s, ClubMoment moment, int choice) {
    _set(
      s,
      bondOf(s).copyWith(
        add: moment,
        chant: moment == ClubMoment.chant ? choice : null,
      ),
    );
    final name = s.player.name;
    final club = s.club.name;
    final item = switch (moment) {
        ClubMoment.banner => _news(
          s,
          tr('$clubのスタンドに、$nameの横断幕', 'A banner for $name at $club'),
          tr('ゴール裏の有志が縫い上げた。', 'Sewn by hand by the supporters behind the goal.'),
        ),
        ClubMoment.chant => _news(
          s,
          tr('$nameの応援歌が決まる', '$name has a song'),
          chantFor(s)!,
        ),
        _ => _news(
          s,
          tr('$nameの記念試合に満員のスタンド', 'Full house for the $name testimonial'),
          tr(
            '$clubで${Formulas.testimonialGames}試合。昔の仲間が集まった。',
            '${Formulas.testimonialGames} games for $club. Old teammates came back for it.',
          ),
        ),
    };
    return (
      news: [item],
      scenes: [
        if (moment == ClubMoment.testimonial)
          Highlights.of(s, HighlightKind.testimonial),
      ],
    );
  }

  /// 記念試合に来る人。同期と、関わった人から2人まで。
  static String guests(CareerState s) {
    final names = [
      if (s.rival != null) s.rival!.name,
      for (final a in s.acquaintances.take(2)) a.name,
    ];
    return names.isEmpty
        ? tr('昔の仲間たち', 'old teammates')
        : names.join(tr('、', ', '));
  }

  static const List<Say> _songs = [
    Say('走れ<me>　この街のために', 'Run, <me>, run for our town'),
    Say('ここが家だ<me>　どこへも行くな', 'This is your home, <me>, never leave'),
    Say('その名を呼べば勝てる　<me>', 'Sing the name and we win, <me>'),
  ];

  /// 応援歌の言葉。まだ無ければ null。
  static String? chantFor(CareerState s, [String? clubId]) {
    final i = bondOf(s, clubId).chant;
    if (i == null || i < 0 || i >= _songs.length) return null;
    return _songs[i].t.replaceAll('<me>', s.player.name);
  }

  /// 出来事に出す3つの言葉。
  static Map<String, String> songMarks(CareerState s) => {
    for (final (i, song) in _songs.indexed)
      '<song$i>': song.t.replaceAll('<me>', s.player.name),
  };

  /// 試合の後。最多記録を抜いた日と、古巣のスタンド。
  static ClubScenes afterMatch(
    CareerState s,
    MatchResult result,
  ) {
    final news = <NewsItem>[];
    final scenes = <Highlight>[];
    if (!result.isLeague || !result.appearance.played) {
      return (news: news, scenes: scenes);
    }
    final bond = bondOf(s);
    final c = chase(s);
    if (!s.onLoan && !bond.has(ClubMoment.record) && c.left <= 0) {
      _set(s, bond.copyWith(add: ClubMoment.record));
      news.add(
        _news(
          s,
          c.goals
              ? tr('${s.player.name}、クラブ最多得点を更新', '${s.player.name} breaks the club scoring record')
              : tr('${s.player.name}、クラブ最多出場を更新', '${s.player.name} breaks the club appearance record'),
          c.goals
              ? tr('${c.holder}の${c.target}ゴールを抜いた。', 'Past the ${plural(c.target, 'goal')} of ${c.holder}.')
              : tr('${c.holder}の${c.target}試合を抜いた。', 'Past the ${plural(c.target, 'game')} of ${c.holder}.'),
        ),
      );
      scenes.add(Highlights.of(s, HighlightKind.clubRecord, result: result));
    }
    final old = bondOf(s, result.opponentId);
    final met = s.leagueResults.where((r) => r.opponentId == result.opponentId);
    // 迎え方が記事になるのは、その季の最初の対戦だけ。
    if (old.farewell != null && met.length == 1) {
      news.add(
        old.farewell == Farewell.applause
            ? _news(
                s,
                tr('古巣のスタンドから、${s.player.name}に拍手', 'Applause for ${s.player.name} from his old stand'),
                tr('${result.opponentName}の人々は、覚えていた。', 'The people of ${result.opponentName} had not forgotten.'),
              )
            : _news(
                s,
                tr('${s.player.name}に、古巣の口笛', '${s.player.name} whistled by his old crowd'),
                tr('${result.opponentName}は、去り方を忘れていない。', '${result.opponentName} have not forgotten how he left.'),
              ),
      );
    }
    return (news: news, scenes: scenes);
  }

  /// 古巣戦の前に出す1行。関わりの浅いクラブなら null。
  static String? stakeNote(CareerState s) {
    final opponent = s.opponentFor(s.matchday);
    return switch (bondOf(s, opponent.id).farewell) {
      Farewell.applause => tr('あのスタンドは、拍手で迎えてくれる', 'That stand will greet you with applause'),
      Farewell.whistle => tr('あのスタンドは、口笛で待っている', 'That stand will be waiting with whistles'),
      null => null,
    };
  }

  /// 大きなクラブからの誘いか。
  static bool isBig(CareerState s, int strength) =>
      strength >= s.club.strength + Formulas.bigOfferGap ||
      strength >= Formulas.bigClubStrength;

  /// 移籍・残留を決めた。[next] は次の季の状態。
  static ClubScenes afterChoice(
    CareerState before,
    CareerState next, {
    required bool loan,
    required List<TransferOffer> declined,
  }) {
    final news = <NewsItem>[];
    final scenes = <Highlight>[];
    if (loan || before.onLoan) return (news: news, scenes: scenes);
    final bond = bondOf(before);
    final name = next.player.name;

    if (next.club.id == before.club.id) {
      final big = [
        for (final o in declined)
          if (!o.loan && o.club.id != before.club.id && isBig(before, o.club.strength))
            o.club,
      ];
      if (big.isEmpty) return (news: news, scenes: scenes);
      final first =
          !bond.has(ClubMoment.stayed) &&
          bond.has(ClubMoment.chant) &&
          closeness(before) >= Formulas.stayBond;
      _set(
        next,
        bondOf(next).copyWith(
          stays: bond.stays + 1,
          add: first ? ClubMoment.stayed : null,
        ),
      );
      if (first) {
        final from = big.reduce((a, b) => b.strength > a.strength ? b : a);
        news.add(
          _news(
            next,
            tr('$name、${from.name}を断って残る', '$name turns down ${from.name} to stay'),
            tr('翌朝、${next.club.name}の街の壁に大きな絵が描かれていた。', 'By morning there was a mural of him on a wall in ${next.club.name}.'),
          ),
        );
        scenes.add(Highlights.of(next, HighlightKind.stayed));
      }
      return (news: news, scenes: scenes);
    }

    // 去る。同じ国の、弱くないクラブへ移ると口笛になる。
    if (bond.has(ClubMoment.banner)) {
      final whistle =
          next.club.countryId == before.club.countryId &&
          next.club.strength >= before.club.strength &&
          next.player.age < Formulas.lastDanceAge &&
          !before.frozenOut;
      _set(
        next,
        bondOf(next, before.club.id).copyWith(
          farewell: whistle ? Farewell.whistle : Farewell.applause,
          number: before.squadNumber,
        ),
      );
    }
    final home = bondOf(next);
    if (home.has(ClubMoment.banner)) {
      _set(next, home.copyWith(welcomeBack: true, number: 0));
      news.add(
        _news(
          next,
          tr('$name、${next.club.name}に帰る', '$name comes home to ${next.club.name}'),
          tr('空港に、あの日の横断幕があった。', 'The old banner was waiting at the airport.'),
        ),
      );
      scenes.add(Highlights.of(next, HighlightKind.homecoming));
    }
    return (news: news, scenes: scenes);
  }

  /// 引退の日。一番近かったクラブが、背番号や銅像で送る。
  static ClubScenes atRetirement(
    CareerState s,
  ) {
    final news = <NewsItem>[];
    final scenes = <Highlight>[];
    final best = home(s);
    if (best == null || closeness(s, best.clubId) < Formulas.numberBond) {
      return (news: news, scenes: scenes);
    }
    final club = s.pyramid.club(best.clubId)?.name ?? s.club.name;
    final number = best.number > 0 ? best.number : s.squadNumber;
    var bond = best.copyWith(add: ClubMoment.number, number: number);
    news.add(
      _news(
        s,
        tr('$club、背番号$numberを永久欠番に', '$club retire the number $number'),
        tr('${s.player.name}の後に、この番号を着る者はいない。', 'Nobody will wear it after ${s.player.name}.'),
      ),
    );
    scenes.add(
      Highlights.of(s, HighlightKind.retiredNumber, clubId: best.clubId),
    );
    if (closeness(s, best.clubId) >= Formulas.statueBond &&
        best.has(ClubMoment.stayed) &&
        best.has(ClubMoment.record) &&
        footprint(s, best.clubId).titles > 0) {
      bond = bond.copyWith(add: ClubMoment.statue);
      news.add(
        _news(
          s,
          tr('$clubの本拠地に、${s.player.name}の銅像', 'A statue of ${s.player.name} at $club'),
          tr('正門の前に立つ。待ち合わせの場所になるだろう。', 'It stands by the main gate, where people will say they will meet.'),
        ),
      );
      scenes.add(Highlights.of(s, HighlightKind.statue, clubId: best.clubId));
    }
    _set(s, bond);
    return (news: news, scenes: scenes);
  }

  /// 一番近いクラブ。横断幕も出ていないか、口笛で送られたままなら数えない。
  static ClubBond? home(CareerState s) {
    final deep = [
      for (final b in s.bonds)
        if (b.has(ClubMoment.banner) && b.farewell != Farewell.whistle) b,
    ];
    if (deep.isEmpty) return null;
    return deep.reduce(
      (a, b) => closeness(s, b.clubId) > closeness(s, a.clubId) ? b : a,
    );
  }

  /// 引退の日にクラブが残したもの。殿堂と引退画面で共用。
  static String honourLine(ClubBond home) {
    final club = World.clubNameFor(home.clubId) ?? '';
    return home.has(ClubMoment.statue)
        ? tr('$clubの永久欠番 ${home.number}・本拠地に銅像', 'Number ${home.number} retired by $club, with a statue at the ground')
        : tr('$clubの永久欠番 ${home.number}', 'Number ${home.number} retired by $club');
  }

  /// 次に起きること。**1つだけ。** 棒の長さ（0〜1）と、残りの言い方。
  static ({ClubMoment moment, double ratio, String text}) next(CareerState s) {
    final bond = bondOf(s);
    final f = footprint(s);
    final close = closeness(s);
    ({ClubMoment moment, double ratio, String text}) byBond(
      ClubMoment moment,
      double line,
    ) {
      final left = ((line - close) / (close / f.seasons)).ceil();
      return (
        moment: moment,
        ratio: (close / line).clamp(0, 1),
        text: close >= line
            ? tr('もうすぐ', 'Any day now')
            : tr('この歩みなら、あと$left季ほど', 'About ${plural(left, 'more season')} at this rate'),
      );
    }

    if (!bond.has(ClubMoment.banner)) {
      return byBond(ClubMoment.banner, Formulas.bannerBond);
    }
    if (!bond.has(ClubMoment.chant)) {
      return byBond(ClubMoment.chant, Formulas.chantBond);
    }
    // 誘いは待っても来ないことがある。記念試合が近づいたら先へ進める。
    if (!bond.has(ClubMoment.stayed) &&
        f.games < Formulas.testimonialGames - 60) {
      return close < Formulas.stayBond
          ? byBond(ClubMoment.stayed, Formulas.stayBond)
          : (
              moment: ClubMoment.stayed,
              ratio: 1,
              text: tr('大きなクラブの誘いを断ると、街が変わる', 'Turn down a big club and the town will change'),
            );
    }
    if (!bond.has(ClubMoment.testimonial)) {
      final left = Formulas.testimonialGames - f.games;
      return (
        moment: ClubMoment.testimonial,
        ratio: (f.games / Formulas.testimonialGames).clamp(0, 1),
        text: left <= 0
            ? tr('もうすぐ', 'Any day now')
            : tr('あと$left試合', '${plural(left, 'game')} to go'),
      );
    }
    if (!bond.has(ClubMoment.record)) {
      final c = chase(s);
      final left = c.left < 1 ? 1 : c.left;
      return (
        moment: ClubMoment.record,
        ratio: 1 - left / (c.target + 1),
        text: c.goals
            ? tr('${c.holder}の${c.target}ゴールを抜くまで、あと$left', '$left more to pass the ${plural(c.target, 'goal')} of ${c.holder}')
            : tr('${c.holder}の${c.target}試合を抜くまで、あと$left', '$left more to pass the ${plural(c.target, 'game')} of ${c.holder}'),
      );
    }
    return (
      moment: ClubMoment.number,
      ratio: (close / Formulas.numberBond).clamp(0, 1),
      text: tr('引退の日に、クラブが決める', 'The club will decide the day you retire'),
    );
  }

  static NewsItem _news(CareerState s, String headline, String body) =>
      NewsItem(
        year: s.year,
        matchday: s.matchday,
        kind: NewsKind.club,
        headline: headline,
        body: body,
      );
}
