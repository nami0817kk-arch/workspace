import 'dart:math';

import 'package:flutter/material.dart';

import '../game/world.dart';
import '../l10n/lang.dart';
import '../models/club.dart';
import '../models/competition.dart';
import '../models/entourage.dart';
import '../models/highlight.dart';
import '../models/legend.dart';
import '../models/life.dart';
import '../models/origin.dart';
import '../share/share_service.dart';
import 'app_theme.dart';
import 'club_identity.dart';
import 'player_banner.dart';
import 'player_portrait.dart';
import 'scene_art.dart';
import 'what_if.dart';

/// 記録映像の1画面の大きさ。9:16。
const double filmWidth = 360;
const double filmHeight = 640;

/// 書き出しの倍率と、1秒の枚数。360 × 2 = 720px。
const double filmPixelRatio = 2;
const int filmFps = 24;

enum FilmBeat { title, origin, highlight, clubs, rival, totals, end }

/// 映像の1場面。
class FilmScene {
  const FilmScene(this.beat, this.seconds, {this.highlight});

  final FilmBeat beat;
  final double seconds;
  final Highlight? highlight;
}

/// 1人の選手の記録映像（2.0）。**音なしで伝わる**ように、字と絵だけで組む。
///
/// 2.0 より前に引退した選手には名場面も始まりも無い。そのときは
/// 渡り歩いたクラブを見せる短い版になる。
class Film {
  Film(this.legend)
    : scenes = [
        const FilmScene(FilmBeat.title, 3.5),
        if (legend.origin != null) const FilmScene(FilmBeat.origin, 4.5),
        for (final h in legend.highlights)
          FilmScene(FilmBeat.highlight, 4.8, highlight: h),
        if (legend.highlights.isEmpty && legend.spells.isNotEmpty)
          const FilmScene(FilmBeat.clubs, 5),
        if (legend.rival != null) const FilmScene(FilmBeat.rival, 5),
        const FilmScene(FilmBeat.totals, 6),
        const FilmScene(FilmBeat.end, 2),
      ];

  final Legend legend;
  final List<FilmScene> scenes;

  double get seconds => scenes.fold(0, (s, x) => s + x.seconds);
  int get frames => (seconds * filmFps).round();

  /// その時刻の場面と、場面が始まってからの秒数。
  (FilmScene, double) at(double t) {
    var left = max(0.0, t);
    for (final s in scenes) {
      if (left < s.seconds) return (s, left);
      left -= s.seconds;
    }
    return (scenes.last, scenes.last.seconds);
  }

  /// その場面が始まる時刻。
  double startOf(FilmScene scene) =>
      scenes.takeWhile((s) => s != scene).fold(0, (s, x) => s + x.seconds);

  /// 題の候補。**歩みから言えるものだけ**を、珍しい順に3つ。
  static List<String> titlesFor(Legend l) {
    final countries = {
      for (final s in l.spells)
        if (s.countryId.isNotEmpty) s.countryId,
    };
    final home = l.home == null ? null : World.clubNameFor(l.home!.clubId);
    return [
      if (l.whatIf != null) tr('もうひとつの人生', 'The Other Life'),
      if (l.worldCupBest == WorldCupStage.winner)
        tr('世界の頂に立った日', 'The Day They Won the World'),
      if (home != null) tr('$homeに名を残す', 'A Name at $home'),
      if (l.origin == Origin.released)
        tr('落とされた日から', 'Since the Day They Let Go'),
      if (l.origin == Origin.comeback) tr('もう一度、立つ', 'Standing Again'),
      if (l.continentalTitles > 0)
        tr('大陸を獲った選手', 'Champion of the Continent'),
      if (l.rival case final rival? when rival.tie != RivalTie.respect)
        tr('あいつがいた${l.seasons}年', '${plural(l.seasons, 'Year')} with a Rival'),
      if (l.goals >= 200) tr('${l.goals}回、網を揺らした', '${l.goals} Goals'),
      if (l.titles == 0 && l.seasons >= 10)
        tr('無冠の${l.seasons}年', '${plural(l.seasons, 'Year')}, No Trophy'),
      if (l.caps >= 60)
        tr('${l.caps}試合、国を背負った', '${l.caps} Times for the Country'),
      if (countries.length >= 3) tr('旅する選手', 'The Traveller'),
      if (l.peakAge >= 30) tr('遅れてきた主役', 'The Late Bloomer'),
      if (l.origin == Origin.abroad) tr('海を渡った日から', 'Since the Crossing'),
      if (l.origin == Origin.powerhouse)
        tr('控えから始まった', 'It Began on the Bench'),
      if (l.origin == Origin.townStar) tr('町の星と呼ばれて', 'Star of a Small Town'),
      if (l.origin == Origin.starChild) tr('自分の名前で', 'By Their Own Name'),
      tr('${l.appearances}試合の物語', 'A Story in ${plural(l.appearances, 'Game')}'),
      tr('${l.retiredAge}歳、最後の笛', 'The Last Whistle at ${l.retiredAge}'),
      tr('ある選手の記録', 'The Record of a Player'),
    ].take(3).toList();
  }

