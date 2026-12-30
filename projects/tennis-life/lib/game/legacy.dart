import 'dart:math';

import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// 引退したあとの道。次の人生の始まり方が変わる。名前は保存に使うので変えない。
enum After {
  coach(
      Say('コーチになる', 'Become a coach'),
      Say('コーチになった', 'Became a coach'),
      Say('次の主人公を、プロになってから隣で支えられる', 'You can stand beside the next player once they turn pro'),
      Say('いつでも選べる', 'Open to everyone'), [
    Say('最初の教え子は、町のコートの8歳だった。ラケットの握り方を教えるのに、2時間かかった。自分が最初に教わった日のことを、何度も思い出した。',
        'Your first student was an eight-year-old on the town court. Teaching the grip took two hours. Again and again you thought of the day someone taught you.'),
    Say('教えた子が、初めて試合に負けて泣いた。言葉が見つからず、隣に座って、同じ方向を見ていた。それでよかったのだと、あとで聞いた。',
        'One of your kids lost a first match and cried. You had no words, so you sat down and looked the same way. Later you heard that it had been enough.'),
  ]),
  booth(
      Say('解説者になる', 'Go on the air'),
      Say('解説者になった', 'Went on the air'),
      Say('次の主人公に、初めて当たる相手の癖を1つ伝えられる', 'The next player learns one habit of every new opponent'),
      Say('世界100位に入った人だけ', 'Only for those who reached the top 100'), [
    Say('放送席は、コートより寒かった。「今のは、足が先に決めていました」。そう言うと、隣の人が黙ってうなずいた。',
        'The booth was colder than the court. "Their feet had decided first," you said. The person beside you nodded and said nothing.'),
    Say('調べた選手のことは、全部ノートに書いた。棚はすぐにいっぱいになった。いつか、誰かの役に立つ気がした。',
        'You wrote down everything about every player. The shelf filled up fast. You had a feeling it would help someone, one day.'),
  ]),
  academy(
      Say('アカデミーを開く', 'Open an academy'),
      Say('アカデミーを開いた', 'Opened an academy'),
      Say('次の主人公は、奨学金でアカデミーに入り、1つ上のコートから始まる', 'The next player joins the academy on a scholarship, one court higher'),
      Say('世界30位に入ったか、\$25,000 を残した人だけ', 'For those who reached the top 30 or kept \$25,000'), [
    Say('開いた日に来たのは、4人だけだった。コートは8つある。まず、4人と一緒に草を抜いた。',
        'Only four kids came on opening day. There were eight courts. So first, the five of you pulled weeds.'),
    Say('10年たつと、廊下に写真を掛ける場所がなくなった。どの子の名前も、まだ言える。',
        'Ten years later there was no room left for photos in the hallway. You can still name every child.'),
  ]),
  away(
      Say('テニスから離れる', 'Walk away from tennis'),
      Say('テニスから離れた', 'Walked away from tennis'),
      Say('残すのは決め技だけ。次の主人公は、組み立てを1つ多く覚えている', 'You pass on only a shot. The next player knows one more game plan'),
      Say('いつでも選べる', 'Open to everyone'), [
    Say('朝の6時に目が覚めて、練習がないことに気づいた。もう一度寝て、昼に起きた。生まれて初めてのことだった。',
        'You woke at six and realized there was no practice. You went back to sleep and got up at noon. It had never happened before.'),
    Say('小さな店を始めた。常連の1人は、最後まで気づかなかった。あなたが、あの決勝でテレビに映っていた人だと。',
        'You opened a small shop. One regular never found out that you were the one on TV, in that final.'),
  ]);

  const After(this.label, this.past, this.note, this.need, this.scenes);
  final Say label, past, note, need;
  final List<Say> scenes;

  /// 次の主人公から見た効き目。
  Say get help => switch (this) {
        coach => const Say('プロになったら、隣で支えてもらえる', 'They can coach you once you turn pro'),
        booth => const Say('初めて当たる相手の癖を、1つ教えてもらえる', 'They tell you one habit of every new opponent'),
        academy => const Say('奨学金でアカデミーに入り、1つ上のコートから始まる', 'You can join the academy on a scholarship, one court higher'),
        away => const Say('組み立てを、1つ多く覚えている', 'You know one more game plan'),
      };

