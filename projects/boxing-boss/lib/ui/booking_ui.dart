import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/fairmatch.dart';
import '../game/fighter.dart';
import '../game/gym.dart';
import '../game/gymplus.dart';
import '../game/lang.dart';
import '../game/matchmaking.dart';
import '../game/scoutplus.dart';
import '../game/stats.dart';
import '../game/world.dart';
import 'controller.dart';
import 'theme.dart';

/// ④ 決めること（試合直前の相手の変更・会見・公開練習・上の階級の王座）
class DecisionCard extends StatelessWidget {
  const DecisionCard({super.key, required this.ctl, required this.d});
  final GameController ctl;
  final Decision d;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final f = g.fighter(d.fid);
    final o = g.fixtureOf(d);
    final opp = o?.opp.fullName ?? '';
    final (ja, en) = switch (d.kind) {
      'inj' => ('${f?.shortName}の相手 $opp が怪我。代役を受けるか', '${f?.shortName}\'s opponent $opp is hurt. Take a late replacement?'),
      'miss' => ('$opp が計量に失敗。そのまま戦うか（報酬の2割がこちらに。王座はこちらが勝った時だけ懸かる）', '$opp missed weight. Fight anyway? (You get 20% of his purse; the title is only at stake for your man)'),
      'shift' => ('${f?.shortName}の試合が${d.data['n']}週ずれる。受け入れるか', '${f?.shortName}\'s fight is moving ${d.data['n']} weeks. Accept?'),
      'press' => ('${f?.shortName}の試合の記者会見。どう臨むか', 'Press conference for ${f?.shortName}. How do you play it?'),
      'open' => ('${f?.shortName}の公開練習。見せるか（盛り上がるが癖を読まれやすい）', 'Open workout for ${f?.shortName}? (More buzz, but habits get read)'),
      'up' => ('${f?.shortName}が上の階級の王座を取った。移るか', '${f?.shortName} won a belt a division up. Move up?'),
      'fix' => ('${Facility.values[(d.data['f'] as num).toInt()].ja}が壊れた。どうするか', 'The ${Facility.values[(d.data['f'] as num).toInt()].en} broke. What now?'),
      _ => ('', ''),
    };
    final hints = switch (d.kind) {
      'press' => [
          tr('前評判+5', 'Buzz +5'),
          tr('前評判+20。好戦的・目立ちたがりは乗る、大舞台で固まる子は重圧', 'Buzz +20. Fires up aggressive types; weighs on nervous ones'),
          tr('前評判+3。冷静な子は落ち着く', 'Buzz +3. Settles calm fighters'),
          tr('前評判+8。選手を守る', 'Buzz +8. Shields your fighter'),
        ],
      'fix' => () {
          final fac = Facility.values[(d.data['f'] as num).toInt()];
          return [yen(g.repairCost(fac)), yen(g.renewCost(fac)), tr('効きがないまま', 'stays broken')];
        }(),
      _ => <String>[],
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr(ja, en), style: ts(13, w: FontWeight.w700, h: 1.45)),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < d.choices.length; i++)
            OutlinedButton(
              onPressed: () => ctl.act(() => g.decide(d, i)),
              style: OutlinedButton.styleFrom(side: BorderSide(color: i == 0 ? C.gold : C.line), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), minimumSize: const Size(0, 36)),
              child: Column(children: [
                Text(tr(d.choices[i].$1, d.choices[i].$2), style: ts(13, w: FontWeight.w700, c: i == 0 ? C.gold : C.text)),
                if (i < hints.length) Text(hints[i], style: ts(10, c: C.faint)),
              ]),
            ),
        ]),
      ]),
    );
  }
}

/// ④ア プロモーターとの付き合い（ジムの「人」）
class PromoterBox extends StatelessWidget {
  const PromoterBox({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final rel = g.proRel;
    final ex = g.exclusive;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (ex != null) Text(tr('${ex.ja}と専属契約中（あと${g.exclusiveLeft}週）', 'Exclusive with ${ex.en} (${g.exclusiveLeft} wk left)'), style: ts(12, w: FontWeight.w700, c: C.gold)),
        for (final p in Promoter.values)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(p.label, style: ts(13, w: FontWeight.w700))),
                Text(tr('付き合い ${rel[p.index].round()}', 'Relationship ${rel[p.index].round()}'), style: ts(12, c: C.sub)),
              ]),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: rel[p.index] / 100, minHeight: 5, color: rel[p.index] >= 60 ? C.gold : C.red, backgroundColor: C.line),
              ),
              Text(p.desc, style: ts(11, c: C.faint, h: 1.4)),
              if (g.canSign(p))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => ctl.act(() => g.signExclusive(p)),
                    child: Text(tr('専属契約を結ぶ（1年）', 'Sign an exclusive deal (1 year)'), style: ts(12, w: FontWeight.w700, c: C.gold)),
                  ),
                ),
            ]),
          ),
      ]),
    );
  }
}

