// 裏の手（1.1.0+46。game_ura.dart と ui/pres_screen.dart の「裏の手」の行）。
// 9つの手の効き目と前提・月に1回・疑いの目・時効・発覚の段階・逮捕で後継ぎに代わる・相棒がかばう／告発・保存・乱数の並び・CPU の不祥事。
// 画面は横向きの 844×390・1194×834 の日英で崩れず、英語に日本語が残らないこと。QUAD_SHOTS にフォルダを渡すと PNG に書き出す（画像はコミットしない）
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/game/game.dart';
import 'package:quadrillion/l10n/ura_en.dart';
import 'package:quadrillion/ui/app.dart';
import 'package:quadrillion/ui/controller.dart';
import 'package:quadrillion/ui/sheets.dart';
import 'package:quadrillion/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bot.dart';
import 'support/shots.dart';

final _cjk = RegExp(r'[぀-ヿ㐀-鿿＀-￯]');

void _noJa(WidgetTester tester, String where) {
  for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
    final s = w.text.toPlainText();
    expect(_cjk.hasMatch(s), isFalse, reason: '$where: 英語の画面に日本語「$s」');
  }
}

/// 事業を持つ遊び（2年ほど進めたもの）
Game _game([int months = 24, int seed = 7]) {
  final g = Game.newGame(SetupConfig(mode: 'world', year: 1990, traits: const ['charm', 'careful']), rng: ParkMiller(seed));
  for (var m = 0; m < months && g.over == null; m++) {
    botMonth(g, units: true, focus: true);
  }
  resolveEvents(g);
  g.events.clear();
  // 部下が1人はいる（残業代・逮捕のあとの継ぎ手）
  if (g.staff.isEmpty) g.staff.add(g.mkPerson(0));
  g.cash = 5e9;
  g.hUsed = 0;
  g.calcAll();
  return g;
}

