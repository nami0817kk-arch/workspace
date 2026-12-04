// 社長の画面・5種類の人脈・足した社長の行動・相棒でできること（1.1.0+45。game_circle.dart と ui/pres_screen.dart）。
// 画面は横向きの 844×390・1194×834 の日英で崩れず、英語に日本語が残らないこと。
// QUAD_SHOTS にフォルダを渡すと PNG に書き出す（画像はコミットしない）
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:quadrillion/ui/sheets.dart';
import 'package:quadrillion/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bot.dart';
import 'support/shots.dart';

final _cjk = RegExp(r'[぀-ヿ㐀-鿿]');

void _noJa(WidgetTester tester, String where) {
  for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
    final s = w.text.toPlainText();
    expect(_cjk.hasMatch(s), isFalse, reason: '$where: 英語の画面に日本語「$s」');
  }
}

/// 事業を持ち、宿敵のいる遊び（2年ほど進めたもの）
Game _game([int months = 24]) {
  final g = Game.newGame(SetupConfig(mode: 'world', year: 1990, traits: const ['charm', 'careful']), rng: ParkMiller(7));
  for (var m = 0; m < months && g.over == null; m++) {
    botMonth(g, units: true, focus: true);
  }
  resolveEvents(g);
  g.events.clear();
  g.cash = 5e9;
  g.hUsed = 0;
  return g;
}

/// 相棒を1人足す（株10%）
Person _partner(Game g, {int amb = 50, double loy = 60}) {
  final p = g.mkPerson(.5)
    ..partner = true
    ..stake = 10
    ..amb = amb
    ..loy = loy;
  g.sh.own -= 10;
  g.sh.pt = g.sh.pt + 10;
  g.staff.add(p);
  return p;
}

/// 月を1つ進める（出来事は片付けない）
void _month(Game g) {
  g.nextQuarter();
  g.hUsed = 0;
}

/// 引いた数を数える乱数
class _Count implements math.Random {
  final math.Random r;
  int n = 0;
  _Count(this.r);
  @override
  double nextDouble() {
    n++;
    return r.nextDouble();
  }

  @override
  int nextInt(int max) {
    n++;
    return r.nextInt(max);
  }

  @override
  bool nextBool() {
    n++;
    return r.nextBool();
  }
}

Game _reload(Game g) => Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>, rng: ParkMiller(3));

