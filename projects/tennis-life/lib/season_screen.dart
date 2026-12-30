import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'after_view.dart';
import 'calendar_view.dart';
import 'cast.dart';
import 'book_view.dart';
import 'game/data.dart';
import 'game/season.dart';
import 'house_view.dart';
import 'l10n.dart';
import 'lesson_view.dart';
import 'match_screen.dart';
import 'pass_view.dart';
import 'people_view.dart';
import 'radar.dart';
import 'stage.dart';
import 'talk_view.dart';
import 'ui.dart';
import 'zukan_view.dart';
import 'retire_view.dart';
import 'year_view.dart';

String _usd(int v) => '\$${'$v'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}';
String _rank(int r) => tr('$r位', 'No. $r');
String get _dot => tr('・', ' · ');

String _month(int m) => '${monthName(m)}';

/// 町や人にまつわるひとこと。左に水色の線。
Widget _ribbon(String text, {double size = 17, int back = 0x33071a2c}) => Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(12, 5, 10, 5),
      decoration: BoxDecoration(color: Color(back), border: const Border(left: BorderSide(color: Color(0xff8fe0ff), width: 4))),
      child: Text(text, style: bold(size, Colors.white).copyWith(height: 1.35)),
    );

Color _courtColor(Surface s) => switch (s) { Surface.hard => const Color(0xff0f4f78), Surface.clay => const Color(0xff7c351d), Surface.grass => const Color(0xff1f4d2b) };

const _note = TextStyle(fontSize: 14, color: subColor, height: 1.45);

/// 予定を決めるあいだにいる所。本拠地で練習を決めてから、大会へ向かう。
enum _Place { home, practice, events, house, calendar, book, town }

/// 1年を進める画面。始め・予定・大会・年の終わりを [Season] の状態で切り替える。
class SeasonScreen extends StatefulWidget {
  const SeasonScreen({super.key, this.saved, required this.save, this.hall = const [], this.saveHall, this.found = const {}, this.saveFound});
  final Season? saved;
  final void Function(Season?) save;
  final List<Legend> hall;
  final void Function(List<Legend>)? saveHall;
  final Set<String> found;
  final void Function(Set<String>)? saveFound;

  @override
  State<SeasonScreen> createState() => _SeasonScreenState();
}

class _SeasonScreenState extends State<SeasonScreen> {
  late Season? _s = widget.saved;

  /// 歴代の選手。最後の人が誰かに渡していれば、新しい人生はその続きになる（[_carry] で断れる）。
  late final _hall = [...widget.hall];
  bool _carry = true;
  Legend? get _heritage => _hall.lastOrNull?.kin == null ? null : _hall.last;
  Legend? get _elder => _carry ? _heritage : null;

  /// 図鑑。前の版からの続きの人生でも、いま持っているものから始まる。
  late final _found = {...widget.found, ...?widget.saved?.finds};
  void _find() {
    final n = _found.length;
    _found.addAll(_s?.finds ?? const {});
    if (_found.length > n) widget.saveFound?.call(_found);
  }

  /// 表紙。起動したときだけ出る。
  bool _cover = true;

  // 始める前に決めること
  int _step = 0;
  Nation _nation = Nation.japan;
  late Say _family = _nation.families.first, _given = _nation.boys.first;
  late final _familyBox = TextEditingController(text: '$_family'), _givenBox = TextEditingController(text: '$_given');
  Spark _spark = Spark.racket;
  Hand _hand = Hand.right;
  Coach _coach = Coach.mira;
  Goal _goal = Goal.top300;

  _Place _place = _Place.home;

  /// 試合の画面が前に出ている間は、後ろの3Dを渡しておく。
  bool _playing = false;

  /// 決めた練習と、選びかけの練習。
  Practice? _practice;
  Practice _looking = Practice.forehand;
  Effort _effort = Effort.normal;

  /// 自分で組み直した予定。null ならコーチの案。[_from] は、予定の画面から戻る所。
  List<Fair>? _custom;
  _Place _from = _Place.home;

  /// いまの回の予定。最後の1つが、自分で戦う大会。[main] を渡すと、それを軸にした予定。
  List<Fair> _picks(Season s, {Event? main}) {
    if (s.junior || s.finished) return const [];
    final mine = _custom, all = mine != null && (main == null || mine.lastOrNull?.event == main) ? mine : s.draft(s.slot, main: main, effort: _effort);
    // 休む回は、大会を1つだけ
    return (_place == _Place.practice ? _looking : _practice) == Practice.rest && all.isNotEmpty ? [all.last] : all;
  }

  /// 選べる大会。予定で別の大会を軸にしたら、それも並べる。
  List<Event> _choices(Season s) => switch (_custom?.lastOrNull?.event) { final e? when !s.stops.contains(e) => [e, ...s.stops], _ => s.stops };

  void _openEvents(Season s) {
    final all = _choices(s), mine = _custom, main = mine != null ? mine.lastOrNull?.event : s.junior ? all.first : s.advised(s.slot);
    // 予定を空にしたら、大会に出ない1枚から
    _poster = main != null ? all.indexOf(main) : mine != null ? all.length : 0;
    _posters.dispose();
    _posters = PageController(initialPage: _poster);
    _place = _Place.events;
  }

  void _openPlan(_Place from) => setState(() {
        _from = from;
        _place = _Place.calendar;
      });

  /// 見ている大会。最後の1枚は、出ずに仕事をする。
  int _poster = 0;
  PageController _posters = PageController();
  /// 大会を決めたあと、その週まで進む場面を見せるか。
  bool _passing = false;
  bool _withCoach = false, _withTrainer = false, _mine = false;

  /// 選びかけの、来年の目標。
  Aim? _aim;

  @override
  void dispose() {
    _posters.dispose();
    _familyBox.dispose();
    _givenBox.dispose();
    super.dispose();
  }

  void _do(VoidCallback change) {
    setState(change);
    widget.save(_s);
    _find();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final later = {...heroArt, ...placeArt};
    for (final n in artNames) {
      if (!later.contains(n)) precacheImage(AssetImage(artPath(n)), context);
    }
  }

  /// 主人公の姿は、性別と年ごろが変わったときに、その分だけ読む。
  String _warm = '';
  void _warmUp() {
    final now = heroFile('home');
    if (now == _warm || kidLook && herTour) return;
    _warm = now;
    for (final n in kidLook ? ['p_kid', 'kid_wall', ...kitNames('p_kid')] : heroNow) {
      precacheImage(AssetImage(artPath(n)), context);
    }
  }

  @override
  void initState() {
    super.initState();
    _follow();
    // 表紙を見ている間に、3D を読んでおく
    Stage.instance.warm();
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    dressAs(s?.me ?? Me(lefty: _step > 2 && _hand == Hand.left), s?.exactAge ?? 9, cover: _cover, elder: s == null ? _elder : s.elder, kit: s?.kit);
    _warmUp();
    if (_cover) return _coverView(s);
    if (s == null) return _startView();
    if (s.lesson case final l?) {
      return LessonView(l,
          key: ObjectKey(l),
          venue: homeOf(s.ground, s.month),
          drill: _drill(l.practice, l.ability),
          art: _practiceArt(l.practice, l.ability),
          noa: l.practice == Practice.prepare && s.noaAround || l.practice == Practice.sparring && s.open.contains(Who.noa),
          gains: s.gains,
          honed: s.honed,
          strip: !_passing,
          onDone: () => setState(() => s.lesson = null));
    }
    if (_passing && s.run != null) return PassView(s, onDone: () => setState(() => _passing = false));
    if (s.cards.isNotEmpty) return _cardView(s);
    if (s.fame.dub case final d?) return DubView(s, d, onDone: () => _do(() => s.fame.dub = null));
    if (s.rules.isNotEmpty) return _ruleView(s);
    if (s.tv case final slot?) return TvView(slot, fresh: s.bought.contains(Story.gift), onDone: () => _do(() => s.tv = null));
    if (s.finished) {
      if (s.choosing && s.toShow == 0 && s.talk == null) return HeartView(s, onChoose: (w) => _do(() => s.choose(w)));
      if (s.toShow > 0) {
        return PhotoView(s.album[s.album.length - s.toShow],
            key: ValueKey('photo${s.toShow}'), home: s.me.nation.home, way: s.way, count: '${4 - s.toShow} / 3', last: s.toShow == 1, onNext: () => _do(() => s.toShow--));
      }
      if (s.talk case final t?) return TalkView(s, key: ValueKey(t.id), onDone: (r) => _do(() => s.reply(r)));
      if (s.atFork) return _forkView(s);
      if (s.leavingHome) return _turnProView(s);
      if (s.junior) return _kidEndView(s);
      if (s.mustDecide) return DecideView(s, onChoose: (r) => _do(() => s.decide(r)));
      if (s.resting) return OffView(s, key: ValueKey('off${s.year}'), onDone: (o) => _do(() => s.spend(o)));
      if (s.sendoff == 1) return SendoffView(s, onDone: (m) => _do(() => s.endSendoff(m)));
      if (s.ending != null) {
        return RetireView(s, onNew: (l) {
          widget.saveHall?.call(_hall..add(l));
          _do(() {
            _s = null;
            _step = 0;
            _carry = true;
            _follow();
          });
        });
      }
      return s.aim == null ? _aimView(s) : _endView(s);
    }
    if (s.run != null) return _runView(s);
    if (s.story != null) return _storyView(s);
    if (s.talk case final t?) return TalkView(s, key: ValueKey(t.id), onDone: (r) => _do(() => s.reply(r)));
    if (s.letter != null) return LetterView(s, onDone: () => _do(s.readLetter));
    if (s.seeking) return _seekView(s);
    if (s.out > 0) return _outView(s);
    if (s.needsCare) return _careView(s);
    return switch (_place) { _Place.home => _homeView(s), _Place.practice => _practiceView(s), _Place.events => _eventView(s), _Place.calendar => CalendarView(s,
          practice: _practice,
          picks: _picks(s),
          onPick: (p) => setState(() => _custom = p),
          onBack: () => setState(() => _from == _Place.events ? _openEvents(s) : _place = _from)), _Place.house => HouseView(s, onBack: () => setState(() => _place = _Place.home), change: _do, usd: _usd), _Place.book => NotebookView(s, onBack: () => setState(() => _place = _Place.home)), _Place.town => TownView(s, onBack: () => setState(() => _place = _Place.home)) };
  }

  // ---- 表紙と、始める前 ----

