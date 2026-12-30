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
