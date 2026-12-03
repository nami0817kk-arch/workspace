import 'package:flutter/material.dart';

import '../game/fighter.dart';
import '../game/gym.dart';
import '../game/stats.dart';
import '../game/game.dart';
import '../game/lang.dart';
import '../game/legacy.dart';
import '../game/scout.dart';
import '../game/world.dart';
import 'controller.dart';
import 'face.dart';
import 'scout_reveal.dart';
import 'ticket_ui.dart';
import 'theme.dart';
import '../game/scoutplus.dart';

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
            if (asTab)
              TabBanner(
                asset: 'assets/banner/scout.jpg',
                title: tr('スカウト', 'Scouting'),
                sub: tr('今週あと$left回動ける', '$left actions left'),
                trailing: TextButton.icon(
                  onPressed: () => showScoutBook(context, g.scoutState, g.week),
                  icon: const Icon(Icons.menu_book_outlined, size: 18, color: C.gold),
                  label: Text(tr('図鑑', 'Log'), style: ts(13, w: FontWeight.w700, c: C.gold)),
                ),
              ),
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
            MentorBox(ctl: ctl),
            for (final p in Place.values)
              if (p != Place.mentor) _PlaceRow(ctl: ctl, p: p),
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
              Stars(f.stars),
              Text(f.fullName, style: ts(16, w: FontWeight.w700)),
              Text('${tr('${f.age}歳', 'Age ${f.age}')}・${weightClasses[f.cls].label}・${f.stance.label}', style: ts(12, c: C.sub)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Text('「${p.from}」', style: ts(12, c: C.sub, h: 1.4)),
        Text('${tr('型', 'Style')} ${f.style.label}', style: ts(12, c: C.sub)),
        const SizedBox(height: 6),
        ScoutRead(ctl: ctl, f: f),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton(
              onPressed: !g.canTake(p.fighter) ? null : () => ctl.acceptProspect(p),
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 44)),
              child: Text(!g.canTake(p.fighter) ? tr('枠がいっぱい', 'No open slot') : tr('入門させる', 'Sign him'), style: ts(14, w: FontWeight.w700)),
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
            Text(tr('★5 ${starShown[p]![4]}%・★4 ${starShown[p]![3]}%', '5★ ${starShown[p]![4]}% · 4★ ${starShown[p]![3]}%'), style: ts(10, w: FontWeight.w700, c: open ? C.gold : C.faint)),
          ]),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: g.canVisit(p)
              ? () {
                  final got = ctl.visitPlace(p);
                  if (got.isNotEmpty) showScoutReveal(context, got);
                }
              : null,
          style: FilledButton.styleFrom(backgroundColor: C.redDeep, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
          child: Text(g.placeCost(p) > 0 ? tr('見に行く ${yen(g.placeCost(p))}', 'Watch ${yen(g.placeCost(p))}') : tr('見に行く', 'Watch'), style: ts(12, w: FontWeight.w700)),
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
      decoration: cardDeco(border: c.elite ? C.gold : c.bullied ? C.gold : C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Face(seed: f.faceSeed, art: f.face, size: 52),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stars(g.seenStar(f, watched: c.watched)),
              Text(f.fullName, style: ts(15, w: FontWeight.w700)),
              Text(candidateLine(c), style: ts(11, c: C.sub, h: 1.4)),
              Text('${c.place.label}${c.bullied ? tr('・学校でいじめられているらしい', ' · bullied at school') : ''}', style: ts(11, c: c.bullied ? C.gold : C.faint)),
            ]),
          ),
          Column(children: [
            Text('${f.ovr}', style: ts(18, w: FontWeight.w700)),
            Text(tr('今の力', 'Now'), style: ts(9, c: C.faint)),
            Text(f.potentialText, style: ts(13, w: FontWeight.w700, c: C.sub)),
            Text(tr('伸びしろ', 'Potential'), style: ts(9, c: C.faint)),
          ]),
        ]),
        const SizedBox(height: 8),
        ScoutRead(ctl: ctl, f: f, elite: c.elite),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [
          if (c.elite) Chip2(tr('アマのトップ・即戦力', 'Elite amateur'), color: C.gold, fg: const Color(0xFF241A06)),
          if (c.elite) Chip2(tr('契約金${yen(c.minBonus)}以上', 'Bonus ${yen(c.minBonus)}+'), color: C.redDeep),
          if (c.place == Place.mentor) Chip2(tr('名伯楽の紹介・必ず入門', 'Referral · always signs'), color: C.gold, fg: const Color(0xFF241A06)),
          Chip2(tr('望み：${c.wishKnown ? c.wish.ja : '？'}', 'Wants: ${c.wishKnown ? c.wish.en : '?'}')),
          if (c.place != Place.mentor) Chip2(tr('気持ち ${c.interest.round()}', 'Interest ${c.interest.round()}')),
          Chip2(tr('伸びる時期：${f.growthText}', 'Bloomer: ${f.growthText}')),
          if (c.rival >= 0) Chip2(tr('${rivals[c.rival].nameJa}も狙っている', '${rivals[c.rival].name} is after him'), color: C.redDeep),
          if (c.fee > 0) Chip2(tr('移籍金 ${yen(c.fee)}', 'Fee ${yen(c.fee)}')),
          if (c.place != Place.mentor)
            Chip2(tr('あと${(c.expires - g.week).clamp(0, 99)}週', '${(c.expires - g.week).clamp(0, 99)} wk left'), fg: c.expires - g.week <= 1 ? C.warn : C.text),
        ]),
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(g.candidateReveals(c).join(tr('・', ' · ')), style: ts(11, c: C.sub, h: 1.45))),
        if (g.sideOf(c) != Side.none && c.place != Place.mentor)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(tr('${g.sideOf(c).ja}の気持ち ${g.supportOf(c)}（40より下だと反対のまま）', 'His ${g.sideOf(c).en}: ${g.supportOf(c)}/100 (below 40 they still object)'),
                style: ts(11, w: FontWeight.w700, c: g.supportOf(c) < 40 ? C.warn : C.sub)),
          ),
        if (c.place == Place.mentor)
          const SizedBox.shrink()
        else if (c.wishKnown)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text('「${c.wish.desc}」', style: ts(11, c: C.sub)))
        else
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(tr('まず通うと望みが分かり、口説きやすくなる', 'Visit first: learn what he wants and the pitch gets much easier'), style: ts(11, w: FontWeight.w700, c: C.gold))),
        const SizedBox(height: 8),
        if (c.place == Place.mentor)
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: g.canSignMentor(c) ? () => ctl.signMentor(c) : null,
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 44)),
              child: Text(
                  !g.canTake(c.f)
                      ? tr('枠がいっぱい（空けば迎え入れられる）', 'No room yet (sign him once a spot opens)')
                      : g.gym.money < c.minBonus
                          ? tr('契約金${yen(c.minBonus)}が足りない', 'Need ${yen(c.minBonus)} for the bonus')
                          : tr('迎え入れる（契約金${yen(c.minBonus)}）', 'Sign him (bonus ${yen(c.minBonus)})'),
                  style: ts(13, w: FontWeight.w700)),
            ),
          )
        else
          Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: g.visitsLeft > 0 && g.gym.money >= ScoutWork.watchCost ? () => ctl.watchCandidate(c) : null,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38), side: const BorderSide(color: C.line)),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('通う', 'Visit'), style: ts(12, w: FontWeight.w700), maxLines: 1)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: g.visitsLeft > 0 && g.canTake(c.f) ? () => _pitch(context) : null,
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 38)),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(!g.canTake(c.f) ? tr('枠がいっぱい', 'Roster full') : tr('口説く', 'Pitch him'), style: ts(12, w: FontWeight.w700), maxLines: 1)),
            ),
          ),
          if (g.sideOf(c) != Side.none) ...[
            const SizedBox(width: 8),
            // 英語は長いので、幅に収まらなければ字を縮める（375幅ではみ出さない）
            Flexible(
              flex: 2,
              child: OutlinedButton(
                onPressed: g.visitsLeft > 0 ? () => _talkSide(context) : null,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38), side: const BorderSide(color: C.gold), padding: const EdgeInsets.symmetric(horizontal: 8)),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('${g.sideOf(c).ja}と話す', 'Talk to his ${g.sideOf(c).en}'), style: ts(12, w: FontWeight.w700, c: C.gold), maxLines: 1)),
              ),
            ),
          ],
          IconButton(onPressed: () => ctl.dropCandidate(c), icon: const Icon(Icons.close, color: C.faint, size: 20), tooltip: tr('外す', 'Drop')),
        ]),
      ]),
    );
  }

  void _pitch(BuildContext context) {
    showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => _Pitch(ctl: ctl, c: c),
    );
  }

  /// ⑤イ 周りを口説く（1週の1回を使う）
  Future<void> _talkSide(BuildContext context) async {
    final g = ctl.game;
    final s = g.sideOf(c);
    final i = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: C.surface,
        title: Text(tr('${s.ja}に何と話す？', 'What do you tell his ${s.en}?'), style: ts(16, w: FontWeight.w800)),
        children: [
          for (var k = 0; k < sideLines(s).length; k++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, k),
              child: Text('「${sideLines(s)[k].text}」${sideLines(s)[k].promise.isNotEmpty && sideLines(s)[k].promise != 'fee' ? tr('（約束になる）', ' (a promise)') : ''}', style: ts(13, h: 1.4)),
            ),
        ],
      ),
    );
    if (i != null) ctl.act(() => g.talkSide(c, i));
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
          // 契約金：375幅では1行に入らないので折り返す
          Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Padding(padding: const EdgeInsets.only(right: 2), child: Text(tr('契約金', 'Signing bonus'), style: ts(12))),
            for (var i = 0; i < Terms.bonuses.length; i++)
              ChoiceChip(
                label: Text(Terms.bonuses[i] == 0 ? tr('なし', 'None') : yen(Terms.bonuses[i]), style: ts(12)),
                selected: bonus == i,
                onSelected: (_) => setState(() => bonus = i),
              ),
          ]),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: dorm, onChanged: (v) => setState(() => dorm = v), title: Text(tr('寮に入れる（週${yen(Gym.dormPerWeek)}）', 'Room in the dorm (${yen(Gym.dormPerWeek)}/wk)'), style: ts(13))),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: debut, onChanged: (v) => setState(() => debut = v), title: Text(tr('3か月以内のデビューを約束する', 'Promise a debut within 3 months'), style: ts(13)), subtitle: Text(tr('破ると不満がたまる', 'Breaking it makes him unhappy'), style: ts(11, c: C.faint))),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: coach, onChanged: (v) => setState(() => coach = v), title: Text(tr('担当のトレーナーを付ける', 'Assign him a coach'), style: ts(13))),
          if (c.fee > 0) Text(tr('移籍金 ${yen(c.fee)} もかかる', 'Plus a ${yen(c.fee)} transfer fee'), style: ts(12, c: C.warn)),
          const SizedBox(height: 10),
          // 口説ける見込みと、低い理由
          Builder(builder: (_) {
            final ch = line < 0 ? null : g.persuadeChance(c, lines[line], terms);
            final hints = g.persuadeHints(c, line < 0 ? null : lines[line], terms);
            // 断られても気持ちは溜まるので、次の1回だけでなく「何回目までに入りそうか」も出す
            final cum = line < 0 ? null : g.persuadeOutlook(c, lines[line], terms);
            final k50 = cum == null ? 0 : cum.indexWhere((p) => p >= 0.5) + 1, k90 = cum == null ? 0 : cum.indexWhere((p) => p >= 0.9) + 1;
            final rough = c.wishKnown ? '' : tr('（望みが分からないので目安）', ' (rough — you don\'t know what he wants)');
            final outlook = cum == null
                ? ''
                : k50 == 0
                    ? tr('この台詞と条件のままでは、何度口説いても入りそうにない', 'With this line and these terms he is unlikely to sign, however often you ask')
                    : k50 == 1 && k90 == 1
                        ? tr('この台詞と条件なら、ほぼ1回で入門しそう', 'With this line and these terms he should sign right away')
                        : tr('断られても気持ちは溜まる。この台詞と条件なら${k90 == 0 ? '$k50回以上' : k50 == k90 ? '$k50回' : '$k50〜$k90回'}口説けば入門しそう',
                            'A no still warms him up. Keep at it with this line and these terms and he should sign within ${k90 == 0 ? '$k50+' : k50 == k90 ? '$k50' : '$k50–$k90'} pitch${k50 == 1 && k90 == 1 ? '' : 'es'}');
            return Container(
              padding: const EdgeInsets.all(10),
              decoration: cardDeco(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    ch == null
                        ? tr('台詞を選ぶと、口説ける見込みが出る', 'Pick a line to see your chances')
                        : tr('次の1回で入る見込み ${(ch * 10).round()}割$rough', 'Chance this time ~${(ch * 100).round()}%$rough'),
                    style: ts(14, w: FontWeight.w800, c: ch == null ? C.sub : ch >= 0.6 || (k50 >= 1 && k50 <= 2) ? C.good : ch >= 0.3 || (k50 >= 1 && k50 <= 4) ? C.gold : C.warn)),
                if (outlook.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(outlook, style: ts(12, w: FontWeight.w700, c: C.text, h: 1.4))),
                for (final h in hints) Padding(padding: const EdgeInsets.only(top: 3), child: Text('・${tr(h[0], h[1])}', style: ts(11, c: C.sub, h: 1.4))),
              ]),
            );
          }),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: line < 0 || !g.canPersuade(c, terms)
                ? null
                : () {
                    final ok = widget.ctl.persuade(c, lines[line], terms);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      backgroundColor: ok ? C.good : C.surface2,
                      content: Text(ok ? tr('${c.f.fullName}が入門した！', '${c.f.fullName} signed!') : tr('「もう少し考えさせてください」——${g.scoutState.why[0]}', '"Let me think about it" — ${g.scoutState.why[1]}'), style: ts(14, w: FontWeight.w700)),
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

/// 候補の見立て：担当トレーナーの一言・伸びしろの棒（日本・東洋・世界の目安の線）・得意と苦手・ジムの中での位置
class ScoutRead extends StatelessWidget {
  const ScoutRead({super.key, required this.ctl, required this.f, this.elite = false});
  final GameController ctl;
  final Fighter f;
  final bool elite;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final read = g.scoutRead(f, elite: elite);
    final sorted = [...Stat.values]..sort((a, b) => f.stats[b]!.compareTo(f.stats[a]!));
    final good = sorted.take(2).map((s) => s.label(f.stance)).join(tr('・', ', ')), bad = sorted.reversed.take(2).map((s) => s.label(f.stance)).join(tr('・', ', '));
    final mine = [for (final x in g.fighters) x.overall]..sort((a, b) => b.compareTo(a));
    final place = mine.isEmpty
        ? ''
        : f.overall > mine.first
            ? tr('今のジムの一番手より上', 'Better than anyone in your gym')
            : tr('今のジムで${mine.where((v) => v > f.overall).length + 1}番目くらい', 'Would be #${mine.where((v) => v > f.overall).length + 1} in your gym');
    // 伸びしろの幅（見えている分だけ）
    double? lo, hi;
    if (f.potSeen >= 0.15) {
      final half = ((1 - f.potSeen) * 6).clamp(0.5, 6.0);
      lo = (f.potential - half).clamp(1.0, 20.0);
      hi = (f.potential + half).clamp(1.0, 20.0);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.record_voice_over_outlined, size: 15, color: C.gold),
        const SizedBox(width: 6),
        Expanded(child: Text(tr('見立て「${read[0]}」', 'Coach: "${read[1]}"'), style: ts(12, w: FontWeight.w700, c: C.gold, h: 1.4))),
      ]),
      const SizedBox(height: 6),
      _PotBar(now: f.overall, lo: lo, hi: hi),
      const SizedBox(height: 4),
      Text(tr('得意：$good　苦手：$bad', 'Strong: $good · Weak: $bad'), style: ts(11, c: C.sub, h: 1.4)),
      if (place.isNotEmpty) Text(place, style: ts(11, c: f.overall > (mine.isEmpty ? 99 : mine.first) ? C.good : C.faint)),
    ]);
  }
}

