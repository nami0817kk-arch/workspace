import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fairmatch.dart';
import 'fighter.dart';
import 'gym.dart';
import 'gymplus.dart';
import 'rivalgyms.dart';
import 'game.dart';
import 'lang.dart';
import 'life.dart';
import 'persona.dart';
import 'promo.dart';
import 'rookie.dart';
import 'stats.dart';
import 'world.dart';

/// ④ア プロモーター5社（架空）
enum Promoter {
  majorTv('東都プロモーション', 'Toto Promotions', '大手・テレビ局と組む。王座戦が多く報酬が高いが、相手選びに口を出す', 'Major, TV-backed. Title fights and big purses, but they pick opponents', 1.2),
  majorIntl('パシフィック・ボクシング', 'Pacific Boxing', '大手・海外とつながる。世界戦に強い', 'Major with overseas ties. Strong for world title fights', 1.25),
  mid('城南ボクシング企画', 'Jonan Boxing', '中堅。ランキング戦が多く融通が利く', 'Mid-sized. Plenty of ranked bouts and flexible', 1.0),
  local('下町興行', 'Shitamachi Shows', '地方の小さな興行。若手・地元向けで報酬は安い', 'Small local shows. For prospects and home crowds; low purses', 0.85),
  rival('黒崎プロモーション', 'Kurosaki Promotions', '宿敵のジムの系列。因縁の試合を組みたがる', 'Run by your rival gym. Loves a grudge match', 1.0);

  const Promoter(this.ja, this.en, this.descJa, this.descEn, this.purseK);
  final String ja, en, descJa, descEn;
  final double purseK;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
  bool get major => this == majorTv || this == majorIntl;
}

/// 世界4団体の格（報酬の大きさ）
const orgPrestige = [1.15, 1.0, 0.9, 1.05];

/// 決めること（試合直前の変更・会見・公開練習・上の階級の王座）
class Decision {
  Decision(this.kind, this.fid, this.week, [Map<String, dynamic>? data]) : data = data ?? {};
  final String kind; // inj / miss / shift / press / open / up
  final int fid, week; // 選手・試合の週
  final Map<String, dynamic> data;
  /// 画面のカードの目印・決めたときに片付ける1件を見分ける（壊れた設備は設備ごと）
  String get id => '$kind|$fid|$week|${data['f'] ?? ''}';
  Map<String, dynamic> toJson() => {'k': kind, 'f': fid, 'w': week, 'd': data};
  factory Decision.fromJson(Map j) => Decision('${j['k']}', (j['f'] as num).toInt(), (j['w'] as num).toInt(), Map<String, dynamic>.from((j['d'] as Map?) ?? {}));

  List<(String, String)> get choices => switch (kind) {
        'inj' => [('代役を受ける', 'Take the replacement'), ('流す', 'Call it off')],
        'miss' => [('そのまま戦う', 'Fight anyway'), ('流す', 'Call it off')],
        'shift' => [('受け入れる', 'Accept the new date'), ('断って流す', 'Refuse and call it off')],
        'press' => [('堂々と', 'Calm and confident'), ('挑発する', 'Trash talk'), ('謙虚に', 'Humble'), ('会長が前に出る', 'You do the talking')],
        'open' => [('見せる', 'Open it to the press'), ('隠す', 'Keep it closed')],
        'up' => [('上の階級へ移る', 'Move up with the belt'), ('今の階級に残る（返上）', 'Stay and vacate it')],
        'fix' => [('修理する（2〜3割・1〜2週）', 'Repair (20–30%, 1–2 wk)'), ('新しくする（満額）', 'Replace it (full price)'), ('我慢する', 'Live with it')],
        _ => [],
      };
}

extension OfferX on Offer {
  Promoter get promoter => Promoter.values[((ox['pm'] as num?) ?? (title != null ? 0 : 2)).toInt()];
  bool get tv => ox['tv'] == 1;
  int get hype => ((ox['hy'] as num?) ?? 0).toInt();
  set hype(int v) => ox['hy'] = v.clamp(0, 100);
}

extension MatchMaking on Game {
  // ---------- ④ア プロモーター ----------
  List<double> get proRel {
    final l = (x['prm'] as List?) ?? [25, 15, 30, 40, 10];
    return [for (final v in l) (v as num).toDouble()];
  }

  void proAdd(Promoter p, double v) {
    final l = proRel;
    l[p.index] = (l[p.index] + v).clamp(0, 100);
    x['prm'] = l;
  }

  /// 専属契約（大手と1年）
  Promoter? get exclusive {
    final m = x['pex'] as Map?;
    if (m == null || ((m['u'] as num).toInt()) < week) return null;
    return Promoter.values[(m['p'] as num).toInt()];
  }

  int get exclusiveLeft => exclusive == null ? 0 : ((x['pex'] as Map)['u'] as num).toInt() - week;
  bool canSign(Promoter p) => p.major && proRel[p.index] >= 60 && exclusive == null;

