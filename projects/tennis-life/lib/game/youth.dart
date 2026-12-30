import '../l10n.dart';
import 'junior.dart';
import 'people.dart';
import 'talk.dart';

// 15〜17歳の場面。高校とアカデミーで、人も出来事も分かれる。
// 高校の「香坂先生・千尋・部室」などの言葉は、部活の無い国では `l10n.dart` の `townClub` が替える。

const _wide = 'wide', _close = 'close';
const _hips = 'tHips', _cross = 'tCross', _open = 'tOpen', _pump = 'tPump', _neck = 'tNeck', _chest = 'tChest';
const _focus = 'focus', _joy = 'joy', _warm = 'warm', _worry = 'worry', _surprise = 'surprise', _regret = 'regret';

const _hs = Way.school, _ac = Way.academy;

/// 名前は保存に使うので変えない。[Talk.december] は、道ごとに年末に1つずつ。
final youth = <Talk>[
  // ---- 高校 ----
  Talk('hs_teacher', Who.coach, Place.court, (s) => true, const [
    Line('はじめに言っておくね。先生、テニスはやったことがないの。', 'Let me say this first. I have never played tennis.', _hips, _warm, _wide),
    Line('でも、規則の本は3回読んだ。わからない所に、付せんが41枚。', 'But I have read the rule book three times. Forty-one sticky notes where I got lost.', _open, _joy),
    Line('練習は、あなたたちが決める。先生は、それを毎日ここで見る。', 'You three decide the practice. I\'ll be here to watch it, every day.', _chest, _focus, _close),
  ], const [
    Reply(Say('付せん、いっしょに減らしましょう', 'Let\'s go through those notes together'), 2, [
      Line('ほんとう？　じゃあ1枚目。「レット」って、だれの名前？', 'Really? Then number one. Who\'s this "Let" person?', _open, _joy, _close),
    ], feel: .3),
    Reply(Say('見ているだけで、いいんですか', 'You\'re just going to watch?'), 1, [
      Line('見ているだけって、案外むずかしいのよ。毎日やってみると。', 'Just watching is harder than it sounds. Try doing it every day.', _hips, _warm, _close),
    ]),
  ], coach: Coach.alone, junior: true, way: _hs),
  Talk('hs_mate', Who.trainer, Place.court, (s) => true, const [
    Line('千尋。小学校からやってて、いちばんよかったのは地区の3回戦。', 'I\'m Chihiro. Playing since I was seven. Best result: third round, districts.', _hips, _joy, _wide),
    Line('きみのこと、知ってる。全国の表に名前があった。', 'I know you. Your name was in the national draw.', _open, _surprise),
    Line('ひとつだけ、お願い。手かげんは、しないで。', 'I only ask one thing. Don\'t go easy on me.', _chest, _focus, _close),
  ], const [
    Reply(Say('するわけない。サーブ、打って', 'I would never. Serve'), 2, [
      Line('よし！　……うわ、返球、速っ！', 'Right! ...Whoa, that came back fast!', _pump, _joy, _close),
    ], feel: .3),
    Reply(Say('3回戦の話、聞かせて', 'Tell me about that third round'), 2, [
      Line('え、そっち？　……えっとね、雨だったんだ。すごい雨で。', 'Wait, really? ...Well, it was raining. I mean, really raining.', _neck, _joy, _close),
    ]),
  ], junior: true, way: _hs),
  Talk('hs_three', Who.trainer, Place.locker, (s) => s.slot <= 1, const [
    Line('団体戦は、3人で3試合。2つ取れば、チームの勝ち。', 'The team event is three matches, three of us. Win two and the team wins.', _open, _focus, _wide),
    Line('つまり、きみが負けても、2人が勝てば次へ行ける。', 'So even if you lose, the two of us can carry you through.', _pump, _joy),
    Line('……逆も、あるけど。うん。逆のほうが、多いけど。', '...Or the other way around. Yes. Mostly the other way around.', _neck, _worry, _close, .4),
  ], const [
    Reply(Say('じゃあ、いっしょに練習しよう', 'Then let us practice together'), 3, [
      Line('試合形式ね。きみと打つと、球の見え方が変わるんだ。', 'Practice sets, right? When I hit with you, the ball looks different.', _hips, _joy, _close),
    ]),
    Reply(Say('自分の試合は、必ず取る', 'I\'ll win mine. Always'), 1, [
      Line('うわ、かっこいい。じゃあ、残りの1つは任せて。……たぶん。', 'Wow. Then leave the other one to us. ...Probably.', _open, _warm, _close),
    ]),
  ], junior: true, way: _hs),
  Talk('hs_ticket', Who.coach, Place.court, (s) => s.teamIn, const [
    Line('全国の申込書、書いてきたの。3回、書き直した。', 'I filled in the form for nationals. I had to rewrite it three times.', _hips, _joy, _wide),
    Line('「監督」の欄に自分の名前を書いたら、手がふるえちゃって。', 'My hand shook when I wrote my own name under "head coach".', _neck, _surprise),
    Line('連れてきてくれて、ありがとう。まだ早いか。勝ってからね。', 'Thank you for taking me there. Oh, too early? After you win, then.', _chest, _warm, _close),
  ], const [
    Reply(Say('先生は、ベンチでいちばん大きい声をお願いします', 'We need the loudest voice on the bench'), 2, [
      Line('まかせて。合唱部も見てるの。声だけは、全国級よ。', 'Leave it to me. I run the choir too. My voice is national level.', _pump, _joy, _close),
    ], feel: .3),
    Reply(Say('いっしょに、優勝しましょう', 'Let\'s win it together'), 2, [
      Line('……そういうの、弱いのよ。先生、もう泣きそう。', '...I\'m hopeless with lines like that. I\'m going to cry.', _chest, _regret, _close, .3),
    ]),
  ], coach: Coach.alone, junior: true, way: _hs),
  Talk('hs_missed', Who.trainer, Place.locker, (s) => s.slot == 2 && !s.teamIn, const [
    Line('……今年の夏、終わっちゃったね。', '...So that was our summer.', _hips, _regret, _wide, .4),
    Line('最後の1球さ、夢に出てくるんだ。もう4回目。', 'I keep dreaming about that last ball. Four times now.', _neck, _worry),
    Line('でも夢の中では、だんだん届きそうになってる。', 'But in the dream, I am getting closer to it.', _open, _warm, _close),
  ], const [
    Reply(Say('続きは、コートでやろう', 'Let\'s finish that dream on court'), 3, [
      Line('うん。いま、すぐ。球、出して。', 'Yes. Right now. Feed me balls.', _pump, _focus, _close),
    ], feel: .3),
    Reply(Say('……その球、こっちにも出てくる', '...I dream about it too'), 2, [
      Line('そっか。じゃあ、2人で追いかければ届くね。', 'You do? Then the two of us can reach it.', _hips, _joy, _close),
    ]),
  ], junior: true, way: _hs),
  Talk('hs_notes', Who.coach, Place.locker, (s) => s.flaw != null, const [
    Line('この前の試合、全部書いてあるの。1球ずつ。', 'I wrote down your last match. Every single ball.', _open, _warm, _wide),
    Line('テニスはわからないから、見たままを。「ここで、口がへの字」とか。', 'I don\'t know tennis, so I wrote what I saw. "Mouth turns down here", things like that.', _hips, _joy),
    Line('への字のあと、必ず同じ失敗をしてる。……これ、役に立つ？', 'After that face, you always miss the same way. ...Is this any use?', _chest, _focus, _close),
  ], const [
    Reply(Say('……すごく役に立ちます', '...It\'s a huge help'), 2, [
      Line('やった。付せん、1枚減らしていい？', 'Yes! May I take one sticky note off?', _pump, _joy, _close),
    ], feel: .3),
    Reply(Say('そんな顔、してません', 'I don\'t make that face'), 1, [
      Line('いま、してる。はい、これが「への字」。', 'You\'re making it now. There. That\'s the one.', _hips, _joy, _close),
    ]),
  ], coach: Coach.alone, junior: true, way: _hs),
  Talk('hs_laundry', Who.mother, Place.home, (s) => true, const [
    Line('靴下から、コートが1面できそうなくらい砂が出たんだけど。', 'I shook enough sand out of your socks to build a court.', _open, _surprise, _wide),
    Line('昨日は、千尋がごはんを食べて帰ったわよ。3杯。', 'Chihiro stayed for dinner yesterday. Three bowls of rice.', _hips, _joy),
    Line('家がにぎやかなのって、いいものね。', 'It\'s nice, having a noisy house.', _chest, _warm, _close),
  ], const [
    Reply(Say('母さんのごはん、部員にも人気だよ', 'The whole team loves your cooking'), 2, [
      Line('あらやだ。じゃあ、明日は大きいお鍋にするわ。', 'Oh my. Then tomorrow I\'ll use the big pot.', _pump, _joy, _close),
    ]),
    Reply(Say('海外に行ってたら、静かだったね', 'It would be quiet if I had gone abroad'), 2, [
      Line('……そうねえ。お母さん、たぶん、毎日電話しちゃってたわ。', '...It would. I think I would have called you every day.', _neck, _warm, _close, .3),
    ]),
  ], junior: true, way: _hs),
  Talk('hs_noa', Who.noa, Place.court, (s) => s.rivalJust != 0, const [
    Line('……ひさしぶり。この町の空気、変わらないな。', '...It has been a while. The air here hasn\'t changed.', _hips, _warm, _wide),
    Line('アカデミーでは、だれも隣のコートを見ない。', 'At the academy, nobody looks at the next court.', _cross, _focus),
    Line('おまえの所は、全員が見てた。声までかけて。……変な感じだった。', 'At yours, everyone was watching. Shouting, even. ...It felt strange.', _neck, _surprise, _close, .4),
  ], const [
    Reply(Say('うちのチーム、うるさいだろ', 'We\'re a loud team'), 2, [
      Line('……ああ。うるさかった。少し、うらやましいくらいに。', '...Yes. Loud. Enough to make me a little jealous.', _hips, _warm, _close),
    ]),
    Reply(Say('ノアのことも、応援してたよ', 'They were cheering for you too'), 3, [
      Line('……は？　敵だぞ。……なんで、そういうことをするんだ。', '...What? I was the enemy. ...Why would anyone do that.', _neck, _surprise, _close, .5),
    ]),
  ], junior: true, way: _hs),
  Talk('hs_quit', Who.trainer, Place.locker, (s) => s.year == -2 && s.slot >= 3, const [
    Line('……やめようかなって、思ってる。', '...I have been thinking of quitting.', _hips, _regret, _wide, .5),
    Line('毎日いっしょに走って、同じだけ打って。それで、この差でしょ。', 'We run together every day. We hit the same number of balls. And look at the gap.', _cross, _worry),
    Line('きみのせいじゃないよ。それが、いちばん困るんだ。', 'It isn\'t your fault. That\'s the hardest part.', _neck, _regret, _close, .3),
  ], const [
    Reply(Say('千尋がいたから、ここに残ってよかった', 'You\'re the reason I\'m glad I stayed'), 3, [
      Line('……ずるいなあ。そういうの、朝まで考えちゃうよ。', '...That isn\'t fair. I\'ll be up all night thinking about it.', _neck, _surprise, _close, .4),
      Line('……明日の朝練、7時だっけ。', '...Practice is at seven tomorrow, right?', _hips, _warm),
    ]),
    Reply(Say('やめても、友だちだよ', 'You\'re my friend either way'), 2, [
      Line('うん。……でも、友だちのまま、もう1回だけ勝ちたいな。', 'Yes. ...But I would like to win once more, as your friend.', _chest, _warm, _close),
    ]),
  ], junior: true, way: _hs),
  Talk('hs_captain', Who.coach, Place.court, (s) => s.year == -1, const [
    Line('キャプテンは、あなた。部員3人の、全会一致。', 'You\'re the captain. A unanimous vote of three.', _pump, _joy, _wide),
    Line('仕事は1つだけ。いちばん先に、コートの鍵を開けること。', 'There\'s only one duty. Be the first to unlock the court.', _open, _warm),
    Line('……もう1年間、ずっとそうだったけどね。', '...You have been doing that for a whole year already, though.', _chest, _warm, _close),
  ], const [
    Reply(Say('先生は、いつも2番目でした', 'You were always the second one here'), 2, [
      Line('気づいてたの？　1回くらい、勝ちたかったなあ。', 'You noticed? I wanted to beat you to it, just once.', _hips, _joy, _close),
    ]),
    Reply(Say('責任、重いです', 'That\'s a lot of responsibility'), 1, [
      Line('鍵の重さは、30グラム。残りは、3人で分けなさい。', 'The key weighs thirty grams. Split the rest three ways.', _open, _focus, _close),
    ]),
  ], coach: Coach.alone, junior: true, way: _hs),
  Talk('hs_dec15', Who.trainer, Place.locker, (s) => s.year == -3, const [
    Line('大掃除で、すごいの見つけた。20年前の、部員のノート。', 'Look what I found while cleaning. A team notebook from twenty years ago.', _open, _surprise, _wide),
    Line('「来年こそ全国」って、毎年書いてある。6年分。', '"Nationals next year, for sure." They wrote it every year. Six years in a row.', _hips, _joy),
    Line('……続き、書こうよ。', '...Let\'s write the next line.', _chest, _warm, _close),
  ], const [
    Reply(Say('「来年こそ全国」', '"Nationals next year, for sure"'), 2, [
      Line('同じじゃん！　……うん。同じのが、いいね。', 'That\'s the same! ...Yes. The same is good.', _pump, _joy, _close),
    ]),
    Reply(Say('「来年は、全国で優勝」', '"Next year, we win nationals"'), 2, [
      Line('うわあ、書いちゃった。消えないペンだよ、これ。', 'Oh no, you wrote it. That\'s permanent ink.', _neck, _surprise, _close),
    ], feel: .3),
  ], junior: true, way: _hs, december: true),
  Talk('hs_dec16', Who.mother, Place.home, (s) => s.year == -2, const [
    Line('進路の紙、机の上にあったから、見ちゃった。ごめんね。', 'Your career form was on the desk. I looked. Sorry.', _hips, _worry, _wide),
    Line('第1希望に「プロ」。第2希望も、第3希望も「プロ」。', 'First choice: pro. Second choice: pro. Third choice: pro.', _open, _surprise),
    Line('先生に出すなら、せめて字は、ていねいに書きなさい。', 'If you\'re handing it in, at least write it neatly.', _chest, _joy, _close),
  ], const [
    Reply(Say('……怒らないの？', '...You aren\'t angry?'), 2, [
      Line('12歳のときから、知ってたもの。母さんのほうが、先に。', 'I have known since you were twelve. I knew before you did.', _neck, _warm, _close),
    ]),
    Reply(Say('わかった。清書する', 'All right. I\'ll write it again'), 1, [
      Line('はい、いいペン。お母さんが、大事なときに使うやつ。', 'Here. A good pen. I keep it for important things.', _open, _warm, _close),
    ]),
  ], junior: true, way: _hs, december: true),
  Talk('hs_dec17', Who.trainer, Place.court, (s) => s.year == -1, const [
    Line('最後の鍵当番、おつかれさま。', 'Thanks for locking up, one last time.', _hips, _warm, _wide),
    Line('先生になろうと思うんだ。テニスを知らない先生じゃなくて、少しだけ知ってる先生。', 'I\'m going to be a teacher. Not one who knows nothing about tennis. One who knows a little.', _open, _joy),
    Line('そしたら言うんだ。「3回戦で負けたけど、世界一の選手と毎日打ってた」って。', 'And I\'ll tell them: "I lost in the third round, but I hit every day with the best in the world."', _chest, _regret, _close, .3),
  ], const [
    Reply(Say('うそにならないように、がんばるよ', 'I\'ll do my best to make it true'), 3, [
      Line('うん。急いでね。先生になるまで、あと5年だから。', 'Yes. And hurry. I\'ll be a teacher in five years.', _pump, _joy, _close),
    ], feel: .3),
    Reply(Say('千尋の球、忘れない', 'I\'ll never forget your shots'), 3, [
      Line('山なりの、遅いやつね。……ありがとう。いってらっしゃい。', 'The slow loopy ones. ...Thank you. Now go.', _neck, _warm, _close, .4),
    ]),
  ], junior: true, way: _hs, december: true),

  // ---- アカデミー ----
  Talk('ac_viktor', Who.coach, Place.court, (s) => true, const [
    Line('ヴィクトルだ。ここには80人いる。プロになるのは、年に1人いればいい。', 'Viktor. There are eighty of you here. One a year turns pro, if we\'re lucky.', _hips, _focus, _wide),
    Line('コートは4つに分かれている。名札の列が、いまのおまえの場所だ。', 'There are four courts. The row your name tag hangs in is where you stand.', _open, _focus),
    Line('入れ替え戦で勝てば上がる。負ければ下がる。わたしは、名札しか見ない。', 'Win the court challenge and you move up. Lose and you move down. I only look at the tags.', _cross, _focus, _close),
  ], const [
    Reply(Say('すぐに、いちばん上へ行きます', 'I\'ll be at the top soon'), 1, [
      Line('その台詞は、今週3人目だ。……朝は6時。遅れるな。', 'You\'re the third to say that this week. ...Six in the morning. Don\'t be late.', _hips, _warm, _close),
    ], feel: .3),
    Reply(Say('名札じゃなくて、球を見てください', 'Watch my shots, not my tag'), 2, [
      Line('……ほう。では、見る価値のある球を打て。', '...Well. Then hit one worth watching.', _cross, _surprise, _close),
    ]),
  ], coach: Coach.alone, junior: true, way: _ac),
  Talk('ac_sasha', Who.trainer, Place.locker, (s) => s.year < -1, const [
    Line('きみが同室？　やった！　前の子、寝言で点を数えるんだよ。', 'You\'re my roommate? Yes! The last one counted points in their sleep.', _pump, _joy, _wide),
    Line('サーシャ。5か国語、しゃべれるよ。ぜんぶ、悪口だけだけどね。', 'I\'m Sasha. I speak five languages. Only the insults, though.', _open, _joy),
    Line('窓側のベッド、使って。最初の1か月は、外が見えたほうがいいから。', 'Take the bed by the window. For the first month, it helps to see outside.', _chest, _warm, _close),
  ], const [
    Reply(Say('ありがとう。この国の言葉、教えて', 'Thank you. Teach me the language'), 2, [
      Line('じゃあ、まず「おかわり」から。生きていけるよ。', 'Let\'s start with "seconds, please." You\'ll survive.', _hips, _joy, _close),
    ]),
    Reply(Say('サーシャは、窓側じゃなくていいの？', 'Do you not want the window?'), 3, [
      Line('……もう、見なくても平気になったから。うん、だいぶ。', '...I don\'t need to look anymore. Well. Mostly.', _neck, _worry, _close, .5),
    ]),
  ], junior: true, way: _ac),
  Talk('ac_noa', Who.noa, Place.court, (s) => s.slot >= 1, const [
    Line('……ほんとに来たのか。', '...You really came.', _hips, _surprise, _wide),
    Line('ここは、町とちがう。日が暮れても、照明で打てる。やめる理由がない。', 'It isn\'t like home. They light the courts at night. There\'s no reason to stop.', _cross, _focus),
    Line('……だから、たまに言ってくれ。「ごはんの時間だ」って。', '...So tell me, sometimes. That it is time for dinner.', _neck, _warm, _close, .4),
  ], const [
    Reply(Say('じゃあ今。ごはんの時間だよ', 'Then now. It\'s time for dinner'), 3, [
      Line('……あと1球。……わかった。行く。', '...One more ball. ...All right. I\'m coming.', _hips, _joy, _close),
    ]),
    Reply(Say('その前に、勝負しよう', 'Play me first'), 2, [
      Line('……おまえ、止める気ないだろ。', '...You have no intention of stopping me, do you.', _cross, _joy, _close),
    ], feel: .3),
  ], junior: true, way: _ac),
  Talk('ac_call', Who.mother, Place.phone, (s) => s.slot >= 1, const [
    Line('もしもし？　そっち、いま何時？　寝てた？', 'Hello? What time is it there? Were you asleep?', _hips, _worry, _wide),
    Line('時計を2つ並べてるの。うちのと、あなたの所のと。', 'I hung up two clocks. One for us, and one for where you are.', _open, _joy),
    Line('声だけ聞いたら切るから。……ごはん、食べてる？', 'I\'ll hang up once I hear your voice. ...Are you eating?', _chest, _warm, _close),
  ], const [
    Reply(Say('食べてるよ。……卵焼きは、ないけど', 'I am. ...There\'s no sweet omelet, though'), 3, [
      Line('……そう。じゃあ、作り方を書いて送るわ。甘いやつね。', '...I see. Then I\'ll write down how to make it. The sweet one.', _neck, _warm, _close, .3),
    ], feel: .5),
    Reply(Say('まだ切らないで', 'Don\'t hang up yet'), 3, [
      Line('うん。切らない。何でもいいから、しゃべって。', 'I won\'t. Tell me anything. Anything at all.', _chest, _warm, _close),
    ], feel: .5),
  ], junior: true, way: _ac),
  Talk('ac_money', Who.mother, Place.phone, (s) => !s.scholar && s.year >= -2, const [
    Line('え？　ううん、最近は歩いてるの。体にいいって、テレビで言ってたから。', 'Hm? No, I walk to work these days. The TV said it is good for you.', _hips, _joy, _wide),
    Line('車？　……あれはほら、古かったし。', 'The car? ...Well, you know. It was old.', _neck, _worry, _close, .5),
    Line('いいの。あなたは、球のことだけ考えてなさい。', 'Never mind that. You just think about the ball.', _chest, _warm),
  ], const [
    Reply(Say('……車、いつか返すから', '...I\'ll buy you a car one day'), 3, [
      Line('じゃあ、赤いのがいいな。……ふふ、冗談よ。半分だけ。', 'A red one, then. ...Ha, I am joking. Half joking.', _open, _joy, _close),
    ]),
    Reply(Say('ありがとう。むだにしない', 'Thank you. I won\'t waste it'), 2, [
      Line('むだなことなんて、1つもないの。風邪だけ、ひかないで。', 'Nothing about it is a waste. Just don\'t catch cold.', _chest, _warm, _close),
    ]),
  ], junior: true, way: _ac),
  Talk('ac_low', Who.trainer, Place.locker, (s) => s.year < -1 && s.form <= -.7, const [
    Line('ねえ、今日、だれとも話してないでしょ。', 'Hey. You haven\'t talked to anyone today, have you?', _hips, _worry, _wide),
    Line('みんな1回はなるんだ。球が、急に知らない人みたいになるやつ。', 'It happens to everyone. The ball suddenly feels like a stranger.', _open, _warm),
    Line('なったら、食堂の裏。野良猫がいるから。名前は「第5コート」。', 'When it does, go behind the canteen. There\'s a stray cat. Its name is Court Five.', _chest, _joy, _close),
  ], const [
    Reply(Say('……ちょっと、行ってくる', '...I think I\'ll go and see it'), 2, [
      Line('待って、いっしょに行く。パン、持ってこ。', 'Wait, I am coming. Bring some bread.', _pump, _joy, _close),
    ], feel: .7),
    Reply(Say('サーシャも、なったことある？', 'Has it happened to you?'), 3, [
      Line('……いま。ちょうど、いま。だから声をかけたんだ。', '...Now. Right now. That\'s why I spoke to you.', _neck, _regret, _close, .5),
    ], feel: .5),
  ], junior: true, way: _ac),
  Talk('ac_up', Who.coach, Place.court, (s) => s.court <= 2, const [
    Line('名札が動いたな。', 'Your tag has moved.', _hips, _focus, _wide),
    Line('上のコートでは、だれも教えてくれない。隣のやつの足だけを見ろ。', 'On the upper courts, nobody teaches you. Watch the feet of the one beside you.', _cross, _focus),
    Line('……それと、来週から朝は5時半だ。おめでとう。', '...Also, from next week you start at half past five. Congratulations.', _open, _warm, _close),
  ], const [
    Reply(Say('5時に来ます', 'I\'ll be here at five'), 2, [
      Line('わたしは4時半からいる。……いい心がけだ。', 'I\'m here from half past four. ...A good attitude.', _hips, _joy, _close),
    ], feel: .3),
    Reply(Say('お祝いは、ないんですか', 'No celebration?'), 1, [
      Line('いま、した。', 'That was it.', _cross, _focus, _close),
    ]),
  ], coach: Coach.alone, junior: true, way: _ac),
  Talk('ac_stay', Who.coach, Place.court, (s) => s.court >= 3 && s.year == -1, const [
    Line('まだ、この列にいるのか。', 'Still in this row, I see.', _hips, _focus, _wide),
    Line('名札しか見ないと言ったが、1つだけ、別の表をつけている。', 'I said I only look at the tags. There\'s one other list I keep.', _open, _focus),
    Line('朝、だれが最初にコートへ来るかだ。……去年から、ずっと同じ名前だ。', 'Who\'s first on court in the morning. ...It has been the same name since last year.', _chest, _warm, _close),
  ], const [
    Reply(Say('……見てたんですか', '...You were watching?'), 2, [
      Line('見ていない。表を見ているだけだ。', 'I wasn\'t. I was looking at a list.', _cross, _warm, _close, .4),
    ], feel: .3),
    Reply(Say('次の入れ替え戦で、上がります', 'I\'ll move up at the next challenge'), 1, [
      Line('ああ。名札を掛ける釘は、もう打ってある。', 'Good. The nail for your tag is already in the wall.', _hips, _warm, _close),
    ], feel: .3),
  ], coach: Coach.alone, junior: true, way: _ac),
  Talk('ac_nightcourt', Who.noa, Place.court, (s) => s.year >= -2, const [
    Line('……眠れないのか。おれもだ。', '...You can\'t sleep. Neither can I.', _hips, _worry, _wide),
    Line('プロになったら、毎週ちがう町だ。それは、慣れてる。', 'As a pro it will be a different town every week. That part I am used to.', _cross, _focus),
    Line('慣れてないのは……同じやつが、次の町にもいることだ。', 'What I\'m not used to... is the same person being in the next town, too.', _neck, _surprise, _close, .5),
  ], const [
    Reply(Say('いるよ。どの町にも', 'I\'ll be there. Every town'), 3, [
      Line('……そうか。じゃあ、次の町も、まあ、悪くない。', '...I see. Then the next town may not be so bad.', _chest, _warm, _close),
    ]),
    Reply(Say('ネットの向こう側に、ね', 'On the other side of the net'), 2, [
      Line('……当たり前だ。隣にいたら、倒せない。', '...Obviously. I can\'t beat you if you\'re standing next to me.', _cross, _joy, _close),
    ], feel: .3),
  ], junior: true, way: _ac),
  Talk('ac_crown', Who.noa, Place.court, (s) => s.court == 1, const [
    Line('……隣のコートになったな。', '...So you are on the next court.', _hips, _focus, _wide),
    Line('ここに来てから、右側はずっと空いてた。みんな、すぐ下がる。', 'The one on my right has been empty since I came. They all move back down.', _cross, _focus),
    Line('下がるなよ。……球の音が、気に入ってるんだ。', 'Don\'t move down. ...I like the sound you make.', _neck, _warm, _close, .4),
  ], const [
    Reply(Say('そっちこそ', 'Same to you'), 2, [
      Line('……言うようになったな。', '...Listen to you.', _cross, _joy, _close),
    ], feel: .3),
    Reply(Say('右側は、予約しておいて', 'Keep the right side for me'), 3, [
      Line('……もう、してある。', '...I already have.', _hips, _warm, _close, .3),
    ]),
  ], junior: true, way: _ac),
  Talk('ac_dec15', Who.mother, Place.phone, (s) => s.year == -3, const [
    Line('あけまして……あら、そっちはまだ今年なのね。', 'Happy new... Oh, it\'s still this year where you are.', _open, _joy, _wide),
    Line('お餅、あなたの分も焼いちゃった。くせって、こわいわね。', 'I grilled your rice cakes too. Out of habit. Silly, isn\'t it.', _neck, _warm),
    Line('……来年の写真は、笑ってるやつを送ってちょうだい。', '...Next year, send me a photo where you are smiling.', _chest, _warm, _close),
  ], const [
    Reply(Say('いま撮って、送るよ', 'I\'ll take one now and send it'), 3, [
      Line('……うん。届いた。前髪、伸びたわねえ。', '...Yes. It came. Your hair has grown.', _hips, _joy, _close),
    ]),
    Reply(Say('その餅、2つとも食べて', 'Eat both of them for me'), 2, [
      Line('もう食べちゃった。……3つ目を焼こうかしら。', 'I already did. ...Maybe I\'ll grill a third.', _open, _joy, _close),
    ]),
  ], junior: true, way: _ac, december: true),
  Talk('ac_dec16', Who.trainer, Place.locker, (s) => s.year == -2, const [
    Line('……荷物、多いなあ。来たときは、かばん1つだったのに。', '...So much to pack. I came here with one bag.', _hips, _regret, _wide, .4),
    Line('コーチに言われたんだ。「ここまでだ」って。うん、知ってた。', 'The coach told me this is as far as I go. Yes. I knew.', _cross, _worry),
    Line('窓側のベッド、返してもらうね。……ちがうか。もう、いらないんだ。', 'I\'ll take the window bed back now. ...No. I don\'t need it anymore.', _neck, _regret, _close, .5),
  ], const [
    Reply(Say('サーシャの分も、打つよ', 'I\'ll hit your share too'), 2, [
      Line('重いよ、それ。……半分だけ、お願い。', 'That\'s heavy. ...Just half, then. Please.', _chest, _warm, _close),
    ]),
    Reply(Say('「第5コート」の世話は、まかせて', 'I\'ll look after Court Five'), 3, [
      Line('……パンの耳じゃなくて、真ん中のとこね。あの子、ぜいたくだから。', '...The soft part of the bread, not the crust. That cat is spoiled.', _open, _joy, _close),
      Line('テレビに映ったら、5か国語で応援する。', 'When you\'re on TV, I\'ll cheer in five languages.', _pump, _warm),
    ]),
  ], junior: true, way: _ac, december: true),
  Talk('ac_dec17', Who.coach, Place.court, (s) => s.year == -1, const [
    Line('卒業だ。式はない。名札を、外して持っていけ。', 'You\'re done here. There\'s no ceremony. Take your tag down and keep it.', _hips, _focus, _wide),
    Line('80人いた列で、今年外すのは、おまえとノアの2枚だけだ。', 'Out of eighty, only two are taken down this year. Yours and Noa\'s.', _open, _focus),
    Line('……わたしが若い頃、だれも言ってくれなかったことを言う。おまえは、やれる。', '...I\'ll tell you what nobody told me when I was young. You can do this.', _chest, _warm, _close),
  ], const [
    Reply(Say('……名札しか見ないって、言ったのに', '...You said you only look at the tags'), 2, [
      Line('だから、外した。もう、見なくてすむ。', 'That\'s why it is coming down. Now I don\'t have to look.', _neck, _warm, _close, .5),
    ]),
    Reply(Say('毎朝、開けておいてくれて、ありがとうございました', 'Thank you for opening the gate every morning'), 3, [
      Line('……気づいていたのか。5時に来るやつには、4時半が要る。', '...You noticed. If someone comes at five, someone has to be there at half past four.', _cross, _regret, _close, .3),
    ]),
  ], coach: Coach.alone, junior: true, way: _ac, december: true),
];

