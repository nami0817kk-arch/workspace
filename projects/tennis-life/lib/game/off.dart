import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// オフの過ごし方。効き目は、翌年の始まり方が1つ変わるだけ。能力は上がらない。名前は保存と 3D に使うので変えない（足すのは後ろへ）。
enum Off {
  rest(Say('家で休む', 'Rest at home')),
  trip(Say('南の海へ行く', 'Go to the southern sea')),
  back(Say('地元のコートに帰る', 'Go back to your home court')),
  town(Say('テニスの町へ行く', 'Stay in a tennis town')),
  camp(Say('冬の道を走る', 'Run the winter road')),
  hobby(Say('趣味に打ち込む', 'Lose yourself in a hobby'));

  const Off(this.label);
  final Say label;

  /// 体と気持ちをゆるめる3つ。毎年どれか1つは必ず出る。
  bool get gentle => index < 3;
}

/// オフの1場面。[ask] は札に出る誘い、[says] はその日の2つのひとこと。
///
/// 話す人は、[Who] の名前か、`love`（大切な人）・`kid`（子）・`haru`（町の子）・`star`（10歳下の若手）・`me`。空なら地の文。
/// [mate] は一緒に写る人。文の中の `{n}` はこの人の名前になる。[act] は家の中での動き。
class OffScene {
  const OffScene(this.id, this.off, this.ask, this.says, {this.mate = '', this.kid = false, this.act = '', this.when});

  /// 保存に使う名前。変えない。
  final String id;
  final Off off;
  final String mate, act;
  final bool kid;
  final (String, Say) ask;
  final List<(String, Say)> says;
  final bool Function(Season)? when;

  bool fits(Season s) =>
      switch (mate) { 'love' => s.love != null, 'noa' => s.noaPlays, 'coach' => s.coach != Coach.alone, 'star' => !s.noaPlays, _ => true } &&
      kid == (s.kidAge >= 2 && (off == Off.trip || off == Off.rest)) &&
      (when?.call(s) ?? true);
}

bool _single(Season s) => s.love == null;
bool _aki(Season s) => s.love == Who.aki;
bool _claire(Season s) => s.love == Who.claire;
bool _frida(Season s) => s.love == Who.frida;
bool _notClaire(Season s) => !_claire(s);
bool _small(Season s) => s.kidAge < 7;
bool _big(Season s) => s.kidAge >= 7;
bool _clay(Season s) => s.offSurface == Surface.clay;
bool _grass(Season s) => s.offSurface == Surface.grass;
bool Function(Season) _ages(int from, int to) => (s) => s.age >= from && s.age <= to;
bool Function(Season) _tool(int i) => (s) => s.set[Spot.hobby.index] == i;

/// 町の子ハルは、主人公の16歳下。21歳までは、まだ生まれたばかりで、別の子が来ている。
int haruAge(int age) => age < 22 ? 7 : age - 16;

