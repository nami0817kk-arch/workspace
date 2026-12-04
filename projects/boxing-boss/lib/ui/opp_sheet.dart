import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fairmatch.dart';
import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/oppinfo.dart';
import '../game/match.dart';
import '../game/gym.dart';
import '../game/persona.dart';
import '../game/world.dart';
import 'bout_screen.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';
import 'match_sheet.dart';

/// 相手の詳しい情報：戦績・直近5試合・型と相性・体格・得意な技・強みと弱み（トレーナーの読み）・よく使う戦い方
Future<void> showOppSheet(BuildContext context, GameController ctl, Fighter f, Npc n, {Offer? offer, bool canAsk = false, Tier? tier}) => showSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => OppSheet(ctl: ctl, f: f, n: n, offer: offer, canAsk: canAsk, tier: tier),
    );

class OppSheet extends StatelessWidget {
  const OppSheet({super.key, required this.ctl, required this.f, required this.n, this.offer, this.canAsk = false, this.tier});
  final GameController ctl;
  final Fighter f;
  final Npc n;
  final Offer? offer;
  final bool canAsk; // ランキングから開いたとき：この選手に申し込める
  final Tier? tier;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final rep = g.oppReport(f, n, o: offer);
    final body = n.toFighter();
    final e = styleEdge(f.style, body.style);
    final reach = f.reachCm - body.reachCm;
    final win = g.winChance(f, n);
    final rank = g.npcRankLabel(f.cls, n);
    final tr0 = g.trainerOf(f);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
          Row(children: [
            Face(seed: n.seed, art: n.face, size: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n.fullName, style: tsH(19)),
                Text('${n.regionLabel}・${tr('${n.age}歳', 'age ${n.age}')}${rank != null ? '・$rank' : ''}${n.rival >= 0 ? tr('・宿敵 ${rivalsName(n.rival)}', ' · rival ${rivalsName(n.rival)}') : ''}', style: ts(12, c: C.sub)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(tr('勝てる見込み', 'Win chance'), style: ts(9, c: C.faint)),
              Text(tr('${(win * 10).round()}割', '${(win * 100).round()}%'), style: ts(18, w: FontWeight.w800, c: win >= 0.65 ? C.good : win >= 0.4 ? C.text : C.warn)),
            ]),
          ]),
          const SizedBox(height: 12),
          _head(tr('戦績', 'Record')),
          Text('${n.record}・${tr('KO率 ${(rep.koRate * 100).round()}%', 'KO rate ${(rep.koRate * 100).round()}%')}${rep.form != null ? '・${rep.form}' : ''}', style: ts(14, w: FontWeight.w700)),
          if (rep.recent.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(tr('直近の試合（新しい順）', 'Last fights (newest first)'), style: ts(11, c: C.faint)),
            for (final b in rep.recent)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(children: [
                  Container(
                    width: 22,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    decoration: BoxDecoration(color: b.win ? C.redDeep : C.surface2, borderRadius: BorderRadius.circular(4)),
                    child: Text(b.result, style: ts(11, w: FontWeight.w700)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tr('対 ${b.opp}', 'vs ${b.opp}'), style: ts(12), overflow: TextOverflow.ellipsis)),
                  Text(b.method, style: ts(12, c: b.ko ? C.gold : C.sub)),
                ]),
              ),
          ],
          _head(tr('型と体', 'Style and build')),
          _row(tr('型', 'Style'), '${body.style.label}${e > 0 ? tr('（${f.shortName}が有利）', ' (favours ${f.shortName})') : e < 0 ? tr('（${f.shortName}が苦手）', ' (bad for ${f.shortName})') : ''}', e > 0 ? C.good : e < 0 ? C.warn : C.text),
          _row(tr('身長・リーチ', 'Height / reach'),
              tr('${body.heightCm.round()}cm・${body.reachCm.round()}cm（リーチは${reach >= 0 ? '${f.shortName}が${reach.round()}cm長い' : '相手が${(-reach).round()}cm長い'}）', '${body.heightCm.round()} cm · ${body.reachCm.round()} cm (${reach >= 0 ? '${f.shortName} +${reach.round()} cm' : 'him +${(-reach).round()} cm'})'),
              C.text),
          _row(tr('よく使う戦い方', 'Usual plan'), rep.plan.summary, C.text),
          if (body.techs.isNotEmpty) _row(tr('得意な技', 'Signature moves'), body.techs.map((t) => t.label).join(tr('・', ', ')), C.text),
          _head(tr('強みと弱み（${tr0 != null ? '${tr0.name.familyJa}の見立て' : '会長の見立て'}）', 'Strengths and weaknesses (${tr0 != null ? '${tr0.name.familyEn}\'s read' : 'your read'})')),
          Text('${tr('読み', 'Read')}：${rep.depthLabel}${rep.studied > 0 ? tr('（ビデオ研究${rep.studied}回）', ' (film study ×${rep.studied})') : ''}', style: ts(11, c: C.faint)),
          const SizedBox(height: 4),
          _row(tr('強み', 'Strong'), rep.strengths.map((s) => s.label(body.stance)).join(tr('・', ', ')), C.good),
          _row(tr('弱み', 'Weak'), rep.weaknesses.isEmpty ? tr('まだ見立てられない', 'Not read yet') : rep.weaknesses.map((s) => s.label(body.stance)).join(tr('・', ', ')), rep.weaknesses.isEmpty ? C.sub : C.warn),
          if (rep.ring.isNotEmpty) _row(tr('素質', 'Ring traits'), rep.ring.map((t) => '${t.label}（${t.effect}）').join(tr('・', ', ')), C.gold),
          if (rep.weak != null) _row(tr('見抜いた癖', 'Flaw spotted'), tr('${rep.weak!.ja}（試合で狙うと効く）', '${rep.weak!.en} (pays off in the fight)'), C.gold),
          if (rep.hidden > 0 || (offer != null && rep.studied < 3))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                  offer != null
                      ? tr('練習に「ビデオ研究」を入れると、1回ごとに読みが深まる（3回まで）。癖を見抜くこともある', 'Add Film study to the week: each session sharpens the read (up to 3) and may expose a flaw')
                      : tr('試合が決まってからビデオ研究をすると、もっと見えてくる。腕のいいトレーナーほどよく見える', 'Once the fight is set, film study shows more. Better trainers read more'),
                  style: ts(11, c: C.faint, h: 1.45)),
            ),
          if (canAsk) _AskBox(ctl: ctl, first: f, n: n, tier: tier),
        ]),
      ),
    );
  }

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Row(children: [
          Transform.rotate(angle: 0.785, child: Container(width: 6, height: 6, color: C.gold)),
          const SizedBox(width: 8),
          Text(t, style: ts(13, w: FontWeight.w700, c: C.gold)),
        ]),
      );

  Widget _row(String l, String v, Color c) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 92, child: Text(l, style: ts(12, c: C.sub))),
          Expanded(child: Text(v, style: ts(13, w: FontWeight.w700, c: c, h: 1.4))),
        ]),
      );
}

