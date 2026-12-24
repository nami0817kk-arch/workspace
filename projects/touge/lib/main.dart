// 峠の向こうへ — ゲーム本体は assets/game/ の HTML で、ここではそれを全画面の WebView で開くだけ。
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

const gameAsset = 'assets/game/index.html';
const _ink = Color(0xFF14323A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final controller = WebViewController();
  await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
  await controller.setBackgroundColor(_ink);
  // 途中保存。WebView の中の記憶域は消えることがあるので、アプリ側に残す（中身は ui.js が作る文字列）
  final prefs = await SharedPreferences.getInstance();
  await controller.addJavaScriptChannel('Save', onMessageReceived: (m) async {
    if (m.message == 'load') {
      await controller.runJavaScript('window.onSave(${jsonEncode(prefs.getString('touge'))})');
    } else {
      await prefs.setString('touge', m.message);
    }
  });
  // 選んだときの小さな振動（sound.js が呼ぶ）
  await controller.addJavaScriptChannel('Haptic', onMessageReceived: (m) => switch (m.message) {
        'heavy' => HapticFeedback.heavyImpact(),
        'medium' => HapticFeedback.mediumImpact(),
        'light' => HapticFeedback.lightImpact(),
        _ => HapticFeedback.selectionClick(),
      });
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
