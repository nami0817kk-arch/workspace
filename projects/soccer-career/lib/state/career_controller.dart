import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/save_repository.dart';
import '../monetize/tickets.dart';
import '../game/career_engine.dart';
import '../game/club_legend.dart';
import '../game/formulas.dart';
import '../game/match_engine.dart';
import '../game/dependencies.dart';
import '../game/life_events.dart';
import '../game/national.dart';
import '../game/match_target.dart';
import '../game/newsroom.dart';
import '../game/highlights.dart';
import '../game/origins.dart';
import '../game/rivalry.dart';
import '../game/scenarios.dart';
import '../game/shootout.dart';
import '../game/person.dart';
import '../game/weekly_plan.dart';
import '../l10n/lang.dart';
import '../models/agent.dart';
import '../models/attributes.dart';
import '../models/challenge.dart';
import '../models/career.dart';
import '../models/competition.dart';
import '../models/crossroad.dart';
import '../models/development.dart';
import '../models/highlight.dart';
import '../models/origin.dart';
import '../models/entourage.dart';
import '../models/injury.dart';
import '../models/life.dart';
import '../models/life_event.dart';
import '../models/news.dart';
import '../models/club.dart';
import '../models/cup.dart';
import '../game/cups.dart';
import '../models/legend.dart';
import '../models/personality.dart';
import '../models/promise.dart';
import '../game/knacks.dart';
import '../game/promises.dart';
import '../models/traits.dart';
import '../models/look.dart';
import '../models/physique.dart';
import '../models/comeback.dart';
import '../game/market_memory.dart';
import '../models/player.dart';
import '../models/role.dart';
import '../models/season.dart';
import '../models/reputation.dart';
import '../game/world.dart';
import '../game/world_cup.dart';
import '../models/world_cup.dart';
import '../models/support.dart';
import '../models/training.dart';

/// 試合を終えた1週間で起きたこと。画面で一度見せる。
class WeekReport {
  const WeekReport({
    this.timeline = const [],
    this.autoRested = false,
    this.outcome,
    this.cup,
    this.companion = TrainingCompanion.alone,
    this.trained,
    this.learned,
    this.polished,
    this.weakFootAwakened = false,
    this.plateau = false,
    this.drilled,
    this.redirected = false,
    this.deadBall,
    this.newInjury,
    this.recovered = false,
    this.declined,
    this.shielded = const [],
    this.declineRedirected = false,
  });

  /// その試合で起きたこと（得点・失点の時間）。
  final List<MatchEvent> timeline;

  /// 練習で伸びた詳細能力。
  /// 疲れていたので、自動で休養にした週か。
  ///
  /// 黙って差し替えると「練習したのに伸びない」と見える。
  final bool autoRested;

  /// その週に戦ったカップ戦。リーグ戦の週は null。
  final CupTie? cup;

  /// その週の手応え。休養の週は null。
  ///
  /// 伸びなかった週が、運が悪かったのか踏み込みが足りなかったのかが
  /// 分からないままだった。
  final TrainingOutcome? outcome;

  /// その週、誰と組んだか。
  final TrainingCompanion companion;

  final Detail? trained;

  /// **その試合のあとに衰えた詳細能力**（2026-11-15）。衰え始める前は null。
  final Detail? declined;

  /// 衰えから守ったカテゴリ（その週の練習が扱うもの）。休養の週は空。
  /// 衰えた週は、練習しているカテゴリには必ず当たらない。
  final List<AttributeKey> shielded;

  /// 本来は守ったカテゴリに当たるはずで、別の能力が受けたか（測定用）。
  final bool declineRedirected;

  /// その週に覚えた個人技。
  final Signature? learned;

  /// **その週に1段深くなった個人技。** 伸びなくなった歳から起きる。
  final Signature? polished;

  /// 逆足が形になったか。
  final bool weakFootAwakened;

  /// 停滞期に入っているか。
  final bool plateau;

  /// 居残りで伸びたセットプレー。
  final SetPiece? drilled;

  /// 狙った能力が土台に阻まれ、土台のほうが伸びたか。
  final bool redirected;

  /// 試合で回ってきたセットプレーの結果。
  final String? deadBall;

  /// 新たに負傷したらその内容。
  final Injury? newInjury;

  /// 離脱から復帰したか。
  final bool recovered;

  bool get isEmpty =>
      trained == null &&
      learned == null &&
      polished == null &&
      !weakFootAwakened &&
      drilled == null &&
      deadBall == null &&
      newInjury == null &&
      !recovered;
}

/// 自動で進めた区間のまとめ。
class SimReport {
  const SimReport({
    required this.results,
    required this.stoppedBy,
    this.injury,
  });

  final List<MatchResult> results;

  /// 何で止まったか。
  final SimStop stoppedBy;

  /// 負傷で止まったならその内容。
  final Injury? injury;

  /// 消化した試合。カップ戦も入る。
  int get played => results.length;

  /// そのうちリーグ戦。節の進みはこちら。
  int get leaguePlayed => results.where((r) => r.isLeague).length;

  /// そのうちカップ戦。
  int get cupPlayed => results.where((r) => r.cup != null).length;
  int get won => results.where((r) => r.won).length;
  int get drawn => results.where((r) => r.drawn).length;
  int get lost => played - won - drawn;
  int get goals => results.fold(0, (s, r) => s + r.goals);
  int get assists => results.fold(0, (s, r) => s + r.assists);

  double? get averageRating {
    final rated = results.where((r) => r.rating != null).toList();
    if (rated.isEmpty) return null;
    return rated.fold<double>(0, (s, r) => s + r.rating!) / rated.length;
  }
}

/// 自動進行が止まる理由。
enum SimStop {
  seasonEnd,
  injury,
  callUp,
  limit;

  /// 止まった理由の字。**`const` では持てない**——enum の引数は定数なので、
  /// そこに入れると起動時の言語で固まり、切り替えても古い言葉が残る。
  String get label => switch (this) {
    SimStop.seasonEnd => tr('シーズン終了', 'End of season'),
    SimStop.injury => tr('負傷', 'Injury'),
    SimStop.callUp => tr('代表ウィーク', 'International week'),
    SimStop.limit => tr('区切り', 'A break'),
  };
}

/// アプリ全体の状態。画面はこれを購読する。
class CareerController extends ChangeNotifier {
  CareerController({
    SaveRepository? repository,
    HallRepository? hallRepository,
    CrossroadRepository? crossroadRepository,
    CareerEngine? careerEngine,
    MatchEngine? matchEngine,
    Random? random,
  }) : _repository = repository ?? SaveRepository(),
       _hallRepository = hallRepository ?? HallRepository(),
       _crossroadRepository = crossroadRepository ?? CrossroadRepository(),
       _career = careerEngine ?? CareerEngine(),
       _match = matchEngine ?? MatchEngine(),
       _random = random ?? Random();

  final SaveRepository _repository;
  final HallRepository _hallRepository;
  final CrossroadRepository _crossroadRepository;

  /// 重い分かれ道と、戻る先の控え（2.0）。引退後の「もしもの人生」が読む。
  Crossroads crossroads = const Crossroads();

  /// **読み書きを待たない。** 分かれ道はキャリアを進めるのに要らないので、
  /// 保存が遅くても止めない（失敗は保管庫が握り潰す）。
  void _setCrossroads(Crossroads next) {
    if (identical(next, crossroads)) return;
    crossroads = next;
    unawaited(_crossroadRepository.save(next));
  }

  void _addRoad(
    CareerState state,
    CrossroadKind kind, {
    required String chosen,
    required String other,
    required int weight,

    /// 選ぶ前の状態。渡さなければ今の状態（＝まだ何も当てていない）。
    Map<String, dynamic>? before,
  }) {
    // もしもの中では枝分かれしない。
    if (state.whatIf != null) return;
    _setCrossroads(
      crossroads.add(
        Crossroad(
          kind: kind,
          year: state.year,
          age: state.player.age,
          chosen: chosen,
          other: other,
          weight: weight,
        ),
        () => Crossroad.pack(before ?? state.toJson()),
      ),
    );
  }

  /// もしもの人生を歩いているときの、元の人生。引き継ぎコードから
  /// 始めた人には無い。
  CareerState? get original {
    final home = crossroads.home;
    if (home == null) return null;
    if (_originalFrom == home) return _original;
    _originalFrom = home;
    try {
      _original = CareerState.fromJson(Crossroad.unpack(home));
    } catch (_) {
      _original = null;
    }
    return _original;
  }

  String? _originalFrom;
  CareerState? _original;

  /// 元の人生の、その年の記録。
  SeasonRecord? originalSeason(int year) =>
      original?.history.where((h) => h.year == year).firstOrNull;

  /// **選ばなかったほうで生き直す。** 引退した人生はしまっておく。
  ///
  /// 強さはその日のまま、試合は引き直す。戻れなければ false で何も変えない。
  Future<bool> startWhatIf(Crossroad road) async {
    final home = _state;
    if (home == null || !home.retired || home.whatIf != null) return false;
    final CareerState back;
    try {
      back = CareerState.fromJson(Crossroad.unpack(road.snapshot));
    } catch (_) {
      return false;
    }
    final offer = switch (road.kind) {
      CrossroadKind.transfer => _career.renewalOffer(back),
      CrossroadKind.stay => _career.offerFrom(back, road.other),
      _ => null,
    };
    if (road.kind == CrossroadKind.stay && offer == null) return false;
    back.whatIf = road.withoutSnapshot;
    // 元の人生を書き終えてから、今の状態を差し替える。
    crossroads = crossroads.withHome(Crossroad.pack(home.toJson()));
    await _crossroadRepository.save(crossroads);
    _state = back;
    _inProgress = null;
    pendingEvent = null;
    lastHighlight = null;
    lastWeek = const WeekReport();
    switch (road.kind) {
      case CrossroadKind.transfer || CrossroadKind.stay:
        await advanceSeason(accepted: offer!);
      case CrossroadKind.injury:
        await setRehab(RehabPlan.values.byName(road.other));
      case CrossroadKind.national:
        await chooseNationalTeam(road.other);
      case CrossroadKind.rival:
        final event = LifeEvents.catalogue.firstWhere(
          (e) => e.requirement.rivalBeat == RivalBeat.injury,
        );
        pendingEvent = event;
        await resolveEvent(
          event.choices.firstWhere(
            (c) => (c.effect.rivalBond > 0) == (road.other == 'near'),
          ),
        );
    }
    return true;
  }

  /// 元の人生（引退した画面）に戻る。もしもの途中なら、そこまでは残らない。
  Future<void> returnHome() async {
    final home = original;
    if (home == null) return;
    _state = home;
    _inProgress = null;
    pendingEvent = null;
    lastWeek = const WeekReport();
    lastChallenges = const [];
    lastLegacyPoints = 0;
    lastDeclared = null;
    await _persist();
    _setCrossroads(crossroads.withHome(null));
    notifyListeners();
  }

  /// 直前の試合で名場面に残った1つ。結果の画面が出す。
  Highlight? lastHighlight;

  void _remember(CareerState state, List<Highlight> fresh) {
    if (fresh.isEmpty) return;
    state.highlights = Highlight.add(state.highlights, fresh);
  }

  void _record(CareerState state, ClubScenes made) {
    _publish(state, made.news);
    _remember(state, made.scenes);
  }

  /// 名場面を自分で選んで残す／外す。残せるのは [Highlight.shown] つまで。
  Future<void> toggleHighlight(Highlight target) async {
    final state = _state;
    if (state == null) return;
    final pins = state.highlights.where((h) => h.pinned).length;
    if (!target.pinned && pins >= Highlight.shown) return;
    state.highlights = [
      for (final h in state.highlights)
        h.same(target) ? h.withPin(!target.pinned) : h,
    ];
    if (state.retired) await _rewriteLegend(state);
    await _persist();
  }

  /// 引退したあとに選び直したものを、殿堂の記録にも写す。
  Future<void> _rewriteLegend(CareerState state) async {
    hall = hall.rewrite(
      Legend.from(
        state,
        secondCareer: state.secondCareer ?? _career.secondCareerFor(state),
      ),
    );
    await _hallRepository.save(hall);
  }

