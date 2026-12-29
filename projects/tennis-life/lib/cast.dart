import 'dart:math';
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/material.dart';

import 'game/data.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 絵で立つ人と、表情を重ねる顔の場所。数字は tool/cast/cast.py が出す。
const _faces = <String, Rect>{
  'mira': Rect.fromLTRB(0.3133, 0.3494, 0.6124, 0.6225),
  'rival': Rect.fromLTRB(0.2892, 0.3775, 0.6145, 0.6406),
  'w_rival': Rect.fromLTRB(0.2892, 0.3795, 0.6185, 0.6426),
  'yuna': Rect.fromLTRB(0.2711, 0.3715, 0.6024, 0.6566),
  'home': Rect.fromLTRB(0.4325, 0.3891, 0.5648, 0.4464),
  'w_home': Rect.fromLTRB(0.4220, 0.2917, 0.5714, 0.3497),
};

/// 主人公の、時期ごとの姿とまぶたの場所。数字は tool/cast/pose.py が出す。大会の前（calm）は目を閉じている。
const _lids = <String, Rect>{
  'good': Rect.fromLTRB(0.4193, 0.3125, 0.5780, 0.3571),
  'cup': Rect.fromLTRB(0.4193, 0.2857, 0.5780, 0.3318),
  'w_good': Rect.fromLTRB(0.4140, 0.2805, 0.5820, 0.3244),
  'w_cup': Rect.fromLTRB(0.4193, 0.2448, 0.5913, 0.2865),
  'home2': Rect.fromLTRB(0.4272, 0.2879, 0.5780, 0.3318),
  'good2': Rect.fromLTRB(0.4193, 0.2991, 0.5780, 0.3423),
  'cup2': Rect.fromLTRB(0.4101, 0.2805, 0.5714, 0.3244),
  'w_home2': Rect.fromLTRB(0.4193, 0.2693, 0.5913, 0.3147),
  'w_good2': Rect.fromLTRB(0.4299, 0.2842, 0.5952, 0.3296),
  'w_cup2': Rect.fromLTRB(0.4193, 0.2455, 0.5886, 0.2902),
  'home3': Rect.fromLTRB(0.4233, 0.2917, 0.5780, 0.3348),
  'good3': Rect.fromLTRB(0.4193, 0.2991, 0.5780, 0.3423),
  'cup3': Rect.fromLTRB(0.4127, 0.2619, 0.5714, 0.3073),
  'w_home3': Rect.fromLTRB(0.4193, 0.2708, 0.5847, 0.3147),
  'w_good3': Rect.fromLTRB(0.4140, 0.2708, 0.5794, 0.3147),
  'w_cup3': Rect.fromLTRB(0.4140, 0.2448, 0.5913, 0.2872),
};
const _calmEyes = {'calm': .353, 'calm2': .320, 'calm3': .325, 'w_calm': .305, 'w_calm2': .3125, 'w_calm3': .301};

/// 立ち姿 [pose] の、いまの性別と年ごろの絵。沈んだ姿は年ごろで分けていない。
String heroFile(String pose) => kidLook && !herTour ? 'p_kid' : '${herTour ? 'w_' : ''}$pose${heroAge > 1 && pose != 'slump' ? heroAge : ''}';
const heroPoses = ['home', 'good', 'calm', 'cup'];
final heroCuts = [..._lids.keys, ..._calmEyes.keys];
List<String> _heroFiles(String n) => ['cut_$n', if (_lids.containsKey(n)) 'cut_${n}_shut', ...kitNames(n)];
final heroArt = [for (final n in heroCuts) ..._heroFiles(n)];

/// いまの主人公の姿だけ。全部を起動のときに読むと重い。
List<String> get heroNow => [for (final p in heroPoses) if (heroCuts.contains(heroFile(p))) ..._heroFiles(heroFile(p))];

/// 重ねる表情。`shut` はまばたき。
const _moods = ['warm', 'focus', 'worry', 'surprise', 'joy'];

final castArt = [
  'court', 'cut_slump', 'cut_w_slump',
  for (final n in _faces.keys) ...['cut_$n', 'cut_${n}_shut', for (final m in _moods) 'cut_${n}_$m'],
];

