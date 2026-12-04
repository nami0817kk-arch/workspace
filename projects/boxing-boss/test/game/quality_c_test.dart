import 'dart:async';
import 'dart:convert';

import 'package:boxing_boss/game/faces.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/names.dart';
import 'package:boxing_boss/game/naming.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/scoutplus.dart';
import 'package:boxing_boss/store/purchase_service.dart';
import 'package:boxing_boss/store/tickets.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/scout_reveal.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 偽のストアの基盤（取引はストリームで後から届く。同じ取引を二度流すこともできる）
class FakeIap implements InAppPurchase {
  final ctl = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String?>[];
  bool online = true;
  int queries = 0;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => ctl.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async {
    queries++;
    if (!online) return ProductDetailsResponse(productDetails: [], notFoundIDs: identifiers.toList(), error: IAPError(source: 'test', code: 'offline', message: 'offline'));
    return ProductDetailsResponse(productDetails: [
      for (final p in Product.values) ProductDetails(id: p.id, title: p.name, description: '', price: '¥${p.tickets * 300}', rawPrice: p.tickets * 300.0, currencyCode: 'JPY'),
    ], notFoundIDs: []);
  }

  @override
  Future<bool> buyConsumable({required PurchaseParam purchaseParam, bool autoConsume = true}) async => true;

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async => completed.add(purchase.purchaseID);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PurchaseDetails buyOf(Product p, String id) => PurchaseDetails(
      purchaseID: id,
      productID: p.id,
      verificationData: PurchaseVerificationData(localVerificationData: '{}', serverVerificationData: '', source: 'app_store'),
      transactionDate: '0',
      status: PurchaseStatus.purchased,
    )..pendingCompletePurchase = true;

/// 偽のストア（値段が取れるかを切り替えられる）
class OfflineStore implements PurchaseService {
  bool online = false;
  @override
  Future<void> initialize({required Future<bool> Function(Product product, {String? purchaseId}) onDelivered, required Future<void> Function(Product product) onRevoked}) async {}
  @override
  Future<bool> isAvailable() async => online;
  @override
  Future<String?> priceOf(Product p) async => online ? '¥${p.tickets * 300}' : null;
  @override
  Future<PurchaseOutcome> buy(Product p) async => PurchaseOutcome.unavailable;
  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;
  @override
  Future<bool?> hasEntitlement() async => null;
  @override
  void dispose() {}
}

class _Store implements PurchaseService {
  Future<bool> Function(Product, {String? purchaseId})? deliver;
  @override
  Future<void> initialize({required Future<bool> Function(Product product, {String? purchaseId}) onDelivered, required Future<void> Function(Product product) onRevoked}) async => deliver = onDelivered;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<String?> priceOf(Product p) async => '¥300';
  @override
  Future<PurchaseOutcome> buy(Product p) async => PurchaseOutcome.purchased;
  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;
  @override
  Future<bool?> hasEntitlement() async => null;
  @override
  void dispose() {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Lang.ja = true;
  });

