import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/world.dart';
import '../game/lang.dart';
import '../game/game.dart';
import '../game/gym.dart';
import '../game/persona.dart';
import '../game/training.dart';
import '../game/stats.dart';
import 'controller.dart';
import 'face.dart';
import 'injury_sheet.dart';
import 'match_sheet.dart';
import '../game/match.dart';
import 'rest_box.dart';
import 'theme.dart';
import '../game/twilight.dart';
import 'spirit_ui.dart';
import 'life_tab.dart';
import '../game/routine.dart';
import '../game/craft.dart';
import '../game/ringcraft.dart';
import 'booking_ui.dart';
import 'legacy_ui.dart';
import '../game/review.dart';
import '../game/spirit.dart';
import 'fighter_strip.dart';
import 'trip_sheet.dart';

void openFighter(BuildContext context, GameController ctl, int id) {
  ctl.openedFighter();
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FighterScreen(ctl: ctl, id: id)));
}

const _days = [['月', 'Mon'], ['火', 'Tue'], ['水', 'Wed'], ['木', 'Thu'], ['金', 'Fri'], ['土', 'Sat']];

/// 選手の詳しい画面：能力（攻め・守り・体・頭と心）・状態・伸びしろ・性格・週の献立
class FighterScreen extends StatelessWidget {
  const FighterScreen({super.key, required this.ctl, required this.id});
  final GameController ctl;
  final int id;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ctl,
        builder: (context, _) {
          final f = ctl.game.fighter(id);
          if (f == null) return const Scaffold();
          final trainer = ctl.game.trainerOf(f);
          // 畳んだ見出しの下に行が隠れないよう、各タブは見出しの分だけ下げて始める
          Widget tab(List<Widget> c) => Builder(
                builder: (ctx) => CustomScrollView(slivers: [
                  SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(ctx)),
                  SliverPadding(padding: const EdgeInsets.only(bottom: 32), sliver: SliverList(delegate: SliverChildListDelegate(c))),
                ]),
              );
          return DefaultTabController(
            length: 5,
            child: Scaffold(
              appBar: AppBar(
                backgroundColor: C.bg,
                title: Text(f.fullName, style: ts(17, w: FontWeight.w700), overflow: TextOverflow.ellipsis),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Text(tr('総合 ', 'OVR '), style: ts(11, c: C.sub)),
                      Text('${f.ovr}', style: ts(18, w: FontWeight.w700, c: f.overall >= 14 ? C.gold : C.text)),
                    ]),
                  ),
                ],
              ),
              // 上の顔と数字は下へ送ると畳まれ、タブの見出しだけが上に残る
              body: NestedScrollView(
                headerSliverBuilder: (context, _) => [
                  SliverToBoxAdapter(
                    child: Column(children: [
                      _Top(f: f),
                      FighterStrip(g: ctl.game, f: f),
                      _Standing(ctl: ctl, f: f),
                      const SizedBox(height: 6),
                    ]),
                  ),
                  SliverOverlapAbsorber(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context), sliver: SliverPersistentHeader(pinned: true, delegate: _TabsHeader(TabBar(
                  labelStyle: ts(13, w: FontWeight.w700),
                  unselectedLabelStyle: ts(13),
                  labelColor: C.text,
                  unselectedLabelColor: C.sub,
                  indicatorColor: C.red,
                  dividerColor: C.line,
                  // 5つを均等に並べると、既定の左右16の余白では英語（Ratings・Training・Manage）が切れる（2026-12-04）
                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                  tabs: [Tab(text: tr('様子', 'Status')), Tab(text: tr('能力', 'Ratings')), Tab(text: tr('練習', 'Training')), Tab(text: tr('扱い', 'Manage')), Tab(text: tr('歩み', 'Story'))],
                )))),
                ],
                body: TabBarView(children: [
                    // 様子：次の試合・状態・型
                    tab([
                      _FightPlan(ctl: ctl, f: f),
                      _Condition(ctl: ctl, g: ctl.game, f: f),
                      BookingBox(ctl: ctl, f: f),
                      DestinedBox(ctl: ctl, f: f),
                      if (f.resting || !f.talked || f.moodWeeks != 0)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: RestBox(ctl: ctl, f: f)),
                      GoalChoiceBox(ctl: ctl, f: f),
                      ReasonBox(f: f),
                      MemoBox(f: f),
                      MatesBox(ctl: ctl, f: f),
                      SectionTitle(tr('戦い方の型', 'Fighting style')),
                      _StyleBox(ctl: ctl, f: f),
                    ]),
                    // 能力：能力・性格・体の傷み
                    tab([
                      SectionTitle(tr('能力', 'Ratings'), trailing: Text(tr('↑先週上がった・＋この4週の伸び', '↑ rose last week · + last 4 wk'), style: ts(11, c: C.faint))),
                      for (final g in StatGroup.values) _Group(f: f, group: g),
                      SectionTitle(tr('リングで分かったこと', 'Learned in the ring'), trailing: Text(tr('試合の中で分かる', 'Revealed in fights'), style: ts(11, c: C.faint))),
                      RingBox(f: f),
                      SectionTitle(tr('性格', 'Personality'), trailing: Text(tr('付き合ううちに分かる', 'Revealed over time'), style: ts(11, c: C.faint))),
                      for (final t in f.traits.where(f.traitsKnown.contains))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Row(children: [
                            Chip2(t.label, color: C.surface2),
                            const SizedBox(width: 10),
                            Expanded(child: Text(t.desc, style: ts(12, c: C.sub))),
                          ]),
                        ),
                      if (f.traits.any((t) => !f.traitsKnown.contains(t)))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Row(children: [
                            const Chip2('？', color: C.surface2, fg: C.faint),
                            const SizedBox(width: 10),
                            Expanded(child: Text(tr('まだ分からない性格がある', 'There is more to him you have not seen yet'), style: ts(12, c: C.faint))),
                          ]),
                        ),
                      if (f.conductKnown)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Row(children: [
                            Chip2(tr('素行 ${f.conductLabel}', 'Conduct: ${f.conductLabel}'), color: C.surface2),
                            const SizedBox(width: 10),
                            Expanded(child: Text(f.conduct == 0 ? tr('反則はまずしない', 'Almost never fouls') : f.conduct == 2 ? tr('反則が出やすい', 'Prone to fouling') : tr('ふつう', 'Normal'), style: ts(12, c: C.sub))),
                          ]),
                        ),
                      SectionTitle(tr('見抜かれやすい癖', 'Habits opponents can read'), trailing: Text(tr('ビデオとシャドーで直る', 'Film and shadowboxing fix them'), style: ts(11, c: C.faint))),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Text(f.quirks.isEmpty ? tr('目立つ癖はない', 'No obvious habits') : f.quirks.map((q) => '・${q.label}').join('\n'), style: ts(12, c: C.sub, h: 1.5)),
                      ),
                      SectionTitle(tr('体の傷み', 'Wear and tear'), trailing: Text(tr('医師の検査で分かる', 'Shown by a doctor'), style: ts(11, c: C.faint))),
                      _Parts(ctl: ctl, f: f),
                    ]),
                    // 練習：献立・技・合宿・減量
                    tab([
                      ReviewBox(f: f),
                      _Delegate(ctl: ctl, f: f),
                      SectionTitle(tr('先週の伸び', 'Last week\'s gains')),
                      _Gains(f: f),
                      SectionTitle(tr('週の献立', 'Weekly training'),
                          trailing: Text(trainer == null ? tr('担当なし', 'No trainer') : tr('担当 ${trainer.fullName}', 'Coach ${trainer.fullName}'), style: ts(11, c: C.faint))),
                      if (f.away)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(tr('${f.camp!.ja}の最中（あと${f.campWeeks}週）。献立はお休み', 'Away at a ${f.camp!.en.toLowerCase()} (${f.campWeeks} wk left). No weekly training meanwhile'), style: ts(13, w: FontWeight.w700, c: C.gold)),
                        )
                      else if (f.sidelined)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.redDeep)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(tr('怪我で休み中（あと${f.injuryWeeks}週）', 'Out injured (${f.injuryWeeks} wk left)'), style: ts(15, w: FontWeight.w800, c: C.red)),
                            const SizedBox(height: 4),
                            Text(tr('${f.injuryJa}・${f.injCare.ja}。治るまで献立・技・合宿は止まる', '${f.injuryEn} · ${f.injCare.en}. Training, techniques and camps are on hold until he heals'), style: ts(12, c: C.sub, h: 1.5)),
                            const SizedBox(height: 8),
                            _InjuryLine(ctl: ctl, f: f),
                          ]),
                        )
                      else ...[
                        if (f.injured)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Text(tr('${f.injuryJa}を抱えたまま練習している（伸びは落ち、悪化の恐れ）', 'Training through a ${f.injuryEn.toLowerCase()} (slower gains, may get worse)'), style: ts(12, w: FontWeight.w700, c: C.warn)),
                          ),
                        _Menu(ctl: ctl, f: f),
                      SectionTitle(tr('スパーの相手', 'Sparring partner')),
                      SparBox(ctl: ctl, f: f),
                      SectionTitle(tr('出稽古・練習相手', 'Away sparring and partners')),
                      VisitBox(ctl: ctl, f: f),
                      ],
                      SectionTitle(tr('特殊練習', 'Special training')),
                      _Special(ctl: ctl, f: f),
                      SectionTitle(tr('減量の進め方', 'Weight cut'), trailing: Text(_cutInfo(ctl, f), style: ts(11, c: C.faint))),
                      _Cut(ctl: ctl, f: f),
                      if (ctl.game.nextFixture(f) != null) _CutPlanTable(ctl: ctl, f: f),
                    ]),
                    // 扱い：トレーナー・階級・引退
                    tab([
                      SectionTitle(tr('暮らし', 'Living')),
                      LivingBox(ctl: ctl, f: f),
                      PromiseBox(ctl: ctl, f: f),
                      SectionTitle(tr('ジムでの扱い', 'Management')),
                      _Manage(ctl: ctl, f: f),
                    ]),
                    // 歩み：年表・名場面・戦績表
                    LifeTab(ctl: ctl, f: f, wrap: tab),
                  ]),
              ),
            ),
          );
        },
      );
}

