import '../l10n.dart';
import 'season.dart';

/// 大切な人になりうる3人。幼なじみ・旅先の通訳・絵描き。
const heartFolk = [Who.aki, Who.claire, Who.frida];

/// 迎えた子。次の主人公に選べる。
class Child {
  const Child(this.since, this.girl, this.name);
  Child.fromJson(List<dynamic> j)
      : since = j[0] as int,
        girl = j[1] as bool,
        name = Say(j[2] as String, j[3] as String);

  /// 迎える年（[Season.year]）。
  final int since;
  final bool girl;
  final Say name;

  List<Object> toJson() => [since, girl, name.ja, name.en];
}

/// 3人の名前。主人公と違う性別になる（アキだけは、どちらでも同じ）。次の人生では、別の人と出会う。
const _names = {
  Who.aki: [(Say('アキ', 'Aki'), Say('アキ', 'Aki')), (Say('ナギ', 'Nagi'), Say('ナギ', 'Nagi')), (Say('ハル', 'Haru'), Say('ハル', 'Haru'))],
  Who.claire: [(Say('クレア', 'Claire'), Say('ユーゴ', 'Hugo')), (Say('エマ', 'Emma'), Say('マルコ', 'Marco')), (Say('ヘレン', 'Helen'), Say('アントン', 'Anton'))],
  Who.frida: [(Say('フリーダ', 'Frida'), Say('ロマン', 'Roman')), (Say('イーダ', 'Ida'), Say('ジャン', 'Jean')), (Say('グレタ', 'Greta'), Say('ヤン', 'Jan'))],
};
Say heartName(Who w, Me me, int generation) {
  final (she, he) = _names[w]![(generation - 1) % 3];
  return me.woman ? he : she;
}

const _wide = 'wide', _mid = 'mid', _close = 'close';
const _hips = 'tHips', _cross = 'tCross', _open = 'tOpen', _pump = 'tPump', _neck = 'tNeck', _chest = 'tChest';
const _focus = 'focus', _joy = 'joy', _warm = 'warm', _worry = 'worry', _surprise = 'surprise', _regret = 'regret';

/// まだ誰も選んでいない、18〜25歳。
bool _young(Season s, int year) => !s.junior && !s.chosen && s.year >= year;

/// 選んだ人と一緒に生きている年。
bool _with(Season s, Who w, int year) => s.love == w && s.year >= year;

/// 選ばなかった人は、友人として残る。誰かと生きているなら、会いに行くのは1人だけ。
bool _friend(Season s, Who w) =>
    s.chosen && s.love != w && s.bondOf(w) >= 1 && s.year >= 10 && (s.love == null || !heartFolk.any((o) => s.told.contains('${o.name}_friend')));

bool _slump(Season s) => s.painCount > 0 || s.comingBack || s.firstLosses > 0 || s.form < -.5;

/// すれ違ったあとは、必ず仲直りの場面が来る。
bool _apart(Season s, Who w) => s.love == w && s.told.contains('${w.name}_apart');

