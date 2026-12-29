import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'house_view.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 会場の姿（`tool/match3d/land.js`）。[fans] は、名前を呼んでくれる町。
Map<String, Object> venueOf(Event e, {bool fans = false}) => {
      'land': e.trait?.name ?? (e.tier.grand || e.tier == Tier.slamJr ? 'city' : 'field'),
      'size': e.tier.grand ? 2 : e.tier.big || e.tier == Tier.slamJr ? 1 : 0,
      'title': '${e.title}',
      'fans': fans,
    };

/// 絵・名前・3D を、[age] 歳の主人公に合わせる。3D の場面より先に呼ぶ。
///
/// [kit] は服とラケットの色（`Season.kit`）。[elder] は前の主人公。[plain] は、引退して普段着になった姿。
void dressAs(Me me, double age, {bool cover = false, Legend? elder, bool plain = false, Map<String, Object>? kit}) {
  herTour = me.woman;
  generation = (elder?.generation ?? 0) + 1;
  elderName = elder?.name ?? const Say('', '');
  grandma = elder?.kin == Kin.child && elder!.me.woman;
  elderHer = elder?.me.woman ?? false;
  momLook = elder?.kin == Kin.child && !elder!.me.woman ? elder.love : null;
  kidLook = age < 15 && !cover;
  peerAge = age < 18;
  heroAge = cover || age < 24 ? 1 : age < 33 ? 2 : 3;
  final colors = kitLook = kit ?? kitOf(Shirt.white, Frame.red);
  townClub = me.nation != Nation.japan;
  final peers = .84 + .16 * ((age - 12) / 5).clamp(0, 1);
  Stage.instance.me({
    'woman': me.woman,
    'side': me.lefty ? -1 : 1,
    'size': me.heightAt(age) / (me.woman ? 170 : 180),
    'age': age.floor(),
    'kit': colors,
    if (plain) 'plain': true,
    if (grandma) 'gran': true,
    if (elder case final e?) 'elder': e.me.woman,
    // 前の主人公が父親なら、母は前の人生で選んだ人。髪と目の色が同じになる
    if (elder?.kin == Kin.child && !elder!.me.woman) 'mom': ?elder.love,
    if (age < 18) ...{'noa': peers, 'foe': peers},
  });
}

/// 本拠地の姿（`tool/match3d/base.js`）。[month] で空と木が変わる。[base] は [Season.base] と、直した町のコートの 3、高校の 4、アカデミーの 5（[Season.ground]）。
Map<String, Object> homeOf(int base, int month, {bool eve = false}) => {
      'land': const ['home', 'field', 'hill', 'home', 'home', 'field'][base],
      'size': 3 + base,
      'season': Phase.of(month).name,
      'eve': eve,
    };

/// 引退試合の会場。町のコートに、知っている顔が集まる。
Map<String, Object> get sendoffVenue => {'land': 'home', 'size': 1, 'title': tr('引退試合', 'Farewell'), 'fans': true};

/// 勝った瞬間の、大切な人の姿。[at] は会場。来られない大会では、家のテレビの前。
typedef Cheer = ({String text, Map<String, Object> scene});
Cheer? cheerOf(Season s, Map<String, Object> at, Surface surface, {bool here = false}) {
  final w = s.love;
  if (w == null) return null;
  final (there, home) = cheers[w]!;
  final came = here || s.loveHere;
  return (
    text: [s.voice(w, came ? there : home), if (s.kidAge >= 2) s.voice(w, const Say('{kid}が、となりで同じ顔をしている。', '{kid} is right there, wearing the same face.'))].join('\n'),
    scene: {'kind': 'cheer', 'surface': surface.name, 'venue': at, 'who': w.name, 'home': !came, if (s.kidAge >= 2) 'child': [(.5 + s.kidAge * .035).clamp(.5, .85), s.kid!.girl]},
  );
}

class CheerView extends StatelessWidget {
  const CheerView(this.cheer, {super.key, required this.onNext});
  final Cheer cheer;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => poster(
        back: [Backdrop(cheer.scene, still: art('indoor')), shade(.1), sink(deepColor, .5, .78)],
        bottom: [
          Text(cheer.text, style: bold(21, Colors.white).copyWith(height: 1.55, shadows: inkShadow)),
          const SizedBox(height: 16),
          NextButton(tr('試合の記録へ', 'To the match record'), onNext),
        ],
      );
}

/// 25歳の冬の夜。近くなった人の中から、会いに行く1人を選ぶ。
class HeartView extends StatefulWidget {
  const HeartView(this.season, {super.key, required this.onChoose});
  final Season season;
  final void Function(Who?) onChoose;

