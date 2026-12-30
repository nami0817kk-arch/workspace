import 'package:flutter/material.dart';

import 'game/life.dart';
import 'text.dart';
import 'theme.dart';

/// 自分と相手の能力。3つの力と、そのくわしい中身を4つずつ。見るだけで、選ぶものは無い。
class AbilityScreen extends StatelessWidget {
  const AbilityScreen(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) => PageFrame(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 8), children: [
                Text('${life.name}　${styleTexts[life.style?.index ?? 3]}', style: bold(15, turf)),
                Text(abilityTitle, style: title(28)),
                const Rule(),
                if (life.trait case final t?) ...[
                  Text(traitLine(traitName(life)), style: bold(15, navy)),
                  Text(life.awake ? traitTexts[t.id]!.$5 : traitTexts[t.id]!.$2, style: small),
                  const SizedBox(height: 6),
                ],
                Text(driveLabel(life.drive), style: bold(15)),
                const Text(abilityHow, style: small),
                const SizedBox(height: 10),
                for (final p in Power.values) Padding(padding: const EdgeInsets.only(bottom: 10), child: _power(p)),
              ]),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(scheduleClose)),
            ),
          ),
        ]),
      );

  Widget _power(Power p) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Mark(p.index, size: 30),
            const SizedBox(width: 10),
            Expanded(child: Text(powerTexts[p.index].$1, style: title(20, navy))),
            _Score(life.score(p), size: 24),
          ]),
          const SizedBox(height: 6),
          Meter(life.score(p)),
          const SizedBox(height: 4),
          Row(children: [Expanded(child: Text('$foeHeading　${life.foeName}', style: small)), Text('${life.foeScores[p.index]}', style: bold(14, clay))]),
          Meter(life.foeScores[p.index], color: clay),
          const SizedBox(height: 8),
          for (final q in Part.values.skip(p.index * 4).take(4))
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text(partTexts[q.index].$1, style: bold(15))), _Score(life.partScore(q), size: 18)]),
                Text(partTexts[q.index].$2, style: small),
                const SizedBox(height: 3),
                Meter(life.partScore(q)),
              ]),
            ),
        ]),
      );
}

class _Score extends StatelessWidget {
  const _Score(this.score, {required this.size});
  final int score;
  final double size;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        GradeBadge(gradeMarks[Life.gradeOf(score)], Life.gradeOf(score), size: size),
        const SizedBox(width: 6),
        SizedBox(width: size + 8, child: Text('$score', textAlign: TextAlign.right, style: bold(size * .82))),
      ]);
}
