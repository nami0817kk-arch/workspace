import 'dart:math' as math;

import 'career.dart';
import 'events.dart';
import 'fighter.dart';
import 'game.dart';
import 'gymbook.dart';
import 'lang.dart';
import 'life.dart';
import 'spirit.dart';
import 'world.dart';

/// 選手が自分で口にする目標
enum Goal {
  debutWin('デビュー戦で勝つ', 'Win his debut', 26),
  firstKo('初めてのKO', 'His first knockout', 52),
  licenseB('B級に上がる', 'Make Class B', 40),
  licenseA('A級に上がる', 'Make Class A', 52),
  rookie('新人王になる', 'Rookie of the Year', 52),
  streak3('3連勝する', 'Win three straight', 52),
  rankIn('日本ランキングに入る', 'Crack the national rankings', 78),
  tv('テレビの試合に出る', 'Fight on TV', 78),
  local('地元で試合をする', 'Fight in front of his hometown', 52),
  japan('日本王座を取る', 'Win the national title', 104),
  asia('東洋王座を取る', 'Win the OPBF title', 104),
  world('世界王座を取る', 'Win a world title', 156),
  unify('王座を統一する', 'Unify the titles', 104),
  defend5('防衛を5回重ねる', 'Five title defenses', 156),
  beat('あいつに勝ちたい', 'Beat that one guy', 104),
  abroad('海外で戦う', 'Fight abroad', 52),
  nye('大晦日の興行に出る', 'Fight on New Year\'s Eve', 52),
  familyInvite('家族を試合に呼ぶ', 'Fight in front of his family', 78),
  multiDiv('複数階級制覇', 'Win titles in more weight classes', 156);

  const Goal(this.ja, this.en, this.weeks);
  final String ja, en;
  final int weeks; // おおよその期限（週）
  String get label => tr(ja, en);
}

extension FighterGoal on Fighter {
  Goal? get goal => x['gl'] == null ? null : Goal.values[(((x['gl'] as Map)['k']) as num).toInt().clamp(0, Goal.values.length - 1)];
  int get goalDue => x['gl'] == null ? 0 : (((x['gl'] as Map)['d']) as num).toInt();
  int get goalArg => x['gl'] == null ? 0 : ((((x['gl'] as Map)['a']) ?? 0) as num).toInt(); // 「あいつ」の id、複数階級の数
  String get goalArgName => x['gl'] == null ? '' : '${(x['gl'] as Map)['n'] ?? ''}';

  /// 次の目標の候補（本人の希望・上を目指す・足場を固める）。かなえた直後に出る
  List<Goal> get goalChoices => [for (final k in ((x['gc'] as List?) ?? [])) Goal.values[(k as num).toInt()]];

  /// 世界王座を取った階級
  List<int> get worldClasses => [for (final c in ((x['wc'] as List?) ?? [])) (c as num).toInt()];

  /// かなえた目標の数
  int get goalsMet => ((x['gm'] ?? 0) as num).toInt();
}

extension GoalWork on Game {
  void setGoal(Fighter f, Goal g, {int arg = 0, String argName = ''}) {
    f.x['gl'] = {'k': g.index, 'd': week + g.weeks, 'a': arg, 'n': argName, 'p': f.pts};
    f.x.remove('gc');
  }