void main() {
  setUpAll(loadRealFonts);
  group('人脈（5種類）', () {
    test('会うほど育つが、高いほど伸びにくい。同じ月に二度は会えない', () {
      final g = _game(0);
      final gains = <double>[];
      for (var i = 0; i < 6; i++) {
        final v0 = g.nwOf('bank');
        expect(tx(g.meetNet('bank')), contains('銀行'));
        gains.add(g.nwOf('bank') - v0);
        // 同じ月にもう一度は会えない（時間もお金も使わない）
        final h = g.hUsed, c = g.cash;
        expect(tx(g.meetNet('bank')), contains('今月はもう'));
        expect(g.hUsed, h);
        expect(g.cash, c);
        g.turn++;
        g.hUsed = 0;
      }
      for (var i = 1; i < gains.length; i++) {
        expect(gains[i], lessThan(gains[i - 1]), reason: '$gains');
      }
      expect(g.nwOf('bank'), lessThan(100));
      // ほかの人脈は動かない
      expect(g.nwOf('gov'), 0);
    });

    test('会わずにいると毎月少しずつ薄れる（会ったばかりの月は薄れない）', () {
      final g = _game(2);
      g.meetNet('ind');
      final v = g.nwOf('ind');
      _month(g);
      expect(g.nwOf('ind'), v, reason: '会った月は薄れない');
      _month(g);
      _month(g);
      expect(g.nwOf('ind'), lessThan(v));
      expect(g.netFading('ind'), isTrue);
    });

    test('時間とお金を使う。海外は出張なので長い', () {
      final g = _game(0);
      final c0 = g.cash;
      g.meetNet('intl');
      expect(g.hUsed, hoursOf['netIntl']);
      expect(g.cash, closeTo(c0 - g.netCost('intl'), 1));
      g.meetNet('gov');
      expect(g.hUsed, hoursOf['netIntl']! + hoursOf['net']!);
    });

    test('効き目：銀行は借りられる額・金利、業界は採用の質、政界は許可、海外は慣れ', () {
      final g = _game(12);
      final lim0 = g.borrowLimit(), rate0 = g.loanRate(), q0 = g.hireMarket().q, ad0 = g.adapt0('us', 'own');
      g.circle.nw.addAll({'bank': 80, 'ind': 80, 'gov': 80, 'intl': 80});
      expect(g.borrowLimit(), greaterThan(lim0));
      expect(g.loanRate(), lessThan(rate0));
      expect(g.hireMarket().q, closeTo(q0 + .4, .001));
      expect(g.licF(), closeTo(.68, .001));
      expect(g.adapt0('us', 'own'), greaterThanOrEqualTo(ad0));
      // 強くしすぎない（前の「人脈 5」の +0.5 を超えない）
      g.circle.nw.addAll({'bank': 99.9, 'ind': 99.9});
      expect(g.bankLimitF(), lessThanOrEqualTo(1.5));
      expect(g.hireQAdd(), lessThanOrEqualTo(.5));
    });

    test('古いセーブの「人脈 0〜5」は5種類に移し替える', () {
      final g = _game(3);
      final j = jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>;
      j.remove('circle');
      j['net'] = 5;
      final back = Game.fromJson(j, rng: ParkMiller(3));
      expect(back.net, 0);
      expect(back.nwOf('bank'), 95);
      expect(back.nwOf('ind'), 95);
      expect(back.nwOf('vc'), 50);
      expect(back.nwOf('gov'), 50);
      expect(back.nwOf('intl'), 30);
      // 前と同じくらいの効き目（人脈5 = 借りる枠の倍率 1.5）
      expect(back.bankLimitF(), closeTo(1.475, .01));
      // 人脈の無いセーブはそのまま0
      final j2 = jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>..remove('circle');
      expect(Game.fromJson(j2, rng: ParkMiller(3)).netTotal(), g.netTotal());
    });

    test('保存して読み直しても人脈と会った月が残る', () {
      final g = _game(0);
      g.meetNet('vc');
      g.meetNet('gov');
      final back = _reload(g);
      expect(back.nwOf('vc'), g.nwOf('vc'));
      expect(back.netMetNow('gov'), isTrue);
    });

    test('試作との一致を見る遊び（extras を切る）では、前の人脈のまま', () {
      final g = Game.newGame(SetupConfig(mode: 'world', year: 1980, traits: const ['charm', 'careful']), rng: ParkMiller(1), extras: false);
      expect(g.presAct('net'), isNotNull);
      expect(g.net, 1);
      expect(g.netTotal(), 0);
      expect(g.bankLimitF(), closeTo(1.1, 1e-9));
    });
  });

  group('足した社長の行動', () {
    test('現場を回る：その事業が少し強くなり、問題が見つかる。月に1回まで', () {
      final g = _game();
      final b = g.biz.first;
      g.calcAll();
      final r0 = b.rev;
      final m = tx(g.visitSite(b));
      expect(m, contains('現場を回りました'));
      expect(g.hUsed, hoursOf['visit']);
      expect(g.visitF(b), 1.04);
      // 店などの数で売上が頭打ちの事業もあるので、下がらないことだけを見る
      expect(b.rev, greaterThanOrEqualTo(r0 * (1 - 1e-9)));
      expect(tx(g.visitSite(b)), contains('月に1回'));
      expect(g.hUsed, hoursOf['visit']);
      // 3か月で切れる
      for (var i = 0; i < 3; i++) {
        _month(g);
      }
      expect(g.visitF(b), 1);
    });

    test('取引先を回る：原価が2%安くなる（1年）', () {
      final g = _game();
      final b = g.biz.first;
      g.calcAll();
      final p0 = b.profit;
      expect(tx(g.visitSuppliers(b)), contains('2%'));
      expect(g.circle.supply[b.id], g.turn + 12);
      if ((g.cogsOf[b.id] ?? 0) > 0) {
        expect(g.supplySave(b), greaterThan(0));
        expect(b.profit, greaterThan(p0));
      }
    });

    test('採用の場に出る：月の終わりの候補が増え、質が上がる', () {
      final g = _game();
      final q0 = g.hireMarket().q;
      expect(tx(g.jobFair()), contains('採用の場'));
      expect(g.hireMarket().q, closeTo(q0 + .4, 1e-9));
      expect(g.hireMidAdd(), 1);
    });

    test('宿敵の社長と会う：関係が良くなり、手の内が分かる。関係が良いと提携の話が出る', () {
      final g = _game(48);
      final rs = g.meetableRivals();
      if (rs.isEmpty) return;
      final c = rs.first;
      c.rel = 30;
      final m = tx(g.meetRival(c));
      expect(m, contains('会いました'));
      expect(c.rel, 38);
      expect(g.circle.intel[c.id], g.turn);
      if (!c.rival!.allied) expect(g.events.any((e) => e.k == 'alliance'), isTrue);
    });

    test('家族と過ごす：体力が戻り、子どもが育つ', () {
      final g = _game(0);
      g.stamina = 50;
      final k = g.mkPerson(0)
        ..kid = true
        ..age = 10;
      g.kids.add(k);
      final sum0 = Game.totOf(k);
      expect(tx(g.familyTime()), contains('家族と過ごしました'));
      expect(g.stamina, 62);
      expect(Game.totOf(k), sum0 + 1);
      expect(tx(g.familyTime()), contains('月に1回'));
    });
  });

  group('相棒', () {
    test('飲みに行く：忠誠が上がり、野心と悩みが分かる。独立の前触れに気づける', () {
      final g = _game(0);
      final p = _partner(g, amb: 80, loy: 40);
      expect(p.ambKnown, isFalse);
      final m = tx(g.ptDrink(p));
      expect(p.loy, greaterThan(40));
      expect(p.ambKnown, isTrue);
      expect(g.circle.pt[p.id]!.worry, 'big');
      expect(m, contains('独立'));
      expect(tx(g.ptDrink(p)), contains('今月もう'));
    });

    test('大きな仕事を任せる：任せている間は手が回らず、片付くとその手に社長の時間がかからない', () {
      final g = _game();
      final p = _partner(g);
      p.ab['kai'] = 90;
      g.biz.first.mgr = p.id;
      g.calcAll();
      final m0 = g.mgrMult(g.biz.first);
      expect(tx(g.ptAssign(p, 'start')), contains('任せました'));
      expect(g.ptBusy(p), isTrue);
      expect(g.mgrMult(g.biz.first), lessThan(m0));
      expect(tx(g.ptAssign(p, 'enter')), contains('進めています'));
      // 片付くまで回す（うまくいくかは別の並びのくじ。何度か任せれば一度は片付く）
      for (var i = 0; i < 24 && (g.circle.vouch['start'] ?? 0) == 0; i++) {
        _month(g);
        if (!g.ptBusy(p) && g.partners().contains(p)) g.ptAssign(p, 'start');
      }
      expect(g.circle.vouch['start'], greaterThan(0));
      expect(g.needT('start'), isNull);
      final h = g.hUsed;
      g.useT('start');
      expect(g.hUsed, h, reason: '相棒の下ごしらえで時間がかからない');
      g.useT('start');
      expect(g.hUsed, greaterThan(h), reason: '2回目からは時間がかかる');
    });

    test('人脈を借りる：出身の人脈で社長の人脈が育つ（半年に1回）', () {
      final g = _game(0);
      final p = _partner(g);
      final n = g.ptNet(p);
      final v0 = g.nwOf(n.k);
      expect(tx(g.ptIntro(p)), contains('紹介'));
      expect(g.nwOf(n.k), greaterThan(v0));
      expect(tx(g.ptIntro(p)), contains('半年に1回'));
    });

    test('役職：財務の責任者は金利と借りる枠、副社長は会議の時間に効く。1つの役職は1人まで', () {
      final g = _game();
      final a = _partner(g), b = _partner(g);
      final r0 = g.loanRate(), m0 = g.hMeet();
      g.ptSetRole(a, 'cfo');
      expect(g.loanRate(), closeTo(r0 - .003, 1e-9));
      g.ptSetRole(b, 'vp');
      expect(g.hMeet(), lessThan(m0 * 1.1 * .9));
      g.ptSetRole(b, 'cfo');
      expect(g.roleHolder('cfo'), b);
      expect(g.circle.pt[a.id]!.role, isNull);
    });

    test('株を足す：持ち分の合計は変わらず、1年に1回まで', () {
      final g = _game(0);
      final p = _partner(g);
      final tot0 = g.sh.own + g.sh.pt;
      final l0 = p.loy;
      g.ptAddStake(p);
      expect(p.stake, 12);
      expect(g.sh.own + g.sh.pt, closeTo(tot0, 1e-9));
      expect(g.sh.pt, closeTo(g.partners().fold(0.0, (a, x) => a + x.stake), 1e-9));
      expect(p.loy, greaterThan(l0));
      expect(tx(g.ptAddStake(p)), contains('1年に1回'));
    });

    test('後継ぎにする：引退すると相棒が社長を継ぎ、株は社長の持ち株になる', () {
      final g = _game();
      final p = _partner(g);
      final own0 = g.sh.own;
      g.ptHeir(p);
      expect(g.succ, p.id);
      expect(tx(g.retire()), contains('社長になりました'));
      expect(g.pres.name, p.name);
      expect(g.partners(), isEmpty);
      expect(g.sh.own, closeTo(own0 + 10, 1e-9));
      expect(g.sh.pt, closeTo(0, 1e-9));
    });

    test('創業からの相棒は、取締役会で社長の味方をする', () {
      final g = _game(0);
      final p = _partner(g);
      final o0 = g.oustChance();
      p.tenure = founderMonths;
      expect(g.ptFounder(p), isTrue);
      expect(g.oustChance(), lessThanOrEqualTo(o0));
      _month(g);
      expect(g.circle.pt[p.id]!.founder, isTrue);
    });

    test('意見がぶつかる出来事：保存しても残り、押し切ると忠誠が下がり、あとで答え合わせがある', () {
      final g = _game();
      final p = _partner(g, loy: 70);
      final b = g.biz.first;
      g.events.add(g.evPtClash(p, 'cut', b: b, m0: b.profit));
      final back = _reload(g);
      final e = back.events.firstWhere((e) => e.k == 'pclash');
      expect(e.choices.length, 2);
      final bp = back.staffById(p.id)!;
      final l0 = bp.loy;
      e.choices.first.f();
      expect(bp.loy, l0 - 8);
      expect(back.circle.verdicts, hasLength(1));
      // 答え合わせも保存で残る
      final back2 = _reload(back);
      expect(back2.circle.verdicts, hasLength(1));
      back2.events.clear();
      final logs = <String>[];
      for (var i = 0; i < 7; i++) {
        logs.addAll(back2.nextQuarter().map((x) => tx(x.m)));
        back2.events.clear();
      }
      expect(back2.circle.verdicts, isEmpty);
      expect(logs.any((m) => m.contains('言うとおり') || m.contains('見立てが正しかった')), isTrue, reason: logs.join('\n'));
    });

    test('事業を売ると、相棒が反対することがある（出来事は保存で残る）', () {
      final g = _game(36);
      _partner(g, amb: 90);
      var seen = false;
      for (var i = 0; i < 20 && !seen && g.biz.length > 1; i++) {
        g.sellBiz(g.biz.last);
        g.hUsed = 0;
        g.nextQuarter();
        seen = g.events.any((e) => e.k == 'pclash');
        if (!seen) g.events.clear();
      }
      if (!seen) return;
      final back = _reload(g);
      expect(back.events.any((e) => e.k == 'pclash'), isTrue);
    });

    test('引き抜きの誘い：保存しても残り、引き留められる', () {
      final g = _game(0);
      final p = _partner(g, loy: 50);
      g.events.add(g.evPtPoach(p));
      final back = _reload(g);
      final e = back.events.firstWhere((e) => e.k == 'ppoach');
      final bp = back.staffById(p.id)!;
      e.choices.first.f();
      expect(bp.stake, 12);
      expect(bp.loy, greaterThan(50));
      expect(back.partners(), contains(bp));
    });

    test('人脈と相棒の手・毎月の動きは、ゲームの乱数を使わない（別の並びだけ）', () {
      final g = _game(6);
      final a = _partner(g, amb: 90, loy: 30), b = _partner(g);
      final c = _Count(g.rng);
      g.rng = c;
      g.ptAssign(a, 'start');
      g.circleNote('sell', ind: g.biz.first.ind);
      g.meetNet('bank');
      g.familyTime();
      g.ptDrink(b);
      g.ptIntro(b);
      g.visitSite(g.biz.first);
      for (var i = 0; i < 36; i++) {
        g.circleMonthly((m, [t = '']) {});
        g.turn++;
      }
      expect(c.n, 0);
    });
  });

  group('社長の画面', () {
    Future<(GameController, GlobalKey)> open(WidgetTester tester, Size size, String lang, Game g) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ctl = GameController(prefs: prefs, newRandom: () => ParkMiller(5), lang: lang);
      L.lang = lang;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(() => L.lang = 'ja');
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: QuadrillionApp(controller: ctl)));
      await tester.pump();
      ctl.game = g;
      ctl.render();
      await tester.pump();
      return (ctl, key);
    }

    Game rich() {
      final g = _game(36);
      final a = _partner(g, amb: 80, loy: 45), b = _partner(g, amb: 30, loy: 80);
      a.tenure = founderMonths + 3;
      g.ptSetRole(a, 'vp');
      g.ptDrink(a);
      g.ptAssign(b, 'enter');
      g.meetNet('bank');
      g.meetNet('ind');
      g.circle.nw['gov'] = 35;
      g.circle.met['gov'] = g.turn - 5;
      g.hUsed = 52;
      g.succ = b.id;
      return g;
    }

    for (final size in const [Size(844, 390), Size(1194, 834)]) {
      for (final lang in const ['ja', 'en']) {
        final tag = '${size.width.round()}x${size.height.round()}_$lang';
        testWidgets('上の帯の近道から社長の画面が開き、崩れない $tag', (tester) async {
          final g = rich();
          final (ctl, key) = await open(tester, size, lang, g);
          final btn = find.byKey(const ValueKey('pres-open'));
          expect(btn, findsOneWidget);
          await tester.tap(btn);
          await tester.pump();
          expect(ctl.tab, 'pres');
          await tester.pump(const Duration(milliseconds: 800));
          expect(tester.takeException(), isNull);
          for (final k in ['pres-band', 'pres-ab']) {
            expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
          }
          if (lang == 'en') _noJa(tester, 'pres top');
          await shot(tester, key, 'pres_top_$tag', pixelRatio: 1.5);
          final scroller = find.descendant(of: find.byKey(const PageStorageKey('tab-pres')), matching: find.byType(Scrollable)).first;
          // 長さは約2画面分まで（はじめの形。相棒の欄と人脈の説明はたたんである）
          final sc = tester.state<ScrollableState>(scroller);
          final view = sc.position.viewportDimension;
          // ignore: avoid_print
          print('社長の画面の長さ $tag: ${sc.position.maxScrollExtent + view} / 見える高さ $view');
          // 送る量が見える高さの2つ分まで（iPhone 横では約1.7、iPad 横ではほぼ送らない）
          final len = sc.position.maxScrollExtent;
          expect(len, lessThan(view * 2), reason: '送る量 $len / 見える高さ $view');
          // 相棒の欄を開く
          final p = g.partners().first;
          ctl.toggleShown('pt-${p.id}');
          ctl.toggleShown('detail-pres-net');
          await tester.pump();
          await tester.scrollUntilVisible(find.byKey(const ValueKey('pres-net')), 120, scrollable: scroller);
          await tester.pump(const Duration(milliseconds: 400));
          if (lang == 'en') _noJa(tester, 'pres net');
          await shot(tester, key, 'pres_net_$tag', pixelRatio: 1.5);
          await tester.scrollUntilVisible(find.byKey(const ValueKey('pres-family')), 120, scrollable: scroller);
          await tester.pump(const Duration(milliseconds: 400));
          if (lang == 'en') _noJa(tester, 'pres acts');
          await shot(tester, key, 'pres_acts_$tag', pixelRatio: 1.5);
          await tester.scrollUntilVisible(find.byKey(ValueKey('pt-drink-${p.id}')), 120, scrollable: scroller);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'pres partners');
          await shot(tester, key, 'pres_partners_$tag', pixelRatio: 1.5);
          // 押すと手が打てる（飲みに行く）
          final l0 = p.loy;
          tester.widget<Btn>(find.byKey(ValueKey('pt-drink-${p.id}'))).onTap!();
          await tester.pump();
          expect(p.loy, greaterThanOrEqualTo(l0));
          ctl.closeSheet();
          await tester.pump();
          // 人脈の「会う」
          await tester.scrollUntilVisible(find.byKey(const ValueKey('net-vc')), -120, scrollable: scroller);
          final v0 = g.nwOf('vc');
          tester.widget<Btn>(find.byKey(const ValueKey('net-vc'))).onTap!();
          await tester.pump();
          expect(g.nwOf('vc'), greaterThan(v0));
          ctl.closeSheet();
          await tester.pump();
        });

        testWidgets('相棒の出来事の小窓 $tag', (tester) async {
          final g = rich();
          final (ctl, key) = await open(tester, size, lang, g);
          final p = g.partners().first;
          final b = g.biz.first;
          final e = g.evPtClash(p, 'cut', b: b, m0: b.profit);
          g.events.add(e);
          showEvent(ctl, e, then: ctl.closeSheet);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'clash');
          await shot(tester, key, 'pres_clash_$tag', pixelRatio: 1.5);
          ctl.closeSheet();
          final e2 = g.evPtPoach(p);
          g.events.add(e2);
          showEvent(ctl, e2, then: ctl.closeSheet);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'poach');
          await shot(tester, key, 'pres_poach_$tag', pixelRatio: 1.5);
        });

        testWidgets('相棒の小窓（任せる・役職）$tag', (tester) async {
          final g = rich();
          final (ctl, key) = await open(tester, size, lang, g);
          ctl.setTab('pres');
          final p = g.partners().first;
          ctl.toggleShown('pt-${p.id}');
          await tester.pump();
          final scroller = find.descendant(of: find.byKey(const PageStorageKey('tab-pres')), matching: find.byType(Scrollable)).first;
          await tester.scrollUntilVisible(find.byKey(ValueKey('pt-role-${p.id}')), 120, scrollable: scroller);
          await tester.pump();
          tester.widget<Btn>(find.byKey(ValueKey('pt-task-${p.id}'))).onTap!();
          await tester.pump(const Duration(milliseconds: 400));
          expect(ctl.sheet, isNotNull);
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'task');
          await shot(tester, key, 'pres_task_$tag', pixelRatio: 1.5);
          ctl.closeSheet();
          await tester.pump();
          tester.widget<Btn>(find.byKey(ValueKey('pt-role-${p.id}'))).onTap!();
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'role');
          await shot(tester, key, 'pres_role_$tag', pixelRatio: 1.5);
          ctl.closeSheet();
          await tester.pump();
          // ほかの画面の社長の行動への近道
          await tester.scrollUntilVisible(find.byKey(const ValueKey('pres-go')), -120, scrollable: scroller);
          tester.widget<Btn>(find.byKey(const ValueKey('pres-go'))).onTap!();
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'go');
          await shot(tester, key, 'pres_go_$tag', pixelRatio: 1.5);
          tester.widget<ChoiceBtn>(find.byKey(const ValueKey('pres-go-money'))).onTap!();
          await tester.pump();
          expect(ctl.tab, 'money');
        });
      }
    }
  });
}