  bool signExclusive(Promoter p) {
    if (!canSign(p)) return false;
    x['pex'] = {'p': p.index, 'u': week + 52};
    note('${p.ja}と専属契約を結んだ（1年）。話とテレビの枠が増えるが、ほかからは話が来ない', 'Signed a one-year exclusive with ${p.en}. More offers and TV, but nothing from anyone else', good: true);
    return true;
  }

  /// 話の来やすさ（付き合いが深いほど・専属なら多い）
  double get offerRate {
    final r = proRel;
    final avg = r.reduce((a, b) => a + b) / r.length;
    return (1 + (avg - 30) / 200) * (exclusive != null ? 1.25 : 1);
  }

  /// 届いた話にプロモーター・テレビの枠・前評判を付ける
  void tagOffer(Fighter f, Offer o) {
    Promoter p;
    if (o.opp.rival >= 0) {
      p = Promoter.rival;
    } else if (o.title != null) {
      p = o.title!.world ? (rng.chance(0.6) ? Promoter.majorIntl : Promoter.majorTv) : (rng.chance(0.6) ? Promoter.majorTv : Promoter.mid);
    } else if (npcById(f.cls, o.opp.id) != null) {
      p = rng.chance(0.65) ? Promoter.mid : Promoter.majorTv;
    } else {
      p = rng.chance(0.6) ? Promoter.local : Promoter.mid;
    }
    final ex = exclusive;
    if (ex != null && !o.mandatory && !o.mandChal && p != Promoter.rival) p = ex;
    o.ox['pm'] = p.index;
    final rel = proRel[p.index];
    var k = p.purseK * (1 + (rel - 30) / 500) * (ex == p ? 1.1 : 1);
    if (o.title != null && o.title!.world) k *= orgPrestige[o.title!.org];
    if ((p == Promoter.majorTv && rel >= 50 && (o.title != null || npcById(f.cls, o.opp.id) != null)) || (ex == p && o.title != null)) {
      o.ox['tv'] = 1;
      k *= 1.15;
    }
    o.purse = (o.purse * k).round();
    o.hype = (staffSkill(Staff.pr) / 10 + f.fans * 0.5 + (o.opp.rival >= 0 ? 20 : 0) + (o.tv ? 15 : 0) + (o.title != null ? 15 : 0)).round();
  }

  void onAccept(Offer o) {
    proAdd(o.promoter, 3 * (1 + 0.3 * policyK(Policy.promo)));
  }

  void onDecline(Offer o) {
    proAdd(o.promoter, o.promoter == Promoter.majorTv && exclusive == Promoter.majorTv ? -6 : -2);
  }

  // ---------- ④イ 交渉 ----------
  /// 話が流れる見込み
  double askRisk(Offer o, Ask a) {
    if (a.count == 0) return 0;
    final f = fighter(o.fighterId);
    final up = f == null ? 0.0 : (o.opp.rating - f.overall).clamp(-2.0, 3.0);
    var w = [0.0, 0.06, 0.12, 0.22][a.purseUp] + (a.home ? 0.1 : 0) + (a.neutral ? 0.05 : 0) + (a.earlier ? 0.08 : 0) + (a.later ? 0.06 : 0) + (a.judges ? 0.07 : 0) + (a.rematch ? 0.08 : 0) + (a.tvSlot ? 0.08 : 0);
    if (o.title != null) w *= 1.3; // 王座戦は重い
    if (o.mandatory || o.mandChal) w *= 1.6; // 指名試合は入札で余地が小さい
    final rel = proRel[o.promoter.index];
    return (0.04 + w + up * 0.04 - gym.reputation / 600 - (bg == Background.salesman ? 0.08 : 0) - rel / 400 - managerSkill / 400 - (o.title != null && staffKnack(Staff.mgr, 'title') ? 0.05 : 0)).clamp(0.03, 0.9);
  }

  /// 交渉の結果：0 流れた・1 通った・2 逆提案（報酬だけ+10%なら受ける）
  int haggle(Offer o, Ask a) {
    if (!offers.contains(o) || o.negotiated || a.count == 0) return 0;
    o.negotiated = true;
    final risk = askRisk(o, a);
    final roll = rng.next();
    if (roll < risk) {
      if (roll > risk * 0.45 && a.count >= 1) {
        o.ox['ctr'] = a.toJson();
        note('${o.opp.fullName}の陣営から逆提案：報酬+10%だけなら受ける', '${o.opp.fullName}\'s camp counters: only +10% on the purse', good: false);
        return 2;
      }
      offers.remove(o);
      proAdd(o.promoter, -1);
      note('${o.opp.fullName}の陣営は条件をのまず、話は流れた', '${o.opp.fullName}\'s camp walked away from the deal', bad: true);
      return 0;
    }
    _applyAsk(o, a);
    note('${o.opp.fullName}の陣営が条件をのんだ', '${o.opp.fullName}\'s camp agreed to your terms', good: true);
    return 1;
  }

