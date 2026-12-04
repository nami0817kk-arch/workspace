/// 「社長」の画面（1.1.0+45）：残りの時間・体力・腕・評判・人脈（5種類）・社長の行動の全部・相棒の欄。
/// 前は上の帯の「社長の行動」の小窓・「人」の画面の社長の欄・ほかの画面に分かれていた
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/game.dart';
import 'controller.dart';
import 'glossary.dart';
import 'look.dart';
import 'sheets.dart';
import 'shop.dart';
import 'tabs.dart';
import 'widgets.dart';

/// 社長の時間を使うボタン（かかる時間の札つき。時間が足りないか今は打てないときは薄くして、押すと理由を出す）
Widget _act(GameController ctl, String label, VoidCallback onTap, {required String k, Key? key, bool dim = false, bool more = false, bool enabled = true}) {
  final s = ctl.game!;
  return Btn(label, () {
    if (!ctl.noAp(k)) onTap();
  }, key: key, small: true, ap: hr(s, k), dim: dim || !s.canT(k), more: more, enabled: enabled, shrink: true);
}

/// 社長の画面の中身
List<Widget> presTab(GameController ctl, double width) {
  final s = ctl.game!;
  const tone = ScreenTone.pres;
  final wide = width >= 700;
  final band = ScreenBand(
    key: const ValueKey('pres-band'),
    tone: tone,
    icon: Icons.person,
    title: tr('社長@@tab'),
    facts: [
      ('', tr('{0}（{1}歳）', [nmL(s.pres.name), s.pres.age])),
      if (s.gen > 1) (tr('代'), tr('{0}代目', [s.gen])),
      if (!wide) (tr('残りの時間'), tr('{0}時間', [jsRound(s.hNormalLeft())])),
      if (!wide) (tr('体力'), '${s.stamina.round()}'),
    ],
    trailing: Info(ctl, const ['ap']),
  );
  return [
    band,
    if (wide)
      KpiRow(key: const ValueKey('pres-kpi'), [
        KpiCard(label: tr('ふつうに使える残り'), icon: Icons.schedule, value: s.hNormalLeft(), fmt: (v) => tr('{0}時間', [jsRound(v)]), turn: s.turn, tone: tone,
            sub: tr('無理をすれば +{0}時間', [jsRound(math.max(0, s.hLeft() - s.hNormalLeft()))])),
        KpiCard(label: tr('体力'), icon: Icons.favorite_outline, value: s.stamina, fmt: (v) => '${v.round()}', turn: s.turn, tone: tone, color: s.stamina < 25 ? Pal.down : Pal.ink,
            sub: tr('0で倒れる')),
        KpiCard(label: tr('評判'), icon: Icons.campaign_outlined, value: s.life.fame, fmt: (v) => '${v.round()}', turn: s.turn, tone: tone, sub: tr('ブランド {0}', [s.life.brand.round()])),
        KpiCard(label: tr('人脈の合計'), icon: Icons.handshake_outlined, value: s.netTotal(), fmt: (v) => '${v.round()}', turn: s.turn, tone: tone, sub: tr('5種類・各100まで')),
      ]),
    adHoursRow(ctl),
    Pairs([_abPanel(ctl), _netPanel(ctl)]),
    _actsPanel(ctl),
    _partnerPanel(ctl),
  ];
}

