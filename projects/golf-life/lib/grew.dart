import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import 'flair.dart';
import 'game/life.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 大会のあとの「伸びた能力」。多く伸びたものを3つ、試合で何が変わったかと一緒に。
class GrewPanel extends StatelessWidget {
  const GrewPanel(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) {
    final all = Part.values.where((p) => life.upOf(p) > 0).toList()..sort((a, b) => life.upOf(b) != life.upOf(a) ? life.upOf(b) - life.upOf(a) : a.index - b.index);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
      ...wokeCards(life, life.stirred.where(life.awake)),
      if (life.rose.isNotEmpty)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final id in life.rose) ...[
              Text(masteryUp(life.gearName(id), life.levelOf(id)), style: bold(15, gold)),
              if (life.canName(id) && !life.nicks.containsKey(id)) const Text(buddyReady, style: small),
            ],
          ]),
        ),
      for (final a in Area.values) if (RankUp.of(life, a)) RankUp(life, a),
      for (final (p, c) in life.reached) Learned(p, c),
      for (final id in life.freshFlair) FlairUp(life, id),
      if (life.met != null || life.stirred.any((t) => !life.awake(t)))
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (life.met != null) Text(taskMet(life.metPts), style: bold(14, gold)),
            for (final t in life.stirred)
              if (!life.awake(t)) Text(wakeNear(traitName(life, t), traitTexts[t.id]!.$3, Life.wakeAt - life.xp[t.id]!), style: bold(13, turf)),
          ]),
        ),
      if (all.isNotEmpty)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(grewHeading, style: bold(16, navy)),
            for (final p in all.take(3)) ...[
              const SizedBox(height: 5),
              Row(children: [
                SizedBox(width: 150, child: Text(partTexts[p.index], style: bold(13.5))),
                Expanded(child: Meter(life.partScore(p), from: Life.scoreAt(life.was[p.index]))),
                SizedBox(width: 30, child: Text('${life.partScore(p)}', textAlign: TextAlign.right, style: bold(14))),
                SizedBox(width: 30, child: Text('+${life.upOf(p)}', textAlign: TextAlign.right, style: bold(14, gold))),
              ]),
              Text(effectGrew(life, p), style: small),
            ],
            if (all.length > 3) Text(grewRest(all.length - 3), style: small),
          ]),
        ),
    ]);
  }
}

/// 目覚めた特性と、ひらめいた組の技。
List<Widget> wokeCards(Life life, Iterable<Trait> woke) => [
      for (final (tag, name, note) in [
        for (final t in woke) (wakeHeading, traitName(life, t), traitNote(life, t)),
        for (final c in life.mixed) ('$comboGot（${comboTexts[c].$1}）', comboTexts[c].$2, comboUp(life, c)),
      ])
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tag(tag, gold), Text(name, style: title(28, navy)), Text(note, style: bold(15))]),
        ),
    ];

/// 節目に届いたときだけ、覚えた技を出す。
class Learned extends StatelessWidget {
  const Learned(this.power, this.count, {super.key});
  final Power power;
  final int count;

  @override
  Widget build(BuildContext context) {
    final u = ultTexts[power.index];
    final (String, String?, String) t = switch (count) {
      Life.skillAt => (skillHeading, null, skillTexts[power.index]),
      Life.ultAt => (ultHeading, u.$1, u.$2),
      _ => (ultUpHeading, u.$1, u.$3),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tag(t.$1, gold),
          if (t.$2 case final name?) Text(name, style: title(28, navy)),
          Text(t.$3, style: bold(15)),
          if (count == Life.ultAt) const Text(ultHow, style: small),
        ]),
      ),
    );
  }
}

/// 分野の段が上がったときだけの札。
class RankUp extends StatelessWidget {
  /// はじめの1段（E）は、だれでもすぐ届いて6枚並ぶので、出さない。
  static bool of(Life life, Area a) => Life.gradeOf(life.areaOf(a)) > max(1, Life.gradeOf(life.areaWas(a)));
  const RankUp(this.life, this.area, {super.key});
  final Life life;
  final Area area;

  @override
  Widget build(BuildContext context) {
    final now = Life.gradeOf(life.areaOf(area));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Panel(
        child: Row(children: [
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (_, t, child) => Transform.scale(scale: t, child: child),
            child: GradeBadge(gradeMarks[now], now, size: 46),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rankUp(areaTexts[area.index], gradeMarks[now]), style: bold(16, navy)),
              Text(rankTexts[area.index][now - 2], style: bold(14)),
            ]),
          ),
        ]),
      ),
    );
  }
}
