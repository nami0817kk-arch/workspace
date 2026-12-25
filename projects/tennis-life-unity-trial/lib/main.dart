// 同じ打ち合いを「Unity」と「今の版（WebView の中の three.js）」で映し、iPhone での滑らかさを比べる試し。
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_embed_unity/flutter_embed_unity.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Trial()));

class Trial extends StatefulWidget {
  const Trial({super.key});
  @override
  State<Trial> createState() => _TrialState();
}

class _TrialState extends State<Trial> {
  bool _unity = true;
  String _speed = '読み込み中';
  int _tick = 0, _heard = 0;

  late final WebViewController _web = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(const Color(0xff0b2239))
    ..addJavaScriptChannel('Speed', onMessageReceived: (m) => _hear(m.message, unity: false))
    ..addJavaScriptChannel('Stage', onMessageReceived: (m) {
      if (m.message == 'ready') _web.runJavaScript(_open);
    });

  static const _open = '''
stage.sound(false); stage.me({woman:false,side:1,size:1,age:22});
stage.open({surface:'hard',venue:{land:'city',size:2,title:'',fans:true},foe:7,style:'power',noa:false,top:0});
let last=performance.now(),from=last,n=0,worst=0;
requestAnimationFrame(function f(t){n++;worst=Math.max(worst,t-last);last=t;if(t-from>=1000){Speed.postMessage(JSON.stringify({fps:n*1000/(t-from),worst}));from=t;n=0;worst=0}requestAnimationFrame(f)});''';

  @override
  void initState() {
    super.initState();
    // 自動ビルドのシミュレーターでは押せないので、30回届くごとに切り替え、アプリの時計が進むかも映す
    if (kDebugMode) {
      Timer.periodic(const Duration(seconds: 1), (t) => _tick++);
    }
  }

  void _hear(String message, {required bool unity}) {
    if (!mounted || unity != _unity) return;
    final m = jsonDecode(message) as Map<String, dynamic>;
    setState(() => _speed = '1秒に ${(m['fps'] as num).toStringAsFixed(1)} コマ　いちばん長い間 ${(m['worst'] as num).toStringAsFixed(0)} ミリ秒${kDebugMode ? '\n時計 $_tick　届いた数 $_heard' : ''}');
    if (kDebugMode && ++_heard % 30 == 0) _pick(!_unity);
  }

  void _pick(bool unity) {
    if (unity == _unity) return;
    setState(() {
      _unity = unity;
      _speed = '読み込み中';
    });
    // 見ていない方は止める。Unity は画面から外すと部品が止める
    unity ? _web.loadHtmlString('') : _web.loadFlutterAsset('assets/match.html');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xff0b2239),
        body: Stack(fit: StackFit.expand, children: [
          _unity ? EmbedUnity(onMessageFromUnity: (m) => _hear(m, unity: true)) : WebViewWidget(controller: _web),
          SafeArea(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Container(padding: const EdgeInsets.all(8), color: Colors.black54, child: Text(_speed, style: const TextStyle(color: Colors.white, fontSize: 16))),
              const SizedBox(height: 8),
              SegmentedButton(
                style: SegmentedButton.styleFrom(backgroundColor: Colors.white),
                segments: const [ButtonSegment(value: true, label: Text('Unity')), ButtonSegment(value: false, label: Text('今の版'))],
                selected: {_unity},
                onSelectionChanged: (s) => _pick(s.single),
              ),
              const SizedBox(height: 16),
            ]),
          ),
        ]),
      );
}
