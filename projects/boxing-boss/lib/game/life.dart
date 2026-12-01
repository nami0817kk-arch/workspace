import 'bout.dart';
import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'spirit.dart';
import 'world.dart';

/// 選手の年表の1行
class LifeLine {
  LifeLine(this.week, this.age, this.ja, this.en, this.big);
  final int week, age;
  final String ja, en;
  final bool big; // 王座など大きな出来事（金で出す）
  String get text => tr(ja, en);
}

/// 選手の歩みの書き込み・読み出し（Fighter.x の 'tl'）
extension FighterLife on Fighter {
  List<LifeLine> get life => [
        for (final m in ((x['tl'] as List?) ?? []))
          LifeLine(((m as Map)['w'] as num).toInt(), (m['a'] as num).toInt(), '${m['j']}', '${m['e']}', m['b'] == 1),
      ];

  /// その種類の出来事を、もう書いたか（初KO などは一度だけ）
  bool lifeHas(String key) => ((x['tk'] as List?) ?? []).contains(key);

  void _markLife(String key) => x['tk'] = [...((x['tk'] as List?) ?? []), key];
}

extension LifeWork on Game {
  /// 年表に1行書く。key を渡すと、同じ種類は一度だけ
  void lifeLog(Fighter f, String ja, String en, {bool big = false, String? key, int? atWeek}) {
    if (key != null) {
      if (f.lifeHas(key)) return;
      f._markLife(key);
    }
    final list = [...((f.x['tl'] as List?) ?? [])];
    list.add({'w': atWeek ?? week, 'a': atWeek == null ? f.age : f.age - (week - atWeek) ~/ 52, 'j': ja, 'e': en, if (big) 'b': 1});
    list.sort((a, b) => ((a as Map)['w'] as num).compareTo((b as Map)['w'] as num));
    f.x['tl'] = list;
  }

  /// その週の「2028年7月（19歳）」
  String lifeDate(LifeLine l) {
    final d = dateOf(l.week);
    return tr('${d.year}年${d.month}月（${l.age}歳）', '${_mon[d.month - 1]} ${d.year} (age ${l.age})');
  }
}

/// 名場面（試合の出来事から1行）
class Highlight {
  Highlight(this.week, this.age, this.ja, this.en);
  final int week, age;
  final String ja, en;
  String get text => tr(ja, en);
}

extension FighterHighlights on Fighter {
  List<Highlight> get highlights => [
        for (final m in ((x['hl'] as List?) ?? []))
          Highlight(((m as Map)['w'] as num).toInt(), (m['a'] as num).toInt(), '${m['j']}', '${m['e']}'),
      ];
}

extension LifeFights on Game {
  /// 試合のあと：年表と名場面を書く
  void lifeAfterFight(Fighter f, Offer o, int res, Bout b, BoutResult r) {
    final opp = o.opp.fullName;
    final ko = r.method == Method.ko || r.method == Method.tko;
    final fights = f.wins + f.losses + f.draws;
    if (fights == 1) lifeLog(f, 'デビュー戦（$opp）。${res == 1 ? '勝った' : res == -1 ? '負けた' : '引き分けた'}', 'Debut vs $opp. ${res == 1 ? 'Won' : res == -1 ? 'Lost' : 'Drew'}', key: 'debut');
    if (res == 1) lifeLog(f, '初勝利（$opp）', 'First win (vs $opp)', key: 'firstWin');
    if (res == 1 && ko) lifeLog(f, '初KO。$oppを${r.round}回に沈めた', 'First knockout: stopped $opp in round ${r.round}', key: 'firstKo');
    if (res == -1) lifeLog(f, '初黒星（$opp）', 'First loss (vs $opp)', key: 'firstLoss');
    if (b.c[1].downs > 0) lifeLog(f, '初めてダウンを奪った（$opp）', 'Scored his first knockdown (vs $opp)', key: 'firstDrop');
    if (b.c[0].downs > 0) lifeLog(f, '初めてダウンを喫した（$opp）', 'Was knocked down for the first time (vs $opp)', key: 'firstDown');
    if (o.title != null) {
      if (res == 1 && !o.defense) lifeLog(f, '${o.title!.ja}王座を獲得（$opp）', 'Won the ${o.title!.en} title (vs $opp)', big: true);
      if (res == 1 && o.defense) lifeLog(f, '${o.title!.ja}王座を防衛（$opp・${f.defenses}度目）', 'Defended the ${o.title!.en} title (vs $opp, #${f.defenses})', big: true);
      if (res == -1 && o.defense) lifeLog(f, '${o.title!.ja}王座を失った（$opp）', 'Lost the ${o.title!.en} title (vs $opp)', big: true);
    }
    // 名場面：大きな試合・宿敵戦・逆転・初KO
    String? hj, he;
    if (res == 1 && b.c[0].downs > 0) {
      hj = '倒されながら立ち上がり、${ko ? '${r.round}回に逆転KO' : '判定で逆転勝ち'}（$opp）';
      he = 'Got off the floor to win ${ko ? 'by KO in round ${r.round}' : 'on the cards'} (vs $opp)';
    } else if (res == 1 && ko && (o.title != null || o.opp.rival >= 0)) {
      hj = '${r.round}回、$oppをマットに沈めた${o.title != null ? '（${o.title!.ja}王座戦）' : '（宿敵戦）'}';
      he = 'Dropped $opp for good in round ${r.round}${o.title != null ? ' (${o.title!.en} title)' : ' (rival bout)'}';
    } else if (res == 1 && r.method == Method.decision && r.round >= b.rounds && (o.title != null || o.event != 0)) {
      hj = '最終回までもつれた判定を制した（$opp）';
      he = 'Edged a fight that went down to the last round (vs $opp)';
    } else if (res == 1 && ko && f.kos == 1) {
      hj = '${r.round}回、初めてのKO（$opp）';
      he = 'His first KO, round ${r.round} (vs $opp)';
    } else if (res == -1 && o.title != null && b.c[1].downs > 0) {
      hj = 'ダウンを奪いながらも、王座には届かなかった（$opp）';
      he = 'Put $opp down but couldn\'t take the title';
    }
    if (hj != null) {
      final list = [...((f.x['hl'] as List?) ?? [])];
      list.add({'w': week, 'a': f.age, 'j': hj, 'e': he});
      f.x['hl'] = list;
    }
  }