  bool openTo(Season s) => switch (this) { coach || away => true, booth => s.bestRank <= 100, academy => s.bestRank <= 30 || s.money >= Story.own.cost };
}

/// 次の主人公との間柄。
enum Kin {
  child(Say('自分の子', 'Your child'), Say('名字と国を受け継ぐ', 'Inherits your last name and country')),
  pupil(Say('教え子', 'Your student'), Say('名前も国も、新しく決める', 'A new name, any country'));

  const Kin(this.label, this.note);
  final Say label, note;

  /// 次の主人公から見た呼び名。
  Say get elder => this == child ? const Say('親', 'Parent') : const Say('師匠', 'Mentor');
}

/// 殿堂に残る1人。[kin] が null なら、誰にも受け継がなかった。
class Legend {
  const Legend({required this.me, required this.age, required this.best, required this.titles, required this.slams, required this.style, required this.gift, required this.shot, required this.after, this.kin, this.generation = 1, this.love, this.partner, this.kid, this.museum, this.cups = const [], this.book});

  Legend.of(Season s, {required this.after, required this.shot, this.kin})
      : me = s.me,
        age = s.age,
        best = s.bestRank,
        titles = s.titles,
        slams = s.slams,
        style = s.style,
        gift = _strongest(s),
        generation = s.generation,
        love = s.love?.name,
        partner = s.love == null ? null : s.nameOf(s.love!),
        kid = s.kid,
        museum = s.museum,
        book = Book.of(s),
        cups = s.trophies.length > 18 ? s.trophies.sublist(s.trophies.length - 18) : [...s.trophies];

  Legend.fromJson(Map<String, dynamic> j)
      : me = Me.fromJson(j['me'] as Map<String, dynamic>),
        age = j['age'] as int,
        best = j['best'] as int,
        titles = j['titles'] as int,
        slams = j['slams'] as int,
        style = Style.values.byName(j['style'] as String),
        gift = Ability.values.byName(j['gift'] as String),
        shot = Shot.values.byName(j['shot'] as String),
        after = After.values.byName(j['after'] as String),
        kin = j['kin'] == null ? null : Kin.values.byName(j['kin'] as String),
        generation = j['generation'] as int,
        love = j['love'] as String?,
        partner = j['partner'] == null ? null : Say((j['partner'] as List)[0] as String, j['partner'][1] as String),
        kid = j['kid'] == null ? null : Child.fromJson(j['kid'] as List),
        museum = j['museum'] == null ? null : Museum.values.byName(j['museum'] as String),
        book = j['book'] == null ? null : Book.fromJson(j['book'] as Map<String, dynamic>),
        cups = [for (final c in j['cups'] as List? ?? const []) Say((c as List)[0] as String, c[1] as String)];

  /// 才能のある所で、いちばん高い能力。
  static Ability _strongest(Season s) => Ability.values.reduce((a, b) {
        int worth(Ability x) => s.talents[x.index].bonus * 20 + s.abilities[x.index];
        return worth(b) > worth(a) ? b : a;
      });

  final Me me;
  final int age, best, titles, slams, generation;
  final Style style;

  /// 受け継ぐ伸びやすさと、決め技。
  final Ability gift;
  final Shot shot;
  final After after;
  final Kin? kin;

  /// 大切な人（[Who] の名前）とその名前、迎えた子。いない人生もある。
  final String? love;
  final Say? partner;
  final Child? kid;

  /// 建てた記念館と、そこに並ぶ優勝（新しいほうから18まで）。
  final Museum? museum;
  final List<Say> cups;

  /// 記者が書いた一冊。本ができる前の殿堂の人には無い。
  final Book? book;

  Say get name => me.given.ja.isEmpty ? me.family : me.given;

