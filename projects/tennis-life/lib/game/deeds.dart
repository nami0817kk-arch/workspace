import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// 成し遂げたこと。1つが、記者の本の1章になる。下にあるものほど大きい。名前は保存に使うので変えない。
///
/// [weight] が1以上のものには異名が付く。いまの異名より重いものを成し遂げたときだけ、呼び名が変わる。
/// 文の中の `{me}` は名字、`{e}` 大会、`{f}` 相手、`{s}` スコア、`{a}` 年齢、`{r}` 順位、`{n}` 数。
enum Deed {
  /// ほかに異名の無い人の本の題。どの人生でも使える。
  road(
      0,
      'cover',
      Say('最後まで見ている人', 'The Last One Watching'),
      Say('{me}の出た大会は、全部で{n}になる。その多くは、名前を聞いても、だれも場所を言えない町で開かれた。', '{me} played {n} tournaments in all. Many were in towns that nobody could point to on a map.'),
      Say('「どこにも、1人はいるんです」', '"There\'s always one, wherever you go."'),
      Say('何が、と聞くと、「最後まで見ている人」と言った。それからわたしは、{me}の試合では客席を数えるようになった。本当だった。どんなに寒い日も、どんなに負けている日も、必ず1人は残っていた。1度だけ、それはわたしだった。',
          'One what, I asked. "Someone who watches to the end." After that I began counting the seats at every {me} match. It was true. However cold the day, however bad the score, one person always stayed. Once, it was me.'),
      Say('', ''),
      nick: Say('旅する人', 'The Traveler'),
      why: Say('{n}の大会を回った', 'Played {n} tournaments'),
      sub: Say('{n}の大会を回った人の話', 'The story of {n} tournaments'),
      end: Say('引退のあと、{me}は、だれかの試合の客席に座っているところを何度か見られている。いつも、最後まで。', 'Since retiring, {me} has been spotted a few times in the stands at other people\'s matches. Always to the very end.'),
      shelf: Say('巻末に、町の名前が小さな字で並んでいる。1つも省かれていない。', 'At the back, the towns are listed in tiny print. Not one is missing.')),
  win(
      0,
      'serve',
      Say('最初のノート', 'The First Notebook'),
      Say('{a}歳の{me}がプロになって初めて勝った日、客席は半分も埋まっていなかった。{e}。わたしはそのすみで、買ったばかりのノートを開いていた。',
          'The day {me}, aged {a}, first won as a pro, the stands weren\'t half full. It was the {e}. I sat in a corner with a notebook I had just bought.'),
      Say('{s}', '{s}'),
      Say('相手は{f}。記者になって最初に書いたスコアが、これである。{me}は握手のあと、相手の忘れたタオルを持って走っていった。わたしはスコアの下に「足が速い」と書いた。ずいぶんあとで、本人に見せた。「タオルを返しただけです」と言われた。',
          'The opponent was {f}. It\'s the first score I ever wrote down as a reporter. After the handshake, {me} ran off with a towel the other player had forgotten. Under the score I wrote: "Fast feet." Years later I showed {me} the page. "I was only returning a towel," came the answer.'),
      Say('客席のすみで、同い年くらいの記者が、あわてて何かを書いていた。', 'In a corner of the stands, a reporter about your age was scribbling something down in a hurry.')),
  lostFinal(
      0,
      'slump',
      Say('ひとまわり小さい皿', 'The Smaller Plate'),
      Say('{e}の決勝で、{me}は{f}に敗れた。準優勝にも、皿がもらえる。優勝の皿より、ひとまわり小さい。', 'In the final of the {e}, {me} lost to {f}. The runner-up gets a plate too. It\'s one size smaller.'),
      Say('{s}', '{s}'),
      Say('帰りの飛行機で、{me}はその皿を機内食に使ったらしい。「ちょうどいい大きさでした」。皿は食器といっしょに下げられ、次の日、ていねいに洗われて届いたという。',
          'On the flight home, {me} is said to have eaten dinner off it. "It was just the right size." The plate was cleared away with the dishes. It arrived the next day, very nicely washed.'),
      Say('準優勝の皿は、優勝の皿より、ひとまわり小さかった。', 'The runner-up plate was one size smaller than the winner\'s.')),
  hundred(
      0,
      'phone',
      Say('3件の電話', 'Three Phone Calls'),
      Say('世界の順位には、見えない線がある。100位より上の選手は、名前で呼ばれる。下の選手は、番号で呼ばれる。{me}は{a}歳の年に、その線を越えた。',
          'There\'s an invisible line in the rankings. Above No. 100, people call you by name. Below it, by number. {me} crossed that line at {a}.'),
      Say('「電話が、3件ありました」', '"You had three calls."'),
      Say('朝、宿の受付でそう言われたそうだ。1件は家から。1件は用具の会社から。最後の1件は、まちがい電話だった。{me}はその相手にもかけ直し、5分話して、おめでとうと言われて切った。',
          'So said the front desk that morning. One was from home. One was from an equipment maker. The last was a wrong number. {me} called that one back as well, talked for five minutes, was congratulated, and hung up.'),
      Say('朝、宿の受付に、電話の伝言が3枚たまっていた。', 'In the morning, three phone messages were waiting for you at the front desk.')),
  cup(
      0,
      'win',
      Say('彫り師の横で', 'Beside the Engraver'),
      Say('{e}の決勝で、{me}は{f}に勝った。{a}歳、プロになって初めての優勝。スコアは{s}。表彰式のあと、{me}の姿が見えなくなった。',
          'In the final of the {e}, {me} beat {f}, {s}. It was a first title as a pro, at {a}. After the ceremony, {me} disappeared.'),
      Say('「ここに、名前を彫るんですか」', '"Is this where my name goes?"'),
      Say('いたのは、優勝の皿に名前を彫る職人の横だった。最初の1字が入ったとき、1度だけ息を止めたという。職人は40年この仕事をしていて、見に来た優勝者は2人目だと言った。1人目の名前は、教えてくれなかった。',
          'We found {me} next to the engraver. At the first letter, I am told, {me} stopped breathing for a moment. The engraver had done the job for forty years, and this was only the second champion who came to watch. I was never told who the first was.'),
      Say('名前を彫る職人の横で、最後の1字まで、ずっと見ていた。', 'You stood beside the engraver and watched until the very last letter.')),
  slam(
      0,
      'fist',
      Say('ポケットのボール', 'The Ball in the Pocket'),
      Say('{a}歳の{me}が{e}で優勝した夜、わたしは原稿を3回書き直した。どれも、うそのように読めたからだ。', 'The night {me} won the {e} at {a}, I rewrote my story three times. Every version read like a lie.'),
      Say('{s}', '{s}'),
      Say('決勝の相手は{f}。勝ったあと、{me}は優勝杯より先に、ボールを1つ拾ってポケットに入れた。何に使うのかと聞いたら、「明日の練習に」と言った。次の朝、本当に使っていた。',
          'The final was against {f}. Before touching the trophy, {me} picked up a ball and put it in a pocket. What for, I asked. "For practice tomorrow." The next morning, there it was, in use.'),
      Say('優勝杯より先に、最後のボールを1つ拾って、ポケットに入れた。', 'Before you touched the trophy, you picked up the last ball and put it in your pocket.')),