// ===== 腕 =====
Widget _abPanel(GameController ctl) {
  final s = ctl.game!;
  final P = s.pres;
  return Panel(
    key: const ValueKey('pres-ab'),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        presFace(s, size: 40),
        const SizedBox(width: 8),
        Expanded(child: SectionHead(tr('社長の腕'), Icons.psychology_outlined, tone: ScreenTone.pres)),
      ]),
      const SizedBox(height: 4),
      Grid2([for (final k in abKeys) AbKv(ABN[k]!, '${P.ab[k]}', P.ab[k]!, P.ab[k]!)]),
      const SizedBox(height: 4),
      Wrap(spacing: 4, runSpacing: 2, children: [
        for (final t in P.traits) Tag(TRAITS.firstWhere((x) => x.id == t, orElse: () => STRAITS.firstWhere((x) => x.id == t)).n, kind: TagKind.gold),
        if (s.succ != null) Tag(tr('後継ぎ {0}', [nmL((s.staffById(s.succ) ?? s.kids.where((k) => k.id == s.succ).firstOrNull)?.name ?? '')])),
      ]),
      // ほかの画面にある社長の行動（経歴と後継ぎ・借りる・投資家と上場・海外の視察）への近道は、1つのボタンから小窓で
      Align(
        alignment: Alignment.centerLeft,
        child: Btn(tr('ほかの画面の社長の行動'), () => _openGo(ctl), key: const ValueKey('pres-go'), small: true, more: true, shrink: true),
      ),
    ]),
  );
}

/// ほかの画面にある社長の行動への近道（小窓）
void _openGo(GameController ctl) {
  void go(String tab) {
    ctl.hideSheet();
    ctl.setTab(tab);
  }

  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('ほかの画面の社長の行動'), top: true),
        ChoiceBtn(tr('「人」で経歴・後継ぎを見る'), () => go('people'), key: const ValueKey('pres-go-people'), subs: [tr('経歴・私生活・後継ぎ・腕の伸び方')]),
        ChoiceBtn(tr('お金を借りる（お金）'), () => go('money'), key: const ValueKey('pres-go-money'), subs: [tr('銀行に会って借りる・社債を出す')]),
        ChoiceBtn(tr('投資家・上場（株）'), () => go('stock'), key: const ValueKey('pres-go-stock'), subs: [tr('投資家から集める・上場の準備')]),
        ChoiceBtn(tr('海外の視察（世界）'), () => go('world'), key: const ValueKey('pres-go-world'), subs: [tr('1週間の視察で、その国のことが詳しく分かる')]),
        Align(alignment: Alignment.centerRight, child: Btn(tr('やめる'), ctl.closeSheet, small: true)),
      ]));
}

// ===== 人脈 =====
Widget _netPanel(GameController ctl) {
  final s = ctl.game!;
  final open = ctl.shown.contains('detail-pres-net');
  return Panel(
    key: const ValueKey('pres-net'),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(tr('人脈'), Icons.handshake_outlined,
          tone: ScreenTone.pres, trailing: DetailBtn(key: const ValueKey('detail-pres-net'), open: open, onTap: () => ctl.toggleShown('detail-pres-net'))),
      for (final k in netKinds) ...[
        // 名前と数の下に棒（狭い列でもはみ出さないよう、名前・数・棒は残りの幅に収める）
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(NETN[k]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(size: 12.5, bold: true))),
                Text('${s.nwOf(k).round()}${s.netFading(k) ? '↓' : ''}', style: ts(size: 12.5, bold: true, color: s.netFading(k) ? Pal.warn : Pal.ink)),
              ]),
              const SizedBox(height: 2),
              AbBar(s.nwOf(k).round(), s.nwOf(k).round()),
            ]),
          ),
          const SizedBox(width: 8),
          _act(ctl, tr('会う'), () => ctl.act(() => s.meetNet(k)), k: s.netHourKey(k), key: ValueKey('net-$k'), dim: s.netMetNow(k) || s.cash < s.netCost(k)),
        ]),
        if (open) Padding(padding: const EdgeInsets.only(bottom: 4), child: Muted(tr('{0}（{1}）', [NETD[k], NETMEET[k]]), size: 11.5)),
      ],
      if (open) Muted(tr('会うほど育ち、高いほど伸びにくい。2か月会わずにいると毎月少しずつ薄れる（↓）'), size: 11.5),
    ]),
  );
}

