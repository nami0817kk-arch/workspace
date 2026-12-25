import 'dart:math';

import '../l10n/lang.dart';
import '../models/attributes.dart';
import '../models/career.dart';
import '../models/club.dart';
import '../models/competition.dart';
import '../models/cup.dart';
import '../models/news.dart';
import '../models/season.dart';
import '../models/world_cup.dart';
import 'competitions.dart';
import 'formulas.dart';
import 'national.dart';
import 'squads.dart';
import 'world.dart';

/// 世界大会を進める（2.0 の F）。
///
/// 48か国・1次リーグ3試合・32強からの決勝トーナメント。最大8試合。
/// 試合そのものはリーグ戦と同じ `MatchInProgress` を通る。
class WorldCupEngine {
  WorldCupEngine({Random? random}) : _random = random ?? Random();

  final Random _random;

  static int _line(CareerState s) => Formulas.callUpLineFor(
    World.byId(s.nationalTeam).prestige,
    s.player.position,
  );

  /// 発表を待つ立場か。遠い選手には、発表の場面そのものが来ない。
  static bool inTheFrame(CareerState s) =>
      s.calledUp ||
      s.caps > 0 ||
      s.player.overall >= _line(s) - Formulas.worldCupHopeGap;

  /// 最終節を終えた夏に、大会を開く。開いたら true。
  bool open(CareerState s) {
    if (s.retired ||
        !s.seasonFinished ||
        s.seasonEndResolved ||
        !Competitions.isWorldCupYear(s.year) ||
        s.worldCup?.year == s.year ||
        !inTheFrame(s)) {
      return false;
    }
    final last = s.worldCup;
    final selected =
        s.calledUp &&
        (s.injury?.matchesOut ?? 0) <= Formulas.worldCupInjuryLimit;
    s.worldCup = WorldCup(
      year: s.year,
      selected: selected,
      group: _drawGroup(s.nationalTeam),
      stage: selected ? WorldCupStage.group : WorldCupStage.none,
      number: _number(s),
      starter:
          s.player.overall >= _line(s) + Formulas.worldCupStarterGap,
      before: last != null && !last.selected ? last.summer : null,
    );
    return true;
  }

  /// 代表の背番号。クラブの番号が26番までなら、それをそのまま付ける。
  static int _number(CareerState s) {
    final own = s.squadNumber;
    if (own >= 1 && own <= 26) return own;
    return s.player.position == Position.gk ? 23 : 13 + own % 9;
  }

  /// 強い順の4つの組から1か国ずつ。自分の国の組からは引かない。
  List<TableRow> _drawGroup(String countryId) {
    final me = National.homeFor(countryId);
    final ranked = _ranked;
    final size = ranked.length ~/ 4;
    final mine = max(0, ranked.indexWhere((c) => c.id == me.id)) ~/ size;
    final others = [
      for (var pot = 0; pot < 4; pot++)
        if (pot != mine) ranked[pot * size + _random.nextInt(size)],
    ]..shuffle(_random);
    return [for (final c in [me, ...others]) TableRow(clubId: c.id, clubName: c.name)];
  }

  static final List<Club> _ranked = [...National.teams]
    ..sort((a, b) => b.strength - a.strength);

  /// 発表で読み上げる名前。自国のクラブに居る選手の上から選ぶ。
  /// 保存しない（年と国から毎回同じになる）。
  static List<String> namesCalled(CareerState s) {
    final country = World.byId(s.nationalTeam);
    final pool = [
      for (final club in World.buildLeague(country.id, 1))
        for (final p in Squad.of(club, year: s.year, known: s.known).players)
          if (p.countryId == country.id) p,
    ]..sort((a, b) => b.overall - a.overall);
    return [
      for (final (family, count) in const [
        (ScenarioFamily.goalkeeper, 1),
        (ScenarioFamily.defence, 3),
        (ScenarioFamily.midfield, 3),
        (ScenarioFamily.forward, 2),
      ])
        ...pool
            .where((p) => p.position.family == family)
            .take(count)
            .map((p) => p.name),
    ];
  }