/// 立ち姿の絵が1枚ある人（`p_名前`）。元は Gemini の絵で、tool/cast/illust.py が切り抜く。
const _folk = {'gust', 'mother', 'noa_kid', 'aki', 'aki_kid', 'claire', 'frida', 'dante', 'kosaka', 'viktor', 'chihiro', 'sasha', 'trainer', 'trainer2', 'elder', 'foe_power', 'foe_grinder', 'foe_net', 'foe_allRound', 'foe_cap', 'foe_grin', 'camera', 'son', 'son1', 'son2'};

/// 普段着の主人公。話す場面で左に立ち、右を向く。コートとロッカールームと治療室では、同じ姿のテニスウェア（`p_ten*`）。
String get _meFile => kidLook ? 'p_me' : peerAge ? 'p_me1' : heroAge < 3 ? 'p_me2' : 'p_me3';

String _file(String who) => switch (who) {
      'me' => _meFile,
      'ten' => _meFile.replaceFirst('me', 'ten'),
      'noa' when kidLook && !herTour => 'p_noa_kid',
      'noa' => herTour ? 'w_rival' : 'rival',
      'aki' when kidLook => 'p_aki_kid',
      'mother' when momLook != null => 'p_$momLook',
      _ => _folk.contains(who) ? 'p_$who' : who,
    };

/// 近くで映るとき、絵がある人か。女子の主人公（前の保存だけ）と、年を取った女性2人の絵は無いので、3D のまま。
bool painted(String who) => herTour
    ? !kidLook && _faces.containsKey(_file(who))
    : who == 'noa' || (_folk.contains(who) || _faces.containsKey(who)) && !(who == 'mother' && grandma) && !(who == 'elder' && elderHer);

/// 場所の絵（`b_名前`）。会場は、大きさ（field・tour・city）とコートの種類で分ける。
const _homes = ['town', 'club', 'field_clay', 'town', 'school', 'academy'];
const _fields = {'hard': 'academy', 'clay': 'field_clay', 'grass': 'tour_grass'};
const _houses = {'room': 'room', 'town': 'flat', 'sea': 'sea', 'old': 'old', 'hill': 'hill', 'garage': 'garage', 'hut': 'hall', 'museum': 'hall'};
const _away = {'beach': 'south', 'road': 'winter'};
const _rooms = {'home': 'kitchen', 'phone': 'kitchen', 'locker': 'locker', 'clinic': 'clinic', 'bakery': 'bakery', 'airport': 'airport', 'atelier': 'atelier'};
final placeArt = [
  for (final n in {..._homes, ..._rooms.values, ..._houses.values, ..._away.values, 'hers', 'shelf', 'studio', 'map', ..._fields.values, 'indoor', for (final l in ['tour', 'city']) for (final s in Surface.values) '${l}_${s.name}'}) 'b_$n',
  for (final n in _folk) 'p_$n',
  for (final n in ['', '1', '2', '3']) ...['p_me$n', 'p_ten$n'],
  for (final n in ['ball', 'cup', 'plate', 'gift']) 'i_$n',
  'p_kid', 'kid_wall', ...kitNames('p_kid'),
];

String _venueArt(Map venue, Object? surface) => switch (venue['size'] as int) {
      final s when s > 2 => _homes[s - 3],
      _ when venue['land'] == 'home' => 'town',
      _ when venue['land'] == 'indoor' => 'indoor',
      0 => _fields[surface]!,
      final s => '${s == 1 ? 'tour' : 'city'}_$surface',
    };

/// 相手の姿。型で決まり、4人に1人は型と関係ない顔。18歳までは、若く見える人だけ。
String _foe(int id, Object? style) => peerAge
    ? 'foe_${const ['net', 'allRound', 'grin', 'cap'][id % 4]}'
    : 'foe_${id % 4 == 0 ? id % 8 == 0 ? 'cap' : 'grin' : style}';

/// 相手の胸から上の絵。
String foeArtPath(int id, String style) => artPath('p_${_foe(id, style)}');

/// 場所の絵。[soft] は、手前に人が立つときのぼかし。
Widget _place(String name, {bool soft = false, bool eve = false, double at = .2}) {
  Widget w = Image.asset(artPath('b_$name'), fit: BoxFit.cover, alignment: Alignment(0, at), gaplessPlayback: true, excludeFromSemantics: true);
  if (soft) w = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5, tileMode: TileMode.clamp), child: w);
  return ColoredBox(color: deepColor, child: eve ? ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xffffd2b0), BlendMode.modulate), child: w) : w);
}

