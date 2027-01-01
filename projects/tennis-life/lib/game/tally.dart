import 'dart:math';

import '../l10n.dart';
import 'ball.dart';
import 'data.dart';
import 'match.dart';
import 'rally.dart';
import 'tactic.dart';

/// 試合の数字。**並びは保存に使うので変えない（足すのは後ろへ）**
enum Stat { points, serves, firstIn, firstWon, secondWon, aces, doubles, winners, errors, chances, breaks, long, topServe, firstKmh, firsts, foreKmh, foreRpm, fores, backKmh, backRpm, backs, onFore, onBack, onNet, onLegs, heavy }

/// 自分と相手の [Stat]。映している打ち合い（[Point.strokes]）から数えるだけで、試合の進み方には触らない。
class MatchStats {
  MatchStats() : _of = [for (final _ in Side.values) List.filled(Stat.values.length, 0)];
  MatchStats.from(List<dynamic> v) : _of = [for (final side in v) [for (var i = 0; i < Stat.values.length; i++) i < (side as List).length ? side[i] as int : 0]];
  final List<List<int>> _of;
  List<List<int>> get json => _of;

  int at(Side s, Stat k) => _of[s.index][k.index];
  bool get empty => at(Side.me, Stat.points) + at(Side.foe, Stat.points) == 0;

  /// 打ち合いが長いとみなす本数。
  static const longFrom = 6;

  void _add(Side s, Stat k) => _of[s.index][k.index]++;
  void add(Point p, {required bool chance}) {
    final to = p.won ? Side.me : Side.foe, s = p.strokes, last = s.last;
    _add(to, Stat.points);
    // 勝負どころの返す側は、サーブを映さない。そのときはサーブの数に入れない
    if (s.first.serve) {
      final fault = s.first.end == End.net || s.first.end == End.long;
      _add(p.server, Stat.serves);
      if (!fault) _add(p.server, Stat.firstIn);
      if (to == p.server) _add(p.server, fault ? Stat.secondWon : Stat.firstWon);
    }
    for (final x in s) {
      final side = x.mine ? Side.me : Side.foe, b = x.ball;
      void sum(Stat kmh, Stat? rpm, Stat n) {
        _of[side.index][kmh.index] += b!.kmh;
        if (rpm != null) _of[side.index][rpm.index] += b.rpm;
        _add(side, n);
      }

      if (b == null) continue;
      if (x.serve) _of[side.index][Stat.topServe.index] = max(at(side, Stat.topServe), b.kmh);
      // 必殺技の球は、いつもの球の平均に混ぜない
      if (x.art != null) continue;
      if (b.kind == Kind.first) sum(Stat.firstKmh, null, Stat.firsts);
      if (b.kind == Kind.fore) sum(Stat.foreKmh, Stat.foreRpm, Stat.fores);
      if (b.kind == Kind.back) sum(Stat.backKmh, Stat.backRpm, Stat.backs);
    }
    final by = last.mine ? Side.me : Side.foe;
    _add(by, switch (last.end) { End.into => last.serve ? Stat.aces : Stat.winners, _ => last.serve ? Stat.doubles : Stat.errors });
    if (p.why == Why.heavy) _add(to, Stat.heavy);
    // 打ち合いを分けた所。取った側に1つ入れる
    final on = switch (p.on) { Ability.forehand => Stat.onFore, Ability.backhand => Stat.onBack, Ability.net => Stat.onNet, Ability.footwork || Ability.stamina => Stat.onLegs, _ => null };
    if (on != null) _add(to, on);
    if (s.length >= longFrom) _add(to, Stat.long);
    if (chance) {
      _add(p.server.other, Stat.chances);
      if (to != p.server) _add(p.server.other, Stat.breaks);
    }
  }

  void merge(MatchStats t) {
    for (final s in Side.values) {
      for (final k in Stat.values) {
        _of[s.index][k.index] = k == Stat.topServe ? max(at(s, k), t.at(s, k)) : at(s, k) + t.at(s, k);
      }
    }
  }

  /// 平均。まだ1球も無ければ0。
  int mean(Side s, Stat sum, Stat n) => at(s, n) == 0 ? 0 : (at(s, sum) / at(s, n)).round();

  static double _share(int a, int b) => b == 0 ? 0 : a / b;
  double firstIn(Side s) => _share(at(s, Stat.firstIn), at(s, Stat.serves));
  double firstWon(Side s) => _share(at(s, Stat.firstWon), at(s, Stat.firstIn));
  int seconds(Side s) => at(s, Stat.serves) - at(s, Stat.firstIn);
  /// サーブの点・受ける点・その所での打ち合いを、取った割合。
  double served(Side s) => _share(at(s, Stat.firstWon) + at(s, Stat.secondWon), at(s, Stat.serves));
  double returned(Side s) => at(s.other, Stat.serves) == 0 ? 0 : 1 - served(s.other);
  double wonOn(Side s, Stat k) => _share(at(s, k), at(s, k) + at(s.other, k));
  double secondWon(Side s) => _share(at(s, Stat.secondWon), seconds(s));

  /// 数字から分かる弱い所と、効く練習（伸ばす能力）。大きいものから2つまで。[matches] は合わせた試合の数。
  List<(Say, Ability)> hints([int matches = 1]) {
    const me = Side.me, foe = Side.foe;
    double per(Side s, Stat k) => at(s, k) / matches;
    final all = <(double, Say, Ability)>[
      if (seconds(me) >= 8) ((.38 - secondWon(me)) * 8, const Say('2本目のサーブになると、点を取られている', 'You lose too many points behind your second serve'), Ability.serve),
      ((per(me, Stat.doubles) - 4) * .4, const Say('ダブルフォルトが多い', 'Too many double faults'), Ability.serve),
      ((firstIn(me) < .52 && at(me, Stat.serves) >= 20 ? .52 - firstIn(me) : 0) * 8, const Say('1本目のサーブが入っていない', 'Your first serve is not landing'), Ability.serve),
      ((per(foe, Stat.aces) - 6) * .2, const Say('相手のサーブに触れていない', 'You are not getting to their serve'), Ability.returning),
      ((per(me, Stat.errors) - per(foe, Stat.errors) - 5) * .15, const Say('自分のミスで点を渡している', 'You are handing over points with errors'), Ability.forehand),
      ((per(foe, Stat.long) - per(me, Stat.long) - 3) * .2, const Say('長い打ち合いで負けている', 'You are losing the long rallies'), Ability.stamina),
      if (at(me, Stat.chances) >= 5) ((.3 - at(me, Stat.breaks) / at(me, Stat.chances)) * 4, const Say('ブレークの機会を生かせていない', 'You are not taking your break chances'), Ability.mental),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    final out = <(Say, Ability)>[];
    for (final (v, t, d) in all) {
      if (v > 0 && out.length < 2 && !out.any((o) => o.$2 == d)) out.add((t, d));
    }
    return out;
  }
}
