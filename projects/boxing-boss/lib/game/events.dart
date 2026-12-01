import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'match.dart';
import 'persona.dart';
import 'rookie.dart';
import 'stats.dart';
import 'world.dart';

/// 大会とイベント（`Offer.event` の番号）
class Ev {
  static const eliminator = 1; // 最強挑戦者決定戦
  static const aClass = 2; // A級トーナメント
  static const newYear = 3; // 年末の大きな興行
  static const tripBase = 4; // 海外遠征（4 アメリカ・5 メキシコ・6 フィリピン）
  static const farewell = 9; // 引退試合（花道）
  static bool isTrip(int e) => e >= tripBase && e < tripBase + 3;

  static String name(int e) => switch (e) {
        eliminator => tr('最強挑戦者決定戦', 'Title eliminator'),
        aClass => tr('A級トーナメント', 'A-class tournament'),
        newYear => tr('大晦日の興行', 'New Year\'s Eve show'),
        farewell => tr('引退試合', 'Farewell fight'),
        _ => isTrip(e) ? Trip.values[e - tripBase].label : '',
      };
}

/// 年の中の週（0＝4月の第1週）で決まっている予定
class EvCal {
  static const elimCall = 29; // 11月の頭に話が届く
  static const elimFight = 45; // 2月
  static const nyeCall = 29; // 11月の頭に招待
  static const nyeFight = 37; // 大晦日（12月の最後の週）
  static const aEntryFrom = 16, aEntryTo = 19; // 8月が申し込み
  static const aRounds = [28, 36, 44]; // 1回戦10月・準決勝12月・決勝2月
  static const aNamesJa = ['1回戦', '準決勝', '決勝'];
  static const aNamesEn = ['Round 1', 'Semi-final', 'Final'];
  static const aClear = 48;
}

/// 海外遠征の行き先
enum Trip {
  usa('アメリカ（ラスベガス）', 'USA (Las Vegas)', 'ラスベガス', 'Las Vegas', 1.8, 300000, '強い世界の選手と。勝てば世界ランキングの点が多めに入る', 'Strong world-level opposition. A win counts extra toward the world rankings'),
  mexico('メキシコ', 'Mexico', 'メキシコ', 'Mexico', 1.3, 200000, '打ち合う型の相手と。勝てば打たれ強さとハートが少し伸びる', 'Brawlers who stand and trade. A win toughens his chin and heart a little'),
  philippines('フィリピン', 'Philippines', 'フィリピン', 'the Philippines', 1.1, 150000, '東洋の選手と。勝てば東洋ランキングに入りやすい', 'Asian opposition. A win helps toward the OPBF rankings');

  const Trip(this.ja, this.en, this.placeJa, this.placeEn, this.purseMult, this.cost, this.descJa, this.descEn);
  final String ja, en, placeJa, placeEn, descJa, descEn;
  final double purseMult;
  final int cost; // 渡航費（往復と滞在）
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
  String get place => tr(placeJa, placeEn);
}

extension EventWork on Game {
  // ---------- A級トーナメント ----------
  bool get aEntryOpen => yearWeek >= EvCal.aEntryFrom && yearWeek <= EvCal.aEntryTo;
  bool inAClass(Fighter f) => aClass.containsKey(f.id);

  bool canEnterAClass(Fighter f) {
    if (!aEntryOpen || inAClass(f) || inRookie(f) || f.license != License.a || beltsOf(f).isNotEmpty) return false;
    final r = rankOf(f, Tier.japan);
    if (r != null && r <= 6) return false;
    return !aClass.keys.any((id) => fighter(id)?.cls == f.cls);
  }

  void enterAClass(Fighter f) {
    if (!canEnterAClass(f)) return;
    aClass[f.id] = 0;
    note('${f.shortName}がA級トーナメントに申し込んだ（${weightClasses[f.cls].ja}）。1回戦は10月', '${f.shortName} entered the A-class tournament (${weightClasses[f.cls].en}). Round 1 is in October', good: true);
  }