/// 3人との場面。上にあるものほど先。年に1つずつ出る（仲直りだけは、すぐに出る）。`id` は保存に使うので変えない。
final hearts = <Talk>[
  // ---- 仲直り。ほかの話より先 ----
  Talk('aki_again', Who.aki, Place.bakery, (s) => _apart(s, Who.aki), const [
    Line('……いらっしゃい。', '...Welcome.', _neck, _worry, _wide, .4),
    Line('あのね。新しいパン、焼いたんだ。\n名前は、「ごめん」。', 'So. I baked something new.\nIt is called "Sorry".', _open, _worry),
    Line('すっぱいの。涙が入ったから。\n……うそ。レモン。', 'It is sour. There are tears in it.\n...Kidding. Lemon.', _hips, _warm, _close),
  ], const [
    Reply(Say('半分こしよう', 'Let us split it'), 2, [
      Line('うん。……うん！\n今日は、大きいほうあげる。', 'Yes. ...Yes!\nYou get the big half today.', _pump, _joy, _close),
    ], end: Say('けんかの日も、パンは半分こ。\n決まりごとが、もう1つできた。', 'Even after a fight, you split the bread.\nOne more rule for the two of you.')),
    Reply(Say('こっちこそ、ごめん。帰る日は、必ず先に言う', 'I am the one who is sorry. I will always tell you first'), 2, [
      Line('約束だよ。\nそしたら、その日は店を早く閉める。', 'Promise?\nThen I will close early that day.', _chest, _warm, _close),
    ], end: Say('カレンダーの、帰る日に丸が付いた。\n{n}が、毎朝それを見ている。', 'The day you come home is circled on the calendar.\n{n} looks at it every morning.')),
  ]),
  Talk('claire_again', Who.claire, Place.airport, (s) => _apart(s, Who.claire), const [
    Line('お迎えに来ました。\n……業務では、ありません。', 'I came to pick you up.\n...Not for work.', _cross, _focus, _wide),
    Line('「ごめんなさい」を、11の言葉で練習してきました。', 'I have practiced "I am sorry" in eleven languages.', _hips, _worry),
    Line('どれも、足りませんでした。', 'None of them was enough.', _chest, _regret, _close, .3),
  ], const [
    Reply(Say('全部、聞かせて', 'Let me hear them all'), 2, [
      Line('……長くなりますよ。\nでは、夕食を食べながら。', '...It will take a while.\nOver dinner, then.', _open, _joy, _close),
    ], end: Say('11番目の言葉で、2人とも笑ってしまった。\n発音が、ひどかったから。', 'By the eleventh one you were both laughing.\nThe accent was terrible.')),
    Reply(Say('こっちは1つしか知らない。ごめん', 'I only know one. I am sorry'), 2, [
      Line('…………はい。\n今のは、訳さなくても届きました。', '......Yes.\nThat one needed no translation.', _chest, _warm, _close),
    ], end: Say('迎えの札には、「おかえり」とだけ書いてあった。', 'The sign you were met with said only "Welcome home".')),
  ]),
  Talk('frida_again', Who.frida, Place.atelier, (s) => _apart(s, Who.frida), const [
    Line('絵、描けなかった。\nずっと、同じ線を消してた。', 'I could not paint.\nI kept rubbing out the same line.', _neck, _regret, _wide, .3),
    Line('さびしい、って言えばよかった。\n怒るほうが、簡単だった。', 'I should have said I was lonely.\nBeing angry was easier.', _hips, _worry),
    Line('……今、言った。', '...There. I said it.', _chest, _warm, _close),
  ], const [
    Reply(Say('こっちも、さびしかった', 'I was lonely too'), 2, [
      Line('そっか。\n……じゃあ、同じ絵の中にいたんだ。', 'I see.\n...So we were in the same picture all along.', _open, _joy, _close),
    ], end: Say('消した線の跡に、2人の絵ができた。', 'Over the rubbed-out lines, a picture of the two of you.')),
    Reply(Say('次は、怒る前に電話して', 'Next time, call me before you get angry'), 2, [
      Line('夜中の3時でも？\n……うん。かける。絶対かける。', 'Even at three in the morning?\n...I will. I really will.', _pump, _joy, _close),
    ], end: Say('それから、夜中の3時の電話が増えた。\nたいていは、色の話だった。', 'After that the three a.m. calls began.\nMostly they were about colors.')),
  ]),

  // ---- 最後の1年 ----
  Talk('aki_last', Who.aki, Place.bakery, (s) => s.farewell && s.love == Who.aki, const [
    Line('最後の1年って、何を焼けばいいのかな。', 'What do you even bake for a last year?', _hips, _worry, _wide),
    Line('考えたんだけど。\nいつものにする。いちばん、力が出るやつ。', 'I thought about it.\nThe usual. It is what keeps you going.', _open, _warm),
    Line('それで、最後の試合は店を閉める。\n店を開けてから、初めてだよ。', 'And I am closing the shop for your last match.\nA first since we opened.', _chest, _joy, _close),
  ], const [
    Reply(Say('いちばん前の席を、取っておく', 'I will save you a seat in the front row'), 2, [
      Line('うん。声、出すからね。\n……点の数え方、今度こそ覚えてから行く。', 'Good. I am going to shout.\n...And I will learn how the scoring works. This time.', _pump, _joy, _close),
    ], end: Say('店の戸に、もう貼り紙が用意してあった。\n「本日、大事な試合のため」', 'The notice for the door was already written.\n"Closed today for an important match."')),
    Reply(Say('終わったら、店を手伝っていい？', 'When it is over, can I help in the shop?'), 2, [
      Line('朝、3時だよ？\n……いいの？　ほんとに？', 'It starts at three in the morning.\n...Really? You mean it?', _open, _surprise, _close),
    ], end: Say('エプロンが1枚、奥に掛けてあった。\n新しいのに、しわが付いていた。', 'There was a second apron on the hook.\nBrand new, and already creased from being held.')),
  ]),
  Talk('claire_last', Who.claire, Place.airport, (s) => s.farewell && s.love == Who.claire, const [
    Line('来年の旅程を、作りました。\n全部で、19の町です。', 'I have drawn up next year.\nNineteen towns in all.', _cross, _focus, _wide),
    Line('20番目は、空欄にしてあります。', 'I left the twentieth blank.', _hips, _warm),
    Line('試合の無い町へ、\n2人で行ったことが、一度も無いので。', 'We have never once been\nto a town without a match.', _neck, _worry, _close, .3),
  ], const [
    Reply(Say('そこは、2人で決めよう', 'Let us choose that one together'), 2, [
      Line('では、候補を40ほど。\n……冗談です。38です。', 'Then I have forty candidates.\n...I am joking. Thirty-eight.', _open, _joy, _close),
    ], end: Say('旅程のいちばん下に、\n行き先の無い切符が2枚はさんであった。', 'At the bottom of the plan\nwere two tickets with no destination.')),
    Reply(Say('どの町にも、ありがとうと言って回りたい', 'I want to say thank you in every town'), 2, [
      Line('19の言葉で、ですね。\n……その仕事は、誰にも譲りません。', 'In nineteen languages, then.\n...I am not giving that job to anyone else.', _chest, _warm, _close),
    ], end: Say('最初の町の「ありがとう」を、\nその夜のうちに覚えた。', 'You learned the first town\'s "thank you"\nthat same night.')),
  ]),
  Talk('frida_last', Who.frida, Place.atelier, (s) => s.farewell && s.love == Who.frida, const [
    Line('負けた日の絵、数えた。\n……言わないほうがいい？', 'I counted the paintings of your losses.\n...Better not to say?', _hips, _focus, _wide),
    Line('全部並べたら、部屋を2周した。\nどの顔も、次の日を見てた。', 'Side by side, they went twice around the room.\nIn every one, you are looking at the next day.', _open, _warm),
    Line('最後の1枚は、白いまま持っていく。', 'I will bring the last canvas empty.', _chest, _warm, _close),
  ], const [
    Reply(Say('勝った顔も、描いてくれる？', 'Will you paint a winning face too?'), 2, [
      Line('ずっと描いてたよ。\n恥ずかしいから、見せなかっただけ。', 'I always have.\nI was just too shy to show you.', _neck, _joy, _close, .4),
    ], end: Say('棚の奥から、勝った日の絵が出てきた。\n負けた日より、少しだけ多かった。', 'From the back of the shelf came the days you won.\nThere were a few more of them than the losses.')),
    Reply(Say('最後の日は、一緒に写りたい', 'On the last day, I want us both in it'), 2, [
      Line('……鏡、大きいのを買わないと。', '...I will need a bigger mirror.', _chest, _joy, _close),
    ], end: Say('翌週、部屋に大きな鏡が届いた。', 'A large mirror arrived the following week.')),
  ]),

  // ---- 選んだあと ----
  Talk('aki_home', Who.aki, Place.bakery, (s) => _with(s, Who.aki, 8), const [
    Line('おかえり！\n……って、言ってみたかったんだ。ここで。', 'Welcome home!\n...I always wanted to say that. Right here.', _open, _joy, _wide),
    Line('店の2階、窓を直したよ。\n朝になると、パンの匂いで目が覚める。', 'I fixed the window upstairs.\nIn the morning, the smell of bread wakes you.', _hips, _warm, _close),
  ], const [
    Reply(Say('世界でいちばん、いい目覚ましだ', 'The best alarm clock in the world'), 2, [
      Line('3時に鳴るけどね。', 'It goes off at three, mind you.', _pump, _joy, _close),
    ], end: Say('遠征のかばんに、店の鍵が付いた。', 'There is a shop key on your travel bag now.')),
    Reply(Say('ただいま。負けたけど', 'I am home. I lost, though'), 2, [
      Line('知ってる。半分こ、もうしてある。', 'I know. It is already cut in half.', _chest, _warm, _close),
    ], end: Say('皿の上に、パンが半分。\nもう半分は、待ちきれずに食べられていた。', 'Half a loaf on the plate.\nThe other half could not wait.')),
  ]),
  Talk('claire_home', Who.claire, Place.home, (s) => _with(s, Who.claire, 8), const [
    Line('部屋を借りました。\n2人とも、ほとんど帰れない部屋です。', 'I have rented us a place.\nOne that neither of us will ever be in.', _cross, _focus, _wide),
    Line('それでも、鍵は2本あります。\n……1本、どうぞ。', 'Even so, there are two keys.\n...This one is yours.', _open, _warm, _close),
  ], const [
    Reply(Say('最初の「ただいま」は、2人で言おう', 'Let us say the first "I am home" together'), 2, [
      Line('では、返事をする人がいませんね。\n……交代で、言いましょう。', 'Then there is no one to answer.\n...We had better take turns.', _hips, _joy, _close),
    ], end: Say('帰る部屋ができた。\n1年に、27日だけの部屋。', 'You have a home now.\nFor twenty-seven days a year.')),
    Reply(Say('何語で「ただいま」って言う？', 'Which language do we say it in?'), 2, [
      Line('この部屋では、1つだけに決めましょう。\n……あなたの言葉で。', 'In here, let us keep to just one.\n...Yours.', _chest, _warm, _close),
    ], end: Say('{n}の「ただいま」は、少しだけ発音が違う。\n直さないことにした。', '{n} says "I am home" with a slight accent.\nYou decided never to correct it.')),
  ]),
  Talk('frida_home', Who.frida, Place.atelier, (s) => _with(s, Who.frida, 8), const [
    Line('床、半分空けた。\nそっちが、ラケットの場所。', 'I cleared half the floor.\nThat side is for rackets.', _open, _focus, _wide),
    Line('……線からこっちに来たら、絵の具が付くよ。', '...Cross the line and you get paint on you.', _hips, _warm, _close),
  ], const [
    Reply(Say('（線をまたぐ）', '(Step over the line)'), 2, [
      Line('あ。\n……もう、線いらないね。', 'Oh.\n...I suppose we do not need a line.', _chest, _joy, _close),
    ], end: Say('次の大会の客は、\nシャツの青い指の跡に気づいただろうか。', 'You wonder if the crowd at the next event\nnoticed the blue fingerprints on your shirt.')),
    Reply(Say('こっち側にも、何か描いてよ', 'Paint something on my side too'), 2, [
      Line('じゃあ、床に。\n踏んでも、消えないやつ。', 'On the floor, then.\nSomething your feet cannot wear away.', _pump, _joy, _close),
    ], end: Say('床に、小さなコートが描かれた。\nネットの柱は、筆だった。', 'A small court appeared on the floor.\nThe net posts were paintbrushes.')),
  ]),

  // すれ違い。このあと必ず、上の「仲直り」が来る
  Talk('aki_apart', Who.aki, Place.bakery, (s) => _with(s, Who.aki, 9) && s.slot <= 5, const [
    Line('昨日、帰ってくる日だったよね。', 'You were supposed to be home yesterday.', _hips, _worry, _wide),
    Line('隣の人が、テレビで見たって。\n次の町で、練習してたって。', 'A neighbor saw you on TV.\nIn the next town, practicing.', _cross, _worry),
    Line('……パン、2人分焼いてた。\nそれだけ。', '...I had baked for two.\nThat is all.', _neck, _regret, _close, .5),
  ], const [
    Reply(Say('……忘れてた', '...I forgot'), 0, [
      Line('うん。\n忘れられるのって、焦げるより苦いね。', 'Yes.\nBeing forgotten is more bitter than burnt.', _cross, _regret, _close),
    ], end: Say('{n}は店の明かりを消した。\n背中が、小さく見えた。', '{n} turned off the shop light.\nFrom behind, so small.')),
    Reply(Say('試合が近かったんだ', 'There was a match coming up'), 0, [
      Line('試合は、いつも近いよ。\nわかってる。……わかってるけど。', 'There is always a match coming up.\nI know that. ...I do know.', _neck, _worry, _close, .4),
    ], end: Say('その夜は、2階の窓が開かなかった。', 'The window upstairs stayed shut that night.')),
  ]),
  Talk('claire_apart', Who.claire, Place.phone, (s) => _with(s, Who.claire, 9) && s.slot <= 5, const [
    Line('会見の件です。\n「支えてくれる人は」と、聞かれましたね。', 'About the press conference.\nThey asked who supports you.', _cross, _focus, _wide),
    Line('あなたは、「特にいません」と答えました。', 'You said, "No one in particular."', _cross, _worry),
    Line('……私が、訳しました。\n3つの言葉で。', '...I was the one who translated it.\nInto three languages.', _neck, _regret, _close, .4),
  ], const [
    Reply(Say('巻き込みたくなかったんだ', 'I did not want to drag you into it'), 0, [
      Line('そうですか。\n……では、そう言ってください。私に、先に。', 'I see.\n...Then say so. To me. First.', _cross, _regret, _close),
    ], end: Say('電話は、いつもより2秒早く切れた。', 'The call ended two seconds sooner than usual.')),
    Reply(Say('そんなつもりじゃなかった', 'I did not mean it like that'), 0, [
      Line('ええ。意味は、正確に訳しました。\nつもりのほうは、訳せません。', 'No. I translated what you said, exactly.\nI cannot translate what you meant.', _cross, _worry, _close),
    ], end: Say('それから何日か、短い文しか届かなかった。\n句読点は、完璧だった。', 'For days, only short messages came.\nThe punctuation was perfect.')),
  ]),
  Talk('frida_apart', Who.frida, Place.atelier, (s) => _with(s, Who.frida, 9) && s.slot <= 5, const [
    Line('ねえ。最後にちゃんと見たの、いつ？', 'Hey. When did you last really look?', _cross, _focus, _wide),
    Line('絵じゃなくて。\nこっちの顔。', 'Not at the pictures.\nAt me.', _hips, _worry),
    Line('帰ってきても、ずっと次の相手の映像を見てる。', 'Even at home, you watch videos of your next rival.', _cross, _worry, _close),
  ], const [
    Reply(Say('仕事なんだ', 'It is my job'), 0, [
      Line('知ってる。\nだから、怒ってるんじゃなくて……いい。もういい。', 'I know.\nI am not angry, I just... never mind. Forget it.', _neck, _regret, _close, .5),
    ], end: Say('その日の絵は、裏返しに置かれていた。', 'That day\'s painting was turned to face the wall.')),
    Reply(Say('……髪、切った？', '...Did you cut your hair?'), 0, [
      Line('3週間前にね。', 'Three weeks ago.', _cross, _worry, _close),
    ], end: Say('筆を洗う水の音だけが、長く続いた。', 'For a long time, the only sound was water running over brushes.')),
  ]),

  // 子どもを迎えるか。聞かれるのは一度だけ
  Talk('aki_child', Who.aki, Place.bakery, (s) => _with(s, Who.aki, 10), const [
    Line('ねえ。椅子、3つ買っちゃった。', 'So. I bought three chairs.', _hips, _warm, _wide),
    Line('2つでいいって、わかってるんだけど。\n……3つ並べたら、なんか、よくて。', 'I know we only need two.\n...But three of them in a row looked right.', _neck, _worry),
    Line('いつか、もう1人いたらって。\nどう思う？', 'I keep thinking, what if there were one more of us?\nWhat do you think?', _chest, _warm, _close),
  ], const [
    Reply(Say('3つ目、埋めよう', 'Let us fill the third one'), 2, [
      Line('…………ほんと？\nどうしよう。小さいパン、練習しなきゃ！', '......Really?\nOh no. I have to practice tiny loaves!', _pump, _joy, _close),
    ], act: Act.child, end: Say('来年、家族が1人増える。', 'Next year there will be one more in the family.')),
    Reply(Say('2人で、いたい', 'I want it to be the two of us'), 2, [
      Line('そっか。……うん。\nじゃあ、3つ目はかばん置き場だ。', 'I see. ...All right.\nThen the third is for your bag.', _open, _warm, _close),
    ], end: Say('3つ目の椅子に、遠征のかばんを置いた。\nちょうどいい高さだった。', 'You put your travel bag on the third chair.\nIt was just the right height.')),
  ]),
  Talk('claire_child', Who.claire, Place.home, (s) => _with(s, Who.claire, 10), const [
    Line('相談があります。\n議題は、1つだけです。', 'I have something to discuss.\nThere is only one item.', _cross, _focus, _wide),
    Line('最近、覚えたくなった言葉があって。\n……子守歌です。', 'There is something I have wanted to learn.\n...Lullabies.', _neck, _surprise, _mid, .4),
    Line('使う相手がいたら、と。\nあなたは、どう思いますか。', 'I wondered what it would be like to have someone to sing to.\nWhat do you think?', _chest, _worry, _close),
  ], const [
    Reply(Say('一緒に覚えたい', 'I want to learn them with you'), 2, [
      Line('…………。\n……すみません。言葉が、1つも出てきません。', '......\n...Forgive me. I cannot find a single word.', _chest, _joy, _close),
    ], act: Act.child, end: Say('来年、家族が1人増える。', 'Next year there will be one more in the family.')),
    Reply(Say('2人の旅を、続けたい', 'I want us to keep traveling, just us'), 2, [
      Line('わかりました。\n……では、子守歌はあなたに歌います。よく眠れるように。', 'Understood.\n...Then I will sing them to you. So you sleep before matches.', _open, _joy, _close),
    ], end: Say('大きな試合の前の夜、\n知らない言葉の子守歌を聞くようになった。', 'On nights before big matches\nyou fall asleep to lullabies in words you do not know.')),
  ]),
  Talk('frida_child', Who.frida, Place.atelier, (s) => _with(s, Who.frida, 10), const [
    Line('見て。壁の下のほう、空けてある。', 'Look. I left the bottom of the wall empty.', _open, _focus, _wide),
    Line('ひざより下は、描かないようにしてた。\nなんでかなって、自分で考えた。', 'I never paint below the knee.\nI asked myself why.', _hips, _worry),
    Line('……誰かが、落書きするかもって。\n思ってたみたい。', '...It seems I was saving it.\nFor someone small to scribble on.', _chest, _warm, _close),
  ], const [
    Reply(Say('クレヨン、買いに行こう', 'Let us go and buy crayons'), 2, [
      Line('うん。24色のやつ。\n……ううん、48色。', 'Yes. The box of twenty-four.\n...No. Forty-eight.', _pump, _joy, _close),
    ], act: Act.child, end: Say('来年、家族が1人増える。', 'Next year there will be one more in the family.')),
    Reply(Say('2人で、落書きしよう', 'Let us scribble on it, the two of us'), 2, [
      Line('……それ、いいね。\n子どもより、うるさくなりそう。', '...I like that.\nWe would be noisier than any child.', _open, _joy, _close),
    ], end: Say('壁の下のほうに、\nへたなラケットの絵が1つ増えた。', 'Low on the wall\nthere is now one badly drawn racket.')),
  ]),

  // 子どもがいる家
  Talk('aki_kid', Who.aki, Place.bakery, (s) => _with(s, Who.aki, 12) && s.kidAge >= 3, const [
    Line('聞いて。{kid}がね、\nテレビのあなたに、パンをあげようとしたの。', 'Listen. {kid} tried to\nfeed bread to you on TV.', _open, _joy, _wide),
    Line('画面、ジャムだらけ。', 'There is jam all over the screen.', _hips, _joy),
    Line('「負けてるから、半分こ」だって。\n……誰も、教えてないのに。', '"Losing, so we share," {kid} said.\n...Nobody taught it.', _chest, _warm, _close),
  ], const [
    Reply(Say('それで、最後に勝てたのか', 'So that is why I won in the end'), 2, [
      Line('そうだよ。\nお礼、ちゃんと言ってあげて。', 'That is right.\nGo and say thank you.', _pump, _joy, _close),
    ], end: Say('テレビの前に、小さな椅子が1つ。\n背もたれに、ジャムの指の跡。', 'One small chair in front of the TV.\nJam fingerprints on the back.')),
    Reply(Say('画面は、拭かないでおこう', 'Let us not wipe the screen'), 2, [
      Line('えー。\n……うん。もうちょっとだけね。', 'What?\n...All right. Just a little longer.', _chest, _warm, _close),
    ], end: Say('しばらくのあいだ、\nどの試合もジャム越しに映った。', 'For a while,\nevery match was shown through jam.')),
  ]),
  Talk('claire_kid', Who.claire, Place.airport, (s) => _with(s, Who.claire, 12) && s.kidAge >= 3, const [
    Line('ご報告があります。\n{kid}が、初めて冗談を言いました。', 'I have something to report.\n{kid} told a first joke.', _cross, _focus, _wide),
    Line('「今日の相手は、ぼうしより弱い」と。\n真顔で。', '"Today\'s opponent is weaker than a hat."\nWith a straight face.', _hips, _surprise),
    Line('……どなたに似たのでしょう。', '...I wonder who that comes from.', _neck, _joy, _close, .3),
  ], const [
    Reply(Say('間違いなく、きみだ', 'You. No question'), 2, [
      Line('心外です。\n……とても、うれしいです。', 'I am offended.\n...And very happy.', _chest, _joy, _close),
    ], end: Say('到着口に、大きい札と小さい札が並ぶ。\n小さいほうは、字がさかさま。', 'Two signs wait at arrivals, one big and one small.\nThe small one is upside down.')),
    Reply(Say('その冗談、会見で使っていい？', 'Can I use that at the press conference?'), 2, [
      Line('では、訳しておきます。\n著作者の名前も、添えて。', 'I will translate it.\nWith full credit to the author.', _open, _joy, _close),
    ], end: Say('翌日の新聞に、\n小さな冗談が3つの言葉で載った。', 'The next day a small joke\nran in the papers in three languages.')),
  ]),
  Talk('frida_kid', Who.frida, Place.atelier, (s) => _with(s, Who.frida, 12) && s.kidAge >= 3, const [
    Line('壁の下、もう空いてない。\n{kid}が、全部描いた。', 'The bottom of the wall is full.\n{kid} drew on all of it.', _open, _joy, _wide),
    Line('これ、あなただって。\n手が、足より長い。', 'This one is you.\nThe arms are longer than the legs.', _hips, _joy),
    Line('……負けた絵が、1枚も無いの。\n気づいてた？', '...There is not one losing picture.\nDid you notice?', _chest, _warm, _close),
  ], const [
    Reply(Say('全部、勝ってることになってる', 'I win in every single one'), 2, [
      Line('うん。\nこの壁では、ずっと1位だよ。', 'Yes.\nOn this wall, you are always number one.', _chest, _joy, _close),
    ], end: Say('壁の写真を1枚、ラケットのかばんに入れた。', 'A photo of that wall went into your racket bag.')),
    Reply(Say('手の長さは、合ってる', 'The arms are about right'), 2, [
      Line('ふふ。\nあなたの目には、そう見えるんだ。', 'Ha.\nSo that is how you see yourself.', _pump, _joy, _close),
    ], end: Say('絵の中の手は、\nどんな球にも届きそうだった。', 'The arms in the drawing\nlooked long enough to reach any ball.')),
  ]),

  // 2人で生きる家
  Talk('aki_two', Who.aki, Place.bakery, (s) => _with(s, Who.aki, 12) && s.kid == null, const [
    Line('ねえ。今朝、お客さんに聞かれたの。\n「あの選手は、家ではどんな人？」って。', 'A customer asked me this morning.\n"What is that player like at home?"', _hips, _joy, _wide),
    Line('パンの耳から食べる人、って言っといた。', 'I said, someone who eats the crust first.', _pump, _joy, _close),
  ], const [
    Reply(Say('それ、秘密だったのに', 'That was a secret'), 1, [
      Line('もう町じゅう知ってるよ。\n耳だけ、よく売れるの。', 'The whole town knows by now.\nCrusts are selling very well.', _open, _joy, _close),
    ], end: Say('店に、新しい品が並んだ。\n「チャンピオンの耳」', 'A new item appeared in the shop.\n"The Champion\'s Crust."')),
    Reply(Say('ほかに、言うことなかった？', 'Nothing else came to mind?'), 2, [
      Line('あるよ。\n……でも、それは誰にも教えない。', 'Plenty.\n...But those I keep to myself.', _chest, _warm, _close),
    ], end: Say('{n}は笑って、奥へ引っこんだ。\n耳まで、赤かった。', '{n} laughed and slipped into the back.\nEven the ears were red.')),
  ]),
  Talk('claire_two', Who.claire, Place.airport, (s) => _with(s, Who.claire, 12) && s.kid == null, const [
    Line('数えてみました。\n2人で乗った飛行機は、214回です。', 'I counted.\nWe have taken 214 flights together.', _cross, _focus, _wide),
    Line('隣の席で、あなたが先に眠ったのは、\n213回。', 'You fell asleep first\non 213 of them.', _hips, _warm, _close),
  ], const [
    Reply(Say('残りの1回は？', 'And the other one?'), 2, [
      Line('私が、眠ったふりをしました。\n……肩を、借りたかったので。', 'I pretended to be asleep.\n...I wanted to borrow your shoulder.', _neck, _joy, _close, .4),
    ], end: Say('215回目。先に眠ったふりをしたのは、\nあなたのほうだった。', 'On flight 215,\nyou were the one pretending.')),
    Reply(Say('215回目は、起きてるよ', 'I will stay awake for number 215'), 1, [
      Line('では、賭けましょう。\n……冗談です。勝負に、なりません。', 'Shall I hold you to that?\n...I am joking. It would not be fair.', _open, _joy, _close),
    ], end: Say('離陸から、4分で眠ったらしい。', 'You lasted four minutes after takeoff, you were told.')),
  ]),
  Talk('frida_two', Who.frida, Place.atelier, (s) => _with(s, Who.frida, 12) && s.kid == null, const [
    Line('個展、やることになった。\n……題名、決まらない。', 'I am having a show.\n...I cannot find a title.', _neck, _worry, _wide),
    Line('絵は、ぜんぶ同じ人。\n売るやつは、1枚もない。', 'Every painting is the same person.\nNone of them are for sale.', _hips, _warm, _close),
  ], const [
    Reply(Say('「負けた日」は、どう？', 'How about "The Days You Lost"?'), 2, [
      Line('……いいの？\nあなたの負けを、みんなが見るよ。', '...Are you sure?\nEveryone will see you losing.', _open, _surprise, _close),
    ], end: Say('会場でいちばん長く立ち止まっていたのは、\n負けたことのある人たちだった。', 'The ones who stood there longest\nwere people who had lost something too.')),
    Reply(Say('売らないなら、個展の意味ないよ', 'What is the point of a show if nothing sells?'), 1, [
      Line('ある。\n自慢できる。', 'There is one.\nI get to show off.', _pump, _joy, _close),
    ], end: Say('題名は「自慢」になった。', 'It was titled "Showing Off".')),
  ]),

  // ---- 友人として ----
  Talk('aki_friend', Who.aki, Place.bakery, (s) => _friend(s, Who.aki), const [
    Line('いらっしゃい。\n……有名人が、普通に入ってこないでよ。', 'Welcome.\n...Famous people should not just walk in.', _open, _joy, _wide),
    Line('店、うまくいってるよ。\n負けた日のパン、あるけど。いる？', 'The shop is doing well.\nI still make the bread for days you lose. Want one?', _hips, _warm, _close),
  ], const [
    Reply(Say('勝った日でも、いい？', 'Even on a day I won?'), 1, [
      Line('しょうがないなあ。\n12歳からの、お客さんだからね。', 'Oh, all right.\nYou have been a customer since you were twelve.', _pump, _joy, _close),
    ], end: Say('変わらない味が、町に1つある。', 'There is one taste in this town that never changes.')),
    Reply(Say('半分こしよう', 'Split it with me'), 1, [
      Line('……うん。\nじゃあ、おなかすいたほうが、大きいほう。', '...Sure.\nWhoever is hungrier gets the big half.', _hips, _warm, _close),
    ], end: Say('いちばん古い友だちと、\n店の前で立ったまま食べた。', 'You ate it standing outside the shop\nwith your oldest friend.')),
  ]),
  Talk('claire_friend', Who.claire, Place.airport, (s) => _friend(s, Who.claire), const [
    Line('お久しぶりです。\n今日は、相手の選手の通訳です。', 'It has been a while.\nToday I am interpreting for your opponent.', _cross, _focus, _wide),
    Line('ですから、何も教えられません。\n……よく眠れていないそうです。冗談です。', 'So I can tell you nothing.\n...They are not sleeping well. I am joking.', _hips, _joy, _close),
  ], const [
    Reply(Say('どこまでが冗談？', 'Which part was the joke?'), 1, [
      Line('昔から、それを当てられたのは\nあなただけでしたよ。', 'You were always the only one\nwho could tell.', _open, _warm, _close),
    ], end: Say('どの町にも、顔を知っている人がいる。\nそれだけで、少し軽くなる。', 'In every town, one face you know.\nThat alone makes it lighter.')),
    Reply(Say('会えてよかった', 'I am glad I ran into you'), 1, [
      Line('…………はい。\n今のは、訳さず持って帰ります。', '......Yes.\nThat one I will take home untranslated.', _chest, _warm, _close),
    ], end: Say('別れぎわ、知らない言葉を1つ教わった。\n「またね」という意味らしい。', 'You were taught one new word as you parted.\nIt means "see you", apparently.')),
  ]),
  Talk('frida_friend', Who.frida, Place.atelier, (s) => _friend(s, Who.frida), const [
    Line('来たんだ。\n座って。……今日は、動いてもいいよ。', 'You came.\nSit. ...You can move today.', _open, _warm, _wide),
    Line('前より、いい顔してる。\n描くの、難しくなった。', 'You have a better face than before.\nIt is harder to paint.', _hips, _focus, _close),
  ], const [
    Reply(Say('それ、ほめてる？', 'Is that a compliment?'), 1, [
      Line('半分ね。\nもう半分は、文句。', 'Half of it.\nThe other half is a complaint.', _pump, _joy, _close),
    ], end: Say('帰りに、小さな絵をもらった。\n笑っている顔の、初めての1枚だった。', 'You were given a small painting to take home.\nThe first one in which you are smiling.')),
    Reply(Say('ここに来ると、息ができる', 'I can breathe in here'), 1, [
      Line('窓、開けてるからね。\n……うそ。いつでも来て。', 'That is because the window is open.\n...No. Come any time.', _chest, _warm, _close),
    ], end: Say('友だちの部屋は、\n今日も絵の具の匂いがした。', 'Your friend\'s room\nsmelled of paint, as always.')),
  ]),

  // ---- 12〜17歳のアキ ----
  Talk('aki_meet', Who.aki, Place.bakery, (s) => true, const [
    Line('いらっしゃい！　……あ、そのかばん。\n古いコートの子だ！', 'Welcome! ...Oh, that bag.\nYou are the kid from the old court!', _open, _joy, _wide),
    Line('夕方になると、店まで聞こえるんだ。\nぽーん、って音。', 'I can hear it from the shop every evening.\nThat "pop" sound.', _hips, _warm),
    Line('今日は聞こえなかった。\n……もしかして、負けた？', 'I did not hear it today.\n...Did you lose?', _neck, _worry, _close),
  ], const [
    Reply(Say('うん。ぼろ負け', 'Yes. Badly'), 2, [
      Line('そっか。じゃあ、これ。\nちょっと焦げたけど、中はおいしいよ。', 'I see. Here, then.\nIt is a little burnt, but the inside is good.', _open, _warm),
      Line('負けた日は、半分こ。\n今、決めた！', 'On days you lose, we split it.\nI just decided!', _pump, _joy, _close),
    ], end: Say('負けた日は、パンを半分こ。\n{n}との決まりごとが、1つできた。', 'On days you lose, you split the bread.\nYour first rule with {n}.')),
    Reply(Say('負けてない。休んだだけ', 'I did not lose. I took the day off'), 1, [
      Line('ふうん。\n……休んだ人は、そんなに目が赤くないよ。', 'Hmm.\n...People who rest do not have eyes that red.', _hips, _worry, _close),
      Line('言いたくなったら、言って。\n7時まで、ここにいるから。', 'Tell me when you feel like it.\nI am here until seven.', _chest, _warm),
    ], end: Say('{n}は気づいていた。\n気づいて、聞かないでいてくれた。', '{n} had noticed.\nNoticed, and did not ask.')),
    Reply(Say('ラケット、持ってみる？', 'Want to hold the racket?'), 2, [
      Line('えっ、いいの！？\n……重っ！　みんな、これ振ってるの？', 'Can I!?\n...It is heavy! You all swing this?', _pump, _surprise),
      Line('ねえ、0の次が15って、ほんと？\nなんで？', 'Is it true that after 0 comes 15?\nWhy?', _hips, _joy, _close),
    ], end: Say('{n}が、初めてラケットを握った。\n決まりは、ひとつも覚えなかった。', '{n} held a racket for the first time\nand did not learn a single rule.')),
  ], junior: true),
  Talk('aki_dough', Who.aki, Place.bakery, (s) => s.year >= -4 && s.told.contains('aki_meet'), const [
    Line('見て見て。\nこれ、ぜんぶ自分で焼いたの！', 'Look, look.\nI baked this all by myself!', _pump, _joy, _wide),
    Line('ラケットの形。\n……の、つもり。', 'It is a racket.\n...Supposed to be.', _open, _worry),
    Line('ねえ、いつか試合、見に行っていい？\n「ラブ」って、何回言ったら勝ち？', 'Can I come and see a match one day?\nHow many times do you say "love" to win?', _hips, _joy, _close),
  ], const [
    Reply(Say('ラブは0点のことだよ', 'Love means zero'), 1, [
      Line('ええっ、0なの！？\n……テニスの人って、変わってるね。', 'What, zero!?\n...Tennis people are strange.', _open, _surprise, _close),
    ], end: Say('{n}は、それからも\n何度でも同じことを聞いた。', 'After that,\n{n} asked the same thing again and again.')),
    Reply(Say('来て。いちばん前の席で', 'Come. Sit in the front row'), 2, [
      Line('行く！　絶対行く！\nパン、投げていい？', 'I will! I really will!\nCan I throw bread?', _pump, _joy, _close),
    ], end: Say('ラケットの形のパンは、\n持つところから折れた。おいしかった。', 'The racket bread\nsnapped at the handle. It tasted good.')),
  ], junior: true),
  Talk('aki_dawn', Who.aki, Place.bakery, (s) => s.year >= -2 && s.told.contains('aki_meet'), const [
    Line('おはよう。\n朝練の人と、パン屋だけだね。この時間。', 'Good morning.\nOnly you and the bakers are up at this hour.', _hips, _warm, _wide),
    Line('毎朝、先に起きてるつもりなのに。\nもう、球の音がしてる。', 'I always think I am up first.\nThen I hear the ball.', _open, _joy),
    Line('……いつか、自分の店を持ちたいんだ。\n初めて言った。', '...I want my own shop one day.\nI never told anyone.', _chest, _worry, _close),
  ], const [
    Reply(Say('最初の客になる', 'I will be your first customer'), 2, [
      Line('言ったね。\n開店の日は、朝6時だよ。遅刻なし！', 'You said it.\nOpening day, six in the morning. No being late!', _pump, _joy, _close),
    ], end: Say('朝の町で、起きているのは2人だけだった。', 'In the early town, only the two of you were awake.')),
    Reply(Say('こっちも、言ってないことがある。プロになりたい', 'I have one too. I want to turn pro'), 2, [
      Line('……うん。知ってた。\n音が、そう言ってた。', '...Yes. I knew.\nI could hear it in the sound.', _chest, _warm, _close),
    ], end: Say('言えなかったことを、1つずつ交換した。', 'You traded one unsaid thing each.')),
  ], junior: true, way: Way.school),
  Talk('aki_parcel', Who.aki, Place.phone, (s) => s.slot >= 1 && s.told.contains('aki_meet'), const [
    Line('もしもし！　パン、届いた？\n……え、石？', 'Hello! Did the bread arrive?\n...What do you mean, a rock?', _open, _surprise, _wide),
    Line('そっか。6日もかかるもんね。\n次は、固くてもいいやつにする。', 'Right. It does take six days.\nNext time I will send one that is meant to be hard.', _hips, _worry),
    Line('ねえ。こっちは夕方だよ。\n……音がしないと、変な感じ。', 'It is evening here.\n...It feels odd without the sound.', _neck, _worry, _close, .3),
  ], const [
    Reply(Say('電話、窓に向けて。町の音が聞きたい', 'Hold the phone to the window. I want to hear the town'), 2, [
      Line('待って。……聞こえる？\n犬と、自転車と、店のベル。', 'Hang on. ...Can you hear?\nA dog, a bicycle, the shop bell.', _open, _warm, _close),
    ], end: Say('受話器の向こうで、\n古い町が、小さく鳴っていた。', 'At the other end of the line,\nthe old town rang quietly.')),
    Reply(Say('石のパン、全部食べたよ', 'I ate the whole rock'), 2, [
      Line('うそ！　歯、平気！？\n……ありがと。', 'No! Are your teeth all right!?\n...Thank you.', _pump, _joy, _close),
    ], end: Say('次の荷物には、\n「水につけて食べること」と書いてあった。', 'The next parcel came with a note.\n"Soak before eating."')),
  ], junior: true, way: Way.academy),

  // ---- 18〜24歳 ----
  Talk('claire_meet', Who.claire, Place.airport, (s) => !s.junior && s.year <= 3, const [
    Line('ようこそ。大会の通訳です。\nお荷物は、こちらに届いていません。', 'Welcome. I am the tournament interpreter.\nYour luggage has not arrived.', _cross, _focus, _wide),
    Line('ラケットは、別の国にあります。\n……とても、良い所だそうです。', 'Your rackets are in another country.\n...A lovely one, I am told.', _hips, _focus),
    Line('冗談です。ラケットは、ここに。\n荷物の件だけは、本当です。', 'That was a joke. Your rackets are here.\nOnly the part about the luggage is true.', _open, _warm, _close),
  ], const [
    Reply(Say('……今の、冗談だったんですか', '...That was a joke?'), 2, [
      Line('はい。よく言われます。\n顔が、付いてきていないと。', 'Yes. I am often told\nthat my face does not keep up.', _cross, _surprise, _close),
      Line('明日の朝、また来ます。\n荷物が見つかっても、見つからなくても。', 'I will be back in the morning.\nWhether we find it or not.', _hips, _warm),
    ], end: Say('知らない町で、最初に名前を呼んだのは、\n冗談が下手な通訳だった。', 'The first to say your name in a strange town\nwas an interpreter who was bad at jokes.')),
    Reply(Say('着替えが無い。明日、試合なのに', 'I have no clothes. And I play tomorrow'), 1, [
      Line('では、店が閉まる前に走りましょう。\n8分あります。', 'Then we run before the shops close.\nWe have eight minutes.', _pump, _focus),
      Line('……私も、走る靴ではないのですが。', '...These are not shoes for running, I admit.', _neck, _joy, _close),
    ], end: Say('革靴の足音が、\n夜の町を先に走っていった。', 'A pair of leather shoes\nran ahead of you through the evening streets.')),
    Reply(Say('良い所なら、ラケットもうれしいだろうね', 'Lovely? Then my rackets must be happy'), 2, [
      Line('…………。\n初めて、冗談を返されました。', '......\nNo one has ever joked back before.', _hips, _surprise, _close),
      Line('失礼しました。\n少し、記録しておきます。', 'Excuse me.\nI would like to write that down.', _chest, _warm),
    ], end: Say('{n}の手帳に、\nあなたの冗談が1つ書き込まれた。', 'One of your jokes\nwas written into {n}\'s notebook.')),
  ]),
  Talk('aki_tv', Who.aki, Place.bakery, (s) => _young(s, 1) && s.told.contains('aki_meet'), const [
    Line('あ、帰ってきた！　待ってて。\n今、お客さんに「知り合いです」って言う！', 'You are back! Wait there.\nI am going to tell the customers I know you!', _pump, _joy, _wide),
    Line('試合、店のテレビで見てるよ。\nみんなで、15の次は何かって揉めてる。', 'We watch your matches on the shop TV.\nWe all argue about what comes after 15.', _open, _joy),
    Line('……遠いね。画面の中って。', '...You look so far away in there.', _neck, _worry, _close, .3),
  ], const [
    Reply(Say('だから、帰ってきた', 'That is why I came back'), 2, [
      Line('……うん。\n今日は、遠くないや。', '...Yes.\nYou are not far today.', _chest, _warm, _close),
    ], end: Say('店の奥の、いつもの席。\nまだ、あなたの高さのままだった。', 'Your usual seat at the back.\nStill set to your height.')),
    Reply(Say('30だよ、15の次は', 'It is 30. After 15'), 1, [
      Line('30！　よし、覚えた。\n……で、その次は45だよね？', '30! Got it.\n...And then 45, right?', _pump, _joy, _close),
    ], end: Say('40だと教えたら、\n店じゅうが「なんで」と言った。', 'When you said 40,\nthe whole shop said "Why?"')),
  ]),
  Talk('frida_meet', Who.frida, Place.court, (s) => _young(s, 2) && s.year <= 5 && (_slump(s) || s.year >= 3 || s.slot >= 4), const [
    Line('動かないで。\n……もうちょっとで、描ける。', 'Do not move.\n...I am almost done.', _hips, _focus, _wide),
    Line('ひどい顔だね。\n今日ここで見た中で、いちばんいい。', 'What a terrible face.\nThe best one I have seen here all day.', _open, _warm),
    Line('勝った人の顔は、みんな同じ。\n負けた人は、ひとりずつ違う。', 'Winners all look the same.\nLosers are each their own.', _hips, _focus, _close),
  ], const [
    Reply(Say('……見せて', '...Let me see'), 2, [
      Line('いいよ。はい。', 'Sure. Here.', _open, _warm),
      Line('ね。負けてるのに、目だけ怒ってる。\nこの人、まだやめないよ。', 'See? Beaten, but the eyes are furious.\nThis person is not quitting.', _chest, _joy, _close),
    ], end: Say('紙の中の自分は、\n思っていたより、負けていなかった。', 'The you on that paper\nwas not as beaten as you had thought.')),
    Reply(Say('勝手に描かないで', 'Do not draw me without asking'), 0, [
      Line('そうだね。ごめん。\n……破る？　あげるから、自分で決めて。', 'You are right. Sorry.\n...Tear it up? It is yours. You decide.', _open, _worry, _close),
    ], end: Say('破るつもりで持って帰って、\n破れなかった。', 'You took it home to tear up\nand could not do it.')),
    Reply(Say('最近、ずっとこんな顔だよ', 'This is how I look these days'), 2, [
      Line('じゃあ、また描かせて。\n変わっていくところが、見たい。', 'Then let me paint you again.\nI want to see it change.', _chest, _warm, _close),
      Line('この坂の上に、部屋があるから。\n散らかってるけど。', 'My room is at the top of this hill.\nIt is a mess, though.', _hips, _joy),
    ], end: Say('つらい日に行く場所が、1つできた。', 'Now there is one place to go on bad days.')),
  ]),
  Talk('claire_ghost', Who.claire, Place.airport, (s) => _young(s, 3) && s.told.contains('claire_meet'), const [
    Line('昨日の会見の件で、お詫びがあります。', 'I owe you an apology about yesterday\'s press conference.', _cross, _focus, _wide),
    Line('あなたは「疲れた」と言いました。\n私は、「この町が好きです」と訳しました。', 'You said, "I am tired."\nI translated it as "I love this town."', _hips, _worry),
    Line('今朝、花が14束届きました。', 'Fourteen bouquets came this morning.', _open, _surprise, _close),
  ], const [
    Reply(Say('（笑いが止まらない）', '(You cannot stop laughing)'), 2, [
      Line('……笑い事では。\n…………ふふ。', '...It is no laughing matter.\n......Ha.', _neck, _joy, _close, .4),
    ], end: Say('{n}が笑うのを、初めて見た。\nすぐに、真顔に戻った。', 'It was the first time you saw {n} laugh.\nThe straight face came back at once.')),
    Reply(Say('じゃあ、好きになって帰るよ', 'Then I will learn to love it before I go'), 2, [
      Line('では、ご案内します。\n……業務時間は、終わっていますが。', 'Then allow me to show you around.\n...I am off duty, as it happens.', _chest, _warm, _close),
    ], end: Say('花を1束ずつ、\n町の人に配って歩いた。', 'The two of you walked through town\ngiving the bouquets away one by one.')),
  ]),
  Talk('frida_sell', Who.frida, Place.atelier, (s) => _young(s, 3) && s.told.contains('frida_meet'), const [
    Line('座って。\nその椅子の、右のほう。左は折れる。', 'Sit down.\nOn the right side of that chair. The left breaks.', _open, _focus, _wide),
    Line('あなたの絵、売ってくれって人が来た。\n家賃、3か月分。', 'Someone wanted to buy your picture.\nThree months\' rent.', _hips, _focus),
    Line('断った。\n……なんで断ったんだろうって、考えてる。', 'I said no.\n...I have been wondering why.', _neck, _worry, _close, .3),
  ], const [
    Reply(Say('売ればよかったのに', 'You should have sold it'), 0, [
      Line('うん。そうだよね。\n……でも、あの顔は、渡したくなかった。', 'Yes. I know.\n...But I did not want to hand that face over.', _chest, _warm, _close),
    ], end: Say('売らなかった絵は、\n窓のそばに掛けてあった。', 'The picture that was not sold\nhung beside the window.')),
    Reply(Say('ありがとう', 'Thank you'), 2, [
      Line('……お礼、言うところ？\n変な人だね。……もう1枚、描く。', '...Is that something to thank me for?\nYou are strange. ...I am doing another.', _hips, _joy, _close),
    ], end: Say('その日は、日が暮れるまで座っていた。\n右のほうに。', 'You sat there until the light was gone.\nOn the right side.')),
  ]),
  Talk('aki_sign', Who.aki, Place.bakery, (s) => _young(s, 4) && s.told.contains('aki_tv'), const [
    Line('借りちゃった。\nこの店、ぜんぶ！　今月から、店主！', 'I signed for it.\nThe whole shop! As of this month, it is mine!', _pump, _joy, _wide),
    Line('最初の日ね、パンが8個余ったの。\n泣きながら食べた。', 'On the first day I had eight loaves left.\nI cried and ate them.', _neck, _regret),
    Line('それで思った。\nあなた、これを毎週やってるんだなって。', 'And I thought,\nso this is what you go through every week.', _chest, _warm, _close),
  ], const [
    Reply(Say('次の日、何個焼いた？', 'How many did you bake the next day?'), 2, [
      Line('……同じ数。\n意地でも、同じ数！', '...The same number.\nOut of pure stubbornness!', _pump, _joy, _close),
    ], end: Say('次の日も同じ数を焼ける人が、\nこの町にもう1人いた。', 'There was one more person in this town\nwho could bake the same number again.')),
    Reply(Say('言ってくれたら、8個とも食べたのに', 'I would have eaten all eight'), 2, [
      Line('言えないよ。遠征中だったもん。\n……今度は、取っとく。', 'I could not tell you. You were away.\n...Next time I will save them.', _hips, _warm, _close),
    ], end: Say('新しい看板の下で、\n8個目のパンの話を何度も聞いた。', 'Under the new sign you heard\nthe story of the eighth loaf many times.')),
  ]),
  Talk('claire_words', Who.claire, Place.phone, (s) => _young(s, 5) && s.told.contains('claire_ghost'), const [
    Line('夜分にすみません。\n1つ、確認したい言葉があります。', 'Forgive me for calling so late.\nThere is a word I need to check.', _cross, _focus, _wide),
    Line('私には、生まれた町がありません。\n親の仕事で、12回引っ越しました。', 'I have no home town.\nWe moved twelve times for my parents\' work.', _hips, _focus),
    Line('「なつかしい」とは、\nどういう時に使いますか。', 'When exactly\ndo you say that you miss a place?', _neck, _worry, _close, .3),
  ], const [
    Reply(Say('帰りたい場所を、思い出した時', 'When you remember somewhere you want to go back to'), 2, [
      Line('……なるほど。\nでは、最初の空港が、それです。', '...I see.\nThen for me it is that first airport.', _chest, _warm, _close),
    ], end: Say('荷物が届かなかった、あの空港。\n{n}も、覚えていた。', 'The airport where your luggage never came.\n{n} remembered it too.')),
    Reply(Say('今度、うちの町へ来る？', 'Do you want to come and see my town?'), 2, [
      Line('業務では、ありませんよね。\n……確認しただけです。行きます。', 'Not for work, I take it.\n...I was only checking. I will come.', _open, _joy, _close),
    ], end: Say('{n}は、古いコートの写真を1枚だけ撮った。\n「記録用です」と言って。', '{n} took one photo of the old court.\n"For my records," I was told.')),
  ]),
  Talk('frida_night', Who.frida, Place.atelier, (s) => _young(s, 5) && s.told.contains('frida_sell'), const [
    Line('ずっと、描けないの。\n勝ってる時の、あなたが。', 'There is something I can never paint.\nYou, when you win.', _neck, _worry, _wide),
    Line('テレビで見ると、知らない人みたい。\n負けると、ここに来るのにね。', 'On TV you look like a stranger.\nAnd when you lose, you come here.', _hips, _worry),
    Line('……負けてほしいわけじゃ、ないよ。', '...I do not want you to lose. You know that.', _chest, _regret, _close, .3),
  ], const [
    Reply(Say('次は、勝った日に来る', 'Next time I will come on a day I win'), 2, [
      Line('……うん。\n待ってる。鍵、開けとく。', '...Yes.\nI will be waiting. The door will be open.', _chest, _joy, _close),
    ], end: Say('次に勝った日、坂をいちばん速く上った。', 'The next time you won,\nyou climbed that hill faster than ever.')),
    Reply(Say('知らない人じゃないよ', 'I am not a stranger'), 2, [
      Line('じゃあ、証明して。\nそこ座って。……笑って。へたでいいから。', 'Then prove it.\nSit there. ...Smile. A bad one will do.', _pump, _joy, _close),
    ], end: Say('できた絵は、少しも似ていなかった。\n{n}は、それをいちばん上に掛けた。', 'The picture looked nothing like you.\n{n} hung it above all the others.')),
  ]),
];

