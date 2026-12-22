import 'dart:math';

import '../text.dart';
import 'data.dart';
import 'scenes.dart';

/// 成功しやすさ。数字ではなく3段階の言葉で見せる。
enum Odds {
  good,
  even,
  hard;

  String get label => oddsLabels[index];
  static Odds of(double percent) => percent >= 62
      ? good
      : percent >= 45
          ? even
          : hard;
}

class Choice {
  Choice(this.option, this.label, this.percent);
  final Option option;
  final String label;
  final double percent;
  Odds get odds => Odds.of(percent);

  /// 平均して何打失うか（小さいほど得）。
  double get expected => (percent * option.good + (100 - percent) * option.bad) / 100;
}

class Moment {
  Moment(this.title, this.when, this.scene, this.choices);
  final String title, when;
  final Scene scene;
  final List<Choice> choices;
}

class Decision {
  Decision(this.moment, this.choice, this.succeeded);
  final Moment moment;
  final Choice choice;
  final bool succeeded;
  int get delta => succeeded ? choice.option.good : choice.option.bad;
}

class Entrant {
  Entrant(this.name, this.skill, {this.isHero = false});
  final String name;
  final double skill;
  final bool isHero;

  /// パーとの差。[round] は今日の分。
  int total = 0, round = 0;
}

enum Outcome { won, playoffLost, finished, missedCut }

/// 4日間の大会1つ。勝負どころは初日1回・2日目1回・3日目は上位なら1回・最終日1〜2回。
/// [step] を呼ぶたびに最大3ホール進む。
/// 勝負どころで止まったら [moment] が入り、[choose] するまで進まない。
class Tournament {
  Tournament(this.hero, this.event, {Random? random}) : _rng = random ?? Random() {
    me = Entrant(you, event.fit(hero), isHero: true);
    final names = [...rivalNames]..shuffle(_rng);
    entrants = [me, for (final n in names) Entrant(n, event.field + _gauss() * 3)];
    _startDay();
  }

  static const _cutPlace = 18;

  final Golfer hero;
  final Event event;
  final Random _rng;
  late final Entrant me;

  /// まだ戦っている人。予選のあとは減る。
  late List<Entrant> entrants;

  /// 1〜4日目と、終えたホールの数。
  int day = 1, hole = 0;
  int wind = 0;
  double form = 0;
  Moment? moment;
  Outcome? outcome;
  final List<Decision> decisions = [];
  String call = eventStart;

  late int _momentHole;
  final Set<Scene> _seen = {};

  List<Entrant> get standings => [...entrants]..sort((a, b) {
      final s = a.total.compareTo(b.total);
      return s != 0 ? s : (a.isHero ? 0 : 1).compareTo(b.isHero ? 0 : 1);
    });

  int rankOf(Entrant e) => entrants.where((o) => o.total < e.total).length + 1;
  bool tied(Entrant e) => entrants.any((o) => o != e && o.total == e.total);

  int get _bestOther => entrants.where((e) => !e.isHero).map((e) => e.total).reduce(min);

  /// ほかの選手の先頭との差。負なら自分がリードしている。
  int get gap => me.total - _bestOther;

  int get _cutLine => (entrants.map((e) => e.total).toList()..sort())[_cutPlace - 1];

  double _gauss() => sqrt(-2 * log(1 - _rng.nextDouble())) * cos(2 * pi * _rng.nextDouble());

  void _startDay() {
    hole = 0;
    wind = (event.wind + _rng.nextInt(3) - 1).clamp(0, 3);
    form = (_gauss() * 3).clamp(-6, 6).toDouble();
    for (final e in entrants) {
      e.round = 0;
    }
    _momentHole = switch (day) { 1 => 6 + _rng.nextInt(9), 2 => 16, 3 => gap <= 6 ? 8 + _rng.nextInt(8) : 0, _ => 11 + _rng.nextInt(4) };
  }

  int _holeScore(double skill) {
    final x = (skill - 60) / 10, r = _rng.nextDouble();
    final eagle = (.004 + .002 * x).clamp(0, .02), birdie = eagle + (.165 + .045 * x).clamp(.05, .4);
    final double doubles = (.018 - .008 * x).clamp(.002, .06), bogey = doubles + (.165 - .045 * x).clamp(.03, .4);
    if (r < eagle) return -2;
    if (r < birdie) return -1;
    if (r > 1 - doubles) return 2;
    if (r > 1 - bogey) return 1;
    return 0;
  }

  void _add(Entrant e, int delta) {
    e.total += delta;
    e.round += delta;
  }

  void _othersPlay() {
    for (final e in entrants) {
      if (!e.isHero) _add(e, _holeScore(e.skill));
    }
  }

