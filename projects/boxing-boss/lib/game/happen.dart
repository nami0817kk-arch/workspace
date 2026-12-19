import 'dart:math' as math;

import 'bonds.dart';
import 'ringcraft.dart';
import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'life.dart';
import 'living.dart';
import 'spirit.dart';
import 'twilight.dart';
import 'rookie.dart';

/// 出来事の答え1つ。g は相性の目安（0 ×〜3 ◎）、fav は理由（r:名前）・性格（t:名前）での上げ下げ。
/// 結果は「効いた・変わらない・逆効果」で、それぞれの手当てを短い記号で書く（下の _apply）
class Choice {
  const Choice(this.ja, this.en, {this.g = 1, this.fav = const {}, this.always = '', this.good = 't+3 m+4', this.meh = 't+1', this.bad = 't-3 m-4', this.gj = '', this.ge = '', this.bj = '', this.be = ''});
  final String ja, en;
  final int g;
  final Map<String, int> fav;
  final String always, good, meh, bad; // 手当ての記号
  final String gj, ge, bj, be; // 効いた・逆効果のときの選手の様子（{n} は名前、{o} は相手の名前）
  String get label => tr(ja, en);
}

/// 出来事の種類
class Happen {
  const Happen(this.key, this.ja, this.en, this.choices, {this.big = false, this.followOnly = false});
  final String key, ja, en; // 本文（{n} は名前、{o} は相手の名前）
  final List<Choice> choices;
  final bool big; // 年表に残す
  final bool followOnly; // 後日談だけで起きる
}