  @override
  State<HeartView> createState() => _HeartViewState();
}

class _HeartViewState extends State<HeartView> {
  late Who _who = widget.season.dear.first;

  @override
  Widget build(BuildContext context) {
    final s = widget.season, v = visits[_who]!;
    return poster(
      key: const ValueKey('heart'),
      back: [
        Backdrop({'kind': 'talk', 'surface': s.groundSurface.name, 'venue': homeOf(s.ground, s.month), 'who': s.bodyOf(_who), 'place': v.talk.place.name, 'pose': 'tHips', 'mood': 'warm', 'alone': true}, still: art('line')),
        shade(.2),
        sink(deepColor, .3, .58),
      ],
      top: SizedBox(width: double.infinity, child: Text(tr('25歳の冬・町の夜', 'The winter you are 25, at night'), style: bold(14, Colors.white).copyWith(shadows: inkShadow))),
      bottom: [
        Text(tr('誰に、会いに行く？', 'Who will you go to see?'), style: bold(27, Colors.white).copyWith(height: 1.2)),
        const SizedBox(height: 8),
        Text(tr('今年の大会が、全部終わった。冬の合宿へ行く飛行機は、明日の朝。今夜、会いに行けるのは1人だけ。', 'The last event of the year is over. Your flight to winter camp leaves in the morning. Tonight there is time to see one person.'),
            style: const TextStyle(fontSize: 15, height: 1.55, color: Colors.white)),
        const SizedBox(height: 10),
        Row(children: [
          for (final w in s.dear)
            Expanded(
              child: Semantics(
                button: true,
                selected: w == _who,
                child: Material(
                  color: w == _who ? const Color(0xff17456d) : const Color(0x24ffffff),
                  shape: Border.all(color: w == _who ? sunColor : Colors.transparent, width: 2.5),
                  child: InkWell(
                    onTap: () => setState(() => _who = w),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Column(children: [
                        Text('${visits[w]!.tag}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.white)),
                        Text('${s.nameOf(w)}', style: bold(18, Colors.white)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: Text('${v.memo}', style: bold(16, Colors.white).copyWith(height: 1.5))),
        const SizedBox(height: 8),
        NextButton('${v.go}', () => widget.onChoose(_who)),
        SideButton(tr('今は、テニスだけでいい', 'For now, tennis is enough'), () => widget.onChoose(null), color: Colors.white),
      ],
    );
  }
}

/// 子の背。大人を1とする。
double kidTall(int age) => (.5 + age * .035).clamp(.5, .85);

/// 町の子の背。
double _haruTall(int age) => (age < 13 ? .86 - (13 - age) * .045 : .86 + (age - 13) * .026).clamp(.55, 1).toDouble();

/// 家の外のオフの3D（`tool/match3d/main.js` の kind 'off'）。[who] は一緒に写る人の体の名前、[child] は [背, 女の子か]。
Map<String, Object> _offStage(OffScene x, String who, List<Object>? child, int base) {
  final grass = x.id.startsWith('town_grass');
  return {
    'kind': 'off',
    'snap': switch (x.off) { Off.trip => 'beach', Off.back => 'court', Off.town => 'town', _ => 'road' },
    'surface': (x.off != Off.town ? Surface.hard : grass ? Surface.grass : Surface.clay).name,
    'venue': x.off == Off.town ? {'land': grass ? 'field' : 'hill', 'size': 0, 'title': ''} : homeOf(base, 1),
    'who': who,
    if (x.off == Off.trip && who.isNotEmpty) 'with': 'sit',
    'child': ?child,
  };
}

/// アルバムのオフの1枚。家の中は、どの家でも昔の部屋で写す。
Map<String, Object> offPhoto(Photo p) {
  final [id, who, girl, kid] = p.who!.split(':');
  final x = offScenes.firstWhere((x) => x.id == id), age = int.parse(kid);
  if (x.act.isNotEmpty) {
    return {
      'kind': 'house',
      'surface': 'hard',
      'room': House.room.name,
      'time': 'night',
      'act': x.act,
      'set': {for (final s in Spot.values) s.name: 0},
      if (who.isNotEmpty) ...{'who': who, 'with': x.act == 'window' ? 'window' : 'tOpen'},
    };
  }
  return _offStage(x, who, x.off == Off.back ? [_haruTall(haruAge(p.age)), false] : x.kid ? [kidTall(age), girl == 'true'] : null, p.base);
}

/// オフのいまの場面。
Map<String, Object> offSceneOf(Season s, OffScene x) {
  final who = switch (x.mate) { '' || 'star' => x.mate, 'love' => s.love!.name, final m => s.bodyOf(Who.values.byName(m)) };
  if (x.act.isNotEmpty) {
    final up = x.act == 'window';
    return {
      ...houseScene(s, Life(x.id, x.act, up ? 'dusk' : 'night', const [], mate: x.mate != 'love' ? null : up ? 'window' : 'sit', kid: !x.kid ? null : up ? 'window' : 'floor')),
      if (x.mate == 'mother') ...{'who': who, 'with': 'tOpen'},
    };
  }
  return _offStage(x, who, x.off == Off.back ? [_haruTall(haruAge(s.age)), false] : x.kid ? [kidTall(s.kidAge), s.kid!.girl] : null, s.bought.contains(Story.kids) ? 3 : 0);
}

/// 年末。3つの札から今年のオフを選び、その日の場面を見る。
class OffView extends StatefulWidget {
  const OffView(this.season, {super.key, required this.onDone});
  final Season season;
  final void Function(Off) onDone;

  @override
  State<OffView> createState() => _OffViewState();
}

class _OffViewState extends State<OffView> {
  OffScene? _x;
  int _at = 0;

  /// 優勝した年は、オフの前に撮影の仕事が1つ入る。何も変わらない。
  late int? _shoot = _s.yearShape == YearShape.title ? 0 : null;

  Season get _s => widget.season;

  Who? _mate(OffScene x) => x.mate == 'love' ? _s.love : Who.values.where((w) => w.name == x.mate).firstOrNull;

  String _name(OffScene x, String by) => switch (by) {
        'love' => '${_s.nameOf(_s.love!)}',
        'kid' => '${_s.kid!.name}',
        'haru' => _s.age < 22 ? tr('町の子', 'Town kid') : tr('ハル', 'Haru'),
        'star' => '${Roster.starName}',
        'me' => tr('あなた', 'You'),
        _ => '${_s.nameOf(Who.values.byName(by))}',
      };

  String _text(OffScene x, (String, Say) line) {
    final t = _s.voice(_mate(x) ?? Who.mother, line.$2);
    return line.$1 == 'noa' ? rivalVoice(t) : t;
  }

  /// 誰と過ごすか。
  String _with(OffScene x) {
    final haru = haruAge(_s.age), n = switch (x.mate) { '' => '', final m => _name(x, m) };
    return switch (x.off) {
      Off.back => _s.age < 22 ? tr('$nと、町の子どもたちと', 'With $n and the town kids') : tr('$nと、町の子ハル（$haru歳）と', 'With $n and Haru, $haru'),
      _ when n.isEmpty => tr('ひとりで', 'On your own'),
      _ => x.kid ? tr('$nと、${_s.kid!.name}と', 'With $n and ${_s.kid!.name}') : tr('$nと', 'With $n'),
    };
  }

  @override
  Widget build(BuildContext context) => _shoot != null ? _studio() : _x == null ? _choose() : _scene(_x!);

  static const _takes = [
    Say('目線、こっちに。……そう。\nラケットは、いつもの持ち方で。', 'Eyes over here. ...That\'s it.\nHold the racket the way you always do.'),
    Say('笑って、と言うと固くなるね。\n決勝の最後の1点を、思い出して。', 'You stiffen up when I say smile.\nThink of the last point of the final.'),
    Say('いい顔。優勝した人は、照明が要らない。', 'There it is. A champion doesn\'t need the lights.'),
  ];

  Widget _studio() {
    final at = _shoot!, over = at == _takes.length;
    return Stack(children: [
      poster(
        key: const ValueKey('shoot'),
        back: [const Backdrop({'kind': 'studio'}, still: ColoredBox(color: deepColor)), shade(.2), sink(deepColor, .5, .8)],
        top: SizedBox(width: double.infinity, child: Text(tr('${_s.age}歳の冬・広告の撮影', 'Winter, age ${_s.age}: a photo shoot'), style: bold(15, Colors.white).copyWith(shadows: inkShadow))),
        bottom: over
            ? [
                Text(tr('帰り道、駅の柱に、自分の顔が貼ってあった。', 'On the way home, your face was on a pillar at the station.'), style: bold(21, Colors.white).copyWith(height: 1.45)),
                const SizedBox(height: 16),
                NextButton(tr('撮影を終える', 'Wrap the shoot'), () => setState(() => _shoot = null)),
              ]
            : [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 3, 18, 4),
                    decoration: const ShapeDecoration(color: blueColor, shape: Slant(8)),
                    child: Text(tr('カメラマン', 'Photographer'), style: bold(15, Colors.white)),
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(constraints: const BoxConstraints(minHeight: 68), child: Text('${_takes[at]}', style: bold(20, Colors.white).copyWith(height: 1.55, shadows: inkShadow))),
                const SizedBox(height: 6),
                Text(tr('押すと次へ', 'Tap to continue'), textAlign: TextAlign.right, style: bold(14, Colors.white)),
              ],
      ),
      if (!over)
        Positioned.fill(
          child: Semantics(button: true, label: tr('次へ', 'Next'), child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => setState(() => _shoot = at + 1))),
        ),
    ]);
  }

  Widget _choose() {
    final s = _s, pair = s.together;
    return poster(
      key: const ValueKey('off'),
      back: [
        Backdrop(houseScene(s, Life('', 'window', 'night', const [], mate: pair ? 'window' : null, kid: s.kidAge >= 2 ? 'window' : null)), still: art('home', alignment: const Alignment(0, -.7))),
        shade(.25),
        sink(deepColor, .22, .6),
      ],
      top: SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('${s.age}歳の年末', 'The end of the year, age ${s.age}'), style: bold(20, Colors.white).copyWith(shadows: inkShadow)),
          Text('${s.yearShape.label}', style: bold(14, Colors.white).copyWith(shadows: inkShadow)),
        ]),
      ),
      bottom: [
        Text(tr('今年のオフを、どう過ごす？', 'How will you spend your time off?'), style: bold(20, Colors.white).copyWith(shadows: inkShadow)),
        const SizedBox(height: 8),
        for (final o in s.offers) _card(o, s.offScene(o)),
      ],
    );
  }

  Widget _card(Off o, OffScene x) {
    final by = x.ask.$1, said = _text(x, x.ask).replaceAll('\n', english ? ' ' : '');
    return Pressable(
      onTap: () => setState(() => _x = x),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(width: 96, child: art(o == Off.town ? 'off_${_s.offSurface.name}' : 'off_${o.name}')),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${o.label}', style: bold(17)),
                Text(_with(x), style: bold(13, subColor)),
                Text(by.isEmpty ? said : tr('${_name(x, by)}「$said」', '${_name(x, by)}: "$said"'), style: const TextStyle(fontSize: 14, height: 1.4)),
                const SizedBox(height: 2),
                Text(tr('来年：${_s.offNote(o)}', 'Next year: ${_s.offNote(o)}'), style: bold(13, blueColor)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _scene(OffScene x) {
    final says = _s.offCaller(x.off) ? x.says.take(1).toList() : x.says, over = _at == says.length;
    return Stack(children: [
      poster(
        back: [Backdrop(offSceneOf(_s, x), still: art('home', alignment: const Alignment(0, -.7))), shade(.2), sink(deepColor, .5, .8)],
        top: SizedBox(
          width: double.infinity,
          child: Text('${x.off.label}\n${_with(x)}', style: bold(15, Colors.white).copyWith(shadows: inkShadow)),
        ),
        bottom: over
            ? [
                Text(tr('来年の始まり方', 'How next year begins'), style: bold(14, Colors.white)),
                Text('${_s.offNote(x.off)}', style: bold(21, Colors.white).copyWith(height: 1.45)),
                const SizedBox(height: 4),
                Text(tr('アルバムに、写真が1枚ふえた。', 'One more photo for the album.'), style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 16),
                NextButton(tr('冬を終える', 'End the winter'), () => widget.onDone(x.off)),
              ]
            : [
                if (says[_at].$1.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 3, 18, 4),
                      decoration: const ShapeDecoration(color: blueColor, shape: Slant(8)),
                      child: Text(_name(x, says[_at].$1), style: bold(15, Colors.white)),
                    ),
                  ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 68),
                  child: Text(_text(x, says[_at]), style: bold(20, Colors.white).copyWith(height: 1.55, shadows: inkShadow)),
                ),
                const SizedBox(height: 6),
                Text(tr('押すと次へ', 'Tap to continue'), textAlign: TextAlign.right, style: bold(14, Colors.white)),
              ],
      ),
      if (!over)
        Positioned.fill(
          child: Semantics(button: true, label: tr('次へ', 'Next'), child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => setState(() => _at++))),
        ),
    ]);
  }
}

/// 出られない4大大会を、家のテレビで見る。
class TvView extends StatelessWidget {
  const TvView(this.slot, {super.key, required this.fresh, required this.onDone});
  final int slot;

  /// 母に贈った新しいテレビ。
  final bool fresh;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final slam = peakOf(slot);
    return poster(
      back: [
        Backdrop({'kind': 'tv', 'surface': slam.surface.name, 'fresh': fresh, 'venue': homeOf(0, calendar[slot].$1)}, still: art('phone')),
        shade(.2),
        sink(deepColor, .42, .7),
      ],
      top: SizedBox(width: double.infinity, child: Text(tr('家・夜', 'Home, at night'), style: bold(14, Colors.white).copyWith(shadows: inkShadow))),
      bottom: [
        Text('${slam.title}', style: bold(27, Colors.white).copyWith(height: 1.2)),
        const SizedBox(height: 8),
        Text('${broadcasts[slot]}', style: const TextStyle(fontSize: 17, height: 1.7)),
        const SizedBox(height: 16),
        NextButton(tr('いつか、あそこへ', 'One day, there'), onDone),
      ],
    );
  }
}

/// 年末に見返す写真。白いふちの中で、その日の場面が少しだけ動く。
class PhotoView extends StatelessWidget {
  const PhotoView(this.photo, {super.key, this.home = Surface.hard, this.way, required this.count, required this.last, required this.onNext});
  final Photo photo;

