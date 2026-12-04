import 'dart:async';

import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/career.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/world.dart';
import 'package:boxing_boss/store/ad_service.dart';
import 'package:boxing_boss/store/monetization.dart';
import 'package:boxing_boss/store/purchase_service.dart';
import 'package:boxing_boss/store/tickets.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/store_ui.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 偽の広告。**閉じた結果は後から来る**（本物と同じく、show を頼んでも閉じられるまでは結果が無い）
class FakeAds implements AdService {
  bool ready = true;
  int initialized = 0, loads = 0, shows = 0, disposed = 0;
  Completer<bool>? showing;

  @override
  Future<void> initialize() async => initialized++;

  @override
  bool get isInterstitialReady => ready;

  @override
  void ensureLoaded() => loads++;

  @override
  Future<bool> showInterstitialAd() {
    shows++;
    ready = false; // 出したら手元は空になる
    return (showing = Completer<bool>()).future;
  }

  /// 広告が閉じられた（または表示に失敗した）
  void close(bool shown) => showing!.complete(shown);

  @override
  void dispose() => disposed++;
}

/// 偽のストアの基盤（取引はストリームで後から届く）
class FakeIap implements InAppPurchase {
  final ctl = StreamController<List<PurchaseDetails>>.broadcast(onListen: () {});
  int listens = 0;
  final completed = <String?>[];
  final boughtNonConsumable = <String>[];
  int restores = 0;

  /// 復元を頼まれたときに後から流すもの
  List<PurchaseDetails> onRestore = [];

  @override
  Stream<List<PurchaseDetails>> get purchaseStream {
    listens++;
    return ctl.stream;
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async => ProductDetailsResponse(productDetails: [
        for (final p in Product.values)
          ProductDetails(id: p.id, title: p.name, description: '', price: p == Product.removeAds ? '¥370' : '¥${p.tickets * 300}', rawPrice: 1, currencyCode: 'JPY'),
      ], notFoundIDs: []);

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    boughtNonConsumable.add(purchaseParam.productDetails.id);
    return true; // 結果はストリームで後から
  }

