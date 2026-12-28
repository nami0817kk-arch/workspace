import '../l10n.dart';
import 'data.dart';

/// 伸びやすさ。始めは「？」。
enum Talent {
  slow(Say('伸びにくい', 'Slow'), -1),
  normal(Say('ふつう', 'Average'), 0),
  quick(Say('伸びやすい', 'Quick'), 1),
  gift(Say('才能あり', 'Gifted'), 2);

  const Talent(this.label, this.bonus);
  final Say label;
  final int bonus;
}

/// コーチ。年の始めに1人選ぶ。[salary] は1回ごと。
enum Coach {
  alone(Say('一人で回る', 'Go it alone'), Say('給料はかからない。自分の目だけが頼り', 'No salary. You trust your own eyes'), 0, []),
  mira(Say('ミラ・オルソン', 'Mira Olsonne'), Say('相手の癖を見抜くのが早く、試合前のうわさも外さない。返球とメンタルに強い', 'Reads rivals fast, and the scouting is rarely wrong. Strong on returns and nerves'), 350,
      [Ability.returning, Ability.mental]),
  dante(Say('ダンテ・リーヴォ', 'Dante Rievo'), Say('課題を早く直す。相手の体力を見抜く。足腰を鍛える', 'Fixes flaws quickly and spots tired legs. Builds legs and lungs'), 300,
      [Ability.footwork, Ability.stamina]),
  yuna(Say('ユナ・セリグ', 'Yuna Selig'), Say('才能を見抜くのが早い。相手に合う手をすすめる。サーブとフォアを伸ばす', 'Spots talent early and suggests a game plan. Sharpens serve and forehand'), 400,
      [Ability.serve, Ability.forehand]),

  /// 前の主人公。コーチの道を選んだ人生の次だけ。教えるのが得意な能力は、その人しだい（[Season.focusOf]）。
  elder(Say('{elder}', '{elder}'), Say('自分の得意だったことを教えてくれる。家族のように、去ることはない', 'Teaches what they did best. Like family, they will never leave'), 200, []);

  const Coach(this.label, this.note, this.salary, this.focus);
  final Say label, note;
  final int salary;

  /// 教えるのが得意な能力。1つ多く伸びる。
  final List<Ability> focus;
}

/// 年の始めに自分で決める目標。難しいほど強化費が多い。
enum Goal {
  top300(Say('世界300位に入る', 'Break into the top 300'), 2500),
  title(Say('大会で優勝する', 'Win a title'), 4500),
  rival(Say('ライバルに勝ち越して終える', 'Finish ahead of your rival head-to-head'), 5000),
  slam(Say('4大大会の予選に出られる順位になる', 'Reach a grand slam qualifying ranking'), 7000);

  const Goal(this.label, this.reward);
  final Say label;
  final int reward;
}

/// 練習の強さ。18歳からは、大会までの過ごし方（[pace]・[aim]）になり、合間の大会の数も決まる（`weeks.dart`）。
enum Effort {
  light(Say('軽く', 'Light'), Say('少し疲れる', 'easy'), Say('試合に出る', 'Compete'), Say('点をかせぐ', 'more points'), -1, .5, .5),
  normal(Say('普通', 'Normal'), Say('疲れる', 'tiring'), Say('ふつう', 'Balanced'), Say('半分ずつ', 'half and half'), 0, 1, 1),
  hard(Say('追い込む', 'All out'), Say('かなり疲れる', 'very tiring'), Say('鍛える', 'Train'), Say('練習を多く', 'more practice'), 1, 1.8, 1.2);

  const Effort(this.label, this.cost, this.pace, this.aim, this.gain, this.tiring, this.strain);
  final Say label, cost, pace, aim;
  final int gain;

  /// 練習の疲れの倍率。[strain] は18歳から。プロは練習より、試合を詰めこむほうが疲れる。
  final double tiring, strain;
}

/// 痛みの出る所。かばって出ると [weakened] が落ちる。
enum Body {
  shoulder(Say('肩', 'shoulder'), [Ability.serve, Ability.net]),
  elbow(Say('ひじ', 'elbow'), [Ability.forehand, Ability.backhand]),
  knee(Say('ひざ', 'knee'), [Ability.footwork, Ability.net]),
  back(Say('腰', 'back'), [Ability.serve, Ability.stamina]);

  const Body(this.label, this.weakened);
  final Say label;
  final List<Ability> weakened;
}