  /// 始まりの物語の目標に届いたか。届いたら一度だけ祝う。
  void _checkOrigin(CareerState state, {MatchResult? result}) {
    if (state.origin == null || state.originGoalMet) return;
    if (!Origins.reached(state, result: result)) return;
    state.originGoalMet = true;
    state.morale = state.morale.bump(Formulas.originGoalMorale);
    state.reputation = state.reputation.copyWith(
      fame: state.reputation.fame + Formulas.originGoalFame,
    );
    _publish(state, [Origins.news(state)]);
    _remember(state, [
      Highlights.of(
        state,
        state.origin == Origin.released
            ? HighlightKind.released
            : HighlightKind.originGoal,
        result: result,
      ),
    ]);
  }

  /// 引退した選手たち。**新しいキャリアを始めても消えない。**
  ///
  /// 引退画面に「この選手の記録は消えます」と書いてあって、本当に消えていた。
  /// 20年ぶんの選択の結果が、次の選手を作るために捨てられていた。
  Hall hall = const Hall();
  final CareerEngine _career;
  final MatchEngine _match;

  /// 波・停滞・出来事の抽選に使う。差し込めるようにしてあるのは、
  /// バランスのシミュレーションを同じ種で再現できるようにするため。
  final Random _random;
  late final LifeEvents _life = LifeEvents(random: _random);
  late final Cups _cups = Cups(random: _random);
  late final WorldCupEngine _world = WorldCupEngine(random: _random);

  /// 決着を待っているピッチ外の出来事。画面はこれを見て問いかけを出す。
  LifeEvent? pendingEvent;

  /// 能力値の総量。伸びたかどうかの判定に使う。
  static int _sumOf(Attributes attributes) =>
      Detail.values.fold(0, (s, d) => s + attributes.detail(d));

  /// 見出しを積む。古いものから落として、直近だけを持つ。
  void _publish(CareerState state, List<NewsItem> items) {
    if (items.isEmpty) return;
    state.news = [...items, ...state.news].take(Newsroom.keep).toList();
  }

  /// 直近の見出し。
  List<NewsItem> get news => _state?.news ?? const [];

  /// 次の試合が持つ意味。
  FixtureStake get stake =>
      _state == null ? FixtureStake.none : Newsroom.stakeFor(_state!);

  /// 試合を1つ終えるごとの、心と身体の積み上げ。
  ///
  /// 出れば気持ちが上がり、外れれば沈む。疲れは戻らずに溜まっていく。
  /// 好不調の波はここで出入りする。
  void _updateMood(CareerState state, MatchResult result) {
    final played =
        result.appearance == Appearance.start ||
        result.appearance == Appearance.sub;

    // 落ち込みだけは特性で和らぐ。上がるほうは誰でも同じ。
    final swing = switch (result.appearance) {
      Appearance.start => 1,
      Appearance.sub => 1,
      Appearance.benched => -3,
      Appearance.injured => -4,
      // 自分のせいで出られないのが一番こたえる。
      Appearance.suspended => -5,
    };
    final traits = state.player.traits;
    var morale = state.morale.bump(
      swing < 0
          ? (swing * traits.moraleFactor).round()
          : (swing * traits.moraleGainFactor).round(),
    );
    if (played && result.won) {
      morale = morale.bump((1 * traits.moraleGainFactor).round());
    }
    if (played && (result.rating ?? 6) >= 7.5) {
      morale = morale.bump((2 * traits.moraleGainFactor).round());
    }
    if (Origins.tornApart(state, result)) {
      morale = morale.bump(Formulas.originHarshMorale);
    }
    state.morale = morale;

    // 疲れの溜まり方は特性で変わる。
    final gained = switch (result.appearance) {
      Appearance.start => 3,
      Appearance.sub => 2,
      Appearance.benched || Appearance.injured || Appearance.suspended => 0,
    };
    state.fatigue = state.fatigue.add(
      (gained * state.player.traits.fatigueFactor).round(),
    );

    // 波。続いていれば1試合ぶん進め、切れていれば直近の出来から引き直す。
    state.form = state.form.tick();
    if (!state.form.isActive) {
      state.form = Momentum.roll(
        _random,
        recent: [
          for (final r in state.leagueResults)
            if (r.rating != null) r.rating!,
        ],
        // 波に乗りやすい選手は、良いほうにも悪いほうにも振れやすい。
        factor: state.player.traits.formFactor,
      );
    }

    // ピッチの外の出来事。試合と試合の間に起きる。
    if (pendingEvent == null) {
      // 名前のある人は、出来事に出てきて初めて人になる。
      final people = <PersonKind, String>{
        if (state.manager != null) PersonKind.manager: state.manager!.name,
        if (state.competitor != null)
          PersonKind.competitor: state.competitor!.name,
        if (state.partner != null) PersonKind.partner: state.partner!.name,
        if (state.mentor != null) PersonKind.mentor: state.mentor!.name,
        if (state.rival != null && !state.rival!.retired)
          PersonKind.rival: state.rival!.name,
        PersonKind.agent: state.agent.name,
      };
      final context = LifeContext(
        age: state.player.age,
        fame: state.reputation.fame,
        savings: state.finances.savings,
        abroad: state.club.countryId != state.player.nationality.primary,
        afterInjury: state.rehabWatch > 0,
        sponsorOffered: state.sponsorOffer != null,
        captaincyOffered: state.captaincyOffered,
        lowMorale: state.morale.needsCare,
        people: people,
        overall: state.player.overall,
        // 自分が選んだことが、ピッチの外の出来事になって返ってくる。
        pushingHard: state.effort == TrainingEffort.hard,
        promised: state.promise != null,
        lowCondition: state.player.condition < Formulas.lowConditionForEvents,
        rivalBeat: state.rival?.beat,
        clubMoment: ClubLegend.waiting(state),
      );
      // 返事を待っている打診は、抽選を待たずに出す。
      final waiting = _life.offerWaiting(context);
      final LifeEvent? next;
      if (waiting != null) {
        next = waiting;
      } else if (_life.fires()) {
        next = _life.pick(
          context,
          seen: state.seenEvents.toSet(),
          recent: state.recentEvents,
          // 一緒に練習している相手の話は出やすい。
          with_: switch (state.companion) {
            TrainingCompanion.alone => null,
            TrainingCompanion.partner => PersonKind.partner,
            TrainingCompanion.mentor => PersonKind.mentor,
            TrainingCompanion.rival => PersonKind.competitor,
          },
        );
      } else {
        next = null;
      }
      pendingEvent = next?.withNames(
        people,
        values: {
          // **もらう額を伏せない。** 受ければ疲労とコンディションを払う。
          '<sponsorAnnual>': '${state.sponsorOffer?.annual ?? 0}',
          '<club>': state.club.name,
          '<guests>': ClubLegend.guests(state),
          ...ClubLegend.songMarks(state),
        },
      );
    }
  }

  /// 出来事に答える。効きはすべて小さいが、選んだことは残る。
  Future<void> resolveEvent(LifeChoice choice) async {
    final state = _state;
    final event = pendingEvent;
    if (state == null || event == null) return;

    final e = choice.effect;
    // 同期の大けがへの答えは分かれ道になる。効きを当てる前を控える。
    final before =
        event.requirement.rivalBeat == RivalBeat.injury && state.whatIf == null
        ? state.toJson()
        : null;
    state.morale = state.morale.bump(e.morale);
    state.reputation = state.reputation.copyWith(
      fame: state.reputation.fame + e.fame,
    );
    state.relations = state.relations.bump(
      manager: e.manager,
      teammates: e.teammates,
    );
    // 入る金も出ていく金も、貯蓄の増減として同じ扱いにする。
    if (e.money != 0) state.finances = state.finances.spend(-e.money);
    state.fatigue = state.fatigue.add(e.totalFatigue);

    var personality = state.player.personality;
    personality = personality.bump(PersonalityAxis.confidence, e.confidence);
    personality = personality.bump(PersonalityAxis.ambition, e.ambition);
    personality = personality.bump(
      PersonalityAxis.professionalism,
      e.professionalism,
    );
    personality = personality.bump(PersonalityAxis.temper, e.temper);
    // 練習の外で身に付くもの。土台が足りなければ土台のほうが伸びる。
    //
    // **ポテンシャルに達していたら伸びない。** 練習も試合の成長も上限で
    // 止まるのに、出来事だけが突き抜けると、上限そのものが意味を失う。
    var attributes = state.player.attributes;
    if (e.train != null && !state.player.atPotential) {
      attributes = attributes.bumpDetail(
        Dependencies.resolve(e.train!, attributes),
        e.trainAmount,
      );
    }
    state.player = state.player.copyWith(
      personality: personality,
      attributes: attributes,
      condition: state.player.condition + e.condition,
    );
    // 閃き。すでに3つ持っていれば何も起きない（learn が弾く）。
    // **そのポジションで意味の無い技なら、覚えられるものに読み替える**——
    // 出来事は誰にでも起きるので、書いてある技をそのまま渡すと
    // GK が無回転シュートを覚える（実際に60%が覚えていた）。
    if (e.insight != null) {
      // **閃きは狙いに縛らない。** 一度そうしてみたが、届かないものを
      // 狙ったまま忘れた選手の 86.5% が個人技0個で引退した（実測）。
      // 枠を空けて待つのは練習のほうだけにして、贈り物は贈り物のまま置く。
      // 狙ったものが届いていれば、そちらを優先する。
      final aim = state.signatureAim;
      final Signature? wanted;
      if (aim != null &&
          !state.development.signatures.contains(aim) &&
          state.player.attributes.detail(aim.detail) >= Signature.requirement) {
        wanted = aim;
      } else {
        wanted = e.insight!.fitsPosition(state.player.position)
            ? e.insight
            : state.development.insightFor(state.player);
      }
      if (wanted != null) {
        state.development = state.development.learn(
          wanted,
          position: state.player.position,
        );
        if (state.signatureAim == wanted) state.signatureAim = null;
      }
    }

    switch (e.special) {
      case LifeSpecial.acceptSponsor:
        state.sponsor = state.sponsorOffer;
        state.sponsorOffer = null;
      case LifeSpecial.declineSponsor:
        state.sponsorOffer = null;
      case LifeSpecial.takeCaptain:
        state.captain = true;
        state.captaincyOffered = false;
      case LifeSpecial.declineCaptain:
        state.captaincyOffered = false;
      case LifeSpecial.foundCharity:
        state.charity = true;
      case LifeSpecial.none:
        break;
    }
    // 同期との関係。節目に答えたら、その節目は済み。
    final beat = event.requirement.rivalBeat;
    final rival = state.rival;
    if (rival != null && (e.rivalBond != 0 || beat != null)) {
      state.rival = rival.copyWith(
        warmth: rival.warmth + e.rivalBond,
        clearBeat: beat != null,
        met: beat == null ? null : [...rival.met, beat],
      );
      if (beat == RivalBeat.injury) {
        _addRoad(
          state,
          CrossroadKind.rival,
          chosen: e.rivalBond > 0 ? 'near' : 'far',
          other: e.rivalBond > 0 ? 'far' : 'near',
          weight: 14,
          before: before,
        );
      }
    }
    if (event.requirement.clubMoment case final moment?) {
      _record(
        state,
        ClubLegend.settle(state, moment, event.choices.indexOf(choice)),
      );
    }
    // 外から見える節目は、見出しにも残す。
    final headline = Newsroom.lifeMoment(state, e.special);
    if (headline != null) _publish(state, [headline]);

    if (event.once && !state.seenEvents.contains(event.id)) {
      state.seenEvents = [...state.seenEvents, event.id];
    }
    // 続けて同じ話を出さない。
    state.recentEvents = [
      event.id,
      ...state.recentEvents,
    ].take(CareerState.recentEventsKept).toList();
    pendingEvent = null;
    await _persist();
  }

  /// プレシーズンの過ごし方を決める。
  Future<void> setOffseason(Offseason plan) async {
    final state = _state;
    if (state == null) return;
    state.offseason = plan;
    state.player = state.player.copyWith(condition: plan.condition);
    state.reputation = state.reputation.copyWith(
      fame: state.reputation.fame + plan.fame,
    );
    await _persist();
  }

  /// 代表を選ぶ。複数の国籍を持っているときだけ意味がある。
  Future<void> chooseNationalTeam(String countryId) async {
    final state = _state;
    if (state == null) return;
    if (!state.player.nationality.has(countryId)) return;
    if (state.nationalTeam != countryId) {
      _addRoad(
        state,
        CrossroadKind.national,
        chosen: countryId,
        other: state.nationalTeam,
        weight: 20,
      );
    }
    state.nationalTeamId = countryId;
    await _persist();
  }

