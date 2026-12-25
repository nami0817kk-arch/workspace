// 評価のお願い: 中学以降の大きな喜びのあと、ひとりの選手に1度・合わせて2度まで。広告とは重ねない。
import 'dart:io';
import 'dart:math';

import 'package:baseball_manager/game/career.dart';
import 'package:baseball_manager/game/game.dart' show Phase;
import 'package:baseball_manager/game/life.dart';
import 'package:baseball_manager/game/path.dart';
import 'package:baseball_manager/game/player.dart';
import 'package:baseball_manager/monetization/monetization.dart';
import 'package:baseball_manager/ui/controller.dart';
import 'package:baseball_manager/ui/review_prompt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_flow_test.dart' show SlowAds;
import 'monetization_test.dart' show FakeStore;

const _joy = Milestone(MilestoneKind.draft, 'ドラフト指名!', '', joy: true);
const _plain = Milestone(MilestoneKind.stage, '高校へ', '');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ひとりの選手に1度、端末で2度まで。起動し直しても、頼めなくても同じ', () async {
    final p = await SharedPreferences.getInstance();
    var asked = 0;
    ReviewPrompt open() => ReviewPrompt(p, request: () async {
          asked++;
          throw StateError('出せない');
        });
    await open().ask(1);
    await open().ask(1);
    expect(asked, 1);
    await open().ask(2);
    await open().ask(3);
    expect(asked, 2);
  });

  test('節目を全部閉じてから頼む。ふつうの節目では頼まない', () async {
    var asked = 0;
    final c = GameController(
        rng: Random(1),
        review: ReviewPrompt(await SharedPreferences.getInstance(),
            request: () async => asked++));
    c.newGame('評価', Role.batter);
    c.pending.add(_plain);
    c.dismissMilestone();
    await pumpEventQueue();
    expect(asked, 0);
    c.pending.addAll([_joy, _plain]);
    c.dismissMilestone();
    await pumpEventQueue();
    expect(asked, 0, reason: 'まだ節目が残っている');
    c.dismissMilestone();
    await pumpEventQueue();
    expect(asked, 1);
  });

  test('年替わりの広告は、評価のお願いの前後では待つ', () async {
    SharedPreferences.setMockInitialValues({'baseball_yearsSinceAd': 3});
    final p = await SharedPreferences.getInstance();
    for (final joyful in [false, true]) {
      await p.setInt('baseball_yearsSinceAd', 3);
      final ads = SlowAds();
      final m = Monetization(p, ads: ads, store: FakeStore());
      await m.start();
      final c = GameController(
          rng: Random(1),
          money: m,
          review: ReviewPrompt(p, request: () async {}));
      c.newGame('評価', Role.batter);
      final g = c.game!;
      void rest() {
        c.act(Plan.rest);
        while (g.phase == Phase.event) {
          c.chooseEvent(0);
        }
      }

      g.player = g.player.copyWith(age: 15);
      rest();
      c.pending.clear();
      if (joyful) c.pending.add(_joy);
      g.player = g.player.copyWith(age: 16);
      rest();
      while (c.pending.isNotEmpty) {
        c.dismissMilestone();
      }
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(ads.interstitials, joyful ? 0 : 1);
    }
  });

  test('喜びの印は、中学以降の優勝・指名・タイトル・日本一にだけ付く', () {
    final joys = <String>{};
    var kidWins = 0;
    for (var s = 0; s < 60 && (joys.length < 4 || kidWins == 0); s++) {
      final c = GameController(rng: Random(s))..autoClutch = true;
      c.newGame('評価', Role.batter);
      final g = c.game!;
      g.adminSetPotential(100);
      for (var i = 0; i < 4000 && g.phase != Phase.retired; i++) {
        final stage = g.stage;
        c.autoSpend();
        switch (g.phase) {
          case Phase.term:
            c.act(g.condition.fatigue >= 60 ? Plan.rest : Plan.train);
          case Phase.event:
            c.chooseEvent(0);
          case Phase.pathChoice:
            c.chooseRoute(Course.university);
          case Phase.retired:
            break;
        }
        for (final m in c.pending) {
          if (m.joy) {
            joys.add(m.title);
            expect(stage, isNot(Stage.youth), reason: m.title);
          } else {
            if (m.title == '優勝!') {
              expect(stage, Stage.youth);
              kidWins++;
            }
            expect(['ドラフト指名!', 'タイトル獲得!', '日本一!'], isNot(contains(m.title)));
          }
        }
        c.pending.clear();
      }
    }
    expect(joys, {'優勝!', 'ドラフト指名!', 'タイトル獲得!', '日本一!'});
    expect(kidWins, greaterThan(0));
  });

  test('アプリ本体が評価のお願いを渡し、画面の版が pubspec と合っている', () {
    expect(File('lib/main.dart').readAsStringSync(),
        contains('review: ReviewPrompt(prefs)'));
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('\nversion: $appVersion+'));
  });
}
