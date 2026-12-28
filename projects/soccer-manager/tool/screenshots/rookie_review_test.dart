/// 新人選手チケットの画面を、点検用と課金の審査用(App Store Connect に1枚ずつ
/// 付ける)に撮る。CI では回らない。
///
///     flutter test tool/screenshots/rookie_review_test.dart
///
/// 出力: `build/rookie_review/<言語>/*.png`。撮ったら必ず目で見る。
library;

// ignore_for_file: depend_on_referenced_packages, invalid_use_of_visible_for_testing_member

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soccer_manager/l10n/app_localizations.dart';
import 'package:soccer_manager/l10n/tr.dart';
import 'package:soccer_manager/main.dart';
import 'package:soccer_manager/models/player.dart';
import 'package:soccer_manager/models/rookie_plan.dart';
import 'package:soccer_manager/monetization/ad_service.dart';
import 'package:soccer_manager/monetization/monetization_controller.dart';
import 'package:soccer_manager/monetization/purchase_service.dart';
import 'package:soccer_manager/screens/player_detail_screen.dart';
import 'package:soccer_manager/screens/rookie_screen.dart';
import 'package:soccer_manager/screens/youth_intake_screen.dart';
import 'package:soccer_manager/screens/youth_screen.dart';
import 'package:soccer_manager/state/game_state.dart';
import 'package:soccer_manager/state/settings_controller.dart';
import 'package:soccer_manager/widgets/supporter_section.dart';

import '../../test/support/fake_store_kit.dart';

final _shot = GlobalKey();

void main() {
  for (final language in [AppLanguage.japanese, AppLanguage.english]) {
    final code = language == AppLanguage.japanese ? 'ja' : 'en';
    testWidgets('撮る $code', (t) async {
      await t.runAsync(() async {
        for (final (family, files) in [
          (
            'NotoSansJP',
            [
              'assets/fonts/NotoSansJP-Regular.ttf',
              'assets/fonts/NotoSansJP-Bold.ttf'
            ]
          ),
          (
            'ShipporiMincho',
            [
              'assets/fonts/ShipporiMincho-Regular.ttf',
              'assets/fonts/ShipporiMincho-SemiBold.ttf'
            ]
          ),
          (
            'MaterialIcons',
            [
              '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
            ]
          ),
        ]) {
          final l = FontLoader(family);
          for (final f in files) {
            l.addFont(
                Future.value(ByteData.view(File(f).readAsBytesSync().buffer)));
          }
          await l.load();
        }
      });
      t.view.physicalSize = const Size(874, 402);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      addTearDown(() => Tr.language = AppLanguage.system);
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
      InAppPurchasePlatform.instance = FakeStoreKit();
      late final SettingsController settings;
      late final MonetizationController money;
      late final GameState game;
      await t.runAsync(() async {
        settings = SettingsController();
        await settings.init();
        Tr.language = language;
        money = MonetizationController(
            adService: NoOpAdService(), purchases: StorePurchaseService());
        await money.initialize();
        game = GameState();
        await game.startNewGame('FC Nagisa');
      });

      Future<void> save(String name) async {
        await t.pump(const Duration(milliseconds: 300));
        await t.runAsync(() async {
          final b = _shot.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final data = await (await b.toImage(pixelRatio: 3))
              .toByteData(format: ui.ImageByteFormat.png);
          File('build/rookie_review/$code/$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(data!.buffer.asUint8List());
        });
      }

      Future<void> show(Widget home) async {
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(RepaintBoundary(
          key: _shot,
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: settings),
              ChangeNotifierProvider.value(value: money),
              ChangeNotifierProvider.value(value: game),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: const SoccerManagerApp()
                  .buildTheme(Brightness.light, boldText: false),
              locale: Locale(code),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: home,
            ),
          ),
        ));
        await t.pumpAndSettle();
      }

      Finder key(String k) => find.byKey(ValueKey(k));
      final plan = RookiePlan(
        name: Tr.pick('佐伯 蓮', 'Ren Saeki'),
        position: Position.aml,
        leftFooted: false,
        height: 176,
        strength: RookieStrength.dribbling,
        potential: 99,
        personality: PlayerPersonality.ambitious,
        traits: [
          PlayerTrait.silkyDribbler,
          PlayerTrait.homeBoy,
          PlayerTrait.wonderkid
        ],
      );

      await show(const YouthScreen(section: YouthSection.team));
      await save('00_youth_top');
      await t.scrollUntilVisible(key('rookie-open'), 150,
          scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      await save('01_youth');
      await show(const YouthIntakeScreen());
      await save('02_intake');
      await show(const RookieScreen());
      await save('03_empty');
      game.save!.rookies.add(plan);
      await show(const RookieScreen());
      await save('04_create');
      for (final (i, dy) in [(5, -290.0), (6, -290.0), (7, -290.0), (8, -900.0)]) {
        await t.drag(key('rookie-choices'), Offset(0, dy));
        await t.pumpAndSettle();
        await save('0${i}_create');
      }
      await show(const YouthIntakeScreen());
      await save('09_intake_waiting');
      await show(const Scaffold(body: TicketShop()));
      await save('10_shop');
      await show(const Scaffold(
          body: SingleChildScrollView(child: SupporterSection())));
      await save('11_settings');
      await t.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
      await t.pumpAndSettle();
      await save('12_settings2');
      await t.runAsync(() => game.startNextSeason());
      final p = game.save!.youthProspects.firstWhere((p) => p.made != null);
      await show(const YouthScreen(section: YouthSection.team));
      await save('13_youth_after');
      await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await t.pumpAndSettle();
      await save('13b_youth_after');
      await show(PlayerDetailScreen(playerId: p.id));
      await save('14_detail');
      await t.pumpWidget(const SizedBox());
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