const happenings = <Happen>[
  // ---------- 暮らし ----------
  Happen('love', '{n}に恋人ができたらしい。最近、練習の後そわそわしている', '{n} has a girlfriend, it seems. He\'s been restless after training', [
    Choice('応援する', 'Be happy for him', g: 2, fav: {'r:home': 1}, good: 't+3 m+3 fu:marry:30', gj: '{n}「ありがとうございます！」と照れくさそうに笑った', ge: '{n} grins, embarrassed: "Thanks, boss!"', bj: '{n}は浮かれて、練習に身が入らなくなった', be: '{n} has his head in the clouds and his training slips'),
    Choice('今は練習に集中しろ', 'Tell him to focus', g: 1, fav: {'t:gymRat': 1, 'r:strength': 1}, good: 'm+2', bad: 't-4 m-5', gj: '{n}「……はい。分かってます」と気を引き締めた', ge: '{n}: "...Yeah. I know." He tightens up', bj: '{n}はむっとして、しばらく口をきかなかった', be: '{n} sulks and barely speaks for days'),
    Choice('一度会わせてくれ', 'Ask to meet her', g: 2, fav: {'t:coachable': 1}, good: 't+5 fu:marry:30', bad: 't-2', gj: '会ってみると、しっかりした人だった。{n}もうれしそうだ', ge: 'She turns out to be lovely. {n} is beaming', bj: '{n}「会長には関係ないでしょう」', be: '{n}: "That\'s none of your business"'),
  ]),
  Happen('oppose', '{n}の家族（周りの人）が、ボクシングに反対していると連絡してきた', '{n}\'s family has called: they are against him boxing', followOnly: true, [
    Choice('会いに行って話す', 'Go and talk to them', g: 2, always: '\$-10000', good: 't+5 m+3', meh: 't+1', bad: 't-3 m-4', gj: '話し合いの末、認めてもらえた', ge: 'After a long talk, they came round', bj: '分かってはもらえなかった。{n}は落ち込んでいる', be: 'They would not budge. {n} is down'),
    Choice('本人に任せる', 'Leave it to him', g: 1, good: 'm+2', meh: 'm-2', bad: 'm-6 t-2', bj: '{n}は家族ともめて練習に身が入らない', be: '{n} is fighting with his family and his training is suffering'),
  ]),
  Happen('promise', '約束を守れなかったことで、{n}の周りの人が怒っている', '{n}\'s people are angry that you broke your promise', followOnly: true, [
    Choice('頭を下げて謝る', 'Apologise in person', g: 2, good: 't+4', meh: 't+1', bad: 't-4', gj: '誠意は伝わったようだ', ge: 'They saw you meant it'),
    Choice('今の状況を説明する', 'Explain the situation', g: 1, good: 't+2', meh: 't-1', bad: 't-5 m-3'),
  ]),
  Happen('foul', '{n}が反則で処分を受けた。会長、どうしますか', '{n} has been punished for fouling. What will you do?', followOnly: true, [
    Choice('謹慎させる', 'Suspend him from the gym for a while', g: 2, fav: {'t:coachable': 1}, always: 'cd-1', good: 't+1', meh: 't-2', bad: 't-5 m-4', gj: '{n}は黙ってうなずいた。「二度としません」', ge: '{n} nods quietly: "Never again"', bj: '{n}は不満そうだ', be: '{n} looks resentful'),
    Choice('かばう', 'Stand up for him', g: 1, always: 'cd+1', good: 't+5', meh: 't+2', bad: 't+1', gj: '{n}「会長だけは分かってくれる」', ge: '{n}: "At least you understand"'),
    Choice('一緒に映像を見直す', 'Go through the tape together', g: 2, fav: {'t:calm': 1, 't:studious': 1}, always: 'cd-1', good: 't+3', meh: 't+1', bad: 't-2', gj: '{n}は自分の反則の場面をじっと見ていた', ge: '{n} studies his fouls closely'),
  ]),
  Happen('marry', '{n}が「結婚したいんです」と言いに来た', '{n} comes to tell you he wants to get married', followOnly: true, big: true, [
    Choice('祝う（お祝いを包む）', 'Congratulate him (with a gift)', g: 3, always: '\$-30000', good: 't+5 m+5 fu:baby:45 rs:family', gj: '{n}は深く頭を下げた。「家族のために、もっと強くなります」', ge: '{n} bows deeply: "I\'ll get stronger for my family"'),
    Choice('今はまだ早い', 'Tell him it\'s too soon', g: 0, good: 'm+2', bad: 't-8 m-6', bj: '{n}は黙って帰っていった。目に涙がにじんでいた', be: '{n} leaves without a word, eyes wet'),
  ]),
  Happen('baby', '{n}に子どもが生まれた！', '{n} has become a father!', followOnly: true, big: true, [
    Choice('祝って、少し休みを与える', 'Celebrate and give him a little time off', g: 3, always: 'ease1', good: 't+5 m+8 rs:family', gj: '{n}「この子のために、ベルトを取ります」', ge: '{n}: "I\'m winning a belt for this kid"'),
    Choice('「背負うものができたな」と励ます', '"Now you\'ve got something to fight for"', g: 2, good: 'm+8 boost3 rs:family'),
  ]),
  Happen('move', '{n}が引っ越すことになり、ジムまで遠くなるらしい', '{n} is moving, and the gym will be a long way from his new place', [
    Choice('近くの部屋を探してやる', 'Help him find a place nearby', g: 2, always: '\$-50000', good: 't+5', gj: '{n}「助かりました！これで毎日来られます」', ge: '{n}: "Thanks! Now I can be here every day"'),
    Choice('本人に任せる', 'Leave it to him', g: 1, good: 'm+1', bad: 'm-3 fat+8', bj: '{n}は通うのに疲れている', be: '{n} is worn out from the commute'),
  ]),
  // ---------- 家族 ----------
  Happen('ill', '{n}の家族が病気で入院した', 'Someone in {n}\'s family is in hospital', [
    Choice('しばらく休ませる', 'Give him time off', g: 3, always: 'ease2', good: 't+6', gj: '{n}「ありがとうございます。すぐ戻ります」', ge: '{n}: "Thank you. I\'ll be back soon"'),
    Choice('お金を貸す', 'Lend him money', g: 2, fav: {'r:family': 1}, always: '\$-100000', good: 't+8 fu:recover:8', gj: '{n}は言葉が出ず、何度も頭を下げた', ge: '{n} can\'t find the words and keeps bowing'),
    Choice('練習は続けさせる', 'Keep him training', g: 0, fav: {'t:hatesLosing': 1}, good: 'm+3 boost2', bad: 't-8 m-6', gj: '{n}「こんな時こそ、リングで返します」', ge: '{n}: "This is exactly when I need the ring"', bj: '{n}は上の空で、練習に身が入らない', be: '{n} is miles away; nothing sticks'),
  ]),
  Happen('recover', '{n}の家族の病気が良くなったそうだ', '{n}\'s family member is out of hospital', followOnly: true, [
    Choice('一緒に喜ぶ', 'Share the good news', g: 3, good: 't+3 m+6'),
  ]),
  Happen('parents', '{n}の親から電話があった。「ボクシングなんか、やめさせてください」', '{n}\'s parents call: "Please make him quit boxing"', [
    Choice('親に会いに行く', 'Go and see the parents', g: 2, fav: {'t:coachable': 1}, good: 't+5 m+4', bad: 'm-6', gj: '話してみると、親も分かってくれた。今度、試合を見に来るそうだ', ge: 'You talk it through; they come round, and they\'ll even come to a fight', bj: '話はこじれた。{n}は家で肩身が狭いらしい', be: 'It goes badly. Things are tense for {n} at home'),
    Choice('本人に任せる', 'Leave it to him', g: 1, good: 'm+3', bad: 'm-5', gj: '{n}「自分で話をつけてきました」', ge: '{n}: "I sorted it out myself"'),
  ]),
  Happen('father', '今日は{n}の父親の命日だ', 'Today is the anniversary of {n}\'s father\'s death', [
    Choice('墓参りに付き添う', 'Go to the grave with him', g: 3, good: 't+8 m+6', gj: '{n}は墓前で「必ずチャンピオンになる」と誓った', ge: 'At the grave, {n} swears he\'ll be champion'),
    Choice('練習を休ませる', 'Give him the day off', g: 2, always: 'ease1', good: 'm+4'),
  ]),
  // ---------- 心 ----------
  Happen('stuck', '{n}が相談に来た。「最近、全然伸びてる気がしないんです」', '{n} comes to you: "I don\'t feel like I\'m getting any better"', [
    Choice('練習を変えてみる', 'Change up his training', g: 2, fav: {'r:strength': 1}, good: 'm+4 boost3'),
    Choice('しばらく休ませる', 'Rest him for a while', g: 1, always: 'ease2', good: 'm+3'),
    Choice('突き放す', 'Tell him to figure it out', g: 1, fav: {'t:hatesLosing': 2, 'r:prove': 1}, good: 'boost4 m+4', bad: 'm-8 t-5', gj: '{n}は黙ってサンドバッグを叩き続けた。何かをつかんだようだ', ge: '{n} hammers the bag in silence. Something clicks', bj: '{n}は肩を落として帰っていった', be: '{n} walks out, shoulders slumped'),
    Choice('一緒に朝走る', 'Go running with him in the morning', g: 2, fav: {'r:home': 1}, good: 't+6 m+4', gj: '朝の河川敷を二人で走った。{n}の顔が明るくなった', ge: 'You run the riverbank together at dawn. {n} brightens'),
  ]),
  Happen('fear', '{n}が打ち明けた。「あのKOの後……リングに上がるのが怖いんです」', '{n} admits: "Since that knockout... I\'m scared to get in the ring"', [
    Choice('時間をかける', 'Give it time', g: 2, always: 'ease2', good: 'm+3 mood+2'),
    Choice('スパーで取り戻させる', 'Win it back in sparring', g: 1, fav: {'t:hatesLosing': 1, 'r:prove': 1}, good: 'm+6 mood+3', bad: 'mood-3 m-6', gj: '{n}はスパーで打ち合い、笑顔を取り戻した', ge: '{n} trades in sparring and finds his smile again', bj: '{n}はスパーで固まってしまった', be: '{n} freezes in sparring'),
    Choice('一緒に映像を見て話す', 'Watch the fight together and talk', g: 2, fav: {'r:strength': 1}, good: 'm+3 t+3'),
  ]),
  Happen('cut', '{n}が弱音を吐いた。「減量、きついです……」', '{n} admits: "This weight cut is killing me..."', [
    Choice('食事を管理してやる', 'Manage his meals for him', g: 2, always: '\$-20000', good: 'm+3 t+3'),
    Choice('階級を上げる話をする', 'Talk about moving up a division', g: 2, good: 'm+4'),
    Choice('我慢しろ', 'Tell him to tough it out', g: 0, fav: {'r:prove': 1, 't:hatesLosing': 1}, good: 'm+2', bad: 't-5 m-5'),
  ]),
  Happen('doubt', '{n}が思い詰めた顔で来た。「このままでいいんですか、俺」', '{n} looks troubled: "Am I going anywhere like this?"', [
    Choice('次の試合を約束する', 'Promise him his next fight', g: 2, good: 'm+6 seek', gj: '{n}「……はい！やります！」', ge: '{n}: "...Yes! I\'m ready!"'),
    Choice('目標を一緒に見直す', 'Rethink his goal together', g: 2, good: 'm+3 regoal'),
    Choice('今は我慢の時だ', 'Tell him to be patient', g: 1, good: 't+3', bad: 'm-8 t-6', bj: '{n}は何も言わずに帰った。不満がたまっている', be: '{n} leaves without a word. He is fed up'),
  ]),
  Happen('reveal', '{n}が「話したいことがあるんです」と言ってきた', '{n} says: "There\'s something I want to tell you"', [
    Choice('じっくり聞く', 'Sit down and listen', g: 3, good: 'reveal t+3', meh: 'reveal'),
  ]),
  // ---------- 外から ----------
  Happen('press', 'スポーツ紙から{n}に取材の依頼が来た', 'A sports paper wants to interview {n}', [
    Choice('受ける', 'Take it', g: 2, fav: {'r:fame': 2}, good: 'f+4 m+2', bad: 'f+1 fat+6', gj: '記事が出た。{n}の名前が少し知られた', ge: 'The piece runs. People start to know {n}\'s name'),
    Choice('断る', 'Turn it down', g: 1, fav: {'r:strength': 1}, good: 'm+1', bad: 'm-2'),
  ]),
  Happen('poach', '{n}に、他のジムから「うちに来ないか」と声がかかったらしい', 'Another gym has been sounding {n} out about moving', [
    Choice('引き留めて話す', 'Talk him into staying', g: 2, fav: {'r:home': 2}, good: 't+6', bad: 'dis+20', gj: '{n}「ここが俺のジムです」', ge: '{n}: "This is my gym"', bj: '{n}は迷っているようだ', be: '{n} is clearly tempted'),
    Choice('待遇を良くする（20万円）', 'Improve his terms (￥200k)', g: 2, fav: {'r:family': 1}, always: '\$-200000', good: 't+8'),
    Choice('好きにさせる', 'Let him decide', g: 1, good: 't+2', bad: 'dis+40'),
  ]),
  Happen('cm', '{n}に地元の店のCM出演の話が来た（20万円）', 'A local business wants {n} in an ad (￥200k)', [
    Choice('受ける', 'Take it', g: 2, fav: {'r:fame': 2, 'r:family': 1, 'r:strength': -1}, always: '\$+200000 f+3', good: 'm+3', bad: 'fat+10 m-2'),
    Choice('断って練習させる', 'Turn it down and train', g: 1, fav: {'r:strength': 2}, good: 'm+2', bad: 'm-3'),
  ]),
  Happen('club', '{n}の地元に後援会ができた', 'A supporters\' club has started up in {n}\'s hometown', [
    Choice('一緒に挨拶に行く', 'Go and thank them together', g: 3, always: '\$+100000', good: 'f+5 t+2'),
    Choice('本人に任せる', 'Leave it to him', g: 2, good: 'f+2'),
  ]),
  // ---------- ジムの中 ----------
  Happen('junior', '{n}が「後輩の面倒を見たいんです」と言ってきた（{o}）', '{n} wants to take {o} under his wing', [
    Choice('任せる', 'Let him', g: 3, good: 't+4 m+3 rel+15'),
    Choice('今は自分に集中しろ', 'Tell him to focus on himself', g: 1, good: 'm+2', bad: 't-3'),
  ]),
  Happen('quarrel', '{n}と{o}が練習中に言い合いになった', '{n} and {o} got into it during training', [
    Choice('間に入る', 'Step in', g: 2, good: 'rel+25', bad: 'rel-10'),
    Choice('放っておく', 'Let them sort it out', g: 1, good: 'rel+10', bad: 'rel-10'),
    Choice('二人でスパーさせる', 'Put them in to spar', g: 1, fav: {'t:hatesLosing': 1}, good: 'rel+30 m+3', bad: 'rel-20 fat+10', gj: '殴り合った後、二人は笑っていた', ge: 'After the session, they\'re laughing together', bj: 'スパーは喧嘩になった。トレーナーが止めた', be: 'The spar turned into a fight. A coach had to step in'),
  ]),
  Happen('coach', '{n}が「担当のトレーナーと合わないんです」と言ってきた', '{n} says he doesn\'t get on with his coach', [
    Choice('担当を替える', 'Switch his coach', g: 2, good: 'coach t+3'),
    Choice('三人で話し合う', 'Talk it out, the three of you', g: 2, fav: {'t:coachable': 1}, good: 't+4 m+2', bad: 't-3'),
  ]),
  Happen('clash', '{n}と{o}が、同じ階級で日本の上位にいる。いずれ同じ王座を争うことになる', '{n} and {o} are both near the top in the same division. Sooner or later they\'ll want the same belt', big: true, [
    Choice('どちらかが階級を上げる', 'Have one of them move up', g: 2, good: 'moveup rel+10'),
    Choice('しばらく順番を待つ（片方が先に挑戦する）', 'One waits his turn while the other goes first', g: 2, good: 'rel+5 m+1', meh: 'rel-5', bad: 'rel-15 m-4', gj: '{n}と{o}は話し合い、順番を決めた', ge: '{n} and {o} talked it through and agreed who goes first', bj: '{n}と{o}の間に、気まずい空気が残った', be: 'Things are awkward between {n} and {o} now'),
  ]),
  // ---------- 素行 ----------
  Happen('night', '{n}が夜遊びしているところを見かけたという話が入った', 'Word is {n} has been out partying', [
    Choice('叱る', 'Read him the riot act', g: 1, fav: {'t:cocky': 1}, good: 'm+2', bad: 't-5'),
    Choice('謹慎させる（1週）', 'Suspend him for a week', g: 1, always: 'ease1', good: 'tr-:lazy t+2', bad: 'm-6 t-4', gj: '{n}は反省し、前より練習に来るようになった', ge: '{n} learns his lesson and is in the gym more than ever'),
    Choice('見逃す', 'Let it slide', g: 1, good: 't+2', bad: 'fat+10 tr+:lazy'),
  ]),
  Happen('brawl', '{n}が街で喧嘩をしたらしい。警察沙汰にはならなかった', '{n} got into a street fight. No police, at least', [
    Choice('謹慎させる（2週）', 'Suspend him for two weeks', g: 1, always: 'ease2', good: 'tr-:cocky t+2', bad: 'm-8'),
    Choice('かばう', 'Cover for him', g: 1, fav: {'r:home': 1, 'r:prove': 1}, always: '\$-50000', good: 't+8', bad: 'f-3'),
    Choice('叱る', 'Read him the riot act', g: 1, good: 'm+2', bad: 't-4'),
  ]),
  Happen('flame', '{n}のネットでの発言が炎上している', 'Something {n} posted online has blown up', [
    Choice('謝らせる', 'Have him apologise', g: 2, good: 'f+1', bad: 'f-2 t-2'),
    Choice('かばう', 'Back him up', g: 1, fav: {'r:fame': 1}, good: 't+6', bad: 'f-4'),
    Choice('放っておく', 'Ignore it', g: 1, fav: {'r:fame': 1}, good: 'f+3', bad: 'f-5', gj: '騒ぎのおかげで、かえって名前が売れた', ge: 'The noise actually made his name'),
  ]),
  // ---------- 暮らしと仕事 ----------
  Happen('shifts', '{n}が「家にお金を入れたいので、バイトを増やしたいんです」と言ってきた', '{n} wants to work more shifts to send money home', [
    Choice('止める', 'Say no', g: 1, good: 't+2', bad: 'm-3'),
    Choice('生活費を出して専念させる', 'Cover his costs so he can go full-time', g: 3, good: 'sup t+3'),
    Choice('好きにさせる', 'Let him', g: 2, good: 'm+3 lv:office', meh: 'lv:office'),
  ]),
  Happen('grad', '{n}が卒業した。「就職するか、ボクシング一本でいくか、迷ってます」', '{n} has graduated: "Should I get a job, or go all-in on boxing?"', big: true, [
    Choice('ボクシング一本でいけ', 'Go all-in on boxing', g: 2, good: 'm+6', gj: '{n}「やります。ボクシング一本で！」', ge: '{n}: "I\'m in. Boxing all the way!"'),
    Choice('就職して、夜に来い', 'Get a job and train at night', g: 1, good: 't+2 lv:office', meh: 'lv:office', bad: 'm-3 lv:office'),
  ]),
  Happen('promo', '{n}が会社から昇進の話をもらった。ボクシングとの両立が難しくなる', '{n} has been offered a promotion at work. Boxing will be harder to fit in', [
    Choice('ボクシングを続けろ', 'Tell him to keep boxing first', g: 2, good: 'm+4 lv:partTime', bad: 'm-2'),
    Choice('仕事も大事だ', 'Tell him the job matters too', g: 1, good: 't+3', bad: 'm-4'),
  ]),
  // ---------- 晩年と引退 ----------
  Happen('retireAsk', '{n}が言った。「会長……そろそろ、引き際かなと思うんです」', '{n} says: "Boss... I think it might be time to call it a day"', followOnly: true, big: true, [
    Choice('受け入れる', 'Accept it', g: 2, good: 'retirePath t+5', meh: 'retirePath', bad: 'retirePath'),
    Choice('最後にもう一戦（花道）', 'One last fight (a send-off)', g: 3, good: 'farewell t+3', meh: 'farewell', bad: 'farewell'),
    Choice('まだやれる、続けよう', 'You\'ve still got it. Keep going', g: 1, fav: {'r:father': 2, 'r:prove': 1}, good: 'm+6 t+2', bad: 'm-6 t-4', gj: '{n}「……はい。もう少し、やってみます」', ge: '{n}: "...All right. I\'ll give it a bit longer"', bj: '{n}は寂しそうに笑った', be: '{n} gives you a sad smile'),
  ]),
  Happen('retirePath', '{n}の引退後の道を、一緒に考える', 'Talk with {n} about life after boxing', followOnly: true, [
    Choice('トレーナーとして残る', 'Stay on as a coach', g: 3, always: 'path:coach'),
    Choice('スカウト係として残る', 'Stay on as a scout', g: 3, always: 'path:scout'),
    Choice('解説者になる', 'Become a TV analyst', g: 3, always: 'path:pundit'),
    Choice('自分のジムを開く', 'Open his own gym', g: 3, always: 'path:gym'),
    Choice('地元に帰る・別の仕事に就く', 'Go home / start a new life', g: 3, always: 'path:home'),
    Choice('マネージャーとして残る', 'Stay on as manager', g: 3, always: 'path:mgr'),
    Choice('カットマンとして残る', 'Stay on as cutman', g: 3, always: 'path:cutman'),
  ]),
  Happen('comeback', '元選手の{n}が「もう一度、リングに上がりたい」と言ってきた', 'Former fighter {n} wants to come back to the ring', followOnly: true, [
    Choice('受け入れる', 'Take him back', g: 3),
    Choice('断る', 'Turn him down', g: 3),
  ]),
  // ---------- その日の調子 ----------
  Happen('hot', '今週の{n}は動きがいい。絶好調だ', '{n} is moving beautifully this week. Red-hot', followOnly: true, [
    Choice('追い込む（伸び1.3倍・疲れ+12）', 'Push him (gains ×1.3, fatigue +12)', g: 3, always: 'push'),
    Choice('いつもどおり', 'Keep it normal', g: 3, always: ''),
  ]),
  Happen('cold', '今週の{n}は体が重そうだ', '{n} looks heavy this week', followOnly: true, [
    Choice('休ませる（2日休み）', 'Rest him (two days off)', g: 3, always: 'rest2'),
    Choice('そのまま練習させる', 'Keep him training', g: 2, always: 'strainrisk', good: 'm+1', meh: '', bad: 'm-2'),
    Choice('声をかける', 'Have a word with him', g: 2, good: 'formup t+2', meh: '', bad: 'm-2', gj: '{n}「……よし、やります」。顔つきが戻った', ge: '{n}: "...Right. Let\'s go." He looks himself again'),
  ]),
  Happen('letter', '{n}に、近所の子どもからファンレターが届いた', 'A local kid sent {n} a fan letter', [
    Choice('返事を書かせる', 'Have him write back', g: 3, good: 'm+5 f+2'),
    Choice('ジムに招く', 'Invite the kid to the gym', g: 2, good: 'f+4 t+2'),
  ]),
];

