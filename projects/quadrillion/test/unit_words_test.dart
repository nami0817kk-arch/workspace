// 型ごとの「増やす」の言い方と、ネット型の作り替え（1.1.0+44）:
// - ネット型から「開く」をなくす。利用者はお金で買えず、宣伝・開発・口コミ・ランキングで増え、解約で減る。お金で増やせるのはサーバー（受け入れられる人数）だけ
// - ネットの1単位はサーバー1,000人分（前は利用者10万人）。出した直後は数千人分のサーバーと、数百〜数千人の利用者から始める
// - ほかの型もボタンの言葉を型に合わせる（店を開く・生産ラインを増やす・人を雇う・拠点を構える・作品を作る・設備を建てる）
// - 前の版のセーブのネットの数は、読むときに100倍に移し替える
// QUAD_SHOTS を渡すと、7つの型の事業の画面（足りないもの）と増やす小窓を、iPhone 横 844×390 の日英で書き出す
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:quadrillion/ui/sheets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bot.dart';
import 'support/shots.dart';

final _cjk = RegExp(r'[぀-ヿ㐀-鿿]');

Game _g([int year = 2010, int seed = 5]) => Game.newGame(SetupConfig(year: year, traits: const ['charm', 'careful']), rng: ParkMiller(seed));

void _month(Game g) {
  resolveEvents(g);
  g.nextQuarter();
  g.events.clear();
  g.hUsed = 0;
}

/// 型ごとの言い方の表（どれも7つの型をそろえて持つ）
const _tables = <String, Map<String, String?>>{
  'KIND_UNIT_JA': KIND_UNIT_JA,
  'KIND_COUNT_JA': KIND_COUNT_JA,
  'KIND_ADD_JA': KIND_ADD_JA,
  'KIND_ADD1_JA': KIND_ADD1_JA,
  'KIND_ADD_AT_JA': KIND_ADD_AT_JA,
  'KIND_ADD_MANY_JA': KIND_ADD_MANY_JA,
  'KIND_ADD_START_JA': KIND_ADD_START_JA,
  'KIND_ADD_DONE_JA': KIND_ADD_DONE_JA,
  'KIND_ADD_WANT_JA': KIND_ADD_WANT_JA,
  'KIND_ADD_NOTE_JA': KIND_ADD_NOTE_JA,
  'KIND_FULL_JA': KIND_FULL_JA,
  'KIND_SLACK_JA': KIND_SLACK_JA,
  'KIND_IDLE_JA': KIND_IDLE_JA,
  'KIND_UPG_JA': KIND_UPG_JA,
  'KIND_UPG_START_JA': KIND_UPG_START_JA,
  'KIND_UPG_DONE_JA': KIND_UPG_DONE_JA,
  'KIND_UPG_PIPE_JA': KIND_UPG_PIPE_JA,
  'KIND_CLOSE_JA': KIND_CLOSE_JA,
  'KIND_CLOSED_JA': KIND_CLOSED_JA,
  'KIND_WORK_JA': KIND_WORK_JA,
};

/// 型ごとに、始められる業種を1つ（資格や子会社で止まらないもの。安い順）
Industry? _indOf(Game g, String k) {
  final l = g.liveInds().where((i) => kindOf(i) == k && g.newIndBlock(i.id) == null && !g.biz.any((b) => b.ind == i.id)).toList()
    ..sort((a, b) => g.capexOf(a).compareTo(g.capexOf(b)));
  return l.firstOrNull;
}

/// 7つの型の事業を1つずつ持つ会社（許認可型は許可を早めに下ろし、数か月すすめる）
Game _seven() {
  final g = _g(2012, 9)..cash = 1e13;
  for (final k in KINDS) {
    final i = _indOf(g, k);
    if (i == null) continue;
    g.hUsed = 0;
    g.startBiz(i.id);
    final b = g.biz.last;
    if (b.lic > 0) b.lic = 1;
  }
  for (var m = 0; m < 8; m++) {
    _month(g);
  }
  g.undelegAll();
  g.calcAll();
  return g;
}