  // ---------- 海外遠征 ----------
  /// 行けるか（行けなければ理由）
  String? tripBlock(Fighter f, Trip t) {
    if (!canFight(f) || f.sidelined) return tr('今は試合ができない', 'He can\'t fight right now');
    if (booked(f) || asking(f) || offers.any((o) => o.fighterId == f.id)) return tr('ほかの試合の話がある', 'He already has a fight in the works');
    if (inRookie(f) || inAClass(f)) return tr('大会の途中', 'He is in a tournament');
    if (t == Trip.usa && !((rankOf(f, Tier.asia) ?? 99) <= 10 || rankOf(f, Tier.world) != null || f.overall >= 12)) return tr('東洋10位以内か総合60以上で行ける', 'Needs an OPBF top-10 ranking or overall 60+');
    if (gym.money < t.cost) return tr('渡航費が足りない', 'Not enough for the trip');
    return null;
  }

  void goTrip(Fighter f, Trip t) {
    if (tripBlock(f, t) != null) return;
    gym.money -= t.cost;
    final r = rng;
    Npc opp;
    switch (t) {
      case Trip.usa:
        opp = Npc.make(r, nextId++, f.cls, 'wd', (f.overall + 0.2 + r.gauss() * 0.4).clamp(3.0, 18.0));
      case Trip.mexico:
        opp = Npc.make(r, nextId++, f.cls, 'wd', (f.overall + r.gauss() * 0.4).clamp(3.0, 18.0));
        for (var i = 0; i < 30 && !const [Style.infighter, Style.bull, Style.slugger].contains(opp.style); i++) {
          opp = Npc.make(r, nextId - 1, f.cls, 'wd', opp.rating);
        }
      case Trip.philippines:
        opp = Npc.make(r, nextId++, f.cls, 'as', (f.overall - 0.1 + r.gauss() * 0.4).clamp(3.0, 18.0));
    }
    final rounds = licenseRounds(f);
    final at = week + r.range(6, 10);
    fixtures.add(Offer(fighterId: f.id, opp: opp, rounds: rounds, purse: (purseFor(rounds, reputation: gym.reputation) * t.purseMult / 1000).round() * 1000, week: at, expires: at,
        fromJa: '海外遠征・${t.placeJa}', fromEn: 'Trip abroad · ${t.placeEn}', weak: Weak.values[r.range(0, Weak.values.length - 1)])
      ..away = true
      ..event = Ev.tripBase + t.index);
    note('${f.shortName}の${t.placeJa}遠征が決まった（${fightDay(at)}・${opp.fullName}。渡航費${_man(t.cost)}）', '${f.shortName}\'s trip to ${t.placeEn} is set (${fightDay(at)} vs ${opp.fullName}; travel ${_man(t.cost)})', good: true);
  }

  /// 遠征で現地にいる（試合の2週前から）
  bool abroad(Fighter f) => fixtures.any((o) => o.fighterId == f.id && Ev.isTrip(o.event) && o.week >= week && o.week - week <= 2);