Happen happenByKey(String k) => happenings.firstWhere((h) => h.key == k);

/// 出来事1つ（返事待ち）
class Pending {
  Pending(this.key, this.fighterId, this.week, {this.other = -1});
  final String key;
  final int fighterId, week, other;
  Happen get h => happenByKey(key);
  /// 画面のカードの目印・答えたときに片付ける1件を見分ける
  String get id => '$key|$fighterId|$other|$week';
  Map<String, dynamic> toJson() => {'k': key, 'f': fighterId, 'w': week, 'o': other};
  factory Pending.fromJson(Map j) => Pending('${j['k']}', (j['f'] as num).toInt(), (j['w'] as num).toInt(), other: ((j['o'] ?? -1) as num).toInt());
}

const _odds = [
  [0.10, 0.40, 0.50],
  [0.20, 0.60, 0.20],
  [0.45, 0.45, 0.10],
  [0.70, 0.25, 0.05],
];

extension HappenWork on Game {
  List<Pending> get pending => [for (final j in ((x['ev'] as List?) ?? [])) Pending.fromJson(j as Map)];
  set pending(List<Pending> l) => x['ev'] = [for (final p in l) p.toJson()];

  /// 後日談の予約（出来事の名前・選手・この週から）
  List<Map> get _follow => [for (final j in ((x['evq'] as List?) ?? [])) j as Map];

