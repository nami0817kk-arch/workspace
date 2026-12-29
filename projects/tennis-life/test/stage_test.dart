import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tennis_life/cast.dart';
import 'package:tennis_life/house_view.dart';
import 'package:tennis_life/people_view.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/hissatsu_view.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/main.dart';
import 'package:tennis_life/pass_view.dart';
import 'package:tennis_life/match_screen.dart';
import 'package:tennis_life/ui.dart';
import 'package:tennis_life/year_view.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// 3D に送った呼び出しを書き留め、すぐ返事をする偽物。
final calls = <String>[];

class _Platform extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams p) => _Controller(p);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams p) => _Delegate(p);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams p) => _View(p);
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();
  late JavaScriptChannelParams channel;
  void say(String m) => Future.microtask(() => channel.onMessageReceived(JavaScriptMessage(message: m)));

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams p) async => channel = p;
  @override
  Future<void> loadFlutterAsset(String key) async => say('ready');
  @override
  Future<void> runJavaScript(String js) async {
    calls.add(js);
    if (js.startsWith('stage.moment')) say('ask');
    // ふつうの1点は、最後まで見る回と、途中で飛ばす回を交互に
    if (js.startsWith('stage.point') && calls.where((c) => c.startsWith('stage.point')).length.isEven) say('done');
    if (js.startsWith('stage.hit') || js.contains('"kind":"lesson"')) say('done');
  }

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate d) async {}
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback f) async {}
}

