import '../l10n.dart';
import 'season.dart';

/// 深く関わる4人と、2周目からの前の主人公。そのあとは、大切な人になりうる3人（heart.dart）。
enum Who { coach, noa, mother, trainer, elder, aki, claire, frida }

/// 話す所。3D の部屋の名前と同じ。
enum Place {
  court(Say('コート', 'On court')),
  locker(Say('ロッカールーム', 'Locker room')),
  home(Say('家', 'Home')),
  phone(Say('電話', 'On the phone')),
  clinic(Say('治療室', 'Treatment room')),
  bakery(Say('町のパン屋', 'The bakery')),
  airport(Say('空港', 'The airport')),
  atelier(Say('絵描きの部屋', 'The painter\'s room'));

  const Place(this.label);
  final Say label;
}

/// せりふ1つ。身ぶり・表情・寄りは 3D（tool/match3d）の名前。[away] は目をそらす量。
class Line {
  const Line(this.ja, this.en, [this.pose = 'tHips', this.mood = 'warm', this.shot = 'mid', this.away = 0, this.card = '']);
  final String ja, en, pose, mood, shot;
  final double away;

  /// 手に持って見せる葉書の字。
  final String card;

  /// 口が動く長さ。
  double get secs => (english ? en.length * .045 : ja.length * .11).clamp(.5, 3.4).toDouble();
}

/// 返事で起きる、ふだんと違うこと。
/// [permit]・[pledge] は12〜14歳の、遠い大会の許し。[love] は大切な人を選ぶ、[child] は子どもを迎える。
enum Act { none, teach, open, stay, leave, promise, permit, pledge, love, child }

class Reply {
  const Reply(this.say, this.warm, this.back, {this.act = Act.none, this.feel = 0, this.end});
  final Say say;

  /// 近づく量。画面には出さない。
  final int warm;
  final List<Line> back;
  final Act act;

  /// 調子への効き目。
  final double feel;

  /// 結びの文。`{n}` は相手の名前。無ければ、近づいた量から決まる。
  final Say? end;
}

class Talk {
  const Talk(this.id, this.who, this.place, this.when, this.lines, this.replies, {this.coach, this.plain = false, this.junior = false, this.way, this.december = false});

  /// 12〜17歳の場面。[december] は年末のもの。
  final bool junior, december;

  /// 15〜17歳の場面なら、その道。
  final Way? way;

  /// 保存に使う名前。一度出たら二度と出ない。変えない。
  final String id;
  final Who who;
  final Place place;
  final bool Function(Season) when;
  final List<Line> lines;
  final List<Reply> replies;
  final Coach? coach;

  /// いつでも話せる話。ほかに話すことがあれば、そちらが先。
  final bool plain;

  /// 「話がある」。間をあけずに必ず出る。
  bool get urgent => replies.any((r) => r.act == Act.stay);

  bool fits(Season s) => !s.told.contains(id) && (who == Who.elder || junior == s.junior && (!junior || way == s.way)) && (who != Who.coach || coach == s.coach) && (who != Who.trainer || s.trainerAway == 0) && (who != Who.noa || s.noaPlays) && when(s);
}

/// 本拠地で誰かが言う、ひとこと。
class Word {
  const Word(this.who, this.when, this.say, {this.coach, this.way, this.hot = false, this.far = false});
  final Who who;
  final bool Function(Season) when;
  final Say say;
  final Coach? coach;
  final Way? way;

  /// いま起きたこと。ほかのひとことより先に出す。
  final bool hot;

  /// すれ違っている間だけの、距離のあるひとこと。
  final bool far;
}

const _wide = 'wide', _mid = 'mid', _close = 'close';
const _hips = 'tHips', _cross = 'tCross', _open = 'tOpen', _pump = 'tPump', _neck = 'tNeck', _chest = 'tChest';
const _focus = 'focus', _joy = 'joy', _shout = 'shout', _warm = 'warm', _worry = 'worry', _surprise = 'surprise', _regret = 'regret';

/// まだ遠征に付いて来られない人。
bool _waits(Season s, Who w, int rank) => s.now >= 2 && s.rank > rank && s.bondOf(w) >= 1;

