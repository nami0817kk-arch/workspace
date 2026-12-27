// ignore_for_file: avoid_print
/// 画面を PNG に落として、目で見る道具。
///
/// `flutter test test/shots.dart` で走らせると `shots/` に書き出す。
/// ファイル名が `_test.dart` で終わらないので、CI の一括実行には入らない。
///
/// **見た目を触るときは、必ずこれを回して目で見る。**
/// テストでは気付けないものが多い（髪が鉢巻きに見えた件、
/// 見出しが4節ごとに同じ文になっていた件、`CustomPainter` の中の
/// 文字が同梱フォントに乗らず豆腐になっていた件——全部これで見つかった）。
library;

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/game/formulas.dart';
import 'package:soccer_career/models/reputation.dart';
import 'package:soccer_career/data/save_repository.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/l10n/lang.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/development.dart';
import 'package:soccer_career/state/career_controller.dart';
import 'package:soccer_career/ui/app_theme.dart';
import 'package:soccer_career/ui/club_identity.dart';
import 'package:soccer_career/ui/screens/retired_screen.dart';
import 'package:soccer_career/ui/screens/create_player_screen.dart';
import 'package:soccer_career/ui/screens/guide_screen.dart';
import 'package:soccer_career/ui/screens/hall_screen.dart';
import 'package:soccer_career/ui/screens/hub_screen.dart';
import 'package:soccer_career/ui/screens/match_screen.dart';
import 'package:soccer_career/ui/screens/season_end_screen.dart';
import 'package:soccer_career/models/club.dart';
import 'package:soccer_career/models/club_bond.dart';
import 'package:soccer_career/models/competition.dart';
import 'package:soccer_career/models/legend.dart';
import 'package:soccer_career/models/life.dart';
import 'package:soccer_career/models/look.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/life_event.dart';
import 'package:soccer_career/models/origin.dart';
import 'package:soccer_career/game/life_events.dart';
import 'package:soccer_career/ui/story_cards.dart';
import 'package:soccer_career/models/season.dart';
import 'package:soccer_career/ui/acquaintance_card.dart';
import 'package:soccer_career/ui/share_card.dart';

import 'package:soccer_career/models/crossroad.dart';
import 'package:soccer_career/ui/film.dart';
import 'package:soccer_career/ui/screens/film_screen.dart';
import 'package:soccer_career/ui/what_if.dart';
import 'film_test.dart' show legendFor;
import 'genius_ticket_test.dart' as ticket_test;
import 'package:soccer_career/models/traits.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'what_if_test.dart' show retiredWithRoads;
import 'ui_test.dart' as ui_test;
import 'world_cup_ui_test.dart' as cup_test;

final shotKey = GlobalKey();

/// 書き出した名前。**撮れていないことは、撮った絵を見るまで分からない**——
/// 06-match が真っ白のまま書き出され、06b-result は黙って飛ばされていた。
final written = <String>{};

class _Repo implements SaveRepository {
  @override
  Future<CareerState?> load() async => null;
  @override
  Future<void> save(CareerState state) async {}
  @override
  Future<void> clear() async {}
}

/// **アプリと同じテーマを使う。** 自前で `ThemeData` を組んでいた頃、
/// テーマに足したもの（カードの影）が書き出した絵に出なかった。
ThemeData themeFor(dynamic club, {Brightness brightness = Brightness.light}) =>
    appTheme(
      ClubIdentity.of(club).primary,
      brightness,
      fontFamily: 'NotoSansJP',
    );

Future<void> pump(WidgetTester tester, Widget home, ThemeData theme) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: shotKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await settleImages(tester);
}