/// 25歳の冬に、会いに行く人。選ぶ画面の肩書き・行き先・思い出と、行った先の場面。
class Visit {
  const Visit(this.tag, this.go, this.memo, this.talk);
  final Say tag, go, memo;
  final Talk talk;
}

const _homeEnd = Say('帰る場所が、できた。', 'Now you have a place to come home to.');
const _roadEnd = Say('世界のどこにいても、\nひとりではなくなった。', 'Wherever in the world you are,\nyou are no longer alone.');
const _seenEnd = Say('勝った日も負けた日も、\n見ていてくれる人ができた。', 'Now there is someone who sees you,\non the days you win and the days you lose.');

final visits = <Who, Visit>{
  Who.aki: Visit(
    const Say('幼なじみ', 'Childhood friend'),
    const Say('町のパン屋へ行く', 'Go to the bakery'),
    const Say('負けた日は、いつも半分こだった。', 'On days you lost, you always split the bread.'),
    Talk('aki_yes', Who.aki, Place.bakery, (s) => true, const [
      Line('もう閉めるところ……って、あれ？\n飛行機、明日の朝だよね？', 'I was just closing... wait, what?\nIsn\'t your flight tomorrow morning?', _open, _surprise, _wide),
      Line('最後の1個、残ってるよ。\n今年はがんばったから、丸ごとあげる。', 'There is one loaf left.\nYou worked hard this year. Take the whole thing.', _hips, _joy),
    ], const [
      Reply(Say('半分こがいい。これからも、ずっと', 'I would rather split it. From now on, always'), 2, [
        Line('……それ、パンの話？', '...Are we talking about bread?', _hips, _surprise, _close),
        Line('……ずるいなあ。\nよく焼けたほう、あげるね。', '...That is not fair.\nYou get the better half.', _chest, _warm, _close),
      ], act: Act.love, end: _homeEnd),
      Reply(Say('毎日、ここに帰ってきたい', 'I want to come home here every day'), 2, [
        Line('毎日って。\n1年の半分は、いないくせに。', 'Every day?\nYou are gone half the year.', _cross, _joy),
        Line('……じゃあ、残りの半分は、\nちゃんと帰ってきて。', '...Then for the other half,\nmake sure you come home.', _chest, _warm, _close),
      ], act: Act.love, end: _homeEnd),
    ]),
  ),
  Who.claire: Visit(
    const Say('通訳', 'Interpreter'),
    const Say('空港へ行く', 'Go to the airport'),
    const Say('どの町に着いても、最初の「おかえり」はこの人だった。', 'In every town, the first "welcome back" was from this person.'),
    Talk('claire_yes', Who.claire, Place.airport, (s) => true, const [
      Line('搭乗口が違います。\nあなたの便は、明日の朝です。', 'This is the wrong gate.\nYour flight is tomorrow morning.', _cross, _focus, _wide),
      Line('……冗談です。\nどうして、来たんですか。', '...I am joking.\nWhy did you come?', _hips, _worry, _close),
    ], const [
      Reply(Say('訳してほしい言葉がある', 'There is something I need translated'), 2, [
        Line('どうぞ。仕事ですから。', 'Go ahead. It is my job.', _cross, _focus),
        Line('…………訳せません。\nもう一度、言ってください。', '......I cannot translate that.\nPlease say it again.', _chest, _surprise, _close),
      ], act: Act.love, end: _roadEnd),
      Reply(Say('次の町へ、一緒に行きたい', 'I want us to go to the next town together'), 2, [
        Line('私の次の仕事は、別の町です。', 'My next job is in a different town.', _cross, _focus),
        Line('……なので、予定を変えました。\n昨日のうちに。', '...So I changed my plans.\nYesterday.', _chest, _joy, _close),
      ], act: Act.love, end: _roadEnd),
    ]),
  ),
  Who.frida: Visit(
    const Say('絵描き', 'Painter'),
    const Say('絵描きの部屋へ行く', 'Go to the painter\'s room'),
    const Say('負けた日の絵が、もう9枚ある。', 'There are nine paintings of days you lost.'),
    Talk('frida_yes', Who.frida, Place.atelier, (s) => true, const [
      Line('あ、来た。\n座って。動かないで。', 'Oh, you came.\nSit. Do not move.', _hips, _focus, _wide),
      Line('負けた日の顔じゃないね。\n……なんの顔？', 'That is not your losing face.\n...What face is it?', _hips, _warm, _close),
    ], const [
      Reply(Say('大事な人に、会いに来た顔', 'The face of someone who came to see a person they love'), 2, [
        Line('……ちょっと待って。\n手が、震える。', '...Wait a moment.\nMy hands are shaking.', _neck, _surprise, _close, .35),
        Line('うん。\nこの絵は、売らない。', 'Yes.\nThis one is not for sale.', _chest, _warm, _close),
      ], act: Act.love, end: _seenEnd),
      Reply(Say('10枚目は、2人の絵がいい', 'I want the tenth to be of both of us'), 2, [
        Line('2人？\n自分の顔は、描いたことないよ。', 'Both?\nI have never painted my own face.', _open, _surprise),
        Line('……隣に座って。\n鏡、持ってくる。', '...Sit next to me.\nI will get a mirror.', _chest, _joy, _close),
      ], act: Act.love, end: _seenEnd),
    ]),
  ),
};

