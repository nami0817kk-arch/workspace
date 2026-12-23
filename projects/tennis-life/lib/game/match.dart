import 'dart:math';

import '../l10n.dart';
import 'data.dart';

enum Side {
  me,
  foe;

  Side get other => this == me ? foe : me;
}

/// 企画書どおり、数字ではなく3段階の言葉で見せる。
enum Odds {
  good(Say('有利', 'Favored')),
  even(Say('五分', 'Even')),
  bad(Say('不利', 'Risky'));

  const Odds(this.label);
  final Say label;

  static Odds of(double percent) => percent >= 56
      ? good
      : percent >= 46
          ? even
          : bad;
}

class Choice {
  Choice(this.shot, this.percent, {this.read = false, this.special = false});
  final Shot shot;
  final double percent;

  /// 同じ打ち方を続けて、相手に読まれている。
  final bool read;
  final bool special;
  Odds get odds => Odds.of(percent);
}

class Moment {
  Moment(this.title, this.scene, this.choices);
  final Say title;
  final Scene scene;
  final List<Choice> choices;
}

class Decision {
  Decision(this.title, this.choice, this.won, this.score);
  final Say title;
  final Choice choice;
  final bool won;

  /// 選んだときのスコア。
  final String score;
}

/// 3セットの試合1つ。[playGame] を繰り返し呼ぶと、1ゲームずつ進む。
/// 勝負どころで止まったら [moment] が入り、[choose] するまで進まない。
class TennisMatch {
  TennisMatch(this.hero, this.opponent, {Random? random, double fatigue = 20, double foeFatigue = 20})
      : _rng = random ?? Random(),
        _fatigue = {Side.me: fatigue, Side.foe: foeFatigue} {
    _server = _rng.nextBool() ? Side.me : Side.foe;
  }

  final Player hero;
  final Opponent opponent;
  final Random _rng;
  final Map<Side, double> _fatigue;

  late Side _server;
  final List<(int, int)> sets = [];
  int myGames = 0, foeGames = 0, myPoints = 0, foePoints = 0;

  /// 勢い。正なら自分。1点ごとに薄れる。
  double momentum = 0;
  Moment? moment;
  Side? winner;
  final List<Decision> decisions = [];
  Say lastCall = const Say('試合開始。', 'Match begins.');

  final Map<Shot, int> _used = {};
  final Set<Scene> _seen = {};
  bool _specialLeft = true;
  int _gamesSinceMoment = 2, _momentsInSet = 0;
  int _lostInRow = 0;

  Surface get surface => opponent.surface;
  Player get foe => opponent.player;
  bool get tiebreak => myGames == 6 && foeGames == 6;
  double get fatigue => _fatigue[Side.me]!;

  /// タイブレークは、1本目のあと2本ずつ交代する。
  Side get server => tiebreak && ((myPoints + foePoints + 1) ~/ 2).isOdd ? _server.other : _server;

  String get pointText {
    if (tiebreak) return '$myPoints-$foePoints';
    const names = ['0', '15', '30', '40'];
    if (myPoints >= 3 && foePoints >= 3) {
      if (myPoints == foePoints) return '40-40';
      return myPoints > foePoints ? 'A-40' : '40-A';
    }
    return '${names[myPoints]}-${names[foePoints]}';
  }

  String get scoreText => [...sets, if (winner == null) (myGames, foeGames)].map((s) => '${s.$1}-${s.$2}').join(' ');

  int _setsOf(Side s) => sets.where((e) => s == Side.me ? e.$1 > e.$2 : e.$2 > e.$1).length;

  bool _wouldWinGame(Side s) {
    final (a, b) = s == Side.me ? (myPoints + 1, foePoints) : (foePoints + 1, myPoints);
    return a >= (tiebreak ? 7 : 4) && a - b >= 2;
  }

  bool _wouldWinSet(Side s) {
    if (!_wouldWinGame(s)) return false;
    if (tiebreak) return true;
    final (a, b) = s == Side.me ? (myGames + 1, foeGames) : (foeGames + 1, myGames);
    return a >= 6 && a - b >= 2;
  }

  bool _wouldWinMatch(Side s) => _wouldWinSet(s) && _setsOf(s) == 1;

