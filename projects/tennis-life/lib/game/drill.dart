import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// 練習のあとのひとこと。同じ文が続かないよう、回（[now]）で順に替える。
/// 練習の半分は課題なので、課題のときは鍛えた能力（[a]）の練習の文も混ぜる。
Say wordOf(Coach c, Day d, Practice p, int now, [Ability? a]) {
  final same = p == Practice.flaw && a != null ? Practice.values.firstWhere((q) => q.abilities.contains(a)) : null;
  final all = [if (d == Day.plain) ...[...?_plain[c]?[p], ...?_plain[c]?[same]], ..._days[c]![d]!];
  final (ja, en) = all[now % all.length];
  return switch (c) {
    Coach.mira => Say('ミラ「$ja」', 'Mira: "$en"'),
    Coach.dante => Say('ダンテ「$ja」', 'Dante: "$en"'),
    Coach.yuna => Say('ユナ「$ja」', 'Yuna: "$en"'),
    Coach.elder => Say('{elder}「$ja」', '{elder}: "$en"'),
    Coach.alone => Say(ja, en),
  };
}

/// どの練習でも合うひとこと。
const _days = <Coach, Map<Day, List<(String, String)>>>{
  Coach.mira: {
    Day.plain: [('悪くないわ。続けて', 'Not bad. Keep going.')],
    Day.grasp: [
      ('今の、覚えておきなさい', 'That one. Remember it.'),
      ('……もう一度。まぐれじゃないと、見せて', '...Again. Show me it was no accident.'),
      ('ノートに書くわ。日付も', 'I am writing this down. With the date.'),
    ],
    Day.off: [
      ('今日は噛み合わない。理由は、あるはずよ', 'It is not clicking. There is a reason.'),
      ('考えすぎね。頭が、腕の前に出ている', 'Too much thinking. Your head is ahead of your arm.'),
      ('ここまで。悪い形は、覚えたくないでしょう', 'Stop there. You do not want to learn it wrong.'),
    ],
    Day.through: [
      ('……越えたわね', '...You got past it.'),
      ('前の続きから始めたのが、正しかったのよ', 'Going back to it was the right choice.'),
      ('苦しんだ所は、忘れないものよ', 'You never forget the part that hurt.'),
    ],
  },
  Coach.dante: {
    Day.plain: [('いいぞ、足が動いてる！', 'Good! Those legs are moving!')],
    Day.grasp: [
      ('それだ！　その一本だ！', 'That is it! That is the one!'),
      ('おい、今の聞いたか！　音が違うぞ！', 'Hey, did you hear that? What a sound!'),
      ('忘れるなよ！　体で覚えろ！', 'Do not forget it! Let the body remember!'),
    ],
    Day.off: [
      ('こういう日もある。顔を上げろ！', 'Some days are like this. Chin up!'),
      ('水だ！　飲んで、笑って、もう帰れ！', 'Water! Drink, smile, and go home!'),
      ('下手な日に来たやつが、最後に残るんだ！', 'The ones who show up on bad days are the ones who last!'),
    ],
    Day.through: [
      ('逃げなかったな。だから越えた！', 'You did not run from it. That is why!'),
      ('見ろ、壁なんか無かったみたいだ！', 'Look at that! As if the wall was never there!'),
      ('今日はうまい飯を食え！　おごりだ！', 'Eat well tonight! It is on me!'),
    ],
  },
  Coach.yuna: {
    Day.plain: [('うん、データどおり', 'Yep, just as the data says.')],
    Day.grasp: [
      ('今の何？　もう一回見たい！', 'What was that? Show me again!'),
      ('グラフが、はみ出しちゃった', 'You went right off my chart.'),
      ('録ってた！　今の、録ってたよ！', 'I got it! I got that on video!'),
    ],
    Day.off: [
      ('ずれてるね。ずれ方が面白いけど', 'Something is off. Interesting, though.'),
      ('悪い日の数字も、ちゃんと取っておくね', 'I keep the numbers from bad days, too.'),
      ('うーん。今日は、ボールのせいにしよう', 'Hmm. Today, let us blame the ball.'),
    ],
    Day.through: [
      ('ほら、昨日までの失敗が全部効いてる', 'See? Every miss was worth it.'),
      ('ここで線が跳ねた。ね、待ってよかった', 'Here is where the line jumps. Worth the wait.'),
      ('直ったんじゃないよ。新しくなったの', 'You did not fix it. You made it new.'),
    ],
  },
  Coach.elder: {
    Day.plain: [('うん。その調子で、あと10本', 'Good. Ten more like that.')],
    Day.grasp: [
      ('……今のは、わたしより上手い', '...That was better than mine.'),
      ('その音だ。何年も、待っていた音だ', 'That sound. I have waited years for that sound.'),
      ('今のは、教えていない。自分で見つけたんだ', 'I never taught you that. You found it.'),
    ],
    Day.off: [
      ('わたしも、そこで1か月止まった', 'I was stuck right there for a month.'),
      ('今日は帰って、早く寝よう。わたしもそうした', 'Go home and sleep early. That is what I did.'),
      ('うまくいかない日を、数えなくていい', 'You do not have to count the bad days.'),
    ],
    Day.through: [
      ('ほら、抜けた。あきらめない顔をしていた', 'There. You had the face of someone who does not quit.'),
      ('わたしより、ずっと早かったよ', 'You got there far sooner than I did.'),
      ('……いい。何も言うことがない', '...Good. I have nothing to add.'),
    ],
  },
  Coach.alone: {
    Day.plain: [('いつもどおり、最後まで打ち切った。', 'A regular day. You hit every last ball.')],
    Day.grasp: [
      ('最後の1本だけ、音が違った。', 'The last ball sounded different.'),
      ('同じ球を、同じ所へ3本。偶然ではなかった。', 'Three balls, one spot. It was no accident.'),
      ('帰り道、手のひらが、まだ覚えていた。', 'On the way home your palm still remembered.'),
    ],
    Day.off: [
      ('何本打っても、しっくりこない。', 'Ball after ball, nothing feels right.'),
      ('かごの球が、いつもより減らなかった。', 'The basket never seemed to get any emptier.'),
      ('昨日できたことが、今日はどこにも無い。', 'What worked yesterday is nowhere to be found.'),
    ],
    Day.through: [
      ('昨日まで重かった腕が、すっと抜けた。', 'The arm that felt heavy suddenly swung free.'),
      ('なぜ悩んでいたのか、もう思い出せない。', 'You can no longer recall what the trouble was.'),
      ('できた。声に出して、もう1本打った。', 'Got it. You said it out loud and hit one more.'),
    ],
  },
};