  /// 記録に残す文は日本語・英語それぞれの名前で（その時の言語で固まらないように）
  String fillJa(String s, Pending p) => _fillIn(s, p, true);
  String fillEn(String s, Pending p) => _fillIn(s, p, false);
  String _fillIn(String s, Pending p, bool ja) {
    final f = fighter(p.fighterId), o = p.other >= 0 ? fighter(p.other) : null;
    String n(Fighter? x) => x == null ? '' : ja ? x.name.familyJa : x.name.familyEn;
    return s.replaceAll('{n}', n(f)).replaceAll('{o}', n(o));
  }

  String fill(String s, Pending p) {
    final f = fighter(p.fighterId), o = p.other >= 0 ? fighter(p.other) : null;
    final ob = p.key == 'comeback' ? comebackOf(p) : null;
    return s.replaceAll('{n}', f?.shortName ?? (ob != null ? alumName(ob) : '')).replaceAll('{o}', o?.shortName ?? '');
  }

  /// 調子のカード（絶好調・重い）
  bool isFormCard(Pending p) => p.key == 'hot' || p.key == 'cold';

  /// 毎週：条件に合う出来事が起きる（1人2〜3か月に1回ほど。返事待ちは2つまで）。答えないまま2週たつと「何も言わなかった」
  void happenWeek(void Function(String, String, {bool good, bool bad}) add) {
    final list = pending;
    for (final p in [...list]) {
      // 調子のカードは「今週の」話なので1週で消える（答えなくても不満は残らない）
      if (isFormCard(p) && week - p.week >= 1) {
        list.remove(p);
        continue;
      }
      if (week - p.week >= 2) {
        list.remove(p);
        final f = fighter(p.fighterId);
        final ob = p.key == 'comeback' ? comebackOf(p) : null;
        if (ob != null) add('${ob['nj']}への返事をしないままになった。復帰の話は流れた', 'You never got back to ${ob['ne']}. The comeback is off');
        if (f != null) {
          f.trust = (f.trust - 2).clamp(0, 100);
          add('${f.name.familyJa}の件に答えなかった。${f.name.familyJa}は少しがっかりしている', 'You never answered ${f.name.familyEn}. He\'s a little let down', bad: true);
        }
      }
    }
    // 後日談
    final fq = _follow;
    for (final q in [...fq]) {
      if (((q['at'] as num).toInt()) > week) continue;
      fq.remove(q);
      final f = fighter((q['f'] as num).toInt());
      if (f != null && list.length < 3) list.add(Pending('${q['k']}', f.id, week));
    }
    x['evq'] = fq;
    // 返事待ちは2つまで（調子のカードは数えない。今週だけの話なので、ほかの出来事の枠をふさがない）
    int open() => list.where((p) => !isFormCard(p)).length;
    if (open() >= 2) {
      pending = list;
      return;
    }
    for (final f in [...fighters]..shuffle(_ShuffleWith(rng))) {
      if (open() >= 2 || list.any((p) => p.fighterId == f.id && !isFormCard(p))) continue;
      final last = ((f.x['evw'] ?? -99) as num).toInt();
      if (week - last < 4) continue;
      final pick = _pickFor(f, forced: true) ?? (rng.chance(0.1) ? _pickFor(f) : null); // 調子のカードを除いて1人に年4〜6件（2〜3か月に1回）
      if (pick == null) continue;
      list.add(pick);
      f.x['evw'] = week;
      add(fillJa(pick.h.ja, pick), fillEn(pick.h.en, pick));
    }
    pending = list;
  }