// ===== 社長の行動 =====
/// 事業を選ぶ小窓
void _pickBiz(GameController ctl, String title, String note, String k, String Function(Biz) f) {
  final s = ctl.game!;
  if (s.biz.isEmpty) {
    ctl.toast(M('まだ事業がありません'));
    return;
  }
  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(title, top: true),
        Muted('${hNote(s, k)}$note'),
        const SizedBox(height: 6),
        for (final b in s.biz)
          ChoiceBtn(indm[b.ind]!.name, () => ctl.act(() => f(b)), key: ValueKey('pick-biz-${b.id}'), ap: hr(s, k), subs: [
            tr('売上 {0}・利益 {1}', [yen(b.rev), yen(b.profit)])
          ]),
        Align(alignment: Alignment.centerRight, child: Btn(tr('やめる'), ctl.closeSheet, small: true)),
      ]));
}

/// 宿敵を選ぶ小窓
void _pickRival(GameController ctl) {
  final s = ctl.game!;
  final rs = s.meetableRivals();
  if (rs.isEmpty) {
    ctl.toast(M('まだ宿敵はいません。同じ業種でぶつかると現れます'));
    return;
  }
  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('宿敵の社長と会う'), top: true),
        Muted('${hNote(s, 'rivalMeet')}${tr('関係が良くなり、相手の手の内が少し分かります。関係が良ければ提携の話が出ます。')}'),
        const SizedBox(height: 6),
        for (final c in rs)
          ChoiceBtn(tr('{0}（{1}）', [nmL(c.presName), nmL(c.name)]), () => ctl.act(() => s.meetRival(c)), key: ValueKey('pick-rival-${c.id}'), ap: hr(s, 'rivalMeet'), subs: [
            tr('関係 {0}・時価総額 {1}', [tx(relWord(c.rel)), yen(c.cap)])
          ]),
        Align(alignment: Alignment.centerRight, child: Btn(tr('やめる'), ctl.closeSheet, small: true)),
      ]));
}

