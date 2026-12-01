import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'life.dart';
import 'stats.dart';
import 'training.dart';

/// 技の段階：1 覚えた・2 使える・3 得意
extension FighterCraft on Fighter {
  Map<String, dynamic> get _tq => (x['tq'] as Map?)?.cast<String, dynamic>() ?? (x['tq'] = <String, dynamic>{});

  /// 試合で決めた回数
  int techLands(Tech t) => (((_tq[t.name] as Map?)?['l'] ?? 0) as num).toInt();

  /// 練習で磨いた量（100で「使える」）。記録の無い技（続きのセーブ）は「使える」から
  double techDrill(Tech t) => ((((_tq[t.name] as Map?)?['p']) ?? (techs.contains(t) && !_tq.containsKey(t.name) ? 100 : 0)) as num).toDouble();

  int techStage(Tech t) {
    if (!techs.contains(t)) return 0;
    if (techLands(t) >= 8) return 3;
    if (techLands(t) >= 3 || techDrill(t) >= 100) return 2;
    return 1;
  }

  void _tqSet(Tech t, {double? p, int? l}) {
    final m = Map<String, dynamic>.from((_tq[t.name] as Map?) ?? {'p': techDrill(t), 'l': techLands(t)});
    if (p != null) m['p'] = p;
    if (l != null) m['l'] = l;
    _tq[t.name] = m;
  }

  /// 次の段階までの進み（0〜1）
  double techNext(Tech t) => switch (techStage(t)) {
        1 => math.max(techDrill(t) / 100, techLands(t) / 3),
        2 => techLands(t) / 8,
        _ => 1,
      };
}

String stageLabel(int s) => switch (s) { 1 => tr('覚えた', 'Learned'), 2 => tr('使える', 'Usable'), 3 => tr('得意', 'Signature'), _ => '' };

/// 技の効き目の倍率（得意の技は、研究してきた相手には少し決まりにくい）
double techMult(Fighter f, Tech t, {bool scouted = false}) => switch (f.techStage(t)) {
      1 => 0.7,
      3 => scouted ? 1.125 : 1.25,
      _ => 1.0,
    };

extension CraftWork on Game {
  /// 技の練習の日：新しい技を覚えていないときは、段階の低い技を磨く（教えられるトレーナーなら1.5倍）
  void drillTech(Fighter f, double k) {
    final low = f.techs.where((t) => f.techStage(t) == 1).toList();
    if (low.isEmpty) return;
    final t = low.first;
    final before = f.techStage(t);
    final teach = trainerOf(f)?.teaches.contains(t) ?? false;
    f._tqSet(t, p: f.techDrill(t) + 20 * k * (teach ? 1.5 : 1));
    if (f.techStage(t) > before) note('${f.shortName}の「${t.ja}」が使えるようになってきた', "${f.shortName}'s ${t.en} is starting to come together", good: true);
  }

  /// 試合のあと：決めた技の回数を足す（8回で得意）。使った能力が伸びる
  void craftAfterFight(Fighter f, Bout b, Offer o, int res, BoutResult r) {
    for (final e in b.c[0].techLands.entries) {
      final before = f.techStage(e.key);
      f._tqSet(e.key, l: f.techLands(e.key) + e.value);
      final after = f.techStage(e.key);
      if (after > before && after == 3) {
        lifeLog(f, '「${e.key.ja}」が得意の技になった', 'The ${e.key.en} became his signature', big: true);
        note('${f.shortName}の「${e.key.ja}」は、もう代名詞と呼べる', "The ${e.key.en} is now ${f.shortName}'s signature", good: true);
      } else if (after > before) {
        note('${f.shortName}の「${e.key.ja}」が試合で使えるようになった', "${f.shortName}'s ${e.key.en} now works in real fights", good: true);
      }
    }
    _fightGrowth(f, b, o, r);
  }

  /// 試合で伸びる：よく当てたパンチ・よけた・耐えた・終盤まで・距離（練習の1〜2週分。格上1.5倍・格下0.7倍）
  void _fightGrowth(Fighter f, Bout b, Offer o, BoutResult r) {
    final me = b.c[0], op = b.c[1];
    final w = <Stat, double>{};
    me.landedT.forEach((s, n) => w[s] = (w[s] ?? 0) + n / 10);
    final dodged = math.max(0, op.thrown - op.landed);
    for (final s in [Stat.slip, Stat.guardFace, Stat.read]) {
      w[s] = (w[s] ?? 0) + dodged / 40;
    }
    if (op.power >= 4 && me.downs == 0) {
      w[Stat.chin] = (w[Stat.chin] ?? 0) + 1.2;
      w[Stat.heart] = (w[Stat.heart] ?? 0) + 1.2;
    }
    if (b.round >= 6) w[Stat.stamina] = (w[Stat.stamina] ?? 0) + 1.0;
    if (me.rangeAllT > 0 && me.rangeWonT / me.rangeAllT > 0.5) w[Stat.foot] = (w[Stat.foot] ?? 0) + 0.8;
    // 読みとハートは試合で多く伸びる
    w[Stat.read] = (w[Stat.read] ?? 0) + 0.8;
    w[Stat.heart] = (w[Stat.heart] ?? 0) + 0.8;
    final total = w.values.fold<double>(0, (a, v) => a + v);
    if (total <= 0) return;
    final gap = o.opp.rating - f.overall;
    final budget = 0.9 * (gap > 0.5 ? 1.5 : gap < -1.0 ? 0.7 : 1.0) * (r.method == Method.decision || r.method == Method.draw ? 1.2 : b.round <= 3 ? 0.6 : 1.0) * f.ageGrowth;
    final gains = <Stat, double>{};
    w.forEach((s, v) {
      final g = budget * v / total;
      final room = math.max(0.0, f.ceil[s]! - f.stats[s]!);
      final d = math.min(g, room);
      if (d <= 0) return;
      f.stats[s] = f.stats[s]! + d;
      gains[s] = d;
    });
    f.x['fg'] = {for (final e in gains.entries) e.key.name: e.value};
    // 大舞台で固まる子は、大きな試合を3つ戦い抜くと外れることがある
    if (o.title != null || o.event != 0) {
      f.x['bs'] = ((f.x['bs'] ?? 0) as num).toInt() + 1;
      if (((f.x['bs']) as num) >= 3 && f.has(Trait.bigStageNerves) && rng.chance(0.5)) {
        f.traits.remove(Trait.bigStageNerves);
        note('${f.shortName}は大舞台に慣れた。もう固まらない', '${f.shortName} has found his feet on the big stage', good: true);
        lifeLog(f, '大舞台で固まらなくなった', 'No longer freezes on the big stage');
      }
    }
  }
}

/// 前の試合で伸びた能力（結果の画面に出す。画面の数字で）
List<(Stat, double)> fightGains(Fighter f) => [
      for (final e in ((f.x['fg'] as Map?) ?? {}).entries) (Stat.values.byName('${e.key}'), ((e.value as num).toDouble()) * 5),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
