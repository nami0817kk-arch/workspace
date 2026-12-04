import 'dart:async';
import 'dart:convert';

import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/gym.dart';
import 'package:boxing_boss/game/lang.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/store/purchase_service.dart';
import 'package:boxing_boss/store/tickets.dart';
import 'package:boxing_boss/ui/controller.dart';
import 'package:boxing_boss/ui/theme.dart';
import 'package:boxing_boss/ui/ticket_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 偽のストア。**結果は後から届く**（本物と同じく、買う呼び出しとは別にストリームで来る）
class FakeStore implements PurchaseService {
  Future<void> Function(Product)? deliver, revoke;
  bool available = true;
  final List<Product> bought = [];

  @override
  Future<void> initialize({required Future<void> Function(Product product) onDelivered, required Future<void> Function(Product product) onRevoked}) async {
    deliver = onDelivered;
    revoke = onRevoked;
  }

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> priceOf(Product p) async => {Product.ticket1: '¥300', Product.ticket3: '¥800', Product.ticket10: '¥2,400'}[p];

  @override
  Future<PurchaseOutcome> buy(Product p) async {
    bought.add(p);
    // 少し後に届く
    scheduleMicrotask(() => deliver!(p));
    return PurchaseOutcome.purchased;
  }

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;
  @override
  Future<bool?> hasEntitlement() async => null;
  @override
  void dispose() {}
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('近場のスカウトと「通う」は無料。遠出だけお金がかかる', () {
    final g = Game.newGame(3);
    g.gym.reputation = 100;
    for (final p in [Place.school, Place.forces, Place.crossover, Place.street, Place.stalled]) {
      expect(g.placeCost(p), 0, reason: p.name);
    }
    expect(g.placeCost(Place.college), greaterThan(0));
    expect(g.placeCost(Place.abroad), 400000);
    g.gym.money = 0;
    g.sc.visits = 3;
    expect(g.canVisit(Place.school), isTrue); // お金が0でも近場には行ける
    final c = g.visitPlace(Place.school).first;
    expect(g.gym.money, 0);
    expect(g.watch(c), isTrue);
    expect(g.gym.money, 0);
    expect(g.canVisit(Place.college), isFalse);
  });

  test('名伯楽の紹介は普通の行き先としては行けない', () {
    final g = Game.newGame(4);
    g.gym.reputation = 100;
    g.gym.money = 100000000;
    expect(g.canVisit(Place.mentor), isFalse);
    expect(g.visitPlace(Place.mentor), isEmpty);
  });

  test('紹介される子は必ず★5で、週の回数を使わずに必ず入門する', () {
    for (var seed = 1; seed <= 200; seed++) {
      final g = Game.newGame(seed);
      g.gym.money = 5000000;
      g.sc.visits = 0; // 回数が残っていなくても迎え入れられる
      final n = g.fighters.length;
      final c = g.mentorReferral()!;
      expect(c.f.stars, 5, reason: 'seed $seed');
      expect(c.rival, -1);
      expect(g.mentorBlock(), isNotNull); // 返事待ちの子がいる間は次を呼べない
      expect(g.signMentor(c), isTrue);
      expect(g.fighters.length, n + 1);
      expect(g.gym.money, 5000000 - ScoutWork.mentorBonus);
      expect(g.sc.candidates.contains(c), isFalse);
    }
  });

  test('紹介された子は期限で消えず、保存して読み直しても残る', () {
    final g = Game.newGame(5);
    final c = g.mentorReferral()!;
    for (var i = 0; i < 30; i++) {
      g.scoutWeek((_, _, {bool good = false, bool bad = false}) {});
    }
    expect(g.sc.candidates.contains(c), isTrue);
    final back = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
    final mc = back.sc.candidates.firstWhere((x) => x.place == Place.mentor);
    expect(mc.f.stars, 5);
    expect(back.signMentor(mc), isTrue);
  });

  test('練習生の枠がいっぱいなら、チケットは使えない（減らない）', () async {
    final ctl = GameController(Game.newGame(6));
    final store = FakeStore();
    ctl.tickets = Tickets(purchases: store);
    await ctl.tickets.initialize();
    await ctl.tickets.buy(Product.ticket1);
    await pumpEventQueue();
    expect(ctl.tickets.count, 1);
    final g = ctl.game;
    while (!g.traineesFull) {
      g.mentorReferral();
      g.signMentor(g.sc.candidates.firstWhere((x) => x.place == Place.mentor));
      g.gym.money = 100000000;
    }
    expect(g.mentorBlock(), isNotNull);
    expect(await ctl.useTicket(), isNull);
    expect(ctl.tickets.count, 1);
  });

