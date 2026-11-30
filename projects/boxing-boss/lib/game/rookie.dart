import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'stats.dart';
import 'world.dart';

/// 新人王戦：春（4月）に申し込み、7月から1回戦・準々決勝・準決勝・東日本新人王決定戦（10月末）、12月に全日本新人王決定戦。
/// 出られるのはC級・B級で試合が6戦以下の選手。1つの階級にジムから1人。負けたらそこで終わり
class Rookie {
  /// その年の中の週（0＝4月の第1週）
  static const rounds = [12, 18, 24, 30, 37];
  static const namesJa = ['1回戦', '準々決勝', '準決勝', '東日本新人王決定戦', '全日本新人王決定戦'];
  static const namesEn = ['Round 1', 'Quarter-final', 'Semi-final', 'East Japan final', 'All-Japan final'];
  static const entryWeeks = 6; // 4月〜5月の頭が申し込みの期間
  static String name(int i) => tr(namesJa[i], namesEn[i]);
}

extension RookieWork on Game {
  int get yearWeek => week % 52;
  bool get rookieEntryOpen => yearWeek < Rookie.entryWeeks;

  /// 勝ち残っているか（今年の新人王戦の途中）
  bool inRookie(Fighter f) => rookie.containsKey(f.id);

  /// 次に戦う回（0〜4）。勝ち残っていなければ null
  int? rookieStage(Fighter f) => rookie[f.id];

  bool canEnterRookie(Fighter f) =>
      rookieEntryOpen &&
      !inRookie(f) &&
      (f.license == License.c || f.license == License.b) &&
      f.wins + f.losses + f.draws <= 6 &&
      f.age >= 17 &&
      !rookie.keys.any((id) => fighter(id)?.cls == f.cls);

  void enterRookie(Fighter f) {
    if (!canEnterRookie(f)) return;
    rookie[f.id] = 0;
    note('${f.shortName}が新人王戦に申し込んだ（${weightClasses[f.cls].ja}）。1回戦は7月', '${f.shortName} entered the Rookie of the Year tournament (${weightClasses[f.cls].en}). Round 1 is in July', good: true);
  }

  /// 毎週：年が替われば新しい大会。回の6週前に、その回の試合を組む
  void rookieWeek(void Function(String, String, {bool good, bool bad}) add) {
    if (yearWeek == 41) rookie.clear(); // 全日本決定戦（37週）が済んだら、その年の大会は終わり
    for (final id in [...rookie.keys]) {
      final f = fighter(id);
      if (f == null) {
        rookie.remove(id);
        continue;
      }
      final i = rookie[id]!;
      final at = week - yearWeek + Rookie.rounds[i];
      if (at > week && at - week <= 6 && !fixtures.any((o) => o.fighterId == id && o.rookieRound == i + 1)) {
        // 相手：同じ年の新人。勝ち上がるほど強い。後の回では宿敵のジムの選手も
        final opp = Npc.make(rng, nextId++, f.cls, 'jp', 6.2 + i * 0.55 + rng.gauss() * 0.5);
        if (i >= 2 && rng.chance(0.3)) opp.rival = 0;
        // 先に入っている試合は、新人王戦を優先して流す
        fixtures.removeWhere((o) => o.fighterId == id && o.rookieRound == 0 && (o.week - at).abs() <= 3);
        fixtures.add(Offer(fighterId: id, opp: opp, rounds: i >= 3 ? 6 : 4, purse: 60000 + i * 20000, week: at, expires: at, fromJa: '新人王戦 ${Rookie.namesJa[i]}', fromEn: 'Rookie of the Year · ${Rookie.namesEn[i]}', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
          ..rookieRound = i + 1);
        add('${f.shortName}の新人王戦 ${Rookie.namesJa[i]}が決まった（${fightDay(at)}・${opp.fullName}）', '${f.shortName}\'s ${Rookie.namesEn[i]} is set (${fightDay(at)} vs ${opp.fullName})', good: true);
      }
    }
  }

  /// 試合のあと：勝てば次の回へ。引き分けは優勢点で決める
  void rookieAfter(Fighter f, Offer o, int res) {
    if (o.rookieRound == 0) return;
    final i = o.rookieRound - 1;
    var win = res == 1;
    if (res == 0) {
      win = rng.chance(0.5);
      note('引き分け。優勢点で${win ? '${f.shortName}が勝ち上がった' : '${f.shortName}は敗退した'}', 'A draw — on the extra point, ${f.shortName} ${win ? 'goes through' : 'is out'}');
    }
    if (!win) {
      rookie.remove(f.id);
      note('${f.shortName}は新人王戦の${Rookie.namesJa[i]}で敗れた', '${f.shortName} went out in the Rookie of the Year ${Rookie.namesEn[i]}', bad: true);
      return;
    }
    f.fans = math.min(100, f.fans + 2);
    gym.reputation = math.min(100, gym.reputation + 0.5);
    final year = dateOf(week).year;
    if (i == 3) {
      f.pts += 0.8;
      f.honors.add('$year年 東日本新人王|$year East Japan Rookie of the Year');
      note('${f.fullName}、東日本新人王！12月の全日本新人王決定戦へ', '${f.fullName} is the East Japan Rookie of the Year! On to the All-Japan final in December', good: true);
    }
    if (i == 4) {
      rookie.remove(f.id);
      f.pts = math.max(f.pts, tierFloor(Tier.japan) + 0.6);
      f.fans = math.min(100, f.fans + 12);
      gym.reputation = math.min(100, gym.reputation + 5);
      f.honors.add('$year年 全日本新人王|$year All-Japan Rookie of the Year');
      note('${f.fullName}、全日本新人王！日本ランキングに名を連ねた', '${f.fullName} is the All-Japan Rookie of the Year and enters the national rankings!', good: true);
      return;
    }
    rookie[f.id] = i + 1;
  }
}
