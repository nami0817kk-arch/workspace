import 'package:tennis_life/game/match.dart';
import 'package:tennis_life/game/tactic.dart';

/// 作戦の決め方。試合の前とベンチのたびに呼ぶ。
typedef Reader = Tactic Function(TennisMatch);

/// 見えたものを全部使う。相手の動きに勝つ組み立ての中から、合うものを選ぶ。
Tactic best(TennisMatch m) {
  final foe = m.read ?? (m.count.isEmpty ? m.tip : null);
  final wins = [for (final s in m.open) if (foe != null && s.beats.contains(foe)) s];
  // 強い手をまだ覚えていなければ、せめて弱くない手
  final even = [for (final s in m.open) if (foe != null && !foe.beats.contains(s)) s];
  if (m.count.isEmpty && m.studied != null && m.advice != null) wins..clear()..add(m.advice!);
  final fit = wins.isNotEmpty ? wins : even.isNotEmpty ? even : [m.my.scheme];
  double rate(Target t) => ((m.count[t]?.$2 ?? 0) + 2 + (t == m.rumor ? .8 : 0)) / ((m.count[t]?.$1 ?? 0) + 4);
  return Tactic(
    scheme: fit.reduce((a, b) => m.fitOf(b) > m.fitOf(a) ? b : a),
    aim: m.cover?.other ?? (rate(Target.fore) > rate(Target.back) ? Target.fore : Target.back),
    ret: 2 - m.opponent.pace,
  );
}

/// 適当な手。
Tactic loose(TennisMatch m) {
  final n = m.sets.length * 7 + m.myGames * 5 + m.foeGames * 3 + m.opponent.player.name.en.length;
  return Tactic(scheme: m.open[n % m.open.length], aim: Target.values[n % 3], serve: n ~/ 2 % 3, ret: n ~/ 3 % 3);
}

/// 初めに決めたまま、一度も替えない。
Tactic keep(TennisMatch m) => m.count.isEmpty ? loose(m) : m.my;

/// 最後まで戦う。(点・ベンチ・大事な1点) の数を返す。
(int, int, int) playBy(TennisMatch m, Reader r) {
  var points = 0, benches = 0, keys = 0;
  while (m.winner == null) {
    if (points + benches > 1000) throw StateError('試合が終わらない');
    if (m.bench) {
      benches++;
      m.sit(r(m));
    } else if (m.moment case final k?) {
      keys++;
      points++;
      m.settle(m.drawKey(go: k.shot != null, special: m.canSpecial && k.shot != m.readShot));
    } else if (m.drawPoint() case final p?) {
      points++;
      m.settle(p);
    }
  }
  return (points, benches, keys);
}