  /// 選手に起きる出来事を選ぶ。forced は合図（目標の焦り・親の反対・卒業・同門）が出ているものだけ
  Pending? _pickFor(Fighter f, {bool forced = false}) {
    if (forced) {
      if (f.x['gq'] != null && f.x['gq'] != -1) {
        f.x['gq'] = -1;
        return Pending('doubt', f.id, week);
      }
      if (f.x['po'] != null) {
        f.x.remove('po');
        return Pending('parents', f.id, week);
      }
      if (f.x['gr'] != null) {
        f.x.remove('gr');
        return Pending('grad', f.id, week);
      }
      final c = sameGymClash();
      if (c != null && c.$1.id == f.id && !(f.x['cl'] == c.$2.id)) {
        f.x['cl'] = c.$2.id;
        return Pending('clash', f.id, week, other: c.$2.id);
      }
      return null;
    }
    final opts = <Pending>[];
    void add(String k, {int other = -1, int weight = 1}) {
      for (var i = 0; i < weight; i++) {
        opts.add(Pending(k, f.id, week, other: other));
      }
    }

    if (f.age >= 18) add('love');
    add('move');
    add('ill');
    if (f.trueReason == Reason.father && yearWeek % 52 == (f.id * 7) % 52) add('father', weight: 4);
    if (f.stuckWeeks >= 8) add('stuck', weight: 3);
    if (f.lastResult == -1 && f.restWeeks > 0) add('fear', weight: 2);
    if (weightPenalty(f) > 0 || f.has(Trait.badCut)) add('cut', weight: 2);
    if (f.hiddenReason != null && f.trust >= 60) add('reveal', weight: 3);
    if (f.fans >= 15) add('press', weight: 2);
    if (f.trueReason != Reason.home && f.wins >= 5) add('poach');
    if (f.fans >= 20) add('cm');
    if (f.fans >= 30) add('club');
    final junior = fighters.where((o) => o.mentor == f.id).toList();
    if (junior.isNotEmpty) add('junior', other: junior.first.id);
    final rivals = fighters.where((o) => o.id != f.id && (rel(f, o) <= -20 || bondOf(f, o) == Bond.rival || bondOf(f, o) == Bond.peer)).toList();
    if (rivals.isNotEmpty) add('quarrel', other: rivals.first.id, weight: rel(f, rivals.first) <= -20 ? 3 : 1);
    if (trainerOf(f) != null && f.trust < 45) add('coach');
    if (f.has(Trait.lazy) || f.has(Trait.cocky)) add('night', weight: 2);
    if (f.trueReason == Reason.prove || f.has(Trait.cocky)) add('brawl');
    if (f.trueReason == Reason.fame || f.has(Trait.cocky)) add('flame');
    if (f.trueReason == Reason.family && !f.supported && f.living == Living.partTime) add('shifts', weight: 2);
    if (f.living == Living.office) add('promo');
    if (f.lastResult == 1) add('letter');
    if (opts.isEmpty) return null;
    return opts[rng.range(0, opts.length - 1)];
  }

