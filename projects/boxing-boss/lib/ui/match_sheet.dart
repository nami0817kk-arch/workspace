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

/// 相手を選ぶ：候補6〜8人から選び、試合の時期を決めて申し込む（1〜2週で返事）
Future<void> showMatchSheet(BuildContext context, GameController ctl, Fighter f) => showSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => _MatchSheet(ctl: ctl, f: f),
    );

class _MatchSheet extends StatefulWidget {
  const _MatchSheet({required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  State<_MatchSheet> createState() => _MatchSheetState();
}

class _MatchSheetState extends State<_MatchSheet> {
  WhenWanted when = WhenWanted.normal;

  @override
  Widget build(BuildContext context) {
    final g = widget.ctl.game, f = widget.f;
    final opts = g.matchOptions(f);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(tr('${f.shortName}の相手を選ぶ', 'Pick an opponent for ${f.shortName}'), style: tsH(19)),
          const SizedBox(height: 4),
          Text(tr('申し込むと1〜2週で返事が来る。格上やランキング上位ほど断られやすい', 'Replies take 1–2 weeks. Higher-ranked camps turn you down more often'), style: ts(11, c: C.faint, h: 1.45)),
          const SizedBox(height: 10),
          if (opts.isNotEmpty) ...[ // 王者は候補が無いので、時期も出さない
          Text(tr('試合の時期', 'When'), style: ts(12, w: FontWeight.w700, c: C.sub)),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 4, children: [
            for (final w in WhenWanted.values)
              Padding(
                padding: EdgeInsets.zero,
                child: ChoiceChip(
                  label: Text('${w.label}（${tr('${w.weeks}週後', 'in ${w.weeks} wk')}）', style: ts(12, w: FontWeight.w700, c: w == when ? Colors.white : C.text)),
                  selected: w == when,
                  selectedColor: C.redDeep,
                  backgroundColor: C.surface2,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => when = w),
                ),
              ),
          ]),
          ],
          const SizedBox(height: 8),
          if (opts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(tr('王者は王座の懸からない試合を組まない。防衛戦の話を待つか、上の王座へ申し込もう', 'Champions do not take non-title fights. Wait for a defense, or ask for a bigger title'), style: ts(13, c: C.sub, h: 1.5)),
            ),
          for (final o in opts) _OptionCard(ctl: widget.ctl, f: f, o: o, when: when),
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
