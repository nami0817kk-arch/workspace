import 'dart:math' as math;

import 'career.dart';
import 'faces.dart';
import 'fighter.dart';
import 'gym.dart';
import 'lang.dart';
import 'legacy.dart';
import 'names.dart';
import 'persona.dart';
import 'match.dart';
import 'promo.dart';
import 'events.dart';
import 'rookie.dart';
import 'spirit.dart';
import 'goals.dart';
import 'living.dart';
import 'bonds.dart';
import 'happen.dart';
import 'twilight.dart';
import 'life.dart';
import 'coaching.dart';
import 'routine.dart';
import 'form.dart';
import 'peak.dart';
import 'craft.dart';
import 'visits.dart';
import 'review.dart';
import 'ringcraft.dart';
import 'gymplus.dart';
import 'gymbook.dart';
import 'training.dart';
import 'rng.dart';
import 'scout.dart';
import 'stats.dart';
import 'world.dart';
import 'naming.dart';

/// できごとの記録（ホームの「最近のできごと」）
class Note {
  Note(this.week, this.ja, this.en, {this.good = false, this.bad = false});
  final int week;
  final String ja, en;
  final bool good, bad;
  String get text => tr(ja, en);
  Map<String, dynamic> toJson() => {'w': week, 'ja': ja, 'en': en, if (good) 'g': 1, if (bad) 'b': 1};
  factory Note.fromJson(Map<String, dynamic> j) => Note(j['w'] ?? 0, j['ja'] ?? '', j['en'] ?? '', good: j['g'] == 1, bad: j['b'] == 1);
}

/// 入門の希望（受けるか断る。期限を過ぎると来なくなる）
class Prospect {
  Prospect(this.fighter, this.expires, this.fromJa, this.fromEn);
  final Fighter fighter;
  final int expires; // この週まで待ってくれる
  final String fromJa, fromEn; // どこから来たか
  String get from => tr(fromJa, fromEn);
  Map<String, dynamic> toJson() => {'f': fighter.toJson(), 'x': expires, 'fj': fromJa, 'fe': fromEn};
  factory Prospect.fromJson(Map<String, dynamic> j) =>
      Prospect(Fighter.fromJson((j['f'] as Map).cast<String, dynamic>()), j['x'] ?? 0, j['fj'] ?? '', j['fe'] ?? '');
}

/// 今週やること（ホームに並べる）
enum TodoKind { happen, goal, fight, fightSoon, license, offer, prospect, injury, tired, noRest, money, mood, doctor, proposal, camp, leave, candidate, crisis, strain }

class Todo {
  Todo(this.kind, this.ja, this.en, {this.fighterId, this.prospect, this.offer, this.proposal, this.leave, this.happen, this.urgent = false});
  final Pending? happen; // 出来事（答えを選ぶ）
  final Leave? leave;
  final Proposal? proposal;
  final Offer? offer;
  final TodoKind kind;
  final String ja, en;
  final int? fighterId;
  final Prospect? prospect;
  final bool urgent;
  String get text => tr(ja, en);
}

/// カレンダーの予定
enum PlanKind { fight, test, show, camp, rest, promise }

class Plan {
  Plan(this.week, this.kind, this.ja, this.en, {this.fighterId});
  final int week;
  final PlanKind kind;
  final String ja, en;
  final int? fighterId;
  String get text => tr(ja, en);
}

/// 先週1週の結果（「次の週へ」の後に見せる）
class WeekReport {
  WeekReport({required this.week, required this.moneyDelta, required this.income, required this.costs, required this.notes, this.fights = const []});
  final int week, moneyDelta, income, costs;
  final List<FightRec> fights;
  final List<Note> notes;
}

class Game {
  Game({required this.seed, required this.rng, required this.gym, required this.fighters, this.week = 0, this.nextId = 1, List<Prospect>? prospects, List<Note>? log,
      Map<int, ClassWorld>? world, List<Offer>? offers, List<Offer>? fixtures, List<FightRec>? history, List<HallEntry>? hall, this.lastScout = -99,
      this.mode = StartMode.inherit, this.bg = Background.exTrainer, this.boss = '', List<Proposal>? proposals, ScoutState? scoutState, List<Show>? shows, List<MatchAsk>? matchAsks, Map<int, int>? rookie, Map<int, int>? aClass, Map<String, dynamic>? x, LegacyState? legacy})
      : proposals = proposals ?? [],
        legacy = legacy ?? LegacyState(guide: -1),
        shows = shows ?? [],
        matchAsks = matchAsks ?? [],
        rookie = rookie ?? {},
        aClass = aClass ?? {},
        x = x ?? {},
        scoutState = scoutState ?? ScoutState(),
        prospects = prospects ?? [],
        log = log ?? [],
        world = world ?? {},
        offers = offers ?? [],
        fixtures = fixtures ?? [],
        history = history ?? [],
        hall = hall ?? [];

  final int seed;
  final Rng rng;
  final Gym gym;
  final List<Fighter> fighters;
  final List<Prospect> prospects;
  final List<Note> log;
  int week; // 0 = 最初の週
  int nextId;
  WeekReport? lastReport;
  final Map<int, ClassWorld> world; // 階級ごとのランキング（自分の選手がいる階級だけ作る）
  final List<Offer> offers; // 届いている試合の話
  final List<Offer> fixtures; // 決まった試合
  final List<FightRec> history; // 終わった試合
  final List<HallEntry> hall; // 殿堂
  int lastScout;
  int lastSponsor = 0;
  int lastTickets = 0; // 前の試合のチケットの売り上げ（結果の画面用）
  final StartMode mode; // 始め方
  final Background bg; // 会長の経歴
  String boss; // 会長の名前（空なら「会長」）
  final List<Proposal> proposals; // トレーナーが持ちかけている一度きりの練習
  final ScoutState scoutState; // スカウト・移籍まわり
  final List<Show> shows; // 自主興行
  final List<MatchAsk> matchAsks; // 自分から申し込んで返事待ちの試合
  final Map<int, (int, List<MatchOption>)> matchCache = {}; // 相手の候補（同じ週の間は同じ顔ぶれ。保存しない）
  final Map<int, int> rookie; // 新人王戦で勝ち残っている選手（選手の番号→次に戦う回 0〜4）
  final Map<String, dynamic> x; // ジム全体の深み（選手どうしの仲・出来事など）。中身は拡張が読み書きする
  final Map<int, int> aClass; // A級トーナメントで勝ち残っている選手（選手の番号→次に戦う回 0〜2）
  final LegacyState legacy; // 一代記・宿敵の因縁・最初の導き

  static final start = DateTime(2027, 4, 5); // 最初の週の月曜

  DateTime get date => dateOf(week);

  /// その週の月曜。ゲームの1年は52週だが、暦は毎年4月5日以降の最初の月曜から数え直す（大晦日の興行は12月25〜31日、1月の週は1月1〜7日の土曜）（52週＝364日で年に1.25日ずつ前にずれないように。
  /// 数え直す年の境目（4月の頭）で、まれに暦が1週とぶ）
  DateTime dateOf(int w) {
    final y = (w / 52).floor(), k = w - y * 52;
    final a = DateTime(start.year + y, start.month, start.day);
    final d = a.weekday - 1; // 0 月曜〜6 日曜
    return DateTime(a.year, a.month, a.day + (7 - d) % 7 + k * 7);
  }

  /// その週の年（試合の日＝土曜で数える。年表の年）
  int yearOf(int w) => dateOf(w).add(const Duration(days: 5)).year;

  /// 試合の日（その週の土曜）
  String fightDay(int w) => tr(_dayJa(w), _dayEn(w));
  String _dayJa(int w) {
    final d = dateOf(w).add(const Duration(days: 5));
    return '${d.month}月${d.day}日（土）';
  }

  String _dayEn(int w) {
    final d = dateOf(w).add(const Duration(days: 5));
    return '${_months[d.month - 1]} ${d.day} (Sat)';
  }

