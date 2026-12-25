/// ストア掲載用のスクリーンショットを生成する。
///
/// **CI では回らない。** `test/` の外に置いてあるのは、これがテストではなく
/// 生成器だからで、実行するとファイルを書き換える。
///
///     flutter test tool/screenshots/capture_test.dart
///     flutter test tool/screenshots/capture_test.dart --dart-define=LANG=en
///
/// 手で撮らずにここで作る理由:
///
/// - ストアが求める寸法（iPhone 6.7インチ = 1290x2796、iPad 13インチ =
///   2064x2752）を確実に満たせる。実機やシミュレータの画面写しは端末ごとに
///   寸法が違い、App Store はそこを機械で弾く。
/// - 文言や見た目を直したあと、同じ内容で撮り直せる。
///
/// `test/shots.dart` とは役目が違う。あちらは**崩れを見つけるための道具**で、
/// 390x1500 のような実在しない画面で撮る。こちらは**ストアに出す絵**で、
/// 実在する端末の寸法でしか撮らない。
library;

// このファイルは test/ の外にあるため、解析器から見ると「テストではない
// コード」になる。実体は flutter test で走らせる生成器で、テストと同じ立場で
// アプリを組み立てる。
// `Language.setForTest` も同じ理由で外す——このファイルは flutter test で
// 走るが test/ の外にあるので、解析器からはテストに見えない。
// ignore_for_file: avoid_print, invalid_use_of_visible_for_testing_member

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_career/data/save_repository.dart';
import 'package:soccer_career/l10n/lang.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/models/season.dart';
import 'package:soccer_career/game/national.dart';
import 'package:soccer_career/game/shootout.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/competition.dart';
import 'package:soccer_career/models/crossroad.dart';
import 'package:soccer_career/models/life.dart';
import 'package:soccer_career/models/legend.dart';
import 'package:soccer_career/models/look.dart';
import 'package:soccer_career/models/nationality.dart';
import 'package:soccer_career/models/origin.dart';
import 'package:soccer_career/models/world_cup.dart';
import 'package:soccer_career/state/career_controller.dart';
import 'package:soccer_career/ui/app_theme.dart';
import 'package:soccer_career/ui/club_identity.dart';
import 'package:soccer_career/ui/screens/create_player_screen.dart';
import 'package:soccer_career/ui/screens/hub_screen.dart';
import 'package:soccer_career/ui/screens/match_screen.dart';
import 'package:soccer_career/ui/screens/world_cup_screen.dart';
import 'package:soccer_career/ui/scene_art.dart';
import 'package:soccer_career/ui/story_cards.dart';
import 'package:soccer_career/ui/what_if.dart';

import '../../test/world_cup_ui_test.dart' as cup_test;

/// 撮る端末の寸法。
///
/// App Store は iPhone と iPad のそれぞれで求める。`TARGETED_DEVICE_FAMILY`
/// が "1,2"（iPhone と iPad の両方）なので、iPhone だけでは
/// 「13インチのiPadディスプレイのスクリーンショットをアップロードする
/// 必要があります」で提出できない（`soccer-manager` で実際に止まった）。
typedef Device = ({String dir, Size logical, double ratio});

/// iPhone 6.3インチ = 1206x2622。
///
/// **1290x2796（6.9インチ）は、もう受け付けられない**（2026-11-22、
/// 実際に上げて「サイズが無効です」で弾かれた）。App Store Connect の
/// iPhone の枠は「Dynamic Island搭載iPhone（中型ディスプレイ）」1つに
/// なっていて、通るのは 1179x2556 と 1206x2622 だけ。大きいほうを撮る。
/// **1.1.1 までに上げた 1290x2796 はそのまま残る**ので、日本語の
/// 掲載ページは触らなくても動く。
const phone = (dir: 'screenshots', logical: Size(402, 874), ratio: 3.0);

/// iPad 13インチ = 2064x2752。
const tablet = (
  dir: 'screenshots_ipad',
  logical: Size(1032, 1376),
  ratio: 2.0,
);

const devices = <Device>[phone, tablet];