/// 1年目の場面。
final talks = <Talk>[
  // ---- 約束 ----
  Talk('mira_promise', Who.coach, Place.court, (s) => _waits(s, Who.coach, 260), const [
    Line('次の遠征、私は行けないわ。2人分の旅費は、まだ重い。', 'I am not coming on the next trip. Two tickets are still too much.', _cross, _focus, _wide),
    Line('相手の癖は、紙に書いておいた。隣で言えたら早いのに。', 'I wrote down their habits. It would be faster to tell you there.', _hips, _worry, _close),
  ], const [
    Reply(Say('いつか、一緒に世界を回りましょう', 'One day we will travel the world together'), 2, [
      Line('……旅券の期限、確かめておくわ。', '...I will check if my passport is still valid.', _chest, _warm, _close),
    ], act: Act.promise),
    Reply(Say('紙で十分です', 'The notes are enough'), 0, [
      Line('そう。なら、字をもう少し大きくするわね。', 'I see. Then I will write a little larger.', _hips, _focus, _close),
    ]),
  ], coach: Coach.mira),
  Talk('dante_promise', Who.coach, Place.court, (s) => _waits(s, Who.coach, 260), const [
    Line('遠征、1人で平気か？　おれは町で、電話の前だ。', 'Will you be fine alone? I will be here, by the phone.', _hips, _worry, _wide),
    Line('旅費が2人分になる日まで、の話だけどな！', 'Only until we can pay for two tickets, that is!', _pump, _joy, _close),
  ], const [
    Reply(Say('いつか、一緒に世界を回りましょう', 'One day we will travel the world together'), 2, [
      Line('言ったな！　かばん、今日買いに行くぞ！', 'You said it! I am buying a suitcase today!', _pump, _shout, _close),
    ], act: Act.promise),
    Reply(Say('町まで聞こえるくらい、勝ってきます', 'I will win loud enough for the whole town to hear'), 1, [
      Line('ははっ。窓を開けて待ってる！', 'Ha! I will leave the window open!', _open, _joy, _close),
    ]),
  ], coach: Coach.dante),
  Talk('yuna_promise', Who.coach, Place.court, (s) => _waits(s, Who.coach, 260), const [
    Line('計算したの。私が遠征に付いて行けるのは、260位から。', 'I did the math. I can travel with you from No. 260.', _hips, _focus, _wide),
    Line('それまでは、画面ごしね。……ちょっと、つまらない。', 'Until then, only through a screen. ...A little dull.', _neck, _worry, _close, .3),
  ], const [
    Reply(Say('いつか、一緒に世界を回りましょう', 'One day we will travel the world together'), 2, [
      Line('じゃあ、行きたい町の順位表も作っておくね！', 'Then I will rank all the towns I want to see!', _pump, _joy, _close),
    ], act: Act.promise),
    Reply(Say('画面ごしでも、よく見えてますよ', 'You see plenty through a screen'), 0, [
      Line('ううん。球の音が、少し遅れるの。', 'No. The sound of the ball comes late.', _hips, _worry, _close),
    ]),
  ], coach: Coach.yuna),
  Talk('trainer_promise', Who.trainer, Place.clinic, (s) => _waits(s, Who.trainer, 150), const [
    Line('この治療院から出たことが、ほとんどなくてね。', 'I have hardly ever left this clinic, you know.', _hips, _warm, _wide),
    Line('選手がくれる絵はがきで、世界を回った気になっているよ。', 'Players send me postcards. That is how I see the world.', _open, _joy, _close),
  ], const [
    Reply(Say('いつか、一緒に世界を回りましょう', 'One day we will travel the world together'), 2, [
      Line('……はは。それは、体を鍛えておかないと。', '...Ha. Then I had better get in shape.', _chest, _joy, _close),
    ], act: Act.promise),
    Reply(Say('絵はがき、送ります', 'I will send you a postcard'), 1, [
      Line('うん。勝っても負けても、送っておくれ。', 'Yes. Win or lose, send me one.', _open, _warm, _close),
    ]),
  ]),

  // ---- ミラ ----
  Talk('mira_meet', Who.coach, Place.court, (s) => s.slot == 0, const [
    Line('時間どおりね。まず、それだけは合格。', 'On time. That is one thing you got right.', _cross, _focus, _wide),
    Line('あなたのジュニアの試合、全部見たわ。42試合。', 'I watched all your junior matches. Forty-two of them.', _hips, _focus),
    Line('負けた試合に、同じ癖が何度も出ていた。気づいていた？', 'The same habit shows up in every loss. Did you know?', _cross, _focus, _close),
  ], const [
    Reply(Say('教えてください。全部直します', 'Tell me. I will fix all of it'), 1, [
      Line('全部は無理よ。1つずつ。', 'Not all of it. One at a time.', _cross, _focus),
      Line('でも、その返事は嫌いじゃない。', 'But I do not dislike that answer.', _hips, _warm, _close),
    ]),
    Reply(Say('自分で見つけたいです', 'I want to find it myself'), 2, [
      Line('……へえ。', '...Well now.', _hips, _surprise, _close),
      Line('なら、ノートを1冊あげる。見つけるまで、私は言わない。', 'Then take this notebook. I will say nothing until you do.', _open, _warm),
    ]),
    Reply(Say('42試合も？　すごいですね', 'Forty-two? That is a lot'), -1, [
      Line('感心するところじゃないわ。', 'That was not the point.', _cross, _focus, _close),
      Line('相手は、あなたのことをもっと見ている。', 'Your rivals watch you far more closely.', _cross, _worry),
    ]),
  ], coach: Coach.mira),
  Talk('mira_loss', Who.coach, Place.locker, (s) => s.firstLosses >= 1, const [
    Line('泣くなら、5分だけ待つわ。', 'If you need to cry, you have five minutes.', _cross, _focus, _wide),
    Line('……終わった？　じゃあ聞くわね。', '...Done? Then let me ask you something.', _hips, _focus),
    Line('今日いちばん惜しかった1本は、どれ？', 'Which ball today came closest to changing it?', _open, _focus, _close),
  ], const [
    Reply(Say('最初の、守りに入った1本です', 'The first one I played safe'), 2, [
      Line('そう。スコアではなく、そこ。', 'Yes. Not the score. That ball.', _cross, _warm),
      Line('負け方を覚えている人は、同じ負け方をしない。', 'People who remember how they lost do not lose that way twice.', _hips, _warm, _close),
    ], feel: .3),
    Reply(Say('最後の点です', 'The last point'), 0, [
      Line('最後の点は、ただの結果よ。', 'The last point is only the result.', _cross, _focus),
      Line('明日、映像を見ましょう。朝7時。', 'We watch the video tomorrow. Seven in the morning.', _hips, _focus),
    ]),
    Reply(Say('思い出したくありません', 'I do not want to think about it'), -1, [
      Line('わかった。今日は聞かない。', 'Fine. Not today.', _hips, _worry),
      Line('でも明日は聞くわ。それが私の仕事だから。', 'But I will ask tomorrow. That is my job.', _cross, _focus, _close),
    ]),
  ], coach: Coach.mira),
  Talk('mira_past', Who.coach, Place.locker, (s) => s.bondOf(Who.coach) >= 3, const [
    Line('古い写真？　……見つかったわね。', 'An old photo? ...So you found it.', _neck, _surprise, _wide),
    Line('4大大会の3回戦。マッチポイントを握っていたの。', 'Third round of a slam. I was holding match point.', _cross, _focus),
    Line('相手のサーブが読めていた。なのに、動けなかった。', 'I had read the serve. And still I could not move.', _cross, _worry, _close, .5),
  ], const [
    Reply(Say('だから、備えることを教えるんですね', 'That is why you teach preparation'), 2, [
      Line('……ええ。読めたら、次は動く番だから。', '...Yes. Once you have read it, you still have to move.', _chest, _warm, _close),
      Line('あなたには、動いてほしいの。', 'I want you to be the one who moves.', _open, _warm),
    ]),
    Reply(Say('今なら、動けますか', 'Could you move now?'), 1, [
      Line('ふふ。毎晩、夢の中ではね。', 'Every night. In my dreams.', _hips, _joy),
      Line('さあ、写真は戻して。練習よ。', 'Now put it back. Practice.', _open, _warm),
    ]),
    Reply(Say('見なかったことにします', 'I never saw it'), 0, [
      Line('気をつかわなくていいわ。', 'No need to be careful with me.', _hips, _warm),
      Line('負けた話ほど、役に立つものはないの。', 'Nothing is more useful than a story about losing.', _cross, _focus),
    ]),
  ], coach: Coach.mira),
  Talk('mira_teach', Who.coach, Place.court, (s) => s.bondOf(Who.coach) >= 6 && s.lessonLeft != null, const [
    Line('ノート、見せて。', 'Show me the notebook.', _open, _focus, _wide),
    Line('……相手だけじゃなく、自分のことも書いてあるのね。', '...You wrote about yourself, not only your rivals.', _hips, _surprise),
    Line('もういいわ。私が最後まで使えなかった1本を、あなたに渡す。', 'That will do. I will give you the shot I never got to use.', _chest, _warm, _close),
  ], const [
    Reply(Say('大事に使います', 'I will use it well'), 1, [
      Line('大事にしないで。迷ったら、打ちなさい。', 'Do not save it. When in doubt, hit it.', _open, _warm, _close),
    ], act: Act.teach),
    Reply(Say('ミラさんの分も、打ってきます', 'I will hit it for both of us'), 2, [
      Line('……そういうことを、急に言わないで。', '...Do not say things like that without warning.', _neck, _surprise, _close, .5),
      Line('さあ、構えて。1回しか見せないわよ。', 'Get ready. I will show you only once.', _hips, _warm),
    ], act: Act.teach),
  ], coach: Coach.mira),
  Talk('mira_serious', Who.coach, Place.locker, (s) => s.bondOf(Who.coach) <= -4, const [
    Line('座って。話があるの。', 'Sit down. We need to talk.', _cross, _focus, _wide),
    Line('私は調べて、あなたは追い込む。同じ方を向いていないわ。', 'I study, you grind yourself down. We are not facing the same way.', _cross, _worry),
    Line('ここで終わりにする？', 'Do we end it here?', _hips, _focus, _close),
  ], const [
    Reply(Say('もう一度だけ、やらせてください', 'Give me one more chance'), 0, [
      Line('……次の相手を、2人で調べる。それが条件よ。', '...We study the next rival together. That is my condition.', _cross, _focus, _close),
    ], act: Act.stay),
    Reply(Say('ここまでにします。お世話になりました', 'Let us stop here. Thank you for everything'), 0, [
      Line('わかったわ。ノートは持っていきなさい。', 'I understand. Keep the notebook.', _open, _worry),
      Line('続きは、あなたが書いて。', 'You write the rest.', _hips, _warm, _close),
    ], act: Act.leave),
  ], coach: Coach.mira),

  // ---- ダンテ ----
  Talk('dante_meet', Who.coach, Place.court, (s) => s.slot == 0, const [
    Line('来たな！　おれがダンテだ。', 'There you are! I am Dante.', _open, _joy, _wide),
    Line('最初に言っておく。おれは、うるさいぞ。', 'Fair warning. I am loud.', _hips, _warm),
    Line('1年で、どこまで行きたい？', 'How far do you want to go this year?', _cross, _focus, _close),
  ], const [
    Reply(Say('行けるところまで、全部', 'As far as my legs will take me'), 2, [
      Line('はははっ！　いい返事だ！', 'Ha! That is an answer!', _pump, _joy, _close),
      Line('なら、まず足だ。足が動けば、心も動く！', 'Then we start with the legs. Move them and the heart follows!', _pump, _shout),
    ], feel: .3),
    Reply(Say('まだ、わかりません', 'I do not know yet'), 1, [
      Line('正直でいい。', 'Honest. I like that.', _hips, _warm),
      Line('わからないまま走れ。走ったやつだけが、見つける。', 'Run without knowing. Only the ones who run ever find out.', _open, _warm, _close),
    ]),
    Reply(Say('静かに練習したいです', 'I would rather train quietly'), -1, [
      Line('……ほう。', '...Is that so.', _cross, _surprise, _close),
      Line('がんばって小さい声にする。……これでも小さいぞ！', 'I will try to keep it down. This IS me keeping it down!', _open, _joy),
    ]),
  ], coach: Coach.dante),
  Talk('dante_loss', Who.coach, Place.court, (s) => s.firstLosses >= 1, const [
    Line('……来たか。昨日の負けで、来ないかと思ってた。', '...You came. After yesterday I was not sure you would.', _hips, _focus, _wide),
    Line('最後の2ゲーム、足が止まってたな。', 'Your feet stopped in the last two games.', _cross, _focus),
    Line('なぜだと思う？', 'Why do you think that was?', _cross, _focus, _close),
  ], const [
    Reply(Say('走り込みが足りませんでした', 'I have not run enough'), 2, [
      Line('その言葉を待ってた！', 'I was waiting for that!', _pump, _joy),
      Line('足が動けば、心も動く！　行くぞ、まず10周だ！', 'Move the legs and the heart follows! Ten laps, let us go!', _pump, _shout, _close),
    ]),
    Reply(Say('足じゃない。攻めが足りなかった', 'Not my feet. I did not attack enough'), 1, [
      Line('……ほう。', '...Oh?', _cross, _surprise, _close),
      Line('言うじゃないか。なら次は、攻めきって見せてくれ。', 'Bold words. Then show me next time. All the way.', _open, _warm),
    ]),
    Reply(Say('今日は、休みたいです', 'I would like to rest today'), -1, [
      Line('……そうか。', '...I see.', _hips, _worry, _close, .5),
      Line('休むのも練習だ。だが、逃げた休みは体に残るぞ。', 'Rest is training too. But rest that runs away stays in the body.', _cross, _worry),
    ], feel: .3),
  ], coach: Coach.dante),
  Talk('dante_past', Who.coach, Place.court, (s) => s.bondOf(Who.coach) >= 3, const [
    Line('おまえ、寝てないだろ。目を見れば分かる。', 'You did not sleep. I can see it in your eyes.', _hips, _worry, _wide),
    Line('……おれにも、眠れない年があった。', '...I had a year like that once.', _neck, _worry, _mid, .5),
    Line('ひざをやって、課題から逃げた。逃げたまま、引退した。', 'My knee went, and I ran from what I had to fix. I retired still running.', _neck, _worry, _close, .5),
  ], const [
    Reply(Say('いっしょに走りましょう。今から', 'Run with me. Right now'), 2, [
      Line('……ははっ！　おれもか！', '...Ha! Me too?', _pump, _joy, _close),
      Line('いいだろう。ひざが鳴っても笑うなよ！', 'Fine. No laughing when my knee creaks!', _pump, _shout),
    ]),
    Reply(Say('どうやって立ち直ったんですか', 'How did you get back up?'), 1, [
      Line('……走ったよ。泣きながらな。', '...I ran. Crying the whole way.', _neck, _worry, _close, .4),
      Line('おまえは、ひとりで走るな。おれがいる。', 'You do not run alone. You have me.', _chest, _warm, _close),
    ]),
    Reply(Say('……今日は、早く寝ます', '...I will sleep early tonight'), 1, [
      Line('ああ、それでいい。飯を食って、寝ろ。', 'Good. Eat something, then sleep.', _open, _warm),
      Line('明日の朝も、おれはここにいる。', 'I will be right here in the morning.', _hips, _warm, _close),
    ]),
  ], coach: Coach.dante),
  Talk('dante_teach', Who.coach, Place.court, (s) => s.bondOf(Who.coach) >= 6 && s.lessonLeft != null, const [
    Line('よし、集合！　……おまえ1人だけどな。', 'Gather round! ...All one of you.', _open, _joy, _wide),
    Line('おまえは、課題から逃げなかった。', 'You never ran from what you had to fix.', _hips, _warm),
    Line('だから、おれが最後まで隠してた1本を教える。', 'So I will teach you the one I always kept hidden.', _chest, _warm, _close),
  ], const [
    Reply(Say('お願いします！', 'Yes, please!'), 1, [
      Line('声が小さい！　……いや、十分だ。', 'Louder! ...No. That was plenty.', _pump, _joy, _close),
    ], act: Act.teach),
    Reply(Say('どうして、今まで隠してたんですか', 'Why did you hide it?'), 2, [
      Line('……渡す相手を、間違えたくなかった。', '...I did not want to give it to the wrong person.', _neck, _warm, _close, .4),
      Line('間違えてなかったよ。さあ、構えろ！', 'And I have not. Now, get ready!', _pump, _shout),
    ], act: Act.teach),
  ], coach: Coach.dante),
  Talk('dante_serious', Who.coach, Place.locker, (s) => s.bondOf(Who.coach) <= -4, const [
    Line('……話がある。', '...We have to talk.', _hips, _worry, _wide),
    Line('おまえは課題から目をそらしてる。おれは、それを黙って見ていられない。', 'You keep looking away from your flaw. I cannot stand by and watch.', _cross, _worry),
    Line('まだ、おれと走る気はあるか？', 'Do you still want to run with me?', _open, _worry, _close),
  ], const [
    Reply(Say('あります。逃げません', 'I do. No more running away'), 0, [
      Line('……よし。その目だ。もう一度だけ、信じるぞ。', '...Good. That look. I will believe you one more time.', _chest, _warm, _close),
    ], act: Act.stay),
    Reply(Say('別の道を行きます', 'I am going another way'), 0, [
      Line('……そうか。', '...I see.', _neck, _worry, _close, .5),
      Line('走れよ。おれがいなくても、走れ！', 'Keep running. Even without me, run!', _pump, _warm),
    ], act: Act.leave),
  ], coach: Coach.dante),

  // ---- ユナ ----
  Talk('yuna_meet', Who.coach, Place.court, (s) => s.slot == 0, const [
    Line('はじめまして。あ、そのまま。動かないで。', 'Hi. Oh, stay like that. Do not move.', _open, _surprise, _wide),
    Line('今の立ち方、左足が2センチ外に出てる。', 'Your left foot turns out by two centimeters.', _hips, _focus),
    Line('ふつうのコーチは直すよ。わたしは直さない。なんでだと思う？', 'Most coaches would fix it. I will not. Guess why?', _open, _warm, _close),
  ], const [
    Reply(Say('それが、武器になるから？', 'Because it could be a weapon?'), 2, [
      Line('正解！　変なところは、相手が見たことないところ。', 'Right! Strange means your rivals have never seen it.', _pump, _joy, _close),
      Line('それ、もっと変にしていこう。', 'Let us make it even stranger.', _open, _warm),
    ], feel: .3),
    Reply(Say('わかりません。数字で見せてください', 'No idea. Show me the numbers'), 1, [
      Line('いいね。数字はうそをつかない。', 'Good. Numbers do not lie.', _hips, _joy),
      Line('ただし、眠くなっても知らないよ。', 'But do not blame me if you fall asleep.', _cross, _warm),
    ]),
    Reply(Say('直したいです', 'I would rather fix it'), -1, [
      Line('えー、もったいない。', 'Aw, what a waste.', _neck, _worry, _close),
      Line('1か月だけ待って。それで気に入らなければ直そう。', 'Give me a month. If you still hate it, we fix it.', _open, _focus),
    ]),
  ], coach: Coach.yuna),
  Talk('yuna_loss', Who.coach, Place.locker, (s) => s.firstLosses >= 1, const [
    Line('負けたね。で、データを見たんだけど。', 'You lost. So I looked at the data.', _hips, _focus, _wide),
    Line('いちばん得意な球を、大事な場面で1本も打ってない。', 'You never used your best shot on a big point. Not once.', _open, _surprise),
    Line('こわかった？', 'Were you scared?', _hips, _worry, _close),
  ], const [
    Reply(Say('こわかったです。次は打ちます', 'I was. I will hit it next time'), 2, [
      Line('うん。外してもいいよ。外した数も、データになる。', 'Good. Miss it if you must. Misses are data too.', _open, _warm, _close),
    ], feel: .3),
    Reply(Say('確率の高い球を選んだだけです', 'I just played the percentages'), 1, [
      Line('おっ、その言い方は好き。', 'Oh, I like how you put that.', _hips, _joy),
      Line('でも計算が違う。得意な球は、もっと入るよ。', 'But your math is off. Your best shot goes in more than you think.', _open, _focus, _close),
    ]),
    Reply(Say('データの話は、今はいいです', 'Not the data. Not now'), -1, [
      Line('……ごめん。早かったね。', '...Sorry. Too soon.', _neck, _worry, _close, .5),
      Line('アイス食べる？　2本あるよ。', 'Ice cream? I have two.', _open, _warm),
    ]),
  ], coach: Coach.yuna),
  Talk('yuna_past', Who.coach, Place.court, (s) => s.bondOf(Who.coach) >= 3, const [
    Line('ねえ、わたしの選手のころの順位、知ってる？', 'Hey, do you know how high I was ranked as a player?', _hips, _warm, _wide),
    Line('0位。プロになれなかったの。', 'Nowhere. I never turned pro.', _open, _joy),
    Line('「その打ち方は変だ」って直されて、打てなくなった。', 'They told me my swing was odd. They fixed it, and it was gone.', _neck, _worry, _close, .5),
  ], const [
    Reply(Say('その打ち方、見せてください', 'Show me that swing'), 2, [
      Line('えっ、今？　……笑わないでよ。', 'What, now? ...No laughing.', _neck, _surprise, _close),
      Line('……うわ、まだ打てた。まだ、打てたよ！', '...Wow. It is still there. It is still there!', _pump, _joy, _close),
    ]),
    Reply(Say('だから、直さないんですね', 'So that is why you never fix'), 1, [
      Line('うん。変なまま強くなった人を、見てみたい。', 'Yeah. I want to see someone get strong and stay strange.', _chest, _warm, _close),
    ]),
    Reply(Say('もったいないですね', 'What a waste'), 0, [
      Line('でしょ？　だから、もったいないのは1人で十分。', 'Right? So one waste is enough.', _hips, _warm),
    ]),
  ], coach: Coach.yuna),
  Talk('yuna_teach', Who.coach, Place.court, (s) => s.bondOf(Who.coach) >= 6 && s.lessonLeft != null, const [
    Line('できた！　3週間かかった！', 'Got it! It took me three weeks!', _pump, _joy, _wide),
    Line('あなたにしか打てない球、計算で見つけたの。', 'I found a shot by the numbers that only you can hit.', _open, _warm),
    Line('教科書には、のってない。やる？', 'It is not in any textbook. Want it?', _hips, _warm, _close),
  ], const [
    Reply(Say('やります。変なやつを', 'Yes. The stranger the better'), 2, [
      Line('言うと思った！　肩から先は、忘れて。', 'I knew it! Forget everything past the shoulder.', _pump, _joy, _close),
    ], act: Act.teach),
    Reply(Say('入る確率は？', 'What are the odds it goes in?'), 1, [
      Line('最初はひどいよ。最後は、だれも返せない。', 'Awful at first. In the end, nobody returns it.', _cross, _warm, _close),
    ], act: Act.teach),
  ], coach: Coach.yuna),
  Talk('yuna_serious', Who.coach, Place.locker, (s) => s.bondOf(Who.coach) <= -4, const [
    Line('ちょっと、いいかな。', 'Do you have a minute?', _neck, _worry, _wide),
    Line('苦手を直す練習ばかりで、いいところが小さくなってる。', 'You keep patching weak spots, and the good parts are shrinking.', _open, _worry),
    Line('わたし、必要かな？', 'Do you still need me?', _hips, _worry, _close),
  ], const [
    Reply(Say('必要です。得意を伸ばします', 'I do. Let us build on my strengths'), 0, [
      Line('……ほんと？　じゃあ、変な練習を用意しとく。', '...Really? Then I will plan something strange.', _chest, _warm, _close),
    ], act: Act.stay),
    Reply(Say('考え方が、違うのかもしれません', 'Maybe we see it differently'), 0, [
      Line('うん。そうだね。', 'Yeah. I think so.', _hips, _worry, _close, .5),
      Line('左足の2センチ、だれにも直させないでね。', 'Those two centimeters. Do not let anyone fix them.', _open, _warm),
    ], act: Act.leave),
  ], coach: Coach.yuna),

  // ---- ノア ----
  Talk('noa_meet', Who.noa, Place.locker, (s) => s.now <= 3, const [
    Line('……おまえも、ここから始めるのか。', '...So you are starting from here too.', _hips, _focus, _wide),
    Line('ジュニアの決勝から、半年ぶりだな。', 'Half a year since the junior final.', _cross, _focus),
    Line('先に行く。', 'I am going on ahead.', _hips, _focus, _close, .4),
  ], const [
    Reply(Say('すぐ追いつく', 'I will catch you soon'), 1, [
      Line('……そう言ったやつは、たくさんいた。', '...Plenty of people have told me that.', _cross, _focus, _close),
      Line('今も言ってるのは、おまえだけだ。', 'You are the only one still saying it.', _hips, _warm),
    ]),
    Reply(Say('元気だった？', 'How have you been?'), 2, [
      Line('……ふつうだ。', '...Fine.', _neck, _surprise, _close, .5),
      Line('そんなこと、試合の前に聞くやつはいない。', 'Nobody asks that before a match.', _hips, _warm),
    ]),
    Reply(Say('（黙ってラケットを握る）', '(Say nothing. Grip your racket)'), 0, [
      Line('……それでいい。', '...Good enough.', _cross, _focus, _close),
    ]),
  ]),
  Talk('noa_won', Who.noa, Place.locker, (s) => s.rivalJust < 0, const [
    Line('……今日の3球目。', '...The third ball today.', _hips, _focus, _wide),
    Line('あれは、読んでいたわけじゃない。体が先に動いた。', 'I did not read it. My body moved first.', _cross, _focus),
    Line('それくらい、危なかった。', 'That is how close it was.', _neck, _worry, _close, .5),
  ], const [
    Reply(Say('次は、もっと危なくする', 'Next time will be closer'), 2, [
      Line('……ああ。そうしてくれ。', '...Yeah. Make it so.', _hips, _warm, _close),
      Line('楽に勝った試合は、何も残らない。', 'Easy wins leave nothing behind.', _cross, _focus),
    ], feel: .3),
    Reply(Say('勝ったのに、うれしくなさそうだな', 'You won, but you do not look happy'), 1, [
      Line('……負けなくて、ほっとしてるだけだ。', '...I am just relieved I did not lose.', _neck, _worry, _close, .5),
      Line('忘れろ。今のは。', 'Forget I said that.', _hips, _focus, _mid, .4),
    ]),
    Reply(Say('同情はいらない', 'I do not need your pity'), -1, [
      Line('……そんなつもりじゃ、なかった。', '...That is not what I meant.', _hips, _worry, _close, .6),
    ]),
  ]),
  Talk('noa_lost', Who.noa, Place.locker, (s) => s.rivalJust > 0, const [
    Line('……まだいたのか。', '...You are still here.', _hips, _worry, _wide, .6),
    Line('コートから、足が動かなかった。', 'I could not get my feet to leave the court.', _neck, _worry),
    Line('負けると、全部なくなる気がするんだ。', 'When I lose, it feels like everything is gone.', _neck, _regret, _close, .5),
  ], const [
    Reply(Say('なくならない。また打とう', 'Nothing is gone. Let us play again'), 2, [
      Line('……おまえに言われると、腹が立つな。', '...It annoys me to hear that from you.', _hips, _surprise, _close),
      Line('……でも、また打つ。', '...But yes. Again.', _chest, _warm),
    ]),
    Reply(Say('こっちも、ずっとそうだった', 'I felt that way every time'), 2, [
      Line('……負けるたびに、か。', '...Every time you lost?', _hips, _surprise, _close),
      Line('よく、来たな。毎回。', 'And you still came. Every time.', _open, _warm),
    ]),
    Reply(Say('今日は、もらった', 'Today was mine'), 0, [
      Line('……わかってる。次は返す。', '...I know. I will take it back.', _cross, _focus, _close),
    ], feel: .3),
  ]),
  Talk('noa_open', Who.noa, Place.court, (s) => s.bondOf(Who.noa) >= 4, const [
    Line('……空いてるコートが、1つある。', '...There is one court free.', _neck, _focus, _wide, .5),
    Line('打つ相手が、いない。', 'And I have nobody to hit with.', _hips, _focus),
    Line('おまえの癖は、だいたい知ってる。おれの癖も、知られるが。', 'I know most of your habits. You would learn mine too.', _cross, _warm, _close),
  ], const [
    Reply(Say('やろう。手は抜くなよ', 'Deal. No holding back'), 2, [
      Line('……抜けるほど、余裕はない。', '...I am not good enough to hold back.', _hips, _warm, _close),
      Line('試合形式の日に、呼べ。', 'Call me on practice set days.', _open, _warm),
    ], act: Act.open),
    Reply(Say('試合で打とう。手の内は見せない', 'Save it for the match'), 0, [
      Line('……そうだな。それも、おまえらしい。', '...Right. That is like you too.', _cross, _warm, _close),
    ]),
  ]),
  Talk('noa_fear', Who.noa, Place.court, (s) => s.now >= 4, const [
    Line('……眠れないから、打ってるだけだ。', '...I could not sleep. So I am hitting.', _hips, _focus, _wide),
    Line('順位が上がるほど、下が見える。', 'The higher I climb, the more I see the drop.', _cross, _worry),
    Line('おまえは、こわくないのか。', 'Are you not afraid?', _neck, _worry, _close),
  ], const [
    Reply(Say('こわい。だから練習してる', 'I am. That is why I train'), 2, [
      Line('……そうか。おまえも、か。', '...I see. You too.', _hips, _surprise, _close),
      Line('……少し、眠れそうだ。', '...I might sleep a little now.', _chest, _warm),
    ]),
    Reply(Say('上しか見てない', 'I only look up'), 1, [
      Line('……うらやましいよ。そういうところが。', '...I envy that about you.', _neck, _warm, _close, .4),
    ]),
    Reply(Say('早く寝たほうがいい', 'You should get some sleep'), 0, [
      Line('……母親みたいなことを言うな。', '...You sound like my mother.', _cross, _surprise, _close),
    ]),
  ], plain: true),
  Talk('noa_back', Who.noa, Place.locker, (s) => s.bondOf(Who.noa) <= -2, const [
    Line('……最近、目が合わないな。', '...You do not look at me these days.', _hips, _focus, _wide, .5),
    Line('おれは、言い方を知らない。', 'I am not good with words.', _neck, _worry, _close, .4),
  ], const [
    Reply(Say('こっちも悪かった', 'I was wrong too'), 4, [
      Line('……ああ。', '...Yeah.', _hips, _warm, _close),
      Line('コートで会おう。いつもどおりに。', 'See you on court. Same as always.', _open, _warm),
    ]),
    Reply(Say('気のせいだ', 'You are imagining it'), 1, [
      Line('……なら、いい。', '...Then fine.', _cross, _worry, _close, .5),
    ]),
  ]),

  // ---- 母 ----
  Talk('mother_meet', Who.mother, Place.phone, (s) => s.now <= 3, const [
    Line('もしもし？　ごはん食べてる？', 'Hello? Are you eating?', _open, _joy, _wide),
    Line('あなたの部屋、そのままにしてあるからね。', 'I left your room just the way it was.', _hips, _warm),
    Line('それで……さびしくない？', 'So... are you lonely?', _chest, _worry, _close),
  ], const [
    Reply(Say('食べてるよ。大丈夫', 'I am eating. I am fine'), 1, [
      Line('その「大丈夫」は、半分くらい信じておくわ。', 'I will believe about half of that "fine."', _hips, _warm, _close),
    ]),
    Reply(Say('ちょっとだけ、さびしい', 'A little lonely'), 2, [
      Line('……そう。言ってくれて、うれしい。', '...I see. I am glad you told me.', _chest, _warm, _close),
      Line('今度、煮物を送るわね。冷凍で！', 'I will send you some stew. Frozen!', _pump, _joy),
    ], feel: .3),
    Reply(Say('いま忙しいんだ。またね', 'I am busy right now. Bye'), -1, [
      Line('あ、ごめんね。体に気をつけて……。', 'Oh, sorry. Take care of your...', _neck, _worry, _close),
      Line('（電話は、もう切れていた）', '(The call had already ended.)', _hips, _worry, _close, .5),
    ]),
  ]),
  Talk('mother_tired', Who.mother, Place.phone, (s) => s.fatigue >= 38, const [
    Line('声が、いつもと違う。', 'Your voice sounds different.', _hips, _worry, _wide),
    Line('お母さんには、わかるのよ。', 'A mother can tell.', _chest, _warm),
    Line('最後に、ちゃんと眠れたのはいつ？', 'When did you last sleep properly?', _open, _worry, _close),
  ], const [
    Reply(Say('……覚えてない', '...I do not remember'), 2, [
      Line('じゃあ、今日は覚えていられるくらい寝なさい。', 'Then sleep enough tonight to remember it.', _open, _warm, _close),
      Line('電話、つないだままでもいいわよ。', 'We can leave the call on, if you like.', _chest, _warm),
    ], feel: .3),
    Reply(Say('みんな疲れてる。同じだよ', 'Everyone is tired out here'), 0, [
      Line('みんなの話は、していないの。', 'I am not asking about everyone.', _cross, _worry, _close),
    ]),
    Reply(Say('心配しすぎだって', 'You worry too much'), -1, [
      Line('そうね。……そうよね。', 'You are right. ...I suppose you are.', _neck, _worry, _close, .5),
    ]),
  ]),
  Talk('mother_win', Who.mother, Place.phone, (s) => s.titles > 0, const [
    Line('見たわよ！　優勝の写真！', 'I saw it! The photo with the trophy!', _pump, _joy, _wide),
    Line('冷蔵庫に貼ったの。3枚とも。', 'I put it on the fridge. All three copies.', _open, _joy),
    Line('お父さんとね、何回も見返しちゃった。', 'Your father and I keep going back to look.', _chest, _warm, _close),
  ], const [
    Reply(Say('次も、見ててよ', 'Keep watching. There will be more'), 2, [
      Line('もちろん。いちばん古いファンだもの。', 'Of course. We are your oldest fans.', _chest, _warm, _close),
    ], feel: .3),
    Reply(Say('次は、本物の皿を見せる', 'Next time I will bring you the real plate'), 1, [
      Line('まあ、大変。冷蔵庫に貼れないじゃない！', 'Oh no. That will not go on the fridge!', _pump, _joy, _close),
    ]),
    Reply(Say('3枚は貼りすぎだよ', 'Three is too many'), 1, [
      Line('じゃあ、1枚は玄関にするわね。', 'Then one goes by the front door.', _hips, _joy, _close),
    ]),
  ]),
  Talk('mother_work', Who.mother, Place.home, (s) => s.now >= 4, const [
    Line('あら、急に帰ってくるなんて！', 'Oh! You should have told me you were coming!', _open, _surprise, _wide),
    Line('このエプロン？　……ちょっと、朝だけお店を手伝ってるの。', 'This apron? ...I just help at a shop. Only mornings.', _neck, _worry, _mid, .5),
    Line('楽しいのよ。本当に。', 'It is fun. Really.', _hips, _joy, _close, .4),
  ], const [
    Reply(Say('無理してない？', 'Are you pushing yourself?'), 2, [
      Line('それは、こっちのせりふ。', 'That is my line.', _open, _warm, _close),
      Line('座って。何か作るから。', 'Sit. I will make you something.', _hips, _joy),
    ]),
    Reply(Say('必ず、返すから', 'I will pay you back. I promise'), 1, [
      Line('貸した覚えは、ありません。', 'I do not remember lending you anything.', _cross, _warm, _close),
      Line('好きなことをして。それでおあいこ。', 'Do what you love. Then we are even.', _chest, _warm),
    ]),
    Reply(Say('（気づかないふりをする）', '(Pretend not to notice)'), 0, [
      Line('……お茶、いれるわね。', '...I will make some tea.', _hips, _warm, _close, .5),
    ]),
  ], plain: true),
  Talk('mother_open', Who.mother, Place.home, (s) => s.bondOf(Who.mother) >= 4, const [
    Line('ねえ、笑わないで聞いてくれる？', 'Promise you will not laugh?', _neck, _warm, _wide),
    Line('お母さん、テニスのルールを勉強したの。', 'I have been studying the rules of tennis.', _pump, _joy),
    Line('大事な試合の日、見に行ってもいい？', 'May I come and watch, when it is a big match?', _chest, _worry, _close),
  ], const [
    Reply(Say('来てほしい。いちばん前で', 'Please come. Front row'), 2, [
      Line('……っ。お弁当、何がいい？', '...What would you like for lunch?', _chest, _joy, _close),
      Line('大きい声で応援するからね！', 'I will cheer so loudly!', _pump, _joy),
    ], act: Act.open),
    Reply(Say('緊張するから、家で見てて', 'I would be nervous. Watch from home'), 0, [
      Line('そうよね。テレビの前で、正座して見るわ。', 'Of course. I will sit up straight in front of the TV.', _hips, _warm, _close),
    ]),
  ]),
  Talk('mother_back', Who.mother, Place.phone, (s) => s.bondOf(Who.mother) <= -2, const [
    Line('……もしもし。よかった、出てくれて。', '...Hello. Oh good, you picked up.', _neck, _worry, _wide),
    Line('用事はないの。声が聞きたかっただけ。', 'It is nothing. I only wanted to hear your voice.', _chest, _worry, _close),
  ], const [
    Reply(Say('ずっと電話しなくて、ごめん', 'I am sorry I have not called'), 4, [
      Line('いいの。元気なら、それでいいの。', 'It is all right. As long as you are well.', _chest, _warm, _close),
      Line('……ごはん、食べてる？', '...Are you eating?', _open, _joy),
    ], feel: .3),
    Reply(Say('元気だよ。じゃあね', 'I am well. Bye'), 1, [
      Line('うん。またね。……またね。', 'Yes. Bye now. ...Bye now.', _hips, _worry, _close, .5),
    ]),
  ]),

  // ---- トレーナー ----
  Talk('trainer_meet', Who.trainer, Place.clinic, (s) => s.now <= 3, const [
    Line('はい、力を抜いて。新人さんだね。', 'There, relax. You are the new one.', _open, _warm, _wide),
    Line('30年、選手の体を見てきたよ。', 'I have looked after players for thirty years.', _hips, _warm),
    Line('1つだけ約束してくれるかい。痛いときは、痛いと言う。', 'Promise me one thing. When it hurts, say so.', _chest, _focus, _close),
  ], const [
    Reply(Say('約束します', 'I promise'), 2, [
      Line('うん。その約束を守った子は、長くやれる。', 'Good. The ones who keep it last a long time.', _hips, _warm, _close),
    ]),
    Reply(Say('痛くても、出たい試合があったら？', 'What if I want to play anyway?'), 1, [
      Line('……正直でいいね。', '...You are honest.', _neck, _surprise, _close),
      Line('そのときは、いっしょに考えよう。黙って出るのだけは、なしだ。', 'Then we decide together. Just never hide it from me.', _open, _warm),
    ]),
    Reply(Say('痛みには強いほうです', 'I am good with pain'), -1, [
      Line('そう言う子が、いちばん心配なんだ。', 'Those are the ones I worry about most.', _cross, _worry, _close),
    ]),
  ]),
  Talk('trainer_heavy', Who.trainer, Place.clinic, (s) => s.fatigue >= 45, const [
    Line('ふくらはぎが、石みたいだ。', 'Your calves are like stone.', _hips, _worry, _wide),
    Line('走った分だけ強くなるのは、休んだ日のほうなんだよ。', 'You do not get stronger the day you run. You do it the day you rest.', _open, _focus),
    Line('明日は、どうする？', 'So, what about tomorrow?', _cross, _worry, _close),
  ], const [
    Reply(Say('休みます', 'I will rest'), 2, [
      Line('いい子だ。よく眠れるお茶をあげよう。', 'Good. Here is some tea to help you sleep.', _open, _warm, _close),
    ]),
    Reply(Say('軽くだけ、やらせてください', 'Just a light session'), 1, [
      Line('うん。軽く、の意味を2人で決めようか。', 'All right. Let us agree on what "light" means.', _cross, _warm, _close),
    ]),
    Reply(Say('休んだら、置いていかれます', 'If I rest, I fall behind'), -1, [
      Line('……そう言って、追い越していった子を知らないんだ。', '...I have never seen that thought win anyone a race.', _neck, _worry, _close, .4),
    ]),
  ]),
  Talk('trainer_pain', Who.trainer, Place.clinic, (s) => s.painCount > 0 || s.comingBack, const [
    Line('黙って出たね。', 'You played on it.', _cross, _worry, _wide),
    Line('怒ってはいない。間に合わなかった自分に、腹が立つだけだ。', 'I am not angry with you. Only that I was too late.', _neck, _worry, _mid, .4),
    Line('次は、もっと早く教えてくれるかい。', 'Will you tell me sooner next time?', _open, _worry, _close),
  ], const [
    Reply(Say('すみません。必ず言います', 'I am sorry. I will'), 3, [
      Line('うん。それで十分だ。さあ、うつぶせに。', 'Good. That is enough. Now, face down.', _hips, _warm, _close),
    ]),
    Reply(Say('あの試合は、出たかったんです', 'I had to play that match'), 1, [
      Line('わかるよ。わかるから、困るんだ。', 'I understand. That is what makes this hard.', _chest, _warm, _close),
    ]),
    Reply(Say('自分の体は、自分が知っています', 'I know my own body'), -2, [
      Line('……そうか。じゃあ、私は氷だけ置いておくよ。', '...I see. Then I will just leave the ice here.', _hips, _worry, _close, .6),
    ]),
  ]),
  Talk('trainer_story', Who.trainer, Place.clinic, (s) => s.year == 0 && s.slot >= 4, const [
    Line('このテープの巻き方はね、昔の選手に教わったんだ。', 'An old player taught me to tape like this.', _hips, _warm, _wide),
    Line('38歳まで、コートに立っていたよ。', 'They stayed on court until thirty-eight.', _open, _joy),
    Line('君は、何歳までやりたい？', 'How long do you want to play?', _hips, _warm, _close),
  ], const [
    Reply(Say('その人より、長く', 'Longer than they did'), 2, [
      Line('はは。じゃあ、私も長生きしないとね。', 'Ha. Then I had better live a long time too.', _chest, _joy, _close),
    ]),
    Reply(Say('考えたこともありません', 'I never thought about it'), 1, [
      Line('18歳はそれでいい。考えるのは、私の仕事だ。', 'At eighteen, that is fine. Thinking about it is my job.', _open, _warm, _close),
    ]),
    Reply(Say('太く短くでもいいです', 'Short and bright is fine by me'), 0, [
      Line('……みんな、18のときはそう言うんだ。', '...They all say that at eighteen.', _neck, _warm, _close, .4),
    ]),
  ], plain: true),
  Talk('trainer_open', Who.trainer, Place.clinic, (s) => s.bondOf(Who.trainer) >= 4, const [
    Line('ちょっと、手を見せて。', 'Let me see your hand.', _open, _warm, _wide),
    Line('君は、痛くなる前に黙る癖がある。最近わかってきた。', 'You go quiet just before something hurts. I have noticed.', _hips, _focus),
    Line('これからは、君が言う前に声をかけてもいいかい。', 'From now on, may I speak up before you do?', _chest, _warm, _close),
  ], const [
    Reply(Say('お願いします', 'Please do'), 2, [
      Line('よし。少しうるさい年寄りになるよ。', 'Good. I will be a slightly noisy old man.', _hips, _joy, _close),
    ], act: Act.open),
    Reply(Say('自分で気づけるようになりたいです', 'I want to notice it myself'), 1, [
      Line('それが一番いい。困ったら、いつでもおいで。', 'That is the best way. Come any time you need me.', _open, _warm, _close),
    ]),
  ]),
  Talk('trainer_serious', Who.trainer, Place.clinic, (s) => s.bondOf(Who.trainer) <= -4, const [
    Line('……少し、いいかい。', '...Do you have a moment?', _hips, _worry, _wide),
    Line('壊れていくのを見ているだけなら、私はいらない。', 'If all I do is watch you break, you do not need me.', _neck, _worry, _mid, .4),
    Line('私の言葉は、まだ届くかな。', 'Can you still hear what I say?', _open, _worry, _close),
  ], const [
    Reply(Say('届いています。変わります', 'I can. I will change'), 0, [
      Line('……うん。もう一度、最初の約束からだ。', '...All right. Back to that first promise.', _chest, _warm, _close),
    ], act: Act.stay),
    Reply(Say('自分のやり方で行きます', 'I will do it my way'), 0, [
      Line('わかった。体を、大事に。', 'I understand. Take care of that body.', _hips, _worry, _close, .5),
    ], act: Act.leave),
  ]),
];