Widget _actsPanel(GameController ctl) {
  final s = ctl.game!;
  final n = s.partners().length;
  final l = s.life;
  // 分類の名前はボタンと同じ行の頭に置く（縦に短くする）
  Widget group(String label, IconData icon, List<Widget> btns) => Wrap(spacing: 6, runSpacing: 0, crossAxisAlignment: WrapCrossAlignment.center, children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minTap),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: ScreenTone.pres.ink),
            const SizedBox(width: 3),
            Text(label, style: ts(size: 12, bold: true, color: Pal.mute)),
          ]),
        ),
        ...btns,
      ]);
  return Panel(
    key: const ValueKey('town-pres'),
    border: Pal.gold,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        CardTitle(tr('社長の行動'), gold: true),
        const SizedBox(width: 8),
        Expanded(child: Text(tr('現場・取引先・採用の場・宿敵と会う・家族と過ごすは、それぞれ月に1回までです。'), textAlign: TextAlign.right, style: ts(size: 11.5, color: Pal.mute))),
      ]),
      if (s.biz.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Btn(tr('最初の事業を決める'), () {
              if (!ctl.noAp('start')) openStart(ctl);
            }, key: const ValueKey('pres-start'), primary: true, ap: hr(s, 'start'), more: true),
          ),
        ),
      group(tr('探す・稼ぐ'), Icons.travel_explore, [
        _act(ctl, tr('相棒を探す'), () => openSeek(ctl), k: 'seek', key: const ValueKey('pres-seek'), more: true, enabled: n < 2),
        _act(ctl, tr('日銭を稼ぐ'), () => ctl.act(() => s.presAct('work')), k: 'work', key: const ValueKey('pres-work')),
        _act(ctl, tr('事業の種を探す'), () => ctl.act(() => s.presAct('scout')), k: 'scout', key: const ValueKey('pres-scout')),
        _act(ctl, tr('採用の場に出る'), () => ctl.act(s.jobFair), k: 'fair', key: const ValueKey('pres-fair'), dim: s.presDid('fair')),
      ]),
      group(tr('会社を見る'), Icons.storefront_outlined, [
        _act(ctl, tr('現場を回る'), () => _pickBiz(ctl, tr('現場を回る'), tr('その事業の士気と売上が3か月少し上がり、問題が早く見つかります。'), 'visit', s.visitSite),
            k: 'visit', key: const ValueKey('pres-visit'), more: true, dim: s.presDid('visit') || s.biz.isEmpty),
        _act(ctl, tr('取引先を回る'), () => _pickBiz(ctl, tr('取引先を回る'), tr('1年のあいだ、その事業の原価が2%安くなります。'), 'suppliers', s.visitSuppliers),
            k: 'suppliers', key: const ValueKey('pres-suppliers'), more: true, dim: s.presDid('suppliers') || s.biz.isEmpty),
        _act(ctl, tr('宿敵の社長と会う'), () => _pickRival(ctl), k: 'rivalMeet', key: const ValueKey('pres-rival'), more: true, dim: s.presDid('rivalMeet') || s.meetableRivals().isEmpty),
      ]),
      if (s.lifeOn)
        group(tr('世間の顔'), Icons.campaign_outlined, [
          _act(ctl, tr('業界団体の役職に就く'), () => ctl.act(s.takeIndustryPost), k: 'assoc', key: const ValueKey('pres-assoc2'), enabled: s.turn >= l.assocUntil),
          _act(ctl, tr('取材・講演'), () => ctl.act(s.giveTalk), k: 'media', key: const ValueKey('pres-talk2'), dim: s.didThisMonth('talk')),
          _act(ctl, tr('寄付 {0}', [yen(s.donateCost())]), () => ctl.act(s.donate), k: 'donate', key: const ValueKey('pres-donate2'), dim: s.didThisMonth('donate')),
        ]),
      group(tr('自分と家族'), Icons.home_outlined, [
        _act(ctl, tr('休む'), () => ctl.act(() => s.presAct('rest')), k: 'rest', key: const ValueKey('pres-rest')),
        _act(ctl, tr('家族と過ごす'), () => ctl.act(s.familyTime), k: 'family', key: const ValueKey('pres-family'), dim: s.presDid('family')),
      ]),
      // 裏の手（1.1.0+46）。9つの手は小窓にたたみ、この行は疑いの目と記録の入口だけ
      if (s.uraOn)
        group(tr('裏の手'), Icons.visibility_off_outlined, [
          Tag(tr('疑いの目：{0}', [URASUSP[s.uraSuspKey()]]), key: const ValueKey('pres-ura-susp'), kind: s.uraSuspKey() == 'calm' ? TagKind.plain : TagKind.bad),
          Btn(tr('手を選ぶ'), () => _openUra(ctl), key: const ValueKey('pres-ura'), small: true, more: true, shrink: true),
          Btn(tr('記録 {0}件', [s.ura.recs.length]), () => _openUraRecs(ctl), key: const ValueKey('pres-ura-recs'), small: true, more: true, shrink: true),
        ]),
    ]),
  );
}

// ===== 裏の手（1.1.0+46） =====
/// 9つの手を選ぶ小窓（打てない手は薄くして、理由を出す）
void _openUra(GameController ctl) {
  final s = ctl.game!;
  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('裏の手'), top: true),
        Muted(tr('違法すれすれの手です。打った手は記録に残り、時効までのあいだ、いつか見つかることがあります。疑いの目：{0}', [URASUSP[s.uraSuspKey()]])),
        const SizedBox(height: 6),
        for (final k in uraKinds)
          Builder(builder: (_) {
            final why = s.uraWhyNot(k);
            final hk = s.uraHourKey(k);
            final cost = s.uraCost(k);
            return ChoiceBtn(URAN[k]!, () {
              if (why != null) {
                ctl.toast(why);
              } else {
                _confirmUra(ctl, k);
              }
            }, key: ValueKey('ura-$k'), ap: hr(s, hk), dim: why != null || !s.canT(hk), subs: [
              URAD[k]!,
              if (why != null) why else if (cost > 0) tr('かかるお金 {0}', [yen(cost)]),
            ]);
          }),
        Align(alignment: Alignment.centerRight, child: Btn(tr('やめる'), ctl.closeSheet, small: true)),
      ]));
}

