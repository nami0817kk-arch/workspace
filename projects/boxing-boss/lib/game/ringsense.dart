import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'life.dart';
import 'rng.dart';

/// 試合でしか分からない素質（隠れていても初めから効く）
enum RingTrait {
  ironChin('鉄のあご', 'Iron chin', true, '倒れにくい', 'Hard to drop', 'あの右をもらって倒れなかった', 'He ate that right hand and stayed up'),
  lateGrit('終盤の粘り', 'Late-rounds grit', true, '後半のスタミナが減りにくい', 'Stamina holds late', '終盤になっても手が止まらなかった', 'His hands kept going in the late rounds'),
  adversity('逆境で燃える', 'Rises in adversity', true, '倒された後の当たりが良くなる', 'Lands better after being dropped', 'ダウンの後に盛り返した', 'He came back hard after the knockdown'),
  counterSense('カウンターの勘', 'Counter instinct', true, 'カウンターが決まりやすい', 'Counters land more', '外させて打ち返し、効かせた', 'He made them miss and made them pay'),
  onePunch('一発の破壊力', 'One-punch power', true, '倒す力が強い', 'Extra knockout power', 'あの一発で試合を終わらせた', 'One shot ended it'),
  fastStart('立ち上がりが速い', 'Fast starter', true, '序盤の当たりが良い', 'Sharp early', '1・2回で大きく取った', 'He took the early rounds big'),
  quickRecover('回復が速い', 'Quick recovery', true, '合間の回復が多い', 'Recovers well between rounds', '効いた後の回で持ち直した', 'He bounced back the round after getting hurt'),
  bigStage('大舞台で輝く', 'Big-stage player', true, '大きな試合で当たりが良い', 'Sharper on big nights', '大一番で、いつも以上の力を出した', 'He was better than ever on the big night'),
  glassChin('ガラスのあご', 'Glass chin', false, '倒れやすい', 'Drops easily', '思ったより軽い一発でダウンした', 'He went down from a lighter shot than you\'d think'),
  slowStart('スロースターター', 'Slow starter', false, '序盤の当たりが悪い', 'Slow early', '序盤に取られた', 'He gave away the early rounds'),
  fadeLate('後半失速', 'Fades late', false, '後半にスタミナが落ちやすい', 'Tires late', '終盤に手が止まった', 'His hands dropped in the late rounds'),
  hotHead('打たれると熱くなる', 'Hot-headed', false, '打たれると打ち合いに行き、作戦が崩れる', 'Abandons the plan when hit', '打たれた後、作戦を忘れて打ち合いに行った', 'After getting tagged, he forgot the plan and brawled'),
  cutProne('切れやすい', 'Cuts easily', false, '傷を負いやすい', 'Cuts easily', '傷が深くなった', 'The cut got deep'),
  // ③で足した7（保存は番号なので後ろに足す）
  timing('当て勘', 'Timing', true, '打ち合いの中で先に当たる', 'Lands first in exchanges', '打ち合いで、いつも先に当てていた', 'He landed first in every exchange'),
  ironBody('ボディが固い', 'Iron body', true, '腹を打たれても効きにくい', 'Body shots do less', '腹を何発もらっても動きが落ちなかった', 'He ate body shots and never slowed'),
  sturdyLegs('足腰が強い', 'Sturdy legs', true, '効いてもふらつかない', 'Stays steady when hurt', 'いいのをもらっても、足が揺れなかった', 'He took big shots without wobbling'),
  lateBurst('終了間際の爆発', 'Strong finisher', true, '各ラウンドの最後に手数と当たりが増える', 'Big closing bursts each round', 'ラウンドの終わりに、まとめて取りに来た', 'He stole rounds with late flurries'),
  crowdFuel('声援で燃える', 'Feeds off the crowd', true, '地元・大舞台で当たりが良い（敵地では効かない）', 'Sharper in front of his own crowd', '声援に背中を押されるように手が出た', 'The crowd lifted him'),
  swellProne('腫れやすい', 'Swells up', false, '目が腫れやすい', 'Eyes swell easily', '目がすぐに腫れてきた', 'His eye swelled up fast'),
  backsUp('打たれると下がる', 'Backs up when hit', false, '効くとロープを背負いやすい', 'Retreats to the ropes when hurt', '効いた後、ロープを背負ってしまった', 'Once hurt, he backed straight to the ropes');

  const RingTrait(this.ja, this.en, this.good, this.effJa, this.effEn, this.seenJa, this.seenEn);
  final String ja, en, effJa, effEn, seenJa, seenEn;
  final bool good;
  String get label => tr(ja, en);
  String get effect => tr(effJa, effEn);
}

const _pairs = {RingTrait.ironChin: RingTrait.glassChin, RingTrait.fastStart: RingTrait.slowStart, RingTrait.lateGrit: RingTrait.fadeLate};