  /// 予定の一覧（カレンダー用）：週・種類・文
  List<Plan> plans({int weeks = 26}) {
    final out = <Plan>[];
    for (final o in fixtures) {
      final f = fighter(o.fighterId);
      if (f == null) continue;
      out.add(Plan(o.week, PlanKind.fight, '${f.shortName} 対 ${o.opp.fullName}${o.title != null ? '（${o.title!.ja}王座）' : ''}・${o.rounds}回戦',
          '${f.shortName} vs ${o.opp.fullName}${o.title != null ? ' (${o.title!.en} title)' : ''} · ${o.rounds} rds', fighterId: f.id));
    }
    for (var w = week; w < week + weeks; w++) {
      if (w % 8 == 4) {
        final who = [for (final f in fighters) if (f.testEntered) f.shortName];
        out.add(Plan(w, PlanKind.test, 'プロテスト${who.isEmpty ? '' : '（${who.join('・')}）'}', 'Pro test${who.isEmpty ? '' : ' (${who.join(', ')})'}'));
      }
    }
    for (final f in fighters.where((f) => f.away)) {
      out.add(Plan(week + f.campWeeks, PlanKind.camp, '${f.shortName}が${f.camp!.ja}から帰る', '${f.shortName} back from the ${f.camp!.en.toLowerCase()}', fighterId: f.id));
    }
    for (final f in fighters.where((f) => f.resting)) {
      out.add(Plan(week + f.restWeeks, PlanKind.rest, '${f.shortName}の休養明け', '${f.shortName} back from rest', fighterId: f.id));
    }
    out.sort((a, b) => a.week.compareTo(b.week));
    return out.where((p) => p.week >= week && p.week < week + weeks).toList();
  }
  String get dateText {
    final d = date, wom = ((d.day - 1) ~/ 7) + 1;
    return tr('${d.year}年${d.month}月 第$wom週', '${_months[d.month - 1]} ${d.year}, Week $wom');
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  Fighter? fighter(int id) {
    for (final f in fighters) {
      if (f.id == id) return f;
    }
    return null;
  }

  Trainer? trainerOf(Fighter f) {
    for (final t in gym.trainers) {
      if (t.fighters.contains(f.id)) return t;
    }
    return null;
  }

  /// プロの選手の枠（プロテスト前の子は数えない）
  int get pros => fighters.where((f) => f.licensed).length;
  int get trainees => fighters.where((f) => !f.licensed).length;
  bool get slotsFull => pros >= gym.slots - (policy == Policy.elite ? 1 : 0); // 精鋭は枠が1つ少ない
  bool get traineesFull => trainees >= gym.premises.trainees;

  /// その子を受け入れられるか（プロならプロの枠、プロテスト前ならその枠）
  /// 古い保存の選手の身長・リーチを、新しい決め方で引き直す（1度だけ。名前・能力・階級は変えない）
  void fixBodies() {
    if (x['bd'] == 1) return;
    for (final f in [...fighters, ...prospects.map((p) => p.fighter), ...sc.candidates.map((c) => c.f)]) {
      final r = Rng(f.faceSeed ^ 0x5bd1);
      f.heightCm = heightFor(f.walkKg, r);
      f.reachCm = reachFor(f.heightCm, r, outBoxer: f.natStyle == Style.outBoxer);
    }
    x['bd'] = 1;
  }

  bool canTake(Fighter f) => f.licensed ? !slotsFull : !traineesFull;

  /// 顔の絵を選ぶ（年ごろの合う絵から、今いる選手と入門希望で使っていない物を優先）
  void assignFace(Fighter f, {String region = 'jp'}) {
    final band = f.age <= 22 ? 'y' : f.age <= 27 ? 'm' : 'v';
    // 所属・入門希望・スカウトの候補（同じ回に見つけた子どうしも）で顔が重ならないように
    final used = {...fighters.map((x) => x.face), ...prospects.map((p) => p.fighter.face), ...scoutState.candidates.map((c) => c.f.face)};
    List<int> pool(bool sameBand, bool unused) => [
          for (var i = 0; i < faceArts.length; i++)
            if (faceArts[i].region == region && (!sameBand || faceArts[i].band == band) && (!unused || !used.contains(i))) i
        ];
    final cands = [pool(true, true), pool(false, true), pool(true, false), pool(false, false)].firstWhere((l) => l.isNotEmpty, orElse: () => <int>[]);
    if (cands.isNotEmpty) f.face = cands[f.faceSeed % cands.length];
  }

  void note(String ja, String en, {bool good = false, bool bad = false}) {
    log.add(Note(week, ja, en, good: good, bad: bad));
    if (log.length > 200) log.removeRange(0, log.length - 200);
  }

  // ---------- 始め方 ----------
  static Game newGame(int seed, {StartMode mode = StartMode.inherit, Background bg = Background.exTrainer, String? gymName, String boss = ''}) {
    final r = Rng(seed);
    final money = (mode == StartMode.inherit ? 4000000 : 5500000) + (bg == Background.salesman ? 1500000 : 0);
    final rep = (mode == StartMode.inherit ? 8.0 : 2.0) + (bg == Background.exChallenger ? 6 : 0);
    final name = (gymName ?? '').trim();
    final trainers = <Trainer>[
      if (mode == StartMode.inherit)
        Trainer(id: 1, name: const PersonName('大山', '源治', 'Oyama', 'Genji'), age: 58, focus: StatGroup.attack, skill: 10, salary: 35000, spec: Spec.mitt, temper: Temper.strict, teaches: {Tech.checkHook}),
    ];
    final gym = Gym(
        nameJa: name.isEmpty ? '下町ボクシングジム' : name,
        nameEn: name.isEmpty ? 'Shitamachi Boxing Gym' : name,
        money: money,
        reputation: rep,
        members: mode == StartMode.inherit ? 24 : 6,
        trainers: trainers,
        facilities: {Facility.ring: mode == StartMode.inherit ? 1 : 0, Facility.bags: 1, Facility.weights: 0, Facility.shower: 0, Facility.sauna: 0});
    final g = Game(seed: seed, rng: r, gym: gym, fighters: [], mode: mode, bg: bg, boss: boss.trim(), legacy: LegacyState(bossAge: startAge(bg), guide: 0));
    if (mode == StartMode.inherit) {
      // 恩師が残した3人：期待の若手・まじめな中堅・場数のある古参
      final hope = Fighter.create(r, g.nextId++, age: 19, level: 5, talent: 15.5, avoid: g.usedFamilies, recruit: true)..license = License.c;
      g.fighters.add(hope);
      final mid = Fighter.create(r, g.nextId++, age: 22, level: 6, talent: 11.5, avoid: g.usedFamilies, recruit: true)..license = License.c;
      g.fighters.add(mid);
      final vet = Fighter.create(r, g.nextId++, age: 27, level: 9, talent: 10.5, avoid: g.usedFamilies, recruit: true)
        ..wins = 5
        ..losses = 3
        ..kos = 2
        ..license = License.b
        ..winsInLicense = 1
        ..trust = 55
        ..potSeen = 0.7
        ..pts = 7.5
        ..lastFight = -6;
      g.fighters.add(vet);
      // 古参は付き合いが長いので、性格も伸びる時期も分かっている
      vet.traitsKnown.addAll(vet.traits);
      vet.growthSeen = true;
      for (final f in [hope, mid, vet]) {
        g.assignFace(f);
        giveReason(f, g.rng);
        g.lifeJoin(f, '先代の会長の頃から', "from the old boss's day");
      }
      trainers.first.fighters.addAll([hope.id, mid.id, vet.id]);
      g.assignMentors();
      g.note('恩師が倒れ、ジムを継いだ。所属は3人、練習生は24人。', 'Your mentor collapsed and you took over the gym: 3 fighters, 24 members.');
    } else {
      g.note('空き店舗を借りて、ジムを開いた。まだ選手はいない。', 'You rented an empty shop and opened a gym. No fighters yet.');
    }
    g.era(mode == StartMode.inherit ? '${g.bossName}が${gym.nameJa}を継いだ' : '${g.bossName}が${gym.nameJa}を開いた', mode == StartMode.inherit ? '${g.bossName} took over ${gym.nameEn}' : '${g.bossName} opened ${gym.nameEn}');
    // 最初の週に入門希望が1人来ている
    final kid = Fighter.create(r, g.nextId++, age: 17, level: 3.5, talent: 13, avoid: g.usedFamilies, recruit: true);
    g.assignFace(kid);
    g.prospects.add(Prospect(kid, 2, '近所の高校の部活帰りの高校生', 'A local high-schooler'));
    g.x['bd'] = 1; // 体格は新しい決め方（2026-12-02）
    g.settleNames();
    return g;
  }

  /// ジムの中（選手・トレーナー・入門希望・スカウトの候補）で使っている苗字。新しく作る人はこれを避ける
  Set<String> get usedFamilies => {
        for (final n in [
          for (final f in fighters) f.name,
          for (final t in gym.trainers) t.name,
          for (final p in prospects) p.fighter.name,
          for (final c in scoutState.candidates) c.f.name,
          ...rivalNames,
        ]) ...[n.familyJa, n.familyEn],
      };

  /// 先輩を決める：同じジムで、場数が多く年上の選手（いなければなし）
  void assignMentors() {
    for (final f in fighters) {
      Fighter? best;
      for (final o in fighters) {
        if (o.id == f.id) continue;
        final exp = o.wins + o.losses, mine = f.wins + f.losses;
        if (exp <= mine + 2 || o.age < f.age) continue;
        if (best == null || (o.cls - f.cls).abs() < (best.cls - f.cls).abs()) best = o;
      }
      f.mentor = best?.id ?? -1;
    }
  }

  /// 医師の検査（部位ごとの傷みが半年分かる）
  static const doctorCost = 30000;
  bool doctorCheck(Fighter f) {
    if (gym.money < doctorCost) return false;
    gym.money -= doctorCost;
    f.partsChecked = week;
    note('${f.shortName}が医師の検査を受けた', '${f.shortName} saw the doctor');
    return true;
  }

  // ---------- 今週やること ----------
  List<Todo> todos() {
    final out = <Todo>[];
    // 選手の出来事（答えを選ぶ）と、次の目標を決める
    for (final p in pending) {
      out.add(Todo(TodoKind.happen, fill(p.h.ja, p), fill(p.h.en, p), fighterId: p.fighterId, happen: p));
    }
    for (final f in fighters.where((f) => f.goalChoices.isNotEmpty)) {
      out.add(Todo(TodoKind.goal, '${f.shortName}の次の目標を一緒に決める', "Set ${f.shortName}'s next goal together", fighterId: f.id));
    }
    // 来週の試合の予告
    for (final o in fixtures.where((o) => o.week == week + 1)) {
      final f = fighter(o.fighterId);
      if (f == null) continue;
      out.add(Todo(TodoKind.fightSoon, '来週は試合：${f.shortName} 対 ${o.opp.fullName}（${o.rounds}回戦）。最後の調整と減量', 'Fight next week: ${f.shortName} vs ${o.opp.fullName} (${o.rounds} rds). Final prep and weight cut', fighterId: f.id));
    }
    for (final f in fighters.where((f) => !f.licensed && !f.testEntered && f.age >= 16 && f.age <= 34)) {
      out.add(Todo(TodoKind.license, '${f.shortName}はプロのライセンスがない。プロテストに申し込む', '${f.shortName} has no pro license. Enter him in the pro test', fighterId: f.id));
    }
    for (final o in fixtures.where((o) => o.week <= week)) {
      final f = fighter(o.fighterId);
      if (f == null) continue;
      out.add(Todo(TodoKind.fight, '今週は試合：${f.shortName} 対 ${o.opp.fullName}（${o.rounds}回戦）', 'Fight week: ${f.shortName} vs ${o.opp.fullName} (${o.rounds} rds)', fighterId: f.id, offer: o, urgent: true));
    }
    for (final o in offers) {
      final f = fighter(o.fighterId);
      if (f == null) continue;
      out.add(Todo(TodoKind.offer, '試合の話：${f.shortName} 対 ${o.opp.fullName}${o.title != null ? '（${o.title!.ja}王座）' : ''}', 'Offer: ${f.shortName} vs ${o.opp.fullName}${o.title != null ? ' (${o.title!.en} title)' : ''}', fighterId: f.id, offer: o, urgent: o.expires <= week));
    }
    if (prospects.isNotEmpty) {
      out.add(Todo(TodoKind.prospect, '入門希望が${prospects.length}人来ている（スカウトのタブで決める）', '${prospects.length} walk-in${prospects.length > 1 ? 's' : ''} want to join (decide on the Scouting tab)',
          urgent: prospects.any((p) => p.expires <= week)));
    }
    for (final f in fighters) {
      if (f.away) {
        out.add(Todo(TodoKind.camp, '${f.shortName}は${f.camp!.ja}の最中（あと${f.campWeeks}週）', '${f.shortName} is away at a ${f.camp!.en.toLowerCase()} (${f.campWeeks} wk left)', fighterId: f.id));
        continue;
      }
      if (f.injured) {
        out.add(f.injCare == InjuryCare.undecided
            ? Todo(TodoKind.injury, '${f.shortName}：${f.injuryJa}（${f.injuryWeeks}週）。治し方を選ぶ', '${f.shortName}: ${f.injuryEn} (${f.injuryWeeks} wk). Choose the treatment', fighterId: f.id, urgent: true)
            : Todo(TodoKind.injury, '${f.shortName}：${f.injuryJa}（あと${f.injuryWeeks}週・${f.injCare.ja}）', '${f.shortName}: ${f.injuryEn} (${f.injuryWeeks} wk left · ${f.injCare.en})', fighterId: f.id));
      } else if (f.strained && f.easeWeeks == 0) {
        out.add(Todo(TodoKind.strain, '${f.shortName}が${f.strainJa}を訴えている。休ませないと怪我をしやすい', '${f.shortName} reports ${f.strainEn}. Rest him or he may get hurt', fighterId: f.id, urgent: f.strainWeeks >= 2));
      } else if (f.fatigue >= 70) {
        out.add(Todo(TodoKind.tired, '${f.shortName}の疲れが溜まっている（${f.fatigue.round()}）。休みを増やす', '${f.shortName} is worn out (${f.fatigue.round()}). Add rest days', fighterId: f.id, urgent: f.fatigue >= 85));
      } else if (!f.menu.contains(Train.rest)) {
        out.add(Todo(TodoKind.noRest, '${f.shortName}の献立に休みがない', '${f.shortName} has no rest day this week', fighterId: f.id));
      }
      if (f.retireAdvised) {
        out.add(Todo(TodoKind.doctor, '${f.shortName}：医師が引退を勧めている', '${f.shortName}: the doctor advises retirement', fighterId: f.id, urgent: true));
      } else if (f.motivation < 25) {
        out.add(Todo(TodoKind.mood, '${f.shortName}のやる気が落ちている。試合を組む', "${f.shortName}'s motivation is low. Book him a fight", fighterId: f.id));
      }
    }
    for (final l in scoutState.leaves) {
      final f = fighter(l.fighterId);
      if (f == null) continue;
      out.add(Todo(TodoKind.leave, l.poach ? '${rivals[2].nameJa}が${f.shortName}を引き抜きに来た（移籍金${yen(l.fee)}）' : '${f.shortName}が「ジムを移りたい」と言っている',
          l.poach ? '${rivals[2].name} wants to buy ${f.shortName} (${yen(l.fee)})' : '${f.shortName} wants to leave the gym', fighterId: f.id, leave: l, urgent: true));
    }
    for (final c in scoutState.candidates.where((c) => c.bullied)) {
      out.add(Todo(TodoKind.candidate, '入門したいという子が来ている：${c.f.fullName}（${c.f.age}歳）。スカウトの画面で口説ける', 'A kid wants to join: ${c.f.fullName} (${c.f.age}). Talk to him on the scouting screen', urgent: c.expires <= week));
    }
    for (final p in proposals) {
      final f = fighter(p.fighterId);
      if (f == null) continue;
      out.add(Todo(TodoKind.proposal, '${f.shortName}に一度きりの練習「${p.title}」。${p.desc}', 'A one-off for ${f.shortName}: ${p.title}. ${p.desc}', fighterId: f.id, proposal: p, urgent: p.expires <= week));
    }
    if (gym.crisis) {
      out.add(Todo(TodoKind.crisis, '借金が${yen(gym.debt)}にふくらみ、返せない。選手を売るか、設備を手放すか', 'Debt has reached ${yen(gym.debt)}. Sell a fighter or a facility', urgent: true));
    } else {
      final runway = gym.money + 8 * (gym.feeIncome - gym.upkeep - gym.wages - gym.interest);
      if (runway < 0) out.add(Todo(TodoKind.money, 'お金が2か月もたない。出費を見直す', 'Money runs out within 2 months', urgent: true));
    }
    return out;
  }

  void acceptProspect(Prospect p) {
    if (!canTake(p.fighter) || !prospects.contains(p)) return;
    prospects.remove(p);
    giveReason(p.fighter, rng, from: p.fromJa);
    giveLiving(p.fighter, from: p.fromJa);
    p.fighter.x['jw'] = week;
    lifeJoin(p.fighter, p.fromJa, p.fromEn);
    fighters.add(p.fighter);
    if (p.fighter.licensed) freeCoach()?.fighters.add(p.fighter.id); // トレーナーが見るのはプロの選手
    assignMentors();
    note('${p.fighter.fullName}が入門した。', '${p.fighter.fullName} joined the gym.', good: true);
    guideCheck();
  }

  void declineProspect(Prospect p) {
    prospects.remove(p);
    guideCheck();
  }

  /// 今週の試合が残っているか（済ませるまで次の週へ進めない）
  bool get fightsDue => fixtures.any((o) => o.week <= week);

  /// 怪我をさせる（治し方は会長が選ぶ。選ばなければ翌週に安静）
  void injure(Fighter f, String ja, String en, int weeks, {bool severe = false, Part? part, void Function(String, String, {bool good, bool bad})? add}) {
    f.injuryJa = ja;
    f.injuryEn = en;
    f.injuryWeeks = math.max(f.injuryWeeks, weeks);
    f.injSevere = severe;
    f.injPart = part;
    f.injCare = InjuryCare.undecided;
    f.strainWeeks = 0;
    (add ?? note)('${f.shortName}が$ja（$weeks週）。治し方を選ぶ', '${f.shortName}: ${en.toLowerCase()} ($weeks wk). Choose the treatment', bad: true);
  }

  /// 治し方の費用
  static int careCost(Fighter f, InjuryCare c) => switch (c) {
        InjuryCare.hospital => f.injSevere ? 120000 : 40000,
        InjuryCare.surgery => 400000,
        _ => 0,
      };

  /// 治し方の間に入っている試合
  List<Offer> clashes(Fighter f) => [for (final o in fixtures) if (o.fighterId == f.id && o.week <= week + f.injuryWeeks + f.restWeeks) o];

  /// 治し方を決める。休ませるなら、その間の試合は延期を頼む（流れることもある）
  void setCare(Fighter f, InjuryCare c) {
    if (!f.injured || (c == InjuryCare.surgery && !f.injSevere)) return;
    // 決め直せるのは、まだ決めていないときと、無理をさせているとき（病院・手術・安静へ切り替える）だけ
    if (f.injCare != InjuryCare.undecided && (f.injCare != InjuryCare.push || c == InjuryCare.push)) return;
    final cost = careCost(f, c);
    if (cost > gym.money) return;
    gym.money -= cost;
    switch (c) {
      case InjuryCare.hospital:
        f.injuryWeeks = math.max(1, (f.injuryWeeks * 0.6).ceil());
      case InjuryCare.surgery:
        lifeLog(f, '${f.injuryJa}の手術を受けた', 'Had surgery for ${f.injuryEn}', big: true);
        f.injuryWeeks = (f.injuryWeeks * 1.15).ceil();
        f.injSevere = false; // 傷みが残らない
        if (f.injPart != null) f.parts[f.injPart!] = math.max(0, f.parts[f.injPart!]! - 10);
      default:
    }
    f.injCare = c;
    if (c == InjuryCare.push) return;
    for (final o in clashes(f)) {
      if (o.title != null ? rng.chance(0.5) : rng.chance(0.35)) {
        fixtures.remove(o);
        note('${f.shortName}の怪我で、${o.opp.fullName}戦は流れた', "${f.shortName}'s injury: the ${o.opp.fullName} fight is off", bad: true);
      } else {
        o.week = week + f.injuryWeeks + f.restWeeks + 3;
        note('${f.shortName}の怪我で、${o.opp.fullName}戦を延期した（${_dayJa(o.week)}）', "${f.shortName}'s injury: the ${o.opp.fullName} fight is postponed (${_dayEn(o.week)})");
      }
    }
  }

  /// 休む期間を選ぶ（0 医師のすすめ・−1 短く（1週早く戻る）・1 長く（2週延ばす））
  void setRestChoice(Fighter f, int c) {
    if (!f.resting && c <= f.restChoice) return;
    int extra(int x) => x < 0 ? -1 : x > 0 ? 2 : 0;
    final was = f.resting;
    f.restWeeks = math.max(0, f.restWeeks + extra(c) - extra(f.restChoice));
    f.restChoice = c;
    if (was && !f.resting) _restEnd(f, note); // 残り1週で「短く」：その場で休養が明ける
  }

  /// 休む間の過ごし方を選ぶ（労うはその場で2万円、取材は勝った後だけ）
  bool setRestWay(Fighter f, RestWay w) {
    if (!f.resting) return false;
    if (w == RestWay.media && f.lastResult != 1) return false;
    if (w == RestWay.treat && f.restPerks & 1 == 0) {
      if (gym.money < 20000) return false;
      gym.money -= 20000;
      f.restPerks |= 1;
      f.trust = (f.trust + 6).clamp(0, 100);
      f.motivation = (f.motivation + 8).clamp(0, 100);
      if (f.moodWeeks < 0) f.moodWeeks = (f.moodWeeks / 2).ceil();
      note('${f.shortName}を食事に連れていった。少し表情が明るくなった', 'You took ${f.shortName} out to eat. He looks brighter', good: true);
    }
    if (w == RestWay.media && f.restPerks & 2 == 0) {
      f.restPerks |= 2;
      gym.reputation = math.min(100, gym.reputation + 1.5);
      f.fans = math.min(100, f.fans + 5);
      note('${f.shortName}が取材とファンの集まりに出た。ジムの評判が上がった', '${f.shortName} did media and met fans. The gym\'s name is spreading', good: true);
    }
    f.restWay = w;
    return true;
  }

  /// 試合の後に選べる一言（勝ち・負け・引き分けで変わる）
  /// 張りがある選手を、今週は軽めにして休ませる
  void ease(Fighter f) {
    if (f.strained) f.easeWeeks = 1;
  }

  void setMenu(Fighter f, int day, Train t) {
    if (day < 0 || day >= 6) return;
    f.menu[day] = t;
    f.plan = TrainPlan.manual; // 手で直したら、自分で組む献立になる
    if (f.delegated) f.ownBits |= Fighter.ownMenu;
  }

  /// 育成を担当トレーナーに任せる（入れ直すと、会長が手で決めた項目もトレーナーに戻す）
  void setDelegated(Fighter f, bool on) {
    f.delegated = on;
    f.ownBits = 0;
    if (on) {
      _coachWeek(f, note);
      if (f.plan == TrainPlan.manual) setPlan(f, TrainPlan.balance, byCoach: true);
    }
  }

  /// 任せているトレーナーが決める：方針・技・型・減量・合宿（会長が手で決めた項目は触らない）
  void _coachWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    final t = trainerOf(f);
    if (!f.delegated || t == null || f.sidelined || f.resting) return;
    coachVisits(f);
    final who = t.name.familyJa.isEmpty ? t.fullName : t.name.familyJa, whoEn = t.name.familyEn.isEmpty ? t.fullName : t.name.familyEn;
    // 張りの知らせがあれば、今週は軽めにして休ませる
    if (f.strained && f.easeWeeks == 0) {
      ease(f);
      add('担当の$whoが、${f.shortName}の${f.strainJa}を見て今週は軽めにした', 'Coach $whoEn eased ${f.shortName} off this week for his ${f.strainEn}');
    }
    final next = nextFixture(f);
    // 方針：献立はいつもバランスの型。月に1度、重点のまとまりを決めて強化をそこへ寄せる（試合の6週前からは仕上げ）
    if (!f.owns(Fighter.ownMenu)) {
      final last = (f.x['dfw'] as num?)?.toInt();
      if (last == null || week - last >= 4) {
        final g = coachFocus(f);
        f.x['dfw'] = week;
        f.x['dfo'] = g.index;
      }
      f.plan = TrainPlan.balance;
      f.menu.setAll(0, autoMenu(f));
    }
    // 技：枠が空いていれば、教えられる技か、型に合う技
    if (!f.owns(Fighter.ownTech) && f.learning == null) {
      final can = [for (final x in Tech.values) if (f.canLearn(x)) x];
      if (can.isNotEmpty) {
        can.sort((a, b) => ((t.teaches.contains(b) ? 2 : 0) + (b.styles.contains(f.style) ? 1 : 0)).compareTo((t.teaches.contains(a) ? 2 : 0) + (a.styles.contains(f.style) ? 1 : 0)));
        final x = can.first;
        f.learning = x;
        f.techProgress = 0;
        add('担当の$whoが、${f.shortName}に「${x.ja}」を教え始めた', 'Coach $whoEn started teaching ${f.shortName} the ${x.en}');
      }
    }
    // 型：若いうちに、生まれつきの向きへ寄せる
    if (!f.owns(Fighter.ownAim) && f.aimStyle == null && f.age <= 24 && f.style != f.natStyle && f.canAim(f.natStyle)) {
      f.aimStyle = f.natStyle;
      f.styleProgress = 0;
      add('担当の$whoが、${f.shortName}を${f.natStyle.ja}に寄せ始めた', 'Coach $whoEn is moving ${f.shortName} toward a ${f.natStyle.en.toLowerCase()}');
    }
    // 減量：苦手な子・落とす量が多いときは早め、少しで済むなら水抜き
    if (!f.owns(Fighter.ownCut)) {
      final kg = cutKg(f);
      f.cutPlan = f.has(Trait.badCut) || kg > 4 || t.spec == Spec.cut ? CutPlan.early : kg > 0 && kg < 1.5 ? CutPlan.water : CutPlan.normal;
    }
    // 合宿：ある程度育っていて、次の試合まで余裕があり、払っても300万円残るときだけ（半年に1度まで）
    if (!f.away && week - f.lastCamp >= 26 && f.overall >= 8) {
      final c = f.overall >= 11 && gym.money - Camp.abroad.cost >= 3000000 ? Camp.abroad : Camp.mountain;
      if (gym.money - c.cost >= 3000000 && canCamp(f, c) && (next == null || next.week - week > c.weeks + 3)) {
        startCamp(f, c);
        f.lastCamp = week;
        add('担当の$whoが、${f.shortName}を${c.ja}に行かせた', 'Coach $whoEn sent ${f.shortName} to a ${c.en.toLowerCase()}');
      }
    }
  }

