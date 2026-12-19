import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import '../game/legacy.dart';
import 'controller.dart';
import 'records_screen.dart';
import 'sound.dart';
import 'theme.dart';
import '../game/gymplus.dart';
import '../game/gymbook.dart';
import '../game/rivalgyms.dart';
import 'legacy_ui.dart';
import 'store_ui.dart';
import 'booking_ui.dart';
import '../game/coaching.dart';
import '../game/stats.dart';

/// ジム：お金・設備・トレーナー・スカウト・設定
class GymScreen extends StatelessWidget {
  const GymScreen({super.key, required this.ctl});
  final GameController ctl;

  @override
  Widget build(BuildContext context) {
    final g = ctl.game, gym = g.gym;
    final bk = g.weekBook(); // ホームの「／週」・週のまとめと同じ帳簿
    final net = bk.net;
    final next = g.nextPremises;
    return DefaultTabController(
      length: 3,
      child: Column(children: [
        TabBanner(
          asset: 'assets/banner/office.jpg',
          title: gym.name,
          height: 130,
          trailing: IconButton(tooltip: tr('設定', 'Settings'), onPressed: () => _settings(context), icon: const Icon(Icons.settings_outlined, color: C.text, shadows: [Shadow(color: Color(0xCC000000), blurRadius: 8)])),
        ),
        TabBar(
          labelStyle: ts(13, w: FontWeight.w700),
          unselectedLabelStyle: ts(13),
          labelColor: C.gold,
          unselectedLabelColor: C.sub,
          indicatorColor: C.gold,
          dividerColor: C.line,
          tabs: [Tab(text: tr('経営', 'Business')), Tab(text: tr('人', 'People')), Tab(text: tr('記録', 'Records'))],
        ),
        Expanded(
          child: TabBarView(children: [
            ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              _PolicyBox(ctl: ctl),
              FirstHint(seen: g.hintSeen('gym'), onClose: () => ctl.seeHint('gym'), text: tr('ジムのタブでは、お金・建物・設備（経営）、トレーナーと会長（人）、ランキングや年表（記録）を見る。設定は右上の歯車。', 'Money, premises and facilities (Business), coaches and the boss (People), rankings and the timeline (Records). Settings are under the gear.')),
      SectionTitle(tr('お金（1週あたり）', 'Money (per week)')),
      _Box(children: [
        _line(tr('所持金', 'Cash'), yen(gym.money), big: true),
        _line(tr('練習生の月謝（${gym.members.round()}人）', 'Member fees (${gym.members.round()})'), '+${yen(bk.fees)}'),
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 4),
          child: Text([for (final l in Layer.values) '${l.label} ${gym.layers[l]!.round()}${tr('人', '')}'].join(tr('・', ' · ')), style: ts(11, c: C.faint)),
        ),
        if (bk.sponsor > 0) _line(tr('スポンサー', 'Sponsors'), '+${yen(bk.sponsor)}'),
        _line(tr('家賃と設備の維持', 'Rent and upkeep'), '−${yen(bk.upkeep)}'),
        _line(tr('トレーナーの給料・寮', 'Coach wages and dorm'), '−${yen(bk.wages)}'),
        if (bk.staff > 0) _line(tr('スタッフの給料', 'Staff wages'), '−${yen(bk.staff)}'),
        if (bk.inspect > 0) _line(tr('設備の点検の契約', 'Maintenance contract'), '−${yen(bk.inspect)}'),
        if (bk.support > 0) _line(tr('生活の援助', 'Living support'), '−${yen(bk.support)}'),
        if (gym.debt > 0) _line(tr('借金の利子（借金${yen(gym.debt)}）', 'Interest (debt ${yen(gym.debt)})'), '−${yen(bk.interest)}', color: C.warn),
        const Divider(height: 16),
        _line(tr('差し引き', 'Net'), '${net >= 0 ? '+' : '−'}${yen(net.abs())}', color: net >= 0 ? C.good : C.red),
        const SizedBox(height: 4),
        Text(tr('試合の報酬は、選手の取り分の3分の1がジムに入る。王者が出るとスポンサーが付き、評判で練習生が増える。お金が足りないと借りてしのぐが、返せなくなると何かを手放すことになる。', 'The gym takes a third of each purse. Champions bring sponsors; reputation brings members. Run short and you borrow — borrow too much and something has to go.'), style: ts(11, c: C.faint, h: 1.5)),
        if (gym.debt > 0) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            for (final v in [1000000, 5000000])
              OutlinedButton(
                onPressed: gym.money >= 1 ? () => ctl.repay(v) : null,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), side: const BorderSide(color: C.line)),
                child: Text(tr('${yen(v)}返す', 'Repay ${yen(v)}'), style: ts(12, w: FontWeight.w700)),
              ),
            OutlinedButton(
              onPressed: gym.money >= 1 ? () => ctl.repay(gym.debt) : null,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), side: const BorderSide(color: C.line)),
              child: Text(tr('返せるだけ返す', 'Repay all you can'), style: ts(12, w: FontWeight.w700)),
            ),
          ]),
        ],
      ]),
      SectionTitle(tr('建物', 'Premises')),
      _Box(children: [
        _line(gym.premises.label, tr('選手${gym.slots}人・練習生${gym.premises.cap}人まで', '${gym.slots} fighters · ${gym.premises.cap} members')),
        if (next != null) ...[
          const SizedBox(height: 6),
          Text(tr('次は${next.ja}（評判${next.rep}・${yen(next.cost)}）。選手${next.slots}人・練習生${next.cap}人まで', 'Next: ${next.en} (reputation ${next.rep}, ${yen(next.cost)}). ${next.slots} fighters, ${next.cap} members'), style: ts(12, c: C.sub, h: 1.4)),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: g.canMove() ? ctl.move : null,
            style: FilledButton.styleFrom(backgroundColor: C.redDeep, minimumSize: const Size.fromHeight(42)),
            child: Text(tr('${next.ja}に移る', 'Move to the ${next.en}'), style: ts(13, w: FontWeight.w700)),
          ),
        ],
      ]),
      SectionTitle(tr('設備', 'Facilities'), trailing: Text(tr('評判 ${gym.reputation.round()}/100', 'Reputation ${gym.reputation.round()}/100'), style: ts(11, c: C.faint))),
      for (final f in Facility.values)
        if (facilityCap(f, gym.premises) > 0 || gym.rawLevel(f) > 0) _FacilityRow(ctl: ctl, fac: f),
      SwitchListTile(
        value: gym.inspect,
        onChanged: (v) => ctl.act(() => g.setInspect(v)),
        activeThumbColor: C.gold,
        title: Text(tr('点検の契約（週${yen(GymPlus.inspectFee)}）', 'Maintenance contract (${yen(GymPlus.inspectFee)}/wk)'), style: ts(14, w: FontWeight.w700)),
        subtitle: Text(tr('設備が壊れる見込みが半分になる', 'Halves the chance of breakdowns'), style: ts(11, c: C.sub)),
      ),
            ]),
            ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              SectionTitle(tr('会長', 'The boss'), trailing: Text(tr('${g.legacy.gen}代目', 'Generation ${g.legacy.gen}'), style: ts(11, c: C.faint))),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${tr(g.bossJa, g.bossEn)}（${tr('${g.legacy.bossAge}歳', 'age ${g.legacy.bossAge}')}・${g.bg.label}・${tr('腕', 'skill')} ${g.legacy.level}/10）', style: ts(14, w: FontWeight.w700)),
                  Text(g.bg.desc, style: ts(12, c: C.sub, h: 1.4)),
                  if (g.legacy.pastBosses.isNotEmpty)
                    Text(tr('歴代：${g.legacy.pastBosses.map(g.pastBossName).join('・')}', 'Past bosses: ${g.legacy.pastBosses.map(g.pastBossName).join(', ')}'), style: ts(12, c: C.sub)),
                ]),
              ),
      SectionTitle(tr('トレーナー', 'Coaches'), trailing: Text(tr('${gym.trainers.length}/${g.coachCap}人（1人が見るのは3人まで）', '${gym.trainers.length}/${g.coachCap} (3 fighters each)'), style: ts(12, c: C.faint))),
      for (final t in gym.trainers) _TrainerRow(ctl: ctl, t: t),
      SectionTitle(tr('後継ぎ', 'Successor')),
      HeirBox(ctl: ctl),
      SectionTitle(tr('スタッフ', 'Staff'), trailing: Text(tr('各1人まで', 'One of each'), style: ts(12, c: C.faint))),
      _StaffBox(ctl: ctl),
      SectionTitle(tr('目を引く練習生', 'Members who stand out')),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(g.notableMembers().map((x) => '・$x').join('\n'), style: ts(12, c: C.sub, h: 1.5))),
      SectionTitle(tr('プロモーター', 'Promoters'), trailing: Text(tr('付き合いが深いほど良い話', 'Closer ties, better offers'), style: ts(12, c: C.faint))),
      PromoterBox(ctl: ctl),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: OutlinedButton(
          onPressed: !g.canHireCoach ? null : () => _hire(context),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), side: const BorderSide(color: C.line)),
          child: Text(tr('トレーナーを探す', 'Find a coach'), style: ts(13, w: FontWeight.w700, c: C.text)),
        ),
      ),
            ]),
            RecordsScreen(ctl: ctl),
          ]),
        ),
      ]),
    );
  }

  /// 設定（音・言語・広告を消す・購入を復元・案内・会長を退く・やり直す）
  void _settings(BuildContext context) {
    final g = ctl.game;
    showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 4), child: Text(tr('設定', 'Settings'), style: ts(17, w: FontWeight.w700))),
      StatefulBuilder(
        builder: (context, set) => SwitchListTile(
          title: Text(tr('音（効果音と曲）', 'Sound (effects and music)'), style: ts(14)),
          value: Sound.on,
          onChanged: (_) => set(ctl.toggleSound),
        ),
      ),
      ListTile(
        title: Text(tr('言語', 'Language'), style: ts(14)),
        trailing: Text(Lang.ja ? '日本語' : 'English', style: ts(14, w: FontWeight.w700, c: C.sub)),
        onTap: ctl.toggleLang,
      ),
      if (ctl.monetization != null) AdFreeSection(m: ctl.monetization!),
      const InfoLinks(),
      if (g.legacy.bossAge >= 60)
        ListTile(
          title: Text(tr('会長を退く（後継ぎに任せる）', 'Step down (hand over to a successor)'), style: ts(14)),
          subtitle: Text(
              g.heirAge() != null
                  ? tr('${g.legacy.bossAge}歳。指名した後継ぎ（${g.heir!['n']}）が次の会長になる', 'Age ${g.legacy.bossAge}. Your named successor (${g.heir!['ne']}) takes over')
                  : g.gym.trainers.isNotEmpty
                      ? tr('${g.legacy.bossAge}歳。トレーナーの中で一番腕のいい人が次の会長になる', 'Age ${g.legacy.bossAge}. Your best coach takes over')
                      : tr('${g.legacy.bossAge}歳。後継ぎもトレーナーもいないので、退くとジムを手放すことになる', 'Age ${g.legacy.bossAge}. With no successor or coach, stepping down means giving up the gym'),
              style: ts(11, c: g.heirAge() == null && g.gym.trainers.isEmpty ? C.red : C.faint)),
          onTap: () async {
            // 後継ぎを指名していれば、最後の言葉を選んで譲る（後継ぎの欄と同じ）
            if (g.heirAge() != null) {
              await askHandOver(context, ctl);
              return;
            }
            final none = g.gym.trainers.isEmpty;
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: C.surface,
                title: Text(tr('会長を退きますか？', 'Step down?'), style: ts(17, w: FontWeight.w700)),
                content: Text(
                    none
                        ? tr('後を継ぐ人がいないので、ジムを手放すことになる。歴代の記録を見て、新しく始める。', 'There is no one to take over, so the gym will be given up. You will see its history and start again.')
                        : tr('年表に残り、後継ぎが次の代の会長になる。ジムと選手はそのまま続く。', 'It goes in the timeline and your successor becomes the next boss. The gym carries on.'),
                    style: ts(14, h: 1.5)),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('まだ続ける', 'Not yet'), style: ts(14, c: C.sub))),
                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('退く', 'Step down'), style: ts(14, w: FontWeight.w700, c: C.red))),
                ],
              ),
            );
            if (ok == true) ctl.retireBoss();
          },
        ),
      ListTile(
        title: Text(tr('最初からやり直す', 'Start over'), style: ts(14, c: C.red)),
        onTap: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: C.surface,
              title: Text(tr('最初からやり直しますか？', 'Start a new game?'), style: ts(17, w: FontWeight.w700)),
              content: Text(
                  tr('今のジムの記録は消えます。元に戻せません。', 'Your current gym will be erased. This can\'t be undone.') +
                      (ctl.pendingReferrals > 0 ? tr('\n迎え入れる前の名伯楽の紹介の子がいます。使ったチケット${ctl.pendingReferrals}枚は戻ります。', '\nA master trainer\'s referral is still waiting. The ticket you used will be returned.') : ''),
                  style: ts(14, h: 1.5)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('やめる', 'Cancel'), style: ts(14, c: C.sub))),
                TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('やり直す', 'Start over'), style: ts(14, w: FontWeight.w700, c: C.red))),
              ],
            ),
          );
          if (ok == true) ctl.restart();
        },
      ),
        ]),
      ),
    );
  }

  Widget _line(String l, String v, {bool big = false, Color color = C.text}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(l, style: ts(13, c: C.sub))),
          Text(v, style: ts(big ? 18 : 14, w: FontWeight.w700, c: color)),
        ]),
      );

  void _hire(BuildContext context) {
    final cands = ctl.game.trainerCandidates();
    showSheet<void>(
      context: context,
      backgroundColor: C.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 4), child: Text(tr('雇えるトレーナー（4週ごとに入れ替わる）', 'Available coaches (change every 4 weeks)'), style: ts(16, w: FontWeight.w700))),
          for (final t in cands)
            ListTile(
              isThreeLine: true,
              title: Text('${t.fullName}（${t.age}${tr('歳', '')}）\n${Trainer.keys.map((k) => '${Trainer.keyLabel(k)} ${shown(t.a(k))}').join(tr('・', ' · '))}', style: ts(13, w: FontWeight.w700, h: 1.4)),
              subtitle: Text(
                  '${tr('得意', 'Spec')}：${t.spec.label}（${t.spec.desc}）\n${t.temper.label}：${t.temper.desc}${t.teaches.isEmpty ? '' : tr('\n教えられる技：${t.teaches.map((x) => x.ja).join('・')}', '\nTeaches: ${t.teaches.map((x) => x.en).join(', ')}')}\n${tr('週', '')}${yen(t.salary)}${tr('', '/wk')}',
                  style: ts(11, c: C.sub, h: 1.4)),
              trailing: Text(tr('雇う', 'Hire'), style: ts(13, w: FontWeight.w700, c: C.red)),
              onTap: () {
                ctl.hire(t);
                Navigator.pop(ctx);
              },
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(12),
        decoration: cardDeco(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );
}

