/// 天才チケット（消耗型。2026-12-27）。購入の処理は本物の
/// [StorePurchaseService] を通し、**結果が後から届く**偽のストアにつなぐ
/// （docs/app-pitfalls.md 1・7番）。
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:soccer_career/game/career_engine.dart';
import 'package:soccer_career/game/formulas.dart';
import 'package:soccer_career/game/match_engine.dart';
import 'package:soccer_career/l10n/lang.dart';
import 'package:soccer_career/models/agent.dart';
import 'package:soccer_career/models/attributes.dart';
import 'package:soccer_career/models/career.dart';
import 'package:soccer_career/models/crossroad.dart';
import 'package:soccer_career/models/traits.dart';
import 'package:soccer_career/monetize/ad_service.dart';
import 'package:soccer_career/monetize/monetization.dart';
import 'package:soccer_career/monetize/purchase_service.dart';
import 'package:soccer_career/monetize/tickets.dart';
import 'package:soccer_career/state/career_controller.dart';
import 'package:soccer_career/ui/screens/create_player_screen.dart';
import 'package:soccer_career/ui/screens/retired_screen.dart';

const one = Product.ticket1;
const three = Product.ticket3;
const _key = 'monetize.geniusTicket';
const _career = 'career_v1';
const picks = [Trait.genius, Trait.eagleEye, Trait.clutch];

/// 偽のストア。買うのを頼むとすぐ戻り、結果は [send] で好きなときに流す。
class FakeStoreKit implements InAppPurchase {
  final _stream = StreamController<List<PurchaseDetails>>.broadcast();
  final buyCalls = <String>[];
  final completed = <String?>[];
  bool offline = false;
  Object? buyThrows;
  bool starts = true;