/// 選手の画面のタブの見出し（畳んだ後も上に残す）
class _TabsHeader extends SliverPersistentHeaderDelegate {
  _TabsHeader(this.bar);
  final TabBar bar;
  @override
  double get minExtent => bar.preferredSize.height;
  @override
  double get maxExtent => bar.preferredSize.height;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Container(color: C.bg, child: bar);
  @override
  bool shouldRebuild(_TabsHeader old) => true;
}

class _Top extends StatelessWidget {
  const _Top({required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Face(seed: f.faceSeed, art: f.face, size: 72, hurt: f.injured),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 4, children: [Chip2(f.style.label, color: C.redDeep), Chip2(f.license.label), Chip2(f.stance.label), Chip2(weightClasses[f.cls].label)]),
              const SizedBox(height: 6),
              Text('${tr('${f.age}歳', 'Age ${f.age}')}・${tr('身長${f.heightCm.round()}cm', '${f.heightCm.round()} cm')}・${tr('リーチ${f.reachCm.round()}cm', 'reach ${f.reachCm.round()} cm')}', style: ts(12, c: C.sub)),
              Text('${tr('普段 ${f.walkKg.toStringAsFixed(1)}kg', 'Walks at ${f.walkKg.toStringAsFixed(1)} kg')}・${tr('伸びる時期 ${f.growthText}', 'Bloomer: ${f.growthText}')}', style: ts(12, c: C.sub)),
              Text(f.record, style: ts(13, w: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('「${f.reason.line}」', style: ts(13, c: C.gold, h: 1.4)),
            ]),
          ),
          Column(children: [
            Text('${f.ovr}', style: ts(30, w: FontWeight.w700, c: f.overall >= 14 ? C.gold : C.text)),
            Text(tr('総合', 'OVR'), style: ts(10, c: C.faint)),
            const SizedBox(height: 6),
            Text(f.potentialText, style: ts(15, w: FontWeight.w700, c: C.sub)),
            Text(tr('伸びしろ', 'Potential'), style: ts(10, c: C.faint)),
          ]),
        ]),
      );
}