/// 3D の場面の言葉（`tool/match3d` の kind）を、場所の絵と、立つ人の絵に替える。まだ絵の無い場面は null。`bare` のときは人を立てない。
Widget? pictureOf(Map<String, Object> scene) {
  if (herTour) return null;
  final venue = scene['venue'] as Map?, who = '${scene['who']}', bare = scene['bare'] == true;
  Widget with_(String place, Widget? person) => Stack(fit: StackFit.expand, children: [_place(place, soft: true, eve: venue?['eve'] == true), if (!bare) ?person]);
  // 普段着の主人公が左、相手が右。相手がいなければ、主人公だけが右寄りに立つ
  Widget pair(String place, String? other, {bool eve = false, bool phone = false}) =>
      Stack(fit: StackFit.expand, children: [_place(place, soft: true, eve: eve), if (!bare) ...duo(other, mood: '${scene['mood'] ?? 'warm'}', phone: phone, sport: scene['kind'] == 'talk' && sporty.contains(scene['place'])), if (scene['snap'] != 'court') ?_son(scene['child'])]);
  String? seen(Object? w) => w is String && w.isNotEmpty && painted(w) ? w : null;
  switch (scene['kind']) {
    case 'home':
      return with_(_venueArt(venue!, scene['surface']), Figure.hero(_poseOf(scene), mood: '${scene['mood']}'));
    case 'talk' when painted(who) && scene['alone'] != true:
      return pair(_rooms[scene['place']] ?? _venueArt(venue!, scene['surface']), who, eve: venue?['eve'] == true, phone: scene['place'] == 'phone');
    case 'house':
      final room = '${scene['room']}';
      if (scene['focus'] == 'keep') return _place('shelf');
      if (const {'garage', 'hut', 'museum'}.contains(room)) return _place(_houses[room]!);
      // 電話の相手（call）は、明るい枠で割り込む
      return pair(_houses[room] ?? 'hers', seen(scene['call'] ?? scene['who']), eve: scene['time'] != 'day', phone: scene['call'] != null);
    case 'studio':
      return pair('studio', 'camera');
    case 'off' when scene['town'] != null:
      return _place('map', at: 1);
    case 'off':
      final snap = scene['snap'];
      return pair(_away[snap] ?? (snap == 'town' ? 'city_${scene['surface']}' : _venueArt(venue!, scene['surface'])), who == 'star' ? 'foe_allRound' : seen(who));
    case 'photo':
      final snap = '${scene['snap']}', by = seen(who.split('_').first);
      return with_(
          _venueArt(venue!, scene['surface']),
          switch (snap) {
            'rival' || 'meet' => const Figure('noa'),
            'bitter' => const Figure.hero('slump', mood: 'worry'),
            'win' || 'title' || 'champion' || 'slamWin' || 'through' => const Figure.hero('cup', mood: 'joy'),
            _ when by != null => Figure(by),
            _ => const Figure.hero('home', mood: 'warm'),
          });
    case 'talk' when painted(who):
      return with_(_rooms[scene['place']] ?? _venueArt(venue!, scene['surface']), Figure(who, key: ValueKey(who), mood: '${scene['mood']}'));
    case 'cheer':
      return with_(scene['home'] == true ? 'kitchen' : _venueArt(venue!, scene['surface']), Figure(who));
    case 'venue':
      // 字は下に来るので、客席とコートを上に寄せる
      return Align(alignment: Alignment.topCenter, child: FractionallySizedBox(heightFactor: .62, widthFactor: 1, child: _place(_venueArt(venue!, scene['surface']), at: .9)));
    case 'versus':
      // 子どもの相手の絵は無いので、12〜14歳は自分が立つ
      return with_(_venueArt(venue!, scene['surface']), scene['noa'] == true ? const Figure('noa') : kidLook ? const Figure.hero('home') : Figure(_foe(scene['foe'] as int, scene['style'])));
    case 'tv':
      return Stack(fit: StackFit.expand, children: [
        _place('kitchen', soft: true, eve: true),
        Align(
          alignment: const Alignment(0, -.45),
          child: FractionallySizedBox(
            widthFactor: .86,
            child: AspectRatio(
              aspectRatio: 1.5,
              child: DecoratedBox(
                decoration: const BoxDecoration(color: Color(0xff14181d), boxShadow: [BoxShadow(color: Color(0x99bfe4ff), blurRadius: 40)]),
                child: Padding(padding: const EdgeInsets.all(8), child: _place('city_${scene['surface']}')),
              ),
            ),
          ),
        ),
      ]);
    case 'ritual':
      return with_(_venueArt(venue!, scene['surface']), const Figure.hero('home', mood: 'warm'));
  }
  return null;
}

