import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';
import 'package:tennis_life/house_view.dart';


Season _pro({int money = 100000}) => Season(heroes.first, random: Random(1))
  ..year = 3
  ..money = money
  ..talk = null;

void main() {
  test('家と家具は、1度だけ払えば何度でも戻せる', () {
    final s = _pro();
    s.moveTo(House.sea);
    expect((s.money, s.house), (20000, House.sea));
    s.moveTo(House.room);
    s.moveTo(House.sea);
    expect(s.money, 20000);
    expect(() => s.moveTo(House.hill), throwsStateError);
    expect(() => s.moveTo(House.hers), throwsStateError);

    s.place(Spot.sofa, 1);
    s.place(Spot.sofa, 0);
    s.place(Spot.sofa, 1);
    expect((s.money, s.set[Spot.sofa.index]), (18200, 1));
    expect(() => s.place(Spot.sofa, 2), throwsStateError);
    expect((s.tight(13000), s.tight(13300)), (false, true));

    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect((back.house, back.houses.length, back.has(Spot.sofa, 1)), (House.sea, 2, true));
    expect(back.set, s.set);
    // 前の版の保存も読める
    final old = s.toJson()..removeWhere((k, _) => const {'house', 'houses', 'set', 'owned', 'lifeSeen', 'lifeId', 'lifeAt'}.contains(k));
    expect(Season.fromJson(jsonDecode(jsonEncode(old)) as Map<String, dynamic>).house, House.room);
  });

  test('一緒に暮らすと、相手の家が無料で増える', () {
    final s = _pro()
      ..love = Who.aki
      ..told.add('aki_home');
    s.moveTo(House.hers);
    expect((s.house, s.money), (House.hers, 100000));
    expect(houseScene(s, lifeOf(s))['room'], 'aki');
  });

  test('暮らしの一瞬は、どれも出る。同じ回のうちは変わらない', () {
    final seen = <String>{};
    for (var seed = 0; seed < 12; seed++) {
      for (final w in heartFolk) {
        final s = _pro()
          ..titles = 3
          ..houses.addAll(House.values)
          ..love = w
          ..told.add('${w.name}_home')
          ..year = 14;
        s.kid = Child(1, seed.isEven, s.me.given);
        if (seed % 3 == 0) {
          s.love = s.kid = null;
          s.told.clear();
        } else if (seed % 3 == 1) {
          s.kid = null;
        }
        for (var i = 0; i < 90; i++) {
          s.slot = i % 9;
          s.year = 14 + i ~/ 9;
          s.house = House.values[(i + seed) % (s.together ? 6 : 5)];
          for (final p in Spot.values) {
            s.set[p.index] = (i ~/ 2 + p.index * seed) % p.goods.length;
          }
          s.car = i.isEven ? Car.small : null;
          s.hobbyDays.setAll(0, List.filled(6, const [0, 6, 20][(i ~/ 12) % 3]));
          final l = s.comeHome();
          expect(lifeOf(s).id, l.id);
          expect(l.mate == null || s.together, true);
          expect(l.kid == null || s.kidAge >= 2, true);
          // クレアは、いつも敬語で話す
          if (s.love == Who.claire && l.says.any((x) => x.$1 == Voice.love)) expect(politely.containsKey(l.id) || l.id.startsWith('claire_'), true, reason: l.id);
          seen.add(l.id);
        }
      }
    }
    expect({for (final l in lives) l.id}.length, lives.length);
    expect({for (final l in lives) l.id}.difference(seen), isEmpty);
  });

  test('車・贈り物・本・旅・記念館：払った分だけ増え、保存しても残る', () {
    final s = _pro(money: 9000000)..coach = Coach.mira;
    expect(() => s.drive(Car.prize), throwsStateError);
    s.drive(Car.small);
    s.drive(Car.small);
    expect((s.money, s.car), (8992000, Car.small));

    // 贈り物は1人に1度。お返しが棚に並び、近さは変わらない
    final near = [...s.bonds];
    expect([for (final g in gifts) if (s.canGive(g)) g.keep], [Keep.mother, Keep.noa, Keep.trainer, Keep.mira]);
    for (final g in gifts.where(s.canGive).toList()) {
      s.give(g);
      final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.talk!.id, g.talk.id);
      s.reply(s.talk!.replies.last);
    }
    expect((s.keeps.length, s.talkCount, gifts.any(s.canGive)), (4, 0, false));
    expect(s.bonds, near);

    // 本：コーチの教え方と逆のほうを覚える。覚える数は変わらない
    final a = Ability.net, plain = s.nextOf(a)!, other = s.choicesOf(a).firstWhere((k) => k != plain), before = s.money;
    s.study(other);
    expect((s.nextOf(a), before - s.money), (other, 2500));
    s.study(plain);
    s.study(other);
    expect((s.nextOf(a), before - s.money), (other, 2500));
    expect(s.targetOf(a), other.label);

    // 旅：決め技が先になる。1年に1度
    s.journey(a);
    expect(s.targetOf(a), Shot.learnedBy(a).label);
    expect(s.canQuest(Ability.serve), false);
    s.signatures.add(Shot.learnedBy(a));
    expect(s.targetOf(a), other.label);

    expect(() => s.build(Museum.hut), throwsStateError);
    s
      ..year = 16
      ..titles = 5
      ..bestRank = 4;
    expect(() => s.build(Museum.museum), throwsStateError);
    s.build(Museum.hut);
    s.build(Museum.museum);
    final text = jsonEncode(s.toJson());
    expect(jsonEncode(Season.fromJson(jsonDecode(text) as Map<String, dynamic>).toJson()), text);
    final l = Legend.of(s, after: After.coach, shot: Shot.learnedBy(a), kin: Kin.child);
    expect(Legend.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>).museum, Museum.museum);
  });

  test('何も無くても、必ず何かが見える', () {
    for (final h in House.values.take(5)) {
      expect(lifeOf(_pro()..house = h).says, isNotEmpty);
    }
  });
}
