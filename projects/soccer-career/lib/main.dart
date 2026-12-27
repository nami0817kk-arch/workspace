import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'feedback/review_prompt.dart';
import 'l10n/lang.dart';
import 'monetize/monetization.dart';
import 'state/career_controller.dart';
import 'ui/app_theme.dart';
import 'ui/club_identity.dart';
import 'ui/screens/create_player_screen.dart';
import 'ui/screens/hub_screen.dart';
import 'ui/screens/retired_screen.dart';

void main() {
  runApp(const SoccerCareerApp());
}

/// 同梱している日本語フォント。
///
/// 指定しないと Web 版が不足分を外部から取りに行き、取りきれなかった字が
/// 豆腐（□）で残る。詳しくは assets/fonts/README.md。
const String _fontFamily = 'NotoSansJP';

class SoccerCareerApp extends StatefulWidget {
  const SoccerCareerApp({super.key});

  @override
  State<SoccerCareerApp> createState() => _SoccerCareerAppState();
}

class _SoccerCareerAppState extends State<SoccerCareerApp> {
  final _controller = CareerController();

  /// 広告と課金。**ゲームの状態とは別に持つ。** 購入はストアのアカウントに
  /// 紐づくもので、どのキャリアを遊んでいるかとは関係がない。
  late final _monetization = Monetization(
    ticketSaved: _controller.holdsTicket,
  );
  final _reviewPrompt = ReviewPrompt();

  /// 画面の言葉。**ゲームの状態とは別に持つ**（広告と課金と同じ理屈）。
  /// 何語で読むかは、どのキャリアを遊んでいるかとは関係がない。
  final _language = Language();

  @override
  void initState() {
    super.initState();
    _controller.init();
    // 起動を待たせない。初期化が終わる前に拠点を開いたときは、広告も
    // 課金の導線も出ないだけで、遊ぶほうは先に進める。
    _monetization.initialize();
    _reviewPrompt.initialize();
    // 端末の言語と、保存した設定で上書きする。終わるまでは日本語。
    _language.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    _monetization.dispose();
    _reviewPrompt.dispose();
    _language.dispose();
    super.dispose();
  }

  /// 既定の色。まだクラブが決まっていないときに使う。
  static const Color _defaultSeed = Color(0xFF1B5E3F);

  ThemeData _themeFor(Color seed, Brightness brightness) =>
      appTheme(seed, brightness, fontFamily: _fontFamily);

  @override
  Widget build(BuildContext context) {
    // 色まで含めて作り直したいので、MaterialApp ごと購読する。
    // 中だけを購読すると、移籍しても色が変わらない。
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _monetization, _language]),
      builder: (context, _) {
        // 所属クラブの色でアプリ全体を染める。移籍すれば色が変わるので、
        // 「どこに居るのか」が画面を開いた瞬間に分かる。
        final club = _controller.state?.club;
        final seed = club == null
            ? _defaultSeed
            : ClubIdentity.of(club).primary;
        return MaterialApp(
          // 言語で変わるので、作るときに決めない。
          onGenerateTitle: (_) => tr('選手キャリア', 'Player Career'),
          locale: _language.value.locale,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: Lang.values.map((l) => l.locale).toList(),

          debugShowCheckedModeBanner: false,
          theme: _themeFor(seed, Brightness.light),
          darkTheme: _themeFor(seed, Brightness.dark),
          home: _screen(),
        );
      },
    );
  }

  Widget _screen() {
    if (_controller.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_controller.hasCareer) {
      return CreatePlayerScreen(
        controller: _controller,
        monetization: _monetization,
      );
    }
    if (_controller.state!.retired) {
      return RetiredScreen(
        controller: _controller,
        monetization: _monetization,
      );
    }
    return HubScreen(
      controller: _controller,
      monetization: _monetization,
      reviewPrompt: _reviewPrompt,
      language: _language,
    );
  }
}
