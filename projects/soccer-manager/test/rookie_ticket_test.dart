// 新人選手チケット(消耗型。2026-12-27 決定)。購入は本物の StorePurchaseService を
// 偽の App Store につなぐ。使うところは、途中で落ちた・保存できなかったときに
// 減らないこと、迎えた子が必ず入り、オーナーが売る以外で出ていかないことを見る。
// ignore_for_file: depend_on_referenced_packages, invalid_use_of_visible_for_testing_member
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soccer_manager/l10n/app_localizations.dart';
import 'package:soccer_manager/l10n/tr.dart';
import 'package:soccer_manager/logic/contract_engine.dart';
import 'package:soccer_manager/logic/pre_contract_engine.dart';
import 'package:soccer_manager/logic/rookie_engine.dart';
import 'package:soccer_manager/logic/youth_departure_engine.dart';
import 'package:soccer_manager/main.dart';
import 'package:soccer_manager/models/attributes.dart';
import 'package:soccer_manager/models/contract_negotiation.dart';
import 'package:soccer_manager/models/league_theme.dart';
import 'package:soccer_manager/models/owner_event.dart';
import 'package:soccer_manager/models/player.dart';
import 'package:soccer_manager/models/player_stub.dart';
import 'package:soccer_manager/models/rookie_plan.dart';
import 'package:soccer_manager/models/save_game.dart';
import 'package:soccer_manager/monetization/ad_service.dart';
import 'package:soccer_manager/monetization/monetization_controller.dart';
import 'package:soccer_manager/monetization/purchase_service.dart';
import 'package:soccer_manager/monetization/tickets.dart';
import 'package:soccer_manager/screens/youth_intake_screen.dart';
import 'package:soccer_manager/screens/youth_screen.dart';
import 'package:soccer_manager/state/game_state.dart';
import 'package:soccer_manager/state/save_store.dart';
import 'package:soccer_manager/state/settings_controller.dart';

import 'support/app_fonts.dart';
import 'support/fake_store_kit.dart';

const _key = 'monetization.rookieTickets';

/// 書けなく・読めなくできる、メモリの置き場。
class FlakyStore implements SaveStore {
  final data = <String, String>{};
  bool broken = false, unreadable = false;

  @override
  Future<String?> read(String key) async =>
      unreadable ? throw StateError('read') : data[key];

  @override
  Future<void> write(String key, String value) async {
    if (broken) throw StateError('full');
    data[key] = value;
  }

  @override
  Future<void> remove(String key) async => data.remove(key);
}

Future<(MonetizationController, FakeStoreKit)> openStore() async {
  final kit = FakeStoreKit();
  InAppPurchasePlatform.instance = kit;
  final money = MonetizationController(
      adService: NoOpAdService(), purchases: StorePurchaseService());
  await money.initialize();
  addTearDown(money.dispose);
  return (money, kit);
}

void have(int n) => SharedPreferences.setMockInitialValues({
      _key: jsonEncode({'n': n, 'g': <String>[]}),
    });

Future<Tickets> tickets() async =>
    Tickets(await SharedPreferences.getInstance(), key: _key);

Future<int> onDisk() async => (await tickets()).count;

RookiePlan plan([String name = '黒田 実']) => RookiePlan(
      name: name,
      position: Position.aml,
      leftFooted: true,
      height: 172,
      strength: RookieStrength.dribbling,
      potential: 99,
      personality: PlayerPersonality.ambitious,
      traits: [
        PlayerTrait.silkyDribbler,
        PlayerTrait.homeBoy,
        PlayerTrait.wonderkid
      ],
    );

