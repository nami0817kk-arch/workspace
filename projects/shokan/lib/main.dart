// 陣形の勇者（仮題）— ヴァンサバ×デッキの試作を、iPhone で遊ぶための入れ物。
//
// ゲーム本体は HTML の試作（assets/game/index.html）で、ここではそれを全画面の
// WebView で開くだけ。試作の正は claude.ai の Artifact で、更新したら
// tool/sync_game.py で assets へ写す。
//
// 保存: ゲームは localStorage に書く。WebView のファイル読み込みでは消えることが
// あるので、同梱の HTML の頭に入れた小さな仕掛けが、書いた値を ShokanStore という
// 窓口でアプリ側（shared_preferences）にも渡す。起動したらアプリ側の値を
// localStorage へ戻し、違っていたら一度だけ読み込み直す。
//
// 広告と課金: 全画面広告と「広告を消す」（lib/monetization/。塔の意志を写したもの）。
// ゲームからの頼みは ShokanApp という窓口で受ける（lib/game/bridge.dart）。
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'game/bridge.dart';
import 'monetization/ad_service.dart';
import 'monetization/monetization.dart';
import 'monetization/purchase_service.dart';

/// 同梱したゲームの HTML の場所。テストからも参照する。
const gameAsset = 'assets/game/index.html';

/// WebView の中で開かず、外のブラウザに渡すリンクか（http/https。同梱の HTML は file: なので当たらない）。
bool isExternalLink(String url) => url.startsWith('https://') || url.startsWith('http://');

/// ゲームが保存する値の名前（兵舎・解放・工房などの記録と、音のオンオフ）。
const storeKeys = ['shokan-yamafuda-v2', 'shokan-mute'];

/// 裏に回る時にゲームへ送る JS（遊んでいる最中なら一時停止を押す）。
const pauseJs = "(function(){var p=document.getElementById('pause'),o=document.getElementById('paused');"
    "if(p&&(!o||o.hidden)&&document.getElementById('title').hidden)p.click()})()";

/// 起動時にアプリ側の値を localStorage へ戻す JS。違っていたら一度だけ読み込み直す
/// （ゲームは読み込みの最初に localStorage を読むため）。
String restoreJs(Map<String, String> data) =>
    '(function(d){var ch=false;for(var k in d){if(localStorage.getItem(k)!==d[k]){localStorage.setItem(k,d[k]);ch=true}}'
    "if(ch&&!sessionStorage.getItem('shokan-restored')){sessionStorage.setItem('shokan-restored','1');location.reload();return 1}return 0})(${jsonEncode(data)})";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  final money = Monetization(prefs, ads: createAdService(), store: createPurchaseService());
  // 広告SDKとストアの準備は待たずに画面を出す（読み込みは裏で続く）
  unawaited(money.start());
  // 長く裏にいた後は手元の広告が期限切れになっている。戻ったら読み直す
  AppLifecycleListener(onResume: money.refreshAds);
  runApp(ShokanApp(money: money));
}

class ShokanApp extends StatelessWidget {
  const ShokanApp({super.key, required this.money});
  final Monetization money;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '陣形の勇者',
      debugShowCheckedModeBanner: false,
      home: GameScreen(money: money),
    );
  }
}

/// ゲームから届いた保存の知らせ（{"k": 名前, "v": 値か null}）を読み解く。
/// 名前が知らないものなら null を返し、何もしない。
({String key, String? value})? parseStoreMessage(String message) {
  try {
    final m = jsonDecode(message);
    if (m is! Map) return null;
    final k = m['k'];
    final v = m['v'];
    if (k is! String || !storeKeys.contains(k)) return null;
    if (v != null && v is! String) return null;
    return (key: k, value: v as String?);
  } catch (_) {
    return null;
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.money});
  final Monetization money;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final WebViewController _controller;
  late final GameBridge _bridge;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bridge = GameBridge(
      money: widget.money,
      runJs: (js) async {
        try {
          await _controller.runJavaScript(js);
        } catch (_) {
          // ページの読み込み前など。次の pushApp で追いつく
        }
      },
    );
    // 購入が後から届いた（家族の承認・別の端末・返金）ときも、ゲーム本体に伝える
    widget.money.addListener(_onMoney);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0F1A14))
      ..addJavaScriptChannel('ShokanStore', onMessageReceived: (msg) => _store(msg.message))
      ..addJavaScriptChannel('ShokanApp', onMessageReceived: (msg) => unawaited(_bridge.handle(msg.message)))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => _boot(),
        // プライバシーポリシーなどのリンクは、ゲームの画面を離れずに外のブラウザで開く
        onNavigationRequest: (req) {
          if (isExternalLink(req.url)) {
            unawaited(launchUrl(Uri.parse(req.url), mode: LaunchMode.externalApplication));
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadFlutterAsset(gameAsset);
  }

  @override
  void dispose() {
    widget.money.removeListener(_onMoney);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _controller.runJavaScript(pauseJs).catchError((_) {});
    }
  }

  void _onMoney() => unawaited(_bridge.pushApp());

  Future<void> _store(String message) async {
    final r = parseStoreMessage(message);
    if (r == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (r.value == null) {
      await prefs.remove(r.key);
    } else {
      await prefs.setString(r.key, r.value!);
    }
  }

  Future<void> _boot() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, String>{};
    for (final k in storeKeys) {
      final v = prefs.getString(k);
      if (v != null) data[k] = v;
    }
    try {
      await _controller.runJavaScript(restoreJs(data));
    } catch (_) {
      // 読み込み直しの途中など。次の onPageFinished でもう一度呼ばれる
    }
    if (mounted) setState(() => _loading = false);
    // 値段と広告なしかを渡す（タイトルの「広告を消す」のボタン）
    await _bridge.pushApp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1A14),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading) const Center(child: CircularProgressIndicator(color: Color(0xFFE8C25A))),
        ],
      ),
    );
  }
}
