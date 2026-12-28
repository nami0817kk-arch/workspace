// 新人選手チケット(消耗型。2026-12-27 決定)。購入の処理は本物の StorePurchaseService を通し、**結果が後から届く**偽の App Store につなぐ
// (docs/app-pitfalls.md 1・7番)。使うところは、途中で落ちた・保存できなかったときに減らないことを見る。
// (projects/quadrillion/test/arm_test.dart から)
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:basketball_career/gm/bot.dart';
import 'package:basketball_career/gm/career.dart';
import 'package:basketball_career/gm/combos.dart';
import 'package:basketball_career/gm/draft.dart';
import 'package:basketball_career/gm/draft_show.dart';
import 'package:basketball_career/gm/personality.dart';
import 'package:basketball_career/gm/player.dart';
import 'package:basketball_career/gm/potential_view.dart';
import 'package:basketball_career/gm/rookie.dart';
import 'package:basketball_career/l10n/lang.dart';
import 'package:basketball_career/monetization/monetization.dart';
import 'package:basketball_career/monetization/purchase_service.dart';
import 'package:basketball_career/monetization/tickets.dart';
import 'package:basketball_career/ui/app.dart';
import 'package:basketball_career/ui/gm/draft_view.dart';
import 'package:basketball_career/ui/gm/player_face.dart';
import 'package:basketball_career/ui/gm/rookie_screen.dart';
import 'package:basketball_career/ui/gm/roster_tab.dart';
import 'package:basketball_career/ui/gm/style.dart';
import 'package:basketball_career/ui/gm_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

final one = PurchaseService.ticketPacks.keys.first, three = PurchaseService.ticketPacks.keys.last;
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
        for (final id in ids) ProductDetails(id: id, title: id, description: '', price: id == three ? '¥800' : '¥300', rawPrice: 1, currencyCode: 'JPY'),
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

/// 指定した鍵の書き込みだけを失敗させられる保存先。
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

