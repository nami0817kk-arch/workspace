import 'package:flutter/material.dart';

import '../game/game.dart';
import '../monetization/purchase_service.dart';
import 'controller.dart';
import 'shop.dart';
import 'widgets.dart';

/// 右腕の紹介状（1.4.0）：人物を作る小窓と、紹介状を買う小窓。
/// 人物は紹介状が無くても全部作れる。要るのは「この人を迎える」を押したときだけ。
/// 決まりは game/game_arm.dart、紹介状の増減は monetization/tickets.dart と controller.dart の welcomeArm。

/// 入口のボタン（社員の画面と、採用の候補の画面。置くだけで、こちらからは勧めない）
Widget armBtn(GameController ctl) => Btn(tr('右腕の紹介状'), () => openArm(ctl), key: const ValueKey('arm-open'), small: true, more: true);

void openArm(GameController ctl) {
  final g = ctl.game;
  if (g == null || ctl.money == null) return;
  ctl.armDraft ??= ArmSpec(sp: 'tou', name: GameNames.presNameIdea(ctl.newRandom(), g.home), face: 'ea_6');
  ctl.showSheet((_) => ArmBody(ctl: ctl));
}

class ArmBody extends StatefulWidget {
  final GameController ctl;
  const ArmBody({super.key, required this.ctl});

  @override
  State<ArmBody> createState() => _ArmBodyState();
}

class _ArmBodyState extends State<ArmBody> {
  GameController get ctl => widget.ctl;
  late final ArmSpec a = ctl.armDraft!;
  late final TextEditingController _name = TextEditingController(text: nmL(a.name));
  late String _sex = faceById[a.face]?.sex ?? 'm';
  String _cat = 'shine';
  String? _err;

  /// 押したが足せなかった特性（わけを、その場に出す）
  String? _ng;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? get _nameErr => a.name.trim().isEmpty ? M('名前を入れてください') : GameNames.presNameErr(a.name);

  void _done(String name) {
    ctl.setPeopleSeg('exec');
    ctl.openPerson = ctl.game?.staff.lastOrNull?.id;
    ctl.toast(M('{0}を右腕に迎えました。定年まで、あなたの会社で働きます', [Nm(name)]));
  }

  Future<void> _go(Future<String?> Function() f, String name) async {
    if (_busy) return;
    setState(() => _busy = true);
    final e = await f();
    if (e == null) {
      _done(name);
    } else if (mounted) {
      setState(() {
        _busy = false;
        _err = e;
      });
    }
  }

  void _welcome() {
    // 迎えられないときは、買う前に理由を出す
    final e = _nameErr ?? ctl.game!.armBlock();
    if (e != null) {
      setState(() => _err = e);
    } else if (ctl.money!.tickets.count <= 0) {
      ctl.showSheet((_) => ArmTicketShop(ctl: ctl));
    } else {
      _go(ctl.welcomeArm, a.name.trim());
    }
  }

  void _toggle(String id) => setState(() {
        _ng = null;
        if (a.traits.remove(id)) return;
        a.traitErr(id) == null ? a.traits.add(id) : _ng = id;
      });

