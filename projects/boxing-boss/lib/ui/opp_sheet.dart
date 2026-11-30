import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/lang.dart';
import '../game/oppinfo.dart';
import '../game/persona.dart';
import '../game/world.dart';
import 'bout_screen.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';

/// 相手の詳しい情報：戦績・直近5試合・型と相性・体格・得意な技・強みと弱み（トレーナーの読み）・よく使う戦い方
Future<void> showOppSheet(BuildContext context, GameController ctl, Fighter f, Npc n, {Offer? offer}) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => OppSheet(ctl: ctl, f: f, n: n, offer: offer),
    );

class OppSheet extends StatelessWidget {
  const OppSheet({super.key, required this.ctl, required this.f, required this.n, this.offer});
  final GameController ctl;
  final Fighter f;
  final Npc n;
  final Offer? offer;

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
