import 'dart:math' as math;

import 'bonds.dart';
import 'bout.dart';
import 'craft.dart';
import 'fighter.dart';
import 'form.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'peak.dart';
import 'routine.dart';
import 'spirit.dart';
import 'stats.dart';

/// トレーナーの週評（その週のいちばん大事な1つ）
extension FighterReview on Fighter {
  String get weekReview => tr('${(x['wr'] as Map?)?['j'] ?? ''}', '${(x['wr'] as Map?)?['e'] ?? ''}');
  String get reviewer => tr('${(x['wr'] as Map?)?['nj'] ?? ''}', '${(x['wr'] as Map?)?['ne'] ?? ''}');

  /// 試合の合間の判断をトレーナーに任せる
  bool get cornerDelegated => x['cn'] == 1;
}

extension ReviewWork on Game {
  void setCornerDelegated(Fighter f, bool on) => on ? f.x['cn'] = 1 : f.x.remove('cn');

  /// 全部トレーナーに任せる（育成と試合のセコンド）
  void delegateAll(Fighter f) {
    if (trainerOf(f) == null) return;
    setDelegated(f, true);
    f.x['cn'] = 1;
  }

  /// 週の終わり：担当トレーナーが一言（担当がいなければ会長自身の見立て）
  void weekReviewOf(Fighter f, Map<Stat, double> gain) {
    final t = trainerOf(f);
    (String, String)? line;
    final combos = [for (var d = 1; d < 6; d++) comboOf(f.menu[d - 1], f.menu[d]).$1];
    final best = gain.entries.where((e) => e.value > 0).fold<MapEntry<Stat, double>?>(null, (a, e) => a == null || e.value > a.value ? e : a);
    if (f.injured) {
      line = ('怪我が治るまで、無理はさせません', 'No risks until he\'s healed');
    } else if (f.strained || f.fatigue > 70) {
      line = ('疲れがたまってます。少し休ませたい', 'He\'s worn down. I\'d like to rest him');
    } else if (f.peaking && peakAdvice(f).isNotEmpty) {
      final a = peakAdvice(f);
      line = (a, a);
    } else if (combos.contains(-1)) {
      line = ('スパーを2日続けるのは、打たれすぎです', 'Two days of sparring in a row is too much punishment');
    } else if (f.sameWeeks >= 4) {
      line = ('同じことの繰り返しで、体が慣れてきてます', 'Same routine every week; his body has adapted');
    } else if (f.form >= 2) {
      line = ('今週は動きが違いました。乗ってます', 'He was a different fighter this week. He\'s flying');
    } else if (f.form <= -1) {
      line = ('今週は体が重そうでした', 'He looked heavy this week');
    } else if (combos.contains(1) && f.menu.contains(Train.spar)) {
      line = ('ミットの翌日のスパー、よく効いてます', 'The mitts-then-sparring days are paying off');
    } else if (f.techs.any((x) => f.techStage(x) == 1) && f.menu.contains(Train.tech)) {
      final x = f.techs.firstWhere((x) => f.techStage(x) == 1);
      line = ('「${x.ja}」、だいぶ形になってきました', 'The ${x.en} is starting to take shape');
    } else if (sparPartner(f) != null && f.menu.contains(Train.spar) && rel(f, sparPartner(f)!) > 30) {
      final p = sparPartner(f)!;
      line = ('${p.shortName}とのスパーは、いい刺激になってます', 'Sparring ${p.shortName} is bringing out the best in him');
    } else if (best != null) {
      final ex = f.menu.contains(Train.mitt) ? ('ミットで', 'On the mitts, ') : ('練習で', 'In training, ');
      line = ('${ex.$1}${best.key.label(f.stance)}が走ってました', '${ex.$2}his ${best.key.label(f.stance).toLowerCase()} was sharp');
    }
    line ??= ('順調です', 'Steady week');
    var (ja, en) = line;
    if (t != null) {
      // 見る目が低いと大ざっぱで、時々的外れ。人柄で話し方が変わる
      if (t.a('eye') < 8 && rng.chance(0.25)) (ja, en) = ('とにかく走らせましょう', 'Just get him running');
      if (t.temper == Temper.gentle) {
        ja = 'いい感じですよ。$ja';
        en = 'Going well. $en';
      }
    }
    f.x['wr'] = {
      'j': ja,
      'e': en,
      'nj': t == null ? '会長の見立て' : 'トレーナー${t.name.familyJa}',
      'ne': t == null ? 'Your read' : 'Coach ${t.name.familyEn}',
    };
  }

  /// 試合の合間：任せていれば担当トレーナーが手当てと言葉を選ぶ（セコンドの腕で上手さが変わる）
  (Set<Care>, Word?) trainerCorner(Bout b, Fighter f) {
    final t = trainerOf(f);
    final skill = t?.a('corner') ?? 6;
    final me = b.c[0];
    final care = <Care>{};
    if (me.cut > 0) care.add(Care.cut);
    if (me.swell > 30 && care.length < 2) care.add(Care.swelling);
    if (care.length < 2 && me.legs > 40) care.add(Care.legs);
    if (care.length < 2 && math.max(me.armL, me.armR) > 40) care.add(Care.arms);
    if (care.length < 2 && me.st < 70) care.add(Care.breath);
    final words = b.wordsFor();
    Word? w;
    if (words.isNotEmpty) {
      if (rng.chance(0.3 + skill * 0.035)) {
        // 腕が良いと、場面と本当の理由に合った言葉を選ぶ
        final rw = b.reasonWord;
        final rIdx = const [Word.rFamily, Word.rProve, Word.rFather, Word.rStrength, Word.rFame, Word.rHome, Word.rExpect].indexOf(rw ?? Word.encourage);
        w = rw != null && rIdx == f.trueReason.index && skill >= 12 ? rw : words.first;
      } else {
        w = rng.pick(words);
      }
    }
    return (care, w);
  }

  /// 結果だけのとき：担当トレーナーがセコンドにつく。不利はセコンドの腕しだい（高ければ会長と同じ以上）
  double cornerPenalty(Fighter f) {
    final t = trainerOf(f);
    if (t == null) return 0.02;
    return (0.012 * (1 - (t.a('corner') - 8) / 8)).clamp(-0.006, 0.02);
  }
}
