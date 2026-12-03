import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/spirit.dart';
import '../game/goals.dart';
import '../game/living.dart';
import '../game/gym.dart';
import '../game/bonds.dart';
import '../game/ringsense.dart';
import '../game/visits.dart';
import '../game/review.dart';
import 'face.dart';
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
          btn(tr('生活費を出して専念させる（月8万円ほど）', 'Cover his living costs so he can go full-time (~￥80k/mo)'), () => ctl.setSupport(f, true), primary: true),
        if (f.supported) btn(tr('生活費を打ち切る', 'Stop covering his costs'), () => ctl.setSupport(f, false)),
      ]),
    );
  }
}

/// ジムの仲間：関係の印と仲の良さ
class MatesBox extends StatelessWidget {
  const MatesBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final list = ctl.game.mates(f);
    if (list.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(tr('ジムの仲間', 'Gym mates'), style: ts(13, w: FontWeight.w700, c: C.gold)),
          const Spacer(),
          Text(tr('ジムの空気：${ctl.game.gymMoodText}', 'Gym mood: ${ctl.game.gymMoodText}'), style: ts(11, c: C.faint)),
        ]),
        const SizedBox(height: 6),
        for (final (o, b, r) in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Face(seed: o.faceSeed, art: o.face, size: 28),
              const SizedBox(width: 8),
              SizedBox(width: 80, child: Text(o.shortName, style: ts(13, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              if (b != null) Chip2(b.label, color: b == Bond.bad ? C.redDeep : b == Bond.friend || b == Bond.rival ? const Color(0xFF5A4A1E) : C.surface2),
              const SizedBox(width: 8),
              Expanded(child: Meter(value: (r + 100) / 200, color: r >= 30 ? C.good : r <= -30 ? C.warn : C.sub, height: 6)),
            ]),
          ),
        Text(tr('仲は、一緒にスパーをする・同じトレーナーにつく・勝ちを喜び合うと深まる。1人だけひいきすると、ほかの子との仲が下がる', 'Bonds grow through sparring, sharing a coach and celebrating wins. Favouring one fighter strains the others'),
            style: ts(11, c: C.faint, h: 1.45)),
      ]),
    );
  }
}

/// スパーの相手を選ぶ（練習のタブ）
class SparBox extends StatelessWidget {
  const SparBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final pool = [for (final o in g.fighters) if (o.id != f.id && o.licensed) o];
    if (pool.isEmpty) return const SizedBox.shrink();
    final chosen = (f.x['spp'] as num?)?.toInt();
    final now = g.sparPartner(f);
    final next = g.nextFixture(f);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('スパーの日の相手${chosen == null ? '（トレーナーが選んでいる：${now?.shortName ?? 'なし'}）' : ''}', 'Sparring partner${chosen == null ? ' (coach picks: ${now?.shortName ?? 'none'})' : ''}'), style: ts(12, c: C.sub)),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 4, children: [
          ChoiceChip(
            label: Text(tr('トレーナーに任せる', 'Coach decides'), style: ts(12, w: FontWeight.w700, c: chosen == null ? Colors.white : C.text)),
            selected: chosen == null,
            selectedColor: C.redDeep,
            backgroundColor: C.surface2,
            showCheckmark: false,
            onSelected: (_) => ctl.setSparPartner(f, null),
          ),
          for (final o in pool)
            ChoiceChip(
              label: Text('${o.shortName} ${o.ovr}${next != null && o.style == next.opp.style ? tr('・次の相手と同じ型', ' · same style as next opp') : ''}', style: ts(12, w: FontWeight.w700, c: chosen == o.id ? Colors.white : C.text)),
              selected: chosen == o.id,
              selectedColor: C.redDeep,
              backgroundColor: C.surface2,
              showCheckmark: false,
              onSelected: (_) => ctl.setSparPartner(f, o),
            ),
        ]),
        Text(tr('強い相手ほど伸びるが疲れる。次の相手と同じ型の選手と組むと、その試合で少し有利。不仲の相手とは怪我をしやすい', "Stronger partners mean bigger gains and more fatigue. Sparring someone with the next opponent's style helps a little in that fight. Bad blood leads to injuries"),
            style: ts(11, c: C.faint, h: 1.45)),
      ]),
    );
  }
}

/// リングで分かったこと（試合で分かった素質）
class RingBox extends StatelessWidget {
  const RingBox({super.key, required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final k = f.ringKnown.where(f.hasRing).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: k.isEmpty
          ? Text(tr('まだ分からない。試合の中で見えてくる', 'Nothing yet. It shows in the ring'), style: ts(12, c: C.faint))
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final t in k)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Chip2(t.label, color: t.good ? const Color(0xFF5A4A1E) : C.redDeep),
                    const SizedBox(width: 8),
                    Expanded(child: Text(t.effect, style: ts(12, c: C.sub))),
                  ]),
                ),
            ]),
    );
  }
}

/// 出稽古と練習相手（練習のタブ）
class VisitBox extends StatelessWidget {
  const VisitBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final now = g.visitOf(f);
    final p = g.partnerNow;
    Widget row(String title, String desc, String? block, VoidCallback on, String cost) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$title${cost.isEmpty ? '' : '（$cost）'}', style: ts(13, w: FontWeight.w700)),
                Text(block ?? desc, style: ts(11, c: block == null ? C.sub : C.warn, h: 1.4)),
              ]),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: block == null ? on : null,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), side: BorderSide(color: block == null ? C.gold : C.line)),
              child: Text(tr('決める', 'Go'), style: ts(12, w: FontWeight.w700, c: block == null ? C.gold : C.faint)),
            ),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (now != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(tr('今週は${now.ja}へ出稽古（3日がスパー）', 'This week: sparring at ${now.en} (three days)'), style: ts(12, w: FontWeight.w700, c: C.gold))),
        if (p != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(tr('${p.ja}が来ている', '${p.en} is in the gym'), style: ts(12, w: FontWeight.w700, c: C.gold))),
        for (final v in Visit.values) row(tr('出稽古：${v.ja}', 'Spar at ${v.en}'), v.desc, g.visitBlock(f, v), () => ctl.goVisit(f, v), v.cost == 0 ? '' : yen(v.cost)),
        for (final q in Partner.values) row(tr('呼ぶ：${q.ja}（2週間）', 'Bring in: ${q.en} (2 weeks)'), q.desc, g.partnerBlock(q, f), () => ctl.callPartner(q, f), yen(q.cost)),
      ]),
    );
  }
}

/// トレーナーの週評（練習のタブの一番上）
class ReviewBox extends StatelessWidget {
  const ReviewBox({super.key, required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    if (f.weekReview.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.goldEdge),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.record_voice_over_outlined, size: 18, color: C.gold),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('${f.reviewer}の週評', '${f.reviewer}: this week'), style: ts(11, c: C.faint)),
            Text('「${f.weekReview}」', style: ts(13, w: FontWeight.w700, h: 1.45)),
          ]),
        ),
      ]),
    );
  }
}

/// ホームの「今週の練習」：選手ごとに週評を1行
class WeekReviews extends StatelessWidget {
  const WeekReviews({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final list = [for (final f in ctl.game.fighters) if (f.weekReview.isNotEmpty) f];
    if (list.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final f in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 64, child: Text(f.shortName, style: ts(13, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              Expanded(child: Text(f.weekReview, style: ts(12, c: C.sub, h: 1.4))),
            ]),
          ),
      ]),
    );
  }
}
