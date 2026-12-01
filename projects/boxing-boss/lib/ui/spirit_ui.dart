import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/spirit.dart';
import '../game/goals.dart';
import '../game/living.dart';
import '../game/gym.dart';
import 'controller.dart';
import 'theme.dart';

/// 戦う理由：面談で聞いた理由と、力を出す場面
class ReasonBox extends StatelessWidget {
  const ReasonBox({super.key, required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final r = f.reason;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.local_fire_department_outlined, size: 18, color: C.gold),
          const SizedBox(width: 6),
          Text(tr('戦う理由', 'Why he fights'), style: ts(12, c: C.sub)),
          const SizedBox(width: 8),
          Expanded(child: Text(r.label, style: ts(14, w: FontWeight.w700, c: C.gold))),
        ]),
        const SizedBox(height: 4),
        Text('「${r.line}」', style: ts(13, h: 1.45)),
        Text(r.desc, style: ts(11, c: C.faint, h: 1.45)),
      ]),
    );
  }
}

/// 会長のメモ：試した言葉ごとに、効いた・いまひとつ・逆効果の回数
class MemoBox extends StatelessWidget {
  const MemoBox({super.key, required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final m = f.memo;
    if (m.isEmpty) return const SizedBox.shrink();
    final rows = [for (final w in AfterWord.values) if (m[w.name] != null) (w, m[w.name]!)];
    rows.sort((a, b) => (b.$2[0] - b.$2[2]).compareTo(a.$2[0] - a.$2[2]));
    Widget n(IconData i, int v, Color c) => Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 14, color: v > 0 ? c : C.faint), const SizedBox(width: 2), Text('$v', style: ts(12, w: FontWeight.w700, c: v > 0 ? c : C.faint))]),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('会長のメモ（試合の後にかけた言葉）', 'Your notes (words after fights)'), style: ts(13, w: FontWeight.w700, c: C.gold)),
        Text(tr('同じ言葉でも効く日と効かない日がある。何度か試すと、この子に合う言葉が見えてくる', 'The same words land some days and not others. Try a few times to learn what works for him'),
            style: ts(11, c: C.faint, h: 1.45)),
        const SizedBox(height: 6),
        for (final (w, v) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              Expanded(child: Text(w.label, style: ts(13))),
              n(Icons.check_circle_outline, v[0], C.good),
              n(Icons.remove_circle_outline, v[1], C.sub),
              n(Icons.cancel_outlined, v[2], C.warn),
            ]),
          ),
      ]),
    );
  }
}

/// 次の目標を一緒に決める（本人の希望・上を目指す・足場を固める）
class GoalChoiceBox extends StatelessWidget {
  const GoalChoiceBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final c = f.goalChoices;
    if (c.isEmpty) return const SizedBox.shrink();
    final tags = [tr('本人の希望', 'His wish'), tr('上を目指す', 'Aim higher'), tr('足場を固める', 'Build the base')];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.gold),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('次の目標を一緒に決める', 'Set the next goal together'), style: ts(14, w: FontWeight.w700, c: C.gold)),
        Text(tr('本人の希望を選ぶとやる気が上がる。会長の案は、信頼が高いほど受け入れてくれる', 'His own wish lifts his spirits. Your ideas land better the more he trusts you'), style: ts(11, c: C.faint, h: 1.45)),
        const SizedBox(height: 6),
        for (var i = 0; i < c.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: OutlinedButton(
              onPressed: () {
                final r = ctl.chooseGoal(f, c[i]);
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(r)));
              },
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44), side: BorderSide(color: i == 0 ? C.gold : C.line), alignment: Alignment.centerLeft),
              child: Row(children: [
                Chip2(tags[i < 3 ? i : 2], color: i == 0 ? C.redDeep : C.surface2),
                const SizedBox(width: 8),
                Expanded(child: Text(c[i].label, style: ts(13, w: FontWeight.w700))),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// 暮らし：仕事・学校・生活費（扱いのタブ）
class LivingBox extends StatelessWidget {
  const LivingBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final l = f.living, g = ctl.game;
    final gr = g.livingGrowth(f);
    Widget btn(String t, VoidCallback? on, {bool primary = false}) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: SizedBox(
            width: double.infinity,
            child: primary
                ? FilledButton(onPressed: on, style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 42)), child: Text(t, style: ts(13, w: FontWeight.w700)))
                : OutlinedButton(onPressed: on, style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42), side: const BorderSide(color: C.line)), child: Text(t, style: ts(13, w: FontWeight.w700))),
          ),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(l.label, style: ts(15, w: FontWeight.w700)),
          if (l == Living.student) Text(tr(f.highSchool ? '（高校）' : '（大学）', f.highSchool ? ' (high school)' : ' (university)'), style: ts(12, c: C.sub)),
          const Spacer(),
          Text(tr('伸び $gr倍', 'Gains ×$gr'), style: ts(13, w: FontWeight.w700, c: gr < 1 ? C.warn : C.good)),
        ]),
        Text(l.desc, style: ts(12, c: C.sub, h: 1.45)),
        if (f.supported) Text(tr('ジムが生活費を出している（週${yen(supportPerWeek)}）', 'The gym covers his living costs (${yen(supportPerWeek)}/wk)'), style: ts(12, c: C.gold)),
        if (l == Living.student) ...[
          btn(tr('学校を辞めさせる（やる気が上がる。親が反対しやすい）', 'Have him quit school (spirits up; parents may object)'), () => ctl.quitSchool(f)),
        ],
        if (l == Living.partTime || l == Living.office) btn(tr('後援者の店の仕事を紹介する（伸び0.92倍）', 'Find him a job with a backer (gains ×0.92)'), () => ctl.introduceJob(f)),
        if (!f.supported && l != Living.full)
          btn(tr('生活費を出して専念させる（月8万円ほど）', 'Cover his living costs so he can go full-time (~¥80k/mo)'), () => ctl.setSupport(f, true), primary: true),
        if (f.supported) btn(tr('生活費を打ち切る', 'Stop covering his costs'), () => ctl.setSupport(f, false)),
      ]),
    );
  }
}
