import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'matchmaking.dart';
import 'persona.dart';
import 'stats.dart';
import 'rivalgyms.dart';
import 'rng.dart';
import 'world.dart';

/// 試合の組み方の決まり（2026-12-03「試合の組まれ方がおかしい」「全体的に見直して」）。
/// 試合の話・申し込み・相手を選ぶ画面・大会・因縁は、ここの決まりを通して相手を決める。
///
/// - 段：選手は日本・東洋・世界のどれかの段にいて、上にしか進まない（王座を取る・上を狙って返上する）。下の段のランキングに載らず、下の段の王座の話も来ない
/// - 王者に来るのは防衛戦・上の段の王座・統一戦・大会だけ。防衛戦は前の試合から12〜16週で必ず来る
/// - 王者は王座の懸からない試合の相手にならない
/// - 1年以内に戦った相手とは、再戦の約束と因縁のほかは組まない。同じ相手を自分の選手2人と同時に組まない
/// - 相手は強さでも選ぶ：ふつうの話は勝てる見込み2〜9割、調整試合とデビューから3戦は6〜8割台
/// - 報酬は段と人気で上がる。王座戦は防衛の回数と人気で上がる
/// - 名前のある選手は毎年歳を取り、30歳を過ぎると衰え、32〜38歳で引退する。空いた所には下の段から上がる選手と新しい選手が入る
extension FairMatch on Game {
  // ---------- 段 ----------
  /// 段（0 日本・1 東洋・2 世界）。取ったことのある王座と、上を狙った返上で決まる
  int stageOf(Fighter f) {
    var s = (f.x['stg'] as num?)?.toInt() ?? 0;
    for (final k in f.belts) {
      s = math.max(s, Belt.read(k).tier.index);
    }
    for (final b in beltsOf(f)) {
      s = math.max(s, b.tier.index);
    }
    return s;
  }

  void raiseStage(Fighter f, Tier t) {
    if (t.index > ((f.x['stg'] as num?)?.toInt() ?? 0)) f.x['stg'] = t.index;
  }

  // ---------- 相手 ----------
  /// 勝てる見込み（見立てのずれを入れない本当の値）。組み方を決めるのに使う
  double trueChance(Fighter f, Npc opp) {
    final d = f.overall - opp.rating + styleEdge(f.style, opp.style) * 0.5 - weightPenalty(f) * 0.03 - (f.injured ? 0.4 : 0);
    return 1 / (1 + math.exp(-1.1 * d));
  }

  /// 最近戦った相手（[番号, 週]、2年分）
  List<List<int>> recentOpps(Fighter f) => [
        for (final e in (f.x['ro'] as List?) ?? const [])
          if (e is List && e.length == 2) [(e[0] as num).toInt(), (e[1] as num).toInt()],
      ];

  void noteOpp(Fighter f, Npc n) {
    f.x['ro'] = [
      for (final e in recentOpps(f))
        if (week - e[1] < 104 && e[0] != n.id) e,
      [n.id, week],
    ];
  }

  bool foughtRecently(Fighter f, Npc n) => recentOpps(f).any((e) => e[0] == n.id && week - e[1] < 52);

  /// その相手が、自分の別の選手と試合の話・予定・申し込みの途中か
  bool oppTaken(Fighter f, Npc n) =>
      fixtures.any((o) => o.fighterId != f.id && o.opp.id == n.id) || offers.any((o) => o.fighterId != f.id && o.opp.id == n.id) || matchAsks.any((a) => a.fighterId != f.id && a.opp.id == n.id);

  bool isChampNpc(int cls, Npc n) => worldOf(cls).isChamp(n.id);

  /// 王座の懸からない試合の相手にしてよいか
  bool oppOk(Fighter f, Npc n, {bool rematch = false}) {
    if (isChampNpc(f.cls, n)) return false;
    if (!rematch && foughtRecently(f, n)) return false;
    return !oppTaken(f, n);
  }

  /// デビューから3戦は守って組む
  bool protectedDebut(Fighter f) => f.wins + f.losses + f.draws < 3;