void main() {
  group('型ごとの言い方', () {
    test('表はどれも7つの型をそろえて持ち、日本語の鍵にはすべて英語がある', () {
      for (final e in _tables.entries) {
        for (final k in KINDS) {
          expect(e.value.containsKey(k), isTrue, reason: '${e.key} に $k が無い');
          final ja = e.value[k];
          if (ja == null) continue;
          expect(enText(ja), isNotNull, reason: '${e.key}[$k] の英語が無い: $ja');
          expect(_cjk.hasMatch(enText(ja)!), isFalse, reason: '${e.key}[$k] の英語に日本語: ${enText(ja)}');
        }
      }
      // 作品は改装できない
      expect(KIND_UPG_JA['hit'], isNull);
    });

    test('ボタンの言葉は型ごと（店を開く・生産ラインを増やす・サーバーを増やす・人を雇う・拠点を構える・作品を作る・設備を建てる）', () {
      expect(KIND_ADD_JA, {
        'shop': '店を開く',
        'factory': '生産ラインを増やす',
        'net': 'サーバーを増やす',
        'people': '人を雇う',
        'license': '拠点を構える',
        'hit': '作品を作る',
        'infra': '設備を建てる',
      });
      final g = _seven();
      for (final b in g.biz) {
        final k = g.kindB(b);
        expect(txIn(g.growLabel(b), 'ja'), KIND_ADD_JA[k], reason: k);
        expect(txIn(g.uw(b), 'ja'), KIND_UNIT_JA[k], reason: k);
      }
    });

    test('ネット型の言葉に「開く」「10万人」「設備」「店」が出ない', () {
      final g = _g(2010)..cash = 1e11;
      g.startBiz('sns');
      final b = g.biz.first;
      final texts = <String>[
        for (final e in _tables.entries)
          if (e.value['net'] != null) e.value['net']!,
        txIn(g.uw(b), 'ja'),
        txIn(g.growLabel(b), 'ja'),
        txIn(g.crewWord(b), 'ja'),
        g.unitCount(b, g.unitTotal(b)),
        txIn(g.unitsOf(b, 3), 'ja'),
      ];
      for (final t in texts) {
        for (final bad in ['開く', '開き', '開い', '利用者10万人', '設備', '改装', '売れ残']) {
          expect(t.contains(bad), isFalse, reason: '「$t」に「$bad」');
        }
      }
      expect(txIn(g.uw(b), 'ja'), 'サーバー');
      expect(g.unitCount(b, 5), '5,000人分');
    });
  });

  group('ネット型の作り替え', () {
    test('出した直後はサーバー5,000人分・利用者は数百〜数千人から始まる', () {
      for (final id in const ['sns', 'app', 'saas']) {
        final g = _g(2012)..cash = 1e11;
        g.startBiz(id);
        final b = g.biz.first;
        expect(g.unitTotal(b) * NET_UNIT_PEOPLE, 5000, reason: id);
        _month(g);
        final u = g.netUsers(b);
        // ignore: avoid_print
        print('$id: サーバー ${g.unitCount(b, g.unitTotal(b))}・利用者 ${u.round()}人・売上 ${b.rev.round()}円');
        expect(u, inInclusiveRange(100, 5000), reason: '$id の利用者 $u');
      }
    });

    test('サーバーを増やしても利用者は増えない（受け入れられる人数だけ増える）', () {
      final g = _g(2012)..cash = 1e11;
      g.startBiz('sns');
      final b = g.biz.first;
      _month(g);
      // 空きが多いうちは、サーバーを足しても固定費がかかるだけなので止める
      final site = g.siteKeys(g.home, 'net').first;
      b.power *= .3;
      g.calcAll();
      expect(g.utilization(b), lessThan(netAddUtil));
      expect(g.netRoomToAdd(b), 0);
      expect(msgKey(g.openUnits(b, site, 1)), startsWith('サーバーにはまだ空きがあります'));
      expect(msgKey(g.openBest(b, 10)), startsWith('サーバーにはまだ空きがあります'));
      // 入りたい人がサーバーを超えていれば増やせる
      b.power *= 6;
      b.crew = b.power * 2;
      g.calcAll();
      final p0 = b.power, cap0 = g.capRev(b), c0 = g.cash;
      final n = g.netRoomToAdd(b).toInt();
      expect(n, greaterThan(0));
      expect(msgKey(g.openUnits(b, site, n + 50)), startsWith('サーバーにはまだ空きがあります'), reason: '待っている人を大きく超えては積めない');
      final r = g.openUnits(b, site, n);
      expect(msgKey(r), KIND_ADD_START_JA['net'], reason: txIn(r, 'ja'));
      expect(g.cash, lessThan(c0), reason: 'サーバーにはお金がかかる');
      final x = b.pipe.firstWhere((x) => x.k == 'open');
      final news = <String>[];
      expect(g.finishUnitPipe(b, x, (m, [t = '']) => news.add(txIn(m, 'ja'))), isTrue);
      g.calcAll();
      expect(b.power, p0, reason: '利用者（客の力）はお金で増えない');
      expect(g.capRev(b), greaterThan(cap0), reason: '受け入れられる量は増える');
      expect(news.single, contains('受け入れられるようになりました'));
      expect(news.single, isNot(contains('開き')));
    });

    test('利用者は口コミで増え、市場が埋まると伸びが止まり、解約で減る', () {
      final g = _g(2012)..cash = 1e11;
      g.startBiz('sns');
      final b = g.biz.first;
      _month(g);
      final ch = g.prof(b).churn;
      // 市場が空いていて、サーバーにも空きがあれば、口コミで月に1割以上伸びる
      g.capKOf[b.id] = 1;
      b.share = 0;
      expect(g.netGrowth(b), greaterThan(.1));
      // サーバーが足りず入れない人がいると、口コミは鈍る
      g.capKOf[b.id] = .5;
      final slow = g.netGrowth(b);
      g.capKOf[b.id] = 1;
      expect(slow, lessThan(g.netGrowth(b)));
      // 市場が埋まると口コミは止まり、解約の分だけ減る（ランキングに載っていれば少し戻る）
      b.share = g.maxShareOf(b) * netRoomK;
      expect(g.netGrowth(b), closeTo(-ch + netRank, 1e-9));
      // 何もしない数か月で利用者が増える（お金を使わずに）
      final u0 = g.netUsers(b), s0 = g.unitTotal(b);
      g.calcAll();
      for (var m = 0; m < 6; m++) {
        _month(g);
      }
      expect(g.unitTotal(b), s0, reason: 'サーバーは勝手には増えない');
      expect(g.netUsers(b), greaterThan(u0), reason: '利用者は口コミで増える');
    });

    test('育ちきった規模の売上の水準は前と同じ（上限まで置いたサーバーの売上が、前の版の上限と同じ）', () {
      final g = _g(2012)..cash = 1e11;
      g.startBiz('sns');
      final b = g.biz.first;
      final p = g.prof(b);
      // 1単位は1/100、上限の数は100倍。売上の大きさは前と同じ（前の版の式で計算した値と比べる）。
      // 初期投資はサーバーの分だけ（前の1単位の初期投資には利用者を集める分も入っていた）
      final oldCapex = (indm['sns']!.capex * .3).clamp(5e6, 3e9).toDouble();
      expect(p.unitCapex * NET_UNIT_OLD, closeTo(oldCapex * NET_SERVER_SHARE, 1));
      expect(p.unitRev * NET_UNIT_OLD, closeTo(oldCapex * .12, 1));
      final oldCapUnits = g.ctryPop('jp') * .6 / 1e5;
      expect(g.capUnits(b) / NET_UNIT_OLD, closeTo(oldCapUnits, oldCapUnits * .02 + 1));
      // 本部の人（開発チーム）の要る数も、単位を細かくしても変わらない
      b.sites.clear();
      b.young
        ..clear()
        ..add(Cohort(s: 'jp/-/n', n: 30 * NET_UNIT_OLD, age: 40));
      expect(g.svNeed(b), 5, reason: '前の版の30単位（利用者300万人）と同じ');
    });

    test('前の版のセーブのネットの数は、読むときに100倍に移し替える（今の版のセーブは変えない）', () {
      final g = _g(2012)..cash = 1e11;
      g.startBiz('sns');
      final b = g.biz.first;
      for (var m = 0; m < 6; m++) {
        _month(g);
      }
      g.hUsed = 0;
      g.openUnits(b, 'jp/-/n', 3);
      final cpu = g.cos.expand((c) => c.biz).firstWhere((x) => kindOf(indm[x.ind]!) == 'net' && x.u > 0);
      final u = g.unitTotal(b), pend = g.pendingUnits(b), cu = cpu.u, cuy = cpu.uy;
      // 今の版のセーブはそのまま
      final now = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>, rng: ParkMiller(1));
      expect(now.unitTotal(now.biz.first), closeTo(u, 1e-6));
      expect(now.pendingUnits(now.biz.first), closeTo(pend, 1e-6));
      // 前の版のセーブ（印が無く、ネットの数は1/100）
      final j = jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>;
      expect(j['nu'], netUnitVersion);
      j.remove('nu');
      final bj = (j['biz'] as List).first as Map<String, dynamic>;
      for (final st in (bj['sites'] as Map).values) {
        (st as Map)['n'] = (st['n'] as num) / NET_UNIT_OLD;
      }
      for (final y in bj['young'] as List) {
        (y as Map)['n'] = (y['n'] as num) / NET_UNIT_OLD;
      }
      for (final x in bj['pipe'] as List) {
        if ((x as Map)['k'] == 'open') x['pw'] = (x['pw'] as num) / NET_UNIT_OLD;
      }
      for (final c in j['cos'] as List) {
        for (final x in (c as Map)['biz'] as List) {
          final m = x as Map;
          if (kindOf(indm[m['ind']]!) != 'net') continue;
          if (m['u'] != null) m['u'] = (m['u'] as num) / NET_UNIT_OLD;
          if (m['uy'] != null) m['uy'] = (m['uy'] as num) / NET_UNIT_OLD;
        }
      }
      final back = Game.fromJson(j, rng: ParkMiller(1));
      final c = back.biz.first;
      expect(back.unitTotal(c), closeTo(u, 1e-6), reason: '100倍にも1/100にも化けない');
      expect(back.pendingUnits(c), closeTo(pend, 1e-6));
      final cb = back.cos.expand((c) => c.biz).firstWhere((x) => x.ind == cpu.ind && (x.u - cu).abs() < 1e-6 * (cu + 1));
      expect(cb.uy, closeTo(cuy, 1e-6 * (cuy + 1)));
      // 読み直したセーブには印が付き、もう一度読んでも変わらない
      final again = Game.fromJson(jsonDecode(jsonEncode(back.toJson())) as Map<String, dynamic>, rng: ParkMiller(1));
      expect(again.unitTotal(again.biz.first), closeTo(u, 1e-6));
    });

    test('自動の手（部下の提案・任せた責任者）も、利用者が入れないときだけサーバーを足し、言い方はネットの言葉', () {
      final g = _g(2012)..cash = 1e11;
      g.startBiz('sns');
      final b = g.biz.first;
      _month(g);
      // 空きがあるうちは足さない
      g.capKOf[b.id] = 1;
      expect(g.growOpt(b, g.cash, want: 10), isNull);
      // 入れない人がいれば、その分だけ足す
      b.power *= 3;
      b.crew = b.power * 2;
      g.calcAll();
      expect(g.capKOf[b.id], lessThan(.97));
      final o = g.growOpt(b, g.cash, want: 10)!;
      expect(msgKey(o.l), KIND_ADD_WANT_JA['net']);
      expect(o.cost / g.unitCapexAvg(b), lessThanOrEqualTo(g.unitTotal(b) * 6), reason: '要る分を大きく超えて積まない（want 10 は前の10単位＝1,000単位）');
    });
  });

  group('画面', () {
    setUpAll(loadRealFonts);
    for (final lang in const ['ja', 'en']) {
      testWidgets('7つの型の事業の画面と増やす小窓 844×390（$lang）', (tester) async {
        final g = _seven();
        expect(g.biz.map(g.kindB).toSet(), KINDS.toSet(), reason: '7つの型がそろう');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final ctl = GameController(prefs: prefs, newRandom: () => ParkMiller(77), lang: lang);
        L.lang = lang;
        addTearDown(() => L.lang = 'ja');
        ctl.game = g;
        tester.view.physicalSize = const Size(844, 390);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final key = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(key: key, child: QuadrillionApp(controller: ctl)));
        await tester.pump();
        ctl.setTab('biz');
        for (final b in g.biz) {
          final k = g.kindB(b);
          ctl.selectBiz(b.id);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 800));
          expect(tester.takeException(), isNull, reason: k);
          // 足りないもの（増やすボタンと注）
          final needs = find.byKey(ValueKey('biz-needs-${b.id}'));
          expect(needs, findsOneWidget, reason: k);
          await tester.ensureVisible(needs);
          await tester.pump();
          final shown = [for (final w in tester.widgetList<RichText>(find.descendant(of: needs, matching: find.byType(RichText)))) w.text.toPlainText()].join('\n');
          final units = [
            for (final w in tester.widgetList<RichText>(find.descendant(of: find.byKey(ValueKey('biz-units-${b.id}')), matching: find.byType(RichText)))) w.text.toPlainText()
          ].join('\n');
          if (lang == 'ja') {
            if (k != 'shop' && b.lic == 0) expect(shown, contains(KIND_ADD_JA[k]), reason: '$k: $shown');
            if (k == 'net') {
              for (final bad in ['開く', '利用者10万人', '設備']) {
                expect(shown.contains(bad), isFalse, reason: 'ネットの「足りないもの」に「$bad」: $shown');
              }
              expect(units, contains('利用者'));
              expect(units, contains('サーバー'));
            }
          } else {
            for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
              expect(_cjk.hasMatch(w.text.toPlainText()), isFalse, reason: '$k: 英語の画面に日本語「${w.text.toPlainText()}」');
            }
          }
          await shot(tester, key, 'needs_${k}_$lang', pixelRatio: 1);
          // 増やす小窓
          openBuild(ctl, b);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull, reason: '$k の小窓');
          // 下の画面の行き先のボタン（「人」を開く など）は除いて、小窓の文を見る
          final nav = RegExp(r'^「[^」]+」を開く$');
          final sheet = [
            for (final w in tester.widgetList<RichText>(find.byType(RichText)))
              if (!nav.hasMatch(w.text.toPlainText())) w.text.toPlainText()
          ].join('\n');
          if (lang == 'ja') {
            expect(sheet, contains(tr('「{0}」で{1}', [indm[b.ind]!.name, KIND_ADD_JA[k]])), reason: k);
            if (k == 'net') {
              expect(sheet, contains('利用者はお金では増やせません'));
              for (final bad in ['開く', '利用者10万人', '改装', '1〜2年']) {
                expect(sheet.contains(bad), isFalse, reason: 'ネットの小窓に「$bad」: ${sheet.split('\n').where((l) => l.contains(bad)).join(' / ')}');
              }
            }
            if (k == 'hit') expect(sheet.contains('改装'), isFalse, reason: '作品は改装しない');
          } else {
            expect(_cjk.hasMatch(sheet), isFalse, reason: '$k の小窓の英語に日本語: $sheet');
          }
          await shot(tester, key, 'grow_${k}_$lang', pixelRatio: 1);
          ctl.closeSheet();
          await tester.pump(const Duration(seconds: 1));
        }
      });
    }
  });
}