  // ---- 小さな異名 ----
  third(
      1,
      'slump',
      Say('氷を倍にする日', 'Twice the Ice'),
      Say('最終セットに入ると、客は座り直す。{me}の試合では、売店がいちばん混んだ。長くなると、みんな知っていたからだ。', 'When a match goes to a final set, people sit up. At a {me} match, they went to buy drinks first. Everyone knew it would be a long one.'),
      Say('「{n}回」', '"{n} times."'),
      Say('最終セットまでもつれて、{me}が勝った数である。ある売店の人は、{me}の出る日だけ、氷を倍にしていた。「負けそうな顔をしてくれるから、よく売れる」。本人に伝えると、「顔の練習はしていません」と真面目に答えた。',
          'That\'s how often {me} won in a final set. One drinks seller ordered double the ice whenever {me} was playing. "That face says it\'s all over. Sells drinks every time." I passed this on. "I don\'t practice the face," {me} said, quite seriously.'),
      Say('最終セットに入ると、客が座り直す。もう、だれも時計を見ない。', 'When the final set begins, the crowd settles back in. Nobody checks the time anymore.'),
      nick: Say('最終セットの人', 'The Third-Setter'),
      why: Say('最終セットまで行って、25回勝つ', 'Won 25 matches in a final set'),
      sub: Say('1対1から先の話', 'What happens after one set all'),
      end: Say('引退の次の年、その売店に新しい飲み物が入った。名前は「最終セット」。とても冷たくて、飲み終わるまでに時間がかかる。', 'The year after, that stand began selling a new drink called the Final Set. It\'s very cold, and it takes a long time to finish.'),
      shelf: Say('しおりは、3つ目の章にはさまっている。', 'The bookmark sits in chapter three.')),
  qualifier(
      1,
      'practice',
      Say('なかなか帰らなかった部屋', 'The Guest Who Would Not Leave'),
      Say('予選に出る選手は、宿を3日分だけ取る。勝てば延ばし、負ければ帰る。{a}歳の{me}は、{e}で、同じ部屋を何度も延ばした。',
          'Players in qualifying book three nights. Win, and you stay on. Lose, and you go home. At the {e}, {me}, aged {a}, kept extending the same room.'),
      Say('「明日も、いてくれよ」', '"Stay another night, will you?"'),
      Say('宿の主人は、サッカーのほかに運動を知らなかった。それでも最後には、宿を閉めて見に来た。その部屋には今、小さな札がかかっている。「{me}が、なかなか帰らなかった部屋」。少しだけ高い。よく埋まるそうだ。',
          'The innkeeper knew no sport but soccer. By the end the inn was shut and the innkeeper was in the stands. The room has a small sign now: "{me} wouldn\'t leave." It costs a little more. I hear it\'s always booked.'),
      Say('宿の主人が、宿代を1日分だけ受け取らなかった。「3日で出るって言っただろう」。', 'The innkeeper wouldn\'t take money for one of the nights. "You told me three days."'),
      nick: Say('予選から来た人', 'The Qualifier'),
      why: Say('予選から、4大大会の本戦で3つ勝つ', 'Came through qualifying and won three main-draw matches at a grand slam'),
      sub: Say('3日分の宿しか取らなかった人の話', 'The story of someone who booked three nights'),
      end: Say('引退のあと、{me}は客としてその宿に泊まった。主人は、今度も3日分しか代金を受け取らなかった。', 'After retiring, {me} went back to that inn as a guest. The innkeeper still charged for only three nights.'),
      shelf: Say('しおりの代わりに、古い宿の鍵がはさまっている。', 'An old room key marks the page.')),
  noa(
      1,
      'rival',
      Say('「次」の日', 'Next Time'),
      Say('{me}は、ノア・ヴァルシュに{n}回続けて負けていた。{n}回目のあと、ノアはわたしに言った。「次も勝つ。だが、楽にはならない」。', '{me} had lost to Noa Valsh {n} times in a row. After the last one, Noa told me: "I\'ll win the next one too. It won\'t be easy."'),
      Say('{s}', '{s}'),
      Say('{e}で、その「次」が来た。{me}の勝ちだった。握手のとき、ノアが何か言い、{me}は笑った。何を言ったのか、2人とも教えてくれない。何度聞いても、わかったのは、食べ物の話だということだけだ。',
          'The next one came at the {e}, and {me} won. At the handshake Noa said something, and {me} laughed. Neither of them will tell me what it was. All I have learned, after years of asking, is that it was about food.'),
      Say('握手のとき、ノアが小さな声で何か言った。思わず、笑ってしまった。', 'At the handshake, Noa muttered something. You laughed before you could stop yourself.'),
      nick: Say('ノアを止めた人', 'The One Who Stopped Noa'),
      why: Say('4回以上続けて負けたあと、ノアに勝つ', 'Beat Noa after four or more losses in a row'),
      sub: Say('負け続けた相手に、勝った日の話', 'The day the losing stopped'),
      end: Say('引退の日、ノアから荷物が届いた。中身は、果物のかごが1つ。札には「次は勝つ」と書いてあった。', 'On the day {me} retired, a parcel came from Noa. Inside was a basket of fruit. The card said: "I\'ll win the next one."'),
      shelf: Say('最後のページの余白に、だれかの字で「次は勝つ」とある。', 'In the margin of the last page, someone has written: "I\'ll win the next one."')),
  almost(
      1,
      'eyes',
      Say('写真の端の人', 'At the Edge of the Photo'),
      Say('決勝で負けた人の名前を、覚えている人は少ない。{me}は、{n}回負けて、覚えられた。', 'Few people remember who lost a final. {me} lost {n} of them, and was remembered.'),
      Say('「この景色なら、よく知っています」', '"I know this view very well."'),
      Say('優勝者の写真には、いつも端に{me}が写っている。ある写真家は、気づくと、そちらにばかりピントを合わせていた。「勝った人は、みんな同じ顔をする。負けて拍手している人の顔は、1つずつ違う」。その写真は、今も仕事場の壁に並んでいる。',
          'In the winners\' photographs, {me} is always there at the edge. One photographer noticed that was where the focus kept landing. "Winners all make the same face. A loser who is clapping never makes the same face twice." The pictures still hang on the studio wall.'),
      Say('優勝した人の写真の端で、だれよりも長く拍手をしていた。', 'At the edge of the winner\'s photo, you clapped longer than anyone.'),
      nick: Say('あと1つの人', 'One Match Away'),
      why: Say('優勝する前に、決勝で3回負ける', 'Lost three finals before winning one'),
      sub: Say('決勝の、もう1人のほうの話', 'The other person in the final'),
      end: Say('写真家の壁には、あとから1枚が足された。引退の日の{me}だ。今度は、まん中に写っている。', 'One more picture was added to that wall: {me}, on the day of retirement. This time, right in the middle.'),
      shelf: Say('表紙の写真では、著者がわざと、まん中にその人を置いている。', 'On the cover, the author has made a point of putting the player in the middle.')),
  home(
      1,
      'home',
      Say('みんな、用事がある', 'Everyone Has an Errand'),
      Say('{me}の町では、地元の大会の日、パン屋が昼で閉まる。床屋も、郵便局の窓口も閉まる。町長に聞くと、そんな決まりはないと言う。', 'In {me}\'s home town, the bakery closes at noon on tournament day. So do the barber and the post office. The mayor says there\'s no such rule.'),
      Say('「みんな、たまたま用事があるんです」', '"Everyone just happens to have an errand."'),
      Say('その用事の席は、朝にはもう埋まっている。{me}は地元の大会で{n}回優勝した。そのたびに、町じゅうの人が「わたしが育てた」と言う。全員の話を合わせると、{me}は子どもの頃、1日に9回おやつを食べていた計算になる。',
          'The seats for that errand are full by morning. {me} won in front of the home crowd {n} times, and each time the whole town said, "I raised that kid." Add up their stories, and {me} ate nine snacks a day as a child.'),
      Say('パン屋も床屋も、昼から閉まっていた。店の人は全員、客席にいた。', 'The bakery and the barber had closed at noon. Everyone who worked there was in the stands.'),
      nick: Say('町の誇り', 'The Pride of the Town'),
      why: Say('地元の大会で2回優勝', 'Won two titles in front of the home crowd'),
      sub: Say('町じゅうが育てたという選手の話', 'The player a whole town claims to have raised'),
      end: Say('今、町の入り口に看板がある。「{me}の町」。その下に小さい字で、「パンもおいしい」と書き足してある。', 'There\'s a sign at the edge of town now: "Home of {me}." Under it, in smaller letters, someone has added: "The bread is good too."'),
      shelf: Say('見返しに、町の人の名前がびっしり書いてある。全員、自分が育てたと書いている。', 'The inside cover is crammed with signatures. Each one claims to have raised the player.')),