  /// 名前のない相手を、勝てる見込みが lo〜hi になる強さで作る
  Npc journeymanFor(Fighter f, double lo, double hi, {String? region}) {
    final r = rng;
    final target = lo + r.next() * (hi - lo);
    final reg = region ?? (r.chance(0.85) ? 'jp' : 'as');
    final n = Npc.make(r, nextId++, f.cls, reg, f.overall.clamp(2.5, 18.0), journeyman: true)..pts = null;
    double logit(double p) => math.log(p / (1 - p));
    for (var i = 0; i < 3; i++) {
      final c = trueChance(f, n).clamp(0.01, 0.99);
      n.rating = (n.rating + (logit(c) - logit(target)) / 1.1).clamp(2.0, 18.0);
    }
    return n;
  }

  /// ふつうの試合の話の相手（kind 0 おまかせ・1 ランキング戦・2 調整試合）。戻りは（相手, ランキングの選手か）
  (Npc, bool) pickOpponent(Fighter f, int kind) {
    if (protectedDebut(f) && kind != 1) return (journeymanFor(f, 0.6, 0.85), false); // ランキング戦を頼んだときだけは頼んだとおり
    if (kind == 2) return (journeymanFor(f, 0.6, 0.88), false);
    final w = worldOf(f.cls);
    final st = stageOf(f);
    for (final t in Tier.values.reversed) {
      if (t.index < st) continue;
      final reach = kind == 1 ? 1.6 : 1.2;
      if (f.pts < tierFloor(t) - reach) continue;
      final near = w.ranked[t]!
          .where((n) => n.points - f.pts < reach && f.pts - n.points < 1.0 && oppOk(f, n) && trueChance(f, n) >= (kind == 1 ? 0.12 : 0.2) && trueChance(f, n) <= 0.9)
          .toList()
        ..sort((a, b) => a.points.compareTo(b.points));
      if (near.isNotEmpty && (kind == 1 || f.pts >= tierFloor(t) - 0.6 || rng.chance(0.6))) {
        return (near[rng.range(0, math.min(2, near.length - 1))], true); // 下の方の、近い相手
      }
    }
    // ランキング戦を頼んだのに近い相手がいなければ、自分の段のランキングの一番下
    if (kind == 1) {
      final low = w.ranked[Tier.values[st]]!.where((n) => oppOk(f, n)).toList()..sort((a, b) => a.points.compareTo(b.points));
      if (low.isNotEmpty) return (low.first, true);
    }
    return (journeymanFor(f, 0.3, 0.8), false);
  }

  /// 因縁・宿命のライバル・再戦の相手と組むときの形：（組める, 懸かる王座, 防衛か）。
  /// 相手が王者なら王座への挑戦に、自分が王者なら防衛戦にする（どちらもできなければ組まない）
  (bool, Belt?, bool) grudgeTerms(Fighter f, Npc n) {
    final nb = titleOfNpc(f.cls, n.id);
    final mine = beltsOf(f);
    if (nb != null) {
      if (nb.tier.index < stageOf(f) || mine.contains(nb)) return (false, null, false);
      if (nb.tier.index > stageOf(f) && rankOf(f, nb.tier) == null) return (false, null, false); // 上の段の王者には、その段のランキングに入ってから
      return (true, nb, false);
    }
    if (mine.isNotEmpty) {
      for (final b in mine) {
        if (ranking(f.cls, b.tier).contains(n)) return (true, b, true);
      }
      return (false, null, false);
    }
    return (true, null, false);
  }

  // ---------- 報酬 ----------
  /// 報酬：段と人気で上がる。王座戦は防衛の回数と人気で上がる
  int pay(Fighter f, int rounds, {Belt? title, bool ranked = false}) {
    if (title != null) {
      final defending = beltsOf(f).contains(title);
      final k = 1 + (defending ? math.min(0.5, f.defenses * 0.06) : 0) + f.fans / 300;
      return (purseFor(0, title: title) * k / 1000).round() * 1000;
    }
    final st = stageOf(f);
    final tierK = rankOf(f, Tier.world) != null || st >= 2
        ? 2.4
        : rankOf(f, Tier.asia) != null || st >= 1
            ? 1.6
            : 1.0;
    return (purseFor(rounds, ranked: ranked, reputation: gym.reputation) * tierK * (1 + f.fans / 400) / 1000).round() * 1000;
  }

