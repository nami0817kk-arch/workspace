import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/game.dart';
import 'package:boxing_boss/game/rng.dart';
import 'package:boxing_boss/game/spirit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Bout bout() {
    final r = Rng(7);
    return Bout(me: Fighter.create(r, 1, level: 10), opp: Fighter.create(r, 2, level: 10), rounds: 8, rng: Rng(3), oppWeak: Weak.body);
  }

  test('合間の言葉は流れで変わる：優勢・劣勢・効いている・相手が効いている・接戦の最終ラウンド', () {
    final b = bout();
    b.c[0].judge.setAll(0, [40, 40, 40]);
    b.c[1].judge.setAll(0, [37, 37, 37]);
    expect(b.wordsFor(), containsAll([Word.keepGoing, Word.careful, Word.goForKo]));
    b.c[0].judge.setAll(0, [34, 34, 34]);
    expect(b.wordsFor(), containsAll([Word.comeback, Word.scold, Word.calm]));
    b.c[0].hp = 30;
    expect(b.wordsFor(), contains(Word.rest));
    b.c[0].hp = 100;
    b.c[1].hp = 30;
    expect(b.wordsFor().first, Word.finish);
    b.c[1].hp = 100;
    b.c[0].judge.setAll(0, [37, 37, 37]);
    b.round = 8;
    expect(b.wordsFor().first, Word.allIn);
  });

  test('ラウンド中の声かけのボタンも状況で変わる', () {
    final b = bout();
    expect(b.shoutsFor().take(3), [Shout.jab, Shout.body, Shout.guard]);
    expect(b.shoutsFor().length, 8); // 声かけ12のうち、ふだんは8つ
    b.c[1].hp = 30;
    expect(b.shoutsFor().first, Shout.finish);
    b.c[1].hp = 100;
    b.c[0].hp = 30;
    expect(b.shoutsFor().first, Shout.clinch);
  });

  test('試合の後の一言は勝ち負けで変わり、振り返ると次の同じ型の相手に効く', () {
    final g = Game.newGame(4);
    final f = g.fighters.first;
    f.lastResult = 1;
    expect(g.afterWordsFor(f), hasLength(8));
    expect(g.afterWordsFor(f), containsAll([AfterWord.praise, AfterWord.dinner, AfterWord.film]));
    f.lastResult = -1;
    f.lastOppStyle = 2;
    expect(g.afterWordsFor(f), containsAll([AfterWord.review, AfterWord.oldStory, AfterWord.nextOpp]));
    for (var i = 0; i < 20 && f.lessonStyle != 2; i++) {
      f.talked = false;
      g.afterWord(f, AfterWord.review);
    }
    expect(f.lessonStyle, 2);
  });
}
