/// App Store の掲載画像を生成する（goso-boat の tool/screenshots と同じやり方）。
///
/// **CI では回らない。** `test/` の外に置いてあるのは、これがテストではなく生成器だからで、
/// 実行すると marketing/ の画像を書き換える。
///
///     flutter test tool/screenshots/capture_test.dart --update-goldens
///
/// （FLUTTER_ROOT を設定し、ASCII のパスから実行する。docs/session-faq.md・メモの「Flutter SDK は ASCII パス」）
///
/// 撮るときの決まり（Apple 2.3.2・2.3.7）:
/// - 値段（課金の ¥370・$2.99 のような額）を写さない。英語の画面のゲームの中のお金（¥3.51T など、桁の字つき）は値段ではないので写ってよい
/// - 読み込み中の丸や、文字の無い白紙を撮らない
/// - 画面は横向き専用。iPhone 6.3インチ（横 2622×1206）と iPad 13インチ（横 2752×2064）
/// - 上に1行の見出しを載せ、その下にアプリの画面を本物の大きさで描いて縮めて置く（アプリの並びは端末と同じになる）
library;

// test/ の外に置いた生成器なので、解析器からはテストに見えない。テストと同じ立場でアプリを組み立てるため、
// テスト用の口（setMockInitialValues など）を使う（goso-boat の生成器と同じ扱い）
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:quadrillion/ui/look.dart';
import 'package:quadrillion/ui/widgets.dart';
import 'package:quadrillion/ui/world_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/support/bot.dart';
import '../../test/support/grown.dart';

/// App Store が求める寸法（横）。iPhone 6.3インチ = 2622×1206（402×874 の3倍）、iPad 13インチ = 2752×2064（1032×1376 の2倍）
const _phone = (dir: 'iphone', logical: Size(874, 402), ratio: 3.0, head: 62.0, font: 30.0, gap: 10.0);
const _tablet = (dir: 'ipad', logical: Size(1376, 1032), ratio: 2.0, head: 116.0, font: 52.0, gap: 26.0);

/// 見出しの帯と画面の外の色
const _bg = Color(0xFF1F2433);
const _headInk = Color(0xFFFFF3CF);

