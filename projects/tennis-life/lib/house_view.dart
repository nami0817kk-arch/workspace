import 'package:flutter/material.dart';

import 'cast.dart';
import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'people_view.dart';
import 'stage.dart';
import 'ui.dart';
import 'year_view.dart';

/// 車庫・小屋・記念館の場面。
Map<String, Object> _placeScene(Season s, String room, {Car? car, int titles = 0, bool look = false, String time = 'day', bool alone = false}) => {
      'kind': 'house',
      'surface': s.groundSurface.name,
      'room': room,
      'time': time,
      'act': look ? 'look' : 'stand',
      'car': car?.name ?? '',
      'titles': titles,
      if (s.together && !alone) ...{'who': s.love!.name, 'with': 'car', if (s.kidAge >= 2) 'child': [kidTall(s.kidAge), s.kid!.girl]},
    };

/// 家の3Dの場面。[house]・[set] は買う前の試し置き、[look] は寄って見る場所。
Map<String, Object> houseScene(Season s, Life l, {House? house, List<int>? set, String look = ''}) {
  if (l.act == 'car' && look.isEmpty) return _placeScene(s, 'garage', car: s.car, time: l.time, alone: l.mate == null);
  final h = house ?? s.house, goods = set ?? s.set, w = s.love;
  return {
    'kind': 'house',
    'surface': s.groundSurface.name,
    'room': h == House.hers ? w!.name : h.name,
    'time': l.time,
    // 弾いている間は、置き場所が空になる
    'act': l.act == 'car' || look == Spot.hobby.name && l.act == 'strum' ? 'sit' : l.act,
    'set': {for (final p in Spot.values) p.name: goods[p.index]},
    'focus': look,
    'keeps': [for (final k in s.keeps) k.name],
    'books': s.library.length,
    if (l.mate case final m? when w != null && m != 'car') ...{'who': w.name, 'with': m},
    if (l.kid case final k? when k != 'car') 'child': [kidTall(s.kidAge), s.kid!.girl, k],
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

enum _Mode { live, goods, houses, cars, keeps, learn, museum, elder, trip, closet, phone }

class _HouseViewState extends State<HouseView> {
  /// 来たときに決める。家具を替えても、この間は同じ一瞬のまま。
  late final Life _life = lifeOf(widget.season);
  _Mode _mode = _Mode.live;
  int _at = 0;
  Spot _spot = Spot.sofa;
  late int _try = _s.set[_spot.index];
  late House _look = _s.house;
  late Car _car = _s.car ?? Car.small;
  bool _giving = false;
  Keep? _keep;
  Ability _ability = Ability.forehand;
  Skill? _book;
  Museum _hall = Museum.hut;

  /// 電話の相手。
  Entry? _call;

  Season get _s => widget.season;

  void _to(_Mode m) => setState(() {
        _mode = m;
        _try = _s.set[_spot.index];
        _look = _s.house;
        _car = _s.car ?? Car.small;
        _giving = _s.keeps.isEmpty;
        _keep = _s.keeps.lastOrNull;
        _book = _s.nextOf(_ability);
        _hall = _s.museum == null ? Museum.hut : Museum.museum;
        _call = _callers.firstOrNull;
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
    final scene = switch (_mode) {
      _Mode.cars => _placeScene(s, 'garage', car: _car),
      _Mode.museum => _placeScene(s, _hall.name, titles: s.trophies.length, look: s.museum != _hall),
      _Mode.elder => _placeScene(s, s.elder!.museum!.name, titles: s.elder!.cups.length, look: true, time: 'dusk', alone: true),
      _Mode.closet => ritualScene(s.ritual ?? Ritual.bounce, s.groundSurface, s.ground, s.month, look: '${s.shirt.name}${s.frame.name}'),
      _Mode.trip => {'kind': 'practice', 'surface': Surface.hard.name, 'venue': homeOf(s.ground, s.month), 'drill': 'fore', 'noa': false},
      _Mode.phone => {...houseScene(s, const Life('', 'sit', 'night', [])), 'call': ?_call?.who},
      _ => houseScene(s, _life, house: _look, set: [...s.set]..[_spot.index] = goods ? _try : s.set[_spot.index], look: switch (_mode) { _Mode.goods => _spot.name, _Mode.keeps || _Mode.learn => 'keep', _ => '' }),
    };
    return poster(
      back: [
        _mode == _Mode.trip ? Push(art('impact', alignment: const Alignment(0, -.6))) : Backdrop(scene, still: art('line')),
        IgnorePointer(child: shade(.2)),
        if (_mode == _Mode.keeps && !_giving) IgnorePointer(child: _shelf()),
        IgnorePointer(child: _mode == _Mode.keeps && _giving || _mode == _Mode.learn || _mode == _Mode.trip ? sink(const Color(0xf2071a2c), .3, .62) : sink(const Color(0xf2071a2c), .56, .84)),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _mode == _Mode.live ? _next : null,
          onHorizontalDragUpdate: (d) => Stage.instance.pan(-d.delta.dx * .008),
        ),
      ],
      top: Row(children: [
        RoundBack(_mode == _Mode.live ? widget.onBack : () => _to(_Mode.live)),
        const SizedBox(width: 10),
        Expanded(child: Text(switch (_mode) { _Mode.cars => tr('車庫', 'Garage'), _Mode.keeps => tr('思い出の棚', 'Keepsakes'), _Mode.learn || _Mode.trip => tr('本と特訓の旅', 'Books and training'), _Mode.closet => tr('クローゼット', 'Closet'), _Mode.phone => tr('電話', 'Phone'), _Mode.museum => '${_hall.label}', _Mode.elder => tr('${s.elder!.name}の${s.elder!.museum!.label}', '${s.elder!.name}: ${s.elder!.museum!.label}'), _ => _name(_look) }, style: bold(17, Colors.white).copyWith(shadows: inkShadow))),
        Text(widget.usd(s.money), style: digits(24, Colors.white)),
      ]),
      bottom: switch (_mode) { _Mode.live => _live(), _Mode.goods => _goods(), _Mode.houses => _houses(), _Mode.cars => _cars(), _Mode.keeps => _keepsakes(), _Mode.learn => _learn(), _Mode.museum => _museum(), _Mode.elder => _elder(), _Mode.trip => _trip(), _Mode.closet => _closet(), _Mode.phone => _phone() },
    );
  }

  String _name(House h) => h == House.hers ? _s.voice(_s.love!, h.label) : '${h.label}';

  void _next() => setState(() => _at = (_at + 1) % _life.says.length);

  List<Widget> _live() {
    final v = _life.says[_at].$1;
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
              child: Text(lifeLine(_s, _life, _at), style: bold(20, Colors.white).copyWith(height: 1.5, shadows: inkShadow)),
            ),
            Align(alignment: Alignment.centerRight, child: Text('${_at + 1} / ${_life.says.length}', style: bold(14, Colors.white))),
          ]),
        ),
      ),
      const SizedBox(height: 8),
      _row([
        if (_callers.isNotEmpty) _door(Icons.phone_outlined, tr('電話', 'Phone'), _Mode.phone),
        _door(Icons.chair_outlined, tr('家具', 'Furniture'), _Mode.goods),
        _door(Icons.checkroom, tr('服', 'Closet'), _Mode.closet),
        _door(Icons.home_outlined, tr('家', 'Homes'), _Mode.houses),
        _door(Icons.directions_car_outlined, tr('車', 'Cars'), _Mode.cars),
        _door(Icons.card_giftcard, tr('思い出', 'Keepsakes'), _Mode.keeps),
        _door(Icons.menu_book, tr('本と旅', 'Training'), _Mode.learn),
        // 30歳から
        if (_s.age >= 30) _door(Icons.emoji_events_outlined, tr('記念館', 'Museum'), _Mode.museum),
        if (_s.elder?.museum != null) _door(Icons.history, tr('先代の館', 'Legacy'), _Mode.elder),
      ]),
    ];
  }

  /// 電話をかけられる人。手帳にいて、いま言うことのある人。一緒に暮らす人は、家にいる。
  List<Entry> get _callers => [
        for (final e in entries)
          if (e.id != 'haru' && e.face == null && e.met(_s) && e.word(_s) != null && painted(e.who) && !(_s.together && e.id == _s.love!.name)) e,
      ];

  /// かけても、かけなくても、何も変わらない。
  List<Widget> _phone() {
    final e = _call;
    return [
      _row([for (final c in _callers) _chip(tr(c.name(_s).ja.split('・').first, c.name(_s).en.split(' ').first), '${c.role}', c == e, () => setState(() => _call = c), width: 128)]),
      const SizedBox(height: 8),
      if (e != null) ConstrainedBox(constraints: const BoxConstraints(minHeight: 66), child: Text(e.id == 'noa' ? rivalVoice('${e.word(_s)}') : '${e.word(_s)}', style: bold(20, Colors.white).copyWith(height: 1.5, shadows: inkShadow))),
    ];
  }

  /// 棚に並ぶ物。「初めて」の球、優勝のカップ、もらった物。
  Widget _shelf() {
    Widget item(IconData icon, Color color, String label) => SizedBox(
          width: 104,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 44, color: color, shadows: const [Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 3))]),
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              color: Colors.white,
              child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: bold(11).copyWith(height: 1.2)),
            ),
          ]),
        );
    final s = _s, cups = s.trophies.length > 6 ? s.trophies.sublist(s.trophies.length - 6) : s.trophies;
    return SafeArea(
      child: Align(
        alignment: const Alignment(0, -.5),
        child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 14, children: [
          for (final f in s.firsts) item(Icons.sports_baseball, const Color(0xffd6e446), '${f.title}'),
          for (final c in cups) item(Icons.emoji_events, const Color(0xffe8b83c), '$c'),
          for (final k in s.keeps.toList().reversed.take(3)) item(Icons.card_giftcard, Colors.white, '${k.label}'),
        ]),
      ),
    );
  }

  /// 家の中の行き先。
  Widget _door(IconData icon, String label, _Mode m) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: () => _to(m),
          child: Container(
            width: 74,
            height: 74,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: blueColor, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: Colors.white, size: 22),
              ExcludeSemantics(child: Text(label, style: bold(13, Colors.white).copyWith(height: 1.15))),
            ]),
          ),
        ),
      );

  /// 上に並ぶ、見る所の切り替え。
  Widget _tab(String label, bool on, VoidCallback onTap) => Semantics(
        button: true,
        selected: on,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 52),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(color: const Color(0xb3071a2c), border: Border(bottom: BorderSide(width: 4, color: on ? sunColor : Colors.transparent))),
            child: Text(label, style: bold(16, Colors.white)),
          ),
        ),
      );

  Widget _state(String text) => Container(constraints: const BoxConstraints(minHeight: 56), alignment: Alignment.center, child: Text(text, textAlign: TextAlign.center, style: bold(15, Colors.white)));
  Widget _note(String text) => Text(text, style: bold(16, Colors.white).copyWith(height: 1.5));

  /// 横に流れる札。[on] は選んだ印。
  Widget _chip(String title, String? note, bool on, VoidCallback? onTap, {double width = 154, int? color}) => SizedBox(
        width: width,
        child: Pressable(
          selected: on,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.fromLTRB(12, 8, 30, 8),
            alignment: Alignment.centerLeft,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (color != null) Container(height: 14, margin: const EdgeInsets.only(bottom: 4), decoration: BoxDecoration(color: Color(0xff000000 | color), border: Border.all(color: const Color(0xff8aa0b2)))),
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
        for (final p in Spot.values) _tab('${p.label}', p == _spot, () => _pick(p)),
      ]),
      const SizedBox(height: 10),
      _row([for (final (i, x) in _spot.goods.indexed) _chip('${x.label}', _price(x.cost, mine: s.has(_spot, i)), i == _try, () => _good(i))]),
      if (mine)
        _state(_spot == Spot.hobby && _try > 0
            ? [tr('始めたばかり。家に帰る日が増えると上達する', 'Just starting. You improve the more you come home'), tr('だいぶ慣れてきた', 'Getting the hang of it'), tr('もう、人に見せられる腕前', 'Good enough to show people')][s.hobbyStep]
            : tr('この部屋に置いてある', 'In your room now'))
      else
        ..._buy(g.cost, tr('${widget.usd(g.cost)}で買う', 'Buy for ${widget.usd(g.cost)}'), () => widget.change(() => s.place(_spot, _try))),
    ];
  }

  /// 服とラケット。無料で、いつでも替えられる。成し遂げたことで増える。
  List<Widget> _closet() {
    final s = _s;
    return [
      if (s.ritual == null) ...[
        _note(tr('サーブの前のしぐさを、1つ決める。一生、変わらない', 'Choose what you do before every serve. It\'s for life')),
        const SizedBox(height: 6),
        _row([for (final r in Ritual.values) _chip('${r.label}', null, false, () => widget.change(() => s.ritual = r))]),
      ],
      Text(tr('服', 'Shirt'), style: bold(15, Colors.white)),
      const SizedBox(height: 4),
      _row([for (final t in Shirt.values) _chip('${t.label}', '${t.how}', t == s.shirt, t.openTo(s) ? () => widget.change(() => s.shirt = t) : null, width: 122, color: t.color)]),
      Text(tr('ラケット', 'Racket'), style: bold(15, Colors.white)),
      const SizedBox(height: 4),
      _row([for (final f in Frame.values) _chip('${f.label}', '${f.how}', f == s.frame, f.openTo(s) ? () => widget.change(() => s.frame = f) : null, width: 122, color: f.color)]),
      Text(tr('いつでも無料で替えられる。成し遂げたことで、増えていく', 'Always free to change. What you achieve adds more'), style: bold(14, Colors.white)),
    ];
  }

  List<Widget> _houses() {
    final s = _s, mine = s.holds(_look);
    return [
      _row([
        for (final h in House.values)
          if (h != House.hers || s.together) _chip(_name(h), h == House.hers ? tr('ふたりの家', 'Your shared home') : _price(h.cost, mine: s.holds(h)), h == _look, () => setState(() => _look = h), width: 184),
      ]),
      _note('${_look.note}'),
      const SizedBox(height: 4),
      if (_look == s.house)
        _state(tr('いま住んでいる', 'You live here now'))
      else if (mine) ...[
        const SizedBox(height: 6),
        NextButton(tr('ここに住む', 'Live here'), _move),
      ] else
        ..._buy(_look.cost, tr('${widget.usd(_look.cost)}で買って住む', 'Buy and move in for ${widget.usd(_look.cost)}'), _move),
      Text(tr('家具は持っていける。買った家には、いつでも戻れる。', 'Your furniture comes with you. You can always move back.'), textAlign: TextAlign.center, style: bold(13, Colors.white)),
    ];
  }

  void _move() => widget.change(() => _s.moveTo(_look));

  // ---- 車 ----

  List<Widget> _cars() {
    final s = _s;
    return [
      _row([
        for (final c in Car.values)
          if (c != Car.prize || s.cars.contains(c)) _chip('${c.label}', c == Car.prize ? tr('優勝の副賞', 'Won it') : _price(c.cost, mine: s.cars.contains(c)), c == _car, () => setState(() => _car = c), width: 172),
      ]),
      _note('${_car.note}'),
      if (s.car == _car)
        _state(tr('いま乗っている', 'This is your car'))
      else if (s.cars.contains(_car)) ...[
        const SizedBox(height: 6),
        NextButton(tr('この車に乗る', 'Drive this one'), () => widget.change(() => s.drive(_car))),
      ] else
        ..._buy(_car.cost, tr('${widget.usd(_car.cost)}で買う', 'Buy for ${widget.usd(_car.cost)}'), () => widget.change(() => s.drive(_car))),
    ];
  }

  // ---- 思い出と贈り物 ----

  List<Widget> _keepsakes() {
    final s = _s, list = [for (final g in gifts) if (s.canGive(g)) g];
    return [
      Row(children: [
        _tab(tr('もらった物', 'Keepsakes'), !_giving, () => setState(() => _giving = false)),
        _tab(tr('贈り物をする', 'Give a gift'), _giving, () => setState(() => _giving = true)),
      ]),
      const SizedBox(height: 10),
      if (_giving) ...[
        if (list.isEmpty) _state(tr('いま贈りたい人には、もう贈ってある。', 'You have already given to everyone close to you.')),
        for (final g in list)
          Tile(
            title: tr('${s.nameOf(g.talk.who)}に　${g.label}', '${g.label} for ${s.nameOf(g.talk.who)}'),
            note: s.money < g.cost ? tr('${widget.usd(g.cost)}・まだ足りない', '${widget.usd(g.cost)} · not enough yet') : s.tight(g.cost) ? tr('${widget.usd(g.cost)}・次の遠征が心細くなる', '${widget.usd(g.cost)} · the next trip will be tight') : widget.usd(g.cost),
            onTap: s.money < g.cost ? null : () => widget.change(() => s.give(g)),
          ),
      ] else if (s.keeps.isEmpty)
        _state(tr('まだ何も無い。優勝した町の土産や、人からもらった物が並ぶ。', 'Nothing yet. Things from towns you win in, and from people, will go here.'))
      else ...[
        _row([for (final k in s.keeps.toList().reversed) _chip('${k.label}', null, k == _keep, () => setState(() => _keep = k))]),
        ConstrainedBox(constraints: const BoxConstraints(minHeight: 56), child: _note(s.voice(s.love ?? Who.mother, (_keep ?? s.keeps.last).note))),
      ],
    ];
  }

  // ---- 本と特訓の旅 ----

  List<Widget> _learn() {
    final s = _s, next = s.nextOf(_ability), pick = _book ?? next, shot = Shot.learnedBy(_ability);
    return [
      _row([
        for (final a in Ability.values)
          _tab('${a.label}', a == _ability, () => setState(() {
                _ability = a;
                _book = s.nextOf(a);
              })),
      ]),
      const SizedBox(height: 10),
      if (next == null)
        _state(tr('この能力で覚えられる2つは、もう身についている。', 'You have already learned both skills for this ability.'))
      else ...[
        _row([
          for (final k in s.choicesOf(_ability))
            _chip('${k.label}', k == next ? tr('次に覚える', 'Next to learn') : s.library.contains(k) || s.library.any((b) => b.ability == k.ability && b.step == k.step) ? tr('本を持っている', 'You own the book') : tr('本 ${widget.usd(Season.bookCost(k))}', 'Book ${widget.usd(Season.bookCost(k))}'), k == pick, () => setState(() => _book = k), width: 178),
        ]),
        if (pick == next)
          _state(tr('練習を重ねると、これができるようになる', 'Keep practicing and you will learn this'))
        else if (s.library.any((b) => b.ability == _ability && b.step == pick!.step)) ...[
          const SizedBox(height: 6),
          NextButton(tr('こちらを先に覚える', 'Learn this one instead'), () => widget.change(() => s.study(pick!))),
        ] else
          ..._buy(Season.bookCost(pick!), tr('本を買って、こちらを覚える', 'Buy the book and learn this one'), () => widget.change(() => s.study(pick))),
      ],
      const SizedBox(height: 8),
      Tile(
        title: tr('特訓の旅　${widget.usd(Season.questCost)}', 'Training trip  ${widget.usd(Season.questCost)}'),
        note: s.signatures.contains(shot)
            ? tr('決め技「${shot.label}」は、もう身についている', 'You already have the signature shot: ${shot.label}')
            : s.quest == _ability
                ? tr('手ほどきは受けた。練習で「${shot.label}」を身につける', 'You had your lesson. Practice to master: ${shot.label}')
                : s.questYear == s.year
                    ? tr('旅は年に1度まで。また来年', 'One trip a year. Next year, then')
                    : tr('${masters[_ability]!.ja}に会い、決め技「${shot.label}」を先に練習する', 'Meet ${masters[_ability]!.en}, and practice the signature shot first: ${shot.label}'),
        onTap: !s.canQuest(_ability) || s.money < Season.questCost
            ? null
            : () {
                widget.change(() => s.journey(_ability));
                setState(() => _mode = _Mode.trip);
              },
      ),
    ];
  }

  List<Widget> _trip() {
    final shot = Shot.learnedBy(_ability).label;
    return [
      _note(tr('${masters[_ability]!.ja}のもとで、10日。', 'Ten days with ${masters[_ability]!.en}.')),
      const SizedBox(height: 8),
      Text(tr('「形は見せた。あとは、おまえの体が覚えるまで打て」\n\n${_ability.label}の練習を重ねると、決め技「$shot」が身につく。', '"I have shown you the shape of it. Now hit until your body knows."\n\nKeep practicing ${_ability.label.en.toLowerCase()} to master: $shot.'), style: bold(20, Colors.white).copyWith(height: 1.5, shadows: inkShadow)),
      const SizedBox(height: 14),
      NextButton(tr('家に帰る', 'Back home'), () => _to(_Mode.live)),
    ];
  }

  // ---- 記念館 ----

  List<Widget> _museum() {
    final s = _s, mine = (s.museum?.index ?? -1) >= _hall.index;
    return [
      _row([
        for (final m in Museum.values) _chip('${m.label}', (s.museum?.index ?? -1) >= m.index ? tr('建ててある', 'Built') : widget.usd(m.cost), m == _hall, () => setState(() => _hall = m), width: 172),
      ]),
      _note('${_hall.note}'),
      if (mine)
        _state(tr('優勝${s.trophies.length}回。次の世代も、ここを見に来られる。', '${s.trophies.length} titles. The next generation can visit, too.'))
      else if (!_hall.openTo(s))
        _state('${_hall.need}')
      else
        ..._buy(_hall.cost, tr('${widget.usd(_hall.cost)}で建てる', 'Build it for ${widget.usd(_hall.cost)}'), () => widget.change(() => s.build(_hall))),
    ];
  }

  /// 前の主人公が建てた館。
  List<Widget> _elder() {
    final e = _s.elder!;
    return [
      _note(tr('最高${e.best}位、優勝${e.titles}回。${e.name}の棚の前に、しばらく立っていた。', 'Best ranking No. ${e.best}, ${e.titles} titles. You stand in front of ${e.name}\'s shelves for a while.')),
      const SizedBox(height: 6),
      if (e.cups.isNotEmpty) Text(tr('いちばん新しいカップには「${e.cups.last}」とある。', 'The newest cup reads: ${e.cups.last}.'), style: bold(15, Colors.white)),
      const SizedBox(height: 6),
      Text(_s.bestRank < e.best ? tr('この人の先へ、もう来ている。', 'You have already gone further.') : tr('この人の先を、まだ知らない。', 'What lies beyond this, you don\'t know yet.'), style: bold(18, sunColor)),
    ];
  }
}
