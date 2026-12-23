import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'course.dart';
import 'game/career.dart';
import 'game/data.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'year.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['ShipporiMincho'], await rootBundle.loadString('assets/fonts/OFL-ShipporiMinchoB1.txt'));
  });
  try {
    await CourseArt.load();
  } catch (e) {
    // 素材が読めなくても、ただの色で遊べる
    debugPrint('course art: $e');
  }
  try {
    await Save.load();
  } catch (e) {
    // 保存が読めなくても、始めからは遊べる
    debugPrint('save: $e');
  }
  runApp(const GolfLifeApp());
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

  static Future<void> _startOver(BuildContext context) async {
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
    if (yes == true && context.mounted) _open(context, HeroScreen(random: Random()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          Image.asset(artPath('title'), fit: BoxFit.cover, excludeFromSemantics: true),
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
                      if (saved == null) {
                        return FilledButton(onPressed: () => _open(context, HeroScreen(random: Random())), child: const Text(startLife));
                      }
                      return Column(children: [
                        FilledButton(
                          onPressed: () => _open(context, YearScreen(saved)),
                          child: Text('$resumeLife（${saved.gradeLabel} ${monthLabel(saved.calendarMonth)}）'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          style: TextButton.styleFrom(backgroundColor: card.withValues(alpha: .88), foregroundColor: ink),
                          onPressed: () => _startOver(context),
                          child: Text(startOver, style: bold(15)),
                        ),
                      ]);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(prototypeNote, style: small.copyWith(color: ink)),
              const SizedBox(height: 14),
            ]),
          ),
        ]),
      );
}

class HeroScreen extends StatefulWidget {
  const HeroScreen({super.key, required this.random});
  final Random random;

  @override
  State<HeroScreen> createState() => _HeroScreenState();
}

class _HeroScreenState extends State<HeroScreen> {
  late final _heroes = Hero.roll(widget.random);
  int _picked = 0;

  void _begin() => Navigator.of(context)
      .pushReplacement(MaterialPageRoute<void>(builder: (_) => YearScreen(Career(_heroes[_picked], random: widget.random))));

  @override
  Widget build(BuildContext context) => PageFrame(
        child: SafeArea(
          child: Column(children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 8), children: [
                Text(chooseHero, style: title(27)),
                const Text(chooseHeroNote, style: small),
                const SizedBox(height: 14),
                for (final (i, h) in _heroes.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Panel(selected: i == _picked, onTap: () => setState(() => _picked = i), child: HeroCard(h)),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: FilledButton(onPressed: _begin, child: const Text(beginYear)),
            ),
          ]),
        ),
      );
}

class HeroCard extends StatelessWidget {
  const HeroCard(this.hero, {super.key});
  final Hero hero;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(hero.name, style: title(20)),
        Text(hero.note, style: small),
        const SizedBox(height: 8),
        for (final (k, v, note) in [
          (homeHeading, hero.home.label, hero.home.note),
          (strengths, hero.best.map((a) => a.label).join(separator), ''),
          (shapeHeading, hero.shape.label, hero.shape.note),
          (natureHeading, hero.nature.label, hero.nature.note),
        ])
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 46, child: Text(k, style: bold(14, turf))),
              Expanded(
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: v, style: bold(14)),
                  if (note.isNotEmpty) TextSpan(text: '\n$note', style: small),
                ])),
              ),
            ]),
          ),
      ]);
}