  Widget _coverView(Season? s) => AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: deepColor,
          body: Stack(children: [
            Positioned.fill(child: art('cover')),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x33071a2c), Color(0x00071a2c), Color(0xd9071a2c)],
                    stops: [0, .6, 1],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: narrow(Padding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(tr('テニス\n人生', 'Tennis\nLife Story'),
                      style: bold(MediaQuery.sizeOf(context).height < 620 ? 42 : 58, Colors.white)
                          .copyWith(height: 1.12, shadows: const [Shadow(color: Color(0x990b2239), blurRadius: 14, offset: Offset(0, 2))])),
                  const SizedBox(height: 8),
                  Text(s == null ? tr('16歳の春から、最後の1球まで。', 'From the spring you turn 16 to your very last ball.') : s.junior ? tr('${s.atFork ? 16 : s.age}歳。まだ、誰も名前を知らない。', 'Age ${s.atFork ? 16 : s.age}. Nobody knows your name yet.') : tr('${s.age}歳、プロ${s.year + 1}年目。', 'Age ${s.age}. Year ${s.year + 1} as a pro.'),
                      style: bold(16, Colors.white).copyWith(shadows: const [Shadow(color: Color(0xcc0b2239), blurRadius: 10)])),
                  const Spacer(),
                  if (s != null) ...[
                    NextButton(
                        s.finished
                            ? tr('続きから　1年の終わり', 'Continue: end of the year')
                            : tr('続きから　${_month(s.month)}・${_place0(s)}', 'Continue: ${_month(s.month)}, ${_place0(s)}'),
                        () => setState(() => _cover = false)),
                    SideButton(tr('新しい人生を始める', 'Start a new life'), _askRestart, color: Colors.white),
                  ] else
                    NextButton(tr('新しい人生を始める', 'Start a new life'), () => setState(() => _cover = false)),
                  if (_hall.isNotEmpty) SideButton(tr('殿堂', 'Hall of fame'), () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => HallView(_hall))), color: Colors.white),
                  if (_found.isNotEmpty) SideButton(tr('図鑑　${_found.length} / ${ZukanView.total}', 'Collection: ${_found.length} / ${ZukanView.total}'), () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ZukanView(_found))), color: Colors.white),
                ]),
              )),
            ),
          ]),
        ),
      );

  Future<void> _askRestart() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('新しく始めますか？', 'Start over?'), style: bold(20)),
        content: Text(tr('これまでの人生は消えます。', 'Your life so far will be erased.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('やめる', 'Cancel'), style: bold(16))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('新しく始める', 'Start over'), style: bold(16, redColor))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    _do(() {
      _s = null;
      _cover = false;
      _follow();
    });
  }

  /// どの順位か。17歳までは国内のジュニア、アカデミーでは世界のジュニア。
  Say _ladder(Season s) => !s.junior
      ? const Say('世界', 'World')
      : s.way == Way.academy
          ? const Say('世界ジュニア', 'World Junior')
          : const Say('国内ジュニア', 'National Junior');
  String _place0(Season s) => s.junior ? '${_ladder(s)} ${_rank(s.rank)}' : tr('世界${_rank(s.rank)}', _rank(s.rank));

  /// 次の人生。自分の子なら、名字と国を引き継ぐ。
  void _follow() {
    final e = _elder;
    if (e == null) return;
    if (e.kin == Kin.child) {
      _nation = e.me.nation;
    }
    _suggest();
    if (e.kin == Kin.pupil || e.me.given.ja.isEmpty) return;
    _family = e.me.family;
    _familyBox.text = '$_family';
    if (e.kid case final k? when !k.girl) _givenBox.text = '${_given = k.name}';
  }

  /// 国と性別に合う名前の候補を、1つ入れる。
  void _suggest() {
    final n = Random();
    T one<T>(List<T> v) => v[n.nextInt(v.length)];
    _family = one(_nation.families);
    _given = one(_nation.boys);
    _familyBox.text = '$_family';
    _givenBox.text = '$_given';
  }

  /// 候補のままなら日英の両方を、書きかえたら書いたとおりに使う。
  static Say _typed(TextEditingController box, Say was) => switch (box.text.trim()) { '' => was, final t when t == '$was' => was, final t => Say(t, t) };

  Widget _startView() => switch (_step) {
        0 => page(
            key: const ValueKey('who'),
            bottom: [
              NextButton(tr('幼い頃へ', 'Back to where it began'), () => setState(() {
                    _family = _typed(_familyBox, _family);
                    _given = _typed(_givenBox, _given);
                    _step = 1;
                  })),
            ],
            children: [
              Text(tr('あなたのこと', 'About you'), style: bold(28)),
              const SizedBox(height: 14),
              if (_heritage case final e?) ...[
                Row(children: [
                  for (final on in const [true, false])
                    Expanded(
                      child: _pick(on ? (e.kin == Kin.child ? tr('${e.name}の子', 'Child of ${e.name}') : tr('${e.name}の教え子', 'Student of ${e.name}')) : tr('別の人', 'Someone new'),
                          on: on == _carry, onTap: () => setState(() {
                                _carry = on;
                                on ? _follow() : _suggest();
                              })),
                    ),
                ]),
                Text(
                    _carry
                        ? [
                            tr('「${e.shot.label}」を受け継ぐ。', 'You inherit: ${e.shot.label}.'),
                            if (e.after != After.away) tr('「${e.gift.label}」が伸びやすい。', 'Quick to grow: ${e.gift.label}.'),
                            '${e.after.help}${tr('。', '.')}',
                          ].join(english ? ' ' : '')
                        : tr('何も受け継がない。ここから、新しい物語が始まる。', 'You inherit nothing. A brand-new story.'),
                    style: _note),
                const SizedBox(height: 14),
              ],
              Text(tr('生まれた国', 'Where you were born'), style: bold(18)),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, box) => Wrap(children: [
                  for (final n in Nation.values)
                    SizedBox(
                      width: box.maxWidth / (box.maxWidth > 480 ? 5 : 2) - .01,
                      child: _pick('${n.label}', on: n == _nation, onTap: () => setState(() {
                            _nation = n;
                            _suggest();
                          })),
                    ),
                ]),
              ),
              Text(
                  tr('育った町は${_nation == Nation.japan ? '砂入りの人工芝（球の弾みは土に近い）' : _nation.home.label}。遠い大会の費用は${_nation.trip > 1 ? '高め' : _nation.trip < 1 ? '安め' : 'ふつう'}。',
                      'Your town plays on ${_nation == Nation.japan ? 'sand-filled turf, which bounces like clay' : '${_nation.home.label.en.toLowerCase()}s'}. Far trips cost ${_nation.trip > 1 ? 'more' : _nation.trip < 1 ? 'less' : 'the usual'}.'),
                  style: _note),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: Text(tr('名前', 'Your name'), style: bold(18))),
                TextButton(onPressed: () => setState(_suggest), child: Text(tr('ほかの候補', 'Suggest another'), style: bold(15, blueColor))),
              ]),
              Row(children: [
                for (final (box, label) in _nation.familyFirst && !english
                    ? [(_familyBox, tr('名字', 'Last name')), (_givenBox, tr('名前', 'First name'))]
                    : [(_givenBox, tr('名前', 'First name')), (_familyBox, tr('名字', 'Last name'))])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: TextField(
                        controller: box,
                        maxLength: 12,
                        style: bold(20),
                        decoration: InputDecoration(labelText: label, counterText: '', filled: true, fillColor: Colors.white, border: const OutlineInputBorder()),
                      ),
                    ),
                  ),
              ]),
            ],
          ),
        1 => _childhood(1, tr('いちばん古い、テニスの記憶。', 'Your earliest memory of tennis.'), 'stand', [
            for (final v in Spark.values) (v == Spark.racket && _elder != null ? tr('押し入れで、{elder}の古いラケットを見つけた', 'You found {elder}\'s old racket in the closet') : '${v.label}', () => _spark = v),
          ]),
        2 => _childhood(2, _elder != null && _elder!.after != After.away ? tr('{elder}が、小さなラケットを差し出した。\n手を出したのは、どちらだった？', '{elder} held out a small racket.\nWhich hand did you reach with?') : tr('町のクラブで、グスト先生が小さなラケットを差し出した。\n手を出したのは、どちらだった？', 'At the town club, old Coach Gust held out a small racket.\nWhich hand did you reach with?'), 'carry', [
            for (final v in Hand.values) ('${v.label}', () => _hand = v),
          ]),
        _ => _childhood(3, tr('いろいろな町で打った。\n足がいちばん喜んだのは、どんなコート？', 'You played in many towns.\nWhich court made your feet happiest?'), 'fist', [
            for (final v in Surface.values) ('${groundOf(v)}', () => _born(v)),
          ]),
      };

  /// 幼い頃の短い場面。選ぶと、すぐ次へ進む。
  Widget _childhood(int step, String text, String pose, List<(String, VoidCallback)> choices) => poster(
        key: ValueKey('child$step'),
        back: [
          Backdrop({'kind': 'home', 'surface': _nation.home.name, 'venue': homeOf(0, const [4, 7, 10][step - 1]), 'pose': pose, 'mood': 'smile'}, still: art('line')),
          shade(.2),
          sink(deepColor, .4, .78),
        ],
        top: Row(children: [
          RoundBack(() => setState(() => _step--)),
          const SizedBox(width: 12),
          Flexible(child: Text(tr('幼い頃　$step / 3', 'Childhood  $step / 3'), style: bold(15, Colors.white).copyWith(shadows: inkShadow))),
        ]),
        bottom: [
          Text(text, style: bold(21, Colors.white).copyWith(height: 1.5, shadows: inkShadow)),
          const SizedBox(height: 12),
          for (final (label, set) in choices)
            Pressable(
              onTap: () => _do(() {
                set();
                _step = step == 3 ? 0 : step + 1;
              }),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                alignment: Alignment.centerLeft,
                child: Text(label, style: bold(17)),
              ),
            ),
        ],
      );

  void _born(Surface likes) {
    final n = Random();
    _s = Season.teen(
      Me(
        family: _family,
        given: _given,
        nation: _nation,
        lefty: _hand == Hand.left,
        likes: likes,
        tall: 174 + n.nextInt(19),
        spurt: 12.5 + n.nextDouble() * 1.8,
      ),
      childOf(_spark, _hand, likes),
      elder: _elder,
    );
  }

  Widget _pick(String label, {required bool on, required VoidCallback onTap}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Pressable(
          selected: on,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Text(label, textAlign: TextAlign.center, style: bold(16)),
          ),
        ),
      );

  // ---- 14歳の終わりから、プロへ ----

  Ritual _ritual = Ritual.bounce;

  /// 15歳の分かれ道で、見ているほう。
  Way _way = Way.school;

  /// 15歳の分かれ道。選んだほうの景色が、後ろに広がる。
  Widget _forkView(Season s) {
    final school = _way == Way.school, open = school || s.canAcademy;
    return poster(
      key: ValueKey('fork$_way'),
      back: [
        Backdrop({'kind': 'home', 'surface': (school ? s.me.nation.home : Surface.hard).name, 'venue': homeOf(school ? 4 : 5, 4), 'pose': 'stand', 'mood': 'focus'}, still: art(school ? 'line' : 'indoor')),
        shade(.3),
        sink(deepColor, .34, .66),
      ],
      top: SizedBox(width: double.infinity, child: Text(tr('16歳の春', 'The spring you turn 16'), style: bold(14, Colors.white).copyWith(shadows: inkShadow))),
      bottom: [
        Text(school ? tr('この町に残る', 'Stay in this town') : tr('海の向こうへ行く', 'Go across the sea'), style: bold(31, Colors.white).copyWith(height: 1.2)),
        const SizedBox(height: 8),
        for (final t in school
            ? [
                tr('高校の小さなチーム。3人で、夏の全国をめざす', 'A tiny high school team. Three of you, chasing the summer nationals'),
                tr('粘る心・スタミナ・足が育つ', 'Builds heart, stamina and footwork'),
                tr('学校の成績が落ちると、大会を休む', 'If your grades slip, you miss events'),
              ]
            : [
                tr('世界から80人が集まる、4つのコート。目標は第1コート', 'Eighty kids from around the world, four courts. The goal is Court One'),
                tr('サーブ・フォア・バック・リターンが育つ', 'Builds serve, forehand, backhand and return'),
                tr('家が遠く、気持ちが沈む日がある', 'Home is far away, and some days are heavy'),
              ])
          _ribbon(t, size: 16),
        const SizedBox(height: 4),
        Text(
            school
                ? tr('ノアは、一人でアカデミーへ行く。', 'Noa will go to the academy alone.')
                : s.elder?.after == After.academy
                    ? tr('{elder}のアカデミー。名札は、もう用意されている。', '{elder}\'s academy. Your name tag is already waiting.')
                : s.canScholar
                    ? tr('国内${_rank(s.rank)}。奨学金がもらえる。', 'National ${_rank(s.rank)}. You have earned a scholarship.')
                    : open
                        ? tr('奨学金には届かなかった。母が、黙って通帳を机に置いた。', 'You missed the scholarship. Without a word, Mom put her savings book on the table.')
                        : tr('今は行けない。国内${_rank(Season.scholarRank)}以内か、学校の良い成績がいる。', 'Not possible now. You need national ${_rank(Season.scholarRank)} or better, or good grades at school.'),
            style: bold(15, Colors.white).copyWith(height: 1.5)),
        const SizedBox(height: 12),
        NextButton(
            school ? tr('この町で強くなる', 'Get stronger here') : tr('アカデミーへ行く', 'Go to the academy'),
            open
                ? () => _do(() {
                      s.take(_way);
                      _place = _Place.home;
                      _practice = null;
                    })
                : null),
        SideButton(school ? tr('もう1つの道を見る：海外のアカデミー', 'See the other path: an academy abroad') : tr('もう1つの道を見る：町の高校', 'See the other path: high school at home'),
            () => setState(() => _way = school ? Way.academy : Way.school), color: Colors.white),
      ],
    );
  }

  Widget _turnProView(Season s) => switch (_step) {
        0 => page(
            key: const ValueKey('years'),
            banner: Scenery('line', title: s.way == Way.academy ? tr('名札を外した日', 'The day the tag came down') : tr('最後の鍵当番', 'Locking up, one last time'), tall: true),
            bottom: [NextButton(tr('18歳へ', 'On to age 18'), () => setState(() => _step = 1))],
            children: [
              Text(
                  s.way == Way.academy
                      ? tr('空港のロビーで、名札をかばんの底にしまった。\n\n2年ぶりの町は、思っていたより小さかった。母は、思っていたよりよくしゃべった。\n\n次に出発するときは、もう生徒ではない。',
                          'In the airport you put the tag at the very bottom of your bag.\n\nAfter two years, the town was smaller than you remembered. Mom talked more than you remembered.\n\nThe next time you leave, you won\'t be a student.')
                      : tr('コートの鍵を、後輩の手にのせた。まだ、少し温かかった。\n\n3人で撮った写真は、部室の壁のいちばん端に貼った。となりは、来年のために空けてある。\n\n次に打つ相手は、名前も知らない大人たちだ。',
                          'You put the key to the court in a younger kid\'s hand. It was still a little warm.\n\nThe photo of the three of you went up at the very end of the wall. The space beside it is for next year.\n\nThe next people you play will be grown-ups you have never met.'),
                  style: const TextStyle(fontSize: 17, height: 1.8)),
              const SizedBox(height: 14),
              _line(tr('背', 'Height'), '${s.me.tall}cm'),
              _line(tr('${_ladder(s).ja}の順位', '${_ladder(s).en} ranking'), _rank(s.rank)),
              _line(tr('17歳までの勝敗', 'Record through 17'), tr('${s.wins}勝 ${s.losses}敗', '${s.wins}-${s.losses}')),
              _line(tr('ノアとの通算', 'All-time against Noa'), tr('${s.rivalWins}勝 ${s.rivalLosses}敗', '${s.rivalWins}-${s.rivalLosses}')),
              _line(tr('いまの型', 'Your style'), '${s.style.label}'),
            ],
          ),
        1 => page(
            key: const ValueKey('coach'),
            bottom: [
              NextButton(
                  _coach == Coach.alone
                      ? tr('一人で始める', 'Start on your own')
                      : tr('${_coach.label.ja.split('・').first}と契約する', 'Sign ${_coach.label.en.split(' ').first}'),
                  () => setState(() => _step = 2)),
              _back(0),
            ],
            children: [
              Text(tr('誰と戦うか', 'Who\'s in your corner?'), style: bold(28)),
              Text(tr('1年契約。給料は大会のたびにかかる。残高 ${_usd(6000)}', 'A one-year deal, paid at every stop. You have ${_usd(6000)}.'), style: _note),
              const SizedBox(height: 14),
              for (final c in s.partners) _coachTile(c),
            ],
          ),
        2 => poster(
            key: const ValueKey('ritual'),
            back: [
              Backdrop(ritualScene(_ritual, s.me.nation.home, 0, 4), still: art('line')),
              shade(.2),
              sink(deepColor, .46, .8),
            ],
            top: Row(children: [
              RoundBack(() => setState(() => _step = 1)),
              const SizedBox(width: 12),
              Flexible(child: Text(tr('サーブの前のしぐさ', 'Before every serve'), style: bold(17, Colors.white).copyWith(shadows: inkShadow))),
            ]),
            bottom: [
              Text(tr('サーブの前に、必ずやること。\n一生、変わらない。', 'The one thing you do before every serve.\nIt\'ll stay with you for life.'), style: bold(18, Colors.white).copyWith(height: 1.5)),
              const SizedBox(height: 10),
              for (final r in Ritual.values) Tile(title: '${r.label}', note: '${r.note}', selected: r == _ritual, onTap: () => setState(() => _ritual = r)),
              NextButton(tr('これにする', 'This is mine'), () => setState(() => _step = 3)),
            ],
          ),
        _ => page(
            key: const ValueKey('goal'),
            banner: Scenery('win',
                title: tr('今年の目標', 'Your goal this year'), sub: tr('難しいほど、達成したときの強化費が多い。', 'The harder it is, the bigger the grant.')),
            bottom: [
              NextButton(tr('プロになる', 'Turn pro'), () => _do(() {
                    s.turnPro(_coach, _goal);
                    s.ritual = _ritual;
                    _step = 0;
                  })),
              _back(2),
            ],
            children: [
              for (final g in Goal.values)
                Tile(
                  title: '${g.label}',
                  note: tr('達成したときの強化費', 'Grant if you make it'),
                  trailing: Text(_usd(g.reward), style: digits(25)),
                  selected: g == _goal,
                  onTap: () => setState(() => _goal = g),
                ),
            ],
          ),
      };

  /// 12〜16歳の終わり。
  Widget _kidEndView(Season s) => page(
        key: const ValueKey('kidEnd'),
        banner: Scenery('line',
            title: tr('${s.age}歳の1年が終わった', 'Your year at ${s.age} is over'),
            sub: s.way != null
                ? s.way == Way.school ? tr('部室の壁に、今年の写真が1枚ふえた。', 'One more photo on the locker room wall.') : tr('名札は、第${s.court}コートの列にある。', 'Your name tag hangs in the Court ${s.court} row.')
                : s.trophies.isEmpty ? tr('棚はまだ空っぽ。母が、場所だけ空けてくれた。', 'The shelf is still empty. Mom has cleared a space for it.') : tr('冷蔵庫の上で、カップが光っている。', 'A cup shines on top of the fridge.'),
            tall: true),
        bottom: [NextButton(tr('${s.age + 1}歳の1年へ', 'On to age ${s.age + 1}'), () => _do(() {
                s.nextYear();
                _place = _Place.home;
                _practice = null;
              }))],
        children: [
          Text(tr('${_ladder(s).ja}の順位', '${_ladder(s).en} ranking'), style: bold(16)),
          Text(_rank(s.rank), style: digits(56, blueColor)),
          const SizedBox(height: 8),
          _line(tr('背', 'Height'), '${s.height.round()}cm'),
          _line(tr('勝敗', 'Record'), tr('${s.wins - s.since[0]}勝 ${s.losses - s.since[1]}敗', '${s.wins - s.since[0]}-${s.losses - s.since[1]}')),
          _line(tr('ノアとの通算', 'All-time against Noa'), tr('${s.rivalWins}勝 ${s.rivalLosses}敗', '${s.rivalWins}-${s.rivalLosses}')),
          for (final t in s.trophies)
            Row(children: [const Icon(Icons.emoji_events, color: Color(0xffc79a1e)), const SizedBox(width: 8), Expanded(child: Text('$t', style: bold(16)))]),
          const SizedBox(height: 18),
          ..._timeline(s),
        ],
      );

  List<Widget> _timeline(Season s) => [
        Text(tr('今年の年表', 'Your story this year'), style: bold(18)),
        for (final (at, t) in s.timeline.where((t) => yearOf(t.$1) == s.year))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: english ? 84 : 76, child: Text(_month(s.months[at % calendar.length].$1), style: bold(14, blueColor))),
              Expanded(child: Text('$t')),
            ]),
          ),
      ];

  /// 年末。来年の目標と、組む人を決める。
  Widget _aimView(Season s) {
    final next = s.partners;
    if (_aim == null) {
      _aim = Aim.wall;
      _coach = s.coach;
    }
    return page(
      key: const ValueKey('aim'),
      bottom: [
        NextButton(tr('これで来年へ', 'Set for next year'), () => _do(() {
              s.settle(_aim!, _coach);
              _aim = null;
            })),
      ],
      children: [
        Text(tr('来年のこと', 'Next year'), style: bold(28)),
        Text(tr('${s.age + 1}歳。世界${_rank(s.rank)}から始まる。残高 ${_usd(s.money)}', 'Age ${s.age + 1}, starting at ${_rank(s.rank)}. You have ${_usd(s.money)}.'), style: _note),
        const SizedBox(height: 14),
        Text(tr('何を目指すか', 'What are you aiming for?'), style: bold(18)),
        const SizedBox(height: 8),
        for (final a in Aim.values) Tile(title: '${a.label}', note: '${a.note}', selected: a == _aim, onTap: () => setState(() => _aim = a)),
        const SizedBox(height: 14),
        Text(tr('誰と組むか', 'Who will be your coach?'), style: bold(18)),
        const SizedBox(height: 8),
        for (final c in next) _coachTile(c),
      ],
    );
  }

  /// コーチと別れたあと、次の人を選ぶ。
  Widget _seekView(Season s) {
    final next = s.partners;
    if (!next.contains(_coach)) _coach = next.first;
    return page(
      key: const ValueKey('seek'),
      bottom: [
        NextButton(
            _coach == Coach.alone
                ? tr('しばらく一人で回る', 'Go it alone for now')
                : tr('${_coach.label.ja.split('・').first}と契約する', 'Sign ${_coach.label.en.split(' ').first}'),
            () => _do(() => s.hire(_coach))),
      ],
      children: [
        Text(tr('次に、誰と戦うか', 'Who comes next?'), style: bold(28)),
        Text(tr('残高 ${_usd(s.money)}。別れたコーチは、もう戻らない。', 'You have ${_usd(s.money)}. A coach who left won\'t return.'), style: _note),
        const SizedBox(height: 14),
        for (final c in next) _coachTile(c),
      ],
    );
  }

  /// 本拠地で読めること。1つずつ出し、押すと次へ。起きたこと → 人のひとこと → 季節 → 約束の順。
  List<InlineSpan> _says(Season s) {
    final w = wordToday(s), news = _newsLines(s);
    TextSpan line(String t, [String? who]) => TextSpan(text: who == null ? null : '$who  ', style: bold(14, const Color(0xff8fe0ff)), children: [TextSpan(text: t, style: bold(15, Colors.white))]);
    final now = [
      if (s.grounded > 0) tr('次の大会はお休み。成績を取り戻す', 'No tournament this time. Bring your grades back'),
      if (s.deal case final d?) tr('契約：あと${d.until - s.now}回のうちに${d.target}位', 'Sponsor: No. ${d.target} within ${d.until - s.now} stops'),
    ];
    final rest = [
      if (s.farewell) tr('最後の1年', 'Your final year'),
      if (!s.junior) '${tr('目標：', 'Goal: ')}${s.goalLabel}${s.goalMet ? tr('（達成）', ' (done)') : ''}',
      if (s.defending > 0) tr('この回で消える、去年の点：${s.defending}', 'Last year\'s points dropping off: ${s.defending}'),
    ];
    return [
      if (news.isNotEmpty) line(news.join('\n')),
      if (now.isNotEmpty) line(now.join('\n')),
      line(w.who == Who.noa ? rivalVoice('${w.say}') : s.voice(w.who, w.say), '${s.nameOf(w.who)}'),
      // 季節の変わり目だけ
      if (s.newPhase) line('${Phase.of(s.month).note}'),
      if (rest.isNotEmpty) line(rest.join('\n')),
    ];
  }

  Widget _coachTile(Coach c) {
    final color = switch (c) {
      Coach.mira => const Color(0xff3c7a54),
      Coach.dante => const Color(0xffb45a20),
      Coach.yuna => const Color(0xff2f6390),
      Coach.elder => const Color(0xff4d3f73),
      Coach.alone => const Color(0xff4a4038),
    };
    return Pressable(
      color: color,
      selected: c == _coach,
      onTap: () => setState(() => _coach = c),
      child: Stack(children: [
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: 150,
          child: fadeLeft(c == Coach.alone || c == Coach.elder ? art(stageArt, alignment: const Alignment(0, .55)) : art(c.name, alignment: Alignment.topCenter)),
        ),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 134),
          padding: const EdgeInsets.fromLTRB(16, 14, 138, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${c.label}', style: bold(20, Colors.white)),
            const SizedBox(height: 4),
            Text('${c.note}', style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4)),
            const SizedBox(height: 8),
            c.salary == 0
                ? Text(tr('給料なし', 'No salary'), style: bold(16, Colors.white))
                : Text(tr('1回 ${_usd(c.salary)}', '${_usd(c.salary)} per stop'), style: digits(22, Colors.white)),
          ]),
        ),
      ]),
    );
  }

  Widget _back(int step) => SideButton(tr('戻る', 'Back'), () => setState(() => _step = step));

  // ---- 共通 ----

  /// 絵のある画面の、いちばん上の1行。
  String _status(Season s) => [
        tr('${s.age}歳${_month(s.month)}', 'Age ${s.age}, ${_month(s.month)}'),
        _place0(s),
        if (!s.junior) _usd(s.money),
        '${tr('体', 'Body')} ${s.load.label}',
      ].join('   ');

  String _talent(Season s, Ability a) => s.talentKnown(a) ? '${s.talents[a.index].label}' : tr('？', '?');

  String _form(Season s) => s.form >= .8
      ? tr('好調', 'Hot')
      : s.form <= -.8
          ? tr('不調', 'Cold')
          : tr('ふつう', 'Steady');

  Widget _box(List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: const Color(0xffdce8f2), borderRadius: BorderRadius.circular(3)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _line(String a, String b) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
        child: Row(children: [Expanded(child: Text(a)), const SizedBox(width: 8), Expanded(child: Text(b, textAlign: TextAlign.right, style: digits(21)))]),
      );

  /// 前の回のあとに起きたこと。何も無ければ何も出さない。
  List<String> _newsLines(Season s) => [
        for (final n in s.news) '$n',
        if (s.changedTo case final t?)
          tr('型が「${t.label}」に変わった。決め技は「${Shot.specialOf(t).label}」。',
              'Your style is now ${t.label}. Signature shot: ${Shot.specialOf(t).label}.'),
      ];

  List<Widget> _news(Season s) => switch (_newsLines(s)) {
        [] => const [],
        final lines => [
            _box([for (final l in lines) Text(l, style: bold(14, blueColor))]),
          ],
      };

  // ---- 起きたときだけの画面 ----

  /// 「初めて」の場面。新聞の見出しは、このときだけ出る。
  /// ツアーの決まり。初めて関わったときに1度だけ。
  Widget _ruleView(Season s) {
    final r = s.rules.first;
    return page(
      key: ValueKey('rule${r.name}'),
      banner: Scenery('indoor', title: '${r.title}', sub: tr('ツアーの決まり', 'How the tour works'), tall: true),
      bottom: [NextButton(tr('わかった', 'Got it'), () => _do(() => s.rules.removeAt(0)))],
      children: [Text('${r.text}', style: const TextStyle(fontSize: 18, height: 1.8))],
    );
  }

  Widget _cardView(Season s) {
    final c = s.cards.first;
    final first = First.values.firstWhere((f) => f.title.ja == c.title.ja, orElse: () => First.win);
    return page(
      key: ValueKey('card${s.timeline.length}${s.cards.length}'),
      banner: Scenery(
        switch (first) {
          First.win || First.debut => 'serve',
          First.summer || First.crew => 'win',
          First.center => 'fist',
          First.champion || First.slamWin || First.cup => 'win',
          First.beyond => 'win',
          First.rival || First.meet || First.lastRival => 'rival',
          First.tour || First.nation => 'indoor',
          First.slam || First.slamJr => stageArt,
          First.comeback => 'reach',
          First.journey => 'run',
        },
        tall: true,
        alignment: switch (first) { First.slam => const Alignment(0, .4), First.rival => const Alignment(0, -.6), _ => Alignment.center },
        title: '${c.title}',
      ),
      bottom: [NextButton(tr('年表に刻む', 'Add it to your story'), () => _do(() => s.cards.removeAt(0)))],
      children: [
        Text('${c.text}', style: const TextStyle(fontSize: 18, height: 1.8)),
        const SizedBox(height: 26),
        Transform.rotate(
          angle: -.026,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 6),
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            decoration: const BoxDecoration(
                color: Color(0xfffffdf6), boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 4, child: ColoredBox(color: inkColor)),
              const SizedBox(height: 2),
              const SizedBox(height: 1, child: ColoredBox(color: inkColor)),
              const SizedBox(height: 10),
              Text(tr('翌日の新聞', 'The next morning'), style: _note),
              Text('${c.headline}', style: bold(23)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _storyView(Season s) {
    final t = s.story!;
    return page(
      key: ValueKey('story${s.slot}'),
      banner: Scenery(switch (t) { Story.sponsor => 'deal', Story.wall => 'slump', Story.club => 'line', Story.kids => 'practice', Story.own => 'home', _ => 'phone' }, alignment: t == Story.wall ? const Alignment(0, -.7) : Alignment.center, title: '${t.title}', status: _status(s), tall: true),
      bottom: [
        NextButton('${t.yes}', () => _do(() => s.answer(true))),
        SideButton('${t.no}', () => _do(() => s.answer(false))),
      ],
      children: [
        ..._news(s),
        Text('${t.text}', style: const TextStyle(fontSize: 17, height: 1.75)),
        if (t == Story.wall && s.stuck != null) Text(tr('噛み合わなかった練習：${s.stuck!.label}', 'The practice: ${s.stuck!.label}'), style: bold(16, blueColor)),
        if (t.cost > 0) ...[
          const SizedBox(height: 14),
          _line(tr('かかるお金', 'Cost'), _usd(t.cost)),
          _line(tr('払ったあとの残高', 'Balance after'), _usd(s.money - t.cost)),
          const SizedBox(height: 8),
          Text(tr('強さは変わらない。見える景色が変わる。', 'It won\'t make you stronger. It changes what you see every day.'), style: _note),
        ],
        if (t == Story.familyMoney) Text(tr('仕送り：${_usd(s.familyHelp)}', 'They can send ${_usd(s.familyHelp)}'), style: bold(18, blueColor)),
        if (t == Story.sponsor) ...[
          const SizedBox(height: 12),
          Text(tr('目標：4回のうちに世界${(s.rank * .85).round()}位', 'Target: No. ${(s.rank * .85).round()} within 4 stops'), style: bold(18, redColor)),
        ],
      ],
    );
  }

  /// 体を見てくれる人。12〜14歳は、クラブのグスト。
  static String _healer(Season s) => s.junior ? '${s.nameOf(Who.coach)}' : tr('トレーナー', 'The trainer');

  Widget _outView(Season s) => page(
        key: ValueKey('out${s.slot}${s.out}'),
        banner: Scenery('trainer',
            title: s.out > 1 || s.comingBack ? tr('長い離脱', 'A long time out') : tr('けがで離脱', 'Out injured'),
            sub: tr('あと${s.out}回休む', '${s.out} more ${s.out == 1 ? 'stop' : 'stops'} to miss'),
            status: _status(s),
            tall: true),
        bottom: [NextButton(tr('休んで治す', 'Rest and recover'), () => _do(() => s.plan(Practice.rest, null)))],
        children: [
          ..._news(s),
          Text(
              tr('${s.pain!.label}を痛めている。${_healer(s)}は首を振った。「今は、治すことだけ考えよう」。',
                  'Your ${s.pain!.label} is hurt. ${_healer(s)} shakes their head. "Right now, think only about healing."'),
              style: const TextStyle(fontSize: 17, height: 1.75)),
          if (s.comingBack) ...[
            const SizedBox(height: 12),
            _box([
              Text(tr('復帰したあとの4大会は、けがの前の順位（${s.protectedRank}位）で出られる。',
                  'For four events after you return, you can enter with your old ranking (No. ${s.protectedRank}).')),
            ]),
          ],
        ],
      );

  Widget _careView(Season s) => page(
        key: ValueKey('care${s.slot}'),
        banner: Scenery('trainer', title: tr('${s.pain!.label}に違和感', 'Something in your ${s.pain!.label}'), status: _status(s), tall: true),
        children: [
          ..._news(s),
          Text(
              s.painCount > 0
                  ? tr('${_healer(s)}が眉をひそめた。「前にも言ったよ。このままだと、大きなけがになる」。',
                      '${_healer(s)} frowns. "I warned you before. Keep this up and it will be serious."')
                  : tr('${_healer(s)}が押すと、鈍い痛みが走る。「今なら軽い。どうする？」',
                      '${_healer(s)} presses, and a dull pain answers. "It\'s still minor. What do you want to do?"'),
              style: const TextStyle(fontSize: 17, height: 1.75)),
          const SizedBox(height: 14),
          for (final c in Care.values)
            Tile(
              title: '${c.label}',
              note: c == Care.guard
                  ? tr('${s.pain!.weakened.map((a) => a.label).join('と')}が下がる。悪化はしにくい',
                      'Weaker ${s.pain!.weakened.map((a) => a.label.en.toLowerCase()).join(' and ')}, lower risk')
                  : '${c.note}',
              trailing: const Icon(Icons.chevron_right, color: subColor),
              onTap: () => _do(() => s.decideCare(c)),
            ),
        ],
      );

  // ---- 本拠地 ----

  /// 主人公の立ち姿と顔。直前の大会・疲れ・調子で変わる。
  Map<String, Object> _homeScene(Season s) {
    final (pose, mood) = s.champion
        ? ('fist', 'joy')
        : s.fatigue > Season.freshLine
            ? ('tired', 'grit')
            : s.form <= -.8
                ? ('slump', 'regret')
                : s.form >= .8
                    ? ('carry', 'joy')
                    : ('stand', s.gains.isEmpty ? 'focus' : 'smile');
    // 4大大会の前は、顔も空も張りつめる
    return {'kind': 'home', 'surface': s.groundSurface.name, 'venue': homeOf(s.ground, s.month, eve: s.eve), 'pose': pose, 'mood': s.eve ? 'focus' : mood, 'calm': !s.junior && _picks(s).lastOrNull?.event.tier == Tier.slam};
  }

  Widget _homeView(Season s) {
    final p = _practice, wall = s.wall, gap = wall?.gap ?? 0;
    // この回で自分が戦う大会
    final main = s.junior ? null : _picks(s).lastOrNull;
    return poster(
      key: ValueKey('home${s.now}'),
      back: [...heroAt(_homeScene(s), art('home', alignment: const Alignment(0, 1))), shade(.3), sink(const Color(0xf2071a2c), .6, .86)],
      top: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${Phase.of(s.month).label}', style: bold(14, const Color(0xff8fe0ff))),
              FittedBox(fit: BoxFit.scaleDown, child: Text('${tr('${s.age}歳 ${_month(s.month)}・', 'Age ${s.age}, ${_month(s.month)} · ')}${_ladder(s)}${tr('', ' No.')}', style: bold(14, Colors.white))),
              FittedBox(
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${s.rank}', style: digits(76, Colors.white).copyWith(height: .95)),
                  if (!english) Text('位', style: bold(20, Colors.white)),
                ]),
              ),
              if (wall != null) ...[
                const SizedBox(height: 6),
                FittedBox(fit: BoxFit.scaleDown, child: Text(tr('${wall.label}まで\nあと約$gap点', '$gap pts to\n${wall.label}'), style: bold(14, Colors.white).copyWith(height: 1.3, shadows: inkShadow))),
                const SizedBox(height: 4),
                SizedBox(
                  width: 150,
                  child: LinearProgressIndicator(value: s.points / (s.points + gap), minHeight: 7, backgroundColor: const Color(0x55ffffff), color: const Color(0xff8fe0ff)),
                ),
              ],
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(s.junior ? '${s.height.round()}cm' : _usd(s.money), style: digits(29, Colors.white)),
            Text(s.junior ? tr('背', 'Height') : tr('残高', 'Balance'), style: bold(14, Colors.white)),
            const SizedBox(height: 8),
            _tag(tr('調子', 'Form'), _form(s), s.form >= .8 ? blueColor : s.form <= -.8 ? redColor : inkColor),
            _tag(tr('体', 'Body'), '${s.load.label}', s.load.index >= Load.heavy.index ? redColor : inkColor),
            if (s.flaw case final f?) _tag(tr('課題', 'Flaw'), '${f.label}', redColor),
            if (s.junior && s.way == Way.academy) _tag(tr('コート', 'Court'), tr('第${s.court}', '${s.court}'), s.court == 1 ? blueColor : inkColor),
            if (s.junior && s.way == Way.school) _tag(tr('チーム', 'Team'), _team(s), inkColor),
            if (s.noaPlays && s.noaAround) _tag(tr('ノア', 'Noa'), _rank(s.rivalRank), s.rivalRank < s.rank ? redColor : inkColor),
          ]),
        ]),
      ]),
      bottom: [
        _Says(_says(s), key: ValueKey('says${s.now}')),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 2, children: [
            Expanded(
              child: _slab(
                p == null ? 'shoe' : _practiceArt(p, s.flaw),
                title: p == null ? tr('練習', 'Practice') : '${p.label}',
                note: p != null
                    ? p == Practice.rest
                        ? tr('練習を選び直す', 'Change practice')
                        : tr('${s.junior ? _effort.label : _effort.pace}・選び直す', '${s.junior ? _effort.label : _effort.pace} · tap to change')
                    : s.load == Load.limit
                        ? tr('${s.trainerName}「今日は休もう」', '${s.trainerName}: "Rest today."')
                        : s.flaw != null
                            ? s.exposure >= 2
                                ? tr('課題を、相手に知られ始めた', 'Rivals are learning your flaw')
                                : tr('課題が1つある', 'You have a flaw to fix')
                            : s.close != null
                                ? tr('もうすぐ「${s.close!.$2}」', 'Almost: ${s.close!.$2}')
                                : tr('まず1つ選ぶ', 'Pick one first'),
                gold: p == null,
                onTap: () => setState(() {
                  _looking = p ?? (s.load == Load.limit ? Practice.rest : s.flaw != null ? Practice.flaw : s.wanted != null ? Practice.teaching(s.wanted!.$2) : s.close?.$1 ?? Practice.forehand);
                  _place = _Place.practice;
                }),
              ),
            ),
            Expanded(
              child: _slab(
                main == null ? 'line' : fairArt(main.event),
                title: tr('大会へ', 'Events'),
                note: main != null
                    ? '${main.at == 0 ? tr('今週', 'This week') : tr('あと${main.at}週', 'In ${main.at} wk')}\n${main.event.title}'
                    : p == null
                        ? tr('練習を決めてから', 'Choose a practice first')
                        : s.junior
                            ? tr('3つから選ぶ', 'Choose one of three')
                            : tr('大会を選ぶ', 'Choose an event'),
                gold: p != null,
                onTap: p == null ? null : () => setState(() => _openEvents(s)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: [
          if (!s.junior)
            _door(Icons.home, tr('家へ', 'Home'), dot: s.lifeAt != s.now, () => _do(() {
                  s.comeHome();
                  _place = _Place.house;
                })),
          _door(Icons.calendar_month, tr('予定', 'Plan'), () => _openPlan(_Place.home)),
          _door(Icons.menu_book, tr('手帳', 'People'), dot: s.bookSeen < factsKnown(s), () => _do(() {
                s.bookSeen = factsKnown(s);
                _place = _Place.book;
              })),
          _door(Icons.storefront, tr('町', 'Town'), dot: s.townSeen != townOf(s).mark, () => _do(() {
                s.townSeen = townOf(s).mark;
                _place = _Place.town;
              })),
        ]),
      ],
    );
  }

  /// 画面の一番下の、寄り道。行かなくても先へ進める。青い点は、まだ見ていないもの。
  Widget _door(IconData icon, String name, VoidCallback onTap, {bool dot = false}) => Expanded(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 48,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Badge(isLabelVisible: dot, backgroundColor: const Color(0xff8fe0ff), smallSize: 9, offset: const Offset(9, -2), child: Icon(icon, color: Colors.white, size: 24)),
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(name, style: bold(14, Colors.white).copyWith(height: 1.3)))),
              ]),
            ),
          ),
        ),
      );

  /// 団体戦の3人のまとまり。
  String _team(Season s) => switch (s.bondOf(Who.trainer)) { >= 6 => tr('ひとつ', 'As one'), >= 3 => tr('声が出てきた', 'Louder'), _ => tr('まだばらばら', 'Shy') };

  Widget _tag(String name, String value, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
        decoration: const ShapeDecoration(color: Color(0xebffffff), shape: Slant(8)),
        child: Text.rich(TextSpan(text: '$name ', children: [TextSpan(text: value, style: bold(14, color))]), style: const TextStyle(fontSize: 14, height: 1.35)),
      );

  /// 本拠地の大きなボタン。[gold] は次に押すもの。
  Widget _slab(String image, {required String title, required String note, required bool gold, VoidCallback? onTap}) {
    final color = gold ? sunColor : const Color(0xff123a5e), ink = gold ? inkColor : Colors.white;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        shape: const Slant(18),
        clipBehavior: Clip.antiAlias,
        color: color,
        child: Stack(children: [
          Positioned.fill(left: 40, child: Opacity(opacity: onTap == null ? .6 : 1, child: art(image, alignment: const Alignment(.5, 0)))),
          Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withValues(alpha: .86), color.withValues(alpha: .3)], stops: const [.2, .6, 1]))),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.fromLTRB(22, 8, 8, 8),
            alignment: Alignment.centerLeft,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: bold(title.length > (english ? 10 : 5) ? 16 : 26, ink).copyWith(height: 1.2)),
              Text(note, maxLines: 3, overflow: TextOverflow.ellipsis, style: bold(13, ink).copyWith(height: 1.35)),
            ]),
          ),
          Positioned.fill(child: Material(type: MaterialType.transparency, child: InkWell(onTap: onTap))),
        ]),
      ),
    );
  }

  // ---- 練習 ----

  static String _practiceArt(Practice p, Ability? flaw) => switch (p) {
        Practice.serve => 'smash',
        Practice.forehand => 'impact',
        Practice.backhand => 'back',
        Practice.net => 'volley',
        Practice.running => 'run',
        Practice.sparring => 'fist',
        Practice.prepare => 'noa',
        Practice.rest => 'home',
        Practice.flaw => switch (flaw) {
            Ability.serve => 'smash',
            Ability.forehand => 'impact',
            Ability.net => 'volley',
            Ability.footwork || Ability.stamina => 'run',
            Ability.mental => 'slump',
            _ => 'back',
          },
      };

  /// 3D で見せる練習。
  static String _drill(Practice p, Ability? flaw) => switch (p) {
        Practice.serve => 'serve',
        Practice.forehand => 'fore',
        Practice.backhand => 'back',
        Practice.net => 'net',
        Practice.running => 'run',
        Practice.sparring => 'rally',
        Practice.prepare => 'spy',
        Practice.rest => 'rest',
        Practice.flaw => switch (flaw) {
            Ability.serve => 'serve',
            Ability.forehand => 'fore',
            Ability.net => 'net',
            Ability.footwork || Ability.stamina => 'run',
            Ability.mental => 'rally',
            _ => 'back',
          },
      };

  String _why(Season s, Practice p) => switch (p) {
        Practice.serve => tr('自分のゲームを楽にする', 'Make your own games easy'),
        Practice.forehand => tr('攻めの中心を磨く', 'Sharpen your main weapon'),
        Practice.backhand => tr('狙われても崩れない形を作る', 'Hold firm when they target it'),
        Practice.net => tr('前に出て、早く決める', 'Come forward and finish early'),
        Practice.running => tr('振られても追いつく足に', 'Legs that reach every ball'),
        Practice.sparring => tr('競った場面に強くなる', 'Get used to tight matches'),
        Practice.prepare => tr('この大会のあいだ、点を取りやすくなる', 'Points come easier at this event'),
        Practice.rest => s.schooled ? tr('疲れを抜く。学校のことも、少し片づく', 'Recover, and catch up on schoolwork') : s.junior ? tr('疲れを抜く。食堂で、ゆっくり食べる', 'Recover, with a long meal at the canteen') : tr('疲れを抜く。合間の大会にも出ない', 'Recover. You also skip the events in between'),
        Practice.flaw => '${flawOf(s.flaw!)}',
      };

  Widget _practicePic(Season s, Practice p) => ColoredBox(
        color: deepColor,
        child: Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            heightFactor: .72,
            widthFactor: 1,
            child: Push(art(_practiceArt(p, s.flaw), alignment: const Alignment(0, -.75)), key: ValueKey(p)),
          ),
        ),
      );

  Widget _practiceView(Season s) {
    final p = _looking, growing = p == Practice.flaw ? [s.flaw!] : p.abilities, small = MediaQuery.sizeOf(context).height < 700;
    return poster(
      key: ValueKey('practice${s.slot}'),
      back: [
        if (kidLook && herTour)
          Backdrop({'kind': 'practice', 'surface': Surface.hard.name, 'venue': homeOf(s.ground, s.month), 'drill': _drill(p, s.flaw), 'noa': p == Practice.prepare && s.noaAround}, still: _practicePic(s, p))
        else
          _practicePic(s, p),
        small ? sink(deepColor, .12, .45) : sink(deepColor, .26, .58),
      ],
      top: Align(alignment: Alignment.centerLeft, child: RoundBack(() => setState(() => _place = _Place.home))),
      bottom: [
        Text('${p.label}', style: bold(27, Colors.white).copyWith(height: 1.2)),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_why(s, p), style: const TextStyle(fontSize: 15, height: 1.45)),
              const SizedBox(height: 4),
              for (final a in growing)
                Text.rich(
                    TextSpan(
                        text: p.abilities.length > 1 || p == Practice.flaw ? '${a.label} ' : tr('今 ', 'Now '),
                        children: [TextSpan(text: '${s.abilities[a.index]}', style: digits(20, Colors.white)), TextSpan(text: p != Practice.flaw && s.honeOf(p, growing.indexOf(a)) > 0 ? '' : '  ${tr('伸び', 'Growth')} ${_talent(s, a)}')]),
                    style: const TextStyle(fontSize: 14, height: 1.4)),
              // 能力の中の3つ。この強さで伸びる所だけ明るく
              if (p != Practice.flaw)
                for (final a in growing)
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text.rich(
                      TextSpan(children: [
                        for (final f in Facet.inside(a))
                          TextSpan(
                              text: '${f == Season.favored(a, _effort) ? '▲' : ''}${'${f.label}'.replaceFirst(RegExp('^(フォア|バック)の'), '')} ${s.facet(f)}　',
                              style: f == Season.favored(a, _effort) ? bold(12, const Color(0xff8fe0ff)) : null),
                      ]),
                      style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xffc9d6e4)))),
              if (p != Practice.flaw && growing.isNotEmpty)
                Text(tr('▲は${Season.favored(growing.first, _effort).when}に効く', '▲ helps: ${'${Season.favored(growing.first, _effort).when}'.toLowerCase()}'),
                    style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xffc9d6e4))),
              if (p == Practice.flaw)
                Text(tr('残り${s.flawLeft}。直ると大きく伸び、決め技を覚える', '${s.flawLeft} to go. Fixing it brings a big jump and a signature shot'),
                    style: const TextStyle(fontSize: 14, height: 1.4)),
            ]),
          ),
          const SizedBox(width: 12),
          Radar(s.abilities, growing, 7 + _effort.gain * 3, size: small ? 140 : 170),
        ]),
        const SizedBox(height: 4),
        // 見せるのは次の1つだけ
        if (growing.where((a) => s.targetOf(a) != null).firstOrNull case final a?)
          Text(tr('次は「${s.targetOf(a)}」${_near(s.nearOf(a))}', 'Next: ${s.targetOf(a)} (${_near(s.nearOf(a))})'), style: bold(14, Colors.white).copyWith(height: 1.45)),
        if (s.schemeOf(p) case final c?)
          Text(
              s.polished(c)
                  ? tr('試合の手「${c.label}」は、もう得意', 'Game plan: ${c.label} (mastered)')
                  : s.knows(c)
                      ? tr('試合の手「${c.label}」が得意になるまで：${_near(s.craftNear(c))}', 'Mastering ${c.label}: ${_near(s.craftNear(c))}')
                      : s.wanted?.$2 == c
                          ? tr('前に負けた「${s.wanted!.$1.label}」に勝てる手「${c.label}」を覚えるまで：${_near(s.craftNear(c))}', 'Learning ${c.label}, the answer to the ${s.wanted!.$1.label} that beat you: ${_near(s.craftNear(c))}')
                          : tr('試合の手「${c.label}」を覚えるまで：${_near(s.craftNear(c))}', 'Learning ${c.label}: ${_near(s.craftNear(c))}'),
              style: bold(14, s.wanted?.$2 == c ? const Color(0xff8fe0ff) : Colors.white).copyWith(height: 1.45)),
        if (p != Practice.flaw && [for (var i = 0; i < p.abilities.length; i++) s.honeOf(p, i)].any((h) => h > 0))
          Text(tr('仕上げれば、次の大会で冴える', 'Tune up: sharper at the next event'), style: bold(14, const Color(0xff8fe0ff)).copyWith(height: 1.45)),
        if (_sense(s, p) case (final t, final good)?) Text(t, style: bold(14, good ? const Color(0xff8fe0ff) : const Color(0xffffa58c)).copyWith(height: 1.45)),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(children: [
            for (final q in {if (s.load == Load.limit) Practice.rest, if (s.flaw != null) Practice.flaw, if (s.wanted case (_, final w)?) Practice.teaching(w), ?s.close?.$1, ...Practice.values.where((q) => q != Practice.flaw)})
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _chip('${q.label}', on: q == p, onTap: () => setState(() => _looking = q)),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        if (!s.junior) ...[
          WeekStrip(s.weeksAt(s.slot, practice: p, picks: _picks(s))),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
                p != Practice.rest && _effort == Effort.hard && s.drilled
                    ? tr('鍛えるのが続く。試合で試さないと、身につきにくい', 'Training again. Without matches in between, less of it sinks in.')
                    : tr('体は、いま「${s.load.label}」→ 大会の前「${s.loadAfter(p, _effort).label}」', 'Body: ${s.load.label} now, ${s.loadAfter(p, _effort).label} before the event'),
                style: const TextStyle(fontSize: 14, height: 1.4)),
          ),
          if (s.paceTip(p) case (final f, final why)? when !(_effort == Effort.hard && s.drilled))
            Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(tr('${f.pace}：$why', '${f.pace}: $why'), style: bold(14, const Color(0xff8fe0ff)).copyWith(height: 1.4))),
        ],
        if (p == Practice.rest)
          Text(tr('体が軽くなる', 'Your body recovers'), textAlign: TextAlign.center, style: bold(15, Colors.white))
        else
          Row(children: [
            for (final f in s.junior ? Effort.values : Effort.values.reversed)
              Expanded(
                child: _chip(s.junior ? '${f.label}\n${f.cost}' : '${f.pace}\n${f.aim}', on: f == (_custom == null ? _effort : effortOf(s.slot, max(0, _custom!.length - 1))),
                    onTap: () => setState(() {
                          _effort = f;
                          _custom = null;
                        })),
              ),
          ]),
        const SizedBox(height: 12),
        NextButton(
            p == Practice.rest ? tr('この回は休む', 'Rest this time') : tr('この練習に決める', 'Choose this practice'),
            () => setState(() {
                  _practice = p;
                  _place = _Place.home;
                })),
      ],
    );
  }

  static String _near(double v) => v < .34
      ? tr('まだ遠い', 'still far')
      : v < .7
          ? tr('見えてきた', 'in sight')
          : tr('もう少し', 'almost there');

  /// 練習の前にわかること。良い知らせなら true。
  (String, bool)? _sense(Season s, Practice p) {
    if (p == Practice.rest) return null;
    if (s.load == Load.limit) {
      return (tr('${s.trainerName}「止めておけ。身につかないし、体を痛める」', '${s.trainerName}: "Don\'t. You won\'t learn, and you\'ll get hurt."'), false);
    }
    if (s.tooYoung) {
      return (
        s.growing ? tr('背が伸びている。今は、追い込んでも身につかない', 'You\'re growing. Going all out won\'t sink in right now.') : tr('体が重い。追い込んでも身につかない', 'Heavy legs. Going all out won\'t sink in.'),
        false
      );
    }
    if (s.stuck == p) return (tr('前に噛み合わなかった練習。今度は越えられる', 'It wouldn\'t click last time. Now it will.'), true);
    final (grasp, off) = s.chancesOf(p);
    if (off > .2) {
      return (
        s.load == Load.heavy
            ? tr('体が重い。噛み合わない日になるかも', 'Heavy legs. It may not click today.')
            : tr('気持ちが乗らない。噛み合わない日になるかも', 'You aren\'t in the mood. It may not click today.'),
        false
      );
    }
    return grasp > .25 ? (tr('調子がいい。何かつかめそうだ', 'You feel sharp. Something may click.'), true) : null;
  }

  /// 選んだものが白くなる、小さなボタン。
  Widget _chip(String label, {required bool on, required VoidCallback onTap}) => Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? Colors.white : const Color(0x24ffffff),
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: EdgeInsets.symmetric(horizontal: label.contains('\n') ? 4 : 14, vertical: 5),
              alignment: label.contains('\n') ? Alignment.center : null,
              child: Center(widthFactor: 1, child: Text(label, textAlign: TextAlign.center, style: bold(14, on ? inkColor : Colors.white).copyWith(height: 1.3))),
            ),
          ),
        ),
      );

  // ---- 大会選び ----

  Widget _eventView(Season s) {
    final all = _choices(s), p = _practice!, e = _poster < all.length ? all[_poster] : null, seen = e ?? all.last;
    final enter = e == null || s.canEnter(e), coach = e != null && _withCoach && s.coachCan(e), trainer = e != null && _withTrainer && s.trainerCan(e);
    final asks = e != null && s.mustAsk(e);
    final pays = e == null || s.canPay(e, coach: coach, trainer: trainer), needs = e == null && p == Practice.prepare;
    void turn(int by) => _posters.animateToPage(_poster + by, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deepColor,
        body: Stack(children: [
          Positioned.fill(
            child: Backdrop({'kind': 'venue', 'surface': seen.surface.name, 'foe': s.slot * 3 + _poster, 'noa': seen == s.noaAt, 'venue': venueOf(seen, fans: s.marks[seen.town]?.loved ?? false)},
                still: ColoredBox(
                  color: _courtColor(seen.surface),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: FractionallySizedBox(heightFactor: .56, widthFactor: 1, child: art(courtArt(seen.surface, seen.trait))),
                  ),
                )),
          ),
          Positioned.fill(child: shade(.2)),
          Positioned.fill(child: sink(_courtColor(seen.surface), MediaQuery.sizeOf(context).height < 620 ? .1 : .3, .56)),
          PageView(
            controller: _posters,
            onPageChanged: (i) => setState(() => _poster = i),
            children: [for (final x in all) _eventPoster(s, x), _jobPoster(s)],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(children: [
                Row(children: [
                  RoundBack(() => setState(() => _place = _Place.home)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(tr('どこで戦う？', 'Where will you play?'),
                        style: bold(20, Colors.white).copyWith(shadows: const [Shadow(color: Color(0xcc071a2c), blurRadius: 8)])),
                  ),
                ]),
                const Spacer(),
                narrow(Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconButton(
                        tooltip: tr('前の大会', 'Previous'),
                        onPressed: _poster == 0 ? null : () => turn(-1),
                        disabledColor: const Color(0x55ffffff),
                        color: Colors.white,
                        icon: const Icon(Icons.chevron_left)),
                    for (var i = 0; i <= all.length; i++)
                      Container(width: 24, height: 4, margin: const EdgeInsets.symmetric(horizontal: 4), color: i == _poster ? Colors.white : const Color(0x59ffffff)),
                    IconButton(
                        tooltip: tr('次の大会', 'Next'),
                        onPressed: _poster == all.length ? null : () => turn(1),
                        disabledColor: const Color(0x55ffffff),
                        color: Colors.white,
                        icon: const Icon(Icons.chevron_right)),
                  ]),
                  SizedBox(
                    width: double.infinity,
                    child: NextButton(
                      asks
                          ? tr('母に頼む', 'Ask Mom')
                          : !enter
                          ? s.grounded > 0 ? tr('今は出られない', 'Not this time') : tr('まだ出られない', 'Not eligible yet')
                          : needs
                              ? tr('備える大会を選ぶ', 'Pick an event to prepare for')
                              : !pays
                                  ? tr('お金が足りない', 'Not enough money')
                                  : e == null
                                      ? s.schooled ? tr('机に向かって次の月へ', 'Study and move on') : s.junior ? tr('1日休んで次の月へ', 'Take a day off and move on') : tr('仕事をして次の月へ', 'Work and move on')
                                      : tr('${e.title}に出る', 'Enter the ${e.title}'),
                      asks
                          ? () => _do(s.askMother)
                          : !enter || needs || !pays
                          ? null
                          : () => _do(() {
                                final sides = [if (e != null) for (final f in _picks(s, main: e)) if (f.event != e) f];
                                s.plan(p, e, effort: s.junior || _custom == null ? _effort : effortOf(s.slot, sides.length), sides: s.junior || e == null ? null : sides, withCoach: coach, withTrainer: trainer, mine: _mine);
                                _place = _Place.home;
                                _practice = null;
                                _effort = Effort.normal;
                                _custom = null;
                                _passing = e != null && !s.junior && !MediaQuery.disableAnimationsOf(context);
                                _withCoach = _withTrainer = false;
                              }),
                    ),
                  ),
                ])),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  /// 1枚ぶんの中身。下に寄せる。
  Widget _posterPage(List<Widget> children) => SafeArea(
            child: Padding(
              // 下のボタンのぶんを空ける
              padding: const EdgeInsets.only(top: 60, bottom: 124),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SingleChildScrollView(
                  child: narrow(Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.45),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                    ),
                  )),
                ),
              ),
            ),
          );

  Widget _eventPoster(Season s, Event e) {
    final fit = s.junior ? 0 : s.style.on(e.surface);
    Widget number(String name, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontSize: 13)),
          Text(value, style: digits(33, Colors.white)),
        ]);
    return _posterPage(
      [
        Text(['${e.tier.label}', '${e.surface.label}', e.far ? tr('遠い', 'far') : tr('近い', 'near')].join(_dot), style: bold(15, Colors.white)),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('${e.title}', style: bold(e.title.ja.length > 9 ? 31 : 38, Colors.white).copyWith(height: 1.15))),
        const SizedBox(height: 10),
        // 点や費用より先に、行く理由
        for (final w in s.reasonsFor(e)) _ribbon('$w'),
        const SizedBox(height: 6),
        Wrap(spacing: 26, runSpacing: 8, children: [
          number(tr('優勝の点', 'Winner\'s points'), '${e.tier.points.last}'),
          if (!s.junior) number(tr('遠征費', 'Travel cost'), _usd(s.costOf(e, coach: _withCoach && s.coachCan(e), trainer: _withTrainer && s.trainerCan(e)))),
        ]),
        const SizedBox(height: 10),
        if (!s.junior && s.canEnter(e)) _aroundLine(s, e),
        if (fit != 0) Text(fit > 0 ? tr('得意なコート', 'This surface suits you') : tr('苦手なコート', 'A poor fit for your style')),
        if (e.trait case final t?) Text('${t.label}${tr('：', ': ')}${t.note}'),
        if (s.rank <= e.tier.seeds) Text(tr('シードが付く', 'You\'re seeded')),
        if (s.mustPlay(e)) Text(tr('出る義務がある。休むと0点が1年残る', 'Required. Skipping leaves a zero for a year')),
        if (e.surface == s.me.likes) Text(tr('足が喜ぶコート', 'The court your feet love')),
        if (s.junior) ...[
          if (s.grounded > 0)
            Text(tr('成績が戻るまで、大会はお休み', 'No events until your grades recover'), style: bold(15, const Color(0xffffa58c)))
          else if (!s.ranksFor(e))
            Text('${_ladder(s)}${tr('${_rank(e.tier.mainRank)}以内なら出られる', ' ${_rank(e.tier.mainRank)} or better to enter')}', style: bold(15, const Color(0xffffa58c)))
          else if (e.tier == Tier.teamNation && !s.teamIn)
            Text(tr('6月の地区予選を抜けた年だけ出られる', 'Only if you come through the June district round'), style: bold(15, const Color(0xffffa58c)))
          else if (s.mustAsk(e))
            Text(tr('遠いので、親の許しがいる', 'It\'s far. You need permission'), style: bold(15, const Color(0xffffa58c))),
        ] else if (!s.canEnter(e))
          Text(tr('${_rank(e.tier.qualifyingRank)}以内なら予選に出られる', 'Qualifying opens at ${_rank(e.tier.qualifyingRank)}'), style: bold(15, const Color(0xffffa58c)))
        else if (!s.inMain(e))
          Text(tr('予選から（${_rank(e.tier.mainRank)}以内なら本戦から）', 'Via qualifying (direct entry at ${_rank(e.tier.mainRank)})')),
        if (s.coachCan(e))
          _companion(tr('${s.coach.label}を連れて行く', 'Bring ${s.coach.label}'), tr('相手ごとに癖を1つ見抜く', 'Spots one habit of every opponent'), _withCoach,
              (v) => _withCoach = v),
        if (s.trainerCan(e))
          _companion(tr('トレーナーを連れて行く', 'Bring the trainer'), tr('試合の疲れが半分になる', 'Halves match fatigue'), _withTrainer, (v) => _withTrainer = v),
        if (s.canEnter(e)) _companion(tr('全部の試合を自分で戦う', 'Play every match yourself'), '', _mine, (v) => _mine = v, cost: 0),
      ],
    );
  }

  /// この大会を軸にした、合間の予定。押すと予定の画面で組み直せる。
  Widget _aroundLine(Season s, Event e) {
    final picks = _picks(s, main: e), start = startOf(s.slot);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        child: Material(
          color: const Color(0x29ffffff),
          child: InkWell(
            onTap: () {
              _custom = picks;
              _openPlan(_Place.events);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 7, 8, 8),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final f in picks)
                      Text('${dateOf(dayOf(start + f.at))}  ${f.event.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: f == picks.last ? bold(15, Colors.white) : const TextStyle(fontSize: 14, height: 1.45, color: Colors.white)),
                  ]),
                ),
                const Icon(Icons.edit_calendar, color: Colors.white, size: 20),
                const SizedBox(width: 5),
                Text(tr('変える', 'Change'), style: bold(14, Colors.white)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _jobPoster(Season s) => Stack(children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xff4a4a22))),
        Align(alignment: Alignment.topCenter, child: FractionallySizedBox(heightFactor: .56, widthFactor: 1, child: art('practice', alignment: const Alignment(-.3, 0)))),
        Positioned.fill(child: sink(const Color(0xff4a4a22), .3, .55)),
        _posterPage(s.junior && !s.schooled ? [
        Text(tr('大会に出ない', 'Skip the events'), style: bold(15, Colors.white)),
        Text(tr('ラケットを持たない日', 'A day without a racket'), style: bold(english ? 30 : 34, Colors.white).copyWith(height: 1.15)),
        const SizedBox(height: 12),
        Text(tr('洗濯をして、家に手紙を書く。試合の疲れはたまらない。', 'You do the laundry and write home. No match fatigue.')),
        ] : s.junior ? [
        Text(tr('大会に出ない', 'Skip the events'), style: bold(15, Colors.white)),
        Text(tr('机に向かう日', 'Study day'), style: bold(english ? 30 : 36, Colors.white).copyWith(height: 1.15)),
        const SizedBox(height: 12),
        Text(tr('たまった宿題が片づき、母の顔がほっとする。試合の疲れもたまらない。', 'The homework gets done and Mom looks relieved. No match fatigue either.')),
        ] : [
        Text(tr('大会に出ない', 'Skip the events'), style: bold(15, Colors.white)),
        Text(tr('練習相手の仕事', 'Work as a hitting partner'), style: bold(english ? 30 : 36, Colors.white).copyWith(height: 1.15)),
        const SizedBox(height: 12),
        Text('+${_usd(Season.jobPay)}', style: digits(33, Colors.white)),
        const SizedBox(height: 10),
        Text(tr('試合の疲れがたまらない', 'No match fatigue')),
        Text(
            tr('生活費${s.coach.salary > 0 ? 'と給料' : ''} ${_usd(Season.living + s.coach.salary)} は、大会に出ても出なくてもかかる',
                'Living costs${s.coach.salary > 0 ? ' and salary' : ''} of ${_usd(Season.living + s.coach.salary)} apply either way'),
            style: const TextStyle(fontSize: 14)),
        ]),
      ]);

  Widget _companion(String title, String note, bool on, void Function(bool) set, {int cost = Season.travelWith}) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          button: true,
          selected: on,
          child: Material(
            color: on ? Colors.white : const Color(0x29ffffff),
            child: InkWell(
              onTap: () => setState(() => set(!on)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: bold(15, on ? inkColor : Colors.white)),
                      if (cost > 0) Text('$note$_dot+${_usd(cost)}', style: TextStyle(fontSize: 13, height: 1.35, color: on ? subColor : Colors.white)),
                    ]),
                  ),
                  Icon(on ? Icons.check_box : Icons.check_box_outline_blank, color: on ? blueColor : Colors.white),
                ]),
              ),
            ),
          ),
        ),
      );

  // ---- 大会 ----

  Widget _runView(Season s) {
    final r = s.run!, won = r.champion;
    if (!r.over) return _versusView(s);
    return page(
      key: ValueKey('run${s.slot}${r.played.length}'),
      banner: Scenery(
        won ? 'fist' : 'slump',
        alignment: const Alignment(0, -.75),
        title: won ? tr('優勝！', 'Champion!') : '${r.event.title}',
        sub: won
            ? '${r.event.title}$_dot${tr('${s.titles}つ目のトロフィー', 'Trophy No. ${s.titles}')}'
            : ['${r.event.tier.label}', '${r.event.surface.label}', if (r.event.trait case final t?) '${t.label}'].join(_dot),
        status: _status(s),
        tall: true,
      ),
      bottom: [NextButton(s.slot + 1 < s.months.length ? tr('次の月へ', 'Next month') : tr('1年の終わりへ', 'End of the year'), () => _do(s.leave))],
      children: [
        ..._news(s),
        if (_gapText(s) case final t?) Text(t, style: _note),
        for (final p in r.played) _playedRow(p),
        const SizedBox(height: 14),
        ..._runResult(s),
      ],
    );
  }

  Widget _playedRow(Played p) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Icon(p.won ? Icons.check_circle : Icons.cancel,
              color: p.won ? blueColor : redColor, semanticLabel: p.won ? tr('勝ち', 'Won') : tr('負け', 'Lost')),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p.round}$_dot${p.foe}', style: bold(15)),
              if (p.mates case final m?) Text(_teamLine(p, m), style: _note.copyWith(fontSize: 13)),
              if (p.auto) Text(tr('結果だけ', 'Result only'), style: _note.copyWith(fontSize: 13)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(p.score, style: digits(20)),
        ]),
      );

  /// 団体戦の、仲間2人の結果とチームの勝ち負け。
  String _teamLine(Played p, int mates) => p.through
      ? tr('仲間は2人で$mates勝。チームの勝ち', 'Teammates won $mates of 2. Your team goes through')
      : tr('仲間は2人で$mates勝。チームの負け', 'Teammates won $mates of 2. Your team is out');

  String? _gapText(Season s) => switch (s.gap) {
        null => null,
        final g => tr('合間の大会（${g.tier.label}${g.events > 1 ? 'など${g.events}つ' : ''}）：${g.wins}勝${g.losses}敗、+${g.points}点${g.titles > 0 ? '。優勝もした' : ''}',
            'In between, ${g.events} ${g.events > 1 ? 'events' : 'event'} (${g.tier.label}): ${g.wins}-${g.losses}, +${g.points} pts${g.titles > 0 ? ', with a title' : ''}'),
      };

  /// 対戦の前。上に相手、下に自分。
  Widget _versusView(Season s) {
    final r = s.run!, foe = s.opponent, rival = r.rivalNext, past = s.met[foe.id];
    final gap = foe.player.overall - s.hero.overall;
    const shadow = [Shadow(color: Color(0xff071a2c), blurRadius: 10), Shadow(color: Color(0xff071a2c), blurRadius: 4)];
    return poster(
      key: ValueKey('versus${s.slot}${r.played.length}'),
      back: [
        LayoutBuilder(builder: (context, box) {
          final h = box.maxHeight;
          final still = Stack(children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: h * .42,
              child: ClipPath(
                clipper: const _Half(upper: true),
                child: rival
                    ? Transform.scale(scale: 1.35, alignment: const Alignment(0, -.6), child: art('noa', alignment: const Alignment(0, -.7)))
                    : Stack(fit: StackFit.expand, children: [
                        art(courtArt(r.event.surface, r.event.trait), alignment: const Alignment(.4, 0)),
                        const ColoredBox(color: Color(0x33071a2c)),
                        Transform.translate(
                          offset: Offset(0, h * .1),
                          child: Transform.scale(scale: 1.45, alignment: Alignment.topCenter, child: art('foe_ready', fit: BoxFit.contain, alignment: Alignment.topCenter)),
                        ),
                      ]),
              ),
            ),
            Positioned(
              top: h * .27,
              left: 0,
              right: 0,
              height: h * .46,
              child: ClipPath(clipper: const _Half(upper: false), child: art('home', alignment: const Alignment(0, .1))),
            ),
          ]);
          return Stack(children: [
            Positioned.fill(
              child: _playing || rival && herTour && !kidLook
                  ? still
                  : Backdrop({
                      'kind': 'versus',
                      'surface': r.event.surface.name,
                      'venue': venueOf(r.event, fans: s.memory?.loved ?? false),
                      'foe': foe.id,
                      'style': foe.player.style.name,
                      'noa': rival,
                    }, still: ColoredBox(color: deepColor, child: still)),
            ),
            Positioned.fill(child: shade(.2)),
            Positioned.fill(child: sink(deepColor, .42, .66)),
            Positioned(
              top: h * .35 - 40,
              left: 0,
              right: 0,
              // 真ん中に置くと、主人公の顔に重なる
              child: Align(
                alignment: const Alignment(-.72, 0),
                child: Transform.rotate(angle: -.16, child: Text('VS', style: bold(62, sunColor).copyWith(height: 1.2, shadows: shadow))),
              ),
            ),
          ]);
        }),
      ],
      top: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${r.event.title}$_dot${r.roundName(r.round)}', style: bold(15, Colors.white).copyWith(shadows: shadow)),
        if (rival) Text(tr('ライバル対決', 'Rival match'), style: bold(15, sunColor).copyWith(shadows: shadow)),
      ]),
      bottom: [
        for (final t in _townLines(s)) _ribbon(t, size: 15, back: 0xb3071a2c),
        for (final p in r.played)
          Text('${p.round}  ${p.score}  ${p.won ? tr('勝ち', 'Won') : tr('負け', 'Lost')}${p.mates == null ? '' : '\n${_teamLine(p, p.mates!)}'}', style: bold(14, const Color(0xff8fe0ff))),
        for (final n in s.news) Text('$n', style: bold(14, Colors.white)),
        if (_gapText(s) case final t?) Text(t, style: const TextStyle(fontSize: 14)),
        const SizedBox(height: 6),
        Text('${foe.player.name}', style: bold(30, Colors.white).copyWith(height: 1.2)),
        Text(
            [
              gap > 4 ? tr('格上', 'Stronger') : gap <= -4 ? tr('格下', 'Weaker') : tr('互角', 'Even'),
              tr('${foe.player.style.label}の型', '${foe.player.style.label} style'),
              past == null ? tr('初対戦', 'First meeting') : tr('対戦 ${past.$1}勝${past.$2}敗', 'Head-to-head ${past.$1}-${past.$2}'),
            ].join(_dot),
            style: bold(15, Colors.white)),
        if (Face.of(foe.id) case final f?)
          Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(tr('「${f.greet(s)}」', '"${f.greet(s)}"'), style: bold(17, Colors.white).copyWith(height: 1.5)))
        else
          Text('${foe.intro}', style: const TextStyle(fontSize: 15, height: 1.45)),
        const SizedBox(height: 6),
        HabitLine(foe.habits, s.knownHabits),
        if (s.notes[foe.id] case final n?)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(noteText(foe, n), style: bold(14, const Color(0xff8fe0ff)).copyWith(height: 1.45))),
        const SizedBox(height: 14),
        NextButton(s.live != null && s.live!.$2.isNotEmpty ? tr('試合のつづきから', 'Resume the match') : tr('試合をする', 'Play the match'), () => _openMatch(s)),
        SideButton(s.live != null && s.live!.$2.isNotEmpty ? tr('残りは結果だけ見る', 'Just show how it ends') : tr('この試合は結果だけ見る', 'Just show the result'), () => _do(s.skip), color: Colors.white),
      ],
    );
  }

  /// この町の客と、見に来た人。最初の試合の前だけ、思い出の話をする。
  List<String> _townLines(Season s) => [
        if (s.run!.played.isEmpty)
          if (s.memory case final m?)
            m.loved
                ? tr('${m.label(s.now, s.way)}。客席から、あなたの名前を呼ぶ声がする。', '${m.label(s.now, s.way)}. The crowd is calling your name.')
                : '${m.label(s.now, s.way)}',
        if (s.farewell && s.run!.played.isEmpty) tr('この町で打つのは、これが最後。客が、立って迎えてくれた。', 'Your last time in this town. The crowd rises as you walk out.'),
        if (s.fame.nicks.lastOrNull case final d? when s.run!.played.isEmpty || s.run!.round == s.run!.rounds - 1)
          tr('「${s.fame.wordsOf(s, d, d.nick!)}」と、客席から声が飛ぶ。', '"${s.fame.wordsOf(s, d, d.nick!)}!" someone calls from the stands.'),
        if (s.cheered) tr('母が、客席で見ている。', 'Mom is in the stands.'),
        if (s.loveHere) s.voice(s.love!, s.kidAge >= 2 ? const Say('{n}と{kid}が、客席にいる。', '{n} and {kid} are in the stands.') : const Say('{n}が、客席にいる。', '{n} is in the stands.')),
      ];

  void _openMatch(Season s) {
    final m = s.newMatch()..onMove = () => widget.save(s), r = s.run!, venue = venueOf(r.event, fans: s.memory?.loved ?? false);
    // 決勝を勝ったときだけ。毎試合では、顔が軽くなる
    final cheer = r.round == r.rounds - 1 ? cheerOf(s, venue, r.event.surface) : null;
    final route = MaterialPageRoute<void>(builder: (_) => MatchScreen(m, venue: venue, ritual: s.ritual?.move, cheer: cheer, onFinished: () => _do(() => s.play(m))));
    setState(() => _playing = true);
    Navigator.of(context).push(route);
    route.completed.then((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  List<Widget> _runResult(Season s) {
    final r = s.run!;
    return [
      if (s.marked case final m? when m.kind != Memory.settled)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(m.loved ? tr('この町は、あなたの名前を忘れない。', 'This town won\'t forget your name.') : tr('この町のことは、しばらく忘れられそうにない。', 'You won\'t forget this town for a while.'), style: bold(16, blueColor)),
        ),
      if (s.fame.heard case (final who, final what))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(who.ja.isEmpty ? '$what' : tr('$who「$what」', '$who: "$what"'), style: const TextStyle(fontSize: 16, height: 1.7)),
        ),
      if (!r.champion) Text(tr('${r.outAt}で敗退', 'Out: ${r.outAt}'), style: bold(26, redColor)),
      const SizedBox(height: 6),
      _line(tr('順位の点', 'Ranking points'), '+${r.points}'),
      if (!s.junior) _line(tr('賞金', 'Prize money'), '+${_usd(r.prize)}'),
      _line(tr('${_ladder(s).ja}の順位', '${_ladder(s).en} ranking'), tr('${_rank(s.rankBefore)} → ${_rank(s.rank)}', '${s.rankBefore} → ${s.rank}')),
      if (s.rank > s.rankBefore) Text(tr('去年のこの月の点が消え、順位が下がった。', 'Last year\'s points for this month dropped off.'), style: _note),
      if (s.pain case final b?)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
              s.out > 0
                  ? tr('${b.label}を痛めた。しばらく大会に出られない。', 'You hurt your ${b.label}. No events for a while.')
                  : tr('${b.label}に違和感がある。', 'Something feels wrong in your ${b.label}.'),
              style: bold(15, redColor)),
        ),
    ];
  }

  // ---- 年の終わり ----

  Widget _endView(Season s) {
    final word = s.rank == 1
        ? tr('世界でいちばん上に、あなたの名前がある。', 'Your name is at the very top of the world.')
        : s.rank <= 10
        ? tr('世界の10人に、あなたがいる。', 'You\'re one of the ten best in the world.')
        : s.rank <= Wall.slamMain.rank
        ? tr('4大大会の本戦に、予選なしで立てる場所にいる。', 'You walk straight into the grand slams.')
        : s.rank <= Tier.t250.mainRank
        ? tr('ツアーの本戦に、予選なしで出られる所まで来た。', 'You have earned direct entry to tour events.')
        : s.rank <= Wall.slamQualifying.rank
            ? tr('4大大会の予選に手が届いた。来年が楽しみだ。', 'Grand slam qualifying is within reach. Next year looks bright.')
            : s.rank < s.since[6]
                ? tr('少しずつ、世界が近づいている。', 'Step by step, the world is getting closer.')
                : s.age < 28
                    ? tr('壁は厚かった。それでも、まだ${s.age}歳だ。', 'The tour hit back hard. But you\'re only ${s.age}.')
                    : tr('順位は下がった。それでも、まだコートに立っている。', 'The ranking slipped. But you\'re still on court.');
    return page(
      key: const ValueKey('end'),
      banner: Scenery(s.trophies.isNotEmpty ? 'fist' : stageArt,
          title: tr('${s.age}歳の1年が終わった', 'Your year at ${s.age} is over'), sub: word, tall: true, alignment: Alignment(0, s.trophies.isNotEmpty ? -.75 : .3)),
      bottom: [NextButton(tr('${s.age + 1}歳の1年へ', 'On to age ${s.age + 1}'), () => _do(() {
              s.nextYear();
              _place = _Place.home;
              _practice = null;
            }))],
      children: [
        Text(tr('世界の順位', 'World ranking'), style: bold(16)),
        Text('${s.since[6]} → ${s.rank}', style: digits(56, s.rank < s.since[6] ? blueColor : redColor)),
        const SizedBox(height: 8),
        ..._news(s),
        if (s.aim case final a?) _line(tr('来年の目標', 'Next year'), '${a.label}'),
        if (s.nextCoach case final c?) _line(tr('来年組む人', 'Coach next year'), '${c.label}'),
        _line('${s.goalLabel}', s.goalMet ? tr('達成', 'Reached') : tr('届かず', 'Missed')),
        _line(tr('今年いちばんの順位', 'Best ranking'), _rank(s.yearBest)),
        _line(tr('出た大会', 'Events played'), '${s.events - s.since[3]}'),
        _line(tr('勝敗', 'Record'), tr('${s.wins - s.since[0]}勝 ${s.losses - s.since[1]}敗', '${s.wins - s.since[0]}-${s.losses - s.since[1]}')),
        _line(tr('ノアとの通算', 'All-time against Noa'), tr('${s.lifeRival.$1}勝 ${s.lifeRival.$2}敗', '${s.lifeRival.$1}-${s.lifeRival.$2}')),
        _line(tr('稼いだお金', 'Earned'), _usd(s.earned - s.since[4])),
        _line(tr('使ったお金', 'Spent'), _usd(s.spent - s.since[5])),
        _line(tr('残高', 'Balance'), _usd(s.money)),
        const SizedBox(height: 18),
        Text(tr('トロフィーの棚', 'Trophy shelf'), style: bold(18)),
        if (s.trophies.length > 6) Text(tr('全部で${s.trophies.length}個。新しいものから', '${s.trophies.length} in all, newest first'), style: _note),
        if (s.trophies.isEmpty && s.minorTitles == 0) Text(tr('まだ空っぽ。最初の1つを待っている。', 'Still empty, waiting for the first one.'), style: _note),
        for (final t in s.trophies.reversed.take(6))
          Row(children: [const Icon(Icons.emoji_events, color: Color(0xffc79a1e)), const SizedBox(width: 8), Expanded(child: Text('$t', style: bold(16)))]),
        if (s.minorTitles > 0) Text(tr('合間の大会の優勝：${s.minorTitles}回', 'Titles in between: ${s.minorTitles}'), style: _note),
        const SizedBox(height: 18),
        ..._timeline(s),
        const SizedBox(height: 18),
        Text(tr('特性', 'Traits'), style: bold(18)),
        if (s.knacks.isEmpty) Text(tr('まだ無い。試合で起きたことで付く。', 'None yet. They come from what happens in matches.'), style: _note),
        for (final k in s.knacks)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                color: k.good ? const Color(0xff2470ba) : const Color(0xffb4532a),
                child: Text('${k.label}', style: bold(13)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text('${k.note}', style: _note)),
            ]),
          ),
        const SizedBox(height: 18),
        Text(tr('能力（${s.style.label}）', 'Abilities (${s.style.label})'), style: bold(18)),
        for (final a in Ability.values)
          ...[
            _line('${a.label}$_dot${tr('伸び', 'Growth')} ${_talent(s, a)}', '${s.abilities[a.index]}'),
            Padding(
              padding: const EdgeInsets.only(left: 10, bottom: 6),
              child: Text([for (final f in Facet.inside(a)) '${f.label} ${s.facet(f)}$_dot${f.when}'].join('\n'), style: _note),
            ),
          ],
        const SizedBox(height: 10),
        Text(tr('必殺技', 'Specials'), style: bold(18)),
        for (final x in s.signatures)
          _line('${x.arts[s.stageOf(x)]}$_dot${x.label}',
              s.stageOf(x) == 2 ? tr('極めた', 'Mastered') : tr('進化まで ${Shot.steps[s.stageOf(x)] - (s.mastery[x] ?? 0)}回', '${Shot.steps[s.stageOf(x)] - (s.mastery[x] ?? 0)} to evolve')),
      ],
    );
  }
}

