// 評価のお願い: 1回戦を突破した年の終わりに、端末で1度だけ。広告の直後と実績の窓には重ねない。
import 'dart:convert';

import 'package:basketball_career/gm/bot.dart';
import 'package:basketball_career/gm/career.dart';
import 'package:basketball_career/gm/profile.dart';
import 'package:basketball_career/monetization/monetization.dart';
import 'package:basketball_career/store/review_prompt.dart';
import 'package:basketball_career/ui/app.dart';
import 'package:basketball_career/ui/gm_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'monetization_test.dart' show FakeAds;

final _found = <bool, Map<String, dynamic>>{};

/// プレーオフの手前まで進めた任期(1シーズン進めるのに時間がかかるので、見つけたものを使い回す)。[win] なら1回戦を突破する年、でなければ突破しない年の種を探す。
Career _beforePlayoffs({required bool win}) {
  final json = _found[win] ??= () {
    for (var seed = 1; seed < 40; seed++) {
      final c = careerAt(seed, win ? 1 : 25)..startSeason();
      while (c.phase == Phase.season) {
        c.playBlock();
      }
      final before = jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>;
      c.playPlayoffs();
      if ((c.myResult >= ReviewPrompt.minResult) == win) return before;
    }
    throw StateError('合う種が無い');
  }();
  return Career.fromJson(jsonDecode(jsonEncode(json)) as Map<String, dynamic>);
}

void main() {
  // 手元の遅い機械でも、シーズンの計算で時間切れにしない
  setUpAll(() {
    _beforePlayoffs(win: true);
    _beforePlayoffs(win: false);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('突破した年に1度だけ頼む(起動し直しても)。出られない年・1回戦敗退では頼まない', () async {
    final p = await SharedPreferences.getInstance();
    var asked = 0;
    Future<void> req() async => asked++;
    final r = ReviewPrompt(p, request: req);
    await r.afterSeason(0);
    await r.afterSeason(1);
    expect(asked, 0);
    await r.afterSeason(2);
    expect(asked, 1);
    await r.afterSeason(5);
    await ReviewPrompt(p, request: req).afterSeason(5);
    expect(asked, 1);
  });

  test('頼めなくても例外を出さず、もう1度は頼まない', () async {
    final p = await SharedPreferences.getInstance();
    var asked = 0;
    final r = ReviewPrompt(p, request: () async {
      asked++;
      throw StateError('x');
    });
    await r.afterSeason(5);
    await r.afterSeason(5);
    expect(asked, 1);
  });

  test('全画面広告の直後は見送り、時間がたてば頼む', () async {
    final p = await SharedPreferences.getInstance();
    var asked = 0;
    var now = DateTime(2026, 12, 26);
    final m = Monetization(p, ads: FakeAds())..clock = () => now;
    final c = GmController(money: m, prefs: p, review: ReviewPrompt(p, request: () async => asked++));
    c.setCareer(_beforePlayoffs(win: true)..season = 2);
    await m.markDue();
    await c.playPlayoffs(); // 始める前に広告が出る
    c.pending.clear();
    expect(m.interstitialsShown, 1);
    await c.askReview();
    expect(asked, 0);
    now = now.add(const Duration(seconds: 31));
    await c.askReview();
    expect(asked, 1);
  });

  test('動画の直後も見送る', () async {
    final m = Monetization(await SharedPreferences.getInstance(), ads: FakeAds());
    expect(m.adJustShown, isFalse);
    await m.beforeRecover();
    expect(m.adJustShown, isTrue);
  });

  test('実績の窓が開いていれば、全部閉じてから頼む', () async {
    final p = await SharedPreferences.getInstance();
    var asked = 0;
    final c = GmController(prefs: p, review: ReviewPrompt(p, request: () async => asked++));
    c.setCareer(_beforePlayoffs(win: true));
    await c.playPlayoffs();
    c.pending
      ..clear()
      ..addAll([Achievement.firstTitle, Achievement.sweep]);
    await c.askReview();
    c.dismissAchievement();
    expect(asked, 0);
    c.dismissAchievement();
    await Future<void>.delayed(Duration.zero);
    expect(asked, 1);
  });

  for (final win in [true, false]) {
    testWidgets('画面で遊んで、${win ? '突破した' : '突破しない'}年の結果を閉じたあと', (t) async {
      t.view.physicalSize = const Size(844 * 3, 390 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final p = await SharedPreferences.getInstance();
      var asked = 0;
      final c = GmController(prefs: p, review: ReviewPrompt(p, request: () async => asked++));
      final car = _beforePlayoffs(win: win);
      c.setCareer(car);
      c.pending.clear();
      await t.pumpWidget(BasketballCareerApp(controller: c));
      await t.pumpAndSettle();

      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap(find.textContaining(RegExp('プレーオフを戦う|プレーオフの結果を見る')));
      if (car.phase == Phase.playoffs) await tap(find.byKey(const Key('po-all')));
      expect(car.phase, Phase.seasonEnd);
      // 実績の窓・優勝や振り返りの画面を全部閉じる
      for (var i = 0; i < 10; i++) {
        final nav = t.state<NavigatorState>(find.byType(Navigator).first);
        if (!nav.canPop()) break;
        expect(asked, 0, reason: '結果を見ている間は頼まない');
        nav.pop();
        await t.pumpAndSettle();
      }
      expect(asked, win ? 1 : 0);
    });
  }
}