  /// 同期も同じ代表に選ばれているか。
  static bool rivalCalled(CareerState s) {
    final r = s.rival;
    return r != null &&
        !r.retired &&
        r.countryId == s.nationalTeam &&
        r.overall >=
            Formulas.callUpLineFor(
              World.byId(s.nationalTeam).prestige,
              r.position,
            );
  }

  /// 次の試合の相手。
  Club opponentOf(WorldCup w) => National.byId(
    w.round == CupRound.group
        ? w.group[w.games.length + 1].clubId
        : w.opponentId,
  );

  /// 次の試合の起用。直前の試合が良ければ、途中出場から先発へ上がる。
  static Appearance appearanceFor(WorldCup w) {
    final last = w.games.lastOrNull;
    if (last?.sentOff ?? false) return Appearance.suspended;
    return w.starter ||
            (last?.rating ?? 0) >= Formulas.worldCupPromoteRating
        ? Appearance.start
        : Appearance.sub;
  }

  /// 1試合の結果を大会に反映する。戻り値は記事。
  List<NewsItem> applyResult(CareerState s, WorldCup w, MatchResult r) {
    final day = w.games.length;
    final group = w.round == CupRound.group;
    // 決勝は試合の中でPK戦まで戦う。それ以外の同点は五分。
    final advanced = group
        ? null
        : r.scored != r.conceded
        ? r.scored > r.conceded
        : r.shootoutWon ?? _random.nextDouble() < Formulas.shootoutBase;
    w.games.add(
      WorldCupGame(
        round: w.round,
        opponentId: r.opponentId,
        scored: r.scored,
        conceded: r.conceded,
        advanced: advanced,
        sentOff: r.sentOff,
        rating: r.rating,
      ),
    );
    if (group) {
      w.group[0].record(scored: r.scored, conceded: r.conceded);
      w.group[day + 1].record(scored: r.conceded, conceded: r.scored);
      final others = [for (var i = 1; i < 4; i++) if (i != day + 1) w.group[i]];
      final a = _goals(others[0], others[1]), b = _goals(others[1], others[0]);
      others[0].record(scored: a, conceded: b);
      others[1].record(scored: b, conceded: a);
      if (w.games.length < 3) return const [];
      if (!_through(w)) return _out(s, w, r);
      return _next(s, w, CupRound.round32);
    }
    if (!advanced!) return _out(s, w, r);
    return switch (w.round) {
      CupRound.finalRound => _champions(s, w, r),
      CupRound.semi => _next(s, w, CupRound.finalRound),
      CupRound.quarter => _next(s, w, CupRound.semi),
      CupRound.round16 => _next(s, w, CupRound.quarter),
      _ => _next(s, w, CupRound.round16),
    };
  }

  int _goals(TableRow a, TableRow b) {
    final mean =
        (1.25 +
                (National.byId(a.clubId).strength -
                        National.byId(b.clubId).strength) /
                    25)
            .clamp(0.2, 4.0);
    var goals = 0;
    for (var i = 0; i < 6; i++) {
      if (_random.nextDouble() < mean / 6) goals++;
    }
    return goals;
  }

  /// 1次リーグを抜けたか。上位2か国と、12組の3位のうち8か国。
  ///
  /// shortcut: 他の11組は回さず、3位は勝点4か、勝点3で得失点差−1以上なら
  /// 通す。他の組の表も見せるなら、12組とも回して並べる。
  static bool _through(WorldCup w) {
    final place = w.standings.indexWhere((r) => r.clubId == w.group[0].clubId);
    final me = w.group[0];
    return place < 2 ||
        place == 2 &&
            (me.points >= 4 || me.points == 3 && me.goalDifference >= -1);
  }

