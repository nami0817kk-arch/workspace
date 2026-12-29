import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// 車。強さにも遠征にも効かず、車庫と、暮らしの一瞬だけが変わる。名前は保存と 3D に使うので変えない。
enum Car {
  small(Say('中古の小さな車', 'A little used car'), Say('荷物を屋根に積めば、どこへでも行ける。', 'Strap the bags on the roof and it will go anywhere.'), 8000),
  wagon(Say('荷物の積める車', 'A roomy wagon'), Say('ラケットが30本、寝かせて入る。', 'Thirty rackets fit lying down.'), 60000),
  open(Say('屋根の開く車', 'A convertible'), Say('雨の日は、少しだけ後悔する。', 'On rainy days, you regret it a little.'), 250000),
  rare(Say('古い名車', 'A vintage classic'), Say('世界に数台。エンジンの音を聞きに、人が来る。', 'Only a few left in the world. People come to hear the engine.'), 900000),

  /// 大きな大会の副賞。お金では買えない。
  prize(Say('副賞の車', 'The prize car'), Say('リボンは、まだ外していない。', 'The ribbon is still on it.'), 0);

  const Car(this.label, this.note, this.cost);
  final Say label, note;
  final int cost;
}

/// 思い出の棚に並ぶ物。名前は保存と 3D に使うので変えない。
enum Keep {
  mother(Say('母の針山', 'Mom\'s pincushion'), Say('旅のお礼に、母がくれた。針は、ちゃんと抜いてある。', 'Mom\'s thank-you for the trip. She did take the pins out.')),
  noa(Say('ノアの古いグリップ箱', 'Noa\'s old grip box'), Say('中に、使いかけの巻き革と、ボールが1つ。', 'Inside: a half-used grip, and one ball.')),
  trainer(Say('小さな救急箱', 'A tiny first-aid kit'), Say('「開けずにすむのが、いちばんだよ」と言われた。', '"Best if you never have to open it," you were told.')),
  mira(Say('ミラの作戦ノート', 'Mira\'s notebook'), Say('最後のページだけ、作戦ではないことが書いてある。', 'Only the last page isn\'t about tactics.')),
  dante(Say('ダンテのトマトの缶', 'Dante\'s tomato tin'), Say('振ると、コートの赤土の音がする。', 'Shake it, and it sounds like a clay court.')),
  yuna(Say('ユナの小さな画面', 'Yuna\'s little screen'), Say('あなたの一番いい1球が、くり返し流れている。', 'Your single best shot, playing over and over.')),
  aki(Say('最初に焼いたパン', 'The first loaf'), Say('食べてはいけない。何年も前のだから。', 'Don\'t eat it. It\'s years old.')),
  claire(Say('クレアの単語帳', 'Claire\'s word book'), Say('2人だけの言葉が、もう20ページある。', 'Twenty pages now, of words only you two know.')),
  frida(Say('手のひらの海', 'A palm-sized sea'), Say('世界でいちばん小さい絵。裏に、あなたの名前。', 'The smallest painting in the world. Your name is on the back.')),
  clay(Say('赤土の小びん', 'A jar of red clay'), Say('クレーの大会で優勝した日の、コートの土。', 'From the court, the day you won on clay.')),
  grass(Say('芝の押し花', 'Pressed grass'), Say('芝の大会で優勝した日に、靴の裏に付いていた。', 'It was stuck to your shoe the day you won on grass.')),
  hard(Say('青いコートのかけら', 'A chip of blue court'), Say('ハードコートの大会で優勝した記念に、整備の人がくれた。', 'A groundskeeper gave it to you when you won on hard court.')),
  snow(Say('雪の玉', 'A snow globe'), Say('屋内の大会で優勝した町は、ひどい吹雪だった。', 'It was a blizzard outside the arena when you won indoors.')),
  medal(Say('折り紙の金メダル', 'A paper gold medal'), Say('{kid}が5歳のときの作品。「まけても、あげる」と言っていた。', 'Made by {kid}, age five. "You get it even if you lose."')),
  racket(Say('粘土のラケット', 'A clay racket'), Say('{kid}が8歳のときの作品。網の目が、ちゃんと数えてある。', 'Made by {kid}, age eight. Every string was counted.')),
  letter(Say('手紙', 'A letter'), Say('{kid}が11歳のとき。「大人になるまで開けないで」と書いてある。', 'From {kid}, age eleven. It says: "Don\'t open until I grow up."'));

  const Keep(this.label, this.note);
  final Say label, note;
}

/// 人への贈り物。1人に1つ、一生に1度。[talk] の短い場面が出て、お返しの [keep] が棚に並ぶ。近さは変わらない。
class Gift {
  const Gift(this.keep, this.label, this.cost, this.talk);
  final Keep keep;
  final Say label;
  final int cost;
  final Talk talk;