  Say? _pressure() {
    if (_wouldWinMatch(Side.me)) return const Say('マッチポイント', 'Match point');
    if (_wouldWinMatch(Side.foe)) return const Say('相手のマッチポイント', 'Match point against you');
    if (_wouldWinSet(Side.me)) return const Say('セットポイント', 'Set point');
    if (_wouldWinSet(Side.foe)) return const Say('相手のセットポイント', 'Set point against you');
    if (tiebreak && myPoints + foePoints >= 6) return const Say('タイブレーク', 'Tiebreak');
    if (server == Side.foe && _wouldWinGame(Side.me)) return const Say('ブレークポイント', 'Break point');
    if (server == Side.me && _wouldWinGame(Side.foe)) return const Say('相手のブレークポイント', 'Break point against you');
    if (_lostInRow >= 4) return const Say('悪い流れを止めたい', 'Stop the slide');
    return null;
  }

  /// 1試合に3〜5回。1セット目は2回、2セット目は1回、3セット目は1〜2回。
  Say? _momentNow() {
    final set = sets.length, played = myGames + foeGames;
    if (_momentsInSet >= (set == 1 ? 1 : 2)) return null;
    final reason = _pressure();
    final big = _wouldWinSet(Side.me) || _wouldWinSet(Side.foe);
    // 2セット目からは、競った終盤にとっておく
    final open = set == 0 ? _gamesSinceMoment >= 2 : played >= 4 && (_gamesSinceMoment >= 2 || big);
    if (reason != null && open) return reason;
    final due = set == 0 ? played >= (_momentsInSet == 0 ? 3 : 5) : _momentsInSet == 0 && played >= 5;
    return due ? const Say('流れを決める1本', 'A point to swing the match') : null;
  }

  double percentOf(Shot shot, int edge) {
    final repeat = _used[shot] ?? 0;
    final p = 50 +
        (hero[shot.mine] - foe[shot.theirs]) / 2 +
        shot.base +
        edge +
        shot.style.on(surface) +
        (shot.style == hero.style ? 4 : 0) -
        (fatigue - _fatigue[Side.foe]!) / 5 -
        repeat * 9;
    return p.clamp(10, 90).toDouble();
  }

  Moment _makeMoment(Say title) {
    final turn = server == Side.me ? Turn.serving : Turn.receiving;
    var pool = scenes.where((s) => (s.turn == Turn.any || s.turn == turn) && !_seen.contains(s)).toList();
    if (pool.isEmpty) pool = scenes.where((s) => s.turn == Turn.any).toList();
    final scene = pool[_rng.nextInt(pool.length)];
    _seen.add(scene);
    return Moment(title, scene, [
      for (final (i, shot) in scene.options.indexed)
        Choice(shot, percentOf(shot, scene.edge[i]), read: (_used[shot] ?? 0) > 0),
      if (_specialLeft) Choice(Shot.specialOf(hero.style), percentOf(Shot.specialOf(hero.style), 0), special: true),
    ]);
  }

  /// 勝負どころか、1ゲームの終わりまで進める。
  void playGame() {
    if (winner != null || moment != null) return;
    while (true) {
      final title = _momentNow();
      if (title != null) {
        moment = _makeMoment(title);
        return;
      }
      if (_point(_rng.nextDouble() < _myPointChance() ? Side.me : Side.foe)) return;
    }
  }

  double _myPointChance() {
    double strength(Player p, Side s) => p.overall + p.style.on(surface) * .3 - _fatigue[s]! * .12;
    final serveEdge = switch (surface) { Surface.grass => .14, Surface.hard => .115, Surface.clay => .085 };
    return (.5 +
            (strength(hero, Side.me) - strength(foe, Side.foe)) * .008 +
            (server == Side.me ? serveEdge : -serveEdge) +
            momentum * .07)
        .clamp(.15, .85);
  }

  /// 勝負どころの打ち方を決める。結果は [decisions] の最後に入る。
  Decision choose(Choice c) {
    final m = moment;
    if (m == null || !m.choices.contains(c)) throw StateError('選べない打ち方');
    final won = _rng.nextDouble() * 100 < c.percent;
    final d = Decision(m.title, c, won, '$scoreText ($pointText)');
    decisions.add(d);
    _used[c.shot] = (_used[c.shot] ?? 0) + 1;
    if (c.special) _specialLeft = false;
    _fatigue[Side.me] = (fatigue + c.shot.fatigue).clamp(0, 100).toDouble();
    if (c.shot.style == Style.grinder) _fatigue[Side.foe] = (_fatigue[Side.foe]! + c.shot.fatigue).clamp(0, 100).toDouble();
    momentum = (won ? 1 : -1) * c.shot.swing.toDouble();
    moment = null;
    _gamesSinceMoment = 0;
    _momentsInSet++;
    _point(won ? Side.me : Side.foe, keepMomentum: true);
    return d;
  }