  List<NewsItem> _next(CareerState s, WorldCup w, CupRound round) {
    w.round = round;
    w.phase = WorldCupPhase.eve;
    w.stage = switch (round) {
      CupRound.round32 => WorldCupStage.round32,
      CupRound.round16 => WorldCupStage.round16,
      CupRound.quarter => WorldCupStage.quarter,
      CupRound.semi => WorldCupStage.semi,
      _ => WorldCupStage.runnerUp,
    };
    // 勝ち残っているのは、だんだん強い国だけになる。
    final (from, to) = switch (round) {
      CupRound.round32 => (16, 42),
      CupRound.round16 => (10, 34),
      CupRound.quarter => (5, 24),
      CupRound.semi => (2, 18),
      _ => (0, 12),
    };
    final met = {w.group[0].clubId, for (final g in w.games) g.opponentId};
    final pool = [
      for (final c in _ranked.sublist(from, to))
        if (!met.contains(c.id)) c,
    ];
    w.opponentId = pool[_random.nextInt(pool.length)].id;
    final foe = National.byId(w.opponentId).name;
    if (round == CupRound.round32 || round == CupRound.round16) return const [];
    return [
      _item(
        s,
        w,
        tr('${_country(s)}、${WorldCup.roundLabel(round)}へ', '${_country(s)} reach the ${WorldCup.roundLabel(round).toLowerCase()}'),
        tr('相手は$foe。', 'They face $foe.'),
      ),
    ];
  }

  List<NewsItem> _out(CareerState s, WorldCup w, MatchResult r) {
    w.phase = WorldCupPhase.home;
    return [
      _item(
        s,
        w,
        tr('${_country(s)}の世界大会、${w.stage.label}で終わる', '${_country(s)}\'s tournament ends: ${w.stage.label.toLowerCase()}'),
        exploit(s, w)
            ? tr('それでも、この国にとっては快挙だった。', 'For this country, it was still a feat.')
            : tr('${r.opponentName}に${r.scoreLine}。', '${r.scoreLine} against ${r.opponentName}.'),
      ),
    ];
  }

  List<NewsItem> _champions(CareerState s, WorldCup w, MatchResult r) {
    w.stage = WorldCupStage.winner;
    w.phase = WorldCupPhase.home;
    return [
      _item(
        s,
        w,
        tr('${_country(s)}、世界の頂点に', '${_country(s)} are world champions'),
        r.wonFinal
            ? tr('決めたのは${s.player.name}だった。${r.scoreLine}。', '${s.player.name} was the one who settled it. ${r.scoreLine}.')
            : tr('決勝で${r.opponentName}を破った。${r.scoreLine}。', 'They beat ${r.opponentName} in the final, ${r.scoreLine}.'),
      ),
    ];
  }

  static String _country(CareerState s) => World.byId(s.nationalTeam).name;

  /// 小さい国の8強以上。
  static bool exploit(CareerState s, WorldCup w) =>
      World.byId(s.nationalTeam).prestige <= 3 &&
      w.stage.index >= WorldCupStage.quarter.index;

  static NewsItem _item(
    CareerState s,
    WorldCup w,
    String headline,
    String body,
  ) => NewsItem(
    year: s.year,
    matchday: NewsItem.worldCupMatchday + w.games.length,
    kind: NewsKind.national,
    headline: headline,
    body: body,
  );

  /// 発表の日の記事。
  static NewsItem announced(CareerState s, WorldCup w) => _item(
    s,
    w,
    w.selected
        ? tr('${s.player.name}、世界大会のメンバーに', '${s.player.name} named in the World tournament squad')
        : tr('${s.player.name}、世界大会のメンバーから漏れる', '${s.player.name} left out of the World tournament squad'),
    w.selected
        ? tr('背番号は${w.number}。', 'Number ${w.number} on the shirt.')
        : tr('電話は鳴らなかった。', 'The phone did not ring.'),
  );

  /// **1年前の記事。** 監督が見ている点を、1つだけ書く。
  /// 一番足りないものを挙げる。足りていれば、出続けることを求める。
  static NewsItem? bubble(CareerState s) {
    if (s.retired ||
        !Competitions.isWorldCupYear(s.year + 1) ||
        !inTheFrame(s)) {
      return null;
    }
    final need = _line(s) - s.player.overall;
    final stats = s.seasonStats;
    final eye = need > 0
        ? tr('監督が見ているのは力そのもの。総合力があと$need。', 'The manager is looking at sheer quality. You need $need more overall.')
        : stats.averageRating < Formulas.callUpRating
        ? tr('監督が見ているのは直近の出来。評価点${Formulas.callUpRating}が線になる。', 'The manager is looking at recent form. A rating of ${Formulas.callUpRating} is the line.')
        : tr('監督が見ているのは、クラブで出続けること。', 'The manager wants to see you playing every week.');
    return NewsItem(
      year: s.year,
      matchday: 0,
      kind: NewsKind.national,
      headline: tr('世界大会まで1年。${s.player.name}は${need > 0 ? '当落線上' : '有力候補'}', 'One year to the World tournament. ${s.player.name} is ${need > 0 ? 'on the bubble' : 'in the frame'}'),
      body: eye,
    );
  }

