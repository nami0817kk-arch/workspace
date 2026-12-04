// ignore_for_file: invalid_use_of_visible_for_testing_member
/// App Store の掲載画像を作る（iPhone 6.3インチ = 1206x2622。必須の枠。iPad は出さないアプリなので作らない）。
///
/// **CI では回らない**（`test/` の外にある生成器。実行するとファイルを書き出す）。
///
///     python tool/screenshots/store_fonts.py      # 初めの1回（豆腐を防ぐフォントを .dart_tool/store_fonts に作る）
///     flutter test tool/screenshots/capture_test.dart
///
/// 出力（git に入れない）:
/// - `build/store/iphone_ja/*.png`・`build/store/iphone_en/*.png`：掲載画像（上に見出しの帯、下にアプリの画面）
/// - `build/store/iap_review/remove_ads_ja.png`：課金アイテム「広告を消す」の審査用（値段のボタンが写った設定のシート）
///
/// 決まり（docs/app-pitfalls.md #4、Apple 2.3.2・2.3.7）:
/// - 読み込み中のまま撮らない。撮るたびに、読み込みの丸・例外（はみ出しも例外になる）が無いことを確かめる
/// - 掲載画像には値段を写さない（ストアに繋がない＝値段が取れない状態で撮り、値段の形の字が無いことも確かめる）
/// - 顔絵とバナーの絵は、読み込み終わるまで待ってから撮る
/// - 豆腐（□）が無いこと（画面の字がどれもフォントにあること）を確かめる
///
/// ゲームは自動で6年進めた状態（test/game/career_test.dart の autoplay）。種は王者が多く出るもの。
library;

import 'dart:convert';
import 'dart:io' hide BytesBuilder;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/matchmaking.dart';
import 'package:boxing_boss/game/happen.dart';
import 'package:boxing_boss/game/gymplus.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/goals.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/legacy.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/scoutplus.dart';
import 'package:boxing_boss/game/stats.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:boxing_boss/store/monetization.dart';
import 'package:boxing_boss/store/purchase_service.dart';
import 'package:boxing_boss/store/tickets.dart';
import 'package:boxing_boss/ui/app.dart';
import 'package:boxing_boss/ui/bout_screen.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/fighter_screen.dart';
import 'package:boxing_boss/ui/gym_screen.dart';
import 'package:boxing_boss/ui/rankings_view.dart';
import 'package:boxing_boss/ui/scout_reveal.dart';
import 'package:boxing_boss/ui/scout_screen.dart';
import 'package:boxing_boss/ui/sound.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/game/career_test.dart' show autoplay;

/// 王者が5人いる種（6年進めたとき）
const _seed = 2;
const _years = 6;

const _logical = Size(402, 874);
const _ratio = 3.0;
const _band = 170.0;
const _inset = 14.0;

/// アプリを組む大きさ：幅は実機のまま、高さは枠の縦横の比に合わせる
final _appSize = Size(_logical.width, (_logical.height - _band) * _logical.width / (_logical.width - _inset * 2));

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

/// フォントにある字（コードポイント）。これに無い字は豆腐（□）で写る
Set<int> _glyphs = {};

Future<void> _loadFonts(WidgetTester t) async {
  // 同梱の Noto Sans JP に、英語の画面で使う「·」「–」などを同じ書体から足したもの（store_fonts.py が作る。アプリの同梱フォントは変えない）。
  // 端末では足りない字を iOS の標準フォントで出すが、テストの描画には切り替え先が無く豆腐（□）になるため
  const dir = '.dart_tool/store_fonts';
  if (!File('$dir/NotoSansJP-Regular.ttf').existsSync()) fail('$dir が無い。先に python tool/screenshots/store_fonts.py を実行する');
  _glyphs = {for (final l in File('$dir/codepoints.txt').readAsLinesSync()) int.parse(l)};
  await t.runAsync(() async {
    await _font('NotoSansJP', ['$dir/NotoSansJP-Regular.ttf', '$dir/NotoSansJP-Bold.ttf']);
    await _font('ShipporiMincho', ['assets/fonts/ShipporiMinchoB1-ExtraBold.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/Users/Public/flutter';
    await _font('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });
}

/// 上に見出しの帯、下にアプリの画面（夜のジムの色にそろえる）
Widget _framed(String caption, Widget app) => Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: C.nav,
        child: Column(children: [
          SizedBox(
            height: _band,
            width: double.infinity,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                caption,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: font, color: C.text, fontSize: 29, height: 1.3, fontWeight: FontWeight.w700, decoration: TextDecoration.none),
              ),
              const SizedBox(height: 12),
              Container(width: 60, height: 4, color: C.gold),
            ]),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: _inset),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(color: C.goldEdge, width: 2),
              ),
              child: app,
            ),
          ),
        ]),
      ),
    );