/// 1〜20 の棒：今の力の点、伸びしろの幅、日本（12.5）・東洋（14）・世界（16）の目安の線
class _PotBar extends StatelessWidget {
  const _PotBar({required this.now, this.lo, this.hi});
  final double now;
  final double? lo, hi;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        final w = box.maxWidth;
        double x(double v) => ((v - 4) / 14).clamp(0.0, 1.0) * w; // 4〜18 を描く
        Widget mark(double v, String l) => Positioned(
              left: x(v) - 14,
              top: 0,
              width: 28,
              child: Column(children: [
                Text(l, style: ts(9, c: C.faint)),
                Container(width: 1, height: 14, color: C.faint),
              ]),
            );
        return SizedBox(
          height: 30,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 0, right: 0, top: 18, height: 6, child: Container(decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(3)))),
            if (lo != null && hi != null)
              Positioned(left: x(lo!), width: (x(hi!) - x(lo!)).clamp(4.0, w), top: 18, height: 6, child: Container(decoration: BoxDecoration(color: C.gold.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(3)))),
            mark(12.5, tr('日本', 'NAT')),
            mark(14, tr('東洋', 'REG')),
            mark(16, tr('世界', 'WORLD')),
            Positioned(left: x(now) - 5, top: 16, width: 10, height: 10, child: Container(decoration: BoxDecoration(color: C.red, shape: BoxShape.circle, border: Border.all(color: C.text, width: 1.5)))),
          ]),
        );
      });
}
