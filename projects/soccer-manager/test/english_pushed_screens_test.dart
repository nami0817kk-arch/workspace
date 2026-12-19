import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:soccer_manager/l10n/app_localizations.dart';
import 'package:soccer_manager/l10n/tr.dart';
import 'package:soccer_manager/main.dart';
import 'package:soccer_manager/monetization/ad_service.dart';
import 'package:soccer_manager/monetization/monetization_controller.dart';
import 'package:soccer_manager/screens/contract_board_screen.dart';
import 'package:soccer_manager/screens/contract_offer_screen.dart';
import 'package:soccer_manager/screens/inbox_screen.dart';
import 'package:soccer_manager/screens/owner_work_screen.dart';
import 'package:soccer_manager/screens/player_compare_screen.dart';
import 'package:soccer_manager/screens/player_detail_screen.dart';
import 'package:soccer_manager/screens/staff_negotiation_screen.dart';
import 'package:soccer_manager/screens/transfer_bid_screen.dart';
import 'package:soccer_manager/screens/youth_intake_screen.dart';
import 'package:soccer_manager/state/game_state.dart';
import 'package:soccer_manager/state/settings_controller.dart';

import 'support/app_fonts.dart';
import 'support/stub_purchase_service.dart';

/// 1.3.0 の英語の見直し(2026-12-20)。screen_render_test はクイックアクセスの
/// 画面、landscape_usability_test は左のメニューのページを見ているが、
/// ボタンから開く画面(入札・契約・スタッフ交渉・選手詳細など)は英語の
/// 横画面で一度も描画していなかった。英語は日本語より横に長いので、
/// 小さい横画面の iPhone と iPad、文字 1.3 倍で、はみ出しが無いことを見る。
void main() {
  setUpAll(loadAppFonts);

  const sizes = <String, Size>{
    '667x375': Size(667, 375),
    '1032x1376': Size(1032, 1376),
  };

  for (final entry in sizes.entries) {
    for (final scale in const [1.0, SettingsController.maxTextScale]) {
      final scaleLabel = '${(scale * 100).round()}%';
      testWidgets('pushed screens render cleanly in English '
          '(${entry.key}, text $scaleLabel)', (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = entry.value;

        SharedPreferences.setMockInitialValues({});
        late final SettingsController settings;
        late final MonetizationController monetization;
        late final GameState game;
        await tester.runAsync(() async {
          settings = SettingsController();
          await settings.init();
          monetization = MonetizationController(
            adService: NoOpAdService(),
            purchases: StubPurchaseService(),
          );
          await monetization.initialize();
          game = GameState();
          await game.startNewGame('Test FC');
        });
        // settings.init() が保存値で上書きするので、その後で英語にする。
        Tr.language = AppLanguage.english;
        addTearDown(() => Tr.language = AppLanguage.system);

        final own = game.userTeam.players;
        final target = game.transferTargets.first;
        final staff = game.save!.staffCandidates;
        final screens = <String, WidgetBuilder>{
          'player detail': (_) => PlayerDetailScreen(playerId: own.first.id),
          'player compare': (_) => PlayerCompareScreen(
              playerAId: own[0].id, playerBId: own[1].id),
          'transfer bid': (_) => TransferBidScreen(playerId: target.id),
          'contract renewal': (_) =>
              ContractOfferScreen(player: own.first, kind: ContractKind.renewal),
          'contract signing': (_) =>
              ContractOfferScreen(player: target, kind: ContractKind.signing),
          if (staff.isNotEmpty)
            'staff negotiation': (_) =>
                StaffNegotiationScreen(staff: staff.first),
          'inbox': (_) => const InboxScreen(),
          'youth intake': (_) => const YouthIntakeScreen(),
          'contract board': (_) => const ContractBoardScreen(),
          'owner work': (_) => const OwnerWorkScreen(),
        };

        Widget wrap(Widget child) => MultiProvider(
              providers: [
                ChangeNotifierProvider<GameState>.value(value: game),
                ChangeNotifierProvider<SettingsController>.value(
                    value: settings),
                ChangeNotifierProvider<MonetizationController>.value(
                    value: monetization),
              ],
              child: MaterialApp(
                locale: const Locale('en'),
                theme: const SoccerManagerApp()
                    .buildTheme(Brightness.light, boldText: false),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, inner) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: inner!,
                ),
                home: child,
              ),
            );

        final failures = <String>[];
        for (final s in screens.entries) {
          await tester.pumpWidget(wrap(Builder(builder: s.value)));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          final err = tester.takeException();
          if (err != null) {
            failures.add('${s.key}: ${err.toString().split('\n').first}');
          }
        }
        expect(failures, isEmpty,
            reason: 'English ${entry.key} text $scaleLabel:\n'
                '${failures.join('\n')}');
      }, timeout: const Timeout(Duration(minutes: 3)));
    }
  }
}
