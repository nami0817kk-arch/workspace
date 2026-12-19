import 'package:flutter/material.dart';
import '../l10n/lang.dart';

import '../gm/profile.dart';
import 'gm/home_screen.dart';
import 'gm/hub_screen.dart';
import 'gm/style.dart';
import 'gm_controller.dart';

class BasketballCareerApp extends StatefulWidget {
  const BasketballCareerApp({super.key, this.controller});

  /// テストで差し替える。
  final GmController? controller;

  @override
  State<BasketballCareerApp> createState() => _BasketballCareerAppState();
}

class _BasketballCareerAppState extends State<BasketballCareerApp> {
  late final GmController c = widget.controller ?? GmController();
  late final Future<bool> _loaded = c.load();
  static final _theme = gmTheme();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appFullName,
      debugShowCheckedModeBanner: false,
      theme: _theme,
      darkTheme: _theme,
      // 幅の広い端末(iPad など)では、画面全体をそのまま大きくする(カードや絵が小さく、余白だらけにならないように)。
      builder: (context, child) => appMediaClamp(context, TabletScale(child: child ?? const SizedBox.shrink())),
      home: FutureBuilder<bool>(
        future: _loaded,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return _NoticeHost(
            controller: c,
            child: ListenableBuilder(
              listenable: c,
              builder: (context, _) {
                if (c.career == null || c.atHome) return GmHomeScreen(c: c);
                return HubScreen(c: c);
              },
            ),
          );
        },
      ),
    );
  }
}

/// 実績の解放を、ダイアログで見せる。
class _NoticeHost extends StatefulWidget {
  const _NoticeHost({required this.controller, required this.child});
  final GmController controller;
  final Widget child;

  @override
  State<_NoticeHost> createState() => _NoticeHostState();
}

class _NoticeHostState extends State<_NoticeHost> {
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_check);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final c = widget.controller;
    // 試合を進めている間は出さない(進める窓の上に重なると、窓が閉じられなくなる)。終わると知らせが来て出る
    if (_showing || c.busy || c.pending.isEmpty) return;
    _showing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      while (mounted && c.pending.isNotEmpty) {
        final a = c.pending.first;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AchievementDialog(achievement: a),
        );
        c.dismissAchievement();
      }
      _showing = false;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class AchievementDialog extends StatelessWidget {
  const AchievementDialog({super.key, required this.achievement});
  final Achievement achievement;

  @override
  Widget build(BuildContext context) => AlertDialog(
        icon: const Icon(Icons.emoji_events_rounded, color: GmColors.gold, size: 44),
        title: Text(tr('実績「${achievement.title}」', 'Achievement: ${achievement.title}')),
        content: Text(
          achievement.text,
          textAlign: TextAlign.center,
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      );
}

/// 画面全体を、[designWidth] / [uiScale] の幅で作って縮めて(iPad では拡大して)出す。押す位置も一緒に変わる。
/// 作る基準は横向きのスマホ(844x390)。2026-11-14 ユーザー「もう少し文字小さくても良いので、質を上げる」で、
/// 全体を 0.85 倍で描くようにした(844幅のスマホでは、約990幅の画面として組む。字も余白も一度に小さくなる)。
/// 端末の「文字を大きく」は効かせない(1.1.0)。表の行は高さが決まっていて、1.15倍でも縦に溢れた(英語でも日本語でも)。
/// 文字の大きさは、画面の幅に合わせて全体を拡大・縮小する [TabletScale] に任せる。
Widget appMediaClamp(BuildContext context, Widget child) {
  final mq = MediaQuery.of(context);
  return MediaQuery(data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.0)), child: child);
}

class TabletScale extends StatelessWidget {
  const TabletScale({super.key, required this.child});
  final Widget child;

  static const designWidth = 844.0;

  /// スマホ(844幅)での描く倍率。
  static const uiScale = 0.85;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // 小さいスマホ(667幅)でも 0.8 倍より小さくはしない(字が読めなくなる)
    final scale = (mq.size.width / (designWidth / uiScale)).clamp(0.8, 1.8);
    if ((scale - 1).abs() < 0.001) return child;
    final size = mq.size / scale;
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: MediaQuery(
          data: mq.copyWith(
            size: size,
            padding: mq.padding / scale,
            viewPadding: mq.viewPadding / scale,
            viewInsets: mq.viewInsets / scale,
          ),
          child: child,
        ),
      ),
    );
  }
}