/// 本番と同じフォント（同梱の Noto Sans JP と Material のアイコン）
Future<void> _loadFonts() async {
  // 同梱の Noto Sans JP に、英語の画面で使う「·」などを同じ書体から足したもの（store_fonts.py が作る。アプリの同梱フォントは変えない）。
  // 端末では足りない字を iOS の標準フォントで出すが、テストの描画には切り替え先が無く豆腐（□）になるため
  final jp = FontLoader(fontFamily);
  for (final f in ['NotoSansJP-Regular.ttf', 'NotoSansJP-Bold.ttf']) {
    final file = File('.dart_tool/store_fonts/$f');
    if (!file.existsSync()) fail('${file.path} が無い。先に python tool/screenshots/store_fonts.py を実行する');
    jp.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await jp.load();
  _glyphs = {for (final l in File('.dart_tool/store_fonts/codepoints.txt').readAsLinesSync()) int.parse(l)};
  // アイコンのフォントを読まないと、ボタンの印がすべて豆腐（□）で写る
  final root = Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.path;
  final icons = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
  if (!icons.existsSync()) fail('アイコンフォントが見つからない: ${icons.path}（FLUTTER_ROOT を設定して実行する）');
  final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
  await loader.load();
}

/// フォントにある字（コードポイント）。これに無い字は豆腐（□）で写る
Set<int> _glyphs = {};

String? _saved;

/// 22年遊んだ会社（1985年に始めて 2007年1月）。育てる自動プレイ（test/support/grown.dart の growMonth）で、
/// 月を本物の手で進めて作る（数字を書き込まない）。
/// 種 2033 は look_all_test と同じ（16の種のうち、事業20以上・子会社・現地法人まで育つ種）。
/// 時価総額は月ごとに大きく揺れるので、伸びている月（前の月 +39%・前の年 +95%、事業26・手元に22億円）で撮る（2026-12-04 に月ごとに測って選んだ）
Game _grown() {
  if (_saved == null) {
    final g = grownGame(seed: 2033, years: 13, search: false);
    for (var m = 0; m < 108 && g.over == null; m++) {
      growMonth(g);
      resolveEvents(g);
    }
    g.calcAll();
    expect(g.over, isNull, reason: '会社が潰れた盤面では撮らない');
    expect(g.year, 2007);
    _saved = jsonEncode(g.toJson());
  }
  return Game.fromJson(jsonDecode(_saved!) as Map<String, dynamic>, rng: ParkMiller(3))
    ..events.clear()
    ..calcAll();
}

/// 掲載画像に写してはいけない値段（課金の額。店の「〜で買う」のボタンに出る）。
/// 日本語の画面に ¥ は出ない（お金は「億円」など）。英語の画面のお金は ¥ で書く（¥3.51T・¥0）ので、英語では ¥ だけでは値段と見ない
final _price = RegExp(r'\$|€|£|Buy for');

final _root = GlobalKey();

class _Scene {
  final String file, ja, en;
  final Future<void> Function(WidgetTester tester, GameController ctl, Game g) open;
  const _Scene(this.file, this.ja, this.en, this.open);
}

/// 真ん中の一覧の流す欄
ScrollableState _center(WidgetTester tester, GameController ctl) =>
    tester.state<ScrollableState>(find.descendant(of: find.byKey(PageStorageKey('tab-${ctl.tab}')), matching: find.byType(Scrollable)).first);

/// [key] の欄が上に来るまで送る
Future<void> _scrollTo(WidgetTester tester, GameController ctl, Key key, {double above = 8}) async {
  final sc = _center(tester, ctl);
  await tester.scrollUntilVisible(find.byKey(key), 200, scrollable: find.byWidget(sc.widget));
  await tester.pump();
  final top = tester.getTopLeft(find.byKey(key)).dy - tester.getTopLeft(find.byWidget(sc.widget)).dy;
  final p = sc.position;
  p.jumpTo((p.pixels + top - above).clamp(0, p.maxScrollExtent).toDouble());
  await tester.pump();
}

final _scenes = <_Scene>[
  // 1枚目: 街（会社の数字・宿敵・今月やること）
  _Scene('01_home', '1か月ずつ、会社を世界一へ', 'Grow your company, one month at a time', (tester, ctl, g) async {
    ctl.setTab('town');
  }),
  // 2枚目: 世界の地図（出ている国・宿敵の本拠）
  _Scene('02_world', '24か国の景気を読んで、世界へ出る', 'Read 24 economies and go global', (tester, ctl, g) async {
    ctl.setTab('world');
  }),
  // 3枚目: 決算（時価総額と売上・利益の推移）
  _Scene('03_results', '本物の決算書で、伸びを確かめる', 'Real financial statements and charts', (tester, ctl, g) async {
    ctl
      ..setTab('money')
      ..setMoney('book');
  }),
  // 4枚目: 社長（腕・人脈・社長の行動）
  _Scene('04_president', '社長の時間と人脈で、次の手を打つ', 'Spend your CEO hours and connections', (tester, ctl, g) async {
    // この月に、銀行・投資家・業界・政界の人と会った（社長の行動を本物の手で打つ。時間とお金を使う）
    for (final k in const ['bank', 'vc', 'ind', 'gov']) {
      g.meetNet(k);
    }
    ctl.render();
    ctl.setTab('pres');
  }),
  // 5枚目: 他社の株と買収
  _Scene('05_ma', '買収して子会社を増やす', 'Buy companies and build a group', (tester, ctl, g) async {
    ctl
      ..setTab('stock')
      ..setStockSeg('ma');
  }),
  // 6枚目: 今月のニュース（部下の提案・新商品の当たり外れ・人の引退。「もっと見る」まで開く）
  _Scene('06_news', '毎月のニュースで、会社が動く', 'Every month brings new twists', (tester, ctl, g) async {
    ctl.setTab('town');
    await tester.pump();
    if (!ctl.shown.contains('town-news')) ctl.toggleShown('town-news');
    await tester.pump();
    await _scrollTo(tester, ctl, const ValueKey('town-news'));
  }),
];

void main() {
  setUpAll(() async {
    await _loadFonts();
    // test/flutter_test_config.dart と同じ下ごしらえ（tool/ の下はあの設定が効かない）
    EconData.current = loadEcon(File('assets/econ/econ.json').readAsStringSync());
    WorldShapes.current = WorldShapes.parse(File('assets/map/world.json').readAsStringSync());
    Ui.sheetMotion = Duration.zero;
    Motion.num = Duration.zero;
    GameController.saveDelay = Duration.zero;
  });

  for (final device in [_phone, _tablet]) {
    for (final lang in const ['ja', 'en']) {
      final dir = '${device.dir}_$lang';
      for (final sc in _scenes) {
        testWidgets('${sc.file} ($dir)', (tester) async {
          final g = _grown();
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final ctl = GameController(prefs: prefs, newRandom: () => ParkMiller(77), lang: lang);
          L.lang = lang;
          addTearDown(() => L.lang = 'ja');
          ctl.game = g;
          final full = device.logical;
          tester.view.devicePixelRatio = device.ratio;
          tester.view.physicalSize = full * device.ratio;
          addTearDown(tester.view.reset);
          // アプリは端末の大きさのまま組み、見出しの下に縮めて置く
          final room = full.height - device.head - device.gap;
          final k = room / full.height;
          final app = MediaQuery(
            data: MediaQueryData(size: full, devicePixelRatio: device.ratio),
            child: QuadrillionApp(controller: ctl),
          );
          await tester.pumpWidget(Directionality(
            key: _root,
            textDirection: TextDirection.ltr,
            child: ColoredBox(
              color: _bg,
              child: Column(children: [
                SizedBox(
                  height: device.head,
                  child: Center(
                    child: Text(lang == 'ja' ? sc.ja : sc.en,
                        key: const ValueKey('store-head'),
                        maxLines: 1,
                        style: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: device.font, color: _headInk, height: 1.1)),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: full.width * k,
                      height: room,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(device.gap), boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 18)]),
                      clipBehavior: Clip.antiAlias,
                      child: FittedBox(child: SizedBox.fromSize(size: full, child: app)),
                    ),
                  ),
                ),
                SizedBox(height: device.gap),
              ]),
            ),
          ));
          await tester.pump();
          await sc.open(tester, ctl, g);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 800));
          await _shoot(tester, '$dir/${sc.file}');
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        });
      }
    }
  }
}