  // ---- 大きな異名 ----
  roof(
      2,
      'serve',
      Say('照明を1つ落とす', 'One Light Off'),
      Say('屋内の大会には、風も、雨も、言い訳もない。{me}は、そこで{n}回優勝した。', 'Indoors there is no wind, no rain, and no excuse. {me} won {n} titles there.'),
      Say('「照明を、1つだけ落としてもらえますか」', '"Could you turn off just one light?"'),
      Say('ある会場で、{me}はそう頼んだ。まぶしいのかと係の人が聞くと、違うと言う。「あそこに鳥の巣があるので」。その冬、暖かい天井のすみで、ひなが4羽育った。決勝の日、鳥は1度も鳴かなかった。',
          'That was {me}\'s request at one arena. Too bright, asked the staff? No. "There\'s a nest up there." That winter, four chicks grew up in the warm corner of the roof. On the day of the final, not one of them made a sound.'),
      Say('会場の人が、天井の照明を1つだけ落とした。理由は、2人しか知らない。', 'The staff turned off a single light in the roof. Only two people know why.'),
      nick: Say('屋根の下の主', 'Keeper of the Roof'),
      why: Say('屋内の大会で3回優勝', 'Won three indoor titles'),
      sub: Say('風の吹かないコートの話', 'Stories from courts without wind'),
      end: Say('その会場の天井には、今も巣箱がある。鳥は毎年、大会が終わってから飛んでいく。', 'There\'s still a nesting box in that roof. Every year the birds wait until the tournament is over before they leave.'),
      shelf: Say('小さな羽根が1枚、しおりになっている。', 'A small feather serves as the bookmark.')),
  grass(
      2,
      'volley',
      Say('足音のしない人', 'No Footsteps'),
      Say('芝の季節は、1年のうち数週間しかない。{me}は、そこで{n}回優勝した。ほかの選手が芝に慣れる頃には、もう大会が終わっていた。',
          'The grass season lasts only a few weeks a year. {me} won {n} titles in it. By the time the others got used to the grass, it was over.'),
      Say('「足音がしないんです」', '"You can\'t hear the footsteps."'),
      Say('芝を刈る係の人は、そう言って首をかしげた。{me}の走ったあとだけ、芝があまり減っていない。測ってみたら、本当だった。係の人はその冬、足の運びをまねて、廊下を歩く練習をした。家族には、理由を言えなかったという。',
          'The groundskeeper looked puzzled. Wherever {me} ran, the grass was hardly worn. A tape measure proved it. All that winter the groundskeeper practiced the same steps in the hallway at home, and never told the family why.'),
      Say('芝を刈る係の人が、足あとを測っていた。何度測っても、首をかしげていた。', 'The groundskeeper was measuring your footprints, then measuring them again, looking puzzled.'),
      nick: Say('芝の上の風', 'Wind on the Grass'),
      why: Say('芝の大会で3回優勝', 'Won three titles on grass'),
      sub: Say('1年に数週間だけの季節の話', 'A season only a few weeks long'),
      end: Say('引退の次の年、芝はよく伸びたそうだ。係の人は、{me}がいつも走った所だけ、少し長く刈り残した。', 'The next year the grass grew well, they say. The groundskeeper left it a little longer where {me} used to run.'),
      shelf: Say('芝が1本、押し花のようにはさまっている。まだ少し、緑色だ。', 'A single blade of grass is pressed between the pages. It\'s still faintly green.')),
  saves(
      2,
      'run',
      Say('逃したバス', 'The Missed Bus'),
      Say('わたしは、その試合の終わりを見ていない。相手のマッチポイントで席を立ち、帰りのバスに乗ったからだ。記者として、いちばん恥ずかしい夜である。', 'I didn\'t see how that match ended. At match point against {me}, I left my seat and caught the bus. It\'s my most shameful night as a reporter.'),
      Say('「次も逃すかもしれんな」', '"I may miss the next one too."'),
      Say('バスに乗らなかった老人が、あとでそう話してくれた。負ける1点前から{me}が勝った試合は、{n}ある。老人はそれからも見に行き、バスを9回逃した。帰り道で知り合った人と、今は隣どうしで暮らしている。バス会社には悪いが、いい話だと思う。',
          'So said an old man who had stayed. {n} times, {me} won after being one point from defeat. The old man kept going to watch, and missed nine buses. He now lives next door to someone he met on the walk home. I\'m sorry for the bus company, but I like that story.'),
      Say('出口の近くで、帰りかけた人たちが足を止めた。もう、先に帰る人はいない。', 'Near the exit, the people who were leaving stopped. Nobody goes home early anymore.'),
      nick: Say('終わらない人', 'The Unfinished'),
      why: Say('負ける1点前からの逆転が7度', 'Won seven matches from one point away from defeat'),
      sub: Say('あと1点から先の話', 'What happens after match point'),
      end: Say('引退の日、最終バスは40分遅れて出た。運転手が、客席にいたからだ。', 'On the day {me} retired, the last bus left forty minutes late. The driver was in the stands.'),
      shelf: Say('最後のページのあとに、白い紙が何枚も残っている。まだ続きがあるみたいに。', 'After the last page there are several blank ones, as if there were more to come.')),
  back(
      2,
      'trainer',
      Say('4回の短い記事', 'Four Short Articles'),
      Say('大けがで、{me}はコートからいなくなった。そのあいだ、わたしは4回記事を書いた。4回とも、短かった。', 'A bad injury took {me} away from the court. I wrote four articles in that time. All four were short.'),
      Say('「字が、きれいになりました」', '"My handwriting has improved."'),
      Say('{me}から届いた葉書である。打てないあいだ、世話になった大会の係の人、全員に礼状を書いていたのだ。そして{e}で優勝した。決勝は{s}。表彰式で、司会は名前を言いまちがえて「帰ってきた人」と呼んだ。それが、いちばん正しい名前だった。',
          'That was on a postcard from {me}, who had spent the time writing thank-you notes to everyone who ever worked at a tournament. Then came the {e}, and the title. The final was {s}. At the ceremony the announcer stumbled and said, "The one who came back." It was the most accurate name of all.'),
      Say('表彰式で、司会が名前を言いまちがえた。まちがえたほうの名前に、客席がいっせいに立ち上がった。', 'At the ceremony, the announcer got your name wrong. The whole crowd rose for the wrong one.'),
      nick: Say('帰ってきた人', 'The One Who Came Back'),
      why: Say('大けがのあと、1年以内に優勝', 'Won a title within a year of a serious injury'),
      sub: Say('いなかったあいだと、そのあとの話', 'The time away, and what came after'),
      end: Say('引退のあと、病院の廊下に1枚の写真が飾られた。優勝して腕を上げる{me}だ。リハビリに来た人は、みんなその高さまで、自分の腕を上げてみるそうだ。', 'A photo of {me}, one arm raised after that win, now hangs in a hospital corridor. Everyone who comes for rehab tries raising an arm to the same height.'),
      shelf: Say('本のあいだに、古い礼状が1枚はさまっている。きれいな字だ。', 'An old thank-you note is tucked inside. The handwriting is lovely.')),
  king(
      2,
      'eyes',
      Say('先に探す名前', 'The Name They Looked For First'),
      Say('世界1位の選手は、組み合わせが決まると、まず自分の名前を探す。{me}がいた頃は、違った。先に、{me}の名前を探した。', 'When the draw comes out, the world No. 1 looks for one name first: their own. In {me}\'s day it was different. They looked for {me}.'),
      Say('「嫌な予感がしていた」', '"I had a bad feeling."'),
      Say('{me}に敗れた王者の、試合のあとの言葉である。{me}は、世界1位の選手に{n}度勝った。ほかの選手は、王者に勝とうとして打つ。{me}は、いつもどおりに打った。いつもどおり、の中身を、わたしは何年もかけて見たことになる。',
          'A champion said that after losing to {me}, who did it to a world No. 1 on {n} occasions. Others hit the ball to beat a champion. {me} hit it the way {me} always did. I spent years finding out what "always" meant.'),
      Say('勝ったあなたより、負けた王者のほうに記者が集まった。王者は、「嫌な予感がしていた」と言った。', 'The reporters crowded around the beaten champion, not you. "I had a bad feeling," the champion said.'),
      nick: Say('王様の天敵', 'Bane of Kings'),
      why: Say('世界1位の選手に2度勝つ', 'Beat the world No. 1 twice'),
      sub: Say('王者が、いちばん会いたくなかった人の話', 'The one opponent no champion wanted'),
      end: Say('引退の日、歴代の王者たちから花が届いた。どの札の字も、少しだけ、ほっとしているように見えた。', 'On the day {me} retired, flowers arrived from every former No. 1. The handwriting on the cards looked slightly relieved.'),
      shelf: Say('表紙の王冠が、少しだけ傾いている。', 'The crown on the cover is slightly crooked.')),
  shoes(
      2,
      'shoe',
      Say('売り物ではない3足', 'Not for Sale'),
      Say('土の靴、芝の靴、ハードコートの靴。底の形が、全部違う。{a}歳の年、{me}は、その3足すべてで優勝した。', 'Clay shoes, grass shoes, hard-court shoes. Every sole is different. At {a}, {me} won titles in all three.'),
      Say('「荷物が、重かったです」', '"My bag was heavy."'),
      Say('その年でいちばん大変だったことを聞いた、答えである。靴の職人は、はき終わった3足を引き取って、店の窓に並べた。売り物ではないと書いてあるのに、週に1人は値段を聞くそうだ。',
          'That was the answer when I asked what had been hardest that year. The shoemaker asked for the three worn-out pairs and put them in the shop window. The sign says they aren\'t for sale. Once a week, someone asks the price.'),
      Say('3足目の靴を袋にしまいながら、係の人に言った。「やっと、かばんが軽くなります」。', 'Putting away the third pair of shoes, you told the staff: "At last, a lighter bag."'),
      nick: Say('靴を3足持つ人', 'Three Pairs of Shoes'),
      why: Say('1年のうちに、土・芝・ハードの全部で優勝', 'Won on clay, grass and hard courts in one year'),
      sub: Say('どの地面でも転ばなかった人の話', 'Someone who never slipped, whatever the ground'),
      end: Say('引退の日、{me}は4足目の靴で歩いて帰った。ふつうの、町を歩く靴だった。少し大きかったらしい。', 'On the last day, {me} walked home in a fourth pair. Ordinary shoes, for walking around town. A little too big, I hear.'),
      shelf: Say('靴ひもが1本、しおりになっている。', 'A shoelace serves as the bookmark.')),
  late(
      2,
      'back',
      Say('引き出しの記事', 'The Article in the Drawer'),
      Say('30歳をすぎた選手について、記者が用意しておく記事は1つだけだ。引退の記事である。{me}の分も、わたしは書き終えて、引き出しに入れていた。', 'For a player past thirty, a reporter keeps one article ready: the retirement. I had finished {me}\'s and put it in a drawer.'),
      Say('「世界{r}位」', '"World No. {r}."'),
      Say('{a}歳で、{me}は初めて世界の10人に入った。わたしは引き出しの記事を捨てて、新しく書き始めた。それから、書き直すこと3回。どの記事も、書き終わる前に古くなった。',
          'At {a}, {me} entered the top ten for the first time. I threw the article away and began a new one. I started over three times. Each was out of date before I could finish it.'),
      Say('年下の選手に、秘密を聞かれた。「待っていただけ」と答えたら、メモを取られた。', 'A younger player asked for your secret. "I just waited," you said. They wrote it down.'),
      nick: Say('おそ咲き', 'Late Bloomer'),
      why: Say('30歳をすぎて、初めて世界10位以内へ', 'Reached the top ten for the first time after turning thirty'),
      sub: Say('引退の記事が、間に合わなかった話', 'The retirement story that kept missing its moment'),
      end: Say('引き出しの記事は、結局1度も使わなかった。この本が、その代わりである。', 'I never did use an article from that drawer. This book is here instead.'),
      shelf: Say('裏表紙の内側に、小さな花が描いてある。冬に咲く花だ。', 'A small flower is drawn inside the back cover. It\'s the kind that blooms in winter.')),
  iron(
      2,
      'line',
      Say('箱に入らなかった名前', 'The Name Not in the Box'),
      Say('大会の本部には、けがの届けを入れる箱がある。{me}の名前がその箱に入ったことは、1度もない。', 'Every tournament office has a box for injury withdrawals. {me}\'s name never went into it.'),
      Say('「{n}」', '"{n}"'),
      Say('出た大会の数である。ある日、だれかが客席で、この数字だけを掲げた。意味を知っている人は、始めは少なかった。となりの人に聞き、またとなりに伝わって、試合が終わる頃には、全員が知っていた。点数でも順位でもない数字が呼び名になった選手を、わたしはほかに知らない。',
          'It\'s the number of tournaments played. One day somebody in the crowd held up just that number. At first few people knew what it meant. They asked a neighbor, who asked a neighbor, and by the end of the match everyone knew. I know of no other player nicknamed after a number that was neither a score nor a ranking.'),
      Say('客席で、だれかが数字を1つだけ掲げていた。あなたが出た大会の数だった。', 'Someone in the crowd was holding up a single number. It was how many tournaments you had played.'),
      nick: Say('{n}', 'No. {n}'),
      why: Say('15年続けて、けがで一度も休まない', 'Fifteen years without missing time through injury'),
      sub: Say('1度も休まなかった選手の話', 'The player who was always there'),
      end: Say('わたしは、本のページをこの数に合わせようとした。無理だった。{me}は、本にするには、出すぎている。', 'I tried to make this book exactly that many pages. I couldn\'t. {me} played far too much to fit in a book.'),
      shelf: Say('背表紙には、数字だけ。算数の本とまちがえそうになる。', 'There\'s only a number on the spine. It\'s easy to mistake for a math book.')),
  clay(
      2,
      'win',
      Say('1本のすべった跡', 'One Long Slide'),
      Say('{a}歳の{e}。決勝が始まる前に、わたしは別の選手が優勝した記事を、もう書き終えていた。', 'The {e}, with {me} aged {a}. Before the final even began, I had finished my article. It was about somebody else winning.'),
      Say('{s}', '{s}'),
      Say('相手は{f}。優勝が決まった瞬間、{me}はまず、足もとの土を見た。すべった跡が、長く1本残っていた。次の朝、係の人がその跡をならすのに、いつもの倍の時間をかけたと聞いた。',
          'The opponent was {f}. The moment it was won, {me} looked first at the clay underfoot. There was one long slide mark. I heard that the next morning the groundskeeper took twice as long as usual to smooth it over.'),
      Say('最後の1球のあと、膝も服も、赤く染まっていた。だれも、洗えとは言わなかった。', 'After the last ball, your knees and your shirt were stained red. Nobody told you to wash.'),
      nick: Say('土から来た人', 'The One from the Clay'),
      why: Say('土の4大大会で優勝', 'Won the grand slam on clay'),
      sub: Say('赤い土の上に残った、1本の跡の話', 'One long mark on the red clay'),
      end: Say('あの日の靴は、洗われないまま箱に入っている。開けると、今でも少し、初夏の匂いがする。', 'The shoes from that day are still in a box, unwashed. Open it, and it smells faintly of early summer.'),
      shelf: Say('ページのあいだから、赤い砂がひとつぶ落ちてくる。', 'A grain of red sand falls out from between the pages.')),
  early(
      2,
      'smash',
      Say('来年の予定', 'Planned for Next Year'),
      Say('{a}歳で{e}に優勝した{me}は、表彰式で話すことを用意していなかった。負けると思っていたのではない。来年の予定だと思っていたのだ。', 'When {me} won the {e} at {a}, there was no speech ready. Not because {me} had expected to lose. It had been planned for next year.'),
      Say('「少し、早く着きすぎました」', '"I seem to have arrived early."'),
      Say('客席は大笑いした。優勝杯はそのあと、家の台所に置かれ、しばらく木のさじが立ててあった。ちょうどよい深さだったらしい。わたしも1度、そこからさじを借りて、スープを混ぜた。',
          'The crowd roared. For a while the trophy stood in the kitchen at home, holding wooden spoons. It was just the right depth. I once borrowed a spoon from it myself, to stir the soup.'),
      Say('表彰式で、「少し、早く着きすぎました」と言ったら、客席が大笑いした。', '"I seem to have arrived early," you said at the ceremony. The crowd roared with laughter.'),
      nick: Say('早すぎた人', 'The Early One'),
      why: Say('21歳までに4大大会で優勝', 'Won a grand slam by the age of twenty-one'),
      sub: Say('予定より先に着いてしまった選手の話', 'The player who got there ahead of schedule'),
      end: Say('引退のとき、{me}は言った。「今度は、ちょうどいい時間です」。時計を見ると、約束の5分前だった。', '"This time I\'m right on time," {me} said on retiring. I checked my watch. We were five minutes early.'),
      shelf: Say('背表紙が、となりの本より少しだけ前に出ている。', 'The spine sticks out a little ahead of its neighbors.')),
  stage(
      2,
      'fist',
      Say('3cm伸びる背', 'An Inch Taller'),
      Say('小さなコートの{me}は、ときどき、ふつうの人に見えた。大きな会場に立つと、背が3cm伸びた。測ったわけではない。だが、となりの記者も同じ数字を言った。', 'On a small court, {me} could look like anyone. In a big stadium, {me} grew an inch. I never measured. But the reporter next to me came up with the same figure.'),
      Say('「広いと、よく聞こえるので」', '"I hear better when there\'s space."'),
      Say('何が聞こえるのかと聞くと、「自分の足音」と言った。4大大会の優勝は{n}回。満員の客席の中で、{me}はいつも、それを聞いていたことになる。', 'Hear what, I asked. "My own footsteps." {n} grand slam titles. All that time, with the stands full, that\'s what {me} was listening to.'),
      Say('大きな会場に出ると、背が3cm伸びたように見える。記者たちが、そう話していた。', 'In a big stadium you look an inch taller. The reporters were all saying so.'),
      nick: Say('大舞台の人', 'The Big Stage'),
      why: Say('4大大会で5回優勝', 'Won five grand slams'),
      sub: Say('満員の客席で、足音を聞いていた人の話', 'Listening for footsteps in a full stadium'),
      end: Say('引退の日、{me}は、客が帰ったあとの大きな会場に1人で残った。足音を、最後まで聞いていた。', 'On the last day, {me} stayed behind in the big stadium after the crowd had gone, and listened to those footsteps to the end.'),
      shelf: Say('大きな本だ。棚に入りきらず、横に寝かせてある。', 'It\'s a big book. It doesn\'t fit upright, so it lies on its side.')),

