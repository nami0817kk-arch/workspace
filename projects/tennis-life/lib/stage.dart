import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

const _soundKey = 'sound';

/// 試合の見せ場（assets/match.html）。3D を読むのに時間がかかるので、1つを使い回す。
///
/// 動かない端末やテストでは何も映さず、[play] はすぐ終わる。試合そのものは止まらない。
class Stage {
  Stage._();
  static final instance = Stage._();

  WebViewController? _web;
  final _loaded = Completer<void>();
  bool _ready = false;

  /// 読み終えて、映せるようになったか。
  final ready = ValueNotifier(false);

  /// 全面の絵が出ている間は、上の得点を隠す。
  final cut = ValueNotifier(false);
  final sound = ValueNotifier(true);

  /// いま開いているコート。読み終えるのが遅れたとき・読み直したときに、開き直す。
  Map<String, Object>? _court;
  String? _until;
  Completer<void>? _playing;

  /// 前もって読み始める。何度呼んでもよい。
  void warm() {
    if (_web != null || WebViewPlatform.instance == null) return;
    final params = WebViewPlatform.instance is WebKitWebViewPlatform
        // 押さなくても音を出せるようにする
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true, mediaTypesRequiringUserAction: const {})
        : const PlatformWebViewControllerCreationParams();
    _web = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xff0b2239))
      ..addJavaScriptChannel('Stage', onMessageReceived: (m) => _hear(m.message))
      ..setNavigationDelegate(NavigationDelegate(onWebResourceError: (e) {
        // 裏にいる間に片付けられることがある。読み直し、待っている試合は先へ進める
        if (e.errorType != WebResourceErrorType.webContentProcessTerminated) return;
        _setReady(false);
        _playing?.complete();
        _playing = null;
        _web?.reload();
      }))
      ..loadFlutterAsset('assets/match.html');
    unawaited(SharedPreferences.getInstance().then((p) => sound.value = p.getBool(_soundKey) ?? true));
  }

  void _setReady(bool on) => ready.value = _ready = on;

  void _hear(String message) {
    switch (message) {
      case 'ready':
        _setReady(true);
        if (!_loaded.isCompleted) _loaded.complete();
        _send('sound(${sound.value})');
        if (_court case final c?) _send('open(${jsonEncode(c)})');
      case 'failed':
        debugPrint('試合の3Dを読めない');
        if (!_loaded.isCompleted) _loaded.complete();
      case 'cut1' || 'cut0':
        cut.value = message == 'cut1';
      case _ when message == _until:
        _playing?.complete();
        _playing = null;
        _until = null;
    }
  }

  void _send(String call) {
    if (_ready) _web!.runJavaScript('stage.$call');
  }

  /// 読み終えるのを待って、コートを開く。待ちきれなければ絵だけで進める。
  Future<void> open(Map<String, Object> court) async {
    warm();
    if (_web == null) return;
    _court = court;
    _send('open(${jsonEncode(court)})');
    await _loaded.future.timeout(const Duration(seconds: 12), onTimeout: () {});
  }

  void idle() => _send('idle()');
  void aim(String shot) => _send('aim(${jsonEncode(shot)})');
  void finish(bool won) => _send('finish($won)');
  void stop() {
    _court = null;
    _send('stop()');
  }

  /// 勝負どころを、選ぶ直前まで見せる。
  Future<void> moment(Map<String, Object> m) => _play('moment(${jsonEncode(m)})', 'ask');

  /// 選んだ打ち方を、決着まで見せる。
  Future<void> hit(Map<String, Object> m) => _play('hit(${jsonEncode(m)})', 'done');

  Future<void> _play(String call, String until) async {
    if (!_ready) return;
    final c = _playing = Completer<void>();
    _until = until;
    _send(call);
    await c.future.timeout(const Duration(seconds: 25), onTimeout: () {});
  }

  void toggleSound() {
    sound.value = !sound.value;
    _send('sound(${sound.value})');
    unawaited(SharedPreferences.getInstance().then((p) => p.setBool(_soundKey, sound.value)));
  }

  /// 映っていない間は [still] を見せる。
  Widget view(Widget still) => ValueListenableBuilder(
        valueListenable: ready,
        builder: (context, on, _) => Stack(fit: StackFit.expand, children: [
          if (_web case final web?) WebViewWidget(controller: web),
          if (!on) still,
        ]),
      );
}