  /// 今いる位置に合った目標の候補（易しい順）
  List<Goal> _possible(Fighter f) {
    final out = <Goal>[];
    final fights = f.wins + f.losses + f.draws;
    final belts = beltsOf(f);
    final worldNow = belts.any((b) => b.world);
    if (fights == 0) out.add(Goal.debutWin);
    if (f.kos == 0 && fights > 0) out.add(Goal.firstKo);
    if (f.license == License.c) out.add(Goal.licenseB);
    if (f.license == License.b) out.add(Goal.licenseA);
    if ((f.license == License.c || f.license == License.b) && fights <= 6) out.add(Goal.rookie);
    if (f.streak < 3 && fights >= 2) out.add(Goal.streak3);
    if (f.license != License.none && rankOf(f, Tier.japan) == null && !belts.any((b) => b.tier == Tier.japan)) out.add(Goal.rankIn);
    if (!f.lifeHas('tv')) out.add(Goal.tv);
    // 地元で試合・海外で戦うは、自主興行や遠征がないとかなわない。1人に1度まで（一度持ったら次は出さない）
    final once = [for (final k in ((f.x['g1'] as List?) ?? [])) (k as num).toInt()];
    if (!f.lifeHas('local') && !once.contains(Goal.local.index)) out.add(Goal.local);
    if (!f.lifeHas('abroad') && !once.contains(Goal.abroad.index)) out.add(Goal.abroad);
    if (f.fans >= 25 && !f.lifeHas('nye')) out.add(Goal.nye);
    if (!f.lifeHas('family')) out.add(Goal.familyInvite);
    if (rankOf(f, Tier.japan) != null && !f.belts.any((k) => k.startsWith('japan'))) out.add(Goal.japan);
    if (f.belts.any((k) => k.startsWith('japan')) && !f.belts.any((k) => k.startsWith('asia'))) out.add(Goal.asia);
    if ((f.belts.any((k) => k.startsWith('asia')) || rankOf(f, Tier.world) != null) && !worldNow) out.add(Goal.world);
    if (worldNow && belts.where((b) => b.world).length < 2) out.add(Goal.unify);
    if (belts.isNotEmpty && f.defenses < 5) out.add(Goal.defend5);
    if (worldNow && (f.defenses >= 2 || weightPenalty(f) > 0)) out.add(Goal.multiDiv);
    if (_nemesis(f) != null) out.add(Goal.beat);
    return out;
  }

  /// 「あいつ」：負けた名前のある相手か、宿敵のジムの選手（同じ階級のランキングから）
  Npc? _nemesis(Fighter f) {
    final lostTo = (f.x['lt'] as num?)?.toInt();
    if (lostTo != null) {
      final n = npcById(f.cls, lostTo);
      if (n != null) return n;
    }
    final rv = worldOf(f.cls).ranked[Tier.japan]!.where((n) => n.rival >= 0).toList();
    return rv.isEmpty ? null : rv.first;
  }

  /// 戦う理由で選ばれやすい目標
  double _wish(Fighter f, Goal g) {
    var w = 1.0;
    switch (f.trueReason) {
      case Reason.family:
        if (g == Goal.japan || g == Goal.world || g == Goal.familyInvite) w += 2;
      case Reason.prove:
        if (g == Goal.beat) w += 4;
      case Reason.father:
        if (g == Goal.japan || g == Goal.world || g == Goal.familyInvite) w += 3;
      case Reason.strength:
        if (g == Goal.multiDiv || g == Goal.unify || g == Goal.abroad) w += 3;
      case Reason.fame:
        if (g == Goal.tv || g == Goal.nye || g == Goal.multiDiv) w += 3;
      case Reason.home:
        if (g == Goal.local || g == Goal.defend5) w += 2;
      case Reason.expect:
        if (g == Goal.rookie || g == Goal.japan || g == Goal.world) w += 2;
      case Reason.unknown:
        break;
    }
    // 地元・海外は選ばれにくく（ほぼ全員の候補に入るので、重みが同じだと一番多くなる）
    if (g == Goal.local || g == Goal.abroad) w *= 0.3;
    return w;
  }

  Goal _pickWish(Fighter f, List<Goal> list) {
    var roll = rng.next() * list.fold<double>(0, (a, g) => a + _wish(f, g));
    for (final g in list) {
      roll -= _wish(f, g);
      if (roll < 0) return g;
    }
    return list.last;
  }

  void _assign(Fighter f, Goal g) {
    if (g == Goal.local || g == Goal.abroad) f.x['g1'] = [...((f.x['g1'] as List?) ?? []), g.index];
    final n = g == Goal.beat ? _nemesis(f) : null;
    setGoal(f, g, arg: g == Goal.multiDiv ? f.worldClasses.length + 1 : n?.id ?? 0, argName: n == null ? '' : '${n.fullJa}|${n.fullEn}');
  }

