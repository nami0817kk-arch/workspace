import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'game/life.dart';
import 'save.dart';
import 'sound.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 立体の試合（assets/golf/index.html）を映し、ホールごとの打数を受け取る。
///
/// 1試合ごとに作って閉じる。使い回すと、前の試合の時計や音が残る。
class MatchScreen extends StatefulWidget {
  const MatchScreen(this.life, {super.key, this.drill, this.lesson = false});
  final Life life;

  /// 練習場の種目（[Life.drill]）。null なら大会。
  final String? drill;

  /// 月の練習の3球か。出来は [Life.tried] に入る。
  final bool lesson;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  WebViewController? _web;
  bool _ready = false, _failed = false, _over = false;
  Timer? _limit;

  @override
  void initState() {
    super.initState();
    HomeTune.inMatch(true);
    _load();
  }

  void _load() {
    _ready = _failed = false;
    if (WebViewPlatform.instance == null) {
      _failed = true;
      return;
    }
    _limit?.cancel();
    _limit = Timer(const Duration(seconds: 20), () => setState(() => _failed = true));
    final params = WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true, mediaTypesRequiringUserAction: const {})
        : const PlatformWebViewControllerCreationParams();
    _web = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xff8fc4d8))
      ..addJavaScriptChannel('Golf', onMessageReceived: (m) => _hear(jsonDecode(m.message) as Map<String, dynamic>))
      ..setNavigationDelegate(NavigationDelegate(onWebResourceError: (e) {
        // 裏にいる間に片付けられることがある。読み直すと、終えたホールの次から始まる
        if (e.errorType == WebResourceErrorType.webContentProcessTerminated && mounted) setState(_load);
      }))
      ..loadFlutterAsset('assets/golf/index.html');
  }

  void _hear(Map<String, dynamic> m) {
    if (!mounted || _over) return;
    final life = widget.life;
    // 画面が閉じるまでの間に、もう一度押されても受け取らない（成績が二重に入り、1年の画面まで閉じる）
    _over = m['kind'] == 'done' || m['kind'] == 'quit';
    switch (m['kind']) {
      case 'ready':
        _limit?.cancel();
        _web!.runJavaScript('golf.play(${jsonEncode({...widget.lesson ? life.lessonMatch() : widget.drill == null ? life.match() : life.drill(widget.drill!), 'best': Save.records.best(life.course, widget.drill), 'quiet': Save.quiet.value, 'bottom': MediaQuery.paddingOf(context).bottom})})');
        setState(() {
          _ready = true;
          _failed = false;
        });
      case 'quiet':
        Save.setQuiet(m['on'] as bool);
      case 'hole':
        life.hole(m);
        Save.update(life);
        Save.keep(() => Save.records.hole(m));
      case 'done':
        life.finish(m['place'] as int, m['champ'] as int);
        Save.update(life);
        Save.keep(() => Save.records.cup(life, m['over'] as int?));
        Navigator.of(context).pop();
      case 'drill':
        Save.keep(() => Save.records.drill(widget.drill!, (m['sum'] as num).toDouble()));
      case 'ball':
        life.tried = List<int>.from(m['marks'] as List);
        Save.update(life);
      case 'quit':
        Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    HomeTune.inMatch(false);
    _limit?.cancel();
    _web?.loadRequest(Uri.parse('about:blank')); // 音と時計を止める
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          StatusBar(
            widget.drill == null ? [ageLabel(widget.life.age), cupName(widget.life), placeNames[widget.life.course]] : [practiceLabel, widget.lesson ? lessonTexts[widget.drill]! : drillTexts[widget.drill]!.$1],
            end: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(backLabel, style: bold(15, Colors.white))),
          ),
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              if (_web case final web?) WebViewWidget(key: ObjectKey(web), controller: web),
              if (!_ready)
                ColoredBox(
                  color: paper,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_failed ? courseFailed : courseLoading, style: title(20), textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        if (_failed) FilledButton(onPressed: () => setState(_load), child: const Text(retryLabel)) else const LinearProgressIndicator(),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ]),
      );
}
