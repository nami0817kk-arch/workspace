// 広告と課金の画面（購入の小窓・鍵のかかったセーブ・設定・動画で社長の時間）を、iPhone の横（844×390）と
// iPad の横（1194×834）の日英で描き、はみ出し・日本語の残り・読み込み中のまま、が無いかを見る（1.1.0+43）。
// QUAD_SHOTS にフォルダを渡すと PNG に書き出す（目で見るため。画像はコミットしない）。
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/monetization/monetization.dart';
import 'package:quadrillion/monetization/purchase_service.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:quadrillion/ui/real_screens.dart';
import 'package:quadrillion/ui/sheets.dart';
import 'package:quadrillion/ui/shop.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bot.dart';
import 'support/fake_money.dart';
import 'support/shots.dart';

final _cjk = RegExp('[　-ヿ㐀-鿿＀-￯]');

void main() {
  setUpAll(() async {
    if (shotDir != null) await loadRealFonts();
  });
  tearDown(() => L.lang = 'ja');

  for (final size in const [Size(844, 390), Size(1194, 834)]) {
    for (final lang in const ['ja', 'en']) {
      final tag = '${size.width.round()}x${size.height.round()}-$lang';
      testWidgets('広告と課金の画面 $tag', (tester) async {
        final g = Game.newGame(SetupConfig(mode: 'world', year: 1980, traits: ['charm', 'gambler']), rng: ParkMiller(5));
        final raw = jsonEncode(g.toJson());
        SharedPreferences.setMockInitialValues({slotKey(1): raw, slotKey(2): raw, slotKey(3): raw});
        final prefs = await SharedPreferences.getInstance();
        final store = FakeStore();
        final m = Monetization(prefs, ads: FakeAds(), store: store);
        await m.start();
        final ctl = GameController(prefs: prefs, newRandom: () => ParkMiller(77), lang: lang, money: m);
        final key = GlobalKey();
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(RepaintBoundary(key: key, child: QuadrillionApp(controller: ctl)));
        await tester.pump();

        Future<void> check(String name) async {
          // 値段の取得など、裏の待ちを実時間で終わらせてから見る（app-pitfalls 4番：読み込み中のまま撮らない）
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$tag $name');
          expect(find.byType(CircularProgressIndicator), findsNothing, reason: '$tag $name が読み込み中のまま');
          expect(find.textContaining('値段を確かめています'), findsNothing, reason: '$tag $name');
          expect(find.textContaining('Checking the price'), findsNothing, reason: '$tag $name');
          expect(find.byType(Text), findsAtLeastNWidgets(3), reason: '$tag $name に文字がほとんど無い');
          if (lang == 'en') {
            final ja = [
              for (final e in find.byWidgetPredicate((w) => w is RichText).evaluate()) (e.widget as RichText).text.toPlainText()
            ].where((t) => _cjk.hasMatch(t) && t != '日本語' && t != '言語 / Language').toList();
            expect(ja, isEmpty, reason: '$tag $name に日本語が残っている: ${ja.take(8).join(' / ')}');
          }
          await shot(tester, key, 'quad-$tag-$name');
        }

        // 1. はじめの画面：枠2・3に鍵
        await check('1-setup-locked');
        // 2. 鍵から開いた購入の小窓
        openShop(ctl, why: slotLockWhy(2));
        await check('2-shop-from-lock');
        // 3. 「セーブを増やす」を買ったあと（購入済みの札・鍵が外れる）
        await store.deliver(PurchaseService.saveSlotsId);
        await check('3-shop-owned');
        ctl.closeSheet();
        await check('4-setup-unlocked');
        // 5. 設定（購入・購入を復元・プライバシーポリシー・サポート）
        expect(ctl.load(1), isTrue);
        await tester.pump();
        openSettings(ctl);
        await check('5-settings');
        await tester.ensureVisible(find.byKey(const ValueKey('settings-terms')));
        await check('5b-settings-links');
        // 6. 社長の行動の小窓（動画で社長の時間）
        ctl.game!.ap = 0; // 時間を使い切ったときだけ、動画のボタンが出る（1.3.0）
        openPresSheet(ctl);
        await check('6-pres-ad-hours');
        expect(find.byKey(const ValueKey('ad-hours')), findsOneWidget);
        // 7. 時間が足りないときの知らせに付く動画のボタン
        ctl.game!.hUsed = ctl.game!.hLeft() + ctl.game!.hUsed - 5;
        ctl.toast(M(shortHoursMsg, [8, 5]));
        await check('7-short-ad-hours');
        expect(find.byKey(const ValueKey('ad-hours')), findsOneWidget);
      });
    }
  }
}