  /// 最後の言葉。選んだ道から決まる。
  static String lastWords(SecondCareer path) => switch (path) {
    SecondCareer.manager => tr('次は、ベンチから見る。', 'Next time, I watch from the bench.'),
    SecondCareer.coach => tr('教えることは、まだ山ほどある。', 'There is still so much to teach.'),
    SecondCareer.pundit => tr('しゃべるのは、走るより難しい。', 'Talking is harder than running.'),
    SecondCareer.director => tr('今度は、クラブを作る側だ。', 'Now I get to build the club.'),
    SecondCareer.entrepreneur => tr('終わりじゃない。次を始める。', 'Not an ending. The next thing starts.'),
    SecondCareer.quiet => tr('明日は、目覚ましをかけずに寝る。', 'Tomorrow, no alarm clock.'),
  };

  /// 名場面の絵。今ある絵の中から選ぶ。
  static String artFor(HighlightKind kind) => switch (kind) {
    HighlightKind.worldCup ||
    HighlightKind.continental ||
    HighlightKind.cup ||
    HighlightKind.title => Moment.champion.asset,
    HighlightKind.firstCap => Moment.callup.asset,
    HighlightKind.promotion => Moment.promotion.asset,
    HighlightKind.debut => Moment.debut.asset,
    HighlightKind.statue || HighlightKind.testimonial => _scene('supporters'),
    HighlightKind.retiredNumber => _scene('locker'),
    HighlightKind.stayed => _scene('agent'),
    HighlightKind.homecoming => _scene('hometown'),
    HighlightKind.originGoal => _scene('training'),
    HighlightKind.finalWinner || HighlightKind.firstGoal => _play('finish'),
    HighlightKind.clubRecord => _play('longshot'),
    HighlightKind.released => _play('counter'),
    HighlightKind.capGoal => _play('aerial'),
    HighlightKind.hatTrick => _play('dribble'),
    HighlightKind.rivalWin => _play('tackle'),
    HighlightKind.lateWinner => _play('freekick'),
  };

  static String artOfOrigin(Origin origin) => switch (origin) {
    Origin.townStar => _scene('hometown'),
    Origin.powerhouse => _scene('training'),
    Origin.released => _scene('night'),
    Origin.abroad => Moment.transfer.asset,
    Origin.comeback => _scene('rehab'),
    Origin.starChild => _scene('press'),
  };

  static String _scene(String name) => 'assets/art/scene/$name.webp';
  static String _play(String name) => 'assets/art/play/$name.webp';
}

/// 映像の、ある時刻の1枚。**時刻だけで決まる**ので、再生も書き出しも同じ絵になる。
class FilmFrame extends StatelessWidget {
  const FilmFrame({
    super.key,
    required this.film,
    required this.title,
    required this.time,
  });

  final Film film;
  final String title;
  final double time;

