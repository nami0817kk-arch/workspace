import 'package:flutter/material.dart';

import '../game/career.dart';
import '../game/gym.dart';
import '../game/lang.dart';
import '../game/legacy.dart';
import 'controller.dart';
import 'records_screen.dart';
import 'sound.dart';
import 'theme.dart';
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
    final net = gym.feeIncome + g.lastSponsor - gym.upkeep - gym.wages - gym.interest;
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
              FirstHint(seen: g.hintSeen('gym'), onClose: () => ctl.seeHint('gym'), text: tr('ジムのタブでは、お金・建物・設備（経営）、トレーナーと会長（人）、ランキングや年表（記録）を見る。設定は右上の歯車。', 'Money, premises and facilities (Business), coaches and the boss (People), rankings and the timeline (Records). Settings are under the gear.')),
      SectionTitle(tr('お金（1週あたり）', 'Money (per week)')),
      _Box(children: [
        _line(tr('所持金', 'Cash'), yen(gym.money), big: true),
        _line(tr('練習生の月謝（${gym.members.round()}人）', 'Member fees (${gym.members.round()})'), '+${yen(gym.feeIncome)}'),
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 4),
          child: Text([for (final l in Layer.values) '${l.label} ${gym.layers[l]!.round()}${tr('人', '')}'].join(tr('・', ' · ')), style: ts(11, c: C.faint)),
        ),
        if (g.lastSponsor > 0) _line(tr('スポンサー', 'Sponsors'), '+${yen(g.lastSponsor)}'),
        _line(tr('家賃と設備の維持', 'Rent and upkeep'), '−${yen(gym.upkeep)}'),
        _line(tr('トレーナーの給料・寮', 'Coach wages and dorm'), '−${yen(gym.wages)}'),
        if (gym.debt > 0) _line(tr('借金の利子（借金${yen(gym.debt)}）', 'Interest (debt ${yen(gym.debt)})'), '−${yen(gym.interest)}', color: C.warn),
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
      for (final f in Facility.values) _FacilityRow(ctl: ctl, fac: f),
            ]),
            ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              SectionTitle(tr('会長', 'The boss'), trailing: Text(tr('${g.legacy.gen}代目', 'Generation ${g.legacy.gen}'), style: ts(11, c: C.faint))),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${g.bossName}（${tr('${g.legacy.bossAge}歳', 'age ${g.legacy.bossAge}')}・${g.bg.label}・${tr('腕', 'skill')} ${g.legacy.level}/10）', style: ts(14, w: FontWeight.w700)),
                  Text(g.bg.desc, style: ts(12, c: C.sub, h: 1.4)),
                  if (g.legacy.pastBosses.isNotEmpty)
                    Text(tr('歴代：${g.legacy.pastBosses.map((b) => b.split('|').first).join('・')}', 'Past bosses: ${g.legacy.pastBosses.map((b) => b.split('|').first).join(', ')}'), style: ts(12, c: C.sub)),
                ]),
              ),
      SectionTitle(tr('トレーナー', 'Coaches'), trailing: Text(tr('${gym.trainers.length}/${g.coachCap}人（1人が見るのは3人まで）', '${gym.trainers.length}/${g.coachCap} (3 fighters each)'), style: ts(12, c: C.faint))),
      for (final t in gym.trainers) _TrainerRow(ctl: ctl, t: t),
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

  /// 設定（言語・会長を退く・やり直す）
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
      if (g.legacy.bossAge >= 60)
        ListTile(
          title: Text(tr('会長を退く（後継ぎに任せる）', 'Step down (hand over to a successor)'), style: ts(14)),
          subtitle: Text(tr('${g.legacy.bossAge}歳。トレーナーの中で一番腕のいい人が次の会長になる', 'Age ${g.legacy.bossAge}. Your best coach takes over'), style: ts(11, c: C.faint)),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: C.surface,
                title: Text(tr('会長を退きますか？', 'Step down?'), style: ts(17, w: FontWeight.w700)),
                content: Text(tr('年表に残り、後継ぎが次の代の会長になる。ジムと選手はそのまま続く。', 'It goes in the timeline and your successor becomes the next boss. The gym carries on.'), style: ts(14, h: 1.5)),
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
              content: Text(tr('今のジムの記録は消えます。元に戻せません。', 'Your current gym will be erased. This can\'t be undone.'), style: ts(14, h: 1.5)),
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
      Facility.sauna => tr('疲れの抜け・練習生', 'Recovery, members'),
    };

class _FacilityRow extends StatelessWidget {
  const _FacilityRow({required this.ctl, required this.fac});
  final GameController ctl;
  final Facility fac;
  @override
  Widget build(BuildContext context) {
    final lv = ctl.game.gym.level(fac);
    final cost = lv < 3 ? facilityCost(fac, lv) : 0;
    final can = lv < 3 && ctl.game.gym.money >= cost;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(fac.label, style: ts(14, w: FontWeight.w700)),
              const SizedBox(width: 8),
              for (var i = 0; i < 3; i++)
                Container(margin: const EdgeInsets.only(right: 3), width: 14, height: 6, decoration: BoxDecoration(color: i < lv ? C.gold : C.line, borderRadius: BorderRadius.circular(2))),
            ]),
            Text(_facDesc(fac), style: ts(11, c: C.sub)),
          ]),
        ),
        lv >= 3
            ? Text(tr('最大', 'Max'), style: ts(12, w: FontWeight.w700, c: C.gold))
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
