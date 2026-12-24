import '../l10n.dart';
import 'season.dart';

/// 深く関わる4人。
enum Who { coach, noa, mother, trainer }

/// 話す所。3D の部屋の名前と同じ。
enum Place {
  court(Say('コート', 'On court')),
  locker(Say('ロッカールーム', 'Locker room')),
  home(Say('家', 'Home')),
  phone(Say('電話', 'On the phone')),
  clinic(Say('治療室', 'Treatment room'));

  const Place(this.label);
  final Say label;
}

/// せりふ1つ。身ぶり・表情・寄りは 3D（tool/match3d）の名前。[away] は目をそらす量。
class Line {
  const Line(this.ja, this.en, [this.pose = 'tHips', this.mood = 'warm', this.shot = 'mid', this.away = 0]);
  final String ja, en, pose, mood, shot;
  final double away;

  /// 口が動く長さ。
  double get secs => (english ? en.length * .045 : ja.length * .11).clamp(.5, 3.4).toDouble();
}

/// 返事で起きる、ふだんと違うこと。
enum Act { none, teach, open, stay, leave, promise }

class Reply {
  const Reply(this.say, this.warm, this.back, {this.act = Act.none, this.feel = 0});
  final Say say;

  /// 近づく量。画面には出さない。
  final int warm;
  final List<Line> back;
  final Act act;

  /// 調子への効き目。
  final double feel;
}

class Talk {
  const Talk(this.id, this.who, this.place, this.when, this.lines, this.replies, {this.coach, this.plain = false});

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

  bool fits(Season s) => !s.told.contains(id) && (who != Who.coach || coach == s.coach) && (who != Who.trainer || s.trainerAway == 0) && when(s);
}

/// 本拠地で誰かが言う、ひとこと。
class Word {
  const Word(this.who, this.when, this.say, {this.coach});
  final Who who;
  final bool Function(Season) when;
  final Say say;
  final Coach? coach;
}

const _wide = 'wide', _mid = 'mid', _close = 'close';
const _hips = 'tHips', _cross = 'tCross', _open = 'tOpen', _pump = 'tPump', _neck = 'tNeck', _chest = 'tChest';
const _focus = 'focus', _joy = 'joy', _shout = 'shout', _warm = 'warm', _worry = 'worry', _surprise = 'surprise', _regret = 'regret';

