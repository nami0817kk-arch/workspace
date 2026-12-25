import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../l10n/lang.dart';
import '../../models/legend.dart';
import '../../share/film_writer.dart';
import '../../share/share_service.dart';
import '../film.dart';

/// 記録映像を見て、送る画面。引退の画面と殿堂から開く。
class FilmScreen extends StatefulWidget {
  const FilmScreen({
    super.key,
    required this.legend,
    this.service,
    this.writer = const FilmWriter(),
  });

  final Legend legend;

  /// テスト用の差し替え。
  final ShareService? service;
  final FilmWriter writer;

  @override
  State<FilmScreen> createState() => _FilmScreenState();
}

class _FilmScreenState extends State<FilmScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundary = GlobalKey();
  late final Film _film = Film(widget.legend);
  late final List<String> _titles = Film.titlesFor(widget.legend);
  late final ShareService _service = widget.service ?? createShareService();
  // shortcut: 選んだ題は覚えない（開くたびに一番目から）。覚えるなら Legend に持たせる。
  late String _title = _titles.first;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_film.seconds * 1000).round()),
  );

  /// 書き出しの進み。書き出していなければ null。
  double? _progress;
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    _clock.forward();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// その時刻の絵を出して、描き終わるまで待つ。
  Future<void> _show(double seconds) {
    _clock.value = seconds / _film.seconds;
    SchedulerBinding.instance.scheduleFrame();
    return SchedulerBinding.instance.endOfFrame;
  }

  Future<ByteData?> _capture(double ratio, ui.ImageByteFormat format) async {
    final object = _boundary.currentContext?.findRenderObject();
    if (object is! RenderRepaintBoundary) return null;
    final image = await object.toImage(pixelRatio: ratio);
    try {
      return await image.toByteData(format: format);
    } finally {
      image.dispose();
    }
  }

  /// 動画にする。書き出せなければ null。
  Future<String?> _export() async {
    var started = false;
    try {
      await widget.writer.start(
        width: (filmWidth * filmPixelRatio).round(),
        height: (filmHeight * filmPixelRatio).round(),
        fps: filmFps,
      );
      started = true;
      // 絵を先に読ませる。読む前に写すと、紙だけの場面が混ざる。
      for (final s in _film.scenes) {
        if (_cancelled || !mounted) break;
        await _show(_film.startOf(s) + 0.5);
        await Future<void>.delayed(const Duration(milliseconds: 80));
      }
      for (var i = 0; i < _film.frames; i++) {
        if (_cancelled || !mounted) break;
        await _show(i / filmFps);
        final data = await _capture(filmPixelRatio, ui.ImageByteFormat.rawRgba);
        if (data == null) throw StateError('no frame');
        await widget.writer.add(data.buffer.asUint8List());
        if (mounted && i % filmFps == 0) {
          setState(() => _progress = i / _film.frames);
        }
      }
      if (!_cancelled && mounted) return await widget.writer.finish();
    } catch (_) {
      // 動画にできなくても遊びは止めない。呼ぶ側が画像を送る。
    }
    if (started) {
      try {
        await widget.writer.cancel();
      } catch (_) {
        // 片付けに失敗しても、次の start が作りかけを捨てる。
      }
    }
    return null;
  }

  Future<void> _send() async {
    if (_progress != null) return;
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    _cancelled = false;
    setState(() => _progress = 0);
    try {
      final video = await _export();
      if (_cancelled || !mounted) return;
      Uint8List? still;
      if (video == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '動画にできなかったので、画像を送ります。',
                'The video could not be made, so a picture is shared instead.',
              ),
            ),
          ),
        );
        // 通算の数字と最後の言葉が揃った1枚。
        await _show(_film.seconds - _film.scenes.last.seconds - 1);
        try {
          final png = await _capture(3, ui.ImageByteFormat.png);
          still = png?.buffer.asUint8List();
        } catch (_) {
          // 画像にもできなければ、文だけ送る。
        }
      }
      await _service.share(
        text: ShareText.compose([
          tr('$_title  ${widget.legend.name}の記録', '$_title - ${widget.legend.name}'),
        ]),
        image: still,
        videoPath: video,
        origin: origin,
      );
    } finally {
      if (mounted) {
        setState(() => _progress = null);
        _clock.forward(from: 0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _progress;
    return PopScope(
      // 書き出しの途中で戻ると、作りかけが残る。先に止める。
      canPop: progress == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancelled = true;
      },
      child: Scaffold(
        appBar: AppBar(title: Text(tr('記録映像', 'Career film'))),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      child: RepaintBoundary(
                        key: _boundary,
                        child: AnimatedBuilder(
                          animation: _clock,
                          builder: (_, _) => FilmFrame(
                            film: _film,
                            title: _title,
                            time: _clock.value * _film.seconds,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (progress != null) ...[
                  Text(
                    tr(
                      '動画を作っています。この画面のまま待ってください。',
                      'Making the video. Please stay on this screen.',
                    ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: progress),
                  TextButton(
                    onPressed: () => _cancelled = true,
                    child: Text(tr('やめる', 'Cancel')),
                  ),
                ] else ...[
                  Text(tr('題を選ぶ', 'Choose a title'), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final t in _titles)
                        ChoiceChip(
                          label: Text(t),
                          selected: t == _title,
                          onSelected: (_) {
                            setState(() => _title = t);
                            _clock.forward(from: 0);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _clock.forward(from: 0),
                        icon: const Icon(Icons.replay, size: 18),
                        label: Text(tr('もう一度見る', 'Play again')),
                      ),
                      // 書き換えた記録は外に出さない。
                      if (!widget.legend.tampered)
                        FilledButton.icon(
                          onPressed: _send,
                          icon: const Icon(Icons.ios_share, size: 18),
                          label: Text(tr('動画で送る', 'Share as video')),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
