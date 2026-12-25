/// もしもの人生（2.0 の D）。選ばなかったほうへ戻り、元の人生が消えないこと。
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soccer_career/data/save_repository.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/l10n/lang.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/crossroad.dart';
import 'package:soccer_career/models/entourage.dart';
import 'package:soccer_career/models/injury.dart';
import 'package:soccer_career/models/legend.dart';
import 'package:soccer_career/models/nationality.dart';
import 'package:soccer_career/models/origin.dart';
import 'package:soccer_career/state/career_controller.dart';
import 'package:soccer_career/ui/screens/retired_screen.dart';
import 'package:soccer_career/ui/what_if.dart';

import 'ui_test.dart' show MemoryHall;

class _Memory implements SaveRepository {
  String? saved;
  @override
  Future<CareerState?> load() async => saved == null
      ? null
      : CareerState.fromJson(jsonDecode(saved!) as Map<String, dynamic>);
  @override
  Future<void> save(CareerState state) async =>
      saved = jsonEncode(state.toJson());
  @override
  Future<void> clear() async => saved = null;
}

Future<void> _season(CareerController c) async {
  while (!c.state!.seasonFinished) {
    await c.simulateMatch();
  }
  await c.finishSeason();
  await c.advanceSeason(accepted: c.renewalOffer ?? c.offers.first);
}

