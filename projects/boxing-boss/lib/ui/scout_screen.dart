import 'package:flutter/material.dart';

import '../game/gym.dart';
import '../game/stats.dart';
import '../game/game.dart';
import '../game/lang.dart';
import '../game/legacy.dart';
import '../game/scout.dart';
import '../game/world.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';

void openScout(BuildContext context, GameController ctl) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ScoutScreen(ctl: ctl)));
}

/// スカウト：入門希望 → 気になる子 → 行き先（タブでも、ほかの画面から開いても使う）
class ScoutScreen extends StatelessWidget {
  const ScoutScreen({super.key, required this.ctl, this.asTab = false});
  final GameController ctl;
  final bool asTab;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ctl,
        builder: (context, _) {
          final g = ctl.game;
          final left = g.visitsLeft;
          final list = ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            if (asTab) Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: Text(tr('スカウト', 'Scouting'), style: ts(24, w: FontWeight.w700))),
            FirstHint(seen: g.hintSeen('scout'), onClose: () => ctl.seeHint('scout'), text: tr('行き先を見に行き、気になる子に通うと望みや性格が見えてくる。望みに刺さる言葉で口説こう。', 'Watch a venue, then visit the kids you like to learn what they want. Pitch to what they want.')),
            if (g.prospects.isNotEmpty) ...[
              SectionTitle(tr('入門希望', 'Walk-ins'), trailing: Text(tr('返事は2週まで', 'They wait 2 weeks'), style: ts(11, c: C.faint))),
              for (final pr in g.prospects) ProspectCard(ctl: ctl, p: pr),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(tr('今週あと$left回動ける（見に行く・通う・口説く）。所持金 ${yen(g.gym.money)}', '$left actions left this week (watch, visit, pitch). Cash ${yen(g.gym.money)}'),
                  style: ts(13, w: FontWeight.w700, c: left > 0 ? C.text : C.warn)),
            ),
            SectionTitle(tr('気になる子', 'On your list'), trailing: Text('${g.scoutState.candidates.length}', style: ts(12, c: C.faint))),
            if (g.scoutState.candidates.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(tr('まだいない。下の行き先を見に行く', 'Nobody yet. Go and watch somewhere below'), style: ts(12, c: C.faint))),
            for (final c in g.scoutState.candidates) _CandidateCard(ctl: ctl, c: c),
            SectionTitle(tr('行き先', 'Where to look')),
            for (final p in Place.values) _PlaceRow(ctl: ctl, p: p),
          ]);
          if (asTab) return list;
          return Scaffold(appBar: AppBar(backgroundColor: C.bg, title: Text(tr('スカウト', 'Scouting'), style: ts(17, w: FontWeight.w700))), body: list);
        },
      );
}