/// 場面の絵（`Image.asset`）を読み終えるまで待つ。
///
/// 画像の読み込みは本物の非同期なので、疑似時計の `pumpAndSettle` では
/// 終わらない。待たずに撮ると、紙だけで線の無い絵が書き出される。
Future<void> settleImages(WidgetTester tester) async {
  final images = find.byType(Image).evaluate().toList();
  if (images.isEmpty) return;
  await tester.runAsync(() async {
    for (final element in images) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> dump(WidgetTester tester, String name) async {
  // タブを移ると新しい絵（タブの頭・似顔）が出るので、撮るたびに待つ。
  await settleImages(tester);
  await tester.runAsync(() async {
    final boundary =
        shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_lang == 'en' ? 'shots/en' : 'shots')
      ..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    written.add(name);
    print('wrote ${dir.path}/$name.png');
  });
}

Future<void> loadFont() async {
  final loader = FontLoader('NotoSansJP');
  for (final path in [
    'assets/fonts/NotoSansJP-Regular.ttf',
    'assets/fonts/NotoSansJP-Bold.ttf',
  ]) {
    loader.addFont(
      Future.value(File(path).readAsBytesSync().buffer.asByteData()),
    );
  }
  await loader.load();
  // 無いとアイコンが全部□になる（FLUTTER_ROOT は flutter test が渡す）。
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
    'material_fonts/materialicons-regular.otf',
  );
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData())))
        .load();
  }
}

/// 局面が立つ週まで進めてから、試合を組む。
///
/// **出られない週に `startNextMatch` を呼ぶと、局面ゼロの「終わった試合」が返る。**
/// 離脱・出場停止・登録外・構想外のどれでもそうなる。撮影はそれに気付かず
/// 真っ白な主画面を書き出していた——このゲームで一番大事な画面が、
/// 何週間も撮れていなかった。
Future<void> startPlayableMatch(CareerController controller) async {
  for (var i = 0; i < 80; i++) {
    while (controller.state!.pendingInternational ||
        controller.state!.pendingCup != null) {
      await controller.simulateMatch();
    }
    if (controller.state!.seasonFinished || controller.state!.retired) break;
    controller.startNextMatch();
    final match = controller.currentMatch;
    if (match != null && !match.isFinished) return;
    await controller.simulateMatch();
  }
  throw StateError('局面の立つ試合に辿り着けなかった');
}

/// 撮り漏らしを落とす。**撮れていないものは、絵を見るまで分からない。**
void requireShots(Iterable<String> names) {
  final missing = names.where((n) => !written.contains(n)).toList();
  if (missing.isNotEmpty) {
    throw StateError('撮れていない画面: ${missing.join(", ")}');
  }
}

/// 英語の画面を撮るとき:
/// `flutter test test/shots.dart --dart-define=LANG=en`
///
/// **訳を入れたら、必ず英語でも撮って目で見る。** 字が伸びて帯や
/// カードから溢れるのは、書き出して見るまで分からない
/// （日本語の短い字で収まっていたところが、英語では2倍の幅になる）。
const String _lang = String.fromEnvironment('LANG');