  /// 引退後の道を選ぶ。**進める道だけ。**
  Future<void> chooseSecondCareer(SecondCareer choice) async {
    final state = _state;
    if (state == null) return;
    if (_career.blockedReason(state, choice) != null) return;
    state.secondCareer = choice;
    if (state.retired) await _rewriteLegend(state);
    await _persist();
  }

  /// その道に進めない理由。進めるなら null。
  String? secondCareerBlocked(SecondCareer path) {
    final state = _state;
    if (state == null) return null;
    return _career.blockedReason(state, path);
  }

  /// 引退後の道の見立て。
  SecondCareer get suggestedSecondCareer =>
      _state == null ? SecondCareer.quiet : _career.secondCareerFor(_state!);

  /// 今節の起用。評価点で決めたうえで、疲れていれば休まされることがある。
  Appearance _selectionFor(CareerState state) {
    // **切り札は、毎試合必ず途中から出る**（2026-12-04）。先発は無い。
    if (state.superSub) return Appearance.sub;
    // 強豪ユースの控えは、最初の数節は途中から。
    if (Origins.startsOnBench(state)) return Appearance.sub;
    final decided = MatchEngine.decideAppearance(
      state.leagueResults,
      bonus: _appearanceBonus(state),
    );
    if (decided != Appearance.start) return decided;
    return _match.rotates(
          condition: state.player.condition,
          fatigue: state.fatigue.value,
        )
        ? Appearance.sub
        : Appearance.start;
  }

  /// 出場機会の下駄。監督の信頼・戦術との相性・方針・序列を足し合わせる。
  ///
  /// 評価点だけで決めると、監督も方針も競争相手も飾りになる。
  /// 練習した週の負傷判定に使う土台の確率。
  ///
  /// 専属スタッフ・生活習慣・累積疲労・復帰直後かどうかで変わる。
  /// 判定（`rollInjury`）と管理画面の「効き」が同じ式を読むために切り出してある。
  static double injuryBaseChanceFor(CareerState state) =>
      Formulas.injuryBaseChance *
      state.staff.injuryFactor *
      state.habits.injuryFactor *
      state.fatigue.injuryFactor *
      // **オフの過ごし方。画面には書いてあったが、読まれていなかった。**
      // 「鍛え込む（怪我も増える）」と「休む（怪我が遠のく）」で、実測の
      // 怪我が 21.5 と 22.6 回——倍率（1.2 と 0.8）が逆に出ていた。
      // 伸びの倍率（`_environmentFactor`）だけが効いていて、代償が無い。
      state.offseason.injuryFactor;

  /// 復帰直後の再発しやすさ。**式全体に掛ける**（`MatchEngine.injuryChance`）。
  ///
  /// 基準の項にだけ掛けていた頃は、確率の半分弱にしか届かなかった。
  static double injuryRelapseFactorFor(CareerState state) =>
      state.rehabWatch > 0 ? state.rehab.relapseFactor : 1.0;

  /// 今のまま練習した週に怪我をする確率。
  double get injuryChanceNow {
    final state = _state;
    if (state == null) return 0;
    return MatchEngine.injuryChance(
      state.player,
      baseChance: injuryBaseChanceFor(state),
      factor: injuryRelapseFactorFor(state),
    );
  }

  /// 次節の起用の見通し。判定と同じ式から出す。
  SelectionOutlook? get outlook {
    final state = _state;
    if (state == null || state.retired) return null;
    return SelectionOutlook.of(state, bonus: _appearanceBonus(state));
  }

  static double _appearanceBonus(CareerState state) {
    var bonus = Person.appearanceBonusFrom(state.relations);
    final manager = state.manager;
    if (manager != null) {
      bonus += manager.appearanceBonus(
        state.player.attributes,
        state.player.position,
      );
    }
    bonus += state.directive.appearanceBonus;
    bonus += Origins.appearanceBonus(state);
    // 一芸。突き抜けた1つがあれば、総合力が足りなくても監督は使いたがる。
    bonus += (Person.standoutOf(state.player) * 0.01).clamp(
      0.0,
      Formulas.standoutAppearance,
    );
    // **点を取る選手は干されない。** 評価点だけで決めていたので、
    // 「6.8だが決めている」選手と「7.0だが何もしていない」選手を
    // 区別できていなかった（平均は変動を嫌うので、安全な手が常に正しくなる）。
    bonus += MatchEngine.decisiveBonus(
      state.leagueResults,
      state.player.position,
    );
    // 同ポジションの競争相手との力の差。序列はここで決まる。
    final competitor = state.competitor;
    if (competitor != null) {
      bonus += ((state.player.overall - competitor.overall) * 0.02).clamp(
        -0.15,
        0.15,
      );
    }
    return bonus;
  }

  /// 練習の効きに掛かる環境の倍率。クラブの設備・メンター・方針。
  static double _environmentFactor(CareerState state) {
    final facilities = state.facilitiesWith(
      World.byId(state.club.countryId).prestige,
    );
    return facilities.growthFactor *
        (state.mentor?.mentorFactor(state.player.age) ?? 1.0) *
        state.directive.growthFactor *
        state.morale.growthFactor *
        state.offseason.growthFactor;
  }

  CareerState? _state;
  MatchInProgress? _inProgress;
  bool _loading = true;

  /// 直近の1週間で起きたこと。試合結果の画面で見せる。
  WeekReport lastWeek = const WeekReport();

  CareerState? get state => _state;
  MatchInProgress? get currentMatch => _inProgress;
  bool get loading => _loading;
  bool get hasCareer => _state != null;

  Future<void> init() async {
    _state = await _repository.load();
    // 最終節のあとで更新した人にも、その夏の大会を開く。
    if (_state != null) _world.open(_state!);
    hall = await _hallRepository.load();
    unawaited(
      _crossroadRepository.load().then((loaded) {
        // 読み終える前に新しいキャリアを始めていたら、そちらを残す。
        if (_state != null && crossroads.isEmpty) {
          crossroads = loaded;
          notifyListeners();
        }
      }),
    );
    _loading = false;
    notifyListeners();
  }

  /// 引退させた選手を、次のキャリアの世界に置く。
  ///
  /// 殿堂は**見るだけの記録**だった。20年かけて育てた選手が、
  /// 次のキャリアのロッカールームにも監督室にも居ない。
  /// 引退後の道（`SecondCareer`）がそのまま役になる——
  /// 監督になった選手は監督として、育成コーチはメンターとして現れる。
  ///
  /// **能力も戦術も動かさない。** 名前と印を差し替えるだけにして、
  /// 引き継ぎが有利にならないようにする（強くなるなら2周目のほうが
  /// 簡単になり、1周目の20年が軽くなる）。
  void _castLegends(CareerState state) {
    if (hall.isEmpty) return;
    final manager = state.manager;
    // 新任の監督だけが対象。在任中の監督が突然別人になるのはおかしい。
    if (manager != null && manager.tenure == 0 && !manager.fromLegend) {
      final legend = hall.castFor(
        (l) => l.canManage && l.name != state.player.name,
      );
      if (legend != null && _random.nextDouble() < Formulas.legendCastChance) {
        state.manager = manager.asLegend(legend.name);
      }
    }
    final mentor = state.mentor;
    if (mentor != null && !mentor.fromLegend) {
      final legend = hall.castFor(
        (l) => l.canCoach && l.name != state.player.name,
      );
      if (legend != null && _random.nextDouble() < Formulas.legendCastChance) {
        state.mentor = mentor.asLegend(legend.name);
      }
    }
  }

  /// 新しい選手で始める。始められたら true。
  ///
  /// [tickets] を渡すと天才チケットを1枚使い、[talent] がそのまま
  /// ポテンシャルになる。始められなければ false で、チケットは減らず、
  /// 今の状態（引退した選手と分かれ道）も変わらない。
  Future<bool> startCareer({
    required String name,
    required Position position,
    required int age,
    required Agent agent,
    Side side = Side.center,
    Physique? physique,
    PlayerLook? look,
    int? squadNumber,
    String? countryId,
    Map<AttributeKey, int> tweaks = const {},
    List<Trait>? traits,
    String? declaredChallenge,
    Origin? origin,
    Tickets? tickets,
    int? talent,
  }) async {
    CareerState build() => _career.startCareer(
      name: name,
      position: position,
      age: age,
      agent: agent,
      side: side,
      physique: physique,
      look: look,
      squadNumber: squadNumber,
      countryId: countryId,
      tweaks: tweaks,
      traits: traits,
      // **前の選手たちが残したものが、そのまま伸びしろになる。**
      potentialBonus: hall.potentialBonus,
      declaredChallenge: declaredChallenge,
      origin: origin,
      talent: tickets == null ? null : talent,
    );
    if (tickets != null) return _startWithTicket(tickets, build);
    _install(build());
    await _persist();
    return true;
  }

  void _install(CareerState next) {
    _state = next;
    _castLegends(next);
    next.beginSeasonRecord();
    _setCrossroads(const Crossroads());
    _inProgress = null;
    lastWeek = const WeekReport();
  }

  bool _usingTicket = false;

  /// 順番: 1枚を「使いかけ」にする → 選手を保存する → 使ったことにする。
  /// 途中で落ちても、次に開いたときの [holdsTicket] が片付ける。
  Future<bool> _startWithTicket(
    Tickets tickets,
    CareerState Function() build,
  ) async {
    final old = _state;
    if (_usingTicket || (old != null && !old.retired)) return false;
    _usingTicket = true;
    try {
      await tickets.settle(holdsTicket);
      final token = await tickets.use();
      if (token == null) return false;
      final CareerState next;
      try {
        next = build()..ticket = token;
        await _repository.save(next);
      } catch (_) {
        // 新しい選手が控えに残らないよう、前の状態を書き戻してから1枚戻す。
        try {
          old == null ? await _repository.clear() : await _repository.save(old);
        } catch (_) {}
        await tickets.settle((_) async => false);
        return false;
      }
      _install(next);
      await tickets.settle((_) async => true);
      await _persist();
      return true;
    } catch (_) {
      return false; // 枚数を保存できなかった（減っていない）。
    } finally {
      _usingTicket = false;
    }
  }

  /// その印のチケットで始めた選手が、保存されているか。
  Future<bool> holdsTicket(String token) async =>
      (await _repository.load())?.ticket == token;

  /// 今週の練習メニューを決める。
  Future<void> setMenu(TrainingMenu menu) async {
    final state = _state;
    if (state == null) return;
    state.menu = menu;
    await _persist();
  }

  /// 今週の居残り練習を決める。null ならやらない。
  Future<void> setDrill(SetPiece? drill) async {
    final state = _state;
    if (state == null) return;
    state.drill = drill;
    await _persist();
  }

  /// 伸びるはずだったぶんを、経験点として貯める先。
  void Function(AttributeKey, int) _awardTo(CareerState state) => (key, step) {
    final points = {...state.development.points};
    points[key] = (points[key] ?? 0) + step * Formulas.pointsPerGrowth;
    state.development = state.development.copyWith(points: points);
  };

  /// 自動で振るかどうかを切り替える。
  Future<void> setAutoSpend(bool value) async {
    final state = _state;
    if (state == null) return;
    state.autoSpend = value;
    await _persist();
  }

  /// その項目を1上げるのに要る経験点。画面にも判定にも同じ式を使う。
  int costOf(Detail detail) {
    final state = _state;
    if (state == null) return 0;
    return Formulas.experienceCost(state.player.attributes.detail(detail));
  }

  /// その項目に振れるか。
  ///
  /// 足りない・上限・ポテンシャル、どれも同じ「振れない」で潰さない。
  /// 理由は画面に出す（`reasonNotToSpend`）。
  bool canSpend(Detail detail) => reasonNotToSpend(detail) == null;

  /// 振れない理由。振れるなら null。
  String? reasonNotToSpend(Detail detail) {
    final state = _state;
    if (state == null) return tr('記録が無い', 'No record');
    final have = state.development.points[detail.category] ?? 0;
    final cost = costOf(detail);
    if (have < cost) return tr('${detail.category.label}の経験点が足りない（$have / $cost）', 'Not enough ${detail.category.label} points ($have / $cost)');
    if (state.player.atPotential) return tr('ポテンシャルに届いている', 'Already at the ceiling');
    final value = state.player.attributes.detail(detail);
    if (value >= state.player.ceilingFor(detail)) return tr('これ以上は上がらない', 'This will not go any higher');
    return null;
  }

