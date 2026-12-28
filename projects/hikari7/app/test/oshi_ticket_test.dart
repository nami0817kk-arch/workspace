// 推しの練習生チケット（消耗型。2026-12-27 決定）。本物の StorePurchaseService を偽の App Store につなぎ、
// 買った分が必ず1度だけ入ること、使った1枚と「応募の権利」の片方だけにならないことを見る。
// ignore_for_file: depend_on_referenced_packages, invalid_use_of_visible_for_testing_member
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hikari7/game/bridge.dart';
import 'package:hikari7/monetization/ad_service.dart';
import 'package:hikari7/monetization/monetization.dart';
import 'package:hikari7/monetization/purchase_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'support/fake_store_kit.dart';

const _key = 'monetization.oshiTickets', _right = 'web:${GameBridge.oshiKey}';

/// 決めた鍵だけ書けなくできる保存先。
class FlakyPrefs extends InMemorySharedPreferencesStore {
  FlakyPrefs(super.data) : super.withData();
  final broken = <String>{};

  /// 書く直前に呼ぶ（途中で落ちた・割り込んだ、を作る）
  void Function(String key)? onSet;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    final k = key.replaceFirst('flutter.', '');
    onSet?.call(k);
    if (broken.contains(k)) return false;
    return super.setValue(valueType, key, value);
  }
}

class App {
  App(this.bridge, this.money, this.kit, this.js);
  final GameBridge bridge;
  final Monetization money;
  final FakeStoreKit kit;
  final List<String> js;

  Future<void> say(Map<String, Object?> m) => bridge.handle(jsonEncode(m));

  /// ゲームに最後に返した（印, 残り, 文）
  List<Object?> get reply => jsonDecode('[${RegExp(r'hikariTicket\((.*)\)$').firstMatch(js.last)![1]}]') as List;
  String? get right => bridge.store.get(GameBridge.oshiKey);
}

late FlakyPrefs disk;

/// アプリを開く。同じ [disk] でもう一度呼ぶと「開き直し」になる。
Future<App> open() async {
  SharedPreferences.resetStatic();
  SharedPreferencesStorePlatform.instance = disk;
  final p = await SharedPreferences.getInstance();
  final kit = FakeStoreKit();
  InAppPurchasePlatform.instance = kit;
  final money = Monetization(p, ads: NoOpAdService(), store: StorePurchaseService());
  await money.start();
  final js = <String>[];
  final bridge =
      GameBridge(money: money, store: WebStore(p), runJs: (s) async => js.add(s), openUrl: (_) async {}, showLicenses: () {});
  await bridge.settleTickets(); // game_screen が読み込みの前に呼ぶ
  return App(bridge, money, kit, js);
}

void have(int n, {String? using, String? right}) => disk = FlakyPrefs({
      'flutter.$_key': jsonEncode({'n': n, 'g': <String>[], 'u': ?using}),
      'flutter.$_right': ?right,
    });

