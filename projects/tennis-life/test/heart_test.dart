// 大切な人。25歳の冬に選び、子どもを迎えるかを決める。手を止める会話はこの2つだけ。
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
        expect(s.album.where((p) => p.kind == Snap.love).length, 1);
      } else {
        expect(s.kid, isNull);
      }
      if (s.kid case final k?) {
        kids++;
        expect(k.name.ja, isNot(s.me.given.ja));
      }
      // 手を止める会話は、一生に2回まで
      expect(s.told.where((id) => id != 'aki_meet').length, lessThanOrEqualTo(2), reason: '$i');
    }
    final all = {for (final t in [...hearts, for (final v in visits.values) v.talk]) t.id};
    // ignore: avoid_print
    print('場面 平均${counts.reduce((a, b) => a + b) / counts.length}（${counts.reduce(min)}〜${counts.reduce(max)}） 選んだ $loved 子 $kids / 260\n${{for (final id in all) id: seen[id] ?? 0}}');
    expect(all.difference(seen.keys.toSet()), isEmpty, reason: '一度も出ない場面');
    expect(all.length, hearts.length + visits.length);
    expect((loved > 80, kids > 40), (true, true));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('25歳の冬に選び、保存しても続く', () {
    Season at() => Season(heroes.first, random: Random(1))
      ..year = 7
      ..slot = 9
      ..talk = null;

    final s = at();
    expect(() => s.choose(Who.noa), throwsStateError);
    s.choose(Who.frida);
    s.reply(s.talk!.replies.first);
    expect((s.love, s.choosing), (Who.frida, false));

    s.year = 12;
    expect([for (final t in hearts) if (t.fits(s)) t.id], ['frida_child']);
    s.talk = hearts.firstWhere((t) => t.id == 'frida_child');
    s.reply(s.talk!.replies.first);
    expect((s.kid!.since, s.kidAge), (13, -1));
    s.year = 16;
    expect(hearts.any((t) => t.fits(s)), isFalse);

    final back = Season.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect((back.love, back.chosen, back.kid!.name.ja, back.kidAge), (s.love, true, s.kid!.name.ja, 3));
    final l = Legend.fromJson(jsonDecode(jsonEncode(Legend.of(s, after: After.coach, shot: Shot.untouchable, kin: Kin.child).toJson())) as Map<String, dynamic>);
    expect((l.partner!.ja, l.kid!.girl), (s.nameOf(Who.frida).ja, s.kid!.girl));

    // 誰にも会いに行かない人生
    final alone = at()..choose(null);
    expect((alone.love, alone.chosen, alone.choosing), (null, true, false));
  });
}