  /// **自動で振る設定のとき、そのカテゴリの経験点を使い切る。**
  ///
  /// 振り先は `spendPoint` と同じ決め方（一番安い項目から、土台が
  /// 足りなければ土台）。別の式にすると、自動と手動で伸び方が変わる。
  void _spendAll(CareerState state, AttributeKey category) {
    // 上限・ポテンシャルで振れなくなったら止める。無限に回らないよう
    // カテゴリの項目数ぶんで打ち切る。
    for (var i = 0; i < category.details.length + 1; i++) {
      final have = state.development.points[category] ?? 0;
      if (have <= 0 || state.player.atPotential) return;
      final affordable = category.details
          .where((d) => costOf(d) <= have)
          .where(
            (d) =>
                state.player.attributes.detail(d) < state.player.ceilingFor(d),
          )
          .toList();
      if (affordable.isEmpty) return;
      // 一番安いところから。高いところを押し上げるのは、自分で振る側の仕事。
      affordable.sort((a, b) => costOf(a).compareTo(costOf(b)));
      final detail = affordable.first;
      final points = {...state.development.points};
      points[category] = have - costOf(detail);
      state.development = state.development.copyWith(points: points);
      state.development = state.development.aiming(detail);
      final resolved = Dependencies.resolve(
        detail,
        state.player.attributes,
        ceilingOf: state.player.ceilingFor,
        dedicationOf: state.development.dedicationOf,
      );
      state.player = state.player.copyWith(
        attributes: state.player.attributes.bumpDetail(
          resolved,
          1,
          max: state.player.ceilingFor(resolved),
        ),
      );
    }
  }

  /// 経験点を1つ振る。
  ///
  /// 土台が足りなければ、土台のほうが伸びる（練習と同じ扱い）。
  /// 別の式にすると、自分で振ったときだけ土台を無視できてしまう。
  Future<Detail?> spendPoint(Detail detail) async {
    final state = _state;
    if (state == null || !canSpend(detail)) return null;
    final cost = costOf(detail);
    final points = {...state.development.points};
    points[detail.category] = (points[detail.category] ?? 0) - cost;
    state.development = state.development.copyWith(points: points);

    state.development = state.development.aiming(detail);
    final target = Dependencies.resolve(
      detail,
      state.player.attributes,
      ceilingOf: state.player.ceilingFor,
      dedicationOf: state.development.dedicationOf,
    );
    state.player = state.player.copyWith(
      attributes: state.player.attributes.bumpDetail(
        target,
        1,
        max: state.player.ceilingFor(target),
      ),
    );
    await _persist();
    notifyListeners();
    return target;
  }

  /// コツを掴む。**1キャリアに1つだけ。取り消せない。**
  ///
  /// 特性は生まれ持ったもの、という前提はそのまま。ここで開けるのは
  /// 「20年やってきたことが、最後に1つだけ性質になる」という道だけ。
  Future<bool> learnKnack(Trait trait) async {
    final state = _state;
    if (state == null || !Knacks.canLearn(state)) return false;
    if (!Knacks.offer(state).contains(trait)) return false;
    state.player = Player.rebuild(
      state.player,
      attributes: state.player.attributes,
      potential: state.player.potential,
      traits: [...state.player.traits, trait],
    );
    state.learnedKnack = true;
    _publish(state, [Newsroom.knackLearned(state, trait)]);
    await _persist();
    notifyListeners();
    return true;
  }

  /// 今週どこまで踏み込むか。
  Future<void> setEffort(TrainingEffort effort) async {
    final state = _state;
    if (state == null) return;
    state.effort = effort;
    await _persist();
  }

  /// 今週、誰と組むか。居ない相手は選べない。
  Future<void> setCompanion(TrainingCompanion companion) async {
    final state = _state;
    if (state == null) return;
    if (!state.companionChoices.contains(companion)) return;
    state.companion = companion;
    await _persist();
  }

  /// 組んだ相手との関係が、その週に動く。
  /// 組んだ相手のぶんを積む。**何が積まれるかは選択肢が持っている。**
  ///
  /// ここに switch で書いていたので、`TrainingCompanion` の表を読んでも
  /// 何が得られるのか分からなかった。
  void _applyCompanion(CareerState state, TrainingCompanion companion) {
    if (companion.synergyGain > 0) {
      final partner = state.partner;
      if (partner != null) {
        state.partner = partner.withSynergy(
          partner.synergy + companion.synergyGain,
        );
      }
    }
    // 年長者から盗む。プロ意識はゆっくりしか動かない。
    if (companion.professionalismChance > 0 &&
        _random.nextDouble() < companion.professionalismChance) {
      state.player = state.player.copyWith(
        personality: state.player.personality.bump(
          PersonalityAxis.professionalism,
          1,
        ),
      );
    }
    // 張り合うと、ロッカールームでの立場が上がる。
    if (companion.teammatesGain > 0) {
      state.relations = state.relations.bump(
        teammates: companion.teammatesGain,
      );
    }
  }

  /// 監督に約束する。1シーズンに1つだけ。取り消せない。
  ///
  /// 与えられた目標と違って、これは**自分で選んだ数字**。
  /// 果たせば信頼と年俸が乗り、届かなければ両方を失う。
  Future<void> makePromise(ManagerPromise promise) async {
    final state = _state;
    if (state == null) return;
    if (!PromiseOffers.canPromise(state)) return;
    state.promise = promise;
    // 口にしたことは記事になる。逃げ道を消すのがこの機能の要。
    _publish(state, [Newsroom.promiseMade(state, promise)]);
    await _persist();
  }

  /// **今、代理人を変えられるか。** 動くのはシーズンの終わりだけ。
  ///
  /// 試合の合間に乗り換えられると、移籍の窓を作った意味が無くなる。
  bool get canChangeAgent {
    final state = _state;
    if (state == null || state.retired) return false;
    return state.seasonFinished;
  }

  /// 代理人の違約金（万円）。今の年俸から決まる。
  int get agentSwitchFee =>
      _state == null ? 0 : Formulas.agentSwitchFee(_state!.salary);

  /// 今の代理人以外の候補。
  List<Agent> get agentChoices => [
    for (final a in Agent.pool)
      if (a.name != _state?.agent.name) a,
  ];

  /// 代理人を変える。違約金は貯蓄から前払いする。
  ///
  /// **払えないなら変えられない。** 金の使い道を1つ増やす形にしてある。
  bool changeAgent(Agent agent) {
    final state = _state;
    if (state == null || !canChangeAgent) return false;
    if (agent.name == state.agent.name) return false;
    final fee = agentSwitchFee;
    if (state.finances.savings < fee) return false;
    state.finances = state.finances.spend(fee);
    state.agent = agent;
    _persist();
    notifyListeners();
    return true;
  }

  /// クラブに方針を伝える。
  Future<void> setDirective(Directive directive) async {
    final state = _state;
    if (state == null) return;
    state.directive = directive;
    state.relations = state.relations.bump(
      manager: directive.managerDrift,
      teammates: directive.teammatesDrift,
    );
    await _persist();
  }

  /// 復帰の進め方を決める。
  /// **重傷が身体に残すぶんを清算する。**
  ///
  /// 復帰したときと、シーズンの切れ目で怪我が消えたときの両方から呼ぶ。
  /// 片方だけに置いていたら、**残り4試合以下でシーズンを跨いだ重傷は
  /// 復帰の処理を通らずに消え、ダメージが丸ごと落ちていた**
  /// （`balance_sim` でピークが 77.1 → 77.5 に上がって気付いた）。
  void _settleSevere(CareerState state, Injury injury) {
    if (!state.pendingSevere) return;
    final (attributes, potential) = _match.applySevereInjury(
      state.player,
      injury,
      factor: state.rehab.damageFactor,
    );
    state.player = Player.rebuild(
      state.player,
      attributes: attributes,
      potential: potential,
    );
    state.pendingSevere = false;
    // **衰え始めは戻らない。** 能力値の目減りは伸び直せるが、ここは伸び直せない。
    state.declineYearsLost += state.rehab.declineYears;
  }

  /// 復帰の進め方を変える。
  ///
  /// **離脱中に変えたら、残りの試合数もその場で引き直す。**
  /// 長さは怪我をした瞬間に決まっていたので、画面に3択が出ている時点では
  /// もう動かせなかった——選ばせているのに何も起きない状態だった。
  Future<void> setRehab(RehabPlan plan) async {
    final state = _state;
    if (state == null) return;
    final before = state.rehab;
    final injury = state.injury;
    if (before != plan && injury?.severity == InjurySeverity.severe) {
      _addRoad(
        state,
        CrossroadKind.injury,
        chosen: plan.name,
        other: before.name,
        weight: 16,
      );
    }
    state.rehab = plan;
    if (injury != null && before != plan) {
      state.injury = Injury(
        name: injury.name,
        severity: injury.severity,
        matchesOut: max(
          1,
          (injury.matchesOut * plan.lengthFactor / before.lengthFactor).round(),
        ),
      );
    }
    await _persist();
  }

  /// ポジションを変える。適性が足りなければ何も起きない。
  ///
  /// 本職を離れると総合力が落ちるが、出続ければ適性は上がっていく。
  /// 衰えた選手が生き延びる道であり、序列争いから逃げる道でもある。
  bool convertPosition(Position position) {
    final state = _state;
    if (state == null) return false;
    if (!state.player.aptitude.canConvert(position)) return false;
    state.player = state.player.copyWith(position: position);
    _persist();
    return true;
  }

  /// 生活習慣を変える。
  Future<void> setHabits(Habits habits) async {
    final state = _state;
    if (state == null) return;
    state.habits = habits;
    await _persist();
  }

  /// 専属スタッフを雇う（level 0 で解雇）。
  ///
  /// 契約金は貯蓄から前払いする。払えないなら雇えない。
  bool hireStaff(StaffKind kind, int level) {
    final state = _state;
    if (state == null) return false;
    final next = state.staff.withLevel(kind, level);
    final delta = next.costPerSeason - state.staff.costPerSeason;
    if (delta > state.finances.savings) return false;
    state.staff = next;
    _persist();
    return true;
  }

  /// 自動で進めるときの選び方を決める。
  Future<void> setSimStyle(SimStyle style) async {
    final state = _state;
    if (state == null) return;
    state.simStyle = style;
    await _persist();
  }

  /// 次の試合を始める。
  ///
  /// 代表ウィークなら代表戦、負傷中なら試合には出ない。
  ///
  /// [forcedScenarios] は管理画面（開発用）から局面を指定して入るときだけ使う。
  void startNextMatch({List<Scenario>? forcedScenarios}) {
    final state = _state;
    if (state == null || state.retired) return;
    if (state.pendingInternational) return startInternational();
    if (state.seasonFinished) return;

    final matchday = state.matchday;
    _inProgress = _match.start(
      forcedScenarios: forcedScenarios,
      // 重い試合だけを厚くする（局面 2 → 8）。判定は Newsroom に1か所。
      big: Newsroom.isBigFixture(state),
      // 切り札は、入ってからの局面が1つ多い（2026-12-04）。
      extraScenarios: state.superSub ? Formulas.superSubExtraScenarios : 0,
      matchday: matchday,
      player: state.player,
      club: state.club,
      opponent: state.opponentFor(matchday),
      home: state.isHome(matchday),
      development: state.development,
      allyBonus: state.partner?.synergyBonus ?? 0,
      moodBonus: state.morale.chanceModifier + state.form.chanceModifier,
      extraRating: state.captain ? Formulas.captainRatingBonus : 0,
      // 監督が重く見る能力。試合で選んだことが監督に届く唯一の経路。
      favoured: state.manager?.tactic.favours ?? const [],
      // 累積疲労は終盤の落ち込みに効く。ここまで試合の中では何も起きなかった。
      fatigue: state.fatigue.value,
      seasonsAtClub: CareerEngine.seasonsAtClub(state),
      appearance: state.suspended
          ? Appearance.suspended
          : state.injured
          ? Appearance.injured
          // 登録メンバーから外れていると、そもそもベンチにも入れない。
          : !state.squadStatus.canPlay
          ? Appearance.benched
          // 監督の構想から外れていれば、力があっても使われない。
          : state.frozenOut
          ? Appearance.benched
          : _selectionFor(state),
    );
    notifyListeners();
  }

