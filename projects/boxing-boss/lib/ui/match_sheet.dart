import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fighter.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import '../game/match.dart';
import '../game/persona.dart';
import '../game/fairmatch.dart';
import 'controller.dart';
import 'face.dart';
import 'opp_sheet.dart';
import 'theme.dart';
import 'fighter_strip.dart';
import '../game/game.dart';
import '../game/world.dart';
import '../game/stats.dart';

/// 試合を組む：ふつうの相手（候補から時期を決めて申し込む・1〜2週で返事）と、ランキング上位に挑む（返事はその場）を1枚に
Future<void> showMatchSheet(BuildContext context, GameController ctl, Fighter f) => showSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => _MatchSheet(ctl: ctl, f: f, outer: ScaffoldMessenger.maybeOf(context)),
    );

/// 試合を組めない理由（組めるなら null）
String? matchBlock(Game g, Fighter f) {
  if (!f.licensed) return tr('プロのライセンスがない', 'No pro license yet');
  if (f.age < 17) return tr('17歳になるまで試合に出られない', 'Can fight from 17');
  if (f.sidelined || f.injured) return tr('怪我が治るまで組めない', 'Injured');
  if (g.booked(f)) return tr('試合が決まっている', 'Already booked');
  if (g.offers.any((x) => x.fighterId == f.id)) return tr('届いた話に返事をする', 'Answer the offer first');
  return null;
}

class _MatchSheet extends StatefulWidget {
  const _MatchSheet({required this.ctl, required this.f, this.outer});
  final GameController ctl;
  final Fighter f;
  final ScaffoldMessengerState? outer;
  @override
  State<_MatchSheet> createState() => _MatchSheetState();
}

class _MatchSheetState extends State<_MatchSheet> {
  WhenWanted when = WhenWanted.normal;