  /// 商品を聞かれてから答えるまでに起きること。
  Future<void> Function()? onQuery;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _stream.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    await onQuery?.call();
    return ProductDetailsResponse(
      productDetails: [
        if (!offline)
          for (final id in ids)
            ProductDetails(
              id: id,
              title: id,
              description: '',
              price: id == one.id ? '¥300' : '¥800',
              rawPrice: 1,
              currencyCode: 'JPY',
            ),
      ],
      notFoundIDs: const [],
    );
  }

  @override
  Future<bool> buyConsumable({
    required PurchaseParam purchaseParam,
    bool autoConsume = true,
  }) async {
    buyCalls.add(purchaseParam.productDetails.id);
    if (buyThrows case final e?) throw e;
    return starts;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {}

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.purchaseID);

  PurchaseDetails tx(
    Product product,
    String? id, {
    PurchaseStatus status = PurchaseStatus.purchased,
    bool revoked = false,
  }) => PurchaseDetails(
    purchaseID: id,
    productID: product.id,
    verificationData: PurchaseVerificationData(
      localVerificationData: jsonEncode({if (revoked) 'revocationDate': 1}),
      serverVerificationData: '',
      source: 'app_store',
    ),
    transactionDate: '0',
    status: status,
  )..pendingCompletePurchase = status != PurchaseStatus.pending;

  Future<void> send(
    Product product,
    String? id, {
    PurchaseStatus status = PurchaseStatus.purchased,
    bool revoked = false,
  }) async {
    _stream.add([tx(product, id, status: status, revoked: revoked)]);
    await settle();
  }

  void sendAll(List<PurchaseDetails> all) => _stream.add(all);
  void fail() => _stream.addError(StateError('store'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 指定した鍵の書き込みだけを失敗させられる保存先。
class FlakyPrefs extends InMemorySharedPreferencesStore {
  FlakyPrefs() : super.empty();
  final broken = <String>{};
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      broken.any(key.contains) ? false : super.setValue(valueType, key, value);
}

FlakyPrefs flaky() {
  final disk = FlakyPrefs();
  SharedPreferences.resetStatic();
  SharedPreferencesStorePlatform.instance = disk;
  addTearDown(SharedPreferences.resetStatic);
  return disk;
}

/// 通知の処理（非同期）が流れ終わるのを待つ。
Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// アプリを開く（同じ端末で開き直すのも同じ）。端末に書いたものだけが残る。
Future<(CareerController, Monetization)> open(FakeStoreKit kit) async {
  final c = CareerController(
    careerEngine: CareerEngine(random: Random(5)),
    matchEngine: MatchEngine(random: Random(5)),
    random: Random(5),
  );
  final m = Monetization(
    ads: NoAdService(),
    purchases: StorePurchaseService(
      iap: kit,
      restoreGrace: const Duration(milliseconds: 20),
    ),
    ticketSaved: c.holdsTicket,
  );
  await Future.wait([c.init(), m.initialize()]);
  return (c, m);
}

/// 端末に残っている枚数（読み直す）。
Future<int> onDisk() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return Tickets(p, key: _key).count;
}

/// n 枚持った端末。
void have(int n) => SharedPreferences.setMockInitialValues({
  _key: jsonEncode({'n': n, 'g': <String>[]}),
});

Future<bool> begin(
  CareerController c,
  Monetization m, {
  String name = 'ハルト',
  int talent = 95,
  Position position = Position.cm,
  int age = 18,
  List<Trait> traits = picks,
}) => c.startCareer(
  name: name,
  position: position,
  age: age,
  agent: Agent.pool.first,
  traits: traits,
  talent: talent,
  tickets: m.tickets,
);

Future<void> season(CareerController c) async {
  while (!c.state!.seasonFinished) {
    await c.simulateMatch();
  }
  await c.finishSeason();
}

/// 分かれ道を1つ持って引退した、ふつうの選手。
Future<void> retireOld(CareerController c) async {
  await c.startCareer(
    name: '先代',
    position: Position.st,
    age: 18,
    agent: Agent.pool.first,
  );
  await season(c);
  c.crossroads = const Crossroads().add(
    Crossroad(
      kind: CrossroadKind.rival,
      year: c.state!.year,
      age: 18,
      chosen: 'far',
      other: 'near',
      weight: 20,
    ),
    () => Crossroad.pack(c.state!.toJson()),
  );
  await c.retire();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('買う', () {
    test('結果が届いてから増え、保存してから完了を返す', () async {
      final kit = FakeStoreKit();
      final (_, m) = await open(kit);
      final f = m.buy(three);
      await settle();
      expect(kit.buyCalls, [three.id]);
      expect(m.tickets!.count, 0, reason: '結果が届く前に増えている');
      await kit.send(three, 'a');
      expect(await f, PurchaseOutcome.purchased);
      expect((m.tickets!.count, await onDisk()), (3, 3));
      expect(kit.completed, ['a']);
      expect(m.noAds, isFalse);
      final g = m.buy(one);
      await settle();
      await kit.send(one, 'b');
      expect(await g, PurchaseOutcome.purchased);
      expect(m.tickets!.count, 4);
    });

    test('2度押しでも1回しか買いに行かず、1度だけ増える', () async {
      final kit = FakeStoreKit();
      final (_, m) = await open(kit);
      final both = [m.buy(one), m.buy(one)];
      await settle();
      await kit.send(one, 'a');
      expect(await Future.wait(both), [
        PurchaseOutcome.purchased,
        PurchaseOutcome.purchased,
      ]);
      expect(kit.buyCalls, [one.id]);
      expect(m.tickets!.count, 1);
    });

    test('同じ取引は何度届いても（開き直しても）1度だけ。待っている買い物の結果にもしない', () async {
      final kit = FakeStoreKit();
      final (_, m) = await open(kit);
      // 1回の通知に2つ入っていても、続けて届いても同じ。
      kit.sendAll([kit.tx(one, 'a'), kit.tx(one, 'a')]);
      await kit.send(one, 'a');
      expect((m.tickets!.count, await onDisk()), (1, 1));

      final kit2 = FakeStoreKit();
      final (_, m2) = await open(kit2);
      var finished = false;
      final f = m2.buy(one)..then((_) => finished = true).ignore();
      await settle();
      await kit2.send(one, 'a');
      expect((finished, m2.tickets!.count), (false, 1));
      expect(kit2.completed, ['a']);
      await kit2.send(one, 'b');
      expect(await f, PurchaseOutcome.purchased);
      expect(m2.tickets!.count, 2);
    });

    test('承認待ちでは増えず、後で承認されたら待つ人がいなくても増える', () async {
      final kit = FakeStoreKit();
      final (_, m) = await open(kit);
      final f = m.buy(one);
      await settle();
      await kit.send(one, null, status: PurchaseStatus.pending);
      expect(await f, PurchaseOutcome.pending);
      expect(m.tickets!.count, 0);
      expect(kit.completed, isEmpty);
      await kit.send(one, 'a');
      expect(m.tickets!.count, 1);
    });

    test('取りやめ・失敗・つながらないときは増えず、待ちも残らない', () async {
      final kit = FakeStoreKit();
      final (_, m) = await open(kit);
      Future<PurchaseOutcome> buy([FutureOr<void> Function()? then]) async {
        final f = m.buy(one);
        await settle();
        await then?.call();
        return f.timeout(const Duration(seconds: 1));
      }

      expect(
        await buy(() => kit.send(one, 'x', status: PurchaseStatus.canceled)),
        PurchaseOutcome.canceled,
      );
      expect(
        await buy(() => kit.send(one, 'x', status: PurchaseStatus.error)),
        PurchaseOutcome.failed,
      );
      expect(await buy(kit.fail), PurchaseOutcome.failed);
      kit.starts = false;
      expect(await buy(), PurchaseOutcome.failed);
      kit.starts = true;
      kit.buyThrows = Exception('PlatformException(userCancelled)');
      expect(await buy(), PurchaseOutcome.canceled);
      kit.buyThrows = Exception('net');
      expect(await buy(), PurchaseOutcome.failed);
      kit.buyThrows = null;
      expect((m.tickets!.count, await onDisk()), (0, 0));
      // そのあとも、ふつうに買える。
      expect(await buy(() => kit.send(one, 'a')), PurchaseOutcome.purchased);
      expect(m.tickets!.count, 1);
    });

    test('圏外で開いても、つながってから値段を取り直せる', () async {
      final kit = FakeStoreKit()..offline = true;
      final (_, m) = await open(kit);
      expect(await m.buy(one), PurchaseOutcome.unavailable);
      expect(m.prices, isEmpty);
      kit.offline = false;
      await m.refreshPrices();
      // 同梱フォントに無い半角の円記号は、全角にして出す。
      expect(m.prices[one], '￥300');
    });

    test('商品を取りに行っている間に届いた購入も、買えたと返す', () async {
      final kit = FakeStoreKit()..offline = true;
      final (_, m) = await open(kit);
      kit.offline = false;
      kit.onQuery = () => kit.send(one, 'a');
      expect(await m.buy(one), PurchaseOutcome.purchased);
      expect(kit.buyCalls, isEmpty, reason: '届いているのに、もう1枚買いに行った');
      expect(m.tickets!.count, 1);
    });

    test('保存できなければ完了を返さず、次に開いたときに届き直して増える', () async {
      final disk = flaky();
      final kit = FakeStoreKit();
      final (_, m) = await open(kit);
      disk.broken.add(_key);
      final f = m.buy(three);
      await settle();
      // 同じ取引が続けて届いても、保存できるまで完了を返さない。
      kit.sendAll([kit.tx(three, 'a')]);
      await kit.send(three, 'a');
      expect(await f, PurchaseOutcome.notSaved);
      expect(m.tickets!.count, 0);
      expect(kit.completed, isEmpty);

      disk.broken.clear();
      SharedPreferences.resetStatic();
      final kit2 = FakeStoreKit();
      final (_, m2) = await open(kit2);
      expect(m2.tickets!.count, 0);
      await kit2.send(three, 'a');
      expect((m2.tickets!.count, await onDisk()), (3, 3));
      expect(kit2.completed, ['a']);
    });

    test('返金は残りから引けるだけ引き、二度引かず、届き直しても増えない', () async {
      final kit = FakeStoreKit();
      final (c, m) = await open(kit);
      await kit.send(three, 'a');
      await kit.send(one, 'b');
      for (var i = 0; i < 2; i++) {
        await kit.send(three, 'a', revoked: true);
        expect(m.tickets!.count, 1);
      }
      await kit.send(three, 'a');
      await kit.send(three, 'zzz', revoked: true); // 受け取っていない取引
      expect(m.tickets!.count, 1);
      expect(await begin(c, m), isTrue);
      await kit.send(one, 'b', revoked: true); // 使い終わったぶん
      expect((m.tickets!.count, await onDisk()), (0, 0));
      expect(c.state!.player.potential, 95, reason: '始めた選手は変わらない');
    });

    test('「広告を消す」と混ざらない（買う・返金・復元）', () async {
      final kit = FakeStoreKit();
      final (_, m) = await open(kit);
      await kit.send(Product.noAds, 'ads');
      expect((m.noAds, m.tickets!.count), (true, 0));
      await kit.send(one, 'a');
      await kit.send(one, 'a', revoked: true);
      expect((m.noAds, m.tickets!.count), (true, 0));
      // 復元を待っている間にチケットが届いても「復元できた」とは返さない。
      final r = m.restore();
      kit.sendAll([kit.tx(one, 'c')]);
      expect(await r, PurchaseOutcome.nothingToRestore);
      expect(m.tickets!.count, 1);
    });
  });

  group('使う', () {
    Future<(CareerController, Monetization)> app(int n) {
      have(n);
      return open(FakeStoreKit());
    }

    test('チケットが無ければ始まらない', () async {
      final (c, m) = await app(0);
      expect(await begin(c, m), isFalse);
      expect(c.state, isNull);
    });

    test('1枚だけ減り（2度押しても）、決めたとおりに生まれ、開き直しても同じ', () async {
      final (c, m) = await app(2);
      expect(await Future.wait([begin(c, m), begin(c, m)]), [true, false]);
      expect((m.tickets!.count, await onDisk()), (1, 1));
      void check(CareerState s) {
        expect((s.player.name, s.player.potential), ('ハルト', 95));
        expect(s.player.traits, picks);
      }

      check(c.state!);
      final (c2, m2) = await open(FakeStoreKit());
      check(c2.state!);
      expect(m2.tickets!.count, 1);
    });

    test('使った直後（選手を保存する前）に落ちたら、次に開いたときに1枚戻る', () async {
      final (_, m) = await app(1);
      expect(await m.tickets!.use(), isNotNull);
      expect(await onDisk(), 0);
      final (_, m2) = await open(FakeStoreKit());
      expect((m2.tickets!.count, await onDisk()), (1, 1));
    });

    test('選手を保存した直後（片付ける前）に落ちたら、戻らず、選手は残る', () async {
      final (c, m) = await app(1);
      expect(await begin(c, m), isTrue);
      final p = await SharedPreferences.getInstance();
      final j = jsonDecode(p.getString(_key)!) as Map;
      await p.setString(_key, jsonEncode({...j, 'u': c.state!.ticket}));
      final (c2, m2) = await open(FakeStoreKit());
      expect((m2.tickets!.count, await onDisk()), (0, 0));
      expect(c2.state!.player.name, 'ハルト');
    });

    test('保存できなければ減らず、引退した選手も分かれ道も残る。直ればもう一度始められる', () async {
      final disk = flaky();
      final kit = FakeStoreKit();
      final (c, m) = await open(kit);
      await retireOld(c);
      await kit.send(one, 'a');
      final before = jsonEncode(c.state!.toJson());
      for (final broken in [_career, _key]) {
        disk.broken
          ..clear()
          ..add(broken);
        expect(await begin(c, m), isFalse, reason: broken);
        expect(jsonEncode(c.state!.toJson()), before);
        expect(c.crossroads.roads.length, 1);
        expect((m.tickets!.count, await onDisk()), (1, 1));
        disk.broken.clear();
        SharedPreferences.resetStatic();
        final (again, _) = await open(FakeStoreKit());
        expect(again.state!.player.name, '先代');
      }
      expect(await begin(c, m), isTrue);
      expect(c.state!.player.name, 'ハルト');
      expect(c.crossroads.isEmpty, isTrue);
      expect((m.tickets!.count, await onDisk()), (0, 0));
    });

    test('育成中の選手がいる間は使えない。キャリアを消してもチケットは残る', () async {
      final (c, m) = await app(1);
      await c.startCareer(
        name: 'レン',
        position: Position.st,
        age: 18,
        agent: Agent.pool.first,
      );
      expect(await begin(c, m), isFalse);
      expect(c.state!.player.name, 'レン');
      await c.deleteCareer();
      expect((m.tickets!.count, await onDisk()), (1, 1));
    });
  });

  group('決めたとおりに生まれる', () {
    test('才能は殿堂や特性を足さない数字で、いちばん低くても始まりより上', () async {
      final engine = CareerEngine(random: Random(1));
      for (final position in Position.values) {
        for (var i = 0; i < 20; i++) {
          for (final talent in [Formulas.ticketTalentMin, 99]) {
            final p = engine
                .startCareer(
                  name: 'A',
                  position: position,
                  age: 21,
                  agent: Agent.pool.first,
                  traits: const [Trait.genius],
                  potentialBonus: 6,
                  talent: talent,
                )
                .player;
            expect(p.potential, talent);
            expect(p.overall, lessThan(talent));
          }
        }
      }
    });

    test('始まりの強さとクラブは、無料の選手と同じ', () {
      CareerState born(int? talent) =>
          CareerEngine(random: Random(9)).startCareer(
            name: 'A',
            position: Position.wg,
            age: 18,
            agent: Agent.pool.first,
            traits: picks,
            talent: talent,
          );
      final free = born(null), paid = born(99);
      expect(paid.player.attributes.toJson(), free.player.attributes.toJson());
      expect(paid.club.id, free.club.id);
      expect(paid.player.potential, 99);
    });

    test('一緒に持てない特性・4つめ・2つめの超越は足せない', () {
      expect(Trait.clutch.ticketBlock(const []), isNull);
      expect(
        Trait.lateBloomer.ticketBlock(const [Trait.genius]),
        contains(Trait.genius.label),
      );
      expect(Trait.cannon.ticketBlock(const [Trait.eagleEye]), isNotNull);
      expect(Trait.robust.ticketBlock(picks), contains('3つ'));
    });

    test('あの時の選択をやり直しても、才能と特性は残り、チケットは要らない', () async {
      have(1);
      final (c, m) = await open(FakeStoreKit());
      expect(await begin(c, m), isTrue);
      await season(c);
      final road = Crossroad(
        kind: CrossroadKind.rival,
        year: c.state!.year,
        age: 18,
        chosen: 'far',
        other: 'near',
        weight: 20,
      );
      final potential = c.state!.player.potential;
      c.crossroads = const Crossroads().add(
        road,
        () => Crossroad.pack(c.state!.toJson()),
      );
      await c.advanceSeason(accepted: c.renewalOffer ?? c.offers.first);
      await season(c);
      await c.retire();
      expect(await c.startWhatIf(c.crossroads.roads.first), isTrue);
      expect(c.state!.player.potential, potential);
      expect(c.state!.player.traits, containsAll(picks));
      expect(m.tickets!.count, 0);
      final (c2, m2) = await open(FakeStoreKit());
      expect(c2.state!.whatIf, isNotNull);
      expect(c2.state!.player.potential, potential);
      expect(m2.tickets!.count, 0);
    });

    test('印は季をまたいで残り、無い古いセーブも読める', () async {
      have(1);
      final (c, m) = await open(FakeStoreKit());
      await begin(c, m);
      final token = c.state!.ticket;
      expect(token, isNotNull);
      await season(c);
      await c.advanceSeason(accepted: c.renewalOffer ?? c.offers.first);
      expect(c.state!.ticket, token);
      final old = c.state!.toJson()..remove('ticket');
      expect(CareerState.fromJson(old).ticket, isNull);
    });
  });

  group('画面', () {
    Future<(CareerController, Monetization, FakeStoreKit)> show(
      WidgetTester t, {
      Size size = const Size(390, 5000),
      double textScale = 1,
      bool retired = false,
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final kit = FakeStoreKit();
      late CareerController c;
      late Monetization m;
      await t.runAsync(() async {
        (c, m) = await open(kit);
        if (retired) await retireOld(c);
      });
      await t.pumpWidget(
        MaterialApp(
          home: ListenableBuilder(
            listenable: c,
            builder: (_, _) => !c.hasCareer
                ? CreatePlayerScreen(controller: c, monetization: m)
                : c.state!.retired
                ? RetiredScreen(controller: c, monetization: m)
                : const Text('playing'),
          ),
        ),
      );
      await t.pumpAndSettle();
      return (c, m, kit);
    }

    Future<void> tap(WidgetTester t, Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    const start = Key('start-career');
    const entry = Key('ticket-entry');

    for (final retired in [false, true]) {
      testWidgets('無料で最後まで作れ、始めるときに初めて値段が出る（引退のあと: $retired）', (t) async {
        final (c, m, kit) = await show(t, retired: retired);
        await tap(t, find.byKey(entry));
        expect(find.text('チケット 0枚'), findsOneWidget);
        expect(find.byKey(Key('buy-${one.id}')), findsNothing);
        await t.enterText(find.byType(TextField), 'ソラ');
        await tap(t, find.text('CM'));
        await tap(t, find.byKey(const Key('ticket-add-trait')));
        await tap(t, find.byKey(Key('pick-${Trait.genius.name}')));
        await tap(t, find.byKey(const Key('ticket-add-trait')));
        // 天才とは一緒に持てない。押しても閉じない。
        await t.scrollUntilVisible(
          find.byKey(Key('pick-${Trait.lateBloomer.name}')),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        await tap(t, find.byKey(Key('pick-${Trait.lateBloomer.name}')));
        expect(find.textContaining('一緒に持てない'), findsWidgets);
        await t.tapAt(const Offset(10, 10));
        await t.pumpAndSettle();
        expect(find.text('特性  1/3'), findsOneWidget);
        await t.drag(
          find.byKey(const Key('ticket-talent')),
          const Offset(-400, 0),
        );
        await t.pumpAndSettle();
        final talent = Formulas.ticketTalentMin;
        expect(find.text('才能  $talent'), findsOneWidget);
        // 代理人を選ぶ。
        await tap(t, find.textContaining('交渉力').last);

        await tap(t, find.byKey(start));
        expect(find.text('3枚  ￥800'), findsOneWidget);
        await t.tap(find.byKey(Key('buy-${three.id}')));
        await t.pump();
        await t.runAsync(() => kit.send(three, 'a'));
        await t.pumpAndSettle();
        expect(find.text('チケット 3枚'), findsOneWidget);
        expect(find.text('playing'), findsNothing, reason: '買っただけで始まった');

        await tap(t, find.byKey(start));
        await tap(t, find.text('まだ選ぶ'));
        expect(m.tickets!.count, 3);
        await tap(t, find.byKey(start));
        if (retired) expect(find.textContaining('戻れなくなります'), findsOneWidget);
        await t.tap(find.byKey(const Key('ticket-confirm')));
        await t.pump();
        await t.runAsync(settle);
        await t.pumpAndSettle();
        expect(find.text('playing'), findsOneWidget);
        expect(find.byType(CreatePlayerScreen), findsNothing);
        final p = c.state!.player;
        expect((p.name, p.potential, p.position), ('ソラ', talent, Position.cm));
        expect(p.traits, [Trait.genius]);
        expect(m.tickets!.count, 2);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('買う画面: 取りやめは何も言わず、承認待ち・失敗は文で伝える', (t) async {
      final (_, m, kit) = await show(t);
      await tap(t, find.byKey(entry));
      await t.enterText(find.byType(TextField), 'ソラ');
      await tap(t, find.textContaining('交渉力').last);
      await tap(t, find.byKey(start));
      for (final (status, words) in [
        (PurchaseStatus.canceled, null),
        (PurchaseStatus.pending, '承認を待っています'),
        (PurchaseStatus.error, '購入できませんでした'),
      ]) {
        await tap(t, find.byKey(Key('buy-${one.id}')));
        await t.runAsync(() => kit.send(one, 'x', status: status));
        await t.pumpAndSettle();
        final message = find.byKey(const Key('ticket-message'));
        if (words == null) {
          expect(message, findsNothing);
        } else {
          expect(t.widget<Text>(message).data, contains(words));
        }
      }
      expect(m.tickets!.count, 0);
    });

    testWidgets('渡さなければ（課金の無い版）、入口は出ない', (t) async {
      final free = Monetization(ads: NoAdService(), purchases: NoPurchaseService());
      await t.runAsync(free.initialize);
      final c = CareerController();
      for (final m in [null, free]) {
        await t.pumpWidget(
          MaterialApp(home: CreatePlayerScreen(controller: c, monetization: m)),
        );
        await t.pumpAndSettle();
        expect(find.byKey(entry), findsNothing);
      }
    });

    for (final lang in Lang.values) {
      testWidgets('幅320・文字1.6倍でも溢れない（${lang.name}）', (t) async {
        Language.setForTest(lang);
        addTearDown(() => Language.setForTest(Lang.ja));
        await show(t, size: const Size(320, 6000), textScale: 1.6);
        await tap(t, find.byKey(entry));
        expect(t.takeException(), isNull, reason: '選手を作る画面');
        await tap(t, find.byKey(const Key('ticket-add-trait')));
        final list = find.byType(ListView).last;
        for (var i = 0; i < 8; i++) {
          await t.drag(list, const Offset(0, -900));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull, reason: '特性を選ぶ画面');
        if (lang == Lang.en) {
          final ja = RegExp(r'[ぁ-んァ-ヶ一-龠]');
          expect(
            t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? ''),
            everyElement(isNot(contains(ja))),
          );
        }
      });
    }
  });
}