/// 2人の前に立つ子。[child] は 3D に渡していた [背, 女の子か]。絵は息子の5歳・8歳・11歳ごろの3つ。
Widget? _son(Object? child) {
  if (child is! List || child[1] == true) return null;
  final tall = child[0] as double;
  return Figure(tall < .72 ? 'son' : tall < .82 ? 'son1' : 'son2');
}

/// 話す2人。左に普段着の主人公、右に [other]。電話は、相手を明るい枠で割り込ませる。
/// テニスウェアで話す場所。
const sporty = {'court', 'locker', 'clinic'};

List<Widget> duo(String? other, {String mood = 'warm', bool near = false, bool phone = false, bool sport = false}) => [
      Figure(sport ? 'ten' : 'me', side: other == null ? .5 : -1),
      if (phone) const CustomPaint(painter: _Call()),
      if (other != null) Figure(other, key: ValueKey(other), mood: mood, near: near, side: 1),
    ];

/// 電話の相手が入る、斜めの枠。
class _Call extends CustomPainter {
  const _Call();

  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()..addPolygon([for (final (x, y) in const [(.44, .36), (.55, .29), (1.0, .26), (1.0, .8), (.5, .8), (.6, .56), (.42, .5)]) Offset(x * s.width, y * s.height)], true);
    canvas
      ..drawPath(p, Paint()..color = const Color(0xffbfe4ff))
      ..drawPath(p, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 5..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_Call old) => false;
}

/// 思い出の1枚。[place] は話した場所（`Place` の名前）、[who] は相手。
Widget memoryPic(String place, String who) {
  Widget one(String who, double x) => Align(
        alignment: Alignment(x, 1),
        child: FractionallySizedBox(heightFactor: .86, widthFactor: .62, child: Image.asset(artPath(_file(who).startsWith('p_') ? _file(who) : 'cut_${_file(who)}'), fit: BoxFit.cover, alignment: Alignment.topCenter, excludeFromSemantics: true)),
      );
  return ClipRect(child: Stack(fit: StackFit.expand, children: [_place(_rooms[place] ?? 'town', at: -.2), one('me', -1), if (painted(who)) one(who, 1)]));
}

/// 3D の表情の名前を、絵の表情に替える。
String _moodOf(String mood) => switch (mood) { 'shout' => 'joy', 'regret' => 'worry', 'smile' => 'warm', 'grit' => 'focus', _ => mood };

/// 主人公が立つ場面。後ろの場所と、手前の主人公。
List<Widget> heroAt(Map<String, Object> scene, Widget still) => kidLook && herTour
    ? [Backdrop(scene, still: still)]
    : [
        Backdrop({...scene, 'bare': true}, still: art('court')),
        Figure.hero(_poseOf(scene), mood: '${scene['mood']}'),
      ];

/// 3D の姿の名前を、絵の立ち姿に替える。自分が出る4大大会の前（`calm`）は、疲れても沈んでもいなければ目を閉じて集中する。
String _poseOf(Map<String, Object> scene) => switch (scene['pose']) {
      'fist' => 'cup',
      'tired' || 'slump' => 'slump',
      _ when scene['calm'] == true => 'calm',
      'carry' when scene['mood'] != 'smile' => 'good',
      _ => 'home',
    };

/// 全面の絵へ、ゆっくり寄っていく。
class Push extends StatelessWidget {
  const Push(this.child, {super.key, this.seconds = 14});
  final Widget child;
  final int seconds;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: TweenAnimationBuilder(
          tween: Tween(begin: 1.0, end: MediaQuery.disableAnimationsOf(context) ? 1.0 : 1.08),
          duration: Duration(seconds: seconds),
          curve: Curves.easeOut,
          builder: (_, t, child) => Transform.scale(scale: t, alignment: const Alignment(0, -.3), child: child),
          child: SizedBox.expand(child: child),
        ),
      );
}