/// 相棒を1人足す（株10%）
Person _partner(Game g, {int amb = 40, double loy = 60}) {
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

/// 上場していることにする
void _list(Game g) {
  g.listed = true;
  g.sh.float = math.max(g.sh.float, 20);
  g.sh.own -= 20;
  g.calcAll();
}

/// 次の月へ（社長の時間を戻す。出来事は残す）
void _month(Game g) {
  g.turn++;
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

  group('9つの手の効き目と前提', () {
    test('決算をよく見せる：上場か上場の準備のあとだけ。1年のあいだ集まる額が1.5倍、株価も上がる', () {
      final g = _game();
      expect(g.listed, isFalse);
      expect(tx(g.uraDo('books')), contains('上場'));
      expect(g.ura.recs, isEmpty);
      _list(g);
      final cap0 = g.cap, vc0 = g.vcF(), ipo0 = g.ipoNetF();
      final m = tx(g.uraDo('books'));
      expect(m, contains('1.5倍'));
      expect(g.hUsed, hoursOf['ura_books']);
      expect(g.uraRaiseF(), 1.5);
      expect(g.vcF(), closeTo(vc0 * 1.5, 1e-9));
      expect(g.ipoNetF(), closeTo(ipo0 * 1.5, 1e-9));
      expect(g.cap, greaterThan(cap0));
      expect(g.ura.recs.single.k, 'books');
      // 続いているあいだは打てない
      _month(g);
      expect(tx(g.uraDo('books')), contains('効き目'));
      // 1年で切れる
      g.turn += 12;
      expect(g.uraRaiseF(), 1);
    });

    test('献金：待っている許可がすぐ下り、大きな公共の仕事が入る。1年に1回', () {
      final g = _game();
      final b = g.biz.first;
      b.lic = 12;
      final c0 = g.cash;
      final m = tx(g.uraDo('bribe'));
      expect(m, contains('公共の仕事'));
      expect(b.lic, 1);
      // 献金の5千万円（時代の物価つき）を払っても、仕事の利益で大きく増える
      expect(g.cash, greaterThan(c0));
      expect(g.ura.recs.single.g, greaterThan(0));
      _month(g);
      expect(tx(g.uraDo('bribe')), contains('1年に1回'));
      g.turn += 12;
      expect(g.uraWhyNot('bribe'), isNull);
    });

    test('技術者の引き抜き：いちばん遅れている事業の技術が追いつき、力が2割上がる', () {
      final g = _game();
      final b = g.uraStealBiz()!;
      final ind = indm[b.ind]!;
      final cur = g.techCur(ind);
      if (cur > 0) g.life.techGen[b.id] = cur - 1;
      final p0 = b.power;
      g.uraDo('steal');
      expect(b.power, closeTo(p0 * 1.2, p0 * 1e-6));
      expect(g.techBehind(b), 0);
      expect(g.ura.recs.single.b, b.id);
    });

    test('許可より先に始める：許可を待つ事業が無ければ押せない。あれば来月から営業', () {
      final g = _game();
      for (final b in g.biz) {
        b.lic = 0;
      }
      expect(tx(g.uraWhyNot('early')!), contains('許可を待っている事業'));
      final b = g.biz.first;
      b.lic = 15;
      g.uraDo('early');
      expect(b.lic, 1);
    });

    test('下請けを叩く：1年のあいだ原価が8%下がり、利益が増える', () {
      final g = _game();
      g.calcAll();
      final p0 = g.pre;
      final cg0 = g.biz.fold(0.0, (a, b) => a + (g.cogsOf[b.id] ?? 0));
      expect(cg0, greaterThan(0));
      g.uraDo('squeeze');
      final cg1 = g.biz.fold(0.0, (a, b) => a + (g.cogsOf[b.id] ?? 0));
      expect(cg1, closeTo(cg0 * .92, cg0 * 1e-6));
      expect(g.pre, greaterThan(p0));
    });

    test('残業代を払わずに回す：人件費が12%下がる（経費の内訳も）', () {
      final g = _game();
      g.calcAll();
      final s0 = g.salaries(), l0 = g.expenses()['labor'] ?? g.uraLabor();
      g.uraDo('unpaid');
      expect(g.salaries(), closeTo(s0 * .88, s0 * 1e-6 + 1e-6));
      final l1 = g.expenses()['labor'] ?? g.uraLabor();
      expect(l1, lessThan(l0));
    });

    test('税金の逃げ道：その月の法人税が半分になり、浮いた分は記録に残る（利益が無いと押せない）', () {
      final g = _game();
      g.q = 5;
      final y0 = g.ytdPre, t0 = g.ytdTax;
      final normal = g.monthTax(5e7);
      g.ytdPre = y0;
      g.ytdTax = t0;
      expect(normal, greaterThan(0));
      if (g.annualProfit() <= 0) {
        expect(tx(g.uraWhyNot('tax')!), contains('利益'));
        return;
      }
      g.uraDo('tax');
      final cut = g.monthTax(5e7);
      expect(cut, closeTo(normal * .5, normal * 1e-6));
      expect(g.ura.recs.single.g, closeTo(normal * .5, normal * 1e-6));
    });

    test('税金の逃げ道：そのあと赤字の月が来ても、戻るのは実際に払った税金まで（1.1.0+47）', () {
      final g = _game();
      if (g.uraWhyNot('tax') != null) return;
      g.q = 5;
      g.ytdPre = 0;
      g.ytdTax = 0;
      g.ytdTaxCut = 0;
      g.uraDo('tax');
      final dep = g.depMonth();
      final paid = g.monthTax(1e8 + dep);
      expect(paid, greaterThan(0));
      expect(g.ytdTaxCut, closeTo(paid, paid * 1e-6), reason: '半分は払わずに済んでいる');
      // 稼いだ分を全部失う赤字の月：戻りは払った分まで（前は払っていない分まで戻っていた）
      final back = g.monthTax(-1e8 + dep);
      expect(-back, closeTo(paid, paid * 1e-6));
      expect(g.ytdTaxCut, closeTo(0, 1));
      // 保存して読み込んでも残る
      g.ytdTaxCut = 123;
      expect(_reload(g).ytdTaxCut, 123);
    });

    test('株価をあおる：上場していないと押せない。上場していれば短く跳ね上がって戻る', () {
      final g = _game();
      expect(tx(g.uraWhyNot('pump')!), contains('上場'));
      _list(g);
      final c0 = g.cap;
      g.uraDo('pump');
      expect(g.cap, closeTo(c0 * 1.35, c0 * .01));
      final caps = <double>[];
      for (var i = 0; i < 5; i++) {
        _month(g);
        g.calcAll();
        caps.add(g.cap);
      }
      for (var i = 1; i < 4; i++) {
        expect(caps[i], lessThan(caps[i - 1]));
      }
      expect(g.uraCapF(), 1);
    });

    test('地上げ：現金の2割で、6割増しの値打ちの土地', () {
      final g = _game();
      final c0 = g.cash, l0 = g.land;
      g.uraDo('land');
      expect(g.cash, closeTo(c0 * .8, c0 * 1e-9));
      expect(g.land - l0, closeTo(c0 * .2 * 1.6, c0 * 1e-9));
    });

    test('どの手も社長の時間を使い、月に1回まで。時間が足りなければ打てない', () {
      final g = _game();
      _list(g);
      g.biz.first.lic = 9;
      for (final k in uraKinds) {
        g.hUsed = 0;
        final c = g.cash;
        if (k == 'tax' && g.annualProfit() <= 0) continue;
        expect(g.uraWhyNot(k), isNull, reason: k);
        g.uraDo(k);
        expect(g.hUsed, hoursOf[g.uraHourKey(k)], reason: k);
        final h = g.hUsed, c1 = g.cash;
        expect(g.uraWhyNot(k), isNotNull, reason: k);
        g.uraDo(k);
        expect(g.hUsed, h, reason: '$k 二度目は時間を使わない');
        expect(g.cash, c1, reason: '$k 二度目はお金も使わない');
        if (k != 'bribe') expect(c1, lessThanOrEqualTo(c), reason: '$k お金がかかる（またはかからない）');
      }
      // 時間が足りない
      final g2 = _game();
      g2.hUsed = hoursMax;
      expect(tx(g2.uraDo('squeeze')), isNot(contains('下請け')));
      expect(g2.ura.recs, isEmpty);
    });

    test('英訳に「·」を使わない（試験フォントで四角になる）', () {
      for (final e in uraEn.entries) {
        expect(e.value.contains('·'), isFalse, reason: e.key);
      }
    });

    test('試作との一致を見る遊び（extras を切る）では動かない', () {
      final g = Game.newGame(SetupConfig(mode: 'world', year: 1980, traits: const ['charm', 'careful']), rng: ParkMiller(1), extras: false);
      expect(g.uraOn, isFalse);
      expect(g.uraWhyNot('land'), isNotNull);
      expect(g.uraCapF(), 1);
      expect(g.uraLaborF(), 1);
    });
  });

  group('疑いの目と時効', () {
    test('手を打つと上がり、月日とともに下がる。言葉は 静か→噂→目を付けられている→捜査の手が近い', () {
      final g = _game();
      expect(g.uraSuspKey(), 'calm');
      g.uraDo('squeeze');
      expect(g.ura.susp, 12);
      g.ura.susp = 30;
      expect(g.uraSuspKey(), 'rumor');
      g.ura.susp = 50;
      expect(g.uraSuspKey(), 'watched');
      g.ura.susp = 80;
      expect(g.uraSuspKey(), 'near');
      g.ura.recs.clear();
      g.uraMonthly((m, [t = '']) {});
      expect(g.ura.susp, 78.5);
      for (var i = 0; i < 80; i++) {
        g.uraMonthly((m, [t = '']) {});
        g.turn++;
      }
      expect(g.ura.susp, 0);
    });

    test('時効が過ぎた記録は消え、知らせが出る', () {
      final g = _game();
      g.uraDo('unpaid');
      final r = g.ura.recs.single;
      expect(g.uraLeft(r), uraLaw['unpaid']);
      g.ura.susp = 0;
      g.turn += uraLaw['unpaid']!;
      final news = <String>[];
      // 発覚の判定を通らないよう、記録の手の土台を小さくした並びで見る代わりに、時効の判定が先に来ることを確かめる
      g.uraMonthly((m, [t = '']) => news.add(tx(m)));
      expect(g.ura.recs, isEmpty);
      expect(news.any((m) => m.contains('時効')), isTrue, reason: news.join('\n'));
    });

    test('疑いの目が高く、政界の人脈が無いほど見つかりやすい（数字は画面に出さない）', () {
      int caught(double susp, double gov) {
        var n = 0;
        final g = _game(6);
        g.circle.nw['gov'] = gov;
        g.circle.met['gov'] = g.turn;
        for (var i = 0; i < 400; i++) {
          g.ura.recs = [UraRec(k: 'early', t: g.turn, y: g.year, q: g.q)];
          g.ura.susp = susp;
          g.events.clear();
          g.uraMonthly((m, [t = '']) {});
          if (g.events.any((e) => e.k == 'ura')) n++;
        }
        return n;
      }

      final low = caught(0, 0), high = caught(100, 0), guarded = caught(100, 90);
      expect(high, greaterThan(low));
      expect(guarded, lessThan(high));
    });

    test('忠誠の低い相棒がいると、社内から告発されやすい', () {
      int caught(double loy) {
        var n = 0;
        final g = _game(6);
        _partner(g, loy: loy);
        for (var i = 0; i < 400; i++) {
          g.ura.recs = [UraRec(k: 'early', t: g.turn, y: g.year, q: g.q)];
          g.ura.susp = 40;
          g.events.clear();
          g.uraMonthly((m, [t = '']) {});
          if (g.events.any((e) => e.k == 'ura')) n++;
        }
        return n;
      }

      expect(caught(20), greaterThan(caught(60)));
      final g = _game(6);
      _partner(g, loy: 20);
      g.uraCaught(UraRec(k: 'squeeze', t: g.turn, y: g.year, q: g.q), whistle: g.uraWhistle());
      expect(tx(g.events.single.text), contains('告発'));
    });
  });

  group('発覚の段階', () {
    test('1：罰金だけ', () {
      final g = _game();
      final c0 = g.cash;
      g.uraPunish(UraRec(k: 'squeeze', t: g.turn, y: g.year, q: g.q, g: 1e8), 1);
      expect(g.cash, lessThan(c0 - 1e8));
      expect(g.ura.bankCut, 0);
    });

    test('2：評判と株価が落ちる', () {
      final g = _game();
      _list(g);
      final cap0 = g.cap, fame0 = g.life.fame;
      g.uraPunish(UraRec(k: 'bribe', t: g.turn, y: g.year, q: g.q), 2);
      expect(g.scandal, greaterThan(0));
      expect(g.cap, lessThan(cap0));
      expect(g.life.fame, lessThanOrEqualTo(fame0));
    });

    test('3：銀行が引き揚げる（借りる枠が縮み、一部の返済）。決算の嘘なら上場廃止', () {
      final g = _game();
      _list(g);
      g.loans.add(Loan(id: 99, lender: 'main', amt: 1e9, orig: 1e9, rate: .03, left: 60, term: 60));
      g.calcAll();
      final lim0 = g.borrowLimit(), d0 = g.debt;
      g.uraPunish(UraRec(k: 'books', t: g.turn, y: g.year, q: g.q), 3);
      expect(g.debt, closeTo(d0 * .85, 1));
      expect(g.borrowLimit(), lessThan(lim0));
      expect(g.listed, isFalse);
      // 2年で戻る
      g.turn += 25;
      expect(g.uraBankF(), 1);
    });

    test('許可より先に始めたのがばれると、その事業は営業停止', () {
      final g = _game();
      final b = g.biz.first;
      g.calcAll();
      final r0 = b.rev;
      g.uraPunish(UraRec(k: 'early', t: g.turn, y: g.year, q: g.q, b: b.id), 2);
      expect(g.uraStopped(b), isTrue);
      expect(b.rev, lessThan(r0 * .2 + 1));
      g.turn += 6;
      g.calcAll();
      expect(g.uraStopped(b), isFalse);
    });

    test('残業代の未払いがばれると、2年のあいだ採用の質が落ちる', () {
      final g = _game();
      final q0 = g.hireQAdd();
      g.uraPunish(UraRec(k: 'unpaid', t: g.turn, y: g.year, q: g.q), 1);
      expect(g.hireQAdd(), closeTo(q0 - .4, 1e-9));
    });

    test('4：社長が逮捕され、後継ぎ（相棒）に代わる', () {
      final g = _game();
      final p = _partner(g);
      g.ptHeir(p);
      final gen0 = g.gen;
      final m = tx(g.uraPunish(UraRec(k: 'pump', t: g.turn, y: g.year, q: g.q), 4));
      expect(m, contains('逮捕'));
      expect(g.pres.name, p.name);
      expect(g.gen, gen0 + 1);
      expect(g.partners(), isEmpty);
      expect(g.over, isNull);
    });

    test('4：後継ぎの子どもが継ぐ。決めていなければ部下が急きょ継ぐ。誰もいなければ終わり', () {
      final g = _game();
      final k = g.mkPerson(0)
        ..kid = true
        ..age = 30;
      g.kids.add(k);
      g.succ = k.id;
      g.uraArrest();
      expect(g.pres.name, k.name);

      final g2 = _game();
      g2.succ = null;
      expect(g2.staff, isNotEmpty);
      final m2 = tx(g2.uraArrest());
      expect(m2, contains('急きょ'));
      expect(g2.over, isNull);

      final g3 = _game();
      g3.succ = null;
      g3.staff.clear();
      g3.kids.clear();
      g3.uraArrest();
      expect(g3.over, isNotNull);
    });

    test('忠誠の高い相棒が罪をかぶると、相棒は去り、処分は罰金だけ（逮捕されない）', () {
      Game? g;
      GameEvent? e;
      Person? p;
      for (var s = 1; s < 40 && e == null; s++) {
        final x = _game(6, s);
        final y = _partner(x, loy: 98);
        x.ura.susp = 90;
        x.uraCaught(UraRec(k: 'bribe', t: x.turn, y: x.year, q: x.q));
        final ev = x.events.single;
        if (ev.choices.length == 2) {
          g = x;
          e = ev;
          p = y;
        }
      }
      expect(e, isNotNull, reason: '忠誠の高い相棒は、ほとんどの場合かばってくれる');
      final name0 = g!.pres.name;
      // 保存しても選択肢が残る
      final back = _reload(g);
      final e2 = back.events.firstWhere((x) => x.k == 'ura');
      expect(e2.choices.length, 2);
      final m = tx(e2.choices.first.f());
      expect(m, contains('罪をかぶりました'));
      expect(back.pres.name, name0);
      expect(back.partners().any((x) => x.id == p!.id), isFalse);
      expect(back.scandal, 0);
      expect(back.over, isNull);
    });
  });

  group('保存と乱数', () {
    test('記録・疑いの目・効き目は保存で残る。発覚の出来事も残る。古いセーブも読める', () {
      final g = _game();
      g.uraDo('squeeze');
      g.uraDo('land');
      g.ura.stop[g.biz.first.id] = g.turn + 3;
      g.uraCaught(UraRec(k: 'tax', t: g.turn - 5, y: g.year, q: g.q, g: 1e7));
      final back = _reload(g);
      expect(back.ura.recs.map((r) => r.k), ['squeeze', 'land']);
      expect(back.ura.susp, g.ura.susp);
      expect(back.uraActive('squeeze'), isTrue);
      expect(back.uraStopped(back.biz.first), isTrue);
      expect(back.ura.caught, 1);
      final e = back.events.firstWhere((x) => x.k == 'ura');
      expect(tx(e.title), contains('明るみ'));
      final c0 = back.cash;
      e.choices.last.f();
      expect(back.cash, lessThan(c0));
      // 古いセーブ（裏の手が無い）
      final j = jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>..remove('ura');
      (j['events'] as List).removeWhere((x) => (x as Map)['k'] == 'ura');
      final old = Game.fromJson(j, rng: ParkMiller(3));
      expect(old.ura.recs, isEmpty);
      expect(old.ura.susp, 0);
      expect(old.uraSuspKey(), 'calm');
    });

    test('手を打つ・毎月の判定・発覚・CPU の会社の裏の手は、ゲームの乱数を使わない（別の並びだけ）', () {
      final g = _game(12);
      _list(g);
      g.biz.first.lic = 9;
      final c = _Count(g.rng);
      g.rng = c;
      final cr0 = g.circle.seed;
      for (final k in uraKinds) {
        g.hUsed = 0;
        g.uraDo(k);
      }
      g.ura.susp = 100;
      for (var i = 0; i < 120; i++) {
        g.uraMonthly((m, [t = '']) {});
        g.events.clear();
        g.turn++;
      }
      expect(c.n, 0);
      expect(g.circle.seed, cr0, reason: '人脈の並びもずらさない');
      expect(g.ura.seed, isNot(0));
    });

    test('裏の手を使わない遊びは、毎月の流れが変わらない（ゲームの乱数を引かない）', () {
      final g = _game(6);
      final c = _Count(g.rng);
      g.rng = c;
      for (var i = 0; i < 24; i++) {
        g.uraMonthly((m, [t = '']) {});
        g.turn++;
      }
      expect(c.n, 0);
    });
  });

  group('CPU の会社', () {
    test('宿敵の不祥事は目立つニュースになり、力が落ちる', () {
      final g = _game(48);
      final c = g.cos.where((x) => x.alive && x.parent != 'player' && x.biz.isNotEmpty).toList()
        ..sort((a, b) => (b.rival != null ? 1 : 0) - (a.rival != null ? 1 : 0));
      final co = c.first;
      // 社長が一度でも裏の手を打ったあとは、CPU の会社の力も動く
      g.ura.on = true;
      final p0 = co.biz.fold(0.0, (a, b) => a + b.power);
      final news = <(String, String)>[];
      for (var i = 0; i < 600 && !news.any((n) => n.$1.contains(co.name)); i++) {
        g.ura.cpu = [
          {'c': co.id, 'k': 'bribe', 't': g.turn},
        ];
        g.cpuUraMonthly((m, [t = '']) => news.add((tx(m), t)));
      }
      final hit = news.firstWhere((n) => n.$1.contains(co.name));
      expect(hit.$1, contains('強制捜査'));
      if (co.rival != null) {
        expect(hit.$2, 'big');
        expect(hit.$1, contains('宿敵'));
      }
      expect(co.biz.fold(0.0, (a, b) => a + b.power), lessThan(p0));
    });

    test('社長が裏の手を打つまでは、CPU の会社の裏の手はニュースだけ（会社の力は動かさず、前の版と同じ流れ）', () {
      final g = _game(48);
      expect(g.ura.on, isFalse);
      final p0 = [for (final c in g.cos) for (final b in c.biz) b.power];
      final co = g.cos.firstWhere((x) => x.alive && x.parent != 'player' && x.biz.isNotEmpty);
      var news = 0;
      for (var i = 0; i < 600; i++) {
        g.ura.cpu.add({'c': co.id, 'k': 'tax', 't': g.turn});
        g.cpuUraMonthly((m, [t = '']) => news++);
      }
      expect(news, greaterThan(0));
      expect([for (final c in g.cos) for (final b in c.biz) b.power], p0);
      // 打つと切り替わり、保存で残る
      g.uraDo('squeeze');
      expect(g.ura.on, isTrue);
      expect(_reload(g).ura.on, isTrue);
    });

    test('宿敵はときどき裏の手を打つ（控えめ）', () {
      final g = _game(48);
      g.ura.on = true;
      final rivals = g.cos.where((x) => x.alive && x.rival != null && x.parent != 'player' && x.biz.isNotEmpty).length;
      if (rivals == 0) return;
      var used = 0;
      for (var i = 0; i < 240; i++) {
        final n0 = g.ura.cpu.length;
        g.cpuUraMonthly((m, [t = '']) {});
        if (g.ura.cpu.length > n0) used++;
        g.turn++;
      }
      expect(used, greaterThan(0));
      expect(used, lessThan(240 * rivals * .05));
    });
  });

  group('社長の画面の裏の手', () {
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
      final a = _partner(g, loy: 92);
      _partner(g, loy: 30);
      g.uraDo('squeeze');
      g.turn++;
      g.hUsed = 0;
      g.uraDo('unpaid');
      g.uraDo('land');
      g.ura.recs.first.t -= 30;
      g.ura.susp = 52;
      g.hUsed = 40;
      g.succ = a.id;
      return g;
    }

    for (final size in const [Size(844, 390), Size(1194, 834)]) {
      for (final lang in const ['ja', 'en']) {
        final tag = '${size.width.round()}x${size.height.round()}_$lang';
        testWidgets('裏の手の行・手を選ぶ小窓・確認の小窓・記録の一覧 $tag', (tester) async {
          final g = rich();
          final (ctl, key) = await open(tester, size, lang, g);
          ctl.setTab('pres');
          await tester.pump(const Duration(milliseconds: 800));
          final scroller = find.descendant(of: find.byKey(const PageStorageKey('tab-pres')), matching: find.byType(Scrollable)).first;
          // 長さは今の社長の画面と同じく、送る量が見える高さの2つ分まで
          final sc = tester.state<ScrollableState>(scroller);
          expect(sc.position.maxScrollExtent, lessThan(sc.position.viewportDimension * 2));
          await tester.scrollUntilVisible(find.byKey(const ValueKey('pres-ura')), 120, scrollable: scroller);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('pres-ura-susp')), findsOneWidget);
          if (lang == 'en') _noJa(tester, 'ura row');
          await shot(tester, key, 'ura_row_$tag', pixelRatio: 1.5);
          // 手を選ぶ小窓
          tester.widget<Btn>(find.byKey(const ValueKey('pres-ura'))).onTap!();
          await tester.pump(const Duration(milliseconds: 400));
          expect(ctl.sheet, isNotNull);
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'ura pick');
          await shot(tester, key, 'ura_pick_$tag', pixelRatio: 1.5);
          // 打てない手（未上場で株価をあおる）は理由を出して、確認の小窓を開かない
          tester.widget<ChoiceBtn>(find.byKey(const ValueKey('ura-pump'))).onTap!();
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.byKey(const ValueKey('ura-do')), findsNothing);
          ctl.closeSheet();
          await tester.pump(const Duration(milliseconds: 300));
          // 確認の小窓（献金）
          tester.widget<Btn>(find.byKey(const ValueKey('pres-ura'))).onTap!();
          await tester.pump(const Duration(milliseconds: 300));
          tester.widget<ChoiceBtn>(find.byKey(const ValueKey('ura-bribe'))).onTap!();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byKey(const ValueKey('ura-do')), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'ura confirm');
          await shot(tester, key, 'ura_confirm_$tag', pixelRatio: 1.5);
          final n0 = g.ura.recs.length;
          tester.widget<DangerBtn>(find.byKey(const ValueKey('ura-do'))).onTap();
          await tester.pump(const Duration(milliseconds: 400));
          expect(g.ura.recs.length, n0 + 1);
          expect(g.ura.recs.last.k, 'bribe');
          ctl.closeSheet();
          await tester.pump(const Duration(milliseconds: 300));
          // 記録の一覧
          await tester.scrollUntilVisible(find.byKey(const ValueKey('pres-ura-recs')), 120, scrollable: scroller);
          tester.widget<Btn>(find.byKey(const ValueKey('pres-ura-recs'))).onTap!();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byKey(const ValueKey('ura-susp-word')), findsOneWidget);
          for (final r in g.ura.recs) {
            expect(find.byKey(ValueKey('ura-rec-${r.k}-${r.t}')), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'ura records');
          await shot(tester, key, 'ura_records_$tag', pixelRatio: 1.5);
          ctl.closeSheet();
          await tester.pump(const Duration(milliseconds: 300));
        });

        testWidgets('発覚の出来事（相棒がかばう・ひとりで受け止める）$tag', (tester) async {
          final g = rich();
          final (ctl, key) = await open(tester, size, lang, g);
          final p = g.partners().firstWhere((x) => x.loy >= 90);
          final e = g.evUra(UraRec(k: 'bribe', t: g.turn - 20, y: g.year - 2, q: 4, g: 3e8), 4, cover: p, whistle: true);
          g.events.add(e);
          showEvent(ctl, e, then: ctl.closeSheet);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'ura caught cover');
          await shot(tester, key, 'ura_caught_cover_$tag', pixelRatio: 1.5);
          ctl.closeSheet();
          await tester.pump(const Duration(milliseconds: 300));
          _list(g);
          final e2 = g.evUra(UraRec(k: 'books', t: g.turn - 8, y: g.year, q: 1), 3);
          g.events.add(e2);
          showEvent(ctl, e2, then: ctl.closeSheet);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (lang == 'en') _noJa(tester, 'ura caught');
          await shot(tester, key, 'ura_caught_$tag', pixelRatio: 1.5);
        });
      }
    }
  });
}