String _facDesc(Facility f) => switch (f) {
      Facility.ring => tr('スパーリングの伸び', 'Sparring gains'),
      Facility.bags => tr('ミット・サンドバッグの伸び', 'Mitt and bag gains'),
      Facility.weights => tr('走り込みの伸び・練習生', 'Roadwork gains, members'),
      Facility.shower => tr('疲れの抜け・練習生', 'Recovery, members'),
      Facility.sauna => tr('疲れの抜け・練習生・減量が楽に', 'Recovery, members, easier weight cuts'),
      Facility.camera => tr('ビデオ研究の伸び・癖を見抜く', 'Film study gains, reading habits'),
      Facility.dorm => tr('住み込みの子は朝も練習（伸び+）', 'Live-in fighters train mornings too'),
      Facility.hypoxic => tr('走り込みでスタミナが伸びる', 'Roadwork builds more stamina'),
      Facility.care => tr('怪我の治り・体の傷み・張り', 'Injury recovery, wear, strains'),
      Facility.ring2 => tr('スパーを2組同時に', 'Two sparring pairs at once'),
    };

class _FacilityRow extends StatelessWidget {
  const _FacilityRow({required this.ctl, required this.fac});
  final GameController ctl;
  final Facility fac;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final lv = g.gym.rawLevel(fac);
    final cap = facilityCap(fac, g.gym.premises);
    final cost = lv < cap ? facilityCost(fac, lv) : 0;
    final can = lv < cap && g.gym.money >= cost;
    final broken = g.gym.broken.contains(fac);
    final wear = (g.gym.wear[fac] ?? 0).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(fac.label, style: ts(14, w: FontWeight.w700)),
              const SizedBox(width: 8),
              for (var i = 0; i < facilityMax(fac); i++)
                Container(margin: const EdgeInsets.only(right: 3), width: 12, height: 6, decoration: BoxDecoration(color: i < lv ? C.gold : i < cap ? C.line : C.surface2, borderRadius: BorderRadius.circular(2))),
            ]),
            Text(_facDesc(fac), style: ts(11, c: C.sub)),
            if (lv > 0) Text(broken ? (g.gym.repairs.containsKey(fac) ? tr('修理中', 'Being repaired') : tr('壊れている（効きなし）', 'Broken (no benefit)')) : tr('傷み $wear%', 'Wear $wear%'), style: ts(11, w: FontWeight.w700, c: broken ? C.red : wear >= 60 ? C.warn : C.faint)),
            if (broken && !g.gym.repairs.containsKey(fac))
              Wrap(spacing: 6, children: [
                TextButton(onPressed: g.gym.money >= g.repairCost(fac) ? () => ctl.act(() => g.fixFacility(fac, 0)) : null, child: Text(tr('修理 ${yen(g.repairCost(fac))}', 'Repair ${yen(g.repairCost(fac))}'), style: ts(11, w: FontWeight.w700, c: C.gold))),
                TextButton(onPressed: g.gym.money >= g.renewCost(fac) ? () => ctl.act(() => g.fixFacility(fac, 1)) : null, child: Text(tr('新しく ${yen(g.renewCost(fac))}', 'Replace ${yen(g.renewCost(fac))}'), style: ts(11, w: FontWeight.w700, c: C.sub))),
              ]),
          ]),
        ),
        lv >= cap
            ? Text(lv >= facilityMax(fac) ? tr('最大', 'Max') : tr('建物の上限', 'Building limit'), style: ts(12, w: FontWeight.w700, c: C.gold))
            : FilledButton(
                onPressed: can ? () => ctl.upgrade(fac) : null,
                style: FilledButton.styleFrom(backgroundColor: C.redDeep, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
                child: Text(yen(cost), style: ts(12, w: FontWeight.w700)),
              ),
      ]),
    );
  }
}