  /// カップ戦の週が来ていれば、その1試合を組む。
  ///
  /// 節を消化した後にだけ呼ぶ。同じ週に2試合は入れない
  /// （代表ウィークが先に立っていれば、カップはその次の週に回る）。
  void _scheduleCup(CareerState state) {
    if (state.isCupWeek || state.pendingInternational) return;
    if (state.seasonFinished) return;
    final matchday = state.leagueResults.length;
    for (final run in state.liveCups) {
      final weeks = run.kind == CupKind.domestic
          ? state.domesticCupWeeks
          : state.continentalCupWeeks;
      final played = state.cupResults.where((r) => r.cup == run.kind).length;
      if (played >= weeks.length) continue;
      // 予定を1つでも取りこぼすと、その大会はそこで止まったままになる
      // （`played` が増えないので、次の週も同じ予定を待ち続ける）。
      // 過ぎた予定は、次のリーグ戦の後に拾う。
      if (weeks[played] > matchday) continue;
      state.pendingCup = run.next ?? _cups.drawTie(state, run);
      run.next = null;
      return;
    }
  }

  /// カップ戦を始める。
  void startCupMatch() {
    final state = _state;
    final tie = state?.pendingCup;
    if (state == null || tie == null) return;

    // 出られない理由はリーグ戦と同じ順で見る。
    final blocked = state.suspended
        ? Appearance.suspended
        : state.injured
        ? Appearance.injured
        : !state.squadStatus.canPlay || state.frozenOut
        ? Appearance.benched
        : null;
    _inProgress = _match.start(
      // 勝ち上がるほど重くなる。早いラウンドは控えの出番。
      big: tie.round.index >= CupRound.quarter.index,
      matchday: state.matchday,
      player: state.player,
      club: state.club,
      opponent: Club(
        id: 'cup-${tie.opponentName}',
        name: tie.opponentName,
        strength: tie.opponentStrength,
        tier: 1,
        countryId: state.club.countryId,
      ),
      home: tie.home,
      development: state.development,
      allyBonus: state.partner?.synergyBonus ?? 0,
      moodBonus: state.morale.chanceModifier + state.form.chanceModifier,
      extraRating: state.captain ? Formulas.captainRatingBonus : 0,
      favoured: state.manager?.tactic.favours ?? const [],
      fatigue: state.fatigue.value,
      seasonsAtClub: CareerEngine.seasonsAtClub(state),
      cup: tie.kind,
      title: '${tie.kind.label} ${tie.round.label}',
      isFinal: tie.round == CupRound.finalRound,
      neutral: tie.round == CupRound.finalRound,
      appearance: blocked ?? _cupSelectionFor(state, tie),
    );
    notifyListeners();
  }

  /// カップ戦での起用。
  ///
  /// 早いラウンドは控えと若手が出る場。序列が上の選手ほど休まされる。
  /// ここを素通しにすると、カップは「主力の試合数が増えるだけ」の装置になり、
  /// 若手が出番を掴むという現実の構図が消える。
  Appearance _cupSelectionFor(CareerState state, CupTie tie) {
    final bonus = _appearanceBonus(state) + Cups.selectionBonus(tie.round);
    final likely = MatchEngine.decideAppearance(
      state.leagueResults,
      bonus: bonus,
    );
    if (Cups.rotatesIn(tie.round) &&
        likely == Appearance.start &&
        _appearanceBonus(state) > Formulas.cupRestFrom &&
        _random.nextDouble() < Formulas.cupRestChance) {
      // 主力は休ませる。
      return Appearance.benched;
    }
    return likely;
  }

  /// 代表戦を始める。招集されていなければ何も起きない（週だけ消える）。
  void startInternational() {
    final state = _state;
    if (state == null || !state.pendingInternational) return;

    if (!state.calledUp || state.injured) {
      state.pendingInternational = false;
      _persist();
      return;
    }

    _inProgress = _match.start(
      // 代表戦は数が少なく、1試合が重い。
      big: true,
      matchday: state.matchday,
      player: state.player,
      club: National.homeFor(state.nationalTeam),
      opponent: _career.extras.pickOpponent(state),
      home: true,
      appearance: Appearance.start,
      development: state.development,
      international: true,
      title: tr('代表戦', 'International'),
    );
    notifyListeners();
  }

  /// 進行中の世界大会。無ければ null。
  WorldCup? get worldCup =>
      _state?.inWorldCup ?? false ? _state!.worldCup : null;

  /// 世界大会の次の相手。
  Club? get worldCupOpponent =>
      worldCup == null ? null : _world.opponentOf(worldCup!);

  /// 季末に、開くべき大会があれば開く。途中のものがあれば true。
  bool openWorldCup() {
    if (_state == null) return false;
    _world.open(_state!);
    return worldCup != null;
  }

  /// 発表・合宿・帰国の場面を1つ進める。
  Future<void> advanceWorldCup() async {
    final state = _state;
    final w = worldCup;
    if (state == null || w == null) return;
    switch (w.phase) {
      case WorldCupPhase.announcement:
        _publish(state, [WorldCupEngine.announced(state, w)]);
        w.phase = w.selected ? WorldCupPhase.camp : WorldCupPhase.summer;
      case WorldCupPhase.camp:
        if (state.injury != null) _settleSevere(state, state.injury!);
        WorldCupEngine.joinCamp(state);
        w.phase = WorldCupPhase.play;
      case WorldCupPhase.home:
        state.morale = state.morale.bump(WorldCupEngine.homeMorale(state, w));
        w.phase = WorldCupPhase.done;
      case _:
        return;
    }
    await _persist();
  }

  /// 前の晩の過ごし方を選ぶ。
  Future<void> spendWorldCupEve(WorldCupEve choice) async {
    if (worldCup?.phase != WorldCupPhase.eve) return;
    WorldCupEngine.spendEve(_state!, choice);
    await _persist();
  }

  /// 選ばれなかった夏の過ごし方を選ぶ。
  Future<void> spendWorldCupSummer(WorldCupSummer choice) async {
    final state = _state;
    if (state == null || worldCup?.phase != WorldCupPhase.summer) return;
    WorldCupEngine.spendSummer(state, choice);
    if (choice == WorldCupSummer.pundit) {
      state.reputation = state.reputation.copyWith(
        fame: state.reputation.fame + 4,
      );
    }
    if (choice == WorldCupSummer.train) {
      final key = state.menu.keys.firstOrNull ?? AttributeKey.physical;
      final points = Map<AttributeKey, int>.from(state.development.points);
      points[key] = (points[key] ?? 0) + Formulas.pointsPerGrowth;
      state.development = state.development.copyWith(points: points);
      if (state.autoSpend) _spendAll(state, key);
    }
    await _persist();
  }

  /// 世界大会の次の試合を始める。
  void startWorldCupMatch() {
    final state = _state;
    final w = worldCup;
    if (state == null || w == null || w.phase != WorldCupPhase.play) return;
    _inProgress = _match.start(
      big: true,
      matchday: NewsItem.worldCupMatchday + w.games.length + 1,
      player: state.player,
      club: National.homeFor(state.nationalTeam),
      opponent: _world.opponentOf(w),
      home: true,
      neutral: true,
      appearance: WorldCupEngine.appearanceFor(w),
      development: state.development,
      moodBonus: state.morale.chanceModifier,
      international: true,
      gap: Formulas.worldCupGap,
      title: tr('世界大会 ${w.nextLabel}', 'World tournament - ${w.nextLabel}'),
      isFinal: w.round == CupRound.finalRound,
    );
    notifyListeners();
  }

  /// 大会を最後まで自動で進める。
  Future<void> simulateWorldCup() async {
    while (worldCup != null) {
      switch (worldCup!.phase) {
        case WorldCupPhase.play:
          startWorldCupMatch();
          await simulateMatch();
        case WorldCupPhase.eve:
          await spendWorldCupEve(WorldCupEve.rest);
        case WorldCupPhase.summer:
          await spendWorldCupSummer(WorldCupSummer.watch);
        case _:
          await advanceWorldCup();
      }
    }
  }

  /// 決勝のハーフタイムに1つ選ぶ。返すのは、そのあとの1文。
  String? callHalfTime(HalfTime choice) {
    final match = _inProgress;
    if (match == null || !match.atHalfTime) return null;
    final text = match.callHalfTime(
      choice,
      managerTrust: _state!.relations.manager,
    );
    notifyListeners();
    return text;
  }

  /// PK戦で、蹴る番を選ぶ。
  void beginShootout(int turn) {
    _inProgress?.shootout?.begin(turn);
    notifyListeners();
  }

  /// PK戦の自分の1本。
  void takePenalty(PenaltySide side) {
    _inProgress?.shootout?.take(side);
    notifyListeners();
  }

  /// 切り札を構える（null で外す）。
  ///
  /// 個人技は身に付くと常に少しだけ効くだけで、**使いどころの判断が
  /// どこにも無かった**。1試合に1回、ここで出すと決められるようにする。
  void armSignature(Signature? signature) {
    _inProgress?.arm(signature);
    notifyListeners();
  }

  ScenarioResolution? choose(int optionIndex) {
    final match = _inProgress;
    if (match == null || match.isFinished) return null;
    final resolution = match.choose(match.current.options[optionIndex]);
    notifyListeners();
    return resolution;
  }

  /// 今の試合を最後まで自動で進めて終える。
  ///
  /// 局面の途中からでも呼べる。残りをスタイルに沿って選ぶ。
  Future<MatchResult?> simulateMatch() async {
    final state = _state;
    if (state == null) return null;
    if (_inProgress == null) {
      if (state.isCupWeek) {
        startCupMatch();
      } else {
        startNextMatch();
      }
    }
    final match = _inProgress;
    if (match == null) return null;
    match.autoPlay(state.simStyle);
    return finishMatch();
  }

  /// 止まる理由が出るまで自動で進める。
  ///
  /// 負傷・代表ウィーク・シーズン終了で止まる。何も起きなくても
  /// [limit] 試合で一度止めて、状況を見せる。
  Future<SimReport> simulateUntilEvent({int limit = 60}) async {
    final results = <MatchResult>[];
    var stop = SimStop.limit;
    Injury? injury;

    for (var i = 0; i < limit; i++) {
      final state = _state;
      if (state == null || state.retired) break;
      autoComeback();
      if (state.seasonFinished) {
        stop = SimStop.seasonEnd;
        break;
      }
      if (state.pendingInternational) {
        stop = SimStop.callUp;
        break;
      }
      final wasInjured = state.injured;
      final result = await simulateMatch();
      if (result == null) break;
      results.add(result);
      // カップ戦は週を1つ使うが、節は進まない。
      // 上限を節の数で切ると、カップ戦のぶんだけ手前で止まる。

      if (!wasInjured && lastWeek.newInjury != null) {
        stop = SimStop.injury;
        injury = lastWeek.newInjury;
        break;
      }
      if (_state!.seasonFinished) {
        stop = SimStop.seasonEnd;
        break;
      }
      if (_state!.pendingInternational) {
        stop = SimStop.callUp;
        break;
      }
    }

    return SimReport(results: results, stoppedBy: stop, injury: injury);
  }

