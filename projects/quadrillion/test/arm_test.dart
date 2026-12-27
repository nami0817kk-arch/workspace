// 右腕の紹介状（消耗型。1.4.0）。購入の処理は本物の StorePurchaseService を通し、**結果が後から届く**偽の App Store につなぐ
// （docs/app-pitfalls.md 1・7番）。使うところは、途中で落ちた・保存できなかった・迎えられなかったときに減らないことを見る。
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/monetization/monetization.dart';
import 'package:quadrillion/monetization/purchase_service.dart';
import 'package:quadrillion/monetization/tickets.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/arm_screen.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'support/bot.dart';
import 'support/fake_money.dart';
import 'support/shots.dart';

final one = PurchaseService.ticketPacks.keys.first, three = PurchaseService.ticketPacks.keys.last;
const ads = PurchaseService.removeAdsId;
const _key = Monetization.ticketKey;

class FakeStoreKit extends InAppPurchasePlatform {
  final _stream = StreamController<List<PurchaseDetails>>.broadcast();
  final buyCalls = <String>[], completed = <String?>[];
  bool offline = false, starts = true;
  Object? buyThrows;
  Future<void> Function()? onQuery;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _stream.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    await onQuery?.call();
    return ProductDetailsResponse(productDetails: [
      if (!offline)
        for (final id in ids) ProductDetails(id: id, title: id, description: '', price: '¥300', rawPrice: 1, currencyCode: 'JPY'),
    ], notFoundIDs: const []);
  }

  @override
  Future<bool> buyConsumable({required PurchaseParam purchaseParam, bool autoConsume = true}) async {
    buyCalls.add(purchaseParam.productDetails.id);
    if (buyThrows case final e?) throw e;
    return starts;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {}
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async => completed.add(purchase.purchaseID);

  PurchaseDetails tx(String id, String? tx, {PurchaseStatus status = PurchaseStatus.purchased, bool revoked = false}) => PurchaseDetails(
        purchaseID: tx,
        productID: id,
        verificationData: PurchaseVerificationData(localVerificationData: jsonEncode({if (revoked) 'revocationDate': 1}), serverVerificationData: '', source: 'app_store'),
        transactionDate: '0',
        status: status,
      )..pendingCompletePurchase = status != PurchaseStatus.pending;

  Future<void> send(String id, String? t, {PurchaseStatus status = PurchaseStatus.purchased, bool revoked = false}) async {
    _stream.add([tx(id, t, status: status, revoked: revoked)]);
    await settle();
  }

  void sendAll(List<PurchaseDetails> l) => _stream.add(l);
  void fail() => _stream.addError(StateError('store'));
}

/// 指定した鍵の書き込みだけを失敗させられる保存先
class FlakyPrefs extends InMemorySharedPreferencesStore {
  FlakyPrefs() : super.empty();
  final broken = <String>{};
  @override
  Future<bool> setValue(String valueType, String key, Object value) async => broken.any(key.contains) ? false : super.setValue(valueType, key, value);
}

FlakyPrefs flaky() {
  final disk = FlakyPrefs();
  SharedPreferences.resetStatic();
  SharedPreferencesStorePlatform.instance = disk;
  addTearDown(SharedPreferences.resetStatic);
  return disk;
}