class _Condition extends StatelessWidget {
  const _Condition({required this.ctl, required this.g, required this.f});
  final GameController ctl;
  final Game g;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    Widget row(String label, double v, Color c, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            SizedBox(width: 92, child: Text(label, style: ts(12, c: C.sub))),
            Expanded(child: Meter(value: v, color: c, height: 7)),
            SizedBox(width: 44, child: Text(text, textAlign: TextAlign.right, style: ts(12, w: FontWeight.w700))),
          ]),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: cardDeco(),
      child: Column(children: [
        if (f.injured) Padding(padding: const EdgeInsets.only(bottom: 10), child: _InjuryLine(ctl: ctl, f: f)),
        if (!f.injured && f.strained)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              const Icon(Icons.report_problem_outlined, size: 18, color: C.warn),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(f.easeWeeks > 0 ? tr('${f.strainJa}。今週は軽めにする', '${f.strainEn}. Taking it easy this week') : tr('${f.strainJa}を訴えている。休ませないと怪我をしやすい', 'Reports ${f.strainEn}. Rest him or he may get hurt'),
                      style: ts(13, w: FontWeight.w700, c: C.warn))),
              if (f.easeWeeks == 0) TextButton(onPressed: () => ctl.ease(f), child: Text(tr('休ませる', 'Rest him'), style: ts(13, w: FontWeight.w700, c: C.red))),
            ]),
          ),
        row(tr('疲れ', 'Fatigue'), f.fatigue / 100, f.fatigue >= 70 ? C.red : f.fatigue >= 45 ? C.warn : C.good, f.fatigue.round().toString()),
        row(tr('会長への信頼', 'Trust in you'), f.trust / 100, C.gold, f.trust.round().toString()),
        row(tr('やる気', 'Motivation'), f.motivation / 100, f.motivation < 30 ? C.red : const Color(0xFF6FA8DC), f.motivation.round().toString()),
        row(tr('打たれた蓄積', 'Career damage'), f.wear / 100, const Color(0xFF8C6B6B), f.wear.toStringAsFixed(0)),
        row(tr('人気', 'Popularity'), f.fans / 100, C.gold, f.fans.round().toString()),
        if (f.mentor >= 0 && g.fighter(f.mentor) != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              SizedBox(width: 92, child: Text(tr('先輩', 'Senior'), style: ts(12, c: C.sub))),
              Expanded(child: Text('${g.fighter(f.mentor)!.fullName}${g.beltsOf(g.fighter(f.mentor)!).isNotEmpty ? tr('（王者。背中を見て伸びる）', ' (a champion — he learns by watching)') : ''}', style: ts(12, w: FontWeight.w700))),
            ]),
          ),
      ]),
    );
  }
}

String _cutInfo(GameController ctl, Fighter f) {
  final kg = ctl.game.cutKg(f);
  return kg <= 0 ? tr('減量はいらない', 'No cut needed') : tr('落とす重さ ${kg.toStringAsFixed(1)}kg', 'Cutting ${kg.toStringAsFixed(1)} kg');
}

class _StyleBox extends StatelessWidget {
  const _StyleBox({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    String names(List<Style> l) => l.isEmpty ? tr('特になし', 'None in particular') : l.map((s) => s.label).join(tr('・', ', '));
    Widget line(String label, String v, Color c) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 72, child: Text(label, style: ts(12, c: C.sub))),
            Expanded(child: Text(v, style: ts(12, w: FontWeight.w700, c: c, h: 1.4))),
          ]),
        );
    final keys = f.style.keys.keys.map((s) => s.label(f.stance)).join(tr('・', ', '));
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(f.style.label, style: ts(16, w: FontWeight.w800)),
        Text(f.style.desc, style: ts(12, c: C.sub, h: 1.4)),
        const SizedBox(height: 4),
        line(tr('伸びやすい', 'Grows'), keys.isEmpty ? tr('満遍なく', 'Evenly') : keys, C.text),
        line(tr('得意な相手', 'Good vs'), names(beatsOf(f.style)), C.good),
        line(tr('苦手な相手', 'Bad vs'), names(losesTo(f.style)), C.warn),
        if (f.natStyle != f.style) line(tr('生まれつき', 'Natural'), f.natStyle.label, C.faint),
        const SizedBox(height: 8),
        if (f.aimStyle != null) ...[
          Text(tr('${f.aimStyle!.ja}へ寄せている（${f.styleProgress.clamp(0, 100).round()}%）', 'Shifting to ${f.aimStyle!.en} (${f.styleProgress.clamp(0, 100).round()}%)'), style: ts(12, w: FontWeight.w700, c: C.gold)),
          const SizedBox(height: 4),
          Meter(value: f.styleProgress / 100, color: C.gold),
          const SizedBox(height: 4),
          Text(tr('${f.aimStyle!.ja}の伸びやすい能力の練習とシャドーで進む${f.aimStyle == f.natStyle ? '（生まれつきの向きなので早い）' : ''}', 'Train the ${f.aimStyle!.en}\'s key ratings and shadowbox to progress${f.aimStyle == f.natStyle ? ' (his natural style, so faster)' : ''}'), style: ts(11, c: C.faint, h: 1.4)),
        ],
        const SizedBox(height: 6),
        OutlinedButton(
          onPressed: () => _pickAim(context),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38), side: const BorderSide(color: C.line)),
          child: Text(f.aimStyle == null ? tr('別の型へ寄せる', 'Shift his style') : tr('寄せる型を変える', 'Change target style'), style: ts(12, w: FontWeight.w700)),
        ),
      ]),
    );
  }

  void _pickAim(BuildContext context) {
    showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: ListView(shrinkWrap: true, children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(tr('寄せる型', 'Target style'), style: ts(17, w: FontWeight.w700))),
            if (f.aimStyle != null)
              ListTile(
                leading: const Icon(Icons.close, color: C.sub),
                title: Text(tr('寄せるのをやめる', 'Stop shifting'), style: ts(14, w: FontWeight.w700)),
                onTap: () {
                  ctl.setAim(f, null);
                  Navigator.of(ctx).pop();
                },
              ),
            for (final s in Style.values.where(f.canAim))
              ListTile(
                title: Text('${s.label}${s == f.natStyle ? tr('（生まれつきの向き）', ' (natural)') : ''}', style: ts(14, w: FontWeight.w700, c: s == f.aimStyle ? C.red : C.text)),
                subtitle: Text(s.desc, style: ts(12, c: C.sub)),
                onTap: () {
                  ctl.setAim(f, s);
                  Navigator.of(ctx).pop();
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Text(tr('変則型は生まれつきの選手だけ', 'Unorthodox can\'t be taught'), style: ts(11, c: C.faint)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Special extends StatelessWidget {
  const _Special({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('決め技（${f.techs.length}/${f.techCap}つ。才能とハートで覚えられる数が決まる）', 'Signature techniques (${f.techs.length}/${f.techCap}; talent and heart decide how many)'), style: ts(12, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 6),
        if (f.techs.isEmpty) Text(tr('まだない', 'None yet'), style: ts(12, c: C.faint)),
        for (final t in f.techs)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Chip2(t.label, color: f.techStage(t) == 3 ? C.gold : C.redDeep, fg: f.techStage(t) == 3 ? const Color(0xFF241A06) : Colors.white),
                const SizedBox(width: 8),
                Text(stageLabel(f.techStage(t)), style: ts(12, w: FontWeight.w700, c: f.techStage(t) == 3 ? C.gold : f.techStage(t) == 1 ? C.warn : C.text)),
                const SizedBox(width: 8),
                if (f.techStage(t) < 3) Expanded(child: Meter(value: f.techNext(t).clamp(0.0, 1.0), color: C.gold, height: 5)) else const Spacer(),
              ]),
              Text(f.techStage(t) == 1
                      ? tr('${t.desc}。技の練習か試合で3回決めると「使える」', '${t.desc}. Drill it or land it 3 times to make it usable')
                      : f.techStage(t) == 2
                          ? tr('${t.desc}。試合で8回決めると「得意」（あと${8 - f.techLands(t)}回）', '${t.desc}. Land it 8 times in fights to make it his signature (${8 - f.techLands(t)} to go)')
                          : tr('${t.desc}。代名詞の技（1.25倍）', '${t.desc}. His signature (×1.25)'),
                  style: ts(11, c: C.sub, h: 1.4)),
            ]),
          ),
        if (f.learning != null) ...[
          const SizedBox(height: 4),
          Text(tr('「${f.learning!.ja}」を練習中（${f.techProgress.round()}%）。献立に「技」を入れると進む', 'Learning the ${f.learning!.en} (${f.techProgress.round()}%). Put "Tech" in the plan'), style: ts(12, w: FontWeight.w700, c: C.gold, h: 1.4)),
          const SizedBox(height: 4),
          Meter(value: f.techProgress / 100, color: C.gold),
        ],
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _pickTech(context),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38), side: const BorderSide(color: C.line)),
          child: Text(tr('覚える技を選ぶ', 'Choose a technique'), style: ts(12, w: FontWeight.w700)),
        ),
        const Divider(height: 24),
        Text(tr('合宿・出稽古', 'Camps'), style: ts(12, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 6),
        for (final c in Camp.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${c.label}（${tr('${c.weeks}週', '${c.weeks} wk')}・${yen(c.cost)}）', style: ts(13, w: FontWeight.w700)),
                  Text(c.desc, style: ts(11, c: C.sub, h: 1.4)),
                ]),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: g.canCamp(f, c) ? () => ctl.startCamp(f, c) : null,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), side: const BorderSide(color: C.line)),
                child: Text(tr('行かせる', 'Send'), style: ts(12, w: FontWeight.w700)),
              ),
            ]),
          ),
        Text(tr('試合が近い・怪我・お金が足りないときは行けない', 'Not possible with a fight coming, an injury, or too little money'), style: ts(11, c: C.faint)),
      ]),
    );
  }

  void _pickTech(BuildContext context) {
    showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: ListView(shrinkWrap: true, children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(tr('覚える技（全${Tech.values.length}・派手な技は決まると大きいが外すと打たれる）', 'Techniques (${Tech.values.length}; flashy ones hit big but leave you open)'), style: ts(15, w: FontWeight.w700))),
            for (final t in Tech.values)
              ListTile(
                enabled: f.canLearn(t),
                title: Text('${t.label}${t.flashy ? tr('★', ' ★') : ''}${f.techs.contains(t) ? tr('（覚えた）', ' (learned)') : t.styles.contains(f.style) ? tr('（型に合う）', ' (suits his style)') : ''}', style: ts(14, w: FontWeight.w700, c: f.canLearn(t) ? C.text : C.faint)),
                subtitle: Text('${t.desc}\n${tr('要る能力', 'Needs')}：${t.needs.entries.map((e) => '${e.key.label(f.stance)} ${e.value}').join(tr('・', ', '))}', style: ts(11, c: C.sub, h: 1.4)),
                isThreeLine: true,
                onTap: () {
                  ctl.startLearning(f, t);
                  Navigator.of(ctx).pop();
                },
              ),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }
}

