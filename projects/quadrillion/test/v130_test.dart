// 1.3.0：評価のお願い・時間が足りないときだけの動画・すぐ始める・案内のはみ出し
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/monetization/monetization.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:quadrillion/ui/real_screens.dart';
import 'package:quadrillion/ui/review_prompt.dart';
import 'package:quadrillion/ui/sheets.dart';
import 'package:quadrillion/ui/shop.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bot.dart';
import 'support/fake_money.dart';
import 'support/shots.dart';

/// 創業2年・時価総額2億円・黒字
Game _good() => Game.newGame(SetupConfig(traits: ['charm', 'gambler']), rng: ParkMiller(5))
  ..turn = 25
  ..cap = 2e8
  ..pre = 1e6;

void main() {
  tearDown(() => L.lang = 'ja');

  final key = GlobalKey();
  setUpAll(() async {
    if (shotDir != null) await loadRealFonts();
  });

  Future<(GameController, FakeAds, List<int>)> pumpApp(WidgetTester tester, {Game? game, Size size = const Size(844, 390)}) async {
    resetShopGuards();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ads = FakeAds();
    final asked = <int>[];
    final m = Monetization(prefs, ads: ads, store: FakeStore());
    await m.start();
    final ctl = GameController(prefs: prefs, newRandom: () => ParkMiller(77), money: m, review: ReviewPrompt(prefs, request: () async => asked.add(1)))..game = game;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(key: key, child: QuadrillionApp(controller: ctl)));
    await tester.pump();
    return (ctl, ads, asked);
  }

  Future<void> closeReport(WidgetTester tester, GameController ctl, List<LogEntry> news) async {
    showReport(ctl, news, ReportBase.of(ctl.game!));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('report-continue')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('report-continue')));
    await tester.pump();
    await tester.pump();
  }

  group('評価のお願い', () {
    test('創業1年以上・時価総額1億円以上・黒字・悪い知らせなし、が全部そろった月だけ', () {
      expect(ReviewPrompt.goodMonth(_good(), [LogEntry('よい知らせ', 'good')]), isTrue);
      expect(ReviewPrompt.goodMonth(_good()..turn = 11, []), isFalse);
      expect(ReviewPrompt.goodMonth(_good()..cap = 9.9e7, []), isFalse);
      expect(ReviewPrompt.goodMonth(_good()..pre = 0, []), isFalse);
      expect(ReviewPrompt.goodMonth(_good()..over = '倒産', []), isFalse);
      expect(ReviewPrompt.goodMonth(_good(), [LogEntry('わるい知らせ', 'bad')]), isFalse);
    });

    test('起動し直しても1度だけ。頼めなくても例外を出さない', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      var n = 0;
      Future<void> req() async {
        n++;
        throw StateError('x');
      }

      await ReviewPrompt(p, request: req).ask();
      await ReviewPrompt(p, request: req).ask();
      expect(n, 1);
    });

    testWidgets('良い月の報告を閉じたあとに頼む。広告・出来事・悪い知らせの月は次へ回す', (tester) async {
      final g = _good();
      final (ctl, ads, asked) = await pumpApp(tester, game: g);
      // 全画面広告が出た月
      ctl.money!.afterAdvance(5, 6);
      await closeReport(tester, ctl, []);
      expect(ads.interstitials, 1);
      expect(asked, isEmpty);
      // 選ぶ出来事がある月
      g.events.add(GameEvent(title: '出来事', text: '中身', choices: [Choice('はい', '', () => 'ok')]));
      await closeReport(tester, ctl, []);
      expect(ctl.sheet, isNotNull);
      expect(asked, isEmpty);
      g.events.clear();
      ctl.closeSheet();
      await tester.pump();
      // 悪い知らせの月
      await closeReport(tester, ctl, [LogEntry('わるい知らせ', 'bad')]);
      expect(asked, isEmpty);
      // 良い月
      await closeReport(tester, ctl, []);
      expect(asked, [1]);
      await closeReport(tester, ctl, []);
      expect(asked, [1]);
    });
  });

  group('動画のボタン', () {
    testWidgets('社長の画面：残りが20時間を切ったら出る。出ていないうちは読み込まない', (tester) async {
      final g = _good();
      final (ctl, ads, _) = await pumpApp(tester, game: g);
      g.hUsed = 200 - g.hMeet() - 20;
      ctl.setTab('pres');
      await tester.pump();
      expect(g.hNormalLeft(), closeTo(20, .001));
      expect(find.byKey(const ValueKey('ad-hours')), findsNothing);
      expect(ads.rewardPrepares, 0);
      g.hUsed += 1;
      ctl.render();
      await tester.pump();
      expect(find.byKey(const ValueKey('ad-hours')), findsOneWidget);
      expect(ads.rewardPrepares, greaterThan(0));
    });

    testWidgets('時間が足りない知らせに付き、見ると足りるようになる。足しても届かない・使ったあとは付けない', (tester) async {
      final g = _good();
      final (ctl, _, _) = await pumpApp(tester, game: g);
      g.hUsed = 300 - g.hMeet() - 5;
      expect(adHoursForShort(ctl, M(shortHoursMsg, [26, 5])), isNull, reason: '20時間足しても26時間には届かない');
      expect(adHoursForShort(ctl, 'お金が足りません'), isNull);
      final msg = g.needT('act')!;
      ctl.toast(msg);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('ad-hours')));
      await tester.pump();
      await tester.pump();
      expect(g.hLeft(), closeTo(25, .001));
      expect(g.needT('act'), isNull);
      expect(adHoursForShort(ctl, msg), isNull, reason: '1か月に1回');
    });
  });

  group('はじめの画面', () {
    testWidgets('初めての人は1回押すだけで、おすすめの設定で始まる', (tester) async {
      final (ctl, _, _) = await pumpApp(tester);
      ctl
        ..setYear(2025)
        ..setHome('us')
        ..setup.diff = 'hard'
        ..render();
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('quick-start')));
      await tester.pump();
      final g = ctl.game!;
      expect((g.mode, g.startYear, g.home, g.diff), ('world', 1980, 'jp', 'normal'));
      expect(ctl.setup.traits, ['noble', 'charm']);
      expect(g.hasT('noble') && g.hasT('charm'), isTrue);
      expect(ctl.sheet, isNotNull, reason: 'はじめの案内が開く');
      // セーブができたあとは出さない
      ctl
        ..closeSheet()
        ..game = null
        ..render();
      await tester.pump();
      expect(ctl.hasSave(), isTrue);
      expect(find.byKey(const ValueKey('quick-start')), findsNothing);
    });

    testWidgets('特性が2つそろうまで、押せない理由を出す', (tester) async {
      final (ctl, _, _) = await pumpApp(tester, size: const Size(844, 6000));
      expect(find.text('社長の特性をあと2つ選んでください'), findsOneWidget);
      ctl.setup.traits.add('charm');
      ctl.render();
      await tester.pump();
      expect(find.text('社長の特性をあと1つ選んでください'), findsOneWidget);
      ctl.setup.traits.add('noble');
      ctl.render();
      await tester.pump();
      expect(find.byKey(const ValueKey('need-traits')), findsNothing);
    });
  });

  for (final w in const [667.0, 844.0, 956.0]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('案内と始めの画面がはみ出さない（幅$w・字$scale倍）', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        if (w > 700) tester.view.padding = const FakeViewPadding(left: 59, right: 59, bottom: 21);
        final (ctl, _, _) = await pumpApp(tester, size: Size(w, w > 900 ? 440 : 385));
        expect(tester.takeException(), isNull);
        await shot(tester, key, 'v130-setup-$w-$scale');
        ctl
          ..setQuick()
          ..startNew()
          ..render();
        await tester.pump();
        expect(tester.takeException(), isNull);
        // 幅の狭い画面では右の帯が無いので、帯の中身を小窓で開く
        if (w < 900) openSideSheet(ctl);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('次にやること'), findsOneWidget);
        expect(tester.getSize(find.text('相棒を探す（社長の行動から）')).width, greaterThan(80), reason: '案内の文の幅が残っている');
        await shot(tester, key, 'v130-guide-$w-$scale');
      });
    }
  }
}
