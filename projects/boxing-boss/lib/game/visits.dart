import 'dart:math' as math;

import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'peak.dart';

/// 出稽古の行き先
enum Visit {
  near('近くのジム', 'A nearby gym', 0, 0, 1.1, 'スパーの伸び1.1倍。ジムにいない型の選手と組める', 'Sparring ×1.1, against styles you don\'t have in-house'),
  elite('名門ジム', 'A top gym', 10000, 30, 1.3, 'スパーの伸び1.3倍（疲れも多い）。技を見てもらえることがある', 'Sparring ×1.3 (more fatigue); they may help with his technique'),
  rival('宿敵のジム', 'The rival gym', 0, 40, 1.2, 'スパーの伸び1.2倍。宿敵の選手の情報が分かるが、向こうにも伝わり、揉めることもある（年に1回）', 'Sparring ×1.2. You learn about their fighters, they learn about yours, and it can get ugly (once a year)');

  const Visit(this.ja, this.en, this.cost, this.rep, this.mult, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  final int cost, rep;
  final double mult;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 練習相手を呼ぶ（2週間）
enum Partner {
  domestic('国内のランカー', 'A domestic contender', 100000, 'ジムの全員がスパーで組め、スパーの伸び1.15倍', 'Everyone can spar him: sparring ×1.15'),
  foreign('海外のスパーリングパートナー', 'An overseas sparring partner', 300000, '次の試合の相手と同じ型・体格。仕上がりが上がり、その試合で当たり+0.02', 'Same style and build as the next opponent: lifts readiness and +0.02 accuracy in that fight');

  const Partner(this.ja, this.en, this.cost, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  final int cost;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

extension VisitWork on Game {
  /// 今週の出稽古（無ければ null）
  Visit? visitOf(Fighter f) {
    final v = f.x['de'] as Map?;
    if (v == null || (v['w'] as num).toInt() != week) return null;
    return Visit.values[(v['k'] as num).toInt()];
  }

  String? visitBlock(Fighter f, Visit v) {
    if (f.sidelined || f.resting) return tr('今は行けない', 'Not right now');
    if (visitOf(f) != null) return tr('今週はもう決めている', 'Already set for this week');
    if (gym.reputation < v.rep) return tr('評判${v.rep}から', 'Needs reputation ${v.rep}');
    if (gym.money < v.cost) return tr('お金が足りない', 'Not enough money');
    if (v == Visit.rival && ((f.x['rvy'] ?? -1) as num).toInt() == dateOf(week).year) return tr('今年はもう行った', 'Already went this year');
    return null;
  }

  /// 出稽古に行く（今週の献立の3日がスパーになる）
  void goVisit(Fighter f, Visit v) {
    if (visitBlock(f, v) != null) return;
    gym.money -= v.cost;
    f.x['de'] = {'k': v.index, 'w': week};
    if (v == Visit.rival) f.x['rvy'] = dateOf(week).year;
    note('${f.shortName}が今週、${v.ja}へ出稽古に行く', '${f.shortName} heads to ${v.en} to spar this week', good: true);
  }

  /// 出稽古のスパー1回の倍率（行っていなければ null）
  double? visitSparMult(Fighter f) => visitOf(f)?.mult;

  /// 出稽古の週の終わり：名門は技を見てもらえることがある。宿敵のジムは情報と揉め事
  void visitWeekEnd(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    final v = visitOf(f);
    if (v == null) return;
    f.fatigue = math.min(100, f.fatigue + (v == Visit.elite ? 5 : 2));
    if (v == Visit.elite && f.learning != null && rng.chance(0.5)) {
      f.techProgress = math.min(99, f.techProgress + 12);
      add('名門ジムのトレーナーが、${f.shortName}の「${f.learning!.ja}」を見てくれた', 'A coach at the top gym worked on ${f.shortName}\'s ${f.learning!.en}', good: true);
    }
    if (v == Visit.rival) {
      f.x['rvi'] = 1; // 宿敵の選手の情報（読みが深くなる）
      f.x['rvl'] = 1; // 向こうにも伝わった（次の宿敵戦で相手が少し有利）
      add('宿敵のジムで、向こうの選手の癖が見えた。こちらの手の内も見られたが', 'At the rival gym you got a read on their fighters. They got one on yours too');
      if (rng.chance(0.25)) {
        f.motivation = (f.motivation - 3).clamp(0, 100);
        add('宿敵のジムでのスパーが喧嘩になりかけた。${f.shortName}はむしゃくしゃしている', 'The spar at the rival gym nearly turned into a brawl. ${f.shortName} is fuming', bad: true);
      }
    }
  }

  // ---------- 練習相手を呼ぶ ----------
  Map? get _partner => x['sp2'] as Map?;
  Partner? get partnerNow => _partner == null || ((_partner!['u'] as num).toInt()) < week ? null : Partner.values[(_partner!['k'] as num).toInt()];
  int get partnerFor => ((_partner?['f'] ?? -1) as num).toInt();

  String? partnerBlock(Partner p, Fighter? f) {
    if (partnerNow != null) return tr('もう呼んでいる', 'One is already here');
    if (gym.money < p.cost) return tr('お金が足りない', 'Not enough money');
    if (p == Partner.foreign && (f == null || nextFixture(f) == null)) return tr('試合が決まっている選手のために呼ぶ', 'For a fighter with a fight booked');
    return null;
  }

  void callPartner(Partner p, {Fighter? f}) {
    if (partnerBlock(p, f) != null) return;
    gym.money -= p.cost;
    x['sp2'] = {'k': p.index, 'u': week + 1, 'f': f?.id ?? -1, 'st': f == null ? -1 : nextFixture(f)!.opp.style.index};
    note(p == Partner.foreign ? '${f!.shortName}のために、海外からスパーリングパートナーを呼んだ（2週間）' : '国内のランカーを練習相手に呼んだ（2週間）',
        p == Partner.foreign ? 'You brought in an overseas sparring partner for ${f!.shortName} (two weeks)' : 'You brought in a domestic contender to spar (two weeks)',
        good: true);
  }

  /// スパーの伸びの倍率（国内のランカーがいる間は全員1.15倍、海外の相手は呼んだ選手だけ）
  double partnerSparMult(Fighter f) {
    final p = partnerNow;
    if (p == Partner.domestic) return 1.15;
    if (p == Partner.foreign && partnerFor == f.id) return 1.15;
    return 1.0;
  }

  /// 海外の相手と組んだ週：仕上がりが上がり、その試合の相手の型に慣れる
  void partnerWeek(Fighter f) {
    if (partnerNow == Partner.foreign && partnerFor == f.id) {
      if (f.peaking) f.x['pk'] = math.min(100, f.peak + 10);
      f.x['fsp'] = ((_partner!['st'] ?? -1) as num).toInt();
    }
  }

  /// 任せている選手：試合の6〜3週前に、出稽古や練習相手をトレーナーが選ぶ（宿敵のジムは会長だけ）
  void coachVisits(Fighter f) {
    final next = nextFixture(f);
    if (next == null) return;
    final w = next.week - week;
    if (w < 3 || w > 6) return;
    if (gym.money > 3000000 && partnerNow == null && w == 5 && next.title != null) callPartner(Partner.foreign, f: f);
    if (visitOf(f) == null && w == 4 && rng.chance(0.6)) goVisit(f, visitBlock(f, Visit.elite) == null && gym.money > 1000000 ? Visit.elite : Visit.near);
  }
}