/// 選んだ人と過ごす、最初の年末。
final heartDecembers = <Talk>[
  Talk('aki_dec', Who.aki, Place.bakery, (s) => s.love == Who.aki, const [
    Line('今年、最後のお客さんが帰ったよ。\n戸、閉めて。寒いから。', 'The last customer of the year just left.\nShut the door. It is cold.', _open, _warm, _wide),
    Line('1年分の新聞、取ってある。\nあなたの載ってるやつ、全部。', 'I kept a year of newspapers.\nEvery one with you in it.', _hips, _joy),
    Line('パンを包むのに、使えなくて困った。', 'It was a nuisance. I ran out of wrapping paper.', _chest, _joy, _close),
  ], const [
    Reply(Say('来年は、もっと困らせる', 'I will be more of a nuisance next year'), 2, [
      Line('うん。\n困らせて。棚、空けとく。', 'Good.\nBe one. I will clear a shelf.', _pump, _joy, _close),
    ], end: Say('1年の最後の夜に、\nパンの焼ける匂いが流れた。', 'The smell of baking\ndrifted through the last night of the year.')),
    Reply(Say('来年は、もう少し帰ってくる', 'I will be home a little more next year'), 2, [
      Line('……それ、新聞に書いといて。\n証拠にするから。', '...Get that in the paper.\nI want proof.', _chest, _warm, _close),
    ], end: Say('2人とも、年が変わる前に眠ってしまった。', 'You were both asleep before midnight.')),
  ], december: true),
  Talk('claire_dec', Who.claire, Place.home, (s) => s.love == Who.claire, const [
    Line('年末のご挨拶を、申し上げます。', 'Allow me to offer the greetings of the season.', _cross, _focus, _wide),
    Line('……と、練習したのですが。\n家で言うと、変ですね。', '...I practiced that.\nIt sounds odd at home.', _neck, _joy, _mid, .3),
    Line('普通の言い方を、教えてください。', 'Please teach me how ordinary people say it.', _chest, _warm, _close),
  ], const [
    Reply(Say('「来年も、よろしく」', '"Here is to another year"'), 2, [
      Line('来年も、よろしく。\n……短いのに、よく効きますね。', 'Here is to another year.\n...So short. And yet it works.', _chest, _joy, _close),
    ], end: Say('同じ言葉を、年が変わるまで\n何度も言い合った。', 'You said it back and forth\nuntil the year had changed.')),
    Reply(Say('何も言わなくていいんだよ', 'You do not have to say anything'), 2, [
      Line('…………。\n……通訳として、落ち着きません。', '......\n...As an interpreter, I find that unsettling.', _hips, _joy, _close),
    ], end: Say('黙ったまま、並んで窓を見ていた。\n雪が、少しだけ降った。', 'You sat side by side at the window in silence.\nA little snow fell.')),
  ], december: true),
  Talk('frida_dec', Who.frida, Place.atelier, (s) => s.love == Who.frida, const [
    Line('今年の絵、並べたよ。\n12枚。毎月、1枚。', 'I lined up this year.\nTwelve pictures. One a month.', _open, _focus, _wide),
    Line('4月、泣いてる。\n8月、怒ってる。11月、寝てる。', 'April, crying.\nAugust, angry. November, asleep.', _hips, _joy),
    Line('……12月、まだ描いてない。\nこっち向いて。', '...I have not done December.\nLook at me.', _chest, _warm, _close),
  ], const [
    Reply(Say('（まっすぐ見る）', '(Look straight back)'), 2, [
      Line('……うん。\nこれが、今年でいちばんいい。', '...Yes.\nThis is the best one of the year.', _chest, _joy, _close),
    ], end: Say('12枚目の絵の目には、\n小さく{n}が描かれていた。', 'In the eyes of the twelfth picture\nyou can find a tiny {n}.')),
    Reply(Say('11月、寝てたのか', 'I was asleep in November?'), 1, [
      Line('口、開いてた。\n……いちばん好きなやつ。', 'With your mouth open.\n...It is my favorite.', _pump, _joy, _close),
    ], end: Say('11月の絵は、どうしても譲ってもらえなかった。', 'No matter how you asked,\nyou were not given November.')),
  ], december: true),
];