class _Cut extends StatelessWidget {
  const _Cut({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            for (final p in CutPlan.values)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: p != CutPlan.water ? 6 : 0),
                  child: InkWell(
                    onTap: () => ctl.setCut(f, p),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: f.cutPlan == p ? C.redDeep : C.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: f.cutPlan == p ? C.red : C.line),
                      ),
                      child: Text(p.label, style: ts(12, w: FontWeight.w700), textAlign: TextAlign.center),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          Text(f.cutPlan.desc, style: ts(12, c: C.sub, h: 1.45)),
        ]),
      );
}

class _Parts extends StatelessWidget {
  const _Parts({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final known = f.partsKnown(g.week);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (f.retireAdvised)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(tr('医師が引退を勧めている。続けるかは会長が決める', 'The doctor advises retirement. Whether he goes on is your call'), style: ts(13, w: FontWeight.w700, c: C.red, h: 1.4)),
          ),
        if (known)
          for (final p in Part.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                SizedBox(width: 72, child: Text(p.label, style: ts(12, c: C.sub))),
                SizedBox(width: 64, child: Text(partLevel(f.parts[p]!), style: ts(12, w: FontWeight.w700, c: f.parts[p]! >= 35 ? C.warn : C.text))),
                Expanded(child: Text(f.parts[p]! >= 15 ? p.desc : '', style: ts(11, c: C.faint))),
              ]),
            )
        else
          Text(tr('拳・目の上・あご・腰・目の奥の傷みは、医師に診てもらうと分かる（半年有効）', 'Hands, brows, chin, back and eyes — a doctor can tell you (valid for six months)'), style: ts(12, c: C.sub, h: 1.45)),
        const SizedBox(height: 6),
        OutlinedButton(
          onPressed: g.gym.money < Game.doctorCost ? null : () => ctl.doctorCheck(f),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.line)),
          child: Text(tr('医師の検査を受ける（${yenShort(Game.doctorCost)}）', 'See the doctor (${yenShort(Game.doctorCost)})'), style: ts(13, w: FontWeight.w700)),
        ),
      ]),
    );
  }
}

String yenShort(int v) => tr('${(v / 10000).toStringAsFixed(v % 10000 == 0 ? 0 : 1)}万円', '￥${(v / 1000).round()}k');