class _TrainerRow extends StatelessWidget {
  const _TrainerRow({required this.ctl, required this.t});
  final GameController ctl;
  final Trainer t;
  @override
  Widget build(BuildContext context) {
    final names = t.fighters.map((id) => ctl.game.fighter(id)?.shortName).whereType<String>().toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${t.fullName}（${t.fighters.length}/3${tr('人を担当', ' fighters')}）', style: ts(13, w: FontWeight.w700)),
            Text(Trainer.keys.map((k) => '${Trainer.keyLabel(k)} ${shown(t.a(k))}').join(tr('・', ' · ')), style: ts(11, c: C.text)),
            Text('${tr('得意', 'Spec')}：${t.spec.label}・${t.temper.label}${t.teaches.isEmpty ? '' : tr('・教えられる技 ${t.teaches.map((x) => x.ja).join('・')}', ' · teaches ${t.teaches.map((x) => x.en).join(', ')}')}', style: ts(11, c: C.gold, h: 1.4)),
            Text(tr('担当：${names.isEmpty ? 'なし' : names.join('・')}・週${yen(t.salary)}', 'Coaches: ${names.isEmpty ? 'none' : names.join(', ')} · ${yen(t.salary)}/wk'), style: ts(11, c: C.sub)),
          ]),
        ),
        if (ctl.game.gym.trainers.length > 1)
          IconButton(
            tooltip: tr('辞めてもらう', 'Let go'),
            onPressed: () => ctl.fire(t),
            icon: const Icon(Icons.person_remove_outlined, color: C.faint, size: 20),
          ),
      ]),
    );
  }
}