/// アプリを開く(開き直すのも同じ)。端末に書いたものだけが残る。
Future<(GmController, Monetization, FakeStoreKit)> open() async {
  final kit = FakeStoreKit();
  InAppPurchasePlatform.instance = kit;
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final m = Monetization(prefs, store: StorePurchaseService());
  final c = GmController(prefs: prefs, money: m, seedSource: Random(7));
  await m.start(ticketSaved: c.rookieSaved);
  await c.load();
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

RookiePlan plan([String name = '黒田 実']) => RookiePlan(
    name: name, jersey: 7, pos: Pos.c, role: Role.stretch, height: 220, face: 6, tone: 1, hair: 7, grade: 'S', growth: GrowthType.late, traits: [Trait.leader, Trait.clutch, Trait.grinder]);

/// [c] をドラフトの初めまで進める。
Career toDraft(Career c) {
  for (var g = 0; g < 600 && c.phase != Phase.draft; g++) {
    if (c.phase == Phase.seasonEnd) c.fired = false;
    botStep(c);
  }
  return c;
}

Career toSeasonEnd(Career c) {
  for (var g = 0; g < 600 && c.phase != Phase.seasonEnd; g++) {
    botStep(c);
  }
  c.fired = false;
  return c;
}

/// 見送り続けて、ドラフトを終える。
void passAll(Career c) {
  while (c.phase == Phase.draft) {
    c.passPick();
  }
}

Player joined(Career c) => c.me.roster.singleWhere((p) => p.made != null);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // 最初の1回だけ端末用の実装が入るので、先に済ませて偽物を上書きされないようにする
  setUpAll(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    debugDefaultTargetPlatformOverride = null;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    setLangForTest(Lang.ja);
    viewingCareer = null;
  });

  group('買う', () {
    test('結果が届いてから増え、保存してから完了を返す。広告は消えない', () async {
      final (_, m, kit) = await open();
      final f = m.store.buy(three);
      await settle();
      expect((kit.buyCalls.single, m.tickets.count), (three, 0));
      await kit.send(three, 'a');
      expect(await f, PurchaseOutcome.purchased);
      expect((m.tickets.count, await onDisk(), m.adFree), (3, 3, false));
      expect(kit.completed, ['a']);
    });

    test('2度押しでも1回しか買いに行かず、1度だけ増える', () async {
      final (_, m, kit) = await open();
      final both = [m.store.buy(one), m.store.buy(one)];
      await settle();
      await kit.send(one, 'a');
      expect(await Future.wait(both), [PurchaseOutcome.purchased, PurchaseOutcome.purchased]);
      expect((kit.buyCalls.length, m.tickets.count), (1, 1));
    });

    test('同じ取引は何度届いても(開き直しても)1度だけ。待っている買い物の結果にもしない', () async {
      final (_, m, kit) = await open();
      kit.sendAll([kit.tx(one, 'a'), kit.tx(one, 'a')]);
      await kit.send(one, 'a');
      expect((m.tickets.count, await onDisk()), (1, 1));
      final (_, m2, kit2) = await open();
      var done = false;
      final f = m2.store.buy(one)..then((_) => done = true).ignore();
      await settle();
      await kit2.send(one, 'a');
      expect((done, m2.tickets.count, kit2.completed.join()), (false, 1, 'a'));
      await kit2.send(one, 'b');
      expect(await f, PurchaseOutcome.purchased);
      expect(m2.tickets.count, 2);
    });

    test('承認待ちでは増えず、後で承認されたら待つ人がいなくても増える', () async {
      final (_, m, kit) = await open();
      final f = m.store.buy(one);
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
        final f = m.store.buy(one);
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
      expect(await m.store.buy(one), PurchaseOutcome.purchased);
      expect((kit.buyCalls.length, m.tickets.count), (0, 1));
    });

    test('保存できなければ完了を返さず、次に開いたときに届き直して増える', () async {
      final disk = flaky();
      final (_, m, kit) = await open();
      disk.broken.add(_key);
      final f = m.store.buy(three);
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

    test('返金は残りから引けるだけ引き、二度引かず、届き直しても増えない。出した選手は残る', () async {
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
      c.newCareer(3, seed: 1);
      expect(await c.sendRookie(plan()), isNull);
      await kit.send(one, 'b', revoked: true);
      expect((m.tickets.count, await onDisk(), c.career!.rookieNext!.name), (0, 0, '黒田 実'));
    });

    test('広告を消す・復元と混ざらない', () async {
      final (_, m, kit) = await open();
      await kit.send(PurchaseService.removeAdsId, 'ads');
      expect((m.adFree, m.tickets.count), (true, 0));
      await kit.send(one, 'a');
      await kit.send(one, 'a', revoked: true);
      expect((m.adFree, m.tickets.count), (true, 0));
      final r = m.restore();
      kit.sendAll([kit.tx(one, 'c')]);
      expect(await r, PurchaseOutcome.unavailable);
      expect(m.tickets.count, 1);
    });
  });

  group('使う', () {
    Future<(GmController, Monetization)> app(int n) async {
      have(n);
      final (c, m, _) = await open();
      c.newCareer(3, seed: 1);
      return (c, m);
    }

    test('1枚だけ減り(2度押しても)、開き直しても選手が残る。2人目は入団するまで出せない', () async {
      final (c, m) = await app(2);
      final r = await Future.wait([c.sendRookie(plan()), c.sendRookie(plan())]);
      expect(r.where((x) => x == null).length, 1);
      expect((m.tickets.count, await onDisk()), (1, 1));
      final (c2, m2, _) = await open();
      expect(c2.career!.rookieNext!.toJson()..remove('mt'), plan().toJson()..remove('mt'));
      expect(await c2.sendRookie(plan('もう 一人')), contains('もう1人'));
      expect(m2.tickets.count, 1);
    });

    test('チケットなし・名前なし・長すぎ・同じ名前・任期の終わりは、減らずに理由が返る', () async {
      final (c0, _) = await app(0);
      expect(await c0.sendRookie(plan()), 'チケットがない');
      expect(c0.career!.rookieNext, isNull);
      final (c, m) = await app(1);
      for (final n in ['', '  ', 'あ' * 13, c.career!.teams[8].roster.first.nameJa]) {
        expect(await c.sendRookie(plan(n)), isNotNull, reason: '「$n」');
      }
      c.career!.phase = Phase.over;
      expect(await c.sendRookie(plan()), isNotNull);
      expect((m.tickets.count, await onDisk(), c.career!.rookieNext), (1, 1, null));
    });

    test('チケットを使った直後(任期を保存する前)に落ちたら、次に開いたときに1枚戻る', () async {
      final (_, m) = await app(1);
      expect(await m.tickets.use(), isNotNull);
      expect(await onDisk(), 0);
      final (_, m2, _) = await open();
      expect((m2.tickets.count, await onDisk()), (1, 1));
    });

    test('任期を保存した直後(片付ける前)に落ちたら、戻らず、選手は残る。任期を閉じていても同じ', () async {
      for (final quit in [false, true]) {
        final (c, m) = await app(1);
        expect(await c.sendRookie(plan()), isNull);
        final token = c.career!.rookieNext!.token;
        final p = await SharedPreferences.getInstance();
        await p.setString(_key, jsonEncode({'n': m.tickets.count, 'g': <String>[], 'u': token}));
        if (quit) c.closeCareer();
        await settle();
        final (c2, m2, _) = await open();
        expect((m2.tickets.count, await onDisk()), (0, 0), reason: 'quit=$quit');
        expect((quit ? c2.rookieWaiting : c2.career!.rookieNext)!.token, token);
      }
    });

    test('任期か枚数を保存できなければ、減らず、選手も出ない。直ればもう一度出せる', () async {
      final disk = flaky();
      final (c, m, kit) = await open();
      await kit.send(one, 'a');
      c.newCareer(3, seed: 1);
      await settle();
      for (final broken in ['gmCareer', _key]) {
        disk.broken
          ..clear()
          ..add(broken);
        expect(await c.sendRookie(plan()), GmController.rookieNotSaved, reason: broken);
        expect((m.tickets.count, c.career!.rookieNext, c.busy), (1, null, false), reason: broken);
      }
      disk.broken.clear();
      SharedPreferences.resetStatic();
      final (c2, m2, _) = await open();
      expect((m2.tickets.count, c2.career!.rookieNext), (1, null));
      expect(await c2.sendRookie(plan()), isNull);
      expect((m2.tickets.count, c2.career!.rookieNext!.name), (0, '黒田 実'));
    });

    test('任期を閉じる・上書きすると、まだ入団していない選手は次の任期に1度だけ出る', () async {
      final (c, m) = await app(1);
      expect(await c.sendRookie(plan()), isNull);
      // 上書き
      c.newCareer(5, seed: 2);
      expect((c.career!.rookieNext!.name, c.rookieWaiting), ('黒田 実', null));
      // 閉じて、アプリも開き直す
      c.closeCareer();
      await settle();
      final (c2, _, _) = await open();
      expect((c2.career, c2.rookieWaiting!.name), (null, '黒田 実'));
      c2.newCareer(6, seed: 3);
      await settle();
      final (c3, _, _) = await open();
      expect((c3.career!.rookieNext!.name, c3.rookieWaiting), ('黒田 実', null));
      // 入団したら、もう付いてこない
      passAll(toDraft(c3.career!));
      expect(joined(c3.career!).name, '黒田 実');
      c3.closeCareer();
      expect((c3.rookieWaiting, m.tickets.count), (null, 0));
    });

    test('移している途中で落ちても、同じ選手が2人にならない', () async {
      final (c, _) = await app(1);
      expect(await c.sendRookie(plan()), isNull);
      final p = await SharedPreferences.getInstance();
      await p.setString('gmRookieWaiting', jsonEncode(c.career!.rookieNext!.toJson()));
      final (c2, _, _) = await open();
      expect((c2.rookieWaiting, c2.career!.rookieNext!.name), (null, '黒田 実'));
    });

    test('入団するまでは、チケットなしで直せる', () async {
      final (c, m) = await app(1);
      expect(c.editRookie(plan()), isNotNull, reason: '出していないのに直せた');
      expect(await c.sendRookie(plan()), isNull);
      final token = c.career!.rookieNext!.token;
      expect(c.editRookie(plan('黒田 稔')..jersey = 23), isNull);
      expect(c.editRookie(plan('')), isNotNull);
      final n = c.career!.rookieNext!;
      expect((n.name, n.jersey, n.token, m.tickets.count), ('黒田 稔', 23, token, 0));
    });
  });

  group('入団', () {
    void check(Career c) {
      final p = joined(c);
      expect((p.name, jerseyOf(p), p.pos, physicalOf(p).$1), ('黒田 実', 7, Pos.c, 220));
      expect((p.ovr, p.age, p.exp, p.grade, roleOf(p), growthTypeOf(p)), (RookiePlan.rookieOvr, 19, 0, 'S', Role.stretch, GrowthType.late));
      expect(personalityOf(p).traits, [Trait.leader, Trait.clutch, Trait.grinder]);
      final f = faceOf(p);
      expect((f.type.name, f.tone, f.hair, f.beard), ('asian', 1, 7, 0));
      final v = c.potentialOf(p);
      expect((v.exact, v.text, c.growthTypeKnown(p), c.draftedIds.contains(p.id)), (true, 'S', true, true));
      expect(c.teams.expand((t) => t.roster).where((x) => x.id == p.id).length, 1);
    }

    test('自分の番に指名すると、指名の順どおりの新人の契約で入る。保存して読み直しても同じ', () {
      final c = careerAt(1, 28)..rookieNext = plan();
      toDraft(c);
      expect((c.rookieInDraft, c.canDraftPick), (true, true));
      expect(c.prospects.any((p) => p.player.made != null), isFalse);
      final no = c.draftAt;
      c.pickRookie();
      check(c);
      expect(c.rookieNext, isNull);
      final p = joined(c);
      expect((p.salary, p.years), rookieContract(no));
      expect(pickGrade(c.prospects, c.prospects.last).label, '自分で作った選手');
      // 同じドラフトに2人目は出ない
      c.rookieNext = plan('次の 選手');
      expect(c.rookieInDraft, isFalse);
      passAll(c);
      draftSummary(c);
      expect(c.rookieNext!.name, '次の 選手');
      final r = Career.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
      expect(r.rookieNext!.name, '次の 選手');
      check(r);
      // 次のドラフトに出る
      while (c.phase == Phase.contracts) {
        botStep(c);
      }
      passAll(toDraft(c));
      expect(c.rookieNext, isNull);
      expect(c.me.roster.map((p) => p.name), contains('次の 選手'));
    });

    test('指名権が1つも無くても、ドラフト外で必ず入る', () {
      final c = toSeasonEnd(careerAt(2, 12))..rookieNext = plan();
      for (final p in c.picks) {
        p.protect = 0;
        if (p.owner == c.mine) p.owner = (c.mine + 1) % 30;
      }
      c.toOffseason();
      expect(c.phase, Phase.contracts);
      check(c);
      expect((joined(c).salary, joined(c).years), (minSalary, 2));
      expect(c.news.any((x) => x.contains('黒田 実')), isTrue);
    });

    test('見送っても・人数がいっぱいでも、必ず入る', () {
      final c = careerAt(3, 20)..rookieNext = plan();
      toDraft(c);
      final base = c.teams[(c.mine + 1) % 30].roster.first.toJson();
      while (c.signedCount < offseasonRoster) {
        c.me.roster.add(Player.fromJson({...base, 'id': 900000 + c.signedCount, 'y': 3}));
      }
      expect(c.canDraftPick, isFalse);
      c.pickRookie();
      expect(c.rookieNext, isNotNull, reason: 'いっぱいのときは指名では入らない');
      passAll(c);
      check(c);
      expect(c.signedCount, offseasonRoster + 1);
    });

    test('最後の指名権では、ほかの候補を指名できない(作った選手が指名権を1つ使う)', () {
      final c = careerAt(4, 25)..rookieNext = plan();
      toDraft(c);
      Prospect open() => c.prospects.firstWhere((p) => p.pickedBy == null);
      while (!c.rookieMustPick) {
        c.pickProspect(open());
      }
      final n = c.me.roster.length;
      c.pickProspect(open());
      expect((c.phase, c.me.roster.length), (Phase.draft, n));
      c.pickRookie();
      check(c);
    });

    test('解任されてほかのチームへ移っても、新しいチームに入る', () {
      final c = toSeasonEnd(careerAt(5, 20))..rookieNext = plan();
      final to = (c.mine + 3) % 30;
      c
        ..fired = true
        ..jobOffers = [to]
        ..takeJob(to)
        ..toOffseason();
      passAll(c);
      expect(c.mine, to);
      check(c);
    });

    test('出さなければ、保存に何も増えない。待っているだけなら、ドラフトまでのリーグは変わらない', () {
      String run(bool send) {
        final c = careerAt(6, 14);
        if (send) c.rookieNext = plan();
        toDraft(c);
        c.rookieNext = null;
        return jsonEncode(c.toJson());
      }

      final plain = run(false);
      expect(run(true), plain);
      expect(plain, isNot(contains('"mk"')));
      expect(plain, isNot(contains('"rk"')));
    });

    test('何年も続けて遊べる(毎年1人)。体と特性は変わらず、力は伸びしろを超えない', () {
      final c = careerAt(7, 18);
      for (var y = 0; y < 5; y++) {
        c.rookieNext = plan('選手 $y');
        toDraft(c);
        while (c.phase == Phase.draft) {
          c.rookieInDraft && c.canDraftPick ? c.pickRookie() : c.passPick();
        }
        expect(c.rookieNext, isNull);
        while (c.phase != Phase.preseason) {
          botStep(c);
        }
      }
      final all = c.teams.expand((t) => t.roster).where((p) => p.made != null).toList();
      expect(all.map((p) => p.id).toSet().length, all.length);
      for (final p in all) {
        expect((physicalOf(p).$1, personalityOf(p).traits.length, p.ovr <= p.pot), (220, 3, true));
      }
    });
  });

  group('作る', () {
    test('型はポジションごとに選んだとおりになり、能力の合計はどの型も同じ。7つとも選べる', () {
      final seen = <Role>{};
      for (final pos in Pos.values) {
        final sums = <int>{};
        for (final role in RookiePlan.rolesFor(pos)) {
          final p = (plan()
                ..pos = pos
                ..role = role)
              .toPlayer(1);
          expect(roleOf(p), role, reason: '$pos $role');
          sums.add(p.attrs.fold(0, (a, b) => a + b));
          seen.add(role);
        }
        expect(sums.length, 1, reason: '$pos');
      }
      expect(seen, Role.values.toSet());
    });

    test('等級は選んだとおり。力はだれが作っても同じで、普通の新人の幅の中', () {
      for (final g in RookiePlan.grades) {
        final p = (plan()..grade = g).toPlayer(1);
        expect((p.grade, p.ovr), (g, RookiePlan.rookieOvr));
      }
      expect(RookiePlan.rookieOvr, inInclusiveRange(46, 60));
    });

    test('特性は3つまで・合わない組は選べない・遅咲きは無い', () {
      final r = plan()..traits = [Trait.leader];
      expect(r.traitProblem(Trait.troublemaker), isNotNull);
      expect(r.traitProblem(Trait.clutch), isNull);
      r.traits.addAll([Trait.clutch, Trait.steady]);
      expect(r.traitProblem(Trait.media), isNotNull);
      expect(RookiePlan.traitChoices, isNot(contains(Trait.lateBloomer)));
      expect(RookiePlan.growths, isNot(contains(GrowthType.bust)));
    });

    test('壊れた保存は、選べる値に直して読む。古い保存(項目なし)はそのまま', () {
      expect(RookiePlan.fromJson(null), isNull);
      final r = RookiePlan.fromJson({'n': 'x', 'p': 99, 'r': 0, 'h': 999, 'g': 'Z', 'gt': 4, 't': [0, 2, 7, 77, 'a']})!;
      expect((r.pos, r.height, r.grade, r.growth, r.traits.single), (Pos.c, 223, 'S', GrowthType.normal, Trait.leader));
      final j = careerAt(1, 1).toJson();
      expect(j.containsKey('rk'), isFalse);
      expect(Career.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>).rookieNext, isNull);
    });
  });

  group('画面', () {
    Widget wrap(Widget home) => MaterialApp(theme: gmTheme(), builder: (context, child) => appMediaClamp(context, TabletScale(child: child!)), home: Scaffold(body: home));

    for (final (size, lang) in const [
      (Size(667, 375), Lang.ja),
      (Size(667, 375), Lang.en),
      (Size(844, 390), Lang.ja),
      (Size(844, 390), Lang.en),
      (Size(1376, 1032), Lang.en),
    ]) {
      testWidgets('作る→買う→出す→直す→指名が、溢れずに通る ${size.width.toInt()} ${lang.name}', (t) async {
        setLangForTest(lang);
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        late GmController c;
        late Monetization m;
        late FakeStoreKit kit;
        await t.runAsync(() async {
          (c, m, kit) = await open();
          c.setCareer(toDraft(careerAt(1, 28)));
          c.pending.clear();
          c.lotteryShownSeason = c.career!.season;
        });
        await t.pumpWidget(wrap(ListenableBuilder(listenable: c, builder: (_, _) => c.career!.phase == Phase.draft ? DraftView(c: c) : const SizedBox())));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('draft-create')));
        await t.pumpAndSettle();
        // 名前が無ければ、買う前に理由が出る
        await t.tap(find.byKey(const Key('rookie-go')));
        await t.pumpAndSettle();
        expect(find.byKey(const Key('rookie-err')), findsOneWidget);
        await t.enterText(find.byKey(const Key('rookie-name')), 'Bartholomew Montgomery');
        await t.enterText(find.byKey(const Key('rookie-jersey')), '23');
        await t.pumpAndSettle();
        expect(find.byKey(const Key('rookie-err')), findsNothing);
        for (final k in ['pos-c', 'role-stretch', 'face-1', 'hair-1', 'grade-S', 'growth-late', 'trait-leader', 'trait-troublemaker', 'trait-clutch', 'trait-grinder']) {
          final f = find.byKey(Key('rookie-$k'));
          await t.dragUntilVisible(f, find.byKey(const Key('rookie-choices')), const Offset(0, -60));
          await t.ensureVisible(f);
          await t.pumpAndSettle();
          await t.tap(f);
          await t.pumpAndSettle();
        }
        // チケットが無いので、買う小窓。買っただけでは選手は出ない
        await t.tap(find.byKey(const Key('rookie-go')));
        await t.pumpAndSettle();
        expect(find.textContaining('￥800'), findsOneWidget);
        await t.tap(find.byKey(Key('buy-$one')));
        await t.pump();
        await t.runAsync(() => kit.send(one, 'a'));
        await t.pumpAndSettle();
        expect(find.byKey(const Key('ticket-shop')), findsNothing);
        expect((m.tickets.count, c.career!.rookieNext), (1, null));
        await t.runAsync(() async {
          await t.tap(find.byKey(const Key('rookie-go')));
          await settle();
        });
        await t.pumpAndSettle();
        final r = c.career!.rookieNext!;
        expect((m.tickets.count, r.name, r.jersey, r.pos, r.role, r.face, r.hair), (0, 'Bartholomew Montgomery', 23, Pos.c, Role.stretch, 1, 1));
        expect(r.traits, [Trait.leader, Trait.clutch, Trait.grinder]);
        // ドラフトの画面に戻り、直して、指名する
        await t.pumpAndSettle(const Duration(seconds: 5)); // 下に出る知らせが消えるのを待つ
        expect(find.byKey(const Key('draft-create')), findsNothing);
        await t.tap(find.descendant(of: find.byKey(const Key('draft-rookie')), matching: find.byType(OutlinedButton)));
        await t.pumpAndSettle();
        await t.enterText(find.byKey(const Key('rookie-jersey')), '8');
        await t.tap(find.byKey(const Key('rookie-go')));
        await t.pumpAndSettle(const Duration(milliseconds: 200));
        expect(c.career!.rookieNext!.jersey, 8);
        await t.tap(find.descendant(of: find.byKey(const Key('draft-rookie')), matching: find.byType(FilledButton)));
        await t.pumpAndSettle(const Duration(milliseconds: 200));
        expect(joined(c.career!).name, 'Bartholomew Montgomery');
        await t.pumpWidget(const SizedBox());
        // 選手一覧にも入口があり、作った選手が並ぶ
        await t.pumpWidget(wrap(RosterTab(c: c)));
        await t.pumpAndSettle();
        expect(find.text('Bartholomew Montgomery'), findsOneWidget);
        expect(find.byIcon(Icons.person_add_alt_1_rounded), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      });
    }

    testWidgets('つながらない・承認待ちは、その言葉が出る', (t) async {
      late Monetization m;
      late FakeStoreKit kit;
      await t.runAsync(() async => (_, m, kit) = await open());
      kit.offline = true;
      await t.pumpWidget(wrap(TicketShop(money: m)));
      await t.pumpAndSettle();
      expect(find.textContaining('ストアにつながらない'), findsOneWidget);
      kit.offline = false;
      await t.pumpWidget(wrap(TicketShop(key: UniqueKey(), money: m)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key('buy-$three')));
      await t.pump();
      await t.runAsync(() => kit.send(three, null, status: PurchaseStatus.pending));
      await t.pumpAndSettle();
      expect(find.textContaining('承認待ち'), findsOneWidget);
    });
  });
}