/// 絵の人。息をして、まばたきをする。[near] で顔が近づく。
class Figure extends StatefulWidget {
  const Figure(this.who, {super.key, this.mood = 'warm', this.near = false, this.side = 0}) : hero = false;

  /// 主人公。[who] は立ち姿（[heroPoses] と slump）。
  const Figure.hero(this.who, {super.key, this.mood = 'focus'}) : hero = true, near = false, side = 0;
  final String who, mood;

  /// 2人で並ぶときの立つ側。左が -1、右が 1。
  final double side;
  final bool near, hero;

  @override
  State<Figure> createState() => _FigureState();
}

class _FigureState extends State<Figure> with SingleTickerProviderStateMixin {
  late final _life = AnimationController(vsync: this, duration: const Duration(seconds: 17));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _life.stop() : _life.repeat();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Widget _image(String name) => Image.asset(artPath(name), fit: name.startsWith('p_') ? BoxFit.fitWidth : BoxFit.fill, alignment: Alignment.topCenter, gaplessPlayback: true, excludeFromSemantics: true);

  @override
  Widget build(BuildContext context) {
    final name = widget.hero ? heroFile(widget.who) : _file(widget.who);
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        // 主人公は腰から上が、話す人は胸から上が、字の上に来る
        final Rect at;
        if (name == 'p_kid') {
          final wide = h * .6, tall = wide * 954 / 836; // 絵の大きさどおり。頭は上から2割の所
          at = Rect.fromLTWH((w - wide) / 2, h * .34 - tall * .2, wide, tall);
        } else if (widget.hero) {
          final tall = h * (widget.who == 'slump' ? 1.0 : 1.12), wide = tall * 756 / 1344;
          final head = switch (name) { 'home' => .315, 'w_home' => .2, _ => widget.who == 'slump' ? .09 : (_lids[name]?.center.dy ?? _calmEyes[name]!) - (herTour ? .107 : .09) };
          at = Rect.fromLTWH((w - wide) / 2, h * .34 - tall * head, wide, tall);
        } else {
          final side = name.startsWith('p_son') ? min(w * .6, h * .32) : widget.side == 0 ? min(w * 1.36, h * .64) : min(w * (name.startsWith('p_') ? .9 : .8), h * .5);
          // 顔を重ねる絵は胸までなので、並ぶときは少し大きく、上へ
          at = Rect.fromLTWH(w * (.5 + .24 * widget.side) - side / 2, h * .73 - side * (widget.side != 0 && !name.startsWith('p_') ? 1.22 : 1), side, side * (name.startsWith('p_') ? 1.3 : 1));
        }
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fromRect(
            rect: at,
            child: AnimatedScale(
              scale: widget.near ? 1.14 : 1,
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              alignment: const Alignment(-.08, -.16),
              child: AnimatedBuilder(
                animation: _life,
                builder: (_, child) => Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(1, 1 + .004 * (1 - cos(_life.value * 8 * pi)), 1),
                  child: child,
                ),
                child: _whole(name, at.size),
              ),
            ),
          ),
        ]);
      }),
    );
  }

  Widget _whole(String name, Size size) {
    final face = _faces[name] ?? _lids[name], mood = _moodOf(widget.mood);
    return Stack(fit: StackFit.expand, children: [
      _image(name.startsWith('p_') ? name : 'cut_$name'),
      if (widget.hero) ...kitOn(name),
      if (face != null)
        Positioned(
          left: face.left * size.width,
          top: face.top * size.height,
          width: face.width * size.width,
          height: face.height * size.height,
          child: Stack(fit: StackFit.expand, children: [
            if (_faces.containsKey(name)) AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: SizedBox.expand(key: ValueKey(mood), child: _image('cut_${name}_${_moods.contains(mood) ? mood : 'warm'}'))),
            AnimatedBuilder(
              animation: _life,
              builder: (_, child) => Opacity(opacity: const [.13, .37, .395, .71].any((t) => _life.value > t && _life.value < t + .008) ? 1 : 0, child: child),
              child: _image('cut_${name}_shut'),
            ),
          ]),
        ),
    ]);
  }
}
