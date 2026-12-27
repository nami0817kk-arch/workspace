// 天才チケット(消耗型。2026-12-27)。購入処理(StorePurchaseService)は本物を通し、
// 結果があとから届く偽の App Store につなぐ(docs/app-pitfalls.md 1・7番)。
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:baseball_manager/game/game.dart';
import 'package:baseball_manager/game/genius.dart';
import 'package:baseball_manager/game/high_start.dart';
import 'package:baseball_manager/game/player.dart';
import 'package:baseball_manager/game/skills.dart';
import 'package:baseball_manager/game/snapshot.dart';
import 'package:baseball_manager/game/traits.dart';
import 'package:baseball_manager/monetization/monetization.dart';
import 'package:baseball_manager/monetization/purchase_service.dart';
import 'package:baseball_manager/monetization/tickets.dart';
import 'package:baseball_manager/ui/app.dart';
import 'package:baseball_manager/ui/controller.dart';
import 'package:baseball_manager/ui/genius_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'store_purchase_test.dart' show FakeStoreKit, ads, boost, settle;

const one = 'baseball_manager_genius_ticket_1';
const three = 'baseball_manager_genius_ticket_3';
const _key = 'baseball_genius_ticket_v1';

/// 指定した鍵の書き込みだけを失敗させられる保存先。
class FlakyPrefs extends InMemorySharedPreferencesStore {
  FlakyPrefs() : super.empty();
  String? broken;
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      broken != null && key.contains(broken!)
          ? false
          : super.setValue(valueType, key, value);
}

/// アプリを開く(同じ端末で開き直すのも同じ)。
Future<Monetization> open(FakeStoreKit kit) async {
  // InAppPurchase.instance が本物の Android/iOS を登録しないようにする
  debugDefaultTargetPlatformOverride = TargetPlatform.linux;
  InAppPurchasePlatform.instance = kit;
  final store = StorePurchaseService();
  debugDefaultTargetPlatformOverride = null;
  final m = Monetization(await SharedPreferences.getInstance(), store: store);
  await m.start();
  return m;
}

/// ディスクに残っている枚数(読み直す)。
Future<int> onDisk() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return Tickets(p, key: _key).count;
}

Future<void> send(FakeStoreKit kit, String id, String? txId,
    {PurchaseStatus status = PurchaseStatus.purchased,
    bool revoked = false}) async {
  kit.send([
    PurchaseDetails(
      purchaseID: txId,
      productID: id,
      verificationData: PurchaseVerificationData(
          localVerificationData: jsonEncode({if (revoked) 'revocationDate': 1}),
          serverVerificationData: '',
          source: 'app_store'),
      transactionDate: '0',
      status: status,
    )..pendingCompletePurchase = status != PurchaseStatus.pending,
  ]);
  await settle();
}

List<String?> done(FakeStoreKit k) =>
    [for (final p in k.completed) p.purchaseID];

/// n 枚持った端末。
void have(int n) => SharedPreferences.setMockInitialValues({
      _key: jsonEncode({'n': n, 'g': <String>[]}),
    });

const birth = GeniusBirth(
  stars: 4,
  gifts: {Ability.power: 2, Ability.speed: -2},
  traits: {Trait.monster, Trait.ironWill, Trait.leader},
  weaknesses: {Skill.doublePlay},
);