final _key = GlobalKey();

/// 画面に出ている絵（顔・バナー・ジムの写真）を読み込み終えるまで待つ
Future<void> _images(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    final els = find.byType(Image).evaluate().toList();
    await t.runAsync(() async {
      for (final e in els) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// 値段の形（￥370・¥300 など）。掲載画像には出さない
final _priceLike = RegExp(r'[￥¥](300|370|800|2,400)(?![\d,])');

Future<void> _write(String dir, String name) async {
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final img = await b.toImage(pixelRatio: _ratio);
  final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
  Directory(dir).createSync(recursive: true);
  File('$dir/$name.png').writeAsBytesSync(_rgbPng(rgba, img.width, img.height));
}

/// 透過の無い PNG（RGB・8bit）。App Store の掲載画像は透過（アルファ）付きだと受け付けないことがある
Uint8List _rgbPng(Uint8List rgba, int w, int h) {
  final raw = Uint8List(h * (w * 3 + 1));
  var o = 0;
  for (var y = 0; y < h; y++) {
    raw[o++] = 0; // 行ごとのフィルタ：なし
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      raw[o++] = rgba[i];
      raw[o++] = rgba[i + 1];
      raw[o++] = rgba[i + 2];
    }
  }
  final out = BytesBuilder()..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> body) {
    final t = ascii.encode(type);
    out
      ..add((ByteData(4)..setUint32(0, body.length)).buffer.asUint8List())
      ..add(t)
      ..add(body)
      ..add((ByteData(4)..setUint32(0, _crc32([...t, ...body]))).buffer.asUint8List());
  }

  chunk('IHDR', (ByteData(13)
        ..setUint32(0, w)
        ..setUint32(4, h)
        ..setUint8(8, 8)
        ..setUint8(9, 2))
      .buffer
      .asUint8List());
  chunk('IDAT', ZLibEncoder(level: 6).convert(raw));
  chunk('IEND', const []);
  return out.toBytes();
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

Future<void> _shoot(WidgetTester t, String dir, String name, String caption, Widget app, {Future<void> Function(WidgetTester)? act, bool allowPrice = false}) async {
  t.view.physicalSize = _logical * _ratio;
  t.view.devicePixelRatio = _ratio;
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: _framed(
      caption,
      // アプリは本物の iPhone の幅（402）で組み、枠の中へ縮めて入れる（枠の分だけ狭い幅で組むと、実機と違う折り返しになる）
      FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.topCenter,
        child: SizedBox.fromSize(
          size: _appSize,
          child: MediaQuery(
            data: MediaQueryData(size: _appSize, devicePixelRatio: _ratio),
            child: KeyedSubtree(key: ValueKey('$dir/$name'), child: app),
          ),
        ),
      ),
    ),
  ));
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(const Duration(milliseconds: 100));
  if (act != null) await act(t);
  await _images(t);
  await t.pump(const Duration(milliseconds: 600));
  expect(find.byType(CircularProgressIndicator), findsNothing, reason: '$name が読み込み中のまま');
  expect(find.byType(Text), findsAtLeastNWidgets(5), reason: '$name に文字がほとんど無い');
  expect(t.takeException(), isNull, reason: '$name で例外（はみ出しなど）');
  // 豆腐（□）：画面の字がどれもフォントにあるか（アイコンの私用領域の字は除く）
  final missing = <String>{};
  for (final e in find.byType(RichText).evaluate()) {
    for (final r in (e.widget as RichText).text.toPlainText().runes) {
      if (r < 0x20 || (r >= 0xE000 && r <= 0xF8FF) || r >= 0xF0000 || r == 0xFFFC) continue;
      if (!_glyphs.contains(r)) missing.add(String.fromCharCode(r));
    }
  }
  expect(missing, isEmpty, reason: '$name に豆腐になる字がある');
  if (!allowPrice) {
    final texts = find.byType(Text).evaluate().map((e) => (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText() ?? '');
    expect(texts.where(_priceLike.hasMatch), isEmpty, reason: '$name に値段が写っている');
  }
  await t.runAsync(() => _write(dir, name));
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

/// 進めた世界を写す（撮るたびに写しを作る。撮影で世界が動かないように）
Game _copy(Game g) => Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);