/// ⑥ア ジムの方針（始めに選び、年に1度（1月）変えられる）
class _PolicyBox extends StatelessWidget {
  const _PolicyBox({required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final p = g.policy;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(border: C.goldEdge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p == null ? tr('ジムの方針を決める', "Choose the gym's policy") : tr('方針：${p.ja}', 'Policy: ${p.en}'), style: ts(14, w: FontWeight.w800, c: C.gold)),
        if (p != null) Text(p.desc, style: ts(11, c: C.sub, h: 1.4)),
        if (g.canSetPolicy)
          Wrap(spacing: 6, children: [
            for (final x in Policy.values)
              ChoiceChip(
                label: Text(x.label, style: ts(12, w: FontWeight.w700)),
                selected: p == x,
                selectedColor: C.redDeep,
                onSelected: (_) => ctl.act(() => g.setPolicy(x)),
              ),
          ])
        else
          Text(tr('方針は1月に変えられる', 'You can change policy in January'), style: ts(11, c: C.faint)),
        if (p == null)
          for (final x in Policy.values) Text('・${x.label}：${x.desc}', style: ts(11, c: C.sub, h: 1.4)),
      ]),
    );
  }
}

/// ⑥オ スタッフ（雇っている人と、4週ごとの候補）
class _StaffBox extends StatelessWidget {
  const _StaffBox({required this.ctl});
  final GameController ctl;