/// 打つ前の確認（効き目と、見つかると何が起きるか）
void _confirmUra(GameController ctl, String k) {
  final s = ctl.game!;
  final hk = s.uraHourKey(k);
  if (ctl.noAp(hk)) return;
  final cost = s.uraCost(k);
  final years = (uraLaw[k] ?? 60) ~/ 12;
  Widget row(String head, String body, {Color? color}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(head, style: ts(size: 12, bold: true, color: color ?? Pal.mute)),
          Text(body, style: ts(height: 1.45)),
        ]),
      );
  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(URAN[k]!, top: true),
        row(tr('効き目'), URAD[k]!),
        row(tr('見つかると'), URAR[k]!, color: Pal.down),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Muted(
              [
                hNote(s, hk),
                if (cost > 0) tr('かかるお金は{0}です。', [yen(cost)]),
                tr('打った手は記録に残り、時効（{0}年）までは見つかることがあります。打つと疑いの目が上がります。', [years]),
              ].join(L.en ? ' ' : ''),
              size: 12),
        ),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
          Btn(tr('やめる'), ctl.closeSheet, key: const ValueKey('ura-cancel')),
          DangerBtn(tr('手を打つ'), () => ctl.act(() => s.uraDo(k)), key: const ValueKey('ura-do')),
        ]),
      ]));
}

/// 時効までの残り
String _uraLeftText(int m) => m >= 12 ? (m % 12 == 0 ? tr('{0}年', [m ~/ 12]) : tr('{0}年{1}か月', [m ~/ 12, m % 12])) : tr('{0}か月', [m]);

/// 疑いの目の目盛りと、時効前の記録の一覧
void _openUraRecs(GameController ctl) {
  final s = ctl.game!;
  final u = s.ura;
  final sk = s.uraSuspKey();
  final lasting = [
    for (final k in uraKinds)
      if (s.uraActive(k)) tr('{0}（あと{1}か月）', [URAN[k], u.until[k]! - s.turn]),
  ];
  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('裏の手の記録'), top: true),
        Row(children: [
          Text(tr('疑いの目'), style: ts(size: 12.5, bold: true)),
          const SizedBox(width: 8),
          Tag(URASUSP[sk]!, key: const ValueKey('ura-susp-word'), kind: sk == 'calm' ? TagKind.plain : TagKind.bad),
          const SizedBox(width: 8),
          Expanded(child: AbBar(u.susp.round(), u.susp.round())),
        ]),
        const SizedBox(height: 4),
        Muted(tr('手を打つと上がり、月日とともに下がります。政界・役所の人脈が高いほど見つかりにくく、忠誠の低い相棒がいると社内から告発されやすくなります。'), size: 11.5),
        const SizedBox(height: 8),
        if (u.recs.isEmpty) Muted(tr('時効前の記録はありません。')),
        for (final r in u.recs.reversed)
          Padding(
            key: ValueKey('ura-rec-${r.k}-${r.t}'),
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Expanded(child: Text(URAN[r.k]!, maxLines: 2, style: ts(size: 13, bold: true))),
              const SizedBox(width: 8),
              Text(tr('{0}年{1}月・時効まで {2}', [r.y, r.q, _uraLeftText(s.uraLeft(r))]), style: ts(size: 12, color: Pal.mute)),
            ]),
          ),
        if (lasting.isNotEmpty) Muted(tr('効き目が続いている手：{0}', [lasting.join(tr('・'))]), size: 12),
        if (u.bankCut > s.turn) Muted(tr('銀行が引き揚げています（あと{0}か月、借りられる額が縮む）', [u.bankCut - s.turn]), size: 12),
        if (u.hireCut > s.turn) Muted(tr('採用の候補の質が落ちています（あと{0}か月）', [u.hireCut - s.turn]), size: 12),
        for (final b in s.biz)
          if (s.uraStopped(b)) Muted(tr('「{0}」は営業停止中です（あと{1}か月）', [indm[b.ind]!.name, u.stop[b.id]! - s.turn]), size: 12),
        Align(alignment: Alignment.centerRight, child: Btn(tr('閉じる'), ctl.closeSheet, small: true)),
      ]));
}

