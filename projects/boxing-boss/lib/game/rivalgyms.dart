import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fairmatch.dart';
import 'fighter.dart';
import 'game.dart';
import 'naming.dart';
import 'gymplus.dart';
import 'gymbook.dart';
import 'coaching.dart';
import 'lang.dart';
import 'legacy.dart';
import 'life.dart';
import 'matchmaking.dart';
import 'names.dart';
import 'rng.dart';
import 'rookie.dart';
import 'world.dart';

/// ⑦ア 宿敵のジムの選手（能力は持たず強さだけで動かす）
class RivalMan {
  RivalMan(this.ja, this.en, this.age, this.rating, this.pot, this.cls, {this.w = 0, this.l = 0, this.k = 0, this.npc = 0, this.since = 0});
  final String ja, en;
  int age, w, l, k, npc, since;
  double rating, pot;
  final int cls;
  String get name => tr(ja, en);
  Map<String, dynamic> toJson() => {'j': ja, 'e': en, 'a': age, 'r': rating, 'p': pot, 'c': cls, 'w': w, 'l': l, 'k': k, 'n': npc, 's': since};
  factory RivalMan.fromJson(Map j) => RivalMan('${j['j']}', '${j['e']}', (j['a'] as num).toInt(), (j['r'] as num).toDouble(), (j['p'] as num).toDouble(), (j['c'] as num).toInt(),
      w: (j['w'] as num).toInt(), l: (j['l'] as num).toInt(), k: (j['k'] as num).toInt(), npc: (j['n'] as num).toInt(), since: ((j['s'] as num?) ?? 0).toInt());
}

/// 宿敵のジムの選手の名前（日本人は「苗字 名前」、外国人は「名前・苗字」か一つ名。英語は「名前 苗字」）
PersonName rivalManName(RivalMan m) {
  final en = m.en.split(' ');
  final enFam = en.length > 1 ? en.sublist(1).join(' ') : en.first, enGiv = en.length > 1 ? en.first : '';
  if (m.ja.contains('・')) {
    final p = m.ja.split('・');
    return PersonName(p.sublist(1).join('・'), p.first, enFam, enGiv);
  }
  final p = m.ja.split(' ');
  return PersonName(p.first, p.length > 1 ? p[1] : '', enFam, enGiv);
}

class RivalGym {
  RivalGym(this.idx, this.rep, this.policy, this.roster, {this.yw = 0, this.yl = 0, this.h2h = 0});
  final int idx;
  double rep;
  int policy, yw, yl, h2h; // 方針・今年の勝ち負け・こちらとの勝ち越し
  final List<RivalMan> roster;
  Map<String, dynamic> toJson() => {'i': idx, 'r': rep, 'p': policy, 'yw': yw, 'yl': yl, 'h': h2h, 'ro': [for (final m in roster) m.toJson()]};
  factory RivalGym.fromJson(Map j) => RivalGym((j['i'] as num).toInt(), (j['r'] as num).toDouble(), (j['p'] as num).toInt(), [for (final m in (j['ro'] as List)) RivalMan.fromJson(m as Map)],
      yw: (j['yw'] as num?)?.toInt() ?? 0, yl: (j['yl'] as num?)?.toInt() ?? 0, h2h: (j['h'] as num?)?.toInt() ?? 0);
}

/// ⑦ウ 年間表彰
const awardsJa = ['最優秀選手', '年間最高試合', '年間最高KO', '新人賞', '敢闘賞', '最優秀ジム'];
const awardsEn = ['Fighter of the Year', 'Fight of the Year', 'KO of the Year', 'Rookie of the Year', 'Fighting Spirit Award', 'Gym of the Year'];

extension RivalGyms on Game {
  // ---------- ⑦ア 宿敵のジム ----------
  List<RivalGym> get rivalGyms {
    if (x['rg'] == null) {
      final r = Rng(seed * 977 + 31);
      // 始めの名簿：ジムの人とも、名簿どうしでも苗字が重ならないように
      final av = <String>{for (final n in [for (final f in fighters) f.name, for (final t in gym.trainers) t.name]) ...[n.familyJa, n.familyEn]};
      x['rg'] = [
        for (var i = 0; i < rivals.length; i++)
          RivalGym(i, [40.0, 55.0, 75.0][i], [1, 2, 1][i], [
            for (var k = 0; k < r.range(4, 8); k++) _newMan(r, i, 0, av),
          ]).toJson(),
      ];
    }
    return [for (final j in (x['rg'] as List)) RivalGym.fromJson(j as Map)];
  }