/// 素質を0〜3つ決める（反対のものは一緒に持たない）
List<RingTrait> rollRingTraits(Rng r) {
  final roll = r.next();
  final n = roll < 0.25 ? 0 : roll < 0.65 ? 1 : roll < 0.9 ? 2 : 3;
  final out = <RingTrait>[];
  for (var i = 0; i < n * 3 && out.length < n; i++) {
    final good = r.chance(0.6);
    final pool = RingTrait.values.where((t) => t.good == good).toList();
    final t = pool[r.range(0, pool.length - 1)];
    final opp = _pairs[t] ?? _pairs.entries.where((e) => e.value == t).map((e) => e.key).firstOrNull;
    if (out.contains(t) || (opp != null && out.contains(opp))) continue;
    out.add(t);
  }
  return out;
}

extension FighterRing on Fighter {
  List<RingTrait> get ring => [for (final i in ((x['rt'] as List?) ?? [])) RingTrait.values[(i as num).toInt()]];
  List<RingTrait> get ringKnown => [for (final i in ((x['rk'] as List?) ?? [])) RingTrait.values[(i as num).toInt()]];
  bool hasRing(RingTrait t) => ring.contains(t);
  void setRing(List<RingTrait> l) => x['rt'] = [for (final t in l) t.index];
  void addRing(RingTrait t) {
    if (hasRing(t)) return;
    final opp = _pairs[t] ?? _pairs.entries.where((e) => e.value == t).map((e) => e.key).firstOrNull;
    final l = ring..remove(opp);
    setRing(l..add(t));
    if (opp != null) x['rk'] = [for (final k in ringKnown) if (k != opp) k.index];
  }

  bool knowRing(RingTrait t) {
    if (ringKnown.contains(t)) return false;
    x['rk'] = [...ringKnown.map((k) => k.index), t.index];
    return true;
  }
}

/// 試合で起きたこと（素質が分かる場面）
class RingSeen {
  RingSeen({required this.tookPower, required this.downs, required this.won, required this.ko, required this.rounds, required this.cut, required this.lowHp, required this.big, required this.landedMore});
  final int tookPower, downs, rounds, cut;
  final bool won, ko, lowHp, big, landedMore;
}

extension RingWork on Game {
  /// 素質を持たせる（入門の時・続きのセーブ）
  void giveRing(Fighter f) {
    if (f.x['rt'] != null) return;
    f.setRing(rollRingTraits(rng));
  }

  /// 試合の後：場面が来た素質に、トレーナーが気づく（見る目が良いほど）。経験で付く・消える素質も
  void ringAfterFight(Fighter f, RingSeen s, void Function(String, String, {bool good, bool bad}) add) {
    giveRing(f);
    // 変わる素質
    if (s.won && s.downs > 0 && !f.hasRing(RingTrait.adversity) && rng.chance(0.35)) f.addRing(RingTrait.adversity);
    if (f.wear >= 60 && f.hasRing(RingTrait.ironChin) && rng.chance(0.2)) f.addRing(RingTrait.glassChin);
    if (f.wear >= 70 && !f.hasRing(RingTrait.glassChin) && rng.chance(0.1)) f.addRing(RingTrait.glassChin);
    if (f.age >= 32 && f.hasRing(RingTrait.quickRecover) && rng.chance(0.3)) {
      f.setRing(f.ring..remove(RingTrait.quickRecover));
      add('${f.shortName}は、昔ほど回復が速くない', '${f.shortName} doesn\'t bounce back like he used to', bad: true);
    }
    final eye = (trainerOf(f)?.a('eye') ?? 6);
    for (final t in f.ring) {
      final scene = switch (t) {
        RingTrait.ironChin => s.tookPower >= 5 && s.downs == 0,
        RingTrait.glassChin => s.downs > 0,
        RingTrait.lateGrit || RingTrait.fadeLate => s.rounds >= 7,
        RingTrait.adversity => s.downs > 0 && s.won,
        RingTrait.counterSense => s.landedMore,
        RingTrait.onePunch => s.ko && s.won,
        RingTrait.fastStart || RingTrait.slowStart => s.rounds >= 3,
        RingTrait.quickRecover => s.lowHp,
        RingTrait.bigStage => s.big,
        RingTrait.hotHead => s.tookPower >= 4,
        RingTrait.cutProne || RingTrait.swellProne => s.cut > 0 || s.tookPower >= 5,
        RingTrait.timing => s.landedMore,
        RingTrait.ironBody || RingTrait.sturdyLegs => s.tookPower >= 5 && s.downs == 0,
        RingTrait.lateBurst => s.rounds >= 4,
        RingTrait.crowdFuel => s.big && s.won,
        RingTrait.backsUp => s.lowHp,
      };
      if (scene && rng.chance(0.35 + eye * 0.02) && f.knowRing(t)) {
        add('トレーナー「${f.shortName}、実は${t.ja}ですよ。${t.seenJa}」', 'Coach: "${f.shortName} is a ${t.en.toLowerCase()} type, you know. ${t.seenEn}"', good: t.good, bad: !t.good);
        lifeLog(f, '試合で分かった：${t.ja}（${t.seenJa}）', 'Learned in the ring: ${t.en} (${t.seenEn})');
      }
    }
  }
}

/// 名前のある選手の素質（種から毎回同じに決まる）
List<RingTrait> npcRingTraits(int seed) => rollRingTraits(Rng(seed ^ 0x2c1b3c6d));
