import '../l10n.dart';
import 'season.dart';

/// コーチ3人の、本人の物語。1人4場面で、あいだは2年以上あく。別れたあとは、続きが手紙（[letters]）で届く。
/// 強さ・調子・勝率には効かない。`id` は保存に使うので変えない。
String taleId(Coach c, int n) => '${c.name}_tale$n';

/// 話せる年齢の目安。
const taleAges = [20, 23, 27, 31];

/// いま続きが来てよい番号（1〜4）。無ければ null。会話でも手紙でも、同じ番号を1つ進める。
int? taleNext(Season s, Coach c) {
  // 1年に1つまで。同じ人の話は、2年以上あける
  if (s.junior || s.taleYears.containsValue(s.year) || s.year < (s.taleYears[c.name] ?? -9) + 2) return null;
  final n = [1, 2, 3, 4].where((n) => !s.told.contains(taleId(c, n))).firstOrNull;
  return n == null || s.age < taleAges[n - 1] ? null : n;
}

const _wide = 'wide', _mid = 'mid', _close = 'close';
const _hips = 'tHips', _cross = 'tCross', _open = 'tOpen', _pump = 'tPump', _neck = 'tNeck', _chest = 'tChest';
const _focus = 'focus', _joy = 'joy', _warm = 'warm', _worry = 'worry', _surprise = 'surprise', _regret = 'regret';

Talk _tale(Coach c, int n, Place at, List<Line> lines, List<Reply> replies) =>
    Talk(taleId(c, n), Who.coach, at, (s) => taleNext(s, c) == n && (n > 1 || s.told.contains('${c.name}_past')), lines, replies, coach: c);

