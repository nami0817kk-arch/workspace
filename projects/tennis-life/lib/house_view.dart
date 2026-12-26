import 'package:flutter/material.dart';

import 'game/season.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 家の3Dの場面。[house]・[set] は買う前の試し置き、[look] は寄って見る場所。
Map<String, Object> houseScene(Season s, Life l, {House? house, List<int>? set, Spot? look}) {
  final h = house ?? s.house, goods = set ?? s.set, w = s.love;
  return {
    'kind': 'house',
    'surface': s.groundSurface.name,
    'room': h == House.hers ? w!.name : h.name,
    'time': l.time,
    // 弾いている間は、置き場所が空になる
    'act': look == Spot.hobby && l.act == 'strum' ? 'sit' : l.act,
    'set': {for (final p in Spot.values) p.name: goods[p.index]},
    'focus': look?.name ?? '',
    if (l.mate case final m? when w != null) ...{'who': w.name, 'with': m},
    if (l.kid case final k?) 'child': [(.5 + s.kidAge * .035).clamp(.5, .85), s.kid!.girl, k],
  };
}

/// 自分の家。暮らしの一瞬を見る・家具をえらぶ・家をえらぶ。
class HouseView extends StatefulWidget {
  const HouseView(this.season, {super.key, required this.onBack, required this.change, required this.usd});
  final Season season;
  final VoidCallback onBack;

  /// 変えて、保存する。
  final void Function(VoidCallback) change;
  final String Function(int) usd;

  @override
  State<HouseView> createState() => _HouseViewState();
}

enum _Mode { live, goods, houses }

class _HouseViewState extends State<HouseView> {
  /// 来たときに決める。家具を替えても、この間は同じ一瞬のまま。
  late final Life _life = lifeOf(widget.season);
  _Mode _mode = _Mode.live;
  int _at = 0;
  Spot _spot = Spot.sofa;
  late int _try = _s.set[_spot.index];
  late House _look = _s.house;

  Season get _s => widget.season;

  void _to(_Mode m) => setState(() {
        _mode = m;
        _try = _s.set[_spot.index];
        _look = _s.house;
      });

  void _pick(Spot p) => setState(() {
        _spot = p;
        _try = _s.set[p.index];
      });