class _Group extends StatelessWidget {
  const _Group({required this.f, required this.group});
  final Fighter f;
  final StatGroup group;
  @override
  Widget build(BuildContext context) {
    final stats = Stat.values.where((s) => s.group == group).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(group.label, style: ts(12, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 6),
        for (final s in stats) _StatRow(f: f, s: s),
      ]),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.f, required this.s});
  final Fighter f;
  final Stat s;
  @override
  Widget build(BuildContext context) {
    final v = f.shownStat(s);
    final grew = f.lastUp.contains(s);
    final recent = (f.recentGain[s] ?? 0) * 5;
    // 高いほど色を濃く（80 以上は金、100 を超えると白く光る）
    final bg = v > 100 ? const Color(0xFFFFF1C9) : v >= 80 ? C.gold : Color.lerp(C.surface2, C.red, ((v - 5) / 75).clamp(0.0, 1.0))!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Expanded(child: Text(s.label(f.stance), style: ts(13))),
        SizedBox(
          width: 44,
          child: recent >= 0.05 ? Text('+${recent.toStringAsFixed(1)}', textAlign: TextAlign.right, style: ts(11, c: recent >= 0.75 ? C.good : C.faint)) : null,
        ),
        SizedBox(width: 18, child: grew ? const Icon(Icons.arrow_upward, size: 14, color: C.good) : null),
        Container(
          width: 38,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(5)),
          child: Text('$v', style: ts(15, w: FontWeight.w700, c: v >= 80 ? const Color(0xFF241A06) : C.text)),
        ),
      ]),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;

  @override
  Widget build(BuildContext context) {
    final load = f.menu.fold<int>(0, (a, t) => a + t.fatigue);
    final net = load - Fighter.weeklyRecovery;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var d = 0; d < 6; d++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: d < 5 ? 6 : 0),
                child: InkWell(
                  onTap: () => _pick(context, d),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 70,
                    decoration: BoxDecoration(
                      color: f.menu[d] == Train.rest ? C.surface : C.surface2,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: C.line),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(tr(_days[d][0], _days[d][1]), style: ts(11, c: C.faint)),
                        if (d > 0 && comboOf(f.menu[d - 1], f.menu[d]).$1 != 0)
                          Padding(padding: const EdgeInsets.only(left: 2), child: Icon(comboOf(f.menu[d - 1], f.menu[d]).$1 > 0 ? Icons.trending_up : Icons.warning_amber, size: 12, color: comboOf(f.menu[d - 1], f.menu[d]).$1 > 0 ? C.good : C.warn)),
                      ]),
                      const SizedBox(height: 4),
                      Icon(_icon(f.menu[d]), size: 20, color: f.menu[d] == Train.rest ? C.good : C.text),
                      const SizedBox(height: 2),
                      Text(f.menu[d].short, style: ts(11, w: FontWeight.w700), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
        for (var d = 1; d < 6; d++)
          if (comboOf(f.menu[d - 1], f.menu[d]).$1 != 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${comboOf(f.menu[d - 1], f.menu[d]).$1 > 0 ? tr('良い並び', 'Good pairing') : tr('注意', 'Careful')}・${tr(_days[d][0], _days[d][1])}：${tr(comboOf(f.menu[d - 1], f.menu[d]).$2, comboOf(f.menu[d - 1], f.menu[d]).$3)}', style: ts(11, c: comboOf(f.menu[d - 1], f.menu[d]).$1 > 0 ? C.good : C.warn, h: 1.4)),
            ),
        if (f.monotonyText.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(f.monotonyText, style: ts(11, c: C.warn, h: 1.4))),
        const SizedBox(height: 8),
        Text(
          tr('この献立の疲れ：${load >= 0 ? '+' : ''}$load、日曜の休みで−${Fighter.weeklyRecovery}、差し引き${net >= 0 ? '+' : ''}$net／週。疲れが80を超える日があると張り（怪我の前触れ）が出やすく、張りがあると疲れ50から怪我をしやすい。張りが出たら休ませる。',
              'This plan: ${load >= 0 ? '+' : ''}$load fatigue, Sunday off −${Fighter.weeklyRecovery}, net ${net >= 0 ? '+' : ''}$net/wk. Days above 80 fatigue bring on stiffness (an injury warning); once stiff, injuries come from 50. Rest him when it shows.'),
          style: ts(12, c: net > 8 ? C.warn : C.sub, h: 1.5),
        ),
        const SizedBox(height: 10),
        Text(tr('献立の方針', 'Training plan'), style: ts(12, w: FontWeight.w700, c: C.sub)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final p in TrainPlan.values)
            ChoiceChip(
              label: Text(p.label, style: ts(12, w: FontWeight.w700, c: p == f.plan ? Colors.white : C.text)),
              selected: p == f.plan,
              selectedColor: C.redDeep,
              backgroundColor: C.surface2,
              showCheckmark: false,
              onSelected: (_) => ctl.setPlan(f, p),
            ),
        ]),
        const SizedBox(height: 6),
        Text(
          f.plan == TrainPlan.manual
              ? tr('曜日を押して練習を選ぶ。方針を選ぶと、担当トレーナーが毎週組む', 'Tap a day to choose. Pick a plan and the coach builds it every week')
              : tr('${f.plan.desc}。担当トレーナーが毎週組み直す（技・型・疲れ・試合の3週前に合わせる）。曜日を押して直すと「自分で組む」に変わる',
                  '${f.plan.desc}. The coach rebuilds it weekly (for techniques, style, fatigue and the 3 weeks before a fight). Editing a day switches to your own plan'),
          style: ts(11, c: C.faint, h: 1.5),
        ),
      ]),
    );
  }

  IconData _icon(Train t) => switch (t) {
        Train.mitt => Icons.back_hand_outlined,
        Train.spar => Icons.sports_mma,
        Train.mass => Icons.people_outline,
        Train.shadow => Icons.accessibility_new,
        Train.road => Icons.directions_run,
        Train.bag => Icons.sports_handball,
        Train.weights => Icons.fitness_center,
        Train.defense => Icons.shield_outlined,
        Train.core => Icons.self_improvement,
        Train.video => Icons.ondemand_video,
        Train.tech => Icons.auto_awesome,
        Train.rest => Icons.bedtime_outlined,
        _ => Icons.gps_fixed, // 強化
      };

  /// 効き目の印（◎とても伸びる・○伸びる・△少し）
  static String _mark(double w) => w >= 1.2 ? '◎' : w >= 0.7 ? '○' : '△';

  /// 伸びしろが残っているか（トレーナーの見立て。伸びしろが分かってきてから出す）
  bool _hasRoom(Stat s) => f.potSeen >= 0.3 && f.ceil[s]! - f.stats[s]! >= 1.5;

  Widget _tile(BuildContext ctx, int day, Train t) {
    final effects = t.effects.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
    final room = t.isDrill && _hasRoom(t.drillStat!);
    return ListTile(
      leading: Icon(_icon(t), color: t == f.menu[day] ? C.red : C.text),
      title: Row(children: [
        Flexible(child: Text(t.label, style: ts(15, w: FontWeight.w700))),
        if (room) ...[const SizedBox(width: 6), Chip2(tr('伸びしろあり', 'Room to grow'), color: C.surface2, fg: C.good)],
      ]),
      subtitle: Text(
        t == Train.rest
            ? '${tr('疲れ', 'Fatigue')} ${t.fatigue}　${t.note}'
            : '${effects.isEmpty ? '' : '${effects.map((e) => '${e.key.label(f.stance)}${_mark(e.value)}').join(' ')}　'}${tr('疲れ', 'Fatigue')} +${t.fatigue}\n${t.note}',
        style: ts(12, c: C.sub, h: 1.4),
      ),
      trailing: t == f.menu[day] ? const Icon(Icons.check, color: C.red) : null,
      onTap: () {
        ctl.setMenu(f, day, t);
        Navigator.of(ctx).pop();
      },
    );
  }

  void _pick(BuildContext context, int day) {
    showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(tr('${_days[day][0]}曜の練習', '${_days[day][1]} training'), style: ts(17, w: FontWeight.w700)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(tr('◎とても伸びる　○伸びる　△少し', '◎ big gain　○ gain　△ a little'), style: ts(11, c: C.faint)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(tr('ふつうの練習（いくつかの能力に広く効く）', 'Standard (works several ratings)'), style: ts(13, w: FontWeight.w700, c: C.gold)),
          ),
          for (final t in Train.basics) _tile(ctx, day, t),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(tr('強化（能力を1つだけ大きく伸ばす）', 'Drills (one rating, big gain)'), style: ts(13, w: FontWeight.w700, c: C.gold)),
          ),
          for (final t in Train.drills) _tile(ctx, day, t),
          const SizedBox(height: 8),
        ]),
        ),
      ),
    );
  }
}


