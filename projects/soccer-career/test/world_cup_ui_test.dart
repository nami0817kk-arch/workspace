import 'dart:io';

import 'package:flutter/material.dart' hide TableRow;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/national.dart';
import 'package:soccer_career/l10n/lang.dart';
import 'package:soccer_career/models/competition.dart';
import 'package:soccer_career/models/cup.dart';
import 'package:soccer_career/models/world_cup.dart';
import 'package:soccer_career/state/career_controller.dart';
import 'package:soccer_career/ui/screens/match_screen.dart';
import 'package:soccer_career/ui/screens/world_cup_screen.dart';

import 'ui_test.dart' as ui_test;

const _lang = String.fromEnvironment('LANG');

/// 2030年の季末、発表の日を待っているところ。
Future<CareerController> summerOf2030(int seed, {bool calledUp = true}) async {
  final c = await ui_test.newCareer(
    seed: seed,
    age: 24,
    hallRepository: ui_test.MemoryHall(),
  );
  while (!c.state!.seasonFinished) {
    if (c.pendingEvent != null) {
      await c.resolveEvent(c.pendingEvent!.choices.first);
    }
    await c.simulateMatch();
  }
  c.state!
    ..year = 2030
    ..injury = null
    ..suspension = 0
    ..caps = 5
    ..calledUp = calledUp;
  return c;
}

/// 決勝の前まで勝ち上がったことにする。
void toFinal(CareerController c) {
  c.openWorldCup();
  final w = c.state!.worldCup!;
  final foes = National.teams.where((t) => t.id != w.group.first.clubId);
  w
    ..phase = WorldCupPhase.play
    ..starter = true
    ..round = CupRound.finalRound
    ..stage = WorldCupStage.runnerUp
    ..opponentId = foes.first.id
    ..games.addAll([
      for (final (i, round) in [
        CupRound.group,
        CupRound.group,
        CupRound.group,
        CupRound.round32,
        CupRound.round16,
        CupRound.quarter,
        CupRound.semi,
      ].indexed)
        WorldCupGame(
          round: round,
          opponentId: foes.elementAt(i + 1).id,
          scored: 2,
          conceded: i == 5 ? 2 : 1,
          advanced: round == CupRound.group ? null : true,
          rating: 7.2,
        ),
    ]);
}

/// 画面のいまの場面の名前。撮影の絵の名前にも使う。
String sceneOf(CareerController c) {
  final m = c.currentMatch;
  if (m == null) {
    final w = c.state!.worldCup!;
    if (find.byType(MatchScreen).evaluate().isEmpty) {
      return 'cup-${w.phase.name}';
    }
    final last = w.games.last;
    return last.round != CupRound.finalRound
        ? 'result'
        : last.advanced!
        ? 'result-champion'
        : 'result-runner-up';
  }
  final pens = m.shootout;
  if (pens != null) {
    return pens.turn == null
        ? 'final-pens-turn'
        : pens.myMoment
        ? 'final-pens-kick'
        : 'final-pens-end';
  }
  if (m.isFinished) return 'final-over';
  if (m.atHalfTime) return 'final-half';
  if (m.extraTime) return 'final-extra';
  return 'final-play';
}

/// 一番上のボタンを押し続けて、大会が終わるまで画面だけで進める。
Future<void> walk(
  WidgetTester tester,
  CareerController c, {
  Future<void> Function(String scene)? onScene,
}) async {
  for (var i = 0; i < 160; i++) {
    await onScene?.call(sceneOf(c));
    expect(tester.takeException(), isNull, reason: sceneOf(c));
    if (find.byType(WorldCupScreen).evaluate().isEmpty &&
        c.currentMatch == null &&
        c.worldCup == null) {
      return;
    }
    final outlined = find.byType(OutlinedButton).hitTestable();
    final filled = find.byType(FilledButton).hitTestable();
    var target = outlined.evaluate().isNotEmpty ? outlined : filled;
    if (target.evaluate().isEmpty) {
      target = find.byWidgetPredicate(
        (w) => w is OutlinedButton || w is FilledButton,
      );
      if (target.evaluate().isEmpty) {
        // 縦に長い画面では、下のボタンはまだ組まれていない。
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
      } else {
        await tester.ensureVisible(target.first);
      }
      await tester.pumpAndSettle();
      if (target.evaluate().isEmpty) continue;
    }
    await tester.tap(target.first);
    await tester.pumpAndSettle();
  }
  fail('大会が終わらない: ${sceneOf(c)}');
}

/// 拠点から開いた形で出す（帰国のあと閉じられるように）。
class CupLauncher extends StatelessWidget {
  const CupLauncher({super.key, required this.controller});

  final CareerController controller;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorldCupScreen(controller: controller),
      ),
    ),
    child: const Text('open'),
  );
}

Future<void> openCup(WidgetTester tester, CareerController c) async {
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: ThemeData(fontFamily: 'NotoSansJP'),
      home: CupLauncher(controller: c),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    // 仮のフォントは全部の字が正方形で、英語の幅が倍になる。
    final loader = FontLoader('NotoSansJP');
    for (final weight in ['Regular', 'Bold']) {
      final bytes = File(
        'assets/fonts/NotoSansJP-$weight.ttf',
      ).readAsBytesSync();
      loader.addFont(Future.value(bytes.buffer.asByteData()));
    }
    await loader.load();
    if (_lang == 'en') Language.setForTest(Lang.en);
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('発表から帰国まで、画面だけで進められる', (tester) async {
    phone(tester);
    final seen = <String>{};
    for (final seed in [1, 2, 3]) {
      final c = await summerOf2030(seed);
      expect(c.openWorldCup(), isTrue);
      await openCup(tester, c);
      await walk(tester, c, onScene: (s) async => seen.add(s));
      expect(c.state!.worldCup!.phase, WorldCupPhase.done);
    }
    expect(
      seen,
      containsAll(['cup-announcement', 'cup-camp', 'cup-play', 'cup-home']),
    );
  });

  testWidgets('選ばれなかった夏も、画面だけで終わる', (tester) async {
    phone(tester);
    final c = await summerOf2030(1, calledUp: false);
    expect(c.openWorldCup(), isTrue);
    await openCup(tester, c);
    await walk(tester, c);
    expect(c.state!.worldCup!.summer, isNotNull);
  });

  testWidgets('決勝は、入場からPK戦まで画面で進む', (tester) async {
    phone(tester);
    const wanted = {
      'final-play',
      'final-half',
      'final-extra',
      'final-pens-turn',
      'final-pens-kick',
      'final-pens-end',
    };
    final seen = <String>{};
    for (var seed = 1; seed < 60 && !seen.containsAll(wanted); seed++) {
      final c = await summerOf2030(seed);
      toFinal(c);
      await openCup(tester, c);
      await walk(tester, c, onScene: (s) async => seen.add(s));
      expect(c.state!.worldCup!.games, hasLength(8));
    }
    expect(seen, containsAll(wanted));
  });
}
