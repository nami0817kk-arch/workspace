import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import '../game/legacy.dart';
import '../game/persona.dart';
import '../game/promo.dart';
import '../game/stats.dart';
import '../game/world.dart';
import 'bout_screen.dart';
import '../game/oppinfo.dart';
import '../game/events.dart';
import 'opp_sheet.dart';
import 'calendar_screen.dart';
import '../game/rookie.dart';
import 'controller.dart';
import 'face.dart';
import 'theme.dart';
import '../game/matchmaking.dart';
import '../game/match.dart';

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
      TabBanner(asset: 'assets/banner/schedule.jpg', title: tr('予定', 'Schedule'), sub: g.fixtures.isEmpty ? tr('決まった試合はまだない', 'No fights booked') : tr('決まった試合 ${g.fixtures.length}', '${g.fixtures.length} booked')),
      MonthCalendar(ctl: ctl),
      _RookieBox(ctl: ctl),
      _EventBox(ctl: ctl),
      FirstHint(seen: g.hintSeen('fights'), onClose: () => ctl.seeHint('fights'), text: tr('届いた話は受けるか、交渉するか、断る。ランキングの上の相手には自分から申し込める。', 'Take an offer, haggle, or turn it down. You can also challenge higher-ranked fighters.')),
      if (due.isNotEmpty) ...[
        SectionTitle(tr('今週の試合', 'Fight night')),
        for (final o in due) OfferCard(ctl: ctl, o: o, mode: OfferMode.due),
      ],
      SectionTitle(tr('届いた試合の話', 'Offers'), trailing: Text(tr('返事は今週中', 'Answer this week'), style: ts(11, c: C.faint))),
      if (g.offers.isEmpty)
        _empty(tr('今は届いていません。試合のあと、間隔の方針の週（${[for (final p in FightPace.values) '${p.ja}${p.gap}週'].join('・')}）をあけると話が来はじめます。王者には前の試合から12〜16週で防衛戦の話が来ます。',
            'No offers right now. They start once the gap set by his pace has passed (${[for (final p in FightPace.values) '${p.en.toLowerCase()} ${p.gap} wk'].join(', ')}). Champions get a defence 12–16 weeks after their last fight.')),
      for (final o in g.offers) OfferCard(ctl: ctl, o: o, mode: OfferMode.offer),
      SectionTitle(tr('決まった試合', 'Scheduled')),
      if (later.isEmpty) _empty(tr('決まった試合はありません。', 'Nothing scheduled.')),
      for (final o in later) OfferCard(ctl: ctl, o: o, mode: OfferMode.scheduled),
      SectionTitle(tr('自主興行', 'Your own show')),
      _ShowBox(ctl: ctl),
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
          if (o.mandChal) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(tr('指名挑戦', 'Mandatory shot'), color: C.redDeep)),
          if (o.event != 0) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(Ev.name(o.event), color: C.gold, fg: const Color(0xFF241A06))),
          if (o.ox['ub'] != null)
            Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(tr('上の階級の${Belt.read(o.ox['ub']).ja}王座 挑戦', '${Belt.read(o.ox['ub']).en} title shot (up a division)'), color: C.gold, fg: const Color(0xFF241A06)))
          else if (o.title == null && o.show == 0 && o.event == 0 && o.rookieRound == 0)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ctl.game.npcById(ctl.game.fighter(o.fighterId)?.cls ?? 0, o.opp.id) != null ? Chip2(tr('ランキング戦', 'Ranked'), color: C.redDeep) : Chip2(tr('調整試合', 'Tune-up')),
            ),
          Expanded(child: Text('${o.from}・${o.promoter.label}', style: ts(11, c: C.sub), overflow: TextOverflow.ellipsis)),
          Text(mode == OfferMode.due ? tr('今週', 'This week') : tr('$weeks週後', 'In $weeks wk'), style: ts(12, w: FontWeight.w700, c: mode == OfferMode.due ? C.red : C.sub)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Face(seed: f.faceSeed, art: f.face, size: 40),
          const SizedBox(width: 8),
          Expanded(child: Text(f.shortName, style: ts(15, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
          Text(tr('対', 'vs'), style: ts(12, c: C.red, w: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: () => showOppSheet(context, ctl, f, o.opp, offer: o),
              child: Row(children: [
                Expanded(child: Text(o.opp.fullName, textAlign: TextAlign.right, style: ts(15, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Face(seed: o.opp.seed, art: o.opp.face, size: 40),
              ]),
            ),
          ),
        ]),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => showOppSheet(context, ctl, f, o.opp, offer: o),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), minimumSize: const Size(0, 30), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            icon: const Icon(Icons.search, size: 16, color: C.gold),
            label: Text(tr('相手を詳しく見る', 'Scout the opponent'), style: ts(12, w: FontWeight.w700, c: C.gold)),
          ),
        ),
        const SizedBox(height: 6),
        Text('${o.rounds}${tr('回戦', ' rounds')}・${o.opp.record}・${o.opp.regionLabel}${o.opp.rival >= 0 ? tr('・宿敵の選手', ' · rival fighter') : ''}', style: ts(12, c: C.sub)),
        if (o.away || o.rematch || o.show != 0 || o.tv || o.hype >= 30 || o.ox['up'] != null || o.ox['nj'] == 1)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Wrap(spacing: 6, runSpacing: 4, children: [
              if (o.tv) Chip2(tr('テレビ中継', 'On TV'), color: C.gold, fg: const Color(0xFF241A06)),
              if (o.hype >= 30) Chip2(tr('前評判 ${o.hype}', 'Buzz ${o.hype}')),
              if (o.ox['up'] != null) Chip2(tr('上の階級の体重で', 'At the heavier weight'), color: C.redDeep),
              if (o.ox['nj'] == 1) Chip2(tr('中立のジャッジ', 'Neutral judges')),
              if (o.away) Chip2(tr('敵地（判定が不利）', 'Away (judges favour him)'), color: C.redDeep),
              if (o.rematch) Chip2(tr('負けたら再戦の約束', 'Rematch clause')),
              if (o.show != 0) Chip2(tr('自主興行', 'Your show'), color: C.gold, fg: const Color(0xFF241A06)),
            ]),
          ),
        Text(tr('報酬 ${yen(o.purse)}（ジムに${yen((o.purse * gymCut).round())}）', 'Purse ${yen(o.purse)} (gym ${yen((o.purse * gymCut).round())})'), style: ts(12, c: C.sub)),
        Builder(builder: (_) {
          final w = ctl.game.winChance(f, o.opp);
          final k = (w * 10).round().clamp(0, 10);
          return Text('${_strength(o.opp, f)}　${tr('勝てる見込み $k割', 'Win chance ~${k * 10}%')}', style: ts(12, w: FontWeight.w700, c: w >= 0.65 ? C.good : w >= 0.4 ? C.text : C.warn));
        }),
        Builder(builder: (_) {
          final st = o.opp.style, e = styleEdge(f.style, st);
          return Text('${tr('相手の型', 'Style')}：${st.label}${e > 0 ? tr('（${f.shortName}が有利）', ' (favours ${f.shortName})') : e < 0 ? tr('（${f.shortName}が苦手）', ' (bad for ${f.shortName})') : ''}',
              style: ts(12, c: e > 0 ? C.good : e < 0 ? C.warn : C.sub));
        }),
        if (pen > 0) Text(tr('減量がきつい：スタミナ−${pen.round()}', 'Hard weight cut: −${pen.round()} stamina'), style: ts(12, c: C.warn)),
        if (f.injured) Text(tr('怪我が治っていない（あと${f.injuryWeeks}週）', 'Still injured (${f.injuryWeeks} wk)'), style: ts(12, c: C.red)),
        if (mode != OfferMode.due) _Outcome(lines: g.offerOutcome(f, o)),
        if (o.ox['ctr'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Expanded(child: Text(tr('逆提案：報酬+10%だけなら受ける', 'Counter: only +10% on the purse'), style: ts(12, w: FontWeight.w700, c: C.gold))),
              TextButton(onPressed: () => ctl.act(() => g.takeCounter(o)), child: Text(tr('のむ', 'Take it'), style: ts(12, w: FontWeight.w700, c: C.gold))),
              TextButton(onPressed: () => ctl.act(() => g.pushCounter(o)), child: Text(tr('1回だけ押す', 'Push once'), style: ts(12, w: FontWeight.w700, c: C.warn))),
            ]),
          ),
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
            if (!o.negotiated)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OutlinedButton(
                  onPressed: () => _negotiate(context),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(72, 44), side: const BorderSide(color: C.gold)),
                  child: Text(tr('交渉', 'Haggle'), style: ts(13, w: FontWeight.w700, c: C.gold)),
                ),
              ),
            OutlinedButton(
              onPressed: () => ctl.declineOffer(o),
              style: OutlinedButton.styleFrom(minimumSize: const Size(88, 44), side: const BorderSide(color: C.line)),
              child: Text(
                  o.defense && o.mandatory
                      ? (f.mandMisses > 0 ? tr('断る（王座を剥奪される）', 'Decline (stripped)') : tr('断る（警告を受ける）', 'Decline (warning)'))
                      : o.mandChal
                          ? tr('断る（挑戦権が移る）', 'Decline (lose the shot)')
                          : tr('断る', 'Decline'),
                  style: ts(13, w: FontWeight.w700, c: C.sub)),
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

  void _negotiate(BuildContext context) {
    showSheet<void>(context: context, backgroundColor: C.surface, showDragHandle: true, isScrollControlled: true, builder: (ctx) => _Haggle(ctl: ctl, o: o));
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

/// 「この話を受けると」：勝ったら・負けたら・お金・休み
class _Outcome extends StatelessWidget {
  const _Outcome({required this.lines});
  final List<Outcome> lines;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(color: C.bg.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(8), border: Border.all(color: C.goldEdge)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('この話を受けると', 'If you take this fight'), style: ts(12, w: FontWeight.w700, c: C.gold)),
          const SizedBox(height: 4),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(l.good ? Icons.arrow_upward : l.bad ? Icons.arrow_downward : Icons.circle, size: l.good || l.bad ? 13 : 6, color: l.good ? C.good : l.bad ? C.warn : C.faint),
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(l.text, style: ts(12, c: C.text, h: 1.45))),
              ]),
            ),
        ]),
      );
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
    showSheet<void>(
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
                subtitle: Text('${title ? tr('${g.titleOfNpc(f.cls, n.id)?.ja ?? t.ja}王者', '${g.titleOfNpc(f.cls, n.id)?.en ?? t.en} champion') : t.label}・${n.record}', style: ts(12, c: title ? C.gold : C.sub)),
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

/// 交渉：報酬・場所・日にち・再戦の約束を求める（多く求めるほど話が流れやすい）
class _Haggle extends StatefulWidget {
  const _Haggle({required this.ctl, required this.o});
  final GameController ctl;
  final Offer o;
  @override
  State<_Haggle> createState() => _HaggleState();
}

class _HaggleState extends State<_Haggle> {
  int purse = 0;
  bool home = false, neutral = false, earlier = false, later = false, judges = false, rematch = false, tvSlot = false;
  Ask get ask => Ask(purseUp: purse, home: home, neutral: neutral, earlier: earlier, later: later, judges: judges, rematch: rematch, tvSlot: tvSlot);

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game, o = widget.o;
    final risk = g.askRisk(o, ask);
    final tight = o.mandatory || o.mandChal; // 指名試合は報酬だけ
    Widget sw(String t, String sub, bool v, ValueChanged<bool> on) =>
        SwitchListTile(contentPadding: EdgeInsets.zero, dense: true, value: v, onChanged: on, title: Text(t, style: ts(14, w: FontWeight.w700)), subtitle: Text(sub, style: ts(11, c: C.faint)));
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(tr('${o.opp.fullName}の陣営と交渉する', 'Negotiate with ${o.opp.fullName}\'s camp'), style: ts(17, w: FontWeight.w700)),
          Text(tr('交渉は1度だけ。求めすぎると逆提案が来るか、話が流れる。${o.promoter.ja}との付き合いが深いほど通りやすい', 'One shot. Ask too much and they counter or walk. A deeper relationship with ${o.promoter.en} helps'), style: ts(12, c: C.sub, h: 1.4)),
          const SizedBox(height: 8),
          Text(tr('報酬', 'Purse'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          Wrap(spacing: 6, children: [
            for (var k = 0; k < 4; k++)
              ChoiceChip(
                label: Text(const ['そのまま', '+10%', '+25%', '+50%'][k], style: ts(12, w: FontWeight.w700)),
                selected: purse == k,
                selectedColor: C.redDeep,
                onSelected: (_) => setState(() => purse = k),
              ),
          ]),
          if (!tight) ...[
            if (o.away) sw(tr('地元でやる', 'Fight at home'), tr('敵地の判定の不利がなくなるが、報酬の上乗せも消える', 'No more away judging, but no away bonus either'), home, (v) => setState(() => home = v && !(neutral = false))),
            if (o.away) sw(tr('中立の会場', 'Neutral venue'), tr('地元より通りやすい', 'Easier to get than home'), neutral, (v) => setState(() => neutral = v && !(home = false))),
            sw(tr('試合を2週早める', 'Bring it forward 2 weeks'), tr('勢いのあるうちに', 'Strike while hot'), earlier, (v) => setState(() => earlier = v && !(later = false))),
            sw(tr('試合を3週遅らせる', 'Push it back 3 weeks'), tr('準備と減量に時間が取れる', 'More time to prepare and make weight'), later, (v) => setState(() => later = v && !(earlier = false))),
            sw(tr('中立の国のジャッジ', 'Neutral judges'), tr('敵地でもジャッジが相手寄りにならない', 'No home-town judging'), judges, (v) => setState(() => judges = v)),
            sw(tr('負けたら再戦の約束', 'Rematch clause'), tr('負けても、もう一度やれる', 'If he loses, he gets another shot'), rematch, (v) => setState(() => rematch = v)),
            if (!o.tv) sw(tr('テレビの枠を求める', 'Ask for a TV slot'), tr('前評判と人気が上がる', 'More buzz and popularity'), tvSlot, (v) => setState(() => tvSlot = v)),
          ],
          const SizedBox(height: 6),
          Text(tr('話が流れる見込み：${(risk * 100).round()}%（半分ほどは逆提案になる）', 'Chance they balk: ${(risk * 100).round()}% (about half of that is a counter-offer)'), style: ts(13, w: FontWeight.w700, c: risk > 0.35 ? C.warn : C.sub)),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: ask.count == 0
                ? null
                : () {
                    final r = widget.ctl.act(() => g.haggle(o, ask));
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r == 1 ? tr('条件が通った', 'They agreed') : r == 2 ? tr('逆提案が来た（話のカードで返事）', 'They countered (answer on the offer card)') : tr('話が流れた', 'They walked away'))));
                  },
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size.fromHeight(48)),
            child: Text(tr('この条件で返す', 'Send these terms'), style: ts(15, w: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}

/// 自主興行：会場・テレビ・出る選手を選ぶ
class _ShowBox extends StatelessWidget {
  const _ShowBox({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    if (g.shows.isNotEmpty) {
      final s = g.shows.first;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Text(tr('${venues[s.venue].ja}の興行が${(s.week - g.week).clamp(0, 99)}週後にある（${s.fighterIds.length}試合${s.tv ? '・テレビ中継' : ''}）', 'Your show at the ${venues[s.venue].en} is in ${(s.week - g.week).clamp(0, 99)} wk (${s.fighterIds.length} fights${s.tv ? ', TV' : ''})'),
            style: ts(13, w: FontWeight.w700, c: C.gold)),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(g.canPromote ? tr('自分のジムで興行を打つ。客の入りとテレビで稼ぐが、会場代と相手の報酬で赤字になることもある', 'Run your own card. Tickets and TV pay; venue and purses cost — you can lose money') : tr('評判${venues.first.rep}で、自分のジムの興行を打てるようになる', 'At reputation ${venues.first.rep} you can run your own shows'), style: ts(12, c: C.sub, h: 1.5)),
        const SizedBox(height: 6),
        OutlinedButton(
          onPressed: g.canPromote ? () => showSheet<void>(context: context, backgroundColor: C.surface, showDragHandle: true, isScrollControlled: true, builder: (_) => _PlanShow(ctl: ctl)) : null,
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), side: const BorderSide(color: C.line)),
          child: Text(tr('興行を打つ', 'Plan a show'), style: ts(13, w: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _PlanShow extends StatefulWidget {
  const _PlanShow({required this.ctl});
  final GameController ctl;
  @override
  State<_PlanShow> createState() => _PlanShowState();
}

class _PlanShowState extends State<_PlanShow> {
  int venue = 0;
  bool tv = false;
  int promo = 0;
  final picked = <int>{};

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game;
    final pool = g.showable();
    final card = [for (final f in pool) if (picked.contains(f.id)) f];
    final (income, cost) = g.showEstimate(venue, tv, card, promo: promo);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(tr('興行を打つ（6週後）', 'Plan a show (in 6 weeks)'), style: ts(17, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(tr('会場', 'Venue'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          for (final i in venueOrder)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(venue == i ? Icons.radio_button_checked : Icons.radio_button_off, color: venue == i ? C.red : C.faint),
              onTap: g.venueOpen(i) ? () => setState(() => venue = i) : null,
              title: Text('${venues[i].label}（${tr('${venues[i].seats}席', '${venues[i].seats} seats')}・${yen(venues[i].cost)}・${tr(const ['リング狭い', 'リングふつう', 'リング広い'][venues[i].ring], const ['small ring', 'standard ring', 'big ring'][venues[i].ring])}）', style: ts(13, w: FontWeight.w700, c: g.venueOpen(i) ? C.text : C.faint)),
              subtitle: g.venueOpen(i) ? null : Text(tr('評判${venues[i].rep}から', 'From reputation ${venues[i].rep}'), style: ts(11, c: C.faint)),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: tv,
            onChanged: g.gym.reputation >= tvRep ? (v) => setState(() => tv = v) : null,
            title: Text(tr('テレビ中継を付ける', 'Put it on TV'), style: ts(13, w: FontWeight.w700)),
            subtitle: Text(g.gym.reputation >= tvRep ? tr('目玉の選手の格で放映料が増える', 'TV money grows with your headliner') : tr('評判$tvRepから', 'From reputation $tvRep'), style: ts(11, c: C.faint)),
          ),
          Text(tr('宣伝', 'Promotion'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          for (var i = 0; i < showPromos.length; i++)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: promo & (1 << i) != 0,
              onChanged: (v) => setState(() => promo ^= 1 << i),
              title: Text('${tr(showPromos[i].$1, showPromos[i].$2)}（${yen(showPromos[i].$3)}）', style: ts(13, w: FontWeight.w700)),
              subtitle: Text(tr('客の入り +${(showPromos[i].$4 * 100).round()}%', 'Crowd +${(showPromos[i].$4 * 100).round()}%'), style: ts(11, c: C.faint)),
            ),
          Text(tr('出る選手（メイン＋前座。デビュー戦の若手も）', 'Fighters (main event and undercard, debuts too)'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          if (pool.isEmpty) Text(tr('出られる選手がいない（試合が決まっている・怪我・合宿・王者）', 'Nobody is free (booked, hurt, away or a champion)'), style: ts(12, c: C.faint)),
          if (g.fighters.any((f) => g.beltsOf(f).isNotEmpty)) Text(tr('王者は興行に出さない（王座の懸からない試合はしない。防衛戦の話を待つ）', 'Champions are left off the card (no non-title fights; wait for a defence)'), style: ts(12, c: C.faint)),
          for (final f in pool)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: picked.contains(f.id),
              onChanged: (v) => setState(() => v == true ? picked.add(f.id) : picked.remove(f.id)),
              title: Text(f.fullName, style: ts(13, w: FontWeight.w700)),
              subtitle: Text('${f.record}${g.beltsOf(f).isNotEmpty ? tr('・王者', ' · champion') : ''}', style: ts(11, c: C.sub)),
            ),
          const SizedBox(height: 6),
          Text(tr('見込み：入り ${yen(income)}・出 ${yen(cost)}・差し引き ${income - cost >= 0 ? '+' : '−'}${yen((income - cost).abs())}', 'Estimate: in ${yen(income)}, out ${yen(cost)}, net ${income - cost >= 0 ? '+' : '−'}${yen((income - cost).abs())}'),
              style: ts(13, w: FontWeight.w700, c: income >= cost ? C.good : C.warn)),
          Text(tr('客の入りの見込み ${(g.showFill(card, promo: promo) * 100).round()}%（KOや接戦が多いと物販も増える）', 'Expected crowd ${(g.showFill(card, promo: promo) * 100).round()}% (KOs and close fights sell merch)'), style: ts(11, c: C.faint)),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: card.isEmpty || g.gym.money < venues[venue].cost + g.promoCost(promo)
                ? null
                : () {
                    widget.ctl.planShow(venue, tv, card, promo: promo);
                    Navigator.of(context).pop();
                  },
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size.fromHeight(48)),
            child: Text(tr('興行を決める', 'Book the show'), style: ts(15, w: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}

/// 新人王戦：春は申し込み、シーズン中は勝ち残りと次の回
class _RookieBox extends StatelessWidget {
  const _RookieBox({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final can = [for (final f in g.fighters) if (g.canEnterRookie(f)) f];
    if (!g.rookieEntryOpen && g.rookie.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.gold),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.emoji_events_outlined, size: 18, color: C.gold),
          const SizedBox(width: 6),
          Text(tr('新人王戦', 'Rookie of the Year'), style: tsH(16)),
          const Spacer(),
          if (g.rookieEntryOpen) Text(tr('申し込みは5月の頭まで', 'Entries close early May'), style: ts(11, c: C.sub)),
        ]),
        const SizedBox(height: 4),
        Text(tr('C級・B級で6戦以下の選手が出られる（1階級に1人）。7月の1回戦から東日本決勝（10月末）、12月に全日本新人王決定戦。勝てば人気と評判、全日本新人王は日本ランキング入り',
                'C/B-class fighters with 6 or fewer bouts (one per weight class). Round 1 in July through the East final in November, All-Japan final in December. Wins bring fans and reputation; the All-Japan winner enters the national rankings'),
            style: ts(11, c: C.faint, h: 1.45)),
        for (final e in g.rookie.entries)
          if (g.fighter(e.key) != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  tr('${g.fighter(e.key)!.shortName}（${weightClasses[g.fighter(e.key)!.cls].ja}）：次は${Rookie.namesJa[e.value]}（${g.fightDay(g.week - g.yearWeek + Rookie.rounds[e.value])}）',
                      '${g.fighter(e.key)!.shortName} (${weightClasses[g.fighter(e.key)!.cls].en}): next is the ${Rookie.namesEn[e.value]} (${g.fightDay(g.week - g.yearWeek + Rookie.rounds[e.value])})'),
                  style: ts(13, w: FontWeight.w700)),
            ),
        for (final f in can)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Expanded(child: Text('${f.shortName}・${weightClasses[f.cls].label}・${f.record}', style: ts(13))),
              FilledButton(
                onPressed: () => ctl.enterRookie(f),
                style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
                child: Text(tr('申し込む', 'Enter'), style: ts(13, w: FontWeight.w700)),
              ),
            ]),
          ),
        if (g.rookieEntryOpen && can.isEmpty && g.rookie.isEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr('今年出られる選手はいない', 'No eligible fighters this year'), style: ts(12, c: C.sub))),
      ]),
    );
  }
}

/// 大会とイベント：最強挑戦者決定戦・A級トーナメント・大晦日の興行（海外遠征は選手の画面から）
class _EventBox extends StatelessWidget {
  const _EventBox({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final base = g.week - g.yearWeek;
    final can = [for (final f in g.fighters) if (g.canEnterAClass(f)) f];
    String day(int yw) => g.fightDay(base + yw + (yw < g.yearWeek - 1 ? 52 : 0));
    Widget line(String head, String body) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(head, style: ts(13, w: FontWeight.w700)),
            Text(body, style: ts(11, c: C.faint, h: 1.45)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.event_note, size: 18, color: C.gold),
          const SizedBox(width: 6),
          Text(tr('大会とイベント', 'Tournaments and events'), style: tsH(16)),
        ]),
        line(tr('最強挑戦者決定戦（${day(EvCal.elimFight)}）', 'Title eliminator (${day(EvCal.elimFight)})'),
            tr('11月に日本ランキング1〜3位の選手へ話が来る。勝てば日本王座への指名挑戦者', 'In November, fighters ranked 1–3 nationally get the call. The winner earns the national title shot')),
        line(tr('A級トーナメント（申し込みは8月・決勝は2月）', 'A-class tournament (entries in August, final in February)'),
            tr('A級で日本ランキング7位より下の選手が出られる（1階級に1人）。8回戦の勝ち抜き。優勝すれば日本ランキングの5位前後へ', 'Open to A-class fighters outside the national top 6 (one per class). Eight-rounders, knockout format. The winner jumps to around #5')),
        for (final e in g.aClass.entries)
          if (g.fighter(e.key) != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(tr('${g.fighter(e.key)!.shortName}：次は${EvCal.aNamesJa[e.value]}（${day(EvCal.aRounds[e.value])}）', '${g.fighter(e.key)!.shortName}: next is the ${EvCal.aNamesEn[e.value]} (${day(EvCal.aRounds[e.value])})'), style: ts(13, w: FontWeight.w700, c: C.gold)),
            ),
        for (final f in can)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Expanded(child: Text('${f.shortName}・${weightClasses[f.cls].label}・${f.record}', style: ts(13))),
              FilledButton(
                onPressed: () => ctl.enterAClass(f),
                style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
                child: Text(tr('申し込む', 'Enter'), style: ts(13, w: FontWeight.w700)),
              ),
            ]),
          ),
        line(tr('大晦日の興行（12月31日）', "New Year's Eve show (31 December)"),
            tr('11月に人気40以上（王者は30以上）の選手を1人招待。報酬はふつうの2倍、勝てば人気+10', 'In November, one fighter with 40+ fans (30+ for champions) is invited. Double purse, +10 fans for a win')),
        line(tr('海外遠征（いつでも・選手の画面から）', 'Fighting abroad (any time, from the fighter screen)'),
            tr('アメリカ・メキシコ・フィリピン。報酬は多いが敵地で、渡航費がかかる', 'USA, Mexico or the Philippines. Bigger purses, but away judging and travel costs')),
      ]),
    );
  }
}