/// 年末を、いちばん近い人と過ごす。年に1度だけ。
final decembers = <Talk>[
  Talk('dec_mira', Who.coach, Place.court, (s) => true, const [
    Line('今年の記録、まとめておいたわ。最後のページだけ白紙よ。', 'I put your year together. Only the last page is blank.', _hips, _warm, _wide),
    Line('1月のあなたは、負けるとすぐに下を向いた。', 'In January you looked down every time you lost.', _cross, _focus),
    Line('今は、相手を見ている。それがいちばんの成績。', 'Now you look at your rival. That is your best result.', _chest, _warm, _close),
  ], const [
    Reply(Say('白紙のページは、何に使いますか', 'What is the blank page for?'), 1, [
      Line('来年の最初の1行よ。あなたが書きなさい。', 'The first line of next year. You write it.', _open, _warm, _close),
    ]),
    Reply(Say('1年、ありがとうございました', 'Thank you for this year'), 1, [
      Line('……お礼は、引退の日に聞くわ。', '...Save that for the day you retire.', _hips, _joy, _close),
    ]),
  ], coach: Coach.mira),
  Talk('dec_dante', Who.coach, Place.court, (s) => true, const [
    Line('見ろ、おまえの靴だ。今年つぶした分、全部とってある。', 'Look, your shoes. Every pair you wore out this year.', _pump, _joy, _wide),
    Line('どれも、右のかかとから減ってる。最後まで追った証拠だ。', 'All worn at the right heel. You chased everything.', _open, _warm),
    Line('おれは、こういうのに弱いんだ……。', 'This kind of thing gets to me...', _neck, _regret, _close, .4),
  ], const [
    Reply(Say('泣いてます？', 'Are you crying?'), 1, [
      Line('汗だ！　12月の汗だ！', 'It is sweat! December sweat!', _pump, _shout, _close),
    ]),
    Reply(Say('来年は、もっと減らします', 'I will wear out more next year'), 1, [
      Line('言ったな。箱を、もう1つ用意しておく！', 'You said it. I will get another box!', _pump, _joy, _close),
    ]),
  ], coach: Coach.dante),
  Talk('dec_yuna', Who.coach, Place.court, (s) => true, const [
    Line('年末の発表です。私の予想が外れたの、今年は31回。', 'Year-end report. My predictions missed thirty-one times.', _hips, _joy, _wide),
    Line('外れたのは、だいたい、あなたがねばった試合。', 'Mostly the matches where you refused to go away.', _open, _surprise),
    Line('計算どおりにならない人を見るのって、楽しいね。', 'It is fun to watch someone the math cannot hold.', _chest, _warm, _close),
  ], const [
    Reply(Say('来年は、何回外れそう？', 'How many misses next year?'), 1, [
      Line('それを予想したら、つまらないでしょ。', 'Predicting that would spoil it.', _hips, _joy, _close),
    ]),
    Reply(Say('データのおかげです', 'It was thanks to your data'), 1, [
      Line('半分はね。もう半分は、まだ名前がないの。', 'Half of it. The other half does not have a name yet.', _open, _warm, _close),
    ]),
  ], coach: Coach.yuna),
  Talk('dec_elder', Who.coach, Place.court, (s) => true, const [
    Line('今年の試合を、全部つけてあったんだ。汚い字だけどな。', 'I kept notes on every match this year. Forgive the handwriting.', _hips, _warm, _wide),
    Line('読み返したら、勝った日より、負けた次の日のほうが長く書いてある。', 'Reading it back, I wrote more about the days after you lost.', _open, _focus),
    Line('いちばん見ていたいのは、あの日の練習なんだろうな。', 'I suppose those are the practices I most wanted to watch.', _chest, _warm, _close),
  ], const [
    Reply(Say('来年も、隣で書いていて', 'Keep writing next year, right beside me'), 1, [
      Line('ああ。新しい鉛筆を、削っておく。', 'I will. Let me sharpen a new pencil.', _hips, _joy, _close),
    ]),
    Reply(Say('少し、読ませて', 'Let me read a little'), 1, [
      Line('だめだ。引退の日まで、とっておきなさい。', 'No. Save it for the day you retire.', _neck, _joy, _close),
    ]),
  ], coach: Coach.elder),
  Talk('dec_noa', Who.noa, Place.court, (s) => true, const [
    Line('……年末まで打ってるのは、おまえくらいだ。', '...You are the only one still hitting in December.', _cross, _focus, _wide),
    Line('ジュニアのころから、最後に帰るのはいつも2人だった。', 'Even as juniors, we were always the last two to leave.', _hips, _warm),
    Line('来年も、いるんだろ。', 'You will be here next year. Right?', _cross, _worry, _close, .3),
  ], const [
    Reply(Say('いるよ。次は、もっと大きな会場に', 'I will. On a bigger stage'), 1, [
      Line('……ふん。先に行って、待ってる。', '...Hm. I will go ahead and wait.', _hips, _joy, _close),
    ]),
    Reply(Say('最後の1球、打つ？', 'One last ball?'), 1, [
      Line('1球で終わったことが、あったか？', 'Has it ever been just one?', _cross, _warm, _close),
    ]),
  ]),
  Talk('dec_mother', Who.mother, Place.home, (s) => true, const [
    Line('おかえり。お鍋、もうすぐだからね。', 'Welcome home. Dinner is almost ready.', _open, _joy, _wide),
    Line('冷蔵庫の写真、1枚ふやしたの。見て。', 'I put one more photo on the fridge. Look.', _pump, _joy),
    Line('1月に出ていったときより、いい顔してる。', 'You look better than the day you left in January.', _chest, _warm, _close),
  ], const [
    Reply(Say('来年も、写真ふやすね', 'I will bring you another next year'), 1, [
      Line('じゃあ、冷蔵庫も大きくしないとね。', 'Then we will need a bigger fridge.', _hips, _joy, _close),
    ]),
    Reply(Say('……ただいま', '...I am home'), 1, [
      Line('うん。おかえり。', 'Yes. Welcome home.', _chest, _warm, _close),
    ]),
  ]),
  Talk('dec_trainer', Who.trainer, Place.clinic, (s) => true, const [
    Line('今年最後の点検だ。……うん、よく働いた足だね。', 'Last check of the year. ...Yes, these legs worked hard.', _open, _warm, _wide),
    Line('1月と12月で、同じ体に見えるかい？　まるで違うよ。', 'Think it is the same body as in January? Not at all.', _hips, _warm),
    Line('この手が覚えている。来年は、もっと遠くまで行ける。', 'My hands remember. Next year it can go further.', _chest, _focus, _close),
  ], const [
    Reply(Say('お正月は、ちゃんと休みます', 'I will rest over the holidays'), 1, [
      Line('ほう。その言葉が、いちばんの土産だ。', 'Well. That is the best gift I could get.', _open, _joy, _close),
    ]),
    Reply(Say('来年も、お願いします', 'I will need you next year too'), 1, [
      Line('こちらこそ。長生きの理由が増えたよ。', 'Likewise. One more reason to live long.', _chest, _joy, _close),
    ]),
  ]),
];