/// 本拠地のひとこと。1つだけ出し、押すと次の話へ。
class _Says extends StatefulWidget {
  const _Says(this.lines, {super.key});
  final List<InlineSpan> lines;

  @override
  State<_Says> createState() => _SaysState();
}

class _SaysState extends State<_Says> {
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final n = widget.lines.length, at = _at % n;
    return Semantics(
      button: n > 1,
      child: Material(
        color: const Color(0xcc0a2036),
        child: InkWell(
          onTap: n < 2 ? null : () => setState(() => _at = at + 1),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
            decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xff8fe0ff), width: 4))),
            child: Row(children: [
              Expanded(child: Text.rich(widget.lines[at], style: const TextStyle(height: 1.35))),
              if (n > 1) ...[
                const SizedBox(width: 8),
                Text('${at + 1}/$n', style: digits(15, const Color(0xffb9d3e8))),
                const Icon(Icons.chevron_right, color: Color(0xffb9d3e8), size: 20),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// 対戦の前の、斜めの仕切り。
class _Half extends CustomClipper<Path> {
  const _Half({required this.upper});
  final bool upper;

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    return Path()
      ..addPolygon(
          upper ? [Offset.zero, Offset(w, 0), Offset(w, h * .68), Offset(0, h)] : [Offset(0, h * .335), Offset(w, h * .05), Offset(w, h), Offset(0, h)], true);
  }

  @override
  bool shouldReclip(_Half old) => false;
}