  group('名伯楽の紹介（有料・必ず★5）', () {
    test('見立てのずれ0・伸びない子の印なし・図鑑も★5。怪物級でない子の天井は100を超えない', () {
      for (var seed = 1; seed <= 200; seed++) {
        final g = Game.newGame(seed);
        final c = g.mentorReferral()!;
        expect(c.f.stars, 5, reason: 'seed $seed');
        expect(g.seenStar(c.f, watched: c.watched), 5, reason: 'カードの★ seed $seed');
        expect(seenStarOf(c.f), 5, reason: '演出の★ seed $seed');
        expect(c.f.x['bst'], isNull, reason: '伸びない子 seed $seed');
        expect(g.sc.met.first.stars, 5, reason: '図鑑 seed $seed');
        // 持ち上げで天井が20を少しだけ超える（怪物級に見える）子を作らない：20以下か、怪物級の21〜25
        for (final v in c.f.ceil.values) {
          expect(v <= 20.0 || v >= 21.0, isTrue, reason: 'seed $seed ceil $v');
        }
      }
    });

    test('前の版の保存に残った見立てのずれ・伸びない子の印は、読み直すと消える', () {
      final g = Game.newGame(5);
      final c = g.mentorReferral()!;
      c.f.x['sst0'] = -2.0;
      c.f.x['bst'] = 2.0;
      final back = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
      final mc = back.sc.candidates.firstWhere((x) => x.place == Place.mentor);
      expect(back.seenStar(mc.f, watched: mc.watched), 5);
      expect(mc.f.x['bst'], isNull);
    });

    test('怪物級の表示（約$mentorMonsterPct%）は実際と1.5ポイント以内', () {
      var n = 0, m = 0;
      for (var seed = 1; seed <= 3000; seed++) {
        final g = Game.newGame(seed);
        if (g.mentorReferral()!.f.monster) m++;
        n++;
      }
      expect((m * 100 / n - mentorMonsterPct).abs(), lessThanOrEqualTo(1.5), reason: '実際 ${(m * 100 / n).toStringAsFixed(1)}%');
    });

    test('返事待ちのまま最初からやり直すと、使ったチケットは戻る。迎え入れた後は戻らない', () async {
      final ctl = GameController(Game.newGame(12));
      ctl.tickets = Tickets(purchases: _Store());
      await ctl.tickets.initialize();
      await ctl.tickets.refund(2);
      expect(ctl.tickets.count, 2);
      expect(await ctl.useTicket(), isNotNull);
      expect(ctl.tickets.count, 1);
      expect(ctl.pendingReferrals, 1);
      ctl.restart();
      await pumpEventQueue();
      expect(ctl.tickets.count, 2);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(Tickets.key), 2);

      final ctl2 = GameController(Game.newGame(13));
      ctl2.tickets = ctl.tickets;
      final c = (await ctl2.useTicket())!;
      ctl2.game.gym.money = 10000000;
      expect(ctl2.signMentor(c), isTrue);
      expect(ctl2.pendingReferrals, 0);
      ctl2.restart();
      await pumpEventQueue();
      expect(ctl.tickets.count, 1);
    });
  });

  group('めくる演出も見立ての★', () {
    testWidgets('本当は★5でも見立てが★3なら、演出も★3で「逸材！」は出ない', (tester) async {
      tester.view.physicalSize = const Size(400 * 3, 860 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final g = Game.newGame(21);
      final c = g.mentorReferral()!; // 本当の★5
      c.f.x['sst0'] = -2.0; // 見立てを★3に（名伯楽ではまず起きないが、演出が見立てに従うかを見る）
      expect(seenStarOf(c.f), 3);
      await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: Builder(builder: (ctx) => Scaffold(body: TextButton(onPressed: () => showScoutReveal(ctx, [c]), child: const Text('go'))))));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('めくる'));
      await tester.pumpAndSettle();
      expect(find.text(starText(3)), findsOneWidget);
      expect(find.text(starText(5)), findsNothing);
      expect(find.text('逸材！'), findsNothing);
    });
  });

  group('課金', () {
    test('同じ取引が二度届いても、付与は1回（起動し直しても）', () async {
      final iap = FakeIap();
      final t = Tickets(purchases: StorePurchaseService(iap: iap));
      await t.initialize();
      iap.ctl.add([buyOf(Product.ticket3, 'tx-1')]);
      await pumpEventQueue();
      iap.ctl.add([buyOf(Product.ticket3, 'tx-1')]);
      await pumpEventQueue();
      expect(t.count, 3);
      expect(iap.completed, ['tx-1', 'tx-1']); // 付与済みでも完了通知は返す（次から流れてこない）
      // 起動し直して、同じ取引がまた流れてきても増えない
      final iap2 = FakeIap();
      final t2 = Tickets(purchases: StorePurchaseService(iap: iap2));
      await t2.initialize();
      expect(t2.count, 3);
      iap2.ctl.add([buyOf(Product.ticket3, 'tx-1'), buyOf(Product.ticket1, 'tx-2')]);
      await pumpEventQueue();
      expect(t2.count, 4);
    });

    test('付与済みの取引の届き直しは、待っている買い物を「届いた」にしない', () async {
      final iap = FakeIap();
      final t = Tickets(purchases: StorePurchaseService(iap: iap));
      await t.initialize();
      iap.ctl.add([buyOf(Product.ticket1, 'tx-old')]);
      await pumpEventQueue();
      PurchaseOutcome? got;
      unawaited(t.buy(Product.ticket1).then((r) => got = r));
      await pumpEventQueue();
      iap.ctl.add([buyOf(Product.ticket1, 'tx-old')]);
      await pumpEventQueue();
      expect(got, isNull);
      iap.ctl.add([buyOf(Product.ticket1, 'tx-new')]);
      await pumpEventQueue();
      expect(got, PurchaseOutcome.purchased);
      expect(t.count, 2);
    });

    test('保存に失敗したら「届いた」と返さず、完了通知も返さない（次の起動で届き直す）', () async {
      final iap = FakeIap();
      final s = StorePurchaseService(iap: iap);
      await s.initialize(onDelivered: (p, {String? purchaseId}) async => throw StateError('disk full'), onRevoked: (_) async {});
      final r = s.buy(Product.ticket1);
      await pumpEventQueue();
      iap.ctl.add([buyOf(Product.ticket1, 'tx-9')]);
      expect(await r, PurchaseOutcome.notSaved);
      expect(iap.completed, isEmpty);
      expect(s.waiting, isFalse);
    });

    test('起動時にオフラインで値段が取れなくても、買う画面を開いたときに取り直す', () async {
      final store = OfflineStore();
      final t = Tickets(purchases: store);
      await t.initialize();
      expect(t.storeAvailable, isFalse);
      expect(t.prices, isEmpty);
      store.online = true;
      await t.refreshStore();
      expect(t.storeAvailable, isTrue);
      expect(t.prices[Product.ticket10], '¥3000');

      // 本物の窓口も、取れなかった問い合わせを覚えずに取り直す
      final iap = FakeIap()..online = false;
      final s = StorePurchaseService(iap: iap);
      expect(await s.priceOf(Product.ticket1), isNull);
      iap.online = true;
      expect(await s.priceOf(Product.ticket1), '¥300');
    });

    testWidgets('5分待ち切ったら、待っている受け皿を片付ける', (tester) async {
      final iap = FakeIap();
      final s = StorePurchaseService(iap: iap);
      await s.initialize(onDelivered: (p, {String? purchaseId}) async => true, onRevoked: (_) async {});
      PurchaseOutcome? got;
      unawaited(s.buy(Product.ticket1).then((r) => got = r));
      await tester.pump();
      expect(s.waiting, isTrue);
      await tester.pump(const Duration(minutes: 6));
      expect(got, PurchaseOutcome.canceled);
      expect(s.waiting, isFalse);
    });
  });

  group('表示の数字', () {
    test('行き先の★5・★4の表示は、実際に出る★と1.5ポイント以内', () {
      for (final p in Place.values.where((p) => p != Place.mentor)) {
        final cnt = List.filled(6, 0);
        var n = 0;
        for (var seed = 1; seed <= 150; seed++) {
          final g = Game.newGame(seed);
          g.gym.reputation = 100;
          // 1〜2人しか見つからない行き先は回数を多めにして、人数を揃える
          for (var k = 0; k < (p == Place.abroad || p == Place.stalled ? 35 : 20); k++) {
            g.gym.money = 100000000;
            g.sc.visits = 9;
            g.sc.visitWeek = g.week;
            g.sc.candidates.clear();
            for (final c in g.visitPlace(p)) {
              if (c.elite) continue;
              n++;
              cnt[c.f.stars]++;
            }
          }
        }
        expect(starShown[p]!.reduce((a, b) => a + b), 100, reason: p.name);
        for (final s in [4, 5]) {
          final real = cnt[s] * 100 / n;
          expect((real - starShown[p]![s - 1]).abs(), lessThanOrEqualTo(1.5), reason: '${p.name} ★$s 表示${starShown[p]![s - 1]}% 実際${real.toStringAsFixed(1)}%');
        }
      }
    });

    test('口説きの見通し（何回目までに入るか）は、実際に口説き続けた結果と合う', () {
      final pred = List.filled(3, 0.0), real = List.filled(3, 0);
      var total = 0;
      for (var seed = 1; seed <= 300; seed++) {
        final g = Game.newGame(seed);
        g.gym.money = 100000000;
        g.sc.visits = 9;
        g.sc.visitWeek = g.week;
        for (final c in g.visitPlace(Place.school)) {
          g.sc.visits = 9;
          g.watch(c);
          final line = g.linesFor(c).firstWhere((l) => l.wish == c.wish);
          final cum = g.persuadeOutlook(c, line, const Terms());
          expect(cum.first, closeTo(g.persuadeChance(c, line, const Terms()), 1e-9));
          for (var k = 0; k < 3; k++) {
            pred[k] += cum[k];
          }
          total++;
          for (var t = 1; t <= 3 && g.sc.candidates.contains(c) && g.canTake(c.f); t++) {
            g.sc.visits = 9;
            if (g.persuade(c, line, const Terms())) {
              for (var k = t - 1; k < 3; k++) {
                real[k]++;
              }
              g.fighters.remove(c.f);
              break;
            }
          }
        }
      }
      for (var k = 0; k < 3; k++) {
        expect((pred[k] / total - real[k] / total).abs(), lessThan(0.04), reason: '${k + 1}回目まで 見通し${(pred[k] / total * 100).toStringAsFixed(1)}% 実際${(real[k] / total * 100).toStringAsFixed(1)}%');
      }
      // 初回だけの見込みは低くても、2回目までには半分近く入る（見通しが悲観的にならない）
      expect(pred[0] / total, lessThan(0.2));
      expect(pred[1] / total, greaterThan(0.4));
    });

    test('英語：周りの人の文に his his・The his が出ない。金額は字体にある全角の円記号', () {
      Lang.ja = false;
      final g = Game.newGame(31);
      g.gym.reputation = 100;
      g.gym.money = 100000000;
      for (final p in [Place.school, Place.college, Place.forces, Place.stalled]) {
        g.sc.visits = 9;
        g.sc.visitWeek = g.week;
        final c = g.visitPlace(p).first;
        g.sc.visits = 9;
        expect(g.talkSide(c, 1), isTrue);
      }
      final en = g.log.map((n) => n.en).join('\n');
      expect(en.toLowerCase().contains('his his'), isFalse);
      expect(en.contains('The his'), isFalse);
      expect(en, contains('His '));
      expect(yen(300000), '￥300,000');
      expect(yen(-1200), '-￥1,200');
      Lang.ja = true;
    });
  });

  group('名前と顔', () {
    test('海外の合宿の子は外国の名前（日本の苗字にしない・ジムの苗字と重ねない）で、顔も海外', () {
      var n = 0;
      for (var seed = 1; seed <= 120; seed++) {
        final g = Game.newGame(seed);
        g.gym.reputation = 100;
        g.gym.money = 100000000;
        g.sc.visits = 9;
        g.sc.visitWeek = g.week;
        final before = g.usedFamilies;
        for (final c in g.visitPlace(Place.abroad)) {
          n++;
          expect(familyNames.any((f) => f[0] == c.f.name.familyJa), isFalse, reason: c.f.fullName);
          expect(c.f.x['fr'], 1);
          expect(faceArts[c.f.face].region, isNot('jp'));
          expect(before.contains(Naming.famKeys(c.f.name).$1), isFalse, reason: c.f.fullName);
          expect(c.f.fullName.trim(), c.f.fullName);
        }
      }
      expect(n, greaterThan(150));
      Lang.ja = false;
      final g = Game.newGame(3)..gym.reputation = 100;
      g.sc.visitWeek = g.week;
      g.sc.visits = 9;
      final c = g.visitPlace(Place.abroad).first;
      expect(c.f.fullName.contains('・'), isFalse);
      Lang.ja = true;
    });

    test('同じ回に見つけた子どうしで顔が重ならない', () {
      var visits = 0;
      for (var seed = 1; seed <= 200; seed++) {
        final g = Game.newGame(seed);
        g.gym.reputation = 100;
        for (final p in Place.values.where((p) => p != Place.mentor)) {
          g.gym.money = 100000000;
          g.sc.visits = 9;
          g.sc.visitWeek = g.week;
          g.sc.candidates.clear();
          final faces = [for (final c in g.visitPlace(p)) c.f.face];
          visits++;
          expect(faces.toSet().length, faces.length, reason: 'seed $seed ${p.name}');
        }
      }
      expect(visits, 1400);
    });
  });
}