  // ---- いちばん大きな異名 ----
  clayKing(
      3,
      'reach',
      Say('黒板の数字', 'The Number on the Board'),
      Say('数え始めたのは、対戦相手たちだった。ロッカールームの黒板のすみに、だれかが小さく数字を書き、{me}が土で勝つたびに書き直した。', 'It was the opponents who started counting. Somebody wrote a small number in the corner of the locker room board, and changed it each time {me} won on clay.'),
      Say('「{n}」', '"{n}"'),
      Say('それが、いちばん大きな数字になった。連勝が止まった夜、{me}は相手の靴の裏をのぞきこんで、何かをほめた。黒板の数字は、その夜のうちに、だれかが丸で囲んだ。消した者は、いない。',
          'That was as high as it went. The night the streak ended, {me} looked at the soles of the other player\'s shoes and said something kind about them. Before morning, someone had drawn a circle around the number. Nobody has ever wiped it off.'),
      Say('客席は、立ったまま拍手をしていた。放送は、もう名前のほうを呼ばなかった。', 'The crowd stood and clapped. The announcer no longer used your real name.'),
      nick: Say('赤土の主', 'Master of the Red Clay'),
      why: Say('土の大会で20連勝', 'Won 20 matches in a row on clay'),
      sub: Say('土の上で負けなかった日々の記録', 'A record of the days without defeat on clay'),
      end: Say('引退の日、{me}は小さなびんを1つ持って帰った。中身は、赤い土だ。空港で何かと聞かれ、「職場です」と答えたという。', 'On the last day {me} took home a small jar. It was full of red clay. Asked at the airport what it was, {me} said: "My office."'),
      shelf: Say('本のとなりに、赤い土の入った小さなびんが並んでいる。', 'Next to the book stands a small jar of red clay.')),
  throne(
      3,
      'back',
      Say('月曜日の順位表', 'Monday Morning'),
      Say('世界1位になった人は、何人もいる。難しいのは、次の月曜日もそこにいることだ。', 'Plenty of people have been world No. 1. The hard part is still being there next Monday.'),
      Say('「{n}週」', '"{n} weeks."'),
      Say('{me}が1位にいた長さである。わたしはある月曜の朝、順位表を見る{me}を見たことがある。自分の名前は見ていなかった。ずっと下の、100位のあたりを見ていた。「あのへんの人が、いちばん怖いんです。わたしがいた所なので」。',
          'That\'s how long {me} stayed at No. 1. One Monday I caught {me} reading the rankings, though not at the top. {me} was looking far down the page, around No. 100. "Those are the ones who scare me. That\'s where I came from."'),
      Say('月曜の朝、順位表の前で、だれも驚かなくなった。', 'On Monday mornings, nobody looks surprised at the rankings anymore.'),
      nick: Say('王座の人', 'The One on the Throne'),
      why: Say('世界1位で100週', 'Spent 100 weeks at world No. 1'),
      sub: Say('いちばん上にいた、月曜日の話', 'All those Mondays at the top'),
      end: Say('1位でなくなった月曜日、{me}は昼まで寝たという。久しぶりの、朝寝坊だった。', 'The Monday {me} was no longer No. 1, {me} slept until noon. It was the first lie-in for a long time.'),
      shelf: Say('月曜日の話のページにだけ、小さな丸が付いている。', 'Every page about a Monday is marked with a small circle.')),
  four(
      3,
      'cover',
      Say('4つの朝ごはん', 'Four Breakfasts'),
      Say('4大大会は、4つの町で開かれる。空も、コートも、食べ物も違う。全部で優勝した人は、めったにいない。{me}は{a}歳で、その4つ目を取った。', 'The four grand slams are played in four cities. The sky, the courts and the food are all different. Very few people win them all. {me} took the fourth at {a}.'),
      Say('「どこの朝ごはんも、好きでした」', '"I liked breakfast in all of them."'),
      Say('勝てた理由を聞かれて、{me}はそう答えた。冗談だと思い、わたしは4つの町の宿を回って確かめた。本当だった。どの宿の人も、{me}が何を食べたかを覚えていた。どこでも、おかわりをしていた。',
          'That was the answer when I asked how it was done. I thought it was a joke, so I visited the hotels in all four cities. It was true. Everyone there remembered what {me} ate. In every one of them, {me} had asked for seconds.'),
      Say('4つ目の町でも、宿の人は笑って言った。「朝ごはんは、2人分ですね」。', 'In the fourth city too, the hotel staff smiled. "Breakfast for two, then?"'),
      nick: Say('4つの町の王', 'Ruler of Four Cities'),
      why: Say('4大大会を、全部優勝', 'Won all four grand slams'),
      sub: Say('4つの空の下で勝った人の話', 'Winning under four different skies'),
      end: Say('4つの町は、それぞれ{me}に鍵を贈った。4つとも飾り物で、どこも開かない。{me}は、玄関の鍵といっしょに持ち歩いている。', 'Each of the four cities gave {me} a key. They\'re ornaments and open nothing. {me} carries them all on the same ring as the front door key.'),
      shelf: Say('見返しに、4つの町の地図がある。朝ごはんのおいしい店に、印が付いている。', 'Inside the cover are maps of the four cities. The best places for breakfast are marked.'));

