// 峠の向こうへ — ゲーム本体は assets/game/ の HTML で、ここではそれを全画面の WebView で開くだけ。
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

const gameAsset = 'assets/game/index.html';
const _ink = Color(0xFF14323A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final controller = WebViewController();
  await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
  await controller.setBackgroundColor(_ink);
  await controller.loadFlutterAsset(gameAsset);
  runApp(MaterialApp(
    title: '峠の向こうへ',
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      backgroundColor: _ink,
      resizeToAvoidBottomInset: false,
      body: WebViewWidget(controller: controller),
    ),
  ));
}