/// 2年目からの場面。世界と一緒に、みんなも年を取る。
final laters = <Talk>[
  Talk('noa_past', Who.noa, Place.locker, (s) => s.year >= 2 && s.rank < s.rivalRank, const [
    Line('……順位表、見たか。', '...Did you see the rankings?', _cross, _focus, _wide),
    Line('おれの名前の上に、おまえがいる。', 'Your name is above mine.', _hips, _focus),
    Line('紙を1枚、丸めて捨てた。それだけだ。', 'I crumpled the page and threw it away. That is all.', _neck, _worry, _close, .5),
  ], const [
    Reply(Say('すぐ取り返しに来るんだろ', 'You will be back for it'), 2, [
      Line('……もう、来てる。', '...I am already here.', _hips, _warm, _close),
    ]),
    Reply(Say('上は、風が強いよ', 'It is windy up here'), 0, [
      Line('……腹の立つ言い方だ。覚えておく。', '...I hate how you said that. I will remember it.', _cross, _focus, _close),
    ], feel: .3),
  ]),
  Talk('noa_few', Who.noa, Place.locker, (s) => s.age >= 24, const [
    Line('……ジュニアの決勝の写真、まだ持ってるか。', '...Do you still have the photo from the junior final?', _hips, _focus, _wide),
    Line('8人写ってる。今も打ってるのは、2人だけだ。', 'Eight of us in it. Only two still play.', _neck, _worry),
    Line('……おまえと、おれだ。', '...You and me.', _cross, _warm, _close),
  ], const [
    Reply(Say('残りの6人の分まで、とは言わない', 'I will not say we play for the other six'), 2, [
      Line('……ああ。自分の分だけで、手いっぱいだ。', '...No. Playing for myself is hard enough.', _hips, _warm, _close),
    ]),
    Reply(Say('最後の1人になるのは、こっちだ', 'I will be the last one standing'), 1, [
      Line('……それは、譲らない。', '...I am not giving you that.', _cross, _focus, _close),
    ]),
  ]),
  Talk('noa_star', Who.noa, Place.court, (s) => s.age >= 31, const [
    Line('……ソーレと打った。10歳下の。', '...I played Sorre. The one ten years younger.', _hips, _focus, _wide),
    Line('球を打つ前に、もう足がそこにいる。昔のおれたちみたいに。', 'Their feet are there before the ball. The way ours used to be.', _open, _worry),
    Line('……悔しいより先に、きれいだと思った。', '...Before it stung, I thought it was beautiful.', _neck, _warm, _close, .4),
  ], const [
    Reply(Say('でも、読み合いなら負けない', 'We can still out-think them'), 2, [
      Line('……そうだな。あいつはまだ、負け方を知らない。', '...True. That kid does not know how to lose yet.', _cross, _focus, _close),
    ], feel: .3),
    Reply(Say('こっちも、そう思われてたのかな', 'Maybe someone thought that about us'), 2, [
      Line('……誰も言わなかったな。だから、今言っておく。', '...Nobody ever said so. So I am saying it now.', _chest, _warm, _close),
    ]),
  ]),
  Talk('noa_end', Who.noa, Place.court, (s) => s.age == Roster.rivalLast && s.slot >= 3, const [
    Line('……今年で、終わりにする。', '...This is my last year.', _hips, _warm, _wide),
    Line('ひざは、まだ動く。ただ、朝、行きたいと思わなかった。初めてだ。', 'The knees still work. But one morning I did not want to go. That was a first.', _open, _warm),
    Line('負けるのがこわくなくなったら、やめると決めてた。', 'I always said I would stop when losing no longer scared me.', _chest, _warm, _close),
  ], const [
    Reply(Say('……いなくなるのは、困る', '...I need you around'), 3, [
      Line('……おまえが最初だ。そう言ったのは。', '...You are the first to say so.', _hips, _surprise, _close),
      Line('最後まで見てる。客席で、いちばんうるさくしてやる。', 'I will watch to the end. The loudest one in the stands.', _open, _joy),
    ]),
    Reply(Say('長い間、ありがとう', 'Thank you. For all of it'), 3, [
      Line('……やめろ。まだ何試合か残ってる。', '...Stop it. I still have matches left.', _neck, _warm, _close, .5),
      Line('……こちらこそ、だ。', '...But. You too.', _chest, _warm),
    ]),
  ]),
  Talk('mother_clip', Who.mother, Place.home, (s) => s.year >= 2, const [
    Line('ちょっと来て。押し入れの箱、見せてあげる。', 'Come here. Let me show you the box in the closet.', _open, _joy, _wide),
    Line('あなたの記事。切り抜いたら、3冊になっちゃった。', 'Your articles. I cut them out, and now there are three books.', _hips, _joy),
    Line('負けた日のも、あるのよ。写真、いい顔してるから。', 'The losses are in here too. You look so alive in them.', _chest, _warm, _close),
  ], const [
    Reply(Say('負けた日のは、捨ててよ', 'Throw out the losses'), 1, [
      Line('だめ。ここが、いちばん厚いんだから。', 'No. Those are the thickest pages.', _open, _joy, _close),
    ]),
    Reply(Say('……4冊目も、作れるようにするよ', '...I will fill a fourth one'), 2, [
      Line('のり、買い足しておくね。', 'I had better buy more glue.', _hips, _joy, _close),
    ]),
  ]),
  Talk('mother_age', Who.mother, Place.home, (s) => s.age >= 29, const [
    Line('わたしね、老眼鏡を作ったの。', 'I got myself reading glasses.', _open, _warm, _wide),
    Line('テレビの点数が見えなくて。あなたの試合、大事なところで目を細めちゃうから。', 'I could not read the score on TV. I kept squinting at the big points.', _hips, _joy),
    Line('お互い、いい年になったねえ。', 'We are both getting on, aren\'t we.', _chest, _warm, _close),
  ], const [
    Reply(Say('こっちは、まだ若いつもりだけど', 'Speak for yourself'), 1, [
      Line('あら。朝、ひざに手をついて立ってたくせに。', 'Oh? I saw you push off your knees this morning.', _open, _joy, _close),
    ]),
    Reply(Say('点数、大きく映るように勝つよ', 'I will win by enough that you can tell'), 2, [
      Line('じゃあ、めがねは置いておこうかな。', 'Then I will leave the glasses on the shelf.', _hips, _joy, _close),
    ]),
  ]),
  Talk('mother_free', Who.mother, Place.home, (s) => s.age >= 33, const [
    Line('「いつまでやるの」って、もう聞かないことにしたの。', 'I have decided to stop asking how long you will play.', _hips, _warm, _wide),
    Line('聞かれるのが、いちばん困るでしょう？', 'That is the question you like least, isn\'t it?', _chest, _warm, _close),
    Line('やめた次の日の朝ごはんだけ、決めてあるからね。', 'I have only decided on breakfast, for the morning after you stop.', _open, _joy),
  ], const [
    Reply(Say('……何にするの？', '...What will it be?'), 2, [
      Line('ないしょ。急いで知らなくていいのよ。', 'A secret. No hurry to find out.', _hips, _joy, _close),
    ]),
    Reply(Say('もう少し、待たせるよ', 'You will have to wait a while'), 2, [
      Line('いいよ。待つのは、得意だから。', 'That is fine. I am good at waiting.', _chest, _warm, _close),
    ]),
  ]),
  Talk('trainer_step', Who.trainer, Place.clinic, (s) => s.age >= 28, const [
    Line('昨日の試合、半歩だ。気づいたかい？', 'Half a step, in yesterday\'s match. Did you notice?', _hips, _focus, _wide),
    Line('届くはずの球に、半歩足りなかった。けがじゃない。年だよ。', 'Half a step short of a ball you used to reach. Not an injury. Just the years.', _open, _warm),
    Line('足と息は、先に行く。だが頭は、これからが一番いい。', 'Legs and lungs go first. But the mind is only now reaching its best.', _chest, _focus, _close),
  ], const [
    Reply(Say('半歩ぶん、早く読みます', 'I will read it half a step sooner'), 2, [
      Line('うん。長くやる選手は、みんなそうした。', 'Good. Everyone who lasted did exactly that.', _open, _joy, _close),
    ]),
    Reply(Say('走り込みで取り返します', 'I will run it back'), 0, [
      Line('取り返せる日もある。……追いかけすぎると、足が先に終わるよ。', 'Some days you can. ...Chase it too hard and the legs quit first.', _neck, _worry, _close),
    ]),
  ]),
  Talk('trainer_years', Who.trainer, Place.clinic, (s) => s.age >= 32, const [
    Line('若いころの無理は、利息がつく。', 'What you borrowed from your body when young comes with interest.', _open, _focus, _wide),
    Line('請求書が来るのは、だいたい今ごろだ。', 'The bill usually arrives about now.', _hips, _warm),
    Line('何歳までできるかは、わたしにも言えない。だが、手は抜かないよ。', 'I cannot tell you how many years are left. But I will not cut a corner.', _chest, _warm, _close),
  ], const [
    Reply(Say('1年でも長く、お願いします', 'Every extra year counts'), 2, [
      Line('じゃあ今日は、休む日だ。ほら、寝た寝た。', 'Then today is for rest. Go on, lie down.', _open, _joy, _close),
    ]),
    Reply(Say('短くていい。強くいたい', 'Short is fine. I want to be strong'), 1, [
      Line('……その目は、止めても無駄な目だね。', '...I know that look. No use stopping you.', _neck, _worry, _close),
    ]),
  ]),
  Talk('mira_years', Who.coach, Place.court, (s) => s.age >= 28, const [
    Line('昔の試合を見返していたの。18歳のあなた。', 'I was watching an old match. You, at eighteen.', _hips, _warm, _wide),
    Line('速い。そして、何も見えていない。', 'So fast. And seeing nothing at all.', _cross, _warm),
    Line('今のあなたは、逆。わたしは今のほうが好きよ。', 'Now it is the reverse. I prefer this one.', _chest, _warm, _close),
  ], const [
    Reply(Say('めずらしく、褒めましたね', 'That was almost a compliment'), 2, [
      Line('……録音していないでしょうね。', '...I hope you were not recording.', _neck, _surprise, _close),
    ]),
    Reply(Say('両方あれば、よかったのに', 'I wish I had both'), 1, [
      Line('みんな、そう言うわ。わたしもよ。', 'Everyone says so. I did too.', _hips, _warm, _close),
    ]),
  ], coach: Coach.mira),
  Talk('dante_years', Who.coach, Place.court, (s) => s.age >= 28, const [
    Line('今日の走り込みは、半分だ！', 'Half the running today!', _hips, _joy, _wide),
    Line('……変な顔をするな。おれだって、寝ないで考えた。', '...Do not look at me like that. I lost sleep over it.', _neck, _worry),
    Line('全部走って終わるか、最後にもう1本走れるか。おまえには、後のほうになってほしい！', 'Running everything, or still running at the end. I want you to be the second!', _pump, _shout, _close),
  ], const [
    Reply(Say('半分なら、倍の本気で走ります', 'Then I will run it twice as hard'), 2, [
      Line('それじゃ同じだ！　……だが、好きだ！', 'That is the same thing! ...But I love it!', _pump, _joy, _close),
    ]),
    Reply(Say('残りの半分は、何をしますか', 'What about the other half?'), 2, [
      Line('頭だ！　おれと一緒に、椅子に座るぞ！', 'The head! We are going to sit in chairs, you and I!', _open, _joy, _close),
    ]),
  ], coach: Coach.dante),
  Talk('yuna_years', Who.coach, Place.court, (s) => s.age >= 28, const [
    Line('面白い数字が出たよ。', 'I found an interesting number.', _open, _joy, _wide),
    Line('足は少し遅くなったのに、最初の一歩は昔より早い。', 'You are a little slower, but your first step comes earlier than ever.', _hips, _surprise),
    Line('これ、データじゃ説明できないの。たぶん「経験」ってやつ。', 'The data cannot explain it. I think it is called experience.', _chest, _warm, _close),
  ], const [
    Reply(Say('説明できるまで、付き合うよ', 'I will stay until you can explain it'), 2, [
      Line('じゃあ、当分やめられないね。', 'Then you cannot quit for quite a while.', _open, _joy, _close),
    ]),
    Reply(Say('勘だよ、ただの', 'It is just a hunch'), 1, [
      Line('その「ただの」が、いちばん高いんだってば。', 'That "just" is the most expensive part.', _hips, _joy, _close),
    ]),
  ], coach: Coach.yuna),
];