class _Standing extends StatelessWidget {
  const _Standing({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final belts = g.beltsOf(f);
    final ranks = [for (final t in Tier.values) if (g.rankOf(f, t) != null) tr('${t.ja}${g.rankOf(f, t)}位', '${t.en} #${g.rankOf(f, t)}')];
    final next = f.license == License.c ? tr('B級まであと${4 - f.winsInLicense}勝', '${4 - f.winsInLicense} wins to Class B') : f.license == License.b ? tr('A級まであと${2 - f.winsInLicense}勝', '${2 - f.winsInLicense} wins to Class A') : f.license == License.none ? tr('ライセンスなし', 'No license') : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Wrap(spacing: 6, runSpacing: 6, children: [
        for (final t in belts) Chip2(tr('${t.ja}王者', '${t.en} champion'), color: C.gold, fg: const Color(0xFF241A06)),
        if (belts.isEmpty && ranks.isEmpty) Chip2(tr('ランキング外', 'Unranked')),
        for (final r in ranks) Chip2(r, color: C.redDeep),
        if (next.isNotEmpty) Chip2(next),
        for (final h in f.honors) Chip2(tr(h.split('|').first, h.split('|').last), color: C.gold, fg: const Color(0xFF241A06)),
        if (g.winsToRanking(f) != null && f.licensed) Chip2(tr('${g.rankTier(f).ja}ランキングまであと約${g.winsToRanking(f)}勝', '~${g.winsToRanking(f)} wins to the ${g.rankTier(f).en} rankings'), color: C.surface2, fg: C.gold),
        if (f.resting) Chip2(tr('休養中（あと${f.restWeeks}週）', 'Resting (${f.restWeeks} wk)'), color: C.surface2, fg: C.good),
      ]),
    );
  }
}

