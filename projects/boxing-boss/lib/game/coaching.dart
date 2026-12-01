import 'fighter.dart';
import 'game.dart';
import 'gym.dart';

/// トレーナーの専任：1人が見るのは3人まで。見る人数と「指導」で伸びが変わる
const coachLimit = 3;

extension CoachingWork on Game {
  /// 練習の伸びに掛ける倍率：指導0.85〜1.15 × 見る人数（1人1.1・2人1・3人0.92）。担当なしは0.85
  double coachMult(Fighter f) {
    final t = trainerOf(f);
    if (t == null) return 0.85;
    final load = switch (t.fighters.length) { <= 1 => 1.1, 2 => 1.0, _ => 0.92 };
    return (0.85 + t.a('coach') / 20 * 0.3) * load;
  }

  /// 見立ての正しさ（見る目。1人だけ見ていると少し上がる）
  double eyeOf(Fighter f) {
    final t = trainerOf(f);
    if (t == null) return 5;
    return t.a('eye') + (t.fighters.length <= 1 ? 1.5 : 0);
  }

  /// 雇えるトレーナーの数（建物で決まる）
  int get coachCap => gym.premises.coaches;
  bool get canHireCoach => gym.trainers.length < coachCap;

  /// 空きのあるトレーナー（いなければ null）
  Trainer? freeCoach() {
    final free = gym.trainers.where((t) => t.fighters.length < coachLimit).toList()..sort((a, b) => a.fighters.length.compareTo(b.fighters.length));
    return free.isEmpty ? null : free.first;
  }
}