  Map<String, dynamic> toJson() => {
        'me': me.toJson(),
        'age': age,
        'best': best,
        'titles': titles,
        'slams': slams,
        'style': style.name,
        'gift': gift.name,
        'shot': shot.name,
        'after': after.name,
        'kin': kin?.name,
        'generation': generation,
        'love': love,
        'partner': partner == null ? null : [partner!.ja, partner!.en],
        'kid': kid?.toJson(),
        'museum': museum?.name,
        'book': book?.toJson(),
        'cups': [for (final c in cups) [c.ja, c.en]],
      };
}

/// 次の主人公に渡せる決め技。新しく覚えたものから4つまで。
List<Shot> heirlooms(Season s) => s.signatures.reversed.take(4).toList();

/// 受け継ぐのは1段だけ。もともと才能のある所なら、そのまま。
void passGift(List<Talent> talents, Ability a) => talents[a.index] = Talent.values[min(Talent.gift.index, talents[a.index].index + 1)];

const _wide = 'wide', _close = 'close';
const _hips = 'tHips', _cross = 'tCross', _open = 'tOpen', _pump = 'tPump', _neck = 'tNeck', _chest = 'tChest';
const _focus = 'focus', _joy = 'joy', _warm = 'warm', _worry = 'worry', _surprise = 'surprise', _regret = 'regret';

bool _last(Season s) => s.farewell;