/// 撮影の準備：自動プレイが放っておいた用事を、会長がふつうに片付けた状態にする。
/// 自動プレイは壊れた設備・次の目標・選手の出来事に答えないので、そのままだとホームの「今週やること」が
/// 「リングが壊れた」などで埋まる。設備は新しくし（所持金は元に戻す）、目標は本人の希望、出来事は1つ目の答えで片付ける
void _tidy(Game g) {
  final money = g.gym.money;
  for (final d in [...g.decisions]) {
    if (d.kind == 'fix') g.fixFacility(Facility.values[(d.data['f'] as num).toInt()], 1);
  }
  g.gym.money = money;
  for (final f in g.fighters) {
    if (f.goalChoices.isNotEmpty) g.chooseGoal(f, f.goalChoices.first);
  }
  for (final p in [...g.pending]) {
    g.answer(p, 0);
  }
  // 張り（怪我の前触れ）を訴えている選手は休ませる（今週やることの「休ませる」を押したのと同じ）
  for (final f in g.fighters) {
    if (f.strained && f.easeWeeks == 0) g.ease(f);
  }
}

GameController _ctl(Game g) {
  // 初めての案内（ヒントの札）は出さない
  g.skipGuide();
  for (final k in ['fights', 'gym', 'records', 'scout']) {
    g.seeHint(k);
  }
  return GameController(g);
}

Widget _app(Widget home) => MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: home);

/// 一番強い王者（世界の王座を持つ人を先に）
Fighter _champ(Game g) {
  final champs = g.fighters.where((f) => g.beltsOf(f).isNotEmpty).toList()
    ..sort((a, b) {
      final ta = g.beltsOf(a).map((x) => x.tier.index).reduce((x, y) => x > y ? x : y);
      final tb = g.beltsOf(b).map((x) => x.tier.index).reduce((x, y) => x > y ? x : y);
      return ta != tb ? tb.compareTo(ta) : b.overall.compareTo(a.overall);
    });
  return champs.first;
}

/// スカウトで★の高い子が混じる行き先の結果（めくる演出に使う）
List<Candidate> _scoutFind(Game base) {
  List<Candidate> best = [];
  var bestScore = 0;
  for (var k = 0; k < 120; k++) {
    final g = _copy(base);
    // 乱数を送ると出会う子が変わる
    for (var i = 0; i < k * 7; i++) {
      g.rng.next();
    }
    for (final p in Place.values) {
      if (p == Place.mentor) continue;
      final g2 = _copy(g);
      g2.gym.money = 50000000;
      final list = g2.visitPlace(p);
      if (list.length < 2) continue;
      // カードの「年齢・階級・型」の行が省略（…）にならないよう、短い名前の子だけにする
      if (list.any((c) => weightClasses[c.f.cls].en.length > 14 || c.f.style.en.length > 14 || weightClasses[c.f.cls].ja.length > 7 || c.f.style.ja.length > 7)) continue;
      final s = list.map((c) => seenStarOf(c.f, watched: c.watched)).reduce((a, b) => a > b ? a : b);
      final score = s * 10 + list.length; // ★の高い子がいて、枚数の多いもの
      if (score > bestScore) {
        bestScore = score;
        best = list;
      }
      if (bestScore >= 53) return best;
    }
  }
  return best;
}

/// 試合（王者の防衛戦の合間のコーナー）
(Offer, Bout) _boutScene(Game g) {
  // 王座の懸かった試合を先に。表の見出しで名前が折り返さないよう、相手の名前の短いものを選ぶ
  final list = [...g.fixtures]..sort((a, b) {
      final t = (a.title == null ? 1 : 0).compareTo(b.title == null ? 1 : 0);
      return t != 0 ? t : a.opp.fullName.length.compareTo(b.opp.fullName.length);
    });
  // 第3ラウンドまでに倒れて終わる試合は合間の画面にならないので、合間まで続く試合を選ぶ
  for (final o in list) {
    final b = g.makeBout(o);
    while (!(b.betweenRounds && b.round >= 4) && !b.over) {
      b.step();
    }
    if (!b.over) return (o, b);
  }
  throw StateError('第3ラウンドの後まで続く試合が無い');
}