class _Manage extends StatelessWidget {
  const _Manage({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final trainer = g.trainerOf(f);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (g.gym.trainers.length > 1)
          Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(tr('担当', 'Coach'), style: ts(12, c: C.sub)),
            for (final t in g.gym.trainers)
              ChoiceChip(
                label: Text('${t.name.familyJa.isEmpty ? t.fullName : (Lang.ja ? t.name.familyJa : t.name.familyEn)}（${t.focus.label}・${t.fighters.length}/3）', style: ts(12, w: FontWeight.w700, c: t == trainer ? Colors.white : C.text)),
                selected: t == trainer,
                selectedColor: C.redDeep,
                backgroundColor: C.surface2,
                showCheckmark: false,
                onSelected: (_) {
                  if (!ctl.assign(f, t)) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(tr('そのトレーナーは3人を見ていて手いっぱい', 'That coach already has three fighters'))));
                },
              ),
          ]),
        const SizedBox(height: 8),
        Row(children: [
          Text(tr('階級', 'Weight class'), style: ts(12, c: C.sub)),
          const SizedBox(width: 8),
          IconButton(
            onPressed: g.booked(f) || f.cls <= classRangeFor(f.walkKg).$1 ? null : () => _cls(context, f.cls - 1),
            icon: const Icon(Icons.remove_circle_outline, color: C.sub),
          ),
          Expanded(child: Text(weightClasses[f.cls].label, textAlign: TextAlign.center, style: ts(14, w: FontWeight.w700))),
          IconButton(
            onPressed: g.booked(f) || f.cls >= classRangeFor(f.walkKg).$2 ? null : () => _cls(context, f.cls + 1),
            icon: const Icon(Icons.add_circle_outline, color: C.sub),
          ),
        ]),
        Text(tr('上限 ${weightClasses[f.cls].limit}kg・普段 ${f.walkKg.toStringAsFixed(1)}kg・適正は${weightClasses[naturalClassFor(f.walkKg)].ja}。選べるのは${weightClasses[classRangeFor(f.walkKg).$1].ja}〜${weightClasses[classRangeFor(f.walkKg).$2].ja}。減量がきついと当日のスタミナが減る。階級を変えるとランキングの点が少し下がる。',
            'Limit ${weightClasses[f.cls].limit} kg · walks at ${f.walkKg.toStringAsFixed(1)} kg · natural class ${weightClasses[naturalClassFor(f.walkKg)].en}. Can fight from ${weightClasses[classRangeFor(f.walkKg).$1].en} to ${weightClasses[classRangeFor(f.walkKg).$2].en}. A hard cut drains stamina on fight night. Changing class costs some ranking points.'), style: ts(11, c: C.faint, h: 1.5)),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _advise(context),
          style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 42), side: const BorderSide(color: C.line)),
          child: Text(tr('引退を勧めてみる（受け止め方は人による）', 'Suggest retirement (he may not agree)'), style: ts(13, w: FontWeight.w700, c: C.sub)),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _retire(context),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), side: const BorderSide(color: C.line)),
              child: Text(tr('引退させる', 'Retire'), style: ts(13, w: FontWeight.w700, c: C.text)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: () => _release(context),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), side: const BorderSide(color: C.line)),
              child: Text(tr('契約を切る', 'Release'), style: ts(13, w: FontWeight.w700, c: C.red)),
            ),
          ),
        ]),
      ]),
    );
  }

  void _cls(BuildContext context, int cls) {
    if (!ctl.changeClass(f, cls)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('その階級には変えられない（適正の2つ下〜3つ上まで）', "He can't fight at that weight (two below to three above his natural class)"))));
    }
  }

  /// 引退：最後にもう一戦（花道）か、引退後の道を選ぶ
  Future<void> _retire(BuildContext context) async {
    final g = ctl.game;
    await showSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(tr('${f.shortName}の引退', '${f.shortName} retires'), style: tsH(19)),
          Text(tr('引退すると戻せない（1〜2年後に、本人が復帰を言い出すことはある）。歩んできた道で、選べる道が変わる', 'This is final (though he may ask to come back in a year or two). What he can do next depends on his career'), style: ts(11, c: C.faint, h: 1.45)),
          const SizedBox(height: 8),
          if (!g.booked(f))
            OutlinedButton(
              onPressed: () {
                ctl.farewell(f);
                Navigator.pop(ctx);
              },
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 46), side: const BorderSide(color: C.gold)),
              child: Text(tr('最後にもう一戦（地元で花道の試合を組む）', 'One last fight (a hometown send-off)'), style: ts(13, w: FontWeight.w700, c: C.gold)),
            ),
          const SizedBox(height: 6),
          for (final p in Path.values)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: OutlinedButton(
                onPressed: g.pathOk(f, p)
                    ? () {
                        ctl.retireTo(f, p);
                        Navigator.pop(ctx);
                        if (context.mounted) Navigator.pop(context);
                      }
                    : null,
                style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52), side: const BorderSide(color: C.line), alignment: Alignment.centerLeft),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.label, style: ts(13, w: FontWeight.w700, c: g.pathOk(f, p) ? C.text : C.faint)),
                  Text(g.pathOk(f, p) ? p.desc : tr('この道はまだ選べない', 'Not open to him'), style: ts(11, c: C.faint)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  void _advise(BuildContext context) {
    final r = ctl.adviseRetire(f);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(r)));
  }

  Future<void> _release(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(tr('${f.shortName}との契約を切りますか？', 'Release ${f.shortName}?'), style: ts(17, w: FontWeight.w700)),
        content: Text(tr('元に戻せない。決まっている試合も消える。', "This can't be undone. Scheduled fights are cancelled."), style: ts(14, h: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('やめる', 'Cancel'), style: ts(14, c: C.sub))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('契約を切る', 'Release'), style: ts(14, w: FontWeight.w700, c: C.red))),
        ],
      ),
    );
    if (ok == true) {
      ctl.release(f);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

/// 次の試合・プロテスト・試合を探す
class _FightPlan extends StatelessWidget {
  const _FightPlan({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final o = g.nextFixture(f);
    final offer = g.offers.where((x) => x.fighterId == f.id).toList();
    Widget box(List<Widget> c) => Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.all(12),
          decoration: cardDeco(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: c),
        );
    if (!f.licensed) {
      final w = g.nextTestWeek;
      return box([
        Text(tr('プロのライセンスがない', 'No pro license yet'), style: ts(14, w: FontWeight.w700)),
        Text(tr('プロテスト（筆記とスパーリング）に受かるとC級（4回戦）。受けられるのは16〜34歳、試合は17歳から。次のテストは${g.fightDay(w).replaceAll('（土）', '')}の週', 'Pass the pro test (written + sparring) for a Class C license. Ages 16–34; fights from 17. Next test: week of ${g.fightDay(w).replaceAll(' (Sat)', '')}'),
            style: ts(12, c: C.sub, h: 1.5)),
        const SizedBox(height: 6),
        if (f.testEntered)
          Text(tr('申し込み済み', 'Entered'), style: ts(13, w: FontWeight.w700, c: C.good))
        else
          OutlinedButton(
            onPressed: g.canEnterTest(f) ? () => ctl.enterTest(f) : null,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.line)),
            child: Text(f.age < 16 ? tr('16歳から受けられる', 'Eligible from 16') : f.age > 34 ? tr('34歳を過ぎて受けられない', 'Too old to take the test') : tr('プロテストに申し込む（${yen(Career.testFee)}）', 'Enter the pro test (${yen(Career.testFee)})'), style: ts(13, w: FontWeight.w700)),
          ),
      ]);
    }
    if (o != null) {
      return box([
        Text(tr('次の試合：${g.fightDay(o.week)}（あと${o.week - g.week}週）', 'Next fight: ${g.fightDay(o.week)} (in ${o.week - g.week} wk)'), style: ts(14, w: FontWeight.w700, c: C.red)),
        Text('${tr('対', 'vs')} ${o.opp.fullName}・${o.opp.record}・${o.opp.style.label}${o.title != null ? tr('・${o.title!.ja}王座', ' · ${o.title!.en} title') : ''}', style: ts(12, c: C.sub, h: 1.5)),
      ]);
    }
    if (offer.isNotEmpty) return box([Text(tr('試合の話が来ている（予定のタブで返事をする）', 'There is an offer waiting (answer on the Schedule tab)'), style: ts(13, w: FontWeight.w700, c: C.gold))]);
    if (f.age < 17) return box([Text(tr('17歳になるまで試合には出られない', 'He can fight once he turns 17'), style: ts(13, c: C.sub))]);
    return box([
      Text(tr('試合を組む', 'Make a fight'), style: ts(14, w: FontWeight.w700)),
      Text(tr('試合の話は2〜3か月前に届く。待たずに自分から申し込むこともできる', 'Offers come 2–3 months ahead. You can also set one up yourself'), style: ts(12, c: C.sub, h: 1.5)),
      const SizedBox(height: 6),
      if (ctl.game.asking(f))
        Text(tr('相手の陣営に申し込んでいる（1〜2週で返事）', 'Waiting for the other camp to reply (1–2 weeks)'), style: ts(13, w: FontWeight.w700, c: C.good))
      else
        FilledButton.icon(
          onPressed: () => showMatchSheet(context, ctl, f),
          icon: const Icon(Icons.person_search, size: 18),
          label: Text(tr('試合を組む', 'Make a fight'), style: ts(14, w: FontWeight.w700)),
          style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 44)),
        ),
      if (!ctl.game.asking(f))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: OutlinedButton.icon(
            onPressed: () => showTripSheet(context, ctl, f),
            icon: const Icon(Icons.flight_takeoff, size: 18, color: C.gold),
            label: Text(tr('海外遠征', 'Fight abroad'), style: ts(14, w: FontWeight.w700, c: C.gold)),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42), side: const BorderSide(color: C.gold)),
          ),
        ),
      const SizedBox(height: 4),
      Text(tr('ふつうの相手への申し込みと、ランキング上位・王者への挑戦を選べる。待っていれば向こうからも話が届く', 'Ask a regular opponent or challenge the rankings. Offers also come in if you wait'), style: ts(11, c: C.faint, h: 1.45)),
      const SizedBox(height: 8),
      Wrap(spacing: 0, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Padding(padding: const EdgeInsets.only(right: 8), child: Text(tr('試合の間隔', 'Fight pace'), style: ts(12, w: FontWeight.w700, c: C.sub))),
        for (final p in FightPace.values)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(p.label, style: ts(12, w: FontWeight.w700, c: p.index == f.paceIdx ? Colors.white : C.text)),
              selected: p.index == f.paceIdx,
              selectedColor: C.redDeep,
              backgroundColor: C.surface2,
              showCheckmark: false,
              onSelected: (_) => ctl.setPace(f, p),
            ),
          ),
      ]),
      Text(FightPace.values[f.paceIdx].desc, style: ts(11, c: C.faint, h: 1.45)),
    ]);
  }
}