  void step() {
    if (outcome != null || moment != null) return;
    if (hole == 18) {
      // 前の日の結果を見せ終えたので、次の日へ
      day++;
      _startDay();
    }
    final before = me.round;
    for (var i = 0; i < 3; i++) {
      final next = hole + 1;
      if (next == _momentHole) {
        _othersPlay();
        moment = _regularMoment(next);
        return;
      }
      _othersPlay();
      // 最後のホールは、ほかの全員が終えてから自分が打つ
      if (day == 4 && next == 18 && gap <= 2 && gap >= -2) {
        moment = _lastHoleMoment();
        return;
      }
      _add(me, _holeScore(me.skill + form));
      hole = next;
      if (hole == 18) break;
    }
    call = _callFor(me.round - before);
    if (hole == 18) _endDay();
  }

  Moment _regularMoment(int hole) {
    // 予選通過ラインと首位は、ほかの人がこのホールを終えたあとの数
    final margin = me.total - _cutLine;
    final (title, pressure) = switch (day) {
      1 => (titleDay1, 2.0),
      2 => (titleCut(margin), margin.abs() <= 2 ? 8.0 : 3.0),
      3 => (titleDay3(gap), gap <= 2 ? 6.0 : 3.0),
      _ => (titleFinal(gap), gap <= 1 ? 8.0 : gap <= 4 ? 5.0 : 2.0),
    };
    return _make(title, dayLabel(day, hole), pressure);
  }

  Moment _lastHoleMoment() => _make(titleLastHole(-gap - 1), dayLabel(4, 18), 9, need: min(-gap, 0));

  /// [need] は並ぶのに要る、パーとの差。届く選択肢のある場面だけを出す。
  Moment _make(String title, String when, double pressure, {int need = 0}) {
    bool reaches(Scene s) => s.options.any((o) => o.good <= need);
    final last = decisions.isEmpty ? null : decisions.last.moment.scene.phase;
    final fresh = scenes.where((s) => reaches(s) && !_seen.contains(s)).toList();
    var pool = fresh.where((s) => s.phase != last).toList();
    if (pool.isEmpty) pool = fresh.isNotEmpty ? fresh : scenes.where(reaches).toList();
    final scene = pool[_rng.nextInt(pool.length)];
    _seen.add(scene);
    return Moment(title, when, scene, [
      for (final (i, o) in scene.options.indexed) Choice(o, scene.optionText(i), percentOf(o, pressure)),
    ]);
  }

  /// 重圧は、攻めるほど重く、心が強いほど軽い。
  double percentOf(Option o, double pressure) {
    final nerve = min(1, .1 + .3 * (o.bad - o.good));
    final p = 50 + (hero[o.ability] - 60) * 1.1 + o.base + form - o.wind * wind - pressure * nerve * (100 - hero[Ability.mental]) / 40;
    return p.clamp(8, 92).toDouble();
  }

  Decision choose(Choice c) {
    final m = moment;
    if (m == null || !m.choices.contains(c)) throw StateError('not an available choice');
    final d = Decision(m, c, _rng.nextDouble() * 100 < c.percent);
    decisions.add(d);
    moment = null;
    if (day == 4 && hole == 18) {
      _finishPlayoff(d.delta);
      return d;
    }
    _add(me, d.delta);
    hole++;
    call = '';
    if (hole == 18) _endDay();
    return d;
  }

  void _endDay() {
    if (day == 2) {
      final line = _cutLine;
      if (me.total > line) {
        call = cutMissed(me.total - line);
        outcome = Outcome.missedCut;
        return;
      }
      call = cutPassed(rankOf(me));
      entrants = entrants.where((e) => e.total <= line).toList();
    } else if (day < 4) {
      call = dayEnd(day, me.round);
    } else if (gap == 0) {
      call = playoffStart;
      moment = _make(titlePlayoff, playoffLabel, 10);
    } else {
      call = dayEnd(day, me.round);
      outcome = gap < 0 ? Outcome.won : Outcome.finished;
    }
  }

  void _finishPlayoff(int mine) {
    final rivals = entrants.where((e) => !e.isHero && e.total == me.total).toList();
    var score = mine;
    while (true) {
      final best = rivals.map((e) => _holeScore(e.skill)).reduce(min);
      if (score != best) {
        outcome = score < best ? Outcome.won : Outcome.playoffLost;
        return;
      }
      score = _holeScore(me.skill + form);
    }
  }

  String _callFor(int change) {
    final pool = change <= -2
        ? callsGreat
        : change == -1
            ? callsGood
            : change == 0
                ? callsEven
                : change == 1
                    ? callsBad
                    : callsAwful;
    return pool[_rng.nextInt(pool.length)];
  }
}