  /// 元選手のスタッフの印と得意
  static String _knack(Map m) => m['ob'] != 1
      ? ''
      : tr('\n元選手・得意：', '\nFormer fighter · knack: ') +
          switch (m['tg']) {
            'title' => tr('王座戦の交渉（王座を戦った経験）', 'title-fight deals (he fought for belts)'),
            'young' => tr('若手の気持ちが分かる（若手のやる気）', 'reads young fighters (lifts the kids)'),
            'cut' => tr('止血（自分もよく切れた）', 'stopping cuts (he bled plenty himself)'),
            _ => tr('計量後の戻し（減量を重ねた）', 'rehydration after the weigh-in'),
          };
  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    final cands = g.staffCandidates;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final s in Staff.values)
          if (g.staffOf(s) != null)
            Row(children: [
              Expanded(
                child: Text('${s.label}：${tr('${g.staffOf(s)!['n']}', '${g.staffOf(s)!['ne']}')}（${tr('腕', 'skill')} ${g.staffSkill(s)}・${yen(((g.staffOf(s)!['w'] as num?) ?? 0).toInt())}${s == Staff.cut ? tr('／試合', '/fight') : tr('／週', '/wk')}）${_knack(g.staffOf(s)!)}',
                    style: ts(12, h: 1.5)),
              ),
              TextButton(onPressed: () => ctl.act(() => g.fireStaff(s)), child: Text(tr('辞めてもらう', 'Let go'), style: ts(11, c: C.sub))),
            ]),
        for (final c in cands)
          if (g.staffOf(Staff.values.byName('${c['k']}')) == null)
            Row(children: [
              Expanded(
                child: Text('${Staff.values.byName('${c['k']}').label}${tr('の候補', ' candidate')}：${tr('${c['n']}', '${c['ne']}')}（${tr('腕', 'skill')} ${c['s']}・${yen((c['w'] as num).toInt())}${c['k'] == Staff.cut.name ? tr('／試合', '/fight') : tr('／週', '/wk')}）\n${Staff.values.byName('${c['k']}').desc}',
                    style: ts(11, c: C.sub, h: 1.4)),
              ),
              TextButton(onPressed: () => ctl.act(() => g.hireStaff(c)), child: Text(tr('雇う', 'Hire'), style: ts(12, w: FontWeight.w700, c: C.gold))),
            ]),
        if (g.gym.premises == Premises.zakkyo) Text(tr('カットマンと広報は駅前のビルから', 'Cutman and publicist from the station building'), style: ts(11, c: C.faint)),
      ]),
    );
  }
}
