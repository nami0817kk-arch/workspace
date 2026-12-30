import 'dart:math';

import 'season.dart';

/// 表の1席。[who] が null なら自分。[was] は、ここに来るはずだったのに [fell] 回戦（0から）で負けた人。
class Seat {
  Seat(this.who, {this.was, this.fell = 0});
  final Pro? who, was;
  final int fell;
}

/// 出ている大会の勝ち上がり。[Run.seed] だけで決まるので保存しない。
/// 自分が勝ち進むと当たる人（[Season.pathOf]）は、必ずその席まで勝ち上がってくる。
class Draw {
  Draw._(this.run, this.path, this.stage);
  final Run run;

  /// 本戦で当たる順の相手。
  final List<Pro> path;

  /// いま何回戦か（0から）。終わった大会は、本戦の回戦の数。
  final int stage;

  /// 8強の席。隣どうしが当たる。最終戦（総当たり）では空。
  final List<Seat> seats = [];

  /// 8強までの、自分の山の先の相手。1人目が勝ち上がり、2人目が負ける。
  final List<(Pro, Pro)> climb = [];

  /// 準々決勝・準決勝・決勝の勝者（席の番号）。まだなら null。
  List<int?> quarter = List.filled(4, null), semi = List.filled(2, null);
  int? winner;

  /// 総当たりの組の4人（自分は null）と、勝ち負け。もう1つの組。
  List<(Pro?, int, int)> group = [];
  List<Pro> others = [];

  int get rounds => path.length;
  int get first => rounds - 3;

  /// 負けた前評判の高い人（名前・回戦・倒した人）。
  List<(Pro, int, Pro?)> get upsets => [for (final s in seats) if (s.was != null && s.fell < stage) (s.was!, s.fell, s.who)];

  /// いまその席に見える人。負ける予定の人も、負けるまではそこにいる。
  Pro? shown(Seat s) => s.was != null && s.fell >= stage ? s.was : s.who;

  static Draw? of(Season s) {
    final r = s.run;
    if (r == null || r.event.tier.team || r.event.tier.main.length < 3) return null;
    final q = r.qualifiers, path = s.pathOf(r).sublist(q), n = path.length;
    final d = Draw._(r, path, r.over ? n : max(0, r.round - q)), rng = Random(r.seed * 31 + 17), used = {for (final p in path) p.id};
    final lift = s.junior ? juniorLift(s.year) : 0.0;
    Pro pick(num level) {
      final p = s.roster.near(level, rng, used, s.year);
      used.add(p.id);
      return p;
    }

    // 進み具合で答えが変わらないよう、試合ごとに別の乱数で決める
    bool beats(Pro a, Pro b, int id) => Random(r.seed * 31 + id).nextDouble() < (.5 + (a.level - b.level) * .05).clamp(.1, .9);
    final mine = [for (var i = 0; i < n; i++) r.playedAt(q + i)];
    if (r.event.tier == Tier.finals) {
      final g = path.sublist(0, Run.groupGames), won = List.filled(4, 0), lost = List.filled(4, 0);
      for (var i = 0; i < g.length; i++) {
        final rest = [for (var j = 0; j < 3; j++) if (j != i) j], a = beats(g[rest[0]], g[rest[1]], i) ? rest[0] : rest[1], b = rest.firstWhere((x) => x != a);
        if (mine[i] case final m?) {
          won[m.won ? 0 : i + 1]++;
          lost[m.won ? i + 1 : 0]++;
          won[a + 1]++;
          lost[b + 1]++;
        }
      }
      d.group = [(null, won[0], lost[0]), for (var i = 0; i < 3; i++) (g[i], won[i + 1], lost[i + 1])]..sort((a, b) => b.$2 - a.$2);
      d.others = [path[3], path[4], pick(94), pick(93)];
      return d;
    }

    final level = r.event.tier.main[n - 3] + lift;
    Seat seat(Pro who) {
      // ノアは、途中で負けることも、だれかに隠れることもない
      final upset = rng.nextInt(10) < 3 && n > 3 && who.id != Roster.rivalId, star = pick(who.level + 4), fell = n > 3 ? rng.nextInt(n - 3) : 0;
      return upset ? Seat(who, was: star, fell: fell) : Seat(who);
    }

    for (var i = 0; i < n - 3; i++) {
      d.climb.add((path[i], pick(path[i].level + rng.nextInt(7) - 3)));
    }
    final pair = [seat(path[n - 2]), seat(pick(level))], far = [seat(path[n - 1]), seat(pick(level))], rest = [seat(pick(level + 3)), seat(pick(level))];
    if (rng.nextBool()) pair.insert(0, pair.removeLast());
    if (rng.nextBool()) far.insert(0, far.removeLast());
    final top = seat(path[n - 3]), lower = rng.nextBool() ? [...far, ...rest] : [...rest, ...far];

    // 自分の席に、最後にいる人。8強より前に負けたら、勝った人がその先を戦う
    Pro? here;
    final out = mine.indexWhere((m) => m != null && !m.won);
    if (r.over && !r.champion && out < n - 3) {
      here = out < 0 ? pick(level) : path[out];
      for (var i = out + 1; i < n - 3; i++) {
        if (!beats(here!, path[i], 50 + i)) here = path[i];
      }
    }
    d.seats.addAll([Seat(here), top, ...pair, ...lower]);

    // 自分の山は、戦った結果で決まる。ほかの山は、先で待つ人が必ず勝ち上がる
    int decide(int a, int b, int round, int at) {
      final x = d.seats[a].who, y = d.seats[b].who;
      if (at == 0 && x == null) return out == round ? b : a;
      if (at > 0) {
        if (path.skip(round).any((p) => p.id == x!.id)) return a;
        if (path.skip(round).any((p) => p.id == y!.id)) return b;
      }
      return beats(x!, y!, 100 + round * 10 + at) ? a : b;
    }

    final last8 = [for (var i = 0; i < 4; i++) decide(i * 2, i * 2 + 1, n - 3, i)];
    final last4 = [for (var i = 0; i < 2; i++) decide(last8[i * 2], last8[i * 2 + 1], n - 2, i)];
    if (d.stage > n - 3) d.quarter = last8;
    if (d.stage > n - 2) d.semi = last4;
    if (d.stage > n - 1) d.winner = decide(last4[0], last4[1], n - 1, 0);
    return d;
  }
}