  /// 前の晩の場面。ラウンドごとに1つ。
  static String eveScene(WorldCup w, String foe) => switch (w.round) {
    CupRound.round32 => tr('負けたら終わりの試合が、明日から始まる。相手は$foe。ホテルの廊下が静かだ。', 'From tomorrow, one defeat ends it. $foe are next. The hotel corridor is quiet.'),
    CupRound.round16 => tr('母国から寄せ書きが届いた。明日は$foe戦。', 'A signed flag has arrived from home. Tomorrow, $foe.'),
    CupRound.quarter => tr('窓の外で、まだ歌声がする。$foeに勝てば4強だ。', 'Fans are still singing outside. Beat $foe and you are in the last four.'),
    CupRound.semi => tr('誰も冗談を言わなくなった。$foeの向こうに、決勝がある。', 'Nobody is joking any more. Beyond $foe lies the final.'),
    _ => tr('明日、決勝。相手は$foe。スパイクを磨く手が、いつもより丁寧だ。', 'The final is tomorrow, against $foe. You clean your boots more carefully than usual.'),
  };

  /// 帰国の日の場面。
  static String homeScene(CareerState s, WorldCup w) {
    if (w.stage == WorldCupStage.winner) {
      return tr('空港を出られない。どこまでも人の列が続いている。トロフィーを掲げると、歓声が割れた。', 'You cannot get out of the airport. The crowd goes on for ever. You lift the trophy and the noise breaks over you.');
    }
    if (exploit(s, w)) {
      return tr('負けて帰ってきたのに、空港は人で埋まっていた。この国が、ここまで来たことは無かった。', 'You lost, and still the airport was packed. This country had never come so far.');
    }
    return switch (w.stage) {
      WorldCupStage.runnerUp || WorldCupStage.semi => tr('拍手で迎えられた。あと少しだった、と誰もが言う。', 'They met you with applause. So close, everyone says.'),
      WorldCupStage.quarter || WorldCupStage.round16 => tr('出口に、名前を呼ぶ子どもたちが居た。4年後の話をしていた。', 'Children at the exit called your name, already talking about the next one.'),
      _ => tr('空港は静かだった。荷物を受け取って、まっすぐ家に帰った。', 'The airport was quiet. You picked up your bag and went straight home.'),
    };
  }

  /// 帰ってきたときの気持ちの動き。
  static int homeMorale(CareerState s, WorldCup w) =>
      w.stage == WorldCupStage.winner
      ? 20
      : exploit(s, w)
      ? 10
      : switch (w.stage) {
          WorldCupStage.runnerUp || WorldCupStage.semi => 6,
          WorldCupStage.quarter || WorldCupStage.round16 => 2,
          _ => -5,
        };

  /// 前の晩を過ごす。
  static void spendEve(CareerState s, WorldCupEve choice) {
    switch (choice) {
      case WorldCupEve.rest:
        s.player = s.player.copyWith(
          condition: min(100, s.player.condition + 6),
        );
      case WorldCupEve.talk:
        s.morale = s.morale.bump(4);
    }
    s.worldCup!.phase = WorldCupPhase.play;
  }

  /// 合宿に入る。軽いけがは治り、身体は整う。
  static void joinCamp(CareerState s) {
    s.injury = null;
    s.player = s.player.copyWith(condition: max(85, s.player.condition));
    s.morale = s.morale.bump(5);
  }

  /// 選ばれなかった夏。効きは小さい（物語であって罠ではない）。
  static void spendSummer(CareerState s, WorldCupSummer choice) {
    switch (choice) {
      case WorldCupSummer.watch:
        s.morale = s.morale.bump(6);
      case WorldCupSummer.train:
        s.fatigue = s.fatigue.add(8);
      case WorldCupSummer.pundit:
        s.morale = s.morale.bump(-3);
    }
    s.worldCup!
      ..summer = choice
      ..phase = WorldCupPhase.done;
  }
}
