import 'package:flutter_test/flutter_test.dart';
import 'package:ranse/app/controller.dart';
import 'package:ranse/app/review.dart';
import 'package:ranse/engine/birth.dart';
import 'package:ranse/engine/ending.dart';
import 'package:ranse/engine/focus_grows.dart';
import 'package:ranse/engine/game.dart';
import 'package:ranse/engine/life.dart';
import 'package:ranse/engine/rng.dart';
import 'package:ranse/monetization/monetization.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bot.dart';
import 'monetization_test.dart' show FakeAds, FakeStore;

class FakeReview extends ReviewService {
  FakeReview({this.available = true});
  bool available;
  int asked = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<void> request() async => asked++;
}

/// 最後まで遊んだ人生。
Game played(int seed, {void Function(Game g, List<LogEntry> logged)? onChoice}) {
  final g = Game(rng: Rng(seed));
  final r = Rng(seed + 1);
  g.start(rollBirth(g.rng));
  var c = 0;
  while (!g.finished && c++ < 4000) {
    final before = g.l.log.isEmpty ? null : g.l.log.first;
    g.choose(pickAmbitious(g, g.prompt!, r));
    onChoice?.call(g, g.l.log.takeWhile((e) => !identical(e, before)).toList());
  }
  return g;
}

/// 位と死因を置いた、終わった人生。
Game ended(String cause, String kind, {int rank = 8, int maxRank = 8}) {
  final g = Game(rng: Rng(5))..start(rollBirth(Rng(5), asFemale: false));
  g.l
    ..t = 90
    ..rank = rank
    ..maxRank = maxRank
    ..flags.clear();
  g.die(cause, kind);
  return g;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('まだ見ていない最期を先に出す', () {
    test('見ていなければ今までどおり。見た最期は、候補を全部見るまで繰り返さない', () {
      final byId = {for (final e in kHandEndings) e.id: e};
      var longer = 0;
      for (var s = 0; s < 150; s++) {
        final g = played(9000 + s);
        final first = buildEnding(g).key;
        final way = byId[buildEnding(g).handId]!.way;
        final got = <String>[];
        for (var i = 0; i < 40; i++) {
          g.seenEndings = {...got};
          final e = buildEnding(g);
          expect(byId[e.handId]!.way, way);
          if (got.contains(e.key)) break;
          got.add(e.key);
        }
        expect(got.first, first);
        // 全部見たあとは、いちばん細かい最期に戻る
        expect(buildEnding(g).key, first);
        if (got.length > 1) longer++;
      }
      expect(longer, greaterThan(40));
    });

    test('死因に合わせた最期があれば、それより大まかな最期へは下りない', () {
      final g = ended('膳に盛られた毒で死んだ', 'ansatsu');
      final seen = <String>{};
      for (var i = 0; i < 40; i++) {
        g.seenEndings = {...seen};
        final id = buildEnding(g).handId!;
        if (!seen.add('hand:$id')) break;
      }
      expect(seen, contains('hand:d_ansatsu_poison'));
      expect(seen, isNot(contains('hand:d_ansatsu')));
    });

    test('国を失った人に、城で逝った最期を出さない。見直しても人生の値は変わらない', () {
      final g = ended('天寿をまっとうした', 'tenju', rank: 0);
      g.l.flags.addAll(['ronin_x', 'retired_x']);
      final flags = g.l.flags.toList();
      final seen = <String>{};
      for (var i = 0; i < 40; i++) {
        g.seenEndings = {...seen};
        if (!seen.add('hand:${buildEnding(g).handId}')) break;
      }
      expect(seen, contains('hand:d_tenju_fallen'));
      expect(seen, isNot(contains('hand:d_tenju')));
      expect(g.l.rank, 0);
      expect(g.l.dead, '天寿をまっとうした');
      expect(g.l.flags.toList(), flags);
    });
  });

  test('岐路の結果に、伸びた能力だけが付く。結果の文に「知が3上がった」と数字を出さない', () {
    var grew = 0;
    for (var s = 0; s < 60; s++) {
      played(
        4000 + s,
        onChoice: (g, logged) {
          for (final e in logged) {
            expect(RegExp('[武知政魅運]が[0-9０-９]').hasMatch(e.txt), isFalse, reason: e.txt);
            if (e.grew.isEmpty) continue;
            grew++;
            expect(e.txt, startsWith('【'));
            expect(e.grew.every(viaIsAbility), isTrue);
            expect(LogEntry.fromJson(e.toJson()).grew, e.grew);
          }
        },
      );
    }
    expect(grew, greaterThan(50));
    expect(LogEntry.fromJson({'t': 'a', 'x': 'b', 'k': ''}).grew, isEmpty);
    expect(kGrowWords.keys, containsAll(['武', '知', '政', '魅', '運']));
  });

  group('評価のお願い', () {
    test('良い終わり方だけ', () {
      expect(ReviewPrompt.goodEnd(ended('病に倒れた', 'byo')), isTrue);
      expect(ReviewPrompt.goodEnd(ended('病に倒れた', 'byo', rank: 1, maxRank: 1)), isFalse);
      expect(ReviewPrompt.goodEnd(ended('天寿をまっとうした', 'tenju', rank: 0, maxRank: 0)), isTrue);
      expect(ReviewPrompt.goodEnd(ended('病に倒れた', 'byo')..l.t = 58), isFalse);
      expect(ReviewPrompt.goodEnd(Game(rng: Rng(1))), isFalse);
    });

    test('一度だけ頼み、その回は全画面広告を出さない。頼めなければ広告はいつもどおり', () async {
      SharedPreferences.setMockInitialValues({'ranse.livesStarted': 5});
      final ads = FakeAds();
      final prefs = await SharedPreferences.getInstance();
      var now = DateTime(2027);
      final m = Monetization(prefs, ads: ads, store: FakeStore(), clock: () => now, foreground: () => true);
      final review = FakeReview(available: false);
      final c = AppController(rng: Rng(3), money: m, review: ReviewPrompt(review));
      addTearDown(c.dispose);
      await c.init();
      await m.start();
      Future<void> next() async {
        now = now.add(const Duration(minutes: 5));
        c.game.life = ended('天寿をまっとうした', 'tenju').life;
        await c.nextLife();
        c.toTitle(); // 籤の時計を止める
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      await next();
      expect((review.asked, ads.interstitials), (0, 1));
      review.available = true;
      await next();
      expect((review.asked, ads.interstitials), (1, 1));
      await next();
      expect((review.asked, ads.interstitials), (1, 2));
    });
  });

  test('アプリは、始める前に見ていた最期だけを渡し、終わりの画面でも最期が変わらない', () async {
    SharedPreferences.setMockInitialValues({});
    final c = AppController(rng: Rng(21));
    addTearDown(c.dispose);
    await c.init();
    var repeated = 0;
    for (var s = 0; s < 12; s++) {
      final before = (await c.store.dex()).keys.toSet();
      c.birth = rollBirth(Rng(600 + s));
      c.begin();
      expect(c.game.seenEndings, before);
      final r = Rng(s);
      while (!c.game.finished) {
        c.game.choose(pickAmbitious(c.game, c.game.prompt!, r));
      }
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final key = buildEnding(c.game).key;
      expect((await c.store.dex()).keys.toSet(), {...before, key});
      expect(c.newEnding, !before.contains(key));
      if (before.contains(key)) repeated++;
    }
    expect(repeated, lessThan(6));
  });
}