/// まだ遠征に付いて来られない人。
bool _waits(Season s, Who w, int rank) => s.slot >= 2 && s.rank > rank && s.bondOf(w) >= 1;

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
  Talk('noa_meet', Who.noa, Place.locker, (s) => s.slot <= 3, const [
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
  Talk('noa_fear', Who.noa, Place.court, (s) => s.slot >= 4, const [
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
  Talk('mother_meet', Who.mother, Place.phone, (s) => s.slot <= 3, const [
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
  Talk('mother_work', Who.mother, Place.home, (s) => s.slot >= 4, const [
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
  Talk('trainer_meet', Who.trainer, Place.clinic, (s) => s.slot <= 3, const [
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
  Talk('trainer_story', Who.trainer, Place.clinic, (s) => s.slot >= 4, const [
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

bool _cold(Season s, Who w) => s.bondOf(w) <= -2;
bool _near(Season s, Who w) => s.bondOf(w) >= 4;

/// 4大大会のある月の、張りつめたひとこと。出られるときと、出られないとき。
final eves = <Word>[
  Word(Who.coach, (s) => s.inSlam, const Say('4大大会よ。……私も、昨日は眠れなかった。', 'It is a grand slam. ...I did not sleep either.'), coach: Coach.mira),
  Word(Who.coach, (s) => true, const Say('4大大会は、よく見ておきなさい。次はあなたの番よ。', 'Watch the slam closely. Your turn is next.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.inSlam, const Say('4大大会だ。今日は、おれも大声を出さない。', 'It is a grand slam. Even I will keep my voice down.'), coach: Coach.dante),
  Word(Who.coach, (s) => true, const Say('世の中は4大大会だ。悔しいか？　なら走れ！', 'The slam is on without us. Does it sting? Then run!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.inSlam, const Say('4大大会だけは、計算しないことにしてるの。', 'I never run the numbers on a grand slam.'), coach: Coach.yuna),
  Word(Who.coach, (s) => true, const Say('4大大会に出る道のり、もう計算してあるよ。', 'I have already worked out our road to a slam.'), coach: Coach.yuna),
  Word(Who.trainer, (s) => s.inSlam, const Say('今夜は早く寝なさい。4大大会は、体が先に緊張する。', 'Sleep early. At a slam, the body gets nervous first.')),
  Word(Who.trainer, (s) => true, const Say('4大大会の選手も、みんなどこかが痛いんだよ。', 'Even at the slams, everyone is hurting somewhere.')),
  Word(Who.mother, (s) => s.inSlam, const Say('（朝から3回、着信があった）', '(Three missed calls since morning.)')),
  Word(Who.mother, (s) => true, const Say('4大大会、テレビでやるね。帰ってきたら見ようか。', 'The slam is on TV. Shall we watch when you come home?')),
  Word(Who.noa, (s) => s.inSlam, const Say('……この月だけは、話しかけるな。', '...Do not talk to me this month.')),
  Word(Who.noa, (s) => true, const Say('……4大大会は、見るものじゃない。出るものだ。', '...A grand slam is not for watching. It is for playing.')),
];

/// 本拠地でのひとこと。先にあるものほど優先。
final words = <Word>[
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……今日の予定は、紙に書いておいたわ。', '...I left the plan on paper.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.champion, const Say('いい優勝だった。もう次を調べてあるわ。', 'A good title. I have already studied the next one.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.firstLosses > 0, const Say('今のは、読めたはずよ。次は備えましょう。', 'You could have read that. Let us prepare.'), coach: Coach.mira),
  Word(Who.coach, (s) => _near(s, Who.coach), const Say('ノート、昨日の分も読んだわ。悪くない。', 'I read last night\'s notes. Not bad.'), coach: Coach.mira),
  Word(Who.coach, (s) => s.base > 0, const Say('いい場所ね。言い訳が1つ減ったわ。', 'A good place. One less excuse.'), coach: Coach.mira),
  Word(Who.coach, (s) => true, const Say('追い込む前に、相手を調べなさい。', 'Study your rival before you wear yourself out.'), coach: Coach.mira),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……来たか。始めるぞ。', '...You came. Let us start.'), coach: Coach.dante),
  Word(Who.coach, (s) => s.champion, const Say('優勝だ！　泣いてない、汗だ！', 'Champion! I am not crying, it is sweat!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.flaw != null, const Say('課題があるのは、伸びる証拠だ。逃げるな！', 'A flaw means room to grow. Do not run from it!'), coach: Coach.dante),
  Word(Who.coach, (s) => _near(s, Who.coach), const Say('おまえの足音で、調子がわかるようになった！', 'I can tell your form from your footsteps now!'), coach: Coach.dante),
  Word(Who.coach, (s) => s.base > 0, const Say('線がまっすぐだ！　おれの目までよくなった気がする！', 'The lines are straight! I feel like my eyes got better!'), coach: Coach.dante),
  Word(Who.coach, (s) => true, const Say('足が動けば、心も動く！　走るぞ！', 'Move the legs and the heart follows! Let us run!'), coach: Coach.dante),
  Word(Who.coach, (s) => _cold(s, Who.coach), const Say('……データ、送っておいたから。', '...I sent you the data.'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.champion, const Say('優勝の確率、低かったんだよ。最高！', 'The odds were terrible. That was wonderful!'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.flaw != null, const Say('苦手より、得意をのばそう。そのほうが早い。', 'Forget the weak spot. Build the strong one.'), coach: Coach.yuna),
  Word(Who.coach, (s) => _near(s, Who.coach), const Say('昨日の変な1本、夢に出てきたよ。', 'I dreamed about that strange ball of yours.'), coach: Coach.yuna),
  Word(Who.coach, (s) => s.base > 0, const Say('ここのコート、弾み方が素直。前のも好きだったけど。', 'An honest bounce here. I liked the old one too, though.'), coach: Coach.yuna),
  Word(Who.coach, (s) => true, const Say('それ、もっと変にしていいよ。', 'You can make that even stranger.'), coach: Coach.yuna),
  Word(Who.trainer, (s) => _cold(s, Who.trainer), const Say('……湿布は、棚の上だよ。', '...The patches are on the shelf.')),
  Word(Who.trainer, (s) => s.load.index >= Load.heavy.index, const Say('足が重いね。休む勇気も、力のうちだ。', 'Heavy legs. It takes strength to rest.')),
  Word(Who.trainer, (s) => _near(s, Who.trainer), const Say('今日の歩き方、いいよ。よく眠れたね。', 'You are walking well. You slept.')),
  Word(Who.trainer, (s) => s.bought.contains(Story.kids), const Say('直したコート、毎日にぎやかだよ。球が窓まで飛んでくる。', 'The repaired court is busy every day. Balls reach my window.')),
  Word(Who.trainer, (s) => true, const Say('練習の前に、少し伸ばしていきなさい。', 'Stretch a little before you start.')),
  Word(Who.mother, (s) => _cold(s, Who.mother), const Say('（着信が1件。伝言はなかった）', '(One missed call. No message.)')),
  Word(Who.mother, (s) => s.champion, const Say('おめでとう！　近所にも言っちゃった！', 'Congratulations! I told all the neighbors!')),
  Word(Who.mother, (s) => s.money < 1500, const Say('お金のこと、ひとりで悩まないでね。', 'Do not worry about money all alone.')),
  Word(Who.mother, (s) => s.bought.contains(Story.gift), const Say('テレビ、きれいよ。早くあなたを映してみたい。', 'The TV is beautiful. I cannot wait to see you on it.')),
  Word(Who.mother, (s) => true, const Say('ごはん食べてる？　野菜もね。', 'Are you eating? Vegetables too.')),
  Word(Who.noa, (s) => _cold(s, Who.noa), const Say('（すれ違ったが、目は合わなかった）', '(You passed each other without a glance.)')),
  Word(Who.noa, (s) => s.open.contains(Who.noa), const Say('……試合形式なら、付き合う。', '...I will join you for practice sets.')),
  Word(Who.noa, (s) => s.rank < s.rivalRank, const Say('……前にいるのは、今だけだ。', '...You are ahead. For now.')),
  Word(Who.noa, (s) => true, const Say('……先に行く。', '...I am going on ahead.')),
];

/// 今日のひとこと。人は順番に替わる。
Word wordToday(Season s) {
  final people = [if (s.coach != Coach.alone) Who.coach, if (s.trainerAway == 0) Who.trainer, Who.mother, Who.noa];
  final who = people[s.slot % people.length];
  return [if (s.eve && !_cold(s, who)) ...eves, ...words].firstWhere((w) => w.who == who && (w.coach == null || w.coach == s.coach) && w.when(s));
}