/// ④エ・カ 選手の画面：団体ごとの世界ランキング・今年の計画・王座の扱い
class BookingBox extends StatelessWidget {
  const BookingBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final orgs = g.orgRanksLine(f);
    final plan = g.planLine(f);
    final p = g.planOf(f);
    final belts = g.beltsOf(f);
    final worldChamp = belts.any((b) => b.world);
    final others = worldChamp ? [for (final b in Belt.of(Tier.world)) if (!belts.contains(b)) b] : <Belt>[];
    if (orgs.isEmpty && plan.isEmpty && belts.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (orgs.isNotEmpty) Text(tr('世界ランキング（団体ごと）：$orgs', 'World rankings by body: $orgs'), style: ts(12, c: C.sub, h: 1.45)),
        if (f.x['itm'] != null) Text(tr('${Belt.read(f.x['itm']).ja}暫定王者', '${Belt.read(f.x['itm']).en} interim champion'), style: ts(12, w: FontWeight.w700, c: C.gold)),
        if (f.x['rest'] == 1) Text(tr('休養王者（戻れば暫定王者と統一戦）', 'Champion in recess (unifies with the interim champ on return)'), style: ts(12, w: FontWeight.w700, c: C.gold)),
        if (plan.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(plan, style: ts(12, w: FontWeight.w700, h: 1.45)),
          Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(tr('試合の数', 'Fights'), style: ts(11, c: C.faint)),
            IconButton(visualDensity: VisualDensity.compact, onPressed: () => ctl.act(() => g.setPlanFights(f, (p!['n'] as num).toInt() - 1)), icon: const Icon(Icons.remove, size: 16)),
            IconButton(visualDensity: VisualDensity.compact, onPressed: () => ctl.act(() => g.setPlanFights(f, (p!['n'] as num).toInt() + 1)), icon: const Icon(Icons.add, size: 16)),
            Text(tr('育てる所', 'Focus'), style: ts(11, c: C.faint)),
            for (final s in StatGroup.values)
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                label: Text(s.label, style: ts(11, w: FontWeight.w700)),
                selected: (p!['g'] as num).toInt() == s.index,
                selectedColor: C.redDeep,
                onSelected: (_) => ctl.act(() => g.setPlanFocus(f, s)),
              ),
          ]),
        ],
        for (final b in belts)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => _vacate(context, b), child: Text(tr('${b.ja}王座を返上する', 'Vacate the ${b.en} title'), style: ts(12, w: FontWeight.w700, c: C.warn))),
          ),
        for (final b in others)
          if ((g.worldOf(f.cls).champs[b] ?? 0) > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  final (_, ja, en) = ctl.act(() => g.askUnify(f, b));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(ja, en))));
                },
                child: Text(tr('${b.ja}王者に統一戦を申し込む', 'Ask the ${b.en} champion to unify'), style: ts(12, w: FontWeight.w700, c: C.gold)),
              ),
            ),
      ]),
    );
  }

  Future<void> _vacate(BuildContext context, Belt b) async {
    final r = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: C.surface,
        title: Text(tr('${b.ja}王座を返上する理由', 'Why vacate the ${b.en} title?'), style: ts(16, w: FontWeight.w800)),
        children: [
          if (!b.world) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 0), child: Text(tr('上の王座を狙う（上の段の上位に入りやすい）', 'Chase a bigger title (start high in the next rankings)'), style: ts(13))),
          // 階級を上げられる体で、防衛戦のほかに予定がないときだけ。怪我・休養は怪我の選手だけ
          if (ctl.game.canMoveUpClass(f)) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 1), child: Text(tr('階級を上げる（新しい階級の上位から）', 'Move up a division (start near the top)'), style: ts(13))),
          if (f.injured) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 2), child: Text(tr('怪我・休養（休養王者になる。暫定王座の決定戦の後、戻れば統一戦）', 'Injury or rest (become champion in recess; unify with the interim champ when back)'), style: ts(13))),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx), child: Text(tr('やめる', 'Cancel'), style: ts(13, c: C.sub))),
        ],
      ),
    );
    if (r != null) ctl.act(() => ctl.game.vacateBelt(f, b, r));
  }
}

/// ⑤カ 約束の帳面（扱いのタブ）
class PromiseBox extends StatelessWidget {
  const PromiseBox({super.key, required this.ctl, required this.f});
  final GameController ctl;
  final Fighter f;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final l = g.promisesOf(f);
    if (l.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('約束の帳面', 'Promise book'), style: ts(13, w: FontWeight.w800, c: C.gold)),
        for (var i = 0; i < l.length; i++)
          Row(children: [
            Expanded(
              child: Text(
                  tr('${ScoutPlus.promiseJa('${l[i]['k']}')}${l[i]['s'] == 1 ? '（周りへの約束）' : ''}・あと${((l[i]['due'] as num).toInt() - g.week).clamp(0, 999)}週',
                      '${ScoutPlus.promiseEn('${l[i]['k']}')}${l[i]['s'] == 1 ? ' (to his people)' : ''} · ${((l[i]['due'] as num).toInt() - g.week).clamp(0, 999)} wk'),
                  style: ts(12, h: 1.5)),
            ),
            if (l[i]['ext'] != 1)
              TextButton(onPressed: () => ctl.act(() => g.extendPromise(f, i)), child: Text(tr('延ばしてもらう', 'Ask for time'), style: ts(11, w: FontWeight.w700, c: C.sub))),
          ]),
      ]),
    );
  }
}