  static const Color _paper = Color(0xFFF4F1EA);
  static const Color _ink = Color(0xFF26251F);
  static const Color _muted = Color(0xFF6B6A60);

  Legend get _l => film.legend;

  @override
  Widget build(BuildContext context) {
    final (scene, t) = film.at(time);
    final club = clubOfLegend(_l);
    final color = club == null
        ? const Color(0xFF3A4A5A)
        : ClubIdentity.of(club).primary;
    final last = scene.beat == FilmBeat.end;
    final fade = min(
      (t / 0.4).clamp(0.0, 1.0),
      // 最後の場面は消さない。終わりが真っ白だと途切れて見える。
      last ? 1.0 : ((scene.seconds - t) / 0.3).clamp(0.0, 1.0),
    );
    // 送る映像が、送った人の明暗の設定で変わらないように明るい側で固定する。
    return Theme(
      data: appTheme(
        color,
        Brightness.light,
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      ),
      child: MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: filmWidth,
          height: filmHeight,
          child: ColoredBox(
            color: last ? color : _paper,
            child: Opacity(
              opacity: fade,
              child: switch (scene.beat) {
                FilmBeat.title => _titleScene(t, scene, club),
                FilmBeat.origin => _art(
                  t,
                  scene,
                  club,
                  Film.artOfOrigin(_l.origin!),
                  tr('はじまり', 'How it began'),
                  _l.origin!.label,
                  _l.origin!.hard,
                ),
                FilmBeat.highlight => _art(
                  t,
                  scene,
                  _clubOf(scene.highlight!.clubId) ?? club,
                  Film.artFor(scene.highlight!.kind),
                  tr('${scene.highlight!.age}歳', 'Aged ${scene.highlight!.age}'),
                  scene.highlight!.kind.label,
                  scene.highlight!.detail,
                ),
                FilmBeat.clubs => _clubs(t),
                FilmBeat.rival => _rival(t, color),
                FilmBeat.totals => _totals(t, color),
                FilmBeat.end => _end(readableOn(color)),
              },
            ),
          ),
        ),
      ),
    );
  }

  static Club? _clubOf(String id) {
    final name = World.clubNameFor(id);
    return name == null ? null : Club(id: id, name: name, strength: 0, tier: 1);
  }

  static Widget _text(
    String text,
    double size,
    Color color, {
    bool bold = false,
    int? lines,
  }) => Text(
    text,
    textAlign: TextAlign.center,
    maxLines: lines,
    overflow: lines == null ? null : TextOverflow.ellipsis,
    style: TextStyle(
      color: color,
      fontSize: size,
      height: 1.3,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    ),
  );

  /// 遅れて下から上がってくる。
  static Widget _rise(double t, double from, Widget child) {
    final p = Curves.easeOut.transform(((t - from) / 0.5).clamp(0.0, 1.0));
    return Opacity(
      opacity: p,
      child: Transform.translate(offset: Offset(0, 16 * (1 - p)), child: child),
    );
  }

  /// 絵がゆっくり寄っていく帯。
  static Widget _picture(double t, FilmScene s, Club? club, String asset) =>
      ClipRect(
        child: Transform.scale(
          scale: 1.02 + 0.10 * (t / s.seconds),
          child: InkArt(asset: asset, club: club, aspectRatio: filmWidth / 340),
        ),
      );

  Widget _lower(List<Widget> children) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    ),
  );

  Widget _art(
    double t,
    FilmScene scene,
    Club? club,
    String asset,
    String over,
    String big,
    String small,
  ) => Column(
    children: [
      _picture(t, scene, club, asset),
      _lower([
        _rise(t, 0.3, _text(over, 18, _muted, bold: true)),
        const SizedBox(height: 10),
        _rise(t, 0.5, _text(big, 30, _ink, bold: true, lines: 3)),
        const SizedBox(height: 14),
        _rise(t, 0.9, _text(small, 17, _ink, lines: 3)),
      ]),
    ],
  );

  Widget _titleScene(double t, FilmScene scene, Club? club) => Column(
    children: [
      _picture(t, scene, club, Moment.retire.asset),
      _lower([
        PlayerPortrait(
          look: _l.look,
          club: club,
          squadNumber: _l.squadNumber,
          size: 84,
          backdrop: const Color(0xFFE6E1D3),
        ),
        const SizedBox(height: 14),
        _rise(t, 0.3, _text(title, 30, _ink, bold: true, lines: 3)),
        const SizedBox(height: 10),
        _rise(t, 0.7, _text(_l.name, 20, _muted, bold: true, lines: 1)),
      ]),
    ],
  );

  Widget _clubs(double t) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _text(tr('歩いたクラブ', 'The clubs'), 20, _muted, bold: true),
        const SizedBox(height: 18),
        // 多すぎると読み切れない。最後の6つ。
        for (final (i, s)
            in _l.spells.skip(max(0, _l.spells.length - 6)).indexed)
          _rise(
            t,
            0.3 + i * 0.3,
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: _text(
                tr('${s.clubName}  ${s.seasons}季', '${s.clubName} - ${plural(s.seasons, 'season')}'),
                20,
                _ink,
                bold: true,
                lines: 1,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _rival(double t, Color color) {
    final r = _l.rival!;
    final rows = [
      (tr('最高の総合力', 'Peak overall'), _l.peakOverall, max(r.peak, r.overall)),
      (tr('ゴール', 'Goals'), _l.goals, r.goals),
      (tr('代表', 'Caps'), _l.caps, r.caps),
    ];
    Widget half(Widget child) => Expanded(child: Center(child: child));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _text(tr('同じ年に出てきた2人', 'Two of the same year'), 18, _muted, bold: true),
          const SizedBox(height: 8),
          _rise(t, 0.3, _text(r.tie.label, 34, color, bold: true)),
          const SizedBox(height: 26),
          Row(
            children: [
              half(_text(_l.name, 19, _ink, bold: true, lines: 2)),
              half(_text(r.name, 19, _ink, bold: true, lines: 2)),
            ],
          ),
          const SizedBox(height: 12),
          for (final (i, (label, mine, theirs)) in rows.indexed)
            _rise(
              t,
              0.6 + i * 0.35,
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  children: [
                    _text(label, 14, _muted),
                    Row(
                      children: [
                        half(
                          _text(
                            '$mine',
                            34,
                            mine >= theirs ? color : _muted,
                            bold: true,
                          ),
                        ),
                        half(
                          _text(
                            '$theirs',
                            34,
                            theirs >= mine ? color : _muted,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          _rise(t, 1.8, _text(r.recordLabel, 16, _ink, lines: 2)),
        ],
      ),
    );
  }

  Widget _totals(double t, Color color) {
    // 数字は1.2秒で数え上がる。
    final p = Curves.easeOut.transform((t / 1.2).clamp(0.0, 1.0));
    Widget stat(String label, int value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _text(label, 18, _muted, bold: true),
          _text('${(value * p).round()}', 46, color, bold: true),
        ],
      ),
    );
    final words = Film.lastWords(_l.secondCareer);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _text(
            tr('${_l.seasons}年のすべて', '${plural(_l.seasons, 'season')} in all'),
            20,
            _ink,
            bold: true,
          ),
          const SizedBox(height: 14),
          stat(tr('出場', 'Games'), _l.appearances),
          stat(tr('ゴール', 'Goals'), _l.goals),
          stat(tr('代表', 'Caps'), _l.caps),
          stat(tr('タイトル', 'Trophies'), _l.titles),
          const SizedBox(height: 30),
          _rise(t, 2.2, _text(tr('「$words」', '"$words"'), 22, _ink, bold: true)),
          const SizedBox(height: 8),
          _rise(t, 2.6, _text(_l.name, 15, _muted)),
        ],
      ),
    );
  }

  Widget _end(Color on) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _text(ShareText.appName, 34, on, bold: true),
        const SizedBox(height: 10),
        _text(tr('あなたの選択が、一生になる', 'Your choices become a life'), 15, on),
      ],
    ),
  );
}