/// 15〜17歳の、本拠地でのひとこと。先にあるものほど優先。
final youthWords = <Word>[
  Word(Who.coach, (s) => s.champion, const Say('優勝の写真、職員室に貼ったから。3枚。', 'I put up your photo in the staff room. Three of them.'), way: _hs, hot: true),
  Word(Who.coach, (s) => s.teamIn, const Say('のどあめ、箱で買ったの。応援の準備は万全。', 'I bought cough drops by the box. I\'m ready to cheer.'), way: _hs, hot: true),
  Word(Who.coach, (s) => s.flaw != null, const Say('昨日のノート、見る？　「への字」は4回。', 'Want to see my notes? That face, four times.'), way: _hs),
  Word(Who.coach, (s) => true, const Say('付せん、あと12枚。「デュース」は、もう大丈夫。', 'Twelve sticky notes left. I have got "deuce" now.'), way: _hs),
  Word(Who.trainer, (s) => s.teamIn, const Say('全国だよ、全国！　……やばい、おなか痛い。', 'Nationals! Nationals! ...Oh no, my stomach hurts.'), way: _hs, hot: true),
  Word(Who.trainer, (s) => s.slot == 1, const Say('団体戦、出るよね？　3人で行こう。', 'You\'re playing the team event, right? The three of us.'), way: _hs),
  Word(Who.trainer, (s) => s.bondOf(Who.trainer) <= -2, const Say('……今日は、2人で打つね。', '...The two of us will hit together today.'), way: _hs, hot: true),
  Word(Who.trainer, (s) => s.bondOf(Who.trainer) >= 6, const Say('今日の足音、いい感じ。先に走ってるよ。', 'Your steps sound good today. I\'m off running.'), way: _hs),
  Word(Who.trainer, (s) => true, const Say('試合形式、やろうよ。今日は2ゲーム取るから。', 'Practice sets? I\'ll take two games today.'), way: _hs),
  Word(Who.mother, (s) => s.grounded > 0, const Say('今日は、机のほう。約束よ。', 'Desk today. You promised.'), way: _hs, hot: true),
  Word(Who.mother, (s) => s.grade < 45, const Say('先生から電話。「数学」とだけ言って切れたわ。', 'Your teacher called. She just said "math" and hung up.'), way: _hs),
  Word(Who.mother, (s) => true, const Say('お鍋、大きいのに替えたから。みんな連れておいで。', 'I bought a bigger pot. Bring everyone over.'), way: _hs),
  Word(Who.coach, (s) => s.champion, const Say('……悪くない。次の列を見ろ。', '...Not bad. Look at the next row.'), way: _ac, hot: true),
  Word(Who.coach, (s) => s.court == 1, const Say('第1コートに、先生はいない。', 'There are no teachers on Court One.'), way: _ac),
  Word(Who.coach, (s) => s.load.index >= Load.heavy.index, const Say('重い足で打つな。悪い癖だけが残る。', 'Don\'t hit on heavy legs. Only the bad habits stay.'), way: _ac),
  Word(Who.coach, (s) => true, const Say('名札は、毎朝かわる。', 'The tags change every morning.'), way: _ac),
  Word(Who.trainer, (s) => s.form <= -.8, const Say('食堂の裏、行く？　「第5コート」が待ってるよ。', 'Behind the canteen? Court Five is waiting for you.'), way: _ac, hot: true),
  Word(Who.trainer, (s) => s.champion, const Say('5か国語で言うね。すごい！　×5！', 'I\'ll say it in five languages. Amazing! Times five!'), way: _ac, hot: true),
  Word(Who.trainer, (s) => true, const Say('今日の食堂、いもだって。昨日も、いもだったけど。', 'Potatoes at the canteen today. It was potatoes yesterday, too.'), way: _ac),
  Word(Who.mother, (s) => s.champion, const Say('近所のみんなに、電話しちゃった。時差、忘れてた。', 'I called all the neighbors. I forgot what time it was.'), way: _ac, hot: true),
  Word(Who.mother, (s) => true, const Say('時計、2つ見てるの。そっちは、もう朝ね。', 'I keep an eye on both clocks. It must be morning there.'), way: _ac),
  Word(Who.noa, (s) => s.rivalJust > 0, const Say('……もう1回。照明、まだついてる。', '...Again. The lights are still on.'), way: _ac, hot: true),
  Word(Who.noa, (s) => s.court == 1, const Say('……隣、うるさいぞ。いい音で。', '...You\'re loud over there. It\'s a good sound.'), way: _ac),
  Word(Who.noa, (s) => true, const Say('……ごはんは、行った。おまえは？', '...I went to dinner. Did you?'), way: _ac),
  Word(Who.coach, (s) => true, const Say('足が止まるのは、いつも3ゲーム目。数えたの。', 'Your feet always stop in the third game. I counted.'), way: _hs),
  Word(Who.coach, (s) => true, const Say('テニスの本、7冊目。まだ1回も打ったことないけどね。', 'My seventh tennis book. I have still never hit a ball.'), way: _hs),
  Word(Who.coach, (s) => true, const Say('氷、多めに作っておいた。使わずに済むといいけど。', 'I made extra ice. I hope you won\'t need it.'), way: _hs),
  Word(Who.trainer, (s) => true, const Say('ねえ、帰りにアイス。負けたほうのおごりね。', 'Ice cream after this. Loser pays.'), way: _hs),
  Word(Who.trainer, (s) => true, const Say('手のまめ、つぶれた！　……見る？　見ない？', 'My blister popped! ...Want to see? No?'), way: _hs),
  Word(Who.trainer, (s) => true, const Say('今日の風、東から。サーブ、曲がるよ。', 'The wind is from the east today. It\'ll bend your serve.'), way: _hs),
  Word(Who.mother, (s) => true, const Say('泥だらけの靴下、3人分あったけど？', 'I counted three pairs of muddy socks. Three.'), way: _hs),
  Word(Who.mother, (s) => true, const Say('帰り、暗くなるから。自転車のライトつけてね。', 'It gets dark early. Turn your bike light on.'), way: _hs),
  Word(Who.mother, (s) => true, const Say('おにぎり、多めに入れた。みんなで食べて。', 'I packed extra rice balls. Share them.'), way: _hs),
  Word(Who.coach, (s) => true, const Say('うまい球はいらん。次も入る球を打て。', 'I don\'t need a pretty ball. I need one you can hit again.'), way: _ac),
  Word(Who.coach, (s) => true, const Say('隣のコートを見るな。隣も、おまえを見ている。', 'Don\'t look at the next court. They\'re looking at you.'), way: _ac),
  Word(Who.coach, (s) => true, const Say('時間どおりは、遅刻だ。', 'On time is late.'), way: _ac),
  Word(Who.trainer, (s) => true, const Say('ねえ、寝言で「アウト」って言ってたよ。', 'You said "out" in your sleep last night.'), way: _ac),
  Word(Who.trainer, (s) => true, const Say('洗濯の順番、かわってあげる。貸し1つね。', 'Take my turn at the laundry. You owe me one.'), way: _ac),
  Word(Who.trainer, (s) => true, const Say('今日おぼえた言葉、「もう1本」。役に立つでしょ？', 'Word I learned today: "one more". Useful, right?'), way: _ac),
  Word(Who.mother, (s) => true, const Say('荷物、送ったわ。靴下ばっかりだけど。', 'I sent a parcel. It\'s mostly socks.'), way: _ac),
  Word(Who.mother, (s) => true, const Say('声が元気なら、それでいいの。', 'You sound well. That\'s all I need.'), way: _ac),
  Word(Who.mother, (s) => true, const Say('町のコート、フェンスを塗り直したのよ。青にしたの。', 'They repainted the fence at the town court. It\'s blue now.'), way: _ac),
  Word(Who.noa, (s) => true, const Say('……朝の5時なら、コートは空いてる。', '...The courts are free at five in the morning.'), way: _ac),
  Word(Who.noa, (s) => true, const Say('……いまの、わざとか？　なら、いい。', '...Did you mean to do that? Then it was good.'), way: _ac),
  Word(Who.noa, (s) => true, const Say('……手紙、来てた。机に置いた。', '...You got a letter. It\'s on your desk.'), way: _ac),
];