/// ランキングの選手に申し込む：自分の選手（同じ階級に2人以上なら選ぶ）と時期を選ぶ。1〜2週で返事
class _AskBox extends StatefulWidget {
  const _AskBox({required this.ctl, required this.first, required this.n, required this.tier});
  final GameController ctl;
  final Fighter first;
  final Npc n;
  final Tier? tier;
  @override
  State<_AskBox> createState() => _AskBoxState();
}

class _AskBoxState extends State<_AskBox> {
  late Fighter f = widget.first;
  WhenWanted when = WhenWanted.normal;

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game, n = widget.n;
    final mine = [for (final x in g.fighters) if (x.cls == n.cls) x];
    final o = MatchOption(n, true, widget.tier);
    final title = g.titleOfNpc(n.cls, n.id);
    final hard = title == null ? g.askBlock(f, o) : null; // 王者・上の段の選手は、時期や見込みを出さずに理由だけ
    final block = title != null
        ? tr('王者への挑戦は「試合を組む」の「ランキング上位に挑む」から（ランキングの上位だけ）', 'Title shots go through "Make a fight" → "Challenge the rankings" (top-ranked fighters only)')
        : !g.canFight(f) || f.sidelined
            ? tr('${f.shortName}は今は試合ができない', "${f.shortName} can't fight right now")
            : g.booked(f) || g.offers.any((x) => x.fighterId == f.id)
                ? tr('${f.shortName}にはもう試合（か話）がある', '${f.shortName} already has a fight or an offer')
                : g.asking(f)
                    ? tr('${f.shortName}は別の相手に申し込んで返事待ち', '${f.shortName} is waiting on another reply')
                    : null;
    final acc = g.acceptChance(f, o), win = g.winChance(f, n);
    final rounds = g.licenseRounds(f);
    final purse = g.pay(f, rounds, ranked: true); // 申し込んで決まる報酬と同じ
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.gold),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('この選手に申し込む', 'Ask for this fight'), style: ts(14, w: FontWeight.w700, c: C.gold)),
        if (mine.length > 1) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 4, children: [
            for (final x in mine)
              ChoiceChip(
                label: Text(x.shortName, style: ts(12, w: FontWeight.w700, c: x == f ? Colors.white : C.text)),
                selected: x == f,
                selectedColor: C.redDeep,
                backgroundColor: C.surface2,
                showCheckmark: false,
                onSelected: (_) => setState(() => f = x),
              ),
          ]),
        ],
        if (hard != null) ...[
          const SizedBox(height: 6),
          Text(hard, style: ts(12, c: C.warn, h: 1.45)),
        ] else ...[
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final w in WhenWanted.values)
            ChoiceChip(
              label: Text('${w.label}（${tr('${w.weeks}週後', 'in ${w.weeks} wk')}）', style: ts(12, w: FontWeight.w700, c: w == when ? Colors.white : C.text)),
              selected: w == when,
              selectedColor: C.redDeep,
              backgroundColor: C.surface2,
              showCheckmark: false,
              onSelected: (_) => setState(() => when = w),
            ),
        ]),
        const SizedBox(height: 6),
        Text(tr('${f.shortName}の勝てる見込み${(win * 10).round()}割・受けてくれる見込み${(acc * 10).round()}割・$rounds回戦・報酬${yen(purse)}',
                '${f.shortName}: ${(win * 100).round()}% to win · ~${(acc * 100).round()}% they say yes · $rounds rounds · purse ${yen(purse)}'),
            style: ts(12, c: C.sub, h: 1.45)),
        const SizedBox(height: 6),
        if (block != null)
          Text(block, style: ts(12, c: C.warn, h: 1.45))
        else
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: () {
                widget.ctl.askMatch(f, o, when);
                Navigator.of(context).pop();
              },
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 18)),
              child: Text(tr('申し込む（返事は1〜2週）', 'Ask (reply in 1–2 wk)'), style: ts(13, w: FontWeight.w700)),
            ),
          ),
        ],
        if ((title != null || hard != null) && matchBlock(g, f) == null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => showMatchSheet(context, widget.ctl, f),
              icon: const Icon(Icons.sports_mma, size: 16, color: C.gold),
              label: Text(tr('${f.shortName}の「試合を組む」を開く', 'Open "Make a fight" for ${f.shortName}'), style: ts(12, w: FontWeight.w700, c: C.gold)),
            ),
          ),
      ]),
    );
  }
}
