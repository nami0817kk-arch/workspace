import 'package:flutter/material.dart';

import '../game/game.dart';
import '../game/player.dart';
import '../game/exp.dart';

/// はじめての場面で、画面の下に1度だけ出す一言。閉じる操作は無く、次の行動で消える。
/// 並びは、同時に当てはまったときに出す順。
enum Hint {
  clutch('目の印の「手がかり」から次の手を読もう。◎の手ほど決まりやすい。'),
  train('まずは「練習」。経験点が貯まって、選手を強くできます。'),
  fatigue('疲れがたまると、けがをしやすくなります。「休養」も大事です。'),
  spend('経験点が貯まりました。「能力」タブで、好きな能力に振り分けよう。'),
  tip('コツをつかみました。コツが多いほど、特殊能力を安く取れます(「能力」タブ)。'),
  combo('鎖の印が付いた行動は、前の行動とつながって、いつもより効きます。');

  const Hint(this.text);
  final String text;

  /// いま、その場面か。
  bool fits(Game g, Ability focus) {
    if (this == clutch) return g.pendingClutch != null;
    if (g.phase != Phase.term) return false;
    return switch (this) {
      clutch => false,
      train => true,
      fatigue => g.condition.fatigue >= 50,
      spend =>
        abilitiesOf(g.player.role).any((a) => buy(g.player, g.exp, a) != null),
      tip => g.skillTips.values.any((n) => n > 0),
      combo => g.combosNow(focus).isNotEmpty,
    };
  }
}

/// 一言の帯。画面のいちばん下(タブの上)に置く。
class HintBar extends StatelessWidget {
  const HintBar(this.hint, {super.key});
  final Hint hint;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: Key('hint-${hint.name}'),
        width: double.infinity,
        color: cs.tertiaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(hint.text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: cs.onTertiaryContainer)),
      ),
    );
  }
}
