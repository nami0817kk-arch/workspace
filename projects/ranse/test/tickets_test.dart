import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:ranse/app/app.dart';
import 'package:ranse/app/controller.dart';
import 'package:ranse/engine/birth.dart';
import 'package:ranse/engine/data.dart';
import 'package:ranse/engine/ending.dart';
import 'package:ranse/engine/game.dart';
import 'package:ranse/engine/life_record.dart';
import 'package:ranse/engine/rng.dart';
import 'package:ranse/monetization/monetization.dart';
import 'package:ranse/monetization/products.dart';
import 'package:ranse/monetization/purchase_service.dart';
import 'package:ranse/monetization/tickets.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'monetization_test.dart' show FakeAds;

/// 偽のストア。本物と同じく、買う呼び出しが戻った**あとで**結果が届く。購入処理（StorePurchaseService）は本物を通す。
class FakeIap implements InAppPurchase {
  final _out = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String?>[];
  final bought = <String>[];

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _out.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          for (final id in ids)
            ProductDetails(
              id: id,
              title: id,
              description: '',
              price: id == Product.ticket3.id ? '¥800' : '¥300',
              rawPrice: 300,
              currencyCode: 'JPY',
            ),
        ],
        notFoundIDs: const [],
      );
  @override
  Future<bool> buyConsumable({
    required PurchaseParam purchaseParam,
    bool autoConsume = true,
  }) async {
    bought.add(purchaseParam.productDetails.id);
    return true;
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    bought.add(purchaseParam.productDetails.id);
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.purchaseID);

  /// 結果を届け、受け取りの処理が済むまで待つ。
  Future<void> send(
    Product p,
    String? id, {
    PurchaseStatus status = PurchaseStatus.purchased,
    bool revoked = false,
  }) async {
    _out.add([
      PurchaseDetails(
        productID: p.id,
        purchaseID: id,
        status: status,
        transactionDate: '0',
        verificationData: PurchaseVerificationData(
          localVerificationData: jsonEncode({if (revoked) 'revocationDate': 1}),
          serverVerificationData: '',
          source: 'app_store',
        ),
      )..pendingCompletePurchase = status != PurchaseStatus.pending,
    ]);
    await settle();
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// 札の鍵の書き込みだけを失敗させられる保存先。
class FlakyPrefs extends InMemorySharedPreferencesStore {
  FlakyPrefs() : super.empty();
  bool broken = false;
  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (broken && key.contains('birthFuda')) return false;
    return super.setValue(valueType, key, value);
  }
}

/// アプリを開く（[iap] を渡し直せば、同じ端末で開き直したことになる）。
Future<Monetization> open(FakeIap iap) async {
  final m = Monetization(
    await SharedPreferences.getInstance(),
    ads: FakeAds(),
    store: StorePurchaseService(iap: iap, removeAdsTransactions: () async => []),
    foreground: () => true,
  );
  await m.start();
  return m;
}

const _key = 'ranse.birthFuda.v1';