bool _cold(Season s, Who w) => s.bondOf(w) <= -2;
bool _near(Season s, Who w) => s.bondOf(w) >= 4;

/// 4大大会のある月の、張りつめたひとこと。出られるときと、出られないとき。
final eves = <Word>[
  Word(Who.coach, (s) => s.inSlam, const Say('4大大会よ。……私も、昨日は眠れなかった。', 'It is a grand slam. ...I did not sleep either.'), coach: Coach.mira),
  Word(Who.coach, (s) => !s.inSlam, const Say('4大大会は、よく見ておきなさい。次はあなたの番よ。', 'Watch the slam closely. Your turn is next.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.inSlam, const Say('4大大会だ。今日は、おれも大声を出さない。', 'It is a grand slam. Even I will keep my voice down.'), coach: Coach.dante),
  Word(Who.coach, (s) => !s.inSlam, const Say('世の中は4大大会だ。悔しいか？　なら走れ！', 'The slam is on without us. Does it sting? Then run!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.inSlam, const Say('4大大会だけは、計算しないことにしてるの。', 'I never run the numbers on a grand slam.'), coach: Coach.yuna),
  Word(Who.coach, (s) => !s.inSlam, const Say('4大大会に出る道のり、もう計算してあるよ。', 'I have already worked out our road to a slam.'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.inSlam, const Say('4大大会だ。わたしの分まで、緊張しなくていい。', 'It is a grand slam. You do not have to be nervous for both of us.'), coach: Coach.elder),
  Word(Who.coach, (s) => !s.inSlam, const Say('あの芝の匂いを、まだ覚えている。おまえも、もうすぐだ。', 'I can still smell that grass. You will be there soon.'), coach: Coach.elder),
  Word(Who.trainer, (s) => s.inSlam, const Say('今夜は早く寝なさい。4大大会は、体が先に緊張する。', 'Sleep early. At a slam, the body gets nervous first.')),
  Word(Who.trainer, (s) => !s.inSlam, const Say('4大大会の選手も、みんなどこかが痛いんだよ。', 'Even at the slams, everyone is hurting somewhere.')),
  Word(Who.mother, (s) => s.inSlam, const Say('（朝から3回、着信があった）', '(Three missed calls since morning.)')),
  Word(Who.mother, (s) => !s.inSlam, const Say('4大大会、テレビでやるね。帰ってきたら見ようか。', 'The slam is on TV. Shall we watch when you come home?')),
  Word(Who.noa, (s) => s.inSlam, const Say('……この月だけは、話しかけるな。', '...Do not talk to me this month.')),
  Word(Who.noa, (s) => !s.inSlam, const Say('……4大大会は、見るものじゃない。出るものだ。', '...A grand slam is not for watching. It is for playing.')),
  Word(Who.coach, (s) => s.inSlam, const Say('荷物は半分でいいわ。集中だけ、多めに持って。', 'Pack half as much. Bring twice the focus.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.inSlam, const Say('ここでは、いつもどおりが一番むずかしいのよ。', 'Here, doing the usual is the hardest thing.'), coach: Coach.mira),
  Word(Who.coach, (s) => !s.inSlam, const Say('あの舞台の映像を、10年分見たわ。次に使うために。', 'I watched ten years of that stage. For when we need it.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.inSlam, const Say('腹に手を当てろ。鳴ってるだろ？　それでいい！', 'Hand on your stomach. Feel it growl? That is fine!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.inSlam, const Say('でかい会場ほど、声は聞こえん。だから今、言っておく。行ってこい！', 'You will not hear me in there. So I say it now. Go!'), coach: Coach.dante),
  Word(Who.coach, (s) => !s.inSlam, const Say('テレビは消せ！　おまえの4大大会は、ここから始まる！', 'Turn off the TV! Your grand slam starts right here!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.inSlam, const Say('みんな緊張してる。数えたら、あなたが一番ましだった。', 'Everyone is nervous. I checked. You are the least bad.'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.inSlam, const Say('お守り、作った。中身は統計。', 'I made you a charm. There are statistics inside.'), coach: Coach.yuna),
  Word(Who.coach, (s) => !s.inSlam, const Say('出てる人たちの弱点、今のうちに集めとくね。', 'I will collect their weak spots while they play.'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.inSlam, const Say('わたしは、入口の階段で靴ひもを踏んだ。足元だけ、見ていきなさい。', 'I stepped on my own laces on those stairs. Watch your feet.'), coach: Coach.elder),
  Word(Who.coach, (s) => s.inSlam, const Say('あの場所は、逃げない。だから、急がなくていい。', 'That court is not going anywhere. No need to hurry.'), coach: Coach.elder),
  Word(Who.coach, (s) => !s.inSlam, const Say('出られない年に、いちばん練習した。悪くない年だったよ。', 'The years I missed it, I trained the most. Not bad years.'), coach: Coach.elder),
  Word(Who.trainer, (s) => s.inSlam, const Say('包帯は巻き直しておいた。今日は、きつめだ。', 'I redid your tape. A little tighter today.')),
  Word(Who.trainer, (s) => s.inSlam, const Say('手が冷たいね。だいじょうぶ、みんな冷たい。', 'Cold hands. Do not worry, everyone has them.')),
  Word(Who.trainer, (s) => !s.inSlam, const Say('体を休めるなら、世の中が騒がしい今のうちだよ。', 'Rest now, while the world is looking elsewhere.')),
  Word(Who.mother, (s) => s.inSlam, const Say('近所の人がね、もう椅子を並べてるの。', 'The neighbors are already setting out chairs.')),
  Word(Who.mother, (s) => s.inSlam, const Say('勝っても負けても、カレーを作って待ってるから。', 'Win or lose, there will be curry waiting.')),
  Word(Who.mother, (s) => !s.inSlam, const Say('テレビの人たちも、だれかの子どもなのよね。', 'Those players on TV are somebody\'s children, too.')),
  Word(Who.noa, (s) => s.inSlam, const Say('……反対側の山にいる。落ちるなよ。', '...I am in the other half. Do not lose before we meet.')),
  Word(Who.noa, (s) => s.inSlam, const Say('……靴ひも、3回結び直した。笑うな。', '...I tied my laces three times. Do not laugh.')),
  Word(Who.noa, (s) => !s.inSlam, const Say('……来年は、隣のロッカーにいろ。', '...Next year, be at the next locker.')),
];

/// 本拠地でのひとこと。すれ違っている人は [Word.far] だけ、いま起きたこと（[Word.hot]）が先、ほかは順に替わる。
final words = <Word>[
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……今日の予定は、紙に書いておいたわ。', '...I left the plan on paper.'), coach: Coach.mira, far: true),
  Word(Who.coach, (s) => s.champion, const Say('いい優勝だった。もう次を調べてあるわ。', 'A good title. I have already studied the next one.'), coach: Coach.mira, hot: true),
  Word(Who.coach, (s) => s.firstLosses > 0, const Say('今のは、読めたはずよ。次は備えましょう。', 'You could have read that. Let us prepare.'), coach: Coach.mira, hot: true),
  Word(Who.coach, (s) => _near(s, Who.coach), const Say('ノート、昨日の分も読んだわ。悪くない。', 'I read last night\'s notes. Not bad.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.base > 0, const Say('いい場所ね。言い訳が1つ減ったわ。', 'A good place. One less excuse.'), coach: Coach.mira),
  Word(Who.coach, (s) => true, const Say('追い込む前に、相手を調べなさい。', 'Study your rival before you wear yourself out.'), coach: Coach.mira),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……来たか。始めるぞ。', '...You came. Let us start.'), coach: Coach.dante, far: true),
  Word(Who.coach, (s) => s.champion, const Say('優勝だ！　泣いてない、汗だ！', 'Champion! I am not crying, it is sweat!'), coach: Coach.dante, hot: true),
  Word(Who.coach, (s) => s.flaw != null, const Say('課題があるのは、伸びる証拠だ。逃げるな！', 'A flaw means room to grow. Do not run from it!'), coach: Coach.dante),
  Word(Who.coach, (s) => _near(s, Who.coach), const Say('おまえの足音で、調子がわかるようになった！', 'I can tell your form from your footsteps now!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.base > 0, const Say('線がまっすぐだ！　おれの目までよくなった気がする！', 'The lines are straight! I feel like my eyes got better!'), coach: Coach.dante),
  Word(Who.coach, (s) => true, const Say('足が動けば、心も動く！　走るぞ！', 'Move the legs and the heart follows! Let us run!'), coach: Coach.dante),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……データ、送っておいたから。', '...I sent you the data.'), coach: Coach.yuna, far: true),
  Word(Who.coach, (s) => s.champion, const Say('優勝の確率、低かったんだよ。最高！', 'The odds were terrible. That was wonderful!'), coach: Coach.yuna, hot: true),
  Word(Who.coach, (s) => s.flaw != null, const Say('苦手より、得意をのばそう。そのほうが早い。', 'Forget the weak spot. Build the strong one.'), coach: Coach.yuna),
  Word(Who.coach, (s) => _near(s, Who.coach), const Say('昨日の変な1本、夢に出てきたよ。', 'I dreamed about that strange ball of yours.'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.base > 0, const Say('ここのコート、弾み方が素直。前のも好きだったけど。', 'An honest bounce here. I liked the old one too, though.'), coach: Coach.yuna),
  Word(Who.coach, (s) => true, const Say('それ、もっと変にしていいよ。', 'You can make that even stranger.'), coach: Coach.yuna),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……今日は、離れて見ている。', '...I will watch from over there today.'), coach: Coach.elder, far: true),
  Word(Who.coach, (s) => s.champion, const Say('いい優勝だった。わたしのときより、客が立つのが早かった。', 'A fine title. The crowd stood up sooner than they did for me.'), coach: Coach.elder, hot: true),
  Word(Who.coach, (s) => s.flaw != null, const Say('課題は、逃げると追ってくる。わたしで試したから、確かだ。', 'Run from a flaw and it follows you. I tested that myself.'), coach: Coach.elder),
  Word(Who.coach, (s) => _near(s, Who.coach), const Say('隣にいると、自分がまだ打っている気がするよ。', 'Standing here, I feel as if I am still playing.'), coach: Coach.elder),
  Word(Who.coach, (s) => true, const Say('打つ前に、息を吐け。あとは好きにやりなさい。', 'Breathe out before you hit. The rest is up to you.'), coach: Coach.elder),
  Word(Who.trainer, (s) => _cold(s, Who.trainer), const Say('……湿布は、棚の上だよ。', '...The patches are on the shelf.'), far: true),
  Word(Who.trainer, (s) => s.load.index >= Load.heavy.index, const Say('足が重いね。休む勇気も、力のうちだ。', 'Heavy legs. It takes strength to rest.'), hot: true),
  Word(Who.trainer, (s) => _near(s, Who.trainer), const Say('今日の歩き方、いいよ。よく眠れたね。', 'You are walking well. You slept.')),
  Word(Who.trainer, (s) => s.bought.contains(Story.kids), const Say('直したコート、毎日にぎやかだよ。球が窓まで飛んでくる。', 'The repaired court is busy every day. Balls reach my window.')),
  Word(Who.trainer, (s) => true, const Say('練習の前に、少し伸ばしていきなさい。', 'Stretch a little before you start.')),
  Word(Who.mother, (s) => _cold(s, Who.mother), const Say('（着信が1件。伝言はなかった）', '(One missed call. No message.)'), far: true),
  Word(Who.mother, (s) => s.champion, const Say('おめでとう！　近所にも言っちゃった！', 'Congratulations! I told all the neighbors!'), hot: true),
  Word(Who.mother, (s) => s.money < 1500, const Say('お金のこと、ひとりで悩まないでね。', 'Do not worry about money all alone.'), hot: true),
  Word(Who.mother, (s) => s.bought.contains(Story.gift), const Say('テレビ、きれいよ。早くあなたを映してみたい。', 'The TV is beautiful. I cannot wait to see you on it.')),
  Word(Who.mother, (s) => true, const Say('ごはん食べてる？　野菜もね。', 'Are you eating? Vegetables too.')),
  Word(Who.noa, (s) => _cold(s, Who.noa), const Say('（すれ違ったが、目は合わなかった）', '(You passed each other without a glance.)'), far: true),
  Word(Who.noa, (s) => s.open.contains(Who.noa), const Say('……試合形式なら、付き合う。', '...I will join you for practice sets.')),
  Word(Who.noa, (s) => s.rank < s.rivalRank, const Say('……前にいるのは、今だけだ。', '...You are ahead. For now.')),
  Word(Who.noa, (s) => s.rank >= s.rivalRank, const Say('……先に行く。', '...I am going on ahead.')),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……練習表は、扉に貼ったわ。', '...The schedule is on the door.'), coach: Coach.mira, far: true),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……そう。あなたが決めたのなら。', '...I see. If that is what you decided.'), coach: Coach.mira, far: true),
  Word(Who.coach, (s) => true, const Say('昨日の自分より、昨日の相手を思い出して。', 'Forget yesterday\'s you. Remember yesterday\'s rival.'), coach: Coach.mira),
  Word(Who.coach, (s) => true, const Say('水は飲んだ？　……ならいいわ。始めましょう。', 'Have you had water? ...Good. Let us start.'), coach: Coach.mira),
  Word(Who.coach, (s) => true, const Say('勝った理由も、書いておくのよ。負けた理由だけじゃなく。', 'Write down why you won, too. Not only why you lost.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.age >= 28, const Say('若い子が増えたわね。でも、あなたのノートの厚さには勝てない。', 'So many young ones now. None has a notebook as thick as yours.'), coach: Coach.mira),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……球は出してある。', '...The balls are out.'), coach: Coach.dante, far: true),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……声を出す気分じゃ、ないんだ。', '...I do not feel like shouting today.'), coach: Coach.dante, far: true),
  Word(Who.coach, (s) => true, const Say('朝飯は食ったか！　2杯か！　3杯行け！', 'Had breakfast? Two bowls? Make it three!'), coach: Coach.dante),
  Word(Who.coach, (s) => true, const Say('空を見ろ！　……よし、下を向いてなかったな！', 'Look at the sky! ...Good, you were not looking down!'), coach: Coach.dante),
  Word(Who.coach, (s) => true, const Say('昨日より1歩だ！　2歩なら、もっといい！', 'One step past yesterday! Two is even better!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.age >= 28, const Say('おれの声より、おまえの背中のほうが大きくなったな！', 'Your back has gotten bigger than my voice!'), coach: Coach.dante),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……今日は、記録だけ取るね。', '...I will just take notes today.'), coach: Coach.yuna, far: true),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……うん。分かった。', '...Yeah. Okay.'), coach: Coach.yuna, far: true),
  Word(Who.coach, (s) => true, const Say('今日のねらい、紙に書いたけど、なくしちゃった。', 'I wrote down today\'s aim, but I lost the paper.'), coach: Coach.yuna),
  Word(Who.coach, (s) => true, const Say('昨日の3本目、なんであれ選んだの？　責めてないよ、気になるの。', 'Third ball yesterday, why that one? Not blaming. Just curious.'), coach: Coach.yuna),
  Word(Who.coach, (s) => true, const Say('調子のグラフ、猫の背中みたいな形になってきた。', 'Your form chart is starting to look like a cat\'s back.'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.age >= 28, const Say('昔のデータと並べると、別の人みたい。今のほうが好き。', 'Next to your old data, you look like someone else. I like this one.'), coach: Coach.yuna),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……必要になったら、呼びなさい。', '...Call me when you need me.'), coach: Coach.elder, far: true),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……わたしも、言いすぎたことがある。', '...I have said too much before, too.'), coach: Coach.elder, far: true),
  Word(Who.coach, (s) => true, const Say('急ぐ日ほど、ゆっくり歩いてごらん。', 'On the days you are in a hurry, walk slowly.'), coach: Coach.elder),
  Word(Who.coach, (s) => true, const Say('わたしの古いラケットは、まだ押し入れだ。出番は、もう無いな。', 'My old racket is still in the closet. No one needs it now.'), coach: Coach.elder),
  Word(Who.coach, (s) => true, const Say('いい音がしていた。外を歩いていても、わかったよ。', 'A good sound. I could tell from out on the street.'), coach: Coach.elder),
  Word(Who.trainer, (s) => _cold(s, Who.trainer), const Say('……痛くなったら、早めに言うこと。それだけだよ。', '...If it hurts, say so early. That is all.'), far: true),
  Word(Who.trainer, (s) => _cold(s, Who.trainer), const Say('（部屋の明かりだけが、ついていた）', '(Only the light in the room was on.)'), far: true),
  Word(Who.trainer, (s) => true, const Say('靴を見せて。……うん、ちゃんと同じ減り方だ。', 'Show me your shoes. ...Good, they wear evenly.')),
  Word(Who.trainer, (s) => true, const Say('冷やすのは15分。30分やると、ただの罰だよ。', 'Ice for fifteen minutes. Thirty is just punishment.')),
  Word(Who.trainer, (s) => true, const Say('肩を回してごらん。……鳴らないね。いい日だ。', 'Roll that shoulder. ...No clicks. A good day.')),
  Word(Who.trainer, (s) => s.age >= 28, const Say('準備運動は、年の数だけ長くなる。面倒がらないこと。', 'Warm-ups grow with your age. Do not skip them.')),
  Word(Who.trainer, (s) => s.age >= 32, const Say('起きて最初の1歩が、いちばん正直だ。どうだった？', 'The first step out of bed is the honest one. How was it?')),
  Word(Who.mother, (s) => _cold(s, Who.mother), const Say('（留守番電話。長い間のあと、切れていた）', '(A voicemail. A long pause, then a click.)'), far: true),
  Word(Who.mother, (s) => _cold(s, Who.mother), const Say('（荷物が届いた。手紙は、入っていなかった）', '(A parcel came. There was no letter in it.)'), far: true),
  Word(Who.mother, (s) => true, const Say('あなたの部屋、そのままよ。ほこりだけは、払ってるけど。', 'Your room is just as it was. I only dust it.')),
  Word(Who.mother, (s) => true, const Say('今日ね、スーパーで「お母さんですか」って聞かれちゃった。', 'Someone at the store asked if I was your mother today.')),
  Word(Who.mother, (s) => true, const Say('用事はないの。声だけ、聞こうと思って。', 'No reason. I just wanted to hear your voice.')),
  Word(Who.mother, (s) => true, const Say('寒いところでは、首を温めるのよ。子どもの頃から弱いんだから。', 'Keep your neck warm in the cold. It was always your weak spot.')),
  Word(Who.mother, (s) => s.age >= 28, const Say('昔のゼッケン、出てきたの。こんなに小さかったのね。', 'I found your old number bib. You were so small.')),
  Word(Who.noa, (s) => _cold(s, Who.noa), const Say('（練習場の向こう側で、背中だけが見えた）', '(Across the practice courts you saw only their back.)'), far: true),
  Word(Who.noa, (s) => _cold(s, Who.noa), const Say('（名前を呼びかけて、やめた）', '(You almost called out, then did not.)'), far: true),
  Word(Who.noa, (s) => true, const Say('……さっきの球、もう1回打ってみろ。', '...That last ball. Hit it again.')),
  Word(Who.noa, (s) => true, const Say('……おまえの音は、遠くからでもわかる。', '...I can tell your sound from far away.')),
  Word(Who.noa, (s) => s.rank < s.rivalRank, const Say('……順位表、破って捨てた。', '...I tore up the ranking list.')),
  Word(Who.noa, (s) => s.age >= 28, const Say('……若いのに負けた。黙ってろ。……いや、何か言え。', '...Lost to a kid. Do not say a word. ...No, say something.')),
];

/// 今日のひとこと。人は順番に替わる。
Word wordToday(Season s) {
  // 2周目からは、4回に1回、前の主人公が顔を出す。離れた人は、見に来ない
  if (s.elder case final e? when s.slot % 4 == 3 && e.after != After.away && (s.junior || s.coach != Coach.elder)) return heirWords.firstWhere((w) => w.when(s));
  if (s.way case final way? when s.junior) {
    final people = [Who.coach, if (way == Way.school || s.year < -1) Who.trainer, Who.mother, if (way == Way.academy) Who.noa], who = people[(s.slot + s.year) % people.length];
    return _turn([for (final w in youthWords) if (w.who == who && w.way == way && w.when(s)) w], s.slot + s.year * 6, people.length);
  }
  if (s.junior) {
    final people = [Who.coach, Who.mother, if (s.firsts.contains(First.meet)) Who.noa], who = people[(s.slot + s.year) % people.length];
    return _turn([for (final w in kidWords) if (w.who == who && w.when(s)) w], s.slot + s.year * 4, people.length);
  }
  final people = [if (s.coach != Coach.alone) Who.coach, if (s.trainerAway == 0) Who.trainer, ?s.love, Who.mother, if (s.noaPlays) Who.noa];
  // 年ごとに1つずらす。ずらさないと、毎年の同じ月に同じ人が話す
  final who = people[(s.slot + s.year) % people.length], cold = _cold(s, who);
  List<Word> of(List<Word> from) => [for (final w in from) if (w.who == who && w.far == cold && (w.coach == null || w.coach == s.coach) && w.when(s)) w];
  // 大切な人には、4大大会だけの文が無い
  final eve = s.eve ? of(eves) : const <Word>[], all = eve.isNotEmpty ? eve : of([...words, ...heartWords]);
  return _turn(all, s.now, people.length);
}

/// 起きたことがあればそれを、無ければ [at] 回目の文を順に。
Word _turn(List<Word> all, int at, int people) => all.where((w) => w.hot).firstOrNull ?? all[at ~/ people % all.length];

// ---- 12〜14歳 ----

/// 12〜14歳の場面。コーチの席には、町のクラブの老コーチ、グストが座る。[Talk.december] は年末に1つずつ。
final childhood = <Talk>[
  Talk('kid_gust', Who.coach, Place.court, (s) => true, const [
    Line('来たな。今日から、おまえは「選手の組」だ。', 'There you are. From today, you train with the players.', _hips, _joy, _wide),
    Line('やることは2つ。練習を1つ決める。大会を1つ決める。それだけだ。', 'Two things to do. Pick one practice. Pick one tournament. That is all.', _open, _warm),
    Line('勝ち方は、負けてから教える。', 'I will teach you how to win after you lose.', _cross, _focus, _close),
  ], const [
    Reply(Say('負けません', 'I am not going to lose'), 1, [
      Line('ははは！　その顔だ。その顔で行ってこい。', 'Ha! That face. Go out there with that face.', _pump, _joy, _close),
    ], feel: .3),
    Reply(Say('負けたら、教えてください', 'Then teach me when I do'), 2, [
      Line('……ほう。12歳で、それが言えるか。', '...Well. Twelve years old, and you can say that.', _neck, _surprise, _close),
      Line('長い付き合いになりそうだ。', 'I think we will know each other for a long time.', _hips, _warm),
    ]),
  ], coach: Coach.alone, junior: true),
  Talk('kid_noa', Who.noa, Place.court, (s) => s.rivalJust < 0, const [
    Line('……おまえ、なんで笑ってたんだ。負けたのに。', '...Why were you smiling? You lost.', _hips, _focus, _wide),
    Line('最後の1本。拾えないのに、走っただろ。', 'That last ball. You could not reach it, and you still ran.', _cross, _focus),
    Line('ああいうやつは、前の町にもいなかった。', 'There was nobody like that in my last town.', _neck, _surprise, _close, .4),
  ], const [
    Reply(Say('次は届くよ', 'Next time I will reach it'), 2, [
      Line('……じゃあ、次はもっと遠くに打つ。', '...Then I will hit it further away.', _cross, _warm, _close),
    ]),
    Reply(Say('名前、なんていうの？', 'What is your name?'), 2, [
      Line('……ノア。どうせ、すぐ忘れるだろうけど。', '...Noa. Not that you will remember it.', _neck, _worry, _close, .5),
      Line('みんな、忘れるんだ。すぐ越すから。', 'Nobody does. We always move again.', _hips, _worry),
    ]),
  ], junior: true),
  Talk('kid_won', Who.noa, Place.court, (s) => s.rivalJust > 0, const [
    Line('……もう1回。', '...Again.', _hips, _focus, _wide),
    Line('いま。すぐ。コート、まだ空いてる。', 'Now. The court is still free.', _pump, _shout),
    Line('……負けて帰ると、部屋が広いんだ。', '...When I lose, my room feels too big.', _neck, _worry, _close, .5),
  ], const [
    Reply(Say('いいよ。暗くなるまで', 'Fine. Until it gets dark'), 3, [
      Line('……手、抜くなよ。', '...Do not go easy on me.', _cross, _joy, _close),
    ]),
    Reply(Say('ごはんの時間だから、明日ね', 'It is dinner time. Tomorrow'), 1, [
      Line('……明日。言ったからな。明日だぞ。', '...Tomorrow. You said it. Tomorrow.', _hips, _surprise, _close),
    ]),
  ], junior: true),
  Talk('kid_shoes', Who.mother, Place.home, (s) => s.growing, const [
    Line('この靴、春に買ったばかりよね。', 'We bought these shoes in the spring, didn\'t we?', _hips, _surprise, _wide),
    Line('もう、かかとが入らないじゃない。柱の印も、また上にいった。', 'Your heels do not even fit. And the mark on the doorframe moved up again.', _open, _joy),
    Line('……急がなくていいのに。', '...You do not have to hurry, you know.', _chest, _warm, _close),
  ], const [
    Reply(Say('大きくなったら、サーブが速くなるって', 'They say I will serve faster when I am tall'), 1, [
      Line('じゃあ、靴屋さんには一番前で応援してもらわないとね。', 'Then the shoe shop had better cheer for you from the front row.', _open, _joy, _close),
    ]),
    Reply(Say('足が、ときどき言うことを聞かない', 'My legs do not always listen to me'), 2, [
      Line('そう。じゃあ今日は、足にもごはんをあげましょう。', 'I see. Then tonight we feed your legs too.', _chest, _warm, _close),
      Line('いっぱい食べて、いっぱい寝る。それも練習。', 'Eat a lot and sleep a lot. That is practice too.', _open, _joy),
    ]),
  ], junior: true),
  Talk('kid_grow', Who.coach, Place.court, (s) => s.growing, const [
    Line('空振りが増えたな。腕が伸びた分、球が近いんだ。', 'More misses lately. Your arms grew, so the ball is too close.', _hips, _focus, _wide),
    Line('背が伸びるときは、体が工事中だ。追い込むと、どこかが割れる。', 'When you are growing, the body is under construction. Push it, and something cracks.', _open, _worry),
    Line('いいか。伸びているあいだは、軽くていい。', 'Listen. While you are growing, light is enough.', _chest, _warm, _close),
  ], const [
    Reply(Say('わかりました。軽くやります', 'All right. I will go light'), 2, [
      Line('それができない子を、何人も見てきた。えらいぞ。', 'I have seen so many who could not do that. Good.', _hips, _joy, _close),
    ]),
    Reply(Say('でも、ノアは休んでません', 'But Noa is not resting'), 0, [
      Line('……あの子の体は、あの子のものだ。おまえのは、一生おまえが使う。', '...That body belongs to Noa. Yours is the one you have to use all your life.', _cross, _focus, _close),
    ]),
  ], coach: Coach.alone, junior: true),
  Talk('kid_lost', Who.coach, Place.court, (s) => s.firstLosses > 0 || s.flaw != null, const [
    Line('負けたな。よし。約束だ、勝ち方を教える。', 'You lost. Good. As promised, I will teach you how to win.', _hips, _warm, _wide),
    Line('負けた試合の、いちばんいやな1球を思い出せ。', 'Remember the ball you hated most in that match.', _open, _focus),
    Line('それが「課題」だ。逃げずに打てば、いつか武器になる。', 'That is your flaw. Face it, and one day it becomes a weapon.', _pump, _warm, _close),
  ], const [
    Reply(Say('……思い出したくない', '...I do not want to remember'), 1, [
      Line('そうだろう。だから、覚えているやつが強くなる。', 'Of course not. That is why the ones who do get strong.', _chest, _warm, _close),
    ]),
    Reply(Say('もう、100回思い出しました', 'I already have. A hundred times'), 2, [
      Line('ははは！　じゃあ101回目は、コートでだ。', 'Ha! Then do the hundred and first on court.', _pump, _joy, _close),
    ]),
  ], coach: Coach.alone, junior: true),
  Talk('kid_bento', Who.mother, Place.home, (s) => s.year >= -5, const [
    Line('明日のお弁当、何がいい？', 'What do you want in your lunch box tomorrow?', _open, _joy, _wide),
    Line('試合の日はね、わたし、いつも作りすぎちゃうの。', 'On match days I always make too much.', _hips, _joy),
    Line('手を動かしてないと、落ち着かなくて。', 'I cannot sit still unless my hands are busy.', _chest, _worry, _close),
  ], const [
    Reply(Say('ノアの分も、お願いしていい？', 'Could you make one for Noa too?'), 3, [
      Line('あら。いいわよ。あの子、細いものねえ。', 'Oh! Of course. That child is so thin.', _open, _joy, _close),
    ]),
    Reply(Say('卵焼き。甘いやつ', 'The omelet. The sweet one'), 1, [
      Line('はいはい。勝っても負けても、甘いやつね。', 'Yes, yes. Win or lose, the sweet one.', _hips, _joy, _close),
    ]),
  ], junior: true),
  Talk('kid_move', Who.noa, Place.court, (s) => s.year >= -5 && s.told.contains('kid_noa'), const [
    Line('……この町で、6つ目だ。', '...This is my sixth town.', _hips, _focus, _wide),
    Line('父さんの仕事で、すぐ越す。だから、持ち物はラケットだけにしてる。', 'We move for my father\'s work. So I only keep my rackets.', _cross, _focus),
    Line('コートは、どの町でも同じ大きさだから。', 'A court is the same size in every town.', _open, _warm, _close, .3),
  ], const [
    Reply(Say('だから、そんなに強いんだ', 'So that is why you are so good'), 2, [
      Line('……ほかに、話す相手がいなかっただけだ。', '...I just had nobody else to talk to.', _neck, _worry, _close, .5),
    ]),
    Reply(Say('ここには、打つ相手がいるよ', 'You have someone to hit with here'), 3, [
      Line('……変なやつ。', '...You are strange.', _hips, _surprise, _close),
      Line('……明日も、来る。', '...I will come tomorrow, too.', _neck, _warm),
    ]),
  ], junior: true),
  Talk('kid_cup', Who.mother, Place.home, (s) => s.firsts.contains(First.cup), const [
    Line('このカップ、どこに置こうか。', 'Where shall we put this cup?', _hips, _joy, _wide),
    Line('玄関は目立ちすぎるし……冷蔵庫の上？', 'The hallway is too showy... On top of the fridge?', _open, _joy),
    Line('毎日、牛乳を出すたびに見られるもの。', 'Then I will see it every time I get the milk.', _chest, _warm, _close),
  ], const [
    Reply(Say('そこ、すぐいっぱいになるよ', 'You will run out of space up there'), 2, [
      Line('言ったわね？　じゃあ、大きい冷蔵庫を探しておくから。', 'Is that so? Then I will look for a bigger fridge.', _pump, _joy, _close),
    ], feel: .3),
    Reply(Say('……ちょっと、恥ずかしい', '...That is a little embarrassing'), 1, [
      Line('いいの。わたしが見たいんだから。', 'Never mind. I am the one who wants to look at it.', _hips, _warm, _close),
    ]),
  ], junior: true),
  Talk('kid_night', Who.noa, Place.court, (s) => s.year == -4, const [
    Line('……おまえ、プロになるのか。', '...Are you going to turn pro?', _hips, _focus, _wide),
    Line('おれは、なる。決めたんじゃない。ほかを考えたことがない。', 'I am. I did not decide it. I have just never thought of anything else.', _cross, _focus),
    Line('……おまえは、ほかのこともできるだろ。', '...You could do other things, though.', _neck, _worry, _close, .4),
  ], const [
    Reply(Say('なるよ。いっしょに行く', 'I will. I am coming with you'), 3, [
      Line('……いっしょには行かない。先に行く。', '...Not with me. I am going on ahead.', _cross, _joy, _close),
      Line('追いついて来い。', 'Catch up.', _hips, _warm),
    ]),
    Reply(Say('まだ、わからない', 'I do not know yet'), 1, [
      Line('……そうか。わからないのに、毎日来るんだな。', '...I see. You do not know, and you still come every day.', _hips, _surprise, _close),
    ]),
  ], junior: true),
  Talk('kid_ladder', Who.coach, Place.court, (s) => s.year == -4, const [
    Line('正直に言う。おれが教えられることは、もう残り少ない。', 'I will be honest. There is not much left I can teach you.', _hips, _worry, _wide),
    Line('この町から、プロが出たことはない。おれも、なれなかった。', 'No one from this town has ever turned pro. I could not either.', _cross, _regret),
    Line('だから、行ける所まで行って、何が見えたか教えてくれ。', 'So go as far as you can, and tell me what you saw.', _chest, _warm, _close),
  ], const [
    Reply(Say('先生も、いっしょに見に来て', 'Come and see it with me'), 2, [
      Line('……腰がな。まあ、テレビは大きいのを買っておく。', '...My back, you know. Well. I will buy a big TV.', _neck, _joy, _close),
    ]),
    Reply(Say('わかりました。全部、話します', 'I will tell you everything'), 2, [
      Line('約束だぞ。おれは長生きするからな。', 'That is a promise. I intend to live a long time.', _pump, _joy, _close),
    ]),
  ], coach: Coach.alone, junior: true),
  // 年末。1年に1つ
  Talk('kid_dec12', Who.mother, Place.home, (s) => s.year == -6, const [
    Line('今年は、日に焼けたねえ。冬なのに、まだ黒い。', 'You got so tanned this year. It is winter and it still shows.', _hips, _joy, _wide),
    Line('わたしの古いラケット、まだ押し入れにあるのよ。', 'My old racket is still in the closet, you know.', _open, _warm),
    Line('わたしも、少しだけやってたの。うまくはなかったけど、好きだった。', 'I used to play a little. I was never good. But I loved it.', _chest, _warm, _close),
  ], const [
    Reply(Say('お正月、いっしょに打とうよ', 'Let us hit together over New Year'), 3, [
      Line('ええ？　もう、球が見えないわよ。……でも、ちょっとだけね。', 'What? I will not even see the ball. ...Well. Just a little.', _open, _joy, _close),
    ]),
    Reply(Say('どうして、やめたの？', 'Why did you stop?'), 2, [
      Line('やめたんじゃないの。順番が、あなたに回っただけ。', 'I did not stop. It was just your turn.', _hips, _warm, _close),
    ]),
  ], junior: true, december: true),
  Talk('kid_dec13', Who.coach, Place.court, (s) => s.year == -5, const [
    Line('今年最後の球拾いだ。ほら、かごを持て。', 'Last ball pickup of the year. Here, hold the basket.', _open, _joy, _wide),
    Line('このかごはな、30年使ってる。拾った球は、たぶん100万個だ。', 'I have used this basket for thirty years. A million balls, I would guess.', _hips, _warm),
    Line('そのうち何個かは、もう遠くまで飛んでいった。おまえのは、どうかな。', 'A few of them flew a long way. I wonder about yours.', _chest, _warm, _close),
  ], const [
    Reply(Say('いちばん遠くまで、飛ばします', 'Mine will go the furthest'), 1, [
      Line('ははは。じゃあ、拾いに行くのが大変だ。', 'Ha. Then it will be a long walk to pick it up.', _pump, _joy, _close),
    ]),
    Reply(Say('来年も、かごを持ちます', 'I will hold the basket next year too'), 2, [
      Line('……ああ。頼む。腰に来るんでな。', '...Yes. Please do. It is hard on my back.', _neck, _warm, _close),
    ]),
  ], coach: Coach.alone, junior: true, december: true),
  Talk('kid_dec14', Who.noa, Place.court, (s) => s.year == -4, const [
    Line('……越す。来週。今度は、海の向こうだ。', '...We are moving. Next week. Across the sea this time.', _hips, _worry, _wide),
    Line('テニスだけの学校に入る。朝から晩まで、打っていいらしい。', 'It is a tennis academy. You can hit from morning till night.', _cross, _focus),
    Line('……町を出るとき、だれかに言うのは、初めてだ。', '...This is the first time I have told anyone before leaving a town.', _neck, _regret, _close, .5),
  ], const [
    Reply(Say('また、どこかの大会で会おう', 'See you at some tournament'), 3, [
      Line('……決勝でだ。それより前で、負けるな。', '...In a final. Do not lose before that.', _pump, _warm, _close),
    ]),
    Reply(Say('このグリップ、持っていって', 'Take this grip tape with you'), 3, [
      Line('……巻き方、下手だな。', '...You are terrible at wrapping these.', _hips, _surprise, _close, .4),
      Line('このまま使う。', 'I will use it just like this.', _chest, _warm),
    ]),
  ], junior: true, december: true),
];

/// 遠い大会に行きたいと、母に頼む場面。頼んだときだけ出る。
final requests = <Talk>[
  Talk('ask_good', Who.mother, Place.home, (s) => true, const [
    Line('遠い大会？　……電車で4時間もかかるのね。', 'A tournament far away? ...Four hours by train.', _hips, _surprise, _wide),
    Line('先生からは、ちゃんとやってるって聞いてる。試合の結果も、壁に貼ってあるし。', 'Your teacher says you are keeping up. And your results are up on the wall.', _open, _warm),
    Line('……わかった。行っておいで。', '...All right. Go.', _chest, _joy, _close),
  ], const [
    Reply(Say('ありがとう！　おみやげ買ってくる', 'Thank you! I will bring you something'), 1, [
      Line('おみやげはいいから、着いたら電話。着いたらすぐよ。', 'Never mind that. Call me when you arrive. The moment you arrive.', _pump, _joy, _close),
    ], act: Act.permit, feel: .3),
    Reply(Say('宿題も、持っていく', 'I will take my homework along'), 2, [
      Line('ふふ。電車の4時間、使えるものね。', 'Ha. Four hours on the train. Good use of it.', _hips, _joy, _close),
    ], act: Act.permit),
  ], junior: true),
  Talk('ask_pledge', Who.mother, Place.home, (s) => true, const [
    Line('遠い大会？　学校は、どうするの。', 'A tournament far away? What about school?', _hips, _worry, _wide),
    Line('行くなって言いたいんじゃないの。', 'I am not saying you cannot go.', _open, _warm),
    Line('どっちも大事にするって、約束できる？', 'Can you promise to take care of both?', _chest, _focus, _close),
  ], const [
    Reply(Say('約束する。成績は落とさない', 'I promise. My grades will not drop'), 1, [
      Line('じゃあ、指きり。破ったら、大会はお休み。いいわね。', 'Then pinky swear. Break it, and you sit one out. Deal?', _pump, _warm, _close),
    ], act: Act.pledge),
    Reply(Say('……今は、近くの大会でがんばる', '...For now I will do my best close to home'), 1, [
      Line('そう。じゃあ、いい結果を持ってきて。そのとき、もう一度話しましょう。', 'All right. Bring me some good results, and we will talk again.', _hips, _joy, _close),
    ]),
  ], junior: true),
  Talk('ask_again', Who.mother, Place.home, (s) => true, const [
    Line('……やっぱり、行きたいのね。', '...You still want to go.', _hips, _warm, _wide),
    Line('顔を見ればわかるの。ごはんのとき、時刻表を見てたでしょう。', 'I can tell. You were reading the train timetable at dinner.', _open, _joy),
    Line('机に向かう時間、自分で決めて、壁に貼って。それが条件。', 'Decide your study hours and put them on the wall. That is my condition.', _chest, _focus, _close),
  ], const [
    Reply(Say('もう、貼ってある', 'It is already up'), 2, [
      Line('……ほんとだ。負けました。行っておいで。', '...So it is. I give up. Go.', _open, _joy, _close),
    ], act: Act.pledge),
    Reply(Say('毎日、必ずやる', 'Every day, without fail'), 1, [
      Line('うん。信じる。', 'Yes. I believe you.', _chest, _warm, _close),
    ], act: Act.pledge),
  ], junior: true),
];

/// 12〜14歳の、本拠地でのひとこと。
final kidWords = <Word>[
  Word(Who.coach, (s) => s.champion, const Say('カップ、見せてみろ。……うん、いい重さだ。', 'Let me see the cup. ...Yes, a good weight.'), hot: true),
  Word(Who.coach, (s) => s.growing, const Say('また伸びたな。今は、軽くでいい。', 'You grew again. Light is enough for now.'), hot: true),
  Word(Who.coach, (s) => s.flaw != null, const Say('いやな球から、先に打て。', 'Start with the ball you hate.')),
  Word(Who.coach, (s) => true, const Say('球を見ろ。それだけで、半分は勝てる。', 'Watch the ball. That alone wins you half of them.')),
  Word(Who.mother, (s) => s.grounded > 0, const Say('今日は、机のほう。約束よ。', 'Desk today. You promised.'), hot: true),
  Word(Who.mother, (s) => s.grade < 45, const Say('宿題、先にやってからね。', 'Homework first.')),
  Word(Who.mother, (s) => s.champion, const Say('カップ、まだ片手で持って歩いてるの？', 'Are you still carrying that cup around?'), hot: true),
  Word(Who.mother, (s) => true, const Say('お弁当、玄関に置いてあるよ。', 'Your lunch is by the front door.')),
  Word(Who.noa, (s) => s.rivalJust > 0, const Say('……もう1回。', '...Again.'), hot: true),
  Word(Who.noa, (s) => s.bondOf(Who.noa) >= 4, const Say('……おそい。先に打ってた。', '...You are late. I started without you.')),
  Word(Who.noa, (s) => true, const Say('……右のコート、空いてるぞ。', '...The court on the right is free.')),
  Word(Who.coach, (s) => true, const Say('構えが早いやつは、足が遅くても間に合う。', 'Get ready early and slow feet still get there.')),
  Word(Who.coach, (s) => true, const Say('ネットの高さは、まん中が一番低い。覚えておけ。', 'The net is lowest in the middle. Remember that.')),
  Word(Who.coach, (s) => true, const Say('わしのラケットか？　おまえの倍は生きとる。', 'My racket? It has lived twice as long as you.')),
  Word(Who.coach, (s) => true, const Say('外したら、笑え。次の球は、もう来とる。', 'Miss one, laugh. The next ball is already coming.')),
  Word(Who.mother, (s) => true, const Say('靴ひも、ちゃんと結んだ？', 'Did you tie your laces properly?')),
  Word(Who.mother, (s) => true, const Say('洗濯機から、また球が出てきたわ。', 'I found another ball in the washing machine.')),
  Word(Who.mother, (s) => true, const Say('今日は何が楽しかったか、帰ったら教えて。', 'Tell me what was fun today when you get home.')),
  Word(Who.mother, (s) => true, const Say('水筒、2本持っていきなさい。', 'Take two water bottles.')),
  Word(Who.noa, (s) => true, const Say('……球、10個。先に外したほうが拾う。', '...Ten balls. Whoever misses first picks them up.')),
  Word(Who.noa, (s) => true, const Say('……その球、もう1回打って。', '...Hit that one again.')),
  Word(Who.noa, (s) => true, const Say('……壁より、まし。', '...You are better than the wall.')),
];