Future<void> settle() async {
  for (var i = 0; i < 30; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// アプリを開く（開き直すのも同じ）。端末に書いたものだけが残る
Future<(GameController, Monetization, FakeStoreKit)> open() async {
  final kit = FakeStoreKit();
  InAppPurchasePlatform.instance = kit;
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final m = Monetization(prefs, store: StorePurchaseService());
  final c = GameController(prefs: prefs, money: m, newRandom: () => ParkMiller(77));
  await m.start(ticketSaved: c.armSaved);
  addTearDown(m.store.dispose);
  return (c, m, kit);
}

Future<int> onDisk() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return Tickets(p, key: _key).count;
}

void have(int n) => SharedPreferences.setMockInitialValues({
      _key: jsonEncode({'n': n, 'g': <String>[]})
    });

ArmSpec spec([String name = '黒田 実', String sp = 'tou', List<String> traits = const ['genius', 'charisma', 'money']]) =>
    ArmSpec(sp: sp, name: name, face: 'ea_7', traits: [...traits]);

Game world([int seed = 5, String mode = 'world']) => Game.newGame(SetupConfig(mode: mode, year: 1980, traits: ['charm', 'gambler']), rng: ParkMiller(seed));

Person add(Game g, ArmSpec a, [String token = 't']) {
  final p = g.makeArm(a, token);
  g.joinArm(p);
  return p;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    L.lang = 'ja';
  });

  group('買う', () {
    test('結果が届いてから増え、保存してから完了を返す', () async {
      final (_, m, kit) = await open();
      final f = m.buy(three);
      await settle();
      expect((kit.buyCalls.single, m.tickets.count), (three, 0));
      await kit.send(three, 'a');
      expect(await f, PurchaseOutcome.purchased);
      expect((m.tickets.count, await onDisk()), (3, 3));
      expect(kit.completed, ['a']);
      expect((m.adFree, m.moreSlots), (false, false));
    });

    test('2度押しでも1回しか買いに行かず、1度だけ増える', () async {
      final (_, m, kit) = await open();
      final both = [m.buy(one), m.buy(one)];
      await settle();
      await kit.send(one, 'a');
      expect(await Future.wait(both), [PurchaseOutcome.purchased, PurchaseOutcome.purchased]);
      expect((kit.buyCalls.length, m.tickets.count), (1, 1));
    });

    test('同じ取引は何度届いても（開き直しても）1度だけ。待っている買い物の結果にもしない', () async {
      final (_, m, kit) = await open();
      kit.sendAll([kit.tx(one, 'a'), kit.tx(one, 'a')]);
      await kit.send(one, 'a');
      expect((m.tickets.count, await onDisk()), (1, 1));
      final (_, m2, kit2) = await open();
      var done = false;
      final f = m2.buy(one)..then((_) => done = true).ignore();
      await settle();
      await kit2.send(one, 'a');
      expect((done, m2.tickets.count, kit2.completed.join()), (false, 1, 'a'));
      await kit2.send(one, 'b');
      expect(await f, PurchaseOutcome.purchased);
      expect(m2.tickets.count, 2);
    });

    test('承認待ちでは増えず、後で承認されたら待つ人がいなくても増える', () async {
      final (_, m, kit) = await open();
      final f = m.buy(one);
      await settle();
      await kit.send(one, null, status: PurchaseStatus.pending);
      expect(await f, PurchaseOutcome.pending);
      expect((m.tickets.count, kit.completed.length), (0, 0));
      await kit.send(one, 'a');
      expect(m.tickets.count, 1);
    });

    test('取りやめ・失敗・つながらないときは増えず、そのあとまた買える', () async {
      final (_, m, kit) = await open();
      Future<PurchaseOutcome> buy([FutureOr<void> Function()? then]) async {
        final f = m.buy(one);
        await settle();
        await then?.call();
        return f.timeout(const Duration(seconds: 1));
      }

      kit.offline = true;
      expect(await buy(), PurchaseOutcome.unavailable);
      kit.offline = false;
      expect(await buy(() => kit.send(one, 'x', status: PurchaseStatus.canceled)), PurchaseOutcome.canceled);
      expect(await buy(() => kit.send(one, 'x', status: PurchaseStatus.error)), PurchaseOutcome.failed);
      expect(await buy(kit.fail), PurchaseOutcome.failed);
      kit.starts = false;
      expect(await buy(), PurchaseOutcome.failed);
      kit.starts = true;
      kit.buyThrows = Exception('PlatformException(userCancelled)');
      expect(await buy(), PurchaseOutcome.canceled);
      kit.buyThrows = null;
      expect((m.tickets.count, await onDisk()), (0, 0));
      expect(await buy(() => kit.send(one, 'a')), PurchaseOutcome.purchased);
      expect(m.tickets.count, 1);
    });

    test('商品を取りに行っている間に届いた購入も、買えたと返す', () async {
      final (_, m, kit) = await open();
      kit.onQuery = () => kit.send(one, 'a');
      expect(await m.buy(one), PurchaseOutcome.purchased);
      expect((kit.buyCalls.length, m.tickets.count), (0, 1));
    });

    test('保存できなければ完了を返さず、次に開いたときに届き直して増える', () async {
      final disk = flaky();
      final (_, m, kit) = await open();
      disk.broken.add(_key);
      final f = m.buy(three);
      await settle();
      kit.sendAll([kit.tx(three, 'a')]);
      await kit.send(three, 'a');
      expect(await f, PurchaseOutcome.notSaved);
      expect((m.tickets.count, kit.completed.length), (0, 0));
      disk.broken.clear();
      SharedPreferences.resetStatic();
      final (_, m2, kit2) = await open();
      await kit2.send(three, 'a');
      expect((m2.tickets.count, await onDisk(), kit2.completed.join()), (3, 3, 'a'));
    });

    test('返金は残りから引けるだけ引き、二度引かず、届き直しても増えない。迎えた右腕は残る', () async {
      final (c, m, kit) = await open();
      await kit.send(three, 'a');
      await kit.send(one, 'b');
      for (var i = 0; i < 2; i++) {
        await kit.send(three, 'a', revoked: true);
        expect(m.tickets.count, 1);
      }
      await kit.send(three, 'a');
      await kit.send(three, 'zzz', revoked: true); // 受け取っていない取引
      expect(m.tickets.count, 1);
      c.startNew();
      c.armDraft = spec();
      expect(await c.welcomeArm(), isNull);
      await kit.send(one, 'b', revoked: true);
      expect((m.tickets.count, await onDisk(), c.game!.arms().length), (0, 0, 1));
    });

    test('買い切り2つ・復元と混ざらない', () async {
      final (_, m, kit) = await open();
      await kit.send(ads, 'ads');
      expect((m.adFree, m.tickets.count), (true, 0));
      await kit.send(one, 'a');
      await kit.send(one, 'a', revoked: true);
      expect((m.adFree, m.tickets.count), (true, 0));
      final r = m.restore();
      kit.sendAll([kit.tx(one, 'c')]);
      expect(await r, PurchaseOutcome.unavailable);
      expect(m.tickets.count, 1);
      expect(PurchaseService.allIds.toSet().intersection(PurchaseService.ticketPacks.keys.toSet()), isEmpty);
    });
  });

  group('使う', () {
    Future<(GameController, Monetization)> app(int n) async {
      have(n);
      final (c, m, _) = await open();
      c.startNew();
      c.armDraft = spec();
      return (c, m);
    }

    test('1枚だけ減り（2度押しても）、決めたとおりの人が入り、開き直しても同じ', () async {
      final (c, m) = await app(2);
      final r = await Future.wait([c.welcomeArm(), c.welcomeArm()]);
      expect(r.where((x) => x == null).length, 1);
      expect((m.tickets.count, await onDisk()), (1, 1));
      void check(Game g) {
        final p = g.arms().single;
        expect((p.name, p.age, p.face, p.armSp), ('黒田 実', 35, 'ea_7', 'tou'));
        expect(p.traits, ['genius', 'charisma', 'money']);
        expect((p.ab['tou'], p.ab['ei'], p.ab['kai'], p.ab['zai']), (90, 50, 50, 50));
        expect(p.salary, closeTo(g.mktPay(p) * .5, 1));
      }

      check(c.game!);
      final (c2, m2, _) = await open();
      expect(c2.load(1), isTrue);
      check(c2.game!);
      expect(m2.tickets.count, 1);
    });

    test('紹介状なし・4人いる・会社が終わっているときは、減らず、わけが返る', () async {
      final (c, m) = await app(0);
      expect(await c.welcomeArm(), M('紹介状がありません'));
      final (c1, m1) = await app(2);
      for (var i = 0; i < 4; i++) {
        add(c1.game!, spec('右腕 $i'), 'x$i');
      }
      expect(tx(await c1.welcomeArm()), contains('4人まで'));
      expect((m1.tickets.count, c1.game!.arms().length), (2, 4));
      c1.game!.staff.clear();
      c1.game!.over = '倒産';
      expect(await c1.welcomeArm(), isNotNull);
      expect((m1.tickets.count, await onDisk(), c1.game!.arms().length, m.tickets.count), (2, 2, 0, 0));
      expect(c1.armDraft, isNotNull, reason: '作った人物が消えた');
    });

    test('紹介状を使った直後（会社を保存する前）に落ちたら、次に開いたときに1枚戻る', () async {
      final (_, m) = await app(1);
      expect(await m.tickets.use(), isNotNull);
      expect(await onDisk(), 0);
      final (_, m2, _) = await open();
      expect((m2.tickets.count, await onDisk()), (1, 1));
    });

    test('会社を保存した直後（片付ける前）に落ちたら、戻らず、右腕は残る。すぐ会社を終えていても戻らない', () async {
      for (final quit in [false, true]) {
        final (c, m) = await app(1);
        expect(await c.welcomeArm(), isNull);
        final token = c.game!.arms().single.arm!;
        final p = await SharedPreferences.getInstance();
        await p.setString(_key, jsonEncode({'n': m.tickets.count, 'g': <String>[], 'u': token}));
        if (quit) c.backToSetup();
        final (c2, m2, _) = await open();
        expect((m2.tickets.count, await onDisk()), (0, 0), reason: 'quit=$quit');
        if (quit) {
          expect(c2.waitingArms.keys, [token]);
        } else {
          c2.load(1);
          expect(c2.game!.arms().length, 1);
        }
      }
    });

    test('会社か枚数を保存できなければ、減らず、右腕も入らない。直ればもう一度迎えられる', () async {
      final disk = flaky();
      final (c, m, kit) = await open();
      await kit.send(one, 'a');
      c.startNew();
      c.armDraft = spec();
      for (final broken in [slotKey(1), _key]) {
        disk.broken
          ..clear()
          ..add(broken);
        expect(await c.welcomeArm(), GameController.armNotSaved, reason: broken);
        expect((m.tickets.count, await onDisk(), c.game!.arms().length), (1, 1, 0), reason: broken);
      }
      disk.broken.clear();
      SharedPreferences.resetStatic();
      final (c2, m2, _) = await open();
      expect(c2.load(1), isTrue);
      expect(c2.game!.arms(), isEmpty);
      c2.armDraft = spec();
      expect(await c2.welcomeArm(), isNull);
      expect((m2.tickets.count, c2.game!.arms().length), (0, 1));
    });

    test('会社を終える・上書きすると、在籍中の右腕は待っていて、紹介状なしで1度だけ迎えられる', () async {
      final (c, m) = await app(1);
      expect(await c.welcomeArm(), isNull);
      c.game!.arms().single.age = 50;
      c.backToSetup();
      expect(c.waitingArms.length, 1);
      c.startNew();
      final t = c.waitingArms.keys.single;
      final r = await Future.wait([c.welcomeWaiting(t), c.welcomeWaiting(t)]);
      expect(r.where((x) => x == null).length, 1);
      expect((c.game!.arms().length, c.waitingArms.length, m.tickets.count), (1, 0, 0));
      expect((c.game!.arms().single.name, c.game!.arms().single.age), ('黒田 実', 35));
      // 同じ枠に上書き
      c.newSlot = 1;
      c.startNew();
      expect((c.game!.arms().length, c.waitingArms.keys.join()), (0, t));
      // 解雇した人は待っていない
      await c.welcomeWaiting(t);
      c.game!.dismiss(c.game!.arms().single);
      c.backToSetup();
      expect(c.waitingArms, isEmpty);
    });

    test('移している途中で落ちても、同じ人が2人にならない', () async {
      final (c, _) = await app(1);
      expect(await c.welcomeArm(), isNull);
      final p = c.game!.arms().single;
      await c.prefs!.setString(GameController.armsKey, jsonEncode({p.arm!: ArmSpec.of(p).toJson()}));
      final (c2, _, _) = await open();
      expect(c2.waitingArms, isEmpty);
      c2.load(1);
      expect(c2.game!.arms().length, 1);
    });
  });

  group('右腕の決まり', () {
    test('能力は、だれがいつ作っても同じ。ゲームの乱数の並びもずらさない', () {
      final g = world();
      final before = (g.rng as ParkMiller).s;
      for (final f in ARM_FIELDS) {
        final a = g.makeArm(spec('A', f.$1, const ['tech', 'late']), 'a'), b = g.makeArm(spec('B', f.$1, const []), 'b');
        expect(a.sk, b.sk);
        for (final k in abKeys) {
          expect(a.ab[k], k == f.$1 ? 90 : 50, reason: '${f.$1} $k');
        }
      }
      expect((g.rng as ParkMiller).s, before);
    });

    test('特性は3つまで。合わない組・「今までの特性」2つは選べず、選ばなくても働ける', () {
      final a = spec('A', 'tou', ['genius']);
      expect(a.traitErr('grit'), isNotNull);
      expect(a.traitErr('idea'), isNotNull);
      expect(a.traitErr('eye'), isNull);
      a.traits.addAll(['eye', 'steel']);
      expect(a.traitErr('mood'), isNotNull);
      final g = world();
      final p = add(g, spec('B', 'tou', ['eye']));
      expect((g.trVisible(p).join(), g.trHidden(p), g.anyTr('eye')), ('eye', 0, true));
      final q = add(g, spec('C', 'tou', []), 'u');
      expect((g.trVisible(q).length, g.trHidden(q)), (0, 0));
      expect(g.trFound.contains(plainTrait), isFalse);
    });

    test('やる気が最低でも、辞めやすい特性でも、長く遊んで定年まで辞めない。給料は相場の半分のまま、顔と特性も変わらない', () {
      for (final traits in [
        ['climb', 'proud', 'local'],
        ['money', 'social', 'fragile'],
        ['oneman', 'betting', 'worrier'],
      ]) {
        final g = world(11, 'endless');
        final p = add(g, spec('黒田 実', 'ei', traits));
        final want = [...p.traits];
        g.cash = 1e12;
        g.startBiz(g.liveInds().firstWhere((i) => i.b <= 1980 && g.newIndBlock(i.id) == null).id);
        if (g.biz.isNotEmpty) g.biz.first.mgr = p.id;
        var months = 0;
        while (p.age < g.retireAge() && months < 400) {
          if (p.age >= g.retireAge() - 1 && g.q == 12) break;
          p
            ..loy = 0
            ..amb = 99
            ..health = 5;
          g.scandal = 5;
          g.cash = 1e12;
          g.over = null;
          g.nextQuarter();
          resolveEvents(g);
          months++;
          expect(g.staff.contains(p), isTrue, reason: '$traits ${g.year}年${g.q}月に去った');
          expect(p.salary, closeTo(g.mktPay(p) * .5, g.mktPay(p) * .08));
        }
        expect(months, greaterThan(200));
        expect((p.traits.join(), p.face), (want.join(), 'ea_7'));
      }
    });

    test('給料の低さではやる気が下がらず、不満・引き抜きの印も付かない。昇給の手は使えない', () {
      final g = world();
      final p = add(g, spec('A', 'tou', const []));
      expect(g.payRatio(p), lessThan(.6));
      expect((g.underpaid(p), g.poachRisk(p), g.unhappy(p)), (false, false, false));
      final l0 = p.loy;
      g.monthPeople((_, [_ = '']) {});
      expect(p.loy, greaterThanOrEqualTo(l0));
      final h = g.hUsed;
      g.raisePay(p);
      expect(g.hUsed, h);
      expect(g.payRatio(p), closeTo(.5, .01));
    });

    test('辞めさせようとする道は、定年と解雇のほか全部止まる。よその会社の社長にも出ない', () {
      final g = world();
      final p = add(g, spec());
      for (final why in ['quit', 'poached', 'indep']) {
        g.fire(p, why);
        expect(g.staff.contains(p), isTrue, reason: why);
      }
      final b = Biz(id: g.uid(), ind: 'soba', power: 1e6, crew: 1e6, mgr: p.id);
      if (!indm.containsKey('soba')) b.ind = g.liveInds().first.id;
      g.biz.add(b);
      final h = g.hUsed;
      g.spinOff(b);
      g.releaseBiz(b);
      expect((g.staff.contains(p), g.biz.contains(b), g.hUsed), (true, true, h));
      expect(g.localPresCands(), isNot(contains(p)));
      g.fire(p, 'retired');
      expect(g.staff.contains(p), isFalse);
    });

    test('後継ぎが決まっていないとき、ほかに継げる人がいれば右腕は社長にされない', () {
      final g = world();
      final p = add(g, spec());
      final o = g.mkPerson()..age = 40;
      g.staff.add(o);
      g.presDies((_, [_ = '']) {});
      expect((g.pres.name, g.staff.contains(p), g.over), (o.name, true, null));
      // 右腕しかいなければ、会社が終わるより右腕が継ぐ
      g.presDies((_, [_ = '']) {});
      expect((g.pres.name, g.over), (p.name, null));
    });

    test('倒産して出直しても、会社を売っても、右腕はついてくる（ほかの部下は残らない）', () {
      final g = world(5, 'endless');
      final p = add(g, spec());
      g.staff.add(g.mkPerson());
      g.rebirth();
      expect(g.staff, [p]);
      g.staff.add(g.mkPerson());
      g.biz.add(Biz(id: g.uid(), ind: g.liveInds().first.id, power: 1e6, crew: 1e6, mgr: p.id));
      g.calcAll();
      g.sellCompany(g.cos.firstWhere((c) => c.alive), false);
      expect(g.staff, [p]);
    });

    test('保存して読み直しても右腕のまま。右腕のいないセーブには何も足さない', () {
      final g = world();
      expect(jsonEncode(g.toJson()).contains('"arm"'), isFalse);
      add(g, spec('A', 'kai', const []));
      final s = jsonEncode(g.toJson());
      final g2 = Game.fromJson(jsonDecode(s) as Map<String, dynamic>, rng: ParkMiller(1));
      final p = g2.arms().single;
      expect((p.arm, p.armSp, p.traits.join(), p.ab['kai']), ('t', 'kai', plainTrait, 90));
      expect(jsonEncode(g2.staff.map((e) => e.toJson()).toList()), jsonEncode(g.staff.map((e) => e.toJson()).toList()));
    });
  });

  group('画面', () {
    for (final size in const [Size(667, 375), Size(844, 390), Size(1194, 834)]) {
      for (final lang in const ['ja', 'en']) {
        final tag = '${size.width.round()}-$lang';
        testWidgets('入口2か所 → 作る → 買う → 迎える $tag', (t) async {
          debugDefaultTargetPlatformOverride = null;
          if (shotDir != null) await t.runAsync(loadRealFonts);
          final prefs = await SharedPreferences.getInstance();
          final store = FakeStore();
          final m = Monetization(prefs, store: store);
          await m.start();
          final c = GameController(prefs: prefs, newRandom: () => ParkMiller(77), lang: lang, money: m)
            ..game = world()
            ..tab = 'people';
          final key = GlobalKey();
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(RepaintBoundary(key: key, child: QuadrillionApp(controller: c)));
          Future<void> check(String name) async {
            await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
            await t.pump();
            await t.pump();
            expect(t.takeException(), isNull, reason: '$tag $name');
            if (lang == 'en') {
              final ja = [for (final e in find.byType(RichText).evaluate()) (e.widget as RichText).text.toPlainText()]
                  .where((x) => RegExp('[　-ヿ㐀-鿿]').hasMatch(x))
                  .toList();
              expect(ja, isEmpty, reason: '$tag $name');
            }
            await shot(t, key, 'arm-$tag-$name');
          }

          Future<void> tap(String k) async {
            final f = find.byKey(ValueKey(k)).first;
            // 名前の欄に字を入れたあと、欄が見える所まで画面が動く。動き終えてから探す
            await t.pump(const Duration(seconds: 1));
            await t.ensureVisible(f);
            await t.pump();
            await t.tap(f);
            await t.pump();
          }

          expect(c.sheet, isNull, reason: '勝手に開いた');
          await check('1-staff');
          expect(find.byKey(const ValueKey('arm-open')), findsOneWidget);
          c.setPeopleSeg('cand');
          await check('2-cand');
          await tap('arm-open');
          await check('3-form');
          final shown = t.widget<TextField>(find.byKey(const ValueKey('arm-name'))).controller!.text;
          expect(shown, nmL(c.armDraft!.name));
          // 紹介状が無くても、全部決められる
          await tap('arm-sp-zai');
          await t.enterText(find.byKey(const ValueKey('arm-name')), '');
          await tap('arm-go');
          expect(find.byKey(const ValueKey('arm-err')), findsOneWidget);
          await t.enterText(find.byKey(const ValueKey('arm-name')), 'Ken Mori');
          await t.pump();
          expect(find.byKey(const ValueKey('arm-err')), findsNothing, reason: '名前を直したのに赤字が残る');
          await tap('arm-sex-f');
          await tap('arm-face-ea_7');
          await tap('arm-trait-eye');
          await tap('arm-cat-old');
          await tap('arm-trait-genius');
          // 足せない特性は、その場でわけが出て、増えない
          await tap('arm-trait-grit');
          expect(find.textContaining('→'), findsWidgets);
          expect(find.byKey(const ValueKey('arm-trait-tech')), findsNothing);
          await check('4-made');
          expect(store.buys, isEmpty);
          await tap('arm-go');
          expect(find.byType(ArmTicketShop), findsOneWidget);
          await check('5-shop');
          await tap('arm-buy-$three');
          expect(m.tickets.count, 0);
          await store.answer(three, PurchaseOutcome.purchased);
          await check('6-back');
          expect(find.byType(ArmBody), findsOneWidget);
          expect(m.tickets.count, 3);
          await tap('arm-go');
          await check('7-done');
          final p = c.game!.arms().single;
          expect((m.tickets.count, p.name, p.armSp, p.face, p.traits.join(',')), (2, 'Ken Mori', 'zai', 'ea_7', 'genius,eye'));
          c.closeSheet();
          await check('8-person');
          expect(find.text(tr('右腕')), findsWidgets);
          // 右腕が待っているとき
          c.backToSetup();
          c.startNew();
          c.tab = 'people';
          openArm(c);
          await check('9-waiting');
          expect(find.byKey(ValueKey('arm-wait-${p.arm}')), findsOneWidget);
          await t.pumpWidget(const SizedBox());
        });
      }
    }

    testWidgets('課金の無いとき（もとからの画面）は入口を出さない', (t) async {
      debugDefaultTargetPlatformOverride = null;
      final c = GameController(prefs: await SharedPreferences.getInstance(), newRandom: () => ParkMiller(77))
        ..game = world()
        ..tab = 'people';
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(QuadrillionApp(controller: c));
      expect(find.byKey(const ValueKey('arm-open')), findsNothing);
    });
  });
}