  const Deed(this.weight, this.art, this.title, this.before, this.quote, this.after, this.world, {this.nick, this.why, this.sub, this.end, this.shelf});
  final int weight;
  final String art;

  /// 章の題・前半・大きな引用・後半と、成し遂げた日の世の中の様子。
  final Say title, before, quote, after, world;

  /// 異名と付いた理由。あとの3つは、これが最後の異名になったときの副題・結び・本棚での姿。
  final Say? nick, why, sub, end, shelf;
}

/// 大会のあとの、世の中のひとこと（だれが, 何と言ったか）。
const townVoice = (Say('町の人たち', 'The whole town'), Say('わたしが育てた。', 'I raised that kid.'));
const clayVoice = (Say('コートをならす人', 'The groundskeeper'), Say('靴の裏を見せてごらん。ほら、コートの半分を持って帰る気だ。', 'Show me your soles. See? You\'re taking half my court home.'));
const cheerVoices = [
  (Say('客席の子ども', 'A child in the crowd'), Say('サインの字、読めない。でも、うれしい。', 'I can\'t read your signature. I love it.')),
  (Say('会場の係の人', 'A court attendant'), Say('今夜は、鍵をかけるのがもったいないよ。', 'Seems a shame to lock up tonight.')),
  (Say('帰りのバスの運転手', 'The bus driver'), Say('どの席も、あんたの話だ。静かにしてくれとは言えなくてね。', 'Every seat is talking about you. I couldn\'t bring myself to ask for quiet.')),
  (Say('売店の人', 'The drinks seller'), Say('氷まで売り切れたよ。来年も頼む。', 'I even ran out of ice. Come back next year.')),
  (Say('宿の主人', 'The innkeeper'), Say('もう1泊、ただでいい。そのかわり、話を聞かせてくれ。', 'One more night, on the house. But you have to tell me everything.')),
  (Say('客席の老人', 'An old man in the crowd'), Say('50年見てきた。……今日のは、3番目だな。', 'Fifty years I have been watching. ...Today was the third best.')),
  (Say('ボール拾いの子', 'A ball kid'), Say('最後の球、返さなくてもいいですか。', 'Would it be all right if I kept the last ball?')),
  (Say('花屋', 'The florist'), Say('1本も残ってない。みんな、コートに投げちまった。', 'Not a stem left. They threw every one onto the court.')),
  (Say('駅前のパン屋', 'The baker by the station'), Say('今朝だけ、ボールの形に焼いたよ。もう無い。', 'I baked them round like tennis balls this morning. All gone.')),
  (Say('会場の音響係', 'The sound engineer'), Say('あなたの名前、3回も言えた。いい日だ。', 'I got to say your name three times. A good day.')),
  (Say('客席の親子', 'A parent in the stands'), Say('この子、帰り道でずっと素振りしてたの。傘で。', 'My kid practiced swings all the way home. With an umbrella.')),
  (Say('線審だった人', 'A retired line judge'), Say('線の上だったよ。あの1球は、まちがいなく。', 'It was on the line. That one ball, no question.')),
  (Say('写真屋', 'The photographer'), Say('いい顔が撮れすぎて、選べない。', 'Too many good faces. I can\'t pick one.')),
  (Say('となりの町の人', 'Someone from the next town'), Say('うちの町にも来てくれよ。コートは、これから作る。', 'Come to our town, too. We\'ll build a court.')),
];
const sighVoices = [
  (Say('客席の人', 'Someone in the crowd'), Say('次の決勝も、切符を買うよ。もちろん、あなたを見に。', 'I\'ll buy a ticket for the next final. To see you, of course.')),
  (Say('そうじの人', 'The cleaner'), Say('あなたの席のタオル、たたんであったよ。負けたのにね。', 'You had folded your towel. After losing, too.')),
  (Say('前の席の子ども', 'A child in the front row'), Say('負けた人も、かっこいいんだね。', 'So the one who loses can be cool too.')),
  (Say('会場の係の人', 'A court attendant'), Say('明かりは、ゆっくり消すよ。急がなくていい。', 'I\'ll turn the lights off slowly. Take your time.')),
  (Say('売店の人', 'The drinks seller'), Say('これ、持っていきな。お代は、次に勝ったときで。', 'Take this one. Pay me when you win the next.')),
  (Say('ボール拾いの子', 'A ball kid'), Say('あの長い1点、ぼくたち全員、息を止めてました。', 'That long point. All of us ball kids held our breath.')),
  (Say('客席の老人', 'An old man in the crowd'), Say('負けた決勝のほうが、長く覚えているものだよ。', 'It\'s the finals you lose that stay with you.')),
  (Say('帰りのバスの運転手', 'The bus driver'), Say('今日は遠回りするよ。外でも見てな。', 'I\'ll take the long way tonight. Watch the window.')),
];
const escapeVoices = [
  (Say('客席の老人', 'An old man in the crowd'), Say('バスを1本逃したよ。……まあ、いいか。次も逃すかもしれんな。', 'I missed my bus. ...Ah, well. I may miss the next one too.')),
  (Say('最後まで残った客', 'Someone who stayed'), Say('席を立たなくてよかった。となりの人は、今ごろ駅で悔しがってるよ。', 'Glad I kept my seat. The person beside me is at the station now, kicking themselves.')),
  (Say('会場の係の人', 'A court attendant'), Say('勝った人の名札、まちがえて外すところだったよ。', 'I nearly took down the wrong name card.')),
  (Say('客席の子ども', 'A child in the crowd'), Say('まだ終わってないって、ぼくだけ言ってたんだ。', 'I was the only one saying it wasn\'t over.')),
];
const upsetVoices = [
  (Say('記者の1人', 'One of the reporters'), Say('王者の記事を、もう書いてきたんだ。……全部、書き直しだ。', 'I had already written up the champion. ...Now I start again.')),
  (Say('王者の荷物持ち', 'The champion\'s bag carrier'), Say('帰りの便を、まだ取っていなかったんだよ。', 'We hadn\'t booked the flight home yet.')),
  (Say('売店の人', 'The drinks seller'), Say('途中から、だれも買いに来なくなった。席を立てなかったんだな。', 'Nobody came to buy after a while. They couldn\'t leave their seats.')),
  (Say('客席の人', 'Someone in the crowd'), Say('隣の人に、名前を聞かれたよ。もう覚えたってさ。', 'The person next to me asked your name. They know it now.')),
];