// ===== 相棒 =====
Widget _partnerPanel(GameController ctl) {
  final s = ctl.game!;
  final ps = s.partners();
  return Panel(
    key: const ValueKey('pres-partners'),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(tr('相棒 {0}/2人', [ps.length]), Icons.people_alt_outlined, tone: ScreenTone.pres),
      if (ps.isEmpty) ...[
        Muted(tr('まだ相棒はいません。株を渡して口説くと、事業を任せたり、人脈を借りたりできます。')),
        Align(alignment: Alignment.centerLeft, child: _act(ctl, tr('相棒を探す'), () => openSeek(ctl), k: 'seek', key: const ValueKey('pres-seek2'), more: true)),
      ],
      for (final p in ps) _partnerCard(ctl, p),
      if (s.cs.vouch.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Muted(
              tr('相棒が下ごしらえ済み：{0}（社長の時間がかからない）', [
                [for (final e in s.cs.vouch.entries) tr('{0}×{1}', [PTTASK[e.key], e.value])].join(tr('・'))
              ]),
              size: 12),
        ),
    ]),
  );
}

Widget _partnerCard(GameController ctl, Person p) {
  final s = ctl.game!;
  final id = 'pt-${p.id}';
  final open = ctl.shown.contains(id);
  final st = s.cs.pt[p.id];
  final role = st?.role;
  final head = InkWell(
    key: ValueKey('pt-row-${p.id}'),
    borderRadius: BorderRadius.circular(Ui.rBtn),
    onTap: () => ctl.toggleShown(id),
    child: Container(
      constraints: const BoxConstraints(minHeight: minTap),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        staffFace(s, p, size: 36),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(tr('{0}（{1}歳）', [nmL(p.name), p.age]), style: ts(size: 13.5, bold: true)),
            if (role != null) Tag(PTROLE[role]!, kind: TagKind.gold),
            if (s.ptFounder(p)) Tag(tr('創業からの相棒'), kind: TagKind.gold),
            if (s.succ == p.id) Tag(tr('後継ぎ')),
            if (s.ptBusy(p)) Tag(tr('任せた仕事中')),
            if (p.away > 0) Tag(tr('休み中')),
            Text(tr('株 {0}・忠誠 {1}', [pct(p.stake), p.loy.round()]), style: ts(size: 12, color: s.ptLeaveRisk(p) && p.ambKnown ? Pal.down : Pal.mute)),
          ]),
        ),
        Icon(open ? Icons.expand_less : Icons.expand_more, size: 22, color: Pal.mute),
      ]),
    ),
  );
  if (!open) return head;
  final n = s.ptNet(p);
  final years = p.tenure ~/ 12;
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    head,
    Grid2([
      Kv(tr('野心'), p.ambKnown ? (p.amb > 65 ? tr('強い') : p.amb > 40 ? tr('ほどほど') : tr('控えめ')) : tr('まだ分からない')),
      Kv(tr('悩み'), st?.worry != null ? PTWORRY[st!.worry]! : tr('飲みに行くと分かる')),
      Kv(tr('組んで'), years > 0 ? tr('{0}年', [years]) : tr('{0}か月', [p.tenure])),
      Kv(tr('持っている人脈'), tr('{0}（{1}）', [NETN[n.k], n.v.round()])),
      if (st != null && st.right + st.wrong > 0) Kv(tr('意見の答え合わせ'), tr('相棒が正しい{0}・あなたが正しい{1}', [st.right, st.wrong])),
    ], minCell: 150),
    if (p.ambKnown && s.ptLeaveRisk(p)) Muted(tr('自分の会社を持ちたい気持ちがあるようです。忠誠を上げないと独立を言い出すかもしれません'), size: 12),
    if (s.ptBusy(p)) Muted(tr('「{0}」を進めています（あと{1}か月）。そのあいだ責任者の事業の力の上乗せは止まります', [PTTASK[st!.task], st.left]), size: 12),
    Wrap(spacing: 6, runSpacing: 0, children: [
      _act(ctl, tr('飲みに行く {0}', [yen(s.drinkCost())]), () => ctl.act(() => s.ptDrink(p)), k: 'drink', key: ValueKey('pt-drink-${p.id}'), dim: s.cs.did['drink:${p.id}'] == s.turn),
      _act(ctl, tr('大きな仕事を任せる'), () => _pickTask(ctl, p), k: 'assign', key: ValueKey('pt-task-${p.id}'), more: true, dim: s.ptBusy(p)),
      _act(ctl, tr('人脈を借りる'), () => ctl.act(() => s.ptIntro(p)), k: 'intro', key: ValueKey('pt-intro-${p.id}'), dim: s.ptIntroWait(p) > 0),
      Btn(tr('役職'), () => _pickRole(ctl, p), key: ValueKey('pt-role-${p.id}'), small: true, more: true, shrink: true),
      Btn(tr('株を2%足す'), () => ctl.act(() => s.ptAddStake(p)), key: ValueKey('pt-stake-${p.id}'), small: true, shrink: true, dim: s.ptStakeWait(p) > 0 || s.sh.own - 2 < 40),
      if (s.succ != p.id) Btn(tr('後継ぎにする'), () => ctl.act(() => s.ptHeir(p)), key: ValueKey('pt-heir-${p.id}'), small: true, shrink: true),
    ]),
  ]);
}