/// 最後の1年の場面。ほかの話より先に出る。
final lasts = <Talk>[
  Talk('last_mira', Who.coach, Place.court, _last, const [
    Line('最後の年だからって、調べるのは減らさないわよ。', 'Your last year is no reason to study less.', _cross, _focus, _wide),
    Line('でも、1つだけ予定を変えたの。帰りの便を、遅いほうにした。', 'I did change one thing. I booked the later flights home.', _hips, _warm),
    Line('どの町も、もう少しだけ見ていきたいでしょう。', 'I thought you might want a little longer in each town.', _chest, _warm, _close),
  ], const [
    Reply(Say('ミラさんも、見たいんですよね', 'You want to see them too, right?'), 2, [
      Line('……ええ。仕事で来た町ばかりだったから。', '...Yes. I only ever came to work.', _neck, _surprise, _close, .4),
    ]),
    Reply(Say('最後まで、いつもどおりで', 'Let\'s do it the usual way, to the end'), 1, [
      Line('そう言うと思った。明日、朝7時よ。', 'I thought you would say that. Seven tomorrow.', _hips, _joy, _close),
    ]),
  ], coach: Coach.mira),
  Talk('last_dante', Who.coach, Place.court, _last, const [
    Line('いいか、おれは今年、泣かないと決めた！', 'Listen. This year, I have decided not to cry!', _pump, _joy, _wide),
    Line('……もうだめだ。まだ、おはようも言ってないのに。', '...I have failed already. We haven\'t even said good morning.', _neck, _regret, _close, .5),
  ], const [
    Reply(Say('まだ1球も打ってませんよ', 'I haven\'t hit a ball yet'), 2, [
      Line('その1球目が、もう最後の年の1球目なんだ！', 'And that first ball is the first of the last!', _open, _regret, _close),
    ]),
    Reply(Say('走りましょう。汗で隠せます', 'Let\'s run. Sweat will hide it'), 2, [
      Line('天才か！　よし、町を3周だ！', 'You\'re a genius! Three laps around town!', _pump, _joy, _close),
    ]),
  ], coach: Coach.dante),
  Talk('last_yuna', Who.coach, Place.court, _last, const [
    Line('今年は、予想を出さないことにしたの。', 'I\'m not making any predictions this year.', _hips, _warm, _wide),
    Line('答え合わせの相手が、来年はいないから。', 'Next year there will be nobody to check them against.', _neck, _worry, _close, .4),
  ], const [
    Reply(Say('来年は、横で一緒に外しましょう', 'Next year, let us be wrong together from the stands'), 2, [
      Line('……それ、予定に入れたからね。絶対だよ。', '...That\'s on my calendar now. No taking it back.', _chest, _joy, _close),
    ]),
    Reply(Say('1つだけ、出してみて', 'Make just one'), 1, [
      Line('じゃあ、1つ。最後の日、あなたは笑ってる。', 'One, then. On the last day, you will be smiling.', _open, _warm, _close),
    ]),
  ], coach: Coach.yuna),
  Talk('last_elder', Who.coach, Place.court, _last, const [
    Line('この年のことは、よく覚えている。', 'I remember this year very well.', _hips, _warm, _wide),
    Line('最後だと思うと、球が大きく見えた。いつもより、ずっと。', 'Knowing it was the last, the ball looked bigger. So much bigger.', _open, _warm),
    Line('急がなくていい。1球ずつ、持って帰ろう。', 'No hurry. Take them home one ball at a time.', _chest, _warm, _close),
  ], const [
    Reply(Say('同じ景色を、見ているんですね', 'So I am seeing what you saw'), 2, [
      Line('いや。おまえのほうが、少し遠くまで見えている。', 'No. You can see a little farther.', _chest, _joy, _close),
    ]),
    Reply(Say('最後は、泣きましたか', 'Did you cry at the end?'), 1, [
      Line('泣かなかった。家に帰って、靴を脱ぐまではな。', 'No. Not until I got home and took off my shoes.', _neck, _joy, _close),
    ]),
  ], coach: Coach.elder),
  Talk('last_noa', Who.noa, Place.court, _last, const [
    Line('……新聞で読んだ。順番が違うだろう。', '...I read it in the paper. You should have told me first.', _cross, _focus, _wide),
    Line('おまえがいなくなったら、おれは誰を見ればいい。', 'Who am I supposed to watch for, once you are gone?', _cross, _worry),
    Line('今年のどこかで、必ず当たる。逃げるなよ。', 'We\'ll meet somewhere this year. Don\'t run.', _hips, _focus, _close),
  ], const [
    Reply(Say('最後も、勝つ気で行く', 'I\'m coming to win. Even the last one'), 2, [
      Line('当たり前だ。手を抜いたら、一生許さない。', 'Of course you are. Go easy on me and I\'ll never forgive you.', _cross, _joy, _close),
    ]),
    Reply(Say('……ごめん。いちばんに言うべきだった', '...Sorry. You should have been the first to know'), 2, [
      Line('……ふん。許すのは、試合のあとだ。', '...Hm. I\'ll forgive you after the match.', _neck, _warm, _close, .4),
    ]),
  ]),
  Talk('last_mother', Who.mother, Place.home, _last, const [
    Line('冷蔵庫の写真、もう貼るところがないのよ。', 'There\'s no room left on the fridge, you know.', _open, _joy, _wide),
    Line('最後の1枚ぶんだけ、まん中を空けておくわね。', 'I\'ll keep the middle clear, for one last photo.', _hips, _warm),
    Line('勝った顔じゃなくて、いいからね。', 'It doesn\'t have to be a winning face.', _chest, _warm, _close),
  ], const [
    Reply(Say('最後の試合、見に来て', 'Come and see my last match'), 2, [
      Line('行くに決まってるでしょう。お弁当、何がいい？', 'As if I would miss it. What shall I pack for lunch?', _pump, _joy, _close),
    ]),
    Reply(Say('ずっと貼っててくれたんだ', 'You kept them all up there'), 1, [
      Line('あなたが帰ってこない日も、ここにいたのよ。', 'Even on the days you were away, you were right here.', _chest, _warm, _close),
    ]),
  ]),
  Talk('last_trainer', Who.trainer, Place.clinic, _last, const [
    Line('古い記録が出てきたよ。きみが初めて来た日の。', 'I found an old chart. From the day you first came in.', _open, _warm, _wide),
    Line('「無理をする子。目を離さないこと」。……そのとおりだった。', '"Pushes too hard. Keep an eye on this one." ...I was right.', _hips, _joy),
    Line('あと1年。最後の日まで、この手で歩かせてみせる。', 'One more year. These hands will keep you walking to the last day.', _chest, _focus, _close),
  ], const [
    Reply(Say('お世話になりっぱなしです', 'I owe you so much'), 1, [
      Line('礼は、来年ゆっくり聞くよ。痛い所のない体でね。', 'Thank me next year, when nothing hurts.', _open, _joy, _close),
    ]),
    Reply(Say('今年も、目を離さないでください', 'Keep an eye on me this year too'), 2, [
      Line('……ああ。まばたきも、しないでおこう。', '...I will. I won\'t even blink.', _chest, _warm, _close),
    ]),
  ]),
];