  void _applyAsk(Offer o, Ask a) {
    o.purse = (o.purse * [1.0, 1.1, 1.25, 1.5][a.purseUp]).round();
    if ((a.home || a.neutral) && o.away) {
      o.away = false;
      o.purse = (o.purse / 1.3).round();
    }
    if (a.neutral) o.ox['nv'] = 1;
    if (a.earlier) o.week = math.max(week + 3, o.week - 2);
    if (a.later) o.week += 3;
    if (a.judges) o.ox['nj'] = 1;
    if (a.rematch) o.rematch = true;
    if (a.tvSlot) {
      o.ox['tv'] = 1;
      o.hype = o.hype + 15;
    }
  }

  /// 逆提案を受ける
  void takeCounter(Offer o) {
    if (o.ox.remove('ctr') == null) return;
    o.purse = (o.purse * 1.1).round();
  }

  /// 1回だけ押す：通れば最初の条件、だめなら流れる
  bool pushCounter(Offer o) {
    final m = o.ox.remove('ctr');
    if (m == null) return false;
    if (rng.chance(0.45)) {
      _applyAsk(o, Ask.fromJson(Map<String, dynamic>.from(m as Map)));
      note('押し切った。${o.opp.fullName}の陣営が最初の条件をのんだ', 'You held firm and ${o.opp.fullName}\'s camp gave in', good: true);
      return true;
    }
    offers.remove(o);
    proAdd(o.promoter, -2);
    note('押しすぎた。${o.opp.fullName}の陣営は席を立った', 'You pushed too hard. ${o.opp.fullName}\'s camp walked', bad: true);
    return false;
  }

  // ---------- ⑥オ マネージャーの腕（交渉に効く） ----------
  double get managerSkill => ((x['stf'] as Map?)?['mgr'] as Map?)?['s'] == null ? 0 : (((x['stf'] as Map)['mgr'] as Map)['s'] as num).toDouble();

  // ---------- 決めること ----------
  List<Decision> get decisions => [for (final j in ((x['dc'] as List?) ?? [])) Decision.fromJson(j as Map)];
  set decisions(List<Decision> l) => x['dc'] = [for (final d in l) d.toJson()];

  Offer? fixtureOf(Decision d) => fixtures.where((o) => o.fighterId == d.fid && o.week == d.week).firstOrNull;

  void _addDecision(Decision d) => decisions = [...decisions, d];

  /// 決める
  void decide(Decision d, int choice) {
    // 押した1件だけを片付ける（同じ週に設備が2つ壊れても、もう1つは残す）
    // 壊れた設備：決まればカードが片付く。直す（新しくする）お金が足りなければカードを残す
    if (d.kind == 'fix') {
      fixFacility(Facility.values[(d.data['f'] as num).toInt()], choice);
      return;
    }
    final at = decisions.indexWhere((e) => e.id == d.id);
    if (at >= 0) decisions = [...decisions]..removeAt(at);
    final o = fixtureOf(d);
    final f = fighter(d.fid);
    if (f == null) return;
    switch (d.kind) {
      case 'inj':
        if (o == null) return;
        if (choice == 0) {
          final sub = Npc.fromJson(Map<String, dynamic>.from(d.data['sub'] as Map));
          fixtures.remove(o);
          fixtures.add(Offer(fighterId: o.fighterId, opp: sub, rounds: o.rounds, purse: o.purse, week: o.week, expires: o.expires, title: o.title, defense: o.defense, fromJa: '${o.fromJa}（代役）', fromEn: '${o.fromEn} (late sub)', weak: o.weak)
            ..ox = {...o.ox, 'sub': 1}
            ..show = o.show
            ..away = o.away);
          note('代役の${sub.fullName}との試合に切り替えた', 'Switched to the late replacement, ${sub.fullName}');
        } else {
          _callOff(o);
        }
      case 'miss':
        if (o == null) return;
        if (choice == 0) {
          o.ox['om'] = 1;
          o.purse = (o.purse * 1.2).round();
          note('${o.opp.fullName}は計量に失敗。報酬の2割がこちらへ。王座はこちらが勝った時だけ懸かる', '${o.opp.fullName} missed weight. You take 20% of his purse; the title is only on the line for your man', good: true);
        } else {
          _callOff(o);
        }
      case 'shift':
        if (o == null) return;
        if (choice == 0) {
          o.week += ((d.data['n'] as num?) ?? 2).toInt();
          o.ox['shf'] = 1;
          note('試合の日程が${d.data['n']}週ずれた。仕上げも組み直し', 'The fight moved ${d.data['n']} weeks. Time to rework the build-up');
        } else {
          _callOff(o);
        }
      case 'press':
        if (o == null) return;
        o.ox['pc'] = choice;
        o.hype = o.hype + const [5, 20, 3, 8][choice];
        if (choice == 2) f.fans = math.min(100, f.fans + 1);
        note(const ['会見では堂々と話した', '会見で相手を挑発した。会場が沸いた', '会見では謙虚に語った', '会見は会長が前に出て話した'][choice],
            const ['Calm and confident at the press conference', 'Trash talk at the presser. The room loved it', 'Humble words at the press conference', 'You did the talking at the presser'][choice]);
      case 'open':
        if (o == null) return;
        o.ox['ow'] = choice == 0 ? 1 : 0;
        if (choice == 0) o.hype = o.hype + 10;
      case 'up':
        final up = (d.data['c'] as num).toInt();
        final b = Belt.read(d.data['b']);
        if (choice == 0 && changeClass(f, up)) {
          worldOf(up).champs[b] = -f.id; // 階級を変えると王座は空くので、持ち直す
          note('${f.shortName}は${weightClasses[up].ja}へ。${b.ja}王者として上の階級で戦う', '${f.shortName} moves up to ${weightClasses[up].en} as ${b.en} champion', good: true);
        } else {
          worldOf(up).vacate(b);
          note('${f.shortName}は今の階級に残る。上の階級の${b.ja}王座は返上した', '${f.shortName} stays put and vacates the ${b.en} belt up a division');
        }
    }
  }

