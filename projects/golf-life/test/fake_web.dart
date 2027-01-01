import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// 立体の試合の代わり。golf.play を受けたら、[holes] の打数（自分、相手）をすぐ返す。
class FakeWeb extends WebViewPlatform {
  FakeWeb(this.holes);
  List<List<int>> holes;

  /// 大会を最後まで終えるか。false なら、途中で止まる。
  bool finish = true;

  /// 自分が勝てないとき、優勝する人（1 相手、2からほかの選手）。
  int champion = 1;

  /// その日の良かったこと。
  List<int> day = [0, 5, 0];
  /// 月の練習の、3球の出来。
  /// 月の練習を、最後まで打つか。false なら、1球で止まる。
  bool rangeEnd = true;
  final plays = <Map<String, dynamic>>[], preps = <Map<String, dynamic>>[];

  /// 開いたページの数。[asleep] なら、裏で止められたつもりで ready を返さない。
  int pages = 0;
  bool asleep = false;

  /// false なら、コースを作れなかったつもりで start を返さない。
  bool builds = true;

  /// ホールの途中で抜けたときの、1打ごとの知らせ。
  Map<String, Object?>? mid;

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
  Future<void> loadFlutterAsset(String key) async {
    web.pages++;
    if (!web.asleep) tell({'kind': 'ready'});
  }
  @override
  Future<void> loadRequest(LoadRequestParams params) async {}
  @override
  Future<void> runJavaScript(String js) async {
    if (js.startsWith('golf.prep(')) return web.preps.add(jsonDecode(js.substring('golf.prep('.length, js.length - 1)) as Map<String, dynamic>);
    final cfg = jsonDecode(js.substring('golf.play('.length, js.length - 1)) as Map<String, dynamic>;
    web.plays.add(cfg);
    if (web.builds) tell({'kind': 'start'});
    if (cfg['range'] != null) {
      Map<String, Object?> at(List<int> marks, [List<String> arts = const []]) => {'hole': 3, 'place': 'near', 'marks': marks, 'sure': {'wedge': 12.5, 'stop': 30, 'high': 9}, 'pot': {'wedge': 8}, 'hits': {'high': 3}, 'arts': arts, 'over': false};
      tell({'kind': 'range', 'at': at([2])});
      if (web.rangeEnd) tell({'kind': 'range', 'at': at([2, 1, 2, 3], ['low']), 'end': true});
      return;
    }
    if (cfg['drill'] != null) {
      tell({'kind': 'drill', 'sum': 21.5});
      return tell({'kind': 'quit'});
    }
    final card = [...cfg['card'] as List];
    int lead() => card.fold(0, (a, c) => a + ((c as List)[0] as int) - (c[1] as int));
    for (final h in web.holes) {
      card.add(h);
      tell({'kind': 'hole', 'card': [...card], 'marks': {'0': [1.5, 80]}, 'n': h[0], 'perf': 1, 'drive': 180 + h[0], 'near': 1.5, if (cfg['start'] != null) 'sum': lead() < 0 ? [-30, 0] : [20, 0], 'water': 0, 'sand': 1, 'putt': 3, 'save': 0, 'miss': 0.4, 'gauge': 1, 'day': web.day, 'field': const [[0, 0, 0]]});
    }
    if (web.mid case final mid?) tell({'kind': 'shot', 'mid': mid});
    final won = lead() < 0;
    // 「次へ」を続けて2回押した人のつもりで、2度送る
    for (var i = 0; web.finish && i < 2; i++) {
      tell({'kind': 'done', 'place': won ? 1 : web.champion + 1, 'champ': won ? 0 : web.champion, 'over': 2});
    }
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
