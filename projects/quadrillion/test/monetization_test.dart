// 広告と課金の決まり（lib/monetization/monetization.dart）を、結果を後から届ける偽の広告と偽のストアで確かめる（1.1.0+43）。
//
// docs/app-pitfalls.md の形をまねる:
// - 偽のストアは「買う」がすぐ戻らず、届いた購入は通知（onDelivered）で先に渡してから結果を返す（1番）
// - 偽の動画は「閉じるまで戻らない」形にでき、見ている間に画面を閉じても受け取れることを見る（2番）
// - 全画面広告は起動時に読まない・出す直前は Completer で待つ（3番。原文も見る）
// 本物の購入処理と偽の App Store は test/store_purchase_test.dart、本物の広告の待ち方は test/ad_present_test.dart。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/monetization/ad_service.dart';
import 'package:quadrillion/monetization/links.dart';
import 'package:quadrillion/monetization/monetization.dart';
import 'package:quadrillion/monetization/purchase_service.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:quadrillion/ui/real_screens.dart';
import 'package:quadrillion/ui/sheets.dart';
import 'package:quadrillion/ui/shop.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bot.dart';
import 'support/fake_money.dart';

const removeAds = PurchaseService.removeAdsId, saveSlots = PurchaseService.saveSlotsId;

Future<(Monetization, FakeAds, FakeStore)> make([Map<String, Object> saved = const {}, Map<String, bool?> ent = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  final ads = FakeAds(), store = FakeStore()..entitlement = {...ent};
  final m = Monetization(await SharedPreferences.getInstance(), ads: ads, store: store);
  await m.start();
  return (m, ads, store);
}

/// 1か月ずつ [months] か月進めて、そのたびに番なら出す（「次の月へ」と「続ける」を繰り返すのと同じ）
Future<List<int>> playMonths(Monetization m, int from, int months) async {
  final shownAt = <int>[];
  for (var t = from; t < from + months; t++) {
    m.afterAdvance(t, t + 1);
    if (await m.showDueInterstitial()) shownAt.add(t + 1);
  }
  return shownAt;
}

/// 見える所まで送ってから押す（[text] を渡すと、その鍵の中の文を押す）
Future<void> tapKey(WidgetTester tester, String key, {String? text}) async {
  final f = text == null ? find.byKey(ValueKey(key)) : find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump();
  await tester.pump();
}

Game newGame([int seed = 7]) => Game.newGame(SetupConfig(mode: 'world', year: 1980, traits: ['charm', 'gambler']), rng: ParkMiller(seed));

void main() {
  setUp(resetShopGuards);

  group('全画面広告: 最初の6か月は出さず、7か月目から3か月ごと', () {
    test('広告の月は turn 6・9・12…（7か月目・10か月目…）。はじめの6か月は無い', () {
      expect([for (var t = 0; t <= 13; t++) if (Monetization.isAdMonth(t)) t], [6, 9, 12]);
      expect(Monetization.crossesAdMonth(0, 5), isFalse);
      expect(Monetization.crossesAdMonth(5, 6), isTrue);
      expect(Monetization.crossesAdMonth(6, 8), isFalse);
      expect(Monetization.crossesAdMonth(0, 24), isTrue);
    });

    test('1か月ずつ2年進めると、7か月目から3か月ごとに1回ずつ（7回）', () async {
      final (m, ads, _) = await make();
      final at = await playMonths(m, 0, 24);
      expect(at, [6, 9, 12, 15, 18, 21, 24]);
      expect(ads.interstitials, 7);
    });

    test('はじめの6か月（turn 0〜5）は一度も出ない', () async {
      final (m, ads, _) = await make();
      expect(await playMonths(m, 0, 5), isEmpty);
      expect(ads.interstitials, 0);
    });

    test('「まとめて進める」で1年進めても、出すのは報告のあとの1回だけ', () async {
      final (m, ads, _) = await make();
      m.afterAdvance(5, 17); // 6・9・12・15 を通る
      expect(m.interstitialDue, isTrue);
      expect(await m.showDueInterstitial(), isTrue);
      expect(await m.showDueInterstitial(), isFalse, reason: '同じ報告で2回出さない');
      expect(ads.interstitials, 1);
      m.afterAdvance(17, 19); // 18 を通る
      expect(await m.showDueInterstitial(), isTrue);
      expect(ads.interstitials, 2);
    });

    test('起動しただけでは全画面広告を読まない。番が決まってから読み始める（app-pitfalls 3番・1.2.0）', () async {
      final (m, ads, _) = await make();
      expect(ads.initializes, 1);
      expect(ads.prepares, 0, reason: '3か月に1回しか出ないので起動時には読まない');
      m.afterAdvance(3, 4);
      m.afterAdvance(4, 5); // 次の月（turn 6）が番でも、まだ読まない（ここでやめる人の分が無駄になる）
      expect(ads.prepares, 0);
      m.afterAdvance(5, 6); // 番の月
      expect(ads.prepares, 1);
    });

    test('番の月に出せなかったら、頼んでいた読み込みをやめる（後から届いた広告を抱えない。1.2.0）', () async {
      final (m, ads, _) = await make();
      ads.interstitialReady = false;
      m.afterAdvance(5, 6);
      expect(await m.showDueInterstitial(), isFalse);
      expect(ads.drops, 1);
      ads.interstitialReady = true;
      m.afterAdvance(8, 9);
      expect(await m.showDueInterstitial(), isTrue);
      expect(ads.drops, 1, reason: '出せた回は捨てない');
    });

    test('動画はボタンが出たときだけ読む。使い切った日・広告を始めていない人は読まない（1.2.0）', () async {
      final (m, ads, _) = await make();
      expect(ads.rewardPrepares, 0, reason: '起動時には読まない');
      m.prepareReward();
      expect(ads.rewardPrepares, 1);
      for (var i = 0; i < Monetization.rewardsPerDay; i++) {
        expect(await m.watchForReward(), RewardGate.granted);
      }
      m.prepareReward();
      expect(ads.rewardPrepares, 1, reason: '今日はもう見られないのに読んでいる');
      final (m2, ads2, _) = await make({Monetization.adFreeKey: true});
      m2.prepareReward();
      expect(ads2.rewardPrepares, 0, reason: '広告を消した人は、ボタンを押すまで SDK を始めない');
    });

    test('読み込みに失敗・期限切れで手元に無ければ、2秒だけ待って出さずに進む。次の月へは持ち越さない', () async {
      final (m, ads, _) = await make();
      ads.interstitialReady = false;
      m.afterAdvance(5, 6);
      expect(await m.showDueInterstitial(), isFalse);
      expect(ads.waitedInterstitial, Monetization.interstitialWait);
      expect(ads.interstitials, 0);
      ads.interstitialReady = true;
      m.afterAdvance(6, 7);
      expect(await m.showDueInterstitial(), isFalse, reason: '7か月目の分を8か月目に出さない（3か月に1回のまま）');
      m.afterAdvance(7, 9);
      expect(await m.showDueInterstitial(), isTrue);
    });

    test('待っている間に届けば出す', () async {
      final (m, ads, _) = await make();
      ads
        ..interstitialReady = false
        ..waitResult = true;
      m.afterAdvance(5, 6);
      expect(await m.showDueInterstitial(), isTrue);
    });

    test('動画を見た直後（2分以内）は全画面広告を重ねない', () async {
      final (m, ads, _) = await make();
      var now = DateTime(2026, 12, 1, 10);
      m.clock = () => now;
      expect(await m.watchForReward(), RewardGate.granted);
      m.afterAdvance(5, 6);
      expect(await m.showDueInterstitial(), isFalse);
      now = now.add(const Duration(minutes: 3));
      m.afterAdvance(8, 9);
      expect(await m.showDueInterstitial(), isTrue);
      expect(ads.interstitials, 1);
    });

    test('「広告を消す」を買ったら出ない（番の途中で届いても）。読み込みもやめる', () async {
      final (m, ads, store) = await make();
      m.afterAdvance(5, 6);
      await store.deliver(removeAds);
      expect(m.adFree, isTrue);
      expect(ads.drops, 1);
      expect(m.interstitialDue, isFalse);
      expect(await playMonths(m, 6, 24), isEmpty);
      expect(ads.interstitials, 0);
    });

    test('返金されたら全画面広告が戻る', () async {
      final (m, ads, store) = await make({Monetization.adFreeKey: true});
      expect(ads.initializes, 0, reason: '買った人は起動時に広告を始めない');
      store.entitlement[removeAds] = false;
      await store.revoked!(removeAds);
      expect(m.adFree, isFalse);
      expect(ads.initializes, 1);
      expect(await playMonths(m, 5, 1), [6]);
    });

    test('原文: 全画面広告の読み込みを await で待っていない・Completer で待つ（app-pitfalls 3番）', () {
      final src = File('lib/monetization/ad_service.dart').readAsStringSync();
      expect(src.contains('await InterstitialAd.load('), isFalse);
      expect(src.contains('await RewardedAd.load('), isFalse);
      expect(src, contains('Completer'));
      expect(src, contains('Duration(minutes: 55)'), reason: '期限（1時間）より手前で捨てて読み直す');
      // 起動時に全画面広告を読まない（頼まれたときだけ）
      expect(src, contains('if (_wantInterstitial) _load(_interstitialSlot'));
      // 自分からは読み直さない（1.1.0 は55分ごと・失敗のたびに読み直し、出さない広告のリクエストが積み上がっていた。1.2.0）
      expect(src.contains('Timer('), isFalse, reason: '時間が来たら勝手に読み直す形に戻っている');
    });
  });

  group('動画: 最後まで見たときだけ、1日3回まで', () {
    test('最後まで見たら granted。途中で閉じた・読み込めない・表示に失敗はタダでは渡さない', () async {
      final (m, ads, _) = await make();
      expect(await m.watchForReward(), RewardGate.granted);
      ads.rewardResult = RewardResult.closedEarly;
      expect(await m.watchForReward(), RewardGate.declined);
      ads.rewardResult = RewardResult.showFailed;
      expect(await m.watchForReward(), RewardGate.showFailed);
      ads.rewardedReady = false;
      expect(await m.watchForReward(), RewardGate.unavailable);
      expect(ads.rewardPrepares, greaterThan(0), reason: '読み込めていなければ読み直しを始める');
      expect(m.rewardsToday, 1, reason: '受け取れた回だけ数える');
    });

    test('1日3回まで。日付が替われば戻る', () async {
      final (m, ads, _) = await make();
      var now = DateTime(2026, 12, 1, 23);
      m.clock = () => now;
      for (var i = 0; i < 3; i++) {
        expect(await m.watchForReward(), RewardGate.granted);
      }
      expect(await m.watchForReward(), RewardGate.limit);
      expect(ads.rewardeds, 3, reason: '上限を超えたら動画も出さない');
      now = DateTime(2026, 12, 2, 0, 5);
      expect(m.rewardsLeftToday, 3);
      expect(await m.watchForReward(), RewardGate.granted);
    });

    test('「広告を消す」を買った人も、動画は自分で選んで見られる（タダでは渡さない）', () async {
      final (m, ads, _) = await make({Monetization.adFreeKey: true});
      expect(ads.initializes, 0);
      ads.rewardResult = RewardResult.closedEarly;
      expect(await m.watchForReward(), RewardGate.declined);
      expect(ads.initializes, 1, reason: '押したときに広告を始める');
      ads.rewardResult = RewardResult.earned;
      expect(await m.watchForReward(), RewardGate.granted);
    });

    test('社長の時間は今月だけ +20時間。1か月に1回。次の月には戻る', () {
      final g = newGame();
      final n0 = g.hNormalLeft(), l0 = g.hLeft();
      expect(g.addAdHours(Monetization.rewardHours), isTrue);
      expect(g.hNormalLeft(), n0 + 20);
      expect(g.hLeft(), l0 + 20);
      expect(g.addAdHours(Monetization.rewardHours), isFalse, reason: '同じ月に2回は足さない');
      final back = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>, rng: ParkMiller(1));
      expect(back.hNormalLeft(), g.hNormalLeft(), reason: '保存して開き直しても残る');
      expect(back.canAdHours(), isFalse);
      g.nextQuarter();
      expect(g.adHours, 0);
      expect(g.canAdHours(), g.over == null && g.down == 0);
    });
  });

  group('課金: 結果は後から届く', () {
    test('購入中は何も変わらず、成立の通知で使えるようになる', () async {
      final (m, _, store) = await make();
      final r = m.buy(removeAds);
      await Future<void>.delayed(Duration.zero);
      expect(m.adFree, isFalse, reason: '購入中');
      await store.answer(removeAds, PurchaseOutcome.purchased);
      expect(await r, PurchaseOutcome.purchased);
      expect(m.adFree, isTrue);
      expect(m.moreSlots, isFalse, reason: '2つは別々に効く');
    });

    test('失敗・取り消しでは変わらない', () async {
      final (m, _, store) = await make();
      for (final o in [PurchaseOutcome.failed, PurchaseOutcome.canceled, PurchaseOutcome.unavailable]) {
        final r = m.buy(saveSlots);
        await store.answer(saveSlots, o);
        expect(await r, o);
        expect(m.moreSlots, isFalse, reason: '$o');
      }
    });

    test('保留（保護者の承認待ち）では変わらず、後から承認が届けば、待つ人がいなくても使える', () async {
      final (m, _, store) = await make();
      final r = m.buy(saveSlots);
      await store.answer(saveSlots, PurchaseOutcome.pending);
      expect(await r, PurchaseOutcome.pending);
      expect(m.moreSlots, isFalse);
      await store.deliver(saveSlots);
      expect(m.moreSlots, isTrue);
      expect(m.slotLimit, 3);
      expect(m.adFree, isFalse);
    });

    test('2つは別々に効く: セーブを増やすで広告は消えず、広告を消すで枠は増えない', () async {
      final (m, _, store) = await make();
      await store.deliver(saveSlots);
      expect((m.adFree, m.slotLimit), (false, 3));
      final (m2, _, store2) = await make();
      await store2.deliver(removeAds);
      expect((m2.adFree, m2.slotLimit), (true, 1));
    });

    test('アプリを開き直しても効いている', () async {
      final (m, _, store) = await make();
      await store.deliver(saveSlots);
      await store.deliver(removeAds);
      final prefs = await SharedPreferences.getInstance();
      final again = Monetization(prefs, ads: FakeAds(), store: FakeStore());
      await again.start();
      expect((again.adFree, again.moreSlots), (true, true));
    });

    test('購入を復元で2つとも戻る。無ければそう返す', () async {
      final (m, _, store) = await make();
      expect(await m.restore(), PurchaseOutcome.unavailable);
      expect(m.moreSlots, isFalse);
      store.restorable = [removeAds, saveSlots];
      expect(await m.restore(), PurchaseOutcome.purchased);
      expect((m.adFree, m.moreSlots), (true, true));
    });

    test('起動時に購入記録と照らし合わせる: 入れ直し後は自動で戻り、閉じている間の返金は戻す。読めなければ何もしない', () async {
      final (m1, _, _) = await make({}, {saveSlots: true});
      expect(m1.moreSlots, isTrue);
      final (m2, _, _) = await make({Monetization.ownKey(saveSlots): true}, {saveSlots: false});
      expect(m2.moreSlots, isFalse);
      final (m3, _, _) = await make({Monetization.ownKey(saveSlots): true}, {saveSlots: null});
      expect(m3.moreSlots, isTrue);
    });

    test('返金の通知が来ても、ほかに有効な取引があれば戻さない', () async {
      final (m, _, store) = await make({Monetization.ownKey(saveSlots): true});
      store.entitlement[saveSlots] = true;
      await store.revoked!(saveSlots);
      expect(m.moreSlots, isTrue);
    });
  });

  group('セーブの枠の鍵', () {
    test('無課金は枠1だけ。枠2・3のセーブは消さずに残し、読めない。買うと読める', () async {
      final g = newGame();
      final raw = jsonEncode(g.toJson());
      final (m, _, store) = await make({slotKey(1): raw, slotKey(2): raw, slotKey(3): raw});
      final prefs = await SharedPreferences.getInstance();
      final ctl = GameController(prefs: prefs, newRandom: () => ParkMiller(3), money: m);
      expect([for (var i = 1; i <= 3; i++) ctl.slotOpen(i)], [true, false, false]);
      expect(ctl.load(2), isFalse);
      expect(ctl.load(3), isFalse);
      expect(prefs.getString(slotKey(2)), raw, reason: '鍵をかけてもセーブは消さない');
      expect(prefs.getString(slotKey(3)), raw);
      expect(ctl.load(1), isTrue);
      await store.deliver(saveSlots);
      expect(ctl.load(2), isTrue);
      expect(ctl.slot, 2);
    });

    test('新しく始めるときも、無課金は枠1だけ（枠2を選んでいても枠1。空いていても使わない）', () async {
      final g = newGame();
      final (m, _, store) = await make({slotKey(1): jsonEncode(g.toJson())});
      final ctl = GameController(prefs: await SharedPreferences.getInstance(), newRandom: () => ParkMiller(3), money: m);
      expect(ctl.startSlot, 1);
      ctl.newSlot = 2;
      expect(ctl.startSlot, 1);
      await store.deliver(saveSlots);
      expect(ctl.startSlot, 2);
      ctl.newSlot = null;
      expect(ctl.startSlot, 2, reason: '買ったら空いている枠2を使う');
    });

    test('課金の無い作り（もとからあるテスト）では3つとも使える', () async {
      SharedPreferences.setMockInitialValues({});
      final ctl = GameController(prefs: await SharedPreferences.getInstance());
      expect([for (var i = 1; i <= 3; i++) ctl.slotOpen(i)], [true, true, true]);
    });
  });

  group('画面', () {
    Future<(GameController, Monetization, FakeAds, FakeStore)> pumpApp(WidgetTester tester,
        {Map<String, Object> saved = const {}, Game? game, String lang = 'ja', Size size = const Size(844, 390)}) async {
      final (m, ads, store) = await make(saved);
      final ctl = GameController(prefs: await SharedPreferences.getInstance(), newRandom: () => ParkMiller(77), lang: lang, money: m);
      ctl.game = game;
      tester.view.physicalSize = centerAs(size);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(() => L.lang = 'ja');
      await tester.pumpWidget(QuadrillionApp(controller: ctl));
      await tester.pump();
      return (ctl, m, ads, store);
    }

    testWidgets('はじめの画面: 枠2・3は鍵。押すと理由つきの購入の小窓。値段はストアの表示。買うと続きから遊べる', (tester) async {
      final raw = jsonEncode(newGame().toJson());
      final (ctl, m, _, store) = await pumpApp(tester, saved: {slotKey(1): raw, slotKey(2): raw});
      expect(find.byKey(const ValueKey('slot-lock-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('slot-lock-3')), findsOneWidget);
      await tapKey(tester, 'slot-lock-2');
      expect(find.byKey(const ValueKey('shop-why')), findsOneWidget);
      expect(find.textContaining('中のセーブは消えずに残っています'), findsOneWidget);
      expect(find.text('¥400で買う'), findsOneWidget, reason: '値段はストアから取った表示のまま');
      expect(find.text('¥600で買う'), findsOneWidget);
      ctl.closeSheet();
      await tester.pump();
      // 新しく始める「保存する枠」も、枠2・3は鍵（画面の下のほうまで送って見る）
      await tester.dragUntilVisible(find.byKey(const ValueKey('new-slot-lock-3')), find.byType(ListView).first, const Offset(0, -200));
      expect(find.byKey(const ValueKey('new-slot-lock-2')), findsOneWidget);
      await tapKey(tester, 'new-slot-lock-2');
      expect(find.byKey(const ValueKey('shop-why')), findsOneWidget);
      expect(ctl.startSlot, 1, reason: '鍵の枠を押しても、始める枠は枠1のまま');
      await tapKey(tester, 'shop-buy-$saveSlots');
      expect(store.buys, [saveSlots]);
      expect(ctl.slotOpen(2), isFalse, reason: '購入中');
      await store.answer(saveSlots, PurchaseOutcome.purchased);
      await tester.pump();
      await tester.pump();
      expect(find.text('「セーブを増やす」を購入しました。ありがとうございます！'), findsOneWidget);
      await tapKey(tester, 'shop-notice', text: 'OK');
      expect(find.byKey(const ValueKey('new-slot-lock-2')), findsNothing);
      expect(find.byKey(const ValueKey('slot-lock-2')), findsNothing);
      expect(m.moreSlots, isTrue);
      expect(ctl.slotOpen(2), isTrue);
      expect(ctl.load(2), isTrue, reason: '残っていたセーブを続きから遊べる');
    });

    testWidgets('値段が取れない・ストアに繋がらないときは買うボタンを出さない（復元は残す）', (tester) async {
      final (ctl, _, _, store) = await pumpApp(tester);
      store.prices[saveSlots] = null;
      openShop(ctl);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('shop-buy-$saveSlots')), findsNothing);
      expect(find.byKey(const ValueKey('shop-buy-$removeAds')), findsOneWidget, reason: '1つ取れなくても、もう片方は買える');
      expect(find.byKey(const ValueKey('shop-restore')), findsOneWidget);
      store.available = false;
      ctl.closeSheet();
      await tester.pump();
      openShop(ctl);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('いまは購入できません'), findsNWidgets(2));
    });

    testWidgets('設定: 購入・購入を復元・プライバシーポリシー・サポート（広告の報告）が開ける', (tester) async {
      final (ctl, _, _, store) = await pumpApp(tester, game: newGame());
      final opened = <Uri>[];
      Links.open = (u) async {
        opened.add(u);
        return true;
      };
      addTearDown(() => Links.open = (u) async => false);
      openSettings(ctl);
      await tester.pump();
      for (final k in ['settings-shop', 'settings-restore', 'settings-privacy', 'settings-support', 'settings-terms']) {
        expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
      }
      await tester.ensureVisible(find.byKey(const ValueKey('settings-privacy')));
      await tester.tap(find.byKey(const ValueKey('settings-privacy')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('settings-support')));
      await tester.tap(find.byKey(const ValueKey('settings-support')));
      await tester.pump();
      expect(opened.map((u) => u.path), ['/privacy.html', '/support.html']);
      await tester.ensureVisible(find.byKey(const ValueKey('settings-restore')));
      await tester.tap(find.byKey(const ValueKey('settings-restore')));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('復元できる購入が見つかりませんでした'), findsOneWidget);
      await tapKey(tester, 'shop-notice', text: 'OK');
      store.restorable = [removeAds];
      openSettings(ctl);
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('settings-restore')));
      await tester.tap(find.byKey(const ValueKey('settings-restore')));
      await tester.pump();
      await tester.pump();
      expect(find.text('購入を復元しました'), findsOneWidget);
      expect(ctl.money!.adFree, isTrue);
    });

    testWidgets('社長の行動: 動画を見ると今月だけ +20時間。見ている間に小窓を閉じても受け取れる（app-pitfalls 2番）', (tester) async {
      final g = newGame();
      g.hUsed = 190 - g.hMeet(); // ふつうに使える残りが10時間（1.3.0 から、足りないときだけボタンが出る）
      final (ctl, _, ads, _) = await pumpApp(tester, game: g);
      final before = g.hNormalLeft();
      openPresSheet(ctl);
      await tester.pump();
      ads.hold = Completer<void>();
      await tester.ensureVisible(find.byKey(const ValueKey('ad-hours')));
      await tester.tap(find.byKey(const ValueKey('ad-hours')));
      await tester.pump();
      expect(ads.rewardeds, 1);
      ctl.closeSheet(); // 見ている間に画面が替わる
      await tester.pump();
      ads.hold!.complete();
      await tester.pump();
      await tester.pump();
      expect(g.hNormalLeft(), before + 20, reason: '閉じても取りこぼさない');
      expect(find.text('社長の時間が今月だけ +20時間 増えました'), findsOneWidget);
      await tapKey(tester, 'shop-notice', text: 'OK');
      g.hUsed += 20; // 足した分も使い切る
      openPresSheet(ctl);
      await tester.pump();
      expect(find.byKey(const ValueKey('ad-hours')), findsNothing, reason: '1か月に1回');
      expect(find.textContaining('今月は動画で社長の時間を'), findsOneWidget);
    });

    testWidgets('社長の行動: 途中で閉じたら足さない', (tester) async {
      final g = newGame();
      g.hUsed = 190 - g.hMeet(); // ふつうに使える残りが10時間（1.3.0 から、足りないときだけボタンが出る）
      final (ctl, _, ads, _) = await pumpApp(tester, game: g);
      final before = g.hNormalLeft();
      ads.rewardResult = RewardResult.closedEarly;
      openPresSheet(ctl);
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('ad-hours')));
      await tester.tap(find.byKey(const ValueKey('ad-hours')));
      await tester.pump();
      await tester.pump();
      expect(g.hNormalLeft(), before);
      expect(find.text('動画を最後まで見ると、社長の時間が増えます'), findsOneWidget);
    });

    testWidgets('月の報告: 7か月目の「続ける」で全画面広告を1回出し、閉じてから先へ進む。6か月目までは出ない', (tester) async {
      final g = newGame();
      final (ctl, _, ads, _) = await pumpApp(tester, game: g);
      for (var i = 0; i < 6; i++) {
        doNext(ctl);
        await tester.pump();
        // 報告・出来事を片づける（出来事は最初の選択肢）
        for (var k = 0; k < 20 && ctl.sheet != null; k++) {
          final cont = find.byKey(const ValueKey('report-continue'));
          if (cont.evaluate().isNotEmpty) {
            await tester.ensureVisible(cont);
            await tester.pump();
            await tester.tap(cont);
          } else {
            ctl.closeSheet();
          }
          await tester.pump();
          await tester.pump();
        }
        g.events.clear();
        if (i < 5) expect(ads.interstitials, 0, reason: '${i + 1}か月目');
      }
      expect(g.turn, 6);
      expect(ads.interstitials, 1, reason: '7か月目に入った報告のあと');
    });

    testWidgets('英語の購入の小窓に日本語が残らない', (tester) async {
      final (ctl, _, _, _) = await pumpApp(tester, lang: 'en');
      openShop(ctl, why: slotLockWhy(2));
      await tester.pump();
      await tester.pump();
      final cjk = RegExp('[　-ヿ㐀-鿿＀-￯]');
      final texts = [for (final e in find.byWidgetPredicate((w) => w is RichText).evaluate()) (e.widget as RichText).text.toPlainText()];
      final ja = texts.where((t) => cjk.hasMatch(t) && t != '日本語').toList();
      expect(ja, isEmpty, reason: ja.join(' / '));
      expect(find.text('Buy for ¥400'), findsOneWidget);
    });
  });
}