  test('買ったチケットは後から届いても数に入り、端末に残る。使うと1枚減る', () async {
    final store = FakeStore();
    final t = Tickets(purchases: store);
    await t.initialize();
    expect(t.prices[Product.ticket3], '¥800');
    await t.buy(Product.ticket3);
    await pumpEventQueue();
    expect(t.count, 3);
    // 買う画面を待っていないときに届いた分（アプリを落としている間に通った決済）も入る
    await store.deliver!(Product.ticket10);
    expect(t.count, 13);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(Tickets.key), 13);
    // 起動し直しても残る
    final again = Tickets(purchases: FakeStore());
    await again.initialize();
    expect(again.count, 13);

    final ctl = GameController(Game.newGame(7));
    ctl.tickets = again;
    final c = await ctl.useTicket();
    expect(c, isNotNull);
    expect(c!.f.stars, 5);
    expect(again.count, 12);
    expect(prefs.getInt(Tickets.key), 12);
  });

  test('返金されたら残りから引く（0より下にはしない）', () async {
    final store = FakeStore();
    final t = Tickets(purchases: store);
    await t.initialize();
    await store.deliver!(Product.ticket1);
    await store.revoke!(Product.ticket10);
    expect(t.count, 0);
  });

  test('チケットが0なら紹介してもらえない', () async {
    final ctl = GameController(Game.newGame(8));
    expect(await ctl.useTicket(), isNull);
    expect(ctl.game.sc.candidates.where((x) => x.place == Place.mentor), isEmpty);
  });

  testWidgets('チケットの画面：値段が並び、押すと買える。ストアが無ければ押せない', (tester) async {
    Lang.ja = true;
    final ctl = GameController(Game.newGame(9));
    final store = FakeStore();
    ctl.tickets = Tickets(purchases: store);
    await tester.runAsync(() => ctl.tickets.initialize());
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: Scaffold(body: TicketShop(ctl: ctl))));
    expect(find.text('￥300'), findsOneWidget);
    expect(find.text('￥2,400'), findsOneWidget);
    expect(find.textContaining('入れ直すと'), findsOneWidget);
    await tester.tap(find.text('￥800'));
    await tester.runAsync(() => pumpEventQueue());
    await tester.pump();
    expect(store.bought, [Product.ticket3]);
    expect(ctl.tickets.count, 3);
    expect(find.text('3枚 届いた'), findsOneWidget);

    final off = GameController(Game.newGame(10));
    off.tickets = Tickets.offline();
    await tester.runAsync(() => off.tickets.initialize());
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: Scaffold(body: TicketShop(ctl: off))));
    expect(find.textContaining('ストアにつながっていない'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed, isNull);
  });

  testWidgets('スカウト画面に名伯楽の紹介が出て、使うと★5の子が並ぶ', (tester) async {
    Lang.ja = true;
    tester.view.physicalSize = const Size(400 * 3, 860 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ctl = GameController(Game.newGame(11));
    final store = FakeStore();
    ctl.tickets = Tickets(purchases: store);
    await tester.runAsync(() async {
      await ctl.tickets.initialize();
      await store.deliver!(Product.ticket1);
    });
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: MentorBoxHost(ctl: ctl)));
    expect(find.text('チケット 残り1枚'), findsOneWidget);
    await tester.tap(find.text('紹介してもらう（1枚）'));
    await tester.runAsync(() => pumpEventQueue());
    await tester.pump();
    expect(ctl.tickets.count, 0);
    expect(ctl.game.sc.candidates.where((x) => x.place == Place.mentor).single.f.stars, 5);
    expect(yen(ScoutWork.mentorBonus), isNotEmpty);
  });
}

/// MentorBox だけを置く台
class MentorBoxHost extends StatelessWidget {
  const MentorBoxHost({super.key, required this.ctl});
  final GameController ctl;
  @override
  Widget build(BuildContext context) => Scaffold(body: ListView(children: [MentorBox(ctl: ctl)]));
}
