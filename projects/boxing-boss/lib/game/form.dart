import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'happen.dart';
import 'lang.dart';

/// 週ごとの調子（−2 不調 〜 +2 絶好調）
extension FighterForm on Fighter {
  int get form => ((x['fm'] ?? 0) as num).toInt();
  String get formLabel => switch (form) {
        2 => tr('絶好調', 'Red-hot'),
        1 => tr('好調', 'Sharp'),
        0 => tr('ふつう', 'Normal'),
        -1 => tr('重い', 'Sluggish'),
        _ => tr('不調', 'Off'),
      };

  /// 練習の伸びに掛ける倍率（追い込んだ週は1.3倍）
  double get formMult => const [0.85, 0.92, 1.0, 1.07, 1.15][form + 2] * (x['fp'] == 1 ? 1.3 : 1.0);
}

extension FormWork on Game {
  /// 毎週：次の週の調子を決める（疲れ・やる気・気持ち＋揺れ）。大きく振れたら判断のカード（ジム全体で週1枚まで）
  void formWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    f.x.remove('fp');
    f.x.remove('fr');
    final base = (f.motivation - 60) / 40 + (f.moodWeeks > 0 ? 0.5 : f.moodWeeks < 0 ? -0.5 : 0) - (f.fatigue > 60 ? (f.fatigue - 60) / 30 : 0);
    final v = (base + rng.gauss() * 0.8).round().clamp(-2, 2);
    f.x['fm'] = v;
    if (v.abs() < 2 && v != -1) return;
    final t = trainerOf(f);
    if (f.delegated && t != null) {
      // 任せている：トレーナーが判断する（見る目が低いと読み違える）
      final read = t.a('eye') < 8 && rng.chance(0.3) ? -v : v;
      if (read >= 2 && t.temper == Temper.strict) f.x['fp'] = 1;
      if (read <= -1 && t.temper == Temper.gentle) f.x['fr'] = 1;
      return;
    }
    if (v == -1 && !rng.chance(0.4)) return; // 「重い」は時々だけ聞く
    // カードは選手ごとに6〜8週あけ、ジム全体でも3週に1枚まで（月に1〜2枚）。出なかった週も調子そのものは効く
    if (week < ((f.x['fcn'] ?? -99) as num).toInt() || week - ((x['fcw'] ?? -99) as num).toInt() < 3 || pending.any((p) => p.key == 'hot' || p.key == 'cold')) return;
    x['fcw'] = week;
    f.x['fcn'] = week + rng.range(6, 8);
    pending = [...pending, Pending(v > 0 ? 'hot' : 'cold', f.id, week)];
  }
}