class _View extends PlatformWebViewWidget {
  _View(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  testWidgets('画面を移っても、3D は1つのまま、いまの画面の場面を映す', (tester) async {
    SharedPreferences.setMockInitialValues({});
    WebViewPlatform.instance = _Platform();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    addTearDown(tester.view.reset);
    String place() => [for (final i in tester.widgetList<Image>(find.byType(Image))) (i.image as AssetImage).assetName.split('/').last].firstWhere((n) => n.startsWith('b_')).replaceAll('.webp', '');
    String shown() => calls.lastWhere((c) => !c.startsWith('stage.sound'));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.byType(WebViewWidget).evaluate().length, lessThanOrEqualTo(1));
    }

    var s = Season(heroes.first, random: Random(5));
    await tester.pumpWidget(TennisLifeApp(saved: s, save: (x) => s = x!));
    await tap(find.byType(NextButton).first);
    expect(find.byType(Figure), findsNWidgets(2)); // 主人公と相手が並ぶ。人も場所も絵で、3D には頼まない
    expect(place(), 'b_locker');
    final talk = s.talk!, line = find.bySemanticsLabel('次のせりふへ');
    for (final l in talk.lines) {
      expect(tester.widgetList<Figure>(find.byType(Figure)).last.near, l.shot == 'close');
      if (l != talk.lines.last) await tap(line);
    }
    await tap(find.text('${talk.replies.first.say}'));
    for (final _ in talk.replies.first.back) {
      await tap(line);
    }
    await tap(find.text('話を終える'));
    expect(place(), 'b_town');
    await tap(find.text('練習'));
    await tap(find.widgetWithText(InkWell, Practice.serve.label.ja));
    await tap(find.byType(NextButton));
    expect(place(), 'b_town');
    await tap(find.text('大会へ'));
    // めくると、その大会の会場に替わる
    expect(place(), 'b_academy');
    await tap(find.byTooltip('次の大会'));
    expect(place(), 'b_field_clay');
    await tap(find.byTooltip('前の大会'));
    expect(calls.where((c) => c.startsWith('stage.scene')), isEmpty); // ここまで、試合の外で 3D は一度も映らない
    await tap(find.byType(NextButton));
    expect(shown(), allOf(contains('"kind":"lesson"'), contains('"drill":"serve"')));
    await tap(find.text('練習を終える'));
    while (find.text('年表に刻む').evaluate().isNotEmpty) {
      await tap(find.text('年表に刻む'));
    }
    // 大会の週まで進む場面を飛ばす
    await tap(find.byType(PassView));
    expect(place(), 'b_academy');
    expect(find.byType(Figure), findsOneWidget);
    await tap(find.text('試合をする'));
    expect(calls.where((c) => c.startsWith('stage.open')).single, contains('"style":"${s.opponent.player.style.name}"'));
    expect(shown(), isNot('stage.stop()'));
    for (var i = 0; i < 400 && find.text('大会へ戻る').evaluate().isEmpty; i++) {
      await tap([find.byType(Hissatsu), for (final l in ['続ける', '勝負をかける', 'このままいく', '決めどころへ']) find.text(l)].where((f) => f.evaluate().isNotEmpty).firstOrNull ?? find.byType(NextButton));
    }
    expect(calls.where((c) => c.startsWith('stage.point')), isNotEmpty);
    await tap(find.text('大会へ戻る'));
    expect(find.byType(MatchScreen), findsNothing);
    while (find.text('年表に刻む').evaluate().isNotEmpty) {
      await tap(find.text('年表に刻む'));
    }
    // 勝てば次の相手、負ければ結果の絵
    expect(shown(), 'stage.stop()');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('選んだ服とラケットの色が、主人公の絵に出る', (tester) async {
    tester.view
      ..physicalSize = const Size(402, 874)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = Season(heroes.first, random: Random(5))
      ..talk = null
      ..shirt = Shirt.clay
      ..frame = Frame.blue;
    await tester.pumpWidget(TennisLifeApp(saved: s, save: (_) {}));
    await tester.tap(find.byType(NextButton).first);
    await tester.pump(const Duration(seconds: 1));
    final colors = [for (final i in tester.widgetList<Image>(find.descendant(of: find.byType(Figure), matching: find.byType(Image)))) ?i.color];
    expect(colors, [for (final c in [Shirt.clay.color, Shirt.clay.shorts, Shirt.clay.trim, Frame.blue.color]) Color(0xff000000 | c)]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('主人公の姿が、調子・大会・年齢で替わり、その絵が全部ある', (tester) async {
    tester.view
      ..physicalSize = const Size(402, 874)
      ..devicePixelRatio = 1;
    addTearDown(() {
      tester.view.reset();
      herTour = false;
      heroAge = 1;
    });
    Future<String> pose(double age, String pose, String mood, {bool calm = false}) async {
      dressAs(Season(heroes.first).me, age);
      await tester.pumpWidget(MaterialApp(home: Stack(children: heroAt({'kind': 'home', 'surface': 'hard', 'venue': homeOf(0, 4), 'pose': pose, 'mood': mood, 'calm': calm}, const SizedBox()))));
      final name = (tester.widget<Image>(find.descendant(of: find.byType(Figure), matching: find.byType(Image)).first).image as AssetImage).assetName;
      return name.split('/').last.replaceAll(RegExp('cut_|w_|.webp'), '');
    }

    expect(await pose(20, 'stand', 'focus'), 'home');
    expect(await pose(20, 'carry', 'joy'), 'good');
    expect(await pose(24, 'carry', 'focus', calm: true), 'calm2');
    expect(await pose(33, 'fist', 'joy'), 'cup3');
    expect(await pose(33, 'fist', 'focus', calm: true), 'cup3');
    expect(await pose(35, 'tired', 'focus', calm: true), 'slump');
    await tester.pumpWidget(const SizedBox());
    for (herTour in [false, true]) {
      for (heroAge in [1, 2, 3]) {
        expect(heroNow, hasLength(heroAge == 1 ? 16 : 22));
        for (final n in heroNow) {
          expect(File(artPath(n)).existsSync(), isTrue, reason: n);
        }
      }
    }
  });

  testWidgets('女子の主人公（前の保存）は、絵の無い人との話を 3D で続けられる', (tester) async {
    tester.view
      ..physicalSize = const Size(402, 874)
      ..devicePixelRatio = 1;
    addTearDown(() {
      tester.view.reset();
      herTour = false;
    });
    final s = Season.child(const Me(woman: true), heroes.first, random: Random(5))..talk = talks.firstWhere((t) => t.who == Who.mother);
    await tester.pumpWidget(TennisLifeApp(saved: s, save: (_) {}));
    await tester.tap(find.byType(NextButton).first);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Figure), findsNothing);
    final said = calls.lastWhere((c) => !c.startsWith('stage.sound'));
    expect(said, allOf(startsWith('stage.talk('), contains('"pose":"${s.talk!.lines.first.pose}"')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('場所と人の絵が全部あり、会話に出る人はみな絵がある', (tester) async {
    for (final n in placeArt) {
      expect(File(artPath(n)).existsSync(), isTrue, reason: n);
    }
    final s = Season(heroes.first);
    for (kidLook in [false, true]) {
      for (final w in Who.values) {
        if (w == Who.coach && s.coach == Coach.alone) continue;
        expect(painted(s.bodyOf(w)), isTrue, reason: '$w');
      }
    }
    for (final c in Coach.values.where((c) => c != Coach.alone)) {
      expect(painted(c.name), isTrue, reason: '$c');
    }
    for (final who in ['kosaka', 'viktor', 'chihiro', 'sasha', 'gust', 'trainer2']) {
      expect(painted(who), isTrue, reason: who);
    }
    for (final l in [for (final surface in Surface.values) for (var size = 0; size < 9; size++) {'kind': 'home', 'surface': surface.name, 'venue': {'land': 'field', 'size': size}, 'bare': true}]) {
      expect(pictureOf(l), isNotNull);
    }
    kidLook = false;
    // 試合の外に 3D は無い：家・車庫・棚・町・しぐさ・オフにも絵がある
    const life = Life('', 'sit', 'day', []);
    for (final h in House.values.where((h) => h != House.hers)) {
      expect(pictureOf(houseScene(s, life, house: h)), isNotNull, reason: '$h');
    }
    expect(pictureOf(houseScene(s, const Life('', 'car', 'day', []))), isNotNull);
    expect(pictureOf(houseScene(s, life, look: 'keep')), isNotNull);
    expect(pictureOf(townScene(townOf(s))), isNotNull);
    expect(pictureOf(ritualScene(Ritual.sky, Surface.hard, 0, 4)), isNotNull);
    for (final x in offScenes.where((x) => x.mate != 'love' && !x.kid)) {
      expect(pictureOf(offSceneOf(s, x)), isNotNull, reason: x.id);
    }
  });
}