/// 撮る順番と、上に載せる言葉。**1〜3枚目の順番は 2026-12-25 にユーザーが決めた**
/// （ストアの一覧では1枚目しか見られないことが多い）。`\n` があれば2行の大きな帯になる。
///
/// **絵の名前は ASCII のまま固定する。** 日本語版と英語版を1枚ずつ
/// 突き合わせられるようにするため（`test/shots.dart` と同じ理屈）。
Map<String, String> get captions => {
  '01-final': tr('決勝。5番目。\n外せば、終わる。', 'The final. Fifth kick.\nMiss and it is over.'),
  '02-life': tr('落とされた少年が、\n街の伝説になるまで。', 'From released at 17\nto legend of the town.'),
  '03-two-lives': tr('あの夏、\n移籍していたら。', 'That summer,\nwhat if you had moved?'),
  '04-rival': tr('同じ日に始まった、もう1人', 'The one who started the same day'),
  '05-world-cup': tr('4年に1度の夏を、1試合ずつ', 'One summer in four, game by game'),
  '06-origin': tr('どこから始めるかも、選べる', 'Choose how it all begins'),
  '07-match': tr('1試合ずつ、自分で選ぶ', 'Every match, your choices'),
  '08-player': tr('伸びたところが、数字で残る',
      'What you grew shows up in the numbers'),
};

/// 書き出す言語。`--dart-define=LANG=en` で英語の掲載画像を作る。
///
/// **英語の掲載ページには、英語の絵が要る。** 日本語の絵を貼ると
/// 「英語のページを見て入れたら中身が日本語だった」の見た目版になる。
const String _lang = String.fromEnvironment('LANG');

/// 言語ごとの置き場。日本語は従来どおり `marketing/screenshots/`、
/// 英語はその下の `en/`（`test/shots.dart` と同じ形）。
String get _langDir => _lang == 'en' ? '/en' : '';

final shotKey = GlobalKey();

/// 書き出した名前。**撮れていないことは、撮った絵を見るまで分からない。**
final written = <String>{};

class _Repo implements SaveRepository {
  CareerState? _saved;

  @override
  Future<CareerState?> load() async => _saved;

  @override
  Future<void> save(CareerState state) async => _saved = state;

  @override
  Future<void> clear() async => _saved = null;
}

/// 引退させる画面は、これを渡さないと保存領域を待って止まる。
class _Hall implements HallRepository {
  Hall _saved = const Hall();

  @override
  Future<Hall> load() async => _saved;

  @override
  Future<void> save(Hall hall) async => _saved = hall;
}

/// 同梱フォントと、Flutter SDK が持つアイコンフォントを読み込む。
///
/// **アイコンフォントを読まないと、画面のアイコンが全部豆腐（□）になる。**
/// ウィジェットテストの既定では読み込まれない。`soccer-manager` の掲載画像が
/// 実際にそうなっていた。
Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader('NotoSansJP');
  for (final path in [
    'assets/fonts/NotoSansJP-Regular.ttf',
    'assets/fonts/NotoSansJP-Bold.ttf',
  ]) {
    final file = File(path);
    if (!file.existsSync()) fail('同梱フォントが見つからない: $path');
    loader.addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
  }
  await loader.load();

  final icons = File(_materialIconsPath());
  if (!icons.existsSync()) {
    fail(
      'アイコンフォントが見つからない: ${icons.path}\n'
      'FLUTTER_ROOT を設定して実行してください。'
      'このまま撮ると、全アイコンが豆腐（□）で写ります。',
    );
  }
  final iconLoader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
  await iconLoader.load();
}

String _materialIconsPath() {
  // flutter test は FLUTTER_ROOT を渡してくる。渡ってこない実行のために、
  // 動いている Dart の位置からも辿れるようにしておく。
  final root =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.path;
  return '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf';
}

/// アプリの地の色。**帯はどの絵でもこの色**にする。クラブの色をそのまま
/// 使っていたら、移籍した季を撮った途端に帯だけ別の色になった。
const brandSeed = Color(0xFF1B5E3F);

ThemeData get bandTheme =>
    appTheme(brandSeed, Brightness.light, fontFamily: 'NotoSansJP');

/// アプリと同じテーマで撮る。自前で組むと、テーマに足したものが絵に出ない。
ThemeData themeFor(dynamic club) =>
    appTheme(ClubIdentity.of(club).primary, Brightness.light,
        fontFamily: 'NotoSansJP');