Game _born(
        {String name = 'ハルト',
        Role role = Role.batter,
        GeniusBirth? genius,
        PlayerSnapshot? parent,
        required Random rng}) =>
    Game.newGame(
        name: name, role: role, genius: genius, parent: parent, rng: rng);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('買う', () {
    test('結果が届いてから枚数が増え、保存してから完了を返す', () async {
      final kit = FakeStoreKit();
      final m = await open(kit);
      final f = m.buyItem(three);
      await settle();
      expect(kit.buyCalls, [three]);
      expect(m.tickets.count, 0, reason: '結果が届く前に増えている');
      await send(kit, three, 'a');
      expect(await f, PurchaseOutcome.purchased);
      expect((m.tickets.count, await onDisk()), (3, 3));
      expect(done(kit), ['a']);
      expect((m.adFree, m.legacyBoost), (false, false));
      final g = m.buyItem(one);
      await settle();
      await send(kit, one, 'b');
      expect(await g, PurchaseOutcome.purchased);
      expect(m.tickets.count, 4);
    });

    test('2度押しでも1回しか買いに行かず、1度だけ増える', () async {
      final kit = FakeStoreKit();
      final m = await open(kit);
      final a = m.buyItem(one), b = m.buyItem(one);
      await settle();
      await send(kit, one, 'a');
      expect([await a, await b],
          [PurchaseOutcome.purchased, PurchaseOutcome.purchased]);
      expect(kit.buyCalls, [one]);
      expect(m.tickets.count, 1);
    });

    test('同じ取引が何度届いても(開き直しても)1度だけ数え、待っている買い物の結果にもしない', () async {
      final kit = FakeStoreKit();
      final m = await open(kit);
      await send(kit, one, 'a');
      await send(kit, one, 'a');
      expect(m.tickets.count, 1);
      m.store.dispose();

      final kit2 = FakeStoreKit();
      final m2 = await open(kit2);
      final f = m2.buyItem(one);
      var finished = false;
      unawaited(f.then((_) => finished = true));
      await settle();
      await send(kit2, one, 'a');
      expect((finished, m2.tickets.count), (false, 1));
      expect(done(kit2), ['a']);
      await send(kit2, one, 'b');
      expect(await f, PurchaseOutcome.purchased);
      expect(m2.tickets.count, 2);
    });

    test('承認待ちでは増えず、あとで承認されたら待ち手がいなくても増える', () async {
      final kit = FakeStoreKit();
      final m = await open(kit);
      final f = m.buyItem(one);
      await settle();
      await send(kit, one, null, status: PurchaseStatus.pending);
      expect(await f, PurchaseOutcome.pending);
      expect(m.tickets.count, 0);
      expect(kit.completed, isEmpty);
      await send(kit, one, 'a');
      expect(m.tickets.count, 1);
    });

    test('取りやめ・失敗では増えない', () async {
      final kit = FakeStoreKit();
      final m = await open(kit);
      for (final (s, o) in [
        (PurchaseStatus.canceled, PurchaseOutcome.canceled),
        (PurchaseStatus.error, PurchaseOutcome.failed),
      ]) {
        final f = m.buyItem(one);
        await settle();
        await send(kit, one, 'x', status: s);
        expect(await f, o);
      }
      expect((m.tickets.count, await onDisk()), (0, 0));
    });

    test('保存できなければ完了を返さず、次に開いたときに届き直して増える', () async {
      final disk = FlakyPrefs();
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = disk;
      addTearDown(SharedPreferences.resetStatic);
      final kit = FakeStoreKit();
      final m = await open(kit);
      disk.broken = _key;
      final f = m.buyItem(three);
      await settle();
      await send(kit, three, 'a');
      expect(await f, PurchaseOutcome.notSaved);
      expect(m.tickets.count, 0);
      expect(kit.completed, isEmpty);
      m.store.dispose();

      disk.broken = null;
      SharedPreferences.resetStatic();
      final kit2 = FakeStoreKit();
      final m2 = await open(kit2);
      expect(m2.tickets.count, 0);
      await send(kit2, three, 'a');
      expect(m2.tickets.count, 3);
      expect(done(kit2), ['a']);
    });

    test('返金は残りから引けるだけ引き、二度引かず、返金済みの取引は届き直しても増えない', () async {
      final kit = FakeStoreKit();
      final m = await open(kit);
      await send(kit, three, 'a');
      await send(kit, one, 'b');
      for (var i = 0; i < 2; i++) {
        await send(kit, three, 'a', revoked: true);
        expect(m.tickets.count, 1);
      }
      await send(kit, three, 'a');
      await send(kit, three, 'zzz', revoked: true); // 受け取っていない取引
      expect(m.tickets.count, 1);
      await m.tickets.use();
      await m.tickets.settle((_) async => true);
      await send(kit, one, 'b', revoked: true); // 使い終わったぶん
      expect(m.tickets.count, 0);
    });

    test('前からの2商品とは混ざらない(買う・返金・復元)', () async {
      final kit = FakeStoreKit();
      final m = await open(kit);
      await send(kit, ads, 'ads');
      await send(kit, boost, 'boost');
      expect((m.adFree, m.legacyBoost, m.tickets.count), (true, true, 0));
      await send(kit, one, 'a');
      await send(kit, one, 'a', revoked: true);
      expect((m.adFree, m.legacyBoost, m.tickets.count), (true, true, 0));
      // 復元を待っている間にチケットが届いても、「復元できた」とは返さない
      kit.onRestore = () => [];
      final r = m.store.restore();
      await settle();
      await send(kit, one, 'c');
      expect(await r, PurchaseOutcome.unavailable);
      expect(m.tickets.count, 1);
    });
  });

  group('使う', () {
    Future<GameController> app(int n) async {
      have(n);
      final c =
          GameController(rng: Random(3), money: await open(FakeStoreKit()));
      await c.loadSaved();
      return c;
    }

    /// 同じ端末で開き直す。
    Future<GameController> reopen() async {
      final c =
          GameController(rng: Random(4), money: await open(FakeStoreKit()));
      await c.loadSaved();
      return c;
    }

    test('チケットが無ければ始まらない', () async {
      final c = await app(0);
      expect(await c.startGenius('ハルト', Role.batter, birth), isFalse);
      expect(c.game, isNull);
    });

    test('始めたときに1枚だけ減り(2度押しても)、決めたとおりに生まれ、開き直しても同じ', () async {
      final c = await app(2);
      final r = await Future.wait([
        c.startGenius('ハルト', Role.batter, birth),
        c.startGenius('ハルト', Role.batter, birth),
      ]);
      expect(r, [true, false]);
      expect((c.money!.tickets.count, await onDisk()), (1, 1));
      void check(Player p) {
        expect((p.name, p.potential), ('ハルト', 72));
        expect(p.traits, birth.traits);
        expect(p.gifts, birth.giftsFor(Role.batter));
        expect(p.skills, birth.weaknesses);
      }

      check(c.game!.player);
      await settle();
      final again = await reopen();
      check(again.game!.player);
      expect(again.money!.tickets.count, 1);
    });

    test('使った直後(選手を保存する前)に落ちたら、次に開いたときに1枚戻る', () async {
      final c = await app(1);
      expect(await c.money!.tickets.use(), isNotNull);
      expect(await onDisk(), 0);
      expect((await reopen()).money!.tickets.count, 1);
      expect(await onDisk(), 1);
    });

    test('選手を保存した直後(片付ける前)に落ちたら、戻らず、選手は残る', () async {
      final c = await app(1);
      final token = await c.money!.tickets.use();
      final g = _born(name: 'ハルト', genius: birth, rng: Random(1))
        ..ticket = token;
      await SaveStore().save(g.toJson());
      final again = await reopen();
      expect(again.money!.tickets.count, 0);
      expect(again.game!.player.name, 'ハルト');
    });

    test('選手を保存できなければ、減らず、前の状態のまま。直ればもう一度始められる', () async {
      final disk = FlakyPrefs();
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = disk;
      addTearDown(SharedPreferences.resetStatic);
      final kit = FakeStoreKit();
      final m = await open(kit);
      await send(kit, one, 'a');
      final c = GameController(rng: Random(3), money: m);
      disk.broken = saveKey;
      expect(await c.startGenius('ハルト', Role.batter, birth), isFalse);
      expect((c.game, m.tickets.count, await onDisk()), (null, 1, 1));
      // 枚数を保存できないときも、始まらず減らない
      disk.broken = _key;
      expect(await c.startGenius('ハルト', Role.batter, birth), isFalse);
      expect((c.game, m.tickets.count), (null, 1));
      disk.broken = null;
      expect(await c.startGenius('ハルト', Role.batter, birth), isTrue);
      expect((m.tickets.count, await onDisk()), (0, 0));
    });

    test('育成中の選手がいる間は使えない。データを全部消してもチケットは残る', () async {
      final c = await app(1);
      c.newGame('レン', Role.batter);
      expect(await c.startGenius('ハルト', Role.batter, birth), isFalse);
      expect(c.game!.player.name, 'レン');
      expect(c.money!.tickets.count, 1);
      await c.eraseAll();
      expect(await onDisk(), 1);
    });
  });

  group('決めたとおりに生まれる', () {
    test('投手・★の段階・当てはまらない弱点は付かない', () {
      for (var s = 1; s <= 5; s++) {
        final p = _born(
                role: Role.pitcher,
                genius: birth.copyWith(stars: s),
                rng: Random(s))
            .player;
        expect(p.potential, GeniusBirth.potentials[s - 1]);
        expect(p.skills, isEmpty, reason: '打者の弱点は投手に付かない');
        expect(p.traits, birth.traits);
      }
      final plain = _born(genius: const GeniusBirth(), rng: Random(1)).player;
      expect(plain.traits, isEmpty);
      expect(plain.skills, isEmpty);
    });

    test('二世でも決めたものが勝ち、親の子として生まれる', () {
      final parent = PlayerSnapshot.fromGame(_born(
          name: '親',
          genius: const GeniusBirth(traits: {Trait.genius}),
          rng: Random(2)));
      for (var s = 0; s < 30; s++) {
        final g = _born(genius: birth, parent: parent, rng: Random(s));
        expect(g.parentName, '親');
        expect(g.player.potential, 72);
        expect(g.player.traits, birth.traits);
        expect(g.player.gifts, birth.giftsFor(Role.batter));
      }
    });

    test('高校1年の春からでも、決めた特性は残る', () {
      for (var s = 0; s < 20; s++) {
        final g = _born(genius: birth, rng: Random(s));
        raiseToHighSchool(g, const HighStart());
        expect(g.player.age, greaterThanOrEqualTo(15));
        expect(g.player.traits, containsAll(birth.traits));
      }
    });

    test('一緒に持てない特性・4つめは足せない', () {
      const b = GeniusBirth(traits: {Trait.monster});
      expect(b.traitBlock(Trait.earlyBloomer), contains(Trait.monster.label));
      expect(birth.traitBlock(Trait.hardWorker), contains('3つ'));
      expect(const GeniusBirth().traitBlock(Trait.monster), isNull);
    });

    test('印の無い古いセーブも読め、ふつうの選手のセーブは変わらない', () {
      final j = _born(rng: Random(1)).toJson();
      expect(j.containsKey('ticket'), isFalse);
      expect(Game.fromJson(j, Random(1)).ticket, isNull);
    });
  });

  group('画面', () {
    Future<void> tap(WidgetTester t, Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    testWidgets('無料で最後まで作れて、始めるときに初めて値段が出る。買って始められる', (t) async {
      t.view.physicalSize = const Size(500, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final kit = FakeStoreKit();
      late Monetization m;
      await t.runAsync(() async => m = await open(kit));
      final c = GameController(rng: Random(4), money: m);
      await t.pumpWidget(BaseballManagerApp(controller: c));
      await t.pumpAndSettle();
      await tap(t, find.byKey(const Key('genius-open')));
      expect(find.text('チケット 0枚'), findsOneWidget);
      expect(find.text('天才チケット'), findsNothing, reason: '買う画面を勝手に出さない');

      await t.enterText(find.byKey(const Key('genius-name')), 'ソラ');
      await tap(t, find.byTooltip('全体の才能 ★4'));
      await tap(t, find.byTooltip('パワー ★5'));
      await tap(t, find.byKey(const Key('genius-add-trait')));
      await tap(t, find.byKey(const Key('genius-pick-monster')));
      await tap(t, find.byKey(const Key('genius-weak-doublePlay')));

      final start = find.byKey(const Key('genius-start'));
      await tap(t, start);
      expect(find.byKey(const Key('buy-$one')), findsOneWidget);
      await t.tap(find.byKey(const Key('buy-$three')));
      await t.pump();
      await t.runAsync(() => send(kit, three, 'a'));
      await t.pumpAndSettle();
      expect(find.text('チケット 3枚'), findsOneWidget);
      expect(c.game, isNull, reason: '買っただけで始まらない');

      await tap(t, start);
      await t.tap(find.text('まだ選ぶ'));
      await t.pumpAndSettle();
      expect(m.tickets.count, 3);
      await tap(t, start);
      await t.tap(find.byKey(const Key('genius-confirm')));
      await t.runAsync(settle);
      await t.pumpAndSettle();
      expect(find.byType(GeniusScreen), findsNothing);
      final p = c.game!.player;
      expect((p.name, p.potential, p.gifts[Ability.power]), ('ソラ', 72, 2));
      expect(p.traits, {Trait.monster});
      expect(p.skills, {Skill.doublePlay});
      expect(m.tickets.count, 2);
      expect(t.takeException(), isNull);
    });

    testWidgets('買う画面: 取りやめは何も言わず、承認待ち・失敗は文で伝える', (t) async {
      final kit = FakeStoreKit();
      late Monetization m;
      await t.runAsync(() async => m = await open(kit));
      final c = GameController(rng: Random(4), money: m);
      await t.pumpWidget(MaterialApp(home: GeniusScreen(controller: c)));
      await t.pumpAndSettle();
      await tap(t, find.byKey(const Key('genius-start')));
      for (final (s, words) in [
        (PurchaseStatus.canceled, null),
        (PurchaseStatus.pending, '承認を待っています'),
        (PurchaseStatus.error, '購入できませんでした'),
      ]) {
        await tap(t, find.byKey(const Key('buy-$one')));
        await t.runAsync(() => send(kit, one, 'x', status: s));
        await t.pumpAndSettle();
        final msg = find.byKey(const Key('ticket-message'));
        words == null
            ? expect(msg, findsNothing)
            : expect(t.widget<Text>(msg).data, contains(words));
      }
      expect(m.tickets.count, 0);
    });

    testWidgets('引退のあとからも始められる。育成中と課金の無い版には入口が無い', (t) async {
      t.view.physicalSize = const Size(500, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      have(1);
      late Monetization m;
      await t.runAsync(() async => m = await open(FakeStoreKit()));
      final g = _born(name: '先代', rng: Random(1));
      while (g.phase != Phase.pathChoice && g.phase != Phase.retired) {
        g.pendingClutch != null
            ? g.autoClutch()
            : g.phase == Phase.event
                ? g.resolveEvent(0)
                : g.choose(recommendedPlan(g), Ability.power);
      }
      if (g.phase == Phase.pathChoice) g.giveUp();
      expect(g.phase, Phase.retired);
      final c = GameController(rng: Random(4), money: m)..adopt(g);
      await t.pumpWidget(BaseballManagerApp(controller: c));
      await t.pumpAndSettle();
      while (find.byKey(const Key('milestone-ok')).evaluate().isNotEmpty) {
        await tap(t, find.byKey(const Key('milestone-ok')));
      }
      await tap(t, find.byKey(const Key('genius-again')));
      await tap(t, find.byKey(const Key('genius-start')));
      await t.tap(find.byKey(const Key('genius-confirm')));
      await t.runAsync(settle);
      await t.pumpAndSettle();
      expect(c.game!.phase, isNot(Phase.retired));
      expect(c.game!.player.potential, 90);
      expect(m.tickets.count, 0);
      expect(find.byKey(const Key('genius-again')), findsNothing);

      final free = GameController(rng: Random(5));
      await t.pumpWidget(
          BaseballManagerApp(key: const Key('free'), controller: free));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('genius-open')), findsNothing);
    });

    testWidgets('幅320・文字1.6倍でも溢れない', (t) async {
      t.view.physicalSize = const Size(320, 900);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final kit = FakeStoreKit();
      late Monetization m;
      await t.runAsync(() async => m = await open(kit));
      final c = GameController(rng: Random(4), money: m);
      await t.pumpWidget(BaseballManagerApp(controller: c));
      await t.pumpAndSettle();
      final entry = find.byKey(const Key('genius-open'));
      await t.scrollUntilVisible(entry, 200,
          scrollable: find.byType(Scrollable).first);
      await tap(t, entry);
      for (final role in ['投手', '打者']) {
        await tap(t, find.text(role).last);
        final list = find.descendant(
            of: find.byType(GeniusScreen), matching: find.byType(ListView));
        for (var i = 0; i < 12; i++) {
          await t.drag(list, const Offset(0, -500));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull, reason: role);
        for (var i = 0; i < 12; i++) {
          await t.drag(list, const Offset(0, 500));
          await t.pumpAndSettle();
        }
      }
      await tap(t, find.byKey(const Key('genius-start')));
      expect(find.byKey(const Key('buy-$one')), findsOneWidget);
      expect(t.takeException(), isNull, reason: '買う画面');
    });
  });
}
