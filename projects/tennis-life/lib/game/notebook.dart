import '../l10n.dart';
import 'season.dart';

/// 分かったこと1つ。[when] になると、手帳に書き足される。
class Fact {
  const Fact(this.when, this.say);
  final bool Function(Season) when;
  final Say say;
}

/// 人の手帳の1ページ。書いてあることは、見た場面と年月からそのつど決まるので、保存しない。
class Entry {
  const Entry(this.id, this.name, this.role, this.met, this.facts, this.last, {this.record, this.who = '', this.place = Place.home, this.face});
  final String id;
  final Say Function(Season) name;
  final Say role;

  /// 会ったことがあるか。無ければ名前も出さない。
  final bool Function(Season) met;
  final List<Fact> facts;

  /// 最後のひとこと。当てはまる中で、いちばん下のもの。
  final List<Fact> last;

  /// 対戦成績（勝, 負）。
  final (int, int) Function(Season)? record;

  /// 3D に立つ人と、場所。
  final String who;
  final Place place;
  final Face? face;

  List<Say> known(Season s) => [for (final f in facts) if (f.when(s)) f.say];
  Say? word(Season s) => last.where((f) => f.when(s)).lastOrNull?.say;
}

/// 手帳に書いてあることの数。増えると、本拠地の「手帳」に印が付く。
int factsKnown(Season s) => [for (final e in entries) if (e.met(s)) e.known(s).length].fold(0, (a, b) => a + b);

bool _always(Season s) => true;
Fact _told(String id, String ja, String en) => Fact((s) => s.told.contains(id), Say(ja, en));
Fact _aged(int age, String ja, String en) => Fact((s) => s.age >= age, Say(ja, en));
Fact _tale(Coach c, int n, String ja, String en) => _told(taleId(c, n), ja, en);

/// 組んでいたことは、別れたあとも残る。
Entry _coach(Coach c, Place at, List<Fact> facts, List<Fact> last) => Entry(c.name, (_) => c.label, const Say('コーチ', 'Coach'),
    (s) => !s.junior && (s.coach == c || s.left.contains(c) || s.told.any((id) => id.startsWith('${c.name}_'))), facts, last, who: c.name, place: at);
Entry _dear(Who w, Place at, Say role, List<Fact> facts, List<Fact> last) => Entry(w.name, (s) => s.nameOf(w), role, (s) => s.told.contains('${w.name}_meet'), facts, last, who: w.name, place: at);

int _games(Season s, Face f) => switch (s.met[f.id]) { (final w, final l) => w + l, null => 0 };
Entry _rival(Face f, List<Say> facts) => Entry(f.name, (_) => f.full, const Say('顔なじみの選手', 'A familiar face'), (s) => _games(s, f) > 0, [
      for (final (i, t) in facts.indexed) Fact((s) => _games(s, f) >= const [1, 4, 8][i], t),
    ], [
      Fact(_always, f.first),
      Fact((s) => s.met[f.id]!.$1 > 0, f.beat),
    ], record: (s) => s.met[f.id]!, face: f);

