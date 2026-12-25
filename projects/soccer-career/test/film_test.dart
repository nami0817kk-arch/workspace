/// 記録映像（2.0 の H）。題・長さ・短い版・書き出しと、だめなときの画像。
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/l10n/lang.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/competition.dart';
import 'package:soccer_career/models/entourage.dart';
import 'package:soccer_career/models/highlight.dart';
import 'package:soccer_career/models/legend.dart';
import 'package:soccer_career/models/life.dart';
import 'package:soccer_career/models/look.dart';
import 'package:soccer_career/models/origin.dart';
import 'package:soccer_career/share/film_writer.dart';
import 'package:soccer_career/share/share_service.dart';
import 'package:soccer_career/ui/film.dart';
import 'package:soccer_career/ui/screens/film_screen.dart';

/// [full] なら 2.0 で引退した選手、でなければ数字だけが残った昔の選手。
Legend legendFor({
  bool full = true,
  bool tampered = false,
  Origin origin = Origin.released,
  List<HighlightKind> kinds = const [
    HighlightKind.worldCup,
    HighlightKind.released,
    HighlightKind.statue,
    HighlightKind.rivalWin,
  ],
  SecondCareer after = SecondCareer.coach,
}) => Legend(
  name: 'アレクサンダー・ヴァン・デル・ベルク',
  positionLabel: Position.st.name,
  clubId: 'albion-t1-c0',
  retiredYear: 2050,
  retiredAge: 36,
  seasons: 18,
  appearances: 612,
  goals: 301,
  assists: 120,
  averageRating: 7.31,
  caps: 88,
  internationalGoals: 41,
  peakOverall: 88,
  potential: 90,
  spells: const [
    LegendSpell(clubName: 'A', seasons: 6, tier: 1, countryId: 'yamato'),
    LegendSpell(clubName: 'B', seasons: 12, tier: 1, countryId: 'albion'),
  ],
  awards: const [],
  traits: const [],
  leagueTitles: 4,
  cupTitles: 2,
  continentalTitles: 1,
  worldCupBest: full ? WorldCupStage.winner : WorldCupStage.none,
  bestTier: 1,
  highlights: full
      ? [
          for (final (i, k) in kinds.indexed)
            Highlight(
              kind: k,
              year: 2036 + i,
              age: 22 + i,
              clubId: 'albion-t1-c0',
              opponentId: 'albion-t1-c1',
              matchday: 30,
            ),
        ]
      : const [],
  origin: full ? origin : null,
  rival: full
      ? const Rival(
          name: 'マクシミリアン・フォン・シュタイン',
          clubName: 'X',
          overall: 80,
          goals: 280,
          caps: 90,
        )
      : null,
  look: const PlayerLook(),
  squadNumber: 9,
  secondCareer: after,
  tampered: tampered,
  recordedAt: 1,
);

class _Share implements ShareService {
  int calls = 0;
  Uint8List? image;
  String? video;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> share({
    required String text,
    Uint8List? image,
    String fileName = 'career.png',
    String? videoPath,
    Rect? origin,
  }) async {
    calls++;
    this.image = image;
    video = videoPath;
  }
}

class _Writer extends FilmWriter {
  _Writer({this.failAt});
  final int? failAt;
  int frames = 0;
  int cancelled = 0;
  final sizes = <int>{};
  final seen = <int>{};
  @override
  Future<void> start({
    required int width,
    required int height,
    required int fps,
  }) async {}
  @override
  Future<void> add(Uint8List rgba) async {
    if (frames == failAt) throw StateError('disk');
    frames++;
    sizes.add(rgba.length);
    if (frames % 40 == 0) seen.add(Object.hashAll(rgba.sublist(0, 400000)));
  }

  @override
  Future<String> finish() async => '/tmp/career.mp4';
  @override
  Future<void> cancel() async => cancelled++;
}

Future<void> _open(
  WidgetTester tester,
  Legend legend, {
  _Share? share,
  FilmWriter writer = const FilmWriter(),
}) => tester.pumpWidget(
  MaterialApp(
    home: FilmScreen(legend: legend, service: share, writer: writer),
  ),
);

/// 送り終えるまで、画面を進めながら本物の非同期を待つ。
Future<void> _untilShared(WidgetTester tester, _Share share) async {
  await tester.tap(find.byIcon(Icons.ios_share));
  for (var i = 0; i < 6000 && share.calls == 0; i++) {
    await tester.pump(const Duration(milliseconds: 40));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
  }
  expect(share.calls, 1);
}

