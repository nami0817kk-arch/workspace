import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import '../game/persona.dart';
import '../game/world.dart';
import 'bout_screen.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';

/// 試合：今週の試合・届いた話・決まった試合・自分から申し込む・結果
class FightsScreen extends StatelessWidget {
  const FightsScreen({super.key, required this.ctl});
  final GameController ctl;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final due = g.fixtures.where((o) => o.week <= g.week).toList();
    final later = g.fixtures.where((o) => o.week > g.week).toList()..sort((a, b) => a.week.compareTo(b.week));
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: Text(tr('試合', 'Fights'), style: ts(24, w: FontWeight.w700))),
      if (due.isNotEmpty) ...[
        SectionTitle(tr('今週の試合', 'Fight night')),
        for (final o in due) OfferCard(ctl: ctl, o: o, mode: OfferMode.due),
      ],
      SectionTitle(tr('届いた試合の話', 'Offers'), trailing: Text(tr('返事は今週中', 'Answer this week'), style: ts(11, c: C.faint))),
      if (g.offers.isEmpty) _empty(tr('今は届いていません。試合のあと5週たつと、話が来やすくなります。', 'No offers right now. They come about 5 weeks after a fight.')),
      for (final o in g.offers) OfferCard(ctl: ctl, o: o, mode: OfferMode.offer),
      SectionTitle(tr('決まった試合', 'Scheduled')),
      if (later.isEmpty) _empty(tr('決まった試合はありません。', 'Nothing scheduled.')),
      for (final o in later) OfferCard(ctl: ctl, o: o, mode: OfferMode.scheduled),
      SectionTitle(tr('自分から申し込む', 'Make a challenge')),
      _empty(tr('ランキングの上の相手に申し込む。受けるかは相手しだい（断られたら4週あける）。', 'Challenge a higher-ranked fighter. They may say no (wait 4 weeks after a refusal).')),
      for (final f in g.fighters) _ChallengeRow(ctl: ctl, f: f),
      SectionTitle(tr('最近の結果', 'Recent results')),
      if (g.history.isEmpty) _empty(tr('まだ試合をしていません。', 'No fights yet.')),
      for (final h in g.history.reversed.take(15))
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 3, 16, 3),
          child: Row(children: [
            Container(
              width: 28,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(color: h.result == 1 ? C.redDeep : h.result == 0 ? C.surface2 : C.surface, borderRadius: BorderRadius.circular(4), border: Border.all(color: C.line)),
              child: Text(h.result == 1 ? tr('勝', 'W') : h.result == 0 ? tr('分', 'D') : tr('負', 'L'), style: ts(12, w: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text('${h.name}　${tr('対', 'vs')} ${h.opp}', style: ts(13), overflow: TextOverflow.ellipsis)),
            Text('${h.method.label}${h.title != null ? '・${h.title!.label}' : ''}', style: ts(11, c: h.title != null ? C.gold : C.sub)),
          ]),
        ),
    ]);
  }

  Widget _empty(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text(t, style: ts(12, c: C.sub, h: 1.5)));
}

enum OfferMode { due, offer, scheduled }

