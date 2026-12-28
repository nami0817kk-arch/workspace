/// 新人選手チケットの画面を、点検用と課金の審査用(App Store Connect に1枚ずつ付ける)に撮る。CI では回らない。手元で:
///
///     flutter test tool/screenshots/rookie_review_test.dart [--dart-define=LANG=en]
///
/// 出力: `build/rookie_review/<言語>/*.png`。撮ったら必ず目で見る。
library;

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:basketball_career/gm/bot.dart';
import 'package:basketball_career/gm/career.dart';
import 'package:basketball_career/gm/combos.dart';
import 'package:basketball_career/gm/draft_show.dart';
import 'package:basketball_career/gm/personality.dart';
import 'package:basketball_career/gm/player.dart';
import 'package:basketball_career/gm/rookie.dart';
import 'package:basketball_career/l10n/lang.dart';
import 'package:basketball_career/monetization/monetization.dart';
import 'package:basketball_career/ui/app.dart';
import 'package:basketball_career/ui/gm/draft_show_screen.dart';
import 'package:basketball_career/ui/gm/hub_screen.dart';
import 'package:basketball_career/ui/gm/player_card.dart';
import 'package:basketball_career/ui/gm/rookie_screen.dart';
import 'package:basketball_career/ui/gm/style.dart';
import 'package:basketball_career/ui/gm_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/monetization_test.dart' show FakeAds, FakeStore;

final _shot = GlobalKey();

Future<void> _save(WidgetTester t, String name) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 300));
  await t.runAsync(() async {
    final b = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final data = await (await b.toImage(pixelRatio: 3)).toByteData(format: ui.ImageByteFormat.png);
    File('build/rookie_review/${isEn ? 'en' : 'ja'}/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('撮る', (t) async {
    await t.runAsync(() async {
      for (final (family, files) in [
        ('NotoSansJP', ['assets/fonts/NotoSansJP-Regular.ttf', 'assets/fonts/NotoSansJP-Bold.ttf']),
        ('MaterialIcons', ['${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']),
      ]) {
        final l = FontLoader(family);
        for (final f in files) {
          l.addFont(Future.value(ByteData.view(File(f).readAsBytesSync().buffer)));
        }
        await l.load();
      }
    });
    t.view.physicalSize = const Size(874, 402);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      Monetization.ticketKey: jsonEncode({'n': 0, 'g': <String>[]})
    });
    final prefs = await SharedPreferences.getInstance();
    final money = Monetization(prefs, ads: FakeAds(), store: FakeStore());
    final c = GmController(prefs: prefs, money: money, seedSource: Random(7));
    final car = (await t.runAsync(() async {
      final car = careerAt(1, 28);
      while (car.phase != Phase.draft) {
        if (car.phase == Phase.seasonEnd) car.fired = false;
        botStep(car);
      }
      return car;
    }))!;
    c.setCareer(car);
    c.pending.clear();
    c.lotteryShownSeason = car.season;
    final plan = RookiePlan(
        name: isEn ? 'Ren Saeki' : '佐伯 蓮', jersey: 7, pos: Pos.pg, face: 6, tone: 1, hair: 7, grade: 'S', growth: GrowthType.late, traits: [Trait.leader, Trait.clutch, Trait.grinder]);
    plan.role = RookiePlan.rolesFor(plan.pos).first;
    assert(Role.values.contains(plan.role));
    c.rookieDraft = plan;

    Future<void> show(Widget home) async {
      await t.pumpWidget(const SizedBox()); // 前の画面の小窓やタブを残さない
      await t.pumpWidget(RepaintBoundary(
        key: _shot,
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: gmTheme(), builder: (context, child) => appMediaClamp(context, TabletScale(child: child!)), home: home),
      ));
      await t.pumpAndSettle();
    }

    await show(HubScreen(c: c));
    await _save(t, '01_draft');
    await show(HubScreen(c: c, initialTab: 1));
    await _save(t, '02_roster');
    await show(RookieScreen(c: c));
    await _save(t, '03_create');
    await t.drag(find.byKey(const Key('rookie-choices')), const Offset(0, -260));
    await t.pumpAndSettle();
    await _save(t, '04_create2');
    await t.drag(find.byKey(const Key('rookie-choices')), const Offset(0, -900));
    await t.pumpAndSettle();
    await _save(t, '05_create3');
    await t.tap(find.byKey(const Key('rookie-go')));
    await t.pumpAndSettle();
    await _save(t, '06_shop');
    car.rookieNext = plan.copy()..token = 'x';
    await show(HubScreen(c: c));
    await _save(t, '07_draft_waiting');
    await show(RookieScreen(c: c));
    await _save(t, '08_edit');
    final n = car.draftLog.length;
    c.pickRookie();
    final since = picksSince(car, n);
    await show(Scaffold(body: Builder(builder: (ctx) => TextButton(onPressed: () => showPickReveal(Navigator.of(ctx), c, since.first, since.skip(1).toList()), child: const Text('x')))));
    await t.tap(find.text('x'));
    await t.pumpAndSettle(const Duration(milliseconds: 200));
    await _save(t, '09_reveal');
    final p = car.me.roster.firstWhere((p) => p.made != null);
    await show(Scaffold(body: SingleChildScrollView(child: Column(children: [PlayerCardHeader(p: p, team: car.mine), RatingsPanel(p: p)]))));
    await _save(t, '10_card');
    await show(HubScreen(c: c, initialTab: 1));
    await _save(t, '11_roster_after');
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