/// 飛び込みの入門希望（入門させるか断る）
class ProspectCard extends StatelessWidget {
  const ProspectCard({super.key, required this.ctl, required this.p});
  final GameController ctl;
  final Prospect p;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game, f = p.fighter;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10), border: const Border(left: BorderSide(color: C.gold, width: 3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Face(seed: f.faceSeed, art: f.face, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(tr('入門希望', 'Wants to join'), style: ts(11, w: FontWeight.w700, c: C.gold)),
                const SizedBox(width: 6),
                if (p.expires <= g.week) Chip2(tr('今週まで', 'Last week'), color: C.redDeep),
              ]),
              Text(f.fullName, style: ts(16, w: FontWeight.w700)),
              Text('${tr('${f.age}歳', 'Age ${f.age}')}・${weightClasses[f.cls].label}・${f.stance.label}', style: ts(12, c: C.sub)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Text('「${p.from}」', style: ts(12, c: C.sub, h: 1.4)),
        Text('${tr('伸びしろ', 'Potential')} ${f.potentialText}　${tr('型', 'Style')} ${f.style.label}', style: ts(12, c: C.sub)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton(
              onPressed: g.slotsFull ? null : () => ctl.acceptProspect(p),
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 44)),
              child: Text(g.slotsFull ? tr('枠がいっぱい', 'No open slot') : tr('入門させる', 'Sign him'), style: ts(14, w: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => ctl.declineProspect(p),
            style: OutlinedButton.styleFrom(foregroundColor: C.sub, side: const BorderSide(color: C.line), minimumSize: const Size(88, 44)),
            child: Text(tr('断る', 'Pass'), style: ts(13, w: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.ctl, required this.p});
  final GameController ctl;
  final Place p;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final open = g.placeOpen(p);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.label, style: ts(14, w: FontWeight.w700, c: open ? C.text : C.faint)),
            Text(open ? p.desc : tr('評判${p.rep}で行けるようになる', 'Opens at reputation ${p.rep}'), style: ts(11, c: C.sub, h: 1.4)),
          ]),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: g.canVisit(p) ? () => ctl.visitPlace(p) : null,
          style: FilledButton.styleFrom(backgroundColor: C.redDeep, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
          child: Text(tr('見に行く ${yen(p.cost)}', 'Watch ${yen(p.cost)}'), style: ts(12, w: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({required this.ctl, required this.c});
  final GameController ctl;
  final Candidate c;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game, f = c.f;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10), border: c.bullied ? Border.all(color: C.gold) : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Face(seed: f.faceSeed, art: f.face, size: 52),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.fullName, style: ts(15, w: FontWeight.w700)),
              Text(candidateLine(c), style: ts(11, c: C.sub, h: 1.4)),
              Text('${c.place.label}${c.bullied ? tr('・学校でいじめられているらしい', ' · bullied at school') : ''}', style: ts(11, c: c.bullied ? C.gold : C.faint)),
            ]),
          ),
          Column(children: [
            Text(f.overall.toStringAsFixed(1), style: ts(18, w: FontWeight.w700)),
            Text(tr('今の力', 'Now'), style: ts(9, c: C.faint)),
            Text(f.potentialText, style: ts(13, w: FontWeight.w700, c: C.sub)),
            Text(tr('伸びしろ', 'Potential'), style: ts(9, c: C.faint)),
          ]),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [
          Chip2(tr('望み：${c.wishKnown ? c.wish.ja : '？'}', 'Wants: ${c.wishKnown ? c.wish.en : '?'}')),
          Chip2(tr('気持ち ${c.interest.round()}', 'Interest ${c.interest.round()}')),
          Chip2(tr('伸びる時期：${f.growthText}', 'Bloomer: ${f.growthText}')),
          if (c.rival >= 0) Chip2(tr('${rivals[c.rival].nameJa}も狙っている', '${rivals[c.rival].name} is after him'), color: C.redDeep),
          if (c.fee > 0) Chip2(tr('移籍金 ${yen(c.fee)}', 'Fee ${yen(c.fee)}')),
          Chip2(tr('あと${(c.expires - g.week).clamp(0, 99)}週', '${(c.expires - g.week).clamp(0, 99)} wk left'), fg: c.expires - g.week <= 1 ? C.warn : C.text),
        ]),
        if (c.wishKnown) Padding(padding: const EdgeInsets.only(top: 4), child: Text('「${c.wish.desc}」', style: ts(11, c: C.sub))),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: g.visitsLeft > 0 && g.gym.money >= ScoutWork.watchCost ? () => ctl.watchCandidate(c) : null,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38), side: const BorderSide(color: C.line)),
              child: Text(tr('通う（${yen(ScoutWork.watchCost)}）', 'Visit (${yen(ScoutWork.watchCost)})'), style: ts(12, w: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: g.visitsLeft > 0 && !g.slotsFull ? () => _pitch(context) : null,
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 38)),
              child: Text(g.slotsFull ? tr('枠がいっぱい', 'Roster full') : tr('口説く', 'Pitch him'), style: ts(12, w: FontWeight.w700)),
            ),
          ),
          IconButton(onPressed: () => ctl.dropCandidate(c), icon: const Icon(Icons.close, color: C.faint, size: 20), tooltip: tr('外す', 'Drop')),
        ]),
      ]),
    );
  }

  void _pitch(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => _Pitch(ctl: ctl, c: c),
    );
  }
}