/// 手帳の並び。
final entries = <Entry>[
  Entry('noa', (_) => const Say('ノア', 'Noa'), const Say('ライバル', 'Rival'), (s) => !s.junior || s.firsts.contains(First.meet), [
    const Fact(_always, Say('同い年。12歳のとき、2回戦で会った', 'Your age. You met in a second round when you were 12')),
    const Fact(_always, Say('親の仕事で、町を6つ越してきた', 'Moved through six towns because of a parent\'s job')),
    const Fact(_always, Say('プロになるほかを、考えたことがない', 'Has never thought of being anything but a pro')),
    _told('noa_fear', '順位が上がるほど、眠れなくなる', 'Sleeps worse the higher the ranking climbs'),
    _told('noa_open', '打つ相手がいない夜は、声をかけてくる', 'Calls you on nights with nobody to hit with'),
    _told('noa_few', 'ジュニアの決勝の写真を、まだ持っている', 'Still keeps a photo from the junior final'),
    _told('noa_star', '10歳下の選手を「きれいだ」と言った', 'Called a player ten years younger "beautiful to watch"'),
    _told('noa_end', '負けるのがこわくなくなったら、やめると決めていた', 'Had decided to stop once losing was no longer frightening'),
  ], [
    const Fact(_always, Say('……次も、おれが勝つ。', '...I\'ll win the next one, too.')),
    _aged(24, '遅れたら、置いていく。', 'Fall behind and I leave you.'),
    _aged(30, '数えるなよ。数えたら、終わりが見える。', 'Don\'t count. If you count, you see the end.'),
    Fact((s) => !s.noaPlays, const Say('客席は、うるさいな。……悪くない。', 'It\'s loud in the stands. ...Not bad.')),
  ], record: (s) => s.lifeRival, who: 'noa', place: Place.court),
  Entry('mother', (_) => const Say('母', 'Mom'), const Say('家族', 'Family'), _always, [
    const Fact(_always, Say('負けた日は、スコアを聞かない', 'Never asks the score on days you lose')),
    const Fact(_always, Say('試合の日は、お弁当を作りすぎる', 'Makes too much lunch on match days')),
    const Fact(_always, Say('押し入れに、自分の古いラケットがある', 'Keeps an old racket of her own in the closet')),
    _told('mother_meet', 'あなたの部屋を、そのままにしてある', 'Has left your room just as it was'),
    _told('mother_work', '朝だけ、店を手伝っていた', 'Was helping at a shop in the mornings'),
    _told('mother_open', 'テニスのルールを、勉強した', 'Studied the rules of tennis'),
    _told('mother_clip', '切り抜きは、負けた日のところがいちばん厚い', 'Her scrapbook is thickest on the days you lost'),
    _told('mother_age', '点数を見るために、老眼鏡を作った', 'Got reading glasses to see the score'),
    _told('mother_free', 'やめた次の日の朝ごはんを、もう決めてある', 'Has already planned breakfast for the day after you retire'),
  ], [
    const Fact(_always, Say('ごはん、食べて行きなさい。', 'Eat something before you go.')),
    _aged(18, 'ごはん、食べてる？', 'Are you eating?'),
    _aged(24, '起きてたわよ。……たまたまね。', 'I was awake. ...By chance.'),
    _aged(33, 'いいよ。待つのは、得意だから。', 'It\'s fine. I\'m good at waiting.'),
  ], who: 'mother'),
  _coach(Coach.mira, Place.locker, [
    const Fact(_always, Say('相手を調べるのが早い。ジュニアの42試合も、全部見ていた', 'Quick to study people. Watched all 42 of your junior matches')),
    _told('mira_loss', '泣くのは、5分だけ待ってくれる', 'Will wait five minutes for you to cry'),
    _told('mira_past', '4大大会の3回戦で、動けなかったことがある', 'Once froze on match point in the third round of a slam'),
    _tale(Coach.mira, 1, '毎年1枚、数字だけの葉書がとどく', 'Gets one postcard a year, with only a score on it'),
    _tale(Coach.mira, 2, 'あの日と同じサーブに、半歩動けた', 'Moved half a step for the same serve as that day'),
    _tale(Coach.mira, 3, '葉書の人の家の、呼び鈴を押した', 'Rang the bell at the address on the postcards'),
    _tale(Coach.mira, 4, '30-40から打ち直して、デュースになった', 'Played it again from 30-40. It\'s deuce now'),
  ], [
    const Fact(_always, Say('追い込む前に、相手を調べなさい。', 'Study your opponent before you push yourself.')),
    _told('mira_past', '読めたら、次は動く番よ。', 'Once you have read it, move.'),
    _tale(Coach.mira, 4, '迷ったら、打ちなさい。……わたしは、打ったわ。', 'When in doubt, hit it. ...I did.'),
  ]),
  _coach(Coach.dante, Place.court, [
    const Fact(_always, Say('小さい声を出しているつもりでも、大きい', 'Loud, even when trying to be quiet')),
    _told('dante_loss', '走れば何とかなる、と本気で思っている', 'Truly believes that running fixes things'),
    _told('dante_past', 'ひざをやって、課題から逃げたまま引退した', 'Retired with a bad knee, still running from a flaw'),
    _tale(Coach.dante, 1, '離れて暮らす娘が、テニスを始めた', 'Has a daughter who lives elsewhere and has taken up tennis'),
    _tale(Coach.dante, 2, '負けた娘の電話を、1時間だまって聞いた', 'Listened to her for a silent hour after she lost'),
    _tale(Coach.dante, 3, '木のかげから試合を見て、見つかった', 'Watched her match from behind a tree, and was found'),
    _tale(Coach.dante, 4, '娘に「こわかった」と言えた', 'Told her the truth: he had been scared'),
  ], [
    const Fact(_always, Say('足が動けば、心も動く！', 'Move your feet, and your heart will follow!')),
    _told('dante_past', 'ひとりで走るな。おれがいる。', 'Don\'t run alone. I\'m here.'),
    _tale(Coach.dante, 4, 'もう逃げないぞ。……ひざも痛いしな！', 'I\'m done running away. ...My knee hurts, anyway!'),
  ]),
  _coach(Coach.yuna, Place.court, [
    const Fact(_always, Say('変な所を、直さない', 'Never fixes what is strange about you')),
    _told('yuna_loss', '言いすぎたら、アイスを2本買ってくる', 'Brings two ice creams after saying too much'),
    _told('yuna_past', '打ち方を直されて、プロになれなかった', 'Never turned pro, after someone "fixed" that stroke'),
    _tale(Coach.yuna, 1, '最初に見つけた選手リノは、19歳でやめた', 'The first player Yuna found, Lino, quit at 19'),
    _tale(Coach.yuna, 2, '「楽しいかどうか」だけ、測っていなかった', 'Had measured everything but the fun'),
    _tale(Coach.yuna, 3, '海のそばの町で、リノを見つけた', 'Found Lino in a town by the sea'),
    _tale(Coach.yuna, 4, 'もったいない人は、0人だった', 'Counted again: nobody was wasted'),
  ], [
    const Fact(_always, Say('左足の2センチ、だれにも直させないでね。', 'Don\'t let anyone fix those two centimeters.')),
    _tale(Coach.yuna, 2, '今日のは、測ってないよ。楽しかったから。', 'I didn\'t measure today. It was too much fun.'),
    _tale(Coach.yuna, 4, 'ねえ、次はどんな変な人を見つけよっか。', 'So, what strange player shall we find next?'),
  ]),
  Entry('trainer', (_) => const Say('オットー', 'Otto'), const Say('トレーナー', 'Trainer'), (s) => !s.junior, [
    const Fact(_always, Say('30年、選手の体を見てきた', 'Has looked after players for 30 years')),
    _told('trainer_story', 'テープの巻き方は、38歳まで打った選手に教わった', 'Learned to tape from a player who lasted until 38'),
    _told('trainer_promise', '治療院から、ほとんど出たことがない', 'Has hardly ever left the clinic'),
    _told('trainer_pain', 'だまって出場すると、自分に腹を立てる', 'Gets angry, but not at you, when you hide the pain'),
    _told('trainer_open', '痛くなる前の癖に、気づいてくれる', 'Notices how you go quiet before it hurts'),
    Fact((s) => s.newTrainer || s.trainerAway > 0, const Say('別々の道を行くことになった', 'You went your separate ways')),
  ], [
    const Fact(_always, Say('痛いときは、痛いと言う。約束だよ。', 'If it hurts, say so. That\'s the deal.')),
    _aged(28, '長生きの理由が、増えたよ。', 'You have given me a reason to live longer.'),
  ], who: 'trainer', place: Place.clinic),
  _dear(Who.aki, Place.bakery, const Say('幼なじみ', 'Childhood friend'), [
    _told('aki_meet', '夕方になると、球の音が店まで聞こえる', 'Can hear your ball from the shop in the evening'),
    const Fact(_always, Say('ラケットの形のパンを焼いた。……のつもり', 'Baked bread shaped like a racket. ...More or less')),
    const Fact(_always, Say('いつか、自分の店を持ちたいと言った', 'Told you a dream: a shop of one\'s own')),
    _told('aki_sign', '店を借りて、店主になった', 'Took over the shop'),
    _told('aki_yes', '25歳の冬、会いに行った', 'You went to visit, the winter you were 25'),
    _told('aki_home', '店の2階で、いっしょに暮らしている', 'You live together above the shop'),
  ], [
    const Fact(_always, Say('負けた日は、半分こ。', 'On days you lose, we go halves.')),
    _told('aki_home', '半分こ、もうしてあるよ。', 'I have already cut it in half.'),
  ]),
  _dear(Who.claire, Place.airport, const Say('通訳', 'Interpreter'), [
    _told('claire_meet', '冗談を言っても、顔が付いてこない', 'Tells jokes with a perfectly straight face'),
    _told('claire_ghost', '「疲れた」を「この町が好き」と訳したことがある', 'Once translated "I\'m tired" as "I love this town"'),
    _told('claire_words', '生まれた町がない。12回、引っ越した', 'Has no home town. Moved twelve times'),
    _told('claire_yes', '25歳の冬、会いに行った', 'You went to visit, the winter you were 25'),
    _told('claire_home', '鍵が2本ある部屋を、いっしょに借りた', 'You share a place with two keys'),
  ], [
    const Fact(_always, Say('冗談です。……よく、言われます。', 'That was a joke. ...People often ask.')),
    _told('claire_home', '「ただいま」は、あなたの言葉で。', '"I\'m home." In your language, please.'),
  ]),
  _dear(Who.frida, Place.atelier, const Say('絵描き', 'Painter'), [
    _told('frida_meet', '負けた人の顔ばかり、描いている', 'Only draws the faces of people who lost'),
    _told('frida_sell', 'あなたの絵を売ってくれと言われて、断った', 'Turned down an offer for your portrait'),
    _told('frida_night', '勝っているときの、あなたの顔が描けない', 'Can\'t draw your face when you\'re winning'),
    _told('frida_yes', '25歳の冬、会いに行った', 'You went to visit, the winter you were 25'),
    _told('frida_home', '床を半分空けて、ラケットの場所をくれた', 'Cleared half the floor for your rackets'),
  ], [
    const Fact(_always, Say('動かないで。もうちょっと。', 'Hold still. Almost there.')),
    _told('frida_home', '線、もういらないね。', 'We don\'t need the line any more.'),
  ]),
  Entry('haru', (_) => const Say('ハル', 'Haru'), const Say('町の子', 'A child from town'), (s) => s.age >= 24 || s.told.contains('back_haru1'), [
    const Fact(_always, Say('奥のコートの壁で、毎日打っている', 'Hits against the wall by the court every day')),
    Fact((s) => s.ritual != null, const Say('サーブの前のしぐさを、まねしている', 'Copies what you do before you serve')),
    _aged(28, '試合を、全部見ている', 'Watches every one of your matches'),
    _aged(31, '背が、もうすぐ母に追いつく', 'Will soon be as tall as your mother'),
    _aged(34, 'プロの試験に受かった。打ち方は、一度も変えていない', 'Made it as a pro, with the same stroke as always'),
    _aged(35, 'ときどき、先に町へ帰っている', 'Sometimes gets home before you'),
  ], [
    const Fact(_always, Say('ネットのむこうまで行った！　見た？', 'It went over the net! Did you see?')),
    _aged(30, '次に会うのは、ネットのむこうですね。', 'Next time, we meet across the net.'),
    _aged(35, 'まだ、一度も勝ってませんから。', 'I still haven\'t beaten you once.'),
  ]),
  _rival(Face.bruno, const [Say('負けた理由が、いつも3つある', 'Always has three reasons for losing'), Say('いちばん多い理由は、靴ひも', 'The most common one is shoelaces'), Say('ほんとうに痛いときだけ、何も言わない', 'Says nothing only when it really hurts')]),
  _rival(Face.jukka, const [Say('18歳の春、安宿で相部屋だった', 'Shared a cheap room with you at 18'), Say('朝は、いつもあなたの次に起きる', 'Always the second one up in the morning'), Say('パンの半分を、まだ覚えている', 'Still remembers that half a loaf')]),
  _rival(Face.oskar, const [Say('人の優勝を、いちばんに祝う', 'The first to call when someone wins'), Say('電話の番号を、一度も変えていない', 'Has never changed phone numbers'), Say('負けた夜も、相手をほめて帰る', 'Goes home praising the winner, even after a loss')]),
  _rival(Face.dimi, const [Say('コートでは、一言も話さない', 'Never says a word on court'), Say('指を1本立てたら、「もう1度」の意味', 'One finger up means "again"'), Say('球の音を、聞いている', 'Is listening to the sound of the ball')]),
  _rival(Face.charo, const [Say('1試合に1度は、変な打ち方をする', 'Tries one silly shot in every match'), Say('客が笑った回数を、数えている', 'Counts how often the crowd laughs'), Say('あなたが顔を隠して笑ったのを、見ていた', 'Saw you hide a laugh behind your racket')]),
  _rival(Face.viktor, const [Say('世界3位だったことがある', 'Was once No. 3 in the world'), Say('順位が落ちても、朝の練習を休まない', 'Hasn\'t missed a morning practice on the way down'), Say('3位のころより、よく眠れている', 'Sleeps better than at No. 3')]),
  _rival(Face.sam, const [Say('大けがから、3度戻ってきた', 'Has come back from three bad injuries'), Say('試合の前に、相手の痛い所を聞く', 'Asks before a match if anything hurts'), Say('自分の足で帰れた日を、数えている', 'Counts the days of walking home unaided')]),
  _rival(Face.luis, const [Say('子どものとき、あなたのサインをもらった', 'Got your autograph as a child'), Say('負けた日の分も、サインを集めている', 'Collects one for every loss, too'), Say('勝つと、あやまりそうになる', 'Almost says sorry after beating you')]),
];
