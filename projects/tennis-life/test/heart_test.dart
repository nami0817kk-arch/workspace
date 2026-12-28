// 大切な人。出会いから引退まで、場面が順に出て、すれ違いのあとに必ず仲直りするかを見る。
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/game/season.dart';

import 'career_test.dart' show whole;

void main() {
  test('一生に出る場面', () {
    final seen = <String, int>{}, counts = <int>[];
    var loved = 0, kids = 0;
    for (var i = 0; i < 260; i++) {
      final s = whole(i, null), mine = [for (final t in hearts) if (s.told.contains(t.id)) t.id];
      for (final id in s.told) {
        seen[id] = (seen[id] ?? 0) + 1;
      }
      counts.add(mine.length);
      if (s.love case final w?) {
        loved++;
        expect(s.told, contains('${w.name}_yes'));
        // 別れは無い。すれ違ったままでは終わらない
        expect(s.told.contains('${w.name}_apart'), s.told.contains('${w.name}_again'), reason: '$i');
        expect(s.album.where((p) => p.kind == Snap.love).length, 1);
      } else {
        expect(s.kid, isNull);
      }
      if (s.kid case final k?) {
        kids++;
        expect(k.name.ja, isNot(s.me.given.ja));
      }
      // 選んだ相手とだけ、一緒に暮らす
      expect([for (final w in heartFolk) if (s.told.contains('${w.name}_home')) w].length, lessThanOrEqualTo(1));
    }
    final all = {for (final t in [...hearts, ...heartDecembers, for (final v in visits.values) v.talk]) t.id};
    // ignore: avoid_print
    print('場面 平均${counts.reduce((a, b) => a + b) / counts.length}（${counts.reduce(min)}〜${counts.reduce(max)}） 選んだ $loved 子 $kids / 260\n${{for (final id in all) id: seen[id] ?? 0}}');
    // 「2人で生きる」と「子どもがいる家」は、迎えるかの返事しだい（下で見る）
    expect(all.difference(seen.keys.toSet()).where((id) => !id.endsWith('_two') && !id.endsWith('_kid')), isEmpty, reason: '一度も出ない場面');
    expect(all.length, hearts.length + heartDecembers.length + visits.length);
    expect(loved, greaterThan(80));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('25歳の冬に選び、保存しても続く', () {
    Season at(Map<Who, int> near) {
      final s = Season(heroes.first, random: Random(1))
        ..year = 7
        ..slot = 9
        ..talk = null;
      near.forEach((w, n) => s.bonds[w.index] = n);
      return s;
    }

    expect(at({Who.aki: 2}).choosing, false);
    final s = at({Who.aki: 3, Who.frida: 4});
    expect(s.dear, [Who.aki, Who.frida]);
    expect(() => s.choose(Who.claire), throwsStateError);
    s.choose(Who.frida);
    s.reply(s.talk!.replies.first);
    expect((s.love, s.choosing), (Who.frida, false));

    // 迎えないと決めたら、2人の場面が待っている。迎えたら、子の場面
    s.year = 12;
    final two = hearts.firstWhere((t) => t.id == 'frida_two'), kid = hearts.firstWhere((t) => t.id == 'frida_kid');
    expect((two.fits(s), kid.fits(s)), (true, false));
    s.talk = hearts.firstWhere((t) => t.id == 'frida_child');
    s.reply(s.talk!.replies.first);
    expect((s.kid!.since, s.kidAge), (13, -1));
    s.year = 16;
    expect((two.fits(s), kid.fits(s)), (false, true));

    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect((back.love, back.chosen, back.kid!.name.ja, back.kidAge), (s.love, true, s.kid!.name.ja, 3));
    final l = Legend.fromJson(jsonDecode(jsonEncode(Legend.of(s, after: After.coach, shot: Shot.untouchable, kin: Kin.child).toJson())) as Map<String, dynamic>);
    expect((l.partner!.ja, l.kid!.girl), (s.nameOf(Who.frida).ja, s.kid!.girl));

    // 誰にも会いに行かない人生
    final alone = at({Who.aki: 5})..choose(null);
    expect((alone.love, alone.chosen, alone.choosing), (null, true, false));
  });
}
