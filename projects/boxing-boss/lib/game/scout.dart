import 'dart:math' as math;

import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'naming.dart';
import 'names.dart';
import 'gym.dart';
import 'lang.dart';
import 'legacy.dart';
import 'persona.dart';
import 'rng.dart';
import 'spirit.dart';
import 'scoutplus.dart';
import 'gymplus.dart';
import 'living.dart';
import 'twilight.dart';
import 'life.dart';
import 'coaching.dart';
import 'stats.dart';
import 'world.dart';

/// スカウトの行き先（評判が上がると行ける先が増える）
enum Place {
  school('高校の大会', 'High School Tournament', 0, 0, '若くて伸びしろがある。今の力は低い', 'Young with upside, raw for now'),
  college('大学・アマの全国大会', 'National Amateur Championships', 30000, 10, '今の力がある。プロ入りを迷っている子も多い', 'Can already fight; many are unsure about turning pro'),
  forces('自衛隊・社会人のアマ', 'Military & Company Teams', 0, 15, '年は上だが体と根性がある。晩成が混じる', 'Older, tough and fit. Some late bloomers'),
  crossover('他の格闘技から転向', 'Other Combat Sports', 0, 20, 'キック・空手・柔道の経験者。能力に偏りがあり、変則型が出やすい', 'Kickboxers, karateka, judoka. Lopsided and often unorthodox'),
  street('喧嘩の強い不良', 'Street Fighters', 0, 0, '当たり外れが大きい。性格に難ありが多い', 'Boom or bust, often difficult'),
  stalled('他のジムでくすぶる選手', 'Stalled Pros at Other Gyms', 0, 30, '移籍金がかかる。伸び悩みの原因が分かれば化ける', 'Costs a transfer fee. Fix what held him back and he can take off'),
  abroad('海外の合宿', 'Training Camps Abroad', 400000, 40, 'まれに大物。言葉の壁で、最初は信頼が上がりにくい', 'Rare gems. Language barrier slows trust at first'),
  // スカウトチケットで行く（保存は番号なので後ろに足す。行き先の一覧には出さない）
  mentor('名伯楽の紹介', 'A Master Trainer\'s Referral', 0, 0, '引退した名トレーナーが「預けたい子がいる」と1人紹介してくれる。必ず★5で、必ず入門する',
      'A retired master trainer sends you one kid he trusts you with. Always 5★, and he always signs');