  // ---------- 毎週 ----------
  void eventWeek(void Function(String, String, {bool good, bool bad}) add) {
    final base = week - yearWeek;
    if (yearWeek == EvCal.aClear) aClass.clear();
    if (yearWeek == EvCal.elimCall) _eliminators(base, add);
    if (yearWeek == EvCal.nyeCall) _newYearsEve(base, add);
    // A級トーナメント：回の6週前に試合を組む
    for (final id in [...aClass.keys]) {
      final f = fighter(id);
      if (f == null) {
        aClass.remove(id);
        continue;
      }
      final i = aClass[id]!;
      final at = base + EvCal.aRounds[i];
      if (at > week && at - week <= 6 && !fixtures.any((o) => o.fighterId == id && o.event == Ev.aClass && o.eventRound == i + 1)) {
        final opp = Npc.make(rng, nextId++, f.cls, 'jp', 9.2 + i * 0.45 + rng.gauss() * 0.4);
        if (i >= 1 && rng.chance(0.3)) opp.rival = rng.range(0, 2);
        fixtures.removeWhere((o) => o.fighterId == id && o.event == 0 && o.rookieRound == 0 && o.title == null && (o.week - at).abs() <= 3);
        fixtures.add(Offer(fighterId: id, opp: opp, rounds: 8, purse: 200000 + i * 100000, week: at, expires: at, fromJa: 'A級トーナメント ${EvCal.aNamesJa[i]}', fromEn: 'A-class tournament · ${EvCal.aNamesEn[i]}', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
          ..event = Ev.aClass
          ..eventRound = i + 1);
        add('${f.shortName}のA級トーナメント ${EvCal.aNamesJa[i]}が決まった（${fightDay(at)}・${opp.fullName}）', '${f.shortName}\'s A-class ${EvCal.aNamesEn[i]} is set (${fightDay(at)} vs ${opp.fullName})', good: true);
      }
    }
    // 遠征：現地入り
    for (final o in fixtures) {
      if (Ev.isTrip(o.event) && o.week - week == 2) {
        final f = fighter(o.fighterId);
        if (f != null) add('${f.shortName}が${Trip.values[o.event - Ev.tripBase].placeJa}に着いた。試合まで現地で軽く調整する', '${f.shortName} has arrived in ${Trip.values[o.event - Ev.tripBase].placeEn} and will train lightly until the fight');
      }
    }
  }

  /// 最強挑戦者決定戦：日本ランキング1〜3位の選手に、上位の相手との試合の話（2月）
  void _eliminators(int base, void Function(String, String, {bool good, bool bad}) add) {
    final done = <int>{};
    for (final f in [...fighters]..sort((a, b) => b.pts.compareTo(a.pts))) {
      if (done.contains(f.cls) || !canFight(f) || beltsOf(f).any((b) => b.tier == Tier.japan)) continue;
      final r = rankOf(f, Tier.japan);
      if (r == null || r > 3) continue;
      if (f.shotTier == Tier.japan.index && f.shotDue >= 0) continue; // 1位で、挑戦の話がもう来る
      if (offers.any((o) => o.fighterId == f.id) || fixtures.any((o) => o.fighterId == f.id && (o.week - (base + EvCal.elimFight)).abs() <= 6)) continue;
      final top = ranking(f.cls, Tier.japan).take(3).whereType<Npc>().toList();
      if (top.isEmpty) continue;
      done.add(f.cls);
      final opp = top.first;
      final at = base + EvCal.elimFight;
      offers.add(Offer(fighterId: f.id, opp: opp, rounds: 8, purse: (purseFor(8, ranked: true, reputation: gym.reputation) * 1.5 / 1000).round() * 1000, week: at, expires: week + 2, fromJa: '日本王座への最強挑戦者決定戦', fromEn: 'National title eliminator', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
        ..event = Ev.eliminator);
      add('${f.shortName}に最強挑戦者決定戦の話が来た（2月・${opp.fullName}）。勝てば日本王座への挑戦権', '${f.shortName} is offered the title eliminator (February vs ${opp.fullName}). Win it and he gets the national title shot', good: true);
    }
  }

  /// 年末の大きな興行：人気40以上（王者は30以上）の選手を1人招待（大晦日）
  void _newYearsEve(int base, void Function(String, String, {bool good, bool bad}) add) {
    final at = base + EvCal.nyeFight;
    final can = [
      for (final f in fighters)
        if (canFight(f) && f.license != License.none && f.fans >= (beltsOf(f).isNotEmpty ? 30 : 40) && !offers.any((o) => o.fighterId == f.id) && !fixtures.any((o) => o.fighterId == f.id && (o.week - at).abs() <= 5)) f
    ]..sort((a, b) => b.fans.compareTo(a.fans));
    if (can.isEmpty) return;
    final f = can.first;
    final opp = Npc.make(rng, nextId++, f.cls, 'wd', (f.overall - 0.1 + rng.gauss() * 0.3).clamp(3.0, 18.0));
    final rounds = licenseRounds(f);
    final champ = beltsOf(f).isNotEmpty;
    final purse = math.max(purseFor(rounds, ranked: true, reputation: gym.reputation) * 2, champ ? (purseFor(0, title: beltsOf(f).last) * 0.6).round() : 0);
    offers.add(Offer(fighterId: f.id, opp: opp, rounds: rounds, purse: (purse / 1000).round() * 1000, week: at, expires: week + 2, fromJa: '大晦日のテレビ中継の興行', fromEn: 'New Year\'s Eve TV show', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
      ..event = Ev.newYear);
    add('${f.shortName}に大晦日の興行の招待が来た（${opp.fullName}・報酬${_man(purse)}）', '${f.shortName} is invited to the New Year\'s Eve show (vs ${opp.fullName}, purse ${_man(purse)})', good: true);
  }

  // ---------- 試合のあと ----------
  void eventAfter(Fighter f, Offer o, int res) {
    if (o.event == 0) return;
    final year = dateOf(o.week).year;
    switch (o.event) {
      case Ev.eliminator:
        if (res != 1) return;
        final top = ranking(f.cls, Tier.japan).whereType<Npc>().toList();
        if (top.isNotEmpty) f.pts = math.max(f.pts, top.first.points + 0.3);
        f.shotTier = Tier.japan.index;
        f.shotDue = week + rng.range(8, 16);
        f.honors.add('$year年 最強挑戦者決定戦 勝利|$year National title eliminator winner');
        note('${f.fullName}が最強挑戦者決定戦に勝った！日本王座への指名挑戦者になった', '${f.fullName} won the eliminator and is now the mandatory challenger for the national title!', good: true);
      case Ev.aClass:
        final i = o.eventRound - 1;
        var win = res == 1;
        if (res == 0) {
          win = rng.chance(0.5);
          note('引き分け。優勢点で${win ? '${f.shortName}が勝ち上がった' : '${f.shortName}は敗退した'}', 'A draw — on the extra point, ${f.shortName} ${win ? 'goes through' : 'is out'}');
        }
        if (!win) {
          aClass.remove(f.id);
          note('${f.shortName}はA級トーナメントの${EvCal.aNamesJa[i]}で敗れた', '${f.shortName} went out in the A-class ${EvCal.aNamesEn[i]}', bad: true);
          return;
        }
        f.fans = math.min(100, f.fans + 2);
        if (i == 2) {
          aClass.remove(f.id);
          final r = ranking(f.cls, Tier.japan).whereType<Npc>().toList();
          f.pts = math.max(f.pts, r.length >= 5 ? r[4].points + 0.05 : tierFloor(Tier.japan) + 1.0);
          f.fans = math.min(100, f.fans + 8);
          gym.reputation = math.min(100, gym.reputation + 3);
          f.honors.add('$year年 A級トーナメント優勝|$year A-class tournament champion');
          note('${f.fullName}、A級トーナメント優勝！日本ランキングの上位に入った', '${f.fullName} wins the A-class tournament and jumps into the national top five!', good: true);
          return;
        }
        aClass[f.id] = i + 1;
      case Ev.newYear:
        if (res == 1) {
          f.fans = math.min(100, f.fans + 10);
          gym.reputation = math.min(100, gym.reputation + 3);
          f.honors.add('$year年 大晦日の興行 勝利|$year New Year\'s Eve show winner');
          note('${f.fullName}が大晦日の興行で勝った！テレビの前の人たちに名前を覚えられた', '${f.fullName} won on New Year\'s Eve in front of a national TV audience!', good: true);
        } else if (res == -1) {
          f.fans = math.min(100, f.fans + 1); // 大舞台の負けは、人気の下がり方が半分
        }
      default:
        if (!Ev.isTrip(o.event) || res != 1) return;
        final t = Trip.values[o.event - Ev.tripBase];
        switch (t) {
          case Trip.usa:
            f.pts += 0.3;
          case Trip.mexico:
            for (final s in [Stat.chin, Stat.heart]) {
              f.stats[s] = math.min(statMax, f.stats[s]! + 0.3);
            }
          case Trip.philippines:
            f.pts += 0.2;
        }
        f.fans = math.min(100, f.fans + 2);
        f.honors.add('$year年 ${t.placeJa}で勝利|$year Won in ${t.placeEn}');
        note('${f.fullName}が${t.placeJa}で勝った！', '${f.fullName} won in ${t.placeEn}!', good: true);
    }
  }
}

String _man(int v) => tr('${(v / 10000).round()}万円', '¥${(v / 1000).round()}k');