  /// 画面を出さずに最後まで進める。打ち方は適当に選ぶ。
  void playOut() {
    while (winner == null) {
      final m = moment;
      m == null ? playGame() : choose(m.choices[_rng.nextInt(m.choices.length)]);
    }
  }

  /// 1点を付ける。ゲームが終わったら true。
  bool _point(Side s, {bool keepMomentum = false}) {
    final served = server;
    s == Side.me ? myPoints++ : foePoints++;
    _lostInRow = s == Side.me ? 0 : _lostInRow + 1;
    if (!keepMomentum) momentum *= .975;
    final a = max(myPoints, foePoints), b = min(myPoints, foePoints);
    if (a < (tiebreak ? 7 : 4) || a - b < 2) return false;
    _endGame(s, served);
    return true;
  }

  void _endGame(Side s, Side served) {
    final wasTiebreak = tiebreak;
    final long = myPoints + foePoints >= 10;
    s == Side.me ? myGames++ : foeGames++;
    myPoints = foePoints = 0;
    _server = _server.other;
    _gamesSinceMoment++;
    for (final side in Side.values) {
      final stamina = side == Side.me ? hero[Ability.stamina] : foe[Ability.stamina];
      _fatigue[side] = (_fatigue[side]! + (100 - stamina) / 45 + (long ? .8 : 0)).clamp(0, 100).toDouble();
    }
    lastCall = _call(s, held: s == served, long: long, tiebreak: wasTiebreak);

    final a = max(myGames, foeGames), b = min(myGames, foeGames);
    if (a == 7 || (a == 6 && a - b >= 2)) {
      sets.add((myGames, foeGames));
      myGames = foeGames = 0;
      _momentsInSet = 0;
      if (_setsOf(s) == 2) winner = s;
      lastCall = switch ((winner, s)) {
        (Side.me, _) => const Say('試合終了。あなたの勝ち。', 'Game, set and match. You win.'),
        (Side.foe, _) => const Say('試合終了。あなたの負け。', 'Game, set and match. You lose.'),
        (_, Side.me) => const Say('セットを取った。', 'You take the set.'),
        _ => const Say('セットを落とした。', 'You drop the set.'),
      };
    }
  }

  Say _call(Side s, {required bool held, required bool long, required bool tiebreak}) {
    final pool = s == Side.me
        ? held
            ? long
                ? const [Say('何度も並ばれたが、守りきった。', 'Pushed to deuce again and again, you hold.')]
                : const [
                    Say('サーブが決まり、危なげなく取った。', 'The serve clicks. An easy hold.'),
                    Say('先に攻めて、サービスゲームを守った。', 'You strike first and hold serve.'),
                    Say('相手のリターンが浅い。落ち着いて取った。', 'Their returns land short. You hold calmly.'),
                  ]
            : const [
                Say('ブレーク。相手の足が止まった。', 'You break. Their legs stopped.'),
                Say('ブレーク成功。客席がわいた。', 'You break serve and the crowd roars.'),
                Say('深いリターンで押し込み、ブレーク。', 'Deep returns pin them back. You break.'),
              ]
        : held
            ? long
                ? const [Say('あと一歩まで迫ったが、守られた。', 'So close, but they escape with the hold.')]
                : const [
                    Say('相手のサーブが速い。手が出なかった。', 'Their serve is too quick this time.'),
                    Say('相手がすんなり取った。', 'They hold with ease.'),
                    Say('打ち合いで先にミスが出た。', 'You blink first in the rallies.'),
                  ]
            : const [
                Say('ブレークされた。二本目のサーブを狙われた。', 'Broken. They jumped on your second serve.'),
                Say('ミスが続き、サービスゲームを落とした。', 'Errors pile up and you drop serve.'),
              ];
    return pool[_rng.nextInt(pool.length)];
  }
}
