// ignore_for_file: invalid_use_of_visible_for_testing_member
// 課金アイテムの審査用の1枚（値段のボタンが写った画面）を 1206x2622 で書き出す。手で回す:
//   flutter test tool/ticket_shot_test.dart --dart-define=OUT=<書き出す先のフォルダ>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/store/purchase_service.dart';
import 'package:boxing_boss/store/tickets.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/odds_ui.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:boxing_boss/ui/ticket_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store implements PurchaseService {
  @override
  Future<void> initialize({required Future<void> Function(Product product) onDelivered, required Future<void> Function(Product product) onRevoked}) async {}
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<String?> priceOf(Product p) async => {Product.ticket1: '¥300', Product.ticket3: '¥800', Product.ticket10: '¥2,400'}[p];
  @override
  Future<PurchaseOutcome> buy(Product p) async => PurchaseOutcome.canceled;
  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;
  @override
  Future<bool?> hasEntitlement() async => null;
  @override
  void dispose() {}
}

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

void main() {
  testWidgets('ticket shot', (tester) async {
    const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      await _font('NotoSansJP', ['assets/fonts/NotoSansJP-Regular.ttf', 'assets/fonts/NotoSansJP-Bold.ttf']);
      await _font('ShipporiMincho', ['assets/fonts/ShipporiMinchoB1-ExtraBold.ttf']);
      await _font('MaterialIcons', ['${Platform.environment['FLUTTER_ROOT'] ?? 'C:/Users/Public/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
    });
    for (final ja in [true, false]) {
      Lang.ja = ja;
      tester.view.physicalSize = const Size(1206, 2622);
      tester.view.devicePixelRatio = 3;
      final ctl = GameController(Game.newGame(21));
      ctl.tickets = Tickets(purchases: _Store());
      await tester.runAsync(() => ctl.tickets.initialize());
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: Scaffold(
            appBar: AppBar(backgroundColor: C.bg, title: Text(tr('スカウト', 'Scouting'), style: ts(17, w: FontWeight.w700))),
            body: Column(children: [
              MentorBox(ctl: ctl),
              const Spacer(),
              Container(
                decoration: const BoxDecoration(color: C.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
                child: TicketShop(ctl: ctl),
              ),
            ]),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 3);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File('$out/ticket_review_${ja ? 'ja' : 'en'}.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    for (final ja in [true, false]) {
      Lang.ja = ja;
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: MentorOddsSheet()))),
      ));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 3);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/odds_${ja ? 'ja' : 'en'}.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    tester.view.reset();
  });
}
