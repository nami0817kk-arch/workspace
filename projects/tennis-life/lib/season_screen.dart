import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'after_view.dart';
import 'calendar_view.dart';
import 'cast.dart';
import 'book_view.dart';
import 'game/data.dart';
import 'game/draw.dart';
import 'game/season.dart';
import 'house_view.dart';
import 'l10n.dart';
import 'lesson_view.dart';
import 'log_view.dart';
import 'match_screen.dart';
import 'menu_view.dart';
import 'pass_view.dart';
import 'people_view.dart';
import 'stage.dart';
import 'talk_view.dart';
import 'tally_view.dart';
import 'ui.dart';
import 'zukan_view.dart';
import 'retire_view.dart';
import 'world_view.dart';
import 'year_view.dart';

String _usd(int v) => '\$${'$v'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}';
String _rank(int r) => tr('$r位', 'No. $r');
String get _dot => tr('・', ' · ');

String _month(int m) => '${monthName(m)}';

/// 町や人にまつわるひとこと。左に水色の線。
Widget _ribbon(String text, {double size = 17, int back = 0x330c1012}) => Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(12, 5, 10, 5),
      decoration: BoxDecoration(color: Color(back), border: const Border(left: BorderSide(color: Color(0xffb7cbc3), width: 4))),
      child: Text(text, style: bold(size, Colors.white).copyWith(height: 1.35)),
    );

const _note = TextStyle(fontSize: 14, color: subColor, height: 1.45);

