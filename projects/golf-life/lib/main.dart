import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'life_screen.dart';
import 'name.dart';
import 'save.dart';
import 'shelf_screen.dart';
import 'sound.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['ShipporiMincho'], await rootBundle.loadString('assets/fonts/OFL-ShipporiMinchoB1.txt'));
    yield LicenseEntryWithLineBreaks(['three.js'], await rootBundle.loadString('assets/golf/LICENSE-three.txt'));
  });
  try {
    await Save.load();
  } catch (e) {
    // 保存が読めなくても、始めからは遊べる
    debugPrint('save: $e');
  }
  runApp(const GolfLifeApp());
  await HomeTune.start();
}

class GolfLifeApp extends StatelessWidget {
  const GolfLifeApp({super.key, this.fontFamily, this.home = const TitleScreen()});

  /// 画面を撮る道具だけが使う。
  final String? fontFamily;
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appTitle,
        debugShowCheckedModeBanner: false,
        locale: const Locale('ja'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ja')],
        theme: appTheme(fontFamily),
        home: home,
      );
}

class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key});

  static void _open(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  /// 途中の人生が消えるので、確かめてから始める。
  static Future<void> _ask(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: paper,
        content: const Text(startOverAsk),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialog).pop(false), child: const Text(cancelLabel)),
          TextButton(onPressed: () => Navigator.of(dialog).pop(true), child: const Text(startOverYes)),
        ],
      ),
    );
    if (yes == true && context.mounted) _open(context, const NameScreen());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          // 親子が「はじめる」のボタンに隠れないように、絵を上へ寄せる。空いた下は、紙の色に溶ける
          FractionallySizedBox(alignment: Alignment.topCenter, heightFactor: .86, child: Image.asset(artPath('title'), fit: BoxFit.cover, alignment: Alignment.bottomCenter, excludeFromSemantics: true)),
          const DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .3, .78, .93], colors: [Color(0x66fffdf4), Color(0x00fffdf4), Color(0x00faf6ea), Color(0xe0faf6ea)])),
          ),
          SafeArea(
            child: Column(children: [
              const Spacer(flex: 2),
              FittedBox(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(appTitle, style: title(56).copyWith(letterSpacing: 4)),
                ),
              ),
              Text(appSubtitle, style: title(17, const Color(0xff4a5a4c))),
              const Spacer(flex: 9),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ValueListenableBuilder(
                    valueListenable: Save.life,
                    builder: (context, _, _) {
                      final saved = Save.read();
                      if (saved == null) return FilledButton(onPressed: () => _open(context, const NameScreen()), child: const Text(startLife));
                      return Column(children: [
                        FilledButton(
                          onPressed: () => _open(context, LifeScreen(saved)),
                          child: Text('$resumeLife（${[if (saved.gen > 1) genLabel(saved.gen), ageLabel(saved.age)].join(separator)}）'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          style: TextButton.styleFrom(backgroundColor: card.withValues(alpha: .88), foregroundColor: ink),
                          onPressed: () => _ask(context),
                          child: Text(startOver, style: bold(15)),
                        ),
                      ]);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 10, children: [
                for (final (label, make) in [(practiceLabel, () => PracticeScreen(Save.read())), (recordsLabel, () => const RecordScreen())])
                  TextButton(
                    style: TextButton.styleFrom(backgroundColor: card.withValues(alpha: .88), foregroundColor: ink, minimumSize: const Size(128, 44)),
                    onPressed: () => _open(context, make()),
                    child: Text(label, style: bold(15)),
                  ),
              ]),
              const SizedBox(height: 6),
              Text(prototypeNote, style: small.copyWith(color: ink)),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                ValueListenableBuilder(
                  valueListenable: Save.quiet,
                  builder: (_, quiet, _) => TextButton(onPressed: () => Save.setQuiet(!quiet), child: Text(quiet ? soundOff : soundOn, style: small.copyWith(color: ink))),
                ),
                TextButton(
                  onPressed: () => showLicensePage(context: context, applicationName: appTitle, applicationLegalese: voiceCredit),
                  child: Text(creditLabel, style: small.copyWith(color: ink)),
                ),
              ]),
            ]),
          ),
        ]),
      );
}