  void _callOff(Offer o) {
    fixtures.remove(o);
    proAdd(o.promoter, -8);
    note('${o.opp.fullName}との試合を流した。報酬は無し', 'Called off the fight with ${o.opp.fullName}. No purse', bad: true);
  }

  // ---------- 毎週 ----------
  void bookingWeek(void Function(String, String, {bool good, bool bad}) add) {
    // 専属契約の終わり
    final m = x['pex'] as Map?;
    if (m != null && ((m['u'] as num).toInt()) == week) {
      add('${Promoter.values[(m['p'] as num).toInt()].ja}との専属契約が終わった。続けるならジムの「人」から', 'Your exclusive deal has ended. Renew it from the People tab', good: false);
    }
    // 期限の過ぎた決めごと：決めなければ、会見は堂々と・ほかは受ける
    for (final d in [...decisions]) {
      if (d.kind == 'fix') continue; // 壊れた設備は勝手に払わない（放っておけば我慢する）
      if (d.week <= week + (d.kind == 'up' ? -6 : 0)) decide(d, 0);
    }
    for (final o in [...fixtures]) {
      final f = fighter(o.fighterId);
      if (f == null || o.show != 0) continue;
      final left = o.week - week;
      final big = o.title != null || o.event != 0 || o.tv || o.opp.rival >= 0;
      // ④ウ 試合直前の相手の変更（1試合に1割ほど。王座戦は起きにくい）
      if (o.ox['lc'] == null && left >= 1 && left <= 6) {
        final k = o.title != null ? 0.3 : 1.0;
        if (left <= 4 && rng.chance(0.012 * k)) {
          final sub = Npc.make(rng, nextId++, f.cls, rng.chance(0.8) ? 'jp' : 'as', (o.opp.rating + rng.gauss() * 1.2).clamp(2.5, 17.0), journeyman: true)..pts = null;
          o.ox['lc'] = 1;
          _addDecision(Decision('inj', f.id, o.week, {'sub': sub.toJson()}));
          add('${o.opp.fullName}が怪我。代役の${sub.fullName}を受けるか決める', '${o.opp.fullName} is hurt. Decide on the replacement, ${sub.fullName}', bad: true);
        } else if (left == 1 && rng.chance(0.03 * k)) {
          o.ox['lc'] = 1;
          _addDecision(Decision('miss', f.id, o.week));
          add('${o.opp.fullName}が計量に失敗しそうだ', '${o.opp.fullName} is struggling to make weight', bad: true);
        } else if (left >= 2 && rng.chance(0.006 * k)) {
          o.ox['lc'] = 1;
          final n = rng.range(2, 3);
          _addDecision(Decision('shift', f.id, o.week, {'n': n}));
          add('興行の都合で、${f.shortName}の試合が$n週ずれると言ってきた', 'The promoter wants to move ${f.shortName}\'s fight back $n weeks', bad: true);
        }
      }
      // ④オ 大きな試合の2〜4週前に会見、1〜2週前に公開練習
      if (big && left == 3 && o.ox['pc'] == null && !decisions.any((d) => d.kind == 'press' && d.fid == f.id)) {
        _addDecision(Decision('press', f.id, o.week));
        if (rng.chance(0.3)) {
          o.ox['opv'] = 1; // 相手から挑発された
          add('${o.opp.fullName}が会見を前に${f.shortName}を挑発してきた', '${o.opp.fullName} took a shot at ${f.shortName} ahead of the presser', bad: true);
        }
      }
      if (big && left == 1 && o.ox['ow'] == null && !decisions.any((d) => d.kind == 'open' && d.fid == f.id)) _addDecision(Decision('open', f.id, o.week));
    }
    // ④エ 上の階級からの指名・休養王者・暫定王座・統一王者
    for (final f in [...fighters]) {
      if (!f.licensed || booked(f) || f.sidelined || offers.any((o) => o.fighterId == f.id)) continue;
      final champ = beltsOf(f).isNotEmpty;
      if ((champ || f.fans >= 40 || f.streak >= 4) && rng.chance(champ ? 0.012 : 0.006)) _upperNomination(f, add);
    }
    for (final f in fighters) {
      // 怪我が長い王者は休養王者に。暫定王座の決定戦が行われ、治ったら暫定王者との統一戦
      if (beltsOf(f).isNotEmpty && f.injured && f.injuryWeeks >= 12 && f.x['rest'] != 1) {
        startRest(f, beltsOf(f).reduce((a, b) => a.tier.index >= b.tier.index ? a : b));
        add('${f.shortName}は休養王者になった。その間に暫定王座の決定戦が行われる', '${f.shortName} has been made champion-in-recess while an interim title is contested');
      }
      restWeek(f, add);
      // 名前のある世界王者の長期離脱 → こちらが上位なら暫定王座の決定戦
      if (rng.chance(0.002)) {
        for (final b in Belt.of(Tier.world)) {
          final ch = worldOf(f.cls).champs[b] ?? 0;
          if (ch <= 0 || orgRank(f, b) > 2 || booked(f) || offers.any((o) => o.fighterId == f.id)) continue;
          final r = ranking(f.cls, Tier.world).whereType<Npc>().toList();
          if (r.isEmpty) continue;
          offers.add(Offer(fighterId: f.id, opp: r.first, rounds: 12, purse: (purseFor(0, title: b) * 0.7).round(), week: week + 12, expires: week + 2, fromJa: '${b.ja}暫定王座決定戦（王者が長期離脱）', fromEn: '${b.en} interim title fight (champion sidelined)', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
            ..ox = {'pm': Promoter.majorIntl.index, 'itm': b.key});
          add('${f.shortName}に${b.ja}の暫定王座決定戦の話が来た', '${f.shortName} is offered a shot at the ${b.en} interim title', good: true);
          break;
        }
      }
      // 暫定王者：しばらくして正規王者との統一戦
      final itm = f.x['itm'];
      if (itm != null && f.x['itmW'] != null && week >= (f.x['itmW'] as num).toInt() && !booked(f) && !offers.any((o) => o.fighterId == f.id)) {
        final b = Belt.read(itm);
        f.x.remove('itmW');
        final ch = worldOf(f.cls).champs[b] ?? 0;
        final champ = ch > 0 ? npcById(f.cls, ch) : null;
        if (champ != null) {
          offers.add(Offer(fighterId: f.id, opp: champ, rounds: 12, purse: purseFor(0, title: b), week: week + 12, expires: week + 3, title: b, fromJa: '正規王者との統一戦（暫定王者として）', fromEn: 'Unification with the full champion (as interim champ)', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
            ..ox = {'pm': Promoter.majorIntl.index});
          add('${f.shortName}に、正規王者${champ.fullName}との統一戦の話が来た', '${f.shortName} gets the unification with full champion ${champ.fullName}', good: true);
        }
      }
    }
    yearEnd(add); // ジムの順位と年間表彰（計画の振り返りより先に）
    yearPlanWeek(add);
    rivalWeek(add);
    destinedWeek(add);
    heirWeek(add);
    facilityWeek(add);
    traineeWeek(add);
    staffWeek();
  }

  /// 上の階級（1〜2つ上）の選手・王者の陣営から指名
  void _upperNomination(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    final k = rng.chance(0.7) ? 1 : 2;
    final up = f.cls + k;
    if (up >= weightClasses.length) return;
    final w = worldOf(up);
    Belt? belt;
    Npc? opp;
    // 上の階級の王者（自分と同じ段）から、ときどき王座を懸けて
    final tiers = [for (final b in beltsOf(f)) b.tier];
    if (tiers.isNotEmpty && rng.chance(0.3)) {
      final t = tiers.reduce((a, b) => a.index >= b.index ? a : b);
      final open = [for (final b in Belt.of(t)) if ((w.champs[b] ?? 0) > 0) b];
      if (open.isNotEmpty) {
        belt = rng.pick(open);
        opp = npcById(up, w.champs[belt]!);
      }
    }
    if (opp == null) {
      if (tiers.isNotEmpty) return; // 王者は王座の懸からない試合をしない
      final r = w.ranked[Tier.japan]!.where((n) => !w.isChamp(n.id) && (n.rating - f.overall).abs() < 1.5).toList();
      if (r.isEmpty) return;
      opp = rng.pick(r);
    }
    final o = Offer(fighterId: f.id, opp: opp!, rounds: belt?.titleRounds ?? 10, purse: (purseFor(10, ranked: true, reputation: gym.reputation) * (belt != null ? 3.0 : 1.6)).round(), week: week + 12, expires: week + 2,
        fromJa: belt != null ? '${weightClasses[up].ja}の${belt.ja}王者の陣営から指名' : '${weightClasses[up].ja}の陣営から指名（上の体重で）',
        fromEn: belt != null ? 'Called out by the ${weightClasses[up].en} ${belt.en} champion' : 'Called out from ${weightClasses[up].en} (at the heavier weight)',
        weak: Weak.values[rng.range(0, Weak.values.length - 1)])
      ..ox = {'up': up, if (belt != null) 'ub': belt.key, 'pm': Promoter.majorTv.index};
    offers.add(o);
    add('${f.shortName}に${weightClasses[up].ja}から指名が来た${belt != null ? '（${belt.ja}王座が懸かる）' : ''}', '${f.shortName} has been called out from ${weightClasses[up].en}${belt != null ? ' (${belt.en} title on the line)' : ''}', good: true);
  }

  // ---------- ④エ 団体ごとの世界ランキング ----------
  double _orgNoise(int id, Belt b) => (((id * 2654435761 + b.org * 40503) & 0xffff) / 0xffff - 0.5) * 0.7;

  /// その団体での世界ランキング（王者を除く、1から。入っていなければ99）
  int orgRank(Fighter f, Belt b) {
    if (rankOf(f, Tier.world) == null) return 99;
    final w = worldOf(f.cls);
    final me = f.pts + _orgNoise(-f.id, b);
    var n = 1;
    for (final o in w.ranked[Tier.world]!) {
      if (w.isChamp(o.id)) continue;
      if (o.points + _orgNoise(o.id, b) > me) n++;
    }
    return n > 15 ? 99 : n;
  }

  String orgRanksLine(Fighter f) => [
        for (final b in Belt.of(Tier.world))
          if (orgRank(f, b) < 99) tr('${b.ja} ${orgRank(f, b)}位', '${b.en} #${orgRank(f, b)}')
      ].join(tr('・', ' · '));

  // ---------- ④エ 返上・統一戦の申し込み ----------
  /// 王座を返上する（0 上の王座を狙う・1 階級を上げる・2 怪我・休養＝休養王者）
  void vacateBelt(Fighter f, Belt b, int reason) {
    if (!beltsOf(f).contains(b)) return;
    if (reason == 2) {
      if (!f.injured) return; // 休養王者になれるのは怪我の選手だけ
      startRest(f, b);
      note('${f.shortName}は休養王者になった。その間に暫定王座の決定戦が行われ、戻れば暫定王者と統一戦', '${f.shortName} is now champion-in-recess. An interim title will be contested; he unifies with the interim champ when back');
      return;
    }
    if (reason == 1 && !canMoveUpClass(f)) return; // 階級を上げられないなら、返上もしない
    // 決まっていた防衛戦の予定と話を片付ける（階級を上げるなら、持っている王座すべて）
    for (final x in reason == 1 ? beltsOf(f) : [b]) {
      dropTitleBookings(f, x, reason == 1 ? 'move' : 'vacate');
    }
    final w = worldOf(f.cls);
    w.champs[b] = 0; // 空位（決定戦が行われる）
    lifeLog(f, '${b.ja}王座を返上した', 'Vacated the ${b.en} title');
    if (reason == 0 && b.tier != Tier.world) {
      final next = Tier.values[b.tier.index + 1];
      f.pts = math.max(f.pts, tierFloor(next) + 0.3);
      raiseStage(f, next); // 上を狙って返上したら、下の段には戻らない
      note('${f.shortName}は${b.ja}王座を返上し、${next.ja}を狙う', '${f.shortName} vacates the ${b.en} belt to chase ${next.en}', good: true);
    } else if (reason == 1) {
      final p = f.pts;
      if (changeClass(f, f.cls + 1)) f.pts = math.max(f.pts, p * 0.85);
    } else {
      note('${f.shortName}は${b.ja}王座を返上した', '${f.shortName} vacated the ${b.en} title');
    }
    // 空位決定戦：同じ階級のジムの選手が上位なら話が来る。いなければ上位どうしで決まる
    fillVacancy(w, b, not: f);
  }

  /// 統一戦をこちらから申し込む（団体の許可が要る。指名試合が近いと組めない）
  (bool, String, String) askUnify(Fighter f, Belt b) {
    if (!beltsOf(f).any((x) => x.world) || beltsOf(f).contains(b)) return (false, '世界王者だけが申し込める', 'Only a world champion can ask');
    final ch = worldOf(f.cls).champs[b] ?? 0;
    final champ = ch > 0 ? npcById(f.cls, ch) : null;
    if (champ == null) return (false, 'その団体は王者がいない', 'That belt is vacant');
    if (week - f.lastMandatory > 55) return (false, '指名試合が近いので、団体の許可が出ない', 'Your mandatory is due — the sanctioning body says no');
    if (((f.x['uask'] as num?) ?? -99) + 8 > week) return (false, '先日断られたばかり。時期を変えて', 'They just said no. Try again later');
    f.x['uask'] = week;
    final ok = rng.chance((0.35 + proRel[Promoter.majorIntl.index] / 300 + f.fans / 300 + managerSkill / 500 + (staffKnack(Staff.mgr, 'title') ? 0.08 : 0)).clamp(0.1, 0.85));
    if (!ok) return (false, '${champ.fullName}の陣営に断られた', '${champ.fullName}\'s camp turned it down');
    offers.add(Offer(fighterId: f.id, opp: champ, rounds: 12, purse: (purseFor(0, title: b) * 1.3).round(), week: week + 14, expires: week + 3, title: b, fromJa: '${b.ja}王者との統一戦（申し込み）', fromEn: 'Unification with the ${b.en} champion (your request)', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
      ..ox = {'pm': Promoter.majorIntl.index, 'tv': 1, 'hy': 60});
    return (true, '${champ.fullName}の陣営が受けた。統一戦の話が届いた', '${champ.fullName}\'s camp accepted. The unification offer is in');
  }

  /// 統一王者の指名試合が重なったとき、その団体に延期を頼めるか（1つの指名試合に1度だけ）
  bool canAskDelay(Offer o) {
    final f = fighter(o.fighterId);
    return f != null && offers.contains(o) && o.defense && o.mandatory && o.title != null && o.title!.world && o.ox['dl'] == null && beltsOf(f).where((b) => b.world).length >= 2;
  }

  /// 延期が通る見込み：格（持っている世界王座・防衛の回数・人気）とプロモーターの付き合い・マネージャー
  double delayChance(Offer o) {
    final f = fighter(o.fighterId)!;
    final belts = beltsOf(f).where((b) => b.world).length;
    return (0.12 + (belts - 2) * 0.1 + math.min(6, f.defenses) * 0.03 + f.fans / 400 + proRel[o.promoter.index] / 300 + managerSkill / 500 + (staffKnack(Staff.mgr, 'title') ? 0.08 : 0)).clamp(0.1, 0.8);
  }

  /// 延期を頼む。通れば話は消え、その団体の指名試合は半年ほど後にもう一度来る（警告は付かない）。
  /// 通らなければ話は残る（受ける・断る・返上は今までどおり）。結果には揺れがある
  bool askDelay(Offer o) {
    if (!canAskDelay(o)) return false;
    final f = fighter(o.fighterId)!;
    final ok = rng.chance(delayChance(o));
    o.ox['dl'] = ok ? 1 : 0;
    if (!ok) {
      proAdd(o.promoter, -1);
      note('${o.title!.ja}は延期を認めなかった。指名試合を受けるか、断るか、王座を返上するか', 'The ${o.title!.en} body refused to postpone. Take the mandatory, decline it, or vacate', bad: true);
      return false;
    }
    offers.remove(o);
    f.lastMandatory = week - 70 + 26; // 半年ほど後に、同じ団体から
    f.x['mdb'] = o.title!.key;
    note('${o.title!.ja}が指名試合の延期を認めた。半年ほど後に、もう一度指名される', 'The ${o.title!.en} body agreed to postpone the mandatory. It will come back in about six months', good: true);
    return true;
  }

  // ---------- 試合の後 ----------
  void matchAfter(Fighter f, Offer o, Bout b, int res) {
    if (res == 1) proAdd(o.promoter, 2);
    if (o.hype >= 60) proAdd(o.promoter, 1);
    // 前評判：勝てば人気が大きく、負けると下がりも少し大きい
    f.fans = (f.fans + (res == 1 ? o.hype / 20 * (1 + 0.1 * policyK(Policy.promo)) + staffSkill(Staff.pr) / 200 : res == -1 ? -o.hype / 40 : 0)).clamp(0, 100);
    // 空位決定戦に負けたら、相手が王者
    if (o.ox['vac'] == 1 && res != 1 && o.title != null) {
      worldOf(f.cls).champs[o.title!] = o.opp.id;
      if (npcById(f.cls, o.opp.id) == null) worldOf(f.cls).vacate(o.title!);
    }
    // 暫定王座
    final itm = o.ox['itm'];
    if (itm != null && res == 1) {
      f.x['itm'] = itm;
      f.x['itmW'] = week + rng.range(12, 20);
      note('${f.shortName}が${Belt.read(itm).ja}暫定王者になった！', '${f.shortName} is the ${Belt.read(itm).en} interim champion!', good: true);
      lifeLog(f, '${Belt.read(itm).ja}暫定王座を獲得', 'Won the ${Belt.read(itm).en} interim title', big: true);
    }
    if (o.title != null && f.x['itm'] == o.title!.key) f.x.remove('itm');
    // 上の階級からの指名：勝てば点と、王座が懸かっていれば移るかを選ぶ
    final up = (o.ox['up'] as num?)?.toInt();
    if (up != null && res == 1) {
      f.pts += 0.3;
      final ub = o.ox['ub'] == null ? null : Belt.read(o.ox['ub']);
      if (ub != null) {
        worldOf(up).champs[ub] = -f.id;
        f.belts = {...f.belts, ub.key}.toList(); // 取った王座として残す（段も上がる）
        raiseStage(f, ub.tier);
        if (ub.world) f.x['wc'] = {...(((f.x['wc'] as List?) ?? []).cast<num>().map((e) => e.toInt())), up}.toList();
        _addDecision(Decision('up', f.id, week + 6, {'c': up, 'b': ub.key}));
        note('${f.shortName}が上の階級で${ub.ja}王座を取った！移るか残るかを決める', '${f.shortName} won the ${ub.en} title a division up! Decide whether to move', good: true);
        lifeLog(f, '${weightClasses[up].ja}で${ub.ja}王座を獲得', 'Won the ${weightClasses[up].en} ${ub.en} title', big: true);
      }
    }
    // 4団体統一
    if (res == 1 && beltsOf(f).where((x) => x.world).length >= 4 && f.x['und'] != 1) {
      f.x['und'] = 1;
      f.fans = math.min(100, f.fans + 20);
      gym.reputation = math.min(100, gym.reputation + 5);
      f.honors.add('4団体統一|Undisputed');
      note('${f.fullName}、4団体統一！ボクシングの歴史に名を刻んだ', '${f.fullName} is the undisputed champion! A place in history', good: true);
      lifeLog(f, '世界4団体を統一した', 'Became undisputed world champion', big: true);
    }
  }

  // ---------- ④カ 年間の計画（1月始まり） ----------
  static const planJanuary = 38; // 大晦日の翌週

  Map<String, dynamic>? planOf(Fighter f) => f.x['yp'] == null ? null : Map<String, dynamic>.from(f.x['yp'] as Map);

  void yearPlanWeek(void Function(String, String, {bool good, bool bad}) add) {
    if (yearWeek != planJanuary) {
      // 半年たって試合数が足りない
      if (yearWeek == (planJanuary + 26) % 52) {
        for (final f in fighters) {
          final p = planOf(f);
          if (p != null && f.wins + f.losses + f.draws - (p['f0'] as num) < (p['n'] as num) / 2 - 0.5) add('${f.shortName}は今年の計画より試合が少ない', '${f.shortName} is behind on fights for the year', bad: true);
        }
      }
      return;
    }
    for (final f in fighters) {
      // 年末の振り返り
      final p = planOf(f);
      if (p != null) {
        final fights = f.wins + f.losses + f.draws - (p['f0'] as num).toInt();
        final wins = f.wins - (p['w0'] as num).toInt();
        final hit = fights >= (p['n'] as num).toInt();
        final t = trainerOf(f);
        add('${f.shortName}の1年：$fights試合$wins勝（計画は${p['n']}試合）。${t == null ? '会長の見立て' : 'トレーナー${t.name.familyJa}'}「${hit ? 'いい1年でした' : '来年はもっと試合を組みたい'}」',
            '${f.shortName}\'s year: $fights fights, $wins wins (plan: ${p['n']}). ${t == null ? 'Your take' : 'Coach ${t.name.familyEn}'}: "${hit ? 'A good year' : 'We need more fights next year'}"',
            good: hit, bad: !hit);
        lifeLog(f, '1年の振り返り：$fights試合$wins勝', 'Year in review: $fights fights, $wins wins');
        f.motivation = (f.motivation + (hit ? 3 : -2)).clamp(0, 100);
      }
      if (!f.licensed) continue;
      // 新しい計画：試合の数・到達点・育てる所（トレーナーの案）
      final champ = beltsOf(f).isNotEmpty;
      final n = champ ? 3 : 4;
      final aim = champ
          ? (beltsOf(f).any((b) => b.world) ? 'defend' : 'up')
          : rankOf(f, Tier.japan) == null
              ? 'jp'
              : 'title';
      final weak = StatGroup.values.reduce((a, b) => _grpAvg(f, a) <= _grpAvg(f, b) ? a : b);
      f.x['yp'] = {'n': n, 'a': aim, 'g': weak.index, 'f0': f.wins + f.losses + f.draws, 'w0': f.wins};
      if (f.delegated) f.plan = _planFor(weak);
    }
    add('新しい年。選手ごとの今年の計画を立てた（選手の画面で直せる）', 'A new year. Each fighter has a plan for the year (adjust it on his page)', good: true);
  }

  double _grpAvg(Fighter f, StatGroup g) {
    final l = Stat.values.where((s) => s.group == g).toList();
    return l.map(f.value).reduce((a, b) => a + b) / l.length;
  }

  TrainPlan _planFor(StatGroup g) => switch (g) { StatGroup.attack => TrainPlan.attack, StatGroup.defense => TrainPlan.defense, StatGroup.body => TrainPlan.body, _ => TrainPlan.balance };

  void setPlanFights(Fighter f, int n) {
    final p = planOf(f);
    if (p == null) return;
    p['n'] = n.clamp(1, 6);
    f.x['yp'] = p;
  }

  void setPlanFocus(Fighter f, StatGroup g) {
    final p = planOf(f);
    if (p == null) return;
    p['g'] = g.index;
    f.x['yp'] = p;
    if (f.delegated) f.plan = _planFor(g);
  }

  String planLine(Fighter f) {
    final p = planOf(f);
    if (p == null) return '';
    final done = f.wins + f.losses + f.draws - (p['f0'] as num).toInt();
    final aim = switch (p['a']) { 'jp' => tr('日本ランキング入り', 'Crack the Japan rankings'), 'title' => tr('王座挑戦', 'Get a title shot'), 'up' => tr('上の王座へ', 'Move up a level'), _ => tr('防衛を重ねる', 'Keep defending') };
    final g = StatGroup.values[(p['g'] as num).toInt()];
    return tr('今年：試合${p['n']}つ（済み$done）・到達点 $aim・育てる所 ${g.ja}', 'This year: ${p['n']} fights ($done done) · target: $aim · focus: ${g.en}');
  }
}