  Widget _part(String t, String sub) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Transform.rotate(angle: 0.785, child: Container(width: 7, height: 7, color: C.gold)),
            const SizedBox(width: 8),
            Text(t, style: ts(15, w: FontWeight.w700, c: C.gold)),
          ]),
          const SizedBox(height: 2),
          Text(sub, style: ts(11.5, c: C.sub, h: 1.45)),
        ]),
      );

  Widget _note(String t) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(t, style: ts(13, c: C.sub, h: 1.5)));

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game, f = widget.f;
    final block = matchBlock(g, f);
    final opts = block == null && !g.asking(f) ? g.matchOptions(f) : const <MatchOption>[];
    final champ = g.beltsOf(f).isNotEmpty;
    final wait = 4 - (g.week - f.lastChallenge);
    final targets = block == null && wait <= 0 ? g.challengeTargets(f) : const <(Npc, Tier, bool)>[];
    final (st, sc) = standingLine(g, f);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Row(children: [
            Face(seed: f.faceSeed, art: f.face, size: 40, hurt: f.injured),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('${f.shortName}の試合を組む', 'Make a fight for ${f.shortName}'), style: tsH(18)),
                Text('${weightClasses[f.cls].label}・${f.record}・$st', style: ts(12, c: sc)),
              ]),
            ),
          ]),
          if (block != null) _note(tr('今は組めない：$block', "Can't book now: $block")),
          if (block == null) ...[
            _part(tr('ふつうの相手', 'Regular opponents'), tr('候補から相手と時期を選んで申し込む。1〜2週で返事。格上ほど断られやすい', 'Pick an opponent and a date. Replies take 1–2 weeks; stronger camps say no more often')),
            if (g.asking(f))
              _note(tr('相手の陣営に申し込んで返事待ち（1〜2週）', 'Waiting for the other camp to reply (1–2 weeks)'))
            else if (champ)
              _note(tr('王者は王座の懸からない試合を組まない。防衛戦の話を待つか、下の「ランキング上位に挑む」で上の王座へ', 'Champions do not take non-title fights. Wait for a defence, or go for a bigger title below'))
            else ...[
              Text(tr('試合の時期', 'When'), style: ts(12, w: FontWeight.w700, c: C.sub)),
              const SizedBox(height: 4),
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
              const SizedBox(height: 8),
              if (opts.isEmpty) _note(tr('今は候補がいない', 'No candidates right now')),
              for (final o in opts) _OptionCard(ctl: widget.ctl, f: f, o: o, when: when),
            ],
            _part(tr('ランキング上位に挑む', 'Challenge the rankings'), tr('自分より上のランカーや王者に挑む。返事はその場で来る。断られたら4週あける', 'Go after fighters ranked above him, or a champion. They answer at once; after a refusal wait 4 weeks')),
            if (wait > 0)
              _note(tr('断られたばかり。あと$wait週で申し込める', 'Turned down recently. Try again in $wait wk'))
            else if (targets.isEmpty)
              _note(tr('挑める相手はまだいない。勝ってランキングの近くまで上がると選べる', 'No one to challenge yet. Win more to get near the rankings'))
            else
              for (final (n, t, title) in targets) _ChallengeCard(ctl: widget.ctl, f: f, n: n, t: t, title: title, outer: widget.outer),
          ],
        ]),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.ctl, required this.f, required this.n, required this.t, required this.title, this.outer});
  final GameController ctl;
  final Fighter f;
  final Npc n;
  final Tier t;
  final bool title;
  final ScaffoldMessengerState? outer;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final win = g.winChance(f, n);
    final belt = title ? g.titleOfNpc(f.cls, n.id) : null;
    final rank = g.ranking(f.cls, t).indexOf(n);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: cardDeco(border: title ? C.gold : C.goldEdge),
      child: Row(children: [
        InkWell(onTap: () => showOppSheet(context, ctl, f, n), child: Face(seed: n.seed, art: n.face, size: 44)),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: () => showOppSheet(context, ctl, f, n),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.fullName, style: ts(15, w: FontWeight.w700), overflow: TextOverflow.ellipsis),
              Text(
                  title
                      ? tr('${belt?.ja ?? t.ja}王者', '${belt?.en ?? t.en} champion')
                      : rank >= 0
                          ? tr('${t.ja}${rank + 1}位', '${t.en} #${rank + 1}')
                          : tr('${t.ja}ランカー', '${t.en} ranked'),
                  style: ts(12, w: FontWeight.w700, c: title ? C.gold : C.sub)),
              Text('${n.record}・${tr('勝てる見込み${(win * 10).round()}割', 'win ~${(win * 100).round()}%')}', style: ts(11, c: C.sub)),
            ]),
          ),
        ),
        const SizedBox(width: 6),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            final ok = ctl.challenge(f, n, t, title);
            outer?.showSnackBar(SnackBar(
              content: Text(ok ? tr('${n.fullName}が受けた！試合が決まった', '${n.fullName} accepted! Fight booked') : tr('${n.fullName}の陣営に断られた', "${n.fullName}'s camp said no")),
            ));
          },
          style: FilledButton.styleFrom(backgroundColor: title ? const Color(0xFF8A6A22) : C.red, minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 14)),
          child: Text(tr('挑む', 'Challenge'), style: ts(13, w: FontWeight.w700)),
        ),
      ]),
    );
  }
}