/// 何度も当たる顔なじみ。番号は 110 から。名前と並びは保存に使うので変えない。
/// 名前は代と男女で替わる（`l10n.dart`）ので、文の中では `{f}` とだけ書く。せりふに「おれ」などは使わない。
enum Face {
  /// 負けると、必ず言い訳をする。
  bruno(Say('ブルーノ・カステル', 'Bruno Castel'), 1, 85, 34, Style.grinder,
      first: Say('先に言っておく。今日は、朝から腰が重い。', 'I should tell you now. My back has been stiff since morning.'),
      beat: Say('前の試合？　あれは、靴ひもが長すぎたんだ。', 'Last time? My laces were too long.'),
      lost: Say('前の試合は、実力だ。……ひじは痛かったがね。', 'Last time was pure skill. ...My elbow did hurt, though.'),
      fifth: Say('もう{n}回目か。言い訳が、そろそろ足りない。', 'Match number {n}. I\'m running out of excuses.'),
      last: Say('今日は、どこも痛くない。……困ったな。', 'Nothing hurts today. ...That\'s a problem.'),
      bye: Say('{f}が引退した。理由を聞かれて、「弱くなったからだ」とだけ答えた。言い訳は、しなかった。', '{f} has retired. Asked why, the answer was only: "I got weaker." No excuses.'),
      up: Say('「負けた理由は、いくらでもある。ひじ、靴ひも、風。……書くなよ。1つだけ本当のことを言うと、あいつが強かった」', '"I have plenty of reasons for losing. My elbow, my laces, the wind. ...Don\'t print this. The only true one is that my opponent was better."'),
      down: Say('「こっちの勝ち越し？　数えまちがいだろう。もう一度、調べてくれ。勝った気が、1度もしない」', '"I\'m ahead? You must have miscounted. Check again. It never once felt like winning."')),

