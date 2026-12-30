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
const _focus = 'focus', _joy = 'joy', _warm = 'warm', _worry = 'worry', _surprise = 'surprise';

/// 選んだ人と一緒に生きている年。
bool _with(Season s, Who w, int year) => s.love == w && s.year >= year;

/// 子どもを迎えるかを決める場面。`id` は保存に使うので変えない。
final hearts = <Talk>[
  Talk('aki_child', Who.aki, Place.bakery, (s) => _with(s, Who.aki, 10), const [
    Line('ねえ。椅子、3つ買っちゃった。', 'So. I bought three chairs.', _hips, _warm, _wide),
    Line('2つでいいって、わかってるんだけど。\n……3つ並べたら、なんか、よくて。', 'I know we only need two.\n...But three of them in a row looked right.', _neck, _worry),
    Line('いつか、もう1人いたらって。\nどう思う？', 'I keep thinking, what if there were one more of us?\nWhat do you think?', _chest, _warm, _close),
  ], const [
    Reply(Say('3つ目、埋めよう', 'Let\'s fill the third one'), 2, [
      Line('…………ほんと？\nどうしよう。小さいパン、練習しなきゃ！', '......Really?\nOh no. I have to practice tiny loaves!', _pump, _joy, _close),
    ], act: Act.child, end: Say('来年、家族が1人増える。', 'Next year there will be one more in the family.')),
    Reply(Say('2人で、いたい', 'I want it to be the two of us'), 2, [
      Line('そっか。……うん。\nじゃあ、3つ目はかばん置き場だ。', 'I see. ...All right.\nThen the third is for your bag.', _open, _warm, _close),
    ], end: Say('3つ目の椅子に、遠征のかばんを置いた。\nちょうどいい高さだった。', 'You put your travel bag on the third chair.\nIt was just the right height.')),
  ]),
  Talk('claire_child', Who.claire, Place.home, (s) => _with(s, Who.claire, 10), const [
    Line('相談があります。\n議題は、1つだけです。', 'I have something to discuss.\nThere\'s only one item.', _cross, _focus, _wide),
    Line('最近、覚えたくなった言葉があって。\n……子守歌です。', 'There\'s something I have wanted to learn.\n...Lullabies.', _neck, _surprise, _mid, .4),
    Line('使う相手がいたら、と。\nあなたは、どう思いますか。', 'I wondered what it would be like to have someone to sing to.\nWhat do you think?', _chest, _worry, _close),
  ], const [
    Reply(Say('一緒に覚えたい', 'I want to learn them with you'), 2, [
      Line('…………。\n……すみません。言葉が、1つも出てきません。', '......\n...Forgive me. I can\'t find a single word.', _chest, _joy, _close),
    ], act: Act.child, end: Say('来年、家族が1人増える。', 'Next year there will be one more in the family.')),
    Reply(Say('2人の旅を、続けたい', 'I want us to keep traveling, just us'), 2, [
      Line('わかりました。\n……では、子守歌はあなたに歌います。よく眠れるように。', 'Understood.\n...Then I\'ll sing them to you. So you sleep before matches.', _open, _joy, _close),
    ], end: Say('大きな試合の前の夜、\n知らない言葉の子守歌を聞くようになった。', 'On nights before big matches\nyou fall asleep to lullabies in words you don\'t know.')),
  ]),
  Talk('frida_child', Who.frida, Place.atelier, (s) => _with(s, Who.frida, 10), const [
    Line('見て。壁の下のほう、空けてある。', 'Look. I left the bottom of the wall empty.', _open, _focus, _wide),
    Line('ひざより下は、描かないようにしてた。\nなんでかなって、自分で考えた。', 'I never paint below the knee.\nI asked myself why.', _hips, _worry),
    Line('……誰かが、落書きするかもって。\n思ってたみたい。', '...It seems I was saving it.\nFor someone small to scribble on.', _chest, _warm, _close),
  ], const [
    Reply(Say('クレヨン、買いに行こう', 'Let\'s go and buy crayons'), 2, [
      Line('うん。24色のやつ。\n……ううん、48色。', 'Yes. The box of twenty-four.\n...No. Forty-eight.', _pump, _joy, _close),
    ], act: Act.child, end: Say('来年、家族が1人増える。', 'Next year there will be one more in the family.')),
    Reply(Say('2人で、落書きしよう', 'Let\'s scribble on it, the two of us'), 2, [
      Line('……それ、いいね。\n子どもより、うるさくなりそう。', '...I like that.\nWe would be noisier than any child.', _open, _joy, _close),
    ], end: Say('壁の下のほうに、\nへたなラケットの絵が1つ増えた。', 'Low on the wall\nthere is now one badly drawn racket.')),
  ]),

  // 子どもがいる家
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
      Line('最後の1個、残ってるよ。\n今年はがんばったから、丸ごとあげる。', 'There\'s one loaf left.\nYou worked hard this year. Take the whole thing.', _hips, _joy),
    ], const [
      Reply(Say('半分こがいい。これからも、ずっと', 'I would rather split it. From now on, always'), 2, [
        Line('……それ、パンの話？', '...Are we talking about bread?', _hips, _surprise, _close),
        Line('……ずるいなあ。\nよく焼けたほう、あげるね。', '...That isn\'t fair.\nYou get the better half.', _chest, _warm, _close),
      ], act: Act.love, end: _homeEnd),
      Reply(Say('毎日、ここに帰ってきたい', 'I want to come home here every day'), 2, [
        Line('毎日って。\n1年の半分は、いないくせに。', 'Every day?\nYou\'re gone half the year.', _cross, _joy),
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
      Line('……冗談です。\nどうして、来たんですか。', '...I\'m joking.\nWhy did you come?', _hips, _worry, _close),
    ], const [
      Reply(Say('訳してほしい言葉がある', 'There\'s something I need translated'), 2, [
        Line('どうぞ。仕事ですから。', 'Go ahead. It\'s my job.', _cross, _focus),
        Line('…………訳せません。\nもう一度、言ってください。', '......I can\'t translate that.\nPlease say it again.', _chest, _surprise, _close),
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
      Line('あ、来た。\n座って。動かないで。', 'Oh, you came.\nSit. Don\'t move.', _hips, _focus, _wide),
      Line('負けた日の顔じゃないね。\n……なんの顔？', 'That isn\'t your losing face.\n...What face is it?', _hips, _warm, _close),
    ], const [
      Reply(Say('大事な人に、会いに来た顔', 'The face of someone who came to see a person they love'), 2, [
        Line('……ちょっと待って。\n手が、震える。', '...Wait a moment.\nMy hands are shaking.', _neck, _surprise, _close, .35),
        Line('うん。\nこの絵は、売らない。', 'Yes.\nThis one isn\'t for sale.', _chest, _warm, _close),
      ], act: Act.love, end: _seenEnd),
      Reply(Say('10枚目は、2人の絵がいい', 'I want the tenth to be of both of us'), 2, [
        Line('2人？\n自分の顔は、描いたことないよ。', 'Both?\nI have never painted my own face.', _open, _surprise),
        Line('……隣に座って。\n鏡、持ってくる。', '...Sit next to me.\nI\'ll get a mirror.', _chest, _joy, _close),
      ], act: Act.love, end: _seenEnd),
    ]),
  ),
};

/// 決勝を勝った瞬間の、大切な人。客席と、家のテレビの前。
const cheers = <Who, (Say, Say)>{
  Who.aki: (
    Say('{n}が、客席で跳びはねていた。\n点の数え方は、まだ間違えている。', '{n} was jumping up and down in the stands,\nstill getting the score wrong.'),
    Say('店のテレビの前で、\n{n}が粉だらけの手を上げていた。', 'In front of the shop TV,\n{n} threw both floury hands in the air.')
  ),
  Who.claire: (
    Say('{n}が、客席で静かに立ち上がった。\n拍手だけが、誰よりも長かった。', '{n} stood up quietly in the stands.\nNobody clapped for longer.'),
    Say('家のテレビの前で、\n{n}は言葉を1つも思い出せずにいた。', 'In front of the TV at home,\n{n} couldn\'t find a word in any language.')
  ),
  Who.frida: (
    Say('{n}は、スケッチブックを閉じた。\n今日だけは、描かずに見ていた。', '{n} had closed the sketchbook.\nJust this once, only watching.'),
    Say('家のテレビの前で、\n{n}は筆を持ったまま泣いていた。', 'In front of the TV at home,\n{n} was crying, brush still in hand.')
  ),
};