/// 口説く：台詞を1つ選び、条件を添える
class _Pitch extends StatefulWidget {
  const _Pitch({required this.ctl, required this.c});
  final GameController ctl;
  final Candidate c;
  @override
  State<_Pitch> createState() => _PitchState();
}

class _PitchState extends State<_Pitch> {
  late final lines = widget.ctl.game.linesFor(widget.c);
  int line = -1, bonus = 0;
  bool dorm = false, debut = false, coach = false;

  Terms get terms => Terms(bonus: Terms.bonuses[bonus], dorm: dorm, debut: debut, coach: coach);

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game, c = widget.c;
    final cost = g.termsCost(c, terms);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(tr('${c.f.fullName}を口説く', 'Pitch ${c.f.fullName}'), style: ts(17, w: FontWeight.w700)),
          Text(c.wishKnown ? tr('望み：${c.wish.ja}', 'Wants: ${c.wish.en}') : tr('望みはまだ分からない（通うと分かる）', 'You don\'t know what he wants yet (visit to find out)'), style: ts(12, c: C.sub)),
          const SizedBox(height: 10),
          Text(tr('何と言うか', 'What do you say?'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                onTap: () => setState(() => line = i),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: line == i ? C.surface2 : C.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: line == i ? C.red : C.line)),
                  child: Text('「${lines[i].text}」', style: ts(13, h: 1.4)),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(tr('条件', 'Terms'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          const SizedBox(height: 6),
          Row(children: [
            Text(tr('契約金', 'Signing bonus'), style: ts(12)),
            const SizedBox(width: 8),
            for (var i = 0; i < Terms.bonuses.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(Terms.bonuses[i] == 0 ? tr('なし', 'None') : yen(Terms.bonuses[i]), style: ts(12)),
                  selected: bonus == i,
                  onSelected: (_) => setState(() => bonus = i),
                ),
              ),
          ]),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: dorm, onChanged: (v) => setState(() => dorm = v), title: Text(tr('寮に入れる（週${yen(Gym.dormPerWeek)}）', 'Room in the dorm (${yen(Gym.dormPerWeek)}/wk)'), style: ts(13))),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: debut, onChanged: (v) => setState(() => debut = v), title: Text(tr('3か月以内のデビューを約束する', 'Promise a debut within 3 months'), style: ts(13)), subtitle: Text(tr('破ると不満がたまる', 'Breaking it makes him unhappy'), style: ts(11, c: C.faint))),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: coach, onChanged: (v) => setState(() => coach = v), title: Text(tr('担当のトレーナーを付ける', 'Assign him a coach'), style: ts(13))),
          if (c.fee > 0) Text(tr('移籍金 ${yen(c.fee)} もかかる', 'Plus a ${yen(c.fee)} transfer fee'), style: ts(12, c: C.warn)),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: line < 0 || !g.canPersuade(c, terms)
                ? null
                : () {
                    final ok = widget.ctl.persuade(c, lines[line], terms);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      backgroundColor: ok ? C.good : C.surface2,
                      content: Text(ok ? tr('${c.f.fullName}が入門した！', '${c.f.fullName} signed!') : tr('「もう少し考えさせてください」', '"Let me think about it"'), style: ts(14, w: FontWeight.w700)),
                    ));
                  },
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size.fromHeight(48)),
            child: Text(cost > 0 ? tr('口説く（${yen(cost)}）', 'Make the pitch (${yen(cost)})') : tr('口説く', 'Make the pitch'), style: ts(15, w: FontWeight.w800)),
          ),
          if (line < 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr('台詞を1つ選ぶ', 'Pick something to say'), style: ts(11, c: C.faint))),
        ]),
      ),
    );
  }
}