  /// 育った国のコート。
  final Surface home;

  /// 15〜17歳の道。月の並びが替わる。
  final Way? way;

  /// 「1/3」
  final String count;
  final bool last;
  final VoidCallback onNext;

  static const _paper = Color(0xfffbf8f0);

  (int, List<Event>) get _month => monthsOf(photo.age - 18, home: home, way: way)[photo.slot];

  int get _monthOf => photo.kind == Snap.off ? 12 : _month.$1;

  Map<String, Object> get _scene {
    if (photo.kind == Snap.off) return offPhoto(photo);
    final p = photo, e = p.event == null ? null : _month.$2[p.event!];
    return {
      'kind': 'photo',
      'snap': switch (p.kind) { Snap.debut || Snap.summer => 'win', Snap.cup || Snap.crew => 'champion', Snap.nation => 'tour', Snap.center => 'through', Snap.slamJr => 'slam', Snap.lastRival => 'meet', Snap.beyond => 'title', final k => k.name },
      'surface': (e?.surface ?? Surface.hard).name,
      'venue': p.kind == Snap.sendoff ? sendoffVenue : e != null ? venueOf(e) : homeOf(switch (p.kind) { Snap.gift => 0, Snap.club => 1, Snap.own => 2, Snap.kids => 3, _ => p.base }, _month.$1),
      'who': ?p.who,
    };
  }

