import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'cast.dart';

const _soundKey = 'sound';

/// 試合の見せ場と、本拠地・練習・対戦前の背景（assets/match.html）。3D を読むのに時間がかかるので、1つを使い回す。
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

  /// 球が落ちて、どちらの点か決まった瞬間。
  VoidCallback? onCall;

  /// 必殺技を打つ瞬間。名前の絵を見せ終えたら、球が飛ぶ。true は自分の技。
  Future<void> Function(bool mine)? onArt;

  /// いま映している場面と、それを頼んだ画面。読み終えるのが遅れたとき・読み直したときに、映し直す。
  String? _showing;

  /// 主人公の姿。
  String? _me;
  Object? _owner;

  /// 画面が替わっても、同じ1枚を持って移る。
  final _view = GlobalKey();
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
        if (_me case final m?) _send(m);
        if (_showing case final s?) _send(s);
      case 'failed':
        debugPrint('試合の3Dを読めない');
        if (!_loaded.isCompleted) _loaded.complete();
      case 'call':
        onCall?.call();
      case 'artMe' || 'artFoe':
        final show = onArt;
        show == null ? _send('go()') : unawaited(show(message == 'artMe').then((_) => _send('go()')));
      case 'cut1' || 'cut0':
        cut.value = message == 'cut1';
      case _ when message == _until:
        _playing?.complete();
        _playing = null;
        _until = null;
    }
  }

  /// 主人公の性別・利き手・背と、同い年の人たちの背。場面より先に決める。
  void me(Map<String, Object> look) {
    final call = 'me(${jsonEncode(look)})';
    if (call == _me) return;
    _me = call;
    _send(call);
  }

  void _send(String call) {
    if (_ready) _web!.runJavaScript('stage.$call');
  }

  /// 読み終えるのを待って、コートを開く。待ちきれなければ絵だけで進める。
  Future<void> open(Object owner, Map<String, Object> court) async {
    if (!_show(owner, 'open(${jsonEncode(court)})')) return;
    await _loaded.future.timeout(const Duration(seconds: 12), onTimeout: () {});
  }

  /// 試合の外の背景を映す。
  void scene(Object owner, Map<String, Object> scene) => _show(owner, 'scene(${jsonEncode(scene)})');

  /// 決めた練習を、数秒の場面で見せる。
  Future<void> lesson(Object owner, Map<String, Object> scene) async {
    final c = _ready ? _playing = Completer<void>() : null;
    _until = 'done';
    _show(owner, 'scene(${jsonEncode(scene)})');
    await c?.future.timeout(const Duration(seconds: 9), onTimeout: () {});
  }

  bool _show(Object owner, String call) {
    warm();
    if (_web == null) return false;
    _owner = owner;
    _showing = call;
    _send(call);
    return true;
  }

  /// せりふ1つぶんの身ぶりと表情。
  void talk(Map<String, Object> line) => _send('talk(${jsonEncode(line)})');

  /// 家の中を、指で見回す。
  void pan(double dx) => _send('pan(${dx.toStringAsFixed(3)})');

  /// 必殺技の音。
  void art(String shot, int stage) => _send('art(${jsonEncode(shot)},$stage)');

  void idle() => _send('idle()');
  void aim(String shot) => _send('aim(${jsonEncode(shot)})');
  void finish(bool won) => _send('finish($won)');

  /// 次の画面がもう映していれば、何もしない。
  void stop(Object owner) {
    if (_owner != owner) return;
    _owner = _showing = null;
    onCall = null;
    onArt = null;
    _drop();
    _send('stop()');
  }

  /// ふつうの1点を、サーブから決着まで見せる。
  Future<void> point(Map<String, Object> p) => _play('point(${jsonEncode(p)})', 'done');

  /// 決めた1球だけを手早く見せる。
  Future<void> brief(Map<String, Object> p) => _play('brief(${jsonEncode(p)})', 'done');

  /// 勝負どころを、選ぶ直前まで見せる。
  Future<void> moment(Map<String, Object> m) => _play('moment(${jsonEncode(m)})', 'ask');

  /// 選んだ打ち方を、決着まで見せる。
  Future<void> hit(Map<String, Object> m) => _play('hit(${jsonEncode(m)})', 'done');

  /// ふつうの1点を、決着まで見ずに先へ進める。
  void skip() => _drop();

  /// 飛ばされた場面を、待たせたままにしない。
  void _drop() {
    _playing?.complete();
    _playing = null;
  }

  Future<void> _play(String call, String until) async {
    if (!_ready) return;
    _drop();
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

  /// 映っていない間は [still] を見せる。映ったら、ゆっくり入れ替わる。
  Widget view(Widget still) => ValueListenableBuilder(
        valueListenable: ready,
        builder: (context, on, _) => Stack(fit: StackFit.expand, children: [
          if (_web case final web?) WebViewWidget(key: _view, controller: web),
          IgnorePointer(child: AnimatedOpacity(opacity: on ? 0 : 1, duration: const Duration(milliseconds: 350), child: still)),
        ]),
      );
}

/// 画面の後ろの場面。絵がある場面は絵（`pictureOf`）、まだ無い場面は 3D で映す。[scene] が変わると映し替える。3D の動かない端末では [still] の絵のまま。
class Backdrop extends StatefulWidget {
  const Backdrop(this.scene, {super.key, required this.still});
  final Map<String, Object> scene;
  final Widget still;

  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> {
  final _stage = Stage.instance;
  Widget? _picture;

  /// 絵が無い場面だけ、3D に頼む。
  void _show() {
    _picture = pictureOf(widget.scene);
    _picture == null ? _stage.scene(this, widget.scene) : _stage.stop(this);
  }

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(Backdrop old) {
    super.didUpdateWidget(old);
    // 入れ子の中身まで比べる
    if (jsonEncode(old.scene) != jsonEncode(widget.scene)) _show();
  }

  @override
  void dispose() {
    _stage.stop(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: _picture ?? _stage.view(widget.still));
}