  /// 試合を終えて結果を反映する。成長・練習・負傷もここでまとめて進める。
  Future<MatchResult?> finishMatch() async {
    final state = _state;
    final match = _inProgress;
    if (state == null || match == null) return null;

    // **的は結果を出す前に決める。** 後から決めると、達成する的を選べてしまう。
    final target = MatchTarget.of(state);
    final result = match.finish();
    _career.applyResult(state, result);
    // 名場面と直接対決。出来事（初めての対決）が読むので、気持ちより先に。
    final scene = Highlights.fromMatch(state, result);
    if (scene != null) _remember(state, [scene]);
    final rival = state.rival;
    if (rival != null) state.rival = Rivalry.afterMatch(rival, result);
    // 今節の的。達成すれば小さく払う。
    //
    // **リーグ戦だけで数える。** カップ戦は節を進めないので、同じ「第7節の
    // 的」が2回判定されていた（1回目で外すと、まだ来ていないリーグ戦の前に
    // 連続が切れる）。目標も約束もリーグ戦で数えるという決まりに揃える。
    lastTargetMet = result.isLeague && target.metBy(result);
    // **連続は出た試合だけで数える。** 外しても、出られなくても切れる。
    // 出ていない試合を素通りにすると、ベンチにいるあいだ連続が守られて
    // しまい、「出続ける」ことの値打ちが消える。
    lastTargetPoints = 0;
    if (!result.isLeague) {
      // カップ戦・代表戦は素通り。伸びも切れもしない。
    } else if (lastTargetMet) {
      state.targetStreak++;
      state.finances = Finances(
        savings: state.finances.savings + MatchTarget.reward,
        lifestyle: state.finances.lifestyle,
      );
      // 節目では、その的が問うている能力に経験点が入る。お金と違って
      // 経験点の値段は上がらないので、終盤まで同じ重さで効く。
      if (state.targetStreak % MatchTarget.streakStep == 0) {
        lastTargetPoints = MatchTarget.streakPoints;
        final points = Map<AttributeKey, int>.from(state.development.points);
        points[target.category] =
            (points[target.category] ?? 0) + lastTargetPoints;
        state.development = state.development.copyWith(points: points);
        // **既定（自動で振る）だと、貯めた経験点は誰も使わない。**
        // 自動のときは貯めずにその場で伸ばしているので、ここへ足すだけでは
        // 一生眠ったままになる（`balance_sim` が master と 1 も動かなかった）。
        if (state.autoSpend) _spendAll(state, target.category);
      }
    } else {
      state.targetStreak = 0;
    }

    if (state.rehabWatch > 0) state.rehabWatch--;
    _applyCards(state, result);
    _updateMood(state, result);
    // **残って課題をこなす道**（2026-12-04）。出られない日々を、
    // 練習で見せる。信頼は毎節少しずつ戻るが、気持ちは削れる。
    if (state.frozenOut &&
        state.comeback == Comeback.stay &&
        result.isLeague) {
      state.relations = state.relations.bump(
        manager: Formulas.comebackStayTrust,
      );
      state.morale = state.morale.bump(Formulas.comebackStayMorale);
    }
    _publish(state, Newsroom.afterMatch(state, result));
    if (result.isLeague) _maybeOfferSuperSub(state);
    _checkOrigin(state, result: result);
    _record(state, ClubLegend.afterMatch(state, result));
    // 見せる4つに入ったときだけ知らせる。
    lastHighlight = Highlight.pick(state.highlights)
        .where((h) => h.isMatch && h.year == state.year)
        .where((h) => h.matchday == result.matchday)
        .where((h) => h.opponentName == result.opponentName)
        .lastOrNull;

    // 出たポジションの適性と、相方との呼吸が伸びる。
    if (result.appearance == Appearance.start ||
        result.appearance == Appearance.sub) {
      state.player = state.player.copyWith(
        aptitude: state.player.aptitude.playedAt(state.player.position),
      );
      final partner = state.partner;
      if (partner != null) {
        // 出ただけで +2 だった頃は、プレイヤーの関与がゼロだった。
        // 味方を活かす手を選んだぶんが、そのまま呼吸になる。
        // 条件の話ばかりしている選手は、ロッカールームで浮く。
        // 呼吸はそのぶん深まらない。
        state.partner = partner.withSynergy(
          partner.synergy +
              ((1 + result.assistAttempts * 2) * state.directive.synergyFactor)
                  .round(),
        );
      }
      _applyTacticFit(state, result);
    }

    // 経験・選択の癖・相手への慣れは、出た試合ぶんだけ積み上がる。
    state.development = state.development.afterMatch(
      appearance: result.appearance,
      international: result.international,
      style: ClubStyle.of(match.opponent),
      used: match.resolutions.map((r) => r.key),
    );

    // どの能力で、何回勝負して、何回通ったか。練習の答え合わせに使う。
    for (final resolution in match.resolutions) {
      state.recordMoment(resolution.key, success: resolution.success);
    }
    // どの特性が、何回の局面で効いたか。特性の答え合わせに使う。
    state.recordTraitHits(match.traitHits);

    if (result.international) {
      final w = worldCup;
      if (w != null && w.phase == WorldCupPhase.play) {
        _publish(state, _world.applyResult(state, w, result));
        // 大会の疲れは残るが、次の試合までに少し戻る。
        state.player = state.player.copyWith(
          condition: max(
            70,
            MatchEngine.conditionAfterMatch(
              state.player,
              played: result.appearance.played,
            ),
          ),
        );
      }
      state.pendingInternational = false;
      _inProgress = null;
      lastWeek = WeekReport(timeline: match.timeline);
      await _persist();
      return result;
    }

    // カップ戦。勝ち上がりを進めて、その週は終わり。
    //
    // **連戦の週は練習ができない。** リーグ戦のぶんに足して練習まで積めると、
    // カップ戦は「試合数が増えて強くなるだけ」の装置になる。
    // 現実でも中2日で練習はできない。
    final tie = state.pendingCup;
    if (tie != null && result.cup != null) {
      final run = tie.kind == CupKind.domestic
          ? state.domesticCup
          : state.continentalCup;
      if (run != null) {
        run.next = _cups.applyResult(run, tie, result);
        _publish(state, Newsroom.afterCup(state, run, tie, result));
      }
      state.pendingCup = null;
      // 試合ぶんの消耗と累積疲労だけは乗る。
      state.player = state.player.copyWith(
        condition: MatchEngine.conditionAfterMatch(
          state.player,
          played: result.appearance != Appearance.benched,
        ),
      );
      // 延長まで戦った身体は、壊れることがある。
      Injury? hurt;
      if (result.extraTime && result.appearance.played && !state.injured) {
        hurt = _match.rollInjury(
          state.player,
          baseChance: Formulas.overtimeInjuryChance,
          fatigue: state.fatigue.value,
        );
        if (hurt != null) {
          state.pendingSevere = hurt.severity == InjurySeverity.severe;
          state.injury = hurt;
        }
      }
      _inProgress = null;
      lastWeek = WeekReport(
        timeline: match.timeline,
        cup: tie,
        newInjury: hurt,
      );
      await _persist();
      return result;
    }

    var player = state.player;
    Injury? newInjury;
    var recovered = false;

    if (state.injured) {
      // 離脱中は成長も練習もしない。試合数だけ消化する。
      final next = state.injury!.tick();
      if (next.healed) {
        // 重傷が身体に残すぶんは、戻し方で変わる。
        final severity = state.injury!.severity;
        state.player = player;
        _settleSevere(state, state.injury!);
        player = state.player;
        state.injury = null;
        recovered = true;
        // 重い怪我ほど、戻ってからの窓も長い。
        state.rehabWatch = Formulas.rehabWatchFor(severity);
        player = player.copyWith(condition: state.rehab.conditionOnReturn);
      } else {
        state.injury = next;
      }
      lastWeek = WeekReport(timeline: match.timeline, recovered: recovered);
    } else {
      final before = _sumOf(player.attributes);
      Detail? declined;
      var shielded = false;
      player = player.copyWith(
        attributes: _match.grow(
          // その週に練習するカテゴリは衰えから守られる。
          protect: state.menu.keys,
          declined: (detail, wasShielded) {
            declined = detail;
            shielded = wasShielded;
          },
          development: state.development,
          // 狙った項目を積む。**伸びたかどうかではなく狙った回数**を数える——
          // 頭打ちで土台に回された回も入れないと、鎖の深い項目は永久に尖れない。
          aimed: (detail) =>
              state.development = state.development.aiming(detail),
          toPoints: state.autoSpend ? null : _awardTo(state),
          player,
          result.rating,
          used: match.successes,
          focus: state.focus,
          // 追い込み続けた身体は早く落ちる。流してきた身体は遅く落ちる。
          declineOffset:
              state.staff.declineAgeOffset +
              (state.superSub ? Formulas.superSubDeclineYears : 0) +
              Formulas.declineOffsetForStrain(state.development.strain) -
              // 重傷から無理に戻った身体は、早く落ちる。
              state.declineYearsLost,
          plateau: state.development.inPlateau,
          environment: _environmentFactor(state),
        ),
      );
      // 疲れているなら、その週は自動で休む。居残りも止める
      // （居残りだけ残すと、休んだつもりで怪我をする）。
      final tired = state.shouldAutoRest(
        MatchEngine.conditionAfterMatch(
          player,
          played: result.appearance != Appearance.benched,
        ),
      );
      // 組む相手が移籍でいなくなっていたら、一人に戻す。
      // 居ない相手と組んだことにして手応えだけ上がるのが一番まずい。
      if (!state.companionChoices.contains(state.companion)) {
        state.companion = TrainingCompanion.alone;
      }
      final companion = tired ? TrainingCompanion.alone : state.companion;
      final effort = tired ? TrainingEffort.easy : state.effort;
      // 身体の消耗は、その週の踏み込み方の落ち着き先へ少しだけ寄る。
      // 自動で休んだ週も「流した週」として身体が戻る（実際に休んでいる）。
      state.development = state.development.copyWith(
        strain: Formulas.driftStrain(
          state.development.strain,
          (effort.strain + companion.strainShift).clamp(0.0, 100.0),
        ),
      );
      final week = _match.applyWeek(
        player,
        menu: tired ? TrainingMenu.rest : state.menu,
        effort: effort,
        companion: companion,
        drill: tired ? null : state.drill,
        staff: state.staff,
        habits: state.habits,
        development: state.development,
        focus: state.focus,
        signatureAim: state.signatureAim,
        plateau: state.development.inPlateau,
        environment: _environmentFactor(state),
        fatigue: state.fatigue.value,
        aimed: (detail) => state.development = state.development.aiming(detail),
        toPoints: state.autoSpend ? null : _awardTo(state),
        // 戻ったばかりの身体は、練習でも壊れやすい。
        relapse: state.rehabWatch > 0 ? state.rehab.relapseFactor : 1.0,
        played: result.appearance != Appearance.benched,
      );
      player = player.copyWith(
        attributes: week.attributes,
        condition: week.condition,
        setPieces: week.setPieces,
        physique: week.physique,
      );
      // 溜まった疲労が抜けるのは、メニューが持っているぶんだけ
      // （完全に休んだ週のみ。リカバリーでは抜けない）。
      final done = tired ? TrainingMenu.rest : state.menu;
      if (done.fatigueRelief > 0) {
        state.fatigue = state.fatigue.add(-done.fatigueRelief);
      }
      // 追い込んだ週の積み上げ。限界突破の条件になる。
      if (week.outcome == TrainingOutcome.great) {
        state.development = state.development.copyWith(
          greatWeeks: state.development.greatWeeks + 1,
        );
      }
      // 伸びが続けば、どこかで足踏みが来る。
      state.development = state.development.afterGrowth(
        grew: _sumOf(week.attributes) > before,
        random: _random,
        plateauFactor: state.player.traits.plateauFactor,
      );
      if (week.learned != null) {
        state.development = state.development.learn(
          week.learned!,
          position: state.player.position,
        );
        // 掴んだら狙いは外す。狙ったままだと、残りの枠がずっと空で待つ。
        if (state.signatureAim == week.learned) state.signatureAim = null;
      }
      if (week.polished != null) {
        state.development = state.development.polish(week.polished!);
      }
      newInjury =
          week.injury ??
          _match.rollInjury(
            player,
            baseChance: injuryBaseChanceFor(state),
            factor: injuryRelapseFactorFor(state),
            fatigue: state.fatigue.value,
            strain: state.development.strain,
          );
      if (newInjury != null) {
        // 復帰の進め方で離脱の長さが変わる。
        newInjury = Injury(
          name: newInjury.name,
          severity: newInjury.severity,
          matchesOut: max(
            1,
            (state.rehab.lengthFor(newInjury) * state.player.traits.rehabFactor)
                .round(),
          ),
        );
        // **恒久ダメージは復帰のときに効かせる。** ここで確定させると、
        // そのあと「慎重に戻す」を選んでも何も変わらない。
        state.pendingSevere = newInjury.severity == InjurySeverity.severe;
        state.injury = newInjury;
      }
      // 組んだ相手との関係は、組んだその週に動く。
      // 「一緒に練習した」ことが呼吸にもロッカールームにも届く。
      _applyCompanion(state, companion);

      lastWeek = WeekReport(
        timeline: match.timeline,
        autoRested: tired,
        outcome: week.outcome,
        companion: companion,
        trained: week.trained,
        learned: week.learned,
        polished: week.polished,
        weakFootAwakened: week.weakFootAwakened,
        plateau: state.development.inPlateau,
        drilled: week.drilled,
        redirected: week.redirected,
        deadBall: match.deadBallText,
        newInjury: newInjury,
        declined: declined,
        shielded: declined == null ? const [] : state.menu.keys,
        declineRedirected: shielded,
      );
    }

    state.player = player;

    // 代表の招集は節が進むごとに見直す。
    state.calledUp = _career.extras.shouldCallUp(state);
    if (_career.extras.isBreakAfter(result.matchday) && !state.seasonFinished) {
      state.pendingInternational = true;
    }
    // カップ戦の週が来たか。代表ウィークとは別枠で、こちらが後に来る。
    _scheduleCup(state);
    // 最終節を終えた夏に、世界大会が始まる。
    _world.open(state);

    _inProgress = null;
    await _persist();
    return result;
  }

