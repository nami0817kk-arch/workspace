import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/scout.dart';
import 'package:boxing_boss/game/spirit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('戦う理由：始めの選手に付き、喧嘩の強い不良は「見返したい」が多く、2割ほどは本当の理由を隠す', () {
    final g = Game.newGame(3);
    expect(g.fighters.every((f) => f.hasReason), isTrue);
    var prove = 0, hidden = 0;
    for (var i = 0; i < 300; i++) {
      final f = Fighter.create(Rng(i + 1), 1000 + i, age: 18, level: 5, talent: 10);
      giveReason(f, Rng(i * 7 + 3), place: Place.street);
      if (f.reason == Reason.prove) prove++;
      if (f.hiddenReason != null) hidden++;
      expect(f.twist, isNotEmpty);
    }
    expect(prove, greaterThan(100));
    expect(hidden, inInclusiveRange(30, 90));
  });

  test('本当の理由を打ち明けると表向きの理由が入れ替わり、信頼が上がる', () {
    final f = Fighter.create(Rng(5), 1, age: 20, level: 5, talent: 10);
    f.reason = Reason.strength;
    f.x['rh'] = Reason.prove.index;
    expect(f.trueReason, Reason.prove);
    final t = f.trust;
    expect(f.revealReason(), Reason.prove);
    expect(f.reason, Reason.prove);
    expect(f.hiddenReason, isNull);
    expect(f.trust, greaterThan(t));
    // 保存しても残る
    expect(Fighter.fromJson(f.toJson()).reason, Reason.prove);
  });

  test('会長のメモ：言葉をかけるたびに、効いた・いまひとつ・逆効果が残る', () {
    final g = Game.newGame(2);
    final f = g.fighters.first;
    f.lastResult = 1;
    for (var i = 0; i < 10; i++) {
      f.talked = false;
      final line = g.afterWord(f, AfterWord.dinner);
      expect(line[0], isNotEmpty);
    }
    final m = f.memo['dinner']!;
    expect(m.reduce((a, b) => a + b), 10);
  });
}
