import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/season.dart';
import 'l10n.dart';
import 'season_screen.dart';
import 'ui.dart';

const _saveKey = 'season';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  english = PlatformDispatcher.instance.locale.languageCode != 'ja';
  final prefs = await SharedPreferences.getInstance();
  runApp(TennisLifeApp(
    saved: readSave(prefs.getString(_saveKey)),
    save: (s) => s == null ? prefs.remove(_saveKey) : prefs.setString(_saveKey, jsonEncode(s.toJson())),
  ));
}

/// 壊れた記録で起動できなくならないよう、読めなければ始めからにする。
Season? readSave(String? text) {
  if (text == null) return null;
  try {
    return Season.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } catch (e) {
    debugPrint('記録を読めない: $e');
    return null;
  }
}

final appTheme = ThemeData(
  fontFamily: 'TennisText',
  scaffoldBackgroundColor: creamColor,
  colorScheme: ColorScheme.fromSeed(seedColor: blueColor, primary: blueColor, surface: creamColor),
  textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 16, height: 1.5, color: inkColor, fontWeight: FontWeight.w500)),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: sunColor,
      foregroundColor: inkColor,
      disabledBackgroundColor: const Color(0xffe2dac9),
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
);

class TennisLifeApp extends StatelessWidget {
  const TennisLifeApp({super.key, this.saved, required this.save});

  /// 途中まで進めた1年。無ければ始めの画面から。
  final Season? saved;

  /// 進むたびに呼ぶ。null は「消す」。
  final void Function(Season?) save;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: tr('テニス人生', 'Tennis Life Story'),
        debugShowCheckedModeBanner: false,
        locale: Locale(english ? 'en' : 'ja'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ja'), Locale('en')],
        theme: appTheme,
        home: SeasonScreen(saved: saved, save: save),
      );
}