  // ---------- 空位 ----------
  /// 王座が空いた：同じ階級のジムの選手が上位なら決定戦の話。いなければランキングの一番上が王者に
  void fillVacancy(ClassWorld w, Belt b, {Fighter? not}) {
    final mate = fighters.where((o) => o != not && o.cls == w.cls && stageOf(o) <= b.tier.index && (rankOf(o, b.tier) ?? 99) <= 2 && !booked(o) && canFight(o) && !beltsOf(o).any((x) => x.tier.index > b.tier.index)).firstOrNull;
    w.champs[b] = 0;
    final r = ranking(w.cls, b.tier).whereType<Npc>().where((n) => !w.isChamp(n.id)).toList();
    if (mate != null && r.isNotEmpty) {
      offers.removeWhere((o) => o.fighterId == mate.id && o.title == null);
      offers.add(Offer(fighterId: mate.id, opp: r.first, rounds: b.titleRounds, purse: pay(mate, 0, title: b), week: week + 10, expires: week + 3, title: b, fromJa: '${b.ja}王座決定戦（空位）', fromEn: '${b.en} title fight (vacant)', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
        ..ox = {'vac': 1, 'pm': Promoter.majorTv.index});
      note('${mate.shortName}に${b.ja}の空位決定戦の話が来た', '${mate.shortName} is offered the vacant ${b.en} title fight', good: true);
    } else {
      w.vacate(b);
    }
  }

  // ---------- 名前のある選手の年齢と引退 ----------
  /// 年に1度：歳を取る・若い選手は伸び、30歳を過ぎると衰える・32〜38歳で引退し、空いた所を埋める
  void ageWorld(void Function(String, String, {bool good, bool bad}) add) {
    final keep = <int>{
      for (final o in offers) o.opp.id,
      for (final o in fixtures) o.opp.id,
      for (final a in matchAsks) a.opp.id,
      for (final fd in legacy.feuds) fd.npc.id,
      for (final g in rivalGyms)
        for (final m in g.roster) m.npc,
      for (final f in fighters)
        if (f.x['rint'] != null) (f.x['rint'] as num).toInt(), // 休養王者を待つ暫定王者
    };
    for (final w in world.values) {
      final mine = fighters.any((f) => f.cls == w.cls);
      final r = Rng((seed * 977 + week * 13 + w.cls * 7).toUnsigned(31) | 1);
      for (final t in Tier.values) {
        final l = w.ranked[t]!;
        for (final n in [...l]) {
          n.age++;
          final before = n.rating;
          if (n.age <= 26) {
            n.rating += 0.1 + r.next() * 0.1;
          } else if (n.age >= 32) {
            n.rating -= (n.age - 31) * 0.06 * (0.6 + r.next() * 0.8);
          }
          n.rating = n.rating.clamp(2.0, 22.0);
          if (n.pts != null) n.pts = n.pts! + (n.rating - before);
          // 試合の話・因縁・宿敵のジムの名簿にいる選手は引退させない（この処理の途中で決まった空位決定戦の相手も）
          if (keep.contains(n.id) || offers.any((o) => o.opp.id == n.id) || fixtures.any((o) => o.opp.id == n.id)) continue;
          final p = n.age >= 38 ? 1.0 : n.age >= 32 ? (n.age - 31) * 0.13 : 0.0;
          if (!r.chance(p)) continue;
          // 引退
          l.remove(n);
          // 持っている王座はすべて空ける（統一王者は2つ以上）
          final held = [for (final e in w.champs.entries) if (e.value == n.id) e.key];
          for (final belt in held) {
            if (mine) add('${weightClasses[w.cls].ja}の${belt.ja}王者${n.fullName}が引退した（${n.age}歳）', '${weightClasses[w.cls].en} ${belt.en} champion ${n.fullName} has retired (age ${n.age})');
            fillVacancy(w, belt);
          }
          for (final f in fighters) {
            if (recentOpps(f).any((e) => e[0] == n.id)) {
              add('${f.shortName}と戦った${n.fullName}が引退した（${n.age}歳・${n.wins}勝${n.losses}敗）', '${n.fullName}, who fought ${f.shortName}, has retired (age ${n.age}, ${n.wins}-${n.losses})');
              break;
            }
          }
        }
      }
      // 衰えてその段の力に届かなくなった選手は、下の段へ（日本ランキングなら引退）
      for (final t in [Tier.world, Tier.asia, Tier.japan]) {
        final floor = tierFloor(t) + classDepth(w.cls, t) - 0.6;
        for (final n in [...w.ranked[t]!]) {
          if (n.rating >= floor || w.isChamp(n.id) || keep.contains(n.id)) continue;
          w.ranked[t]!.remove(n);
          n.pts = null;
          if (t != Tier.japan) w.ranked[Tier.values[t.index - 1]]!.add(n);
        }
      }
      _refill(w, r);
    }
  }

  /// 毎週：決まっていた王座の懸からない試合の相手が王者になったら、組めるなら王座戦に替え、組めなければ流す
  void champBookings(void Function(String, String, {bool good, bool bad}) add) {
    offers.removeWhere((o) => o.title == null && o.event == 0 && o.ox['ub'] == null && o.ox['vac'] == null && !o.fromJa.contains('暫定') && fighter(o.fighterId) != null && isChampNpc(fighter(o.fighterId)!.cls, o.opp));
    for (final o in [...fixtures]) {
      final f = fighter(o.fighterId);
      if (f == null || o.title != null || o.event != 0 || o.rookieRound != 0 || o.ox['ub'] != null || o.fromJa.contains('暫定') || !isChampNpc(f.cls, o.opp)) continue;
      fixtures.remove(o);
      final (ok, t, d) = grudgeTerms(f, o.opp);
      if (ok && t != null) {
        fixtures.add(Offer(fighterId: f.id, opp: o.opp, rounds: t.titleRounds, purse: pay(f, 0, title: t), week: o.week, expires: o.expires, title: t, defense: d, fromJa: '${t.ja}王座戦（相手が王者になった）', fromEn: '${t.en} title fight (the opponent became champion)', weak: o.weak)
          ..known = o.known
          ..away = o.away);
        add('${f.shortName}の相手${o.opp.fullName}が王者になった。試合は${t.ja}王座戦になる', "${f.shortName}'s opponent ${o.opp.fullName} became champion. The fight is now for the ${t.en} title", good: true);
      } else {
        add('${f.shortName}の相手${o.opp.fullName}が王者になり、試合は流れた', "${f.shortName}'s opponent ${o.opp.fullName} became champion, so the fight is off", bad: true);
      }
    }
    // 王座戦の相手・持ち主が替わっていたら：挑戦は新しい王者に差し替えるか流す、防衛戦はもう王者でなければ流す
    for (final list in [offers, fixtures]) {
      for (final o in [...list]) {
        final f = fighter(o.fighterId);
        if (f == null || o.title == null || o.ox['vac'] != null) continue;
        final b = o.title!;
        final holder = worldOf(f.cls).champs[b] ?? 0;
        if (o.defense) {
          if (holder == -f.id) continue;
          list.remove(o);
          add('${f.shortName}はもう${b.ja}王者ではないので、${o.opp.fullName}との防衛戦は流れた', "${f.shortName} no longer holds the ${b.en} title, so the defence against ${o.opp.fullName} is off", bad: true);
          continue;
        }
        if (holder == o.opp.id) continue;
        list.remove(o);
        final nc = holder > 0 ? npcById(f.cls, holder) : null;
        if (nc != null && !oppTaken(f, nc) && !beltsOf(f).contains(b)) {
          final j = o.toJson()
            ..['o'] = nc.toJson()
            ..remove('kn')
            ..remove('sv');
          list.add(Offer.fromJson(j));
          add('${b.ja}王者が${nc.fullName}に替わった。${f.shortName}の挑戦の相手も${nc.fullName}になる', 'The ${b.en} title changed hands to ${nc.fullName}, so ${f.shortName} now challenges him', bad: false);
        } else {
          add('${o.opp.fullName}はもう${b.ja}王者ではなく、${f.shortName}の王座挑戦は流れた', "${o.opp.fullName} no longer holds the ${b.en} title, so ${f.shortName}'s shot is off", bad: true);
        }
      }
    }
  }

  // ---------- 王座と予定の片付け ----------
  /// その王座の防衛戦の予定と話を片付ける（返上・剥奪・階級変更のとき）。
  /// 決まっていた防衛戦は、ほかに王座が残らず相手が王者でなく同じ階級にいれば王座の懸からない試合に替え、そうでなければ流す。話は流す
  void dropTitleBookings(Fighter f, Belt b, String why) {
    final gone = offers.where((o) => o.fighterId == f.id && o.title == b && o.defense).toList();
    offers.removeWhere(gone.contains);
    if (gone.isNotEmpty) note('${b.ja}王座を手放したので、防衛戦の話は流れた', 'With the ${b.en} title given up, the defence offers are off');
    for (final o in fixtures.where((o) => o.fighterId == f.id && o.title == b && o.defense).toList()) {
      fixtures.remove(o);
      final ranked = npcById(f.cls, o.opp.id) != null;
      final keep = why != 'move' && beltsOf(f).every((x) => x == b) && !isChampNpc(f.cls, o.opp) && !oppTaken(f, o.opp);
      if (keep) {
        final rounds = licenseRounds(f);
        fixtures.add(Offer(fighterId: f.id, opp: o.opp, rounds: rounds, purse: pay(f, rounds, ranked: ranked), week: o.week, expires: o.expires, fromJa: ranked ? '王座の懸からないランキング戦（防衛戦から替えた）' : '王座の懸からない試合（防衛戦から替えた）', fromEn: ranked ? 'Ranked non-title bout (was a defence)' : 'Non-title bout (was a defence)', weak: o.weak)
          ..known = o.known
          ..studied = o.studied
          ..away = o.away
          ..ox = ({...o.ox}..remove('pm')));
        note('${b.ja}王座を手放したので、${o.opp.fullName}戦は王座の懸からない試合になった', 'With the ${b.en} title given up, the fight with ${o.opp.fullName} is now a non-title bout');
      } else {
        note('${b.ja}王座を手放したので、${o.opp.fullName}との防衛戦は流れた', 'With the ${b.en} title given up, the defence against ${o.opp.fullName} is off', bad: true);
      }
    }
  }

  /// 王座を持ったまま1つ上の階級へ移れるか（体に合う範囲で、防衛戦のほかに決まった試合がない）
  bool canMoveUpClass(Fighter f) {
    final up = f.cls + 1;
    if (up >= weightClasses.length) return false;
    final (lo, hi) = classRangeFor(f.walkKg);
    if (up < lo || up > hi) return false;
    final mine = beltsOf(f);
    return !fixtures.any((o) => o.fighterId == f.id && !(o.defense && o.title != null && mine.contains(o.title))) && !offers.any((o) => o.fighterId == f.id && o.challenge);
  }

  /// 予定・話・申し込みの相手になっている名前のある選手（王座が勝手に替わらない・引退しない）
  Set<int> get bookedOpps => {
        for (final o in offers) o.opp.id,
        for (final o in fixtures) o.opp.id,
        for (final a in matchAsks) a.opp.id,
      };

  // ---------- 休養王者 ----------
  /// 怪我の王者を休養王者にする。6週ほどで暫定王座の決定戦が行われ、戻れば暫定王者との統一戦
  void startRest(Fighter f, Belt b) {
    f.x['rest'] = 1;
    f.x['rb'] = b.key;
    f.x['rw'] = week;
    f.x.remove('rint');
  }

  /// 毎週：休養王者の暫定王座の決定戦と、戻ってからの統一戦
  void restWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    if (f.x['rest'] != 1) return;
    final b = f.x['rb'] == null ? beltsOf(f).firstOrNull : Belt.read(f.x['rb']);
    if (b == null || !beltsOf(f).contains(b)) {
      for (final k in ['rest', 'rb', 'rw', 'rint']) {
        f.x.remove(k);
      }
      return;
    }
    final w = worldOf(f.cls);
    final interim = (f.x['rint'] as num?)?.toInt();
    if (f.injured) {
      // 暫定王座の決定戦（ランキングの上位2人）
      if (interim == null && week - ((f.x['rw'] as num?)?.toInt() ?? week) >= 6) {
        final r = ranking(f.cls, b.tier).whereType<Npc>().where((n) => !w.isChamp(n.id)).take(2).toList();
        if (r.isEmpty) return;
        final a = r.first, c = r.length > 1 ? r[1] : r.first;
        final p = 1 / (1 + math.exp(-1.1 * (a.rating - c.rating)));
        final win = rng.chance(p) ? a : c;
        f.x['rint'] = win.id;
        add('${f.shortName}の休養中、${b.ja}の暫定王座の決定戦が行われ、${win.fullName}が暫定王者になった', 'With ${f.shortName} in recess, ${win.fullName} won the interim ${b.en} title', bad: true);
      }
      return;
    }
    // 治った：暫定王者がいれば統一戦（指名試合）。まだ決まっていなければ、そのまま戻る
    for (final k in ['rest', 'rb', 'rw', 'rint']) {
      f.x.remove(k);
    }
    final n = interim == null ? null : npcById(f.cls, interim);
    if (n == null || w.isChamp(n.id) || oppTaken(f, n) || booked(f)) {
      add('${f.shortName}が怪我から戻り、${b.ja}王者として復帰した', '${f.shortName} is back from injury as ${b.en} champion', good: true);
      return;
    }
    offers.removeWhere((o) => o.fighterId == f.id);
    offers.add(Offer(fighterId: f.id, opp: n, rounds: b.titleRounds, purse: pay(f, 0, title: b), week: week + 10, expires: week + 3, title: b, defense: true, fromJa: '暫定王者との統一戦', fromEn: 'Unification with the interim champion', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
      ..mandatory = true
      ..ox = {'pm': Promoter.majorTv.index});
    add('${f.shortName}が戻った。暫定王者${n.fullName}との統一戦の話が来た', '${f.shortName} is back. Unification with interim champ ${n.fullName} is on the table', good: true);
  }

  /// 毎週：空いたままの王座（決定戦の話も予定もない）は、ランキングの一番上が王者に
  void settleVacancies() {
    for (final w in world.values) {
      for (final b in Belt.all) {
        final id = w.champs[b] ?? 0;
        if (id < 0 && fighter(-id) == null) w.champs[b] = 0; // 持ち主のいない王座（引退・契約を切った選手）
        if ((w.champs[b] ?? 0) != 0) continue;
        final pending = [...offers, ...fixtures].any((o) => o.ox['vac'] == 1 && o.title == b && (fighter(o.fighterId)?.cls ?? -1) == w.cls);
        if (!pending) w.vacate(b);
      }
    }
  }

  /// 空いた所を埋める：上の段から順に、下の段で力のある選手を上げ、足りなければ新しい選手
  void _refill(ClassWorld w, Rng r) {
    for (final t in Tier.values.reversed) {
      final l = w.ranked[t]!;
      final size = t.size + Belt.of(t).length;
      final depth = classDepth(w.cls, t);
      final gap = tierTop(t) - tierFloor(t);
      while (l.length < size) {
        Npc? up;
        if (t != Tier.japan) {
          final lower = w.ranked[Tier.values[t.index - 1]]!;
          final c = lower.where((n) => !w.isChamp(n.id) && n.rating >= tierFloor(t) + depth - 0.3).toList()..sort((a, b) => b.rating.compareTo(a.rating));
          if (c.isNotEmpty) up = c.first;
        }
        if (up != null) {
          w.ranked[Tier.values[t.index - 1]]!.remove(up);
          up.pts = null;
        } else {
          // 新しく入る選手の強さは、作った時の並びと同じ幅から（上の層が薄くならないように。若い選手はこの後も伸びる）
          final j = r.range(-Belt.of(t).length, t.size - 1); // 王者級も同じ割合で混じる
          final rating = (j < 0
                  ? tierTop(t) + (t == Tier.world ? 0.5 + r.gauss() * 0.5 : 0)
                  : j < 5
                      ? tierTop(t) - 0.3 - j * gap * 0.05
                      : tierTop(t) - gap * 0.45 - (j - 5) * gap * 0.08) +
              r.gauss() * 0.2 +
              depth;
          final region = t == Tier.japan ? 'jp' : t == Tier.asia ? (r.chance(0.35) ? 'jp' : 'as') : (r.chance(0.12) ? 'jp' : r.chance(0.3) ? 'as' : 'wd');
          up = Npc.make(r, nextId++, w.cls, region, rating)..age = r.range(t == Tier.japan ? 21 : 23, t == Tier.japan ? 26 : 29);
          shapeRecord(Rng(up.seed ^ 0x9e37), up, t);
        }
        l.add(up);
      }
    }
  }

}