  @override
  Future<bool> buyConsumable({required PurchaseParam purchaseParam, bool autoConsume = true}) async => true;

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    restores++;
    final items = onRestore;
    // 戻ってから少し後に届く（StoreKit 2 と同じ）
    Timer(const Duration(milliseconds: 300), () {
      if (items.isNotEmpty) ctl.add(items);
    });
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async => completed.add(purchase.purchaseID);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PurchaseDetails removeAdsTx(String id, {PurchaseStatus status = PurchaseStatus.purchased, bool revoked = false}) => PurchaseDetails(
      purchaseID: id,
      productID: Product.removeAds.id,
      verificationData: PurchaseVerificationData(localVerificationData: revoked ? '{"revocationDate":1}' : '{}', serverVerificationData: '', source: 'app_store'),
      transactionDate: '0',
      status: status,
    )..pendingCompletePurchase = true;

/// 窓口と広告と課金をまとめて作る。[entitled] は端末の購入記録（null=記録なし）
class Rig {
  Rig(this.prefs, {List<String?>? transactions}) : tx = transactions ?? [] {
    store = StorePurchaseService(iap: iap, removeAdsTransactions: () async => tx);
    tickets = Tickets(purchases: store);
    m = Monetization(prefs, tickets: tickets, ads: ads)..clock = () => now;
  }
  final SharedPreferences prefs;
  final iap = FakeIap();
  final ads = FakeAds();
  List<String?> tx;
  late final StorePurchaseService store;
  late final Tickets tickets;
  late final Monetization m;
  DateTime now = DateTime(2026, 12, 4, 12);
}

Future<Rig> rig({Map<String, Object> prefs = const {}, List<String?>? transactions}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final r = Rig(await SharedPreferences.getInstance(), transactions: transactions);
  await r.m.start();
  return r;
}

void main() {
  setUp(() => Lang.ja = true);

  group('全画面広告の番', () {
    test('最初の52週は出ない。52週目から、出したら13週あける', () async {
      final r = await rig();
      for (var w = 0; w < 52; w++) {
        expect(r.m.dueAt(w), isFalse, reason: '$w週目');
      }
      expect(r.m.dueAt(52), isTrue);
      final f = r.m.beforeNextWeek(52, foughtThisWeek: false);
      await pumpEventQueue();
      r.ads.close(true);
      expect(await f, isTrue);
      expect(r.m.interstitialsShown, 1);
      r.now = r.now.add(const Duration(hours: 1));
      for (var w = 53; w < 65; w++) {
        expect(r.m.dueAt(w), isFalse, reason: '$w週目');
      }
      expect(r.m.dueAt(65), isTrue);
    });

    test('前に出してから実時間3分はあける', () async {
      final r = await rig(prefs: {Monetization.lastWeekKey: 52, Monetization.lastAtKey: DateTime(2026, 12, 4, 12).millisecondsSinceEpoch});
      r.now = DateTime(2026, 12, 4, 12, 2, 59);
      expect(r.m.dueAt(70), isFalse);
      r.now = DateTime(2026, 12, 4, 12, 3);
      expect(r.m.dueAt(70), isTrue);
    });

    test('新しく始め直して週が戻ったら、前の記録は見ない（ただし最初の52週は出ない）', () async {
      final r = await rig(prefs: {Monetization.lastWeekKey: 300, Monetization.lastAtKey: 0});
      expect(r.m.dueAt(10), isFalse);
      expect(r.m.dueAt(52), isTrue);
    });

    test('その週に自分の選手の試合があったら出さず、次の「次の週へ」に回す', () async {
      final r = await rig();
      expect(await r.m.beforeNextWeek(60, foughtThisWeek: true), isFalse);
      expect(r.ads.shows, 0);
      final f = r.m.beforeNextWeek(61, foughtThisWeek: false);
      await pumpEventQueue();
      expect(r.ads.shows, 1);
      r.ads.close(true);
      expect(await f, isTrue);
    });

    test('広告が手元に無ければ待たずに見送り、読み始める。記録は変えず、次に出す', () async {
      final r = await rig();
      r.ads.ready = false;
      expect(await r.m.beforeNextWeek(60, foughtThisWeek: false), isFalse);
      expect(r.ads.shows, 0);
      expect(r.ads.loads, greaterThan(0));
      expect(r.prefs.getInt(Monetization.lastWeekKey), isNull);
      r.ads.ready = true;
      final f = r.m.beforeNextWeek(61, foughtThisWeek: false);
      await pumpEventQueue();
      r.ads.close(true);
      expect(await f, isTrue);
      expect(r.prefs.getInt(Monetization.lastWeekKey), 61);
    });

    test('表示に失敗したら記録を戻し、次の「次の週へ」でもう一度', () async {
      final r = await rig();
      final f = r.m.beforeNextWeek(60, foughtThisWeek: false);
      await pumpEventQueue();
      r.ads.close(false);
      expect(await f, isFalse);
      expect(r.prefs.getInt(Monetization.lastWeekKey), isNull);
      expect(r.prefs.getInt(Monetization.lastAtKey), isNull);
      expect(r.m.interstitialsShown, 0);
      r.ads.ready = true;
      expect(r.m.dueAt(61), isTrue);
    });

    test('出す番の2週前から読み込んでおく。それより前は読まない（起動時にも読まない）', () async {
      final r = await rig();
      r.ads.ready = false;
      expect(r.ads.loads, 0); // 起動では読まない
      await r.m.beforeNextWeek(40, foughtThisWeek: false);
      expect(r.ads.loads, 0);
      await r.m.beforeNextWeek(50, foughtThisWeek: false);
      expect(r.ads.loads, 1);
    });

    test('「次の週へ」：広告を閉じるまで週は進まない。閉じたら進む', () async {
      final r = await rig();
      final ctl = GameController(Game.newGame(3))..monetization = r.m;
      ctl.game.fixtures.clear();
      ctl.game.week = 60;
      final f = ctl.advanceWeek();
      await pumpEventQueue();
      expect(r.ads.shows, 1);
      expect(ctl.game.week, 60);
      r.ads.close(true);
      await f;
      expect(ctl.game.week, 61);
      // 次の週は13週たっていないので出さずに進む
      await ctl.advanceWeek();
      expect(ctl.game.week, 62);
      expect(r.ads.shows, 1);
    });

    test('「次の週へ」：試合の結果を見た週は出さずに進み、次の週で出す', () async {
      final r = await rig();
      final ctl = GameController(Game.newGame(4))..monetization = r.m;
      ctl.game.fixtures.clear();
      ctl.game.week = 60;
      final me = ctl.game.fighters.first;
      ctl.game.history.add(FightRec(week: 60, fighterId: me.id, nameJa: '', nameEn: '', oppJa: '', oppEn: '', result: 1, method: Method.values.first, round: 1));
      expect(ctl.foughtThisWeek, isTrue);
      await ctl.advanceWeek();
      expect(r.ads.shows, 0);
      expect(ctl.game.week, 61);
      ctl.game.fixtures.clear();
      expect(ctl.foughtThisWeek, isFalse);
      final f = ctl.advanceWeek();
      await pumpEventQueue();
      expect(r.ads.shows, 1);
      r.ads.close(true);
      await f;
      expect(ctl.game.week, 62);
    });

    test('今週の試合が残っていれば出さない（結果の画面の前に挟まない）', () async {
      final r = await rig();
      final ctl = GameController(Game.newGame(5))..monetization = r.m;
      ctl.game.week = 60;
      ctl.game.fixtures.clear();
      expect(ctl.foughtThisWeek, isFalse);
      final me = ctl.game.fighters.first;
      ctl.game.fixtures.add(Offer(fighterId: me.id, opp: Npc.make(Rng(2), 700, me.cls, 'jp', me.overall - 3), rounds: 4, purse: 60000, week: 60, expires: 60, fromJa: 'テスト', fromEn: 'Test', weak: Weak.body));
      expect(ctl.foughtThisWeek, isTrue);
      expect(await r.m.beforeNextWeek(ctl.game.week, foughtThisWeek: ctl.foughtThisWeek), isFalse);
      expect(r.ads.shows, 0);
    });

    test('広告を消した人には出ない（番が来ても、広告の準備もしない）', () async {
      final r = await rig(prefs: {Monetization.adFreeKey: true});
      expect(r.ads.initialized, 0);
      expect(r.m.dueAt(100), isFalse);
      expect(await r.m.beforeNextWeek(100, foughtThisWeek: false), isFalse);
      expect(r.ads.shows, 0);
      expect(r.ads.loads, 0);
    });

    test('広告を消していなければ、起動で広告の準備（SDK だけ）をする', () async {
      final r = await rig();
      expect(r.ads.initialized, 1);
      expect(r.ads.loads, 0);
    });
  });

  group('広告を消す（買い切り）', () {
    test('ストアの通知を聞くのは1か所だけ', () async {
      final r = await rig();
      expect(r.iap.listens, 1);
    });

    test('買うと、後から届いた時点で広告が消え、完了通知を返す。チケットは増えない', () async {
      final r = await rig();
      final before = r.tickets.count;
      PurchaseOutcome? got;
      unawaited(r.m.buy().then((x) => got = x));
      await pumpEventQueue();
      expect(r.iap.boughtNonConsumable, [Product.removeAds.id]);
      expect(got, isNull);
      expect(r.m.adFree, isFalse);
      r.iap.ctl.add([removeAdsTx('ra-1')]);
      await pumpEventQueue();
      expect(got, PurchaseOutcome.purchased);
      expect(r.m.adFree, isTrue);
      expect(r.prefs.getBool(Monetization.adFreeKey), isTrue);
      expect(r.iap.completed, ['ra-1']);
      expect(r.tickets.count, before);
      expect(r.ads.disposed, 1); // 読み込み済みの広告を止める
      expect(await r.m.beforeNextWeek(200, foughtThisWeek: false), isFalse);
    });

    test('待っている人が居なくても届けば広告が消える（家族の承認・起動時の再送）', () async {
      final r = await rig();
      r.iap.ctl.add([removeAdsTx('ra-2')]);
      await pumpEventQueue();
      expect(r.m.adFree, isTrue);
      expect(r.iap.completed, ['ra-2']);
    });

    test('受け取り先がつながる前に届いたら、完了通知を返さない（次の起動で届き直す）', () async {
      SharedPreferences.setMockInitialValues({});
      final iap = FakeIap();
      final t = Tickets(purchases: StorePurchaseService(iap: iap, removeAdsTransactions: () async => []));
      await t.initialize();
      iap.ctl.add([removeAdsTx('ra-3')]);
      await pumpEventQueue();
      expect(iap.completed, isEmpty);
      expect(t.count, 0);
    });

    test('入れ直した後は、起動時の照合で「購入を復元」を押さなくても広告なしに戻る', () async {
      final r = await rig(transactions: ['{}']);
      expect(r.m.adFree, isTrue);
      expect(r.ads.initialized, 0);
    });

    test('閉じている間に返金されていたら、起動時の照合で広告を戻す', () async {
      final r = await rig(prefs: {Monetization.adFreeKey: true}, transactions: ['{"revocationDate":1}']);
      expect(r.m.adFree, isFalse);
      expect(r.ads.initialized, 1);
    });

    test('購入記録が読めないときは何も変えない', () async {
      final r = await rig(prefs: {Monetization.adFreeKey: true});
      expect(r.m.adFree, isTrue);
    });

    test('返金の通知が届いたら広告を戻す。戻してすぐの「次の週へ」では出さない', () async {
      final r = await rig(prefs: {Monetization.adFreeKey: true}, transactions: ['{}']);
      r.tx = ['{"revocationDate":1}'];
      r.iap.ctl.add([removeAdsTx('ra-4', revoked: true)]);
      await pumpEventQueue();
      expect(r.m.adFree, isFalse);
      expect(r.iap.completed, ['ra-4']);
      expect(r.ads.initialized, 1);
      expect(r.m.dueAt(100), isFalse); // 3分あける
      r.now = r.now.add(const Duration(minutes: 3));
      expect(r.m.dueAt(100), isTrue);
    });

    test('返金の通知でも、ほかに有効な取引（家族の共有・買い直し）があれば広告は戻さない', () async {
      final r = await rig(prefs: {Monetization.adFreeKey: true}, transactions: ['{}', '{"revocationDate":1}']);
      r.iap.ctl.add([removeAdsTx('ra-5', revoked: true)]);
      await pumpEventQueue();
      expect(r.m.adFree, isTrue);
    });

    testWidgets('購入を復元：少し後に届けば「戻った」、何も無ければ「見つからない」', (tester) async {
      final r = await rig(); // 偽の時計の中で作る（通知の受け取りも偽の時計で進める）
      r.iap.onRestore = [removeAdsTx('ra-6', status: PurchaseStatus.restored)];
      PurchaseOutcome? got;
      unawaited(r.m.restore().then((x) => got = x));
      await tester.pump(const Duration(milliseconds: 100));
      expect(got, isNull);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(got, PurchaseOutcome.purchased);
      expect(r.m.adFree, isTrue);
      expect(r.iap.completed, ['ra-6']);

      r.iap.onRestore = [];
      PurchaseOutcome? none;
      unawaited(r.store.restore().then((x) => none = x));
      await tester.pump(const Duration(seconds: 4));
      expect(none, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(none, PurchaseOutcome.unavailable);
    });

    test('チケットの買う画面には広告を消すを並べない。広告を消してもチケットの数と効き目は同じ', () async {
      expect(Product.ticketPacks, isNot(contains(Product.removeAds)));
      expect(Product.removeAds.tickets, 0);
      final r = await rig();
      r.iap.ctl.add([removeAdsTx('ra-7')]);
      await pumpEventQueue();
      expect(r.tickets.count, 0);
    });

    testWidgets('設定：値段は全角の￥で出し、購入を復元と案内のリンクがある', (tester) async {
      late Rig r;
      await tester.runAsync(() async => r = await rig());
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: Scaffold(body: ListView(children: [AdFreeSection(m: r.m), const InfoLinks()])),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(find.text('広告を消す（￥370）'), findsOneWidget);
      expect(find.text('購入を復元'), findsOneWidget);
      expect(find.text('プライバシーポリシー'), findsOneWidget);
      expect(find.text('利用規約'), findsOneWidget);
      expect(find.text('サポート・不適切な広告の報告'), findsOneWidget);
      expect(displayPrice('¥370'), '￥370');
      expect(privacyUrl, 'https://boxing-boss.pages.dev/privacy.html');
      expect(termsUrl, 'https://boxing-boss.pages.dev/terms.html');
      expect(supportUrl, 'https://boxing-boss.pages.dev/support.html');
    });
  });

  test('広告ユニットIDの既定はテスト用（本物は --dart-define で渡す）', () {
    expect(AdMobAdService.isUsingTestUnitId, isTrue);
  });
}
