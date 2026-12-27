import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/game.dart';
import 'monetization/ad_service.dart';
import 'monetization/monetization.dart';
import 'monetization/purchase_service.dart';
import 'ui/app.dart';
import 'ui/controller.dart';
import 'ui/review_prompt.dart';
import 'ui/world_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 横画面だけ（1.1.0+25 から。iPhone も iPad も横）
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  // 本物の経済の統計（24か国×1980〜2025年）
  try {
    EconData.current = loadEcon(await rootBundle.loadString('assets/econ/econ.json'));
  } catch (_) {
    // 読めなければ内蔵の最小データで動く（game_real.dart の econData）
  }
  // 世界の地図の国の形（Natural Earth・パブリックドメイン。1.1.0+41）。読めなければ国を丸で描く
  try {
    WorldShapes.current = WorldShapes.parse(await rootBundle.loadString('assets/map/world.json'));
  } catch (_) {}
  // 同梱フォント(OFL)のライセンス文を「ライセンス」画面に載せる。OFL は同梱時に添付を求めている
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Noto Sans JP'], await rootBundle.loadString('assets/fonts/OFL-NotoSansJP.txt'));
  });
  final prefs = await SharedPreferences.getInstance();
  // 広告と課金（1.1.0+43）。iOS 以外（テスト）では何もしない実装になる。準備は起動を待たせずに裏で
  final money = Monetization(prefs, ads: createAdService(), store: createPurchaseService());
  final ctl = GameController(prefs: prefs, money: money, review: ReviewPrompt(prefs));
  unawaited(money.start(ticketSaved: ctl.armSaved));
  runApp(QuadrillionApp(controller: ctl));
}