  const Place(this.ja, this.en, this.cost, this.rep, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  final int cost; // 見に行く費用（近場は0。遠出だけ交通費・渡航費がかかる）
  final int rep; // 行けるようになる評判
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// その子の望み（通うと分かる）
enum Wish {
  money('お金', 'Money', '家族を楽にしたい。稼げるところへ行きたい', 'Wants to provide for his family'),
  strong('強くなりたい', 'To get stronger', 'とにかく強くなりたい', 'Just wants to get better'),
  local('地元', 'Home town', '地元を離れたくない', 'Doesn\'t want to leave home'),
  fightSoon('すぐ試合がしたい', 'To fight soon', '早くリングに上がりたい', 'Wants to get in the ring now'),
  champGym('王者のいるジム', 'A champion\'s gym', '王者と一緒に練習したい', 'Wants to train alongside a champion');

  const Wish(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 口説くときの会長の台詞（望みに刺さるほど気持ちが動く）
class Line {
  const Line(this.ja, this.en, this.wish);
  final String ja, en;
  final Wish? wish; // 刺さる望み（null はだれにも少し）
  String get text => tr(ja, en);
}

const _lines = <Line>[
  Line('ファイトマネーはきっちり払う。家族を楽にしてやれ', 'You\'ll be paid properly. Take care of your family', Wish.money),
  Line('勝てば勝つほど稼げる。俺がでかい試合を取ってくる', 'The more you win, the more you earn. I\'ll land the big fights', Wish.money),
  Line('お前なら世界まで行ける。俺が鍛える', 'You can go all the way. I\'ll make you', Wish.strong),
  Line('毎日ミットを持つ。一番強くしてやる', 'I\'ll hold mitts for you every day. You\'ll be the best', Wish.strong),
  Line('ここから通えばいい。地元の皆が応援してくれる', 'Train from home. The whole town will be behind you', Wish.local),
  Line('この町から王者を出したいんだ', 'I want a champion from this town', Wish.local),
  Line('3か月でデビューさせる。約束する', 'You\'ll debut within three months. I promise', Wish.fightSoon),
  Line('すぐに試合を組む。待たせない', 'I\'ll book you right away. No waiting', Wish.fightSoon),
  Line('うちには王者がいる。毎日同じリングで練習できる', 'We have a champion. You\'ll share his ring every day', Wish.champGym),
  Line('うちの王者が、お前を見て「いい」と言っていた', 'Our champ watched you and said you\'ve got it', Wish.champGym),
  Line('一緒にやろう。悪いようにはしない', 'Come with us. We\'ll do right by you', null),
  Line('うちは小さいが、一人ひとりをちゃんと見る', 'We\'re small, but we look after every fighter', null),
];

/// 候補（見つけた子。通うほど分かることが増える）
class Candidate {
  Candidate({required this.f, required this.place, required this.wish, required this.expires, this.interest = 20, this.watched = 0, this.wishKnown = false, this.rival = -1, this.fee = 0, this.bullied = false, this.elite = false, this.minBonus = 0});
  final Fighter f;
  final Place place;
  final Wish wish;
  int expires; // この週を過ぎると他へ行く
  double interest; // 気持ち（0〜100）
  int watched; // 通った回数
  bool wishKnown;
  int rival; // 狙っている宿敵のジム（-1 はなし）
  final int fee; // 移籍金（くすぶる選手だけ）
  final bool bullied; // いじめられっ子
  final bool elite; // アマのトップ（即戦力。B級かA級からデビューできる）
  final int minBonus; // この契約金に届かないと話にならない（即戦力だけ）

  Map<String, dynamic> toJson() => {
        'f': f.toJson(), 'p': place.index, 'w': wish.index, 'x': expires, 'i': interest, 'n': watched, 'wk': wishKnown ? 1 : 0, 'r': rival, 'fee': fee, if (bullied) 'b': 1, if (elite) 'el': 1, if (minBonus > 0) 'mb': minBonus,
      };
  factory Candidate.fromJson(Map<String, dynamic> j) {
    final c = Candidate._fromJson(j);
    if (c.place == Place.mentor) {
      // 名伯楽の子は必ず★5（前の版の保存に残った見立てのずれ・伸びない子の印を消す）
      c.f.x['sst0'] = 0.0;
      c.f.x.remove('bst');
    }
    return c;
  }
  factory Candidate._fromJson(Map<String, dynamic> j) => Candidate(
        f: Fighter.fromJson((j['f'] as Map).cast<String, dynamic>()),
        place: Place.values[((j['p'] as int?) ?? 0).clamp(0, Place.values.length - 1)],
        wish: Wish.values[((j['w'] as int?) ?? 0).clamp(0, Wish.values.length - 1)],
        expires: j['x'] ?? 0,
        interest: ((j['i'] as num?) ?? 20).toDouble(),
        watched: j['n'] ?? 0,
        wishKnown: j['wk'] == 1,
        rival: j['r'] ?? -1,
        fee: j['fee'] ?? 0,
        bullied: j['b'] == 1,
        elite: j['el'] == 1,
        minBonus: j['mb'] ?? 0,
      );
}

/// 口説くときの条件
class Terms {
  const Terms({this.bonus = 0, this.dorm = false, this.debut = false, this.coach = false});
  final int bonus; // 契約金
  final bool dorm; // 寮（週2万円）
  final bool debut; // 12週以内にデビューさせる約束
  final bool coach; // 担当トレーナーを付ける約束
  static const bonuses = [0, 300000, 1000000, 3000000, 5000000];
}

/// スカウトの図鑑：出会った子の記録
class MetKid {
  MetKid(this.nameJa, this.nameEn, this.stars, this.place, this.week, {this.signed = false, this.fid, this.joinStar, this.nowStar, this.bloomed = false});
  final String nameJa, nameEn;
  final int stars, place, week;
  bool signed;
  // 1.1.0：入門した子は選手の番号・入門時の見立ての★・今の★（ジムにいる間は毎週更新）・化けたか
  int? fid, joinStar, nowStar;
  bool bloomed;
  String get name => tr(nameJa, nameEn);
  Map<String, dynamic> toJson() => {'nj': nameJa, 'ne': nameEn, 's': stars, 'p': place, 'w': week, if (signed) 'g': 1, if (fid != null) 'fi': fid, if (joinStar != null) 'js': joinStar, if (nowStar != null) 'ns': nowStar, if (bloomed) 'bl': 1};
  factory MetKid.fromJson(Map<String, dynamic> j) => MetKid(j['nj'] ?? '', j['ne'] ?? '', j['s'] ?? 1, j['p'] ?? 0, j['w'] ?? 0,
      signed: j['g'] == 1, fid: j['fi'] as int?, joinStar: j['js'] as int?, nowStar: j['ns'] as int?, bloomed: j['bl'] == 1);
}

/// 行き先ごとのレア度の出やすさ（★1〜★5、合計100）。2026-12-04 に★4・★5を約半分に下げた（ユーザー「★5・★4の確率下げる」）
const starRates = {
  Place.school: [30, 45, 22, 2, 1],
  Place.college: [15, 48, 32, 3, 2],
  Place.forces: [25, 48, 25, 1, 1],
  Place.crossover: [30, 40, 25, 2, 3],
  Place.street: [45, 35, 16, 1, 3],
  Place.stalled: [10, 55, 32, 2, 1],
  Place.abroad: [5, 38, 45, 6, 6],
  Place.mentor: [0, 0, 0, 0, 100],
};

/// 行き先の画面に出す★の率（％、★1〜★5）。starRates で引いた後、今の力との兼ね合い・怪物級・転向の偏りで
/// 本当の★は少し上にずれるので、表示は実際に出る★を測った値にする（2026-12-04 に測り直し、1行き先あたり約7,500人）。
/// 作り方（_makeCandidate・Fighter.create・starTalent）を変えたら測り直す（quality_c_test の検査が落ちる）。
const starShown = {
  Place.school: [27, 34, 29, 8, 2],
  Place.college: [12, 33, 39, 13, 3],
  Place.forces: [20, 35, 34, 10, 1],
  Place.crossover: [26, 31, 31, 9, 3],
  Place.street: [38, 30, 23, 6, 3],
  Place.stalled: [3, 24, 52, 19, 2],
  Place.abroad: [4, 26, 42, 20, 8],
  Place.mentor: [0, 0, 0, 0, 100],
};

/// 名伯楽の紹介で怪物級（天井が100を超える能力がある）が来る率（％、実測。表示に使う）
const mentorMonsterPct = 10;

/// ★の帯の才能（伸びしろの平均）
double starTalent(int star, Rng r) => switch (star) {
      5 => 16.3 + r.next() * 1.4,
      4 => 14.6 + r.next() * 1.0,
      3 => 13.1 + r.next() * 1.0,
      2 => 11.6 + r.next() * 1.0,
      _ => 8.5 + r.next() * 2.6,
    };

String starText(int n) => '★' * n + '☆' * (5 - n);

/// 宿敵に取られた子（相手のジムで育ち、数年後にリングで当たる）
class LostKid {
  LostKid(this.f, this.rival, this.week, {this.npcId = 0});
  final Fighter f;
  final int rival, week;
  int npcId; // ランキングに入った後の番号（0 はまだ）
  Map<String, dynamic> toJson() => {'f': f.toJson(), 'r': rival, 'w': week, 'n': npcId};
  factory LostKid.fromJson(Map<String, dynamic> j) => LostKid(Fighter.fromJson((j['f'] as Map).cast<String, dynamic>()), j['r'] ?? 0, j['w'] ?? 0, npcId: j['n'] ?? 0);
}

/// 移籍の話（不満から言い出す・大手が引き抜きに来る）
class Leave {
  Leave(this.fighterId, this.poach, this.fee, this.expires);
  final int fighterId, fee, expires;
  final bool poach; // 大手の引き抜き
  Map<String, dynamic> toJson() => {'f': fighterId, 'p': poach ? 1 : 0, 'fee': fee, 'x': expires};
  factory Leave.fromJson(Map<String, dynamic> j) => Leave(j['f'] ?? 0, j['p'] == 1, j['fee'] ?? 0, j['x'] ?? 0);
}

/// スカウトまわりの状態（保存は Game の 'sc'）
class ScoutState {
  ScoutState({List<Candidate>? candidates, List<LostKid>? lost, List<Leave>? leaves, this.visits = 2, this.visitWeek = -1, this.lastBullied = -999, this.lastElite = -999, List<MetKid>? met, Map<int, int>? wishes, Map<int, double>? discontent, Map<int, int>? debutBy, Set<int>? bullied, Set<int>? foreign})
      : candidates = candidates ?? [],
        met = met ?? [],
        lost = lost ?? [],
        leaves = leaves ?? [],
        wishes = wishes ?? {},
        discontent = discontent ?? {},
        debutBy = debutBy ?? {},
        bullied = bullied ?? {},
        foreign = foreign ?? {};
  final List<Candidate> candidates;
  final List<MetKid> met; // 図鑑（新しい順に200人まで）
  List<String> why = const ['', '']; // 前に口説いて断られた理由（保存しない）
  final List<LostKid> lost;
  final List<Leave> leaves;
  int visits; // 今週あと何回動けるか
  int visitWeek;
  int lastBullied;
  int lastElite; // 最後にアマのトップが出た週（年に1人ほど）
  final Map<int, int> wishes; // 所属選手の望み（Wish の番号）
  final Map<int, double> discontent; // 所属選手の不満
  final Map<int, int> debutBy; // デビューの約束の期限
  final Set<int> bullied; // いじめられっ子だった選手
  final Set<int> foreign; // 海外から来た選手（最初は信頼が上がりにくい）

  static const perWeek = 2;

  Map<String, dynamic> toJson() => {
        'c': candidates.map((c) => c.toJson()).toList(),
        'mt': met.map((m) => m.toJson()).toList(),
        'l': lost.map((l) => l.toJson()).toList(),
        'lv': leaves.map((l) => l.toJson()).toList(),
        'v': visits, 'vw': visitWeek, 'lb': lastBullied, 'le': lastElite,
        'wi': {for (final e in wishes.entries) '${e.key}': e.value},
        'dc': {for (final e in discontent.entries) '${e.key}': e.value},
        'db': {for (final e in debutBy.entries) '${e.key}': e.value},
        'bu': bullied.toList(), 'fo': foreign.toList(),
      };
  factory ScoutState.fromJson(Map<String, dynamic>? j) {
    if (j == null) return ScoutState();
    Map<int, T> im<T>(dynamic m, T Function(dynamic) f) => {for (final e in ((m as Map?) ?? {}).entries) int.parse('${e.key}'): f(e.value)};
    return ScoutState(
      candidates: ((j['c'] as List?) ?? []).map((c) => Candidate.fromJson((c as Map).cast<String, dynamic>())).toList(),
      met: ((j['mt'] as List?) ?? []).map((c) => MetKid.fromJson((c as Map).cast<String, dynamic>())).toList(),
      lost: ((j['l'] as List?) ?? []).map((c) => LostKid.fromJson((c as Map).cast<String, dynamic>())).toList(),
      leaves: ((j['lv'] as List?) ?? []).map((c) => Leave.fromJson((c as Map).cast<String, dynamic>())).toList(),
      visits: j['v'] ?? perWeek,
      visitWeek: j['vw'] ?? -1,
      lastBullied: j['lb'] ?? -999,
      lastElite: j['le'] ?? -999,
      wishes: im(j['wi'], (v) => v as int),
      discontent: im(j['dc'], (v) => (v as num).toDouble()),
      debutBy: im(j['db'], (v) => v as int),
      bullied: ((j['bu'] as List?) ?? []).cast<int>().toSet(),
      foreign: ((j['fo'] as List?) ?? []).cast<int>().toSet(),
    );
  }
}

extension ScoutWork on Game {
  ScoutState get sc => scoutState;

  /// 今週あと何回動けるか（見に行く・通う・口説く）
  int get visitsLeft {
    if (sc.visitWeek != week) {
      sc.visitWeek = week;
      sc.visits = ScoutState.perWeek + (bg == Background.salesman ? 1 : 0) + math.min(1, scoutStaff); // 元選手のスカウト係がいると1回多い
    }
    return sc.visits;
  }

  bool placeOpen(Place p) => gym.reputation >= p.rep;
  bool canVisit(Place p) => p != Place.mentor && placeOpen(p) && visitsLeft > 0 && gym.money >= placeCost(p);

  /// 行き先の費用（育成の方針なら高校・大学が安い）
  int placeCost(Place p) => (p.cost * (p == Place.school || p == Place.college ? 1 - 0.3 * policyK(Policy.develop) : 1)).round();

  /// 行き先を見に行く：2〜3人が見つかる（候補に並ぶ）
  List<Candidate> visitPlace(Place p) {
    if (!canVisit(p)) return [];
    sc.visits--;
    gym.money -= placeCost(p);
    final out = <Candidate>[];
    final n = p == Place.abroad || p == Place.stalled ? rng.range(1, 2) : rng.range(2, 3);
    for (var i = 0; i < n; i++) {
      out.add(_makeCandidate(p));
      sc.candidates.add(out.last);
    }
    if (p == Place.college && gym.reputation >= 30 && week - sc.lastElite >= 40 && rng.chance(0.4)) {
      out.add(_makeElite());
      sc.candidates.add(out.last);
      sc.lastElite = week;
    }
    for (final c in out) {
      prepCandidate(c);
    }
    for (final c in out) {
      final (nj, ne) = metNames(c.f);
      sc.met.insert(0, MetKid(nj, ne, seenStar(c.f), c.place.index, week));
    }
    if (sc.met.length > 200) sc.met.removeRange(200, sc.met.length);
    final paid = placeCost(p);
    note('${p.ja}を見に行き、${out.length}人が目に留まった${paid > 0 ? '（${yen(paid)}）' : ''}', 'Scouting trip (${p.en}): ${out.length} caught your eye${paid > 0 ? ' (${yen(paid)})' : ''}', good: true);
    return out;
  }

  /// アマのトップ（五輪・世界選手権の代表クラス）：今の力は日本ランカー〜日本王者の手前。伸びしろはもう大きくない
  Candidate _makeElite() {
    final r = rng;
    final level = 10.0 + r.next() * 2.5;
    final f = Fighter.create(r, nextId++, age: r.range(20, 24), level: level, talent: level + 1.5 + r.next() * 2.5, avoid: usedFamilies, prefer: npcFamilies, recruit: true);
    f.potSeen = 0.6; // 実績があるので伸びしろはよく分かっている
    assignFace(f, region: 'jp');
    note('アマのトップ選手、${f.fullName}が大会に出ていた。プロ入りを考えているらしい', 'Elite amateur ${f.fullName} was there and is thinking of turning pro', good: true);
    return Candidate(
      f: f, place: Place.college, wish: r.chance(0.6) ? Wish.fightSoon : Wish.money, expires: week + 6, rival: r.chance(0.5) ? 0 : 2,
      interest: r.between(15, 25), elite: true, minBonus: [2000000, 3000000, 5000000][r.range(0, 2)],
    );
  }

  /// 候補の見立て：担当トレーナーの一言（通うほど、トレーナーの見る目が高いほど正しい）
  List<String> scoutRead(Fighter f, {bool elite = false}) {
    final skill = gym.trainers.isEmpty ? 4 : gym.trainers.map((t) => t.a('eye')).reduce(math.max).round();
    final noise = (1 - f.potSeen) * 3.0 * (1 - skill / 25);
    final est = f.potential + Rng(f.id * 7 + 3).gauss() * noise;
    if (f.potSeen < 0.15) return ['まだよく分からない。通って見てみたい', 'Hard to say yet. Worth another look'];
    final head = elite ? '即戦力。すぐ日本ランカーと戦える。' : '';
    final headEn = elite ? 'Ready now — can face ranked fighters straight away. ' : '';
    if (est >= 16) return ['$head世界も狙える器だ', '${headEn}He could be a world champion'];
    if (est >= 14) return ['$head東洋の王座までは届きそうだ', '${headEn}Should reach the regional title'];
    if (est >= 12.5) return ['$head日本王者くらいまでは行けそうだ', '${headEn}Could become a national champion'];
    if (est >= 11) return ['$head日本ランカーくらいの器だ', '${headEn}A ranked contender at best'];
    return ['$headプロで勝ち続けるのは難しそうだ', '${headEn}Will struggle to win as a pro'];
  }

  Candidate _makeCandidate(Place p) {
    final r = rng;
    final (age, level, _) = switch (p) {
      Place.school => (r.range(16, 18), 3.0 + r.next() * 2, 11 + r.next() * 6),
      Place.college => (r.range(19, 22), 6.0 + r.next() * 2.5, 11 + r.next() * 5),
      Place.forces => (r.range(22, 26), 6.0 + r.next() * 2, 11 + r.next() * 4),
      Place.crossover => (r.range(19, 25), 4.0 + r.next() * 3, 10 + r.next() * 7),
      Place.street => (r.range(17, 24), 3.0 + r.next() * 3, 7 + r.next() * 11),
      Place.stalled => r.chance(0.25) ? (r.range(23, 27), 10.5 + r.next(), 12.5 + r.next() * 2) : (r.range(21, 26), 7.0 + r.next() * 3, 12 + r.next() * 4),
      Place.abroad => (r.range(18, 22), 5.5 + r.next() * 2, 14 + r.next() * 5.5),
      Place.mentor => (r.range(16, 21), 4.0 + r.next() * 3, 16.0),
    };
    // レア度：行き先ごとの出やすさで★を引き、その帯の才能にする（今の力が才能を超えないように）
    final rates = starRates[p]!;
    var roll = r.next() * 100, star = 1;
    for (var i = 0; i < 5; i++) {
      roll -= rates[i];
      if (roll < 0) {
        star = i + 1;
        break;
      }
    }
    final talent = math.max(starTalent(star, r), level + 1.0);
    // 海外の合宿の子は、アジアか欧米の顔と、その土地の名前（ジムの中の苗字と重ならないように）
    final region = p == Place.abroad ? (r.chance(0.5) ? 'as' : 'wd') : 'jp';
    PersonName? foreign;
    if (region != 'jp') {
      final av = usedFamilies;
      bool taken(PersonName n) => av.contains(Naming.famKeys(n).$1) || av.contains(Naming.famKeys(n).$2);
      foreign = foreignName(r, region);
      for (var i = 0; i < 40 && taken(foreign!); i++) {
        foreign = foreignName(r, region);
      }
    }
    final f = Fighter.create(r, nextId++, age: age, level: level, talent: talent, avoid: usedFamilies, prefer: npcFamilies, recruit: true, name: foreign);
    if (foreign != null) f.x['fr'] = 1;
    if (star == 5 && r.chance(0.1)) monsterCeil(f, r); // ★5の1割は怪物級：得意な能力の天井が100を超える
    switch (p) {
      case Place.street:
        if (!f.traits.contains(Trait.cocky) && r.chance(0.5)) f.traits.add(Trait.cocky);
      case Place.crossover:
        if (r.chance(0.3)) f.style = Style.unorthodox;
        // 偏り：得意な1つを大きく、苦手な1つを低く
        final up = r.pick(Stat.values), down = r.pick(Stat.values);
        f.stats[up] = (f.stats[up]! + 3).clamp(1.0, 18.0);
        f.ceil[up] = math.max(f.ceil[up]!, f.stats[up]! + 2).clamp(1.0, math.max(20.0, f.ceil[up]!));
        f.stats[down] = (f.stats[down]! - 2).clamp(1.0, 18.0);
      case Place.forces:
        f.stats[Stat.stamina] = (f.stats[Stat.stamina]! + 2).clamp(1.0, 18.0);
        f.stats[Stat.heart] = (f.stats[Stat.heart]! + 2).clamp(1.0, 18.0);
      case Place.stalled:
        f.wins = r.range(3, 9);
        f.losses = r.range(1, 5);
        f.kos = (f.wins * r.between(0.2, 0.6)).round();
        f.license = f.overall >= 10 ? License.a : License.b;
        f.motivation = r.between(20, 35); // くすぶっている
        f.potSeen = 0.4;
      case Place.school || Place.college || Place.abroad || Place.mentor:
        break;
    }
    if (p == Place.college) f.potSeen = 0.3;
    assignFace(f, region: region);
    // 有望な子ほど宿敵も狙う
    final rv = f.potential > 14.5 && r.chance(0.55) ? (p == Place.abroad ? r.range(1, 2) : 0) : -1;
    return Candidate(
      f: f, place: p, wish: Wish.values[r.range(0, Wish.values.length - 1)], expires: week + 8, rival: rv,
      fee: p == Place.stalled ? ((r.between(5, 15) * 100000) / 10000).round() * 10000 : 0,
      interest: r.between(10, 30),
    );
  }

  /// 通う：伸びしろの幅が狭まり、性格・望み・伸びる時期が見えてくる
  static const watchCost = 0; // 通うのは無料。使うのは週の回数だけ
  bool watch(Candidate c) {
    if (visitsLeft <= 0 || gym.money < watchCost || !sc.candidates.contains(c)) return false;
    sc.visits--;
    gym.money -= watchCost;
    c.watched++;
    c.interest = math.min(100, c.interest + 4);
    final f = c.f;
    f.potSeen = math.min(1, f.potSeen + 0.25);
    if (!c.wishKnown) c.wishKnown = true;
    revealOnWatch(c);
    if (c.watched >= 3) f.growthSeen = true;
    c.expires = math.max(c.expires, week + 3);
    return true;
  }

  /// その子に見せる台詞3つ（刺さる物を1つ必ず混ぜる）
  List<Line> linesFor(Candidate c) {
    final r = Rng(c.f.id * 131 + week);
    final hit = _lines.where((l) => l.wish == c.wish).toList();
    final rest = _lines.where((l) => l.wish != c.wish).toList();
    final out = <Line>[r.pick(hit)];
    while (out.length < 3) {
      final l = r.pick(rest);
      if (!out.contains(l)) out.add(l);
    }
    // 並びを混ぜる
    final i = r.range(0, 2);
    final first = out.removeAt(0);
    out.insert(i, first);
    // 戦う理由が分かると、理由に刺さる台詞が増える
    final rl = reasonLines[c.f.reason];
    if (c.watched >= 1 && rl != null) out.add(rl);
    return out;
  }

  /// 条件の値打ち（望みに合う条件ほど効く）
  double termsValue(Candidate c, Terms t) {
    var v = t.bonus / 30000.0 * (c.wish == Wish.money ? 1.6 : 0.7);
    if (t.dorm) v += c.wish == Wish.local ? 2 : 6;
    if (t.debut) v += c.wish == Wish.fightSoon ? 16 : 5;
    if (t.coach) v += c.wish == Wish.strong ? 14 : 5;
    if (c.wish == Wish.champGym && fighters.any((f) => beltsOf(f).isNotEmpty)) v += 18;
    return v;
  }

  int termsCost(Candidate c, Terms t) => t.bonus + c.fee;

  bool canPersuade(Candidate c, Terms t) => visitsLeft > 0 && canTake(c.f) && gym.money >= termsCost(c, t) && sc.candidates.contains(c);

  /// 台詞の刺さり方（望みに合えば大きく、外れると下がる）
  double _hitOf(Candidate c, Line line) {
    var hit = (line.wish == null ? 8.0 : line.wish == c.wish ? 30.0 : -5.0) + reasonHit(c, line);
    if (line.wish == Wish.strong && c.f.has(Trait.cocky)) hit += 8;
    if (c.f.has(Trait.coachable)) hit += 4;
    return hit;
  }

  /// 小さなジムの熱心さ：評判が低いうちは、会長が足を運ぶ熱意が伝わりやすい（評判30で0）
  double get smallGymBonus => ((30 - gym.reputation).clamp(0, 20)) * 0.6;

  /// 気持ち以外の点（条件・評判・熱心さ・会長の腕・宿敵）
  double _baseScore(Candidate c, Terms t) =>
      termsValue(c, t) + gym.reputation / 4 + smallGymBonus + (bg == Background.salesman ? 8 : 0) - (c.rival >= 0 ? 22 : 0) + bossPersuade(this) + sideScore(c);

  /// 口説ける見込み（0〜1）。望みが分からないうちは、台詞の刺さり方は読めないので並みとして出す
  double persuadeChance(Candidate c, Line line, Terms t) {
    if (c.elite && t.bonus < c.minBonus) return 0;
    final hit = c.wishKnown ? _hitOf(c, line) : 8.0;
    final score = (c.interest + hit).clamp(0, 100) + _baseScore(c, t);
    return ((score - 70) / 25).clamp(0.0, 1.0);
  }

  /// 口説きの見通し：今の台詞・条件で口説き続けたとき、k回目までに入門している見込み（cum[k-1]、8回まで）。
  /// 断られても台詞の分だけ気持ちが溜まる（断られると6下がる）ので、次の1回より先はずっと上がる。
  /// 望みが分からないうちは、台詞の刺さり方を並み（8）として出す
  List<double> persuadeOutlook(Candidate c, Line line, Terms t) {
    if (c.elite && t.bonus < c.minBonus) return List.filled(8, 0.0);
    final hit = c.wishKnown ? _hitOf(c, line) : 8.0;
    final base = _baseScore(c, t);
    var interest = c.interest, miss = 1.0;
    final cum = <double>[];
    for (var k = 0; k < 8; k++) {
      interest = (interest + hit).clamp(0, 100).toDouble();
      miss *= 1 - ((interest + base - 70) / 25).clamp(0.0, 1.0);
      cum.add(1 - miss);
      interest = math.max(0, interest - 6);
    }
    return cum;
  }

  /// 見込みが低い理由と、上げるための一言（日本語・英語の対）
  List<List<String>> persuadeHints(Candidate c, Line? line, Terms t) => [
        if (!c.wishKnown) ['望みがまだ分からない。通うと分かり、合う台詞で大きく上がる', 'You don\'t know what he wants. Visit first — the right line helps a lot'],
        if (c.wishKnown && line != null && line.wish != null && line.wish != c.wish) ['この台詞は望み（${c.wish.ja}）に合っていない', 'That line misses what he wants (${c.wish.en})'],
        if (c.rival >= 0) ['${rivals[c.rival].nameJa}も狙っている（早めに決めたい）', '${rivals[c.rival].name} is after him too (move fast)'],
        if (c.elite && t.bonus < c.minBonus) ['契約金が${yen(c.minBonus)}以上でないと話にならない', 'Nothing below a ${yen(c.minBonus)} bonus'],
        if (t.bonus == 0 && !t.coach && !t.debut && !t.dorm) ['条件を足すと上がる（契約金・担当・デビューの約束・寮）', 'Adding terms helps (bonus, coach, debut promise, dorm)'],
      ];

  /// 口説く。成功すると入門する。宿敵が狙っていると相手の条件と比べられる
  bool persuade(Candidate c, Line line, Terms t) {
    if (!canPersuade(c, t)) return false;
    sc.visits--;
    final f = c.f;
    final hit = _hitOf(c, line);
    c.interest = (c.interest + hit).clamp(0, 100);
    c.wishKnown = c.wishKnown || line.wish == c.wish; // 刺されば望みが分かる
    if (c.elite && t.bonus < c.minBonus) {
      sc.why = ['契約金が${yen(c.minBonus)}に届かないなら話にならない、と言われた', 'Below ${yen(c.minBonus)} there is nothing to talk about'];
      note('${f.fullName}側から「契約金が${yen(c.minBonus)}に届かないなら話になりません」と言われた', '${f.fullName}\'s side: "Below ${yen(c.minBonus)} there is nothing to talk about"', bad: true);
      return false;
    }
    final score = c.interest + _baseScore(c, t);
    final ok = score >= 70 + rng.next() * 25;
    if (!ok) {
      c.interest = math.max(0, c.interest - 6);
      persuadeFailed(c);
      sc.why = line.wish != null && line.wish != c.wish
          ? ['台詞が望みに合っていなかったようだ', 'That line didn\'t speak to what he wants']
          : score < 70
              ? ['まだ気持ちが足りない。通うか、条件を足したい', 'Not there yet. Visit again or sweeten the terms']
              : ['あと一押し。もう一度口説けば決まるかもしれない', 'Close. Another try might do it'];
      note('${f.fullName}は「もう少し考えさせてください」と言った（${sc.why[0]}）', '${f.fullName}: "Let me think about it a little longer" (${sc.why[1]})');
      return false;
    }
    _admit(c, line, t);
    return true;
  }

  /// 入門させる（お金を払い、候補から外して選手にする）
  void _admit(Candidate c, Line line, Terms t) {
    final f = c.f;
    gym.money -= termsCost(c, t);
    sc.candidates.remove(c);
    for (final m in sc.met.where((m) => m.week >= week - 10 && m.nameEn == metNames(f).$2)) {
      m.signed = true;
      m.fid = f.id;
      m.joinStar = seenStar(f, watched: c.watched);
      m.nowStar = f.stars;
    }
    giveReason(f, rng, place: c.place);
    giveLiving(f, place: c.place);
    f.x['jw'] = week;
    lifeJoin(f, c.place.ja, c.place.en);
    afterSign(c, line, t);
    fighters.add(f);
    if (gym.trainers.isNotEmpty) {
      freeCoach()?.fighters.add(f.id);
    }
    f.motivation = math.min(100, f.motivation + 10);
    f.trust = math.min(100, f.trust + (line.wish == c.wish ? 10 : 3));
    sc.wishes[f.id] = c.wish.index;
    if (t.debut) sc.debutBy[f.id] = week + 12;
    if (t.dorm) gym.dorm.add(f.id);
    if (c.place == Place.abroad) sc.foreign.add(f.id);
    if (c.place == Place.college && !f.licensed && rng.chance(0.5)) {
      f.license = License.c;
      note('${f.shortName}はアマで5勝以上していて、プロテストが免除された', '${f.shortName} had 5+ amateur wins and was exempted from the pro test', good: true);
    }
    if (c.bullied) sc.bullied.add(f.id);
    if (c.elite) {
      f.license = f.overall >= 11.5 ? License.a : License.b;
      note('${f.shortName}はアマの実績で${f.license.ja}からデビューできる', '${f.shortName} debuts at ${f.license.en} on his amateur record', good: true);
    }
    assignMentors();
    note('${f.fullName}が入門した！（${c.place.ja}から）', '${f.fullName} signed with you! (from the ${c.place.en})', good: true);
  }

  // ---------- 名伯楽の紹介（スカウトチケット） ----------

  /// 名伯楽の子の契約金（ゲーム内のお金）
  static const mentorBonus = 300000;

  /// チケットを使える状態か（練習生の枠に空きがある）。使えない理由を返す
  String? mentorBlock() {
    if (traineesFull) return tr('練習生の枠がいっぱい。空きを作ってから紹介してもらおう', 'No room for a new trainee. Make space first');
    if (sc.candidates.any((c) => c.place == Place.mentor)) return tr('紹介された子がまだ返事を待っている', 'The last referral is still waiting for you');
    return null;
  }

  /// チケットを1枚使って、名伯楽から1人紹介してもらう（必ず★5）。使えないときは null
  Candidate? mentorReferral() {
    if (mentorBlock() != null) return null;
    final c = _makeCandidate(Place.mentor);
    final mc = Candidate(f: c.f, place: Place.mentor, wish: c.wish, expires: week + 100000, interest: 100, wishKnown: true, minBonus: mentorBonus);
    // 才能の引き方は能力ごとにばらつくので、★5の線に届かなければ天井を揃えて持ち上げる（必ず★5と約束している）
    // 天井は20（画面で100）まで。100を超えるのは怪物級の素質（monsterCeil）だけにする
    for (var i = 0; i < 10 && mc.f.potential < 15.9; i++) {
      final open = [for (final k in mc.f.ceil.keys) if (mc.f.ceil[k]! < 20) k];
      if (open.isEmpty) break;
      final add = (15.9 - mc.f.potential) * mc.f.ceil.length / open.length;
      for (final k in open) {
        mc.f.ceil[k] = math.min(20.0, mc.f.ceil[k]! + add);
      }
    }
    mc.f.potSeen = 0.8; // 名伯楽の見立てなので、伸びしろはよく分かっている
    prepCandidate(mc);
    sc.candidates.add(mc);
    final (nj, ne) = metNames(mc.f);
    sc.met.insert(0, MetKid(nj, ne, seenStar(mc.f), mc.place.index, week));
    note('名伯楽から紹介状が届いた。「${mc.f.fullName}を、お前のところに預けたい」', 'A letter from a master trainer: "I want you to take ${mc.f.fullName}."', good: true);
    return mc;
  }

  /// 名伯楽の子を迎え入れる（必ず入門する。週の回数は使わない）
  bool canSignMentor(Candidate c) => c.place == Place.mentor && sc.candidates.contains(c) && canTake(c.f) && gym.money >= c.minBonus;

  bool signMentor(Candidate c) {
    if (!canSignMentor(c)) return false;
    _admit(c, _lines.last, Terms(bonus: c.minBonus));
    return true;
  }

  void dropCandidate(Candidate c) => sc.candidates.remove(c);

  /// 毎週：候補の期限・宿敵の横取り・取られた子の成長・いじめられっ子・不満と移籍
  void scoutWeek(void Function(String, String, {bool good, bool bad}) add) {
    scoutPlusWeek(add);
    // 候補：期限切れと宿敵の横取り
    sc.candidates.removeWhere((c) {
      if (c.rival >= 0 && rng.chance(0.07)) {
        final rv = rivals[c.rival];
        sc.lost.add(LostKid(c.f, c.rival, week));
        add('${c.f.fullName}は${rv.nameJa}に取られた。${rv.bossJa}会長が笑っている', '${rv.boss} of ${rv.name} signed ${c.f.fullName}', bad: true);
        return true;
      }
      if (c.expires < week) {
        if (c.rival >= 0) sc.lost.add(LostKid(c.f, c.rival, week));
        add('${c.f.fullName}は${c.rival >= 0 ? rivals[c.rival].nameJa : '別のジム'}へ行った', '${c.f.fullName} went to ${c.rival >= 0 ? rivals[c.rival].name : 'another gym'}');
        return true;
      }
      return false;
    });
    _growLost(add);
    _bulliedWalkIn(add);
    _discontentWeek(add);
  }

  /// 宿敵に取られた子は相手のジムで育ち、日本のランキングに上がってくる
  void _growLost(void Function(String, String, {bool good, bool bad}) add) {
    for (final k in sc.lost) {
      final f = k.f;
      for (final s in Stat.values) {
        final room = ((f.ceil[s]! - f.stats[s]!) / 2.5).clamp(0.0, 1.4);
        f.stats[s] = (f.stats[s]! + 0.32 * room * f.growth.rate(f.age)).clamp(1.0, statMax);
      }
      f.ageWeeks++;
      if (f.ageWeeks >= 52) {
        f.ageWeeks = 0;
        f.age++;
      }
      final cls = naturalClassFor(f.walkKg);
      if (k.npcId == 0 && f.overall >= tierFloor(Tier.japan) + 0.5) {
        final w = worldOf(cls);
        final n = Npc(id: nextId++, seed: f.faceSeed + 7, cls: cls, region: 'jp', rating: f.overall, age: f.age, wins: rng.range(8, 14), losses: rng.range(0, 2), rival: k.rival)
          ..fixedName = f.name
          ..fixedFace = f.face;
        n.kos = (n.wins * 0.6).round();
        w.ranked[Tier.japan]!.add(n);
        k.npcId = n.id;
        add('かつて取り合った${f.fullName}が、${rivals[k.rival].nameJa}で日本ランキングに入ってきた', '${f.fullName}, the one ${rivals[k.rival].name} took from you, is now ranked in Japan', bad: true);
      } else if (k.npcId != 0) {
        final n = npcById(cls, k.npcId);
        if (n != null) n.rating = math.max(n.rating, f.overall);
      }
    }
  }

  /// いじめられっ子の飛び込み（数年に一度）
  void _bulliedWalkIn(void Function(String, String, {bool good, bool bad}) add) {
    if (week - sc.lastBullied < 104 || !rng.chance(0.012)) return;
    sc.lastBullied = week;
    final f = Fighter.create(rng, nextId++, age: rng.range(16, 18), level: 2.2, talent: 15.5 + rng.next() * 1.8, avoid: usedFamilies, prefer: npcFamilies, recruit: true);
    f.ceil[Stat.heart] = math.min(math.max(20.0, f.ceil[Stat.heart]!), f.ceil[Stat.heart]! + 3);
    f.traits
      ..clear()
      ..add(Trait.coachable);
    f.trust = 50;
    f.walkKg = math.max(48, f.walkKg - 3);
    f.cls = naturalClassFor(f.walkKg);
    assignFace(f);
    sc.candidates.add(Candidate(f: f, place: Place.street, wish: Wish.strong, expires: week + 4, interest: 75, wishKnown: true, bullied: true));
    add('細い高校生がジムの戸を叩いた。「強くなりたいんです」。学校でいじめられているらしい', 'A skinny high-schooler knocks on the door. "I want to get stronger." He is being bullied at school', good: true);
  }

  /// 不満がたまると移籍を言い出す。王者には大手の引き抜きが来る
  void _discontentWeek(void Function(String, String, {bool good, bool bad}) add) {
    sc.leaves.removeWhere((l) => l.expires < week && _leaveNow(l, add));
    for (final f in fighters) {
      var d = sc.discontent[f.id] ?? 0;
      if (f.motivation < 30) d += 1.5;
      final by = sc.debutBy[f.id];
      if (by != null && f.wins + f.losses + f.draws == 0 && week > by) {
        d += 25;
        sc.debutBy.remove(f.id);
        add('${f.shortName}は「デビューさせると言ったじゃないですか」と怒っている', '${f.shortName}: "You promised me a debut!"', bad: true);
      } else if (by != null && f.wins + f.losses + f.draws > 0) {
        sc.debutBy.remove(f.id);
      }
      final wish = sc.wishes[f.id];
      if (wish == Wish.champGym.index && !fighters.any((o) => beltsOf(o).isNotEmpty)) d += 0.15;
      d = math.max(0, d - 0.5);
      sc.discontent[f.id] = d;
      if (sc.leaves.any((l) => l.fighterId == f.id)) continue;
      if (f.trueReason == Reason.home) continue; // ジムが居場所の子は、移籍を言い出さない
      if (d >= 70) {
        sc.leaves.add(Leave(f.id, false, 1000000, week + 2));
        add('${f.shortName}が「ジムを移りたい」と言い出した', '${f.shortName} says he wants to leave the gym', bad: true);
      } else if (beltsOf(f).any((t) => t.tier != Tier.japan) && rng.chance(0.008)) {
        final world = beltsOf(f).any((b) => b.world);
        sc.leaves.add(Leave(f.id, true, world ? 30000000 : 8000000, week + 2));
        add('${rivals[2].nameJa}が${f.shortName}の引き抜きに来た。移籍金は${yen(world ? 30000000 : 8000000)}', '${rivals[2].name} wants to buy ${f.shortName} for ${yen(world ? 30000000 : 8000000)}', bad: true);
      }
    }
  }

  /// 期限が来た移籍の話：返事をしなければ出ていく
  bool _leaveNow(Leave l, void Function(String, String, {bool good, bool bad}) add) {
    final f = fighter(l.fighterId);
    if (f == null) return true;
    gym.money += l.fee;
    release(f);
    add('${f.shortName}はジムを出ていった（移籍金${yen(l.fee)}）', '${f.shortName} left the gym (fee ${yen(l.fee)})', bad: true);
    return true;
  }

  /// 引き留める話し合い（信頼が高いほど残る）。お金を積めば確実（不満なら100万、引き抜きなら移籍金の1割）
  bool keep(Leave l, {bool pay = false}) {
    if (!sc.leaves.remove(l)) return false;
    final f = fighter(l.fighterId);
    if (f == null) return false;
    final cost = l.poach ? l.fee ~/ 10 : 1000000;
    if (pay && gym.money >= cost) {
      gym.money -= cost;
    } else if (!rng.chance(0.35 + f.trust / 200)) {
      gym.money += l.fee;
      release(f);
      note('引き留めたが、${f.shortName}の気持ちは変わらなかった（移籍金${yen(l.fee)}）', '${f.shortName} would not be talked round and left (fee ${yen(l.fee)})', bad: true);
      return false;
    }
    sc.discontent[f.id] = 20;
    f.motivation = math.min(100, f.motivation + 10);
    f.trust = math.min(100, f.trust + 5);
    note('${f.shortName}は残ることになった', '${f.shortName} is staying', good: true);
    return true;
  }

  /// 出す（移籍金を受け取る）
  void letGo(Leave l) {
    if (!sc.leaves.remove(l)) return;
    final f = fighter(l.fighterId);
    if (f == null) return;
    gym.money += l.fee;
    release(f);
    note('${f.shortName}を送り出した（移籍金${yen(l.fee)}）', 'You let ${f.shortName} go (fee ${yen(l.fee)})');
  }

  /// 試合の後：いじめられっ子の物語・不満の上下
  void scoutAfterFight(Fighter f, int res, bool title) {
    sc.discontent[f.id] = math.max(0, (sc.discontent[f.id] ?? 0) - (res == 1 ? 5 : 0) - (title && res == 1 ? 20 : 0));
    if (!sc.bullied.contains(f.id) || res != 1) return;
    if (f.wins == 1) {
      note('${f.shortName}の初勝利。リングの上で泣いていた。あの日、戸を叩いた少年だ', "${f.shortName}'s first win. He cried in the ring — the boy who knocked on your door", good: true);
    } else if (f.wins == 8) {
      note('客席に、昔${f.shortName}をいじめていた同級生がいた。目が合うと、うつむいて帰っていった', "One of the kids who used to bully ${f.shortName} was in the crowd. He looked away and left", good: true);
    } else if (title) {
      note('いじめられっ子だった${f.shortName}が、王者になった', '${f.shortName}, once the bullied kid, is a champion now', good: true);
      era('あの日戸を叩いたいじめられっ子、${f.fullName}が王者になった', '${f.fullName}, the bullied kid who knocked on the door, became a champion');
    }
  }
}

/// 海外から来た選手は最初の1年、信頼が上がりにくい
double trustRate(Game g, Fighter f) => g.scoutState.foreign.contains(f.id) && f.wins + f.losses < 6 ? 0.6 : 1.0;

/// 図鑑に残す名前（日本語・英語）。外国から来た子は「名・姓」
(String, String) metNames(Fighter f) {
  final n = f.name;
  if (f.x['fr'] == 1) {
    return n.givenJa.isEmpty ? (n.familyJa, n.familyEn) : ('${n.givenJa}・${n.familyJa}', '${n.givenEn} ${n.familyEn}');
  }
  return ('${n.familyJa} ${n.givenJa}', '${n.givenEn} ${n.familyEn}');
}

/// 見えている伸びしろ（候補の一覧用）
String candidateLine(Candidate c) {
  final f = c.f;
  final traits = [for (final t in f.traits) if (f.traitsKnown.contains(t)) t.label];
  return [
    tr('${f.age}歳', 'Age ${f.age}'),
    weightClasses[f.cls].label,
    f.style.label,
    if (traits.isNotEmpty) traits.join(tr('・', ', ')),
  ].join(tr('・', ' · '));
}

/// いじめられっ子の候補に付ける一言
String bulliedNote(Candidate c) => c.bullied ? tr('学校でいじめられているらしい', 'Bullied at school') : '';