/// 日本語と英語の見出し
const _captions = {
  '01_home': ('ジムの会長になって、\n世界王者を育てる', 'Run a boxing gym.\nBuild a world champion.'),
  '02_fighters': ('ランカーも王者も、\nみんな自分のジムから', 'Contenders and champions,\nall from your gym'),
  '03_fighter': ('20の能力で、\n得意と苦手を見極める', '20 ratings show every\nstrength and weakness'),
  '04_bout': ('試合はセコンドとして、\nラウンドの合間に指示', 'Work the corner\nbetween every round'),
  '05_scout': ('カードをめくって、\n★5の逸材を探す', 'Flip the cards.\nFind a five-star prospect.'),
  '06_rankings': ('日本、東洋太平洋、\nそして世界の王座へ', 'From national belts\nto world titles'),
  '07_training': ('月曜から土曜まで、\n練習の献立を組む', 'Plan every training day,\nMonday to Saturday'),
};

String _cap(String name) => Lang.ja ? _captions[name]!.$1 : _captions[name]!.$2;

/// 課金アイテムの審査用：値段（¥370）が出る偽のストア
class _PricedStore implements PurchaseService {
  @override
  Future<void> initialize({required Future<void> Function(Product product) onDelivered, required Future<void> Function(Product product) onRevoked}) async {}
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<String?> priceOf(Product p) async => {Product.removeAds: '¥370', Product.ticket1: '¥300', Product.ticket3: '¥800', Product.ticket10: '¥2,400'}[p];
  @override
  Future<PurchaseOutcome> buy(Product p) async => PurchaseOutcome.canceled;
  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;
  @override
  Future<bool?> hasEntitlement() async => null;
  @override
  void dispose() {}
}

