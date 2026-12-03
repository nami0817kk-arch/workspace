import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'gymplus.dart';
import 'lang.dart';
import 'living.dart';
import 'persona.dart';
import 'world.dart';

/// 試合のない週の、決まった出入り（ホームの「／週」・ジムの画面の内訳・週のまとめの「収支」はこれ1つを使う）
class WeekBook {
  const WeekBook({this.fees = 0, this.sponsor = 0, this.upkeep = 0, this.wages = 0, this.staff = 0, this.inspect = 0, this.support = 0, this.interest = 0});
  final int fees; // 練習生の月謝
  final int sponsor; // スポンサー（王座を持っている間）
  final int upkeep; // 家賃と設備の維持
  final int wages; // トレーナーの給料・寮
  final int staff; // スタッフの給料（カットマンは試合ごとなので入らない）
  final int inspect; // 設備の点検の契約
  final int support; // 選手の生活の援助
  final int interest; // 借金の利子
  int get income => fees + sponsor;
  int get costs => upkeep + wages + staff + inspect + support + interest;
  int get net => income - costs;
}

extension GymBook on Game {
  /// 今の王座から出るスポンサー（週）
  int get sponsorNow {
    var s = 0;
    for (final f in fighters) {
      for (final t in beltsOf(f)) {
        s += switch (t.tier) { Tier.japan => 12000, Tier.asia => 25000, Tier.world => 45000 };
      }
    }
    return bg == Background.salesman ? (s * 1.2).round() : s;
  }

  /// 今の状態での1週の帳簿（試合の報酬・出来事の出入りは入らない）
  WeekBook weekBook() => WeekBook(
        fees: gym.feeIncome,
        sponsor: sponsorNow,
        upkeep: gym.upkeep,
        wages: gym.wages,
        staff: staffWages,
        inspect: gym.inspect ? GymPlus.inspectFee : 0,
        support: fighters.where((f) => f.supported).length * supportPerWeek,
        interest: gym.interest,
      );

  // ---------- 通算の記録（history は300件までなので、別に数える） ----------
  Map<String, dynamic> get _tot {
    var t = x['tot'] as Map?;
    if (t == null) {
      // 古い保存：残っている history から始める
      t = {'w': history.where((h) => h.result == 1).length, 't': history.where((h) => h.result == 1 && h.title != null).length};
      x['tot'] = t;
    }
    return t.cast<String, dynamic>();
  }

  int get totalWins => ((_tot['w'] as num?) ?? 0).toInt();
  int get totalTitles => ((_tot['t'] as num?) ?? 0).toInt();

  /// 試合の記録を数える（history に足す前に呼ぶ）
  void tallyFight(int res, Offer o) {
    final t = Map<String, dynamic>.from(_tot);
    if (res == 1) t['w'] = ((t['w'] as num?) ?? 0) + 1;
    if (res == 1 && o.title != null && !o.defense) t['t'] = ((t['t'] as num?) ?? 0) + 1;
    x['tot'] = t;
  }

  /// その選手の戦績表に残っている試合の数（古いものは消えている）
  int shownFights(int fighterId) => history.where((h) => h.fighterId == fighterId).length;

  // ---------- 保存を読んだあと ----------
  /// 決まった試合・届いた話・申し込み・因縁の相手を、ランキングにいる同じ選手に付け替える
  /// （保存は別々に書くので、読むと別物になり、強さの揺れ・加齢・戦績が届かなくなる）
  void relinkNpcs() {
    Npc live(Npc n) {
      final w = world[n.cls];
      if (w == null) return n;
      for (final l in w.ranked.values) {
        for (final m in l) {
          if (m.id == n.id) return m;
        }
      }
      return n;
    }

    for (final o in [...offers, ...fixtures]) {
      o.opp = live(o.opp);
    }
    for (final m in matchAsks) {
      m.opp = live(m.opp);
    }
    for (final fd in legacy.feuds) {
      fd.npc = live(fd.npc);
    }
  }

  /// 会長の名前（日本語・英語）。後を継いだ人は両方を持つ（x['bossEn']）。自分で付けた名前は1つ
  String get bossJa => boss.isEmpty ? '会長' : boss;
  String get bossEn => boss.isEmpty ? 'the boss' : '${x['bossEn'] ?? boss}';

  /// 歴代の会長の1人（'日本語|歳|英語'。古い保存は '名前|歳'）
  String pastBossName(String b) {
    final p = b.split('|');
    return tr(p.first, p.length > 2 ? p[2] : p.first);
  }

  /// 記録に残した名前（日本語 'n'・英語 'ne'。古い保存は 'n' だけ）
  String recName(Map m, [String k = 'n', String ke = 'ne']) => tr('${m[k] ?? ''}', '${m[ke] ?? m[k] ?? ''}');
}

extension FighterNames on Fighter {
  String get fullJa => '${name.familyJa} ${name.givenJa}';
  String get fullEn => '${name.givenEn} ${name.familyEn}';
}

extension TrainerNames on Trainer {
  String get fullJa => '${name.familyJa} ${name.givenJa}';
  String get fullEn => '${name.givenEn} ${name.familyEn}';
}

/// 名前のある選手の名前（日本語・英語）。記録に残すときは両方を残す
extension NpcNames on Npc {
  String get fullJa => _in(true);
  String get fullEn => _in(false);
  String _in(bool ja) {
    final n = name;
    if (region == 'jp') return ja ? '${n.familyJa} ${n.givenJa}' : '${n.givenEn} ${n.familyEn}';
    if (n.givenJa.isEmpty) return ja ? n.familyJa : n.familyEn;
    return ja ? '${n.givenJa}・${n.familyJa}' : '${n.givenEn} ${n.familyEn}';
  }
}