/// 決勝を勝った瞬間の、大切な人。客席と、家のテレビの前。
const cheers = <Who, (Say, Say)>{
  Who.aki: (
    Say('{n}が、客席で跳びはねていた。\n点の数え方は、まだ間違えている。', '{n} was jumping up and down in the stands,\nstill getting the score wrong.'),
    Say('店のテレビの前で、\n{n}が粉だらけの手を上げていた。', 'In front of the shop TV,\n{n} threw both floury hands in the air.')
  ),
  Who.claire: (
    Say('{n}が、客席で静かに立ち上がった。\n拍手だけが、誰よりも長かった。', '{n} stood up quietly in the stands.\nNobody clapped for longer.'),
    Say('家のテレビの前で、\n{n}は言葉を1つも思い出せずにいた。', 'In front of the TV at home,\n{n} could not find a word in any language.')
  ),
  Who.frida: (
    Say('{n}は、スケッチブックを閉じた。\n今日だけは、描かずに見ていた。', '{n} had closed the sketchbook.\nJust this once, only watching.'),
    Say('家のテレビの前で、\n{n}は筆を持ったまま泣いていた。', 'In front of the TV at home,\n{n} was crying, brush still in hand.')
  ),
};

/// 選んだ人の、本拠地でのひとこと。
final heartWords = <Word>[
  Word(Who.aki, (s) => s.champion, const Say('優勝！　店のパン、今日はぜんぶ半額にしちゃった！', 'You won! I put the whole shop at half price!'), hot: true),
  Word(Who.aki, (s) => s.load.index >= Load.heavy.index, const Say('顔が、発酵しすぎた生地みたい。寝て。', 'You look like dough left out too long. Go to bed.'), hot: true),
  Word(Who.aki, (s) => s.kidAge >= 1, const Say('{kid}がね、球のことを「まるパン」って呼ぶの。', '{kid} calls the ball a "bun".')),
  Word(Who.aki, (s) => true, const Say('かばんに、パン入れといた。つぶさないでね。', 'I put bread in your bag. Do not squash it.')),
  Word(Who.claire, (s) => s.champion, const Say('おめでとうございます。……泣いていません。通訳ですから。', 'Congratulations. ...I am not crying. I am an interpreter.'), hot: true),
  Word(Who.claire, (s) => s.load.index >= Load.heavy.index, const Say('「大丈夫」と言いましたね。誤訳だと思います。', 'You said "I am fine". I believe that is a mistranslation.'), hot: true),
  Word(Who.claire, (s) => s.kidAge >= 1, const Say('{kid}の寝言は、まだ私にも訳せません。', 'Even I cannot translate what {kid} says in sleep.')),
  Word(Who.claire, (s) => true, const Say('次の町の「おはよう」を、紙に書いておきました。', 'I wrote down "good morning" for the next town.')),
  Word(Who.frida, (s) => s.champion, const Say('勝った顔、やっと描けた。……ちょっと、ずるい顔だった。', 'I finally painted your winning face. ...It is a bit smug.'), hot: true),
  Word(Who.frida, (s) => s.load.index >= Load.heavy.index, const Say('今日の影、重い色してる。休んだら？', 'Your shadow is a heavy color today. Why not rest?'), hot: true),
  Word(Who.frida, (s) => s.kidAge >= 1, const Say('{kid}が、ラケットに顔を描いた。……消してないよ。', '{kid} drew a face on your racket. ...I left it there.')),
  Word(Who.frida, (s) => true, const Say('シャツの絵の具、気づいてない？　……ならいい。', 'You have not noticed the paint on your shirt? ...Good.')),
  Word(Who.aki, (s) => true, const Say('雨の日はお客さんが少ないの。だから、あなたの試合を見てる。', 'Few customers on rainy days. So I watch your matches.')),
  Word(Who.aki, (s) => true, const Say('新しいパンの名前、考えて。……「ラケット」はもうあるから。', 'Think of a name for the new bun. ...We already have a Racket.')),
  Word(Who.aki, (s) => true, const Say('朝4時に起きると、あなたのいる国がちょうど昼なの。', 'When I get up at four, it is noon where you are.')),
  Word(Who.claire, (s) => true, const Say('あなたの「まあまあ」は、7か国語に訳せません。', 'Your "so-so" cannot be translated into seven languages.')),
  Word(Who.claire, (s) => true, const Say('今日は、だれの言葉も訳しませんでした。静かで、いい日です。', 'I translated no one today. A quiet, good day.')),
  Word(Who.claire, (s) => true, const Say('切符は、2枚取っておきました。念のためです。', 'I kept two tickets. Just in case.')),
  Word(Who.frida, (s) => true, const Say('青が足りない。……海の町の大会、次はいつ？', 'I am out of blue. ...When is the next event by the sea?')),
  Word(Who.frida, (s) => true, const Say('動かないで。……うそ。動いてるほうが、描きやすい。', 'Do not move. ...Kidding. You are easier to paint in motion.')),
  Word(Who.frida, (s) => true, const Say('きのうの夕焼け、あなたの打った球のところだけ、明るくしといた。', 'I painted last night\'s sunset. It is brightest where your ball was.')),
  Word(Who.aki, (s) => s.bondOf(Who.aki) <= -2, const Say('（かばんの中に、パンは入っていなかった）', '(There was no bread in your bag.)'), far: true),
  Word(Who.aki, (s) => s.bondOf(Who.aki) <= -2, const Say('……お店、忙しいから。また今度ね。', '...The shop is busy. Some other time.'), far: true),
  Word(Who.claire, (s) => s.bondOf(Who.claire) <= -2, const Say('（机の紙には「おやすみなさい」とだけあった）', '(The note on the table only said good night.)'), far: true),
  Word(Who.claire, (s) => s.bondOf(Who.claire) <= -2, const Say('……いえ。訳すほどのことでは、ありません。', '...No. It is nothing worth translating.'), far: true),
  Word(Who.frida, (s) => s.bondOf(Who.frida) <= -2, const Say('（絵は、裏返しに立てかけてあった）', '(The painting was leaning face to the wall.)'), far: true),
  Word(Who.frida, (s) => s.bondOf(Who.frida) <= -2, const Say('……今日は、描かない。', '...I am not painting today.'), far: true),
];