  List<TransferOffer> get offers =>
      _state == null ? const [] : _career.offersFor(_state!);

  TransferOffer? get renewalOffer =>
      _state == null ? null : _career.renewalOffer(_state!);

  ClubFate get fate => _state == null ? ClubFate.stay : _career.fateOf(_state!);

  bool get canRetire => _state != null && _career.canRetire(_state!);
  bool get mustRetire => _state != null && _career.mustRetire(_state!);

  (NegotiationResult, TransferOffer?) negotiate(TransferOffer offer) {
    final state = _state;
    if (state == null) return (NegotiationResult.refused, offer);
    return _career.negotiate(state, offer);
  }

  /// 代理人に売り込ませる前金（万円）。
  int get solicitCost => _state == null ? 0 : _career.solicitCostFor(_state!);

  /// 代理人に売り込ませる。前金は貯蓄から引かれる。
  (bool, List<TransferOffer>) solicitOffers() {
    final state = _state;
    if (state == null) return (false, const []);
    final result = _career.solicitOffers(state);
    _persist();
    return result;
  }

  int takeHome(int salary) =>
      _state == null ? salary : _career.takeHome(_state!, salary);

  /// シーズン終了時の処理（大陸カップの結果を確定させる）。
  ///
  /// **1シーズンに1回だけ。** 季末の画面は開くたびにここを呼ぶので、
  /// 済ませた季は何もしない（保存した結果をそのまま見せる）。
  /// 記事も二度は出さない。
  Future<void> finishSeason() async {
    final state = _state;
    if (state == null || !state.seasonFinished) return;
    if (state.seasonEndResolved) return;
    // 途中で切り上げても、大会は最後まで戦う。
    _world.open(state);
    if (worldCup != null) await simulateWorldCup();
    _career.resolveSeasonEnd(state);
    if (WorldCupEngine.bubble(state) case final item?) _publish(state, [item]);
    // 口にした約束の結末を、記事として残す。
    if (state.promise != null &&
        !state.news.any(
          (n) =>
              n.year == state.year &&
              n.matchday == state.fixtures.length &&
              n.headline.contains(state.promise!.label),
        )) {
      _publish(state, [Newsroom.promiseSettled(state)]);
    }
    final fate = _career.fateOf(state);
    _publish(
      state,
      Newsroom.afterSeason(
        state,
        promoted: fate == ClubFate.promoted,
        relegated: fate == ClubFate.relegated,
        champion: state.leaguePosition == 1 && state.club.tier == 1,
      ),
    );
    _remember(state, [
      for (final kind in [
        if (state.worldCupStage == WorldCupStage.winner) HighlightKind.worldCup,
        if (state.continentalStage == ContinentalStage.winner)
          HighlightKind.continental,
        if (state.cupStage == CupStage.winner) HighlightKind.cup,
        if (state.leaguePosition == 1 && state.club.tier == 1)
          HighlightKind.title,
        if (fate == ClubFate.promoted) HighlightKind.promotion,
      ])
        Highlights.of(state, kind),
    ]);
    _checkOrigin(state);
    await _persist();
  }

  /// 今の移籍市場の状態。
  /// 移籍市場の窓と、いま話が動くかどうか。
  ///
  /// 窓は計算していたのに**どこにも出ていなかった**ので、「契約が残っている
  /// から来ないのか、時期ではないのか」が分からなかった。理由まで書く。
  /// **移籍の話が来ない理由を、判定と同じ順番で答える。**
  ///
  /// 契約が残り1年になっても「出場10試合・平均評価6.7」に届いていなければ
  /// 話は来ないのに、画面は「話が来る」としか書いていなかった。
  /// **日本1部から移籍できない**という報告の正体がこれで、
  /// 待っていれば来るのか、何かが足りないのかが区別できなかった。
  ///
  /// 順番は `CareerEngine.offersFor` と同じ（窓 → 使われていない →
  /// 違約金 → 契約 → 出場 → 評価）。
  String get transferWindowLabel {
    final state = _state;
    if (state == null) return '';
    final window = transferWindow;
    if (!window.isOpen) {
      return tr('${window.label}。話が動くのはシーズンの終わり。', '${window.label}. Nothing moves until the season ends.');
    }
    if (!state.squadStatus.canPlay || state.frozenOut) {
      return tr('${window.label}。使われていないので、契約が残っていても話が来る。', '${window.label}. You are not being used, so offers come even with a contract left.');
    }
    if (_career.clauseTriggered(state)) {
      return tr('${window.label}。違約金を追い越しているので、契約が残っていても話が来る。', '${window.label}. You have outgrown your release clause, so offers come even with a contract left.');
    }
    if (state.contractYears > 1) {
      final stats = state.seasonStats;
      final short = Formulas.transferOfferAppearances - stats.appearances;
      final need = short > 0
          ? tr('あと$short試合出て、平均評価'
                '${Formulas.transferUnderContractRating}を超えれば', 'Play $short more games and finish above ${Formulas.transferUnderContractRating} on average, and ')
          : stats.averageRating < Formulas.transferUnderContractRating
          ? tr('今季の平均評価が'
                '${stats.averageRating.toStringAsFixed(2)}——'
                '${Formulas.transferUnderContractRating}を超えれば', 'Your average is ${stats.averageRating.toStringAsFixed(2)} this season — finish above ${Formulas.transferUnderContractRating}, and ')
          : tr('今季の出来なら', 'The way this season is going, ');
      return tr('${window.label}。契約があと${state.contractYears}年あるので、'
          '動かせるのは移籍金を積む上のクラブだけ。$need話が来る。', '${window.label}. ${plural(state.contractYears, 'year')} are left on your contract, so only a stronger club paying a fee can move you. ${need}offers will come.');
    }
    final stats = state.seasonStats;
    // クラブの器を超えていれば、評価点の門は通る。
    final gap = state.player.overall - state.club.strength;
    if (gap >= Formulas.transferOutgrownGap &&
        stats.appearances >= Formulas.transferOfferAppearances) {
      return tr('${window.label}。クラブの強さを$gap上回っているので、'
          '今季の出来に関係なく話が来る。', '${window.label}. You are $gap above the strength of this club, so offers come whatever this season looks like.');
    }
    final short = Formulas.transferOfferAppearances - stats.appearances;
    if (short > 0) {
      return tr('${window.label}。契約は残り${state.contractYears}年だが、'
          '今季の出場が${stats.appearances}試合——'
          'あと$short試合出ないと話は来ない。', '${window.label}. ${plural(state.contractYears, 'year')} are left on your contract, and you have ${plural(stats.appearances, 'game')} this season — no offer comes until you play $short more.');
    }
    if (stats.averageRating < Formulas.transferOfferRating) {
      return tr('${window.label}。契約は残り${state.contractYears}年だが、'
          '今季の平均評価が${stats.averageRating.toStringAsFixed(2)}——'
          '${Formulas.transferOfferRating}を超えないと話は来ない。', '${window.label}. ${plural(state.contractYears, 'year')} are left on your contract, and your average is ${stats.averageRating.toStringAsFixed(2)} this season — no offer comes until it is above ${Formulas.transferOfferRating}.');
    }
    return tr('${window.label}。契約は残り${state.contractYears}年、話が来る。', '${window.label}. ${plural(state.contractYears, 'year')} are left on your contract, and offers will come.');
  }

  /// **どこまで声がかかるか。** 行ける国の格と、その先へ行くのに要るもの。
  ///
  /// 格3の国（日本など）から直接行けるのは格4まで。**それがどこにも
  /// 書いていなかった**ので、上のリーグの話を待ち続けることになっていた。
  String get transferReachLabel {
    final state = _state;
    if (state == null) return '';
    final countries = _career.reachableCountries(state);
    final top = countries.map((c) => c.prestige).reduce(max);
    final names = countries
        .where((c) => c.prestige == top && c.id != state.club.countryId)
        .map((c) => c.name)
        .take(3)
        .toList();
    final worldTop = World.countries.map((c) => c.prestige).reduce(max);
    final reach = names.isEmpty
        ? tr('今は同じ格の国までしか声がかからない。', 'For now only countries of the same standing will call.')
        : tr('今の名前で声がかかるのは格$topの国まで（${names.join('・')}）。', 'With the name you have now, calls come from countries up to standing $top (${names.join(', ')}).');
    if (top >= worldTop) return reach;
    // 一段上へ行くのに何が足りないのか。
    final needs = <String>[];
    if (state.caps < 10) needs.add(tr('代表10キャップ', '10 national caps'));
    if (state.player.overall < 73) needs.add(tr('総合力73', 'overall 73'));
    // 次の一段が最上位なら、その門（代表か知名度）もここで言う。
    // 今いる国の格で見ていたときは、格3の国に居るあいだ出てこなかった。
    if (top + 1 >= worldTop) {
      needs.add(tr('最上位の国は代表${Formulas.eliteCaps}キャップか知名度${Formulas.eliteFame}', 'the very top countries want ${Formulas.eliteCaps} caps or fame ${Formulas.eliteFame}'));
    }
    return needs.isEmpty
        ? tr('$reach一段上の国へは、まずこの格の国で実績を積むことになる。', '${reach}To reach a country one standing higher, you first have to build a record at this level.')
        : tr('$reachもう一段上げるには ${needs.join(' か ')}。', '${reach}To climb one more step: ${needs.join(' or ')}.');
  }

  TransferWindow get transferWindow => _state == null
      ? TransferWindow.closed
      : _career.competitions.windowAt(_state!);

  Future<void> advanceSeason({
    required TransferOffer accepted,
    Offseason offseason = Offseason.sharpen,
    bool incentive = false,

    /// 選ばなかった話。分かれ道として残すのに要る。
    List<TransferOffer> declined = const [],
  }) async {
    final state = _state;
    if (state == null) return;
    _rememberMove(state, accepted, declined);
    final moved = accepted.club.name != state.club.name;
    // 貯蓄が尽きると専属スタッフは全員離れる。黙って消えると、
    // 翌季から練習が効かなくなった理由が分からない。
    final hadStaff = !state.staff.isEmpty;
    final carried = state.injury;
    _state = _career.advanceSeason(
      state,
      accepted: accepted,
      offseason: offseason,
      incentive: incentive,
    );
    // **オフの間に消えた怪我も、残すものは残す。**
    if (carried != null && _state!.injury == null) {
      _settleSevere(_state!, carried);
    }
    // **新しい監督が使わない役割は外れる。** ここを開けたままだと、
    // 一番高くなる監督の下で役割に就いて、あとはどこへ移っても持ち続けられる
    // ——監督に紐づけた意味が消える。
    final dropped = _state!.player.role;
    if (dropped != null && !roleChoices.contains(dropped)) {
      _state!.player = _state!.player.copyWith(clearRole: true);
      roleDropped = dropped;
    } else {
      roleDropped = null;
    }
    if (hadStaff && _state!.staff.isEmpty) {
      _publish(_state!, [Newsroom.staffDismissed(_state!)]);
    }
    if (moved || accepted.isRenewal) {
      _publish(_state!, [
        Newsroom.transfer(
          _state!,
          toClub: accepted.club.name,
          fee: accepted.fee,
          loan: accepted.loan,
          renewal: accepted.isRenewal && !moved,
        ),
      ]);
    }
    // 愛称はオフに付く。
    _checkOrigin(_state!);
    // 前のクラブの横断幕に、移った先で答えさせない。残ったなら次の週にまた出る。
    if (pendingEvent?.requirement.clubMoment != null) pendingEvent = null;
    _record(
      _state!,
      ClubLegend.afterChoice(
        state,
        _state!,
        loan: accepted.loan,
        declined: declined,
      ),
    );
    // 監督が代わった／移籍したなら、そこにも引退させた選手が居ることがある。
    _castLegends(_state!);
    // 新しいクラブで登録メンバーに入れるかを決める。
    _state!.squadStatus = _career.competitions.registrationFor(_state!);
    // 今季の伸びは、このシーズンの開幕からの差で見る。
    _state!.beginSeasonRecord();
    _inProgress = null;
    lastWeek = const WeekReport();
    await _persist();
  }