/// 違和感が出たときの決め方。
enum Care {
  play(Say('そのまま出る', 'Play through it'), Say('力は落ちないが、悪化しやすい', 'Full strength, but it may get worse')),
  guard(Say('かばって出る', 'Protect it and play'), Say('痛い所を使う能力が下がる。悪化はしにくい', 'Weaker in some shots, lower risk')),
  rest(Say('休む', 'Rest'), Say('この回は大会に出ない。ほぼ治る', 'Skip this stop. It should heal'));

  const Care(this.label, this.note);
  final Say label, note;
}

/// 体の重さ。数字では見せない。
enum Load {
  light(Say('軽い', 'Fresh')),
  normal(Say('ふつう', 'Fine')),
  heavy(Say('重い', 'Heavy')),
  limit(Say('限界', 'Spent'));

  const Load(this.label);
  final Say label;

  static Load of(double fatigue) => fatigue < 20
      ? light
      : fatigue < 40
          ? normal
          : fatigue < 60
              ? heavy
              : limit;
}

/// 練習の1日の出来。
enum Day {
  plain(0, 1),
  grasp(1, 2),
  off(-1, .5),

  /// 噛み合わなかった練習に、もう一度向き合って越えた。
  through(2, 2.5);

  const Day(this.gain, this.reach);

  /// 伸びへの足し引きと、「できること」への近づき方の倍率。
  final int gain;
  final double reach;
}

/// 練習のあとのひとこと。
Say wordOf(Coach c, Day d) => switch ((c, d)) {
      (Coach.mira, Day.plain) => const Say('ミラ「悪くないわ。続けて」', 'Mira: "Not bad. Keep going."'),
      (Coach.mira, Day.grasp) => const Say('ミラ「今の、覚えておきなさい」', 'Mira: "That one. Remember it."'),
      (Coach.mira, Day.off) => const Say('ミラ「今日は噛み合わない。理由は、あるはずよ」', 'Mira: "It is not clicking. There is a reason."'),
      (Coach.mira, Day.through) => const Say('ミラ「……越えたわね」', 'Mira: "...You got past it."'),
      (Coach.dante, Day.plain) => const Say('ダンテ「いいぞ、足が動いてる！」', 'Dante: "Good! Those legs are moving!"'),
      (Coach.dante, Day.grasp) => const Say('ダンテ「それだ！　その一本だ！」', 'Dante: "That is it! That is the one!"'),
      (Coach.dante, Day.off) => const Say('ダンテ「こういう日もある。顔を上げろ！」', 'Dante: "Some days are like this. Chin up!"'),
      (Coach.dante, Day.through) => const Say('ダンテ「逃げなかったな。だから越えた！」', 'Dante: "You did not run from it. That is why!"'),
      (Coach.yuna, Day.plain) => const Say('ユナ「うん、データどおり」', 'Yuna: "Yep, just as the data says."'),
      (Coach.yuna, Day.grasp) => const Say('ユナ「今の何？　もう一回見たい！」', 'Yuna: "What was that? Show me again!"'),
      (Coach.yuna, Day.off) => const Say('ユナ「ずれてるね。ずれ方が面白いけど」', 'Yuna: "Something is off. Interesting, though."'),
      (Coach.yuna, Day.through) => const Say('ユナ「ほら、昨日までの失敗が全部効いてる」', 'Yuna: "See? Every miss was worth it."'),
      (Coach.elder, Day.plain) => const Say('{elder}「うん。その調子で、あと10本」', '{elder}: "Good. Ten more like that."'),
      (Coach.elder, Day.grasp) => const Say('{elder}「……今のは、わたしより上手い」', '{elder}: "...That was better than mine."'),
      (Coach.elder, Day.off) => const Say('{elder}「わたしも、そこで1か月止まった」', '{elder}: "I was stuck right there for a month."'),
      (Coach.elder, Day.through) => const Say('{elder}「ほら、抜けた。あきらめない顔をしていた」', '{elder}: "There. You had the face of someone who does not quit."'),
      (Coach.alone, Day.plain) => const Say('いつもどおり、最後まで打ち切った。', 'A regular day. You hit every last ball.'),
      (Coach.alone, Day.grasp) => const Say('最後の1本だけ、音が違った。', 'The last ball sounded different.'),
      (Coach.alone, Day.off) => const Say('何本打っても、しっくりこない。', 'Ball after ball, nothing feels right.'),
      (Coach.alone, Day.through) => const Say('昨日まで重かった腕が、すっと抜けた。', 'The arm that felt heavy suddenly swung free.'),
    };