  /// 答えの相性（0〜3）
  int _choiceAff(Fighter f, Choice c) {
    var a = c.g;
    c.fav.forEach((k, v) {
      if (k == 'r:${f.trueReason.name}') a += v;
      if (k.startsWith('t:') && f.traits.any((t) => 't:${t.name}' == k)) a += v;
    });
    return a.clamp(0, 3);
  }

  /// 答える：相性と揺れで「効いた・変わらない・逆効果」が決まる。返すのは選手の様子
  String answer(Pending p, int choice) {
    final list = pending;
    // 押したカードの1件だけを片付ける（同じ選手に同じ出来事が2件あっても、もう1件は残す）
    final at = list.indexWhere((x) => x.id == p.id);
    if (at < 0) return '';
    pending = [...list]..removeAt(at);
    if (p.key == 'comeback') {
      final r = comebackAnswer(p, choice == 0);
      note(r, r);
      return r;
    }
    final f = fighter(p.fighterId);
    if (f == null) return '';
    final c = p.h.choices[choice];
    if (!choiceOk(p, choice)) return '';
    final o = _odds[_choiceAff(f, c)];
    final good = (o[0] + (f.trust - 50) / 400).clamp(0.02, 0.95), bad = (o[2] - (f.trust - 50) / 800).clamp(0.02, 0.8);
    final roll = rng.next();
    final outcome = roll < good ? 0 : roll < 1 - bad ? 1 : 2;
    _apply(f, p, c.always);
    _apply(f, p, outcome == 0 ? c.good : outcome == 1 ? c.meh : c.bad);
    final (lineJa, lineEn) = outcome == 0 && c.gj.isNotEmpty
        ? (c.gj, c.ge)
        : outcome == 2 && c.bj.isNotEmpty
            ? (c.bj, c.be)
            : outcome == 0
                ? ('{n}の表情が明るくなった', '{n} brightens up')
                : outcome == 1
                    ? ('{n}は黙ってうなずいた', '{n} nods quietly')
                    : ('{n}は不満そうだ', '{n} doesn\'t look happy');
    final textJa = fillJa(lineJa, p), textEn = fillEn(lineEn, p);
    if (p.h.big) lifeLog(f, '${fillJa(p.h.ja, p)}——「${c.ja}」', '${fillEn(p.h.en, p)} — "${c.en}"');
    note(textJa, textEn, good: outcome == 0, bad: outcome == 2);
    return tr(textJa, textEn);
  }

