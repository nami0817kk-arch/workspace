import 'dart:math';

import '../l10n.dart';
import 'season.dart';

/// 住む家。順番に買わなくてよく、買った家へは無料で住み替えられる。名前は保存と 3D に使うので変えない。
enum House {
  room(Say('実家の自分の部屋', 'Your old room'), Say('柱に、背を測った線が残っている。', 'The lines that marked your height are still on the post.'), 0),
  town(Say('町の小さな部屋', 'A small room in town'), Say('屋根が並ぶ窓。となりの歌が、少し聞こえる。', 'A window full of rooftops. You can just hear the neighbor sing.'), 3000),
  sea(Say('海の見える部屋', 'A room by the sea'), Say('窓いっぱいの海と、灯台。', 'The sea fills the window, lighthouse and all.'), 80000),
  old(Say('町の古い一軒家', 'An old house in town'), Say('暖炉と、大きな木のある庭。', 'A fireplace, and a garden with one great tree.'), 400000),
  hill(Say('丘の上の家', 'The house on the hill'), Say('町も海も、自分のコートも見える。', 'You can see the town, the sea and a court of your own.'), 3000000),

  /// 一緒に暮らし始めた人の家。お金では買えない。
  hers(Say('{n}の家', '{n}\'s place'), Say('帰ると、明かりがついている。', 'The lights are on when you come home.'), 0);

  const House(this.label, this.note, this.cost);
  final Say label, note;
  final int cost;
}

/// 家具の1つ。[big] は、ふたりで並んで座れるいす。
class Good {
  const Good(this.label, this.cost);
  final Say label;
  final int cost;
}

/// 家具の置き場所。はじめの1つは、最初からある。名前と [goods] の並びは保存と 3D に使うので変えない（足すのは後ろへ）。
enum Spot {
  sofa(Say('いす', 'Seat'), [Good(Say('木の長いす', 'Wooden bench'), 0), Good(Say('青い布のソファ', 'Blue sofa'), 1800), Good(Say('革のソファ', 'Leather sofa'), 24000)]),
  table(Say('机', 'Table'), [Good(Say('木の箱', 'Wooden crate'), 0), Good(Say('丸い木の机', 'Round table'), 600), Good(Say('流木の机', 'Driftwood table'), 9000)]),
  rug(Say('床', 'Floor'), [Good(Say('何も敷かない', 'Bare floor'), 0), Good(Say('しまの敷物', 'Striped rug'), 900), Good(Say('コートの敷物', 'Tennis court rug'), 6000)]),
  light(Say('明かり', 'Light'), [Good(Say('裸の電球', 'Bare bulb'), 0), Good(Say('紙の明かり', 'Paper lamp'), 500), Good(Say('金色の明かり', 'Brass lamp'), 7500)]),
  curtain(Say('窓', 'Window'), [Good(Say('そのまま', 'As it is'), 0), Good(Say('白い布', 'White linen'), 700), Good(Say('紺色の布', 'Navy drapes'), 3200), Good(Say('赤茶の布', 'Russet drapes'), 3200)]),
  wall(Say('壁', 'Wall'), [Good(Say('昔の写真', 'Old photos'), 0), Good(Say('旅の地図', 'Travel map'), 800), Good(Say('海辺の絵', 'Seaside painting'), 15000)]),
  shelf(Say('棚', 'Shelf'), [Good(Say('段ボール箱', 'Cardboard boxes'), 0), Good(Say('木の棚', 'Wooden shelf'), 1200), Good(Say('光る棚', 'Lit cabinet'), 30000)]),
  hobby(Say('趣味', 'Hobby'), [
    Good(Say('あいている', 'Empty'), 0),
    Good(Say('ギター', 'Guitar'), 1500),
    Good(Say('カメラ', 'Camera'), 2600),
    Good(Say('釣り竿', 'Fishing rods'), 900),
    Good(Say('本', 'Books'), 700),
    Good(Say('コーヒー', 'Coffee kit'), 1200),
  ]);

  const Spot(this.label, this.goods);
  final Say label;
  final List<Good> goods;
}

const _guitar = 1, _camera = 2, _rod = 3, _books = 4, _coffee = 5;