  /// 強化の値打ち：総合への重み×伸びしろ（4まで）×型に合うか
  double drillValue(Fighter f, Stat s) => (overallWeight[s] ?? 0.6) * (f.ceil[s]! - f.stats[s]!).clamp(0.0, 4.0) * (1 + (f.style.keys[s] ?? 0) * 0.3);

  /// 任せた選手の今月の重点：強化の値打ちが一番大きいまとまり
  StatGroup coachFocus(Fighter f) {
    double v(StatGroup g) => [for (final s in Stat.values) if (s.group == g) drillValue(f, s)].fold(0.0, (a, b) => a + b);
    return StatGroup.values.reduce((a, b) => v(a) >= v(b) ? a : b);
  }

  /// 献立の方針を選ぶ（自分で組む以外は、その場でトレーナーが組み直す）
  void setPlan(Fighter f, TrainPlan p, {bool byCoach = false}) {
    f.plan = p;
    if (f.delegated && !byCoach) f.ownBits |= Fighter.ownMenu;
    if (p != TrainPlan.manual) f.menu.setAll(0, autoMenu(f));
  }

  /// 方針から、担当トレーナーが今週の献立を組む。
  /// 伸びしろの大きい能力の強化を2つ混ぜ、技・型・疲れ・次の試合に合わせて入れ替える
  List<Train> autoMenu(Fighter f) {
    final next = nextFixture(f);
    final weeksTo = next == null ? 99 : next.week - week;
    // 試合の週は軽く整える
    if (weeksTo <= 1) return [Train.mass, Train.shadow, Train.video, Train.rest, Train.mass, Train.rest];
    final m = <Train?>[
      ...switch (f.plan) {
        TrainPlan.attack => [Train.mitt, Train.bag, null, Train.road, null, Train.rest],
        TrainPlan.defense => [Train.defense, Train.spar, null, Train.mass, null, Train.rest],
        TrainPlan.body => [Train.road, Train.weights, null, Train.core, null, Train.rest],
        _ => [Train.mitt, Train.spar, null, Train.road, null, Train.rest],
      }
    ];
    final groups = switch (f.plan) {
      TrainPlan.attack => {StatGroup.attack},
      TrainPlan.defense => {StatGroup.defense, StatGroup.mind},
      TrainPlan.body => {StatGroup.body},
      _ => StatGroup.values.toSet(),
    };
    final focus = trainerOf(f)?.focus;
    double roomOf(Stat s) => f.ceil[s]! - f.stats[s]! + (s.group == focus ? 0.6 : 0);
    final room = [for (final s in Stat.values) if (groups.contains(s.group)) s]..sort((a, b) => roomOf(b).compareTo(roomOf(a)));
    m[2] = Train.drillFor(room[0]);
    m[4] = Train.drillFor(room.length > 1 ? room[1] : room[0]);
    // 任せていれば：強化は値打ちの順に、1つは今月の重点のまとまりから
    final fo = (f.x['dfo'] as num?)?.toInt();
    if (f.delegated && !f.owns(Fighter.ownMenu) && fo != null) {
      final all = [...Stat.values]..sort((a, b) => drillValue(f, b).compareTo(drillValue(f, a)));
      final inFocus = all.firstWhere((s) => s.group == StatGroup.values[fo], orElse: () => all.first);
      m[2] = Train.drillFor(inFocus);
      m[4] = Train.drillFor(all.firstWhere((s) => s != inFocus, orElse: () => inFocus));
    }
    if (f.learning != null) m[4] = Train.tech;
    if (f.aimStyle != null) m[3] = Train.shadow;
    // 試合の3週前からは、怪我の恐れのある練習を外して相手を研究する
    if (weeksTo <= 3) {
      for (var i = 0; i < 6; i++) {
        if (m[i] == Train.spar) m[i] = Train.mass;
        if (m[i] == Train.core) m[i] = Train.shadow;
      }
      if (next != null && !next.known) m[3] = Train.video;
    }
    // トレーナーの得意で、入れる練習が変わる
    final coach = trainerOf(f);
    if (coach != null && weeksTo > 3) {
      switch (coach.spec) {
        case Spec.mitt:
          if (f.plan != TrainPlan.body) m[0] = Train.mitt;
        case Spec.defense:
          if (f.plan != TrainPlan.attack) m[1] = Train.defense;
        case Spec.body:
          if (f.plan != TrainPlan.defense) m[3] = Train.road;
        case Spec.care:
          for (var i = 0; i < 6; i++) {
            if (m[i] == Train.spar) m[i] = Train.mass;
          }
          if (f.strained) {
            m[1] = Train.rest;
            m[3] = Train.rest;
          }
        case Spec.cut:
          if (next != null && weeksTo <= 8 && cutKg(f) > 0) m[3] = Train.road;
      }
    }
    // 疲れていれば休みを増やす（厳しい人は65まで休ませず、優しい人は週2日休ませて45で休ませる）
    final strict = coach?.temper == Temper.strict, gentle = coach?.temper == Temper.gentle;
    final a = strict ? 65 : gentle ? 45 : 55, b = strict ? 82 : gentle ? 65 : 75;
    if (gentle) m[3] = Train.rest;
    if (f.fatigue > a) m[3] = Train.rest;
    if (f.fatigue > b) m[1] = Train.rest;
    // 試合の6〜2週前は、仕上がりに効く実戦の練習（スパー・ミット・技）を毎週2日、3週前からは3日入れる（スパーを外した分はミットで補う）
    if (weeksTo >= 2 && weeksTo <= 6) {
      bool real(Train? t) => t == Train.spar || t == Train.mitt || t == Train.tech;
      final need = weeksTo <= 3 ? 3 : 2;
      var have = m.where(real).length;
      for (final i in const [0, 2, 4, 1]) {
        if (have >= need) break;
        if (m[i] == null || m[i] == Train.rest || m[i] == Train.video || real(m[i])) continue;
        m[i] = Train.mitt;
        have++;
      }
    }
    return arrangeWeek([for (final t in m) t ?? Train.rest], trainerOf(f));
  }