  /// 18歳の春、安宿で相部屋だった。
  jukka(Say('ユッカ・ハロネン', 'Jukka Halonen'), 0, 86, 35, Style.allRound,
      first: Say('パンの半分、まだ返してもらってないぞ。', 'You still owe me half a loaf of bread.'),
      beat: Say('また負けたら、今夜のパンは、こっちが買うよ。', 'If I lose again, I am buying the bread tonight.'),
      lost: Say('この前は悪かったな。……うそだ。すごく、うれしかった。', 'Sorry about last time. ...That\'s a lie. I was thrilled.'),
      fifth: Say('あの宿の、天井のしみを覚えてるか。数えたら4つだった。……もう、それより多く当たったな。', 'Remember the stains on that ceiling? I counted four. ...We have played more matches than that now.'),
      last: Say('あの部屋から、遠くまで来たな。2人とも。', 'It\'s a long way from that room. For both of us.'),
      bye: Say('{f}が引退した。次の宿に、パンが半分だけ届いていた。', '{f} has retired. At your next hotel, half a loaf of bread was waiting.'),
      up: Say('「あの部屋で、先に起きるのは、いつも向こうだった。コートでも、先に行かれた。……いびきだけは、こっちの勝ちだ」', '"In that room, I was never the first one up. It was the same on court. ...At least I win at snoring."'),
      down: Say('「戦績は、こっちが上。でも、パンの取り合いは全敗だ。そっちも書いてくれ」', '"I\'m ahead on court. But I lost every fight over the bread. Put that in too."')),

  /// 6つ上。いつも、いちばんに祝う。
  oskar(Say('オスカー・ヴィンテル', 'Oskar Vinter'), 6, 91, 36, Style.power,
      first: Say('いい目をしているね。その年の頃は、まだ負け方も知らなかったよ。', 'Good eyes. At your age I hadn\'t even learned how to lose.'),
      beat: Say('優勝したら、いちばんに電話するよ。番号は、変えてないね？', 'If you win this, I\'ll be the first to call. Same number?'),
      lost: Say('この前の最後の1球は、きみのほうが、いい球だった。', 'That last ball the other day. Yours was the better one.'),
      fifth: Say('{n}回目だね。家族より、きみの顔を見ている気がするよ。', 'Match number {n}. I think I see you more than my own family.'),
      last: Say('来年は、客席にいるよ。いちばん前を、もう取ってある。', 'Next year I\'ll be in the stands. I have already booked the front row.'),
      bye: Say('{f}が引退した。空になったロッカーに、「次の人へ。ここは日当たりがいい」と紙が貼ってあった。', '{f} has retired. On the empty locker was a note: "To the next one. You get good sun here."'),
      up: Say('「祝いの電話は、いつもいちばんにかけた。1度だけ、話し中だった。家の人に、先を越されたらしい」', '"I was always the first to call and congratulate. Once, the line was busy. The family had beaten me to it."'),
      down: Say('「勝った夜は、眠れなかった。あの人に勝ったのに、なぜ優勝していないのかと、考えてしまってね」', '"I couldn\'t sleep the nights I won. I kept thinking: I beat that player, so why am I not champion?"')),

  /// コートでは話さない。1度だけ、口を開く。
  dimi(Say('ディミ・ラザール', 'Dimi Lazar'), 2, 88, 34, Style.power,
      first: Say('……。（名前を呼ばれても、こちらを見ない）', '... (Doesn\'t look up, even when the names are called.)'),
      beat: Say('……。（目だけで、うなずいた）', '... (Nods, with the eyes only.)'),
      lost: Say('……。（指を1本立てた。もう1度、の意味らしい）', '... (Holds up one finger. Once more, it seems to mean.)'),
      fifth: Say('……きみの球は、いい音がする。', '...Your shots have a good sound.'),
      last: Say('……。（ラケットを、胸の前で1度だけ止めた）', '... (Holds the racket still against the chest, just once.)'),
      bye: Say('{f}が引退した。会見は4秒で終わった。「ありがとう」。声を初めて聞いた記者が、3人いた。', '{f} has retired. The press conference lasted four seconds. "Thank you." Three reporters had never heard that voice before.'),
      up: Say('「……いい音だった」', '"...It had a good sound."'),
      down: Say('「……次は、負けると思っていた」', '"...Every time, I thought I would lose the next one."')),

  /// 変な打ち方を、必ず試す。
  charo(Say('チャロ・メディーノ', 'Charo Medino'), -3, 83, 35, Style.net,
      first: Say('今日は、背中のうしろで打つよ。笑ったら、そっちの負け。', 'I\'m going to hit one behind my back today. Laugh and you lose.'),
      beat: Say('この前は負けたけど、客は11回笑った。新記録だよ。', 'I lost last time, but the crowd laughed eleven times. A new record.'),
      lost: Say('勝っちゃったね。あの股のあいだの1本は、まぐれだよ。', 'Oops, I won. That one between the legs was a fluke.'),
      fifth: Say('{n}回目だよ。今日は、そっちも1本くらい変なの打って。', 'Match number {n}! Come on, hit just one silly shot today.'),
      last: Say('とっておきを、最後まで取っておいたんだ。見てて。', 'I have been saving my best one for the end. Watch this.'),
      bye: Say('{f}が引退した。最後の1球で、ラケットを頭の上で回してから、空振りした。客席は、今年いちばん笑った。', '{f} has retired. On the last ball came a twirl of the racket overhead, and a clean miss. It was the biggest laugh of the year.'),
      up: Say('「どんな変な球も、真面目な顔で全部返してくる。あれが、いちばん笑えた」', '"Every silly shot came straight back, with a perfectly serious face. That was the funniest part."'),
      down: Say('「勝った試合より、1回だけ笑わせた試合を覚えてる。ラケットで顔を隠してた。見えてたよ」', '"I forget the ones I won. I remember the one time I got a laugh. The racket went up to hide it. I saw."')),