/// 撮る。顔の絵を読み込ませ、読み込み中や白紙・値段・はみ出しのまま撮らないよう、撮る前に確かめる。
Future<void> _shoot(WidgetTester tester, String path) async {
  final els = find.byType(Image).evaluate().toList();
  await tester.runAsync(() async {
    for (final e in els) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pump();
  expect(tester.takeException(), isNull, reason: '$path の描画で例外が出ている');
  expect(find.byType(CircularProgressIndicator), findsNothing, reason: '$path が読み込み中のまま');
  expect(find.byType(Text), findsAtLeastNWidgets(3), reason: '$path に文字がほとんど無い');
  for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
    final t = w.text.toPlainText();
    expect(_price.hasMatch(t) || (!L.en && t.contains('¥')), isFalse, reason: '$path に値段が写っている「$t」（掲載画像に値段は入れない）');
    // アイコン（MaterialIcons）の字は別のフォント。それ以外で、フォントに無い字（豆腐）が無いこと
    if (w.text.style?.fontFamily == 'MaterialIcons') continue;
    final tofu = t.runes.where((r) => r > 0x20 && r != 0xFFFC && !_glyphs.contains(r)).map(String.fromCharCode).toSet();
    expect(tofu, isEmpty, reason: '$path に豆腐になる字 $tofu「$t」');
  }
  // 見出しが1行に収まっている
  final head = tester.renderObject<RenderParagraph>(find.descendant(of: find.byKey(const ValueKey('store-head')), matching: find.byType(RichText)));
  expect(head.didExceedMaxLines, isFalse, reason: '$path の見出しが1行に収まらない');
  expect(head.size.width, lessThanOrEqualTo(tester.view.physicalSize.width / tester.view.devicePixelRatio - 32), reason: '$path の見出しが横にはみ出す');
  await expectLater(find.byKey(_root), matchesGoldenFile('../../marketing/$path.png'));
}