  String get _still => switch (photo.kind) {
        Snap.win || Snap.title || Snap.champion || Snap.slamWin || Snap.debut || Snap.cup || Snap.summer || Snap.crew || Snap.beyond || Snap.sendoff => 'win',
        Snap.through || Snap.club || Snap.center => 'fist',
        Snap.rival || Snap.meet || Snap.lastRival => 'rival',
        Snap.bitter => 'slump',
        Snap.gift => 'phone',
        Snap.tour || Snap.nation => 'indoor',
        Snap.slam || Snap.slamJr => stageArt,
        Snap.off => const {'trip': 'off_trip', 'back': 'off_back', 'camp': 'off_camp', 'town': 'off_clay', 'hobby': 'off_hobby'}[photo.who!.split('_').first] ?? 'off_rest',
        Snap.journey => photo.who!.startsWith('trainer') ? 'trainer' : photo.who!,
        _ => 'home',
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _paper,
        body: Stack(children: [
          Positioned.fill(child: Backdrop(_scene, still: art(_still, alignment: const Alignment(0, -.7)))),
          Positioned.fill(
            child: Column(children: [
              Container(color: _paper, height: MediaQuery.paddingOf(context).top + 14),
              const Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SizedBox(width: 14, child: ColoredBox(color: _paper)), Spacer(), SizedBox(width: 14, child: ColoredBox(color: _paper))])),
              ColoredBox(
                color: _paper,
                child: SafeArea(
                  top: false,
                  child: narrow(Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Expanded(child: Text(tr('${photo.age}歳の${monthName(_monthOf)}', '${monthName(_monthOf)}, age ${photo.age}'), style: bold(14, subColor))),
                        Text(count, style: digits(18, subColor)),
                      ]),
                      const SizedBox(height: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 88),
                        child: Text('${photo.text}', style: bold(19).copyWith(height: 1.55)),
                      ),
                      const SizedBox(height: 8),
                      NextButton(last ? tr('アルバムを閉じる', 'Close the album') : tr('次の写真', 'Next photo'), onNext),
                    ]),
                  )),
                ),
              ),
            ]),
          ),
        ]),
      );
}