/// 一行の帯を上に置いて、その下にアプリの画面をそのまま出す。
///
/// 帯の高さと文字は**端末の幅に比例させる**。固定値にしていたときは、
/// iPhone で2行に折り返して下の行が帯からはみ出し、iPad では文字が
/// 豆粒になった（どちらも撮った絵を見るまで気付かなかった）。
/// `FittedBox` を噛ませてあるので、長い一行は縮んで必ず1行に収まる。
Future<void> pump(
  WidgetTester tester,
  Device device,
  Widget screen,
  ThemeData theme,
  String caption,
) async {
  final big = caption.contains('\n');
  final width = big
      ? min(device.logical.width, device.logical.height * 0.5)
      : device.logical.width;
  await tester.pumpWidget(
    RepaintBoundary(
      key: shotKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: Material(
          color: bandTheme.colorScheme.primary,
          child: Column(
            children: [
              SizedBox(
                height: width * (big ? 0.40 : 0.223),
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    width * 0.056,
                    0,
                    width * 0.056,
                    width * 0.019,
                  ),
                  child: Align(
                    alignment: big ? Alignment.bottomCenter : Alignment.bottomLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        caption,
                        softWrap: false,
                        textAlign: big ? TextAlign.center : TextAlign.left,
                        style: TextStyle(
                          fontFamily: 'NotoSansJP',
                          fontSize: width * (big ? 0.086 : 0.060),
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: bandTheme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: screen),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await settleImages(tester);
}

/// 場面の絵（`Image.asset`）を読み終えるまで待つ（`test/shots.dart` と同じ）。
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

Future<void> dump(WidgetTester tester, Device device, String name) async {
  // タブを移ると新しい絵（タブの頭・似顔）が出るので、撮るたびに待つ。
  await settleImages(tester);
  await tester.runAsync(() async {
    final boundary =
        shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: device.ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('marketing/${device.dir}$_langDir')
      ..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    written.add('${device.dir}/$name');
    print('wrote marketing/${device.dir}$_langDir/$name.png '
        '(${image.width}x${image.height})');
  });
}

/// 局面が立つ週まで進めてから、試合を組む。
///
/// **出られない週に `startNextMatch` を呼ぶと、局面ゼロの「終わった試合」が
/// 返る。** 離脱・出場停止・登録外・構想外のどれでもそうなる。気付かずに
/// 真っ白な主画面を書き出していたことがある（`test/shots.dart` の注記）。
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
  fail('局面の立つ試合に辿り着けなかった');
}

/// 撮影に使うキャリア。**種は固定**（`tool/screenshots/probe_test.dart` で
/// 8通り回して選んだ）。この種は 2部11位 → 4位 → 8位 → 1部2位 → 3位 と上がり、
/// 総合力が 61 から 79 まで伸びる。
///
/// 1季目を撮っていた頃は、**20クラブ中19位・0ゴール・「監督の期待には
/// 届かなかった」** がシーズン総括の絵として出ていた。嘘は無いが、
/// ストアの1枚として出すものではない。
const captureSeed = 17;

/// 何季進めてから撮るか。3季目は1部の上位クラブに移った年にあたる。
const captureSeason = 3;

Future<CareerController> newCareer({int seed = captureSeed}) async {
  final controller = CareerController(
    repository: _Repo(),
    hallRepository: _Hall(),
    careerEngine: CareerEngine(random: Random(seed)),
    matchEngine: MatchEngine(random: Random(seed)),
    random: Random(seed),
  );
  await controller.startCareer(
    // **英語の絵に漢字の名前を出さない。** 人の名前は引いた時点で決まって
    // 保存に乗るので、撮る言語に合わせてここで選ぶ。
    name: tr('新堂 陽', 'Haru Shindo'),
    position: Position.cm,
    age: 18,
    agent: Agent.pool.first,
  );
  return controller;
}

/// 今季を最後まで進める。
Future<void> finishSeason(CareerController controller) async {
  while (!controller.state!.seasonFinished && !controller.state!.retired) {
    if (controller.pendingEvent != null) {
      await controller.resolveEvent(controller.pendingEvent!.choices.first);
    }
    await controller.simulateMatch();
  }
}

/// 来季へ移る。格と年俸で選ぶ（`test/support/career_sim.dart` と同じ選び方）。
/// 話が1つも来なければ false を返す。
Future<bool> nextSeason(CareerController controller) async {
  final offers = [
    if (controller.renewalOffer != null) controller.renewalOffer!,
    ...controller.offers,
  ];
  if (offers.isEmpty) return false;
  final ranked = [...offers]
    ..sort((a, b) {
      int score(TransferOffer o) =>
          (o.loan ? -5000 : 0) + o.salary + (4 - o.club.tier) * 800;
      return score(b).compareTo(score(a));
    });
  await controller.advanceSeason(
    accepted: ranked.first,
    offseason: Offseason.sharpen,
  );
  return true;
}

/// タブを開き、節に割れているタブでは札も押す。
///
/// **タブの字は言語で変わる。** 呼ぶ側で `tr()` を通すこと——
/// 日本語の字で探していたので、英語では最初の `tap()` で落ちていた
/// （`test/scroll_sim.dart` で先に踏んだのと同じ）。
Future<void> openTab(WidgetTester tester, String tab, [String? section]) async {
  await tester.tap(find.widgetWithText(Tab, tab));
  await tester.pumpAndSettle();
  if (section != null) {
    await tester.tap(find.text(section));
    await tester.pumpAndSettle();
  }
}

/// 1枚目の場面。世界大会の決勝、PK 3-4 で自分が5番目。
///
/// **3-4 の5番目は、外すとその場で負けが決まる**（上の言葉のとおり）。
/// 決勝までの勝ち上がりとPKの途中経過は、撮るために置いている。
Future<CareerController> fifthKick() async {
  for (var seed = 1; seed < 400; seed++) {
    final c = await summerForJapan(seed);
    cup_test.toFinal(c);
    c.startWorldCupMatch();
    final match = c.currentMatch!;
    while (match.shootout == null && !match.isFinished) {
      if (match.atHalfTime) {
        c.callHalfTime(HalfTime.lead);
      } else {
        match.choose(match.pickFor(SimStyle.balanced));
      }
    }
    if (match.shootout == null || match.rating < 6.8) continue;
    for (var k = 0; k < 400; k++) {
      final pens = Shootout(keeper: false, skill: 78, random: Random(k))
        ..begin(5);
      if (pens.myMoment && pens.scoredFor == 3 && pens.scoredAgainst == 4) {
        match.shootout = pens;
        return c;
      }
    }
  }
  fail('決勝のPK戦に辿り着けなかった');
}

/// 2030年の季末。日本語の絵では日本代表にする。
Future<CareerController> summerForJapan(int seed) async {
  final c = await cup_test.summerOf2030(seed);
  if (_lang != 'en') {
    c.state!
      ..nationalTeamId = 'yamato'
      ..player = c.state!.player.copyWith(
        nationality: const Nationality(primary: 'yamato'),
      );
  }
  return c;
}

/// 世界大会の、勝ち抜き戦の前の晩。
Future<CareerController> eveOfKnockout() async {
  for (var seed = 1; seed < 60; seed++) {
    final c = await summerForJapan(seed);
    c.openWorldCup();
    while (c.worldCup != null && c.worldCup!.phase != WorldCupPhase.eve) {
      if (c.worldCup!.phase == WorldCupPhase.play) {
        c.startWorldCupMatch();
        await c.simulateMatch();
      } else {
        await c.advanceWorldCup();
      }
    }
    if (c.worldCup != null) return c;
  }
  fail('1次リーグを抜けられなかった');
}

/// 3枚目の2つの人生。数字は、測った20年（`balance_sim`）の幅の中に置く。
Legend _life({required bool other}) => Legend(
  name: tr('新堂 陽', 'Haru Shindo'),
  positionLabel: Position.st.name,
  clubId: other ? 'albion-t1-c3' : 'yamato-t1-c4',
  retiredYear: 2045,
  retiredAge: other ? 36 : 37,
  seasons: other ? 18 : 19,
  appearances: other ? 511 : 582,
  goals: other ? 243 : 268,
  assists: 120,
  averageRating: 7.2,
  caps: other ? 61 : 12,
  internationalGoals: other ? 24 : 3,
  peakOverall: other ? 86 : 81,
  potential: 88,
  spells: const [],
  awards: const [],
  traits: const [],
  leagueTitles: other ? 4 : 1,
  cupTitles: other ? 2 : 1,
  continentalTitles: other ? 1 : 0,
  worldCupBest: other ? WorldCupStage.semi : WorldCupStage.none,
  bestTier: 1,
  look: const PlayerLook(),
  squadNumber: 10,
  secondCareer: other ? SecondCareer.pundit : SecondCareer.coach,
  tampered: false,
  recordedAt: 0,
  whatIf: other
      ? const Crossroad(
          kind: CrossroadKind.stay,
          year: 2031,
          age: 23,
          chosen: 'yamato-t1-c4',
          other: 'albion-t1-c3',
          weight: 20,
        )
      : null,
);

/// 2枚目。一生を場面の絵4つで並べる（絵はアプリの中のもの）。
class _LifeStrip extends StatelessWidget {
  const _LifeStrip({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    const paper = Color(0xFFF7F5EC);
    return Padding(
      padding: EdgeInsets.fromLTRB(width * .04, 0, width * .04, width * .06),
      child: Column(
        children: [
          for (final (art, age, text) in [
            ('assets/art/scene/night.webp', 17, tr('ユースを落とされた', 'Released by the academy')),
            ('assets/art/moment/callup.webp', 23, tr('世界大会のメンバーに', 'Named in the national squad')),
            ('assets/art/play/penalty.webp', 28, tr('決勝、最後のPK', 'The final, the last kick')),
            ('assets/art/scene/supporters.webp', 36, tr('街が名前を歌った', 'The town sang your name')),
          ])
            Expanded(
              child: Container(
                margin: EdgeInsets.only(top: width * .025),
                color: paper,
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Image.asset(
                        art,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        color: brandSeed,
                        colorBlendMode: BlendMode.srcIn,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width * .03,
                        vertical: width * .015,
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: tr('$age歳　', '$age   '),
                              style: const TextStyle(color: Color(0xFFB5432A)),
                            ),
                            TextSpan(text: text),
                          ],
                        ),
                        style: TextStyle(
                          fontFamily: 'NotoSansJP',
                          fontSize: width * .045,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF26251F),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 1台ぶんを撮る。
///
/// **影の描き方をここで戻している。** テストの既定（`debugDisableShadows`）
/// では影が「ぼかさない真っ黒」になり、右下のボタンが黒い輪で囲まれたように
/// 写る。焦点の輪だと思って焦点のほうをいじっていたが、原因は影だった。
/// 枠組みはテスト本体を抜けた時点で「描画の設定を戻したか」を検査するので、
/// 後片付け（`addTearDown`）では間に合わない。
Future<void> capture(WidgetTester tester, Device device) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = device.ratio;
  tester.view.physicalSize = device.logical * device.ratio;
  final wide = device.logical.width > 600;

  Future<void> shot(String name, Widget screen, ThemeData theme) async {
    await pump(tester, device, screen, theme, captions[name]!);
    await dump(tester, device, name);
  }

  // 1枚目。決勝のPK戦。絵の下は、アプリの画面そのまま。
  final last = await fifthKick();
  final nation = last.currentMatch!.club;
  await shot(
    '01-final',
    Column(
      children: [
        InkArt(
          asset: 'assets/art/play/penalty.webp',
          club: nation,
          // 英語は一文が2行になるので、絵を低くして3つの札を収める。
          aspectRatio: wide ? 2.0 : (_lang == 'en' ? 2.15 : 16 / 9),
          alignment: Alignment.topCenter,
        ),
        Expanded(child: MatchScreen(controller: last)),
      ],
    ),
    themeFor(nation),
  );

  await shot('02-life', _LifeStrip(width: wide ? 688 : 402), bandTheme);

  await shot(
    '03-two-lives',
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        children: [
          Expanded(
            child: FittedBox(
              child: TwoLivesCard(
                first: _life(other: false),
                second: _life(other: true),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr('引退しても、もう一度選べる', 'Even after you retire, choose again'),
            style: TextStyle(
              fontFamily: 'NotoSansJP',
              fontSize: wide ? 34 : 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFF7F5EC),
            ),
          ),
          SizedBox(height: wide ? 12 : 40),
        ],
      ),
    ),
    bandTheme,
  );

  // 4枚目。落とされた側と、残った側の8年。
  final story = CareerController(
    repository: _Repo(),
    hallRepository: _Hall(),
    careerEngine: CareerEngine(random: Random(4)),
    matchEngine: MatchEngine(random: Random(4)),
    random: Random(4),
  );
  await story.startCareer(
    name: tr('新堂 陽', 'Haru Shindo'),
    position: Position.st,
    age: 18,
    agent: Agent.pool.first,
    origin: Origin.released,
  );
  for (var season = 0; season < 8; season++) {
    await finishSeason(story);
    if (!await nextSeason(story)) fail('移籍の話が来ない');
  }
  await pump(
    tester,
    device,
    HubScreen(controller: story..state!.injury = null),
    themeFor(story.state!.club),
    captions['04-rival']!,
  );
  await openTab(tester, tr('記録', 'Record'), tr('これまで', 'So far'));
  await tester.dragUntilVisible(
    find.byType(RivalryCard),
    find.byType(ListView).first,
    const Offset(0, -200),
  );
  await tester.pumpAndSettle();
  await dump(tester, device, '04-rival');

  final eve = await eveOfKnockout();
  await shot(
    '05-world-cup',
    WorldCupScreen(controller: eve),
    themeFor(National.homeFor(eve.state!.nationalTeam)),
  );

  // 6枚目。始まりの物語を選ぶところ。
  final fresh = CareerController(
    repository: _Repo(),
    careerEngine: CareerEngine(random: Random(3)),
    matchEngine: MatchEngine(random: Random(3)),
    random: Random(3),
  );
  await pump(
    tester,
    device,
    CreatePlayerScreen(controller: fresh),
    bandTheme,
    captions['06-origin']!,
  );
  await tester.enterText(
    find.byType(TextField).first,
    tr('新堂 陽', 'Haru Shindo'),
  );
  await tester.pumpAndSettle();
  final origins = find.text(tr('始まりの物語', 'How it begins'));
  await tester.scrollUntilVisible(
    origins,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(origins);
  await tester.pumpAndSettle();
  // 決め終えた画面で撮る。名前と代理人が空だと、下に赤い字が残る。
  final agent = find.textContaining(tr('手数料 ', 'Fee ')).first;
  await tester.scrollUntilVisible(
    agent,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(agent);
  await tester.pumpAndSettle();
  final released = find.text(Origin.released.label);
  await tester.scrollUntilVisible(
    released,
    -200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(released);
  await tester.pumpAndSettle();
  await tester.tap(released);
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(tester.element(origins), alignment: 0.03);
  await tester.pumpAndSettle();
  await dump(tester, device, '06-origin');

  // 7・8枚目。4季目の、中身の入った選手。
  final controller = await newCareer();
  for (var season = 0; season < captureSeason; season++) {
    await finishSeason(controller);
    if (!await nextSeason(controller)) fail('移籍の話が来ない');
  }
  for (var i = 0; i < 12; i++) {
    if (controller.pendingEvent != null) {
      await controller.resolveEvent(controller.pendingEvent!.choices.first);
    }
    await controller.simulateMatch();
  }
  await startPlayableMatch(controller);
  final theme = themeFor(controller.state!.club);
  await shot('07-match', MatchScreen(controller: controller), theme);
  await controller.simulateMatch();

  await pump(
    tester,
    device,
    HubScreen(controller: controller),
    theme,
    captions['08-player']!,
  );
  await openTab(tester, tr('選手', 'Player'), tr('能力', 'Attributes'));
  await dump(tester, device, '08-player');

  // **撮り漏らしは、絵を見るまで分からない。**
  final missing = captions.keys
      .where((name) => !written.contains('${device.dir}/$name'))
      .toList();
  if (missing.isNotEmpty) {
    fail('撮れていない画面: ${missing.join(", ")}');
  }
}

void main() {
  setUpAll(() async {
    if (_lang == 'en') Language.setForTest(Lang.en);
    await loadFonts();
    // **触った札の焦点の輪が、右下のボタンに黒枠で写っていた。**
    // 指で触る扱いにしておくと、焦点の輪そのものが出ない。
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTouch;
  });

  for (final device in devices) {
    testWidgets('ストア用のスクリーンショットを書き出す (${device.dir})', (
      tester,
    ) async {
      debugDisableShadows = false;
      try {
        await capture(tester, device);
      } finally {
        debugDisableShadows = true;
      }
    });
  }
}