bool _is(Season s, After a) => s.elder?.after == a;

/// 2周目の、前の主人公との場面。道が違っても出る。
final heirs = <Talk>[
  Talk('heir_coach', Who.elder, Place.court, (s) => s.junior && _is(s, After.coach), const [
    Line('教えるのが仕事だ。でも、おまえには1つしか言わない。', 'Teaching is my job. But I have only one thing to tell you.', _hips, _warm, _wide),
    Line('打つ前に、息を吐け。それだけだ。', 'Breathe out before you hit. That\'s all.', _open, _focus, _close),
  ], const [
    Reply(Say('それだけ？', 'That\'s all?'), 1, [
      Line('わたしは、それを覚えるのに20年かかった。', 'It took me twenty years to learn it.', _neck, _joy, _close),
    ]),
    Reply(Say('（息を、長く吐いてみる）', '(Breathe out, long and slow)'), 2, [
      Line('……ああ、そうだ。いい音がしただろう。', '...Yes. Hear how good that sounded?', _chest, _joy, _close),
    ]),
  ]),
  Talk('heir_booth', Who.elder, Place.home, (s) => s.junior && _is(s, After.booth), const [
    Line('昨日の試合、見たよ。つい、解説してしまった。家の中で。', 'I watched your match. I ended up commentating. In our own house.', _hips, _joy, _wide),
    Line('相手は、迷うと必ず下を向く。次に会ったら、見てごらん。', 'That kid looks down whenever they hesitate. Watch for it next time.', _open, _focus, _close),
  ], const [
    Reply(Say('ほかの子のことも、わかる？', 'Can you read the others too?'), 2, [
      Line('ノートがある。初めて当たる子の分から、読んでいこう。', 'I have a notebook. Let\'s start with the ones you have never met.', _chest, _joy, _close),
    ]),
    Reply(Say('わたしのことは、何て言ったの？', 'What did you say about me?'), 1, [
      Line('「この選手からは、目が離せません」。……ひいきだな。', '"You can\'t take your eyes off this one." ...I may be biased.', _neck, _joy, _close, .3),
    ]),
  ]),
  Talk('heir_academy', Who.elder, Place.court, (s) => s.atFork && _is(s, After.academy), const [
    Line('アカデミーの子は、みんな朝5時に起きる。', 'Every kid at the academy gets up at five.', _cross, _focus, _wide),
    Line('でも、おまえは寝坊してもいい。来るかどうかは、自分で決めなさい。', 'But you may sleep in. Whether you come is for you to decide.', _open, _warm, _close),
  ], const [
    Reply(Say('行ってみたい', 'I want to go'), 2, [
      Line('席は空けておく。名札は、第3コートからだ。', 'I\'ll keep a place for you. Your tag starts on Court 3.', _hips, _joy, _close),
    ]),
    Reply(Say('この町で強くなりたい', 'I want to get strong right here'), 2, [
      Line('……それもいい。わたしも、この町の球で育った。', '...That\'s good too. The balls of this town raised me as well.', _chest, _warm, _close),
    ]),
  ]),
  Talk('heir_away', Who.elder, Place.home, (s) => s.junior && _is(s, After.away), const [
    Line('テニスのことは、何も言わないよ。', 'I won\'t say a word about tennis.', _hips, _warm, _wide),
    Line('行きたい所へ行きなさい。遠くても、帰りの切符は買ってある。', 'Go wherever you want to play. However far, the ticket home is paid for.', _open, _warm, _close),
  ], const [
    Reply(Say('1つだけ、教えてほしい', 'Teach me just one thing'), 2, [
      Line('……1つだけだぞ。ラケットを貸してごらん。', '...Just one. Lend me that racket.', _pump, _joy, _close),
    ]),
    Reply(Say('ありがとう。行ってくる', 'Thank you. I\'m off'), 1, [
      Line('ああ。飯の時間には、帰ってきなさい。', 'Good. Be home in time for dinner.', _chest, _warm, _close),
    ]),
  ]),
  Talk('heir_rival', Who.elder, Place.home, (s) => s.junior && s.firsts.contains(First.meet), const [
    Line('ノアという子に、会ったそうだね。', 'I hear you met a kid called Noa.', _hips, _focus, _wide),
    Line('あの構えを見て、すぐにわかった。親を知っている。', 'I knew from the way they stood. I know the parent.', _cross, _surprise),
    Line('わたしが、いちばん多く負けた相手だ。いちばん多く、笑った相手でもある。', 'Nobody beat me more often. Nobody made me laugh more, either.', _chest, _warm, _close),
  ], const [
    Reply(Say('じゃあ、わたしが勝つね', 'Then I\'ll be the one to win'), 2, [
      Line('ははは。向こうの家でも、同じことを言っているよ。', 'Ha. They\'re saying the same thing at the other house.', _pump, _joy, _close),
    ]),
    Reply(Say('その人とは、今も会うの？', 'Do you still see them?'), 1, [
      Line('年に1度、手紙が来る。「まだ打てるか」とだけ書いてある。', 'One letter a year. All it says is "Can you still hit?"', _neck, _joy, _close),
    ]),
  ]),
  Talk('heir_loss', Who.elder, Place.locker, (s) => s.junior && s.firstLosses > 0, const [
    Line('隣、座っていいか。', 'Mind if I sit?', _hips, _worry, _wide),
    Line('わたしの最初の年は、もっと負けた。数えるのをやめたくらいだ。', 'My first year, I lost far more. I stopped counting.', _open, _warm, _close),
  ], const [
    Reply(Say('それでも、続けたの？', 'And you kept going?'), 1, [
      Line('ああ。次の日も、コートが開いていたからな。', 'I did. The court was open the next day too.', _chest, _warm, _close),
    ], feel: .3),
    Reply(Say('……もう少しだけ、ここにいて', '...Stay a little longer'), 2, [
      Line('何時間でも。', 'As long as you like.', _chest, _warm, _close),
    ], feel: .5),
  ]),
  Talk('heir_pro', Who.elder, Place.home, (s) => s.year == 0, const [
    Line('これを渡す日が、来るとは思わなかった。', 'I never thought this day would come.', _open, _warm, _wide),
    Line('最後の試合で使ったグリップだ。もう、ぼろぼろだけどな。', 'The grip from my last match. It\'s falling apart.', _hips, _joy),
    Line('お守りにしなくていい。重かったら、捨てなさい。', 'It isn\'t a charm. If it gets heavy, throw it away.', _chest, _warm, _close),
  ], const [
    Reply(Say('かばんの底に入れておく', 'It goes in the bottom of my bag'), 2, [
      Line('ああ。底なら、じゃまにならない。', 'Good. It won\'t be in the way down there.', _neck, _joy, _close),
    ]),
    Reply(Say('自分のグリップで行くよ', 'I\'ll go with my own grip'), 2, [
      Line('……その言葉を、聞きたかった。', '...That\'s what I wanted to hear.', _chest, _joy, _close),
    ]),
  ]),
  Talk('heir_shot', Who.elder, Place.court, (s) => s.year >= 1, const [
    Line('昨日の映像を見た。あの1本、わたしの打ち方だな。', 'I saw the video. That one shot. It was mine.', _hips, _surprise, _wide),
    Line('いや、違うか。わたしのより、少し高い所で打っている。', 'No. You take it a little higher than I did.', _open, _focus),
    Line('それは、もうおまえの球だ。', 'So it is yours now.', _chest, _warm, _close),
  ], const [
    Reply(Say('まだ借りてるだけだよ', 'I\'m only borrowing it'), 1, [
      Line('なら、返さなくていい。', 'Then don\'t bother giving it back.', _hips, _joy, _close),
    ]),
    Reply(Say('もっと高い所で打ってみせる', 'I\'ll take it even higher'), 2, [
      Line('ははは。わたしには、もう見えないな。', 'Ha! Too high for me to see.', _pump, _joy, _close),
    ]),
  ]),
  Talk('heir_near', Who.elder, Place.phone, (s) => !s.junior && !s.firsts.contains(First.beyond) && s.bestRank <= s.elder!.best * 2, const [
    Line('順位表を、毎週見ている。……見ていないことになっているが。', 'I check the rankings every week. ...Officially, I don\'t.', _neck, _joy, _wide, .4),
    Line('わたしのいちばん高い所が、見えてきただろう。', 'You can see it now, can you not? The highest place I ever stood.', _hips, _warm, _close),
  ], const [
    Reply(Say('追い越しても、いい？', 'Is it all right if I pass you?'), 2, [
      Line('ばかを言うな。そのために、早起きして見ているんだ。', 'Don\'t be silly. Why do you think I get up early to watch?', _pump, _joy, _close),
    ]),
    Reply(Say('そこからの景色、覚えてる？', 'Do you remember the view?'), 1, [
      Line('風が強くてね。長くは立っていられなかった。', 'It was windy. I couldn\'t stand there long.', _open, _warm, _close),
    ]),
  ]),
  Talk('heir_beyond', Who.elder, Place.home, (s) => s.firsts.contains(First.beyond), const [
    Line('新聞を、2部買ってきた。1部は、切り抜く用だ。', 'I bought two papers. One is for cutting out.', _open, _joy, _wide),
    Line('わたしの記録は、小さい字で最後に載っている。……いい場所だ。', 'My record is at the very end, in small print. ...A good place for it.', _chest, _warm, _close),
  ], const [
    Reply(Say('この記録も、いつか誰かに抜かれるね', 'Someone will pass mine one day too'), 2, [
      Line('ああ。それが、いちばんうれしい日になる。覚えておきなさい。', 'Yes. And it will be your happiest day. Remember that.', _chest, _joy, _close),
    ]),
    Reply(Say('ずっと、背中を見てたから', 'I had your back to follow'), 2, [
      Line('……そういうのは、先に言ってくれ。ハンカチを持ってきたのに、上着の中だ。', '...Warn me before you say such things. My handkerchief is in my coat.', _neck, _regret, _close, .5),
    ]),
  ]),
  Talk('heir_thirty', Who.elder, Place.home, (s) => s.age >= 31, const [
    Line('最近、足が1歩遅れるだろう。', 'Your feet have been a step late, have they not?', _hips, _worry, _wide),
    Line('やめ時は、誰にも決められない。わたしも、誰の言うことも聞かなかった。', 'Nobody can tell you when to stop. I didn\'t listen to anyone either.', _open, _warm, _close),
  ], const [
    Reply(Say('後悔してない？', 'Any regrets?'), 1, [
      Line('1つもない、と言いたいが……第3セットの、あの1球だけはな。', 'None, I would like to say... except that one ball in the third set.', _neck, _joy, _close),
    ]),
    Reply(Say('まだ、もう少し打てそう', 'I think I have a little more in me'), 2, [
      Line('なら打ちなさい。飯は、いつでも作ってやる。', 'Then hit. There will always be dinner here.', _chest, _warm, _close),
    ]),
  ]),
];

/// 前の主人公の、本拠地でのひとこと。
final heirWords = <Word>[
  Word(Who.elder, (s) => s.champion, const Say('カップは重いだろう。落とすなよ。', 'Heavy, isn\'t it? Don\'t drop that cup.')),
  Word(Who.elder, (s) => s.load.index >= Load.heavy.index, const Say('休むのも練習だ。わたしは、それで1年むだにした。', 'Rest is practice too. Ignoring that cost me a year.')),
  Word(Who.elder, (s) => s.flaw != null, const Say('その課題、わたしにもあった。誰に似たんだろうな。', 'I had that same flaw. I wonder where you got it.')),
  Word(Who.elder, (s) => s.firsts.contains(First.beyond), const Say('もう、教わるのはこっちのほうだ。', 'I\'m the one taking lessons now.')),
  Word(Who.elder, (s) => s.year.isOdd, const Say('球の音で、今日の調子がわかる。悪くない。', 'I can tell your day from the sound of the ball. Not bad.')),
  Word(Who.elder, (s) => true, const Say('わたしの頃は、このコートに時計がなかった。', 'In my day, this court had no clock.')),
];