  /// 毎週：目標が無ければ持たせる。かなっていれば祝う。期限を過ぎて近づいていなければ不満がたまる
  void goalWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    // 続きのセーブ：持っている世界王座は今の階級で取ったものとする
    if (f.x['wc'] == null) f.x['wc'] = [if (beltsOf(f).any((b) => b.world)) f.cls];
    if (f.goal == null && f.goalChoices.isEmpty) {
      final list = _possible(f);
      if (list.isNotEmpty) _assign(f, _pickWish(f, list));
      return;
    }
    final g = f.goal;
    if (g == null) return;
    if (goalMet(f, g)) {
      _achieve(f, g, add);
      return;
    }
    // 近づいているか：12週ごとに、ランキングの点か勝ちが増えたかを見る
    if (week % 12 == 0) {
      final last = (((f.x['gl'] as Map)['p'] ?? 0) as num).toDouble();
      (f.x['gl'] as Map)['p'] = f.pts;
      (f.x['gl'] as Map)['moving'] = f.pts > last + 0.05 ? 1 : 0;
    }
    final moving = (f.x['gl'] as Map)['moving'] == 1;
    if (week > f.goalDue && !moving) {
      f.motivation = (f.motivation - 0.3).clamp(0, 100);
      f.trust = (f.trust - 0.1).clamp(0, 100);
      if (week - f.goalDue >= 12 && f.x['gq'] == null) {
        f.x['gq'] = week; // 「このままでいいんですか」の相談（出来事で出す）
      }
    }
  }

  /// 目標がかなったか
  bool goalMet(Fighter f, Goal g) {
    final belts = beltsOf(f);
    return switch (g) {
      Goal.debutWin => f.wins >= 1 && f.lifeHas('debutWin'),
      Goal.firstKo => f.kos >= 1,
      Goal.licenseB => f.license == License.b || f.license == License.a,
      Goal.licenseA => f.license == License.a,
      Goal.rookie => f.honors.any((h) => h.contains('全日本新人王')),
      Goal.streak3 => f.streak >= 3,
      Goal.rankIn => rankOf(f, Tier.japan) != null || belts.isNotEmpty,
      Goal.tv => f.lifeHas('tv'),
      Goal.local => f.lifeHas('local'),
      Goal.japan => f.belts.any((k) => k.startsWith('japan')),
      Goal.asia => f.belts.any((k) => k.startsWith('asia')),
      Goal.world => f.belts.any((k) => k.startsWith('w')),
      Goal.unify => belts.where((b) => b.world).length >= 2,
      Goal.defend5 => f.defenses >= 5,
      Goal.beat => f.lifeHas('beat${f.goalArg}'),
      Goal.abroad => f.lifeHas('abroad'),
      Goal.nye => f.lifeHas('nye'),
      Goal.familyInvite => f.lifeHas('family'),
      Goal.multiDiv => f.worldClasses.length >= math.max(2, f.goalArg),
    };
  }

  void _achieve(Fighter f, Goal g, void Function(String, String, {bool good, bool bad}) add) {
    f.motivation = (f.motivation + 15).clamp(0, 100);
    f.trust = (f.trust + 8).clamp(0, 100);
    f.moodWeeks = math.max(f.moodWeeks, 4);
    f.x['gm'] = f.goalsMet + 1;
    f.x.remove('gl');
    f.x.remove('gq');
    final what = g == Goal.multiDiv ? tr('${f.worldClasses.length}階級制覇', '${f.worldClasses.length}-division champion') : g.label;
    lifeLog(f, '目標「$what」をかなえた', 'Reached his goal: $what', big: true);
    add('${f.shortName}が目標「$what」をかなえた！次の目標を一緒に決めよう', '${f.shortName} reached his goal: $what! Time to set the next one', good: true);
    // 次の目標の候補：本人の希望・上を目指す・足場を固める
    final list = _possible(f);
    if (list.isEmpty) return;
    final wish = _pickWish(f, list);
    final up = list.last;
    final steady = list.first;
    f.x['gc'] = {wish.index, up.index, steady.index}.toList();
  }

  /// 次の目標を選ぶ：本人の希望ならやる気が上がる。会長の案は信頼しだいで受け入れる（揺れあり）
  String chooseGoal(Fighter f, Goal g) {
    final choices = f.goalChoices;
    if (!choices.contains(g)) return '';
    final wish = choices.first;
    if (g == wish) {
      _assign(f, g);
      f.motivation = (f.motivation + 6).clamp(0, 100);
      return tr('${f.shortName}「はい、それでいきます！」', '${f.shortName}: "Yes! That\'s the one"');
    }
    if (rng.chance(0.35 + f.trust / 200)) {
      _assign(f, g);
      f.trust = (f.trust + 2).clamp(0, 100);
      return tr('${f.shortName}「会長がそう言うなら、やってみます」', '${f.shortName}: "If you say so, boss, I\'ll go for it"');
    }
    _assign(f, wish);
    f.motivation = (f.motivation - 2).clamp(0, 100);
    return tr('${f.shortName}「……やっぱり、${wish.ja}を目指したいです」', '${f.shortName}: "...I\'d rather go for: ${wish.en}"');
  }

  /// 試合のあと：目標に関わる出来事を年表に残す（目標の判定に使う）
  void goalAfterFight(Fighter f, Offer o, int res, {bool familyWatch = false}) {
    if (res == 1 && f.wins == 1) lifeLog(f, 'デビュー戦で勝った（${o.opp.fullName}）', 'Won his debut (vs ${o.opp.fullName})', key: 'debutWin');
    if (o.title != null || o.event == Ev.newYear) lifeLog(f, 'テレビ中継の試合に出た', 'Fought on TV', key: 'tv');
    if (o.show != 0) lifeLog(f, '地元の会場で試合をした', 'Fought in front of his hometown', key: 'local');
    if (Ev.isTrip(o.event)) lifeLog(f, '海外のリングに立った', 'Fought abroad for the first time', key: 'abroad');
    if (o.event == Ev.newYear) lifeLog(f, '大晦日の興行に出た', 'Fought on New Year\'s Eve', key: 'nye');
    if (familyWatch) lifeLog(f, '家族が見守る前で戦った', 'Fought with his family in the crowd', key: 'family');
    if (res == 1 && f.goal == Goal.beat && o.opp.id == f.goalArg) lifeLog(f, '因縁の${o.opp.fullName}に勝った', 'Beat his nemesis ${o.opp.fullName}', big: true, key: 'beat${o.opp.id}');
    if (res == -1 && o.opp.id > 0) f.x['lt'] = o.opp.id;
    // 世界王座を取った階級を残す（複数階級制覇）
    if (res == 1 && o.title != null && o.title!.world && !o.defense && !f.worldClasses.contains(f.cls)) {
      f.x['wc'] = [...f.worldClasses, f.cls];
      if (f.worldClasses.length >= 2) {
        final n = f.worldClasses.length;
        f.honors.add('$n階級制覇|$n-division world champion');
        lifeLog(f, '$n階級制覇を成し遂げた', 'Became a $n-division world champion', big: true);
      }
    }
  }

  /// 目標の近づき具合（帯と一覧に出す一言）
  String goalProgress(Fighter f) {
    final g = f.goal;
    if (g == null) return f.goalChoices.isNotEmpty ? tr('次の目標を決めよう', 'Set his next goal') : '';
    final hint = switch (g) {
      Goal.rankIn => winsToRanking(f) == null ? '' : tr('あと約${winsToRanking(f)}勝', 'about ${winsToRanking(f)} more wins'),
      Goal.streak3 => tr('今${f.streak}連勝', '${f.streak} straight now'),
      Goal.licenseB || Goal.licenseA => tr('ライセンスの勝ち${f.winsInLicense}', '${f.winsInLicense} wins at this class'),
      Goal.japan => rankOf(f, Tier.japan) == null ? '' : tr('日本${rankOf(f, Tier.japan)}位', 'national #${rankOf(f, Tier.japan)}'),
      Goal.asia => rankOf(f, Tier.asia) == null ? tr('東洋ランキング外', 'unranked regionally') : tr('東洋${rankOf(f, Tier.asia)}位', 'OPBF #${rankOf(f, Tier.asia)}'),
      Goal.world => rankOf(f, Tier.world) == null ? tr('世界ランキング外', 'unranked in the world') : tr('世界${rankOf(f, Tier.world)}位', 'world #${rankOf(f, Tier.world)}'),
      Goal.defend5 => tr('防衛${f.defenses}回', '${f.defenses} defenses'),
      Goal.beat => tr('相手：${f.goalArgName.split('|').first}', 'target: ${f.goalArgName.split('|').last}'),
      Goal.multiDiv => tr('${f.worldClasses.length}階級', '${f.worldClasses.length} division(s)'),
      _ => '',
    };
    final late = week > f.goalDue ? tr('・焦り始めている', ' · getting restless') : '';
    return '${tr('目標', 'Goal')}：${g.label}${hint.isEmpty ? '' : '（$hint）'}$late';
  }
}

