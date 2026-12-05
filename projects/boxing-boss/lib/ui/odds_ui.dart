import 'package:flutter/material.dart';

import '../game/lang.dart';
import '../game/odds.dart';
import '../game/scout.dart';
import '../game/stats.dart';
import 'theme.dart';

String _pct(double p) => p < 0.001 ? tr('0.1%未満', '<0.1%') : '${(p * 100).toStringAsFixed(1)}%';

/// 「中身の確率」のシート
Future<void> showMentorOdds(BuildContext context) => showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      isScrollControlled: true,
      builder: (_) => const MentorOddsSheet(),
    );

class MentorOddsSheet extends StatelessWidget {
  const MentorOddsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    Widget head(String s) => Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(s, style: ts(13, w: FontWeight.w700, c: C.gold)));
    Widget row(String name, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [Expanded(child: Text(name, style: ts(12))), Text(value, style: ts(12, w: FontWeight.w700))]),
        );
    final classes = MentorOdds.classes();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text(tr('名伯楽の紹介で来る子の確率', 'Odds for a master trainer\'s referral'), style: ts(17, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(tr('チケット1枚につき1人。毎回、下の確率で決まる。能力の値・名前・顔は一人ずつ違う', 'One kid per ticket, rolled each time with the odds below. Ratings, name and face differ for every kid'),
                style: ts(11, c: C.sub, h: 1.45)),
            head(tr('素質', 'Talent')),
            row('★5', '100%'),
            row(tr('うち怪物級（能力の天井が100を超える）', 'of which monsters (a ceiling above 100)'), tr('約$mentorMonsterPct%', 'about $mentorMonsterPct%')),
            head(tr('戦い方の型', 'Fighting style')),
            for (final e in MentorOdds.styles().entries) row(e.key.label, _pct(e.value)),
            head(tr('階級（適正）', 'Weight class (natural)')),
            for (var i = 0; i < weightClasses.length; i++) row(weightClasses[i].label, _pct(classes[i])),
            head(tr('性格（1つか2つ持つ。合計は100%を超える）', 'Personality (one or two each, so the total exceeds 100%)')),
            for (final e in MentorOdds.traits().entries) row(e.key.label, _pct(e.value)),
            head(tr('伸びる時期', 'Growth')),
            for (final e in MentorOdds.growth.entries) row(e.key.label, _pct(e.value)),
            head(tr('構え・年齢', 'Stance and age')),
            row(tr('左構え', 'Southpaw'), _pct(MentorOdds.southpaw)),
            row(tr('右構え', 'Orthodox'), _pct(1 - MentorOdds.southpaw)),
            row(tr('${MentorOdds.ageFrom}〜${MentorOdds.ageTo}歳（それぞれ）', 'Each age from ${MentorOdds.ageFrom} to ${MentorOdds.ageTo}'), _pct(1 / (MentorOdds.ageTo - MentorOdds.ageFrom + 1))),
          ],
        ),
      ),
    );
  }
}

/// 確率のシートを開くボタン（買う前に見られる場所に置く）
class OddsButton extends StatelessWidget {
  const OddsButton({super.key});
  @override
  Widget build(BuildContext context) => TextButton(
        key: const ValueKey('mentor-odds'),
        onPressed: () => showMentorOdds(context),
        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36), alignment: Alignment.centerLeft),
        child: Text(tr('中身の確率を見る', 'See the odds'), style: ts(12, w: FontWeight.w700, c: C.gold).copyWith(decoration: TextDecoration.underline)),
      );
}