  /// 毎週：ライセンスやランキングの節目を年表に（同じものは一度だけ）
  void lifeWeek(Fighter f) {
    if (f.license == License.c) lifeLog(f, 'プロテストに合格した', 'Passed the pro test', key: 'license');
    if (f.license == License.b) lifeLog(f, 'B級に上がった', 'Moved up to Class B', key: 'licB');
    if (f.license == License.a) lifeLog(f, 'A級に上がった', 'Moved up to Class A', key: 'licA');
    if (rankOf(f, Tier.japan) != null) lifeLog(f, '日本ランキング入り', 'Cracked the national rankings', key: 'rankJ', big: true);
    if (rankOf(f, Tier.asia) != null) lifeLog(f, '東洋太平洋ランキング入り', 'Cracked the OPBF rankings', key: 'rankA');
    if (rankOf(f, Tier.world) != null) lifeLog(f, '世界ランキング入り', 'Cracked the world rankings', key: 'rankW', big: true);
    for (final h in f.honors) {
      final p = h.split('|');
      lifeLog(f, p[0], p.length > 1 ? p[1] : p[0], key: 'hon:$h', big: true);
    }
  }

  /// 入門の年表（来た理由と戦う理由）
  void lifeJoin(Fighter f, String fromJa, String fromEn) {
    lifeLog(f, '入門した${fromJa.isEmpty ? '' : '（$fromJa）'}。戦う理由は「${f.reason.ja}」', 'Joined the gym${fromEn.isEmpty ? '' : ' ($fromEn)'}. Fights because: ${f.reason.en}', key: 'join');
  }

  /// 続きのセーブ：試合の記録から、デビュー・初勝利・王座などをさかのぼって作る
  void lifeBackfill(Fighter f) {
    if (f.x['tlb'] != null) return;
    f.x['tlb'] = 1;
    final recs = history.where((h) => h.fighterId == f.id).toList()..sort((a, b) => a.week.compareTo(b.week));
    for (final h in recs) {
      if (!f.lifeHas('debut')) lifeLog(f, 'デビュー戦（${h.oppJa}）', 'Debut vs ${h.oppEn}', key: 'debut', atWeek: h.week);
      if (h.result == 1) lifeLog(f, '初勝利（${h.oppJa}）', 'First win (vs ${h.oppEn})', key: 'firstWin', atWeek: h.week);
      if (h.result == 1 && (h.method == Method.ko || h.method == Method.tko)) lifeLog(f, '初KO（${h.oppJa}）', 'First knockout (vs ${h.oppEn})', key: 'firstKo', atWeek: h.week);
      if (h.result == -1) lifeLog(f, '初黒星（${h.oppJa}）', 'First loss (vs ${h.oppEn})', key: 'firstLoss', atWeek: h.week);
      if (h.result == 1 && h.title != null) lifeLog(f, '${h.title!.ja}王座の試合に勝った（${h.oppJa}）', 'Won a ${h.title!.en} title fight (vs ${h.oppEn})', big: true, atWeek: h.week);
    }
  }
}

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