  /// 休養の1週：過ごし方の効き目。休養が明けるとき、短く・長くの効き目
  void _restWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    void up(Stat s, double v) => f.stats[s] = math.max(f.stats[s]!, math.min(f.ceil[s]!, f.stats[s]! + v * f.ageGrowth)); // 天井を超えている能力は下げない
    switch (f.restWay) {
      case RestWay.light:
        up(Stat.speed, 0.03);
        up(Stat.stamina, 0.04);
        up(Stat.foot, 0.03);
      case RestWay.film:
        up(Stat.read, 0.05);
        final next = nextFixture(f);
        if (next != null) next.studied = math.min(3, next.studied + 1);
        if (next != null && !next.known && rng.chance(0.25)) {
          next.known = true;
          add('試合を見返していて、${next.opp.fullName}の弱みに気づいた：${next.weak.ja}', 'Reviewing tape, you spotted ${next.opp.fullName}\'s weakness: ${next.weak.en}', good: true);
        }
      default:
        for (final p in Part.values) {
          if (p != Part.eye) f.parts[p] = math.max(0, f.parts[p]! - 0.4);
        }
    }
    if (f.restWeeks > 0) return;
    _restEnd(f, add);
  }

  /// 休養が明ける：短く・長くの効き目と、知らせ
  void _restEnd(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    if (f.restChoice < 0) {
      f.fatigue = math.min(100, f.fatigue + 8);
      f.wear = math.min(100, f.wear + 0.4);
      if (!f.injured && rng.chance(0.4)) {
        f.strainJa = '体の張り';
        f.strainEn = 'general stiffness';
        f.strainWeeks = 1;
        add('${f.shortName}は早めに戻ったが、体の張りが残っている', '${f.shortName} is back early, but still stiff', bad: true);
      }
    } else if (f.restChoice > 0) {
      f.motivation = (f.motivation + 4).clamp(0, 100);
      f.trust = (f.trust + 2).clamp(0, 100);
      for (final p in Part.values) {
        if (p != Part.eye) f.parts[p] = math.max(0, f.parts[p]! - 1);
      }
    }
    f.restChoice = 0;
    f.restWay = RestWay.full;
    add('${f.shortName}の休養が明け、練習に戻った', '${f.shortName} is back in training after his rest', good: true);
  }

  /// 怪我が1週ぶん治る（体のケアが得意なトレーナーは早い）。治ったとき、重い怪我を安静で治すと傷みが残る
  void _heal(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    f.injuryWeeks--;
    if (f.injuryWeeks > 0 && trainerOf(f)?.spec == Spec.care && rng.chance(0.3)) f.injuryWeeks--;
    if (f.injuryWeeks > 0) return;
    f.injuryWeeks = 0;
    if (f.injSevere && f.injPart != null) {
      f.parts[f.injPart!] = math.min(100, f.parts[f.injPart!]! + 8);
      add('${f.shortName}の${f.injuryJa}が治った。古傷として少し残る', "${f.shortName}'s ${f.injuryEn.toLowerCase()} has healed, but leaves some lasting damage", good: true);
    } else {
      add('${f.shortName}の${f.injuryJa}が治った。', "${f.shortName}'s ${f.injuryEn.toLowerCase()} has healed.", good: true);
    }
    f.injSevere = false;
    f.injPart = null;
    f.injCare = InjuryCare.rest;
  }

  /// 張り（怪我の前触れ）：疲れていると出る。休みを2日以上か、疲れが抜けると消える
  void _strainWeek(Fighter f, List<Train> menu, void Function(String, String, {bool good, bool bad}) add) {
    if (f.injured) return;
    final rests = menu.where((t) => t == Train.rest).length;
    if (f.strained) {
      if (rests >= 3 || f.fatigue < 35) {
        f.strainWeeks = 0;
        add('${f.shortName}の${f.strainJa}が取れた', "${f.shortName}'s ${f.strainEn} has cleared", good: true);
      } else {
        f.strainWeeks++;
      }
      return;
    }
    final care = trainerOf(f)?.spec == Spec.care;
    final pushed = f.x.remove('sk') != null; // 重い日に練習させた
    if (f.fatigue > (care ? 48 : 55) - (pushed ? 15 : 0) && rng.chance(care ? 0.45 : 0.3)) _newStrain(f, menu, add, care);
  }

  /// 週の終わりの張り：この週に疲れが怪我の出る所（80）を超えた日があると、ときどき出る。
  /// 知らせは週の終わりに出るので、翌週に休ませれば（「休ませる」）怪我を防げる
  void _strainAfterWeek(Fighter f, List<Train> menu, double peakFat, void Function(String, String, {bool good, bool bad}) add) {
    if (f.injured || f.strained) return;
    final care = trainerOf(f)?.spec == Spec.care;
    if (peakFat > (care ? 76 : 80) && rng.chance(care ? 0.12 : 0.08)) _newStrain(f, menu, add, care);
  }

  void _newStrain(Fighter f, List<Train> menu, void Function(String, String, {bool good, bool bad}) add, bool care) {
    final heavy = menu.where((t) => t != Train.rest).fold<Train?>(null, (a, t) => a == null || t.fatigue > a.fatigue ? t : a);
    final s = switch (heavy) {
      Train.spar => ['首の張り', 'a stiff neck'],
      Train.bag || Train.dPower || Train.dBody => ['拳の張り', 'sore knuckles'],
      Train.road || Train.dStamina || Train.dFoot || Train.dRing => ['すねの張り', 'tight shins'],
      Train.weights || Train.dStrength => ['腰の張り', 'a tight lower back'],
      Train.core || Train.dGuardBody || Train.dHeart => ['脇腹の張り', 'sore ribs'],
      Train.dChin || Train.dGuardFace => ['首の張り', 'a stiff neck'],
      _ => ['肩の張り', 'a tight shoulder'],
    };
    f.strainJa = s[0];
    f.strainEn = s[1];
    f.strainWeeks = 1;
    add('${f.shortName}が${s[0]}を訴えている${care ? '（ケアの得意なトレーナーが早めに気づいた）' : ''}', '${f.shortName} reports ${s[1]}${care ? ' (your cutman caught it early)' : ''}', bad: true);
  }

  /// 伸びを記録する（この4週と今月）
  void _logGain(Fighter f, Map<Stat, double> gain) {
    f.gainLog.insert(0, Map.of(gain));
    if (f.gainLog.length > 4) f.gainLog.removeRange(4, f.gainLog.length);
    gain.forEach((s, v) => f.monthGain[s] = (f.monthGain[s] ?? 0) + v);
  }

  /// 月の終わりに、選手ごとの今月の伸びをまとめて知らせる（よく伸びた3つ）
  void _monthReport(void Function(String, String, {bool good, bool bad}) add) {
    for (final f in fighters) {
      final top = f.monthGain.entries.where((e) => e.value >= 0.05).toList()..sort((a, b) => b.value.compareTo(a.value));
      final ja = top.take(3).map((e) => '${e.key.label(f.stance)}+${(e.value * 5).toStringAsFixed(1)}').join('・');
      final en = top.take(3).map((e) => '${e.key.label(f.stance)} +${(e.value * 5).toStringAsFixed(1)}').join(', ');
      final t = trainerOf(f);
      if (f.delegated && t != null) {
        final who = t.name.familyJa.isEmpty ? t.fullName : t.name.familyJa, whoEn = t.name.familyEn.isEmpty ? t.fullName : t.name.familyEn;
        final parts = <String>[
          '${f.shortName}は今月${f.x['dfo'] == null ? f.plan.ja : '${StatGroup.values[(f.x['dfo'] as num).toInt()].ja}を重点に'}',
          if (top.isNotEmpty) ja,
          if (f.learning != null) '「${f.learning!.ja}」を練習中（${f.techProgress.round()}%）',
          if (f.away) '${f.camp!.ja}の最中',
          if (f.aimStyle != null) '${f.aimStyle!.ja}に寄せている（${f.styleProgress.round()}%）',
          '減量は${f.cutPlan.ja}',
        ];
        final partsEn = <String>[
          '${f.shortName}: ${f.x['dfo'] == null ? f.plan.en.toLowerCase() : 'focus on ${StatGroup.values[(f.x['dfo'] as num).toInt()].en.toLowerCase()}'} this month',
          if (top.isNotEmpty) en,
          if (f.learning != null) 'working on the ${f.learning!.en} (${f.techProgress.round()}%)',
          if (f.away) 'away at a ${f.camp!.en.toLowerCase()}',
          if (f.aimStyle != null) 'moving toward a ${f.aimStyle!.en.toLowerCase()} (${f.styleProgress.round()}%)',
          'weight cut: ${f.cutPlan.en.toLowerCase()}',
        ];
        add('$whoの報告：${parts.join('。')}', "Coach $whoEn's report — ${partsEn.join('; ')}", good: top.isNotEmpty);
      } else if (top.isNotEmpty) {
        add('${f.shortName}の今月の伸び：$ja', "${f.shortName}'s gains this month: $en", good: true);
      }
      f.monthGain = {};
    }
  }

  // ---------- 1週進める ----------
  WeekReport nextWeek() {
    // ジムを手放した（後を継ぐ人がいなかった）：もう週は進まない
    if (x['ended'] == 1) return lastReport ?? WeekReport(week: week, moneyDelta: 0, income: 0, costs: 0, notes: const []);
    final book = weekBook(); // 週の頭の帳簿（スタッフ・点検・生活の援助は週の途中で払う）
    final notes = <Note>[];
    void add(String ja, String en, {bool good = false, bool bad = false}) {
      final n = Note(week, ja, en, good: good, bad: bad);
      notes.add(n);
      log.add(n);
    }

    // 今週の試合をしていなければ、結果だけで済ませる
    final autoFights = autoFightsDue();
    for (final f in fighters) {
      if (f.injured && f.injCare == InjuryCare.undecided) {
        setCare(f, InjuryCare.rest);
        add('${f.shortName}の治し方が決まらないので、安静にした', 'No treatment chosen for ${f.shortName}, so he rests', bad: true);
      }
      _coachWeek(f, add);
      _trainWeek(f, add);
      if (f.moodWeeks != 0) f.moodWeeks += f.moodWeeks > 0 ? -1 : 1;
      if (week - f.lastFight > 12) f.fans = math.max(0, f.fans - 0.1);
      _ageWeek(f, add);
      _mindWeek(f, add);
    }
    if (week % 4 == 3) _monthReport(add);
    careerWeek(add);
    matchWeek(add);
    rookieWeek(add);
    eventWeek(add);
    _proposeWeek(add);
    scoutWeek(add);
    bondWeek(add);
    happenWeek(add);
    twilightWeek(add);
    settleShows(add);
    legacyWeek(add);

    // お金：練習生の月謝 − 家賃と設備の維持 − トレーナーの給料 − 借金の利子
    final income = gym.feeIncome;
    final costs = gym.upkeep + gym.wages + gym.interest;
    gym.money += income - costs;
    _debtWeek(add);
    // 練習生は層ごとに、評判・設備・建物・王者の数の目安へ少しずつ寄る（建物の上限まで）
    final champs = fighters.where((f) => beltsOf(f).isNotEmpty).length;
    for (final l in Layer.values) {
      final v = gym.layers[l]!;
      final tk = (1 - 0.15 * policyK(Policy.elite)) * (l == Layer.kids ? 1 + 0.1 * policyK(Policy.develop) : 1) * (pros >= 3 ? 1.03 : 1); // 精鋭は集まりにくい・プロが面倒を見ると辞める子が減る
      gym.layers[l] = (v + (gym.layerTarget(l, champs) * tk - v) * 0.06 + rng.gauss() * 0.25).clamp(1.0, 999.0);
    }
    final over = gym.members - gym.premises.cap;
    if (over > 0) {
      for (final l in Layer.values) {
        gym.layers[l] = gym.layers[l]! * gym.premises.cap / (gym.premises.cap + over);
      }
    }

    // 入門希望：評判が高いほど来る。返事を待つのは2週
    prospects.removeWhere((p) {
      if (p.expires < week + 1) {
        add('${p.fighter.fullName}は別のジムへ行った。', '${p.fighter.fullName} went to another gym.');
        return true;
      }
      return false;
    });
    if (rng.chance(0.10 + gym.reputation * 0.004 + sisterBonus) && prospects.length < 3) {
      // 来た理由ごとに年ごろを決める（高校生は15〜18歳、会社員は22〜30歳など）
      const froms = [
        ['近所の高校の部活帰りの高校生', 'A local high-schooler', 15, 18],
        ['ダイエットで来て本気になった会社員', 'An office worker who came to lose weight and got hooked', 22, 30],
        ['喧嘩っ早いと評判の若者', 'A kid known for street fights', 17, 22],
        ['アマチュアの大会で負けて悔しがっていた大学生', 'A college boxer who lost at an amateur tournament', 18, 22],
        ['テレビの試合を見て来た', 'Saw a fight on TV and walked in', 16, 24],
      ];
      final sis = sisterGyms.isNotEmpty && rng.chance(sisterBonus / (0.10 + gym.reputation * 0.004 + sisterBonus)) ? rng.pick(sisterGyms).split('|') : null;
      final fr = sis != null ? ['元選手の${sis[0]}のジムからの紹介', 'Sent over by ${sis.length > 1 ? sis[1] : sis[0]}\'s gym', 16, 22] : rng.pick(froms);
      final age = rng.range(fr[2] as int, fr[3] as int);
      final talent = 8 + rng.next() * 6 + gym.reputation * 0.04 + (rng.chance(0.06) ? 4 : 0);
      final p = Fighter.create(rng, nextId++, age: age, level: 2.5 + rng.next() * 3, talent: talent, avoid: usedFamilies, prefer: npcFamilies, recruit: true);
      assignFace(p);
      prospects.add(Prospect(p, week + 2, fr[0] as String, fr[1] as String));
      add('入門希望が来た：${p.fullName}（${p.age}歳）', 'New walk-in: ${p.fullName} (${p.age})', good: true);
    }

    week++;
    guideCheck();
    if (log.length > 200) log.removeRange(0, log.length - 200);
    // 週のまとめの収支：月謝・スポンサー − 家賃と維持・給料・利子・スタッフ・点検・生活の援助（ホームとジムの画面と同じ帳簿）
    final paid = book.staff + book.inspect + book.support;
    final rep = WeekReport(week: week, moneyDelta: income + lastSponsor - costs - paid, income: income + lastSponsor, costs: costs + paid, notes: notes, fights: autoFights);
    lastReport = rep;
    settleNames();
    return rep;
  }

  static const _injuries = {
    Train.spar: [['まぶたのカット', 'Cut eyelid', 2, 4], ['肋骨の打撲', 'Bruised ribs', 3, 6], ['拳の痛み', 'Sore fist', 2, 5]],
    Train.bag: [['拳の怪我', 'Hand injury', 3, 6], ['手首の痛み', 'Sore wrist', 2, 4]],
    Train.mitt: [['肩の痛み', 'Sore shoulder', 2, 4]],
    Train.road: [['足首のねんざ', 'Sprained ankle', 2, 4], ['すねの痛み', 'Shin splints', 2, 3]],
    Train.weights: [['腰の痛み', 'Sore back', 2, 4], ['肩の痛み', 'Sore shoulder', 2, 4]],
    Train.core: [['肋骨の打撲', 'Bruised ribs', 2, 4]],
    Train.defense: [['首の痛み', 'Stiff neck', 1, 3]],
  };

  /// 練習ごとの怪我の候補（強化は鍛える所に合わせる。読み・集中は座学に近く怪我しない）
  static List<List<Object>>? _injuriesOf(Train t) {
    final base = _injuries[t];
    if (base != null || !t.isDrill) return base;
    return switch (t.drillStat!) {
      Stat.jab || Stat.cross || Stat.hook || Stat.upper || Stat.combo || Stat.speed => const [['肩の痛み', 'Sore shoulder', 2, 4], ['手首の痛み', 'Sore wrist', 2, 4]],
      Stat.power || Stat.body => const [['拳の怪我', 'Hand injury', 3, 6], ['手首の痛み', 'Sore wrist', 2, 4]],
      Stat.foot || Stat.stamina || Stat.recovery || Stat.ring => const [['足首のねんざ', 'Sprained ankle', 2, 4], ['すねの痛み', 'Shin splints', 2, 3]],
      Stat.strength => const [['腰の痛み', 'Sore back', 2, 4]],
      Stat.guardBody || Stat.heart => const [['肋骨の打撲', 'Bruised ribs', 2, 4]],
      Stat.guardFace || Stat.slip || Stat.chin => const [['首の痛み', 'Stiff neck', 1, 3]],
      _ => null,
    };
  }

  void _trainWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    final before = {for (final s in Stat.values) s: f.value(s)};
    final beforeShown = {for (final s in Stat.values) s: f.shownStat(s)};
    final gain = <Stat, double>{};
    if (f.resting) {
      // 試合の後の休養：練習はせず、疲れが大きく抜ける
      f.restWeeks--;
      f.fatigue = (f.fatigue - (f.restWay == RestWay.light ? 18 : 30)).clamp(0, 100);
      if (f.injured) _heal(f, add);
      _restWeek(f, add);
      f.lastGain = {};
      f.lastUp = [];
      _logGain(f, {});
      return;
    }
    if (abroad(f)) {
      // 遠征先：試合まで軽く調整するだけ
      f.fatigue = (f.fatigue - 15).clamp(0, 100);
      if (f.injured) _heal(f, add);
      f.lastGain = {};
      f.lastUp = [];
      _logGain(f, {});
      return;
    }
    if (f.sidelined) {
      _heal(f, add);
      f.fatigue = (f.fatigue - 20).clamp(0, 100);
      f.lastGain = {};
      f.lastUp = [];
      _logGain(f, {});
      return;
    }
    // 無理をさせている：練習はするが、治りは半分の速さで、悪化することがある
    final pushing = f.injured;
    if (pushing) {
      if (week.isEven) _heal(f, add);
      if (f.injured && rng.chance(0.2)) {
        f.injuryWeeks += 2;
        if (f.injPart != null) f.parts[f.injPart!] = math.min(100, f.parts[f.injPart!]! + 5);
        add('無理をさせた${f.shortName}の${f.injuryJa}が悪化した（あと${f.injuryWeeks}週）', "${f.shortName}'s ${f.injuryEn.toLowerCase()} got worse from playing through it (${f.injuryWeeks} wk)", bad: true);
      }
    }
    final trainer = trainerOf(f);
    final moody = f.has(Trait.moody) ? rng.between(0.6, 1.4) : 1.0;
    var mult = (f.moodWeeks > 0 ? 1.12 : f.moodWeeks < 0 ? 0.85 : 1.0) * (pushing ? 0.8 : 1.0) * f.ageGrowth * moody * (f.has(Trait.gymRat) ? 1.15 : 1) * (f.has(Trait.lazy) ? 0.82 : 1) * (f.boostWeeks > 0 ? 1.3 : 1);
    // やる気（0.7〜1.2倍）・会長の経歴・先輩が王者
    mult *= 0.7 + f.motivation / 200;
    mult *= livingGrowth(f); // 仕事や学校の後に夜だけ来る子は伸びが遅い
    mult *= coachMult(f) * (trainer != null ? 1 + 0.05 * policyK(Policy.elite) : 1); // 担当トレーナーの指導と、見ている人数（精鋭は効きが上がる）
    mult *= policyGrowth(f); // 方針（育成は若い子が伸びる・興行は少し落ちる）
    if (gym.dorm.contains(f.id)) mult *= 1 + gym.level(Facility.dorm) * 0.02; // 寮に住み込み：朝も練習
    mult *= f.formMult; // その週の調子（追い込んだ週は1.3倍）
    mult *= f.talentGrowth; // ★が高いほど速く伸びる
    // 育成を任せていれば、担当の指導の腕の分だけ上乗せ（1.04〜1.15倍。自分で組むより伸びる）
    if (f.delegated && trainer != null && !f.owns(Fighter.ownMenu)) mult *= 1.03 + trainer.a('coach').clamp(1.0, 20.0) * 0.006;
    if (hasRival(f)) mult *= 1.08; // ジムのライバルと張り合う
    if (bg == Background.exTrainer) mult *= 1.08;
    final mentor = f.mentor >= 0 ? fighter(f.mentor) : null;
    if (mentor != null && beltsOf(mentor).isNotEmpty) mult *= 1.06;
    if (f.boostWeeks > 0) f.boostWeeks--;
    // トレーナーの人柄と選手の性格の相性
    if (trainer != null) {
      trainer.gainXp(0.02);
      if (trainer.temper == Temper.strict) {
        if (f.has(Trait.lazy)) mult *= 1.14;
        if (f.has(Trait.hatesLosing)) mult *= 1.05;
        if (f.has(Trait.cocky) || f.has(Trait.bigStageNerves) || f.has(Trait.moody)) f.trust = (f.trust - 0.3).clamp(0, 100);
      } else {
        if (f.has(Trait.coachable)) f.trust = (f.trust + 0.5).clamp(0, 100);
        if (f.has(Trait.lazy)) mult *= 0.95;
        if (f.has(Trait.bigStageNerves)) f.motivation = (f.motivation + 0.2).clamp(0, 100);
      }
    }
    final next = nextFixture(f);
    // 試合の週は軽めに（伸びは半分）。早めの減量は3週前から練習が弱まる
    if (next != null && next.week <= week + 1) mult *= 0.5;
    if (next != null && f.cutPlan == CutPlan.early && next.week <= week + 3 && weightPenalty(f, raw: true) > 0) mult *= 0.85;

    void grow(Stat s, double w, double extra) {
      if (w < 0) {
        f.stats[s] = (f.stats[s]! + 0.012 * w).clamp(1.0, math.max(20.0, f.ceil[s]!));
        return;
      }
      // 伸びしろが大きいうちは一定の速さ、天井が近づくとゆるやかに（天井に近づくのは25〜27歳ごろ）
      final room = ((f.ceil[s]! - f.stats[s]!) / 4.0).clamp(0.0, 1.4);
      var g = 0.084 * w * room * mult * extra * (1 + (f.style.keys[s] ?? 0) * 0.25);
      if (trainer != null && trainer.focus == s.group) g *= 1 + trainer.a('coach') * 0.015;
      if (s == Stat.read || s == Stat.heart) g *= 0.8; // 読みとハートは試合で多く伸びる
      f.stats[s] = (f.stats[s]! + g).clamp(1.0, statMax);
      gain[s] = (gain[s] ?? 0) + g;
    }

    if (f.away) {
      // 合宿・出稽古：献立の代わりに合宿の練習（1週で献立の2倍あまり）
      final c = f.camp!;
      for (var i = 0; i < 5; i++) {
        c.effects.forEach((s, w) => grow(s, w, (1 - f.fatigue / 160).clamp(0.4, 1.0)));
      }
      f.fatigue = (f.fatigue + 40).clamp(0, 100);
      if (c == Camp.abroad) {
        f.parts[Part.brow] = (f.parts[Part.brow]! + 0.4).clamp(0, 100);
        f.wear = (f.wear + 0.08).clamp(0, 100);
      }
      f.campWeeks--;
      if (f.campWeeks == 0) {
        add('${f.shortName}が${c.ja}から帰ってきた', '${f.shortName} is back from the ${c.en.toLowerCase()}', good: true);
        f.camp = null;
        f.motivation = (f.motivation + 8).clamp(0, 100);
      }
    } else {
      // 方針を選んでいれば、担当トレーナーが今週の献立を組む
      if (f.plan != TrainPlan.manual) f.menu.setAll(0, autoMenu(f));
      // 休ませる週は軽めに（献立はそのまま残す）
      final easy = f.easeWeeks > 0;
      final week6 = easy ? const [Train.rest, Train.shadow, Train.rest, Train.mass, Train.rest, Train.rest] : f.menu;
      if (easy) f.easeWeeks--;
      _strainWeek(f, week6, add);
      f.noteMenu();
      // 調子：休ませた週は2日休み、追い込んだ週は疲れが多い
      final rest2 = f.x['fr'] == 1;
      if (f.x['fp'] == 1) f.fatigue = (f.fatigue + 12).clamp(0, 100);
      final seen = <Train, int>{};
      Train? prev;
      var restLeft = rest2 ? 2 : 0;
      var visitDays = visitOf(f) != null ? 3 : 0; // 出稽古の週は3日がスパー
      var peakFat = f.fatigue; // この週でいちばん疲れた日
      for (final t0 in week6) {
        var t = restLeft > 0 && t0 != Train.rest ? Train.rest : t0;
        if (t != t0) restLeft--;
        if (visitDays > 0 && t != Train.rest) {
          t = Train.spar;
          visitDays--;
        }
        final combo = comboOf(prev, t).$1;
        final before = prev;
        prev = t;
        seen[t] = (seen[t] ?? 0) + 1;
        if (t == Train.rest) {
          if (before == Train.road) f.fatigue = (f.fatigue - 6).clamp(0, 100); // 走り込みの翌日の休み
          f.fatigue = (f.fatigue + t.fatigue).clamp(0, 100);
          f.motivation = (f.motivation + 0.6).clamp(0, 100);
          continue;
        }
        final eff = (1 - f.fatigue / 140).clamp(0.3, 1.0);
        final fac = switch (t) {
          Train.spar || Train.mass => gym.level(Facility.ring) + gym.level(Facility.ring2),
          Train.bag || Train.mitt || Train.defense || Train.tech => gym.level(Facility.bags),
          Train.road => gym.level(Facility.weights) + gym.level(Facility.hypoxic),
          Train.weights || Train.core => gym.level(Facility.weights),
          Train.video => gym.level(Facility.camera),
          Train.shadow || Train.rest => 0,
          _ => gym.level(Facility.bags), // 強化
        };
        final specUp = switch (trainer?.spec) {
          Spec.mitt => t == Train.mitt || t == Train.bag,
          Spec.defense => t == Train.defense || t == Train.spar || t == Train.mass,
          Spec.body => t == Train.road || t == Train.weights || t == Train.core,
          _ => false,
        } ||
            // 強化：担当トレーナーの得意なまとまりなら、さらに伸びる
            (t.isDrill && trainer != null && trainer.focus == t.drillStat!.group);
        final spar0 = t == Train.spar ? sparDay(f) : (1.0, 0.0, 1.0); // スパーの相手の強さ・仲
        final spar = t == Train.spar ? ((visitSparMult(f) ?? spar0.$1) * partnerSparMult(f), spar0.$2, spar0.$3) : spar0; // 出稽古・練習相手
        // 慣れ（同じ練習の何回目か）・マンネリ・前の日との相性
        final habit = habitMult(f, seen[t]!) * f.monotony * (combo == 1 && t == Train.spar && before == Train.mitt ? 1.15 : 1.0);
        final extra = habit * spar.$1 * eff * (1 + fac * 0.06) * (bg == Background.exChallenger && t == Train.mitt ? 1.1 : 1) * (specUp ? 1.15 : 1);
        t.effects.forEach((s, w) => grow(s, w, extra));
        if (combo == 1 && before == Train.video && t == Train.spar) grow(Stat.read, 0.5, extra);
        if (combo == 1 && before != null && before.isDrill) grow(before.drillStat!, 0.4, extra);
        // 技の練習：覚えている途中の技が進む（覚えやすい型・トレーナーの腕で早い）
        if (t == Train.tech && f.learning == null) drillTech(f, eff * (before == Train.shadow ? 1.2 : 1.0)); // 覚えた技を磨く
        if (t == Train.tech && f.learning != null) {
          final k = (f.learning!.styles.contains(f.style) ? 1.5 : 1.0) * (trainer != null && trainer.teaches.contains(f.learning) ? 1.5 : 1.0);
          f.techProgress += 7 * k * (trainer == null ? 0.6 : 1 + trainer.a('tech') * 0.03) * eff * (0.7 + f.motivation / 200) * (before == Train.shadow ? 1.2 : 1.0);
          if (f.techProgress >= 100) {
            final tech = f.learning!;
            f.techs.add(tech);
            f.learning = null;
            f.techProgress = 0;
            add('${f.shortName}が「${tech.ja}」を覚えた！', '${f.shortName} has learned the ${tech.en}!', good: true);
          }
        }
        // ビデオ研究：次の相手の読みが深まり（3回まで）、弱みが見つかることがある
        if (t == Train.video && next != null) next.studied = math.min(3, next.studied + 1);
        if (t == Train.video && next != null && !next.known && rng.chance(0.22 + f.value(Stat.read) * 0.01)) {
          next.known = true;
          add('ビデオ研究で、${next.opp.fullName}の弱みが見えた：${next.weak.ja}', 'Film study found a weakness in ${next.opp.fullName}: ${next.weak.en}', good: true);
        }
        // 型を寄せる：目指す型の能力を伸ばす練習ほど進む（シャドーは強い。生まれつきの向きなら早い）
        final aim = f.aimStyle;
        if (aim != null) {
          var pull = aim.keys.isEmpty ? (t.effects.length >= 3 ? 0.5 : 0.25) : t.effects.entries.fold<double>(0, (a, e) => a + (e.value > 0 ? e.value * (aim.keys[e.key] ?? 0) : 0));
          if (t == Train.shadow) pull += 0.8;
          f.styleProgress += pull * 2.0 * (aim == f.natStyle ? 1.6 : 1);
        }
        f.fatigue = (f.fatigue + t.fatigue * (f.has(Trait.gymRat) ? 1.15 : 1) + spar.$2 + (combo == -1 ? 6 : 0)).clamp(0, 100);
        peakFat = math.max(peakFat, f.fatigue);
        if (t == Train.spar) {
          f.wear = (f.wear + 0.04).clamp(0, 100);
          f.parts[Part.brow] = (f.parts[Part.brow]! + 0.05).clamp(0, 100);
        }
        if (t == Train.bag) f.parts[Part.fist] = (f.parts[Part.fist]! + 0.12).clamp(0, 100);
        // 怪我：張りがあると疲れ50から。張りがなければ80を超えたときだけで、めったに起きない（多くは張りの知らせが先に出る。スパーリングは2倍）
        final list = _injuriesOf(t);
        final edge = f.strained ? 50.0 : 80.0;
        if (!f.injured && f.fatigue > edge && list != null) {
          final p = (f.fatigue - edge + (f.strained ? 8 : 0)) / 700 * (f.strained ? 0.5 : 0.25) * (t == Train.spar ? 2 * spar.$3 * (combo == -1 ? 1.5 : 1) : 1) * (f.has(Trait.durable) ? 0.4 : 1);
          if (rng.chance(p)) {
            final inj = rng.pick(list);
            injure(f, inj[0] as String, inj[1] as String, rng.range(inj[2] as int, inj[3] as int), part: t == Train.bag || t == Train.dPower || t == Train.dBody ? Part.fist : t == Train.weights || t == Train.dStrength ? Part.back : null, add: add);
            break;
          }
        }
      }
      _strainAfterWeek(f, week6, peakFat, add);
    }
    // 型が変わる
    if (f.aimStyle != null && f.styleProgress >= 100) {
      add('${f.shortName}の戦い方が${f.aimStyle!.ja}になった', "${f.shortName} has become a ${f.aimStyle!.en.toLowerCase()}", good: true);
      f.style = f.aimStyle!;
      f.aimStyle = null;
      f.styleProgress = 0;
    }
    // 週の終わりの自然な回復（シャワー・サウナで早く抜ける）
    final backPain = f.parts[Part.back]! / 10;
    f.fatigue = (f.fatigue - Fighter.weeklyRecovery + backPain - gym.level(Facility.shower) * 2 - gym.level(Facility.sauna) * 3).clamp(0, 100);
    f.lastGain = gain;
    _logGain(f, gain);
    partnerWeek(f);
    peakWeek(f, f.menu);
    weekReviewOf(f, gain);
    quirkWeek(f);
    visitWeekEnd(f, add);
    f.lastUp = [for (final s in Stat.values) if (f.shownStat(s) > beforeShown[s]!) s];
    f.stuckWeeks = Stat.values.any((s) => f.value(s) > before[s]!) ? 0 : f.stuckWeeks + 1;
    f.potSeen = (f.potSeen + 0.02 + (trainer?.a('eye') ?? 0) * 0.001).clamp(0, 1);
    f.trust = (f.trust + (f.has(Trait.coachable) ? 1.0 : 0.5) * (bg == Background.family ? 1.6 : 1) * trustRate(this, f) * bossTrust(this) * (f.trueReason == Reason.home ? 1.4 : 1) - (f.fatigue > 85 ? 1.5 : 0)).clamp(0, 100);
    // 能力の数字が1つ上がったら知らせる（多すぎないよう、いちばん伸びた1つだけ）
    Stat? up;
    for (final s in Stat.values) {
      if (f.value(s) > before[s]! && (up == null || (gain[s] ?? 0) > (gain[up] ?? 0))) up = s;
    }
    if (up != null) add('${f.shortName}の${up.label(f.stance)}が${f.shownStat(up)}に上がった。', "${f.shortName}'s ${up.label(f.stance)} rose to ${f.shownStat(up)}.", good: true);
  }

  /// 借金：お金が足りなければ借りてしのぐ。上限を超えると山場
  void _debtWeek(void Function(String, String, {bool good, bool bad}) add) {
    if (gym.money < 0) {
      final need = -gym.money;
      gym.debt += need;
      gym.money = 0;
      add('お金が足りず、${yen(need)}を借りた（借金${yen(gym.debt)}）', 'Short on cash: borrowed ${yen(need)} (debt ${yen(gym.debt)})', bad: true);
    }
    if (!gym.crisis && gym.debt > gym.debtLimit) {
      gym.crisis = true;
      add('借金が返せない額になった。何かを手放さなければならない', 'The debt is out of hand. Something has to go', bad: true);
    } else if (gym.crisis && gym.debt <= gym.debtLimit) {
      gym.crisis = false;
    }
  }

  /// 次の試合（決まっている物）
  Offer? nextFixture(Fighter f) {
    Offer? best;
    for (final o in fixtures) {
      if (o.fighterId == f.id && (best == null || o.week < best.week)) best = o;
    }
    return best;
  }

  // ---------- 特殊練習 ----------
  /// 技を覚え始める
  bool startLearning(Fighter f, Tech t) {
    if (!f.canLearn(t)) return false;
    if (f.delegated) f.ownBits |= Fighter.ownTech;
    if (f.learning != t) f.techProgress = 0;
    f.learning = t;
    note('${f.shortName}が「${t.ja}」の練習を始めた', '${f.shortName} started working on the ${t.en}');
    return true;
  }

  /// 型を寄せ始める（null でやめる）
  void setAim(Fighter f, Style? s) {
    if (s != null && !f.canAim(s)) return;
    if (f.delegated) f.ownBits |= Fighter.ownAim;
    if (f.aimStyle != s) f.styleProgress = 0;
    f.aimStyle = s;
  }

  /// 合宿・出稽古に出られるか（お金・怪我・その間の試合）
  bool canCamp(Fighter f, Camp c) =>
      !f.away && !f.sidelined && gym.money >= c.cost && !fixtures.any((o) => o.fighterId == f.id && o.week <= week + c.weeks + 1);

  bool startCamp(Fighter f, Camp c) {
    if (!canCamp(f, c)) return false;
    gym.money -= c.cost;
    f.camp = c;
    f.campWeeks = c.weeks;
    f.lastCamp = week;
    note('${f.shortName}が${c.ja}に出た（${c.weeks}週・${yen(c.cost)}）', '${f.shortName} left for a ${c.en.toLowerCase()} (${c.weeks} wk, ${yen(c.cost)})');
    return true;
  }

  void setCut(Fighter f, CutPlan p) {
    f.cutPlan = p;
    if (f.delegated) f.ownBits |= Fighter.ownCut;
  }

  /// 一度きりの練習：伸び悩みや大きな試合の前に、トレーナーが持ちかける
  void _proposeWeek(void Function(String, String, {bool good, bool bad}) add) {
    proposals.removeWhere((p) => p.expires < week);
    for (final f in fighters) {
      if (f.sidelined || f.away || week - f.lastProposal < 20 || proposals.any((p) => p.fighterId == f.id)) continue;
      final next = nextFixture(f);
      final stuck = f.stuckWeeks >= 6 && f.potential - f.overall > 1.2;
      final bigFight = next != null && next.title != null && next.week - week <= 4;
      if ((stuck || bigFight) && rng.chance(0.3)) {
        final p = Proposal(f.id, rng.range(0, Proposal.kinds.length - 1), week + 2);
        proposals.add(p);
        f.lastProposal = week;
        final who = trainerOf(f)?.fullName ?? tr('会長', 'You');
        add('$who「${f.shortName}に${p.title}をやらせてみないか」', '$who: "How about ${p.title.toLowerCase()} for ${f.shortName}?"');
      }
    }
  }

  void acceptProposal(Proposal p) {
    if (!proposals.remove(p)) return;
    final f = fighter(p.fighterId);
    if (f == null) return;
    f.fatigue = (f.fatigue + 15).clamp(0, 100);
    final skill = trainerOf(f)?.a('coach') ?? 6;
    if (rng.chance(0.5 + skill * 0.01)) {
      final s = p.stat;
      f.ceil[s] = (f.ceil[s]! + 0.8).clamp(1.0, math.max(20.0, f.ceil[s]!));
      f.stats[s] = math.max(f.stats[s]!, math.min(f.ceil[s]!, f.stats[s]! + 0.6)); // 天井を超えている能力は下げない
      f.boostWeeks = 6;
      f.stuckWeeks = 0;
      f.motivation = (f.motivation + 6).clamp(0, 100);
      final sl = s.label(f.stance);
      note('${p.title}が当たった！${f.shortName}が壁を越えた（$slが伸び、しばらく伸びやすい）', '${p.title} worked! ${f.shortName} broke through ($sl up, faster growth for a while)', good: true);
    } else {
      f.motivation = (f.motivation - 3).clamp(0, 100);
      note('${p.title}は${f.shortName}には合わなかった', '${p.title} didn\'t click for ${f.shortName}', bad: true);
    }
  }

  void declineProposal(Proposal p) => proposals.remove(p);

  void _ageWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    f.ageWeeks++;
    if (f.ageWeeks >= 52) {
      f.ageWeeks = 0;
      f.age++;
    }
    if (f.age < 22) f.walkKg += 0.012; // 若いうちは体が少し大きくなる（年に0.6kgほど）
    if (f.age < 20) {
      f.heightCm += 0.035; // 背も少し伸びる（年に2cmほど）
      f.reachCm += 0.035;
    }
    // 拳・目の上・腰の傷みは少しずつ和らぐ（あごと目の奥は戻らない）
    for (final p in [Part.fist, Part.brow, Part.back]) {
      f.parts[p] = (f.parts[p]! - 0.08).clamp(0, 100);
    }
    // 衰え：伸びる時期で始まりが違い、能力ごとに速さが違う（読みは逆に少し伸びる）
    final over = f.age - f.growth.declineAge;
    if (over >= 0) {
      final d = 0.006 * (over + 1);
      for (final e in declineRate.entries) {
        if (e.value < 0 && f.age > 35) continue;
        f.stats[e.key] = (f.stats[e.key]! - d * e.value).clamp(1.0, statMax);
      }
    }
  }

  /// 気持ちと、隠れていたことが分かる週ごとの動き
  void _mindWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    spiritWeek(f, add);
    goalWeek(f, add);
    livingWeek(f, add);
    formWeek(f, add);
    lifeBackfill(f);
    lifeWeek(f);
    // プロテストに受かってデビューを待っている子：プロの枠が空いたらライセンス。待ちすぎると不満
    if (f.x['pw'] != null && !f.licensed) {
      if (!slotsFull) {
        f.license = License.c;
        f.winsInLicense = 0;
        f.x.remove('pw');
        if (trainerOf(f) == null) freeCoach()?.fighters.add(f.id);
        add('${f.shortName}のプロの枠が空いた。いよいよデビューへ', 'A roster spot opened for ${f.shortName}. His debut is coming', good: true);
      } else if (week - (f.x['pw'] as num).toInt() > 26) {
        f.motivation = (f.motivation - 0.5).clamp(0, 100);
      }
    }
    // やる気：試合が空くと下がり、普段は60へ寄る。ジムに王者がいると上がる
    final idle = week - f.lastFight;
    if (idle > 12 && !fixtures.any((o) => o.fighterId == f.id)) f.motivation -= 0.9;
    f.motivation += (60 - f.motivation) * 0.03;
    if (fighters.any((o) => o.id != f.id && beltsOf(o).isNotEmpty)) f.motivation += 0.3;
    f.motivation = f.motivation.clamp(0, 100);
    // 性格：付き合ううちに分かる（担当トレーナーがいると早い）
    if (rng.chance(0.025 + (trainerOf(f) != null ? 0.01 : 0))) {
      final t = f.revealTrait(rng);
      if (t != null) add('${f.shortName}は「${t.ja}」らしい。${t.descJa}', '${f.shortName} turns out to be "${t.en}". ${t.descEn}');
    }
    // 伸びる時期：伸び方を見ているうちに分かる
    if (!f.growthSeen && (f.potSeen > 0.55 || rng.chance(0.006))) {
      f.growthSeen = true;
      add('${f.shortName}は${f.growth.ja}の選手だとトレーナーが見立てた', 'The coach reckons ${f.shortName} is ${f.growth.en.toLowerCase()}');
    }
  }

  // ---------- 保存 ----------
  Map<String, dynamic> toJson() => {
        'v': 1, 'seed': seed, 'rng': rng.state, 'week': week, 'next': nextId, 'gym': gym.toJson(),
        'fighters': fighters.map((f) => f.toJson()).toList(),
        'prospects': prospects.map((p) => p.toJson()).toList(),
        'log': log.map((n) => n.toJson()).toList(),
        'world': [for (final w in world.values) w.toJson()],
        'offers': offers.map((o) => o.toJson()).toList(),
        'fixtures': fixtures.map((o) => o.toJson()).toList(),
        'history': history.map((h) => h.toJson()).toList(),
        'hall': hall.map((h) => h.toJson()).toList(),
        'scout': lastScout,
        'mode': mode.index, 'bg': bg.index, 'boss': boss,
        'props': proposals.map((p) => p.toJson()).toList(),
        'sc': scoutState.toJson(),
        'shows': shows.map((s) => s.toJson()).toList(),
        'lg': legacy.toJson(),
        'ma': matchAsks.map((x) => x.toJson()).toList(),
        'rk': {for (final e in rookie.entries) '${e.key}': e.value},
        'aq': {for (final e in aClass.entries) '${e.key}': e.value},
        'x': x,
      };

  factory Game.fromJson(Map<String, dynamic> j) {
    final r = Rng(j['seed'] ?? 1)..state = j['rng'] ?? 1;
    final g = Game(
      seed: j['seed'] ?? 1,
      rng: r,
      gym: Gym.fromJson((j['gym'] as Map).cast<String, dynamic>()),
      fighters: ((j['fighters'] as List?) ?? []).map((f) => Fighter.fromJson((f as Map).cast<String, dynamic>())).toList(),
      week: j['week'] ?? 0,
      nextId: j['next'] ?? 100,
      prospects: ((j['prospects'] as List?) ?? []).map((p) => Prospect.fromJson((p as Map).cast<String, dynamic>())).toList(),
      log: ((j['log'] as List?) ?? []).map((n) => Note.fromJson((n as Map).cast<String, dynamic>())).toList(),
      world: {for (final w in ((j['world'] as List?) ?? []).map((w) => ClassWorld.fromJson((w as Map).cast<String, dynamic>()))) w.cls: w},
      offers: ((j['offers'] as List?) ?? []).map((o) => Offer.fromJson((o as Map).cast<String, dynamic>())).toList(),
      fixtures: ((j['fixtures'] as List?) ?? []).map((o) => Offer.fromJson((o as Map).cast<String, dynamic>())).toList(),
      history: ((j['history'] as List?) ?? []).map((o) => FightRec.fromJson((o as Map).cast<String, dynamic>())).toList(),
      hall: ((j['hall'] as List?) ?? []).map((o) => HallEntry.fromJson((o as Map).cast<String, dynamic>())).toList(),
      lastScout: j['scout'] ?? -99,
      mode: StartMode.values[((j['mode'] as int?) ?? 0).clamp(0, StartMode.values.length - 1)],
      bg: Background.values[((j['bg'] as int?) ?? 1).clamp(0, Background.values.length - 1)],
      boss: j['boss'] ?? '',
      proposals: ((j['props'] as List?) ?? []).map((p) => Proposal.fromJson((p as Map).cast<String, dynamic>())).toList(),
      scoutState: ScoutState.fromJson((j['sc'] as Map?)?.cast<String, dynamic>()),
      shows: ((j['shows'] as List?) ?? []).map((s) => Show.fromJson((s as Map).cast<String, dynamic>())).toList(),
      legacy: LegacyState.fromJson((j['lg'] as Map?)?.cast<String, dynamic>()),
      matchAsks: ((j['ma'] as List?) ?? []).map((x) => MatchAsk.fromJson((x as Map).cast<String, dynamic>())).toList(),
      rookie: {for (final e in ((j['rk'] as Map?) ?? {}).entries) int.parse('${e.key}'): e.value as int},
      aClass: {for (final e in ((j['aq'] as Map?) ?? {}).entries) int.parse('${e.key}'): e.value as int},
      x: (j['x'] as Map?)?.cast<String, dynamic>(),
    );
    g.relinkNpcs(); // 試合の相手を、ランキングの同じ選手に付け替える
    return g;
  }
}