/// 出来事。起きたときだけ出て、2つから選ぶ。
enum Story {
  wall(
      Say('噛み合わなかった練習', 'The practice that would not click'),
      Say('ノートを開いても、うまくいかなかった理由が書けない。もう一度同じ練習に戻るか、いったん離れるか。', 'You open your notebook but cannot write down why it went wrong. Go back to the same practice, or step away?'),
      Say('向き合う（次は越えられる）', 'Face it again (it will click)'),
      Say('いったん離れる（気持ちが軽くなる）', 'Step away (your mood lifts)')),
  sponsor(
      Say('用具メーカーからの話', 'An offer from a racket maker'),
      Say('「あなたの勝ち上がり方が気に入りました」。毎回 \$500 の支援と、目標を越えたときの契約金。ただし、撮影や催しで少し疲れます。',
          '"We like the way you fight." \$500 every stop, plus a bonus if you hit their target. But photo shoots and events will tire you a little.'),
      Say('契約する', 'Sign the deal'),
      Say('今は断る', 'Not now')),
  familyMoney(
      Say('家からの電話', 'A call from home'),
      Say('残高が心細い。母は何も聞かずに言った。「少しなら、送れるよ」', 'Money is running out. Your mother does not ask. "We can send you a little," she says.'),
      Say('仕送りを受け取る', 'Accept the money'),
      Say('自分で何とかする（メンタル +2）', 'I will manage (Mental +2)')),
  familyLosing(
      Say('負けが続いた夜', 'A night after another loss'),
      Say('「一度、帰っておいで。ごはん作っておくから」。母の声は、いつもより明るかった。', '"Come home for a few days. Dinner will be ready." Your mother sounds brighter than usual.'),
      Say('家で休む（体が軽くなり、調子も戻る）', 'Go home (rested, and form recovers)'),
      Say('残って練習する（メンタル +2）', 'Stay and train (Mental +2)')),
  gift(
      Say('家のテレビ', 'The old TV at home'),
      Say('家のテレビは、もう何年も色がおかしい。母は「映るから、いいの」と笑う。', 'The TV at home has shown the wrong colors for years. "It still works," your mother laughs.'),
      Say('新しいテレビを贈る', 'Buy her a new one'),
      Say('今年はやめておく', 'Not this year'),
      800),
  school(
      Say('先生からの電話', 'A call from your teacher'),
      Say('「宿題が、もう何週間も出ていません」。母は電話を切って、長いこと黙っていた。「次の大会は、お休み。約束だったでしょう」', '"The homework has not come in for weeks." Mom hangs up and says nothing for a long time. "No tournament next time. That was the deal."'),
      Say('机に向かう（成績を取り戻す）', 'Hit the books (your grades recover)'),
      Say('部屋で素振りを続ける（メンタル +2）', 'Keep swinging in your room (Mental +2)')),
  club(
      Say('新しい練習場所', 'A proper place to train'),
      Say('町はずれのクラブから、声がかかった。平らなコート、張りかえたばかりのネット。強くなれるかは、どこで打っても自分しだいだ。',
          'A club on the edge of town has invited you. Smooth courts, brand-new nets. Whether you improve is still up to you, wherever you train.'),
      Say('クラブに移る', 'Move to the club'),
      Say('古いコートに残る', 'Stay on the old court'),
      3000),
  kids(
      Say('古いコートの子どもたち', 'The kids on the old court'),
      Say('前に使っていた町のコートに寄った。ネットの穴は大きくなり、それでも子どもが2人、打ち合っていた。', 'You stop by the old town court. The holes in the net have grown, and still two kids are hitting there.'),
      Say('コートを直す', 'Repair the court'),
      Say('今は、見守るだけにする', 'Just watch, for now'),
      4000),
  own(
      Say('自分のコート', 'A court of your own'),
      Say('丘の上の空き地を、ゆずってもいいという人がいた。コートを1面作れる広さで、町も海も見える。', 'Someone is willing to sell an empty lot on the hill. There is room for one court, with a view of the town and the sea.'),
      Say('自分のコートを作る', 'Build your court'),
      Say('まだ早い', 'Too soon'),
      25000);