/// 誰が言うか。[none] は地の文。
enum Voice { none, love, kid }

/// 家で見える、暮らしの一瞬。押すと [says] が順に出るだけで、選ぶものは無く、見なくても損はない。
///
/// [act] は主人公、[mate] は一緒に暮らす人、[kid] は子の動き（`tool/match3d/main.js` の `house`）。[id] は保存に使うので変えない。
class Life {
  const Life(this.id, this.act, this.time, this.says, {this.mate, this.kid, this.when});
  final String id, act, time;
  final String? mate, kid;
  final bool Function(Season)? when;
  final List<(Voice, Say)> says;

  bool fits(Season s) => (mate == null || s.together) && (kid == null || s.kidAge >= 2) && (mate != null || kid != null || !s.together || s.now % 4 == 3) && (when?.call(s) ?? true);
}

/// 趣味 [i] が、ちょうど [step] まで上達している。
bool _hob(Season s, int i, int step) => _is(s, Spot.hobby, i) && s.hobbyStep == step;
bool _is(Season s, Spot p, int i) => s.set[p.index] == i;
Voice get _n => Voice.none;

final lives = <Life>[
  // ---- ひとり ----
  Life('doze', 'doze', 'night', [
    (_n, const Say('……すう。\n（着がえもしないで、眠ってしまった）', '...Zzz.\n(Asleep, still in your jacket.)')),
    (_n, const Say('寝言で「もう1球」と言った。', 'You mumble in your sleep: "One more ball."')),
  ]),
  Life('dark', 'window', 'night', [
    (_n, const Say('明かりを消すと、外のほうが明るかった。', 'With the lights off, it is brighter outside than in.')),
    (_n, const Say('ガラスに映った自分が、\n少しだけ大人に見えた。', 'Your reflection in the glass\nlooks a little more grown-up.')),
  ]),
  Life('quiet', 'hold', 'day', [
    (_n, const Say('試合のない朝。\n飲みものが、まだ熱い。', 'A morning with no match.\nYour drink is still hot.')),
    (_n, const Say('何もしない日のやり方を、\n少しずつ思い出している。', 'Little by little, you remember\nhow to do nothing for a day.')),
  ]),
  Life('grip', 'sit', 'dusk', [
    (_n, const Say('ラケットを置いたのに、\n手がまだ、何かを握っている。', 'You put the racket down,\nbut your hand is still holding something.')),
    (_n, const Say('遠くで、球を打つ音がした。\n……気のせいだった。', 'Somewhere far off, a ball was hit.\n...No. Just your imagination.')),
  ]),
  Life('stretch', 'floor', 'dusk', [
    (_n, const Say('床で、体をのばす。\nいつもより、天井が高い。', 'You stretch out on the floor.\nThe ceiling seems higher than usual.')),
    (_n, const Say('右の肩が、こきっと鳴った。\n「おつかれさま」と、自分で言った。', 'Your shoulder clicks.\n"Good work today," you tell it.')),
  ]),
  Life('post', 'sit', 'day', [
    (_n, const Say('柱の線を数える。\n12歳の線は、胸より低かった。', 'You count the lines on the post.\nTwelve only comes up to your chest.')),
    (_n, const Say('階段の下から、母の声。\n「ごはん、冷めるよー」', 'Mom calls from downstairs.\n"Your dinner is getting cold!"')),
  ], when: (s) => s.house == House.room),
  Life('song', 'hold', 'dusk', [
    (_n, const Say('となりの部屋の歌。\n今日は、高い音が出た。', 'The neighbor is singing.\nToday they hit the high note.')),
    (_n, const Say('小さく拍手をしたら、\n歌が止まった。', 'You clap, very softly.\nThe singing stops.')),
  ], when: (s) => s.house == House.town),
  Life('beacon', 'window', 'night', [
    (_n, const Say('灯台の光が、部屋をゆっくり横切っていく。', 'The beam of the lighthouse drifts slowly across the room.')),
    (_n, const Say('6つ数えると、また来る。\n連敗中の夜は、それがよかった。', 'Count to six and it comes again.\nOn nights of a losing streak, that helps.')),
  ], when: (s) => s.house == House.sea),
  Life('fire', 'read', 'night', [
    (_n, const Say('まきが、ぱちんと鳴った。\n同じ行を、もう3回読んでいる。', 'A log pops in the fire.\nYou have read the same line three times.')),
    (_n, const Say('庭の木が、風で屋根をなでている。', 'The old tree is brushing the roof in the wind.')),
  ], when: (s) => s.house == House.old),
  Life('hill', 'window', 'dusk', [
    (_n, const Say('町の明かりの、あのあたり。\n最初に球を打ったコートは、まだ暗い。', 'Somewhere among the town lights\nis the court where it all began. Still dark.')),
    (_n, const Say('広すぎる、と思う日もある。\n足音が、自分のしかしない。', 'Some days it feels too big.\nThe only footsteps are your own.')),
  ], when: (s) => s.house == House.hill && !s.together),
  // 続けた趣味。5日・12日で変わる
  Life('strum2', 'strum', 'dusk', [
    (_n, const Say('1曲、最後まで弾けた。\n誰も聞いていなかったけれど。', 'One whole song, start to finish.\nNobody was there to hear it.')),
    (_n, const Say('指の先が、かたくなっている。\nラケットのまめとは、ちがう場所だ。', 'Your fingertips have hardened.\nNot in the same places as your racket calluses.')),
  ], when: (s) => _hob(s, _guitar, 1)),
  Life('strum3', 'strum', 'night', [
    (_n, const Say('窓の外で、誰かが立ち止まった。\n曲が終わるまで、動かなかった。', 'Someone stopped outside the window.\nThey did not move until the song was over.')),
    (_n, const Say('自分で作った曲に、\nまだ題は無い。', 'The song is your own.\nIt does not have a name yet.')),
  ], when: (s) => _hob(s, _guitar, 2)),
  Life('snap2', 'snap', 'day', [
    (_n, const Say('ピントが、狙った所に合う。\n球を見る目と、同じ使い方だった。', 'The focus lands where you want it.\nIt takes the same eye as watching a ball.')),
    (_n, const Say('遠征先で撮った空を、\n並べて比べている。', 'You lay out the skies from every trip,\nand compare them.')),
  ], when: (s) => _hob(s, _camera, 1)),
  Life('snap3', 'snap', 'dusk', [
    (_n, const Say('雑誌に、写真が載った。\n「撮影者：テニス選手」と書いてある。', 'A magazine printed your photo.\nThe credit reads: "a tennis player."')),
    (_n, const Say('待つのが、うまくなった。\n光も、相手の球も。', 'You have learned to wait.\nFor the light, and for the ball.')),
  ], when: (s) => _hob(s, _camera, 2)),
  Life('mend2', 'mend', 'dusk', [
    (_n, const Say('この前は、3匹。\n写真を、ノアに送った。', 'Three fish last time.\nYou sent Noa a photo.')),
    (_n, const Say('返事は「小さい」の一言だった。', 'The reply was one word: "Small."')),
  ], when: (s) => _hob(s, _rod, 1) && s.noaPlays),
  Life('mend3', 'mend', 'day', [
    (_n, const Say('両手を広げても、足りない魚だった。\n誰も信じてくれない。', 'It was longer than your arms could reach.\nNobody believes you.')),
    (_n, const Say('写真は、無い。\n放してから、思い出した。', 'There is no photo.\nYou remembered only after letting it go.')),
  ], when: (s) => _hob(s, _rod, 2)),
  Life('read2', 'read', 'night', [
    (_n, const Say('100冊目。\nしおりは、昔の搭乗券だ。', 'Book one hundred.\nYour bookmark is an old boarding pass.')),
    (_n, const Say('負けた日に読んだ本ほど、\nよく覚えている。', 'You remember best\nthe ones you read on days you lost.')),
  ], when: (s) => _hob(s, _books, 1)),
  Life('read3', 'read', 'dusk', [
    (_n, const Say('自分でも、書いてみることにした。\n1行目で、もう2時間たっている。', 'You decided to write one yourself.\nTwo hours in, you are still on line one.')),
    (_n, const Say('「その日、町のコートには誰もいなかった。」', '"That day, there was no one on the old town court."')),
  ], when: (s) => _hob(s, _books, 2)),
  Life('brew2', 'hold', 'day', [
    (_n, const Say('豆の名前を、町の名前で覚えている。\nこれは、初めて予選を抜けた町のだ。', 'You know the beans by their towns.\nThis one is where you first got through qualifying.')),
    (_n, const Say('苦くない。\nやっと、苦くない。', 'It is not bitter.\nAt last, it is not bitter.')),
  ], when: (s) => _hob(s, _coffee, 1)),
  Life('brew3', 'hold', 'dusk', [
    (_n, const Say('「店を出せばいいのに」と、\nもう4人に言われた。', '"You should open a café."\nThat makes four people now.')),
    (_n, const Say('出すなら、コートの見える場所がいい。', 'If you did, it would have to overlook a court.')),
  ], when: (s) => _hob(s, _coffee, 2)),
  Life('strum', 'strum', 'night', [
    (_n, const Say('同じ所で、また指が止まった。\nでも、昨日より1つ先だ。', 'Your fingers stumble at the same spot.\nBut one note later than yesterday.')),
    (_n, const Say('下手なのは、自分がいちばん知っている。\nだから、楽しい。', 'Nobody knows better how bad you are.\nThat is why it is fun.')),
  ], when: (s) => _hob(s, _guitar, 0)),
  Life('snap', 'snap', 'dusk', [
    (_n, const Say('かしゃ。\n……まぶしすぎて、何も写っていなかった。', 'Click.\n...Too bright. Nothing came out.')),
    (_n, const Say('試合の写真は山ほどある。\n自分で撮ったのは、これが最初だ。', 'There are mountains of photos of your matches.\nThis is the first you took yourself.')),
  ], when: (s) => _hob(s, _camera, 0)),
  Life('mend', 'mend', 'day', [
    (_n, const Say('糸を巻き直す。\nグリップを巻くのと、似ている。', 'You wind the line again.\nIt is a lot like wrapping a grip.')),
    (_n, const Say('この前は、4時間で0匹。\n魚は、順位を知らない。', 'Last time: four hours, no fish.\nFish do not care about rankings.')),
  ], when: (s) => _hob(s, _rod, 0)),
  Life('read', 'read', 'day', [
    (_n, const Say('先の1行を、うっかり見てしまった。\n……犯人は、執事だった。', 'You peek ahead by accident.\n...It was the butler.')),
    (_n, const Say('飛行機で読むつもりだった本を、\nもう読み終えてしまう。', 'This was meant for the plane.\nYou are nearly done with it already.')),
  ], when: (s) => _hob(s, _books, 0)),
  Life('brew', 'hold', 'day', [
    (_n, const Say('豆をひく音で、朝が始まる。\n今日のは、少し苦い。', 'The day starts with the sound of the grinder.\nA little bitter today.')),
    (_n, const Say('お湯は、ゆっくり。\n急ぐと、おいしくならない。知っている。', 'Pour slowly.\nRush it and you ruin it. You know that by now.')),
  ], when: (s) => _hob(s, _coffee, 0)),
  Life('map', 'hold', 'dusk', [
    (_n, const Say('地図の赤い線が、また1本増えた。', 'One more red line on the map.')),
    (_n, const Say('いちばん遠い町は、\nいちばん早く負けた町だ。', 'The farthest town\nis the one where you lost the fastest.')),
  ], when: (s) => _is(s, Spot.wall, 1)),
  Life('cups', 'sit', 'night', [
    (_n, const Say('棚が、ぼんやり光っている。\n決勝の音が、聞こえてくる気がする。', 'The cabinet glows.\nYou can almost hear the final.')),
    (_n, const Say('いちばん小さいのを、\nいちばん前に置いた。', 'You moved the smallest one\nto the very front.')),
  ], when: (s) => _is(s, Spot.shelf, 2) && s.titles > 0),
  // 車庫
  Life('car_wash', 'car', 'day', [
    (_n, const Say('洗ったばかりの車に、\nもう鳥が来ている。', 'You just washed the car,\nand a bird has already found it.')),
    (_n, const Say('助手席の下から、\nなくしたと思っていたボールが出てきた。', 'Under the passenger seat\nyou find a ball you thought was lost.')),
  ], when: (s) => s.car != null),
  Life('car_night', 'car', 'night', [
    (_n, const Say('負けて帰った夜は、\nしばらく車から降りられない。', 'On nights you come home beaten,\nit takes a while to get out of the car.')),
    (_n, const Say('エンジンを止めると、\n静かすぎて、もう一度かけた。', 'You turn off the engine.\nIt is too quiet, so you start it again.')),
  ], when: (s) => s.car != null),

  // ---- ふたり ----
  Life('car_two', 'car', 'dusk', [
    (Voice.love, const Say('どこに行くか、決めないで出かけよう。', 'Let us just drive, and not decide where.')),
    (_n, const Say('決めなかったのに、\n着いたのは、いつもの海だった。', 'You did not decide,\nand still ended up at the usual beach.')),
  ], mate: 'car', when: (s) => s.car != null),
  Life('side', 'sit', 'dusk', [
    (Voice.love, const Say('今日は、どこにも行かない日だね。', 'Today is a stay-home day, then.')),
    (_n, const Say('{n}は返事を待たずに、\n肩に頭をのせた。', '{n} does not wait for an answer,\nand rests against your shoulder.')),
  ], mate: 'sit', when: (s) => s.set[Spot.sofa.index] > 0),
  Life('bench', 'sit', 'dusk', [
    (Voice.love, const Say('このいす、2人だとせまいね。', 'This bench is too small for two.')),
    (_n, const Say('そう言いながら、\n{n}は新しいいすを買おうとは言わない。', '{n} says so every time,\nand never suggests buying another.')),
  ], mate: 'tHips', when: (s) => _is(s, Spot.sofa, 0)),
  Life('sky', 'window', 'dusk', [
    (Voice.love, const Say('さっきと、もう色がちがう。', 'It has already changed color.')),
    (_n, const Say('空が暗くなるまで、\n2人とも、動かなかった。', 'Neither of you moved\nuntil the sky went dark.')),
  ], mate: 'window'),
  Life('hush', 'doze', 'day', [
    (_n, const Say('{n}が、足音を立てずに歩いている。', '{n} is walking without a sound.')),
    (Voice.love, const Say('……寝てていいよ。\n次の飛行機は、あさってだから。', '...Sleep.\nYour next flight is not until the day after tomorrow.')),
  ], mate: 'tHips'),
  Life('talk', 'hold', 'night', [
    (Voice.love, const Say('それで、そのとき何て言ったの？', 'And then? What did you say?')),
    (_n, const Say('負けた試合の話なのに、\n2人で笑っていた。', 'It was a story about a match you lost,\nand you were both laughing.')),
  ], mate: 'tOpen'),
  Life('picnic', 'floor', 'day', [
    (Voice.love, const Say('外は雨だから、床でピクニック。', 'It is raining out, so: a picnic on the floor.')),
    (_n, const Say('サンドイッチの半分が、\nいつのまにか無くなっていた。', 'Half the sandwiches\nhad somehow disappeared.')),
  ], mate: 'floor'),
  Life('listen', 'strum', 'dusk', [
    (Voice.love, const Say('あ、今のところ、好き。', 'Oh, I like that bit.')),
    (_n, const Say('まちがえた所だった。\nもう一度、同じようにまちがえた。', 'It was a mistake.\nYou made it again, on purpose.')),
  ], mate: 'tNeck', when: (s) => _is(s, Spot.hobby, _guitar)),
  Life('cup2', 'hold', 'day', [
    (Voice.love, const Say('今日のは、店の味だ。', 'This one tastes like a real café.')),
    (_n, const Say('おかわりは、3杯目だった。', 'It was the third cup.')),
  ], mate: 'sit', when: (s) => _is(s, Spot.hobby, _coffee)),
  Life('pose', 'snap', 'day', [
    (Voice.love, const Say('こっちじゃなくて、外を撮りなよ。', 'Not me. The view is out there.')),
    (_n, const Say('かしゃ。\n外は、写っていない。', 'Click.\nThe view is not in the picture.')),
  ], mate: 'tCross', when: (s) => _is(s, Spot.hobby, _camera)),
  Life('aki_bread', 'hold', 'day', [
    (Voice.love, const Say('焼きたて。\n端っこ、食べる？', 'Fresh out of the oven.\nWant the crusty end?')),
    (_n, const Say('端っこは、いつも2つある。\nそういう形に、焼いてあるらしい。', 'There are always two crusty ends.\nApparently it is baked that way.')),
  ], mate: 'tOpen', when: (s) => s.love == Who.aki),
  Life('aki_early', 'doze', 'night', [
    (Voice.love, const Say('もう、店に下りるね。\n……3時だよ。寝てて。', 'I am heading down to the shop.\n...It is three. Go back to sleep.')),
    (_n, const Say('毛布が1枚、増えていた。', 'There is one more blanket on you now.')),
  ], mate: 'tHips', when: (s) => s.love == Who.aki && s.house == House.hers),
  Life('claire_words', 'read', 'dusk', [
    (Voice.love, const Say('その言葉、辞書には無いんです。\n……私が、今つくりました。', 'You will not find that word in a dictionary.\n...I just made it up.')),
    (_n, const Say('2人の間だけで通じる言葉が、\nもう12個ある。', 'There are twelve words now\nthat only the two of you understand.')),
  ], mate: 'tChest', when: (s) => s.love == Who.claire),
  Life('claire_keys', 'window', 'night', [
    (Voice.love, const Say('鍵が、2本とも掛かっています。\nめずらしい日ですね。', 'Both keys are on the hook.\nA rare day.')),
    (_n, const Say('2人とも家にいるのは、\n今月、これが初めてだった。', 'It was the first time this month\nthat you were both home.')),
  ], mate: 'window', when: (s) => s.love == Who.claire),
  Life('frida_paint', 'sit', 'dusk', [
    (Voice.love, const Say('動かないで。\n……今、いい顔してる。', 'Do not move.\n...You have a good face on right now.')),
    (_n, const Say('のぞいたら、\n描いていたのは海だった。', 'You sneaked a look.\nIt was a painting of the sea.')),
  ], mate: 'brush', when: (s) => s.love == Who.frida),
  Life('frida_color', 'hold', 'day', [
    (Voice.love, const Say('朝の色って、毎日ちがうんだよ。\n知ってた？', 'Morning is a different color every day.\nDid you know?')),
    (_n, const Say('シャツのそでに、\n今日の朝が、少し付いた。', 'A little of this morning\nended up on your sleeve.')),
  ], mate: 'brush', when: (s) => s.love == Who.frida),

  // ---- 子どもと ----
  Life('swing', 'sit', 'day', [
    (Voice.kid, const Say('みて！\nいまの、入ったよね！？', 'Look!\nThat was in, right!?')),
    (Voice.love, const Say('握り方が、あなたと同じ。\n教えてないのにね。', 'Same grip as yours.\nAnd nobody taught it.')),
  ], mate: 'tHips', kid: 'fore', when: (s) => s.kidAge >= 4),
  Life('court', 'hold', 'day', [
    (Voice.kid, const Say('ここ、コートだから！\nくつは、ぬいでね！', 'This is a court!\nNo shoes!')),
    (_n, const Say('線の上だけを歩いて、\n台所へ行くことになった。', 'You had to walk to the kitchen\non the lines only.')),
  ], mate: 'tOpen', kid: 'fore', when: (s) => s.kidAge >= 4 && _is(s, Spot.rug, 2)),
  Life('draw', 'read', 'dusk', [
    (Voice.kid, const Say('これがパパとママで、\nこれが、ボール！', 'This is Mommy and Daddy,\nand this is a ball!')),
    (_n, const Say('ボールが、いちばん大きかった。', 'The ball was the biggest of all.')),
  ], mate: 'tHips', kid: 'floor'),
  Life('three', 'window', 'dusk', [
    (Voice.kid, const Say('つぎの試合、あっち？', 'Is your next match that way?')),
    (_n, const Say('指さした先は、\n次の町と、ちょうど反対だった。', 'The little finger was pointing\nexactly the wrong way.')),
  ], mate: 'window', kid: 'window'),
  Life('mess', 'floor', 'day', [
    (Voice.love, const Say('3人とも、片づける気がないね。', 'Not one of us is going to tidy this up.')),
    (_n, const Say('世界を回る人の、\nいちばん遠くて近い場所。', 'You go around the world,\nand this square of floor is the best of it.')),
  ], mate: 'floor', kid: 'floor'),
  Life('lull', 'strum', 'night', [
    (Voice.kid, const Say('もういっかい！', 'Again!')),
    (_n, const Say('弾ける曲は、1つしかない。\n今夜、7回目だ。', 'You only know one song.\nThis is the seventh time tonight.')),
  ], mate: 'tHips', kid: 'floor', when: (s) => _is(s, Spot.hobby, _guitar)),
  Life('nap', 'doze', 'day', [
    (Voice.kid, const Say('……おきてる？\nねえ、おきてる？', '...Are you awake?\nHey. Are you awake?')),
    (_n, const Say('目を閉じたまま、\n笑うのをこらえている。', 'You keep your eyes shut\nand try not to laugh.')),
  ], mate: 'tHips', kid: 'tPump'),
  Life('trophy', 'sit', 'dusk', [
    (Voice.kid, const Say('いちばん大きいの、ちょうだい！', 'Can I have the biggest one!')),
    (_n, const Say('「自分で取りにいくものだよ」と言ったら、\n棚によじ登りはじめた。', '"You have to go and win it yourself," you say.\nThe climbing starts at once.')),
  ], mate: 'tCross', kid: 'tPump', when: (s) => s.set[Spot.shelf.index] > 0 && s.titles > 0),
  Life('car_kid', 'car', 'day', [
    (Voice.kid, const Say('ぼーしかぶった！\nおみずもった！　しゅっぱつ！', 'Hat on!\nWater ready! Let us go!')),
    (Voice.love, const Say('まだ、朝の5時だよ。', 'It is five in the morning.')),
  ], mate: 'car', kid: 'car', when: (s) => s.car != null),
  Life('tall', 'hold', 'dusk', [
    (Voice.kid, const Say('きょうね、一回も、まけなかった！', 'I did not lose even once today!')),
    (Voice.love, const Say('壁が相手だけどね。', 'The opponent was a wall, mind you.')),
  ], mate: 'tOpen', kid: 'tPump', when: (s) => s.kidAge >= 6),
];