/// 減量の予定の表（試合が決まっているとき）
class _CutPlanTable extends StatelessWidget {
  const _CutPlanTable({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final o = g.nextFixture(f)!;
    final rows = g.cutSchedule(f, o);
    final pace = g.cutPace(f, o);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(pace, style: ts(12, h: 1.5, c: pace.contains(tr('無理', 'too much')) ? C.warn : C.text)),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (w, kg) in rows.where((r) => r.$1 >= o.week - 8))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(color: w == o.week ? C.redDeep : C.surface2, borderRadius: BorderRadius.circular(6)),
                child: Column(children: [
                  Text(w == o.week ? tr('計量', 'Weigh-in') : tr('${o.week - w}週前', '${o.week - w} wk'), style: ts(10, c: C.faint)),
                  Text('${kg.toStringAsFixed(1)}kg', style: ts(12, w: FontWeight.w700)),
                ]),
              ),
          ]),
          const SizedBox(height: 4),
          Text(tr('普段の体重から8%までは無理なく落とせる。それより重いと当日のスタミナが落ちる', 'Up to 8% below walking weight is manageable. More than that costs stamina on the night'), style: ts(11, c: C.faint, h: 1.4)),
        ],
      ]),
    );
  }
}

/// 先週の伸び（よく伸びた順）
class _Gains extends StatelessWidget {
  const _Gains({required this.f});
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final list = f.lastGain.entries.where((e) => e.value * 5 >= 0.05).toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = list.fold<double>(0, (a, e) => a + e.value);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: list.isEmpty
          ? Text(
              f.resting || f.injured
                  ? tr('休んでいたので伸びはなし', 'No gains while resting')
                  : f.gainLog.isEmpty
                      ? tr('まだ記録がない（1週進めると出る）', 'Nothing yet (shows after a week)')
                      : Stat.values.where((s) => f.ceil[s]! - f.stats[s]! < 0.3).length >= Stat.values.length - 3
                          ? tr('伸びしろをほぼ使い切った。ここからは試合の経験と技で伸ばす', 'He has almost reached his ceiling. From here, fights and techniques make the difference')
                          : tr('先週は伸びがなかった', 'No gains last week'),
              style: ts(12, c: C.faint))
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final e in list.take(8))
                  Chip2('${e.key.label(f.stance)} +${(e.value * 5).toStringAsFixed(1)}', color: f.lastUp.contains(e.key) ? C.redDeep : C.surface2, fg: f.lastUp.contains(e.key) ? Colors.white : C.text),
              ]),
              const SizedBox(height: 4),
              Text(tr('合計 +${(total * 5).toStringAsFixed(1)}（赤は数字が上がった能力）', 'Total +${(total * 5).toStringAsFixed(1)} (red: rating went up)'), style: ts(11, c: C.faint)),
            ]),
    );
  }
}

/// 怪我の行：何の怪我か・あと何週・治し方（未定なら選ぶボタン）
class _InjuryLine extends StatelessWidget {
  const _InjuryLine({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) => Row(children: [
        const Icon(Icons.healing, size: 18, color: C.red),
        const SizedBox(width: 6),
        Expanded(
          child: Text(tr('${f.injuryJa}・あと${f.injuryWeeks}週${f.injCare == InjuryCare.undecided ? '' : '（${f.injCare.ja}）'}', '${f.injuryEn} · ${f.injuryWeeks} wk${f.injCare == InjuryCare.undecided ? '' : ' (${f.injCare.en})'}'),
              style: ts(13, w: FontWeight.w700, c: C.red)),
        ),
        if (f.injCare == InjuryCare.undecided || f.injCare == InjuryCare.push)
          FilledButton(
            onPressed: () => showCareSheet(context, ctl, f),
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
            child: Text(f.injCare == InjuryCare.push ? tr('治し方を変える', 'Change treatment') : tr('治し方を選ぶ', 'Choose treatment'), style: ts(13, w: FontWeight.w700)),
          ),
      ]);
}

/// 育成をトレーナーに任せるスイッチ
class _Delegate extends StatelessWidget {
  const _Delegate({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final t = ctl.game.trainerOf(f);
    final own = [
      if (f.owns(Fighter.ownMenu)) tr('献立', 'training'),
      if (f.owns(Fighter.ownTech)) tr('技', 'technique'),
      if (f.owns(Fighter.ownAim)) tr('型', 'style'),
      if (f.owns(Fighter.ownCut)) tr('減量', 'weight cut'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
      color: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: f.delegated ? C.gold : C.line)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwitchListTile(
          value: f.delegated,
          onChanged: t == null ? null : (v) => ctl.setDelegated(f, v),
          activeThumbColor: C.gold,
          title: Text(tr('育成をトレーナーに任せる', 'Leave his development to the coach'), style: ts(14, w: FontWeight.w700)),
          subtitle: Text(
            t == null
                ? tr('担当トレーナーがいないので任せられない', 'No coach assigned')
                : tr('担当 ${t.fullName}（${t.spec.ja}・${t.temper.ja}）が献立・技・型・減量・合宿を決め、月の終わりに報告する。試合の組み方は会長',
                    'Coach ${t.fullName} (${t.spec.en}, ${t.temper.en.toLowerCase()}) decides training, techniques, style, weight cuts and camps, and reports monthly. You still book the fights'),
            style: ts(11, c: C.sub, h: 1.45),
          ),
        ),
        if (f.delegated && own.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 6),
            child: Row(children: [
              Expanded(child: Text(tr('会長が決めた項目：${own.join('・')}', 'You decided: ${own.join(', ')}'), style: ts(11, c: C.gold))),
              TextButton(onPressed: () => ctl.setDelegated(f, true), child: Text(tr('トレーナーに戻す', 'Hand back'), style: ts(12, w: FontWeight.w700, c: C.red))),
            ]),
          ),
        SwitchListTile(
          value: f.cornerDelegated,
          onChanged: t == null ? null : (v) => ctl.setCornerDelegated(f, v),
          activeThumbColor: C.gold,
          title: Text(tr('試合のセコンドもトレーナーに任せる', 'Let the coach work the corner too'), style: ts(14, w: FontWeight.w700)),
          subtitle: Text(tr('試合を見るときも、合間の手当てと言葉をトレーナーが決める。結果だけのときは、いつも担当がセコンドにつく（セコンドの腕が高いほど不利が小さい）', 'Even when you watch, the coach picks the between-round care and words. When you skip a fight, the coach always works the corner (better corner work, smaller penalty)'),
              style: ts(11, c: C.sub, h: 1.45)),
        ),
        if (t != null && !(f.delegated && f.cornerDelegated))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: OutlinedButton(
              onPressed: () => ctl.delegateAll(f),
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 40), side: const BorderSide(color: C.gold)),
              child: Text(tr('全部トレーナーに任せる（育成とセコンド）', 'Hand everything to the coach (training and corner)'), style: ts(13, w: FontWeight.w700, c: C.gold)),
            ),
          ),
      ]),
      ),
    );
  }
}