class OfferCard extends StatelessWidget {
  const OfferCard({super.key, required this.ctl, required this.o, required this.mode});
  final GameController ctl;
  final Offer o;
  final OfferMode mode;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final f = g.fighter(o.fighterId);
    if (f == null) return const SizedBox.shrink();
    final pen = g.weightPenalty(f);
    final weeks = o.week - g.week;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10), border: Border(left: BorderSide(color: o.title != null ? C.gold : mode == OfferMode.due ? C.red : C.line, width: 3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (o.title != null) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(o.defense ? tr('${o.title!.ja}王座 防衛戦', '${o.title!.en} defense') : tr('${o.title!.ja}王座 挑戦', '${o.title!.en} title shot'), color: C.gold, fg: const Color(0xFF241A06))),
          Expanded(child: Text(o.from, style: ts(11, c: C.sub), overflow: TextOverflow.ellipsis)),
          Text(mode == OfferMode.due ? tr('今週', 'This week') : tr('$weeks週後', 'In $weeks wk'), style: ts(12, w: FontWeight.w700, c: mode == OfferMode.due ? C.red : C.sub)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Face(seed: f.faceSeed, art: f.face, size: 40),
          const SizedBox(width: 8),
          Expanded(child: Text(f.shortName, style: ts(15, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
          Text(tr('対', 'vs'), style: ts(12, c: C.red, w: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(child: Text(o.opp.fullName, textAlign: TextAlign.right, style: ts(15, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Face(seed: o.opp.seed, art: o.opp.face, size: 40),
        ]),
        const SizedBox(height: 6),
        Text('${o.rounds}${tr('回戦', ' rounds')}・${o.opp.record}・${o.opp.regionLabel}${o.opp.rival >= 0 ? tr('・宿敵の選手', ' · rival fighter') : ''}', style: ts(12, c: C.sub)),
        Text(tr('報酬 ${yen(o.purse)}（ジムに${yen((o.purse * gymCut).round())}）', 'Purse ${yen(o.purse)} (gym ${yen((o.purse * gymCut).round())})'), style: ts(12, c: C.sub)),
        Text(_strength(o.opp, f), style: ts(12, w: FontWeight.w700, c: C.text)),
        Builder(builder: (_) {
          final st = o.opp.style, e = styleEdge(f.style, st);
          return Text('${tr('相手の型', 'Style')}：${st.label}${e > 0 ? tr('（${f.shortName}が有利）', ' (favours ${f.shortName})') : e < 0 ? tr('（${f.shortName}が苦手）', ' (bad for ${f.shortName})') : ''}',
              style: ts(12, c: e > 0 ? C.good : e < 0 ? C.warn : C.sub));
        }),
        if (pen > 0) Text(tr('減量がきつい：スタミナ−${pen.round()}', 'Hard weight cut: −${pen.round()} stamina'), style: ts(12, c: C.warn)),
        if (f.injured) Text(tr('怪我が治っていない（あと${f.injuryWeeks}週）', 'Still injured (${f.injuryWeeks} wk)'), style: ts(12, c: C.red)),
        const SizedBox(height: 8),
        if (mode == OfferMode.offer)
          Row(children: [
            Expanded(
              child: FilledButton(
                onPressed: () => ctl.acceptOffer(o),
                style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 44)),
                child: Text(tr('受ける', 'Accept'), style: ts(14, w: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => ctl.declineOffer(o),
              style: OutlinedButton.styleFrom(minimumSize: const Size(88, 44), side: const BorderSide(color: C.line)),
              child: Text(o.defense ? tr('断る（王座を返上）', 'Decline (vacate)') : tr('断る', 'Decline'), style: ts(13, w: FontWeight.w700, c: C.sub)),
            ),
          ]),
        if (mode == OfferMode.due)
          FilledButton.icon(
            onPressed: () => openBout(context, ctl, o),
            icon: const Icon(Icons.sports_mma, color: Colors.white),
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(double.infinity, 48)),
            label: Text(tr('試合へ', 'To the ring'), style: ts(15, w: FontWeight.w700)),
          ),
      ]),
    );
  }

  /// 相手の強さは、はっきりした数字ではなく見立てで見せる
  String _strength(Npc n, Fighter f) {
    final d = n.rating - f.overall;
    if (d > 1.5) return tr('見立て：かなり格上', 'Read: well above him');
    if (d > 0.5) return tr('見立て：少し格上', 'Read: a step above');
    if (d > -0.5) return tr('見立て：五分', 'Read: even');
    if (d > -1.5) return tr('見立て：少し格下', 'Read: a step below');
    return tr('見立て：格下', 'Read: well below');
  }
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final busy = g.booked(f) || f.injured || g.week - f.lastChallenge < 4;
    final ranks = [for (final t in Tier.values) if (g.rankOf(f, t) != null) '${t.label}${g.rankOf(f, t)}${tr('位', '')}'];
    final belts = g.beltsOf(f);
    return InkWell(
      onTap: busy ? null : () => _pick(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Row(children: [
          Face(seed: f.faceSeed, art: f.face, size: 36, hurt: f.injured),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.shortName, style: ts(14, w: FontWeight.w700)),
              Text(
                belts.isNotEmpty ? tr('${belts.map((t) => t.ja).join('・')}王者', '${belts.map((t) => t.en).join(' & ')} champion') : ranks.isEmpty ? tr('ランキング外', 'Unranked') : ranks.join('・'),
                style: ts(11, c: belts.isNotEmpty ? C.gold : C.sub),
              ),
            ]),
          ),
          Text(busy ? (g.booked(f) ? tr('試合あり', 'Booked') : f.injured ? tr('怪我', 'Injured') : tr('待ち', 'Wait')) : tr('相手を選ぶ', 'Pick opponent'), style: ts(12, w: FontWeight.w700, c: busy ? C.faint : C.red)),
        ]),
      ),
    );
  }

  void _pick(BuildContext context) {
    final g = ctl.game;
    final list = g.challengeTargets(f);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            Text(tr('${f.shortName}の相手を選ぶ', 'Pick an opponent for ${f.shortName}'), style: ts(17, w: FontWeight.w700)),
            const SizedBox(height: 6),
            if (list.isEmpty) Text(tr('申し込める相手はまだいません。勝ってランキングの近くまで上がると選べます。', 'No one to challenge yet. Win more to get near the rankings.'), style: ts(13, c: C.sub, h: 1.5)),
            for (final (n, t, title) in list)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Face(seed: n.seed, art: n.face, size: 40),
                title: Text(n.fullName, style: ts(14, w: FontWeight.w700)),
                subtitle: Text('${title ? tr('${t.ja}王者', '${t.en} champion') : t.label}・${n.record}', style: ts(12, c: title ? C.gold : C.sub)),
                trailing: Text(tr('申し込む', 'Challenge'), style: ts(13, w: FontWeight.w700, c: C.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  final ok = ctl.challenge(f, n, t, title);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(ok ? tr('${n.fullName}が受けた！試合が決まった', '${n.fullName} accepted! Fight booked') : tr('${n.fullName}の陣営に断られた', '${n.fullName}\'s camp said no')),
                  ));
                },
              ),
          ]),
        ),
      ),
    );
  }
}