  set rivalGyms(List<RivalGym> l) => x['rg'] = [for (final g in l) g.toJson()];

  RivalMan _newMan(Rng r, int gi, int since, [Set<String>? avoid]) {
    final base = [6.5, 8.0, 9.5][gi];
    final av = avoid ?? usedFamilies;
    // 黒崎は日本人、マニラのジムはアジア、ラスベガスのジムは海外の名前（どれも苗字が重ならないように）
    var n = gi == 0 ? PersonName.random(r, avoid: av, prefer: avoid == null ? npcFamilies : const {}) : foreignName(r, gi == 1 ? 'as' : 'wd');
    for (var i = 0; gi > 0 && i < 40 && (av.contains(n.familyJa.isEmpty ? n.givenJa : n.familyJa)); i++) {
      n = foreignName(r, gi == 1 ? 'as' : 'wd');
    }
    av.addAll([n.familyJa.isEmpty ? n.givenJa : n.familyJa, n.familyEn.isEmpty ? n.givenEn : n.familyEn]);
    final cls = fighters.isEmpty ? r.range(2, 9) : fighters[r.range(0, fighters.length - 1)].cls;
    final rating = base + r.next() * 2.5;
    final ja = gi == 0 ? '${n.familyJa} ${n.givenJa}' : n.familyJa.isEmpty ? n.givenJa : '${n.givenJa}・${n.familyJa}';
    final en = n.familyEn.isEmpty ? n.givenEn : '${n.givenEn} ${n.familyEn}';
    return RivalMan(ja, en, r.range(18, 27), rating, rating + 1 + r.next() * 4, cls, since: since);
  }

  /// 毎週：宿敵の選手が育ち、試合をし、ランキングに上がり、引退し、毎年スカウトする
  void rivalWeek(void Function(String, String, {bool good, bool bad}) add) {
    final gs = rivalGyms;
    final r = Rng(((seed * 0x9E3779B1) ^ (week * 0x85EBCA6B)).toUnsigned(31) | 1); // 別の乱数（流れを変えない）
    for (final g in gs) {
      for (final m in [...g.roster]) {
        if (m.age < 29) m.rating = math.min(m.pot, m.rating + 0.012 * (g.policy == 0 ? 1.2 : 1));
        if (m.age >= 31) m.rating -= 0.01;
        if (r.chance(0.02)) {
          final win = r.chance((0.55 + (m.rating - 9) * 0.04).clamp(0.3, 0.9));
          if (win) {
            m.w++;
            g.yw++;
            if (r.chance(0.5)) m.k++;
          } else {
            m.l++;
            g.yl++;
          }
        }
        // ランキングに入れる強さなら、名前のある選手として世界に出す（日本のジムは日本・マニラは東洋・ラスベガスは世界のランキング。外国のジムの選手は日本ランキングに載らない）
        final w = worldOf(m.cls);
        final rt = g.idx == 0 ? Tier.japan : g.idx == 1 ? Tier.asia : Tier.world;
        if (m.npc == 0 && m.rating >= tierFloor(rt) + (rt == Tier.japan ? 0.3 : -0.3)) {
          final n = Npc(id: nextId++, seed: m.ja.hashCode & 0xffff, cls: m.cls, region: g.idx == 0 ? 'jp' : g.idx == 1 ? 'as' : 'wd', rating: m.rating, age: m.age, wins: m.w, losses: m.l, rival: g.idx)
            ..fixedName = rivalManName(m);
          n.kos = m.k;
          n.pts = tierFloor(rt) - 0.2; // ランキングの一番下から入る
          w.ranked[rt]!.add(n);
          m.npc = n.id;
        } else if (m.npc != 0) {
          final n = npcById(m.cls, m.npc);
          if (n != null) n.rating = m.rating;
        }
      }
      // 引退（33歳か、弱くなった）
      g.roster.removeWhere((m) => m.age >= 34 || (m.age >= 30 && m.rating < 8));
      g.rep = (g.rep + (g.yw - g.yl) * 0.0005).clamp(10, 100);
    }
    if (week % 52 == 0) {
      for (final g in gs) {
        for (final m in g.roster) {
          m.age++;
        }
        // 毎年のスカウト（方針で人数）
        final n = r.range(1, g.policy == 0 ? 3 : 2);
        for (var i = 0; i < n && g.roster.length < 10; i++) {
          g.roster.add(_newMan(r, g.idx, week));
        }
      }
    }
    rivalGyms = gs;
  }