/// ディスクに残っている枚数（開き直して読む）。
Future<int> onDisk() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return Tickets(p, key: _key).count;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('買う', () {
    test('買った枚数だけ増え、保存してから完了を返す。広告には効かない', () async {
      final iap = FakeIap();
      final m = await open(iap);
      final f = m.store.buy(Product.ticket3);
      await settle();
      expect(iap.bought, [Product.ticket3.id]);
      expect(m.tickets.count, 0, reason: '結果が届く前に増えている');
      await iap.send(Product.ticket3, 'a');
      expect(await f, PurchaseOutcome.purchased);
      expect(m.tickets.count, 3);
      expect(await onDisk(), 3);
      expect(iap.completed, ['a']);
      expect(m.adFree, isFalse);

      final g = m.store.buy(Product.ticket1);
      await settle();
      await iap.send(Product.ticket1, 'b');
      expect(await g, PurchaseOutcome.purchased);
      expect(m.tickets.count, 4);
    });

    test('2度押しでも1回しか買いに行かない', () async {
      final iap = FakeIap();
      final m = await open(iap);
      final a = m.store.buy(Product.ticket1);
      final b = m.store.buy(Product.ticket1);
      expect(await m.store.buy(Product.ticket3), PurchaseOutcome.unavailable);
      await settle();
      await iap.send(Product.ticket1, 'a');
      expect(await a, PurchaseOutcome.purchased);
      expect(await b, PurchaseOutcome.purchased);
      expect(iap.bought.length, 1);
      expect(m.tickets.count, 1);
    });

    test('同じ取引が何度届いても（開き直しても）一度だけ数え、待っている買い物の結果にもしない', () async {
      final iap = FakeIap();
      final m = await open(iap);
      await iap.send(Product.ticket1, 'a');
      await iap.send(Product.ticket1, 'a');
      expect(m.tickets.count, 1);
      m.store.dispose();

      final iap2 = FakeIap();
      final m2 = await open(iap2);
      final f = m2.store.buy(Product.ticket1);
      var done = false;
      unawaited(f.then((_) => done = true));
      await settle();
      await iap2.send(Product.ticket1, 'a');
      expect(done, isFalse);
      expect(m2.tickets.count, 1);
      expect(iap2.completed, ['a']);
      await iap2.send(Product.ticket1, 'b');
      expect(await f, PurchaseOutcome.purchased);
      expect(m2.tickets.count, 2);
    });

    test('承認待ちでは増えず、あとで承認されたら誰も待っていなくても増える', () async {
      final iap = FakeIap();
      final m = await open(iap);
      final f = m.store.buy(Product.ticket1);
      await settle();
      await iap.send(Product.ticket1, null, status: PurchaseStatus.pending);
      expect(await f, PurchaseOutcome.pending);
      expect(m.tickets.count, 0);
      expect(iap.completed, isEmpty);
      await iap.send(Product.ticket1, 'a');
      expect(m.tickets.count, 1);
    });

    test('取りやめ・失敗では増えない', () async {
      final iap = FakeIap();
      final m = await open(iap);
      for (final (s, o) in [
        (PurchaseStatus.canceled, PurchaseOutcome.canceled),
        (PurchaseStatus.error, PurchaseOutcome.failed),
      ]) {
        final f = m.store.buy(Product.ticket1);
        await settle();
        await iap.send(Product.ticket1, 'x', status: s);
        expect(await f, o);
      }
      expect(m.tickets.count, 0);
    });

    test('保存できなければ完了を返さず、次に開いたときに届き直して増える', () async {
      final disk = FlakyPrefs();
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = disk;
      final iap = FakeIap();
      final m = await open(iap);
      disk.broken = true;
      final f = m.store.buy(Product.ticket3);
      await settle();
      await iap.send(Product.ticket3, 'a');
      expect(await f, PurchaseOutcome.notSaved);
      expect(m.tickets.count, 0);
      expect(iap.completed, isEmpty);

      disk.broken = false;
      SharedPreferences.resetStatic();
      final iap2 = FakeIap();
      final m2 = await open(iap2);
      expect(m2.tickets.count, 0);
      await iap2.send(Product.ticket3, 'a');
      expect(m2.tickets.count, 3);
      expect(iap2.completed, ['a']);
      SharedPreferences.resetStatic();
    });

    test('返金は残りから引けるだけ引き、二度引かず、返金済みの取引は届き直しても増えない', () async {
      final iap = FakeIap();
      final m = await open(iap);
      await iap.send(Product.ticket3, 'a');
      await iap.send(Product.ticket1, 'b');
      await iap.send(Product.ticket3, 'a', revoked: true);
      expect(m.tickets.count, 1);
      await iap.send(Product.ticket3, 'a', revoked: true);
      expect(m.tickets.count, 1);
      await iap.send(Product.ticket3, 'a');
      expect(m.tickets.count, 1);
      // 受け取っていない取引の返金では引かない
      await iap.send(Product.ticket3, 'zzz', revoked: true);
      expect(m.tickets.count, 1);
      // 使い終わったぶんは0で止まる
      await m.tickets.use();
      await m.tickets.settle((_) async => true);
      await iap.send(Product.ticket1, 'b', revoked: true);
      expect(m.tickets.count, 0);
    });

    test('札の返金で「広告を消す」は消えず、広告を消しても札は増えない', () async {
      final iap = FakeIap();
      final m = await open(iap);
      await iap.send(Product.removeAds, 'ads');
      await iap.send(Product.ticket1, 'a');
      expect((m.adFree, m.tickets.count), (true, 1));
      await iap.send(Product.ticket1, 'a', revoked: true);
      expect((m.adFree, m.tickets.count), (true, 0));
    });
  });

  group('使う', () {
    Future<AppController> app(int n) async {
      SharedPreferences.setMockInitialValues({
        _key: jsonEncode({'n': n, 'g': <String>[]}),
      });
      return AppController(rng: Rng(3), money: await open(FakeIap()));
    }

    test('札が無ければ始まらない。選ぶ・引き直すだけでは減らない', () async {
      final c = await app(0);
      c.openChoose();
      expect(c.chosen, isNotNull);
      expect(await c.beginChosen(), isFalse);
      expect(c.screen, AppScreen.choose);

      final d = await app(1);
      d.openChoose();
      final cls = d.chosen!.cls;
      for (var i = 0; i < 5; i++) {
        d.rerollChosen();
        expect(d.chosen!.cls, cls);
      }
      expect(await onDisk(), 1);
    });

    test('始めた時に1枚だけ減り（2度押しても）、選んだとおりに始まる', () async {
      final c = await app(2);
      c.openChoose();
      c.choose(
        const BirthSpec(
          chosen: true,
          clsId: 'daimyo',
          region: '尾張',
          startYear: 1540,
          female: false,
          order: 1,
          traitIds: ['tenka_so', 'kensei'],
        ),
      );
      final b = c.chosen!;
      final r = await Future.wait([c.beginChosen(), c.beginChosen()]);
      expect(r, [true, false]);
      expect(c.fuda, 1);
      expect(await onDisk(), 1);
      expect(c.screen, AppScreen.play);
      final l = c.game.l;
      expect((l.name, l.cls.id, l.region, l.chosen), (b.name, 'daimyo', '尾張', true));
      expect(l.traits, ['tenka_so', 'kensei']);
      // 開き直しても、使った札は戻らない
      final m = await open(FakeIap());
      final again = AppController(rng: Rng(1), money: m);
      await m.tickets.settle((t) => again.store.hasFlag('fuda:$t'));
      expect(m.tickets.count, 1);
    });

    test('使ってから人生が保存される前に落ちたら、次に開いたときに1枚戻る', () async {
      final c = await app(1);
      expect(await c.money!.tickets.use(), isNotNull);
      expect(await onDisk(), 0);
      final m = await open(FakeIap());
      await m.tickets.settle((t) => c.store.hasFlag('fuda:$t'));
      expect(m.tickets.count, 1);
      expect(await onDisk(), 1);
    });

    test('人生は保存されたが片付ける前に落ちたときは、戻らない', () async {
      final c = await app(1);
      final token = (await c.money!.tickets.use())!;
      c.game.start(customBirth(Rng(1), const BirthSpec(chosen: true)), flag: 'fuda:$token');
      await c.store.save(c.game);
      final m = await open(FakeIap());
      await m.tickets.settle((t) => c.store.hasFlag('fuda:$t'));
      expect(m.tickets.count, 0);
    });
  });

  group('選んだ生まれ', () {
    test('決めたとおりになり、付かない特性・食い違う特性・四つめは付かない', () {
      Birth of(String cls, bool female, List<String> t, [int seed = 1]) => customBirth(
        Rng(seed),
        BirthSpec(chosen: true, clsId: cls, female: female, traitIds: t),
      );
      List<String> ids(Birth b) => [for (final t in b.traits) t.id];
      expect(ids(of('farmer', false, ['onna', 'power'])), ['power']);
      expect(ids(of('farmer', true, ['onna'])), ['onna']);
      expect(ids(of('daimyo', false, ['rakuin', 'lucky'])), ['lucky']);
      expect(ids(of('farmer', false, ['sickly', 'hardy', 'big', 'small'])), ['sickly', 'big']);
      expect(ids(of('farmer', false, ['imiko', 'kensei', 'kitsune', 'ryujin'])).length, 3);
      expect(ids(of('farmer', false, ['power', 'power'])), ['power']);
      for (final (a, b) in kTraitClash) {
        expect({for (final t in kTraits) t.id}, containsAll([a, b]));
      }
      // 選ばなければ特性なし。籤の特性やその能力の上げ下げは混ざらない
      for (var s = 0; s < 200; s++) {
        final b = customBirth(Rng(s), const BirthSpec(chosen: true));
        expect(b.traits, isEmpty);
        expect(b.rarity, kChosenRarity);
        final plain = of('farmer', false, const [], s), strong = of('farmer', false, const ['power'], s);
        expect(strong.stats.bu, (plain.stats.bu + 15).clamp(3, 99));
      }
    });

    test('十五の元服まで必ず育つ（いちばん弱い生まれで危うい手を選び続けても）', () {
      var spared = 0;
      for (var s = 0; s < 1500; s++) {
        final g = Game(rng: Rng(s));
        g.start(
          customBirth(
            Rng(s),
            BirthSpec(
              chosen: true,
              clsId: const ['beggar', 'farmer', 'ninja', 'daimyo'][s % 4],
              traitIds: const ['sickly'],
            ),
          ),
        );
        final pick = Rng(s + 7);
        while (g.isChild) {
          expect(g.finished, isFalse, reason: '種$s: ${g.l.dead}');
          g.choose(pick.range(0, g.prompt!.choices.length - 1));
        }
        expect(g.l.hp, greaterThan(0));
        final text = g.l.log.map((e) => e.txt).join('\n');
        if (text.contains('命を取り留めた') || text.contains('見つけられた')) spared++;
        expect(text, isNot(contains(RegExp('幼くして世を去った|熱病で世を去った'))));
        expect(text, isNot(contains('息絶えた')));
      }
      expect(spared, greaterThan(20), reason: '命拾いの文が出ていない');
    });

    test('元服のあとは籤の人生と同じく亡くなる', () {
      final g = Game(rng: Rng(5));
      g.start(customBirth(Rng(5), const BirthSpec(chosen: true)));
      while (g.isChild) {
        g.choose(0);
      }
      g.die('ためし');
      expect(g.l.dead, 'ためし');
    });

    test('籤の人生は、今までどおり幼くして亡くなることがある', () {
      var died = 0;
      for (var s = 0; s < 1000; s++) {
        final g = Game(rng: Rng(s));
        final b = rollBirth(g.rng);
        expect(b.rarity, greaterThanOrEqualTo(1));
        g.start(b);
        if (g.l.dead != null) died++;
      }
      expect(died / 1000, inInclusiveRange(.1, .3));
    });

    test('珍しさの数字を出さず「自ら選んだ生まれ」と出す（共有の文・これまでの人生の記録）', () {
      final g = Game(rng: Rng(2));
      g.start(customBirth(Rng(2), const BirthSpec(chosen: true, clsId: 'farmer')));
      while (g.isChild) {
        g.choose(0);
      }
      g.die('ためし');
      final e = buildEnding(g);
      expect(shareText(g, e), contains(kChosenText));
      expect(shareText(g, e), isNot(contains('分の1')));
      final r = LifeRecord.fromJson(
        jsonDecode(jsonEncode(LifeRecord.of(g, e).toJson())) as Map<String, dynamic>,
      );
      expect(r.rarity, kChosenRarity);
    });
  });

  testWidgets('タイトルから生まれを選び、札が無ければ値段が出て、買うと始められる', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1179, 2556);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'ranse.guide_seen.v1': true});
    final iap = FakeIap();
    late Monetization m;
    await tester.runAsync(() async => m = await open(iap));
    final c = AppController(rng: Rng(4), money: m);
    await tester.pumpWidget(RanseApp(controller: c));
    await tester.pumpAndSettle();

    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.text('生まれを選ぶ（札）'));
    expect(find.text('札　0枚'), findsOneWidget);
    expect(find.text('生まれ選びの札'), findsNothing, reason: '勧める画面を勝手に出さない');

    final begin = find.text('この生まれで始める', skipOffstage: false);
    await tester.scrollUntilVisible(begin, 300, scrollable: find.byType(Scrollable).first);
    await tap(begin);
    expect(find.text('￥300'), findsOneWidget);
    expect(find.text('￥800'), findsOneWidget);
    await tester.tap(find.text('￥800'));
    await tester.pump();
    await tester.runAsync(() => iap.send(Product.ticket3, 'a'));
    await tester.pumpAndSettle();
    expect(find.text('札　3枚'), findsOneWidget);
    expect(c.screen, AppScreen.choose);

    await tap(begin);
    await tester.tap(find.text('始める'));
    await tester.runAsync(settle);
    await tester.pumpAndSettle();
    expect(c.screen, AppScreen.play);
    expect(c.fuda, 2);
    expect(c.game.l.chosen, isTrue);
  });
}