  /// 手当ての記号を実行する
  void _apply(Fighter f, Pending p, String spec) {
    final other = p.other >= 0 ? fighter(p.other) : null;
    for (final tok in spec.split(' ').where((t) => t.isNotEmpty)) {
      final m = RegExp(r'^([a-z\$]+)([+-]\d+)$').firstMatch(tok);
      if (m != null) {
        final v = int.parse(m.group(2)!);
        switch (m.group(1)) {
          case 't':
            f.trust = (f.trust + v).clamp(0, 100);
          case 'm':
            f.motivation = (f.motivation + v).clamp(0, 100);
          case 'f':
            f.fans = (f.fans + v).clamp(0, 100);
          case 'fat':
            f.fatigue = (f.fatigue + v).clamp(0, 100);
          case 'mood':
            f.moodWeeks += v;
          case '\$':
            gym.money += v;
          case 'rel':
            if (other != null) addRel(f, other, v.toDouble());
          case 'cd':
            f.conduct = f.conduct + v;
          case 'dis':
            scoutState.discontent[f.id] = ((scoutState.discontent[f.id] ?? 0) + v).clamp(0, 100).toDouble();
        }
        continue;
      }
      if (tok.startsWith('ease')) f.easeWeeks = math.max(f.easeWeeks, int.parse(tok.substring(4)));
      if (tok.startsWith('boost')) f.boostWeeks = math.max(f.boostWeeks, int.parse(tok.substring(5)));
      if (tok.startsWith('fu:')) {
        final parts = tok.split(':');
        x['evq'] = [..._follow, {'k': parts[1], 'f': f.id, 'at': week + int.parse(parts[2])}];
      }
      if (tok.startsWith('rs:') && f.reason != Reason.values.byName(tok.substring(3))) {
        // 戦う理由が変わる（子どもが生まれて「家族を楽にしたい」へ、など）。半分ほど
        if (rng.chance(0.5)) {
          f.reason = Reason.values.byName(tok.substring(3));
          f.x.remove('rh');
          note('${f.shortName}の戦う理由が変わった：${f.reason.ja}', '${f.shortName} has a new reason to fight: ${f.reason.en}', good: true);
        }
      }
      if (tok.startsWith('tr-:')) {
        final t = Trait.values.byName(tok.substring(4));
        if (f.traits.remove(t)) note('${f.shortName}から「${t.ja}」が抜けた', '${f.shortName} is no longer "${t.en}"', good: true);
      }
      if (tok.startsWith('tr+:') && rng.chance(0.3)) {
        final t = Trait.values.byName(tok.substring(4));
        if (!f.traits.contains(t) && !traitClash(t, f.traits)) {
          f.traits.add(t);
          f.traitsKnown.add(t);
          note('${f.shortName}に「${t.ja}」が付いてしまった', '${f.shortName} has picked up "${t.en}"', bad: true);
        }
      }
      if (tok.startsWith('lv:')) f.living = Living.values.byName(tok.substring(3));
      if (tok.startsWith('path:')) {
        retireTo(f, Path.values.byName(tok.substring(5)));
        return;
      }
      switch (tok) {
        case 'sup':
          setSupport(f, true);
        case 'seek':
          seekFight(f, kind: 1);
        case 'regoal':
          f.x.remove('gl');
        case 'reveal':
          final r = f.revealReason();
          if (r != null) note('${f.shortName}「本当は……${r.lineJa}」', '${f.shortName}: "Truth is... ${r.lineEn}"', good: true);
        case 'coach':
          _switchCoach(f);
        case 'moveup':
          final a = f, b = other;
          if (b != null) {
            final mover = a.walkKg >= b.walkKg ? a : b;
            if (!changeClass(mover, mover.cls + 1)) mover.motivation = (mover.motivation - 3).clamp(0, 100);
          }
        case 'retirePath':
          pending = [...pending, Pending('retirePath', f.id, week)];
        case 'farewell':
          farewell(f);
        case 'push':
          f.x['fp'] = 1;
        case 'rest2':
          f.x['fr'] = 1;
        case 'strainrisk':
          f.x['sk'] = 1;
        case 'formup':
          f.x['fm'] = 0;
        case 'samegym':
          if (other != null) _sameGymBout(f, other);
      }
    }
  }