final tales = <Talk>[
  // ---- ミラ。あのマッチポイントの、続き ----
  _tale(Coach.mira, 1, Place.locker, const [
    Line('あっ。……ノートから、落ちたわね。', 'Oh. ...That fell out of my notebook.', _neck, _surprise, _wide),
    Line('葉書よ。毎年、春に1枚。\n書いてあるのは、数字だけ。', 'A postcard. One every spring.\nNothing on it but a score.', _hips, _warm, _mid, 0, '30-40'),
    Line('差出人は、わかってる。\nあのマッチポイントの、むこう側にいた人。', 'I know who sends them.\nThe one on the other side of that match point.', _cross, _worry, _close),
  ], const [
    Reply(Say('返事は、出したんですか', 'Did you ever write back?'), 1, [
      Line('1度も。……なんて書けばいいか、\nそれだけは、読めないの。', 'Never. ...What to write.\nThat is the one thing I cannot read.', _neck, _worry, _close),
    ]),
    Reply(Say('何も、聞きません', 'I will not ask'), 1, [
      Line('ありがとう。……でも、もう見たでしょう。\n忘れなくていいわ。', 'Thank you. ...But you have seen it now.\nYou do not have to forget.', _hips, _warm),
    ]),
  ]),
  _tale(Coach.mira, 2, Place.court, const [
    Line('少し、付き合って。\nサーブを1本、打ってほしいの。', 'Give me a minute.\nI want you to hit me one serve.', _open, _focus, _wide),
    Line('外側の、ラインの上。\n……あの日と、同じ所に。', 'Out wide, on the line.\n...The same spot as that day.', _cross, _focus),
    Line('（あなたが打った球は、ミラの横を抜けた）\n……半歩。今、半歩動いたわ。', '(Your serve went past her.)\n...Half a step. I moved half a step.', _neck, _surprise, _close),
  ], const [
    Reply(Say('もう1本、打ちましょうか', 'Shall I hit another?'), 1, [
      Line('いいえ。今日は、半歩で帰る。\n……明日も、来るけれど。', 'No. Half a step is enough for today.\n...I will be back tomorrow, though.', _hips, _warm),
    ]),
    Reply(Say('半歩でも、動きました', 'Half a step is still moving'), 1, [
      Line('……そうね。「読めたら、次は動く番」。\nあなたに言っておいて、わたしが座っていたわ。', '...Yes. "Once you have read it, move."\nI told you that, and stayed in my chair.', _chest, _warm, _close),
    ]),
  ]),
  _tale(Coach.mira, 3, Place.phone, const [
    Line('もしもし。……今、葉書の住所の前にいるの。', 'Hello? ...I am standing at the address on the postcards.', _hips, _worry, _wide),
    Line('呼び鈴に、指がとどかない。\nおかしいでしょう。目の前なのに。', 'My finger will not reach the bell.\nSilly, is it not? It is right there.', _hips, _worry),
  ], const [
    Reply(Say('読めたら、次は動く番です', 'You have read it. Now move'), 1, [
      Line('……それ、わたしの言葉でしょう。', '...Those are my words.', _hips, _surprise, _close),
      Line('……押したわ。足音がする。\n切るわね。', '...I rang it. I hear footsteps.\nI have to go.', _hips, _warm, _close),
    ]),
    Reply(Say('切らずに、待っています', 'I will stay on the line'), 1, [
      Line('……ええ。つないだままで、いて。', '...Yes. Stay on.', _hips, _warm, _close),
      Line('押したわ。……犬がいる。\n犬は、読めなかった。', 'I rang it. ...There is a dog.\nI did not read the dog.', _hips, _joy, _close),
    ]),
  ]),
  _tale(Coach.mira, 4, Place.court, const [
    Line('30-40から、打ち直してきたの。あの人と。\n2人とも、ひざが鳴ったわ。', 'We played it again, the two of us. From 30-40.\nOur knees creaked, both of us.', _open, _joy, _wide),
    Line('サーブは、外側。あの日と同じ。\n……今度は、動けた。', 'The serve came out wide. Same as that day.\n...This time, I moved.', _chest, _focus),
  ], const [
    Reply(Say('それで、どうなったんですか', 'And then?'), 1, [
      Line('返したわ。……ネットに。', 'I got it back. ...Into the net.', _neck, _surprise, _close),
      Line('だから、まだ終わっていないの。\n今年の葉書は、わたしが出したわ。', 'So it is not over yet.\nThis year, I sent the postcard.', _hips, _joy, _mid, 0, 'デュース'),
    ]),
    Reply(Say('勝ったんですね', 'So you won'), 1, [
      Line('いいえ。ネットにかけたの。\n……でも、負けてもいないのよ。', 'No. I hit the net.\n...But I have not lost, either.', _hips, _joy, _close),
      Line('今年の葉書は、わたしが出したわ。', 'This year, I sent the postcard.', _hips, _warm, _mid, 0, 'デュース'),
    ]),
  ]),

  // ---- ダンテ。離れて暮らす娘が、テニスを始める ----
  _tale(Coach.dante, 1, Place.court, const [
    Line('……ああ、この写真か。娘だ。\n離れて暮らしてる。もう、ずっとな。', '...Oh, this photo? My daughter.\nWe live apart. We have for a long time.', _neck, _warm, _wide),
    Line('昨日、母親から電話が来た。\nあいつ、テニスを始めたらしい。', 'Her mother called yesterday.\nIt seems she has taken up tennis.', _hips, _surprise),
    Line('「お父さんには言わないで」って、\n言ったそうだ。', '"Do not tell Dad," she said.\nThat is what I heard.', _cross, _worry, _close),
  ], const [
    Reply(Say('会いに行かないんですか', 'Why not go and see her?'), 1, [
      Line('……ひざをやったとき、おれは走って逃げた。\n課題からも、あの家からもだ。', '...When my knee went, I ran away.\nFrom my flaw. From that house, too.', _neck, _regret, _close),
    ]),
    Reply(Say('お父さんのせい、かもしれませんね', 'Maybe she got it from you'), 1, [
      Line('ははっ！　……そうか？\nそう思うか？　もう1回言え。', 'Ha! ...You think so?\nYou really think so? Say it again.', _pump, _joy),
    ]),
  ]),
  _tale(Coach.dante, 2, Place.court, const [
    Line('夜中に、娘から電話が来た。\n初めての試合で、負けたってな。', 'My daughter called in the middle of the night.\nShe had lost her first match.', _open, _surprise, _wide),
    Line('走れ！　……って、\nのどまで出かかった。', '"Run!" ...It was right here,\non the tip of my tongue.', _pump, _focus),
    Line('でも、あいつ、泣いてたんだ。\nなんて言えばよかった？', 'But she was crying.\nWhat should I have said?', _neck, _worry, _close),
  ], const [
    Reply(Say('何も言わず、聞いていればいい', 'Say nothing. Just listen'), 1, [
      Line('……そうした。1時間だ。\nおれの一生で、いちばん静かな1時間だった。', '...I did. For an hour.\nThe quietest hour of my life.', _chest, _warm, _close),
    ]),
    Reply(Say('こっちが負けた日は、どうしてくれましたか', 'What did you do when I lost?'), 1, [
      Line('隣で、走った。……そうか。\nあいつの隣は、ちょっと遠いな。', 'I ran beside you. ...I see.\nHer side is a little far from here.', _neck, _warm, _close),
      Line('次の休み、汽車の時刻を調べてみる。', 'I will look up the trains, next day off.', _hips, _focus),
    ]),
  ]),
  _tale(Coach.dante, 3, Place.phone, const [
    Line('……もしもし。小さい声で話してる。\nわかるか？　これでもだ。', '...Hello. I am whispering.\nCan you tell? This is a whisper.', _hips, _worry, _wide),
    Line('娘の試合だ。木のかげにいる。\n見に来たとは、言ってない。', 'It is her match. I am behind a tree.\nShe does not know I came.', _hips, _focus),
    Line('……今、足が止まった。\nあれは、おれの止まり方だ。', '...Her feet just stopped.\nThat is how mine used to stop.', _hips, _worry, _close),
  ], const [
    Reply(Say('いつもの声で、呼べばいい', 'Use your real voice'), 1, [
      Line('…………足だ！　足が動けば、心も動く！！', '............Your feet! Move your feet, and your heart will follow!!', _hips, _focus, _close),
      Line('……見つかった。こっちに来る。\n怒って……いや、笑ってるぞ！', '...She saw me. She is coming.\nShe is angry... no. She is laughing!', _hips, _joy, _close),
    ]),
    Reply(Say('木のかげから、出てください', 'Step out from behind the tree'), 1, [
      Line('……ひざが、ふるえてる。\n決勝より、ひどい。', '...My knees are shaking.\nWorse than any final.', _hips, _worry, _close),
      Line('出たぞ。……手を、振ってる。\nあいつが、おれに。', 'I am out. ...She is waving.\nAt me.', _hips, _warm, _close),
    ]),
  ]),
  _tale(Coach.dante, 4, Place.court, const [
    Line('昨日、娘と打った。初めてだ。\n……3球目で、「うるさい」と言われた！', 'I hit with my daughter yesterday. The first time.\n...By the third ball, she said I was too loud!', _open, _joy, _wide),
    Line('それで、聞かれたんだ。\n「なんで、いなくなったの」って。', 'And then she asked.\n"Why did you leave?"', _neck, _worry, _close),
  ], const [
    Reply(Say('なんて、答えたんですか', 'What did you tell her?'), 1, [
      Line('ひざのせいだと、ずっと言ってきた。\n……ちがう。こわかったんだ、とな。', 'I always blamed the knee.\n...No, I told her. I was scared.', _chest, _regret, _close),
      Line('そしたら、あいつ、球を1つよこした。\n「じゃあ、もう1球」だと。', 'She just handed me a ball.\n"One more, then," she said.', _hips, _warm, _close),
    ]),
    Reply(Say('……逃げませんでしたか', '...Did you run?'), 1, [
      Line('ひざが痛くて、走れなかった！\n……うそだ。逃げたくなかった。', 'My knee hurt too much to run!\n...A lie. I did not want to.', _pump, _joy),
      Line('来月も行く。汽車の切符は、もう買った。', 'I am going again next month. I have the ticket.', _chest, _warm, _close),
    ]),
  ]),

  // ---- ユナ。見いだした選手が、早くにやめていた ----
  _tale(Coach.yuna, 1, Place.locker, const [
    Line('あ、その箱は開けないで。\n……古い記録。リノっていう子の。', 'Oh, do not open that box.\n...Old data. A kid called Lino.', _neck, _surprise, _wide),
    Line('変な打ち方でね。だれも見てなかった。\nわたしが、最初に見つけたの。', 'Such a strange stroke. Nobody was looking.\nI was the first to notice.', _open, _warm),
    Line('19歳で、やめちゃった。\n理由は、数字のどこにもなかった。', 'Quit at 19.\nThe reason was nowhere in the numbers.', _cross, _worry, _close),
  ], const [
    Reply(Say('自分のせいだと、思ってる？', 'Do you think it was your fault?'), 1, [
      Line('……「変なままでいい」って言ったの、\nわたしだから。', '..."Stay strange," someone told Lino.\nThat was me.', _neck, _regret, _close),
    ]),
    Reply(Say('箱は、このままにしておきます', 'I will leave the box alone'), 1, [
      Line('ありがと。……捨てられないんだよね。\n計算は、終わってるのに。', 'Thanks. ...I cannot throw it away.\nEven though the math is all done.', _hips, _warm),
    ]),
  ]),
  _tale(Coach.yuna, 2, Place.court, const [
    Line('箱、開けたよ。……ひと晩、見てた。', 'I opened the box. ...I was up all night.', _hips, _focus, _wide),
    Line('最後の1か月ね、数字は全部よかったの。\nサーブも、足も。', 'That last month, every number was good.\nThe serve. The feet. All of it.', _cross, _surprise),
    Line('1つだけ、測ってなかった。\n……打つのが、楽しいかどうか。', 'There was one thing I never measured.\n...Whether it was any fun.', _neck, _worry, _close),
  ], const [
    Reply(Say('楽しいです。今日も', 'It is fun for me. Today, too'), 1, [
      Line('……えへへ。それ、書いとく。\n単位は、なし。', '...Heh. I am writing that down.\nNo units.', _chest, _joy, _close),
    ]),
    Reply(Say('本人に、聞いてみたら？', 'Why not ask Lino?'), 1, [
      Line('え。……計算じゃなくて？\n……そっか。聞けば、いいのか。', 'What? ...Not calculate it?\n...Oh. I could just ask.', _hips, _surprise, _close),
    ]),
  ]),
  _tale(Coach.yuna, 3, Place.phone, const [
    Line('ねえ、聞いて。リノ、見つけた。\n海のそばの、町のコート。', 'Listen. I found Lino.\nAt a town court by the sea.', _hips, _surprise, _wide),
    Line('子どもに、教えてるの。\n……あの、変な打ち方を。', 'Teaching children.\n...That same strange stroke.', _hips, _warm),
    Line('今、金網のこっち側。\n声、かけていいのかな。', 'I am on this side of the fence.\nIs it all right to say hello?', _hips, _worry, _close),
  ], const [
    Reply(Say('「それ、直さないで」って言えばいい', 'Say: "Do not fix that"'), 1, [
      Line('……言った。言ったら、ふり向いて、\n「左足、2センチ出てる？」だって。', '...I said it. And Lino turned round:\n"Left foot two centimeters out?"', _hips, _joy, _close),
    ]),
    Reply(Say('だめな確率は、どのくらい？', 'What are the odds it goes badly?'), 1, [
      Line('わかんない。出してない。\n……行ってくるね。', 'I do not know. I never worked them out.\n...Here I go.', _hips, _warm, _close),
    ]),
  ]),
  _tale(Coach.yuna, 4, Place.court, const [
    Line('見て、この映像！　リノの生徒、12人。\n全員、打ち方がちがうの！', 'Look at this video! Lino\'s students, twelve of them.\nEvery one hits it differently!', _open, _joy, _wide),
    Line('聞いたよ。なんで、やめたのって。\n「打つより、見つけるほうが好きだった」って。', 'I asked why. The answer:\n"I liked finding players more than playing."', _chest, _warm),
    Line('それ、わたしが見せたやつだ。', 'Lino learned that from me.', _neck, _surprise, _close),
  ], const [
    Reply(Say('もったいなくは、なかったんだね', 'So nothing was wasted'), 1, [
      Line('うん。「もったいないのは1人で十分」って、\n前に言ったでしょ。', 'Right. I once told you\none wasted player was plenty.', _hips, _warm, _close),
      Line('あれ、まちがい。……0人だった。', 'I miscounted. ...It was zero.', _chest, _joy, _close),
    ]),
    Reply(Say('12人の中に、天才はいる？', 'Any geniuses among the twelve?'), 1, [
      Line('12人いるよ。……計算してないけど。', 'Twelve. ...I did not do the math.', _pump, _joy, _close),
    ]),
  ]),
];