  /// 移籍と残留を分かれ道に残す。
  void _rememberMove(
    CareerState state,
    TransferOffer accepted,
    List<TransferOffer> declined,
  ) {
    final here = state.club;
    if (accepted.club.id != here.id) {
      if (accepted.loan) return;
      _addRoad(
        state,
        CrossroadKind.transfer,
        chosen: accepted.club.id,
        other: here.id,
        weight: 10 + (accepted.club.strength - here.strength).abs(),
      );
      return;
    }
    final offers = [
      for (final o in declined)
        if (o.club.id != here.id && !o.loan) o.club,
    ];
    if (offers.isEmpty) return;
    final best = offers.reduce((a, b) => b.strength > a.strength ? b : a);
    _addRoad(
      state,
      CrossroadKind.stay,
      chosen: here.id,
      other: best.id,
      weight: 10 + max(0, best.strength - here.strength),
    );
  }

  /// 直前の引退で**初めて**達成した挑戦。引退画面がこれを出す。
  List<Challenge> lastChallenges = const [];

  /// 直前の試合で、今節の的を達成したか。試合結果の画面が出す。
  bool lastTargetMet = false;

  /// 直前の試合で、連続の節目に入った経験点。入らなければ 0。
  int lastTargetPoints = 0;

  /// 直前の引退で貯まった殿堂ポイントと、宣言していた挑戦。
  int lastLegacyPoints = 0;
  Challenge? lastDeclared;

  Future<void> retire() async {
    final state = _state;
    if (state == null) return;
    final retired = _career.retire(state);
    _record(retired, ClubLegend.atRetirement(retired));
    _state = retired;
    _inProgress = null;
    // **引退した時点で殿堂に写す。**
    // 引退画面のボタンを押したときにすると、押さずに終える人の記録が消える。
    final legend = Legend.from(
      retired,
      secondCareer: retired.secondCareer ?? _career.secondCareerFor(retired),
    );
    // **初めて達成した挑戦は、殿堂に入れる前に控える。**
    // 入れた後で見ると、自分自身が達成済みなので「初めて」が消える。
    final real = legend.whatIf == null;
    lastChallenges = real ? hall.firstTimeFor(legend) : const [];
    // **宣言した挑戦を達成していれば、そのぶん重く残る。**
    // もしもの人生では点を増やさない（生き直すだけで稼げてしまう）。
    final declared = !real || retired.declaredChallenge == null
        ? null
        : Challenge.byName(retired.declaredChallenge!);
    lastLegacyPoints = real ? Hall.pointsFor(legend, declared: declared) : 0;
    lastDeclared = declared;
    hall = hall.add(legend, points: lastLegacyPoints);
    await _hallRepository.save(hall);
    await _persist();
  }

  /// 殿堂から1人消す。**消したものは戻らない**ので、画面側で確認を取る。
  Future<void> removeLegend(int index) async {
    if (index < 0 || index >= hall.legends.length) return;
    hall = hall.removeAt(index);
    await _hallRepository.save(hall);
    notifyListeners();
  }

  /// 生活水準を変える。金の使い道は、毎週ではなく気が向いたときに決める。
  /// 監督の求める形に沿ったか。信頼をその場で動かす。
  ///
  /// 監督は `fitFor` で能力値だけを見ていた——「あなたの数字」を採点する
  /// 装置で、あなたが何を選んだかは見ていなかった。ここで初めて、
  /// 試合の選択が監督に届く。**監督に合わせるか、自分の型を通すか**。
  void _applyTacticFit(CareerState state, MatchResult result) {
    final manager = state.manager;
    if (manager == null) return;
    final shift = manager.trustShift(
      followed: result.followedTactic,
      against: result.againstTactic,
    );
    if (shift == 0) return;
    state.tacticCredit += shift;
    // 端数を持ち越す。1試合で1未満しか動かないので、切り捨てると何も起きない。
    final whole = state.tacticCredit.truncate();
    if (whole == 0) return;
    state.tacticCredit -= whole;
    state.relations = state.relations.bump(manager: whole);
  }

  /// カードと出場停止。リーグ戦だけが累積の対象。
  ///
  /// 出場停止は「その試合に出られなかった」ことで1つ減る。試合を消化して
  /// いないのに減らすと、停止が空振りする。
  void _applyCards(CareerState state, MatchResult result) {
    if (result.international) return;
    if (result.appearance == Appearance.suspended) {
      state.suspension = max(0, state.suspension - 1);
      return;
    }
    if (result.sentOff) {
      state.suspension += Formulas.banForRedCard;
      // 退場のぶんの警告は累積に数えない（実際の運用と同じ）。
      _publish(state, [Newsroom.sentOff(state, result)]);
      return;
    }
    state.yellowCards += result.yellowCards;
    if (state.yellowCards >= Formulas.yellowCardsForBan) {
      state.yellowCards -= Formulas.yellowCardsForBan;
      state.suspension += Formulas.banForYellows;
    }
  }

  /// 育てる方向を切り替える。すでに入っていれば外す。
  ///
  /// 上限まで入っているときに新しく足そうとしても、何も起きない。
  /// 黙って古いものを落とすと、何が外れたのか分からない。
  Future<void> toggleFocus(Detail detail) async {
    final state = _state;
    if (state == null) return;
    final next = [...state.focus];
    if (next.remove(detail)) {
      state.focus = next;
    } else {
      if (next.length >= CareerState.maxFocus) return;
      state.focus = [...next, detail];
    }
    await _persist();
  }

  /// **狙う個人技を決める。** 同じものをもう一度選べば、狙いを外す。
  ///
  /// 狙っても能力が届いていなければ何も起きない——狙いが変えるのは
  /// 「候補のどれになるか」と「掴むまでの速さ」だけ。
  /// 覚えてしまったものと、ポジションに合わないものは狙えない。
  Future<void> aimSignature(Signature? signature) async {
    final state = _state;
    if (state == null) return;
    if (signature != null) {
      if (state.development.signatures.contains(signature)) return;
      if (!signature.fitsPosition(state.player.position)) return;
    }
    state.signatureAim = state.signatureAim == signature ? null : signature;
    await _persist();
  }

  /// **オフに外れた役割。** 新しい監督が使わなかったもの。
  ///
  /// 黙って外すと、総合力だけが下がって理由が分からない。
  PlayerRole? roleDropped;

  /// **いま就ける役割。** 監督の戦術が決める。null は「そのポジションの標準」。
  ///
  /// 好きに付け替えられると「一番高くなる役割を選ぶ」がただの正解になる。
  /// 欲しい役割が無ければ、移籍するか監督が代わるのを待つことになる。
  List<PlayerRole> get roleChoices {
    final state = _state;
    if (state == null) return const [];
    final manager = state.manager;
    if (manager == null) return const [];
    return PlayerRole.offeredBy(manager.tactic, state.player.position);
  }

  /// 役割に就く。null で標準に戻る。
  ///
  /// 監督が使っていない役割には就けない。
  Future<void> setRole(PlayerRole? role) async {
    final state = _state;
    if (state == null) return;
    if (role != null && !roleChoices.contains(role)) return;
    state.player = role == null
        ? state.player.copyWith(clearRole: true)
        : state.player.copyWith(role: role);
    await _persist();
  }

  /// 自動で休養にするしきい値を決める。0 なら自動では休まない。
  Future<void> setAutoRestBelow(int condition) async {
    final state = _state;
    if (state == null) return;
    state.autoRestBelow = condition.clamp(0, 100);
    await _persist();
  }

  /// **出場が減った季に、監督が「途中から出る切り札」を打診する**
  /// （2026-12-04、1.3.0 の A-3）。29歳から、季に1度だけ。
  void _maybeOfferSuperSub(CareerState state) {
    if (state.superSub || state.superSubOffered) return;
    if (state.player.age < Formulas.superSubAge) return;
    if (state.superSubOfferYear == state.year) return;
    if (state.frozenOut || !state.squadStatus.canPlay) return;
    final league = state.leagueResults;
    if (league.length < Formulas.superSubWindow) return;
    final recent = league.sublist(league.length - Formulas.superSubWindow);
    final available = recent.where(
      (r) =>
          r.appearance != Appearance.injured &&
          r.appearance != Appearance.suspended,
    );
    if (available.length < Formulas.superSubAvailable) return;
    final starts = available
        .where((r) => r.appearance == Appearance.start)
        .length;
    if (starts > Formulas.superSubStarts) return;
    state.superSubOffered = true;
    state.superSubOfferYear = state.year;
  }

  /// 切り札の打診に答える。受ければ信頼が上がり、断れば下がって
  /// その季は移籍の話が来る。**年俸は変わらない。**
  Future<void> answerSuperSub({required bool accept}) async {
    final state = _state;
    if (state == null || !state.superSubOffered) return;
    state.superSubOffered = false;
    if (accept) {
      state.superSub = true;
      state.relations = state.relations.bump(
        manager: Formulas.superSubAcceptTrust,
      );
    } else {
      state.declinedRoleYear = state.year;
      state.relations = state.relations.bump(
        manager: Formulas.superSubDeclineTrust,
      );
    }
    await _persist();
  }

  /// 切り札をやめて、先発争いに戻る。**季末（次の開幕前）だけ**。
  Future<void> leaveSuperSub() async {
    final state = _state;
    if (state == null || !state.superSub || !state.seasonFinished) return;
    state.superSub = false;
    await _persist();
  }

  /// 構想外から、どう戻るかを決める（2026-12-04）。構想外のあいだだけ。
  /// **決め直せない**——迷っているあいだも季は進む。
  Future<void> setComeback(Comeback path) async {
    final state = _state;
    if (state == null || !state.frozenOut || state.comeback != null) return;
    state.comeback = path;
    await _persist();
  }

  /// **自動進行で、構想外から戻る道を選ぶ**（1.4.0、2026-12-19）。
  ///
  /// 「区切りまで進める」は戻る道を選ばないので、構想外が長引いていた
  /// （`recover_sim` で CB のべ 2 → 5季）。人が選んだときを3通り測ると
  /// 残って課題が一番よく戻る（CB 5 → 0季・CM 5 → 4季、格下へは ST で
  /// 引退時も構想外が1人）。**人が選んでいれば触らない**。1試合ずつ進める
  /// ときは呼ばない（選ぶのは遊ぶ人）。
  void autoComeback() {
    final state = _state;
    if (state == null || !state.frozenOut || state.comeback != null) return;
    state.comeback = Comeback.stay;
  }

  /// 市場が覚えている悪い季の一文。無ければ null。
  String? get marketMemoryLabel =>
      _state == null
          ? null
          : MarketMemory.of(
              _state!,
              relegatedNow: fate == ClubFate.relegated,
            ).label;

  Future<void> setLifestyle(int level) async {
    final state = _state;
    if (state == null) return;
    state.finances = state.finances.withLifestyle(level);
    await _persist();
  }

  /// 引き継ぎコードを見せたことを記録する。
  ///
  /// 保存は端末の中にしか無いので、控えを取っていない年数が
  /// そのまま失う年数になる。
  Future<void> markBackedUp() async {
    final state = _state;
    if (state == null) return;
    state.backedUpYear = state.year;
    await _persist();
  }

  /// 引き継ぎコードを作る。キャリアが無ければ null。
  String? exportCode() {
    final state = _state;
    return state == null ? null : SaveRepository.encode(state);
  }

  /// 引き継ぎコードから復元する。読めなければ false を返し、今のキャリアは触らない。
  Future<bool> importCode(String code) async {
    final restored = SaveRepository.decode(code);
    if (restored == null) return false;
    _state = restored;
    // 引き継ぎコードに控えは入らない。前の選手の分かれ道を残さない。
    _setCrossroads(const Crossroads());
    _inProgress = null;
    pendingEvent = null;
    lastWeek = const WeekReport();
    await _persist();
    return true;
  }

  Future<void> deleteCareer() async {
    await _repository.clear();
    _setCrossroads(const Crossroads());
    _state = null;
    _inProgress = null;
    notifyListeners();
  }

  /// 管理画面（開発用）から状態を書き換える。
  ///
  /// 口を1つに絞って、必ず「改変済み」の印を付ける。印が無いと、
  /// 引き継ぎコードで持ち出した壊れた記録が普通のキャリアに紛れる。
  Future<void> applyAdmin(void Function(CareerState state) change) async {
    final state = _state;
    if (state == null) return;
    change(state);
    state.tampered = true;
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final state = _state;
    if (state != null) {
      try {
        await _repository.save(state);
      } on SaveFailed {
        // 書けなくても遊びは止めない。次の操作でまた書く。
      }
    }
    notifyListeners();
  }
}