  Widget _chips(List<Widget> c) => Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: c);

  @override
  Widget build(BuildContext context) {
    final g = ctl.game;
    if (g == null) return const SizedBox.shrink();
    final n = ctl.money!.tickets.count;
    final waiting = ctl.waitingArms;
    final faces = armFaces(_sex);
    return Column(key: const ValueKey('arm-body'), crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      H2(tr('右腕の紹介状'), top: true),
      Text(tr('得意分野・特性・名前・顔を決めて、右腕を1人迎えます。定年まで辞めず、給料は相場の半分です。人物を作るだけなら紹介状は要りません。'), style: ts(size: 13)),
      const SizedBox(height: 4),
      Muted(tr('手もとの紹介状 {0}枚・いまの右腕 {1}/{2}人', [n, g.arms().length, armMax])),
      if (waiting.isNotEmpty) ...[
        H3(tr('前の会社から待っている右腕')),
        for (final e in waiting.entries)
          Panel(
            key: ValueKey('arm-wait-${e.key}'),
            child: Row(children: [
              Face(e.value.name, img: e.value.face, size: 34),
              const SizedBox(width: 8),
              Expanded(child: Text(tr('{0}（得意: {1}）', [nmL(e.value.name), tr(ARM_FIELDS.firstWhere((f) => f.$1 == e.value.sp).$2)]), style: ts(size: 13, bold: true))),
              Btn(tr('迎える（紹介状は要りません）'), () => _go(() => ctl.welcomeWaiting(e.key), e.value.name), small: true, enabled: !_busy),
            ]),
          ),
      ],
      H3(tr('得意分野')),
      _chips([
        for (final f in ARM_FIELDS)
          PickChip(tr(f.$2), key: ValueKey('arm-sp-${f.$1}'), on: a.sp == f.$1, onTap: () => setState(() => a.sp = f.$1)),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Muted(tr('{0}が{1}、ほかの能力は{2}。だれが作っても同じ値です', [ARM_SK[a.sp]!.map((k) => tr(SK_JA[k]!)).join(tr('・')), armHigh, armLow])),
      ),
      H3(tr('名前と顔')),
      Row(children: [
        Face(a.name, img: a.face, size: 56),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            key: const ValueKey('arm-name'),
            controller: _name,
            autocorrect: false,
            maxLines: 1,
            textInputAction: TextInputAction.done,
            onChanged: (v) => setState(() {
              a.name = v;
              _err = null;
            }),
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            style: ts(size: 15),
            cursorColor: Pal.goldtx,
            decoration: InputDecoration(isDense: true, labelText: tr('右腕の名前'), labelStyle: ts(size: 13, color: Pal.mute), border: const OutlineInputBorder()),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      _chips([
        for (final x in const [('m', '男の人の顔'), ('f', '女の人の顔')])
          PickChip(tr(x.$2), key: ValueKey('arm-sex-${x.$1}'), on: _sex == x.$1, onTap: () => setState(() => _sex = x.$1)),
      ]),
      const SizedBox(height: 6),
      SizedBox(
        height: 60,
        child: ListView.separated(
          key: ValueKey('arm-faces-$_sex'),
          scrollDirection: Axis.horizontal,
          itemCount: faces.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) => Semantics(
            button: true,
            selected: faces[i].id == a.face,
            label: tr('顔 {0}', [i + 1]),
            excludeSemantics: true,
            onTap: () => setState(() => a.face = faces[i].id),
            child: GestureDetector(
              key: ValueKey('arm-face-${faces[i].id}'),
              onTap: () => setState(() => a.face = faces[i].id),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(width: 3, color: faces[i].id == a.face ? Pal.gold : Colors.transparent)),
                child: Face(a.name, img: faces[i].id, size: 48),
              ),
            ),
          ),
        ),
      ),
      H3(tr('特性（{0}つまで。なくてもよい）', [armTraitMax])),
      if (a.traits.isNotEmpty)
        for (final id in a.traits)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              PickChip(stm[id]!.n, key: ValueKey('arm-has-$id'), on: true, onTap: () => _toggle(id)),
              const SizedBox(width: 8),
              Expanded(child: Text(tx(g.trDesc(stm[id]!)), style: ts(size: 12, color: Pal.mute))),
            ]),
          ),
      _chips([
        for (final c in STRAIT_CATS) PickChip(tr(c.$2), key: ValueKey('arm-cat-${c.$1}'), on: _cat == c.$1, onTap: () => setState(() => _cat = c.$1)),
      ]),
      const SizedBox(height: 6),
      for (final t in STAFF_TRAITS.where((t) => t.cat == _cat && !armNoTraits.contains(t.id) && !a.traits.contains(t.id)))
        ChoiceBtn(t.n, () => _toggle(t.id), key: ValueKey('arm-trait-${t.id}'), subs: [tx(g.trDesc(t)), if (_ng == t.id) '→ ${tx(a.traitErr(t.id))}'], dim: a.traitErr(t.id) != null),
      const SizedBox(height: 6),
      if (_err != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Semantics(liveRegion: true, child: Text(tx(_err), key: const ValueKey('arm-err'), style: ts(size: 13, bold: true, color: Pal.down))),
        ),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Btn(tr('この人を迎える（紹介状1枚）'), _welcome, key: const ValueKey('arm-go'), primary: true, enabled: !_busy),
        Btn(tr('閉じる'), ctl.closeSheet, key: const ValueKey('arm-close')),
      ]),
    ]);
  }
}

/// 紹介状を買う小窓。「この人を迎える」を押して紹介状が無いときだけ開く
class ArmTicketShop extends StatefulWidget {
  final GameController ctl;
  const ArmTicketShop({super.key, required this.ctl});

  @override
  State<ArmTicketShop> createState() => _ArmTicketShopState();
}

class _ArmTicketShopState extends State<ArmTicketShop> {
  final _price = <String, String>{};
  bool _loading = true, _busy = false;
  String? _msg;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final id in PurchaseService.ticketPacks.keys) {
      final p = await widget.ctl.money!.priceOf(id);
      // 同梱の字に半角の円記号が無いので、全角にして見せる
      if (p != null) _price[id] = p.replaceAll('¥', '￥');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _buy(String id) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final r = await widget.ctl.money!.buy(id);
    // 待っている間に閉じていたら何もしない（紹介状は通知で届いている）
    if (!mounted) return;
    if (r == PurchaseOutcome.purchased) return openArm(widget.ctl);
    setState(() {
      _busy = false;
      _msg = r == PurchaseOutcome.pending ? tr('承認を待っています。承認されると紹介状が届きます') : buyMessage(id, r);
    });
  }

  @override
  Widget build(BuildContext context) => Column(key: const ValueKey('arm-shop'), crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        H2(tr('右腕の紹介状'), top: true),
        Text(tr('1枚で、自分で決めた右腕を1人迎えられます。'), style: ts(size: 13)),
        const SizedBox(height: 8),
        for (final e in PurchaseService.ticketPacks.entries)
          ChoiceBtn(tr('{0}枚　{1}', [e.value, _price[e.key] ?? '―']), () => _buy(e.key),
              key: ValueKey('arm-buy-${e.key}'), primary: true, enabled: !_busy && _price[e.key] != null),
        if (!_loading && _price.isEmpty) Text(tr('いまは購入できません（ストアに接続できません）'), style: ts(size: 13, color: Pal.down)),
        if (_msg != null) Text(_msg!, key: const ValueKey('arm-shop-msg'), style: ts(size: 13, bold: true, color: Pal.down)),
        const SizedBox(height: 6),
        Muted(tr('紹介状は、右腕を迎えるとなくなります。残りの枚数はこの端末に保存され、アプリを消すと戻せません（「購入を復元」の対象外です）。会社を終えて新しく始めても、在籍中の右腕は紹介状なしでもう一度迎えられます。'), size: 12),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: Btn(tr('戻る'), () => openArm(widget.ctl), key: const ValueKey('arm-shop-back'))),
      ]);
}