/// 予定のタブの「試合を組む」の1行（選手ごと）。押すと試合を組むシート
class MatchMakeRow extends StatelessWidget {
  const MatchMakeRow({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final block = matchBlock(g, f);
    final (st, sc) = standingLine(g, f);
    final o = g.nextFixture(f);
    final status = o != null
        ? tr('次の試合 ${g.fightDay(o.week)}', 'Next: ${g.fightDay(o.week)}')
        : block ?? (g.asking(f) ? tr('申し込んで返事待ち', 'Waiting on a reply') : tr('組める', 'Free to book'));
    final can = block == null;
    return InkWell(
      onTap: can ? () => showMatchSheet(context, ctl, f) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Row(children: [
          Face(seed: f.faceSeed, art: f.face, size: 38, hurt: f.injured),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(f.shortName, style: ts(14, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 6),
                Text(weightClasses[f.cls].label, style: ts(11, c: C.sub)),
              ]),
              if (f.licensed) Text(st, style: ts(12, w: FontWeight.w700, c: sc)),
              Text(status, style: ts(11.5, c: can ? C.sub : C.faint), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          if (can)
            FilledButton(
              onPressed: () => showMatchSheet(context, ctl, f),
              style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 14)),
              child: Text(tr('試合を組む', 'Make a fight'), style: ts(12.5, w: FontWeight.w700)),
            ),
        ]),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.ctl, required this.f, required this.o, required this.when});
  final GameController ctl;
  final Fighter f;
  final MatchOption o;
  final WhenWanted when;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game, n = o.opp;
    final win = g.winChance(f, n), acc = g.acceptChance(f, o);
    final rank = g.rankAfterWin(f, o), rt = g.rankTier(f);
    final e = styleEdge(f.style, n.style);
    final rounds = g.licenseRounds(f);
    final purse = g.pay(f, rounds, ranked: o.ranked); // 申し込んで決まる報酬と同じ（段と人気が掛かる）
    final r = g.rankOf(f, rt);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: cardDeco(border: o.ranked ? C.gold : C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => showOppSheet(context, ctl, f, n),
          child: Row(children: [
          Face(seed: n.seed, art: n.face, size: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(n.fullName, style: ts(15, w: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 6),
                Chip2(o.ranked ? tr('${o.tier!.ja}ランカー', '${o.tier!.en} ranked') : n.region == 'jp' ? tr('ランキング外', 'Unranked') : tr('海外', 'Overseas'), color: o.ranked ? C.redDeep : C.surface2),
              ]),
              Text('${n.record}・${n.regionLabel}・${tr('${n.age}歳', 'age ${n.age}')}', style: ts(11, c: C.sub)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(tr('勝てる見込み', 'Win chance'), style: ts(9, c: C.faint)),
            Text(tr('${(win * 10).round()}割', '${(win * 100).round()}%'), style: ts(17, w: FontWeight.w800, c: win >= 0.65 ? C.good : win >= 0.4 ? C.text : C.warn)),
          ]),
        ]),
        ),
        const SizedBox(height: 6),
        Text('${tr('型', 'Style')}：${n.style.label}${e > 0 ? tr('（有利）', ' (good match-up)') : e < 0 ? tr('（苦手）', ' (bad match-up)') : ''}', style: ts(12, c: e > 0 ? C.good : e < 0 ? C.warn : C.sub)),
        Text(
            rank != null
                ? tr('勝てば${rt.ja}ランキング$rank位くらい${r != null && r <= rank ? '（今と変わらない）' : ''}', 'A win puts him around #$rank in the ${rt.en} rankings${r != null && r <= rank ? ' (no change)' : ''}')
                : tr('勝ってもまだ${rt.ja}ランキング外', 'Still outside the ${rt.en} rankings even with a win'),
            style: ts(12, w: FontWeight.w700, c: rank != null ? C.gold : C.sub)),
        Text(tr('$rounds回戦・報酬${yen(purse)}（ジムに${yen((purse * gymCut).round())}）・受けてくれる見込み${(acc * 10).round()}割', '$rounds rounds · purse ${yen(purse)} (gym ${yen((purse * gymCut).round())}) · ~${(acc * 100).round()}% they say yes'),
            style: ts(11, c: C.sub, h: 1.4)),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton.icon(
            onPressed: () => showOppSheet(context, ctl, f, n),
            icon: const Icon(Icons.search, size: 16, color: C.gold),
            label: Text(tr('詳しく', 'Details'), style: ts(12, w: FontWeight.w700, c: C.gold)),
          ),
          const SizedBox(width: 6),
          FilledButton(
            onPressed: g.asking(f) || g.booked(f)
                ? null
                : () {
                    ctl.askMatch(f, o, when);
                    Navigator.of(context).pop();
                  },
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
            child: Text(tr('申し込む', 'Ask'), style: ts(13, w: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }
}