/// 別れたあとに届く、続きの手紙。1つ目の話を聞いた人からだけ来る。
const letters = <String, Say>{
  'mira_tale2': Say('コートで、サーブを1本受けました。あの日と同じ、外側のライン。\n球は、横を抜けた。でも、半歩だけ動いたわ。\n「読めたら、次は動く番」。\nあなたに言っておいて、わたしが座っていたのね。',
      'I stood in for one serve today. Out wide, the same line as that day.\nIt went past me. But I moved half a step.\n"Once you have read it, move."\nI told you that, and stayed in my chair.'),
  'mira_tale3': Say('葉書の住所まで、行ってきました。\n呼び鈴の前で、あなたに教えた言葉を、自分に言った。\n押せたわ。それだけ、知らせておきます。',
      'I went to the address on the postcards.\nAt the door, I told myself the words I used to tell you.\nI rang the bell. I only wanted you to know.'),
  'mira_tale4': Say('あの人と、30-40から打ち直しました。\n今度は、動けた。返した球は、ネットにかかったけれど。\n今年の葉書は、わたしが出しました。\n書いたのは「デュース」。まだ、終わっていないの。',
      'We played it again, from 30-40.\nThis time I moved. The ball hit the net, but still.\nThis year, I sent the postcard.\nI wrote "Deuce." It is not over yet.'),
  'dante_tale2': Say('娘から、夜中に電話が来た！　初めての試合で、負けたそうだ。\n走れ、と言いかけて、やめた。泣いていたからだ。\n1時間、だまって聞いた。おれがだぞ。信じられるか？',
      'My daughter called in the middle of the night! She lost her first match.\nI almost told her to run. I did not. She was crying.\nI listened for an hour and said nothing. Me! Can you believe it?'),
  'dante_tale3': Say('娘の試合を、木のかげから見た。\n足が止まった。おれの止まり方と、同じだった。\nがまんできずに、どなったら、見つかった。\n怒られると思ったら、笑っていた。',
      'I watched my daughter play, from behind a tree.\nHer feet stopped, just the way mine used to.\nI could not help it. I shouted, and she found me.\nI thought she would be angry. She was laughing.'),
  'dante_tale4': Say('娘と打った。3球目で「うるさい」と言われた！\nなぜいなくなったのかと、聞かれた。\nこわかったんだ、と言えた。やっとだ。\n来月も行く。おまえも、逃げるなよ！',
      'I hit with my daughter. By the third ball I was "too loud"!\nShe asked why I had left.\nI was scared, I told her. I finally said it.\nI am going again next month. And do not run away, you hear?'),
  'yuna_tale2': Say('あの箱、開けたよ。リノの記録。\n最後の1か月、数字は全部よかったの。\n測っていなかったのは、楽しいかどうかだけ。\nあなたのも、測ってなかった。……どう？　楽しい？',
      'I opened that box. Lino\'s data.\nThat last month, every number was good.\nThe only thing I never measured was whether it was fun.\nI never measured yours, either. ...Well? Is it?'),
  'yuna_tale3': Say('リノを見つけたよ。海のそばの、町のコートで。\n子どもたちに、あの変な打ち方を教えてた。\n「それ、直さないで」って言ったら、ふり向いて、\n「左足、2センチ出てる？」だって。',
      'I found Lino. At a town court by the sea.\nTeaching children that same strange stroke.\n"Do not fix that," I said, and Lino turned round:\n"Left foot two centimeters out?"'),
  'yuna_tale4': Say('リノの生徒、12人。全員、打ち方がちがうの！\nやめたのは、見つけるほうが好きだったからだって。\n「もったいないのは1人で十分」って言ったの、おぼえてる？\n数えまちがい。0人だったよ。',
      'Lino has twelve students. Every one hits it differently!\nLino quit because finding players was more fun than playing.\nRemember I said one wasted player was plenty?\nI miscounted. It was zero.'),
};