/// 上にあるものほど先に出る。
final offScenes = <OffScene>[
  // ---- 家で休む ----
  const OffScene('rest_mother1', Off.rest, ('mother', Say('あなたの寝顔、\nしばらく見ていないわ', 'I have not seen you asleep\nin a long time')), [
    ('mother', Say('お昼まで寝てたわよ。\n起こさなかった。えらいでしょう。', 'You slept until noon.\nI did not wake you. Aren\'t I good?')),
    ('', Say('目覚ましの鳴らない朝が、\n3日つづいた。', 'For three days in a row,\nno alarm went off.')),
  ], mate: 'mother', act: 'sit', when: _single),
  const OffScene('rest_mother2', Off.rest, ('mother', Say('今年は、大きいお鍋を買ったの', 'I bought a big pot this year')), [
    ('mother', Say('おかわり、あと2回はあるわよ。\n……3回でもいいけど。', 'There is enough for two more bowls.\n...Three, if you like.')),
    ('', Say('湯気の向こうで、母が笑っている。\nテレビは、だれも見ていない。', 'Mom is laughing behind the steam.\nNobody is watching the TV.')),
  ], mate: 'mother', act: 'hold', when: _single),
  const OffScene('rest_alone', Off.rest, ('trainer', Say('休むのも、仕事だと思えばいい', 'Think of rest as part of the job')), [
    ('', Say('かばんを、開けないまま棚に上げた。\nそれだけで、部屋が広くなった。', 'You put your bag on the shelf, still packed.\nThe room grew bigger at once.')),
    ('', Say('窓の外が暗くなるのを、\n最初から最後まで見ていた。', 'You watched the sky go dark,\nfrom beginning to end.')),
  ], act: 'window', when: _single),
  const OffScene('rest_aki', Off.rest, ('love', Say('店、休みにした。\nあなたも、休みね', 'I closed the shop.\nSo you are closed too')), [
    ('love', Say('休みの日くらい、\n時計、裏返しとこうか。', 'It is a day off.\nLet us turn the clock around.')),
    ('', Say('焼きたてのパンが、\n今日は2人ぶんだけ並んでいる。', 'Fresh bread on the table.\nToday, just enough for two.')),
  ], mate: 'love', act: 'sit', when: _aki),
  const OffScene('rest_claire', Off.rest, ('love', Say('予定表に「何もしない」と\n書いておきました', 'I have written "do nothing"\nin the calendar')), [
    ('love', Say('予定どおり、\n何もしていませんね。すばらしいです。', 'We are doing nothing,\nright on schedule. Excellent.')),
    ('love', Say('この休みに合う言葉を、\n6か国語で探しましたが……ありません。', 'I looked in six languages\nfor a word for this. There is none.')),
  ], mate: 'love', act: 'sit', when: _claire),
  const OffScene('rest_frida', Off.rest, ('love', Say('動かないで。\n1週間くらい', 'Do not move.\nFor about a week')), [
    ('love', Say('休んでる顔、\n描くのむずかしい。', 'Your resting face\nis hard to draw.')),
    ('love', Say('試合の顔は、線が決まってるの。\n今のは……どこも、ほどけてる。', 'Your match face has clear lines.\nThis one... it has all come undone.')),
  ], mate: 'love', act: 'sit', when: _frida),
  const OffScene('rest_kid1', Off.rest, ('kid', Say('きょうも、おうちにいる？\nあしたも？', 'Are you home today?\nTomorrow too?')), [
    ('kid', Say('ねちゃだめ。\nもういっかい、さいしょから！', 'No sleeping!\nAgain, from the start!')),
    ('love', Say('休みの日のほうが、\n{kid}に働かされてるね。', '{kid} works you harder\non your days off.')),
  ], mate: 'love', kid: true, act: 'sit', when: _notClaire),
  const OffScene('rest_kid2', Off.rest, ('love', Say('大そうじは、終わりました。\nあとは、座るだけです', 'The cleaning is done.\nAll that is left is to sit')), [
    ('kid', Say('ねえ、つぎは、\nいつ行っちゃうの？', 'When do you go away again?')),
    ('', Say('1月、と答えるまでに、\n少し時間がかかった。', 'It took you a moment\nto answer: January.')),
  ], mate: 'love', kid: true, act: 'sit', when: _claire),
  const OffScene('rest_kid3', Off.rest, ('kid', Say('ゆき、ふるかな。\nいっしょに見る？', 'Will it snow?\nWant to watch with me?')), [
    ('', Say('3人で窓にはりついて、\n最初のひとひらを待った。', 'The three of you pressed to the window,\nwaiting for the first flake.')),
    ('kid', Say('……ふらないね。\nでも、いい日だね。', '...It is not snowing.\nIt is a good day, though.')),
  ], mate: 'love', kid: true, act: 'window'),

  // ---- 南の海へ行く ----
  const OffScene('trip_alone1', Off.trip, ('trainer', Say('荷物は軽くしていくといい。\nラケットも、だ', 'Pack light.\nThat goes for rackets too')), [
    ('', Say('だれも、自分の名前を呼ばない。\n波の音だけがしている。', 'Nobody calls your name here.\nThere is only the sound of the waves.')),
    ('me', Say('……ラケット、1本だけ持ってきたのは\n内緒にしておこう。', '...I will tell nobody\nthat I packed one racket.')),
  ], when: _single),
  const OffScene('trip_alone2', Off.trip, ('mother', Say('絵はがき、待ってるわね', 'I will be waiting for a postcard')), [
    ('', Say('灯台まで歩いて、戻ってくる。\n1日の予定は、それだけ。', 'Walk to the lighthouse and back.\nThat is the whole plan for the day.')),
    ('', Say('母への絵はがきに「元気」とだけ書いた。\n書いてみると、本当だった。', 'On the postcard to Mom you wrote only "I am well."\nThen you saw that it was true.')),
  ], when: _single),
  const OffScene('trip_alone3', Off.trip, ('trainer', Say('海はいい。\n体より先に、顔がゆるむ', 'The sea is good for you.\nIt loosens the face before the body')), [
    ('', Say('日よけを貸してくれる人が、\n顔を覚えてくれた。', 'The man who rents out the parasols\nhas learned your face.')),
    ('me', Say('選手だとは、\nまだ言っていない。', 'I still have not told him\nwhat I do for a living.')),
  ], when: _single),
  const OffScene('trip_aki1', Off.trip, ('love', Say('海、行こう。\n小麦粉のついてない所', 'Let us go to the sea.\nSomewhere with no flour')), [
    ('love', Say('見て、砂。\n……つい、こねちゃうね。', 'Look at this sand.\n...I cannot help kneading it.')),
    ('love', Say('12歳のとき、約束したよね。\n海、見に行こうって。忘れてたでしょ。', 'We promised, when we were twelve,\nto go and see the sea. You forgot, right?')),
  ], mate: 'love', when: _aki),
  const OffScene('trip_aki2', Off.trip, ('love', Say('海の町のパン、\n食べくらべに行きたい', 'I want to taste\nall the bread in that seaside town')), [
    ('love', Say('負けた。\nこの店のほうが、おいしい。', 'I lost.\nTheir bread is better than mine.')),
    ('love', Say('くやしいから、\n明日も食べに来よう。', 'I am so annoyed.\nLet us come again tomorrow.')),
  ], mate: 'love', when: _aki),
  const OffScene('trip_claire1', Off.trip, ('love', Say('通訳のいらない所へ、\n行きませんか', 'Shall we go somewhere\nthat needs no interpreter?')), [
    ('love', Say('波の言葉は、訳せません。\n今日は、仕事になりませんね。', 'I cannot translate the waves.\nI am no use at all today.')),
    ('love', Say('……砂浜を歩くのは、\n10年ぶりです。', '...I have not walked on a beach\nin ten years.')),
  ], mate: 'love', when: _claire),
  const OffScene('trip_claire2', Off.trip, ('love', Say('帽子を、2つ買いました。\nおそろいです', 'I bought two hats.\nThey match')), [
    ('love', Say('帽子は、風に取られました。\n2つとも、です。', 'The wind took our hats.\nBoth of them.')),
    ('love', Say('笑いすぎて、おなかが痛いです。\n「腹筋の練習」と報告してください。', 'I laughed until it hurt.\nPlease report it as a stomach workout.')),
  ], mate: 'love', when: _claire),
  const OffScene('trip_frida1', Off.trip, ('love', Say('あの青、\nまだ絵の具で作れてないの', 'I still cannot mix\nthat blue')), [
    ('love', Say('球は最後まで追いかけるのに、\nカニからは逃げるんだね。', 'You chase every ball,\nand run away from a crab.')),
    ('love', Say('今日の色、覚えておいて。\n帰ったら、答え合わせするから。', 'Remember today\'s colors.\nWe will check them at home.')),
  ], mate: 'love', when: _frida),
  const OffScene('trip_frida2', Off.trip, ('love', Say('海の絵、1枚足りない。\n取りに行こう', 'One sea picture is missing.\nLet us go and get it')), [
    ('love', Say('足あと、あなたのだけ\n前のほうが深い。', 'Your footprints\nare deeper at the toes.')),
    ('love', Say('休みの日も、\n走りだす前の形なんだ。', 'Even on holiday\nyou stand ready to run.')),
  ], mate: 'love', when: _frida),
  const OffScene('trip_kid1', Off.trip, ('kid', Say('うみ！\nうみは、おっきいコート？', 'The sea!\nIs it a big court?')), [
    ('kid', Say('いまの波、アウト！\nつぎのは、イン！', 'That wave was out!\nThe next one is in!')),
    ('', Say('{n}と顔を見合わせた。\n審判は、たいへんきびしかった。', 'You and {n} looked at each other.\nThe umpire was very strict.')),
  ], mate: 'love', kid: true, when: _small),
  const OffScene('trip_kid3', Off.trip, ('kid', Say('海、今年も行く？\n……べつに、いいけど', 'Are we going to the sea this year?\n...I do not mind')), [
    ('kid', Say('いつまで、選手やるの？\n……ううん。きいただけ。', 'How long will you keep playing?\n...Never mind. Just asking.')),
    ('', Say('{n}が、だまって隣に立った。\n波が、3つ来た。', '{n} came to stand beside you, saying nothing.\nThree waves came in.')),
  ], mate: 'love', kid: true, when: _big),
  const OffScene('trip_kid2', Off.trip, ('kid', Say('こんどは、\nいちばんとおくまで走る！', 'This time I will run\nall the way to the end!')), [
    ('kid', Say('かけっこ！\nよーい……もう、行ってるよ！', 'Race you!\nReady... I already started!')),
    ('', Say('本気で走った。\n{kid}には、それがいちばんうれしい。', 'You ran for real.\nNothing could have pleased {kid} more.')),
  ], mate: 'love', kid: true),

  // ---- 地元のコートに帰る ----
  OffScene('back_kids1', Off.back, const ('mother', Say('コートの子たちが、\n毎日あなたのことを聞くのよ', 'The children at the court\nask about you every day')), const [
    ('haru', Say('ねえ、いまの見た？\nネットのむこうまで行った！', 'Did you see that?\nIt went over the net!')),
    ('mother', Say('あなたも、同じ顔で\nそう言っていたのよ。', 'You used to say that\nwith the very same face.')),
  ], mate: 'mother', when: _ages(18, 21)),
  OffScene('back_kids2', Off.back, const ('mother', Say('ネットの穴、\nあなたのころより大きいわよ', 'The hole in the net\nis bigger than in your day')), const [
    ('haru', Say('プロって、\n毎日テニスしていいの？', 'Do pros get to\nplay tennis every day?')),
    ('me', Say('うん。\n……言われてみると、すごいことだな。', 'Yes.\n...That is amazing, now you say it.')),
  ], mate: 'mother', when: _ages(18, 21)),
  OffScene('back_haru1', Off.back, const ('mother', Say('ハルって子がね、\nあなたのまねばかりしてるの', 'There is a child named Haru\nwho copies everything you do')), const [
    ('haru', Say('ぼく、ハル。\nサーブ、おしえて。', 'I am Haru.\nTeach me to serve.')),
    ('mother', Say('サーブの前のしぐさから、\nまねするのよ。あなたの癖。', 'The copying starts with what\nyou do before you serve. Your habit.')),
  ], mate: 'mother', when: _ages(22, 24)),
  OffScene('back_haru2', Off.back, const ('mother', Say('ハルが、壁打ちの線を\n引き直してくれたの', 'Haru repainted the line\non the practice wall')), const [
    ('haru', Say('線、消えかけてたから。\n……あれ、だれの線？', 'The line was fading.\n...Whose line is it?')),
    ('me', Say('昔、ここで打ってた子の。', 'It belonged to a kid\nwho used to play here.')),
  ], mate: 'mother', when: _ages(25, 27)),
  OffScene('back_haru3', Off.back, const ('mother', Say('ハル、背がのびたわよ。\nもう私に追いつきそう', 'Haru has grown.\nAlmost as tall as me')), const [
    ('haru', Say('試合、全部見ました。\n最後のフォア、まねしてます。', 'I watched all your matches.\nI am copying that last forehand.')),
    ('me', Say('あれは、まねしないほうがいい。\n……もう1回、見せて。', 'You should not copy that one.\n...Show me again.')),
  ], mate: 'mother', when: _ages(28, 31)),
  OffScene('back_haru4', Off.back, const ('mother', Say('ハルがね、\nプロの試験を受けるんですって', 'Haru is going to try out\nfor the pros')), const [
    ('haru', Say('小さいころから、見てきた打ち方です。\n一度も変えていません。', 'I have watched this stroke since I was little.\nI never changed it.')),
    ('me', Say('……次に会うのは、\nネットのむこうかもしれないな。', '...Next time we meet,\nyou may be across the net.')),
  ], mate: 'mother', when: _ages(32, 33)),
  OffScene('back_haru5', Off.back, const ('mother', Say('今年は、ハルのほうが\n先に帰ってきてるわよ', 'This year Haru\ngot home before you')), const [
    ('haru', Say('プロ、1年目。\n3回しか、勝てませんでした。', 'My first year as a pro.\nI only won three times.')),
    ('me', Say('3回も、だよ。\n……球、出すぞ。', 'Three whole times.\n...Come on, I will feed you some balls.')),
  ], mate: 'mother', when: _ages(34, 40)),
  const OffScene('back_any', Off.back, ('mother', Say('帰ってくるなら、\nコートの落ち葉、はいておくわね', 'If you are coming home,\nI will sweep the court')), [
    ('haru', Say('今日は、\n暗くなるまで帰らないからね。', 'I am not going home today\nuntil it is dark.')),
    ('mother', Say('昔は、あなたが\n毎日そう言っていたのよ。', 'You used to say that\nto me every day.')),
  ], mate: 'mother'),

  // ---- テニスの町へ行く ----
  const OffScene('town_clay1', Off.town, ('', Say('{n}が、赤い土の町に宿を取った。\n「靴は、2足」', '{n} booked rooms in a clay town.\n"Bring two pairs of shoes."')), [
    ('', Say('すべって、止まって、打つ。\n靴下まで、赤くなった。', 'Slide, stop, hit.\nEven your socks turned red.')),
    ('', Say('{n}が、ほうきを渡してきた。\nこの町では、打った人が線をはく。', '{n} handed you a broom.\nIn this town, players sweep the lines.')),
  ], mate: 'coach', when: _clay),
  const OffScene('town_clay2', Off.town, ('', Say('{n}は、雨のあとの土を\n見せたいらしい', '{n} wants to show you\nclay after the rain')), [
    ('', Say('雨あがりの土は、重い。\n同じ球が、肩まで弾まない。', 'After the rain the clay is heavy.\nThe same ball will not reach your shoulder.')),
    ('', Say('{n}は、足あとを指さした。\n迷った所だけ、深くなっていた。', '{n} pointed at your footprints.\nThey were deepest where you had hesitated.')),
  ], mate: 'coach', when: _clay),
  const OffScene('town_clay', Off.town, ('trainer', Say('土は、ひざにやさしい。\n今のうちに慣れておこう', 'Clay is kind to the knees.\nGet used to it now')), [
    ('', Say('朝、だれもいない赤い土に、\n最初の足あとをつけた。', 'In the morning you left the first footprints\non the empty red clay.')),
    ('', Say('夕方には、\n足がもう、すべり方を思い出していた。', 'By evening your feet\nhad remembered how to slide.')),
  ], when: _clay),
  const OffScene('town_grass1', Off.town, ('', Say('{n}が、冬でも打てる\n芝の町を見つけてきた', '{n} has found a town\nwith grass courts all winter')), [
    ('', Say('球が、弾まずにすべってくる。\nひざが、先に笑いだした。', 'The ball skids and stays low.\nYour knees were the first to give up.')),
    ('', Say('{n}が、ひざの高さに手を出した。\nここより上で待つな、という印だ。', '{n} held out a hand at knee height.\nIt means: never wait above this.')),
  ], mate: 'coach', when: _grass),
  const OffScene('town_grass2', Off.town, ('', Say('{n}の友だちが、\n芝の世話をして待っている', 'A friend of {n}\nhas the grass ready for you')), [
    ('', Say('刈りたての芝の匂い。\nここの人は、朝5時からコートを世話する。', 'The smell of cut grass.\nHere they start tending the courts at five.')),
    ('', Say('{n}と2人、\nはがれた芝を、手で埋めて帰った。', 'You and {n} filled in\nthe torn grass by hand before leaving.')),
  ], mate: 'coach', when: _grass),
  const OffScene('town_grass', Off.town, ('trainer', Say('芝は、足首で打つ。\n慣れておくといい', 'Grass is played with the ankles.\nGet used to it')), [
    ('', Say('だれもいない芝に、\n球の音だけが低くひびく。', 'On the empty grass there is\nonly the low sound of the ball.')),
    ('', Say('宿の人が、靴の裏の芝を見て笑った。\n「今日も、よく走ったね」', 'The innkeeper saw the grass on your soles.\n"You ran a lot today, too."')),
  ], when: _grass),

  // ---- 冬の道を走る ----
  const OffScene('camp_star1', Off.camp, ('star', Say('朝、いっしょに走ってください。\n聞きたいことが、山ほどあります', 'Please run with me in the morning.\nI have a mountain of questions')), [
    ('star', Say('子どものころ、\n部屋にあなたの写真がありました。', 'When I was little\nI had your photo on my wall.')),
    ('me', Say('……はがしてから、\n勝ちに来いよ。', '...Take it down\nbefore you come to beat me.')),
  ], mate: 'star'),
  const OffScene('camp_star2', Off.camp, ('star', Say('ノアさんの走った道、\n教えてもらえませんか', 'Will you show me\nthe road Noa used to run?')), [
    ('star', Say('負けた次の日って、\n走りますか。寝ますか。', 'The day after a loss,\ndo you run or do you sleep?')),
    ('me', Say('走ってから、寝る。\n……ずっと、それだけだ。', 'Run, then sleep.\n...That is all I have ever known.')),
  ], mate: 'star'),
  const OffScene('camp_noa1', Off.camp, ('noa', Say('朝6時、橋の下。\n遅れたら置いていく', 'Six o\'clock, under the bridge.\nI will not wait')), [
    ('noa', Say('息が上がってるぞ。\n決勝の第3セットは、こんなもんじゃない。', 'You are out of breath.\nA third set in a final is worse than this.')),
    ('me', Say('そっちこそ、\nさっきから話しかけて休んでるだろ。', 'Look who is talking.\nYou only chat so you can rest.')),
  ], mate: 'noa'),
  const OffScene('camp_coach1', Off.camp, ('', Say('{n}の書いた予定表。\n「坂、10本」が、7日ならんでいる', 'The plan {n} wrote:\n"Ten hill runs," seven days in a row')), [
    ('', Say('1本ごとに、{n}が笛を吹く。\n5本目から、自分の息しか聞こえない。', '{n} blows a whistle for every run.\nAfter the fifth you hear only your own breath.')),
    ('', Say('10本目の坂の上で、日がのぼった。\n2人とも、しばらく何も言わなかった。', 'At the top of the tenth climb the sun came up.\nNeither of you spoke for a while.')),
  ], mate: 'coach'),
  const OffScene('camp_noa2', Off.camp, ('noa', Say('橋のむこうの町まで、\n今年は休まずに行く', 'All the way to the next town\nwithout a stop this year')), [
    ('noa', Say('おまえが勝った日、\nおれは夜中に10キロ走った。', 'The day you won,\nI ran ten kilometers in the middle of the night.')),
    ('noa', Say('来年は、\nおまえが眠れない番だ。', 'Next year it will be your turn\nto lie awake.')),
  ], mate: 'noa'),
  const OffScene('camp_coach2', Off.camp, ('', Say('{n}が、走る靴を買ってきた。\n……自分のぶんも', '{n} bought running shoes.\n...A pair for each of you')), [
    ('', Say('{n}の息のほうが、\n先に白く、大きくなった。', '{n}\'s breath was the first\nto turn big and white.')),
    ('', Say('先に行けと、手で合図された。\n橋のむこうで、待っていた。', '{n} waved you on.\nYou waited on the far side of the bridge.')),
  ], mate: 'coach'),
  OffScene('camp_noa3', Off.camp, const ('noa', Say('寒いな。\n……だから行くんだろ', 'It is cold.\n...That is the point')), const [
    ('noa', Say('12歳のとき、\nおまえのサーブが怖かった。', 'When we were twelve\nyour serve scared me.')),
    ('noa', Say('……今のは、忘れろ。\n橋まで競走だ。', '...Forget I said that.\nRace you to the bridge.')),
  ], mate: 'noa', when: _ages(22, 40)),
  OffScene('camp_noa4', Off.camp, const ('noa', Say('まだ走れるか。\n……おれは、走れるうちに走りたい', 'Can you still run?\n...I want to, while I can')), const [
    ('noa', Say('おまえと走る冬も、\nもう何回目だろうな。', 'I wonder how many winters\nwe have run together.')),
    ('noa', Say('数えるなよ。\n数えたら、終わりが見える。', 'Do not count them.\nCount, and you will see the end.')),
  ], mate: 'noa', when: _ages(29, 40)),

  // ---- 趣味に打ち込む ----
  OffScene('hobby_none1', Off.hobby, const ('trainer', Say('テニスの話を、\n1週間しない。できるかい？', 'No tennis talk for a week.\nCan you do it?')), const [
    ('', Say('古本屋で、表紙だけで選んだ本。\n主人公は、負けてばかりいる。', 'A second-hand book, picked by its cover.\nThe hero keeps on losing.')),
    ('', Say('最後の1ページで、勝った。\n声が出た。', 'On the very last page, a win.\nYou cheered out loud.')),
  ], act: 'read', when: _tool(0)),
  OffScene('hobby_none2', Off.hobby, const ('mother', Say('昔のあなたの手紙が出てきたの。\n送っておくわね', 'I found some of your old letters.\nI will send them over')), const [
    ('', Say('10歳の自分からの手紙。\n「せかいで1ばんになってますか」', 'A letter from yourself at ten.\n"Are you the best in the world yet?"')),
    ('me', Say('……もう少し、待ってて。', '...Give me a little more time.')),
  ], act: 'read', when: _tool(0)),
  OffScene('hobby_guitar1', Off.hobby, const ('trainer', Say('ギターの弦、\n新しいのを買っておいた', 'I got you\nnew guitar strings')), const [
    ('', Say('いちばん細い弦が、切れた。\n今日は、だれのせいでもない。', 'The thinnest string snapped.\nToday it is nobody\'s fault.')),
    ('', Say('まちがえた所から、何度でも弾き直せる。\nそれが、うれしかった。', 'You can start again from every mistake.\nThat felt good.')),
  ], act: 'strum', when: _tool(1)),
  OffScene('hobby_guitar2', Off.hobby, const ('mother', Say('あの曲、\n電話で聞かせてくれない？', 'Will you play me that song\nover the phone?')), const [
    ('', Say('電話のむこうで、\n母が小さく歌っていた。', 'On the other end of the line\nMom was singing softly.')),
    ('', Say('負けた夜のために、\n1曲、覚えておくことにした。', 'You decided to keep one song\nfor the nights you lose.')),
  ], act: 'strum', when: _tool(1)),
  OffScene('hobby_camera1', Off.hobby, const ('trainer', Say('コート以外のものを、\n撮ってくるといい', 'Go and photograph\nanything but a court')), const [
    ('', Say('1日で36枚。\n……半分は、よそのコートだった。', 'Thirty-six pictures in a day.\n...Half of them were tennis courts.')),
    ('', Say('残りの半分に、\n猫と、朝の市場が写っている。', 'The other half\nare cats and the morning market.')),
  ], act: 'snap', when: _tool(2)),
  OffScene('hobby_camera2', Off.hobby, const ('mother', Say('写真、1枚送ってね。\n玄関に飾るから', 'Send me a photo.\nI will hang it by the door')), const [
    ('', Say('雪が落ちてくる所を、\n下から撮った。', 'You took a picture\nof the snow falling, from below.')),
    ('', Say('ぶれた1枚を、選んだ。\nいちばん、その日に似ていた。', 'You chose the blurred one.\nIt looked the most like that day.')),
  ], act: 'snap', when: _tool(2)),
  OffScene('hobby_rod1', Off.hobby, const ('trainer', Say('釣りはいい。\n待つ練習になる', 'Try fishing.\nIt teaches you to wait')), const [
    ('', Say('糸を結び直すだけで、\n1時間がすぎた。', 'An hour went by\njust retying the line.')),
    ('', Say('1匹も釣れなかった。\nくやしくないのが、ふしぎだった。', 'Not a single fish.\nThe strange thing was, you did not mind.')),
  ], act: 'mend', when: _tool(3)),
  OffScene('hobby_rod2', Off.hobby, const ('trainer', Say('大きいのを逃がしたそうだな。\n今年は、つかまえよう', 'I hear a big one got away.\nCatch it this year')), const [
    ('', Say('逃がした魚の大きさが、\n話すたびに、少しずつのびていく。', 'The one that got away grows a little\nevery time you tell the story.')),
    ('', Say('今年も、逃げられた。\n「また来年」と、湖に言った。', 'It got away again.\n"Next year, then," you told the lake.')),
  ], act: 'mend', when: _tool(3)),
  OffScene('hobby_books1', Off.hobby, const ('trainer', Say('机の本、\nしおりが動いていないな', 'The bookmark on your desk\nhas not moved')), const [
    ('', Say('3月からはさんだままの、しおり。\nやっと、次のページへ進んだ。', 'The bookmark had not moved since March.\nAt last, the next page.')),
    ('', Say('読み終わるのが惜しくて、\n最後の章だけ、残しておいた。', 'You did not want it to end,\nso you saved the last chapter.')),
  ], act: 'read', when: _tool(4)),
  OffScene('hobby_books2', Off.hobby, const ('mother', Say('あなたが好きだった本、\n見つけたの', 'I found the book\nyou used to love')), const [
    ('', Say('10歳のころの、字の大きい本。\nあのころは、分厚く見えた。', 'A book in large print from when you were ten.\nIt looked so thick back then.')),
    ('', Say('船長は、嵐のたびに歌う。\n……まねして、よく歌っていた。', 'The captain sings in every storm.\n...You used to sing along.')),
  ], act: 'read', when: _tool(4)),
  OffScene('hobby_coffee1', Off.hobby, const ('trainer', Say('豆をひくと、\n気持ちが落ち着くらしい', 'They say grinding beans\ncalms you down')), const [
    ('', Say('1日に6杯、いれた。\n4杯目で、やっと味がそろった。', 'You made six cups in a day.\nThe fourth finally tasted right.')),
    ('', Say('湯を注いで、30秒待つ。\nサーブの前より、長い30秒。', 'Pour, and wait thirty seconds.\nLonger than any wait before a serve.')),
  ], act: 'hold', when: _tool(5)),
  OffScene('hobby_coffee2', Off.hobby, const ('mother', Say('あなたのコーヒー、\n1杯、予約していい？', 'May I book a cup\nof your coffee?')), const [
    ('', Say('母のぶんは、うすく。\n砂糖は、聞かれる前に2つ。', 'Weak, for Mom.\nTwo sugars before she asks.')),
    ('', Say('「お店みたい」と言われて、\n優勝した日より、照れた。', '"Just like a cafe," she said.\nYou blushed more than after a title.')),
  ], act: 'hold', when: _tool(5)),
];

/// 今年がどんな年だったか。似合う過ごし方ほど、札に出やすくなる。
enum YearShape {
  hurt(Say('けがで、休む日の多い年だった', 'A year with too many days lost to injury'), {Off.rest, Off.hobby}),
  title(Say('優勝の写真が、1枚ふえた年だった', 'A year with a title in the album'), {Off.trip, Off.back}),
  hard(Say('苦い負けが続いて、少し疲れた年だった', 'The losses wore you down this year'), {Off.hobby, Off.trip, Off.rest}),
  plain(Say('長い1年が、終わった', 'A long year has come to an end'), {Off.camp, Off.town});

  const YearShape(this.label, this.suits);
  final Say label;
  final Set<Off> suits;
}