  /// こちらとの試合の結果（勝ち越し・負け越しで評判）
  void rivalBoutResult(int gi, int res) {
    final gs = rivalGyms;
    if (gi < 0 || gi >= gs.length) return;
    gs[gi].h2h += res;
    rivalGyms = gs;
    gym.reputation = (gym.reputation + res * 0.4).clamp(0, 100);
  }

  /// 宿敵のジムの王者の数
  int rivalChamps(RivalGym g) => [for (final m in g.roster) if (m.npc != 0 && worldOf(m.cls).isChamp(m.npc)) m].length;

  // ---------- ⑦ウ 年の集計・ジムの順位・年間表彰 ----------
  Map<String, dynamic> get yearTally => Map<String, dynamic>.from((x['yt'] as Map?) ?? {});
  void tally(String k, [num v = 1]) {
    final t = yearTally;
    t[k] = ((t[k] as num?) ?? 0) + v;
    x['yt'] = t;
  }

  /// 試合の後：年の集計・記録・宿命のライバル
  void legacyPlusAfter(Fighter f, Offer o, Bout b, int res, BoutResult r) {
    final ko = r.method == Method.ko || r.method == Method.tko;
    if (res == 1) {
      tally('w');
      if (ko) tally('ko');
      if (o.title != null && !o.defense) tally('t');
      if (o.title != null && o.defense) tally('d');
      // 年の最高KO・最高試合の候補
      final yt = yearTally;
      if (ko && (yt['koR'] == null || r.round < (yt['koR'] as num))) {
        yt['koR'] = r.round;
        yt['koF'] = f.id;
        x['yt'] = yt;
      }
      if (b.c[0].downs > 0 || (b.scoreDiff).abs() <= 2) {
        final score = (o.title != null ? 3 : 1) + b.c[0].downs + b.c[1].downs;
        if (score > ((yt['fotS'] as num?) ?? 0)) {
          yt['fotS'] = score;
          yt['fotF'] = f.id;
          yt['fotO'] = o.opp.fullName;
          x['yt'] = yt;
        }
      }
      if (b.c[0].downs > 0) tally('spirit${f.id}');
    } else if (res == -1) {
      tally('l');
    }
    if (o.opp.rival >= 0) rivalBoutResult(o.opp.rival, res);
    _checkRecords(f, o, r, res);
    _destinedAfter(f, o, res);
  }