  void _good(int i) {
    // 持っている物は、すぐ置きかわる
    if (_s.has(_spot, i)) widget.change(() => _s.place(_spot, i));
    setState(() => _try = i);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s, goods = _mode == _Mode.goods;
    final scene = houseScene(s, _life, house: _look, set: [...s.set]..[_spot.index] = goods ? _try : s.set[_spot.index], look: goods ? _spot : null);
    return poster(
      back: [
        Backdrop(scene, still: art('line')),
        IgnorePointer(child: shade(.2)),
        IgnorePointer(child: sink(const Color(0xf2071a2c), .56, .84)),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _mode == _Mode.live ? _next : null,
          onHorizontalDragUpdate: (d) => Stage.instance.pan(-d.delta.dx * .008),
        ),
      ],
      top: Row(children: [
        RoundBack(_mode == _Mode.live ? widget.onBack : () => _to(_Mode.live)),
        const SizedBox(width: 10),
        Expanded(child: Text(_name(_look), style: bold(17, Colors.white).copyWith(shadows: inkShadow))),
        Text(widget.usd(s.money), style: digits(24, Colors.white)),
      ]),
      bottom: switch (_mode) { _Mode.live => _live(), _Mode.goods => _goods(), _Mode.houses => _houses() },
    );
  }

  String _name(House h) => h == House.hers ? _s.voice(_s.love!, h.label) : '${h.label}';

  void _next() => setState(() => _at = (_at + 1) % _life.says.length);

  List<Widget> _live() {
    final (v, say) = _life.says[_at];
    final w = _s.love;
    final name = switch (v) { Voice.love => '${_s.nameOf(w!)}', Voice.kid => '${_s.kid!.name}', Voice.none => null };
    return [
      Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _next,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (name != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.fromLTRB(16, 3, 18, 4),
                decoration: const ShapeDecoration(color: blueColor, shape: Slant(8)),
                child: Text(name, style: bold(15, Colors.white)),
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 66),
              child: Text(w == null ? '$say' : _s.voice(w, say), style: bold(20, Colors.white).copyWith(height: 1.5, shadows: inkShadow)),
            ),
            Align(alignment: Alignment.centerRight, child: Text('${_at + 1} / ${_life.says.length}', style: bold(14, Colors.white))),
          ]),
        ),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _side(Icons.chair_outlined, tr('家具をえらぶ', 'Furniture'), () => _to(_Mode.goods))),
        const SizedBox(width: 10),
        Expanded(child: _side(Icons.home_outlined, tr('家をえらぶ', 'Homes'), () => _to(_Mode.houses))),
      ]),
    ];
  }

  Widget _side(IconData icon, String label, VoidCallback onTap) => Pressable(
        color: const Color(0xff123a5e),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          alignment: Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Flexible(child: Text(label, style: bold(16, Colors.white))),
          ]),
        ),
      );

  /// 横に流れる札。[on] は選んだ印。
  Widget _chip(String title, String? note, bool on, VoidCallback onTap, {double width = 132}) => SizedBox(
        width: width,
        child: Pressable(
          selected: on,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.fromLTRB(12, 8, 30, 8),
            alignment: Alignment.centerLeft,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: bold(15).copyWith(height: 1.25)),
              if (note != null) Text(note, style: bold(13, subColor)),
            ]),
          ),
        ),
      );

  Widget _row(List<Widget> chips) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final c in chips) ...[c, const SizedBox(width: 8)]])),
      );

  String _price(int cost, {required bool mine}) => mine ? (cost == 0 ? tr('はじめから', 'Yours') : tr('持っている', 'Owned')) : widget.usd(cost);

  /// 買う前に、足りない・心細くなることを知らせる。
  List<Widget> _buy(int cost, String label, VoidCallback onTap) {
    final short = _s.money < cost;
    return [
      if (short)
        Text(tr('あと${widget.usd(cost - _s.money)}足りない', '${widget.usd(cost - _s.money)} short'), style: bold(14, Colors.white))
      else if (_s.tight(cost))
        Text(tr('買うと残り${widget.usd(_s.money - cost)}。次の遠征が心細くなる', 'Leaves ${widget.usd(_s.money - cost)}. The next trip will be tight'), style: bold(14, const Color(0xffffb4a4))),
      const SizedBox(height: 6),
      NextButton(label, short ? null : onTap),
    ];
  }

  List<Widget> _goods() {
    final s = _s, g = _spot.goods[_try], mine = s.has(_spot, _try);
    return [
      _row([
        for (final p in Spot.values)
          Semantics(
            button: true,
            selected: p == _spot,
            child: InkWell(
              onTap: () => _pick(p),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44, minWidth: 52),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(width: 4, color: p == _spot ? sunColor : Colors.transparent))),
                child: Text('${p.label}', style: bold(16, Colors.white)),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 10),
      _row([for (final (i, x) in _spot.goods.indexed) _chip('${x.label}', _price(x.cost, mine: s.has(_spot, i)), i == _try, () => _good(i))]),
      if (mine)
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.center,
          child: Text(tr('この部屋に置いてある', 'In your room now'), style: bold(15, Colors.white)),
        )
      else
        ..._buy(g.cost, tr('${widget.usd(g.cost)}で買う', 'Buy for ${widget.usd(g.cost)}'), () => widget.change(() => s.place(_spot, _try))),
    ];
  }

  List<Widget> _houses() {
    final s = _s, mine = s.holds(_look);
    return [
      _row([
        for (final h in House.values)
          if (h != House.hers || s.together) _chip(_name(h), h == House.hers ? tr('ふたりの家', 'Your shared home') : _price(h.cost, mine: s.holds(h)), h == _look, () => setState(() => _look = h), width: 158),
      ]),
      Text('${_look.note}', style: bold(16, Colors.white).copyWith(height: 1.5)),
      const SizedBox(height: 4),
      if (_look == s.house)
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.center,
          child: Text(tr('いま住んでいる', 'You live here now'), style: bold(15, Colors.white)),
        )
      else if (mine) ...[
        const SizedBox(height: 6),
        NextButton(tr('ここに住む', 'Live here'), _move),
      ] else
        ..._buy(_look.cost, tr('${widget.usd(_look.cost)}で買って住む', 'Buy and move in for ${widget.usd(_look.cost)}'), _move),
      Text(tr('家具は持っていける。買った家には、いつでも戻れる。', 'Your furniture comes with you. You can always move back.'), textAlign: TextAlign.center, style: bold(13, Colors.white)),
    ];
  }

  void _move() => widget.change(() => _s.moveTo(_look));
}