void main() {
  late Game world;
  setUpAll(() {
    Sound.on = false;
    Lang.ja = true;
    final base = Game.newGame(_seed);
    autoplay(base, 52 * _years);
    // 6年目の前後数週から、ホームの「今週やること」が少なく、怪我が無く、試合の話か入門希望があり、王者が4人以上いる週を選ぶ
    Game? best;
    var bestScore = 1 << 30;
    final g = _copy(base);
    for (var k = 0; k <= 16; k++) {
      if (k > 0) autoplay(g, 1);
      final c = _copy(g);
      _tidy(c);
      final todos = c.todos();
      final champs = c.fighters.where((f) => c.beltsOf(f).isNotEmpty).length;
      final kinds = todos.map((t) => t.kind).toSet();
      if (champs < 4 || c.fixtures.isEmpty || !(kinds.contains(TodoKind.offer) || kinds.contains(TodoKind.prospect))) continue;
      // 2〜3件（試合の話と入門希望の両方があるとなお良い）。怪我・張り・疲れは避ける
      final worn = todos.where((t) => t.kind == TodoKind.injury || t.kind == TodoKind.strain || t.kind == TodoKind.tired).length;
      final score = (todos.length - 3).abs() * 2 + 5 * worn + (kinds.containsAll({TodoKind.offer, TodoKind.prospect}) ? 0 : 1);
      if (score < bestScore) {
        bestScore = score;
        best = c;
      }
    }
    world = best!;
    // ignore: avoid_print
    print('今週やること ${world.todos().length} 件・決めごと ${world.decisions.length} 件: ${world.todos().map((t) => t.kind.name).join(',')}');
  });

  testWidgets('掲載画像（iPhone・日本語と英語）', (t) async {
    SharedPreferences.setMockInitialValues({});
    await _loadFonts(t);
    addTearDown(t.view.reset);
    final scout = _scoutFind(world);
    expect(scout, isNotEmpty, reason: 'スカウトの結果が作れない');
    for (final ja in [true, false]) {
      Lang.ja = ja;
      final dir = 'build/store/iphone_${ja ? 'ja' : 'en'}';

      await _shoot(t, dir, '01_home', _cap('01_home'), _app(Shell(ctl: _ctl(_copy(world)))));

      await _shoot(t, dir, '02_fighters', _cap('02_fighters'), _app(Shell(ctl: _ctl(_copy(world)), initialTab: 1)), act: (t) async {
        await _tap(t, find.widgetWithText(ChoiceChip, tr('ランキング', 'Rank')));
      });

      final g3 = _copy(world);
      await _shoot(t, dir, '03_fighter', _cap('03_fighter'), _app(FighterScreen(ctl: _ctl(g3), id: _champ(g3).id)), act: (t) async {
        await _tap(t, find.text(tr('能力', 'Ratings')).first);
      });

      final g4 = _copy(world);
      final (o4, b4) = _boutScene(g4);
      await _shoot(t, dir, '04_bout', _cap('04_bout'), _app(BoutScreen(ctl: _ctl(g4), offer: o4, existing: b4)));

      final g5 = _copy(world);
      final c5 = _ctl(g5);
      await _shoot(t, dir, '05_scout', _cap('05_scout'), _app(Shell(ctl: c5, initialTab: 3)), act: (t) async {
        showScoutReveal(t.element(find.byType(ScoutScreen)), scout);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        for (var i = 0; i < scout.length; i++) {
          await t.tap(find.textContaining(tr('めくる（', 'Reveal (')));
          await t.pump();
          await t.pump(const Duration(milliseconds: 600));
        }
      });

      final g6 = _copy(world);
      final c6 = _ctl(g6);
      final champ6 = _champ(g6);
      await _shoot(t, dir, '06_rankings', _cap('06_rankings'), _app(Shell(ctl: c6, initialTab: 1)), act: (t) async {
        openRankings(t.element(find.byType(Shell)), c6, cls: champ6.cls);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        // 見えている所を押す（送ると上の階級の札が半分切れる）
        await t.tap(find.text(Tier.world.label).last);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
      });

      final g7 = _copy(world);
      await _shoot(t, dir, '07_training', _cap('07_training'), _app(FighterScreen(ctl: _ctl(g7), id: _champ(g7).id)), act: (t) async {
        await _tap(t, find.text(tr('練習', 'Training')).first);
        // 週の献立（月〜土のマス）が上に来るまで送る（上の顔と数字は畳まれる）
        final plan = find.text(tr('週の献立', 'Weekly training'));
        for (var i = 0; i < 30; i++) {
          if (plan.evaluate().isNotEmpty && t.getTopLeft(plan).dy < 400) break;
          await t.dragFrom(const Offset(200, 650), const Offset(0, -80));
          await t.pump(const Duration(milliseconds: 300));
        }
        // 見出しがタブのすぐ下（画面の上から 290 ほど）に来るよう、送りすぎ・足りない分を戻す
        final over = 290 - t.getTopLeft(plan).dy;
        if (over.abs() > 4) await t.dragFrom(const Offset(200, 500), Offset(0, over));
        await t.pump(const Duration(milliseconds: 800));
      });
    }
    Lang.ja = true;
  });

  // 掲載画像ではないので、値段が写っていてよい。日本語の1枚だけ
  testWidgets('課金アイテム「広告を消す」の審査用', (t) async {
    SharedPreferences.setMockInitialValues({});
    await _loadFonts(t);
    addTearDown(t.view.reset);
    Lang.ja = true;
    final c = _ctl(_copy(world));
    c.tickets = Tickets(purchases: _PricedStore());
    c.monetization = Monetization(await SharedPreferences.getInstance(), tickets: c.tickets);
    await t.runAsync(() => c.tickets.initialize());
    t.view.physicalSize = _logical * _ratio;
    t.view.devicePixelRatio = _ratio;
    await t.pumpWidget(RepaintBoundary(key: _key, child: _app(Shell(ctl: c, initialTab: 4))));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byTooltip('設定'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    // 値段の問い合わせ（偽のストア）が返るのを待つ
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 300));
    await _images(t);
    expect(find.text('広告を消す（￥370）'), findsOneWidget, reason: '値段のボタンが出ていない');
    expect(find.byType(GymScreen), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(t.takeException(), isNull);
    await t.runAsync(() => _write('build/store/iap_review', 'remove_ads_ja'));
  });
}