  /// 年末（大晦日の翌週）：ジムの順位と年間表彰・1年の振り返り
  void yearEnd(void Function(String, String, {bool good, bool bad}) add) {
    if (yearWeek != MatchMaking.planJanuary || week < 30) return;
    final yt = yearTally;
    final ours = ((yt['w'] as num?) ?? 0) * 1.0 + ((yt['ko'] as num?) ?? 0) * 0.5 + ((yt['t'] as num?) ?? 0) * 8 + ((yt['d'] as num?) ?? 0) * 3;
    final gs = rivalGyms;
    final rank = <(String, String, double)>[
      (gym.nameJa, gym.nameEn, ours),
      for (final g in gs) (rivals[g.idx].nameJa, rivals[g.idx].name, g.yw * 1.0 + rivalChamps(g) * 8),
      ('城北ジム', 'Johoku Gym', 6 + (seed % 7) * 1.0),
      ('湾岸ボクシング', 'Wangan Boxing', 5 + (week % 9) * 1.0),
      ('みなと拳闘会', 'Minato Boxing Club', 4 + (seed % 5) * 1.0),
    ]..sort((a, b) => b.$3.compareTo(a.$3));
    final pos = rank.indexWhere((e) => e.$1 == gym.nameJa) + 1;
    add('今年のジムの順位：$pos位（${rank.take(3).map((e) => e.$1).join('・')}）', 'This year\'s gym rankings: #$pos (${rank.take(3).map((e) => e.$2).join(', ')})', good: pos <= 3, bad: pos > 5);
    if (pos == 1) {
      gym.reputation = math.min(100, gym.reputation + 5);
      gym.money += 500000;
      era('年間のジム順位で1位になった', 'Finished the year as the No. 1 gym');
    }
    // 年間表彰（宿敵の選手も候補。こちらが上回れば受賞）
    final topRival = gs.expand((g) => g.roster).fold<RivalMan?>(null, (a, m) => a == null || m.w > a.w ? m : a);
    final best = fighters.fold<Fighter?>(null, (a, f) => a == null || _yearScore(f) > _yearScore(a) ? f : a);
    void award(int k, Fighter? f, bool won) {
      if (f == null) return;
      if (!won) {
        add('${f.shortName}は${awardsJa[k]}の候補に入った', '${f.shortName} was nominated for ${awardsEn[k]}');
        return;
      }
      f.honors.add('${awardsJa[k]}|${awardsEn[k]}');
      f.fans = math.min(100, f.fans + 5);
      f.motivation = math.min(100, f.motivation + 10);
      gym.reputation = math.min(100, gym.reputation + 1);
      lifeLog(f, '${awardsJa[k]}を受賞', 'Won ${awardsEn[k]}', big: true);
      x['aw'] = [...((x['aw'] as List?) ?? []), {'k': k, 'f': f.fullJa, 'fe': f.fullEn, 'w': week}];
      add('${f.fullName}が${awardsJa[k]}に選ばれた！', '${f.fullName} wins ${awardsEn[k]}!', good: true);
    }

    if (best != null && _yearScore(best) > 0) award(0, best, _yearScore(best) > (topRival?.w ?? 0) * 0.8);
    final fot = yt['fotF'] == null ? null : fighter((yt['fotF'] as num).toInt());
    award(1, fot, fot != null && ((yt['fotS'] as num?) ?? 0) >= 3);
    final kof = yt['koF'] == null ? null : fighter((yt['koF'] as num).toInt());
    award(2, kof, kof != null && ((yt['koR'] as num?) ?? 9) <= 2);
    final rookies = [for (final f in fighters) if (f.licensed && week - ((f.x['jw'] as num?) ?? week).toInt() <= 104 && f.wins >= 3) f];
    if (rookies.isNotEmpty) {
      rookies.sort((a, b) => (b.wins - b.losses).compareTo(a.wins - a.losses));
      award(3, rookies.first, rookies.first.losses == 0);
    }
    final spirit = fighters.where((f) => ((yt['spirit${f.id}'] as num?) ?? 0) > 0).firstOrNull;
    award(4, spirit, spirit != null);
    if (pos == 1 && best != null) {
      x['aw'] = [...((x['aw'] as List?) ?? []), {'k': 5, 'f': gym.nameJa, 'fe': gym.nameEn, 'w': week}];
      add('${gym.nameJa}が最優秀ジムに選ばれた！', '${gym.nameEn} is Gym of the Year!', good: true);
    }
    // 1年の振り返り
    add('今年の${gym.nameJa}：${yt['w'] ?? 0}勝${yt['l'] ?? 0}敗・王座獲得${yt['t'] ?? 0}・防衛${yt['d'] ?? 0}', '${gym.nameEn} this year: ${yt['w'] ?? 0}-${yt['l'] ?? 0}, ${yt['t'] ?? 0} titles won, ${yt['d'] ?? 0} defenses');
    x['yt'] = <String, dynamic>{};
    for (final g in gs) {
      g.yw = 0;
      g.yl = 0;
    }
    rivalGyms = gs;
  }

  double _yearScore(Fighter f) {
    final p = planOf(f);
    final w0 = ((p?['w0'] as num?) ?? f.wins).toInt();
    return (f.wins - w0) * 1.0 + beltsOf(f).length * 3;
  }

  // ---------- ⑦カ 歴代の記録 ----------
  Map<String, dynamic> get records => Map<String, dynamic>.from((x['recs'] as Map?) ?? {});

