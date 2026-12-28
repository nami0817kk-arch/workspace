import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/lang.dart';
import 'monetization/ad_service.dart';
import 'monetization/monetization.dart';
import 'monetization/purchase_service.dart';
import 'sound/audio_backend.dart';
import 'sound/sound.dart';
import 'store/review_prompt.dart';
import 'ui/app.dart';
import 'ui/gm_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 端末の言語で決める(日本語なら日本語、ほかは英語)。--dart-define=LANG=en を渡したときはそちら
  if (const String.fromEnvironment('LANG').isEmpty) setLangFromDevice(PlatformDispatcher.instance.locale.languageCode);
  // 横画面だけ(左右どちら向きでも)
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  // 同梱フォント(OFL)のライセンス文を「ライセンス」画面に載せる。OFL は同梱時に添付を求めている
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['Noto Sans JP'], await rootBundle.loadString('assets/fonts/OFL-NotoSansJP.txt'));
  });
  final prefs = await SharedPreferences.getInstance();
  // 効果音(設定で切れる。既定はオン)
  Sfx.enabled = prefs.getBool('gmSound') ?? true;
  Sfx.backend = AudioplayersBackend();
  final money = Monetization(prefs,
      ads: createAdService(), store: createPurchaseService());
  final controller = GmController(money: money, prefs: prefs, review: ReviewPrompt(prefs));
  // 広告SDKの準備は待たずに画面を出す(読み込みは裏で続く)
  unawaited(money.start(ticketSaved: controller.rookieSaved));
  // 長く裏にいた後は手元の広告が期限切れになっている。戻ったら読み直す
  AppLifecycleListener(onResume: money.refreshAds);
  runApp(BasketballCareerApp(controller: controller));
}