  /// 9つ上。元世界3位が、落ちてくる途中。
  viktor(Say('ヴィクトル・ゾラン', 'Viktor Zoran'), 9, 94, 37, Style.allRound,
      first: Say('3位だった頃なら、きみとは当たらなかった。……いい時に来たね。', 'When I was No. 3, we would never have met. ...You came at a good time.'),
      beat: Say('きみは上り、わたしは下り。階段のまん中で、また会ったね。', 'You\'re going up, I\'m going down. We meet again on the stairs.'),
      lost: Say('下りの階段にも、手すりはあるんだよ。', 'There\'s a handrail on the way down too, you know.'),
      fifth: Say('{n}回目か。きみと打つと、自分が何位だったか忘れるよ。', 'Number {n} already. When we play, I forget what my ranking used to be.'),
      last: Say('3位の頃より、よく眠れている。本当だよ。', 'I sleep better than I did at No. 3. Really.'),
      bye: Say('{f}が引退した。順位表から名前が消えた日、町のコートで、子どもに打ち方を教えていたそうだ。', '{f} has retired. On the day that name left the rankings, its owner was on a public court, teaching children to hit.'),
      up: Say('「3位の頃のわたしと、1度戦わせてみたかった。……いや、やめておこう。勝ててしまうな、あの人は」', '"I would have liked my old No. 3 self to have a try. ...No, better not. I know who would win."'),
      down: Say('「負けたあとも、ドアを押さえて待っていてくれた。上っていく人は、ふつう、待たないものだよ」', '"After losing, my opponent held the door for me. People on their way up don\'t usually wait."')),

  /// 大けがから3度戻った。
  sam(Say('サム・オケレ', 'Sam Okele'), 4, 87, 36, Style.grinder,
      first: Say('3回壊れて、3回直した。今日は、いい音で動くよ。', 'Broken three times, fixed three times. Everything\'s running smoothly today.'),
      beat: Say('負けても、次の日また歩けた。それがどれだけいいことか、いつかわかるよ。', 'I lost, and I could still walk the next day. One day you will know how good that is.'),
      lost: Say('痛い所はない？　……よかった。じゃあ、今日も本気で行く。', 'Nothing hurting? ...Good. Then I won\'t hold back today either.'),
      fifth: Say('{n}回目だ。これまで全部、2人とも自分の足で帰った。最高の記録だよ。', 'Match number {n}. So far, both of us walked home every time. That\'s a great record.'),
      last: Say('4回目のけがの前に、自分で決めたよ。えらいだろう？', 'I decided for myself, before a fourth injury could. Good for me, right?'),
      bye: Say('{f}が引退した。3度の手術をした3人の医者が、そろって客席で泣いていた。', '{f} has retired. Three surgeons, one for each operation, sat crying side by side in the stands.'),
      up: Say('「強い人は、多い。相手のけがを先に心配する人は、少ない。負けたけど、いい負けだった」', '"Plenty of people are strong. Few ask about your injuries first. I lost, but they were good losses."'),
      down: Say('「勝った日に、向こうから「膝は？」と聞かれた。試合より、そっちを覚えてる」', '"The day I won, I was asked how my knee was. I remember that more than the match."')),

  /// 9つ下。子どもの頃に、サインをもらった。
  luis(Say('ルイ・アランダ', 'Luis Aranda'), -9, 91, 37, Style.power,
      first: Say('これ、覚えてますか。子どものとき、もらったサインです。', 'Do you remember this? You signed it for me when I was little.'),
      beat: Say('サイン、もう1枚ください。負けた日の分も、集めてるんです。', 'One more autograph, please. I collect them for the days I lose, too.'),
      lost: Say('勝ったとき、すみませんって言いそうになりました。', 'When I won, I almost said sorry.'),
      fifth: Say('当たるのは、{n}回目です。部屋の壁は、まだサインの分が空いてます。', 'This is match number {n}. There\'s still room on the wall.'),
      last: Say('今日で最後なんて、まだ言わないでください。', 'Please don\'t say yet that this is the last time.'),
      bye: Say('{f}が引退した。', '{f} has retired.'),
      up: Say('「サインをもらった人に、負けた。子どもの頃の自分が、いちばん喜んでいました」', '"I lost to the person whose autograph I had. The child I used to be was delighted."'),
      down: Say('「勝った夜、壁のサインに向かって、小さい声で「ありがとうございました」と言いました」', '"The night I won, I turned to the autograph on my wall and said a very quiet thank-you."'));

  const Face(this.full, this.older, this.peak, this.until, this.style,
      {required this.first, required this.beat, required this.lost, required this.fifth, required this.last, required this.bye, required this.up, required this.down});
  final Say full;

  /// 主人公より何歳上か、いちばん良い頃の強さ、最後の年齢。
  final int older, peak, until;
  final Style style;

  /// 対戦の前のひとこと。初めて・前に負かした・前に負けた・5回目からの1度だけ（`{n}` は何回目か）・最後の年。
  final Say first, beat, lost, fifth, last;

  /// 引退の知らせと、本で語る言葉（主人公が勝ち越した・負け越した）。
  final Say bye, up, down;

  static const firstId = 110;
  int get id => firstId + index;
  static Face? of(int id) => id >= firstId && id < firstId + values.length ? values[id - firstId] : null;
  int ageIn(int year) => 18 + year + older;

  /// 対戦の前のひとこと。
  Say greet(Season s) {
    final (w, l) = s.met[id] ?? (0, 0);
    if (w + l == 0) return first;
    // 年下のルイだけは、主人公のほうが先に去る
    if (this == luis ? s.farewell : ageIn(s.year) == until) return last;
    if (w + l >= 4 && !s.fame.toldFifth.contains(id)) return Say(fifth.ja.replaceAll('{n}', '${w + l + 1}'), fifth.en.replaceAll('{n}', '${w + l + 1}'));
    return s.fame.lastWon[id] ?? w >= l ? beat : lost;
  }
}

const noaUp = Say('「対戦の数は、数えていない。……数えると、負けているのがわかるからな」', '"I never counted our matches. ...If I did, I would know I was behind."');
const noaDown = Say('「戦績では勝っている。だが、いちばん思い出すのは、負けた試合のほうだ」', '"I\'m ahead on paper. But the ones I think about are the ones I lost."');

/// あなたに負け続けているノアの、うわさ。
const noaFires = [
  Say('ノアが、朝の練習を1時間早めたらしい。', 'They say Noa now starts practice an hour earlier.'),
  Say('ノアのコートの灯りが、夜まで消えないという。', 'The lights on Noa\'s court stay on into the night, I hear.'),
  Say('ノアが、あなたの試合を毎晩見ているという。', 'Noa watches your matches every night, they say.'),
  Say('ノアの打つ球の音が、変わったらしい。', 'Word is the ball sounds different off Noa\'s racket.'),
  Say('ノアの部屋の壁には、あなたの写真が1枚だけ貼ってあるという。', 'There\'s one picture on Noa\'s wall, they say. It\'s of you.'),
  Say('「次は勝つ」。ノアは、記者にそれだけ言って帰った。', '"Next time I win." That was all Noa told the reporters.'),
  Say('ノアが、休みの日を練習に替えたという。', 'Noa has given up days off to practice, they say.'),
];