  bool fits(Season s) => talk.when(s) && (talk.coach == null || talk.coach == s.coach);
}

const _hips = 'tHips', _open = 'tOpen', _neck = 'tNeck', _chest = 'tChest', _pump = 'tPump', _cross = 'tCross';
const _warm = 'warm', _joy = 'joy', _surprise = 'surprise', _focus = 'focus';

final gifts = <Gift>[
  Gift(Keep.mother, const Say('海辺の宿の旅', 'A stay by the sea'), 30000, Talk('gift_mother', Who.mother, Place.home, (s) => true, const [
    Line('宿の人にね、3回も言っちゃった。\n「子どもが、テニスの選手なんです」って。', 'I told the people at the inn three times.\n"My child is a tennis player," I said.', _hips, _joy, 'wide'),
    Line('はい、お土産。家で作ったものだけど。', 'Here, a souvenir. Well, I made it at home.', _open, _warm, 'close'),
  ], const [
    Reply(Say('次は、一緒に行こう', 'Next time, let us go together'), 0, [
      Line('じゃあ、試合のない日を、先に書いといて。', 'Then write down your free days for me first.', _chest, _joy, 'close'),
    ], end: Say('台所の暦に、丸が1つ増えた。', 'There\'s one more circle on the kitchen calendar.')),
    Reply(Say('4回目は、名前も言っていいよ', 'The fourth time, you can say my name'), 0, [
      Line('言ったら、知ってたのよ。宿の人。', 'I did. They already knew it.', _neck, _joy, 'close'),
    ], end: Say('針山は、少しだけ海のにおいがする。', 'The pincushion smells faintly of the sea.')),
  ])),
  Gift(Keep.noa, const Say('特注のラケットバッグ', 'A custom racket bag'), 8000, Talk('gift_noa', Who.noa, Place.locker, (s) => s.noaPlays && s.noaAround, const [
    Line('……何だ、これ。おれの名前が入ってる。', '...What\'s this. It has my name on it.', _hips, _surprise, 'wide'),
    Line('おまえのと、色ちがいか。', 'The same as yours, in another color.', _cross, _focus, 'close'),
  ], const [
    Reply(Say('前のは、底に穴があいてただろ', 'Your old one had a hole in it'), 0, [
      Line('……見てたのか。試合中に。', '...You noticed. During a match.', _neck, _warm, 'close'),
    ], end: Say('次の週、あなたのロッカーに、古い箱が1つ置いてあった。', 'The next week, an old box was sitting in your locker.')),
    Reply(Say('決勝に、それで来い', 'Bring it to the final'), 0, [
      Line('ああ。おまえより先に、入場する。', 'I will. And I\'ll walk in before you.', _hips, _focus, 'close'),
    ], end: Say('お返しは、何も言わずに置いてあった。', 'The thank-you was left without a word.')),
  ])),
  Gift(Keep.trainer, const Say('新しい治療台', 'A new treatment table'), 45000, Talk('gift_trainer', Who.trainer, Place.clinic, (s) => true, const [
    Line('高さが変わるのかい、これ。\n……もう、腰をかがめなくていいんだね。', 'It goes up and down?\n...So I need not bend over any more.', _open, _surprise, 'wide'),
    Line('人の体ばかり見てきたから、\n自分のを見てもらうのは、照れるね。', 'I always look after other people\'s bodies.\nIt feels odd to have mine looked after.', _neck, _warm, 'close'),
  ], const [
    Reply(Say('最初に乗るのは、どうぞ', 'You should be the first on it'), 0, [
      Line('じゃあ、5分だけ。……起こしておくれよ。', 'Just five minutes, then. ...Wake me up.', _chest, _joy, 'close'),
    ], end: Say('20分たっても、起こせなかった。', 'Twenty minutes later, you still couldn\'t bring yourself to.')),
    Reply(Say('長く診てもらうための、投資です', 'It\'s an investment in keeping you around'), 0, [
      Line('ちゃっかりしてるねえ。長生きするよ。', 'Crafty, aren\'t you. I\'ll live long, then.', _hips, _joy, 'close'),
    ], end: Say('帰りに、小さな箱を持たされた。', 'You were sent home with a little box.')),
  ])),
  Gift(Keep.mira, const Say('手巻きの腕時計', 'A hand-wound watch'), 60000, Talk('gift_mira', Who.coach, Place.court, (s) => true, const [
    Line('時計なら、持っているわ。\n……これ、秒針の音がしないのね。', 'I own a watch.\n...This one doesn\'t tick.', _cross, _focus, 'wide'),
    Line('試合中、気が散ると言ったの、\n1度だけのはずよ。', 'I said the ticking distracts me.\nI said it once.', _neck, _surprise, 'close'),
  ], const [
    Reply(Say('1度で、覚えました', 'Once was enough'), 0, [
      Line('いい目と、いい耳ね。……教えた覚えはないけど。', 'A good eye, and a good ear. ...I never taught you that.', _hips, _warm, 'close'),
    ], end: Say('次の日、古いノートを1冊もらった。', 'The next day, she handed you one of her old notebooks.')),
    Reply(Say('練習を、時間どおりに終えてください', 'So that practice ends on time'), 0, [
      Line('それは、別の話。はい、あと2本。', 'That\'s another matter. Two more balls.', _pump, _joy, 'close'),
    ], end: Say('2本は、8本だった。', 'Two turned out to be eight.')),
  ], coach: Coach.mira)),
  Gift(Keep.dante, const Say('手巻きの腕時計', 'A hand-wound watch'), 60000, Talk('gift_dante', Who.coach, Place.court, (s) => true, const [
    Line('おい、おい、おい！\nこんなの着けて、球出しできるか！', 'Hey, hey, hey!\nHow can I feed balls wearing this!', _pump, _surprise, 'wide'),
    Line('……裏に、日付が彫ってあるな。\nおれたちが、始めた日だ。', '...There\'s a date on the back.\nThe day we started.', _neck, _warm, 'close'),
  ], const [
    Reply(Say('その日が無かったら、ここにいません', 'Without that day, I wouldn\'t be here'), 0, [
      Line('ばか。汗だ、これは。暑いんだ、今日は！', 'Idiot. This is sweat. It\'s hot today!', _chest, _joy, 'close'),
    ], end: Say('その日は、風の冷たい日だった。', 'There was a cold wind that day.')),
    Reply(Say('遅刻の言いわけが、できなくなりますね', 'No more excuses for being late'), 0, [
      Line('ははっ！　そこが本音か！', 'Ha! So that is what it is for!', _open, _joy, 'close'),
    ], end: Say('翌日、10分早く来て、缶を1つ置いていった。', 'He came ten minutes early the next day, and left you a tin.')),
  ], coach: Coach.dante)),
  Gift(Keep.yuna, const Say('手巻きの腕時計', 'A hand-wound watch'), 60000, Talk('gift_yuna', Who.coach, Place.court, (s) => true, const [
    Line('電池が、いらないの？　通信もしない？\n……すごい。何も、集めてない。', 'No battery? No data?\n...Wow. It collects nothing at all.', _hips, _surprise, 'wide'),
    Line('1日に4秒、おくれるんだって。\nかわいい。', 'It loses four seconds a day.\nThat\'s adorable.', _chest, _joy, 'close'),
  ], const [
    Reply(Say('数えないものも、あっていい', 'Some things need not be counted'), 0, [
      Line('うん。じゃあ、これは数えないでおくね。', 'Right. Then I\'ll leave this one uncounted.', _neck, _warm, 'close'),
    ], end: Say('お返しの画面には、数字が1つも出てこなかった。', 'There wasn\'t a single number on the screen she gave you.')),
    Reply(Say('もう、おくれを測ったんだ', 'You already timed it'), 0, [
      Line('30日ぶん。……ちょっとだけ。', 'Thirty days\' worth. ...Just a little.', _pump, _joy, 'close'),
    ], end: Say('ユナは、毎朝うれしそうに針を直している。', 'Yuna sets the hands every morning, and looks happy doing it.')),
  ], coach: Coach.yuna)),
  Gift(Keep.aki, const Say('新しい石窯', 'A new stone oven'), 90000, Talk('gift_aki', Who.aki, Place.bakery, (s) => s.love == Who.aki, const [
    Line('この窯、店より大きいんじゃない？\n……入った。入っちゃった。', 'Is this oven bigger than the shop?\n...It fits. It actually fits.', _open, _surprise, 'wide'),
    Line('最初の1個は、売らない。\n決めてたんだ。', 'The first loaf isn\'t for sale.\nI had already decided.', _chest, _warm, 'close'),
  ], const [
    Reply(Say('半分こ、しよう', 'Let\'s split it'), 0, [
      Line('食べたら、なくなるよ。\n……もう1個、焼くか。', 'If we eat it, it\'s gone.\n...I\'ll bake another.', _hips, _joy, 'close'),
    ], end: Say('2個目を半分にした。1個目は、棚にある。', 'You split the second. The first one is on the shelf.')),
    Reply(Say('朝3時の目覚ましは、そのまま？', 'Does the three o\'clock alarm stay?'), 0, [
      Line('窯がいいから、3時15分。', 'It\'s a good oven. Three fifteen.', _pump, _joy, 'close'),
    ], end: Say('15分ぶん、長く眠れるようになった。', 'You both get fifteen more minutes of sleep.')),
  ])),
  Gift(Keep.claire, const Say('名前入りの万年筆', 'An engraved fountain pen'), 12000, Talk('gift_claire', Who.claire, Place.home, (s) => s.love == Who.claire, const [
    Line('通訳は、書いた物が残らない仕事です。\n……だから、筆記具は安い物ばかりで。', 'Nothing an interpreter does is kept on paper.\n...So I only ever own cheap pens.', _neck, _surprise, 'wide'),
    Line('最初に何を書くか、\nもう決めました。', 'I have already decided\nwhat to write first.', _chest, _warm, 'close'),
  ], const [
    Reply(Say('見せてください', 'Show me'), 0, [
      Line('だめです。訳せない言葉ですから。', 'No. It can\'t be translated.', _hips, _joy, 'close'),
    ], end: Say('棚の単語帳に、鍵は掛かっていない。', 'The word book on the shelf isn\'t locked.')),
    Reply(Say('自分の名前だと、いいな', 'I hope it is my name'), 0, [
      Line('……それは、2番目に。', '...That comes second.', _neck, _joy, 'close'),
    ], end: Say('1番目が何かは、まだ教えてもらっていない。', 'You still haven\'t been told what came first.')),
  ])),
  Gift(Keep.frida, const Say('絵の部屋の天窓', 'A skylight for the studio'), 70000, Talk('gift_frida', Who.frida, Place.atelier, (s) => s.love == Who.frida, const [
    Line('……屋根に、穴があいてる。\nわざと？', '...There\'s a hole in the roof.\nOn purpose?', _hips, _surprise, 'wide'),
    Line('朝が、まっすぐ降りてくる。\nこの色、まだ持ってない。', 'The morning comes straight down.\nI don\'t own this color yet.', _open, _joy, 'close'),
  ], const [
    Reply(Say('雨の日は、閉めてね', 'Close it when it rains'), 0, [
      Line('雨の色も、ほしい。', 'I want the rain color too.', _pump, _joy, 'close'),
    ], end: Say('床に、バケツが1つ増えた。', 'There\'s now a bucket on the floor.')),
    Reply(Say('その色の、いちばん小さい絵がほしい', 'Paint me the smallest one, in that color'), 0, [
      Line('じゃあ、手のひらに入るやつ。\n負けた日に、見て。', 'One that fits in your palm, then.\nLook at it on a day you lose.', _chest, _warm, 'close'),
    ], end: Say('絵は、ラケットのかばんにも入る大きさだった。', 'It\'s small enough to fit in a racket bag.')),
  ])),
];

