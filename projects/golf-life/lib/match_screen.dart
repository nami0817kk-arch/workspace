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

/// 立体の試合のページ1つ。1試合ごとに作って閉じる（使い回すと、前の試合の時計や音が残る）。
class _Stage {
  _Stage([this.prep]) {
    final params = WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true, mediaTypesRequiringUserAction: const {})
        : const PlatformWebViewControllerCreationParams();
    web = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xff8fc4d8))
      ..addJavaScriptChannel('Golf', onMessageReceived: (m) {
        final j = jsonDecode(m.message) as Map<String, dynamic>;
        if (j['kind'] == 'ready') {
          ready = true;
          if (hear == null && prep != null) web.runJavaScript('golf.prep($prep)');
        }
        // 裏で用意しているあいだに倒れたら、使わずに開き直す
        j['kind'] == 'fell' ? fell?.call() : hear?.call(j);
      })
      ..setNavigationDelegate(NavigationDelegate(onWebResourceError: (e) {
        // 裏にいる間に片付けられることがある
        if (e.errorType == WebResourceErrorType.webContentProcessTerminated) fell?.call();
      }))
      ..loadFlutterAsset('assets/golf/index.html');
  }

  /// 先に作っておくコースの設定。
  final String? prep;
  late final WebViewController web;
  bool ready = false;
  void Function(Map<String, dynamic>)? hear;
  VoidCallback? fell;

  void close() {
    hear = fell = null;
    web.loadRequest(Uri.parse('about:blank')); // 音と時計を止める
  }
}

/// 立体の試合（assets/golf/index.html）を映し、ホールごとの打数を受け取る。
class MatchScreen extends StatefulWidget {
  const MatchScreen(this.life, {super.key, this.drill, this.lesson = false});
  final Life life;

  /// 練習場の種目（[Life.drill]）。null なら大会。
  final String? drill;

  /// 月の練習か。進み具合は [Life.range] に入り、終えると月が進む。
  final bool lesson;

  static _Stage? _warm;

  /// 大会の前の画面を見ているあいだに、ページを開いてコースまで作っておく。
  static void warm(Life life) {
    if (_warm != null || WebViewPlatform.instance == null) return;
    _warm = _Stage(jsonEncode(life.match()))..fell = () => _warm = null;
  }

  /// 使わなかったものを片付ける。
  static void cool() {
    _warm?.close();
    _warm = null;
  }

  static _Stage? _take() {
    final s = _warm;
    _warm = null;
    return s;
  }

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  _Stage? _stage;
  bool _ready = false, _failed = false, _over = false;
  Timer? _limit;

  /// ホールができずに、自分で開き直した回数。1度でだめなら、わけを出して待つ。
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    HomeTune.inMatch(true);
    _load(widget.drill == null ? MatchScreen._take() : null);
  }

  void _load([_Stage? warm]) {
    _ready = _failed = false;
    if (WebViewPlatform.instance == null) {
      _failed = true;
      return;
    }
    _wait(warm == null ? 20 : 8, warm == null ? _give : _load); // 先に開いておいたページが裏で止められていたら、早めに開き直す
    _stage?.close();
    final stage = _stage = warm ?? _Stage();
    stage
      ..hear = _hear
      ..fell = () {
        // 読み直すと、打った球の続きから始まる
        if (mounted) setState(_again);
      };
    if (stage.ready) WidgetsBinding.instance.addPostFrameCallback((_) => _hear(const {'kind': 'ready'}));
  }

  /// [seconds] 秒のうちに次の知らせが無ければ、[then]。
  void _wait(int seconds, VoidCallback then) {
    _limit?.cancel();
    _limit = Timer(Duration(seconds: seconds), () => setState(then));
  }

  void _give() {
    _limit?.cancel();
    _ready = false;
    _failed = true;
  }

  void _again() => _tries++ > 0 ? _give() : _load();

  void _hear(Map<String, dynamic> m) {
    if (!mounted || _over) return;
    final life = widget.life;
    // 画面が閉じるまでの間に、もう一度押されても受け取らない（成績が二重に入り、1年の画面まで閉じる）
    _over = m['kind'] == 'done' || m['kind'] == 'quit' || m['end'] == true;
    switch (m['kind']) {
      case 'ready':
        _wait(20, _again); // コースができて絵が出る（start）まで見張る
        _stage!.web.runJavaScript('golf.play(${jsonEncode({...widget.lesson ? life.rangeMatch() : widget.drill == null ? life.match() : life.drill(widget.drill!), 'best': Save.records.best(life.course, widget.drill), 'quiet': Save.quiet.value, 'bottom': MediaQuery.paddingOf(context).bottom})})');
        setState(() {
          _ready = true;
          _failed = false;
        });
      case 'making':
        _wait(20, _again);
      case 'start':
        _limit?.cancel();
        _tries = 0;
      case 'shot':
        life.mid = m['mid'] as Map<String, dynamic>;
        Save.update(life);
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
      case 'range':
        life.range = m['at'] as Map<String, dynamic>;
        if (_over) life.practice();
        Save.update(life);
        if (_over) Navigator.of(context).pop(true);
      case 'quit':
        Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    HomeTune.inMatch(false);
    _limit?.cancel();
    _stage?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          StatusBar(
            widget.drill == null ? [ageLabel(widget.life.age), cupName(widget.life), placeNames[widget.life.course]] : [practiceLabel, widget.lesson ? rangeLabel : drillTexts[widget.drill]!.$1],
            end: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(backLabel, style: bold(15, Colors.white))),
          ),
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              if (_stage case final stage?) WebViewWidget(key: ObjectKey(stage), controller: stage.web),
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