  void _checkRecords(Fighter f, Offer o, BoutResult r, int res) {
    final rc = records;
    void beat(String k, num v, String ja, String en, {bool lower = false}) {
      final old = rc[k] as Map?;
      final better = old == null || (lower ? v < (old['v'] as num) : v > (old['v'] as num));
      if (!better) return;
      rc[k] = {'v': v, 'n': f.fullJa, 'ne': f.fullEn, 'id': f.id, 'w': week};
      // 破ったのが別の選手か（名前は言語で変わるので番号で。古い保存は日本語の名前で）
      if (old != null && (old['id'] != null ? (old['id'] as num).toInt() != f.id : old['n'] != f.fullJa && old['n'] != f.fullEn)) {
        note('ジムの記録を破った：$ja（${f.fullName}・$v）', 'Gym record broken: $en (${f.fullName}, $v)', good: true);
        lifeLog(f, 'ジムの記録を破った：$ja', 'Broke a gym record: $en');
        f.motivation = math.min(100, f.motivation + 5);
      }
    }

    if (res == 1) {
      beat('wins', f.wins, '最多勝', 'Most wins');
      beat('kos', f.kos, '最多KO', 'Most KOs');
      beat('streak', f.streak, '最長連勝', 'Longest win streak');
      if (r.method == Method.ko || r.method == Method.tko) beat('fastKo', r.round, '最速KO（ラウンド）', 'Fastest KO (round)', lower: true);
      if (o.title != null && o.defense) beat('def', f.defenses, '最多防衛', 'Most defenses');
      if (o.title != null && !o.defense) {
        beat('young', f.age, '最年少王者', 'Youngest champion', lower: true);
        beat('old', f.age, '最年長王者', 'Oldest champion');
        x['champs'] = [...((x['champs'] as List?) ?? []), {'n': f.fullJa, 'ne': f.fullEn, 'b': o.title!.key, 'w': week, 'o': o.opp.fullJa, 'oe': o.opp.fullEn, 'a': f.age}];
      }
      final wc = ((f.x['wc'] as List?) ?? []).length;
      if (wc >= 2) beat('classes', wc, '最多階級制覇', 'Most divisions conquered');
    }
    x['recs'] = rc;
  }

  // ---------- ⑦キ 宿命のライバル ----------
  Map<String, dynamic>? destinedOf(Fighter f) => f.x['dr'] == null ? null : Map<String, dynamic>.from(f.x['dr'] as Map);

  /// 宿命のライバルを決める（同じ年に入門・同じ階級の宿敵ジムの選手、因縁の試合、取り合った子）
  void assignDestined(Fighter f, {RivalMan? man, int gi = 0, String why = 'same'}) {
    if (f.x['dr'] != null) return;
    if (man == null) {
      final gs = rivalGyms;
      for (final g in gs) {
        final m = g.roster.where((m) => m.cls == f.cls && (m.age - f.age).abs() <= 3).firstOrNull;
        if (m != null) {
          man = m;
          gi = g.idx;
          break;
        }
      }
    }
    if (man == null) return;
    f.x['dr'] = {'g': gi, 'j': man.ja, 'e': man.en, 'w': 0, 'l': 0, 'y': why};
    lifeLog(f, '宿命のライバル：${rivals[gi].nameJa}の${man.ja}', 'Destined rival: ${man.en} of ${rivals[gi].name}', big: true);
  }

  void _destinedAfter(Fighter f, Offer o, int res) {
    final d = destinedOf(f);
    if (d == null) {
      // 因縁の残る試合（宿敵ジムの選手に負けた・接戦）からも生まれる
      if (o.opp.rival >= 0 && res != 1) assignDestined(f, man: RivalMan(o.opp.fullName, o.opp.fullName, o.opp.age, o.opp.rating, o.opp.rating, f.cls, npc: o.opp.id), gi: o.opp.rival, why: 'feud');
      return;
    }
    if (o.opp.fullName != d['j'] && o.opp.fullName != d['e']) return;
    d[res == 1 ? 'w' : res == -1 ? 'l' : 'd'] = ((d[res == 1 ? 'w' : res == -1 ? 'l' : 'd'] as num?) ?? 0) + 1;
    f.x['dr'] = d;
    lifeLog(f, '宿命のライバル${d['j']}と戦った（${res == 1 ? '勝ち' : res == -1 ? '負け' : '引き分け'}）', 'Fought destined rival ${d['e']} (${res == 1 ? 'won' : res == -1 ? 'lost' : 'drew'})', big: true);
  }

  /// 試合の前：宿命のライバルが先に王座を取っていると燃える
  double destinedDrive(Fighter f, Offer o) {
    final d = destinedOf(f);
    if (d == null) return 0;
    if (o.opp.fullName == d['j'] || o.opp.fullName == d['e']) return 0.02;
    return 0;
  }

