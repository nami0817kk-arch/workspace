
import 'career.dart';
import 'coaching.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'rng.dart';

/// 試合への仕上がり（試合の6週前から。0〜100）
extension FighterPeak on Fighter {
  bool get peaking => x['pk'] != null;
  double get peak => ((x['pk'] ?? 0) as num).toDouble();
}

extension PeakWork on Game {
  /// 毎週の練習のあと：試合の6〜2週前の実戦的な練習で上がり、追い込みすぎ・抜きすぎ・早すぎで下がる
  void peakWeek(Fighter f, List<Train> menu) {
    final next = nextFixture(f);
    if (next == null) {
      f.x.remove('pk');
      return;
    }
    final w = next.week - week;
    if (w > 6) return;
    var p = f.peaking ? f.peak : 40.0;
    final real = menu.where((t) => t == Train.spar || t == Train.mitt || t == Train.tech).length;
    final rests = menu.where((t) => t == Train.rest).length;
    if (w >= 2) p += real * 5 - 2;
    if (w >= 4 && p >= 85) p -= 6; // 早く仕上がりすぎると、当日までに落ちる
    if (w <= 3 && rests >= 4) p -= 8; // 抜きすぎて鈍る
    if (w <= 1 && f.fatigue > 50) p -= (f.fatigue - 50) * 0.6; // 疲れが抜けていない
    if (weightPenalty(f) > 2) p -= 3; // 減量がきついと上がりにくい
    f.x['pk'] = p.clamp(0, 100);
  }

  /// トレーナーの見立て（見る目が低いと数字が少しずれる）
  int peakRead(Fighter f) {
    final noise = (12 - eyeOf(f)).clamp(0, 10) * 0.8;
    return (f.peak + Rng(f.id * 31 + week).gauss() * noise).clamp(0, 100).round();
  }

  /// 仕上げの助言
  String peakAdvice(Fighter f) {
    final next = nextFixture(f);
    if (next == null || !f.peaking) return '';
    final w = next.week - week;
    final p = peakRead(f);
    if (w >= 2 && p < 70) return tr('あと$w週、実戦の練習で追い込みましょう', '$w weeks left. Let\'s push the sparring and mitts');
    if (w >= 4 && p >= 85) return tr('仕上がるのが早すぎます。少し緩めましょう', 'He\'s peaking too early. Let\'s ease off a bit');
    if (w <= 2 && f.fatigue > 45) return tr('もう抜きましょう。疲れが残ってます', 'Time to taper. He\'s still tired');
    if (p >= 85) return tr('いい仕上がりです。このまま当日へ', 'He\'s right where we want him');
    return tr('順調です', 'On track');
  }

  /// 試合の日の効き目：85以上は当たり+0.02・スタミナ+5、60未満は当たり−0.02
  (double, double) peakEffect(Fighter f) {
    if (!f.peaking) return (0, 0);
    final p = f.peak;
    return p >= 85 ? (0.02, 5) : p < 60 ? (-0.02, 0) : (0, 0);
  }
}

/// 仕上がりの言葉
String peakWord(int p) => p >= 85 ? tr('最高の仕上がり', 'In peak shape') : p >= 60 ? tr('まずまず', 'Ready enough') : tr('仕上がっていない', 'Not quite there');