  /// その答えを選べるか（引退後の道は、歩んできた道で選べるものが変わる）
  bool choiceOk(Pending p, int i) {
    if (p.key != 'retirePath') return true;
    final f = fighter(p.fighterId);
    return f != null && pathOk(f, Path.values[i]);
  }

  void _switchCoach(Fighter f) {
    final now = trainerOf(f);
    final others = gym.trainers.where((t) => t != now).toList();
    if (others.isEmpty) return;
    now?.fighters.remove(f.id);
    others.first.fighters.add(f.id);
  }

  /// 同門対決：二人を戦わせる（結果だけ）。勝った方が上へ、二人の仲は大きく動く
  void _sameGymBout(Fighter a, Fighter b) {
    final pa = 1 / (1 + math.exp(-1.1 * (a.overall - b.overall)));
    final w = rng.chance(pa) ? a : b, l = w == a ? b : a;
    w.wins++;
    l.losses++;
    w.pts += 0.3;
    l.pts = math.max(0, l.pts - 0.6);
    addRel(a, b, rng.chance(0.5) ? 20 : -30);
    lifeLog(w, '同門対決で${l.shortName}に勝った', 'Beat gym-mate ${l.shortName} in an in-house fight', big: true);
    lifeLog(l, '同門対決で${w.shortName}に敗れた', 'Lost to gym-mate ${w.shortName} in an in-house fight', big: true);
    note('同門対決は${w.shortName}が制した。${l.shortName}は悔しさをにじませた', '${w.shortName} won the in-house fight. ${l.shortName} is hurting', good: true);
  }
}

class _ShuffleWith implements math.Random {
  _ShuffleWith(this.r);
  final dynamic r;
  @override
  bool nextBool() => r.chance(0.5);
  @override
  double nextDouble() => r.next();
  @override
  int nextInt(int max) => r.range(0, max - 1);
}

/// 出来事の種類の名前（年表やテストで使う）
Set<String> get happenKeys => {for (final h in happenings) h.key};
