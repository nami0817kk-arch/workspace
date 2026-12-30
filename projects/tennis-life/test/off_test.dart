// オフの過ごし方。札の出方・翌年の効き目と、どれか1つが得になりすぎないかを見る。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/cast.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/l10n.dart';
import 'package:tennis_life/year_view.dart';

import 'career_test.dart' show live, whole;
import 'season_test.dart' show careful;

/// 1年目の年末。
Season _december({int seed = 1}) => Season(heroes[seed % 4], coach: Coach.mira, random: Random(seed))
  ..slot = 9
  ..talk = null;

Season _after(Off o, {int points = 0}) {
  for (var seed = 1; seed < 99; seed++) {
    final s = _december(seed: seed);
    if (!s.offers.contains(o)) continue;
    if (points > 0) s.results = [(8, points)];
    s
      ..spend(o)
      ..talk = null
      ..settle(Aim.wall, s.coach)
      ..nextYear();
    return s;
  }
  throw StateError('$o が1年目に出ない');
}

void main() {
  test('毎年3つ。去年のものは出ず、ゆるめるものが必ず入る', () {
    final picked = <Off>{};
    for (var i = 0; i < 60; i++) {
      final s = whole(i, null);
      expect(s.offs.map((o) => o.$1).toSet().length, s.offs.length);
      for (final (n, o) in s.offs.indexed) {
        if (o.$2 < 0) continue;
        picked.add(Off.values[o.$2]);
        if (n > 0) expect(o.$2, isNot(s.offs[n - 1].$2));
      }
      for (final p in s.album.where((p) => p.kind == Snap.off)) {
        expect(pictureOf(offPhoto(p)), isNotNull, reason: p.who);
      }
    }
    expect(picked, Off.values.toSet());
    for (var seed = 0; seed < 60; seed++) {
      final s = _december(seed: seed);
      expect(s.offers.toSet().length, 3);
      expect(s.offers.any((o) => o.gentle), isTrue);
    }
    // 前の版の写真は、場面の名前で残っている
    for (final who in ['rest_mother1:mother:false:-1', 'trip_kid2:aki:true:8', 'town_grass1:noa:false:-1', 'back_haru', 'camp_star1:sasha:false:-1', 'hobby_none1::false:-1']) {
      expect(pictureOf(offPhoto(Photo(Snap.off, 20, 3, null, const Say('冬', 'Winter'), who: who))), isNotNull, reason: who);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('翌年の始まり方が、1つだけ変わる', () {
    expect(_after(Off.rest).fatigue, 0);
    expect((_after(Off.trip).form, _after(Off.trip).fatigue), (.8, 10));
    final camp = _after(Off.camp);
    expect(camp.fatigue, 25);
    final early = camp.chancesOf(Practice.serve).$1;
    camp.slot = 3;
    expect(early, greaterThan(camp.chancesOf(Practice.serve).$1));
    final town = _after(Off.town);
    for (final e in calendar[1].$2) {
      expect(town.offHelps(e), e.surface == town.offSurface);
    }
    town.offLeft = 0;
    expect(calendar[1].$2.any(town.offHelps), isFalse);
    // 下の順位なら地元の大会、手が届かない順位なら最初の大会
    final back = _after(Off.back);
    expect([for (final e in calendar[0].$2) back.offHelps(e)], [for (final e in calendar[0].$2) e.trait == Trait.home]);
    final high = _after(Off.back, points: [for (var p = 0; p < 900; p++) if (rankOf(p) == 180) p].first);
    expect(calendar[0].$2.every(high.offHelps), isTrue);
    // 趣味は、最初に負けたときに一度だけ
    final hobby = _after(Off.hobby)..talk = null;
    hobby.plan(Practice.rest, hobby.stops.first);
    while (!hobby.run!.over) {
      hobby.skip();
    }
    if (!hobby.run!.champion) expect((hobby.form >= .9, hobby.offLeft), (true, 0));
    // 2年後には残らない
    expect((_after(Off.trip)..year = 2).off, isNull);
  });

  test('決めるまで来年へ進めず、どこで保存しても同じに戻る', () {
    final s = _december();
    expect(() => s.settle(Aim.wall, s.coach), throwsStateError);
    expect(() => s.spend(Off.values.firstWhere((o) => !s.offers.contains(o))), throwsStateError);
    Season again(Season s) => Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(again(s).offers, s.offers);
    s.spend(s.offers.first);
    final back = again(s);
    expect([back.resting, back.offs, back.offShown], [false, s.offs, s.offShown]);
    expect(() => s.spend(s.offers.first), throwsStateError);
    // 古い保存には、まだ何も入っていない
    final old = (jsonDecode(jsonEncode(_december().toJson())) as Map<String, dynamic>)..removeWhere((k, _) => k.startsWith('off') && k != 'offered');
    expect(Season.fromJson(old).resting, isTrue);
  });

  test('どの過ごし方も、得になりすぎない', () {
    const n = 120;
    final rates = <Off?, double>{}, peaks = <Off?, int>{};
    for (final o in [null, ...Off.values]) {
      final lives = [for (var i = 0; i < n; i++) live(i, careful, off: o).s];
      rates[o] = lives.map((s) => s.wins / (s.wins + s.losses)).reduce((a, b) => a + b) / n;
      peaks[o] = ([for (final s in lives) s.bestRank]..sort())[n ~/ 2];
    }
    // ignore: avoid_print
    print('過ごし方ごとの勝率と最高位 ${{for (final o in rates.keys) o?.name ?? '順番に': '${(rates[o]! * 100).toStringAsFixed(1)}% ${peaks[o]}位'}}');
    final all = rates.values.toList()..sort();
    expect(all.last - all.first, lessThan(.025));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