void main() {
  test('約40秒で、題は3つ。昔の選手は短い版になる', () {
    expect(Film(legendFor()).seconds, closeTo(40, 3));
    final old = Film(legendFor(full: false));
    expect(old.seconds, lessThan(20));
    expect(old.scenes.any((s) => s.beat == FilmBeat.clubs), isTrue);
    for (final l in [legendFor(), legendFor(full: false)]) {
      expect(Film.titlesFor(l).toSet().length, 3);
    }
    // 何も成していない選手にも、3つの題が出る。
    expect(Film.titlesFor(legendFor()).first, contains('世界'));
  });

  test('場面の切れ目は、時刻から正しく引ける', () {
    final film = Film(legendFor());
    for (final s in film.scenes) {
      expect(film.at(film.startOf(s) + 0.01).$1, same(s));
    }
    expect(film.at(film.seconds + 1).$1.beat, FilmBeat.end);
  });

  test('どの名場面にも始まりにも、絵のファイルがある', () {
    for (final a in [
      for (final k in HighlightKind.values) Film.artFor(k),
      for (final o in Origin.values) Film.artOfOrigin(o),
    ]) {
      expect(File(a).existsSync(), isTrue, reason: a);
    }
  });

  for (final lang in Lang.values) {
    testWidgets('どの場面も、枠からはみ出さない（${lang.name}）', (tester) async {
      Language.setForTest(lang);
      addTearDown(() => Language.setForTest(Lang.ja));
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final films = [
        Film(legendFor(full: false)),
        for (final o in Origin.values) Film(legendFor(origin: o)),
        for (var i = 0; i < HighlightKind.values.length; i += 4)
          Film(
            legendFor(kinds: HighlightKind.values.skip(i).take(4).toList()),
          ),
        for (final a in SecondCareer.values) Film(legendFor(after: a)),
      ];
      for (final film in films) {
        for (final title in Film.titlesFor(film.legend)) {
          for (final s in film.scenes) {
            await tester.pumpWidget(
              MaterialApp(
                home: Center(
                  child: FilmFrame(
                    film: film,
                    title: title,
                    time: film.startOf(s) + s.seconds - 0.4,
                  ),
                ),
              ),
            );
            expect(tester.takeException(), isNull, reason: '${s.beat} $title');
          }
        }
      }
      // 映像の画面そのもの。
      await _open(tester, legendFor());
      expect(tester.takeException(), isNull);
      expect(find.byType(ChoiceChip), findsNWidgets(3));
      await tester.tap(find.byType(ChoiceChip).last);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('書き換えた記録は、見られるが送れない', (tester) async {
    await _open(tester, legendFor(tampered: true));
    expect(find.byIcon(Icons.ios_share), findsNothing);
    expect(find.byType(FilmFrame), findsOneWidget);
  });

  testWidgets('全部の絵を順に渡して、動画を送る', (tester) async {
    final share = _Share();
    final writer = _Writer();
    final legend = legendFor(full: false);
    await _open(tester, legend, share: share, writer: writer);
    await _untilShared(tester, share);
    expect(share.video, '/tmp/career.mp4');
    expect(share.image, isNull);
    expect(writer.frames, Film(legend).frames);
    expect(writer.sizes, {720 * 1280 * 4});
    expect(writer.seen.length, greaterThan(3), reason: '絵が動いていない');
    expect(writer.cancelled, 0);
  });

  testWidgets('途中で書けなくなったら、片付けて画像を送る', (tester) async {
    final share = _Share();
    final writer = _Writer(failAt: 3);
    await _open(tester, legendFor(), share: share, writer: writer);
    await _untilShared(tester, share);
    expect(share.video, isNull);
    expect(share.image, isNotEmpty);
    expect(writer.cancelled, 1);
  });

  testWidgets('iPhone 以外（書き出す相手が居ない）でも、画像は送れる', (tester) async {
    final share = _Share();
    await _open(tester, legendFor(), share: share);
    await _untilShared(tester, share);
    expect(share.image, isNotEmpty);
  });

  testWidgets('途中でやめたら、何も送らない', (tester) async {
    final share = _Share();
    final writer = _Writer();
    await _open(tester, legendFor(), share: share, writer: writer);
    await tester.tap(find.byIcon(Icons.ios_share));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.text('やめる'));
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
    expect(share.calls, 0);
    expect(writer.cancelled, 1);
    expect(find.byIcon(Icons.ios_share), findsOneWidget);
  });
}
