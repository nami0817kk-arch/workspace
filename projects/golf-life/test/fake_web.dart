import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// 立体の試合の代わり。golf.play を受けたら、[holes] の打数（自分、相手）をすぐ返す。
class FakeWeb extends WebViewPlatform {
  FakeWeb(this.holes);
  List<List<int>> holes;

  /// 大会を最後まで終えるか。false なら、途中で止まる。
  bool finish = true;

  /// その日の良かったこと。
  List<int> day = [0, 5, 0];
  final plays = <Map<String, dynamic>>[];

  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams p) => _Controller(p, this);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams p) => _Delegate(p);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams p) => _View(p);
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params, this.web) : super.implementation();
  final FakeWeb web;
  late JavaScriptChannelParams channel;
  void tell(Map<String, Object?> m) => Future.microtask(() => channel.onMessageReceived(JavaScriptMessage(message: jsonEncode(m))));

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams p) async => channel = p;
  @override
  Future<void> loadFlutterAsset(String key) async => tell({'kind': 'ready'});
  @override
  Future<void> loadRequest(LoadRequestParams params) async {}
  @override
  Future<void> runJavaScript(String js) async {
    final cfg = jsonDecode(js.substring('golf.play('.length, js.length - 1)) as Map<String, dynamic>;
    web.plays.add(cfg);
    final card = [...cfg['card'] as List];
    for (final h in web.holes) {
      card.add(h);
      tell({'kind': 'hole', 'card': [...card], 'marks': {'0': [1.5, 80]}, 'n': h[0], 'perf': 1, 'gauge': 1, 'day': web.day});
    }
    if (web.finish) tell({'kind': 'done'});
  }

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate d) async {}
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback f) async {}
}

class _View extends PlatformWebViewWidget {
  _View(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
