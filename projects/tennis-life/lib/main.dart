import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/season.dart';
import 'l10n.dart';
import 'season_screen.dart';
import 'ui.dart';

const _saveKey = 'season', _hallKey = 'hall', _foundKey = 'found';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  english = PlatformDispatcher.instance.locale.languageCode != 'ja';
  final prefs = await SharedPreferences.getInstance();
  runApp(TennisLifeApp(
    saved: readSave(prefs.getString(_saveKey)),
    hall: readHall(prefs.getString(_hallKey)),
    saveHall: (h) => prefs.setString(_hallKey, jsonEncode([for (final l in h) l.toJson()])),
    found: {...?prefs.getStringList(_foundKey)},
    saveFound: (f) => prefs.setStringList(_foundKey, [...f]),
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

/// 殿堂。読めない1人は飛ばし、ほかの人は残す。
List<Legend> readHall(String? text) {
  final hall = <Legend>[];
  try {
    for (final l in jsonDecode(text ?? '[]') as List) {
      try {
        hall.add(Legend.fromJson(l as Map<String, dynamic>));
      } catch (e) {
        debugPrint('殿堂の1人を読めない: $e');
      }
    }
  } catch (e) {
    debugPrint('殿堂を読めない: $e');
  }
  return hall;
}

final appTheme = ThemeData(
  fontFamily: 'TennisText',
  scaffoldBackgroundColor: paperColor,
  colorScheme: ColorScheme.fromSeed(seedColor: blueColor, primary: blueColor, surface: paperColor),
  textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 16, height: 1.5, color: inkColor, fontWeight: FontWeight.w400)),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: sunColor,
      foregroundColor: inkColor,
      disabledBackgroundColor: const Color(0xffdcded9),
      minimumSize: const Size.fromHeight(46),
      shape: const RoundedRectangleBorder(),
    ),
  ),
);

class TennisLifeApp extends StatelessWidget {
  const TennisLifeApp({super.key, this.saved, required this.save, this.hall = const [], this.saveHall, this.found = const {}, this.saveFound});

  /// 途中まで進めた1年。無ければ始めの画面から。
  final Season? saved;

  /// 進むたびに呼ぶ。null は「消す」。
  final void Function(Season?) save;

  /// 歴代の選手。古い順。
  final List<Legend> hall;
  final void Function(List<Legend>)? saveHall;

  /// 図鑑。人生をやり直しても残る。
  final Set<String> found;
  final void Function(Set<String>)? saveFound;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: tr('テニス人生', 'Tennis Life Story'),
        debugShowCheckedModeBanner: false,
        locale: Locale(english ? 'en' : 'ja'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ja'), Locale('en')],
        theme: appTheme,
        home: SeasonScreen(saved: saved, save: save, hall: hall, saveHall: saveHall, found: found, saveFound: saveFound),
      );
}