  const Story(this.title, this.text, this.yes, this.no, [this.cost = 0]);
  final Say title, text, yes, no;

  /// お金の使い道にかかる額。強さには効かず、景色と人の話だけが変わる。
  final int cost;
}

/// 課題。能力ごとに1つ。
Say flawOf(Ability a) => switch (a) {
      Ability.serve => const Say('大事な場面でサーブが入らない', 'The serve breaks down on big points'),
      Ability.returning => const Say('速いサーブを返しきれない', 'Fast serves go unreturned'),
      Ability.forehand => const Say('攻めのフォアが決まらない', 'The attacking forehand misses'),
      Ability.backhand => const Say('バックを狙われると崩れる', 'The backhand cracks under fire'),
      Ability.net => const Say('前に出たあとが決まらない', 'Points at the net slip away'),
      Ability.footwork => const Say('左右に振られると追いつけない', 'Side to side, you arrive late'),
      Ability.stamina => const Say('長い打ち合いで先に崩れる', 'Long rallies break you first'),
      Ability.mental => const Say('大事な点で固くなる', 'You tighten up on big points'),
    };

/// 初めてのこと。専用の場面と新聞の見出しが1度だけ出る。{e} は大会、{f} は相手。
enum First {
  win(
      Say('プロ初勝利', 'First win as a pro'),
      Say('握手のあと、しばらく動けなかった。{e}の小さなコートで、{f}に勝った。', 'After the handshake you could not move for a while. On a small court at the {e}, you beat {f}.'),
      Say('{n}歳の新人、プロ初白星', '{n}-year-old rookie earns first pro win')),
  champion(
      Say('初優勝', 'First title'),
      Say('会場の客は40人ほど。それでも、{e}の優勝の皿には自分の名前が彫られる。', 'About forty people were watching. Still, your name goes on the plate at the {e}.'),
      Say('{e}、{n}歳が頂点に', 'Champion at {n}: a first title at the {e}')),
  rival(
      Say('ライバルに初めて勝つ', 'First win over your rival'),
      Say('はじめて会った日から、一度も勝てなかった。{f}は短く「次は負けない」と言って、先にコートを出た。', 'You had never beaten them, not once since the day you met. "Not next time," {f} said, and left the court first.'),
      Say('同い年対決、ついに初白星', 'At last: a first win against a lifelong rival')),
  tour(
      Say('初めてのツアー大会', 'First tour event'),
      Say('{e}。ロッカーの隣は、テレビで見ていた選手だった。', 'The {e}. The next locker belongs to someone you used to watch on TV.'),
      Say('下部大会からの挑戦者、{e}へ', 'From the lower tour to the {e}')),
  slam(
      Say('初めての4大大会', 'First grand slam'),
      Say('{e}。練習コートに立っただけで、足が少し震えた。', 'The {e}. Just standing on the practice court, your legs shook a little.'),
      Say('{n}歳、{e}の舞台に立つ', 'At {n}, on court at the {e}')),
  slamWin(
      Say('4大大会での初勝利', 'First grand slam win'),
      Say('{e}で{f}に勝った。電話の向こうで、家族が泣いていた。', 'You beat {f} at the {e}. On the phone, your family was crying.'),
      Say('{e}で大金星', 'A giant-killing at the {e}')),
  comeback(
      Say('大けがからの復帰', 'Back from injury'),
      Say('何か月も、ボールの音だけを思い出していた。{e}で、もう一度コートに立つ。', 'For months you could only remember the sound of the ball. At the {e}, you step on court again.'),
      Say('長い離脱から、{e}で復帰', 'After a long absence, a return at the {e}')),
  debut(
      Say('生まれて初めての1勝', 'The first win of your life'),
      Say('{e}。最後の球がラインの外に落ちて、{f}がこちらへ歩いてきた。勝ったのだと、それでわかった。', 'The {e}. The last ball lands out and {f} walks toward you. That is how you know you won.'),
      Say('{e}、{n}歳が初戦を突破', '{n}-year-old wins opening match at the {e}')),
  meet(
      Say('知らない子', 'A kid you had never seen'),
      Say('隣のコートから、聞いたことのない球の音がした。先月、遠くから越してきた子だという。名前は{f}。次の相手だった。', 'From the next court comes a sound you have never heard a ball make. A kid who moved here from far away last month, they say. The name is {f}. Your next opponent.'),
      Say('{e}に、転校生の新星', 'New kid in town turns heads at the {e}')),
  cup(
      Say('初めてのトロフィー', 'Your first trophy'),
      Say('{e}で優勝した。片手で持てる小さなカップを、帰り道のあいだ、ずっと両手で抱えていた。', 'You won the {e}. The cup fits in one hand. You held it with both, all the way home.'),
      Say('{e}、優勝は{n}歳', '{n}-year-old takes the {e}')),
  nation(
      Say('初めての全国', 'First time at nationals'),
      Say('{e}。同い年の子が、みんな大人に見えた。ゼッケンを留める指が、何度もすべった。', 'The {e}. Every kid your age looks grown up. Your fingers keep slipping as you pin on your number.'),
      Say('{n}歳、{e}へ', 'At {n}, off to the {e}')),
  summer(
      Say('全国への切符', 'A ticket to nationals'),
      Say('{e}を勝ち抜いた。3人で並んで挨拶をしたのに、だれの声もそろわなかった。みんな、泣いていたからだ。', 'You came through the {e}. The three of you lined up to bow, and not one voice was in time. You were all crying.'),
      Say('{e}を突破、初の全国へ', 'Through the {e} and off to nationals')),
  crew(
      Say('全国の団体優勝', 'National team champions'),
      Say('{e}で優勝した。胴上げは高すぎて、背中から落ちた。痛いのに、3人とも笑いが止まらなかった。', 'You won the {e}. They threw you in the air, far too high, and you landed on your back. It hurt, and none of you could stop laughing.'),
      Say('{e}、初優勝。3人でつかんだ頂点', 'Three friends, one title: champions of the {e}')),
  center(
      Say('第1コート', 'Court One'),
      Say('朝、名札が第1コートの列に掛かっていた。だれも何も言わない。ただ、隣のコートの音が一瞬だけ止んだ。', 'In the morning your name tag hung in the Court One row. Nobody said a word. The next court just went quiet for a second.'),
      Say('アカデミーの頂点に、{n}歳', '{n}-year-old climbs to the top court')),
  slamJr(
      Say('ジュニアの4大大会', 'First junior grand slam'),
      Say('{e}。大人の選手が使うロッカーの、すみの1つに自分の名前があった。写真を撮るのも忘れて、しばらく見ていた。', 'The {e}. In a corner of the locker room the pros use, one door had your name on it. You stood looking and forgot to take a photo.'),
      Say('{n}歳、{e}に登場', 'At {n}, on court at the {e}')),
  journey(
      Say('約束の遠征', 'The trip you promised'),
      Say('{e}へ向かう便で、{f}が隣の席に座った。「いつか一緒に」と言った日から、ずっと空けてあった席だった。', 'On the flight to the {e}, {f} sits down beside you. That seat has been waiting since the day you said "one day, together."'),
      Say('{n}歳、チームを組んで{e}へ', 'At {n}, bringing a team to the {e}')),
  lastRival(
      Say('最後の対戦', 'The last meeting'),
      Say('{e}の組み合わせ表に、2人の名前が並んでいた。{f}は、いつもより早くコートに来ていた。どちらも、これが最後だと知っていた。',
          'At the {e}, the draw put your two names side by side. {f} was on court earlier than usual. You both knew it was the last time.'),
      Say('{e}で実現、2人の最後の一戦', 'One last time: the rivals meet at the {e}')),
  beyond(
      Say('{elder}を超えた日', 'The day you passed {elder}'),
      Say('{e}のあと、順位表が新しくなった。{elder}がいちばん高かった所より、1つ上に自分の名前がある。電話をかけたら、呼び出し音が1回鳴る前に出た。',
          'After the {e} the rankings were updated. Your name stood one step above the highest place {elder} ever reached. You called. They picked up before the first ring.'),
      Say('{elder}の記録を、{n}歳が塗り替える', 'At {n}, past the mark set by {elder}'));

  const First(this.title, this.text, this.headline);
  final Say title, text, headline;
}

/// {e} と {f} と {n}（年齢）を埋める。
Say fill(Say s, Say event, [Say foe = const Say('', ''), int age = 18]) => Say(
      s.ja.replaceAll('{e}', event.ja).replaceAll('{f}', foe.ja).replaceAll('{n}', '$age'),
      s.en.replaceAll('{e}', event.en).replaceAll('{f}', foe.en).replaceAll('{n}', '$age'),
    );