Player? made(GameState g) => [
      ...g.save!.youthProspects,
      ...g.userTeam.players,
    ].where((p) => p.made != null).firstOrNull;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadAppFonts();
    // 最初の1回だけ端末用の実装が入るので、先に済ませて偽物を守る。
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    debugDefaultTargetPlatformOverride = null;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(SaveStore.debugReset);

  group('買う', () {
    test('届いてから増え、保存してから完了を返す。広告は消えない', () async {
      final (m, kit) = await openStore();
      final f = m.ticketStore!.buyTicket(ticketThree);
      await FakeStoreKit.flush();
      expect((kit.buyCalls.single, m.tickets!.count), (ticketThree, 0));
      await kit.send(ticketThree, 'a');
      expect(await f, PurchaseOutcome.purchased);
      expect((m.tickets!.count, await onDisk(), m.isSupporter), (3, 3, false));
      expect(kit.completed, ['a']);
    });

    test('2度押しでも1回しか買いに行かない', () async {
      final (m, kit) = await openStore();
      final both = [
        m.ticketStore!.buyTicket(ticketOne),
        m.ticketStore!.buyTicket(ticketOne)
      ];
      await FakeStoreKit.flush();
      await kit.send(ticketOne, 'a');
      expect(await Future.wait(both),
          [PurchaseOutcome.purchased, PurchaseOutcome.purchased]);
      expect((kit.buyCalls.length, m.tickets!.count), (1, 1));
    });

    test('同じ取引は何度届いても、開き直しても1度だけ', () async {
      final (m, kit) = await openStore();
      kit.sendAll([kit.tx(ticketOne, 'a'), kit.tx(ticketOne, 'a')]);
      await kit.send(ticketOne, 'a');
      expect((m.tickets!.count, await onDisk()), (1, 1));
      final (m2, kit2) = await openStore();
      var done = false;
      final f = m2.ticketStore!.buyTicket(ticketOne);
      unawaited(f.then((_) => done = true));
      await FakeStoreKit.flush();
      await kit2.send(ticketOne, 'a');
      expect((done, m2.tickets!.count, kit2.completed.join()), (false, 1, 'a'),
          reason: '届き直しを、いま待っている買い物の結果にしている');
      await kit2.send(ticketOne, 'b');
      expect(await f, PurchaseOutcome.purchased);
      expect(m2.tickets!.count, 2);
    });

    test('承認待ちでは増えず、後で承認されたら待つ人がいなくても増える', () async {
      final (m, kit) = await openStore();
      final f = m.ticketStore!.buyTicket(ticketOne);
      await FakeStoreKit.flush();
      await kit.send(ticketOne, null, status: PurchaseStatus.pending);
      expect(await f, PurchaseOutcome.pending);
      expect((m.tickets!.count, kit.completed.length), (0, 0));
      await kit.send(ticketOne, 'a');
      expect(m.tickets!.count, 1);
    });

    test('取りやめ・失敗のときは増えず、そのあとまた買える', () async {
      final (m, kit) = await openStore();
      Future<PurchaseOutcome> buy([FutureOr<void> Function()? then]) async {
        final f = m.ticketStore!.buyTicket(ticketOne);
        await FakeStoreKit.flush();
        await then?.call();
        return f.timeout(const Duration(seconds: 1));
      }

      expect(
          await buy(
              () => kit.send(ticketOne, 'x', status: PurchaseStatus.canceled)),
          PurchaseOutcome.canceled);
      expect(
          await buy(
              () => kit.send(ticketOne, 'x', status: PurchaseStatus.error)),
          PurchaseOutcome.failed);
      expect(await buy(kit.fail), PurchaseOutcome.failed);
      kit.starts = false;
      expect(await buy(), PurchaseOutcome.failed);
      kit.starts = true;
      kit.buyThrows = Exception('PlatformException(userCancelled)');
      expect(await buy(), PurchaseOutcome.canceled);
      kit.buyThrows = null;
      expect((m.tickets!.count, await onDisk()), (0, 0));
      expect(
          await buy(() => kit.send(ticketOne, 'a')), PurchaseOutcome.purchased);
      expect(m.tickets!.count, 1);
    });

    test('起動時につながらなくても、つながれば値段が出て買える', () async {
      final kit = FakeStoreKit()..offline = true;
      InAppPurchasePlatform.instance = kit;
      final store = StorePurchaseService();
      await store.initialize();
      addTearDown(store.dispose);
      expect(await store.ticketPrice(ticketOne), isNull);
      expect(await store.buyTicket(ticketOne), PurchaseOutcome.unavailable);
      kit.offline = false;
      expect(await store.ticketPrice(ticketOne), '¥300');
    });

    test('商品を取りに行っている間に届いた購入も、買えたと返す', () async {
      final kit = FakeStoreKit();
      InAppPurchasePlatform.instance = kit;
      final store = StorePurchaseService();
      final t = await tickets();
      store.onTicket = (n, id, {required revoked}) => t.grant(n, id);
      await store.initialize();
      addTearDown(store.dispose);
      kit.onQuery = () => kit.send(ticketOne, 'a');
      expect(await store.buyTicket(ticketOne), PurchaseOutcome.purchased);
      expect((kit.buyCalls.length, t.count), (0, 1));
    });

    test('保存できなければ完了を返さず「保存できなかった」と返す', () async {
      final kit = FakeStoreKit();
      InAppPurchasePlatform.instance = kit;
      final store = StorePurchaseService()
        ..onTicket = (n, id, {required revoked}) => throw StateError('full');
      await store.initialize();
      addTearDown(store.dispose);
      final f = store.buyTicket(ticketOne);
      await FakeStoreKit.flush();
      await kit.send(ticketOne, 'a');
      expect(await f, PurchaseOutcome.notSaved);
      expect(kit.completed, isEmpty);
    });

    test('返金は残りから引けるだけ引き、二度引かず、届き直しても増えない', () async {
      final (m, kit) = await openStore();
      await kit.send(ticketThree, 'a');
      await kit.send(ticketOne, 'b');
      for (var i = 0; i < 2; i++) {
        await kit.send(ticketThree, 'a', revoked: true);
        expect(m.tickets!.count, 1);
      }
      await kit.send(ticketThree, 'a');
      await kit.send(ticketThree, 'zzz', revoked: true); // 受け取っていない取引
      expect((m.tickets!.count, await onDisk()), (1, 1));
    });

    test('広告を消す・資金パックと混ざらない', () async {
      final (m, kit) = await openStore();
      await kit.send(PurchaseService.supporterProductId, 'ads');
      expect((m.isSupporter, m.tickets!.count), (true, 0));
      await kit.send(ticketOne, 'a');
      await kit.send(ticketOne, 'a', revoked: true);
      expect((m.isSupporter, m.tickets!.count, m.undeliveredFundsPacks.length),
          (true, 0, 0));
    });
  });

  group('使う', () {
    test('1枚だけ減り(2度押しても)、開き直しても残る。2人目は送れない', () async {
      have(2);
      final t = await tickets();
      final g = GameState();
      await g.startNewGame('テストFC');
      final r = await Future.wait(
          [g.sendRookie(plan(), t), g.sendRookie(plan(), t)]);
      expect(r.where((x) => x == RookieResult.ok).length, 1);
      expect((t.count, await onDisk()), (1, 1));

      final g2 = GameState();
      await g2.init();
      expect(g2.waitingRookies.single.toJson()..remove('mt'),
          plan().toJson()..remove('mt'));
      expect(await g2.sendRookie(plan('もう 一人'), t), RookieResult.full);
      expect(t.count, 1);
    });

    test('チケットなし・名前なし・長すぎは減らない', () async {
      final g = GameState();
      await g.startNewGame('テストFC');
      expect(
          await g.sendRookie(plan(), await tickets()), RookieResult.noTicket);
      have(1);
      final t = await tickets();
      for (final name in ['', '  ', 'あ' * 13]) {
        expect(await g.sendRookie(plan(name), t), isNot(RookieResult.ok));
      }
      expect((t.count, g.waitingRookies.length), (1, 0));
    });

    test('セーブに書けなければ、チケットは戻り、子も入らない', () async {
      final store = FlakyStore();
      SaveStore.debugOverride = store;
      have(1);
      final t = await tickets();
      final g = GameState();
      await g.startNewGame('テストFC');
      await g.debugPersistNow();
      store.broken = true;
      expect(await g.sendRookie(plan(), t), RookieResult.notSaved);
      expect((t.count, await onDisk(), g.waitingRookies.length), (1, 1, 0));
      store.broken = false;
      expect(await g.sendRookie(plan(), t), RookieResult.ok);
      expect((t.count, g.waitingRookies.length), (0, 1));
    });

    test('読めなくて確かめられないときも、チケットと子の片方だけにならない', () async {
      final store = FlakyStore();
      SaveStore.debugOverride = store;
      have(1);
      final t = await tickets();
      final g = GameState();
      await g.startNewGame('テストFC');
      store.unreadable = true;
      expect(await g.sendRookie(plan(), t), RookieResult.notSaved);
      store.unreadable = false;
      await t.settle(g.isRookieSaved);
      expect((t.count, g.waitingRookies.length), (0, 1));
    });

    test('減らした直後に落ちたら戻り、セーブした後に落ちたら戻らない', () async {
      have(2);
      final g = GameState();
      await g.startNewGame('テストFC');
      await g.debugPersistNow();
      await (await tickets()).use(); // ここで落ちた
      var t = await tickets();
      expect(t.count, 1);
      await t.settle(g.isRookieSaved);
      expect((t.count, await onDisk()), (2, 2));

      final token = await t.use();
      g.save!.rookies.add(plan()..token = token!);
      await g.debugPersistNow(); // ここで落ちた
      t = await tickets();
      final g2 = GameState(); // どのセーブも開いていなくても分かる
      await t.settle(g2.isRookieSaved);
      expect((t.count, await onDisk()), (1, 1));
    });

    test('加入するまでは、何度でも無料で直せる', () async {
      have(1);
      final t = await tickets();
      final g = GameState();
      await g.startNewGame('テストFC');
      await g.sendRookie(plan(), t);
      final edit = g.waitingRookies.single.copy()
        ..name = '白石 進'
        ..height = 190;
      expect(await g.editRookie(edit), isTrue);
      expect(await g.editRookie(edit.copy()..name = ''), isFalse);
      final g2 = GameState();
      await g2.init();
      final r = g2.waitingRookies.single;
      expect((r.name, r.height, await onDisk()), ('白石 進', 190, 0));
    });
  });

  group('加入', () {
    Future<GameState> withRookie() async {
      have(1);
      final g = GameState();
      await g.startNewGame('テストFC');
      expect(await g.sendRookie(plan(), await tickets()), RookieResult.ok);
      return g;
    }

    test('次の新人の加入で、枠が満員でもユースに入る。力は同じ年の一番良い子', () async {
      final g = await withRookie();
      while (g.youthPlacesUsed < g.maxYouthProspects) {
        g.save!.youthProspects
            .add(RookieEngine.create(plan(), overall: 40)..made = null);
      }
      await g.startNextSeason();
      final p = made(g)!;
      expect(g.save!.youthProspects, contains(p));
      expect(g.youthPlacesUsed, g.save!.youthProspects.length - 1);
      expect(p.overall,
          g.save!.pendingYouthIntake.map((x) => x.overall).reduce(max));
      expect(
          (p.name, p.age, p.position, p.potential, p.personality, p.trait),
          (
            '黒田 実',
            RookiePlan.age,
            Position.aml,
            99,
            PlayerPersonality.ambitious,
            PlayerTrait.silkyDribbler
          ));
      expect(p.traitList.length, 3);
      expect(g.waitingRookies, isEmpty);

      // 読み直しても同じ。名前は付け替えられない。
      await g.debugPersistNow();
      final g2 = GameState();
      await g2.init();
      final q = made(g2)!;
      expect(jsonEncode(q.toJson()), jsonEncode(p.toJson()));

      // 昇格しても、次の年も名前と特徴が残る。もう1人は入らない。
      g2.save!.budget += 100000000;
      expect(await g2.promoteYouthProspect(q.id), isTrue,
          reason: g2.lastSigningBlockReason);
      await g2.startNextSeason();
      expect(made(g2)!.name, '黒田 実');
      expect(g2.userTeam.players.where((x) => x.made != null).length, 1);
      expect(g2.save!.youthProspects.where((x) => x.made != null), isEmpty);
    });

    test('控えに戻しても、後から使ったチケットの子は次の加入に入る', () async {
      have(2);
      final t = await tickets();
      final g = GameState();
      await g.startNewGame('テストFC');
      await g.saveRestorePoint();
      await g.sendRookie(plan(), t);
      await g.startNextSeason();
      expect(made(g), isNotNull);
      expect(await g.restoreFromRestorePoint(), isTrue);
      expect((made(g), g.waitingRookies.single.name), (null, '黒田 実'));
      // 控えに居る子は二重にならない。
      await g.saveRestorePoint();
      await g.restoreFromRestorePoint();
      expect(g.save!.rookies.length, 1);
      await g.startNextSeason();
      expect(g.save!.youthProspects.where((p) => p.made != null).length, 1);
    });

    for (final abroad in [false, true]) {
      test('クラブを買い直しても、ついてくる(別の国: $abroad)', () async {
        final g = await withRookie();
        await g.startNextSeason();
        final youth = made(g)!;
        final pro =
            RookieEngine.create(plan('白石 進')..token = 'x', overall: 60);
        final old = g.userTeam..players.add(pro);
        g.save!.rookies.add(plan('次 の子')..token = 'y');
        g.save!.budget = g.fundsExhaustedLine - 5000;
        g.save!.consecutiveNegativeBudgetWeeks = 12;
        expect(
            abroad
                ? await g.buyClubInCountry(LeagueTheme.values
                    .firstWhere((t) => t != g.currentLeagueTheme))
                : await g.buyClub(g.buyoutCandidates.first.id),
            isTrue);
        expect(g.userTeam.players.map((p) => p.id), contains(pro.id));
        expect(g.save!.youthProspects.map((p) => p.id), [youth.id]);
        expect(old.players.map((p) => p.id), isNot(contains(pro.id)));
        expect(old.players.length, greaterThanOrEqualTo(minSquadSize));
        expect(g.waitingRookies.single.name, '次 の子');
        expect(pro.name, '白石 進');
        expect(g.save!.allPlayers.where((p) => p.id == pro.id).length, 1);
      });
    }

    test('古いセーブは、作った若手なしで読める', () async {
      final g = GameState();
      await g.startNewGame('テストFC');
      final json = g.save!.toJson();
      expect(json.containsKey('rookies'), isFalse);
      expect(
          SaveGame.fromJson(
                  jsonDecode(jsonEncode(json)) as Map<String, dynamic>)
              .rookies,
          isEmpty);
    });
  });

  group('出ていかない', () {
    Player star() => RookieEngine.create(plan(), overall: 60);

    test('移籍を求めず、ユースからも去らない', () {
      final p = star()
        ..happiness = 0
        ..promiseBroken = true
        ..age = 25;
      expect(p.wantsTransfer, isFalse);
      expect(YouthDepartureEngine.isAtRisk(p), isFalse);
      expect(
          YouthDepartureEngine.weeklyDepartureChance(p, facilityLevel: 0), 0);
    });

    test('契約は切れずに延び、引き抜き・給料の未払い・事件でも出ていかない', () async {
      final g = GameState();
      await g.startNewGame('テストFC');
      final p = star()
        ..wage = 99999999
        ..contractEndYear = Player.contractClockYear - 1;
      g.userTeam.players
        ..clear()
        ..add(p);
      final r = ContractEngine.advanceSeason(g.userTeam);
      expect((r.expired.length, r.nearingExpiry.length), (0, 0));
      expect(p.contractEndYear, Player.contractClockYear);
      for (var i = 0; i < 200; i++) {
        expect(ContractEngine.unpaidWageWalkouts(g.userTeam, 99, Random(i)),
            isEmpty);
        expect(
            PreContractEngine.poachFromUser(
                g.userTeam, g.save!.league.teams, Random(i),
                today: DateTime(p.contractEndYear, 3, 1), weeks: 20),
            isEmpty);
      }
      expect(g.ownerEventCanHappen(OwnerEventKind.transferDemand), isFalse);
      g.save!.youthProspects = [star()];
      expect(g.ownerEventCanHappen(OwnerEventKind.youthPoach), isFalse);
    });

    test('更新の交渉は、何度低く出しても席を立たない', () async {
      final g = GameState();
      await g.startNewGame('テストFC');
      final p = star();
      g.userTeam.players.add(p);
      g.startContractNegotiation(p.id);
      for (var i = 0; i < 6; i++) {
        expect(await g.offerContractWage(1), ContractOfferResult.countered);
      }
      g.save!.budget = 1 << 40;
      expect(
          await g.offerContractWage(g.pendingContractNegotiation!.counterWage),
          ContractOfferResult.accepted);
    });
  });

  group('作ったとおり', () {
    test('同じ形になり、得意・身長・利き足が能力に出る。総合力は変わらない', () {
      int at(RookiePlan p, String k) =>
          RookieEngine.create(p, overall: 60).attributeValue(k);
      expect(RookieEngine.create(plan(), overall: 60).attributes,
          RookieEngine.create(plan(), overall: 60).attributes);
      final tall = plan()..height = 200;
      expect(at(tall, AttributeKeys.jumpingReach),
          greaterThan(at(plan(), AttributeKeys.jumpingReach)));
      expect(at(tall, AttributeKeys.agility),
          lessThan(at(plan(), AttributeKeys.agility)));
      final right = plan()..leftFooted = false;
      expect(at(plan(), AttributeKeys.crossing),
          greaterThan(at(right, AttributeKeys.crossing)));
      final fast = plan()..strength = RookieStrength.speed;
      expect(at(fast, AttributeKeys.pace),
          greaterThan(at(plan(), AttributeKeys.pace)));
      for (final position in Position.values) {
        for (final s in RookieStrength.choicesFor(position)) {
          for (final overall in [35, 60, 75]) {
            final p = RookieEngine.create(
                plan()
                  ..position = position
                  ..strength = s
                  ..potential = 70,
                overall: overall);
            expect(p.overall, min(overall, 70), reason: '$position $s');
          }
        }
      }
    });

    test('売った後の軽い保存でも、名前・特徴・得意が残る', () {
      final p = RookieEngine.create(plan()..token = 't', overall: 70);
      final q = PlayerStub.decode(
          jsonDecode(jsonEncode(PlayerStub.encode(p))) as List);
      expect(q.made!.toJson(), p.made!.toJson());
      expect((q.name, q.overall, q.traitList.length), (p.name, 70, 3));
    });

    test('壊れた値は選べる値に直る', () {
      final p = RookiePlan.fromJson({
        'n': 3,
        'p': 'gk',
        's': 'shooting',
        'h': 999,
        'pot': 1000,
        't': [
          'homeBoy',
          'homeBoy',
          'x',
          'roadWarrior',
          'rainMaster',
          'clockwork'
        ],
      })!;
      expect(
          (p.name, p.strength.forKeeper, p.height, p.potential, p.traits.length),
          ('', true, RookiePlan.maxHeight, 99, 3));
      expect(RookiePlan.fromJson('x'), isNull);
    });
  });

  // 小さい横画面・iPad・文字1.3倍・日英で、はみ出さずに最後まで操作できる。
  for (final size in const [Size(667, 375), Size(1032, 1376)]) {
    for (final language in [AppLanguage.japanese, AppLanguage.english]) {
      testWidgets('画面: 入口→作る→買う→迎える ($size ${language.name})', (tester) async {
        addTearDown(tester.view.reset);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        late SettingsController settings;
        late MonetizationController money;
        late FakeStoreKit kit;
        late GameState game;
        await tester.runAsync(() async {
          settings = SettingsController();
          await settings.init();
          kit = FakeStoreKit();
          InAppPurchasePlatform.instance = kit;
          money = MonetizationController(
              adService: NoOpAdService(), purchases: StorePurchaseService());
          await money.initialize();
          game = GameState();
          await game.startNewGame('Test FC');
        });
        Tr.language = language;
        addTearDown(() => Tr.language = AppLanguage.system);
        Future<void> pump(Widget home) => tester.pumpWidget(MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: settings),
                ChangeNotifierProvider.value(value: money),
                ChangeNotifierProvider.value(value: game),
              ],
              child: MaterialApp(
                key: UniqueKey(),
                theme: const SoccerManagerApp()
                    .buildTheme(Brightness.light, boldText: false),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      textScaler: const TextScaler.linear(
                          SettingsController.maxTextScale)),
                  child: child!,
                ),
                home: home,
              ),
            ));
        Finder key(String k) => find.byKey(ValueKey(k));

        await pump(const YouthScreen(section: YouthSection.team));
        await tester.scrollUntilVisible(key('rookie-open'), 200,
            scrollable: find.byType(Scrollable).first);
        await pump(const YouthIntakeScreen());
        await tester.tap(key('rookie-open'));
        await tester.pumpAndSettle();

        // 名前が無ければ、買う前に理由が出る。
        await tester.tap(key('rookie-go'));
        await tester.pumpAndSettle();
        expect(key('rookie-error'), findsOneWidget);
        await tester.enterText(key('rookie-name'), 'Ken Kuroda');
        await tester.pump();
        final list = find
            .descendant(
                of: key('rookie-choices'), matching: find.byType(Scrollable))
            .first;
        for (final k in [
          'rookie-pos-gk',
          'rookie-left-true',
          'rookie-strength-crosses',
          'rookie-potential-90',
          'rookie-personality-loyal',
          'rookie-trait-calmHead',
          'rookie-trait-homeBoy',
          'rookie-trait-rainMaster',
        ]) {
          await tester.scrollUntilVisible(key(k), 80, scrollable: list);
          await tester.ensureVisible(key(k));
          await tester.pumpAndSettle();
          await tester.tap(key(k));
          await tester.pumpAndSettle();
        }
        await tester.tap(key('rookie-go'));
        await tester.pumpAndSettle();
        expect(key('ticket-shop'), findsOneWidget);
        expect(find.textContaining('￥300'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          await tester.tap(key('buy-$ticketOne'));
          await FakeStoreKit.flush();
          await kit.send(ticketOne, 'a');
        });
        await tester.pumpAndSettle();
        expect(key('ticket-shop'), findsNothing);
        await tester.runAsync(() async {
          await tester.tap(key('rookie-go'));
          for (var i = 0; i < 100 && game.waitingRookies.isEmpty; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
        });
        await tester.pumpAndSettle();
        final r = game.waitingRookies.single;
        expect(
            (
              r.name,
              r.position,
              r.leftFooted,
              r.strength,
              r.potential,
              r.personality,
              r.traits.length
            ),
            (
              'Ken Kuroda',
              Position.gk,
              true,
              RookieStrength.crosses,
              90,
              PlayerPersonality.loyal,
              3
            ));
        expect(money.tickets!.count, 0);
        // 迎えた後は、同じ入口から直せる。
        await tester.tap(key('rookie-open'));
        await tester.pumpAndSettle();
        expect(key('rookie-go'), findsOneWidget);
        expect(key('rookie-count'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
