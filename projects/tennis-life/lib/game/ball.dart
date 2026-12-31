import 'dart:math';

import '../l10n.dart';
import 'data.dart';

/// 球の種類。
enum Kind {
  first(Say('1本目のサーブ', 'First serve')),
  second(Say('2本目のサーブ', 'Second serve')),
  fore(Say('フォア', 'Forehand')),
  back(Say('バック', 'Backhand')),
  slice(Say('スライス', 'Slice')),
  volley(Say('ボレー', 'Volley')),
  drop(Say('短い球', 'Drop shot')),
  lob(Say('高い球', 'Lob'));

  /// その能力で変わる球。
  static List<Kind> of(Ability a) => switch (a) {
        Ability.serve => const [first, second],
        Ability.forehand => const [fore],
        Ability.backhand => const [back, slice],
        Ability.net => const [volley],
        _ => const [],
      };

  const Kind(this.label);
  final Say label;

  /// 逆回転の球か。
  bool get under => this == slice || this == volley || this == drop;
}

/// 1球の速さ（km/h）と回転（1分あたり）。
class Ball {
  const Ball(this.kind, this.kmh, this.rpm);
  final Kind kind;
  final int kmh, rpm;

  Say get spin => kind.under ? const Say('逆回転', 'Backspin') : rpm < 2400 ? const Say('回転', 'Flat') : const Say('縦回転', 'Topspin');
  String get turns => '${rpm ~/ 1000},${(rpm % 1000).toString().padLeft(3, '0')}';

  /// 必殺技の球。段が上がるほど、速さと回転が人の球から離れていく。
  Ball charged(Shot s, int stage) => switch (s) {
        Shot.fingertip => Ball(Kind.drop, max(20, 42 - stage * 9), 4200 + stage * 900),
        Shot.backFlash => Ball(kind, (kmh * (1.15 + stage * .08)).round(), (rpm * (1.9 + stage * .4)).round()),
        Shot.twentyBalls => Ball(kind, (kmh * (1.08 + stage * .06)).round(), (rpm * (1.5 + stage * .2)).round()),
        _ => Ball(kind, (kmh * (1.26 + stage * .1)).round(), (rpm * (1.3 + stage * .2)).round()),
      };
}

/// 1人の球質。能力の中の3つずつから決まる。
class Arm {
  Arm(this.who, {this.tall = 183}) : _off = null;
  Arm.of(Opponent o)
      : who = o.player,
        _off = o.tiltOf,
        tall = 183;
  final Player who;
  final int Function(Facet)? _off;
  final int tall;

  double _v(Facet f) => who.at(f) + (_off?.call(f) ?? 0) + who.nerve * .5;

  /// いつもの球。[push] は攻める度合い（-1〜1）。攻めるほど速く、守るほど回転が増える。
  Ball usual(Kind k, {double push = 0}) {
    final (double kmh, double rpm) = switch (k) {
      Kind.first => (142 + .68 * _v(Facet.servePace) + .45 * (tall - 183) + push * 9, 1500 + 10 * _v(Facet.servePlace) - push * 350),
      Kind.second => (112 + .5 * _v(Facet.serveSecond) + push * 5, 2200 + 24 * _v(Facet.serveSecond)),
      Kind.fore => (80 + .55 * _v(Facet.forePower) + push * 7, 1500 + 20 * _v(Facet.foreSteady) - push * 250),
      Kind.back => (76 + .48 * _v(Facet.backPower) + push * 6, 1100 + 17 * _v(Facet.backSteady) - push * 200),
      Kind.slice => (60 + .25 * _v(Facet.backSlice), 1000 + 17 * _v(Facet.backSlice)),
      Kind.volley => (55 + .35 * _v(Facet.netVolley), 700 + 8 * _v(Facet.netVolley)),
      Kind.drop => (48, 1000 + 14 * _v(Facet.netVolley)),
      Kind.lob => (62, 1700 + 10 * _v(Facet.footBalance)),
    };
    return Ball(k, kmh.round(), rpm.round());
  }

  /// 1球ごとのばらつきを入れた球。
  Ball hit(Kind k, Random rng, {double push = 0}) {
    final b = usual(k, push: push);
    return Ball(k, (b.kmh * (.96 + rng.nextDouble() * .08)).round(), (b.rpm * (.92 + rng.nextDouble() * .16)).round());
  }
}