/// 記念館。30歳ごろの庭の小屋と、引退が近づいたころの記念館。次の主人公も見に行ける。
enum Museum {
  hut(Say('庭の小屋', 'The garden shed'), Say('カップを、箱から出してやる場所。', 'Somewhere to let the cups out of their boxes.'), 400000),
  museum(Say('記念館', 'The museum'), Say('町の人が、あなたの名前で待ち合わせをする場所。', 'A place where the town says: "Meet me at the museum."'), 5000000);

  const Museum(this.label, this.note, this.cost);
  final Say label, note;
  final int cost;

  bool openTo(Season s) => switch (this) {
        hut => s.age >= 30 && s.titles > 0,
        museum => s.age >= 33 && s.museum == hut && (s.slams > 0 || s.bestRank <= 10),
      };

  /// まだ建てられないときの、あと何が要るか。
  Say get need => switch (this) {
        hut => const Say('30歳を過ぎて、優勝が1つあれば建てられる', 'Open from age 30, with at least one title'),
        museum => const Say('33歳を過ぎて小屋があり、4大大会の優勝か10位以内なら建てられる', 'Open from 33 with the shed, after a slam title or a top 10 ranking'),
      };
}

/// 特訓の旅で会う、引退した名選手。能力ごとに1人。実在しない。
const masters = <Ability, Say>{
  Ability.serve: Say('灯台のそばに住む、元サーブの王', 'the old king of serves, who lives by a lighthouse'),
  Ability.returning: Say('山の宿を開いた、返球の名人', 'a master of returns who now runs a mountain inn'),
  Ability.forehand: Say('農園で働く、昔の世界1位', 'a former world No. 1 who works on a farm'),
  Ability.backhand: Say('古い町の靴屋になった、片手打ちの名手', 'a one-handed genius turned shoemaker'),
  Ability.net: Say('港で網を編む、ネットの魔術師', 'a net magician who mends fishing nets in a harbor'),
  Ability.footwork: Say('砂漠を走り続ける、70歳の元選手', 'a 70-year-old ex-pro who still runs the desert'),
  Ability.stamina: Say('雪の村で薪を割る、5時間試合の勝者', 'the winner of a five-hour match, chopping wood in a snowy village'),
  Ability.mental: Say('寺の庭をはく、無敗の決勝の人', 'one who never lost a final, sweeping a temple garden'),
};