void main() {
  setUpAll(() {
    if (_lang == 'en') Language.setForTest(Lang.en);
  });
  testWidgets('screens', (tester) async {
    await loadFont();
    final controller = await ui_test.newCareer(
      age: 24,
      hallRepository: ui_test.MemoryHall(),
    );
    for (var i = 0; i < 9; i++) {
      if (controller.pendingEvent != null) {
        await controller.resolveEvent(controller.pendingEvent!.choices.first);
      }
      await controller.simulateMatch();
    }
    // 代表ウィークで止まっていると、次節カードの対戦の絵が出ない。
    while (controller.state!.pendingInternational ||
        controller.state!.pendingCup != null) {
      await controller.simulateMatch();
    }

    // 育てる方向は既定で空なので、そのままだと育成タブの
    // 「積み上げ」「上限」が一行も撮れない。3つ選んでおく。
    for (final detail in [
      Detail.finishing,
      Detail.shortPassing,
      Detail.tackling,
    ]) {
      await controller.toggleFocus(detail);
    }

    tester.view.physicalSize = const Size(390, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final theme = themeFor(controller.state!.club);
    await pump(tester, HubScreen(controller: controller), theme);
    await dump(tester, '01-hub-match');

    // 節に割ってあるタブは、札ごとに撮る。
    // 片方だけ撮っていると、もう片方の崩れは一生見えない。
    // (絵の名前, タブの字, [札の字...])。**名前は日本語のまま**——
    // 画面の字で名付けると、日本語版と英語版を1枚ずつ突き合わせられない。
    final tabs = [
      ('選手', tr('選手', 'Player'), [
        ('能力', tr('能力', 'Attributes')),
        ('人となり', tr('人となり', 'The person')),
      ]),
      ('育成', tr('育成', 'Training'), [
        ('今週決める', tr('今週決める', 'Decide this week')),
        ('長い目で狙う', tr('長い目で狙う', 'The long game')),
      ]),
      ('クラブ', tr('クラブ', 'Club'), [
        ('立ち位置', tr('立ち位置', 'Where you stand')),
        ('この国と、世界', tr('この国と、世界', 'Country and world')),
      ]),
      ('記録', tr('記録', 'Record'), [
        ('今季', tr('今季', 'This season')),
        ('これまで', tr('これまで', 'So far')),
      ]),
    ];
    var n = 2;
    for (final (name, tab, sections) in tabs) {
      await tester.tap(find.widgetWithText(Tab, tab));
      await tester.pumpAndSettle();
      for (final (sectionName, section) in sections) {
        await tester.tap(find.text(section));
        await tester.pumpAndSettle();
        await dump(tester, '0$n-$name-$sectionName');
      }
      n++;
    }

    // 個人技を狙うカード。育成タブの下のほうにあるので、標準の高さでは
    // 一度も撮れていなかった。候補を開いた状態で撮る。
    await tester.tap(find.widgetWithText(Tab, tr('育成', 'Training')));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(tr('狙う技を選ぶ', 'Choose a trick')),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(tr('狙う技を選ぶ', 'Choose a trick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('狙う技を選ぶ', 'Choose a trick')));
    await tester.pumpAndSettle();
    await dump(tester, '10-aim');

    // 今週の練習のシート。毎週触る画面なので、必ず目で見る。
    await tester.tap(find.widgetWithText(Tab, tr('今週', 'Week')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('変える', 'Change')));
    await tester.pumpAndSettle();
    await dump(tester, '09-week');
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();

    // 切り札は個人技を覚えてから出る。普通に9節では届かないので、
    // 見た目を確かめるためにここで持たせる（撮るためだけの細工）。
    controller.state!.development = controller.state!.development.copyWith(
      signatures: Signature.values.toList(),
    );
    await startPlayableMatch(controller);
    await pump(tester, MatchScreen(controller: controller), theme);
    await dump(tester, '06-match');

    // 手を選んだ直後。結果のカード（ミニピッチにボールの行方）を見る。
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();
    await dump(tester, '06b-result');

    // 切り札を構えられる局面。**残り1つになったら止める**——
    // 以前は局面が尽きるまで進めていたので、armable が出ない試合では
    // 「終わった試合」を主画面として書き出していた。
    final match = controller.currentMatch!;
    while (!match.isFinished &&
        match.armable.isEmpty &&
        match.currentIndex < match.scenarios.length - 1) {
      controller.choose(0);
    }
    if (!match.isFinished && match.armable.isNotEmpty) {
      await pump(tester, MatchScreen(controller: controller), theme);
      await dump(tester, '06c-armed');
    }

    // **記録タブは、ダークモードで一度も撮っていなかった。**
    // 暗いほうで崩れていても、明るいほうの絵を見ている限り分からない。
    final dark = themeFor(controller.state!.club, brightness: Brightness.dark);
    await pump(tester, HubScreen(controller: controller), dark);
    await tester.tap(find.widgetWithText(Tab, tr('記録', 'Record')));
    await tester.pumpAndSettle();
    await dump(tester, '12-dark-記録');

    // **関わった人のカード**（2026-11-22）。1季目の途中では誰とも
    // 知り合っていないので、**2季進めてから撮る**——ここを足す前は
    // このカードが一度も写らなかった。
    for (var season = 0; season < 2; season++) {
      var guard = 0;
      while (!controller.state!.seasonFinished && guard++ < 400) {
        if (controller.pendingEvent != null) {
          await controller.resolveEvent(
            controller.pendingEvent!.choices.first,
          );
        }
        await controller.simulateMatch();
      }
      final offers = [
        if (controller.renewalOffer != null) controller.renewalOffer!,
        ...controller.offers,
      ];
      await controller.advanceSeason(accepted: offers.first);
    }
    await pump(tester, HubScreen(controller: controller), theme);
    await tester.tap(find.widgetWithText(Tab, tr('記録', 'Record')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('これまで', 'So far')));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.byType(AcquaintanceCard),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await dump(tester, '13-記録-関わった人');

    // 殿堂。引退させて、記録として残ったところを見る。
    await controller.retire();
    await pump(tester, RetiredScreen(controller: controller), theme);
    await dump(tester, '08-retired');
    await pump(tester, RetiredScreen(controller: controller), dark);
    await dump(tester, '12-dark-retired');
    await pump(tester, HallScreen(controller: controller), theme);
    await dump(tester, '08-hall');
    await pump(tester, HallScreen(controller: controller), dark);
    await dump(tester, '12-dark-殿堂');

    final fresh = CareerController(
      repository: _Repo(),
      careerEngine: CareerEngine(random: Random(2)),
      matchEngine: MatchEngine(random: Random(2)),
      random: Random(2),
    );
    await pump(
      tester,
      CreatePlayerScreen(controller: fresh),
      appTheme(
        const Color(0xFF1B5E3F),
        Brightness.light,
        fontFamily: 'NotoSansJP',
      ),
    );
    await dump(tester, '07-create');
    await pump(
      tester,
      CreatePlayerScreen(controller: fresh),
      appTheme(
        const Color(0xFF1B5E3F),
        Brightness.dark,
        fontFamily: 'NotoSansJP',
      ),
    );
    await dump(tester, '12-dark-create');

    requireShots([
      '01-hub-match',
      '02-選手-能力',
      '02-選手-人となり',
      '03-育成-今週決める',
      '03-育成-長い目で狙う',
      '04-クラブ-立ち位置',
      '04-クラブ-この国と、世界',
      '05-記録-今季',
      '05-記録-これまで',
      '06-match',
      '06b-result',
      '07-create',
      '08-retired',
      '08-hall',
      '09-week',
      '10-aim',
      '12-dark-記録',
      '12-dark-殿堂',
      '12-dark-create',
      '13-記録-関わった人',
    ]);
  });

  /// 天才チケット（2.1）。入口・才能と特性・特性の一覧・買う画面・確認。
  testWidgets('genius ticket', (tester) async {
    await loadFont();
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final kit = ticket_test.FakeStoreKit();
    final (c, m) = (await tester.runAsync(() => ticket_test.open(kit)))!;
    final theme = appTheme(
      const Color(0xFF1B5E3F),
      Brightness.light,
      fontFamily: 'NotoSansJP',
    );
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    tester.view.physicalSize = const Size(390, 844);
    await pump(tester, CreatePlayerScreen(controller: c, monetization: m), theme);
    await dump(tester, '60-ticket-entry');
    await tap(find.byKey(const Key('ticket-entry')));
    await tester.enterText(find.byType(TextField), tr('南 廉', 'Ren Minami'));
    for (final t in [Trait.genius, Trait.eagleEye]) {
      await tap(find.byKey(const Key('ticket-add-trait')));
      if (t == Trait.eagleEye) await dump(tester, '62-ticket-traits');
      await tester.scrollUntilVisible(
        find.byKey(Key('pick-${t.name}')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tap(find.byKey(Key('pick-${t.name}')));
    }
    await tester.ensureVisible(find.textContaining(tr('才能  ', 'Potential  ')));
    await tester.pumpAndSettle();
    await dump(tester, '61-ticket-choices');
    await tester.pumpAndSettle();
    final agent = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_AgentCard',
    );
    await tap(agent.first);
    await tap(find.byKey(const Key('start-career')));
    await dump(tester, '63-ticket-shop');
    await tester.tap(find.byKey(Key('buy-${ticket_test.three.id}')));
    await tester.pump();
    await tester.runAsync(() => kit.send(ticket_test.three, 'a'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap(find.byKey(const Key('start-career')));
    await dump(tester, '64-ticket-confirm');

    // 開いたままの確認を捨ててから、引退の画面を出す。
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => ticket_test.retireOld(c));
    await pump(tester, RetiredScreen(controller: c, monetization: m), theme);
    await tester.scrollUntilVisible(
      find.byKey(const Key('ticket-entry')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await dump(tester, '65-ticket-retired');
    requireShots([
      '60-ticket-entry',
      '61-ticket-choices',
      '62-ticket-traits',
      '63-ticket-shop',
      '64-ticket-confirm',
      '65-ticket-retired',
    ]);
  });

  /// 始まりの物語と同期の20年（2.0）。
  testWidgets('story', (tester) async {
    await loadFont();
    final controller = CareerController(
      repository: _Repo(),
      hallRepository: ui_test.MemoryHall(),
      careerEngine: CareerEngine(random: Random(4)),
      matchEngine: MatchEngine(random: Random(4)),
      random: Random(4),
    );
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final plain = appTheme(
      const Color(0xFF1B5E3F),
      Brightness.light,
      fontFamily: 'NotoSansJP',
    );
    await pump(tester, CreatePlayerScreen(controller: controller), plain);
    await tester.tap(find.text(tr('始まりの物語', 'How it begins')));
    await tester.pumpAndSettle();
    await dump(tester, '20-origin');

    await controller.startCareer(
      name: tr('南 廉', 'Ren Minami'),
      position: Position.st,
      age: 18,
      agent: Agent.pool.first,
      origin: Origin.released,
    );
    var theme = themeFor(controller.state!.club);
    tester.view.physicalSize = const Size(390, 1500);
    await pump(tester, HubScreen(controller: controller), theme);
    await dump(tester, '21-origin-goal');

    // デビュー戦を手で最後まで。必ず名場面に残る。
    tester.view.physicalSize = const Size(390, 844);
    controller.startNextMatch();
    await pump(tester, MatchScreen(controller: controller), theme);
    var guard = 0;
    while (controller.currentMatch != null && guard++ < 40) {
      final options = find.byType(OutlinedButton);
      final target = options.evaluate().isNotEmpty
          ? options.first
          : find.byType(FilledButton).first;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    if (controller.lastHighlight == null) throw StateError('名場面が残らない');
    await dump(tester, '22-highlight');

    for (var season = 0; season < 8; season++) {
      while (!controller.state!.seasonFinished) {
        if (controller.pendingEvent != null) {
          await controller.resolveEvent(controller.pendingEvent!.choices.first);
        }
        await controller.simulateMatch();
      }
      await controller.finishSeason();
      await controller.advanceSeason(
        accepted: controller.renewalOffer ?? controller.offers.first,
      );
    }
    theme = themeFor(controller.state!.club);
    controller.pendingEvent = LifeEvents.catalogue
        .firstWhere((e) => e.id == 'rival-duel')
        .withNames({PersonKind.rival: controller.state!.rival!.name});
    await pump(tester, HubScreen(controller: controller), theme);
    await dump(tester, '23-rival-duel');
    controller.pendingEvent = null;
    await pump(tester, HubScreen(controller: controller), theme);
    await tester.tap(find.widgetWithText(Tab, tr('記録', 'Record')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('これまで', 'So far')));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.byType(RivalryCard),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await dump(tester, '24-rivalry');
    await tester.dragUntilVisible(
      find.text(tr('選び直す', 'Choose')),
      find.byType(ListView).first,
      const Offset(0, 150),
    );
    await tester.pumpAndSettle();
    await dump(tester, '24b-highlights');
    await tester.tap(find.text(tr('選び直す', 'Choose')));
    await tester.pumpAndSettle();
    await dump(tester, '25-pick');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    controller.state!.rival = controller.state!.rival!.copyWith(warmth: 3);
    await controller.retire();
    tester.view.physicalSize = const Size(390, 2600);
    await pump(tester, RetiredScreen(controller: controller), theme);
    await dump(tester, '26-retired');
  });

  /// 1つのクラブの伝説（2.0）。10年居た形を作って写す。
  testWidgets('legend', (tester) async {
    await loadFont();
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final controller = await ui_test.newCareer(
      age: 34,
      hallRepository: ui_test.MemoryHall(),
    );
    final s = controller.state!;
    s.history.addAll([
      for (var i = 0; i < 16; i++)
        SeasonRecord(
          year: s.year - 16 + i,
          clubName: s.club.name,
          clubId: s.club.id,
          tier: s.club.tier,
          leaguePosition: i == 7 ? 1 : 6,
          stats: const SeasonStats(
            appearances: 33,
            goals: 14,
            assists: 6,
            averageRating: 7.2,
          ),
        ),
    ]);
    final theme = themeFor(s.club);
    for (final (i, moment) in [
      ClubMoment.banner,
      ClubMoment.chant,
      ClubMoment.testimonial,
    ].indexed) {
      while (controller.pendingEvent?.requirement.clubMoment != moment) {
        if (controller.pendingEvent case final other?) {
          await controller.resolveEvent(other.choices.first);
        }
        await controller.simulateMatch();
      }
      tester.view.physicalSize = const Size(390, 844);
      await pump(tester, HubScreen(controller: controller), theme);
      await tester.tap(find.widgetWithText(Tab, tr('今週', 'Week')));
      await tester.pumpAndSettle();
      await dump(tester, '4$i-legend-${moment.name}');
      await controller.resolveEvent(controller.pendingEvent!.choices.first);
    }
    await tester.tap(find.widgetWithText(Tab, tr('クラブ', 'Club')));
    await tester.pumpAndSettle();
    await dump(tester, '43-legend-club');

    // 点を取った試合。応援歌が結果に流れる。
    while (true) {
      if (controller.pendingEvent case final e?) {
        await controller.resolveEvent(e.choices.first);
      }
      await startPlayableMatch(controller);
      final match = controller.currentMatch!;
      await pump(
        tester,
        MatchScreen(key: UniqueKey(), controller: controller),
        theme,
      );
      var sung = false;
      while (!match.isFinished) {
        final option = find
            .text(match.current.options.last.label, skipOffstage: false)
            .last;
        await tester.ensureVisible(option);
        await tester.tap(option);
        await tester.pumpAndSettle();
        if (find.byType(SongLine).evaluate().isNotEmpty && !sung) {
          sung = true;
          await dump(tester, '44-legend-song');
        }
      }
      await tester.tap(find.text(tr('試合終了', 'Full time')));
      await tester.pumpAndSettle();
      if (!sung) continue;
      await dump(tester, '45-legend-result');
      break;
    }
    await controller.retire();
    tester.view.physicalSize = const Size(390, 2600);
    await pump(tester, RetiredScreen(controller: controller), theme);
    await dump(tester, '46-legend-retired');
  });

  /// 記録映像と「もしもの人生」（2.0）。材料は `film_test` の選手。
  testWidgets('film', (tester) async {
    await loadFont();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final theme = themeFor(clubOfLegend(legendFor()));
    for (final (tag, legend) in [
      ('', legendFor()),
      ('-old', legendFor(full: false)),
    ]) {
      final film = Film(legend);
      for (final (i, s) in film.scenes.indexed) {
        await pump(
          tester,
          Scaffold(
            body: Center(
              child: FilmFrame(
                film: film,
                title: Film.titlesFor(legend).first,
                time: film.startOf(s) + s.seconds * 0.8,
              ),
            ),
          ),
          theme,
        );
        await dump(tester, '50-film$tag-$i-${s.beat.name}');
      }
    }
    await tester.pumpWidget(
      RepaintBoundary(
        key: shotKey,
        child: MaterialApp(
          theme: theme,
          home: FilmScreen(legend: legendFor()),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 16));
    await dump(tester, '51-film-screen');
  });

  testWidgets('what if', (tester) async {
    await loadFont();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (c, roads, _) = (await tester.runAsync(retiredWithRoads))!;
    final theme = themeFor(c.state!.club);
    Future<void> shot(Widget home, Finder at, String name) async {
      await pump(tester, home, theme);
      if (at.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          at,
          300,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.pumpAndSettle();
      await dump(tester, name);
    }

    final card = find.byType(CrossroadsCard);
    await shot(RetiredScreen(controller: c), card, '52-whatif-roads');
    final first = c.hall.legends.first;
    await tester.runAsync(() async {
      await c.startWhatIf(roads[CrossroadKind.stay]!);
      while (!c.state!.seasonFinished) {
        await c.simulateMatch();
      }
    });
    await shot(
      SeasonEndScreen(controller: c),
      find.text(tr('今季のお金', 'Money this season')),
      '53-whatif-season',
    );
    await tester.runAsync(() async {
      await c.advanceSeason(accepted: c.renewalOffer ?? c.offers.first);
      await c.retire();
    });
    await shot(RetiredScreen(controller: c), card, '54-whatif-retired');
    await pump(
      tester,
      Scaffold(
        body: Center(
          child: TwoLivesCard(first: first, second: c.hall.legends.first),
        ),
      ),
      theme,
    );
    await dump(tester, '55-whatif-two-lives');
    await shot(
      HallScreen(controller: c),
      find.text(tr('もしもの人生', 'The other life')),
      '56-whatif-hall',
    );
  });

  /// 世界大会と特別な決勝（2.0）。画面は `world_cup_ui_test` と同じ道で進める。
  testWidgets('world cup', (tester) async {
    await loadFont();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final taken = <String>{};
    Future<void> run(CareerController c) async {
      await pump(
        tester,
        cup_test.CupLauncher(key: UniqueKey(), controller: c),
        themeFor(c.state!.club),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await cup_test.walk(
        tester,
        c,
        onScene: (scene) async {
          if (taken.add(scene)) await dump(tester, '30-$scene');
        },
      );
    }

    final missed = await cup_test.summerOf2030(1, calledUp: false);
    missed.openWorldCup();
    await run(missed);
    taken.remove('cup-announcement');
    for (var seed = 1; seed < 60 && !taken.containsAll({'final-pens-kick', 'result-champion'}); seed++) {
      final c = await cup_test.summerOf2030(seed);
      cup_test.toFinal(c);
      await run(c);
    }
    final c = await cup_test.summerOf2030(2);
    c.openWorldCup();
    await run(c);
  });

  /// 初めて開いた人の目で通す。作った直後・出来事・シーズン終了・
  /// ガイド・ダークモード。標準の高さ（844）で撮るのは、
  /// 「開いてすぐ何が見えるか」をそのまま見るため。
  testWidgets('first run', (tester) async {
    await loadFont();
    final controller = await ui_test.newCareer(
      age: 17,
      hallRepository: ui_test.MemoryHall(),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final theme = themeFor(controller.state!.club);
    await pump(tester, HubScreen(controller: controller), theme);
    await dump(tester, '11-first-hub');

    // ダークモード。撮ったことが一度も無かった。
    await pump(
      tester,
      HubScreen(controller: controller),
      themeFor(controller.state!.club, brightness: Brightness.dark),
    );
    await dump(tester, '12-dark-hub');
    for (final (name, tab) in [
      ('選手', tr('選手', 'Player')),
      ('育成', tr('育成', 'Training')),
      ('クラブ', tr('クラブ', 'Club')),
    ]) {
      await tester.tap(find.widgetWithText(Tab, tab));
      await tester.pumpAndSettle();
      await dump(tester, '12-dark-$name');
    }

    // 出来事が来るまで進める。
    while (controller.pendingEvent == null &&
        !controller.state!.seasonFinished) {
      await controller.simulateMatch();
    }
    await pump(tester, HubScreen(controller: controller), theme);
    // タブは前の撮影の位置が残るので、試合タブへ戻す。
    await tester.tap(find.widgetWithText(Tab, tr('今週', 'Week')));
    await tester.pumpAndSettle();
    await dump(tester, '13-event');
    await pump(
      tester,
      HubScreen(controller: controller),
      themeFor(controller.state!.club, brightness: Brightness.dark),
    );
    await dump(tester, '12-dark-event');

    // 構想外の戻り方と、スーパーサブの打診（2026-12-04）。縦を伸ばして全部写す。
    final keptRelations = controller.state!.relations;
    controller.state!
      ..relations = const Relations(manager: Formulas.frozenOutTrust - 1)
      ..superSubOffered = true;
    tester.view.physicalSize = const Size(390, 2200);
    await pump(tester, HubScreen(controller: controller), theme);
    await tester.tap(find.widgetWithText(Tab, tr('今週', 'Week')));
    await tester.pumpAndSettle();
    await dump(tester, '13-comeback');
    await pump(
      tester,
      HubScreen(controller: controller),
      themeFor(controller.state!.club, brightness: Brightness.dark),
    );
    await dump(tester, '12-dark-comeback');
    controller.state!
      ..relations = keptRelations
      ..superSubOffered = false;
    tester.view.physicalSize = const Size(390, 844);

    await startPlayableMatch(controller);
    await pump(
      tester,
      MatchScreen(controller: controller),
      themeFor(controller.state!.club, brightness: Brightness.dark),
    );
    await dump(tester, '14-dark-match');
    await controller.simulateMatch();

    // シーズン終了まで。
    while (!controller.state!.seasonFinished) {
      if (controller.pendingEvent != null) {
        await controller.resolveEvent(controller.pendingEvent!.choices.first);
      }
      await controller.simulateMatch();
    }
    tester.view.physicalSize = const Size(390, 2400);
    await pump(tester, SeasonEndScreen(controller: controller), theme);
    await dump(tester, '15-season-end');
    await pump(
      tester,
      SeasonEndScreen(controller: controller),
      themeFor(controller.state!.club, brightness: Brightness.dark),
    );
    await dump(tester, '12-dark-season-end');

    await pump(tester, const GuideScreen(), theme);
    await dump(tester, '16-guide');

    requireShots([
      '11-first-hub',
      '12-dark-hub',
      '13-event',
      '12-dark-event',
      '13-comeback',
      '12-dark-comeback',
      '14-dark-match',
      '15-season-end',
      '12-dark-season-end',
      '16-guide',
    ]);
  });
  // 外に送る1枚。**ここは「送られた先で見られる絵」なので、
  // 画面より厳しく見る必要がある**（アプリの外に出たあとは直せない）。
  testWidgets('share cards', (tester) async {
    await loadFont();
    const club = Club(
      id: 'albion-t1-c0',
      name: 'トヨヴィエント',
      strength: 78,
      tier: 1,
    );
    final legend = Legend(
      name: '結城 遼',
      positionLabel: 'CM',
      retiredYear: 2044,
      retiredAge: 35,
      seasons: 18,
      appearances: 412,
      goals: 136,
      assists: 170,
      averageRating: 7.24,
      caps: 38,
      internationalGoals: 12,
      peakOverall: 82,
      potential: 85,
      spells: const [
        LegendSpell(clubName: 'ゾンネ04', seasons: 6, tier: 2),
        LegendSpell(clubName: 'トヨヴィエント', seasons: 12, tier: 1),
      ],
      awards: const [],
      traits: const [],
      leagueTitles: 4,
      cupTitles: 2,
      continentalTitles: 1,
      worldCupBest: WorldCupStage.semi,
      bestTier: 1,
      clubId: club.id,
      look: const PlayerLook(),
      squadNumber: 10,
      secondCareer: SecondCareer.manager,
      tampered: false,
      recordedAt: 0,
    );
    // 余白を取る。詰めると右上のデバッグの帯が1枚に重なって写る。
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 2;
    final theme = themeFor(club);

    await pump(
      tester,
      Scaffold(
        body: Center(child: CareerShareCard(legend: legend)),
      ),
      theme,
    );
    await dump(tester, '17-share-career');

    await pump(
      tester,
      Scaffold(
        body: Center(
          child: SeasonShareCard(
            club: club,
            year: 2038,
            tier: 1,
            leaguePosition: 1,
            stats: const SeasonStats(
              appearances: 34,
              goals: 12,
              assists: 15,
              averageRating: 7.38,
            ),
            look: const PlayerLook(),
            squadNumber: 10,
            playerName: '結城 遼',
            headline: '1部 優勝',
            caps: 6,
            objectiveMet: 3,
            cupWon: true,
          ),
        ),
      ),
      theme,
    );
    await dump(tester, '18-share-season');

    // 無冠のキャリアも1枚になる（タイトルの行が空になるだけ）。
    await pump(
      tester,
      Scaffold(
        body: Center(
          child: CareerShareCard(
            legend: Legend(
              name: '名もなき職人',
              positionLabel: 'CB',
              retiredYear: 2044,
              retiredAge: 37,
              seasons: 19,
              appearances: 601,
              goals: 18,
              assists: 24,
              averageRating: 7.02,
              caps: 0,
              internationalGoals: 0,
              peakOverall: 74,
              potential: 76,
              spells: const [
                LegendSpell(clubName: 'ゾンネ04', seasons: 19, tier: 2),
              ],
              awards: const [],
              traits: const [],
              leagueTitles: 0,
              cupTitles: 0,
              continentalTitles: 0,
              worldCupBest: WorldCupStage.none,
              bestTier: 2,
              clubId: 'albion-t2-c3',
              look: const PlayerLook(skin: 3),
              squadNumber: 4,
              secondCareer: SecondCareer.quiet,
              tampered: false,
              recordedAt: 0,
            ),
          ),
        ),
      ),
      theme,
    );
    await dump(tester, '19-share-plain');

    requireShots(['17-share-career', '18-share-season', '19-share-plain']);
  });
}