/// ふつうの日に、その練習だから出るひとこと。
const _plain = <Coach, Map<Practice, List<(String, String)>>>{
  Coach.mira: {
    Practice.serve: [
      ('トスが低い日は、急いでいる日よ', 'When the toss is low, you are in a hurry.'),
      ('速さはいいわ。同じ所に、あと20本', 'Forget speed. Same spot, twenty more.'),
    ],
    Practice.forehand: [
      ('打ったあと、見とれない。次が来るわ', 'Do not admire it. The next one is coming.'),
      ('相手がいない所より、相手が嫌がる所へ', 'Not where they are missing. Where they hate it.'),
    ],
    Practice.backhand: [
      ('狙われるのは、弱いからじゃない。弱く見えるからよ', 'They do not aim there because it is weak. It looks weak.'),
      ('肩から入って。手は、あとでいいの', 'Lead with the shoulder. The hand comes later.'),
    ],
    Practice.net: [
      ('前に出る前に、もう決まっているの', 'It is decided before you ever step in.'),
      ('ラケットは大きく振らない。置くだけ', 'No big swing. Just place it.'),
    ],
    Practice.running: [
      ('追いつくのが目的じゃないわ。構えて打つためよ', 'Reaching it is not the point. Being set is.'),
      ('最後の1歩を小さく。そう、それ', 'Make the last step small. Yes, that.'),
    ],
    Practice.sparring: [
      ('今の点、どうして落としたか言える？', 'Can you tell me why you lost that point?'),
      ('30-40のつもりで。いつも、そのつもりで', 'Play it like 30-40. Always.'),
    ],
    Practice.prepare: [
      ('相手の映像は見たわ。あとは、あなたの足だけ', 'I have watched the tapes. The rest is your feet.'),
      ('新しいことはしない。できることを、確かめるの', 'Nothing new now. We check what you already have.'),
    ],
    Practice.flaw: [
      ('嫌いな練習でしょう。だから、今やるの', 'You hate this drill. That is why we do it now.'),
      ('昨日より1本多く入ったわ。数えていたのよ', 'One more in than yesterday. I was counting.'),
    ],
  },
  Coach.dante: {
    Practice.serve: [
      ('天井をぶち抜くつもりで伸びろ！', 'Reach up like you mean to break the roof!'),
      ('もう1かご！　肩じゃない、足で打て！', 'One more basket! Legs, not shoulder!'),
    ],
    Practice.forehand: [
      ('腹の底から振れ！　腕は、ついてくる！', 'Swing from the belly! The arm will follow!'),
      ('いい汗だ！　その顔で決勝に行け！', 'Good sweat! Take that face to a final!'),
    ],
    Practice.backhand: [
      ('苦しい球ほど、低く入れ！　低くだ！', 'The tougher the ball, the lower you go! Lower!'),
      ('逃げて回り込むな！　真正面から打て！', 'No running around it! Take it head on!'),
    ],
    Practice.net: [
      ('怖いか？　怖いなら、もう1歩前だ！', 'Scared? Then take one more step in!'),
      ('突っ込め！　抜かれたら、笑ってやれ！', 'Charge! If they pass you, laugh!'),
    ],
    Practice.running: [
      ('あと1本！　……うそだ、あと3本！', 'One more! ...I lied. Three more!'),
      ('足は裏切らん！　おれが保証する！', 'Legs never betray you! I guarantee it!'),
    ],
    Practice.sparring: [
      ('負けたほうが球拾いだ！　おれも入る！', 'Loser picks up the balls! I am in, too!'),
      ('息が切れてからが、テニスだ！', 'Tennis starts when you run out of breath!'),
    ],
    Practice.prepare: [
      ('食え！　寝ろ！　それも練習だ！', 'Eat! Sleep! That is training, too!'),
      ('あとは暴れるだけだ！　楽しみだな！', 'Now you just go wild! I cannot wait!'),
    ],
    Practice.flaw: [
      ('できないことを、大声で笑え！　そこから直る！', 'Laugh out loud at what you cannot do! It starts there!'),
      ('おれも昔は、これが一番ひどかった！', 'This was my worst one, too, back in the day!'),
    ],
  },
  Coach.yuna: {
    Practice.serve: [
      ('トスの高さ、さっきより2cmそろってる', 'Your toss is two centimeters steadier now.'),
      ('外へ逃げるの、多いね。くせ、見つけた', 'You drift wide a lot. Found a habit.'),
    ],
    Practice.forehand: [
      ('当たる場所、毎回ちがう。だから面白い', 'You hit a new spot every time. That is what is fun.'),
      ('回転、増えてる。ほら、跳ね方が変わった', 'More spin. See? It bounces differently.'),
    ],
    Practice.backhand: [
      ('こっち側のほうが、姿勢はきれいなんだよ', 'Your form is actually prettier on this side.'),
      ('相手の人、これ知らないと思う。内緒ね', 'I bet your rivals do not know this. Our secret.'),
    ],
    Practice.net: [
      ('前に出る合図、ひざで分かっちゃう。隠そう', 'Your knee gives it away before you come in. Hide it.'),
      ('半歩、左。……ね、届く範囲がぜんぜん違う', 'Half a step left. ...See? You cover so much more.'),
    ],
    Practice.running: [
      ('走った距離、言わないでおくね。やめたくなるから', 'I will not tell you how far you ran. You would stop.'),
      ('後半のほうが速かったよ。変なの', 'You were faster in the second half. Weird.'),
    ],
    Practice.sparring: [
      ('同じ場面を5回作ったの、気づいた？', 'Did you notice I set up the same point five times?'),
      ('勝った点より、迷った点を見せて', 'Never mind the points you won. Show me where you hesitated.'),
    ],
    Practice.prepare: [
      ('相手のこと、3枚にまとめたよ。1枚は絵', 'Your rival in three pages. One is a drawing.'),
      ('当日の風も見といた。たぶん、右から', 'I checked the wind for the day. From the right, I think.'),
    ],
    Practice.flaw: [
      ('ここが伸びしろ。1番大きいやつ', 'This is your room to grow. The biggest one.'),
      ('10本に4本。先週は3本だった', 'Four in ten. Last week it was three.'),
    ],
  },
  Coach.elder: {
    Practice.serve: [
      ('わたしは、球を上げる前に息を止めていた。まねしなくていい', 'I used to hold my breath before the toss. Do not copy me.'),
      ('速い球は覚えてもらえる。入る球は、頼りになる', 'Fast ones get remembered. The ones that land get you home.'),
    ],
    Practice.forehand: [
      ('力はあとから付く。今は、振り切ること', 'Power comes later. For now, swing all the way through.'),
      ('その打ち方、昔のわたしに少し似ている', 'That swing looks a little like mine once did.'),
    ],
    Practice.backhand: [
      ('ここを狙われ続けた年があった。長かったよ', 'One year they all went after mine. It was a long year.'),
      ('まず返す。それだけで、相手は困る', 'Get it back first. That alone will bother them.'),
    ],
    Practice.net: [
      ('抜かれた数だけ、うまくなる所だ', 'You get better here by being passed.'),
      ('前は、景色がいいだろう', 'Nice view from up there, is it not?'),
    ],
    Practice.running: [
      ('走れるうちに、走っておくといい。ほんとうだよ', 'Run while you can. Trust me on that.'),
      ('わたしも同じ道を走った。坂は、今も嫌いだ', 'I ran this road, too. I still hate the hill.'),
    ],
    Practice.sparring: [
      ('相手の顔を見てごらん。先に答えが書いてある', 'Look at their face. The answer is written there.'),
      ('負けていい試合は、ここにしか無い', 'This is the only place you are allowed to lose.'),
    ],
    Practice.prepare: [
      ('前の日は、好きなものを食べるといい', 'Eat something you love the night before.'),
      ('荷物は軽く。心配ごとも、置いていきなさい', 'Pack light. Leave the worries here, too.'),
    ],
    Practice.flaw: [
      ('直らない年もあった。それでも勝てたよ', 'Some years it never got fixed. I still won.'),
      ('急がなくていい。わたしが、ここにいる', 'No rush. I am right here.'),
    ],
  },
  Coach.alone: {
    Practice.serve: [
      ('的に置いた缶が、1つだけ倒れた。', 'One of the cans you set as targets fell over.'),
      ('球を上げる。打つ。拾う。日が動いていた。', 'Toss. Hit. Pick up. The sun had moved.'),
    ],
    Practice.forehand: [
      ('大きく外した1本を、いちばん覚えている。', 'The one you remember most missed by a mile.'),
      ('線の上に落ちた球を、しばらく見ていた。', 'A ball landed on the line. You looked at it for a while.'),
    ],
    Practice.backhand: [
      ('苦手な側ばかりに、球を出してもらった。', 'You asked for every ball to your weaker side.'),
      ('低い球が、ようやく網を越えはじめた。', 'The low ones finally started clearing the net.'),
    ],
    Practice.net: [
      ('前へ出る。抜かれる。また、前へ出る。', 'Go in. Get passed. Go in again.'),
      ('指先に当たった1本が、ふわりと落ちた。', 'One caught the edge and dropped softly over.'),
    ],
    Practice.running: [
      ('最後の1周だけ、だれかと競っている気がした。', 'On the last lap it felt like racing someone.'),
      ('靴の底が、また少し減った。', 'The soles of your shoes wore down a little more.'),
    ],
    Practice.sparring: [
      ('競ったゲームを1つ落とした。帰り道、ずっと考えた。', 'You dropped one tight game and thought about it all the way home.'),
      ('相手が息を整えるのを、初めて待てた。', 'For once you waited while they caught their breath.'),
    ],
    Practice.prepare: [
      ('握りの布を巻き直した。それで、少し落ち着いた。', 'You rewrapped the grip. It calmed you a little.'),
      ('同じ靴ひもを、2回結び直した。', 'You tied the same shoelace twice.'),
    ],
    Practice.flaw: [
      ('できない球だけを、かごに残した。', 'You left only the shots you could not make in the basket.'),
      ('10本のうち4本。昨日は3本だった。', 'Four out of ten. Yesterday it was three.'),
    ],
  },
};
