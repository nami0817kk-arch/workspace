import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'course.dart';
import 'game/career.dart';
import 'game/data.dart';
import 'save.dart';
import 'swing.dart';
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

  static Widget _fresh() => switch (Save.readLegacy()) { final l? => HeroScreen(random: Random(), legacy: l), null => FirstBall(random: Random()) };

  /// 消えるものがあるので、確かめてから [then] へ進む。
  static Future<void> _ask(BuildContext context, String question, VoidCallback then) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: paper,
        content: Text(question),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialog).pop(false), child: const Text(cancelLabel)),
          TextButton(onPressed: () => Navigator.of(dialog).pop(true), child: const Text(startOverYes)),
        ],
      ),
    );
    if (yes == true && context.mounted) then();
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
                  child: ListenableBuilder(
                    listenable: Listenable.merge([Save.life, Save.legacy]),
                    builder: (context, _) {
                      final saved = Save.read(), legacy = Save.readLegacy();
                      final quiet = TextButton.styleFrom(backgroundColor: card.withValues(alpha: .88), foregroundColor: ink);
                      if (saved == null) {
                        final start = FilledButton(
                          onPressed: () => _open(context, _fresh()),
                          child: Text(legacy == null ? startLife : nextGenLabel(legacy.gen + 1)),
                        );
                        if (legacy == null) return start;
                        return Column(children: [
                          start,
                          const SizedBox(height: 8),
                          TextButton(
                            style: quiet,
                            onPressed: () => _ask(context, freshFamilyAsk, () {
                              Save.forget();
                              _open(context, _fresh());
                            }),
                            child: Text(freshFamily, style: bold(15)),
                          ),
                        ]);
                      }
                      return Column(children: [
                        FilledButton(
                          onPressed: () => _open(context, YearScreen(saved)),
                          child: FittedBox(child: Text('$resumeLife（${saved.gradeLabel} ${monthLabel(saved.calendarMonth)}）')),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          style: quiet,
                          onPressed: () => _ask(context, startOverAsk, () => _open(context, _fresh())),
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

/// 1人目の人生の始まり。10歳の、初めての1球。
class FirstBall extends StatefulWidget {
  const FirstBall({super.key, required this.random});
  final Random random;

  @override
  State<FirstBall> createState() => _FirstBallState();
}

class _FirstBallState extends State<FirstBall> {
  bool _female = false, _landed = false;
  int? _type;

  @override
  void initState() {
    super.initState();
    SwingView.warm([for (final f in [false, true]) Stroke(Move.kid, female: f, art: 'woods', ok: true)]);
  }

  void _begin(Nature n) {
    final hero = Hero.first(widget.random, _type!, n)..female = _female;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => YearScreen(Career(hero, random: widget.random))));
  }

  static Widget _option(String text, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Panel(onTap: onTap, child: Text(text, style: bold(16, navy))),
      );

  @override
  Widget build(BuildContext context) {
    final type = _type;
    return PageFrame(
      child: LayoutBuilder(
        builder: (_, box) => type != null && !_landed
            ? SwingView(Stroke(Move.kid, female: _female, art: 'woods', ok: true, tee: type != 2, low: type == 2), big: true, onDone: () => setState(() => _landed = true))
            : ListView(key: ValueKey(type), padding: EdgeInsets.zero, children: [
                ArtHeader(_female ? 'child_f' : 'child', height: (box.maxHeight * .36).clamp(150, 420)),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(firstBallTitle, style: title(26)),
                      const SizedBox(height: 6),
                      if (type == null) ...[
                        const Text(firstBallText),
                        const SizedBox(height: 10),
                        Row(children: [
                          for (final (i, g) in genders.indexed) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: Panel(
                                selected: _female == (i == 1),
                                onTap: () => setState(() => _female = i == 1),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                child: Row(children: [
                                  Portrait(const ['boy', 'girl'][i], size: 42),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(g, style: bold(14.5))),
                                ]),
                              ),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 14),
                        Text(firstBallAsk, style: title(18)),
                        for (final (i, t) in childTexts[0].indexed) _option(t, () => setState(() => _type = i)),
                      ] else ...[
                        Text('${firstBallAfter[type]}\n\n$firstBallThen'),
                        const SizedBox(height: 6),
                        for (final n in firstBallAnswers[type]) _option(firstBallSay[n], () => _begin(Nature.values[n])),
                      ],
                    ]),
                  ),
                ),
              ]),
      ),
    );
  }
}

/// 2代目から。だれが、何を継ぐか。
class HeroScreen extends StatefulWidget {
  const HeroScreen({super.key, required this.random, required this.legacy});
  final Random random;
  final Legacy legacy;

  @override
  State<HeroScreen> createState() => _HeroScreenState();
}

class _HeroScreenState extends State<HeroScreen> {
  late final _heroes = Hero.roll(widget.random);
  int _picked = 0;
  bool _female = false;
  late bool _pupil = !widget.legacy.child;
  late Trait? _gift = _gifts.firstOrNull;
  late final _gifts = [for (final i in widget.legacy.traits) Trait.values[i]];

  void _begin() {
    final hero = _heroes[_picked]..female = _female;
    hero.inherit(widget.legacy, pupil: _pupil, gift: _gift);
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => YearScreen(Career(hero, random: widget.random))));
  }

  /// 横に並べて、1つ選ぶ。
  Widget _pair(List<(String, String, String, bool, VoidCallback)> items) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 14),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, (art, text, note, on, pick)) in items.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Panel(
                  selected: on,
                  onTap: () => setState(pick),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Column(children: [
                    Portrait(art, size: 52),
                    Text(text, textAlign: TextAlign.center, style: bold(14)),
                    if (note.isNotEmpty) Text(note, textAlign: TextAlign.center, style: small.copyWith(fontSize: 11.5)),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = widget.legacy;
    // 特性の名前にも、隣に立つ人の呼び名が入る（「母の読み」など）
    final next = Hero.roll(Random(0)).first..inherit(l, pupil: _pupil);
    return PageFrame(
        child: SafeArea(
          child: Column(children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 8), children: [
                Text(chooseHeir, style: title(27)),
                Text('$chooseHeirNote（${heirHome(l.home.label)}）', style: small),
                const SizedBox(height: 14),
                Text(whoHeading, style: title(17)),
                _pair([
                  if (l.child) (l.female ? 'elder_f' : 'elder', heirChild, heirChildNote, !_pupil, () => _pupil = false),
                  (l.female ? 'elder_f' : 'elder', heirPupil, heirPupilNote, _pupil, () => _pupil = true),
                ]),
                Text(genderHeading, style: title(17)),
                _pair([
                  ('boy', genders[0], '', !_female, () => _female = false),
                  ('girl', genders[1], '', _female, () => _female = true),
                ]),
                if (_gifts.isNotEmpty) ...[
                  Text(giftHeading, style: title(17)),
                  const SizedBox(height: 6),
                  for (final t in _gifts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Panel(
                        selected: t == _gift,
                        onTap: () => setState(() => _gift = t),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(next.say(t.label), style: bold(15)), Text(t.note, style: small)]),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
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
}

class HeroCard extends StatelessWidget {
  const HeroCard(this.hero, {super.key});
  final Hero hero;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(hero.bent, style: title(20)),
        Text(hero.bentNote, style: small),
        const SizedBox(height: 8),
        for (final (k, v, note) in [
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