/// 2季を終えて引退した選手。5種の分かれ道を1つずつ持たせる。
Future<(CareerController, Map<CrossroadKind, Crossroad>, SaveRepository)>
retiredWithRoads() async {
  final memory = _Memory();
  final c = CareerController(
    repository: memory,
    hallRepository: MemoryHall(),
    careerEngine: CareerEngine(random: Random(5)),
    matchEngine: MatchEngine(random: Random(5)),
    random: Random(5),
  );
  await c.startCareer(
    name: '検証',
    position: Position.st,
    age: 18,
    agent: Agent.pool.first,
    origin: Origin.townStar,
  );
  while (!c.state!.seasonFinished) {
    await c.simulateMatch();
  }
  await c.finishSeason();
  final s = c.state!;
  s.player = s.player.copyWith(
    nationality: const Nationality(primary: 'yamato', roots: 'albion'),
  );
  s.injury = const Injury(
    name: '前十字靱帯断裂',
    severity: InjurySeverity.severe,
    matchesOut: 20,
  );
  final day = Crossroad.pack(s.toJson());
  final better = s.league.firstWhere((x) => x.id != s.club.id);
  final roads = {
    for (final (kind, chosen, other) in [
      (CrossroadKind.transfer, better.id, s.club.id),
      (CrossroadKind.stay, s.club.id, better.id),
      (CrossroadKind.injury, RehabPlan.cautious.name, RehabPlan.rush.name),
      (CrossroadKind.national, 'yamato', 'albion'),
      (CrossroadKind.rival, 'far', 'near'),
    ])
      kind: Crossroad(
        kind: kind,
        year: s.year,
        age: s.player.age,
        chosen: chosen,
        other: other,
        weight: 20,
      ),
  };
  c.crossroads = const Crossroads();
  for (final r in roads.values) {
    c.crossroads = c.crossroads.add(r, () => day);
  }
  await c.advanceSeason(accepted: c.renewalOffer ?? c.offers.first);
  await _season(c);
  await c.retire();
  return (
    c,
    {for (final r in c.crossroads.roads) r.kind: r},
    memory,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('5種とも、選ばなかったほうになって始まる。元の人生は残る', () async {
    final (c, roads, memory) = await retiredWithRoads();
    expect(roads.length, 5);
    final home = jsonEncode(c.state!.toJson());
    final points = c.hall.legacyPoints;
    for (final MapEntry(key: kind, value: road) in roads.entries) {
      expect(await c.startWhatIf(road), isTrue, reason: '$kind');
      final s = c.state!;
      expect(s.retired, isFalse);
      expect(s.whatIf!.kind, kind);
      expect(s.whatIf!.snapshot, isEmpty);
      switch (kind) {
        case CrossroadKind.transfer || CrossroadKind.stay:
          expect(s.club.id, road.other);
          expect(s.year, road.year + 1);
        case CrossroadKind.injury:
          expect(s.rehab.name, road.other);
        case CrossroadKind.national:
          expect(s.nationalTeam, road.other);
        case CrossroadKind.rival:
          expect(s.year, road.year);
      }
      // 保存を読み直しても、もしものまま続きから遊べる。
      expect((await memory.load())!.whatIf!.label, road.label);
      // もしもの中からは、さらに枝分かれしない。
      expect(await c.startWhatIf(road), isFalse);
      await c.returnHome();
      expect(jsonEncode(c.state!.toJson()), home, reason: '$kind');
      expect(c.crossroads.home, isNull);
      expect(c.crossroads.roads.length, 5);
    }
    expect(c.hall.legacyPoints, points);
    expect(c.hall.legends.length, 1);
  });

  test('もしもで引退すると、印付きで別に残り、点も挑戦も増えない', () async {
    final (c, roads, _) = await retiredWithRoads();
    final points = c.hall.legacyPoints;
    final cleared = c.hall.cleared.length;
    await c.startWhatIf(roads[CrossroadKind.stay]!);
    // 節目の1行は、元の人生の同じ年を引く。
    expect(originalLifeLine(c), contains('元の人生では、この年'));
    c.state!.year += 30;
    expect(originalLifeLine(c), contains('もう引退'));
    c.state!.year -= 30;
    await _season(c);
    await c.retire();
    expect(c.hall.legends.length, 2);
    expect(c.hall.legends.first.whatIf, isNotNull);
    expect(c.hall.legends.last.whatIf, isNull);
    expect(c.hall.legacyPoints, points);
    expect(c.hall.cleared.length, cleared);
    // 殿堂の保存を往復しても、印が消えない。
    final back = Hall.fromJson(
      jsonDecode(jsonEncode(c.hall.toJson())) as Map<String, dynamic>,
    );
    expect(back.legends.first.whatIf!.label, c.state!.whatIf!.label);
    // 戻れば、別の分かれ道をもう一度選べる。
    await c.returnHome();
    expect(c.state!.whatIf, isNull);
    expect(await c.startWhatIf(roads[CrossroadKind.transfer]!), isTrue);
  });

  test('壊れた控えでは戻らず、元の人生も変わらない', () async {
    final (c, _, _) = await retiredWithRoads();
    final before = jsonEncode(c.state!.toJson());
    const broken = Crossroad(
      kind: CrossroadKind.rival,
      year: 1,
      age: 18,
      chosen: 'far',
      other: 'near',
      weight: 1,
      snapshot: 'gz:xxxx',
    );
    expect(await c.startWhatIf(broken), isFalse);
    expect(jsonEncode(c.state!.toJson()), before);
    expect(c.crossroads.home, isNull);
  });

  for (final lang in Lang.values) {
    testWidgets('引退の画面から戻り、2つの人生を並べて、元に戻る（${lang.name}）', (tester) async {
      Language.setForTest(lang);
      addTearDown(() => Language.setForTest(Lang.ja));
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final (c, roads, _) = (await tester.runAsync(retiredWithRoads))!;
      Future<void> show() => tester.pumpWidget(
        MaterialApp(
          home: ListenableBuilder(
            listenable: c,
            builder: (_, _) => c.state!.retired
                ? RetiredScreen(controller: c)
                : const Text('playing'),
          ),
        ),
      );
      await show();
      Future<void> tapText(String text) async {
        await tester.scrollUntilVisible(
          find.text(text),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text(text));
        await tester.pumpAndSettle();
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      final road = roads[CrossroadKind.stay]!;
      await tapText(road.label);
      await tester.tap(find.text(tr('その日に戻る', 'Go back')));
      await tester.pumpAndSettle();
      expect(find.text('playing'), findsOneWidget);

      await tester.runAsync(c.retire);
      await tester.pumpAndSettle();
      await tapText(tr('2つの人生を並べる', 'Compare both lives'));
      expect(find.byType(TwoLivesCard), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tapText(tr('元の人生に戻る', 'Back to the first life'));
      expect(c.state!.whatIf, isNull);
    });
  }
}