Future<int> onDisk() async => (jsonDecode((await disk.getAll())['flutter.$_key'] as String? ?? '{"n":0}') as Map)['n'] as int;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    // 最初の1回だけ端末用の実装が入るので、先に済ませて偽物を守る。
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    debugDefaultTargetPlatformOverride = null;
  });
  setUp(() => disk = FlakyPrefs({}));

  group('買う', () {
    test('届いてから増え、保存してから完了を返し、ゲームに枚数と文を渡す。広告は消えない', () async {
      final a = await open();
      final f = a.say({'type': 'buy', 'id': ticketThree});
      await FakeStoreKit.flush();
      expect((a.kit.buyCalls.single, a.money.tickets.count), (ticketThree, 0));
      disk.onSet = (k) => expect(a.kit.completed, isEmpty);
      await a.kit.send(ticketThree, 'a');
      await f;
      expect((a.money.tickets.count, await onDisk(), a.money.adFree), (3, 3, false));
      expect(a.kit.completed, ['a']);
      expect(a.js.last, allOf(contains('"tickets":3'), contains('"buyDone":true'), contains('チケットが3枚入りました')));
    });

    test('2度押しでも1回しか買いに行かない', () async {
      final a = await open();
      final both = [a.say({'type': 'buy', 'id': ticketOne}), a.say({'type': 'buy', 'id': ticketOne})];
      await FakeStoreKit.flush();
      expect(a.kit.buyCalls, hasLength(1));
      await a.kit.send(ticketOne, 'a');
      await Future.wait(both);
      expect(a.money.tickets.count, 1);
    });

    test('同じ取引は、続けて届いても・開き直しても1度だけ', () async {
      var a = await open();
      a.kit.sendAll([a.kit.tx(ticketThree, 'a'), a.kit.tx(ticketThree, 'a')]);
      a.kit.sendAll([a.kit.tx(ticketThree, 'a')]);
      await FakeStoreKit.flush();
      expect([a.money.tickets.count, a.kit.completed], [3, ['a', 'a', 'a']]);
      a = await open();
      await a.kit.send(ticketThree, 'a');
      expect(a.money.tickets.count, 3);
      await a.kit.send(ticketThree, 'b');
      expect(a.money.tickets.count, 6);
    });

    test('承認待ちでは増えず、後で承認されたら待つ人がいなくても増える', () async {
      final a = await open();
      final f = a.say({'type': 'buy', 'id': ticketOne});
      await FakeStoreKit.flush();
      await a.kit.send(ticketOne, null, status: PurchaseStatus.pending);
      await f;
      expect(a.js.last, contains('承認を待っています'));
      expect([a.money.tickets.count, a.kit.completed], [0, isEmpty]);
      await a.kit.send(ticketOne, 'a');
      expect(a.money.tickets.count, 1);
    });

    test('取りやめ・失敗・始まらないときは増えず、どれもボタンが戻り、また買える', () async {
      final a = await open();
      for (final s in [PurchaseStatus.canceled, PurchaseStatus.error]) {
        final f = a.say({'type': 'buy', 'id': ticketOne});
        await FakeStoreKit.flush();
        await a.kit.send(ticketOne, null, status: s);
        await f;
        expect((a.js.last.contains('"buyDone":true'), a.money.tickets.count), (true, 0));
      }
      a.kit.buyThrows = StateError('x');
      await a.say({'type': 'buy', 'id': ticketOne});
      expect(a.js.last, contains('"buyDone":true'));
      a.kit.buyThrows = null;
      final f = a.say({'type': 'buy', 'id': ticketOne});
      await FakeStoreKit.flush();
      await a.kit.send(ticketOne, 'a');
      await f;
      expect(a.money.tickets.count, 1);
    });

    test('保存できなければ完了を返さず、そう伝える。開き直して届き直したら入る', () async {
      var a = await open();
      disk.broken.add(_key);
      final f = a.say({'type': 'buy', 'id': ticketThree});
      await FakeStoreKit.flush();
      await a.kit.send(ticketThree, 'a');
      await f;
      expect([a.money.tickets.count, a.kit.completed], [0, isEmpty]);
      expect(a.js.last, contains('保存できませんでした'));
      disk.broken.clear();
      a = await open();
      await a.kit.send(ticketThree, 'a');
      expect([a.money.tickets.count, a.kit.completed], [3, ['a']]);
    });

    test('前の購入の届き直しを、いまの買い物の結果にしない', () async {
      final a = await open();
      await a.kit.send(ticketOne, 'old');
      var done = false;
      final f = a.say({'type': 'buy', 'id': ticketOne}).then((_) => done = true);
      await FakeStoreKit.flush();
      await a.kit.send(ticketOne, 'old');
      expect((done, a.money.tickets.count), (false, 1));
      await a.kit.send(ticketOne, 'new');
      await f;
      expect(a.money.tickets.count, 2);
    });

    test('返金は残りから引けるだけ引き、二度引かず、届き直しても増えない', () async {
      final a = await open();
      await a.kit.send(ticketThree, 'a');
      await a.say({'type': 'ticketUse'});
      await a.kit.send(ticketThree, 'a', revoked: true);
      await a.kit.send(ticketThree, 'a', revoked: true);
      await a.kit.send(ticketThree, 'a');
      expect(a.money.tickets.count, 0);
      await a.kit.send(ticketOne, 'b');
      expect(a.money.tickets.count, 1);
    });

    test('広告を消すと混ざらない。値段は2つとも渡す', () async {
      final a = await open();
      await a.kit.send(PurchaseService.removeAdsId, 'x');
      expect((a.money.adFree, a.money.tickets.count), (true, 0));
      await a.say({'type': 'refresh'});
      expect(a.js.last, allOf(contains('"oshi1":"¥300"'), contains('"oshi3":"¥800"')));
    });
  });

  group('使う', () {
    test('1枚が応募の権利に替わる。続けて押しても1枚だけ。開き直しても残る', () async {
      have(2);
      var a = await open();
      await Future.wait([a.say({'type': 'ticketUse'}), a.say({'type': 'ticketUse'})]);
      expect((a.js.where((s) => s.contains('hikariTicket(')).length, a.reply[1], a.reply[2]), (1, 1, null));
      final t = a.reply[0];
      expect((a.right, await onDisk()), (t, 1));
      await a.say({'type': 'ticketUse'}); // まだ使っていない権利があれば、減らさずに同じ権利
      expect(a.reply, [t, 1, null]);
      a = await open();
      expect((a.right, a.money.tickets.count), (t, 1));
    });

    test('使い切った権利のあとは、次の1枚が減って新しい権利になる', () async {
      have(1, right: '-old');
      final a = await open();
      await a.say({'type': 'ticketUse'});
      expect([a.reply[0], a.right], [isNot(contains('old')), a.reply[0]]);
      expect(a.money.tickets.count, 0);
    });

    test('0枚なら権利は渡さない', () async {
      final a = await open();
      await a.say({'type': 'ticketUse'});
      expect(a.reply, [null, 0, 'チケットがありません']);
      expect(a.right, null);
    });

    test('権利を書けなければ、チケットは戻る。枚数を書けないときも同じ', () async {
      for (final k in [_right, _key]) {
        have(1);
        final a = await open();
        disk.broken.add(k);
        await a.say({'type': 'ticketUse'});
        expect(a.reply.sublist(0, 2), [null, 1], reason: k);
        disk.broken.clear();
        final b = await open();
        expect((b.right, b.money.tickets.count), (null, 1), reason: k);
        await b.say({'type': 'ticketUse'});
        expect([b.reply[0], b.money.tickets.count], [isNotNull, 0]);
      }
    });

    test('減らした直後に落ちたら戻り、権利を書いた後に落ちたら戻らない（使い切った後も）', () async {
      for (final (right, n) in [(null, 1), ('-old', 1), ('tok', 0), ('-tok', 0)]) {
        have(0, using: 'tok', right: right);
        final a = await open();
        expect((a.money.tickets.count, await onDisk()), (n, n), reason: '$right');
      }
    });

    test('権利を書けた後に、片付けの保存に失敗しても、権利は渡り、次に開いても二重にならない', () async {
      have(1);
      var a = await open();
      disk.onSet = (k) {
        if (k == _right) disk.broken.add(_key);
      };
      await a.say({'type': 'ticketUse'});
      expect(a.reply[0], a.right);
      disk
        ..broken.clear()
        ..onSet = null;
      a = await open();
      expect([a.right, a.money.tickets.count], [isNotNull, 0]);
    });
  });

  test('壊れた枚数の保存でも落ちずに開ける', () async {
    disk = FlakyPrefs({'flutter.$_key': '{x'});
    expect((await open()).money.tickets.count, 0);
  });
}