void _pickTask(GameController ctl, Person p) {
  final s = ctl.game!;
  if (s.ptBusy(p)) {
    ctl.act(() => s.ptAssign(p, 'start'));
    return;
  }
  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('{0}に大きな仕事を任せる', [nmL(p.name)]), top: true),
        Muted(tr('任せた仕事の下ごしらえが済むと、その手を1回、社長の時間なしで打てます。任せているあいだ、責任者の事業の力の上乗せは止まります。')),
        const SizedBox(height: 6),
        for (final k in ptTaskHours.keys)
          ChoiceBtn(PTTASK[k]!, () => ctl.act(() => s.ptAssign(p, k)), key: ValueKey('pick-task-$k'), ap: hr(s, 'assign'), subs: [
            tr('約{0}か月・うまくいく見込み{1}・浮く時間 {2}時間', [s.ptTaskMonths(p, k), tx(chanceWord(s.ptTaskChance(p, k))), hr(s, ptTaskHours[k]!.first)])
          ]),
        Align(alignment: Alignment.centerRight, child: Btn(tr('やめる'), ctl.closeSheet, small: true)),
      ]));
}

void _pickRole(GameController ctl, Person p) {
  final s = ctl.game!;
  final cur = s.cs.pt[p.id]?.role;
  ctl.showSheet((_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('{0}に役職を与える', [nmL(p.name)]), top: true),
        Muted(tr('役職は1人1つ、1つの役職は1人までです。はじめて与えると忠誠が上がります。')),
        const SizedBox(height: 6),
        for (final r in ptRoles)
          ChoiceBtn(PTROLE[r]!, () => ctl.act(() => s.ptSetRole(p, r)), key: ValueKey('pick-role-$r'), on: cur == r, subs: [
            PTROLED[r]!,
            if (s.roleHolder(r) != null && s.roleHolder(r) != p) tr('今は{0}', [nmL(s.roleHolder(r)!.name)]),
          ]),
        if (cur != null) ChoiceBtn(tr('役職を外す'), () => ctl.act(() => s.ptSetRole(p, null)), key: const ValueKey('pick-role-none')),
        Align(alignment: Alignment.centerRight, child: Btn(tr('やめる'), ctl.closeSheet, small: true)),
      ]));
}