/// 敬語で話すクレアの言い方。3人に共通の一瞬だけに要る。
const politely = {
  'side': '今日は、どこにも行かない日ですね。',
  'bench': 'このいす、2人だとせまいですね。',
  'sky': 'さっきと、もう色がちがいます。',
  'hush': '……寝ていてください。\n次の飛行機は、あさってですから。',
  'talk': 'それで、そのとき何と言ったんですか？',
  'picnic': '外は雨ですから、床でピクニックです。',
  'listen': 'あ、今のところ、好きです。',
  'cup2': '今日のは、お店の味です。',
  'pose': 'こちらではなくて、外を撮ってください。',
  'swing': '握り方が、あなたと同じです。\n教えていないのに。',
  'mess': '3人とも、片づける気がありませんね。',
  'tall': '壁が相手でしたけどね。',
  'car_two': 'どこに行くか、決めないで出かけましょう。',
  'car_kid': 'まだ、朝の5時ですよ。',
};

/// 一瞬の [at] 番目の文。
String lifeLine(Season s, Life l, int at) {
  final (v, say) = l.says[at];
  final w = s.love;
  if (w == null) return '$say';
  final ja = v == Voice.love && w == Who.claire ? politely[l.id] : null;
  return s.voice(w, ja == null ? say : Say(ja, say.en));
}

/// いま見える一瞬。同じ回のうちは変わらず、まだ見ていないものから出る。
Life lifeOf(Season s) {
  final all = [for (final l in lives) if (l.fits(s)) l];
  if (s.lifeAt == s.now) {
    for (final l in all) {
      if (l.id == s.lifeId) return l;
    }
  }
  final fresh = [for (final l in all) if (!s.lifeSeen.contains(l.id)) l], pool = fresh.isEmpty ? all : fresh;
  return pool[Random(s.now * 97 + s.roster.seed % 1000).nextInt(pool.length)];
}