/// 予定を決めるあいだにいる所。本拠地で練習を決めてから、大会へ向かう。
enum _Place { home, raise, arts, practice, events, log, world, house, calendar, book, town }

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

  /// 自分で組んだ練習。null ならコーチの案。[_set] は、この回の組み方を決めたか。
  List<Drill>? _menu;
  bool _set = false;

  /// 能力アップで始めから開く能力。[_raising] は大会の結果からの続き、[_arts] はそこで必殺技を見ているか。
  Ability? _raise;
  bool _raising = false, _arts = false;

  void _unplan() {
    _menu = null;
    _set = false;
    _custom = null;
  }

  /// 大会 [e] に向かうときの、練習の組み方と、コーチの案。
  (List<Drill>, List<Drill>) _drills(Season s, Event? e, List<Fair> picks) {
    final coach = s.coachMenu(s.framesFor(e, picks));
    return (refit(s, _menu ?? coach, coach), coach);
  }

  /// 自分で組み直した予定。null ならコーチの案。[_from] は、予定の画面から戻る所。
  List<Fair>? _custom;
  _Place _from = _Place.home;

  /// いまの回の予定。最後の1つが、自分で戦う大会。[main] を渡すと、それを軸にした予定。
  List<Fair> _picks(Season s, {Event? main}) {
    if (s.junior || s.finished) return const [];
    final mine = _custom, all = mine != null && (main == null || mine.lastOrNull?.event == main) ? mine : s.draft(s.slot, main: main);
    return all;
  }

  /// 選べる大会。予定で別の大会を軸にしたら、それも並べる。
  List<Event> _choices(Season s) => switch (_custom?.lastOrNull?.event) { final e? when !s.stops.contains(e) => [e, ...s.stops], _ => s.stops };

  void _openEvents(Season s) {
    final all = _choices(s), mine = _custom, main = mine != null ? mine.lastOrNull?.event : s.junior ? all.first : s.advised(s.slot);
    // 予定を空にしたら、大会に出ない1枚から
    _poster = main != null ? all.indexOf(main) : mine != null ? all.length : 0;
    _place = _Place.events;
  }

  void _openPlan(_Place from) => setState(() {
        _from = from;
        _place = _Place.calendar;
      });

  /// 見ている大会。最後の1枚は、出ずに仕事をする。
  int _poster = 0;

  /// 大会を決めたあと、その週まで進む場面を見せるか。
  bool _passing = false;
  bool _withCoach = false, _withTrainer = false, _mine = false;

  /// 選びかけの、来年の目標。
  Aim? _aim;

  @override
  void dispose() {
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
          picks: _picks(s),
          onPick: (p) => setState(() => _custom = p),
          onBack: () => setState(() => _from == _Place.events ? _openEvents(s) : _place = _from)), _Place.raise => RaiseView(s, open: _raise, change: _do, onBack: () => _go(_Place.home), onArts: () => _go(_Place.arts), done: tr('終わる', 'Done'), onDone: () => _go(_Place.home)), _Place.arts => ArtsView(s, change: _do, onBack: () => _go(_Place.raise)), _Place.world => WorldView(s, onBack: () => _go(_Place.home)), _Place.log => LogView(s, onBack: () => _go(_Place.home), onAbility: _goRaise), _Place.house => HouseView(s, onBack: () => setState(() => _place = _Place.home), change: _do, usd: _usd), _Place.book => NotebookView(s, onBack: () => setState(() => _place = _Place.home)), _Place.town => TownView(s, onBack: () => setState(() => _place = _Place.home)) };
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
                    colors: [Color(0x330c1012), Color(0x000c1012), Color(0xd90c1012)],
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
                          .copyWith(height: 1.12, shadows: const [Shadow(color: Color(0x990c1012), blurRadius: 14, offset: Offset(0, 2))])),
                  const SizedBox(height: 8),
                  Text(s == null ? tr('16歳の春から、最後の1球まで。', 'From the spring you turn 16 to your very last ball.') : s.junior ? tr('${s.atFork ? 16 : s.age}歳。まだ、誰も名前を知らない。', 'Age ${s.atFork ? 16 : s.age}. Nobody knows your name yet.') : tr('${s.age}歳、プロ${s.year + 1}年目。', 'Age ${s.age}. Year ${s.year + 1} as a pro.'),
                      style: bold(16, Colors.white).copyWith(shadows: const [Shadow(color: Color(0xcc0c1012), blurRadius: 10)])),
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
                      _unplan();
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
                _unplan();
              }))],
        children: [
          Text(tr('${_ladder(s).ja}の順位', '${_ladder(s).en} ranking'), style: bold(16)),
          Text(_rank(s.rank), style: digits(56, blueColor)),
          const SizedBox(height: 8),
          _line(tr('背', 'Height'), '${s.height.round()}cm'),
          _line(tr('勝敗', 'Record'), tr('${s.wins - s.since[0]}勝 ${s.losses - s.since[1]}敗', '${s.wins - s.since[0]}-${s.losses - s.since[1]}')),
          _line(tr('ノアとの通算', 'All-time against Noa'), tr('${s.rivalWins}勝 ${s.rivalLosses}敗', '${s.rivalWins}-${s.rivalLosses}')),
          for (final t in s.trophies)
            Row(children: [const Icon(Icons.emoji_events, color: Color(0xffb08a3c)), const SizedBox(width: 8), Expanded(child: Text('$t', style: bold(16)))]),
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

  /// 本拠地で読めること。起きたこと → 期限のあること → 人のひとこと → 季節 → 目標の順。
  List<(String?, String)> _says(Season s) {
    final w = wordToday(s);
    return [
      for (final n in _newsLines(s)) (null, n),
      if (s.grounded > 0) (null, tr('次の大会はお休み。成績を取り戻す', 'No tournament this time. Bring your grades back')),
      if (s.deal case final d?) (tr('契約', 'Sponsor'), tr('あと${d.until - s.now}回のうちに${d.target}位', 'No. ${d.target} within ${d.until - s.now} stops')),
      ('${s.nameOf(w.who)}', w.who == Who.noa ? rivalVoice('${w.say}') : s.voice(w.who, w.say)),
      // 季節の変わり目だけ
      if (s.newPhase) (null, '${Phase.of(s.month).note}'),
      if (s.farewell) (null, tr('最後の1年', 'Your final year')),
      if (!s.junior) (tr('目標', 'Goal'), '${s.goalLabel}${s.goalMet ? tr('（達成）', ' (done)') : ''}'),
      if (s.defending > 0) (tr('消える点', 'Dropping'), tr('この回で、去年の${s.defending}点が消える', '${s.defending} points from last year drop off this time')),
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
        decoration: BoxDecoration(color: const Color(0xffe7e8e4), borderRadius: BorderRadius.circular(3)),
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

  /// 順位・点・壁の一覧。
  void _aboutRank(Season s) => sheet(context, tr('順位と点', 'Ranking and points'), (context) => [
        Pair(tr('${_ladder(s).ja}の順位', '${_ladder(s).en} ranking'), _rank(s.rank)),
        Pair(tr('いまの点', 'Points'), '${s.points}'),
        Pair(tr('最高順位', 'Best ranking'), _rank(s.bestRank)),
        Item(tr('世界の選手を見る', 'See the world players'), tail: const [Icon(Icons.chevron_right, size: 18, color: subColor)], onTap: () {
          Navigator.pop(context);
          _go(_Place.world);
        }),
        if (s.defending > 0) Pair(tr('この回で消える、去年の点', 'Last year\'s points dropping off'), '−${s.defending}', color: redColor),
        if (!s.junior) ...[
          Head(tr('出られるようになる順位', 'What each ranking opens')),
          for (final w in Wall.values) Pair('${w.label}', s.rank <= w.rank ? tr('${w.rank}位・届いた', 'No. ${w.rank}, reached') : tr('${w.rank}位・あと約${w.gap(s.points)}点', 'No. ${w.rank}, about ${w.gap(s.points)} pts'), color: s.rank <= w.rank ? blueColor : null),
        ],
      ]);

  void _aboutBody(Season s) => sheet(context, tr('体と調子', 'Body and form'), (context) => [
        Pair(tr('体', 'Body'), '${s.load.label}', color: s.load.index >= Load.heavy.index ? redColor : null),
        Item(tr('重い・限界のときは、練習が身につきにくく、体を痛めやすい。ストレッチと完全休養で抜ける', 'When it is heavy or spent, practice sinks in less and you get hurt more easily. Stretching and full rest bring it back')),
        Pair(tr('調子', 'Form'), _form(s), color: s.form <= -.8 ? redColor : s.form >= .8 ? blueColor : null),
        Item(tr('勝つと上がり、早い負けが続くと下がる', 'Winning lifts it, early losses in a row lower it')),
        if (s.flaw case final f?) Pair(tr('課題', 'Flaw'), '${flawOf(f)}', color: redColor),
        if (s.pain case final p?) Pair(tr('痛む所', 'Pain'), '${p.label}', color: redColor),
      ]);

  void _aboutMoney(Season s) => sheet(context, tr('お金', 'Money'), (context) => [
        Pair(tr('残高', 'Balance'), _usd(s.money)),
        Pair(tr('1回ごとの生活費', 'Living costs per stop'), '−${_usd(Season.living)}'),
        if (s.coach.salary > 0) Pair(tr('コーチの給料', 'Coach\'s salary'), '−${_usd(s.coach.salary)}'),
        Pair(tr('今年 稼いだ', 'Earned this year'), _usd(s.earned - s.since[4])),
        Pair(tr('今年 使った', 'Spent this year'), _usd(s.spent - s.since[5])),
        if (s.deal case final d?) Pair(tr('契約', 'Sponsor'), tr('あと${d.until - s.now}回のうちに${d.target}位', 'No. ${d.target} within ${d.until - s.now} stops')),
      ]);

  void _aboutNoa(Season s) => openPro(context, s, s.noaPro, more: [
        if (s.junior) Pair(tr('いまの順位', 'Ranking'), _rank(s.rivalRank)),
        if (s.noaSaw case final c?) Item(tr('あなたの「${c.label}」を覚えた。次は、それに強い手で来る', 'Knows your ${c.label} game now, and will come with an answer to it')),
        if (s.noaRead case final x?) Item(tr('「${x.arts[s.stageOf(x)]}」を見切っている', 'Can read your ${x.arts[s.stageOf(x)]}')),
        if (s.noaFire >= 2) Item(tr('負けが続いて、燃えている', 'Burning after losing to you')),
      ]);

  void _go(_Place p) => setState(() => _place = p);
  void _goRaise([Ability? a]) => setState(() {
        _raise = a;
        _place = _Place.raise;
      });

  /// 寄り道。行かなくても先へ進める。
  void _others(Season s) {
    final life = !s.junior && s.lifeAt != s.now, book = s.bookSeen < factsKnown(s), town = s.townSeen != townOf(s).mark;
    String fresh(bool on) => on ? tr('新しいことがある', 'Something new') : '';
    sheet(context, tr('その他', 'More'), (context) {
      Item row(String key, String title, String note, bool on, VoidCallback go) => Item(title, key: ValueKey(key), strong: true, note: note, tail: [Text(fresh(on), style: thick(12, blueColor)), const Icon(Icons.chevron_right, size: 18, color: subColor)], onTap: () {
            Navigator.pop(context);
            go();
          });
      return [
        row('other_world', tr('世界の選手', 'World players'), tr('順位・戦い方・弱い所・対戦成績', 'Ranking, game plans, weak spots, head-to-head'), false, () => _go(_Place.world)),
        if (!s.junior)
          row('other_house', tr('家へ', 'Go home'), tr('家具・車・思い出の棚・服とラケット', 'Furniture, cars, keepsakes, clothes and racket'), life, () => _do(() {
                s.comeHome();
                _place = _Place.house;
              })),
        row('other_book', tr('手帳', 'People'), tr('出会った人と、見た場面', 'The people you met and the scenes you saw'), book, () => _do(() {
              s.bookSeen = factsKnown(s);
              _place = _Place.book;
            })),
        row('other_town', tr('町', 'Town'), tr('育った町を歩く', 'Walk around your home town'), town, () => _do(() {
              s.townSeen = townOf(s).mark;
              _place = _Place.town;
            })),
      ];
    });
  }

  Widget _homeView(Season s) {
    final wall = s.wall, picks = _picks(s), main = picks.lastOrNull;
    final menu = _drills(s, s.junior ? s.stops.first : main?.event, picks).$1, tips = s.tips;
    final up = Facet.values.where(s.canRaise).length, first = s.junior ? s.stops.first : main?.event;
    void events() => setState(() => _openEvents(s));
    final top = {for (final d in menu) if (d != Drill.special) '${d.label}'}.take(3).join(tr('・', ', '));
    Widget step(int i, String title, String note, VoidCallback go) {
      final now = i == (_set ? 1 : 0), done = i == 0 && _set;
      return Item(title, key: ValueKey('step$i'), strong: true, note: note, now: now, onTap: go, tail: [
        Text(done ? tr('済み', 'Done') : now ? tr('いまここ', 'Now') : i == 2 ? tr('いつでも', 'Any time') : tr('このあと', 'Next'), style: thick(12, done ? dimText : now ? sunColor : dimText)),
      ]);
    }

    return board(
      key: ValueKey('home${s.now}'),
      dark: true,
      head: SizedBox(
        height: 104,
        child: Stack(children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(widthFactor: .38, heightFactor: 1, child: fadeLeft(art(kidLook ? 'line' : 'cover', alignment: const Alignment(0, .3)))),
            ),
          ),
          Positioned.fill(
            child: InkWell(
              onTap: () => _aboutRank(s),
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, 8, min(560, MediaQuery.sizeOf(context).width) * .27, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(tr('${s.age}歳 ${_month(s.month)}・${Phase.of(s.month).label}', 'Age ${s.age}, ${_month(s.month)} · ${Phase.of(s.month).label}'), style: const TextStyle(fontSize: 12, color: dimText)),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('${s.rank}', style: digits(38, Colors.white)),
                        Padding(padding: const EdgeInsets.only(bottom: 3, left: 2), child: Text(tr('位（${_ladder(s)}・最高${s.bestRank}位）', ' ${_ladder(s)}, best ${s.bestRank}'), style: const TextStyle(fontSize: 12))),
                      ]),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                        [
                          tr('${s.points}点', '${s.points} pts'),
                          if (wall != null) tr('${wall.label}まであと約${wall.gap}点', '${wall.gap} to ${wall.label}'),
                        ].join(_dot),
                        style: const TextStyle(fontSize: 12)),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
      bottom: [
        _set ? NextButton(tr('大会を選ぶ', 'Choose an event'), events) : NextButton(tr('練習を決める', 'Set your practice'), () => _go(_Place.practice)),
        const SizedBox(height: 8),
        Row(spacing: 6, children: [
          Expanded(child: Flat(tr('能力', 'Raise'), _goRaise, key: const ValueKey('tab_raise'))),
          Expanded(child: Flat(tr('予定', 'Plan'), () => _openPlan(_Place.home), key: const ValueKey('tab_plan'))),
          Expanded(child: Flat(tr('記録', 'Records'), () => _go(_Place.log), key: const ValueKey('tab_log'))),
          Expanded(child: Flat(tr('その他', 'More'), () => _others(s), key: const ValueKey('tab_other'))),
        ]),
      ],
      children: [
        Chips([
          (tr('調子', 'Form'), _form(s), s.form >= .8 ? paleColor : s.form <= -.8 ? warnColor : null, () => _aboutBody(s)),
          (tr('体', 'Body'), '${s.load.label}', s.load.index >= Load.heavy.index ? warnColor : null, () => _aboutBody(s)),
          s.junior ? (tr('背', 'Height'), '${s.height.round()}cm', null, null) : (tr('お金', 'Money'), _usd(s.money), s.money < 2000 ? warnColor : null, () => _aboutMoney(s)),
          (tr('今年', 'This year'), tr('${s.wins - s.since[0]}勝${s.losses - s.since[1]}敗', '${s.wins - s.since[0]}-${s.losses - s.since[1]}'), null, () => _go(_Place.log)),
          if (s.noaPlays && s.noaAround) (tr('ノア', 'Noa'), _rank(s.rivalRank), s.rivalRank < s.rank ? warnColor : null, () => _aboutNoa(s)),
        ]),
        Head(tr('今月やること', 'This month')),
        step(0, tr('練習', 'Practice'), _set ? tr('決めた：$top ほか・${menu.length}枠', 'Set: $top and more, ${menu.length} sessions') : tr('案：$top ほか・${menu.length}枠', 'Plan: $top and more, ${menu.length} sessions'), () => _go(_Place.practice)),
        step(
            1,
            tr('大会', 'Event'),
            first == null
                ? tr('今回は大会に出ない', 'No event this time')
                : s.junior
                    ? tr('${s.stops.length}つから選ぶ：${[for (final e in s.stops) e.title].join('・')}', 'Pick one: ${[for (final e in s.stops) e.title].join(', ')}')
                    : tr('${first.title}（${main!.at + 1}週目・${first.surface.label}）見込み ${_odds(s, first).$1}', '${first.title} (week ${main.at + 1}, ${first.surface.label}), outlook: ${_odds(s, first).$1}'),
            events),
        step(2, tr('能力アップ', 'Raise abilities'), up == 0 ? tr('いまのポイントで上げられるものは無い', 'Nothing to raise yet') : tr('$upか所上げられる・おすすめ ${[for (final f in tips) f.label].join('・')}', '$up ready, try ${[for (final f in tips) f.label].join(', ')}'), _goRaise),
        Head(tr('能力', 'Abilities'), tr('今年の伸び', 'gain this year')),
        for (var i = 0; i < Ability.values.length; i += 2)
          Row(children: [
            for (final a in [Ability.values[i], Ability.values[i + 1]]) ...[
              if (a.index.isOdd) const SizedBox(width: 16),
              Expanded(child: _abilityCell(s, a)),
            ],
          ]),
        Head(tr('ためたポイント', 'Your points')),
        Stock(s),
        Head(tr('このあとの予定', 'Coming up')),
        if (s.junior && s.way == Way.academy) Pair(tr('いまのコート', 'Your court'), tr('第${s.court}コート', 'Court ${s.court}')),
        if (s.junior && s.way == Way.school) Pair(tr('団体戦の3人', 'Your team of three'), _team(s)),
        for (final f in picks)
          Item('${f.event.title}', strong: f == main, note: ['${dateOf(dayOf(startOf(s.slot) + f.at))}${tr('〜', '')}', '${f.event.tier.label}', '${f.event.surface.label}'].join(_dot), tail: [Text(f == main ? tr('自分で戦う', 'You play') : tr('結果だけ', 'Result only'), style: const TextStyle(fontSize: 12, color: dimText))]),
        if (s.slot + 1 < s.months.length)
          Pair(tr('次は${_month(s.months[s.slot + 1].$1)}', 'Next: ${_month(s.months[s.slot + 1].$1)}'), '${Phase.of(s.months[s.slot + 1].$1).label}'),
        Head(tr('ひとこと', 'Today')),
        for (final (who, text) in _says(s))
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: dimLine))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (who != null) SizedBox(width: 64, child: Text(who, style: thick(12.5, paleColor))),
              Expanded(child: Text(text)),
            ]),
          ),
      ],
    );
  }

  Widget _abilityCell(Season s, Ability a) {
    final up = s.abilities[a.index] - s.yearFrom[a.index], bad = s.flaw == a;
    return Semantics(
      button: true,
      child: InkWell(
        key: ValueKey('home_${a.name}'),
        onTap: () => _goRaise(a),
        child: Container(
          height: 32,
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: dimLine))),
          child: Row(children: [
            Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(bad ? tr('${a.label}（課題）', '${a.label} (flaw)') : '${a.label}', style: TextStyle(color: bad ? warnColor : null)))),
            const SizedBox(width: 6),
            Text('${s.abilities[a.index]}', style: digits(17, Colors.white)),
            SizedBox(width: 28, child: Text(up == 0 ? '' : '${up > 0 ? '+' : '−'}${up.abs()}', textAlign: TextAlign.end, style: thick(12, up > 0 ? paleColor : warnColor))),
          ]),
        ),
      ),
    );
  }

  /// 大会 [e] の1回戦（予選からなら予選）の見込みと、その色。
  (String, Color) _odds(Season s, Event e) => oddsWord(s.oddsOf(e, s.canEnter(e) && !s.inMain(e) && e.tier.qualifying.isNotEmpty ? e.tier.qualifying.first : e.tier.main.first));

  /// 団体戦の3人のまとまり。
  String _team(Season s) => switch (s.bondOf(Who.trainer)) { >= 6 => tr('ひとつ', 'As one'), >= 3 => tr('声が出てきた', 'Louder'), _ => tr('まだばらばら', 'Shy') };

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

  Widget _practiceView(Season s) {
    final picks = _picks(s), main = picks.lastOrNull?.event;
    final (menu, coach) = _drills(s, s.junior ? s.stops.first : main, picks);
    return MenuView(
      s,
      menu: menu,
      coach: coach,
      weeks: s.weeksAt(s.slot, picks: s.junior ? null : picks),
      picks: picks,
      notes: _notes(s, s.themeOf(menu)),
      onMenu: (m) => setState(() => _menu = m),
      change: _do,
      onPlan: () => _openPlan(_Place.practice),
      onDone: () => setState(() {
        _menu = menu;
        _set = true;
        _place = _Place.home;
      }),
      onBack: () => _go(_Place.home),
    );
  }

  /// 組み方の中心 [p] で、近づくこと。
  List<(String, bool)> _notes(Season s, Practice p) => [
        if (p == Practice.flaw) (tr('課題「${flawOf(s.flaw!)}」に取り組む。残り${s.flawLeft}', 'Working on your flaw: ${flawOf(s.flaw!)}. ${s.flawLeft} to go'), true),
        if (p.abilities.where((a) => s.targetOf(a) != null).firstOrNull case final a?) (tr('次は「${s.targetOf(a)}」${_near(s.nearOf(a))}', 'Next: ${s.targetOf(a)} (${_near(s.nearOf(a))})'), true),
        if (s.schemeOf(p) case final c? when !s.polished(c))
          (
            s.knows(c)
                ? tr('試合の手「${c.label}」が得意になるまで：${_near(s.craftNear(c))}', 'Mastering ${c.label}: ${_near(s.craftNear(c))}')
                : s.wanted?.$2 == c
                    ? tr('前に負けた「${s.wanted!.$1.label}」に勝てる手「${c.label}」を覚えるまで：${_near(s.craftNear(c))}', 'Learning ${c.label}, the answer to the ${s.wanted!.$1.label} that beat you: ${_near(s.craftNear(c))}')
                    : tr('試合の手「${c.label}」を覚えるまで：${_near(s.craftNear(c))}', 'Learning ${c.label}: ${_near(s.craftNear(c))}'),
            true
          ),
        ?_sense(s, p),
      ];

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

  // ---- 大会選び ----

  Widget _eventView(Season s) {
    final all = _choices(s), e = _poster < all.length ? all[_poster] : null;
    final enter = e == null || s.canEnter(e), coach = e != null && _withCoach && s.coachCan(e), trainer = e != null && _withTrainer && s.trainerCan(e);
    final asks = e != null && s.mustAsk(e), pays = e == null || s.canPay(e, coach: coach, trainer: trainer);
    return board(
      key: ValueKey('events${s.now}'),
      title: tr('大会を選ぶ', 'Choose an event'),
      onBack: () => _go(_Place.home),
      bottom: [
        NextButton(
          asks
              ? tr('母に頼む', 'Ask Mom')
              : !enter
                  ? s.grounded > 0 ? tr('今は出られない', 'Not this time') : tr('まだ出られない', 'Not eligible yet')
                  : !pays
                      ? tr('お金が足りない', 'Not enough money')
                      : e == null
                          ? s.schooled ? tr('机に向かって次の月へ', 'Study and move on') : s.junior ? tr('1日休んで次の月へ', 'Take a day off and move on') : tr('仕事をして次の月へ', 'Work and move on')
                          : tr('${e.title}に出る', 'Enter the ${e.title}'),
          asks
              ? () => _do(s.askMother)
              : !enter || !pays
                  ? null
                  : () => _do(() {
                        final sides = [if (e != null) for (final f in _picks(s, main: e)) if (f.event != e) f];
                        final menu = _drills(s, e, e == null || s.junior ? const [] : [...sides, s.fairOf(e)]).$1;
                        s.plan(s.themeOf(menu), e, menu: menu, sides: s.junior || e == null ? null : sides, withCoach: coach, withTrainer: trainer, mine: _mine);
                        _place = _Place.home;
                        _unplan();
                        _passing = e != null && !s.junior && !MediaQuery.disableAnimationsOf(context);
                        _withCoach = _withTrainer = false;
                      }),
        ),
      ],
      children: [
        const SizedBox(height: 10),
        for (final (i, x) in all.indexed) _eventCard(s, i, x),
        _jobCard(s, all.length),
        if (e != null) ..._eventMore(s, e),
      ],
    );
  }

  /// 縦に並ぶ1枚。左に小さい絵。選ぶと金の枠。
  Widget _card(int i, String image, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          button: true,
          selected: i == _poster,
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(side: BorderSide(color: i == _poster ? sunColor : lineColor, width: i == _poster ? 2.5 : 1)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('event$i'),
              onTap: () => setState(() => _poster = i),
              child: Row(children: [
                SizedBox(width: 72, height: 92, child: art(image)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _eventCard(Season s, int i, Event e) {
    final (word, color) = _odds(s, e);
    final was = s.log.where((l) => l.title.ja == e.title.ja).lastOrNull, open = s.canEnter(e);
    const small = TextStyle(fontSize: 11.5, color: subColor, height: 1.4);
    return _card(i, fairArt(e), [
      Row(children: [
        Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('${e.title}', style: thick(14)))),
        const SizedBox(width: 8),
        Text(open ? word : tr('出られない', 'closed'), style: thick(13, open ? color : redColor)),
      ]),
      Text(['${e.tier.label}', '${e.surface.label}', if (e.tier != Tier.finals) tr('${1 << e.tier.main.length}人', '${1 << e.tier.main.length} players'), if (open && !s.inMain(e) && !s.junior) tr('予選から', 'via qualifying')].join(_dot), style: small),
      Text([if (!s.junior) tr('費用 ${_usd(s.costOf(e))}', 'cost ${_usd(s.costOf(e))}'), tr('優勝 ${e.tier.points.last}点', 'win: ${e.tier.points.last} pts'), was == null ? tr('初出場', 'first time') : tr('前回 ${was.result}', 'last time: ${was.result}')].join(_dot), style: small),
      for (final w in s.reasonsFor(e)) Text('$w', style: const TextStyle(fontSize: 12.5, height: 1.4)),
    ]);
  }

  Widget _jobCard(Season s, int i) {
    const small = TextStyle(fontSize: 11.5, color: subColor, height: 1.4);
    return _card(i, s.junior ? 'shoe' : 'cal_home', [
      Text(s.junior ? (s.schooled ? tr('机に向かう日', 'Study day') : tr('ラケットを持たない日', 'A day without a racket')) : tr('練習相手の仕事', 'Work as a hitting partner'), style: thick(14)),
      Text(tr('大会に出ない・試合の疲れがたまらない', 'Skip the events · no match fatigue'), style: small),
      if (!s.junior) ...[
        Text(tr('仕事で +${_usd(Season.jobPay)}', 'You earn +${_usd(Season.jobPay)}'), style: const TextStyle(fontSize: 12.5, height: 1.4)),
        Text(tr('生活費${s.coach.salary > 0 ? 'と給料' : ''} ${_usd(Season.living + s.coach.salary)} は、どちらでもかかる', 'Living costs${s.coach.salary > 0 ? ' and salary' : ''} of ${_usd(Season.living + s.coach.salary)} apply either way'), style: small),
      ] else
        Text(s.schooled ? tr('たまった宿題が片づき、母の顔がほっとする', 'The homework gets done and Mom looks relieved') : tr('洗濯をして、家に手紙を書く', 'You do the laundry and write home'), style: const TextStyle(fontSize: 12.5, height: 1.4)),
    ]);
  }

  /// 選んだ大会の、くわしいこと。
  List<Widget> _eventMore(Season s, Event e) {
    final fit = s.junior ? 0 : s.style.on(e.surface), n = e.tier.main.length;
    final (low, high) = s.matchGuess(e.tier);
    final picks = s.junior || !s.canEnter(e) ? const <Fair>[] : _picks(s, main: e);
    String round(int i) => e.tier == Tier.finals && i < Run.groupGames
        ? tr('総当たり${i + 1}試合目', 'Group match ${i + 1}')
        : switch (n - i) { 1 => tr('決勝', 'Final'), 2 => tr('準決勝', 'Semifinal'), 3 => tr('準々決勝', 'Quarterfinal'), _ => tr('${i + 1}回戦', 'Round ${i + 1}') };
    return [
      Head(tr('${e.title}のこと', 'About the ${e.title}')),
      if (s.junior) ...[
        if (s.grounded > 0)
          Item(tr('成績が戻るまで、大会はお休み', 'No events until your grades recover'), color: redColor)
        else if (!s.ranksFor(e))
          Item('${_ladder(s)}${tr('${_rank(e.tier.mainRank)}以内なら出られる', ' ${_rank(e.tier.mainRank)} or better to enter')}', color: redColor)
        else if (e.tier == Tier.teamNation && !s.teamIn)
          Item(tr('6月の地区予選を抜けた年だけ出られる', 'Only if you come through the June district round'), color: redColor)
        else if (s.mustAsk(e))
          Item(tr('遠いので、親の許しがいる', 'It\'s far. You need permission'), color: redColor),
      ] else if (!s.canEnter(e))
        Item(tr('${_rank(e.tier.qualifyingRank)}以内なら予選に出られる', 'Qualifying opens at ${_rank(e.tier.qualifyingRank)}'), color: redColor)
      else if (!s.inMain(e))
        Item(tr('予選から（${_rank(e.tier.mainRank)}以内なら本戦から）', 'Via qualifying (direct entry at ${_rank(e.tier.mainRank)})')),
      if (s.mustPlay(e)) Item(tr('出る義務がある。休むと0点が1年残る', 'Required. Skipping leaves a zero for a year'), color: redColor),
      if (e == s.noaAt) Pair(tr('ノアが出る', 'Noa is playing'), tr('対戦 ${s.lifeRival.$1}勝${s.lifeRival.$2}敗', 'head-to-head ${s.lifeRival.$1}-${s.lifeRival.$2}'), onTap: () => _aboutNoa(s)),
      Pair('${e.surface.label}', fit > 0 ? tr('得意なコート', 'suits you') : fit < 0 ? tr('苦手なコート', 'a poor fit') : e.surface == s.me.likes ? tr('足が喜ぶコート', 'your feet love it') : tr('ふつう', 'neutral'), color: fit > 0 ? blueColor : fit < 0 ? redColor : null),
      if (e.trait case final t?) Item('${t.label}', note: '${t.note}'),
      if (s.rank <= e.tier.seeds) Item(tr('シードが付く', 'You\'re seeded'), color: blueColor),
      Head(tr('勝つともらえるもの', 'What each win brings'), tr('その相手との見込み', 'and your outlook')),
      Item(tr('勝つ試合', 'Win the'), tail: [Cell(tr('順位の点', 'Points'), 52), if (!s.junior) Cell(tr('賞金', 'Prize'), 72), Cell(tr('見込み', 'Outlook'), 58)]),
      for (var i = 0; i < n; i++)
        if (oddsWord(s.oddsOf(e, e.tier.main[i])) case (final word, final color))
          Item(i == n - 1 ? tr('決勝（優勝）', 'Final (title)') : round(i), strong: i == n - 1, tail: [
            Cell('${e.tier.points[min(i + 1, e.tier.points.length - 1)]}', 52),
            if (!s.junior) Cell(_usd(e.tier.prizes[min(i + 1, e.tier.prizes.length - 1)]), 72),
            Cell(word, 58, color: color, strong: true),
          ]),
      Item(tr('練習のポイントは、1試合ごとに約$low〜$high。負けても入る', 'Each match also earns about $low to $high practice points, even if you lose')),
      if (picks.isNotEmpty) ...[
        Head(tr('この大会までの予定', 'On the way there'), tr('合間の大会は、予定で変えられる', 'change extra events in Plan')),
        for (final f in picks) Item('${f.event.title}', strong: f == picks.last, tail: [Text('${dateOf(dayOf(startOf(s.slot) + f.at))}${tr('〜', '')}', style: const TextStyle(fontSize: 12, color: subColor))]),
        const SizedBox(height: 6),
        Flat(tr('予定を変える', 'Change the plan'), () {
          _custom = picks;
          _openPlan(_Place.events);
        }),
      ],
      if (s.canEnter(e)) ...[
        Head(tr('この大会でのこと', 'For this event')),
        if (s.coachCan(e)) _option('with_coach', tr('${s.coach.label}を連れて行く', 'Bring ${s.coach.label}'), tr('相手ごとに癖を1つ見抜く$_dot+${_usd(Season.travelWith)}', 'Spots one habit of every opponent$_dot+${_usd(Season.travelWith)}'), _withCoach, (v) => _withCoach = v),
        if (s.trainerCan(e)) _option('with_trainer', tr('トレーナーを連れて行く', 'Bring the trainer'), tr('試合の疲れが半分になる$_dot+${_usd(Season.travelWith)}', 'Halves match fatigue$_dot+${_usd(Season.travelWith)}'), _withTrainer, (v) => _withTrainer = v),
        _option('mine', tr('全部の試合を自分で戦う', 'Play every match yourself'), tr('ふだんは、大事な試合だけ自分で戦う', 'Usually you play only the big ones'), _mine, (v) => _mine = v),
      ],
    ];
  }

  Widget _option(String key, String title, String note, bool on, void Function(bool) set) => Item(title, key: ValueKey(key), note: note, onTap: () => setState(() => set(!on)), tail: [Icon(on ? Icons.check_box : Icons.check_box_outline_blank, size: 22, color: on ? blueColor : subColor)]);

  // ---- 大会 ----

  Widget _runView(Season s) {
    final r = s.run!, won = r.champion;
    if (!r.over) return _versusView(s);
    final next = s.slot + 1 < s.months.length ? tr('次の月へ', 'Next month') : tr('1年の終わりへ', 'End of the year');
    void leave() => _do(() {
          s.leave();
          _raising = _arts = false;
        });
    if (_raising && _arts) return ArtsView(s, change: _do, onBack: () => setState(() => _arts = false));
    if (_raising) {
      return RaiseView(s, change: _do, onBack: () => setState(() => _raising = false), onArts: () => setState(() => _arts = true), done: next, onDone: leave);
    }
    final wins = r.played.where((p) => p.won).length, sum = s.runPoints.reduce((a, b) => a + b);
    final cost = s.junior ? 0 : s.costOf(r.event, coach: r.coach, trainer: r.trainer), net = r.prize - cost;
    return board(
      key: ValueKey('run${s.slot}${r.played.length}'),
      head: SizedBox(
        height: 74,
        child: Stack(children: [
          Positioned.fill(child: Align(alignment: Alignment.centerRight, child: FractionallySizedBox(widthFactor: .42, heightFactor: 1, child: fadeLeft(art(kidLook ? 'line' : won ? 'fist' : 'reach', alignment: const Alignment(0, -.5)))))),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(won ? tr('優勝！', 'Champion!') : tr('${r.outAt}で敗退', 'Out: ${r.outAt}'), style: thick(21))),
              FittedBox(fit: BoxFit.scaleDown, child: Text(['${r.event.title}', tr('$wins勝${r.played.length - wins}敗', '$wins-${r.played.length - wins}')].join(_dot), style: const TextStyle(fontSize: 12.5))),
            ]),
          ),
        ]),
      ),
      bottom: [NextButton(tr('能力アップへ', 'Raise your abilities'), () => setState(() => _raising = true))],
      children: [
        Chips([
          (tr('順位', 'Ranking'), '${s.rankBefore} → ${s.rank}', s.rank < s.rankBefore ? blueColor : s.rank > s.rankBefore ? redColor : null, () => _aboutRank(s)),
          (tr('順位の点', 'Points'), '+${r.points}', null, null),
          if (!s.junior) (tr('賞金−費用', 'Prize − cost'), '${net < 0 ? '−' : '+'}${_usd(net.abs())}', net < 0 ? redColor : null, () => _aboutMoney(s)),
          (tr('体', 'Body'), '${s.load.label}', s.load.index >= Load.heavy.index ? redColor : null, () => _aboutBody(s)),
        ]),
        if (Draw.of(s) != null) ...[const SizedBox(height: 8), Flat(tr('勝ち上がり表を見る', 'See the draw'), () => openDraw(context, s), key: const ValueKey('draw'))],
        for (final t in _aftermath(s)) Padding(padding: const EdgeInsets.only(top: 8), child: t),
        Head(tr('もらったポイント', 'Points earned'), tr('合わせて $sum', '$sum in all')),
        Numbers([for (final p in Pts.values) ('${p.label}', '+${s.runPoints[p.index]}', null)], onTap: () => openPoints(context, s)),
        Head(tr('試合ごと', 'Match by match'), tr('点の取れた手／ポイント', 'best plan / points')),
        for (final p in r.played)
          Item('${p.won ? '○' : '●'} ${p.round}${tr('　', '  ')}${p.foe}', strong: true, note: [p.score, if (p.got.isNotEmpty && pointLine(p.got).isNotEmpty) pointLine(p.got), if (p.mates case final m?) _teamLine(p, m), if (p.tally != null) tr('押すと試合の数字', 'tap for match numbers')].join(_dot), onTap: p.tally == null ? null : () => sheet(context, '${p.round}$_dot${p.score}', (_) => [TallyTable(p.tally!, '${s.hero.name}', '${p.foe}'), ...tallyHints(p.tally!)]), tail: [
            Cell(p.auto ? tr('結果だけ', 'result only') : '${s.notes[p.foeId]?.$1.label ?? ''}', 64),
            if (p.got.isNotEmpty) Cell('+${p.got.reduce((a, b) => a + b)}', 28, color: blueColor, strong: true),
          ]),
        if (_gapText(s) case final t?) Item(t),
        if (_learned(s) case final all when all.isNotEmpty) ...[Head(tr('わかったこと', 'What you learned')), for (final t in all) Item(t)],
      ],
    );
  }

  /// 戦って、わかったこと。
  List<String> _learned(Season s) => [
        for (final p in s.run!.played)
          if (!p.auto)
            if (s.notes[p.foeId] case final n?) tr('${p.foe}には「${n.$1.label}」がいちばん効いた（${n.$2}本中${n.$3}点）', '${n.$1.label} worked best against ${p.foe} (${n.$3} of ${n.$2})'),
        if (s.wanted case final w?) tr('「${w.$1.label}」に負けた。勝てる手は「${w.$2.label}」', 'You lost to ${w.$1.label}. The answer is ${w.$2.label}'),
        if (s.noaSaw case final c? when s.run!.played.any((p) => p.foeId == Roster.rivalId)) tr('ノアは、あなたの「${c.label}」を覚えた', 'Noa has learned your ${c.label} game'),
        if (s.flaw case final f?) tr('課題：${flawOf(f)}', 'Flaw: ${flawOf(f)}'),
      ];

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
    const shadow = [Shadow(color: Color(0xff0c1012), blurRadius: 10), Shadow(color: Color(0xff0c1012), blurRadius: 4)];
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
                        const ColoredBox(color: Color(0x330c1012)),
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
        for (final t in _townLines(s)) _ribbon(t, size: 15, back: 0xb30c1012),
        for (final p in r.played)
          Text('${p.round}  ${p.score}  ${p.won ? tr('勝ち', 'Won') : tr('負け', 'Lost')}${p.mates == null ? '' : '\n${_teamLine(p, p.mates!)}'}', style: bold(14, const Color(0xffb7cbc3))),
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
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(noteText(foe, n), style: bold(14, const Color(0xffb7cbc3)).copyWith(height: 1.45))),
        const SizedBox(height: 10),
        tone(
            true,
            Row(spacing: 6, children: [
              Expanded(child: Flat(tr('相手をくわしく', 'About them'), () => openPro(context, s, s.proOf(foe.id)!), key: const ValueKey('about_foe'))),
              if (Draw.of(s) != null) Expanded(child: Flat(tr('勝ち上がり表', 'The draw'), () => openDraw(context, s), key: const ValueKey('draw'))),
            ])),
        const SizedBox(height: 10),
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

  /// 大会のあとの、町と世の中のひとこと・体のこと。
  List<Widget> _aftermath(Season s) => [
        if (_newsLines(s) case final all when all.isNotEmpty) for (final n in all) Text(n, style: thick(13, blueColor)),
        if (s.marked case final m? when m.kind != Memory.settled)
          Text(m.loved ? tr('この町は、あなたの名前を忘れない。', 'This town won\'t forget your name.') : tr('この町のことは、しばらく忘れられそうにない。', 'You won\'t forget this town for a while.'), style: thick(13, blueColor)),
        if (s.fame.heard case (final who, final what)) Text(who.ja.isEmpty ? '$what' : tr('$who「$what」', '$who: "$what"')),
        if (s.rank > s.rankBefore) Text(tr('去年のこの月の点が消え、順位が下がった。', 'Last year\'s points for this month dropped off.')),
        if (s.pain case final b?)
          Text(
              s.out > 0
                  ? tr('${b.label}を痛めた。しばらく大会に出られない。', 'You hurt your ${b.label}. No events for a while.')
                  : tr('${b.label}に違和感がある。', 'Something feels wrong in your ${b.label}.'),
              style: thick(13, redColor)),
      ];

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
              _unplan();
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
          Row(children: [const Icon(Icons.emoji_events, color: Color(0xffb08a3c)), const SizedBox(width: 8), Expanded(child: Text('$t', style: bold(16)))]),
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
                color: k.good ? const Color(0xff3e6a80) : const Color(0xffa0583a),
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