  /// 節目（ランキング入り・日本・東洋・世界）でライバルとの試合の話
  void destinedWeek(void Function(String, String, {bool good, bool bad}) add) {
    for (final f in fighters) {
      if (f.x['dr'] == null && f.licensed && f.wins + f.losses == 0 && rng.chance(0.02)) assignDestined(f);
      final d = destinedOf(f);
      if (d == null || booked(f) || offers.any((o) => o.fighterId == f.id) || !rng.chance(0.004)) continue;
      final gs = rivalGyms;
      final g = gs[(d['g'] as num).toInt()];
      final m = g.roster.where((m) => m.ja == d['j']).firstOrNull;
      if (m == null) {
        // ライバルが先に引退した
        if (d['end'] == null) {
          d['end'] = 1;
          f.x['dr'] = d;
          add('宿命のライバル${d['j']}が引退した。${f.shortName}は花道を見送った', '${f.shortName}\'s destined rival ${d['e']} has retired. He was there to see him off');
          lifeLog(f, 'ライバル${d['j']}の引退を見送った', 'Saw off his rival ${d['e']} into retirement', big: true);
        }
        continue;
      }
      if (m.npc == 0) continue;
      final npc = npcById(m.cls, m.npc);
      if (npc == null || m.cls != f.cls) continue;
      final (ok, gt, gd) = grudgeTerms(f, npc);
      if (!ok || oppTaken(f, npc)) continue;
      offers.add(Offer(fighterId: f.id, opp: npc, rounds: gt?.titleRounds ?? licenseRounds(f), purse: gt != null ? pay(f, 0, title: gt) : (pay(f, licenseRounds(f), ranked: true) * 1.6).round(), week: week + 10, expires: week + 2, title: gt, defense: gd,
          fromJa: '宿命のライバルとの対決（${rivals[g.idx].nameJa}）', fromEn: 'Destined rival showdown (${rivals[g.idx].name})', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
        ..ox = {'pm': Promoter.rival.index, 'hy': 70, 'tv': 1});
      add('${f.shortName}に、宿命のライバル${d['j']}との対決の話が来た！', '${f.shortName} gets the showdown with his destined rival ${d['e']}!', good: true);
    }
  }

  // ---------- ⑦エ 後継ぎ ----------
  /// 後継ぎの候補（トレーナー・ジムに残った元選手・マネージャー・会長の子ども）
  List<(String, String, String, int)> heirCandidates() => [
        for (final t in gym.trainers) ('trainer', t.fullJa, t.fullEn, t.id),
        if (staffOf(Staff.mgr) != null) ('staff', '${staffOf(Staff.mgr)!['n']}', '${staffOf(Staff.mgr)!['ne']}', 0),
        if (x['kid'] != null && week - ((x['kid'] as Map)['b'] as num).toInt() >= 52 * 22) ('kid', '${(x['kid'] as Map)['n']}', '${(x['kid'] as Map)['ne']}', 0),
      ];

  Map<String, dynamic>? get heir => x['heir'] == null ? null : Map<String, dynamic>.from(x['heir'] as Map);
  bool get canNameHeir => legacy.bossAge >= 60;

  void nameHeir(String kind, String ja, String en, int id, String task) {
    if (!canNameHeir) return;
    final h = heir;
    x['heir'] = {'k': kind, 'n': ja, 'ne': en, 'id': id, 'since': h != null && h['n'] == ja ? h['since'] : week, 't': task};
    note('$jaを後継ぎに指名し、会長の見習いとして${_taskJa(task)}を任せた', 'Named $en as your successor and put them in charge of ${_taskEn(task)}', good: true);
  }

  static String _taskJa(String t) => const {'coach': '指導', 'deal': '交渉', 'scout': 'スカウト'}[t] ?? t;
  static String _taskEn(String t) => const {'coach': 'coaching', 'deal': 'negotiations', 'scout': 'scouting'}[t] ?? t;

  /// 見習いの期間が長いほど、継いだ時の腕が上がる
  double get heirSkill {
    final h = heir;
    if (h == null) return 0;
    return math.min(6, (week - (h['since'] as num).toInt()) / 52 * 2) * 10;
  }

  /// 指名した後継ぎの年齢（後継ぎがもうジムにいなければ null）。会長になったらこの年齢から
  int? heirAge() {
    final h = heir;
    if (h == null) return null;
    switch (h['k']) {
      case 'trainer':
        final t = gym.trainers.where((t) => t.id == (h['id'] as num).toInt()).firstOrNull;
        return t?.age;
      case 'staff':
        final m = staffOf(Staff.mgr);
        if (m == null || m['n'] != h['n']) return null;
        return ((m['a'] as num?) ?? 45).toInt();
      case 'kid':
        final k = x['kid'] as Map?;
        if (k == null) return null;
        return (week - (k['b'] as num).toInt()) ~/ 52;
    }
    return null;
  }

  /// 会長を譲る（最後の言葉：0 選手を頼む・1 ジムの色を守れ・2 好きにやれ）。譲れなければ false
  bool handOver(int lastWord) {
    final h = heir;
    if (h == null) return false;
    final age = heirAge();
    if (age == null) {
      // 後継ぎがもうジムにいない（辞めた・引退した）
      x.remove('heir');
      return false;
    }
    final oldJa = bossJa, oldEn = bossEn;
    final skill = heirSkill;
    legacy.pastBosses.add('$oldJa|${legacy.bossAge}|$oldEn');
    era('$oldJaが会長を退いた（${legacy.gen}代目・${legacy.bossAge}歳）。最後の言葉は「${const ['選手を頼む', 'ジムの色を守れ', '好きにやれ'][lastWord]}」',
        '$oldEn stepped down (generation ${legacy.gen}, age ${legacy.bossAge}). Parting words: "${const ['Look after the fighters', 'Keep the gym true to itself', 'Do it your way'][lastWord]}"');
    legacy.gen++;
    boss = '${h['n']}';
    x['bossEn'] = '${h['ne']}';
    legacy.bossAge = age; // 年齢は本人のまま（後継ぎがいないまま退くときも同じ決まり）
    legacy.exp = skill + (lastWord == 2 ? 5 : 0);
    if (h['k'] == 'trainer') {
      final t = gym.trainers.firstWhere((t) => t.id == (h['id'] as num).toInt());
      gym.trainers.remove(t);
      // 担当していた選手は他のトレーナーへ
      for (final id in t.fighters) {
        freeCoach()?.fighters.add(id);
      }
    }
    if (h['k'] == 'staff') fireStaff(Staff.mgr);
    if (h['k'] == 'kid') x.remove('kid'); // 継いだので、もう「会長の子」ではない
    for (final f in fighters) {
      f.trust = (f.trust + (lastWord == 0 ? 5 : -2)).clamp(0, 100);
    }
    if (lastWord == 1) gym.reputation = math.min(100, gym.reputation + 2);
    if (lastWord == 2) x.remove('pol');
    x['adv'] = oldJa;
    x['advEn'] = oldEn;
    x.remove('heir');
    note('$bossJaが${legacy.gen}代目の会長になった。先代は相談役として残る', '$bossEn is the boss — generation ${legacy.gen}. The old boss stays on as an adviser', good: true);
    era('$bossJaが${legacy.gen}代目の会長になった', '$bossEn became boss, generation ${legacy.gen}');
    return true;
  }

  /// 毎週：見習いの効き・相談役の助言・会長の子ども
  void heirWeek(void Function(String, String, {bool good, bool bad}) add) {
    final adv = x['adv'];
    if (adv != null && fighters.isNotEmpty && rng.chance(0.015)) {
      final f = rng.pick(fighters);
      f.motivation = math.min(100, f.motivation + 2);
      add('相談役の$adv「${f.name.familyJa}は、もっと伸びるぞ」', 'Adviser ${x['advEn'] ?? adv}: "${f.name.familyEn} has more in him"');
    }
    if (x['kid'] == null && legacy.bossAge >= 38 && legacy.bossAge <= 50 && rng.chance(0.002)) {
      final n = PersonName.random(rng);
      x['kid'] = {'n': '${n.familyJa} ${n.givenJa}', 'ne': '${n.givenEn} ${n.familyEn}', 'b': week};
      add('会長に子どもが生まれた！', 'The boss has become a parent!', good: true);
    }
    final k = x['kid'] as Map?;
    if (k != null) {
      final age = (week - (k['b'] as num).toInt()) ~/ 52;
      if (age == 8 && week % 52 == 0) add('会長の子が、ジムに遊びに来るようになった', 'Your child has started hanging around the gym');
      if (age == 14 && week % 52 == 0) add('会長の子が、ボクシングを始めた', 'Your child has taken up boxing');
      if (age == 17 && week % 52 == 0) add('会長の子が「ジムなんか継がない」と言い出した', 'Your child says they will never take over the gym', bad: true);
    }
  }
}
